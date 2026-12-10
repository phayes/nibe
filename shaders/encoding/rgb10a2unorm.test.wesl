// Generated from src/shaders/encoding/rgb10a2unorm.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::texture_format::{pack_rgb10a2unorm_vec4f, unpack_rgb10a2unorm_vec4f};
import nibe_gpu::bits::float::ordered::{encode_ordered_f32, encode_ordered_vec4f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec4f(value: vec4f, low: vec4f, high: vec4f) -> bool {
    let key = encode_ordered_vec4f(value);
    return all(key >= encode_ordered_vec4f(low)) && all(key <= encode_ordered_vec4f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec4f(value: vec4f, expected: vec4f, tolerance: f32) -> bool {
    return within_vec4f(value, expected - vec4f(tolerance), expected + vec4f(tolerance));
}

// Expected words are worked out by hand. Red is bits 0 to 9, green 10 to 19,
// blue 20 to 29 and alpha 30 to 31; codes are round(value * 1023) or
// round(value * 3) after clamping to [0, 1], with ties rounding up.

// One channel at a time, each at 1.0.
@expects(vec4u(0x3FFu, 0xFFC00u, 0x3FF00000u, 0xC0000000u))
fn test_pack_rgb10a2unorm_channels() -> vec4u {
    return vec4u(
            pack_rgb10a2unorm_vec4f(vec4f(1.0, 0.0, 0.0, 0.0)),
            pack_rgb10a2unorm_vec4f(vec4f(0.0, 1.0, 0.0, 0.0)),
            pack_rgb10a2unorm_vec4f(vec4f(0.0, 0.0, 1.0, 0.0)),
            pack_rgb10a2unorm_vec4f(vec4f(0.0, 0.0, 0.0, 1.0)),
        );
}

// - Blue 0.5 is 511.5 steps and rounds up to 512; alpha 0.5 is 1.5 and rounds
//   up to 2.
// - Red -1 and green 2 clamp to codes 0 and 1023.
// - Alpha 1/3 is code 1.
@expects(vec3u(0xE00003FFu, 0xA00FFC00u, 0x40000000u))
fn test_pack_rgb10a2unorm_rounding() -> vec3u {
    return vec3u(
            pack_rgb10a2unorm_vec4f(vec4f(1.0, 0.0, 0.5, 1.0)),
            pack_rgb10a2unorm_vec4f(vec4f(-1.0, 2.0, 0.5, 0.5)),
            pack_rgb10a2unorm_vec4f(vec4f(0.0, 0.0, 0.0, 1.0 / 3.0)),
        );
}

@expects(vec4<bool>(true))
fn test_unpack_rgb10a2unorm_words() -> vec4<bool> {
    return vec4(
            all(unpack_rgb10a2unorm_vec4f(0u) == vec4f(0.0)),
            all(unpack_rgb10a2unorm_vec4f(0xFFFFFFFFu) == vec4f(1.0)),
            near_vec4f(
                unpack_rgb10a2unorm_vec4f(0xE00003FFu),
                vec4f(1.0, 0.0, 0.50048876, 1.0),
                0.0000003,
            ),
            near_vec4f(
                unpack_rgb10a2unorm_vec4f(0x40000801u),
                vec4f(0.00097751711, 0.0019550342, 0.0, 0.33333334),
                0.0000003,
            ),
        );
}

// Unpacking and packing again returns every word in a sweep covering every
// code of each field. Returns the number of words that came back different.
@expects(0u)
fn test_rgb10a2unorm_round_trip() -> u32 {
    var mismatches = 0u;
    for(var code = 0u; code < 1024u; code++) {
        let word = code | ((1023u - code) << 10u) | (((code * 7u) % 1024u) << 20u)
            | ((code & 3u) << 30u);
        mismatches += select(
                0u,
                1u,
                pack_rgb10a2unorm_vec4f(unpack_rgb10a2unorm_vec4f(word)) != word,
            );
    }
    return mismatches;
}
