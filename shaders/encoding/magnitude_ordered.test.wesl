// Generated from src/shaders/encoding/magnitude_ordered.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::pack::{pack_magnitude_ordered_vec2f, unpack_magnitude_ordered_vec2f};
import nibe_gpu::encoding::pack::{pack_magnitude_ordered_vec3f, unpack_magnitude_ordered_vec3f};
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f
};
import workgroup::context::WORKGROUP_SIZE;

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
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec2f(value: vec2f, expected: vec2f, tolerance: f32) -> bool {
    return within_vec2f(value, expected - vec2f(tolerance), expected + vec2f(tolerance));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec3f(value: vec3f, expected: vec3f, tolerance: f32) -> bool {
    return within_vec3f(value, expected - vec3f(tolerance), expected + vec3f(tolerance));
}

// Expected words are worked out by hand. For `vec2f`, the direction code is the
// position around the diamond |x| + |y| = 1 (0 at +x, 1 at +y, 2 at -x, 3 at -y)
// times 2^(direction_bits - 2), rounded, with 2^direction_bits wrapping to 0. The
// length code is round(min(length, 1) * (2^magnitude_bits - 1)). Inputs avoid
// rounding ties.

// The zero vector and lengths that round to code 0 give the word 0u.
@expects(vec4<bool>(true))
fn test_pack_magnitude_ordered_zero_vec2f() -> vec4<bool> {
    return vec4(
            pack_magnitude_ordered_vec2f(vec2f(0.0), 8u, 16u) == 0u,
            // 0.001 * 255 = 0.255 rounds to 0.
            pack_magnitude_ordered_vec2f(vec2f(0.0, -0.001), 8u, 16u) == 0u,
            // 0.4 * 1 rounds to 0.
            pack_magnitude_ordered_vec2f(vec2f(-0.4, 0.0), 1u, 2u) == 0u,
            pack_magnitude_ordered_vec2f(vec2f(0.0), 16u, 16u) == 0u,
        );
}

// Axis directions: +x is code 0, +y 0x4000, -x 0x8000, -y 0xC000. Length 0.6
// gives 0.6 * 255 = 153.000006, code 153 = 0x99.
@expects(array<u32, 5>(0x00FF0000u, 0x00994000u, 0x00998000u, 0x00998000u, 0x0099C000u))
fn test_pack_magnitude_ordered_axes_vec2f() -> array<u32, 5> {
    return array<u32, 5>(
            pack_magnitude_ordered_vec2f(vec2f(1.0, 0.0), 8u, 16u),
            pack_magnitude_ordered_vec2f(vec2f(0.0, 0.6), 8u, 16u),
            pack_magnitude_ordered_vec2f(vec2f(-0.6, 0.0), 8u, 16u),
            pack_magnitude_ordered_vec2f(vec2f(-0.6, -0.0), 8u, 16u),
            pack_magnitude_ordered_vec2f(vec2f(0.0, -0.6), 8u, 16u),
        );
}

// vec2f(3, 4) has length 5, clamped to code 255. Its diamond position is
// 1 - 3/7 = 4/7, and 4/7 * 16384 = 9362.29 rounds to 9362 = 0x2492.
// vec2f(0.6, -0.8) at 16 + 16 bits: length 1 gives 65535; position
// 3 + 0.6/1.4 = 3.428571, times 16384 = 56173.71, rounds to 56174 = 0xDB6E.
@expects(vec2u(0x00FF2492u, 0xFFFFDB6Eu))
fn test_pack_magnitude_ordered_clamp_and_full_width_vec2f() -> vec2u {
    return vec2u(
            pack_magnitude_ordered_vec2f(vec2f(3.0, 4.0), 8u, 16u),
            pack_magnitude_ordered_vec2f(vec2f(0.6, -0.8), 16u, 16u),
        );
}

// Just below +x in the lower half, the position rounds to 2^direction_bits and
// wraps to direction code 0.
@expects(vec2u(0x00FF0000u, 4u))
fn test_pack_magnitude_ordered_direction_wraps_vec2f() -> vec2u {
    return vec2u(
            // Position 3 + 1 / 1.000001 = 3.999999; times 16384 = 65535.98.
            pack_magnitude_ordered_vec2f(vec2f(1.0, -0.000001), 8u, 16u),
            // Position 3.9 times 1 rounds to 4, wrapping to 0; length code 1.
            pack_magnitude_ordered_vec2f(vec2f(0.9, -0.1), 1u, 2u),
        );
}

// Smallest widths: 1-bit length and 2-bit direction.
// vec2f(0, 0.6): length code 1, position 1: 1 | (1 << 2) = 5.
// vec2f(0.9, 0.1): length code 1, position 0.1 rounds to 0: 1 << 2 = 4.
// vec2f(-0.7, 0.1): position 1 + 0.875 = 1.875 rounds to 2: 2 | 4 = 6.
@expects(vec3u(5u, 4u, 6u))
fn test_pack_magnitude_ordered_minimum_widths_vec2f() -> vec3u {
    return vec3u(
            pack_magnitude_ordered_vec2f(vec2f(0.0, 0.6), 1u, 2u),
            pack_magnitude_ordered_vec2f(vec2f(0.9, 0.1), 1u, 2u),
            pack_magnitude_ordered_vec2f(vec2f(-0.7, 0.1), 1u, 2u),
        );
}

// A shorter vector with a high direction code stays below a longer vector with
// direction code 0. Lengths 0.31 and 0.32 give codes 79 and 82.
@expects(vec3<bool>(true))
fn test_pack_magnitude_ordered_order_ignores_direction_vec2f() -> vec3<bool> {
    let shorter = pack_magnitude_ordered_vec2f(vec2f(0.31, -0.0001), 8u, 16u);
    let longer = pack_magnitude_ordered_vec2f(vec2f(0.32, 0.0), 8u, 16u);
    return vec3(shorter > 0x004FF000u, shorter < longer, longer == 0x00520000u);
}

// Unpacking: 0u is exactly zero; a full-length +x word is exactly vec2f(1, 0);
// other words decode to the stored length and direction.
@expects(vec4<bool>(true))
fn test_unpack_magnitude_ordered_words_vec2f() -> vec4<bool> {
    let zero = unpack_magnitude_ordered_vec2f(0u, 8u, 16u);
    let unit_x = unpack_magnitude_ordered_vec2f(0x00FF0000u, 8u, 16u);
    // Code 153 is 0.6; position 1 is +y.
    let up = unpack_magnitude_ordered_vec2f(0x00994000u, 8u, 16u);
    // Position 9362 / 16384 = 0.5714; the direction is within 6.1e-5 radians of
    // vec2f(0.6, 0.8).
    let slanted = unpack_magnitude_ordered_vec2f(0x00FF2492u, 8u, 16u);
    return vec4(
            all(zero == vec2f(0.0)),
            all(unit_x == vec2f(1.0, 0.0)),
            near_vec2f(up, vec2f(0.0, 0.6), 0.000001),
            near_vec2f(slanted, vec2f(0.6, 0.8), 0.0001),
        );
}

// Bits above the two fields are ignored.
@expects(true)
fn test_unpack_magnitude_ordered_ignores_high_bits_vec2f() -> bool {
    let plain = unpack_magnitude_ordered_vec2f(0x00994000u, 8u, 16u);
    let marked = unpack_magnitude_ordered_vec2f(0xAB994000u, 8u, 16u);
    return all(plain == marked) && near_vec2f(plain, vec2f(0.0, 0.6), 0.000001);
}

// Round trips over 720 directions and five lengths. With 16-bit fields the
// length is within 0.5 / 65535 and the direction within 6.1e-5 radians, so each
// component is within about 7e-5 of the input.
@expects(true)
fn test_magnitude_ordered_round_trip_vec2f() -> bool {
    var ok = true;
    for(var i = 0u; i < 720u; i++) {
        let angle = f32(i) * 0.008726646 + 0.001;
        for(var k = 1u; k <= 5u; k++) {
            let value = (f32(k) * 0.19) * vec2f(cos(angle), sin(angle));
            let decoded = unpack_magnitude_ordered_vec2f(
                    pack_magnitude_ordered_vec2f(value, 16u, 16u),
                    16u,
                    16u,
                );
            ok = ok && near_vec2f(decoded, value, 0.0001);
        }
    }
    return ok;
}

// At 8 direction bits the direction is within about 4 / 256 = 0.015625 radians.
// Sweeps 4096 angles, including the worst case at 45 degrees between codes, and
// allows 1% for rounding in the angle measurement.
@expects(true)
fn test_magnitude_ordered_direction_bound_8_bits_vec2f() -> bool {
    var ok = true;
    var worst = 0.0;
    for(var i = 0u; i < 4096u; i++) {
        let angle = f32(i) * 0.0015339808;
        let value = vec2f(cos(angle), sin(angle));
        let decoded = unpack_magnitude_ordered_vec2f(
                pack_magnitude_ordered_vec2f(value, 16u, 8u),
                16u,
                8u,
            );
        let error = abs(atan2(value.x * decoded.y - value.y * decoded.x, dot(value, decoded)));
        ok = ok && within(error, 0.0, 0.015625 * 1.01);
        worst = max(worst, error);
    }
    // The worst error must also come close to the bound, so the bound isn't
    // loose by more than 10%.
    return ok && within(worst, 0.015625 * 0.9, 0.015625 * 1.01);
}

// With fewer bits the stored length moves by up to half a step: 8 bits give a
// step of 1 / 255.
@expects(true)
fn test_magnitude_ordered_round_trip_length_8_bits_vec2f() -> bool {
    var ok = true;
    for(var i = 0u; i < 256u; i++) {
        let value = (f32(i) / 255.0 + 0.0013) * vec2f(-0.28, 0.96);
        let decoded = unpack_magnitude_ordered_vec2f(
                pack_magnitude_ordered_vec2f(value, 8u, 16u),
                8u,
                16u,
            );
        let expected_length = min(f32(i) / 255.0 + 0.0013, 1.0);
        ok = ok && near(length(decoded), expected_length, 0.5 / 255.0 + 0.00001);
    }
    return ok;
}

// Equal stored lengths share the length field, so the larger direction code
// wins: 0.6 toward +y (code 0x4000) is above 0.6 toward +x (code 0) and below
// 0.6 toward -x (code 0x8000), whatever order they are written in.
@expects(vec3<bool>(true))
fn test_pack_magnitude_ordered_equal_lengths_vec2f() -> vec3<bool> {
    let along_x = pack_magnitude_ordered_vec2f(vec2f(0.6, 0.0), 8u, 16u);
    let along_y = pack_magnitude_ordered_vec2f(vec2f(0.0, 0.6), 8u, 16u);
    let along_minus_x = pack_magnitude_ordered_vec2f(vec2f(-0.6, 0.0), 8u, 16u);
    return vec3(along_x == 0x00990000u, along_y == 0x00994000u, along_minus_x == 0x00998000u);
}

// Unpacking then packing again returns every word with a nonzero length code
// unchanged, at 4-bit lengths and 6-bit directions. This covers every direction
// code, including both halves of the diamond and the codes next to the wrap.
@expects(true)
fn test_magnitude_ordered_every_word_round_trips_vec2f() -> bool {
    var ok = true;
    for(var word = 1u << 6u; word < (1u << 10u); word++) {
        let value = unpack_magnitude_ordered_vec2f(word, 4u, 6u);
        ok = ok && pack_magnitude_ordered_vec2f(value, 4u, 6u) == word;
    }
    return ok;
}

// vec3f: the zero vector and short vectors give 0u; +z is octahedral code 0 and
// -z the largest pair 0x7FF, 0x7FF at 12 bits: 0x7FF | (0x7FF << 12) = 0x7FF7FF.
// 1-bit length and 2-bit direction: +x is octahedral fields (1, 0), so
// 1 | (1 << 4) = 17.
@expects(array<u32, 6>(0u, 0u, 0xFF000000u, 0x997FF7FFu, 17u, 0u))
fn test_pack_magnitude_ordered_words_vec3f() -> array<u32, 6> {
    return array<u32, 6>(
            pack_magnitude_ordered_vec3f(vec3f(0.0), 8u, 12u),
            pack_magnitude_ordered_vec3f(vec3f(0.001, 0.0, 0.0), 8u, 12u),
            pack_magnitude_ordered_vec3f(vec3f(0.0, 0.0, 2.0), 8u, 12u),
            pack_magnitude_ordered_vec3f(vec3f(0.0, 0.0, -0.6), 8u, 12u),
            pack_magnitude_ordered_vec3f(vec3f(0.6, 0.0, 0.0), 1u, 2u),
            pack_magnitude_ordered_vec3f(vec3f(0.4, 0.0, 0.0), 1u, 2u),
        );
}

// A shorter vector with high direction codes stays below a longer vector with
// direction bits zero.
@expects(vec3<bool>(true))
fn test_pack_magnitude_ordered_order_ignores_direction_vec3f() -> vec3<bool> {
    let shorter = pack_magnitude_ordered_vec3f(vec3f(0.0, 0.0, -0.31), 8u, 12u);
    let longer = pack_magnitude_ordered_vec3f(vec3f(0.0, 0.0, 0.32), 8u, 12u);
    return vec3(shorter == 0x4F7FF7FFu, longer == 0x52000000u, shorter < longer);
}

@expects(vec4<bool>(true))
fn test_unpack_magnitude_ordered_words_vec3f() -> vec4<bool> {
    let zero = unpack_magnitude_ordered_vec3f(0u, 8u, 12u);
    let up = unpack_magnitude_ordered_vec3f(0xFF000000u, 8u, 12u);
    let down = unpack_magnitude_ordered_vec3f(0x997FF7FFu, 8u, 12u);
    let marked = unpack_magnitude_ordered_vec3f(0x997FF7FFu, 4u, 12u);
    return vec4(
            all(zero == vec3f(0.0)),
            near_vec3f(up, vec3f(0.0, 0.0, 1.0), 0.000001),
            near_vec3f(down, vec3f(0.0, 0.0, -0.6), 0.000001),
            // With a 4-bit length field the word's top four bits, 0x9, are ignored
            // and the length code is 0x9 = 9 of 15.
            near_vec3f(marked, vec3f(0.0, 0.0, -0.6), 0.000001),
        );
}

// Round trips over a grid of directions and lengths at 8 + 12 bits. The length
// is within 0.5 / 255 and the direction within 1.5 / 2047 radians, so each
// component is within about 0.0028 of the input.
@expects(true)
fn test_magnitude_ordered_round_trip_vec3f() -> bool {
    var ok = true;
    for(var i = 0u; i < 32u; i++) {
        let z = (f32(i) + 0.5) / 16.0 - 1.0;
        let ring = sqrt(1.0 - z * z);
        for(var j = 0u; j < 64u; j++) {
            let angle = f32(j) * 0.09817477 + 0.01;
            let size = 0.15 + f32((i + j) % 6u) * 0.17;
            let value = size * vec3f(ring * cos(angle), ring * sin(angle), z);
            let decoded = unpack_magnitude_ordered_vec3f(
                    pack_magnitude_ordered_vec3f(value, 8u, 12u),
                    8u,
                    12u,
                );
            ok = ok && near_vec3f(decoded, value, 0.003);
        }
    }
    return ok;
}

// Every lane pushes one vector into the same word with atomicMax; the longest
// vector, from the last lane, wins. Lengths (lane + 1) / 1024 are distinct
// 16-bit codes, 64 apart.
@group(1) @binding(0)
var<storage, read_write> longest: array<atomic<u32>>;

fn lane_push(lane: u32) -> vec2f {
    // Each lane needs a different length regardless of direction. Start
    // with a unit vector on the right half of the circle and reverse it
    // for odd lanes. This avoids using `sin` and `cos` outside [-π, π],
    // where WGSL gives no accuracy bound.
    let s = f32(lane) / 512.0 - 1.0;
    let direction = vec2f(1.0 - s * s, 2.0 * s) / (1.0 + s * s);
    let size = f32(lane + 1u) / 1024.0;
    return select(size, -size, (lane & 1u) == 1u) * direction;
}

fn push_lane_vector(lane: u32) {
    atomicMax(&longest[0], pack_magnitude_ordered_vec2f(lane_push(lane), 16u, 16u));
}

@buffer(longest, 1u, 0u)
@expects(true)
@setup(push_lane_vector)
fn test_magnitude_ordered_atomic_max_keeps_longest(lane: u32) -> bool {
    let winner = unpack_magnitude_ordered_vec2f(atomicLoad(&longest[0]), 16u, 16u);
    return near_vec2f(winner, lane_push(WORKGROUP_SIZE - 1u), 0.0001);
}
