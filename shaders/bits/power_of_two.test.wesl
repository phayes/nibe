// Generated from src/shaders/bits/power_of_two.test.wesl.j2. Do not edit.
import nibe_gpu::bits::power_of_two::{
    ceil_log2_i32,
    floor_log2_i32,
    is_power_of_two_i32,
    next_power_of_two_i32
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_u32,
    floor_log2_u32,
    is_power_of_two_u32,
    next_power_of_two_u32
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec2i,
    floor_log2_vec2i,
    is_power_of_two_vec2i,
    next_power_of_two_vec2i
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec2u,
    floor_log2_vec2u,
    is_power_of_two_vec2u,
    next_power_of_two_vec2u
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec3i,
    floor_log2_vec3i,
    is_power_of_two_vec3i,
    next_power_of_two_vec3i
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec3u,
    floor_log2_vec3u,
    is_power_of_two_vec3u,
    next_power_of_two_vec3u
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec4i,
    floor_log2_vec4i,
    is_power_of_two_vec4i,
    next_power_of_two_vec4i
};

import nibe_gpu::bits::power_of_two::{
    ceil_log2_vec4u,
    floor_log2_vec4u,
    is_power_of_two_vec4u,
    next_power_of_two_vec4u
};

@expects(false)
fn test_is_power_of_two_0_i32() -> bool {
    return is_power_of_two_i32(0i);
}

@expects(1i)
fn test_next_power_of_two_0_i32() -> i32 {
    return next_power_of_two_i32(0i);
}

@expects(true)
fn test_is_power_of_two_1_i32() -> bool {
    return is_power_of_two_i32(1i);
}

@expects(1i)
fn test_next_power_of_two_1_i32() -> i32 {
    return next_power_of_two_i32(1i);
}

@expects(0i)
fn test_floor_log2_1_i32() -> i32 {
    return floor_log2_i32(1i);
}

@expects(0i)
fn test_ceil_log2_1_i32() -> i32 {
    return ceil_log2_i32(1i);
}

@expects(true)
fn test_is_power_of_two_2_i32() -> bool {
    return is_power_of_two_i32(2i);
}

@expects(2i)
fn test_next_power_of_two_2_i32() -> i32 {
    return next_power_of_two_i32(2i);
}

@expects(1i)
fn test_floor_log2_2_i32() -> i32 {
    return floor_log2_i32(2i);
}

@expects(1i)
fn test_ceil_log2_2_i32() -> i32 {
    return ceil_log2_i32(2i);
}

@expects(false)
fn test_is_power_of_two_3_i32() -> bool {
    return is_power_of_two_i32(3i);
}

@expects(4i)
fn test_next_power_of_two_3_i32() -> i32 {
    return next_power_of_two_i32(3i);
}

@expects(1i)
fn test_floor_log2_3_i32() -> i32 {
    return floor_log2_i32(3i);
}

@expects(2i)
fn test_ceil_log2_3_i32() -> i32 {
    return ceil_log2_i32(3i);
}

@expects(true)
fn test_is_power_of_two_4_i32() -> bool {
    return is_power_of_two_i32(4i);
}

@expects(4i)
fn test_next_power_of_two_4_i32() -> i32 {
    return next_power_of_two_i32(4i);
}

@expects(2i)
fn test_floor_log2_4_i32() -> i32 {
    return floor_log2_i32(4i);
}

@expects(2i)
fn test_ceil_log2_4_i32() -> i32 {
    return ceil_log2_i32(4i);
}

@expects(false)
fn test_is_power_of_two_5_i32() -> bool {
    return is_power_of_two_i32(5i);
}

@expects(8i)
fn test_next_power_of_two_5_i32() -> i32 {
    return next_power_of_two_i32(5i);
}

@expects(2i)
fn test_floor_log2_5_i32() -> i32 {
    return floor_log2_i32(5i);
}

@expects(3i)
fn test_ceil_log2_5_i32() -> i32 {
    return ceil_log2_i32(5i);
}

@expects(false)
fn test_is_power_of_two_255_i32() -> bool {
    return is_power_of_two_i32(255i);
}

@expects(256i)
fn test_next_power_of_two_255_i32() -> i32 {
    return next_power_of_two_i32(255i);
}

@expects(7i)
fn test_floor_log2_255_i32() -> i32 {
    return floor_log2_i32(255i);
}

@expects(8i)
fn test_ceil_log2_255_i32() -> i32 {
    return ceil_log2_i32(255i);
}

@expects(true)
fn test_is_power_of_two_256_i32() -> bool {
    return is_power_of_two_i32(256i);
}

@expects(256i)
fn test_next_power_of_two_256_i32() -> i32 {
    return next_power_of_two_i32(256i);
}

@expects(8i)
fn test_floor_log2_256_i32() -> i32 {
    return floor_log2_i32(256i);
}

@expects(8i)
fn test_ceil_log2_256_i32() -> i32 {
    return ceil_log2_i32(256i);
}

@expects(false)
fn test_is_power_of_two_257_i32() -> bool {
    return is_power_of_two_i32(257i);
}

@expects(512i)
fn test_next_power_of_two_257_i32() -> i32 {
    return next_power_of_two_i32(257i);
}

@expects(8i)
fn test_floor_log2_257_i32() -> i32 {
    return floor_log2_i32(257i);
}

@expects(9i)
fn test_ceil_log2_257_i32() -> i32 {
    return ceil_log2_i32(257i);
}

@expects(false)
fn test_is_power_of_two_65535_i32() -> bool {
    return is_power_of_two_i32(65535i);
}

@expects(65536i)
fn test_next_power_of_two_65535_i32() -> i32 {
    return next_power_of_two_i32(65535i);
}

@expects(15i)
fn test_floor_log2_65535_i32() -> i32 {
    return floor_log2_i32(65535i);
}

@expects(16i)
fn test_ceil_log2_65535_i32() -> i32 {
    return ceil_log2_i32(65535i);
}

@expects(true)
fn test_is_power_of_two_65536_i32() -> bool {
    return is_power_of_two_i32(65536i);
}

@expects(65536i)
fn test_next_power_of_two_65536_i32() -> i32 {
    return next_power_of_two_i32(65536i);
}

@expects(16i)
fn test_floor_log2_65536_i32() -> i32 {
    return floor_log2_i32(65536i);
}

@expects(16i)
fn test_ceil_log2_65536_i32() -> i32 {
    return ceil_log2_i32(65536i);
}

@expects(false)
fn test_is_power_of_two_65537_i32() -> bool {
    return is_power_of_two_i32(65537i);
}

@expects(131072i)
fn test_next_power_of_two_65537_i32() -> i32 {
    return next_power_of_two_i32(65537i);
}

@expects(16i)
fn test_floor_log2_65537_i32() -> i32 {
    return floor_log2_i32(65537i);
}

@expects(17i)
fn test_ceil_log2_65537_i32() -> i32 {
    return ceil_log2_i32(65537i);
}

@expects(false)
fn test_is_power_of_two_1073741823_i32() -> bool {
    return is_power_of_two_i32(1073741823i);
}

@expects(1073741824i)
fn test_next_power_of_two_1073741823_i32() -> i32 {
    return next_power_of_two_i32(1073741823i);
}

@expects(29i)
fn test_floor_log2_1073741823_i32() -> i32 {
    return floor_log2_i32(1073741823i);
}

@expects(30i)
fn test_ceil_log2_1073741823_i32() -> i32 {
    return ceil_log2_i32(1073741823i);
}

@expects(true)
fn test_is_power_of_two_1073741824_i32() -> bool {
    return is_power_of_two_i32(1073741824i);
}

@expects(1073741824i)
fn test_next_power_of_two_1073741824_i32() -> i32 {
    return next_power_of_two_i32(1073741824i);
}

@expects(30i)
fn test_floor_log2_1073741824_i32() -> i32 {
    return floor_log2_i32(1073741824i);
}

@expects(30i)
fn test_ceil_log2_1073741824_i32() -> i32 {
    return ceil_log2_i32(1073741824i);
}

@expects(false)
fn test_is_power_of_two_1073741825_i32() -> bool {
    return is_power_of_two_i32(1073741825i);
}

@expects(0i)
fn test_next_power_of_two_1073741825_i32() -> i32 {
    return next_power_of_two_i32(1073741825i);
}

@expects(30i)
fn test_floor_log2_1073741825_i32() -> i32 {
    return floor_log2_i32(1073741825i);
}

@expects(31i)
fn test_ceil_log2_1073741825_i32() -> i32 {
    return ceil_log2_i32(1073741825i);
}

@expects(false)
fn test_is_power_of_two_2147483647_i32() -> bool {
    return is_power_of_two_i32(2147483647i);
}

@expects(0i)
fn test_next_power_of_two_2147483647_i32() -> i32 {
    return next_power_of_two_i32(2147483647i);
}

@expects(30i)
fn test_floor_log2_2147483647_i32() -> i32 {
    return floor_log2_i32(2147483647i);
}

@expects(31i)
fn test_ceil_log2_2147483647_i32() -> i32 {
    return ceil_log2_i32(2147483647i);
}

@expects(false)
fn test_is_power_of_two_minus_1_i32() -> bool {
    return is_power_of_two_i32(-1i);
}

@expects(1i)
fn test_next_power_of_two_minus_1_i32() -> i32 {
    return next_power_of_two_i32(-1i);
}

@expects(false)
fn test_is_power_of_two_minus_3_i32() -> bool {
    return is_power_of_two_i32(-3i);
}

@expects(1i)
fn test_next_power_of_two_minus_3_i32() -> i32 {
    return next_power_of_two_i32(-3i);
}

@expects(false)
fn test_is_power_of_two_minus_4_i32() -> bool {
    return is_power_of_two_i32(-4i);
}

@expects(1i)
fn test_next_power_of_two_minus_4_i32() -> i32 {
    return next_power_of_two_i32(-4i);
}

@expects(false)
fn test_is_power_of_two_minus_1073741824_i32() -> bool {
    return is_power_of_two_i32(-1073741824i);
}

@expects(1i)
fn test_next_power_of_two_minus_1073741824_i32() -> i32 {
    return next_power_of_two_i32(-1073741824i);
}

@expects(false)
fn test_is_power_of_two_minus_2147483648_i32() -> bool {
    return is_power_of_two_i32((-2147483647i - 1i));
}

@expects(1i)
fn test_next_power_of_two_minus_2147483648_i32() -> i32 {
    return next_power_of_two_i32((-2147483647i - 1i));
}

@expects(false)
fn test_is_power_of_two_0_u32() -> bool {
    return is_power_of_two_u32(0u);
}

@expects(1u)
fn test_next_power_of_two_0_u32() -> u32 {
    return next_power_of_two_u32(0u);
}

@expects(true)
fn test_is_power_of_two_1_u32() -> bool {
    return is_power_of_two_u32(1u);
}

@expects(1u)
fn test_next_power_of_two_1_u32() -> u32 {
    return next_power_of_two_u32(1u);
}

@expects(0u)
fn test_floor_log2_1_u32() -> u32 {
    return floor_log2_u32(1u);
}

@expects(0u)
fn test_ceil_log2_1_u32() -> u32 {
    return ceil_log2_u32(1u);
}

@expects(true)
fn test_is_power_of_two_2_u32() -> bool {
    return is_power_of_two_u32(2u);
}

@expects(2u)
fn test_next_power_of_two_2_u32() -> u32 {
    return next_power_of_two_u32(2u);
}

@expects(1u)
fn test_floor_log2_2_u32() -> u32 {
    return floor_log2_u32(2u);
}

@expects(1u)
fn test_ceil_log2_2_u32() -> u32 {
    return ceil_log2_u32(2u);
}

@expects(false)
fn test_is_power_of_two_3_u32() -> bool {
    return is_power_of_two_u32(3u);
}

@expects(4u)
fn test_next_power_of_two_3_u32() -> u32 {
    return next_power_of_two_u32(3u);
}

@expects(1u)
fn test_floor_log2_3_u32() -> u32 {
    return floor_log2_u32(3u);
}

@expects(2u)
fn test_ceil_log2_3_u32() -> u32 {
    return ceil_log2_u32(3u);
}

@expects(true)
fn test_is_power_of_two_4_u32() -> bool {
    return is_power_of_two_u32(4u);
}

@expects(4u)
fn test_next_power_of_two_4_u32() -> u32 {
    return next_power_of_two_u32(4u);
}

@expects(2u)
fn test_floor_log2_4_u32() -> u32 {
    return floor_log2_u32(4u);
}

@expects(2u)
fn test_ceil_log2_4_u32() -> u32 {
    return ceil_log2_u32(4u);
}

@expects(false)
fn test_is_power_of_two_5_u32() -> bool {
    return is_power_of_two_u32(5u);
}

@expects(8u)
fn test_next_power_of_two_5_u32() -> u32 {
    return next_power_of_two_u32(5u);
}

@expects(2u)
fn test_floor_log2_5_u32() -> u32 {
    return floor_log2_u32(5u);
}

@expects(3u)
fn test_ceil_log2_5_u32() -> u32 {
    return ceil_log2_u32(5u);
}

@expects(false)
fn test_is_power_of_two_255_u32() -> bool {
    return is_power_of_two_u32(255u);
}

@expects(256u)
fn test_next_power_of_two_255_u32() -> u32 {
    return next_power_of_two_u32(255u);
}

@expects(7u)
fn test_floor_log2_255_u32() -> u32 {
    return floor_log2_u32(255u);
}

@expects(8u)
fn test_ceil_log2_255_u32() -> u32 {
    return ceil_log2_u32(255u);
}

@expects(true)
fn test_is_power_of_two_256_u32() -> bool {
    return is_power_of_two_u32(256u);
}

@expects(256u)
fn test_next_power_of_two_256_u32() -> u32 {
    return next_power_of_two_u32(256u);
}

@expects(8u)
fn test_floor_log2_256_u32() -> u32 {
    return floor_log2_u32(256u);
}

@expects(8u)
fn test_ceil_log2_256_u32() -> u32 {
    return ceil_log2_u32(256u);
}

@expects(false)
fn test_is_power_of_two_257_u32() -> bool {
    return is_power_of_two_u32(257u);
}

@expects(512u)
fn test_next_power_of_two_257_u32() -> u32 {
    return next_power_of_two_u32(257u);
}

@expects(8u)
fn test_floor_log2_257_u32() -> u32 {
    return floor_log2_u32(257u);
}

@expects(9u)
fn test_ceil_log2_257_u32() -> u32 {
    return ceil_log2_u32(257u);
}

@expects(false)
fn test_is_power_of_two_65535_u32() -> bool {
    return is_power_of_two_u32(65535u);
}

@expects(65536u)
fn test_next_power_of_two_65535_u32() -> u32 {
    return next_power_of_two_u32(65535u);
}

@expects(15u)
fn test_floor_log2_65535_u32() -> u32 {
    return floor_log2_u32(65535u);
}

@expects(16u)
fn test_ceil_log2_65535_u32() -> u32 {
    return ceil_log2_u32(65535u);
}

@expects(true)
fn test_is_power_of_two_65536_u32() -> bool {
    return is_power_of_two_u32(65536u);
}

@expects(65536u)
fn test_next_power_of_two_65536_u32() -> u32 {
    return next_power_of_two_u32(65536u);
}

@expects(16u)
fn test_floor_log2_65536_u32() -> u32 {
    return floor_log2_u32(65536u);
}

@expects(16u)
fn test_ceil_log2_65536_u32() -> u32 {
    return ceil_log2_u32(65536u);
}

@expects(false)
fn test_is_power_of_two_65537_u32() -> bool {
    return is_power_of_two_u32(65537u);
}

@expects(131072u)
fn test_next_power_of_two_65537_u32() -> u32 {
    return next_power_of_two_u32(65537u);
}

@expects(16u)
fn test_floor_log2_65537_u32() -> u32 {
    return floor_log2_u32(65537u);
}

@expects(17u)
fn test_ceil_log2_65537_u32() -> u32 {
    return ceil_log2_u32(65537u);
}

@expects(false)
fn test_is_power_of_two_1073741823_u32() -> bool {
    return is_power_of_two_u32(1073741823u);
}

@expects(1073741824u)
fn test_next_power_of_two_1073741823_u32() -> u32 {
    return next_power_of_two_u32(1073741823u);
}

@expects(29u)
fn test_floor_log2_1073741823_u32() -> u32 {
    return floor_log2_u32(1073741823u);
}

@expects(30u)
fn test_ceil_log2_1073741823_u32() -> u32 {
    return ceil_log2_u32(1073741823u);
}

@expects(true)
fn test_is_power_of_two_1073741824_u32() -> bool {
    return is_power_of_two_u32(1073741824u);
}

@expects(1073741824u)
fn test_next_power_of_two_1073741824_u32() -> u32 {
    return next_power_of_two_u32(1073741824u);
}

@expects(30u)
fn test_floor_log2_1073741824_u32() -> u32 {
    return floor_log2_u32(1073741824u);
}

@expects(30u)
fn test_ceil_log2_1073741824_u32() -> u32 {
    return ceil_log2_u32(1073741824u);
}

@expects(false)
fn test_is_power_of_two_1073741825_u32() -> bool {
    return is_power_of_two_u32(1073741825u);
}

@expects(2147483648u)
fn test_next_power_of_two_1073741825_u32() -> u32 {
    return next_power_of_two_u32(1073741825u);
}

@expects(30u)
fn test_floor_log2_1073741825_u32() -> u32 {
    return floor_log2_u32(1073741825u);
}

@expects(31u)
fn test_ceil_log2_1073741825_u32() -> u32 {
    return ceil_log2_u32(1073741825u);
}

@expects(false)
fn test_is_power_of_two_2147483647_u32() -> bool {
    return is_power_of_two_u32(2147483647u);
}

@expects(2147483648u)
fn test_next_power_of_two_2147483647_u32() -> u32 {
    return next_power_of_two_u32(2147483647u);
}

@expects(30u)
fn test_floor_log2_2147483647_u32() -> u32 {
    return floor_log2_u32(2147483647u);
}

@expects(31u)
fn test_ceil_log2_2147483647_u32() -> u32 {
    return ceil_log2_u32(2147483647u);
}

@expects(true)
fn test_is_power_of_two_2147483648_u32() -> bool {
    return is_power_of_two_u32(2147483648u);
}

@expects(2147483648u)
fn test_next_power_of_two_2147483648_u32() -> u32 {
    return next_power_of_two_u32(2147483648u);
}

@expects(31u)
fn test_floor_log2_2147483648_u32() -> u32 {
    return floor_log2_u32(2147483648u);
}

@expects(31u)
fn test_ceil_log2_2147483648_u32() -> u32 {
    return ceil_log2_u32(2147483648u);
}

@expects(false)
fn test_is_power_of_two_2147483649_u32() -> bool {
    return is_power_of_two_u32(2147483649u);
}

@expects(0u)
fn test_next_power_of_two_2147483649_u32() -> u32 {
    return next_power_of_two_u32(2147483649u);
}

@expects(31u)
fn test_floor_log2_2147483649_u32() -> u32 {
    return floor_log2_u32(2147483649u);
}

@expects(32u)
fn test_ceil_log2_2147483649_u32() -> u32 {
    return ceil_log2_u32(2147483649u);
}

@expects(false)
fn test_is_power_of_two_4294967295_u32() -> bool {
    return is_power_of_two_u32(4294967295u);
}

@expects(0u)
fn test_next_power_of_two_4294967295_u32() -> u32 {
    return next_power_of_two_u32(4294967295u);
}

@expects(31u)
fn test_floor_log2_4294967295_u32() -> u32 {
    return floor_log2_u32(4294967295u);
}

@expects(32u)
fn test_ceil_log2_4294967295_u32() -> u32 {
    return ceil_log2_u32(4294967295u);
}

@expects(vec2<bool>(true, false))
fn test_is_power_of_two_each_component_vec2i() -> vec2<bool> {
    return is_power_of_two_vec2i(vec2i(1073741824i, -4i));
}

@expects(vec2i(0i, 8i))
fn test_next_power_of_two_each_component_vec2i() -> vec2i {
    return next_power_of_two_vec2i(vec2i(1073741825i, 5i));
}

@expects(vec2i(30i, 2i))
fn test_floor_log2_each_component_vec2i() -> vec2i {
    return floor_log2_vec2i(vec2i(1073741825i, 5i));
}

@expects(vec2i(31i, 3i))
fn test_ceil_log2_each_component_vec2i() -> vec2i {
    return ceil_log2_vec2i(vec2i(1073741825i, 5i));
}

@expects(vec2<bool>(true, false))
fn test_is_power_of_two_each_component_vec2u() -> vec2<bool> {
    return is_power_of_two_vec2u(vec2u(2147483648u, 6u));
}

@expects(vec2u(0u, 8u))
fn test_next_power_of_two_each_component_vec2u() -> vec2u {
    return next_power_of_two_vec2u(vec2u(2147483649u, 5u));
}

@expects(vec2u(31u, 2u))
fn test_floor_log2_each_component_vec2u() -> vec2u {
    return floor_log2_vec2u(vec2u(2147483649u, 5u));
}

@expects(vec2u(32u, 3u))
fn test_ceil_log2_each_component_vec2u() -> vec2u {
    return ceil_log2_vec2u(vec2u(2147483649u, 5u));
}

@expects(vec3<bool>(true, false, false))
fn test_is_power_of_two_each_component_vec3i() -> vec3<bool> {
    return is_power_of_two_vec3i(vec3i(1073741824i, -4i, 0i));
}

@expects(vec3i(0i, 8i, 1i))
fn test_next_power_of_two_each_component_vec3i() -> vec3i {
    return next_power_of_two_vec3i(vec3i(1073741825i, 5i, -3i));
}

@expects(vec3i(30i, 2i, 0i))
fn test_floor_log2_each_component_vec3i() -> vec3i {
    return floor_log2_vec3i(vec3i(1073741825i, 5i, 1i));
}

@expects(vec3i(31i, 3i, 0i))
fn test_ceil_log2_each_component_vec3i() -> vec3i {
    return ceil_log2_vec3i(vec3i(1073741825i, 5i, 1i));
}

@expects(vec3<bool>(true, false, false))
fn test_is_power_of_two_each_component_vec3u() -> vec3<bool> {
    return is_power_of_two_vec3u(vec3u(2147483648u, 6u, 0u));
}

@expects(vec3u(0u, 8u, 1u))
fn test_next_power_of_two_each_component_vec3u() -> vec3u {
    return next_power_of_two_vec3u(vec3u(2147483649u, 5u, 0u));
}

@expects(vec3u(31u, 2u, 0u))
fn test_floor_log2_each_component_vec3u() -> vec3u {
    return floor_log2_vec3u(vec3u(2147483649u, 5u, 1u));
}

@expects(vec3u(32u, 3u, 0u))
fn test_ceil_log2_each_component_vec3u() -> vec3u {
    return ceil_log2_vec3u(vec3u(2147483649u, 5u, 1u));
}

@expects(vec4<bool>(true, false, false, false))
fn test_is_power_of_two_each_component_vec4i() -> vec4<bool> {
    return is_power_of_two_vec4i(vec4i(1073741824i, -4i, 0i, (-2147483647i - 1i)));
}

@expects(vec4i(0i, 8i, 1i, 256i))
fn test_next_power_of_two_each_component_vec4i() -> vec4i {
    return next_power_of_two_vec4i(vec4i(1073741825i, 5i, -3i, 256i));
}

@expects(vec4i(30i, 2i, 0i, 30i))
fn test_floor_log2_each_component_vec4i() -> vec4i {
    return floor_log2_vec4i(vec4i(1073741825i, 5i, 1i, 2147483647i));
}

@expects(vec4i(31i, 3i, 0i, 31i))
fn test_ceil_log2_each_component_vec4i() -> vec4i {
    return ceil_log2_vec4i(vec4i(1073741825i, 5i, 1i, 2147483647i));
}

@expects(vec4<bool>(true, false, false, false))
fn test_is_power_of_two_each_component_vec4u() -> vec4<bool> {
    return is_power_of_two_vec4u(vec4u(2147483648u, 6u, 0u, 4294967295u));
}

@expects(vec4u(0u, 8u, 1u, 256u))
fn test_next_power_of_two_each_component_vec4u() -> vec4u {
    return next_power_of_two_vec4u(vec4u(2147483649u, 5u, 0u, 256u));
}

@expects(vec4u(31u, 2u, 0u, 8u))
fn test_floor_log2_each_component_vec4u() -> vec4u {
    return floor_log2_vec4u(vec4u(2147483649u, 5u, 1u, 256u));
}

@expects(vec4u(32u, 3u, 0u, 8u))
fn test_ceil_log2_each_component_vec4u() -> vec4u {
    return ceil_log2_vec4u(vec4u(2147483649u, 5u, 1u, 256u));
}
