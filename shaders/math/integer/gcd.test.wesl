// Generated from src/shaders/math/integer/gcd.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::numeric::gcd_i32;

import nibe_gpu::math::integer::numeric::gcd_u32;

import nibe_gpu::math::integer::numeric::gcd_vec2i;

import nibe_gpu::math::integer::numeric::gcd_vec2u;

import nibe_gpu::math::integer::numeric::gcd_vec3i;

import nibe_gpu::math::integer::numeric::gcd_vec3u;

import nibe_gpu::math::integer::numeric::gcd_vec4i;

import nibe_gpu::math::integer::numeric::gcd_vec4u;

@expects(true)
fn test_gcd_zeros_i32() -> bool {
    return gcd_i32(0i, 0i) == 0u;
}

@expects(true)
fn test_gcd_zero_negative_i32() -> bool {
    return gcd_i32(0i, -7i) == 7u;
}

@expects(true)
fn test_gcd_negative_zero_i32() -> bool {
    return gcd_i32(-7i, 0i) == 7u;
}

@expects(true)
fn test_gcd_ones_i32() -> bool {
    return gcd_i32(1i, 1i) == 1u;
}

@expects(true)
fn test_gcd_minus_one_min_i32() -> bool {
    return gcd_i32(-1i, (-2147483647i - 1i)) == 1u;
}

@expects(true)
fn test_gcd_small_i32() -> bool {
    return gcd_i32(48i, 18i) == 6u;
}

@expects(true)
fn test_gcd_negative_a_i32() -> bool {
    return gcd_i32(-48i, 18i) == 6u;
}

@expects(true)
fn test_gcd_negative_b_i32() -> bool {
    return gcd_i32(48i, -18i) == 6u;
}

@expects(true)
fn test_gcd_both_negative_i32() -> bool {
    return gcd_i32(-48i, -18i) == 6u;
}

@expects(true)
fn test_gcd_coprime_i32() -> bool {
    return gcd_i32(17i, -5i) == 1u;
}

@expects(true)
fn test_gcd_max_max_i32() -> bool {
    return gcd_i32(2147483647i, 2147483647i) == 2147483647u;
}

@expects(true)
fn test_gcd_max_below_max_i32() -> bool {
    return gcd_i32(2147483647i, 2147483646i) == 1u;
}

@expects(true)
fn test_gcd_min_zero_i32() -> bool {
    return gcd_i32((-2147483647i - 1i), 0i) == 2147483648u;
}

@expects(true)
fn test_gcd_zero_min_i32() -> bool {
    return gcd_i32(0i, (-2147483647i - 1i)) == 2147483648u;
}

@expects(true)
fn test_gcd_min_min_i32() -> bool {
    return gcd_i32((-2147483647i - 1i), (-2147483647i - 1i)) == 2147483648u;
}

@expects(true)
fn test_gcd_min_max_i32() -> bool {
    return gcd_i32((-2147483647i - 1i), 2147483647i) == 1u;
}

@expects(true)
fn test_gcd_min_six_i32() -> bool {
    return gcd_i32((-2147483647i - 1i), 6i) == 2u;
}

@expects(true)
fn test_gcd_min_negative_power_of_two_i32() -> bool {
    return gcd_i32((-2147483647i - 1i), -1073741824i) == 1073741824u;
}

@expects(true)
fn test_gcd_fibonacci_i32() -> bool {
    return gcd_i32(1836311903i, 1134903170i) == 1u;
}

@expects(true)
fn test_gcd_fibonacci_swapped_negative_i32() -> bool {
    return gcd_i32(-1134903170i, -1836311903i) == 1u;
}

@expects(true)
fn test_gcd_zeros_u32() -> bool {
    return gcd_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_gcd_zero_left_u32() -> bool {
    return gcd_u32(0u, 7u) == 7u;
}

@expects(true)
fn test_gcd_zero_right_u32() -> bool {
    return gcd_u32(7u, 0u) == 7u;
}

@expects(true)
fn test_gcd_ones_u32() -> bool {
    return gcd_u32(1u, 1u) == 1u;
}

@expects(true)
fn test_gcd_one_max_u32() -> bool {
    return gcd_u32(1u, 4294967295u) == 1u;
}

@expects(true)
fn test_gcd_max_zero_u32() -> bool {
    return gcd_u32(4294967295u, 0u) == 4294967295u;
}

@expects(true)
fn test_gcd_max_max_u32() -> bool {
    return gcd_u32(4294967295u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_gcd_max_below_max_u32() -> bool {
    return gcd_u32(4294967295u, 4294967294u) == 1u;
}

@expects(true)
fn test_gcd_max_divisor_u32() -> bool {
    return gcd_u32(4294967295u, 65535u) == 65535u;
}

@expects(true)
fn test_gcd_near_max_shared_factor_u32() -> bool {
    return gcd_u32(4294967290u, 4294967285u) == 5u;
}

@expects(true)
fn test_gcd_near_max_shared_factor_swapped_u32() -> bool {
    return gcd_u32(4294967285u, 4294967290u) == 5u;
}

@expects(true)
fn test_gcd_small_u32() -> bool {
    return gcd_u32(48u, 18u) == 6u;
}

@expects(true)
fn test_gcd_small_swapped_u32() -> bool {
    return gcd_u32(18u, 48u) == 6u;
}

@expects(true)
fn test_gcd_several_steps_u32() -> bool {
    return gcd_u32(1071u, 462u) == 21u;
}

@expects(true)
fn test_gcd_coprime_u32() -> bool {
    return gcd_u32(17u, 5u) == 1u;
}

@expects(true)
fn test_gcd_high_bits_u32() -> bool {
    return gcd_u32(2147483648u, 3221225472u) == 1073741824u;
}

@expects(true)
fn test_gcd_high_bit_max_u32() -> bool {
    return gcd_u32(2147483648u, 4294967295u) == 1u;
}

@expects(true)
fn test_gcd_billions_u32() -> bool {
    return gcd_u32(3000000000u, 2000000000u) == 1000000000u;
}

@expects(true)
fn test_gcd_digits_u32() -> bool {
    return gcd_u32(1234567890u, 987654321u) == 9u;
}

@expects(true)
fn test_gcd_fibonacci_u32() -> bool {
    return gcd_u32(2971215073u, 1836311903u) == 1u;
}

@expects(true)
fn test_gcd_fibonacci_swapped_u32() -> bool {
    return gcd_u32(1836311903u, 2971215073u) == 1u;
}

@expects(vec2<bool>(true))
fn test_gcd_zeros_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(0i), vec2i(0i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_gcd_zero_negative_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(0i), vec2i(-7i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_gcd_negative_zero_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(-7i), vec2i(0i)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_gcd_ones_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(1i), vec2i(1i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_minus_one_min_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(-1i), vec2i((-2147483647i - 1i))) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_small_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(48i), vec2i(18i)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_negative_a_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(-48i), vec2i(18i)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_negative_b_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(48i), vec2i(-18i)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_both_negative_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(-48i), vec2i(-18i)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_coprime_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(17i), vec2i(-5i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_max_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_below_max_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(2147483647i), vec2i(2147483646i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_min_zero_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_gcd_zero_min_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(0i), vec2i((-2147483647i - 1i))) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_gcd_min_min_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i))) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_gcd_min_max_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_min_six_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i((-2147483647i - 1i)), vec2i(6i)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_gcd_min_negative_power_of_two_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1073741824i)) == vec2u(1073741824u);
}

@expects(vec2<bool>(true))
fn test_gcd_fibonacci_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(1836311903i), vec2i(1134903170i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_fibonacci_swapped_negative_vec2i() -> vec2<bool> {
    return gcd_vec2i(vec2i(-1134903170i), vec2i(-1836311903i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(-48i, (-2147483647i - 1i));
    let b = vec2i(18i, 6i);
    return gcd_vec2i(a, b) == vec2u(6u, 2u);
}

@expects(vec2<bool>(true))
fn test_gcd_zeros_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_gcd_zero_left_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(0u), vec2u(7u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_gcd_zero_right_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(7u), vec2u(0u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_gcd_ones_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(1u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_one_max_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_zero_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_max_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_below_max_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967295u), vec2u(4294967294u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_max_divisor_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967295u), vec2u(65535u)) == vec2u(65535u);
}

@expects(vec2<bool>(true))
fn test_gcd_near_max_shared_factor_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967290u), vec2u(4294967285u)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_gcd_near_max_shared_factor_swapped_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(4294967285u), vec2u(4294967290u)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_gcd_small_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(48u), vec2u(18u)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_small_swapped_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(18u), vec2u(48u)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_gcd_several_steps_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(1071u), vec2u(462u)) == vec2u(21u);
}

@expects(vec2<bool>(true))
fn test_gcd_coprime_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(17u), vec2u(5u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_high_bits_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(2147483648u), vec2u(3221225472u)) == vec2u(1073741824u);
}

@expects(vec2<bool>(true))
fn test_gcd_high_bit_max_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(2147483648u), vec2u(4294967295u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_billions_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(3000000000u), vec2u(2000000000u)) == vec2u(1000000000u);
}

@expects(vec2<bool>(true))
fn test_gcd_digits_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(1234567890u), vec2u(987654321u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_gcd_fibonacci_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(2971215073u), vec2u(1836311903u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_fibonacci_swapped_vec2u() -> vec2<bool> {
    return gcd_vec2u(vec2u(1836311903u), vec2u(2971215073u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_gcd_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(48u, 0u);
    let b = vec2u(18u, 7u);
    return gcd_vec2u(a, b) == vec2u(6u, 7u);
}

@expects(vec3<bool>(true))
fn test_gcd_zeros_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(0i), vec3i(0i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_gcd_zero_negative_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(0i), vec3i(-7i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_gcd_negative_zero_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(-7i), vec3i(0i)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_gcd_ones_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(1i), vec3i(1i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_minus_one_min_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(-1i), vec3i((-2147483647i - 1i))) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_small_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(48i), vec3i(18i)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_negative_a_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(-48i), vec3i(18i)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_negative_b_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(48i), vec3i(-18i)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_both_negative_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(-48i), vec3i(-18i)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_coprime_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(17i), vec3i(-5i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_max_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_below_max_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(2147483647i), vec3i(2147483646i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_min_zero_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_gcd_zero_min_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(0i), vec3i((-2147483647i - 1i))) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_gcd_min_min_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i))) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_gcd_min_max_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_min_six_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i((-2147483647i - 1i)), vec3i(6i)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_gcd_min_negative_power_of_two_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1073741824i)) == vec3u(1073741824u);
}

@expects(vec3<bool>(true))
fn test_gcd_fibonacci_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(1836311903i), vec3i(1134903170i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_fibonacci_swapped_negative_vec3i() -> vec3<bool> {
    return gcd_vec3i(vec3i(-1134903170i), vec3i(-1836311903i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(-48i, (-2147483647i - 1i), 0i);
    let b = vec3i(18i, 6i, -7i);
    return gcd_vec3i(a, b) == vec3u(6u, 2u, 7u);
}

@expects(vec3<bool>(true))
fn test_gcd_zeros_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_gcd_zero_left_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(0u), vec3u(7u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_gcd_zero_right_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(7u), vec3u(0u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_gcd_ones_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(1u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_one_max_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_zero_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_max_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_below_max_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967295u), vec3u(4294967294u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_max_divisor_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967295u), vec3u(65535u)) == vec3u(65535u);
}

@expects(vec3<bool>(true))
fn test_gcd_near_max_shared_factor_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967290u), vec3u(4294967285u)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_gcd_near_max_shared_factor_swapped_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(4294967285u), vec3u(4294967290u)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_gcd_small_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(48u), vec3u(18u)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_small_swapped_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(18u), vec3u(48u)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_gcd_several_steps_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(1071u), vec3u(462u)) == vec3u(21u);
}

@expects(vec3<bool>(true))
fn test_gcd_coprime_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(17u), vec3u(5u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_high_bits_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(2147483648u), vec3u(3221225472u)) == vec3u(1073741824u);
}

@expects(vec3<bool>(true))
fn test_gcd_high_bit_max_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(2147483648u), vec3u(4294967295u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_billions_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(3000000000u), vec3u(2000000000u)) == vec3u(1000000000u);
}

@expects(vec3<bool>(true))
fn test_gcd_digits_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(1234567890u), vec3u(987654321u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_gcd_fibonacci_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(2971215073u), vec3u(1836311903u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_fibonacci_swapped_vec3u() -> vec3<bool> {
    return gcd_vec3u(vec3u(1836311903u), vec3u(2971215073u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_gcd_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(48u, 0u, 4294967295u);
    let b = vec3u(18u, 7u, 65535u);
    return gcd_vec3u(a, b) == vec3u(6u, 7u, 65535u);
}

@expects(vec4<bool>(true))
fn test_gcd_zeros_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(0i), vec4i(0i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_gcd_zero_negative_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(0i), vec4i(-7i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_gcd_negative_zero_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(-7i), vec4i(0i)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_gcd_ones_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(1i), vec4i(1i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_minus_one_min_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(-1i), vec4i((-2147483647i - 1i))) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_small_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(48i), vec4i(18i)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_negative_a_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(-48i), vec4i(18i)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_negative_b_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(48i), vec4i(-18i)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_both_negative_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(-48i), vec4i(-18i)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_coprime_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(17i), vec4i(-5i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_max_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_below_max_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(2147483647i), vec4i(2147483646i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_min_zero_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_gcd_zero_min_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(0i), vec4i((-2147483647i - 1i))) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_gcd_min_min_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i))) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_gcd_min_max_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_min_six_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i((-2147483647i - 1i)), vec4i(6i)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_gcd_min_negative_power_of_two_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1073741824i)) == vec4u(1073741824u);
}

@expects(vec4<bool>(true))
fn test_gcd_fibonacci_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(1836311903i), vec4i(1134903170i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_fibonacci_swapped_negative_vec4i() -> vec4<bool> {
    return gcd_vec4i(vec4i(-1134903170i), vec4i(-1836311903i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(-48i, (-2147483647i - 1i), 0i, 1071i);
    let b = vec4i(18i, 6i, -7i, -462i);
    return gcd_vec4i(a, b) == vec4u(6u, 2u, 7u, 21u);
}

@expects(vec4<bool>(true))
fn test_gcd_zeros_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_gcd_zero_left_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(0u), vec4u(7u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_gcd_zero_right_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(7u), vec4u(0u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_gcd_ones_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(1u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_one_max_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_zero_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_max_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_below_max_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967295u), vec4u(4294967294u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_max_divisor_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967295u), vec4u(65535u)) == vec4u(65535u);
}

@expects(vec4<bool>(true))
fn test_gcd_near_max_shared_factor_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967290u), vec4u(4294967285u)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_gcd_near_max_shared_factor_swapped_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(4294967285u), vec4u(4294967290u)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_gcd_small_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(48u), vec4u(18u)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_small_swapped_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(18u), vec4u(48u)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_gcd_several_steps_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(1071u), vec4u(462u)) == vec4u(21u);
}

@expects(vec4<bool>(true))
fn test_gcd_coprime_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(17u), vec4u(5u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_high_bits_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(2147483648u), vec4u(3221225472u)) == vec4u(1073741824u);
}

@expects(vec4<bool>(true))
fn test_gcd_high_bit_max_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(2147483648u), vec4u(4294967295u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_billions_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(3000000000u), vec4u(2000000000u)) == vec4u(1000000000u);
}

@expects(vec4<bool>(true))
fn test_gcd_digits_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(1234567890u), vec4u(987654321u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_gcd_fibonacci_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(2971215073u), vec4u(1836311903u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_fibonacci_swapped_vec4u() -> vec4<bool> {
    return gcd_vec4u(vec4u(1836311903u), vec4u(2971215073u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_gcd_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(48u, 0u, 4294967295u, 1836311903u);
    let b = vec4u(18u, 7u, 65535u, 2971215073u);
    return gcd_vec4u(a, b) == vec4u(6u, 7u, 65535u, 1u);
}
