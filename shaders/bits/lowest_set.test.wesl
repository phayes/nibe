// Generated from src/shaders/bits/lowest_set.test.wesl.j2. Do not edit.
import nibe_gpu::bits::field::isolate_lowest_set_u32;
import nibe_gpu::bits::field::clear_lowest_set_u32;

import nibe_gpu::bits::field::isolate_lowest_set_vec2u;
import nibe_gpu::bits::field::clear_lowest_set_vec2u;

import nibe_gpu::bits::field::isolate_lowest_set_vec3u;
import nibe_gpu::bits::field::clear_lowest_set_vec3u;

import nibe_gpu::bits::field::isolate_lowest_set_vec4u;
import nibe_gpu::bits::field::clear_lowest_set_vec4u;

@expects(0x00000000u)
fn test_isolate_lowest_set_zero_u32() -> u32 {
    return isolate_lowest_set_u32(0x00000000u);
}

@expects(0x00000000u)
fn test_clear_lowest_set_zero_u32() -> u32 {
    return clear_lowest_set_u32(0x00000000u);
}

@expects(0x00000001u)
fn test_isolate_lowest_set_all_ones_u32() -> u32 {
    return isolate_lowest_set_u32(0xFFFFFFFFu);
}

@expects(0xFFFFFFFEu)
fn test_clear_lowest_set_all_ones_u32() -> u32 {
    return clear_lowest_set_u32(0xFFFFFFFFu);
}

@expects(0x00000001u)
fn test_isolate_lowest_set_lowest_bit_u32() -> u32 {
    return isolate_lowest_set_u32(0x00000001u);
}

@expects(0x00000000u)
fn test_clear_lowest_set_lowest_bit_u32() -> u32 {
    return clear_lowest_set_u32(0x00000001u);
}

@expects(0x80000000u)
fn test_isolate_lowest_set_highest_bit_u32() -> u32 {
    return isolate_lowest_set_u32(0x80000000u);
}

@expects(0x00000000u)
fn test_clear_lowest_set_highest_bit_u32() -> u32 {
    return clear_lowest_set_u32(0x80000000u);
}

@expects(0x00000001u)
fn test_isolate_lowest_set_both_end_bits_u32() -> u32 {
    return isolate_lowest_set_u32(0x80000001u);
}

@expects(0x80000000u)
fn test_clear_lowest_set_both_end_bits_u32() -> u32 {
    return clear_lowest_set_u32(0x80000001u);
}

@expects(0x00000001u)
fn test_isolate_lowest_set_all_but_highest_u32() -> u32 {
    return isolate_lowest_set_u32(0x7FFFFFFFu);
}

@expects(0x7FFFFFFEu)
fn test_clear_lowest_set_all_but_highest_u32() -> u32 {
    return clear_lowest_set_u32(0x7FFFFFFFu);
}

@expects(0x00002000u)
fn test_isolate_lowest_set_trailing_zeros_u32() -> u32 {
    return isolate_lowest_set_u32(0x00F0A000u);
}

@expects(0x00F08000u)
fn test_clear_lowest_set_trailing_zeros_u32() -> u32 {
    return clear_lowest_set_u32(0x00F0A000u);
}

@expects(0x00000008u)
fn test_isolate_lowest_set_mixed_u32() -> u32 {
    return isolate_lowest_set_u32(0x12345678u);
}

@expects(0x12345670u)
fn test_clear_lowest_set_mixed_u32() -> u32 {
    return clear_lowest_set_u32(0x12345678u);
}

@expects(0x00000008u)
fn test_isolate_lowest_set_small_u32() -> u32 {
    return isolate_lowest_set_u32(0x00000058u);
}

@expects(0x00000050u)
fn test_clear_lowest_set_small_u32() -> u32 {
    return clear_lowest_set_u32(0x00000058u);
}

@expects(vec2u(0x00002000u, 0x80000000u))
fn test_isolate_lowest_set_per_lane_vec2u() -> vec2u {
    return isolate_lowest_set_vec2u(vec2u(0x00F0A000u, 0x80000000u));
}

@expects(vec2u(0x00F08000u, 0x00000000u))
fn test_clear_lowest_set_per_lane_vec2u() -> vec2u {
    return clear_lowest_set_vec2u(vec2u(0x00F0A000u, 0x80000000u));
}

@expects(vec3u(0x00002000u, 0x80000000u, 0x00000001u))
fn test_isolate_lowest_set_per_lane_vec3u() -> vec3u {
    return isolate_lowest_set_vec3u(vec3u(0x00F0A000u, 0x80000000u, 0xFFFFFFFFu));
}

@expects(vec3u(0x00F08000u, 0x00000000u, 0xFFFFFFFEu))
fn test_clear_lowest_set_per_lane_vec3u() -> vec3u {
    return clear_lowest_set_vec3u(vec3u(0x00F0A000u, 0x80000000u, 0xFFFFFFFFu));
}

@expects(vec4u(0x00002000u, 0x80000000u, 0x00000001u, 0x00000008u))
fn test_isolate_lowest_set_per_lane_vec4u() -> vec4u {
    return isolate_lowest_set_vec4u(vec4u(0x00F0A000u, 0x80000000u, 0xFFFFFFFFu, 0x12345678u));
}

@expects(vec4u(0x00F08000u, 0x00000000u, 0xFFFFFFFEu, 0x12345670u))
fn test_clear_lowest_set_per_lane_vec4u() -> vec4u {
    return clear_lowest_set_vec4u(vec4u(0x00F0A000u, 0x80000000u, 0xFFFFFFFFu, 0x12345678u));
}
