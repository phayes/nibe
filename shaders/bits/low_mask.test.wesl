// Generated from src/shaders/bits/low_mask.test.wesl.j2. Do not edit.
import nibe_gpu::bits::mask::low_mask_u32;

import nibe_gpu::bits::mask::low_mask_vec2u;

import nibe_gpu::bits::mask::low_mask_vec3u;

import nibe_gpu::bits::mask::low_mask_vec4u;

@expects(0x00000000u)
fn test_low_mask_zero_u32() -> u32 {
    return low_mask_u32(0u);
}

@expects(0x00000001u)
fn test_low_mask_one_u32() -> u32 {
    return low_mask_u32(1u);
}

@expects(0x0000000Fu)
fn test_low_mask_four_u32() -> u32 {
    return low_mask_u32(4u);
}

@expects(0x0000FFFFu)
fn test_low_mask_sixteen_u32() -> u32 {
    return low_mask_u32(16u);
}

@expects(0x7FFFFFFFu)
fn test_low_mask_thirty_one_u32() -> u32 {
    return low_mask_u32(31u);
}

@expects(0xFFFFFFFFu)
fn test_low_mask_thirty_two_u32() -> u32 {
    return low_mask_u32(32u);
}

@expects(0xFFFFFFFFu)
fn test_low_mask_thirty_three_saturates_u32() -> u32 {
    return low_mask_u32(33u);
}

@expects(0xFFFFFFFFu)
fn test_low_mask_u32_max_saturates_u32() -> u32 {
    return low_mask_u32(0xFFFFFFFFu);
}

@expects(vec2u(0xFFFFFFFFu, 0x00000000u))
fn test_low_mask_per_lane_vec2u() -> vec2u {
    return low_mask_vec2u(vec2u(32u, 0u));
}

@expects(vec3u(0xFFFFFFFFu, 0x00000000u, 0x7FFFFFFFu))
fn test_low_mask_per_lane_vec3u() -> vec3u {
    return low_mask_vec3u(vec3u(32u, 0u, 31u));
}

@expects(vec4u(0xFFFFFFFFu, 0x00000000u, 0x7FFFFFFFu, 0x00000001u))
fn test_low_mask_per_lane_vec4u() -> vec4u {
    return low_mask_vec4u(vec4u(32u, 0u, 31u, 1u));
}
