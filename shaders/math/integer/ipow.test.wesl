// Generated from src/shaders/math/integer/ipow.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::numeric::ipow_i32;

import nibe_gpu::math::integer::numeric::ipow_u32;

import nibe_gpu::math::integer::numeric::ipow_vec2i;

import nibe_gpu::math::integer::numeric::ipow_vec2u;

import nibe_gpu::math::integer::numeric::ipow_vec3i;

import nibe_gpu::math::integer::numeric::ipow_vec3u;

import nibe_gpu::math::integer::numeric::ipow_vec4i;

import nibe_gpu::math::integer::numeric::ipow_vec4u;

@expects(true)
fn test_ipow_zero_to_zero_i32() -> bool {
    return ipow_i32(0i, 0u) == 1i;
}

@expects(true)
fn test_ipow_zero_to_one_i32() -> bool {
    return ipow_i32(0i, 1u) == 0i;
}

@expects(true)
fn test_ipow_seven_to_zero_i32() -> bool {
    return ipow_i32(7i, 0u) == 1i;
}

@expects(true)
fn test_ipow_seven_to_one_i32() -> bool {
    return ipow_i32(7i, 1u) == 7i;
}

@expects(true)
fn test_ipow_min_to_zero_i32() -> bool {
    return ipow_i32((-2147483647i - 1i), 0u) == 1i;
}

@expects(true)
fn test_ipow_min_to_one_i32() -> bool {
    return ipow_i32((-2147483647i - 1i), 1u) == (-2147483647i - 1i);
}

@expects(true)
fn test_ipow_min_squared_wraps_i32() -> bool {
    return ipow_i32((-2147483647i - 1i), 2u) == 0i;
}

@expects(true)
fn test_ipow_max_to_one_i32() -> bool {
    return ipow_i32(2147483647i, 1u) == 2147483647i;
}

@expects(true)
fn test_ipow_max_squared_wraps_i32() -> bool {
    return ipow_i32(2147483647i, 2u) == 1i;
}

@expects(true)
fn test_ipow_minus_one_to_odd_max_i32() -> bool {
    return ipow_i32(-1i, 4294967295u) == -1i;
}

@expects(true)
fn test_ipow_minus_one_to_even_i32() -> bool {
    return ipow_i32(-1i, 4294967294u) == 1i;
}

@expects(true)
fn test_ipow_negative_odd_power_i32() -> bool {
    return ipow_i32(-2i, 3u) == -8i;
}

@expects(true)
fn test_ipow_negative_even_power_i32() -> bool {
    return ipow_i32(-3i, 4u) == 81i;
}

@expects(true)
fn test_ipow_two_last_fitting_i32() -> bool {
    return ipow_i32(2i, 30u) == 1073741824i;
}

@expects(true)
fn test_ipow_two_first_wrapping_i32() -> bool {
    return ipow_i32(2i, 31u) == (-2147483647i - 1i);
}

@expects(true)
fn test_ipow_minus_two_to_30_i32() -> bool {
    return ipow_i32(-2i, 30u) == 1073741824i;
}

@expects(true)
fn test_ipow_minus_two_to_31_is_min_i32() -> bool {
    return ipow_i32(-2i, 31u) == (-2147483647i - 1i);
}

@expects(true)
fn test_ipow_minus_two_to_32_wraps_i32() -> bool {
    return ipow_i32(-2i, 32u) == 0i;
}

@expects(true)
fn test_ipow_three_last_fitting_i32() -> bool {
    return ipow_i32(3i, 19u) == 1162261467i;
}

@expects(true)
fn test_ipow_three_first_wrapping_i32() -> bool {
    return ipow_i32(3i, 20u) == -808182895i;
}

@expects(true)
fn test_ipow_minus_three_last_fitting_i32() -> bool {
    return ipow_i32(-3i, 19u) == -1162261467i;
}

@expects(true)
fn test_ipow_minus_three_first_wrapping_i32() -> bool {
    return ipow_i32(-3i, 20u) == -808182895i;
}

@expects(true)
fn test_ipow_ten_last_fitting_i32() -> bool {
    return ipow_i32(10i, 9u) == 1000000000i;
}

@expects(true)
fn test_ipow_ten_first_wrapping_i32() -> bool {
    return ipow_i32(10i, 10u) == 1410065408i;
}

@expects(true)
fn test_ipow_minus_ten_last_fitting_i32() -> bool {
    return ipow_i32(-10i, 9u) == -1000000000i;
}

@expects(true)
fn test_ipow_minus_seven_last_fitting_i32() -> bool {
    return ipow_i32(-7i, 11u) == -1977326743i;
}

@expects(true)
fn test_ipow_minus_seven_first_wrapping_i32() -> bool {
    return ipow_i32(-7i, 12u) == 956385313i;
}

@expects(true)
fn test_ipow_square_last_fitting_i32() -> bool {
    return ipow_i32(46340i, 2u) == 2147395600i;
}

@expects(true)
fn test_ipow_square_first_wrapping_i32() -> bool {
    return ipow_i32(46341i, 2u) == -2147479015i;
}

@expects(true)
fn test_ipow_negative_square_first_wrapping_i32() -> bool {
    return ipow_i32(-46341i, 2u) == -2147479015i;
}

@expects(true)
fn test_ipow_minus_three_to_max_exponent_i32() -> bool {
    return ipow_i32(-3i, 4294967295u) == 1431655765i;
}

@expects(true)
fn test_ipow_zero_to_zero_u32() -> bool {
    return ipow_u32(0u, 0u) == 1u;
}

@expects(true)
fn test_ipow_zero_to_one_u32() -> bool {
    return ipow_u32(0u, 1u) == 0u;
}

@expects(true)
fn test_ipow_zero_to_max_u32() -> bool {
    return ipow_u32(0u, 4294967295u) == 0u;
}

@expects(true)
fn test_ipow_one_to_zero_u32() -> bool {
    return ipow_u32(1u, 0u) == 1u;
}

@expects(true)
fn test_ipow_one_to_max_u32() -> bool {
    return ipow_u32(1u, 4294967295u) == 1u;
}

@expects(true)
fn test_ipow_seven_to_zero_u32() -> bool {
    return ipow_u32(7u, 0u) == 1u;
}

@expects(true)
fn test_ipow_seven_to_one_u32() -> bool {
    return ipow_u32(7u, 1u) == 7u;
}

@expects(true)
fn test_ipow_max_to_zero_u32() -> bool {
    return ipow_u32(4294967295u, 0u) == 1u;
}

@expects(true)
fn test_ipow_max_to_one_u32() -> bool {
    return ipow_u32(4294967295u, 1u) == 4294967295u;
}

@expects(true)
fn test_ipow_max_squared_wraps_u32() -> bool {
    return ipow_u32(4294967295u, 2u) == 1u;
}

@expects(true)
fn test_ipow_max_cubed_wraps_u32() -> bool {
    return ipow_u32(4294967295u, 3u) == 4294967295u;
}

@expects(true)
fn test_ipow_two_to_ten_u32() -> bool {
    return ipow_u32(2u, 10u) == 1024u;
}

@expects(true)
fn test_ipow_three_to_five_u32() -> bool {
    return ipow_u32(3u, 5u) == 243u;
}

@expects(true)
fn test_ipow_two_last_fitting_u32() -> bool {
    return ipow_u32(2u, 31u) == 2147483648u;
}

@expects(true)
fn test_ipow_two_first_wrapping_u32() -> bool {
    return ipow_u32(2u, 32u) == 0u;
}

@expects(true)
fn test_ipow_two_to_max_u32() -> bool {
    return ipow_u32(2u, 4294967295u) == 0u;
}

@expects(true)
fn test_ipow_three_last_fitting_u32() -> bool {
    return ipow_u32(3u, 20u) == 3486784401u;
}

@expects(true)
fn test_ipow_three_first_wrapping_u32() -> bool {
    return ipow_u32(3u, 21u) == 1870418611u;
}

@expects(true)
fn test_ipow_five_last_fitting_u32() -> bool {
    return ipow_u32(5u, 13u) == 1220703125u;
}

@expects(true)
fn test_ipow_five_first_wrapping_u32() -> bool {
    return ipow_u32(5u, 14u) == 1808548329u;
}

@expects(true)
fn test_ipow_seven_last_fitting_u32() -> bool {
    return ipow_u32(7u, 11u) == 1977326743u;
}

@expects(true)
fn test_ipow_seven_first_wrapping_u32() -> bool {
    return ipow_u32(7u, 12u) == 956385313u;
}

@expects(true)
fn test_ipow_ten_last_fitting_u32() -> bool {
    return ipow_u32(10u, 9u) == 1000000000u;
}

@expects(true)
fn test_ipow_ten_first_wrapping_u32() -> bool {
    return ipow_u32(10u, 10u) == 1410065408u;
}

@expects(true)
fn test_ipow_square_last_fitting_u32() -> bool {
    return ipow_u32(65535u, 2u) == 4294836225u;
}

@expects(true)
fn test_ipow_square_first_wrapping_u32() -> bool {
    return ipow_u32(65536u, 2u) == 0u;
}

@expects(true)
fn test_ipow_three_to_max_exponent_u32() -> bool {
    return ipow_u32(3u, 4294967295u) == 2863311531u;
}

@expects(vec2<bool>(true))
fn test_ipow_zero_to_zero_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(0i), vec2u(0u)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ipow_zero_to_one_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(0i), vec2u(1u)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_to_zero_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(7i), vec2u(0u)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_to_one_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(7i), vec2u(1u)) == vec2i(7i);
}

@expects(vec2<bool>(true))
fn test_ipow_min_to_zero_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i((-2147483647i - 1i)), vec2u(0u)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ipow_min_to_one_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i((-2147483647i - 1i)), vec2u(1u)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_ipow_min_squared_wraps_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i((-2147483647i - 1i)), vec2u(2u)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ipow_max_to_one_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(2147483647i), vec2u(1u)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_ipow_max_squared_wraps_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(2147483647i), vec2u(2u)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_one_to_odd_max_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-1i), vec2u(4294967295u)) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_one_to_even_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-1i), vec2u(4294967294u)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ipow_negative_odd_power_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-2i), vec2u(3u)) == vec2i(-8i);
}

@expects(vec2<bool>(true))
fn test_ipow_negative_even_power_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-3i), vec2u(4u)) == vec2i(81i);
}

@expects(vec2<bool>(true))
fn test_ipow_two_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(2i), vec2u(30u)) == vec2i(1073741824i);
}

@expects(vec2<bool>(true))
fn test_ipow_two_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(2i), vec2u(31u)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_ipow_minus_two_to_30_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-2i), vec2u(30u)) == vec2i(1073741824i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_two_to_31_is_min_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-2i), vec2u(31u)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_ipow_minus_two_to_32_wraps_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-2i), vec2u(32u)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ipow_three_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(3i), vec2u(19u)) == vec2i(1162261467i);
}

@expects(vec2<bool>(true))
fn test_ipow_three_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(3i), vec2u(20u)) == vec2i(-808182895i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_three_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-3i), vec2u(19u)) == vec2i(-1162261467i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_three_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-3i), vec2u(20u)) == vec2i(-808182895i);
}

@expects(vec2<bool>(true))
fn test_ipow_ten_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(10i), vec2u(9u)) == vec2i(1000000000i);
}

@expects(vec2<bool>(true))
fn test_ipow_ten_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(10i), vec2u(10u)) == vec2i(1410065408i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_ten_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-10i), vec2u(9u)) == vec2i(-1000000000i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_seven_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-7i), vec2u(11u)) == vec2i(-1977326743i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_seven_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-7i), vec2u(12u)) == vec2i(956385313i);
}

@expects(vec2<bool>(true))
fn test_ipow_square_last_fitting_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(46340i), vec2u(2u)) == vec2i(2147395600i);
}

@expects(vec2<bool>(true))
fn test_ipow_square_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(46341i), vec2u(2u)) == vec2i(-2147479015i);
}

@expects(vec2<bool>(true))
fn test_ipow_negative_square_first_wrapping_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-46341i), vec2u(2u)) == vec2i(-2147479015i);
}

@expects(vec2<bool>(true))
fn test_ipow_minus_three_to_max_exponent_vec2i() -> vec2<bool> {
    return ipow_vec2i(vec2i(-3i), vec2u(4294967295u)) == vec2i(1431655765i);
}

@expects(vec2<bool>(true))
fn test_ipow_each_component_vec2i() -> vec2<bool> {
    let base = vec2i(-2i, 3i);
    let exponent = vec2u(31u, 20u);
    return ipow_vec2i(base, exponent) == vec2i((-2147483647i - 1i), -808182895i);
}

@expects(vec2<bool>(true))
fn test_ipow_zero_to_zero_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(0u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_zero_to_one_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(0u), vec2u(1u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ipow_zero_to_max_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ipow_one_to_zero_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(1u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_one_to_max_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_to_zero_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(7u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_to_one_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(7u), vec2u(1u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_ipow_max_to_zero_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_max_to_one_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(4294967295u), vec2u(1u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_ipow_max_squared_wraps_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(4294967295u), vec2u(2u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ipow_max_cubed_wraps_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(4294967295u), vec2u(3u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_ipow_two_to_ten_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(2u), vec2u(10u)) == vec2u(1024u);
}

@expects(vec2<bool>(true))
fn test_ipow_three_to_five_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(3u), vec2u(5u)) == vec2u(243u);
}

@expects(vec2<bool>(true))
fn test_ipow_two_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(2u), vec2u(31u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_ipow_two_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(2u), vec2u(32u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ipow_two_to_max_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(2u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ipow_three_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(3u), vec2u(20u)) == vec2u(3486784401u);
}

@expects(vec2<bool>(true))
fn test_ipow_three_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(3u), vec2u(21u)) == vec2u(1870418611u);
}

@expects(vec2<bool>(true))
fn test_ipow_five_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(5u), vec2u(13u)) == vec2u(1220703125u);
}

@expects(vec2<bool>(true))
fn test_ipow_five_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(5u), vec2u(14u)) == vec2u(1808548329u);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(7u), vec2u(11u)) == vec2u(1977326743u);
}

@expects(vec2<bool>(true))
fn test_ipow_seven_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(7u), vec2u(12u)) == vec2u(956385313u);
}

@expects(vec2<bool>(true))
fn test_ipow_ten_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(10u), vec2u(9u)) == vec2u(1000000000u);
}

@expects(vec2<bool>(true))
fn test_ipow_ten_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(10u), vec2u(10u)) == vec2u(1410065408u);
}

@expects(vec2<bool>(true))
fn test_ipow_square_last_fitting_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(65535u), vec2u(2u)) == vec2u(4294836225u);
}

@expects(vec2<bool>(true))
fn test_ipow_square_first_wrapping_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(65536u), vec2u(2u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ipow_three_to_max_exponent_vec2u() -> vec2<bool> {
    return ipow_vec2u(vec2u(3u), vec2u(4294967295u)) == vec2u(2863311531u);
}

@expects(vec2<bool>(true))
fn test_ipow_each_component_vec2u() -> vec2<bool> {
    let base = vec2u(2u, 3u);
    let exponent = vec2u(10u, 21u);
    return ipow_vec2u(base, exponent) == vec2u(1024u, 1870418611u);
}

@expects(vec3<bool>(true))
fn test_ipow_zero_to_zero_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(0i), vec3u(0u)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ipow_zero_to_one_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(0i), vec3u(1u)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_to_zero_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(7i), vec3u(0u)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_to_one_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(7i), vec3u(1u)) == vec3i(7i);
}

@expects(vec3<bool>(true))
fn test_ipow_min_to_zero_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i((-2147483647i - 1i)), vec3u(0u)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ipow_min_to_one_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i((-2147483647i - 1i)), vec3u(1u)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_ipow_min_squared_wraps_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i((-2147483647i - 1i)), vec3u(2u)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ipow_max_to_one_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(2147483647i), vec3u(1u)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_ipow_max_squared_wraps_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(2147483647i), vec3u(2u)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_one_to_odd_max_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-1i), vec3u(4294967295u)) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_one_to_even_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-1i), vec3u(4294967294u)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ipow_negative_odd_power_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-2i), vec3u(3u)) == vec3i(-8i);
}

@expects(vec3<bool>(true))
fn test_ipow_negative_even_power_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-3i), vec3u(4u)) == vec3i(81i);
}

@expects(vec3<bool>(true))
fn test_ipow_two_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(2i), vec3u(30u)) == vec3i(1073741824i);
}

@expects(vec3<bool>(true))
fn test_ipow_two_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(2i), vec3u(31u)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_ipow_minus_two_to_30_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-2i), vec3u(30u)) == vec3i(1073741824i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_two_to_31_is_min_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-2i), vec3u(31u)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_ipow_minus_two_to_32_wraps_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-2i), vec3u(32u)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ipow_three_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(3i), vec3u(19u)) == vec3i(1162261467i);
}

@expects(vec3<bool>(true))
fn test_ipow_three_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(3i), vec3u(20u)) == vec3i(-808182895i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_three_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-3i), vec3u(19u)) == vec3i(-1162261467i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_three_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-3i), vec3u(20u)) == vec3i(-808182895i);
}

@expects(vec3<bool>(true))
fn test_ipow_ten_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(10i), vec3u(9u)) == vec3i(1000000000i);
}

@expects(vec3<bool>(true))
fn test_ipow_ten_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(10i), vec3u(10u)) == vec3i(1410065408i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_ten_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-10i), vec3u(9u)) == vec3i(-1000000000i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_seven_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-7i), vec3u(11u)) == vec3i(-1977326743i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_seven_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-7i), vec3u(12u)) == vec3i(956385313i);
}

@expects(vec3<bool>(true))
fn test_ipow_square_last_fitting_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(46340i), vec3u(2u)) == vec3i(2147395600i);
}

@expects(vec3<bool>(true))
fn test_ipow_square_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(46341i), vec3u(2u)) == vec3i(-2147479015i);
}

@expects(vec3<bool>(true))
fn test_ipow_negative_square_first_wrapping_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-46341i), vec3u(2u)) == vec3i(-2147479015i);
}

@expects(vec3<bool>(true))
fn test_ipow_minus_three_to_max_exponent_vec3i() -> vec3<bool> {
    return ipow_vec3i(vec3i(-3i), vec3u(4294967295u)) == vec3i(1431655765i);
}

@expects(vec3<bool>(true))
fn test_ipow_each_component_vec3i() -> vec3<bool> {
    let base = vec3i(-2i, 3i, -10i);
    let exponent = vec3u(31u, 20u, 9u);
    return ipow_vec3i(base, exponent) == vec3i((-2147483647i - 1i), -808182895i, -1000000000i);
}

@expects(vec3<bool>(true))
fn test_ipow_zero_to_zero_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(0u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_zero_to_one_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(0u), vec3u(1u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ipow_zero_to_max_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ipow_one_to_zero_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(1u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_one_to_max_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_to_zero_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(7u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_to_one_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(7u), vec3u(1u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_ipow_max_to_zero_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_max_to_one_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(4294967295u), vec3u(1u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_ipow_max_squared_wraps_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(4294967295u), vec3u(2u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ipow_max_cubed_wraps_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(4294967295u), vec3u(3u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_ipow_two_to_ten_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(2u), vec3u(10u)) == vec3u(1024u);
}

@expects(vec3<bool>(true))
fn test_ipow_three_to_five_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(3u), vec3u(5u)) == vec3u(243u);
}

@expects(vec3<bool>(true))
fn test_ipow_two_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(2u), vec3u(31u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_ipow_two_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(2u), vec3u(32u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ipow_two_to_max_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(2u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ipow_three_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(3u), vec3u(20u)) == vec3u(3486784401u);
}

@expects(vec3<bool>(true))
fn test_ipow_three_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(3u), vec3u(21u)) == vec3u(1870418611u);
}

@expects(vec3<bool>(true))
fn test_ipow_five_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(5u), vec3u(13u)) == vec3u(1220703125u);
}

@expects(vec3<bool>(true))
fn test_ipow_five_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(5u), vec3u(14u)) == vec3u(1808548329u);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(7u), vec3u(11u)) == vec3u(1977326743u);
}

@expects(vec3<bool>(true))
fn test_ipow_seven_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(7u), vec3u(12u)) == vec3u(956385313u);
}

@expects(vec3<bool>(true))
fn test_ipow_ten_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(10u), vec3u(9u)) == vec3u(1000000000u);
}

@expects(vec3<bool>(true))
fn test_ipow_ten_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(10u), vec3u(10u)) == vec3u(1410065408u);
}

@expects(vec3<bool>(true))
fn test_ipow_square_last_fitting_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(65535u), vec3u(2u)) == vec3u(4294836225u);
}

@expects(vec3<bool>(true))
fn test_ipow_square_first_wrapping_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(65536u), vec3u(2u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ipow_three_to_max_exponent_vec3u() -> vec3<bool> {
    return ipow_vec3u(vec3u(3u), vec3u(4294967295u)) == vec3u(2863311531u);
}

@expects(vec3<bool>(true))
fn test_ipow_each_component_vec3u() -> vec3<bool> {
    let base = vec3u(2u, 3u, 10u);
    let exponent = vec3u(10u, 21u, 9u);
    return ipow_vec3u(base, exponent) == vec3u(1024u, 1870418611u, 1000000000u);
}

@expects(vec4<bool>(true))
fn test_ipow_zero_to_zero_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(0i), vec4u(0u)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ipow_zero_to_one_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(0i), vec4u(1u)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_to_zero_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(7i), vec4u(0u)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_to_one_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(7i), vec4u(1u)) == vec4i(7i);
}

@expects(vec4<bool>(true))
fn test_ipow_min_to_zero_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i((-2147483647i - 1i)), vec4u(0u)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ipow_min_to_one_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i((-2147483647i - 1i)), vec4u(1u)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_ipow_min_squared_wraps_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i((-2147483647i - 1i)), vec4u(2u)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ipow_max_to_one_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(2147483647i), vec4u(1u)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_ipow_max_squared_wraps_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(2147483647i), vec4u(2u)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_one_to_odd_max_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-1i), vec4u(4294967295u)) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_one_to_even_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-1i), vec4u(4294967294u)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ipow_negative_odd_power_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-2i), vec4u(3u)) == vec4i(-8i);
}

@expects(vec4<bool>(true))
fn test_ipow_negative_even_power_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-3i), vec4u(4u)) == vec4i(81i);
}

@expects(vec4<bool>(true))
fn test_ipow_two_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(2i), vec4u(30u)) == vec4i(1073741824i);
}

@expects(vec4<bool>(true))
fn test_ipow_two_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(2i), vec4u(31u)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_ipow_minus_two_to_30_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-2i), vec4u(30u)) == vec4i(1073741824i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_two_to_31_is_min_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-2i), vec4u(31u)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_ipow_minus_two_to_32_wraps_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-2i), vec4u(32u)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ipow_three_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(3i), vec4u(19u)) == vec4i(1162261467i);
}

@expects(vec4<bool>(true))
fn test_ipow_three_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(3i), vec4u(20u)) == vec4i(-808182895i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_three_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-3i), vec4u(19u)) == vec4i(-1162261467i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_three_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-3i), vec4u(20u)) == vec4i(-808182895i);
}

@expects(vec4<bool>(true))
fn test_ipow_ten_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(10i), vec4u(9u)) == vec4i(1000000000i);
}

@expects(vec4<bool>(true))
fn test_ipow_ten_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(10i), vec4u(10u)) == vec4i(1410065408i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_ten_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-10i), vec4u(9u)) == vec4i(-1000000000i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_seven_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-7i), vec4u(11u)) == vec4i(-1977326743i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_seven_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-7i), vec4u(12u)) == vec4i(956385313i);
}

@expects(vec4<bool>(true))
fn test_ipow_square_last_fitting_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(46340i), vec4u(2u)) == vec4i(2147395600i);
}

@expects(vec4<bool>(true))
fn test_ipow_square_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(46341i), vec4u(2u)) == vec4i(-2147479015i);
}

@expects(vec4<bool>(true))
fn test_ipow_negative_square_first_wrapping_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-46341i), vec4u(2u)) == vec4i(-2147479015i);
}

@expects(vec4<bool>(true))
fn test_ipow_minus_three_to_max_exponent_vec4i() -> vec4<bool> {
    return ipow_vec4i(vec4i(-3i), vec4u(4294967295u)) == vec4i(1431655765i);
}

@expects(vec4<bool>(true))
fn test_ipow_each_component_vec4i() -> vec4<bool> {
    let base = vec4i(-2i, 3i, -10i, 46341i);
    let exponent = vec4u(31u, 20u, 9u, 2u);
    return ipow_vec4i(base, exponent)
        == vec4i((-2147483647i - 1i), -808182895i, -1000000000i, -2147479015i);
}

@expects(vec4<bool>(true))
fn test_ipow_zero_to_zero_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(0u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_zero_to_one_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(0u), vec4u(1u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ipow_zero_to_max_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ipow_one_to_zero_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(1u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_one_to_max_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_to_zero_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(7u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_to_one_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(7u), vec4u(1u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_ipow_max_to_zero_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_max_to_one_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(4294967295u), vec4u(1u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_ipow_max_squared_wraps_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(4294967295u), vec4u(2u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ipow_max_cubed_wraps_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(4294967295u), vec4u(3u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_ipow_two_to_ten_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(2u), vec4u(10u)) == vec4u(1024u);
}

@expects(vec4<bool>(true))
fn test_ipow_three_to_five_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(3u), vec4u(5u)) == vec4u(243u);
}

@expects(vec4<bool>(true))
fn test_ipow_two_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(2u), vec4u(31u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_ipow_two_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(2u), vec4u(32u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ipow_two_to_max_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(2u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ipow_three_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(3u), vec4u(20u)) == vec4u(3486784401u);
}

@expects(vec4<bool>(true))
fn test_ipow_three_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(3u), vec4u(21u)) == vec4u(1870418611u);
}

@expects(vec4<bool>(true))
fn test_ipow_five_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(5u), vec4u(13u)) == vec4u(1220703125u);
}

@expects(vec4<bool>(true))
fn test_ipow_five_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(5u), vec4u(14u)) == vec4u(1808548329u);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(7u), vec4u(11u)) == vec4u(1977326743u);
}

@expects(vec4<bool>(true))
fn test_ipow_seven_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(7u), vec4u(12u)) == vec4u(956385313u);
}

@expects(vec4<bool>(true))
fn test_ipow_ten_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(10u), vec4u(9u)) == vec4u(1000000000u);
}

@expects(vec4<bool>(true))
fn test_ipow_ten_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(10u), vec4u(10u)) == vec4u(1410065408u);
}

@expects(vec4<bool>(true))
fn test_ipow_square_last_fitting_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(65535u), vec4u(2u)) == vec4u(4294836225u);
}

@expects(vec4<bool>(true))
fn test_ipow_square_first_wrapping_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(65536u), vec4u(2u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ipow_three_to_max_exponent_vec4u() -> vec4<bool> {
    return ipow_vec4u(vec4u(3u), vec4u(4294967295u)) == vec4u(2863311531u);
}

@expects(vec4<bool>(true))
fn test_ipow_each_component_vec4u() -> vec4<bool> {
    let base = vec4u(2u, 3u, 10u, 4294967295u);
    let exponent = vec4u(10u, 21u, 9u, 3u);
    return ipow_vec4u(base, exponent) == vec4u(1024u, 1870418611u, 1000000000u, 4294967295u);
}
