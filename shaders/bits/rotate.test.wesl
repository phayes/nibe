// Generated from src/shaders/bits/rotate.test.wesl.j2. Do not edit.
import nibe_gpu::bits::mask::rotate_left_u32;
import nibe_gpu::bits::mask::rotate_right_u32;

import nibe_gpu::bits::mask::rotate_left_vec2u;
import nibe_gpu::bits::mask::rotate_right_vec2u;

import nibe_gpu::bits::mask::rotate_left_vec3u;
import nibe_gpu::bits::mask::rotate_right_vec3u;

import nibe_gpu::bits::mask::rotate_left_vec4u;
import nibe_gpu::bits::mask::rotate_right_vec4u;

@expects(0x80000001u)
fn test_rotate_left_80000001_by_0_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 0u);
}

@expects(0x80000001u)
fn test_rotate_right_80000001_by_0_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 0u);
}

@expects(0x00000003u)
fn test_rotate_left_80000001_by_1_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 1u);
}

@expects(0xC0000000u)
fn test_rotate_right_80000001_by_1_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 1u);
}

@expects(0x00000018u)
fn test_rotate_left_80000001_by_4_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 4u);
}

@expects(0x18000000u)
fn test_rotate_right_80000001_by_4_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 4u);
}

@expects(0xC0000000u)
fn test_rotate_left_80000001_by_31_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 31u);
}

@expects(0x00000003u)
fn test_rotate_right_80000001_by_31_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 31u);
}

@expects(0x80000001u)
fn test_rotate_left_80000001_by_32_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 32u);
}

@expects(0x80000001u)
fn test_rotate_right_80000001_by_32_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 32u);
}

@expects(0x00000003u)
fn test_rotate_left_80000001_by_33_u32() -> u32 {
    return rotate_left_u32(0x80000001u, 33u);
}

@expects(0xC0000000u)
fn test_rotate_right_80000001_by_33_u32() -> u32 {
    return rotate_right_u32(0x80000001u, 33u);
}

@expects(0x12345678u)
fn test_rotate_left_12345678_by_0_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 0u);
}

@expects(0x12345678u)
fn test_rotate_right_12345678_by_0_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 0u);
}

@expects(0x2468ACF0u)
fn test_rotate_left_12345678_by_1_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 1u);
}

@expects(0x091A2B3Cu)
fn test_rotate_right_12345678_by_1_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 1u);
}

@expects(0x23456781u)
fn test_rotate_left_12345678_by_4_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 4u);
}

@expects(0x81234567u)
fn test_rotate_right_12345678_by_4_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 4u);
}

@expects(0x091A2B3Cu)
fn test_rotate_left_12345678_by_31_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 31u);
}

@expects(0x2468ACF0u)
fn test_rotate_right_12345678_by_31_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 31u);
}

@expects(0x12345678u)
fn test_rotate_left_12345678_by_32_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 32u);
}

@expects(0x12345678u)
fn test_rotate_right_12345678_by_32_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 32u);
}

@expects(0x2468ACF0u)
fn test_rotate_left_12345678_by_33_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 33u);
}

@expects(0x091A2B3Cu)
fn test_rotate_right_12345678_by_33_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 33u);
}

@expects(0x091A2B3Cu)
fn test_rotate_left_12345678_by_63_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 63u);
}

@expects(0x2468ACF0u)
fn test_rotate_right_12345678_by_63_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 63u);
}

@expects(0x091A2B3Cu)
fn test_rotate_left_12345678_by_0xffffffff_u32() -> u32 {
    return rotate_left_u32(0x12345678u, 0xFFFFFFFFu);
}

@expects(0x2468ACF0u)
fn test_rotate_right_12345678_by_0xffffffff_u32() -> u32 {
    return rotate_right_u32(0x12345678u, 0xFFFFFFFFu);
}

@expects(vec2u(0x23456781u, 0x00000003u))
fn test_rotate_left_per_lane_vec2u() -> vec2u {
    return rotate_left_vec2u(vec2u(0x12345678u, 0x80000001u), vec2u(4u, 1u));
}

@expects(vec2u(0x81234567u, 0xC0000000u))
fn test_rotate_right_per_lane_vec2u() -> vec2u {
    return rotate_right_vec2u(vec2u(0x12345678u, 0x80000001u), vec2u(4u, 1u));
}

@expects(vec3u(0x23456781u, 0x00000003u, 0x12345678u))
fn test_rotate_left_per_lane_vec3u() -> vec3u {
    return rotate_left_vec3u(vec3u(0x12345678u, 0x80000001u, 0x12345678u), vec3u(4u, 1u, 32u));
}

@expects(vec3u(0x81234567u, 0xC0000000u, 0x12345678u))
fn test_rotate_right_per_lane_vec3u() -> vec3u {
    return rotate_right_vec3u(vec3u(0x12345678u, 0x80000001u, 0x12345678u), vec3u(4u, 1u, 32u));
}

@expects(vec4u(0x23456781u, 0x00000003u, 0x12345678u, 0xC0000000u))
fn test_rotate_left_per_lane_vec4u() -> vec4u {
    return rotate_left_vec4u(
            vec4u(0x12345678u, 0x80000001u, 0x12345678u, 0x80000001u),
            vec4u(4u, 1u, 32u, 31u),
        );
}

@expects(vec4u(0x81234567u, 0xC0000000u, 0x12345678u, 0x00000003u))
fn test_rotate_right_per_lane_vec4u() -> vec4u {
    return rotate_right_vec4u(
            vec4u(0x12345678u, 0x80000001u, 0x12345678u, 0x80000001u),
            vec4u(4u, 1u, 32u, 31u),
        );
}
