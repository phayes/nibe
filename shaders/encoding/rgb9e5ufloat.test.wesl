// Generated from src/shaders/encoding/rgb9e5ufloat.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::texture_format::{pack_rgb9e5ufloat_vec3f, unpack_rgb9e5ufloat_vec3f};

// Expected words are worked out by hand. A channel with mantissa m and shared
// exponent e stands for m * 2^(e - 24); the exponent is the smallest at which the
// largest channel rounds to at most 511, and mantissas round to nearest, ties
// up. Red is bits 0 to 8, green 9 to 17, blue 18 to 26, exponent 27 to 31.

// One channel at a time: 1.0 is mantissa 256 at exponent 16 (0x80000000u).
@expects(vec4u(0x80000100u, 0x80020000u, 0x84000000u, 0x84020100u))
fn test_pack_rgb9e5ufloat_channels() -> vec4u {
    return vec4u(
            pack_rgb9e5ufloat_vec3f(vec3f(1.0, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(0.0, 1.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(0.0, 0.0, 1.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.0)),
        );
}

// - Zero gives 0u, and so does negative zero.
// - Negative channels clamp to 0: only green's 2.0 remains, mantissa 256 at
//   exponent 17.
// - Largest 4.0 sets exponent 18, steps of 1/64: 64, 32 and 256.
// - Largest 1000 sets exponent 25, steps of 2: 500, round(1.5708) = 2, and
//   round(0.0005) = 0.
@expects(array<u32, 5>(0u, 0u, 0x88020000u, 0x94004040u, 0xC80005F4u))
fn test_pack_rgb9e5ufloat_mixed() -> array<u32, 5> {
    return array<u32, 5>(
            pack_rgb9e5ufloat_vec3f(vec3f(0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(-0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(-5.0, 2.0, -0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.0, 0.5, 4.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1000.0, 3.14159, 0.001)),
        );
}

// The largest value, 511 * 2^7 = 65408, fills every field. Larger channels clamp
// to it. At exponent 31 the step is 128:
// - Green 0.5 is far below half a step and gives 0.
// - Green 64 is exactly half a step and rounds up to 1; blue 63 gives 0.
@expects(vec4u(0xFFFFFFFFu, 0xF80001FFu, 0xF80001FFu, 0xF80003FFu))
fn test_pack_rgb9e5ufloat_largest() -> vec4u {
    return vec4u(
            pack_rgb9e5ufloat_vec3f(vec3f(65408.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1000000.0, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1000000.0, 0.5, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(65408.0, 64.0, 63.0)),
        );
}

// Ties round up. At exponent 16 (steps of 1/256):
// - 0.5 + 1/512 is 128.5 steps and gives 129; 0.5 + 3/512 is 129.5 and gives 130.
// - 1.994140625 is 510.5 steps and gives 511.
@expects(vec2u(0x82090300u, 0x800001FFu))
fn test_pack_rgb9e5ufloat_ties_up() -> vec2u {
    return vec2u(
            pack_rgb9e5ufloat_vec3f(vec3f(1.0, 0.501953125, 0.505859375)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.994140625, 0.0, 0.0)),
        );
}

// When the largest channel rounds up to 512 steps, the exponent goes up by one
// and every channel is rounded again at the new step:
// - 1.999 is 511.744 steps of 1/256, so exponent 17 is used: 1.999 gives 256 and
//   green 0.501953125 gives 64 (64.25 steps of 1/128).
// - 1.998046875 is exactly 511.5 steps, a tie that rounds up to 512.
// - Green 0.50390625 is a whole 129 steps at exponent 16, but exactly 64.5 steps
//   at exponent 17, a tie that rounds up to 65.
@expects(vec3u(0x88008100u, 0x88000100u, 0x88008300u))
fn test_pack_rgb9e5ufloat_exponent_carry() -> vec3u {
    return vec3u(
            pack_rgb9e5ufloat_vec3f(vec3f(1.999, 0.501953125, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.998046875, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.999, 0.50390625, 0.0)),
        );
}

// Below 2^-16 the exponent stays at 0, with steps of 2^-24:
// - 2^-24 gives mantissa 1, and the tie 2.5 * 2^-24 rounds up to 3.
// - 2^-17 and 3 * 2^-24 give 128 and 3.
// - 2^-26 is a quarter of a step and gives 0.
// - 2^-25 - 2^-49 is just below half a step and gives 0, although adding 0.5 to
//   its step count in f32 would round the sum up to 1.0.
@expects(array<u32, 5>(1u, 3u, 0x680u, 0u, 0u))
fn test_pack_rgb9e5ufloat_small() -> array<u32, 5> {
    return array<u32, 5>(
            pack_rgb9e5ufloat_vec3f(vec3f(5.9604644775390625e-8, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.490116119384765625e-7, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(7.62939453125e-6, 1.78813934326171875e-7, 0.0)),
            pack_rgb9e5ufloat_vec3f(vec3f(1.490116119384765625e-8, 0.0, 0.0)),
            pack_rgb9e5ufloat_vec3f(
                vec3f(2.98023206113384730997495353221893310546875e-8, 0.0, 0.0),
            ),
        );
}

@expects(
    array<f32, 12>(
        1.0,
        0.5,
        0.5078125,
        65408.0,
        65408.0,
        65408.0,
        5.9604644775390625e-8,
        0.0,
        0.0,
        1.0,
        0.0,
        0.0,
    ),
)
fn test_unpack_rgb9e5ufloat_words() -> array<f32, 12> {
    let mixed = unpack_rgb9e5ufloat_vec3f(0x82090100u);
    let largest = unpack_rgb9e5ufloat_vec3f(0xFFFFFFFFu);
    let smallest = unpack_rgb9e5ufloat_vec3f(1u);
    // Mantissa 16 at exponent 20 is a non-canonical spelling of 1.0.
    let spread = unpack_rgb9e5ufloat_vec3f(0xA0000010u);
    return array<f32, 12>(
            mixed.x,
            mixed.y,
            mixed.z,
            largest.x,
            largest.y,
            largest.z,
            smallest.x,
            smallest.y,
            smallest.z,
            spread.x,
            spread.y,
            spread.z,
        );
}

// Unpacking and packing again returns every canonical word: those whose exponent
// is 0 or whose largest mantissa is at least 256. Returns the number of words
// that came back different.
@expects(0u)
fn test_rgb9e5ufloat_canonical_round_trip() -> u32 {
    var mismatches = 0u;
    for(var exponent = 0u; exponent < 32u; exponent++) {
        let first = select(256u, 0u, exponent == 0u);
        for(var red = first; red < 512u; red++) {
            let green = (red * 7u) % 512u;
            let blue = (red * 13u + exponent) % 512u;
            let word = red | (green << 9u) | (blue << 18u) | (exponent << 27u);
            mismatches += select(
                    0u,
                    1u,
                    pack_rgb9e5ufloat_vec3f(unpack_rgb9e5ufloat_vec3f(word)) != word,
                );
        }
    }
    return mismatches;
}
