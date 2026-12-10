// Generated from src/shaders/bits/parity.test.wesl.j2. Do not edit.
import nibe_gpu::bits::field::parity_u32;

import nibe_gpu::bits::field::parity_vec2u;

import nibe_gpu::bits::field::parity_vec3u;

import nibe_gpu::bits::field::parity_vec4u;

@expects(0u)
fn test_parity_zero_u32() -> u32 {
    return parity_u32(0x00000000u);
}

@expects(0u)
fn test_parity_all_ones_u32() -> u32 {
    return parity_u32(0xFFFFFFFFu);
}

@expects(1u)
fn test_parity_lowest_bit_u32() -> u32 {
    return parity_u32(0x00000001u);
}

@expects(1u)
fn test_parity_second_bit_u32() -> u32 {
    return parity_u32(0x00000002u);
}

@expects(0u)
fn test_parity_two_low_bits_u32() -> u32 {
    return parity_u32(0x00000003u);
}

@expects(1u)
fn test_parity_three_low_bits_u32() -> u32 {
    return parity_u32(0x00000007u);
}

@expects(1u)
fn test_parity_highest_bit_u32() -> u32 {
    return parity_u32(0x80000000u);
}

@expects(0u)
fn test_parity_both_end_bits_u32() -> u32 {
    return parity_u32(0x80000001u);
}

@expects(1u)
fn test_parity_all_but_highest_u32() -> u32 {
    return parity_u32(0x7FFFFFFFu);
}

@expects(1u)
fn test_parity_thirteen_bits_u32() -> u32 {
    return parity_u32(0x12345678u);
}

@expects(0u)
fn test_parity_fourteen_bits_u32() -> u32 {
    return parity_u32(0x12345679u);
}

@expects(vec2u(1u, 0u))
fn test_parity_per_lane_vec2u() -> vec2u {
    return parity_vec2u(vec2u(0x80000000u, 0x00000003u));
}

@expects(vec3u(1u, 0u, 1u))
fn test_parity_per_lane_vec3u() -> vec3u {
    return parity_vec3u(vec3u(0x80000000u, 0x00000003u, 0x12345678u));
}

@expects(vec4u(1u, 0u, 1u, 0u))
fn test_parity_per_lane_vec4u() -> vec4u {
    return parity_vec4u(vec4u(0x80000000u, 0x00000003u, 0x12345678u, 0xFFFFFFFFu));
}
