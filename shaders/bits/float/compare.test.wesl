// Generated from src/shaders/bits/float/compare.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::compare::same_value_bits_u32;

import nibe_gpu::bits::float::compare::same_value_bits_vec2u;

import nibe_gpu::bits::float::compare::same_value_bits_vec3u;

import nibe_gpu::bits::float::compare::same_value_bits_vec4u;

// Each case lists two encodings and whether they hold the same `f32` value.
// The bits never pass through `f32`, so every case is exact. Each pair is also
// checked with its arguments swapped.

@expects(vec2<bool>(true))
fn test_same_value_bits_positive_zero_and_negative_zero_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000000u, 0x80000000u),
            same_value_bits_u32(0x80000000u, 0x00000000u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_positive_zeros_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000000u, 0x00000000u),
            same_value_bits_u32(0x00000000u, 0x00000000u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_negative_zeros_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x80000000u, 0x80000000u),
            same_value_bits_u32(0x80000000u, 0x80000000u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_normals_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x3f800000u, 0x3f800000u),
            same_value_bits_u32(0x3f800000u, 0x3f800000u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_subnormals_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000001u, 0x00000001u),
            same_value_bits_u32(0x00000001u, 0x00000001u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_infinities_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0xff800000u, 0xff800000u),
            same_value_bits_u32(0xff800000u, 0xff800000u),
        );
}

@expects(vec2<bool>(true))
fn test_same_value_bits_identical_nans_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x7fc00000u, 0x7fc00000u),
            same_value_bits_u32(0x7fc00000u, 0x7fc00000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_one_and_negative_one_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x3f800000u, 0xbf800000u),
            same_value_bits_u32(0xbf800000u, 0x3f800000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_zero_and_one_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000000u, 0x3f800000u),
            same_value_bits_u32(0x3f800000u, 0x00000000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_negative_zero_and_smallest_subnormal_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x80000000u, 0x00000001u),
            same_value_bits_u32(0x00000001u, 0x80000000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_zero_and_negative_smallest_subnormal_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000000u, 0x80000001u),
            same_value_bits_u32(0x80000001u, 0x00000000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_subnormal_and_negated_subnormal_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000001u, 0x80000001u),
            same_value_bits_u32(0x80000001u, 0x00000001u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_distinct_subnormals_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x00000001u, 0x007fffffu),
            same_value_bits_u32(0x007fffffu, 0x00000001u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_adjacent_normals_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x3f800000u, 0x3f800001u),
            same_value_bits_u32(0x3f800001u, 0x3f800000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_infinities_of_opposite_sign_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x7f800000u, 0xff800000u),
            same_value_bits_u32(0xff800000u, 0x7f800000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_distinct_nans_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x7fc00000u, 0x7f800001u),
            same_value_bits_u32(0x7f800001u, 0x7fc00000u),
        );
}

@expects(vec2<bool>(false))
fn test_same_value_bits_nan_and_infinity_u32() -> vec2<bool> {
    return vec2(
            same_value_bits_u32(0x7fc00000u, 0x7f800000u),
            same_value_bits_u32(0x7f800000u, 0x7fc00000u),
        );
}

// Vector cases give each lane a different outcome, so a mask computed from the
// wrong lane or reduced across lanes fails. The second set swaps the outcomes.

@expects(vec2<bool>(true, false))
fn test_same_value_bits_mixed_vec2u() -> vec2<bool> {
    return same_value_bits_vec2u(vec2u(0x00000000u, 0x3f800000u), vec2u(0x80000000u, 0xbf800000u));
}

@expects(vec3<bool>(true, false, true))
fn test_same_value_bits_mixed_vec3u() -> vec3<bool> {
    return same_value_bits_vec3u(
            vec3u(0x00000000u, 0x3f800000u, 0x00000001u),
            vec3u(0x80000000u, 0xbf800000u, 0x00000001u),
        );
}

@expects(vec4<bool>(true, false, true, false))
fn test_same_value_bits_mixed_vec4u() -> vec4<bool> {
    return same_value_bits_vec4u(
            vec4u(0x00000000u, 0x3f800000u, 0x00000001u, 0x40000000u),
            vec4u(0x80000000u, 0xbf800000u, 0x00000001u, 0x00000000u),
        );
}

@expects(vec2<bool>(false, true))
fn test_same_value_bits_rotated_vec2u() -> vec2<bool> {
    return same_value_bits_vec2u(vec2u(0x80000001u, 0x80000000u), vec2u(0x00000000u, 0x00000000u));
}

@expects(vec3<bool>(false, true, false))
fn test_same_value_bits_rotated_vec3u() -> vec3<bool> {
    return same_value_bits_vec3u(
            vec3u(0x80000001u, 0x80000000u, 0x7f800000u),
            vec3u(0x00000000u, 0x00000000u, 0xff800000u),
        );
}

@expects(vec4<bool>(false, true, false, true))
fn test_same_value_bits_rotated_vec4u() -> vec4<bool> {
    return same_value_bits_vec4u(
            vec4u(0x80000001u, 0x80000000u, 0x7f800000u, 0xc0400000u),
            vec4u(0x00000000u, 0x00000000u, 0xff800000u, 0xc0400000u),
        );
}
