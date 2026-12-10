// Generated from src/shaders/bits/swap_bytes.test.wesl.j2. Do not edit.
import nibe_gpu::bits::field::swap_bytes_u32;

import nibe_gpu::bits::field::swap_bytes_vec2u;

import nibe_gpu::bits::field::swap_bytes_vec3u;

import nibe_gpu::bits::field::swap_bytes_vec4u;

@expects(0x00000000u)
fn test_swap_bytes_zero_u32() -> u32 {
    return swap_bytes_u32(0x00000000u);
}

@expects(0xFFFFFFFFu)
fn test_swap_bytes_all_ones_u32() -> u32 {
    return swap_bytes_u32(0xFFFFFFFFu);
}

@expects(0x01000000u)
fn test_swap_bytes_lowest_bit_u32() -> u32 {
    return swap_bytes_u32(0x00000001u);
}

@expects(0x00000080u)
fn test_swap_bytes_highest_bit_u32() -> u32 {
    return swap_bytes_u32(0x80000000u);
}

@expects(0xFF000000u)
fn test_swap_bytes_byte_0_u32() -> u32 {
    return swap_bytes_u32(0x000000FFu);
}

@expects(0x00FF0000u)
fn test_swap_bytes_byte_1_u32() -> u32 {
    return swap_bytes_u32(0x0000FF00u);
}

@expects(0x0000FF00u)
fn test_swap_bytes_byte_2_u32() -> u32 {
    return swap_bytes_u32(0x00FF0000u);
}

@expects(0x000000FFu)
fn test_swap_bytes_byte_3_u32() -> u32 {
    return swap_bytes_u32(0xFF000000u);
}

@expects(0x78563412u)
fn test_swap_bytes_distinct_bytes_u32() -> u32 {
    return swap_bytes_u32(0x12345678u);
}

@expects(0xD4C3B2A1u)
fn test_swap_bytes_distinct_high_bytes_u32() -> u32 {
    return swap_bytes_u32(0xA1B2C3D4u);
}

@expects(vec2u(0x78563412u, 0x00000080u))
fn test_swap_bytes_per_lane_vec2u() -> vec2u {
    return swap_bytes_vec2u(vec2u(0x12345678u, 0x80000000u));
}

@expects(vec3u(0x78563412u, 0x00000080u, 0xD4C3B2A1u))
fn test_swap_bytes_per_lane_vec3u() -> vec3u {
    return swap_bytes_vec3u(vec3u(0x12345678u, 0x80000000u, 0xA1B2C3D4u));
}

@expects(vec4u(0x78563412u, 0x00000080u, 0xD4C3B2A1u, 0x00FF0000u))
fn test_swap_bytes_per_lane_vec4u() -> vec4u {
    return swap_bytes_vec4u(vec4u(0x12345678u, 0x80000000u, 0xA1B2C3D4u, 0x0000FF00u));
}
