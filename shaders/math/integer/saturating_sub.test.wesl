// Generated from src/shaders/math/integer/saturating_sub.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::saturating_sub_i32;

import nibe_gpu::math::integer::arith::saturating_sub_u32;

import nibe_gpu::math::integer::arith::saturating_sub_vec2i;

import nibe_gpu::math::integer::arith::saturating_sub_vec2u;

import nibe_gpu::math::integer::arith::saturating_sub_vec3i;

import nibe_gpu::math::integer::arith::saturating_sub_vec3u;

import nibe_gpu::math::integer::arith::saturating_sub_vec4i;

import nibe_gpu::math::integer::arith::saturating_sub_vec4u;

@expects(true)
fn test_saturating_sub_zeros_i32() -> bool {
    return saturating_sub_i32(0i, 0i) == 0i;
}

@expects(true)
fn test_saturating_sub_ones_i32() -> bool {
    return saturating_sub_i32(1i, 1i) == 0i;
}

@expects(true)
fn test_saturating_sub_negative_result_i32() -> bool {
    return saturating_sub_i32(5i, 7i) == -2i;
}

@expects(true)
fn test_saturating_sub_both_negative_i32() -> bool {
    return saturating_sub_i32(-5i, -7i) == 2i;
}

@expects(true)
fn test_saturating_sub_max_max_i32() -> bool {
    return saturating_sub_i32(2147483647i, 2147483647i) == 0i;
}

@expects(true)
fn test_saturating_sub_min_min_i32() -> bool {
    return saturating_sub_i32((-2147483647i - 1i), (-2147483647i - 1i)) == 0i;
}

@expects(true)
fn test_saturating_sub_max_zero_i32() -> bool {
    return saturating_sub_i32(2147483647i, 0i) == 2147483647i;
}

@expects(true)
fn test_saturating_sub_min_zero_i32() -> bool {
    return saturating_sub_i32((-2147483647i - 1i), 0i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_below_max_i32() -> bool {
    return saturating_sub_i32(-2i, (-2147483647i - 1i)) == 2147483646i;
}

@expects(true)
fn test_saturating_sub_exactly_max_i32() -> bool {
    return saturating_sub_i32(-1i, (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_saturating_sub_one_past_max_i32() -> bool {
    return saturating_sub_i32(0i, (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_saturating_sub_max_minus_one_i32() -> bool {
    return saturating_sub_i32(2147483647i, -1i) == 2147483647i;
}

@expects(true)
fn test_saturating_sub_max_min_i32() -> bool {
    return saturating_sub_i32(2147483647i, (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_saturating_sub_above_min_i32() -> bool {
    return saturating_sub_i32(-2147483646i, 1i) == -2147483647i;
}

@expects(true)
fn test_saturating_sub_exactly_min_i32() -> bool {
    return saturating_sub_i32(-2i, 2147483646i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_one_past_min_i32() -> bool {
    return saturating_sub_i32(-2i, 2147483647i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_minus_one_max_i32() -> bool {
    return saturating_sub_i32(-1i, 2147483647i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_zero_max_i32() -> bool {
    return saturating_sub_i32(0i, 2147483647i) == -2147483647i;
}

@expects(true)
fn test_saturating_sub_min_one_i32() -> bool {
    return saturating_sub_i32((-2147483647i - 1i), 1i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_min_max_i32() -> bool {
    return saturating_sub_i32((-2147483647i - 1i), 2147483647i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_sub_zeros_u32() -> bool {
    return saturating_sub_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_saturating_sub_one_zero_u32() -> bool {
    return saturating_sub_u32(1u, 0u) == 1u;
}

@expects(true)
fn test_saturating_sub_ordinary_u32() -> bool {
    return saturating_sub_u32(5u, 3u) == 2u;
}

@expects(true)
fn test_saturating_sub_above_zero_u32() -> bool {
    return saturating_sub_u32(2u, 1u) == 1u;
}

@expects(true)
fn test_saturating_sub_exactly_zero_u32() -> bool {
    return saturating_sub_u32(1u, 1u) == 0u;
}

@expects(true)
fn test_saturating_sub_one_past_zero_u32() -> bool {
    return saturating_sub_u32(1u, 2u) == 0u;
}

@expects(true)
fn test_saturating_sub_zero_one_u32() -> bool {
    return saturating_sub_u32(0u, 1u) == 0u;
}

@expects(true)
fn test_saturating_sub_reversed_u32() -> bool {
    return saturating_sub_u32(3u, 5u) == 0u;
}

@expects(true)
fn test_saturating_sub_max_zero_u32() -> bool {
    return saturating_sub_u32(4294967295u, 0u) == 4294967295u;
}

@expects(true)
fn test_saturating_sub_max_max_u32() -> bool {
    return saturating_sub_u32(4294967295u, 4294967295u) == 0u;
}

@expects(true)
fn test_saturating_sub_max_one_u32() -> bool {
    return saturating_sub_u32(4294967295u, 1u) == 4294967294u;
}

@expects(true)
fn test_saturating_sub_zero_max_u32() -> bool {
    return saturating_sub_u32(0u, 4294967295u) == 0u;
}

@expects(true)
fn test_saturating_sub_below_max_by_max_u32() -> bool {
    return saturating_sub_u32(4294967294u, 4294967295u) == 0u;
}

@expects(vec2<bool>(true))
fn test_saturating_sub_zeros_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(0i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_ones_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(1i), vec2i(1i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_negative_result_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(5i), vec2i(7i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_both_negative_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-5i), vec2i(-7i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_min_min_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i)))
        == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_zero_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(2147483647i), vec2i(0i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_min_zero_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_below_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-2i), vec2i((-2147483647i - 1i))) == vec2i(2147483646i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_exactly_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-1i), vec2i((-2147483647i - 1i))) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_one_past_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(0i), vec2i((-2147483647i - 1i))) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_minus_one_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(2147483647i), vec2i(-1i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_min_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i)))
        == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_above_min_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-2147483646i), vec2i(1i)) == vec2i(-2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_exactly_min_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-2i), vec2i(2147483646i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_one_past_min_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-2i), vec2i(2147483647i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_minus_one_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(-1i), vec2i(2147483647i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_zero_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i(0i), vec2i(2147483647i)) == vec2i(-2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_min_one_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i((-2147483647i - 1i)), vec2i(1i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_min_max_vec2i() -> vec2<bool> {
    return saturating_sub_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(0i, -2i);
    let b = vec2i((-2147483647i - 1i), 2147483647i);
    return saturating_sub_vec2i(a, b) == vec2i(2147483647i, (-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_sub_zeros_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_one_zero_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(1u), vec2u(0u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_ordinary_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(5u), vec2u(3u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_above_zero_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(2u), vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_exactly_zero_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(1u), vec2u(1u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_one_past_zero_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(1u), vec2u(2u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_zero_one_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(0u), vec2u(1u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_reversed_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(3u), vec2u(5u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_zero_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_max_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_max_one_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(4294967295u), vec2u(1u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_zero_max_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_below_max_by_max_vec2u() -> vec2<bool> {
    return saturating_sub_vec2u(vec2u(4294967294u), vec2u(4294967295u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_sub_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(3u, 9u);
    let b = vec2u(4u, 2u);
    return saturating_sub_vec2u(a, b) == vec2u(0u, 7u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_zeros_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(0i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_ones_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(1i), vec3i(1i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_negative_result_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(5i), vec3i(7i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_both_negative_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-5i), vec3i(-7i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_min_min_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i)))
        == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_zero_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(2147483647i), vec3i(0i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_min_zero_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_below_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-2i), vec3i((-2147483647i - 1i))) == vec3i(2147483646i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_exactly_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-1i), vec3i((-2147483647i - 1i))) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_one_past_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(0i), vec3i((-2147483647i - 1i))) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_minus_one_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(2147483647i), vec3i(-1i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_min_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i)))
        == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_above_min_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-2147483646i), vec3i(1i)) == vec3i(-2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_exactly_min_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-2i), vec3i(2147483646i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_one_past_min_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-2i), vec3i(2147483647i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_minus_one_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(-1i), vec3i(2147483647i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_zero_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i(0i), vec3i(2147483647i)) == vec3i(-2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_min_one_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i((-2147483647i - 1i)), vec3i(1i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_min_max_vec3i() -> vec3<bool> {
    return saturating_sub_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_sub_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(0i, -2i, 5i);
    let b = vec3i((-2147483647i - 1i), 2147483647i, 7i);
    return saturating_sub_vec3i(a, b) == vec3i(2147483647i, (-2147483647i - 1i), -2i);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_zeros_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_one_zero_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(1u), vec3u(0u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_ordinary_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(5u), vec3u(3u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_above_zero_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(2u), vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_exactly_zero_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(1u), vec3u(1u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_one_past_zero_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(1u), vec3u(2u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_zero_one_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(0u), vec3u(1u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_reversed_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(3u), vec3u(5u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_zero_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_max_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_max_one_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(4294967295u), vec3u(1u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_zero_max_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_below_max_by_max_vec3u() -> vec3<bool> {
    return saturating_sub_vec3u(vec3u(4294967294u), vec3u(4294967295u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_sub_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(3u, 9u, 0u);
    let b = vec3u(4u, 2u, 4294967295u);
    return saturating_sub_vec3u(a, b) == vec3u(0u, 7u, 0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_zeros_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(0i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_ones_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(1i), vec4i(1i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_negative_result_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(5i), vec4i(7i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_both_negative_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-5i), vec4i(-7i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_min_min_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i)))
        == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_zero_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(2147483647i), vec4i(0i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_min_zero_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_below_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-2i), vec4i((-2147483647i - 1i))) == vec4i(2147483646i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_exactly_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-1i), vec4i((-2147483647i - 1i))) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_one_past_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(0i), vec4i((-2147483647i - 1i))) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_minus_one_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(2147483647i), vec4i(-1i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_min_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i)))
        == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_above_min_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-2147483646i), vec4i(1i)) == vec4i(-2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_exactly_min_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-2i), vec4i(2147483646i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_one_past_min_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-2i), vec4i(2147483647i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_minus_one_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(-1i), vec4i(2147483647i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_zero_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i(0i), vec4i(2147483647i)) == vec4i(-2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_min_one_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i((-2147483647i - 1i)), vec4i(1i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_min_max_vec4i() -> vec4<bool> {
    return saturating_sub_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_sub_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(0i, -2i, 5i, (-2147483647i - 1i));
    let b = vec4i((-2147483647i - 1i), 2147483647i, 7i, (-2147483647i - 1i));
    return saturating_sub_vec4i(a, b) == vec4i(2147483647i, (-2147483647i - 1i), -2i, 0i);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_zeros_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_one_zero_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(1u), vec4u(0u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_ordinary_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(5u), vec4u(3u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_above_zero_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(2u), vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_exactly_zero_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(1u), vec4u(1u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_one_past_zero_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(1u), vec4u(2u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_zero_one_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(0u), vec4u(1u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_reversed_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(3u), vec4u(5u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_zero_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_max_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_max_one_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(4294967295u), vec4u(1u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_zero_max_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_below_max_by_max_vec4u() -> vec4<bool> {
    return saturating_sub_vec4u(vec4u(4294967294u), vec4u(4294967295u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_sub_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(3u, 9u, 0u, 4294967295u);
    let b = vec4u(4u, 2u, 4294967295u, 1u);
    return saturating_sub_vec4u(a, b) == vec4u(0u, 7u, 0u, 4294967294u);
}
