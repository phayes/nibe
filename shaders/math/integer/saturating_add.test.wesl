// Generated from src/shaders/math/integer/saturating_add.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::saturating_add_i32;

import nibe_gpu::math::integer::arith::saturating_add_u32;

import nibe_gpu::math::integer::arith::saturating_add_vec2i;

import nibe_gpu::math::integer::arith::saturating_add_vec2u;

import nibe_gpu::math::integer::arith::saturating_add_vec3i;

import nibe_gpu::math::integer::arith::saturating_add_vec3u;

import nibe_gpu::math::integer::arith::saturating_add_vec4i;

import nibe_gpu::math::integer::arith::saturating_add_vec4u;

@expects(true)
fn test_saturating_add_zeros_i32() -> bool {
    return saturating_add_i32(0i, 0i) == 0i;
}

@expects(true)
fn test_saturating_add_ones_i32() -> bool {
    return saturating_add_i32(1i, 1i) == 2i;
}

@expects(true)
fn test_saturating_add_mixed_signs_i32() -> bool {
    return saturating_add_i32(5i, -7i) == -2i;
}

@expects(true)
fn test_saturating_add_both_negative_i32() -> bool {
    return saturating_add_i32(-1i, -1i) == -2i;
}

@expects(true)
fn test_saturating_add_max_zero_i32() -> bool {
    return saturating_add_i32(2147483647i, 0i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_below_max_i32() -> bool {
    return saturating_add_i32(2147483645i, 1i) == 2147483646i;
}

@expects(true)
fn test_saturating_add_exactly_max_i32() -> bool {
    return saturating_add_i32(2147483646i, 1i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_one_past_max_i32() -> bool {
    return saturating_add_i32(2147483647i, 1i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_halves_exactly_max_i32() -> bool {
    return saturating_add_i32(1073741824i, 1073741823i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_halves_one_past_max_i32() -> bool {
    return saturating_add_i32(1073741824i, 1073741824i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_max_max_i32() -> bool {
    return saturating_add_i32(2147483647i, 2147483647i) == 2147483647i;
}

@expects(true)
fn test_saturating_add_min_zero_i32() -> bool {
    return saturating_add_i32((-2147483647i - 1i), 0i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_above_min_i32() -> bool {
    return saturating_add_i32(-2147483646i, -1i) == -2147483647i;
}

@expects(true)
fn test_saturating_add_exactly_min_i32() -> bool {
    return saturating_add_i32(-2147483647i, -1i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_one_past_min_i32() -> bool {
    return saturating_add_i32((-2147483647i - 1i), -1i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_halves_exactly_min_i32() -> bool {
    return saturating_add_i32(-1073741824i, -1073741824i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_halves_one_past_min_i32() -> bool {
    return saturating_add_i32(-1073741824i, -1073741825i) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_min_min_i32() -> bool {
    return saturating_add_i32((-2147483647i - 1i), (-2147483647i - 1i)) == (-2147483647i - 1i);
}

@expects(true)
fn test_saturating_add_max_min_i32() -> bool {
    return saturating_add_i32(2147483647i, (-2147483647i - 1i)) == -1i;
}

@expects(true)
fn test_saturating_add_min_max_i32() -> bool {
    return saturating_add_i32((-2147483647i - 1i), 2147483647i) == -1i;
}

@expects(true)
fn test_saturating_add_max_minus_one_i32() -> bool {
    return saturating_add_i32(2147483647i, -1i) == 2147483646i;
}

@expects(true)
fn test_saturating_add_min_one_i32() -> bool {
    return saturating_add_i32((-2147483647i - 1i), 1i) == -2147483647i;
}

@expects(true)
fn test_saturating_add_zeros_u32() -> bool {
    return saturating_add_u32(0u, 0u) == 0u;
}

@expects(true)
fn test_saturating_add_ones_u32() -> bool {
    return saturating_add_u32(1u, 1u) == 2u;
}

@expects(true)
fn test_saturating_add_max_zero_u32() -> bool {
    return saturating_add_u32(4294967295u, 0u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_zero_max_u32() -> bool {
    return saturating_add_u32(0u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_below_max_u32() -> bool {
    return saturating_add_u32(4294967293u, 1u) == 4294967294u;
}

@expects(true)
fn test_saturating_add_exactly_max_u32() -> bool {
    return saturating_add_u32(4294967294u, 1u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_one_past_max_u32() -> bool {
    return saturating_add_u32(4294967294u, 2u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_max_one_u32() -> bool {
    return saturating_add_u32(4294967295u, 1u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_one_max_u32() -> bool {
    return saturating_add_u32(1u, 4294967295u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_halves_exactly_max_u32() -> bool {
    return saturating_add_u32(2147483648u, 2147483647u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_halves_one_past_max_u32() -> bool {
    return saturating_add_u32(2147483648u, 2147483648u) == 4294967295u;
}

@expects(true)
fn test_saturating_add_max_max_u32() -> bool {
    return saturating_add_u32(4294967295u, 4294967295u) == 4294967295u;
}

@expects(vec2<bool>(true))
fn test_saturating_add_zeros_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(0i), vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_ones_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(1i), vec2i(1i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_mixed_signs_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(5i), vec2i(-7i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_both_negative_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(-1i), vec2i(-1i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_zero_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483647i), vec2i(0i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_below_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483645i), vec2i(1i)) == vec2i(2147483646i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_exactly_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483646i), vec2i(1i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_one_past_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483647i), vec2i(1i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_exactly_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(1073741824i), vec2i(1073741823i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_one_past_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(1073741824i), vec2i(1073741824i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483647i), vec2i(2147483647i)) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_min_zero_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i((-2147483647i - 1i)), vec2i(0i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_above_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(-2147483646i), vec2i(-1i)) == vec2i(-2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_exactly_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(-2147483647i), vec2i(-1i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_one_past_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_exactly_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(-1073741824i), vec2i(-1073741824i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_one_past_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(-1073741824i), vec2i(-1073741825i))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_min_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i((-2147483647i - 1i)), vec2i((-2147483647i - 1i)))
        == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_min_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i))) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_min_max_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2i(-1i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_minus_one_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i(2147483647i), vec2i(-1i)) == vec2i(2147483646i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_min_one_vec2i() -> vec2<bool> {
    return saturating_add_vec2i(vec2i((-2147483647i - 1i)), vec2i(1i)) == vec2i(-2147483647i);
}

@expects(vec2<bool>(true))
fn test_saturating_add_each_component_vec2i() -> vec2<bool> {
    let a = vec2i(2147483647i, (-2147483647i - 1i));
    let b = vec2i(1i, -1i);
    return saturating_add_vec2i(a, b) == vec2i(2147483647i, (-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_saturating_add_zeros_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(0u), vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_ones_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(1u), vec2u(1u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_zero_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967295u), vec2u(0u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_zero_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(0u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_below_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967293u), vec2u(1u)) == vec2u(4294967294u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_exactly_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967294u), vec2u(1u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_one_past_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967294u), vec2u(2u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_one_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967295u), vec2u(1u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_one_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(1u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_exactly_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(2147483648u), vec2u(2147483647u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_halves_one_past_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(2147483648u), vec2u(2147483648u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_max_max_vec2u() -> vec2<bool> {
    return saturating_add_vec2u(vec2u(4294967295u), vec2u(4294967295u)) == vec2u(4294967295u);
}

@expects(vec2<bool>(true))
fn test_saturating_add_each_component_vec2u() -> vec2<bool> {
    let a = vec2u(4294967295u, 3u);
    let b = vec2u(2u, 4u);
    return saturating_add_vec2u(a, b) == vec2u(4294967295u, 7u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_zeros_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(0i), vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_ones_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(1i), vec3i(1i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_mixed_signs_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(5i), vec3i(-7i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_both_negative_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(-1i), vec3i(-1i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_zero_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483647i), vec3i(0i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_below_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483645i), vec3i(1i)) == vec3i(2147483646i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_exactly_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483646i), vec3i(1i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_one_past_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483647i), vec3i(1i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_exactly_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(1073741824i), vec3i(1073741823i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_one_past_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(1073741824i), vec3i(1073741824i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483647i), vec3i(2147483647i)) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_min_zero_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i((-2147483647i - 1i)), vec3i(0i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_above_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(-2147483646i), vec3i(-1i)) == vec3i(-2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_exactly_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(-2147483647i), vec3i(-1i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_one_past_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_exactly_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(-1073741824i), vec3i(-1073741824i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_one_past_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(-1073741824i), vec3i(-1073741825i))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_min_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i((-2147483647i - 1i)), vec3i((-2147483647i - 1i)))
        == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_min_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i))) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_min_max_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3i(-1i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_minus_one_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i(2147483647i), vec3i(-1i)) == vec3i(2147483646i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_min_one_vec3i() -> vec3<bool> {
    return saturating_add_vec3i(vec3i((-2147483647i - 1i)), vec3i(1i)) == vec3i(-2147483647i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_each_component_vec3i() -> vec3<bool> {
    let a = vec3i(2147483647i, (-2147483647i - 1i), 5i);
    let b = vec3i(1i, -1i, -7i);
    return saturating_add_vec3i(a, b) == vec3i(2147483647i, (-2147483647i - 1i), -2i);
}

@expects(vec3<bool>(true))
fn test_saturating_add_zeros_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(0u), vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_ones_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(1u), vec3u(1u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_zero_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967295u), vec3u(0u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_zero_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(0u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_below_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967293u), vec3u(1u)) == vec3u(4294967294u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_exactly_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967294u), vec3u(1u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_one_past_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967294u), vec3u(2u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_one_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967295u), vec3u(1u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_one_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(1u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_exactly_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(2147483648u), vec3u(2147483647u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_halves_one_past_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(2147483648u), vec3u(2147483648u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_max_max_vec3u() -> vec3<bool> {
    return saturating_add_vec3u(vec3u(4294967295u), vec3u(4294967295u)) == vec3u(4294967295u);
}

@expects(vec3<bool>(true))
fn test_saturating_add_each_component_vec3u() -> vec3<bool> {
    let a = vec3u(4294967295u, 3u, 4294967294u);
    let b = vec3u(2u, 4u, 1u);
    return saturating_add_vec3u(a, b) == vec3u(4294967295u, 7u, 4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_zeros_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(0i), vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_ones_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(1i), vec4i(1i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_mixed_signs_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(5i), vec4i(-7i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_both_negative_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(-1i), vec4i(-1i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_zero_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483647i), vec4i(0i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_below_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483645i), vec4i(1i)) == vec4i(2147483646i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_exactly_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483646i), vec4i(1i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_one_past_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483647i), vec4i(1i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_exactly_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(1073741824i), vec4i(1073741823i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_one_past_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(1073741824i), vec4i(1073741824i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483647i), vec4i(2147483647i)) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_min_zero_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i((-2147483647i - 1i)), vec4i(0i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_above_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(-2147483646i), vec4i(-1i)) == vec4i(-2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_exactly_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(-2147483647i), vec4i(-1i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_one_past_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_exactly_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(-1073741824i), vec4i(-1073741824i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_one_past_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(-1073741824i), vec4i(-1073741825i))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_min_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i((-2147483647i - 1i)), vec4i((-2147483647i - 1i)))
        == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_min_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i))) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_min_max_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4i(-1i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_minus_one_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i(2147483647i), vec4i(-1i)) == vec4i(2147483646i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_min_one_vec4i() -> vec4<bool> {
    return saturating_add_vec4i(vec4i((-2147483647i - 1i)), vec4i(1i)) == vec4i(-2147483647i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_each_component_vec4i() -> vec4<bool> {
    let a = vec4i(2147483647i, (-2147483647i - 1i), 5i, 2147483647i);
    let b = vec4i(1i, -1i, -7i, (-2147483647i - 1i));
    return saturating_add_vec4i(a, b) == vec4i(2147483647i, (-2147483647i - 1i), -2i, -1i);
}

@expects(vec4<bool>(true))
fn test_saturating_add_zeros_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(0u), vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_ones_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(1u), vec4u(1u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_zero_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967295u), vec4u(0u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_zero_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(0u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_below_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967293u), vec4u(1u)) == vec4u(4294967294u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_exactly_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967294u), vec4u(1u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_one_past_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967294u), vec4u(2u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_one_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967295u), vec4u(1u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_one_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(1u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_exactly_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(2147483648u), vec4u(2147483647u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_halves_one_past_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(2147483648u), vec4u(2147483648u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_max_max_vec4u() -> vec4<bool> {
    return saturating_add_vec4u(vec4u(4294967295u), vec4u(4294967295u)) == vec4u(4294967295u);
}

@expects(vec4<bool>(true))
fn test_saturating_add_each_component_vec4u() -> vec4<bool> {
    let a = vec4u(4294967295u, 3u, 4294967294u, 0u);
    let b = vec4u(2u, 4u, 1u, 0u);
    return saturating_add_vec4u(a, b) == vec4u(4294967295u, 7u, 4294967295u, 0u);
}
