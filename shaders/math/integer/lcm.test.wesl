// Generated from src/shaders/math/integer/lcm.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::numeric::lcm_i32;

import nibe_gpu::math::integer::numeric::lcm_u32;

import nibe_gpu::math::integer::numeric::lcm_vec2i;

import nibe_gpu::math::integer::numeric::lcm_vec2u;

import nibe_gpu::math::integer::numeric::lcm_vec3i;

import nibe_gpu::math::integer::numeric::lcm_vec3u;

import nibe_gpu::math::integer::numeric::lcm_vec4i;

import nibe_gpu::math::integer::numeric::lcm_vec4u;

@expects(true)
fn test_lcm_zeros_i32() -> bool {
    return lcm_i32(0i, 0i) == 0u;
}

@expects(true)
fn test_lcm_zero_negative_i32() -> bool {
    return lcm_i32(0i, -5i) == 0u;
}

@expects(true)
fn test_lcm_negative_zero_i32() -> bool {
    return lcm_i32(-5i, 0i) == 0u;
}

@expects(true)
fn test_lcm_zero_min_i32() -> bool {
    return lcm_i32(0i, (-2147483647i - 1i)) == 0u;
}

@expects(true)
fn test_lcm_ones_i32() -> bool {
    return lcm_i32(1i, 1i) == 1u;
}

@expects(true)
fn test_lcm_small_i32() -> bool {
    return lcm_i32(6i, 4i) == 12u;
}

@expects(true)
fn test_lcm_negative_a_i32() -> bool {
    return lcm_i32(-6i, 4i) == 12u;
}

@expects(true)
fn test_lcm_negative_b_i32() -> bool {
    return lcm_i32(6i, -4i) == 12u;
}

@expects(true)
fn test_lcm_both_negative_i32() -> bool {
    return lcm_i32(-6i, -4i) == 12u;
}

@expects(true)
fn test_lcm_equal_negative_i32() -> bool {
    return lcm_i32(-65536i, -65536i) == 65536u;
}

@expects(true)
fn test_lcm_near_signed_max_i32() -> bool {
    return lcm_i32(-46341i, 46340i) == 2147441940u;
}

@expects(true)
fn test_lcm_max_max_i32() -> bool {
    return lcm_i32(2147483647i, 2147483647i) == 2147483647u;
}

@expects(true)
fn test_lcm_max_two_i32() -> bool {
    return lcm_i32(2147483647i, 2i) == 4294967294u;
}

@expects(true)
fn test_lcm_min_one_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), 1i) == 2147483648u;
}

@expects(true)
fn test_lcm_min_minus_one_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), -1i) == 2147483648u;
}

@expects(true)
fn test_lcm_min_two_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), 2i) == 2147483648u;
}

@expects(true)
fn test_lcm_min_min_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), (-2147483647i - 1i)) == 2147483648u;
}

@expects(true)
fn test_lcm_min_three_wraps_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), 3i) == 2147483648u;
}

@expects(true)
fn test_lcm_min_max_wraps_i32() -> bool {
    return lcm_i32((-2147483647i - 1i), 2147483647i) == 2147483648u;
}

@expects(true)
fn test_lcm_max_below_max_wraps_i32() -> bool {
    return lcm_i32(2147483647i, 2147483646i) == 2147483650u;
}

@expects(true)
fn test_lcm_zeros_u32() -> bool {
    return lcm_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_lcm_zero_left_u32() -> bool {
    return lcm_u32(0u, 5u) == 0u;
}

@expects(true)
fn test_lcm_zero_right_u32() -> bool {
    return lcm_u32(5u, 0u) == 0u;
}

@expects(true)
fn test_lcm_zero_max_u32() -> bool {
    return lcm_u32(0u, 4294967295u) == 0u;
}

@expects(true)
fn test_lcm_ones_u32() -> bool {
    return lcm_u32(1u, 1u) == 1u;
}

@expects(true)
fn test_lcm_one_max_u32() -> bool {
    return lcm_u32(1u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_lcm_max_max_u32() -> bool {
    return lcm_u32(4294967295u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_lcm_small_u32() -> bool {
    return lcm_u32(6u, 4u) == 12u;
}

@expects(true)
fn test_lcm_small_swapped_u32() -> bool {
    return lcm_u32(4u, 6u) == 12u;
}

@expects(true)
fn test_lcm_shared_factor_u32() -> bool {
    return lcm_u32(21u, 6u) == 42u;
}

@expects(true)
fn test_lcm_millions_u32() -> bool {
    return lcm_u32(1000000u, 1500000u) == 3000000u;
}

@expects(true)
fn test_lcm_equal_product_overflows_u32() -> bool {
    return lcm_u32(65536u, 65536u) == 65536u;
}

@expects(true)
fn test_lcm_equal_hundred_thousand_u32() -> bool {
    return lcm_u32(100000u, 100000u) == 100000u;
}

@expects(true)
fn test_lcm_fits_signed_u32() -> bool {
    return lcm_u32(46341u, 46340u) == 2147441940u;
}

@expects(true)
fn test_lcm_high_bit_u32() -> bool {
    return lcm_u32(2147483648u, 2u) == 2147483648u;
}

@expects(true)
fn test_lcm_below_max_u32() -> bool {
    return lcm_u32(2147483647u, 2u) == 4294967294u;
}

@expects(true)
fn test_lcm_exactly_max_u32() -> bool {
    return lcm_u32(65535u, 65537u) == 4294967295u;
}

@expects(true)
fn test_lcm_one_past_max_wraps_u32() -> bool {
    return lcm_u32(65536u, 65537u) == 65536u;
}

@expects(true)
fn test_lcm_high_bit_three_wraps_u32() -> bool {
    return lcm_u32(2147483648u, 3u) == 2147483648u;
}

@expects(true)
fn test_lcm_decimal_wraps_u32() -> bool {
    return lcm_u32(99999u, 100000u) == 1409965408u;
}

@expects(true)
fn test_lcm_max_below_max_wraps_u32() -> bool {
    return lcm_u32(4294967295u, 4294967294u) == 2u;
}

@expects(true)
fn test_lcm_large_primes_wrap_u32() -> bool {
    return lcm_u32(4294967291u, 4294967279u) == 85u;
}

// `4294967291` is prime, so its least common multiple with any smaller `b`
// is the product, wrapped modulo 2^32. `b` is known only at run time.
@expects(true)
fn test_lcm_constant_prime_by_lane_u32(lane: u32) -> bool {
    let b = lane + 1u;
    return lcm_u32(4294967291u, b) == 4294967291u * b;
}

@expects(vec2<bool>(true))
fn test_lcm_zeros_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(0i), vec2i(0i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_zero_negative_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(0i), vec2i(-5i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_negative_zero_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(-5i), vec2i(0i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_zero_min_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(0i), vec2i((-2147483647i - 1i))) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_ones_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(1i), vec2i(1i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_lcm_small_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(6i), vec2i(4i)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_negative_a_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(-6i), vec2i(4i)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_negative_b_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(6i), vec2i(-4i)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_both_negative_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(-6i), vec2i(-4i)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_equal_negative_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(-65536i), vec2i(-65536i)) == vec2u(65536u);
}

@expects(vec2<bool>(true))
fn test_lcm_near_signed_max_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(-46341i), vec2i(46340i)) == vec2u(2147441940u);
}

@expects(vec2<bool>(true))
fn test_lcm_max_max_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_lcm_max_two_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(2147483647i), vec2i(2i)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_one_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i(1i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_minus_one_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_two_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i(2i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_min_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i))) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_three_wraps_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i(3i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_min_max_wraps_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_max_below_max_wraps_vec2i() -> vec2<bool> {
    return lcm_vec2i(vec2i(2147483647i), vec2i(2147483646i)) == vec2u(2147483650u);
}

@expects(vec2<bool>(true))
fn test_lcm_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(-6i, (-2147483647i - 1i));
    let b = vec2i(4i, 1i);
    return lcm_vec2i(a, b) == vec2u(12u, 2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_zeros_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_zero_left_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(0u), vec2u(5u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_zero_right_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(5u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_zero_max_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_lcm_ones_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(1u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_lcm_one_max_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_lcm_max_max_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_lcm_small_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(6u), vec2u(4u)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_small_swapped_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(4u), vec2u(6u)) == vec2u(12u);
}

@expects(vec2<bool>(true))
fn test_lcm_shared_factor_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(21u), vec2u(6u)) == vec2u(42u);
}

@expects(vec2<bool>(true))
fn test_lcm_millions_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(1000000u), vec2u(1500000u)) == vec2u(3000000u);
}

@expects(vec2<bool>(true))
fn test_lcm_equal_product_overflows_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(65536u), vec2u(65536u)) == vec2u(65536u);
}

@expects(vec2<bool>(true))
fn test_lcm_equal_hundred_thousand_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(100000u), vec2u(100000u)) == vec2u(100000u);
}

@expects(vec2<bool>(true))
fn test_lcm_fits_signed_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(46341u), vec2u(46340u)) == vec2u(2147441940u);
}

@expects(vec2<bool>(true))
fn test_lcm_high_bit_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(2147483648u), vec2u(2u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_below_max_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(2147483647u), vec2u(2u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_lcm_exactly_max_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(65535u), vec2u(65537u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_lcm_one_past_max_wraps_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(65536u), vec2u(65537u)) == vec2u(65536u);
}

@expects(vec2<bool>(true))
fn test_lcm_high_bit_three_wraps_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(2147483648u), vec2u(3u)) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_lcm_decimal_wraps_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(99999u), vec2u(100000u)) == vec2u(1409965408u);
}

@expects(vec2<bool>(true))
fn test_lcm_max_below_max_wraps_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(4294967295u), vec2u(4294967294u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_lcm_large_primes_wrap_vec2u() -> vec2<bool> {
    return lcm_vec2u(vec2u(4294967291u), vec2u(4294967279u)) == vec2u(85u);
}

@expects(vec2<bool>(true))
fn test_lcm_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(6u, 65536u);
    let b = vec2u(4u, 65537u);
    return lcm_vec2u(a, b) == vec2u(12u, 65536u);
}

// `4294967291` is prime, so its least common multiple with any smaller `b`
// is the product, wrapped modulo 2^32. `b` is known only at run time.
@expects(vec2<bool>(true))
fn test_lcm_constant_prime_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let b = vec2u(lane + 1u, lane + 2u);
    return lcm_vec2u(vec2u(4294967291u), b) == vec2u(4294967291u) * b;
}

@expects(vec3<bool>(true))
fn test_lcm_zeros_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(0i), vec3i(0i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zero_negative_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(0i), vec3i(-5i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_negative_zero_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(-5i), vec3i(0i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zero_min_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(0i), vec3i((-2147483647i - 1i))) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_ones_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(1i), vec3i(1i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_lcm_small_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(6i), vec3i(4i)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_negative_a_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(-6i), vec3i(4i)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_negative_b_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(6i), vec3i(-4i)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_both_negative_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(-6i), vec3i(-4i)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_equal_negative_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(-65536i), vec3i(-65536i)) == vec3u(65536u);
}

@expects(vec3<bool>(true))
fn test_lcm_near_signed_max_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(-46341i), vec3i(46340i)) == vec3u(2147441940u);
}

@expects(vec3<bool>(true))
fn test_lcm_max_max_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_lcm_max_two_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(2147483647i), vec3i(2i)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_one_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i(1i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_minus_one_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_two_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i(2i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_min_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i))) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_three_wraps_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i(3i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_min_max_wraps_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_max_below_max_wraps_vec3i() -> vec3<bool> {
    return lcm_vec3i(vec3i(2147483647i), vec3i(2147483646i)) == vec3u(2147483650u);
}

@expects(vec3<bool>(true))
fn test_lcm_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(-6i, (-2147483647i - 1i), 0i);
    let b = vec3i(4i, 1i, -9i);
    return lcm_vec3i(a, b) == vec3u(12u, 2147483648u, 0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zeros_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zero_left_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(0u), vec3u(5u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zero_right_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(5u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_zero_max_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_lcm_ones_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(1u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_lcm_one_max_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_lcm_max_max_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_lcm_small_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(6u), vec3u(4u)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_small_swapped_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(4u), vec3u(6u)) == vec3u(12u);
}

@expects(vec3<bool>(true))
fn test_lcm_shared_factor_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(21u), vec3u(6u)) == vec3u(42u);
}

@expects(vec3<bool>(true))
fn test_lcm_millions_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(1000000u), vec3u(1500000u)) == vec3u(3000000u);
}

@expects(vec3<bool>(true))
fn test_lcm_equal_product_overflows_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(65536u), vec3u(65536u)) == vec3u(65536u);
}

@expects(vec3<bool>(true))
fn test_lcm_equal_hundred_thousand_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(100000u), vec3u(100000u)) == vec3u(100000u);
}

@expects(vec3<bool>(true))
fn test_lcm_fits_signed_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(46341u), vec3u(46340u)) == vec3u(2147441940u);
}

@expects(vec3<bool>(true))
fn test_lcm_high_bit_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(2147483648u), vec3u(2u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_below_max_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(2147483647u), vec3u(2u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_lcm_exactly_max_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(65535u), vec3u(65537u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_lcm_one_past_max_wraps_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(65536u), vec3u(65537u)) == vec3u(65536u);
}

@expects(vec3<bool>(true))
fn test_lcm_high_bit_three_wraps_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(2147483648u), vec3u(3u)) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_lcm_decimal_wraps_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(99999u), vec3u(100000u)) == vec3u(1409965408u);
}

@expects(vec3<bool>(true))
fn test_lcm_max_below_max_wraps_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(4294967295u), vec3u(4294967294u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_lcm_large_primes_wrap_vec3u() -> vec3<bool> {
    return lcm_vec3u(vec3u(4294967291u), vec3u(4294967279u)) == vec3u(85u);
}

@expects(vec3<bool>(true))
fn test_lcm_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(6u, 65536u, 0u);
    let b = vec3u(4u, 65537u, 9u);
    return lcm_vec3u(a, b) == vec3u(12u, 65536u, 0u);
}

// `4294967291` is prime, so its least common multiple with any smaller `b`
// is the product, wrapped modulo 2^32. `b` is known only at run time.
@expects(vec3<bool>(true))
fn test_lcm_constant_prime_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let b = vec3u(lane + 1u, lane + 2u, lane + 3u);
    return lcm_vec3u(vec3u(4294967291u), b) == vec3u(4294967291u) * b;
}

@expects(vec4<bool>(true))
fn test_lcm_zeros_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(0i), vec4i(0i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_zero_negative_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(0i), vec4i(-5i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_negative_zero_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(-5i), vec4i(0i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_zero_min_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(0i), vec4i((-2147483647i - 1i))) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_ones_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(1i), vec4i(1i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_lcm_small_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(6i), vec4i(4i)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_negative_a_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(-6i), vec4i(4i)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_negative_b_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(6i), vec4i(-4i)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_both_negative_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(-6i), vec4i(-4i)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_equal_negative_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(-65536i), vec4i(-65536i)) == vec4u(65536u);
}

@expects(vec4<bool>(true))
fn test_lcm_near_signed_max_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(-46341i), vec4i(46340i)) == vec4u(2147441940u);
}

@expects(vec4<bool>(true))
fn test_lcm_max_max_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_lcm_max_two_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(2147483647i), vec4i(2i)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_one_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i(1i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_minus_one_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_two_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i(2i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_min_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i))) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_three_wraps_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i(3i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_min_max_wraps_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_max_below_max_wraps_vec4i() -> vec4<bool> {
    return lcm_vec4i(vec4i(2147483647i), vec4i(2147483646i)) == vec4u(2147483650u);
}

@expects(vec4<bool>(true))
fn test_lcm_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(-6i, (-2147483647i - 1i), 0i, 2147483647i);
    let b = vec4i(4i, 1i, -9i, 2i);
    return lcm_vec4i(a, b) == vec4u(12u, 2147483648u, 0u, 4294967294u);
}

@expects(vec4<bool>(true))
fn test_lcm_zeros_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_zero_left_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(0u), vec4u(5u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_zero_right_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(5u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_zero_max_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_lcm_ones_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(1u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_lcm_one_max_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_lcm_max_max_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_lcm_small_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(6u), vec4u(4u)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_small_swapped_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(4u), vec4u(6u)) == vec4u(12u);
}

@expects(vec4<bool>(true))
fn test_lcm_shared_factor_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(21u), vec4u(6u)) == vec4u(42u);
}

@expects(vec4<bool>(true))
fn test_lcm_millions_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(1000000u), vec4u(1500000u)) == vec4u(3000000u);
}

@expects(vec4<bool>(true))
fn test_lcm_equal_product_overflows_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(65536u), vec4u(65536u)) == vec4u(65536u);
}

@expects(vec4<bool>(true))
fn test_lcm_equal_hundred_thousand_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(100000u), vec4u(100000u)) == vec4u(100000u);
}

@expects(vec4<bool>(true))
fn test_lcm_fits_signed_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(46341u), vec4u(46340u)) == vec4u(2147441940u);
}

@expects(vec4<bool>(true))
fn test_lcm_high_bit_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(2147483648u), vec4u(2u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_below_max_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(2147483647u), vec4u(2u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_lcm_exactly_max_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(65535u), vec4u(65537u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_lcm_one_past_max_wraps_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(65536u), vec4u(65537u)) == vec4u(65536u);
}

@expects(vec4<bool>(true))
fn test_lcm_high_bit_three_wraps_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(2147483648u), vec4u(3u)) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_lcm_decimal_wraps_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(99999u), vec4u(100000u)) == vec4u(1409965408u);
}

@expects(vec4<bool>(true))
fn test_lcm_max_below_max_wraps_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(4294967295u), vec4u(4294967294u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_lcm_large_primes_wrap_vec4u() -> vec4<bool> {
    return lcm_vec4u(vec4u(4294967291u), vec4u(4294967279u)) == vec4u(85u);
}

@expects(vec4<bool>(true))
fn test_lcm_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(6u, 65536u, 0u, 65535u);
    let b = vec4u(4u, 65537u, 9u, 65537u);
    return lcm_vec4u(a, b) == vec4u(12u, 65536u, 0u, 4294967295u);
}

// `4294967291` is prime, so its least common multiple with any smaller `b`
// is the product, wrapped modulo 2^32. `b` is known only at run time.
@expects(vec4<bool>(true))
fn test_lcm_constant_prime_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let b = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    return lcm_vec4u(vec4u(4294967291u), b) == vec4u(4294967291u) * b;
}
