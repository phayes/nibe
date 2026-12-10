// Generated from src/shaders/math/integer/midpoint.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::midpoint_i32;

import nibe_gpu::math::integer::arith::midpoint_u32;

import nibe_gpu::math::integer::arith::midpoint_vec2i;

import nibe_gpu::math::integer::arith::midpoint_vec2u;

import nibe_gpu::math::integer::arith::midpoint_vec3i;

import nibe_gpu::math::integer::arith::midpoint_vec3u;

import nibe_gpu::math::integer::arith::midpoint_vec4i;

import nibe_gpu::math::integer::arith::midpoint_vec4u;

@expects(true)
fn test_midpoint_zeros_i32() -> bool {
    return midpoint_i32(0i, 0i) == 0i;
}

@expects(true)
fn test_midpoint_ones_i32() -> bool {
    return midpoint_i32(1i, 1i) == 1i;
}

@expects(true)
fn test_midpoint_zero_one_i32() -> bool {
    return midpoint_i32(0i, 1i) == 0i;
}

@expects(true)
fn test_midpoint_one_zero_i32() -> bool {
    return midpoint_i32(1i, 0i) == 0i;
}

@expects(true)
fn test_midpoint_exact_i32() -> bool {
    return midpoint_i32(2i, 8i) == 5i;
}

@expects(true)
fn test_midpoint_inexact_i32() -> bool {
    return midpoint_i32(2i, 7i) == 4i;
}

@expects(true)
fn test_midpoint_minus_one_zero_i32() -> bool {
    return midpoint_i32(-1i, 0i) == -1i;
}

@expects(true)
fn test_midpoint_zero_minus_one_i32() -> bool {
    return midpoint_i32(0i, -1i) == -1i;
}

@expects(true)
fn test_midpoint_minus_three_zero_i32() -> bool {
    return midpoint_i32(-3i, 0i) == -2i;
}

@expects(true)
fn test_midpoint_minus_one_minus_two_i32() -> bool {
    return midpoint_i32(-1i, -2i) == -2i;
}

@expects(true)
fn test_midpoint_mixed_signs_inexact_i32() -> bool {
    return midpoint_i32(-5i, 2i) == -2i;
}

@expects(true)
fn test_midpoint_mixed_signs_positive_inexact_i32() -> bool {
    return midpoint_i32(5i, -2i) == 1i;
}

@expects(true)
fn test_midpoint_opposites_i32() -> bool {
    return midpoint_i32(-7i, 7i) == 0i;
}

@expects(true)
fn test_midpoint_max_max_i32() -> bool {
    return midpoint_i32(2147483647i, 2147483647i) == 2147483647i;
}

@expects(true)
fn test_midpoint_max_max_minus_one_i32() -> bool {
    return midpoint_i32(2147483647i, 2147483646i) == 2147483646i;
}

@expects(true)
fn test_midpoint_min_min_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), (-2147483647i - 1i)) == (-2147483647i - 1i);
}

@expects(true)
fn test_midpoint_min_min_plus_one_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), -2147483647i) == (-2147483647i - 1i);
}

@expects(true)
fn test_midpoint_min_max_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), 2147483647i) == -1i;
}

@expects(true)
fn test_midpoint_max_min_i32() -> bool {
    return midpoint_i32(2147483647i, (-2147483647i - 1i)) == -1i;
}

@expects(true)
fn test_midpoint_max_zero_i32() -> bool {
    return midpoint_i32(2147483647i, 0i) == 1073741823i;
}

@expects(true)
fn test_midpoint_min_zero_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), 0i) == -1073741824i;
}

@expects(true)
fn test_midpoint_max_one_i32() -> bool {
    return midpoint_i32(2147483647i, 1i) == 1073741824i;
}

@expects(true)
fn test_midpoint_min_minus_one_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), -1i) == -1073741825i;
}

@expects(true)
fn test_midpoint_min_one_i32() -> bool {
    return midpoint_i32((-2147483647i - 1i), 1i) == -1073741824i;
}

@expects(true)
fn test_midpoint_zeros_u32() -> bool {
    return midpoint_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_midpoint_ones_u32() -> bool {
    return midpoint_u32(1u, 1u) == 1u;
}

@expects(true)
fn test_midpoint_zero_one_u32() -> bool {
    return midpoint_u32(0u, 1u) == 0u;
}

@expects(true)
fn test_midpoint_one_zero_u32() -> bool {
    return midpoint_u32(1u, 0u) == 0u;
}

@expects(true)
fn test_midpoint_exact_u32() -> bool {
    return midpoint_u32(2u, 8u) == 5u;
}

@expects(true)
fn test_midpoint_inexact_u32() -> bool {
    return midpoint_u32(2u, 7u) == 4u;
}

@expects(true)
fn test_midpoint_inexact_reversed_u32() -> bool {
    return midpoint_u32(7u, 2u) == 4u;
}

@expects(true)
fn test_midpoint_max_max_u32() -> bool {
    return midpoint_u32(4294967295u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_midpoint_max_max_minus_one_u32() -> bool {
    return midpoint_u32(4294967295u, 4294967294u) == 4294967294u;
}

@expects(true)
fn test_midpoint_zero_max_u32() -> bool {
    return midpoint_u32(0u, 4294967295u) == 2147483647u;
}

@expects(true)
fn test_midpoint_max_zero_u32() -> bool {
    return midpoint_u32(4294967295u, 0u) == 2147483647u;
}

@expects(true)
fn test_midpoint_max_one_u32() -> bool {
    return midpoint_u32(4294967295u, 1u) == 2147483648u;
}

@expects(true)
fn test_midpoint_high_halves_u32() -> bool {
    return midpoint_u32(2147483648u, 2147483648u) == 2147483648u;
}

@expects(true)
fn test_midpoint_across_high_bit_u32() -> bool {
    return midpoint_u32(2147483647u, 2147483649u) == 2147483648u;
}

@expects(vec2<bool>(true))
fn test_midpoint_zeros_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(0i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_midpoint_ones_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(1i), vec2i(1i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_zero_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(0i), vec2i(1i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_midpoint_one_zero_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(1i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_midpoint_exact_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2i), vec2i(8i)) == vec2i(5i);
}

@expects(vec2<bool>(true))
fn test_midpoint_inexact_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2i), vec2i(7i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_midpoint_minus_one_zero_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(-1i), vec2i(0i)) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_zero_minus_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(0i), vec2i(-1i)) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_minus_three_zero_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(-3i), vec2i(0i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_midpoint_minus_one_minus_two_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(-1i), vec2i(-2i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_midpoint_mixed_signs_inexact_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(-5i), vec2i(2i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_midpoint_mixed_signs_positive_inexact_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(5i), vec2i(-2i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_opposites_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(-7i), vec2i(7i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_max_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_max_minus_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2147483647i), vec2i(2147483646i)) == vec2i(2147483646i);
}

@expects(vec2<bool>(true))
fn test_midpoint_min_min_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i)))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_midpoint_min_min_plus_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i(-2147483647i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_midpoint_min_max_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_min_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i))) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_zero_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2147483647i), vec2i(0i)) == vec2i(1073741823i);
}

@expects(vec2<bool>(true))
fn test_midpoint_min_zero_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i)) == vec2i(-1073741824i);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i(2147483647i), vec2i(1i)) == vec2i(1073741824i);
}

@expects(vec2<bool>(true))
fn test_midpoint_min_minus_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2i(-1073741825i);
}

@expects(vec2<bool>(true))
fn test_midpoint_min_one_vec2i() -> vec2<bool> {
    return midpoint_vec2i(vec2i((-2147483647i - 1i)), vec2i(1i)) == vec2i(-1073741824i);
}

@expects(vec2<bool>(true))
fn test_midpoint_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(-1i, 2147483647i);
    let b = vec2i(0i, 2147483647i);
    return midpoint_vec2i(a, b) == vec2i(-1i, 2147483647i);
}

@expects(vec2<bool>(true))
fn test_midpoint_zeros_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_midpoint_ones_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(1u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_midpoint_zero_one_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(0u), vec2u(1u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_midpoint_one_zero_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(1u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_midpoint_exact_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(2u), vec2u(8u)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_midpoint_inexact_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(2u), vec2u(7u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_midpoint_inexact_reversed_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(7u), vec2u(2u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_max_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_max_minus_one_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(4294967295u), vec2u(4294967294u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_midpoint_zero_max_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_zero_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_midpoint_max_one_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(4294967295u), vec2u(1u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_midpoint_high_halves_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(2147483648u), vec2u(2147483648u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_midpoint_across_high_bit_vec2u() -> vec2<bool> {
    return midpoint_vec2u(vec2u(2147483647u), vec2u(2147483649u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_midpoint_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(4294967295u, 0u);
    let b = vec2u(4294967295u, 4294967295u);
    return midpoint_vec2u(a, b) == vec2u(4294967295u, 2147483647u);
}

@expects(vec3<bool>(true))
fn test_midpoint_zeros_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(0i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_midpoint_ones_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(1i), vec3i(1i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_zero_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(0i), vec3i(1i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_midpoint_one_zero_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(1i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_midpoint_exact_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2i), vec3i(8i)) == vec3i(5i);
}

@expects(vec3<bool>(true))
fn test_midpoint_inexact_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2i), vec3i(7i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_midpoint_minus_one_zero_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(-1i), vec3i(0i)) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_zero_minus_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(0i), vec3i(-1i)) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_minus_three_zero_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(-3i), vec3i(0i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_midpoint_minus_one_minus_two_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(-1i), vec3i(-2i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_midpoint_mixed_signs_inexact_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(-5i), vec3i(2i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_midpoint_mixed_signs_positive_inexact_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(5i), vec3i(-2i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_opposites_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(-7i), vec3i(7i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_max_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_max_minus_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2147483647i), vec3i(2147483646i)) == vec3i(2147483646i);
}

@expects(vec3<bool>(true))
fn test_midpoint_min_min_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i)))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_midpoint_min_min_plus_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i(-2147483647i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_midpoint_min_max_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_min_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i))) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_zero_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2147483647i), vec3i(0i)) == vec3i(1073741823i);
}

@expects(vec3<bool>(true))
fn test_midpoint_min_zero_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i)) == vec3i(-1073741824i);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i(2147483647i), vec3i(1i)) == vec3i(1073741824i);
}

@expects(vec3<bool>(true))
fn test_midpoint_min_minus_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3i(-1073741825i);
}

@expects(vec3<bool>(true))
fn test_midpoint_min_one_vec3i() -> vec3<bool> {
    return midpoint_vec3i(vec3i((-2147483647i - 1i)), vec3i(1i)) == vec3i(-1073741824i);
}

@expects(vec3<bool>(true))
fn test_midpoint_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(-1i, 2147483647i, (-2147483647i - 1i));
    let b = vec3i(0i, 2147483647i, 2147483647i);
    return midpoint_vec3i(a, b) == vec3i(-1i, 2147483647i, -1i);
}

@expects(vec3<bool>(true))
fn test_midpoint_zeros_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_midpoint_ones_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(1u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_midpoint_zero_one_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(0u), vec3u(1u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_midpoint_one_zero_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(1u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_midpoint_exact_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(2u), vec3u(8u)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_midpoint_inexact_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(2u), vec3u(7u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_midpoint_inexact_reversed_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(7u), vec3u(2u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_max_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_max_minus_one_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(4294967295u), vec3u(4294967294u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_midpoint_zero_max_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_zero_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_midpoint_max_one_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(4294967295u), vec3u(1u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_midpoint_high_halves_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(2147483648u), vec3u(2147483648u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_midpoint_across_high_bit_vec3u() -> vec3<bool> {
    return midpoint_vec3u(vec3u(2147483647u), vec3u(2147483649u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_midpoint_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(4294967295u, 0u, 1u);
    let b = vec3u(4294967295u, 4294967295u, 0u);
    return midpoint_vec3u(a, b) == vec3u(4294967295u, 2147483647u, 0u);
}

@expects(vec4<bool>(true))
fn test_midpoint_zeros_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(0i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_midpoint_ones_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(1i), vec4i(1i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_zero_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(0i), vec4i(1i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_midpoint_one_zero_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(1i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_midpoint_exact_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2i), vec4i(8i)) == vec4i(5i);
}

@expects(vec4<bool>(true))
fn test_midpoint_inexact_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2i), vec4i(7i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_midpoint_minus_one_zero_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(-1i), vec4i(0i)) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_zero_minus_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(0i), vec4i(-1i)) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_minus_three_zero_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(-3i), vec4i(0i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_midpoint_minus_one_minus_two_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(-1i), vec4i(-2i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_midpoint_mixed_signs_inexact_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(-5i), vec4i(2i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_midpoint_mixed_signs_positive_inexact_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(5i), vec4i(-2i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_opposites_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(-7i), vec4i(7i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_max_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_max_minus_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2147483647i), vec4i(2147483646i)) == vec4i(2147483646i);
}

@expects(vec4<bool>(true))
fn test_midpoint_min_min_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i)))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_midpoint_min_min_plus_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i(-2147483647i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_midpoint_min_max_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_min_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i))) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_zero_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2147483647i), vec4i(0i)) == vec4i(1073741823i);
}

@expects(vec4<bool>(true))
fn test_midpoint_min_zero_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i)) == vec4i(-1073741824i);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i(2147483647i), vec4i(1i)) == vec4i(1073741824i);
}

@expects(vec4<bool>(true))
fn test_midpoint_min_minus_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4i(-1073741825i);
}

@expects(vec4<bool>(true))
fn test_midpoint_min_one_vec4i() -> vec4<bool> {
    return midpoint_vec4i(vec4i((-2147483647i - 1i)), vec4i(1i)) == vec4i(-1073741824i);
}

@expects(vec4<bool>(true))
fn test_midpoint_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(-1i, 2147483647i, (-2147483647i - 1i), 6i);
    let b = vec4i(0i, 2147483647i, 2147483647i, -9i);
    return midpoint_vec4i(a, b) == vec4i(-1i, 2147483647i, -1i, -2i);
}

@expects(vec4<bool>(true))
fn test_midpoint_zeros_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_midpoint_ones_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(1u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_midpoint_zero_one_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(0u), vec4u(1u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_midpoint_one_zero_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(1u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_midpoint_exact_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(2u), vec4u(8u)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_midpoint_inexact_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(2u), vec4u(7u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_midpoint_inexact_reversed_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(7u), vec4u(2u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_max_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_max_minus_one_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(4294967295u), vec4u(4294967294u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_midpoint_zero_max_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_zero_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_midpoint_max_one_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(4294967295u), vec4u(1u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_midpoint_high_halves_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(2147483648u), vec4u(2147483648u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_midpoint_across_high_bit_vec4u() -> vec4<bool> {
    return midpoint_vec4u(vec4u(2147483647u), vec4u(2147483649u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_midpoint_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(4294967295u, 0u, 1u, 6u);
    let b = vec4u(4294967295u, 4294967295u, 0u, 9u);
    return midpoint_vec4u(a, b) == vec4u(4294967295u, 2147483647u, 0u, 7u);
}
