// Generated from src/shaders/math/integer/saturating_mul.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::saturating_mul_i32;

import nibe_gpu::math::integer::arith::saturating_mul_u32;

import nibe_gpu::math::integer::arith::saturating_mul_vec2i;

import nibe_gpu::math::integer::arith::saturating_mul_vec2u;

import nibe_gpu::math::integer::arith::saturating_mul_vec3i;

import nibe_gpu::math::integer::arith::saturating_mul_vec3u;

import nibe_gpu::math::integer::arith::saturating_mul_vec4i;

import nibe_gpu::math::integer::arith::saturating_mul_vec4u;

@expects(true)
fn test_saturating_mul_zeros_i32() -> bool {
    return saturating_mul_i32(0i, 0i) == 0i;
}

@expects(true)
fn test_saturating_mul_ones_i32() -> bool {
    return saturating_mul_i32(1i, 1i) == 1i;
}

@expects(true)
fn test_saturating_mul_small_positive_i32() -> bool {
    return saturating_mul_i32(5i, 7i) == 35i;
}

@expects(true)
fn test_saturating_mul_mixed_signs_i32() -> bool {
    return saturating_mul_i32(5i, -7i) == -35i;
}

@expects(true)
fn test_saturating_mul_both_negative_i32() -> bool {
    return saturating_mul_i32(-5i, -7i) == 35i;
}

@expects(true)
fn test_saturating_mul_max_zero_i32() -> bool {
    return saturating_mul_i32(2147483647i, 0i) == 0i;
}

@expects(true)
fn test_saturating_mul_min_zero_i32() -> bool {
    return saturating_mul_i32((-2147483647i - 1i), 0i) == 0i;
}

@expects(true)
fn test_saturating_mul_max_one_i32() -> bool {
    return saturating_mul_i32(2147483647i, 1i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_one_min_i32() -> bool {
    return saturating_mul_i32(1i, (-2147483647i - 1i)) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_max_minus_one_i32() -> bool {
    return saturating_mul_i32(2147483647i, -1i) == -2147483647i;
}

@expects(true)
fn test_saturating_mul_min_minus_one_i32() -> bool {
    return saturating_mul_i32((-2147483647i - 1i), -1i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_square_below_max_i32() -> bool {
    return saturating_mul_i32(46340i, 46340i) == 2147395600i;
}

@expects(true)
fn test_saturating_mul_square_past_max_i32() -> bool {
    return saturating_mul_i32(46341i, 46341i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_negative_square_past_max_i32() -> bool {
    return saturating_mul_i32(-46341i, -46341i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_below_max_i32() -> bool {
    return saturating_mul_i32(65536i, 32767i) == 2147418112i;
}

@expects(true)
fn test_saturating_mul_one_past_max_i32() -> bool {
    return saturating_mul_i32(32768i, 65536i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_exactly_min_i32() -> bool {
    return saturating_mul_i32(-32768i, 65536i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_exactly_min_swapped_i32() -> bool {
    return saturating_mul_i32(65536i, -32768i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_past_min_i32() -> bool {
    return saturating_mul_i32(-32769i, 65536i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_mixed_square_past_min_i32() -> bool {
    return saturating_mul_i32(-46341i, 46341i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_mixed_square_past_min_swapped_i32() -> bool {
    return saturating_mul_i32(46341i, -46341i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_doubles_exactly_min_i32() -> bool {
    return saturating_mul_i32(-1073741824i, 2i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_doubles_past_max_i32() -> bool {
    return saturating_mul_i32(1073741824i, 2i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_low_word_zero_past_max_i32() -> bool {
    return saturating_mul_i32(65536i, 65536i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_low_word_zero_past_min_i32() -> bool {
    return saturating_mul_i32(-65536i, 65536i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_max_max_i32() -> bool {
    return saturating_mul_i32(2147483647i, 2147483647i) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_min_min_i32() -> bool {
    return saturating_mul_i32((-2147483647i - 1i), (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_saturating_mul_max_min_i32() -> bool {
    return saturating_mul_i32(2147483647i, (-2147483647i - 1i)) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_min_max_i32() -> bool {
    return saturating_mul_i32((-2147483647i - 1i), 2147483647i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_mul_zeros_u32() -> bool {
    return saturating_mul_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_saturating_mul_ones_u32() -> bool {
    return saturating_mul_u32(1u, 1u) == 1u;
}

@expects(true)
fn test_saturating_mul_small_u32() -> bool {
    return saturating_mul_u32(5u, 7u) == 35u;
}

@expects(true)
fn test_saturating_mul_max_zero_u32() -> bool {
    return saturating_mul_u32(4294967295u, 0u) == 0u;
}

@expects(true)
fn test_saturating_mul_zero_max_u32() -> bool {
    return saturating_mul_u32(0u, 4294967295u) == 0u;
}

@expects(true)
fn test_saturating_mul_max_one_u32() -> bool {
    return saturating_mul_u32(4294967295u, 1u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_one_max_u32() -> bool {
    return saturating_mul_u32(1u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_below_max_u32() -> bool {
    return saturating_mul_u32(65536u, 65535u) == 4294901760u;
}

@expects(true)
fn test_saturating_mul_exactly_max_u32() -> bool {
    return saturating_mul_u32(65535u, 65537u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_exactly_max_thirds_u32() -> bool {
    return saturating_mul_u32(3u, 1431655765u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_one_past_max_thirds_u32() -> bool {
    return saturating_mul_u32(3u, 1431655766u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_low_word_zero_past_max_u32() -> bool {
    return saturating_mul_u32(65536u, 65536u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_doubles_below_max_u32() -> bool {
    return saturating_mul_u32(2147483647u, 2u) == 4294967294u;
}

@expects(true)
fn test_saturating_mul_doubles_past_max_u32() -> bool {
    return saturating_mul_u32(2147483648u, 2u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_max_two_u32() -> bool {
    return saturating_mul_u32(4294967295u, 2u) == 4294967295u;
}

@expects(true)
fn test_saturating_mul_max_max_u32() -> bool {
    return saturating_mul_u32(4294967295u, 4294967295u) == 4294967295u;
}

@expects(vec2<bool>(true))
fn test_saturating_mul_zeros_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(0i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_ones_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(1i), vec2i(1i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_small_positive_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(5i), vec2i(7i)) == vec2i(35i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_mixed_signs_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(5i), vec2i(-7i)) == vec2i(-35i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_both_negative_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-5i), vec2i(-7i)) == vec2i(35i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_zero_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(2147483647i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_min_zero_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_one_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(2147483647i), vec2i(1i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_one_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(1i), vec2i((-2147483647i - 1i)))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_minus_one_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(2147483647i), vec2i(-1i)) == vec2i(-2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_min_minus_one_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_square_below_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(46340i), vec2i(46340i)) == vec2i(2147395600i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_square_past_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(46341i), vec2i(46341i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_negative_square_past_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-46341i), vec2i(-46341i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_below_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(65536i), vec2i(32767i)) == vec2i(2147418112i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_one_past_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(32768i), vec2i(65536i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_exactly_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-32768i), vec2i(65536i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_exactly_min_swapped_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(65536i), vec2i(-32768i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_past_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-32769i), vec2i(65536i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_mixed_square_past_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-46341i), vec2i(46341i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_mixed_square_past_min_swapped_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(46341i), vec2i(-46341i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_doubles_exactly_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-1073741824i), vec2i(2i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_doubles_past_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(1073741824i), vec2i(2i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(65536i), vec2i(65536i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_low_word_zero_past_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(-65536i), vec2i(65536i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_min_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i)))
        == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_min_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i)))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_min_max_vec2i() -> vec2<bool> {
    return saturating_mul_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(46341i, -46341i);
    let b = vec2i(46341i, 46341i);
    return saturating_mul_vec2i(a, b) == vec2i(2147483647i, (-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_mul_zeros_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_ones_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(1u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_small_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(5u), vec2u(7u)) == vec2u(35u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_zero_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_zero_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_one_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(4294967295u), vec2u(1u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_one_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_below_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(65536u), vec2u(65535u)) == vec2u(4294901760u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_exactly_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(65535u), vec2u(65537u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_exactly_max_thirds_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(3u), vec2u(1431655765u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_one_past_max_thirds_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(3u), vec2u(1431655766u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(65536u), vec2u(65536u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_doubles_below_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(2147483647u), vec2u(2u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_doubles_past_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(2147483648u), vec2u(2u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_two_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(4294967295u), vec2u(2u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_max_max_vec2u() -> vec2<bool> {
    return saturating_mul_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_mul_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(65536u, 3u);
    let b = vec2u(65536u, 4u);
    return saturating_mul_vec2u(a, b) == vec2u(4294967295u, 12u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_zeros_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(0i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_ones_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(1i), vec3i(1i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_small_positive_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(5i), vec3i(7i)) == vec3i(35i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_mixed_signs_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(5i), vec3i(-7i)) == vec3i(-35i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_both_negative_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-5i), vec3i(-7i)) == vec3i(35i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_zero_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(2147483647i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_min_zero_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_one_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(2147483647i), vec3i(1i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_one_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(1i), vec3i((-2147483647i - 1i)))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_minus_one_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(2147483647i), vec3i(-1i)) == vec3i(-2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_min_minus_one_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_square_below_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(46340i), vec3i(46340i)) == vec3i(2147395600i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_square_past_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(46341i), vec3i(46341i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_negative_square_past_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-46341i), vec3i(-46341i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_below_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(65536i), vec3i(32767i)) == vec3i(2147418112i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_one_past_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(32768i), vec3i(65536i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_exactly_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-32768i), vec3i(65536i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_exactly_min_swapped_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(65536i), vec3i(-32768i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_past_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-32769i), vec3i(65536i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_mixed_square_past_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-46341i), vec3i(46341i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_mixed_square_past_min_swapped_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(46341i), vec3i(-46341i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_doubles_exactly_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-1073741824i), vec3i(2i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_doubles_past_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(1073741824i), vec3i(2i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(65536i), vec3i(65536i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_low_word_zero_past_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(-65536i), vec3i(65536i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_min_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i)))
        == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_min_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i)))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_min_max_vec3i() -> vec3<bool> {
    return saturating_mul_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_mul_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(46341i, -46341i, -5i);
    let b = vec3i(46341i, 46341i, 7i);
    return saturating_mul_vec3i(a, b) == vec3i(2147483647i, (-2147483647i - 1i), -35i);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_zeros_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_ones_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(1u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_small_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(5u), vec3u(7u)) == vec3u(35u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_zero_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_zero_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_one_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(4294967295u), vec3u(1u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_one_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_below_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(65536u), vec3u(65535u)) == vec3u(4294901760u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_exactly_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(65535u), vec3u(65537u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_exactly_max_thirds_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(3u), vec3u(1431655765u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_one_past_max_thirds_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(3u), vec3u(1431655766u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(65536u), vec3u(65536u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_doubles_below_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(2147483647u), vec3u(2u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_doubles_past_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(2147483648u), vec3u(2u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_two_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(4294967295u), vec3u(2u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_max_max_vec3u() -> vec3<bool> {
    return saturating_mul_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_mul_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(65536u, 3u, 65535u);
    let b = vec3u(65536u, 4u, 65537u);
    return saturating_mul_vec3u(a, b) == vec3u(4294967295u, 12u, 4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_zeros_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(0i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_ones_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(1i), vec4i(1i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_small_positive_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(5i), vec4i(7i)) == vec4i(35i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_mixed_signs_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(5i), vec4i(-7i)) == vec4i(-35i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_both_negative_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-5i), vec4i(-7i)) == vec4i(35i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_zero_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(2147483647i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_min_zero_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_one_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(2147483647i), vec4i(1i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_one_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(1i), vec4i((-2147483647i - 1i)))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_minus_one_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(2147483647i), vec4i(-1i)) == vec4i(-2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_min_minus_one_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_square_below_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(46340i), vec4i(46340i)) == vec4i(2147395600i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_square_past_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(46341i), vec4i(46341i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_negative_square_past_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-46341i), vec4i(-46341i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_below_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(65536i), vec4i(32767i)) == vec4i(2147418112i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_one_past_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(32768i), vec4i(65536i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_exactly_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-32768i), vec4i(65536i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_exactly_min_swapped_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(65536i), vec4i(-32768i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_past_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-32769i), vec4i(65536i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_mixed_square_past_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-46341i), vec4i(46341i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_mixed_square_past_min_swapped_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(46341i), vec4i(-46341i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_doubles_exactly_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-1073741824i), vec4i(2i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_doubles_past_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(1073741824i), vec4i(2i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(65536i), vec4i(65536i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_low_word_zero_past_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(-65536i), vec4i(65536i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_min_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i)))
        == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_min_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i)))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_min_max_vec4i() -> vec4<bool> {
    return saturating_mul_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(46341i, -46341i, -5i, 65536i);
    let b = vec4i(46341i, 46341i, 7i, -32768i);
    return saturating_mul_vec4i(a, b)
        == vec4i(2147483647i, (-2147483647i - 1i), -35i, (-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_mul_zeros_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_ones_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(1u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_small_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(5u), vec4u(7u)) == vec4u(35u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_zero_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_zero_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_one_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(4294967295u), vec4u(1u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_one_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_below_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(65536u), vec4u(65535u)) == vec4u(4294901760u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_exactly_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(65535u), vec4u(65537u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_exactly_max_thirds_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(3u), vec4u(1431655765u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_one_past_max_thirds_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(3u), vec4u(1431655766u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_low_word_zero_past_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(65536u), vec4u(65536u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_doubles_below_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(2147483647u), vec4u(2u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_doubles_past_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(2147483648u), vec4u(2u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_two_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(4294967295u), vec4u(2u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_max_max_vec4u() -> vec4<bool> {
    return saturating_mul_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_mul_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(65536u, 3u, 65535u, 0u);
    let b = vec4u(65536u, 4u, 65537u, 4294967295u);
    return saturating_mul_vec4u(a, b) == vec4u(4294967295u, 12u, 4294967295u, 0u);
}
