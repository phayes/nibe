// Generated from src/shaders/math/integer/abs_diff.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::abs_diff_i32;

import nibe_gpu::math::integer::arith::abs_diff_u32;

import nibe_gpu::math::integer::arith::abs_diff_vec2i;

import nibe_gpu::math::integer::arith::abs_diff_vec2u;

import nibe_gpu::math::integer::arith::abs_diff_vec3i;

import nibe_gpu::math::integer::arith::abs_diff_vec3u;

import nibe_gpu::math::integer::arith::abs_diff_vec4i;

import nibe_gpu::math::integer::arith::abs_diff_vec4u;

@expects(true)
fn test_abs_diff_zeros_i32() -> bool {
    return abs_diff_i32(0i, 0i) == 0u;
}

@expects(true)
fn test_abs_diff_zero_one_i32() -> bool {
    return abs_diff_i32(0i, 1i) == 1u;
}

@expects(true)
fn test_abs_diff_one_zero_i32() -> bool {
    return abs_diff_i32(1i, 0i) == 1u;
}

@expects(true)
fn test_abs_diff_ascending_i32() -> bool {
    return abs_diff_i32(3i, 10i) == 7u;
}

@expects(true)
fn test_abs_diff_descending_i32() -> bool {
    return abs_diff_i32(10i, 3i) == 7u;
}

@expects(true)
fn test_abs_diff_mixed_signs_i32() -> bool {
    return abs_diff_i32(-3i, 4i) == 7u;
}

@expects(true)
fn test_abs_diff_mixed_signs_reversed_i32() -> bool {
    return abs_diff_i32(4i, -3i) == 7u;
}

@expects(true)
fn test_abs_diff_both_negative_i32() -> bool {
    return abs_diff_i32(-10i, -3i) == 7u;
}

@expects(true)
fn test_abs_diff_max_max_i32() -> bool {
    return abs_diff_i32(2147483647i, 2147483647i) == 0u;
}

@expects(true)
fn test_abs_diff_min_min_i32() -> bool {
    return abs_diff_i32((-2147483647i - 1i), (-2147483647i - 1i)) == 0u;
}

@expects(true)
fn test_abs_diff_max_zero_i32() -> bool {
    return abs_diff_i32(2147483647i, 0i) == 2147483647u;
}

@expects(true)
fn test_abs_diff_min_minus_one_i32() -> bool {
    return abs_diff_i32((-2147483647i - 1i), -1i) == 2147483647u;
}

@expects(true)
fn test_abs_diff_min_zero_i32() -> bool {
    return abs_diff_i32((-2147483647i - 1i), 0i) == 2147483648u;
}

@expects(true)
fn test_abs_diff_zero_min_i32() -> bool {
    return abs_diff_i32(0i, (-2147483647i - 1i)) == 2147483648u;
}

@expects(true)
fn test_abs_diff_max_minus_one_i32() -> bool {
    return abs_diff_i32(2147483647i, -1i) == 2147483648u;
}

@expects(true)
fn test_abs_diff_minus_one_max_i32() -> bool {
    return abs_diff_i32(-1i, 2147483647i) == 2147483648u;
}

@expects(true)
fn test_abs_diff_one_min_i32() -> bool {
    return abs_diff_i32(1i, (-2147483647i - 1i)) == 2147483649u;
}

@expects(true)
fn test_abs_diff_min_max_i32() -> bool {
    return abs_diff_i32((-2147483647i - 1i), 2147483647i) == 4294967295u;
}

@expects(true)
fn test_abs_diff_max_min_i32() -> bool {
    return abs_diff_i32(2147483647i, (-2147483647i - 1i)) == 4294967295u;
}

@expects(true)
fn test_abs_diff_zeros_u32() -> bool {
    return abs_diff_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_abs_diff_zero_one_u32() -> bool {
    return abs_diff_u32(0u, 1u) == 1u;
}

@expects(true)
fn test_abs_diff_one_zero_u32() -> bool {
    return abs_diff_u32(1u, 0u) == 1u;
}

@expects(true)
fn test_abs_diff_ascending_u32() -> bool {
    return abs_diff_u32(3u, 10u) == 7u;
}

@expects(true)
fn test_abs_diff_descending_u32() -> bool {
    return abs_diff_u32(10u, 3u) == 7u;
}

@expects(true)
fn test_abs_diff_max_max_u32() -> bool {
    return abs_diff_u32(4294967295u, 4294967295u) == 0u;
}

@expects(true)
fn test_abs_diff_zero_max_u32() -> bool {
    return abs_diff_u32(0u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_abs_diff_max_zero_u32() -> bool {
    return abs_diff_u32(4294967295u, 0u) == 4294967295u;
}

@expects(true)
fn test_abs_diff_one_max_u32() -> bool {
    return abs_diff_u32(1u, 4294967295u) == 4294967294u;
}

@expects(true)
fn test_abs_diff_across_high_bit_u32() -> bool {
    return abs_diff_u32(2147483647u, 2147483648u) == 1u;
}

@expects(vec2<bool>(true))
fn test_abs_diff_zeros_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(0i), vec2i(0i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_zero_one_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(0i), vec2i(1i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_one_zero_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(1i), vec2i(0i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_ascending_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(3i), vec2i(10i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_descending_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(10i), vec2i(3i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_mixed_signs_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(-3i), vec2i(4i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_mixed_signs_reversed_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(4i), vec2i(-3i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_both_negative_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(-10i), vec2i(-3i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_max_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_min_min_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i))) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_zero_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(2147483647i), vec2i(0i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_min_minus_one_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_min_zero_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_zero_min_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(0i), vec2i((-2147483647i - 1i))) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_minus_one_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(2147483647i), vec2i(-1i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_minus_one_max_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(-1i), vec2i(2147483647i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_one_min_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(1i), vec2i((-2147483647i - 1i))) == vec2u(2147483649u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_min_max_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_min_vec2i() -> vec2<bool> {
    return abs_diff_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i))) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_each_component_vec2i() -> vec2<bool> {
    let a = vec2i((-2147483647i - 1i), 4i);
    let b = vec2i(2147483647i, -3i);
    return abs_diff_vec2i(a, b) == vec2u(4294967295u, 7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_zeros_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_zero_one_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(0u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_one_zero_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(1u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_ascending_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(3u), vec2u(10u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_descending_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(10u), vec2u(3u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_max_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_zero_max_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_max_zero_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_one_max_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_across_high_bit_vec2u() -> vec2<bool> {
    return abs_diff_vec2u(vec2u(2147483647u), vec2u(2147483648u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_abs_diff_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(0u, 10u);
    let b = vec2u(4294967295u, 3u);
    return abs_diff_vec2u(a, b) == vec2u(4294967295u, 7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zeros_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(0i), vec3i(0i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zero_one_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(0i), vec3i(1i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_one_zero_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(1i), vec3i(0i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_ascending_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(3i), vec3i(10i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_descending_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(10i), vec3i(3i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_mixed_signs_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(-3i), vec3i(4i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_mixed_signs_reversed_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(4i), vec3i(-3i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_both_negative_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(-10i), vec3i(-3i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_max_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_min_min_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i))) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_zero_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(2147483647i), vec3i(0i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_min_minus_one_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_min_zero_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zero_min_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(0i), vec3i((-2147483647i - 1i))) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_minus_one_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(2147483647i), vec3i(-1i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_minus_one_max_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(-1i), vec3i(2147483647i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_one_min_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(1i), vec3i((-2147483647i - 1i))) == vec3u(2147483649u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_min_max_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_min_vec3i() -> vec3<bool> {
    return abs_diff_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i))) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_each_component_vec3i() -> vec3<bool> {
    let a = vec3i((-2147483647i - 1i), 4i, 2147483647i);
    let b = vec3i(2147483647i, -3i, 2147483647i);
    return abs_diff_vec3i(a, b) == vec3u(4294967295u, 7u, 0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zeros_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zero_one_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(0u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_one_zero_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(1u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_ascending_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(3u), vec3u(10u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_descending_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(10u), vec3u(3u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_max_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_zero_max_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_max_zero_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_one_max_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_across_high_bit_vec3u() -> vec3<bool> {
    return abs_diff_vec3u(vec3u(2147483647u), vec3u(2147483648u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_abs_diff_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(0u, 10u, 4294967295u);
    let b = vec3u(4294967295u, 3u, 4294967295u);
    return abs_diff_vec3u(a, b) == vec3u(4294967295u, 7u, 0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zeros_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(0i), vec4i(0i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zero_one_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(0i), vec4i(1i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_one_zero_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(1i), vec4i(0i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_ascending_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(3i), vec4i(10i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_descending_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(10i), vec4i(3i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_mixed_signs_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(-3i), vec4i(4i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_mixed_signs_reversed_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(4i), vec4i(-3i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_both_negative_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(-10i), vec4i(-3i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_max_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_min_min_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i))) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_zero_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(2147483647i), vec4i(0i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_min_minus_one_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_min_zero_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zero_min_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(0i), vec4i((-2147483647i - 1i))) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_minus_one_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(2147483647i), vec4i(-1i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_minus_one_max_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(-1i), vec4i(2147483647i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_one_min_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(1i), vec4i((-2147483647i - 1i))) == vec4u(2147483649u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_min_max_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_min_vec4i() -> vec4<bool> {
    return abs_diff_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i))) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_each_component_vec4i() -> vec4<bool> {
    let a = vec4i((-2147483647i - 1i), 4i, 2147483647i, -10i);
    let b = vec4i(2147483647i, -3i, 2147483647i, -3i);
    return abs_diff_vec4i(a, b) == vec4u(4294967295u, 7u, 0u, 7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zeros_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zero_one_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(0u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_one_zero_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(1u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_ascending_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(3u), vec4u(10u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_descending_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(10u), vec4u(3u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_max_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_zero_max_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_max_zero_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_one_max_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_across_high_bit_vec4u() -> vec4<bool> {
    return abs_diff_vec4u(vec4u(2147483647u), vec4u(2147483648u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_abs_diff_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(0u, 10u, 4294967295u, 7u);
    let b = vec4u(4294967295u, 3u, 4294967295u, 9u);
    return abs_diff_vec4u(a, b) == vec4u(4294967295u, 7u, 0u, 2u);
}
