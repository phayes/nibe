// Generated from src/shaders/bits/reverse_low_bits.test.wesl.j2. Do not edit.
import nibe_gpu::bits::field::reverse_low_bits_u32;

import nibe_gpu::bits::field::reverse_low_bits_vec2u;

import nibe_gpu::bits::field::reverse_low_bits_vec3u;

import nibe_gpu::bits::field::reverse_low_bits_vec4u;

@expects(0x9ABCDEF1u)
fn test_reverse_low_bits_9abcdef1_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 0u);
}

@expects(0x9ABCDEF1u)
fn test_reverse_low_bits_9abcdef1_count_1_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 1u);
}

@expects(0x9ABCDEF2u)
fn test_reverse_low_bits_9abcdef1_count_2_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 2u);
}

@expects(0x9ABCDEF4u)
fn test_reverse_low_bits_9abcdef1_count_3_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 3u);
}

@expects(0x9ABCDEF8u)
fn test_reverse_low_bits_9abcdef1_count_4_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 4u);
}

@expects(0x9ABCDEF1u)
fn test_reverse_low_bits_9abcdef1_count_5_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 5u);
}

@expects(0x9ABC8F7Bu)
fn test_reverse_low_bits_9abcdef1_count_16_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 16u);
}

@expects(0xC7BD9EACu)
fn test_reverse_low_bits_9abcdef1_count_31_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 31u);
}

@expects(0x8F7B3D59u)
fn test_reverse_low_bits_9abcdef1_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 32u);
}

@expects(0x8F7B3D59u)
fn test_reverse_low_bits_9abcdef1_count_33_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 33u);
}

@expects(0x8F7B3D59u)
fn test_reverse_low_bits_9abcdef1_count_0xffffffff_u32() -> u32 {
    return reverse_low_bits_u32(0x9ABCDEF1u, 0xFFFFFFFFu);
}

@expects(0x12345678u)
fn test_reverse_low_bits_12345678_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 0u);
}

@expects(0x12345671u)
fn test_reverse_low_bits_12345678_count_4_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 4u);
}

@expects(0x1234561Eu)
fn test_reverse_low_bits_12345678_count_8_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 8u);
}

@expects(0x123451E6u)
fn test_reverse_low_bits_12345678_count_12_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 12u);
}

@expects(0x12341E6Au)
fn test_reverse_low_bits_12345678_count_16_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 16u);
}

@expects(0x0F351624u)
fn test_reverse_low_bits_12345678_count_31_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 31u);
}

@expects(0x1E6A2C48u)
fn test_reverse_low_bits_12345678_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0x12345678u, 32u);
}

@expects(0x00000001u)
fn test_reverse_low_bits_00000001_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 0u);
}

@expects(0x00000001u)
fn test_reverse_low_bits_00000001_count_1_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 1u);
}

@expects(0x00000002u)
fn test_reverse_low_bits_00000001_count_2_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 2u);
}

@expects(0x00008000u)
fn test_reverse_low_bits_00000001_count_16_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 16u);
}

@expects(0x40000000u)
fn test_reverse_low_bits_00000001_count_31_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 31u);
}

@expects(0x80000000u)
fn test_reverse_low_bits_00000001_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0x00000001u, 32u);
}

@expects(0x80000000u)
fn test_reverse_low_bits_80000000_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0x80000000u, 0u);
}

@expects(0x80000000u)
fn test_reverse_low_bits_80000000_count_31_u32() -> u32 {
    return reverse_low_bits_u32(0x80000000u, 31u);
}

@expects(0x00000001u)
fn test_reverse_low_bits_80000000_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0x80000000u, 32u);
}

@expects(0x00000001u)
fn test_reverse_low_bits_80000000_count_33_u32() -> u32 {
    return reverse_low_bits_u32(0x80000000u, 33u);
}

@expects(0xFFFFFFFFu)
fn test_reverse_low_bits_ffffffff_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0xFFFFFFFFu, 0u);
}

@expects(0xFFFFFFFFu)
fn test_reverse_low_bits_ffffffff_count_13_u32() -> u32 {
    return reverse_low_bits_u32(0xFFFFFFFFu, 13u);
}

@expects(0xFFFFFFFFu)
fn test_reverse_low_bits_ffffffff_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0xFFFFFFFFu, 32u);
}

@expects(0x00000000u)
fn test_reverse_low_bits_00000000_count_0_u32() -> u32 {
    return reverse_low_bits_u32(0x00000000u, 0u);
}

@expects(0x00000000u)
fn test_reverse_low_bits_00000000_count_13_u32() -> u32 {
    return reverse_low_bits_u32(0x00000000u, 13u);
}

@expects(0x00000000u)
fn test_reverse_low_bits_00000000_count_32_u32() -> u32 {
    return reverse_low_bits_u32(0x00000000u, 32u);
}

@expects(vec2u(0x8F7B3D59u, 0x12345678u))
fn test_reverse_low_bits_per_lane_vec2u() -> vec2u {
    return reverse_low_bits_vec2u(vec2u(0x9ABCDEF1u, 0x12345678u), vec2u(32u, 0u));
}

@expects(vec3u(0x8F7B3D59u, 0x12345678u, 0x40000000u))
fn test_reverse_low_bits_per_lane_vec3u() -> vec3u {
    return reverse_low_bits_vec3u(
            vec3u(0x9ABCDEF1u, 0x12345678u, 0x00000001u),
            vec3u(32u, 0u, 31u),
        );
}

@expects(vec4u(0x8F7B3D59u, 0x12345678u, 0x40000000u, 0x9ABCDEF4u))
fn test_reverse_low_bits_per_lane_vec4u() -> vec4u {
    return reverse_low_bits_vec4u(
            vec4u(0x9ABCDEF1u, 0x12345678u, 0x00000001u, 0x9ABCDEF1u),
            vec4u(32u, 0u, 31u, 3u),
        );
}
