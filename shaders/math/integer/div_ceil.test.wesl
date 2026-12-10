// Generated from src/shaders/math/integer/div_ceil.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::division::div_ceil_i32;

import nibe_gpu::math::integer::division::div_ceil_u32;

import nibe_gpu::math::integer::division::div_ceil_vec2i;

import nibe_gpu::math::integer::division::div_ceil_vec2u;

import nibe_gpu::math::integer::division::div_ceil_vec3i;

import nibe_gpu::math::integer::division::div_ceil_vec3u;

import nibe_gpu::math::integer::division::div_ceil_vec4i;

import nibe_gpu::math::integer::division::div_ceil_vec4u;

// Returns `vec2u(n / d, n % d)` for a nonzero `d` by binary long division. It
// uses only shifts, comparisons and subtraction, so it does not share any
// arithmetic with the `/` and `%` results it is compared with.
fn long_division(n: u32, d: u32) -> vec2u {
    var quotient = 0u;
    var remainder = 0u;
    for(var bit = 31i; bit >= 0i; bit--) {
        // Bring down the next bit of `n`. A bit shifted out of `remainder`
        // means it already exceeds any 32-bit divisor.
        let carry = remainder >> 31u;
        remainder = (remainder << 1u) | ((n >> u32(bit)) & 1u);
        if carry != 0u || remainder >= d {
            remainder -= d;
            quotient |= 1u << u32(bit);
        }
    }
    return vec2u(quotient, remainder);
}

@expects(4i)
fn test_div_ceil_rounds_up_i32() -> i32 {
    return div_ceil_i32(10i, 3i);
}

@expects(true)
fn test_div_ceil_exact_i32() -> bool {
    return div_ceil_i32(9i, 3i) == 3i;
}

@expects(true)
fn test_div_ceil_zero_i32() -> bool {
    return div_ceil_i32(0i, 7i) == 0i;
}

@expects(true)
fn test_div_ceil_negative_value_i32() -> bool {
    return div_ceil_i32(-10i, 3i) == -3i;
}

@expects(true)
fn test_div_ceil_negative_divisor_i32() -> bool {
    return div_ceil_i32(10i, -3i) == -3i;
}

@expects(true)
fn test_div_ceil_both_negative_i32() -> bool {
    return div_ceil_i32(-10i, -3i) == 4i;
}

@expects(true)
fn test_div_ceil_exact_negative_i32() -> bool {
    return div_ceil_i32(-9i, 3i) == -3i;
}

@expects(true)
fn test_div_ceil_extremes_do_not_overflow_i32() -> bool {
    let max = div_ceil_i32(2147483647i, 2i) == 1073741824i;
    let min = div_ceil_i32((-2147483647i - 1i), 2i) == -1073741824i;
    let min_by_max = div_ceil_i32((-2147483647i - 1i), 2147483647i) == -1i;
    return max & min & min_by_max;
}

@expects(true)
fn test_div_ceil_min_by_minus_one_returns_min_i32() -> bool {
    return div_ceil_i32((-2147483647i - 1i), -1i) == (-2147483647i - 1i);
}

@expects(4u)
fn test_div_ceil_rounds_up_u32() -> u32 {
    return div_ceil_u32(10u, 3u);
}

@expects(true)
fn test_div_ceil_exact_u32() -> bool {
    return div_ceil_u32(9u, 3u) == 3u;
}

@expects(true)
fn test_div_ceil_zero_u32() -> bool {
    return div_ceil_u32(0u, 7u) == 0u;
}

@expects(true)
fn test_div_ceil_max_does_not_overflow_u32() -> bool {
    return div_ceil_u32(4294967295u, 2u) == 2147483648u;
}

// A constant `value` with a divisor known only at run time.
@expects(true)
fn test_div_ceil_constant_2147483649_by_lane_u32(lane: u32) -> bool {
    let divisor = lane + 1u;
    let expected = long_division(2147483649u, divisor).x
        + min(long_division(2147483649u, divisor).y, 1u);
    return div_ceil_u32(2147483649u, divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(true)
fn test_div_ceil_constant_4294967168_by_lane_u32(lane: u32) -> bool {
    let divisor = lane + 1u;
    let expected = long_division(4294967168u, divisor).x
        + min(long_division(4294967168u, divisor).y, 1u);
    return div_ceil_u32(4294967168u, divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(true)
fn test_div_ceil_constant_4294967291_by_lane_u32(lane: u32) -> bool {
    let divisor = lane + 1u;
    let expected = long_division(4294967291u, divisor).x
        + min(long_division(4294967291u, divisor).y, 1u);
    return div_ceil_u32(4294967291u, divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(true)
fn test_div_ceil_constant_4294967295_by_lane_u32(lane: u32) -> bool {
    let divisor = lane + 1u;
    let expected = long_division(4294967295u, divisor).x
        + min(long_division(4294967295u, divisor).y, 1u);
    return div_ceil_u32(4294967295u, divisor) == expected;
}

@expects(vec2i(4i))
fn test_div_ceil_rounds_up_vec2i() -> vec2i {
    return div_ceil_vec2i(vec2i(10i), vec2i(3i));
}

@expects(vec2<bool>(true))
fn test_div_ceil_exact_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(9i), vec2i(3i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_zero_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(0i), vec2i(7i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_negative_value_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(-10i), vec2i(3i)) == vec2i(-3i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_negative_divisor_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(10i), vec2i(-3i)) == vec2i(-3i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_both_negative_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(-10i), vec2i(-3i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_exact_negative_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i(-9i), vec2i(3i)) == vec2i(-3i);
}

@expects(vec2<bool>(true))
fn test_div_ceil_extremes_do_not_overflow_vec2i() -> vec2<bool> {
    let max = div_ceil_vec2i(vec2i(2147483647i), vec2i(2i)) == vec2i(1073741824i);
    let min = div_ceil_vec2i(vec2i((-2147483647i - 1i)), vec2i(2i)) == vec2i(-1073741824i);
    let min_by_max = div_ceil_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i)) == vec2i(-1i);
    return max & min & min_by_max;
}

@expects(vec2<bool>(true))
fn test_div_ceil_min_by_minus_one_returns_min_vec2i() -> vec2<bool> {
    return div_ceil_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2i((-2147483647i - 1i));
}

@expects(vec2<bool>(true))
fn test_div_ceil_each_component_vec2i() -> vec2<bool> {
    let value = vec2i(-10i, 10i);
    let divisor = vec2i(3i, -3i);
    return div_ceil_vec2i(value, divisor) == vec2i(-3i, -3i);
}

@expects(vec2u(4u))
fn test_div_ceil_rounds_up_vec2u() -> vec2u {
    return div_ceil_vec2u(vec2u(10u), vec2u(3u));
}

@expects(vec2<bool>(true))
fn test_div_ceil_exact_vec2u() -> vec2<bool> {
    return div_ceil_vec2u(vec2u(9u), vec2u(3u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_div_ceil_zero_vec2u() -> vec2<bool> {
    return div_ceil_vec2u(vec2u(0u), vec2u(7u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_div_ceil_max_does_not_overflow_vec2u() -> vec2<bool> {
    return div_ceil_vec2u(vec2u(4294967295u), vec2u(2u)) == vec2u(2147483648u);
}

// A constant `value` with a divisor known only at run time.
@expects(vec2<bool>(true))
fn test_div_ceil_constant_2147483649_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let divisor = vec2u(lane + 1u, lane + 2u);
    let expected = vec2u(
            long_division(2147483649u, divisor.x).x
            + min(long_division(2147483649u, divisor.x).y, 1u),
            long_division(2147483649u, divisor.y).x
            + min(long_division(2147483649u, divisor.y).y, 1u),
        );
    return div_ceil_vec2u(vec2u(2147483649u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec2<bool>(true))
fn test_div_ceil_constant_4294967168_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let divisor = vec2u(lane + 1u, lane + 2u);
    let expected = vec2u(
            long_division(4294967168u, divisor.x).x
            + min(long_division(4294967168u, divisor.x).y, 1u),
            long_division(4294967168u, divisor.y).x
            + min(long_division(4294967168u, divisor.y).y, 1u),
        );
    return div_ceil_vec2u(vec2u(4294967168u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec2<bool>(true))
fn test_div_ceil_constant_4294967291_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let divisor = vec2u(lane + 1u, lane + 2u);
    let expected = vec2u(
            long_division(4294967291u, divisor.x).x
            + min(long_division(4294967291u, divisor.x).y, 1u),
            long_division(4294967291u, divisor.y).x
            + min(long_division(4294967291u, divisor.y).y, 1u),
        );
    return div_ceil_vec2u(vec2u(4294967291u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec2<bool>(true))
fn test_div_ceil_constant_4294967295_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let divisor = vec2u(lane + 1u, lane + 2u);
    let expected = vec2u(
            long_division(4294967295u, divisor.x).x
            + min(long_division(4294967295u, divisor.x).y, 1u),
            long_division(4294967295u, divisor.y).x
            + min(long_division(4294967295u, divisor.y).y, 1u),
        );
    return div_ceil_vec2u(vec2u(4294967295u), divisor) == expected;
}

@expects(vec3i(4i))
fn test_div_ceil_rounds_up_vec3i() -> vec3i {
    return div_ceil_vec3i(vec3i(10i), vec3i(3i));
}

@expects(vec3<bool>(true))
fn test_div_ceil_exact_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(9i), vec3i(3i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_zero_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(0i), vec3i(7i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_negative_value_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(-10i), vec3i(3i)) == vec3i(-3i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_negative_divisor_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(10i), vec3i(-3i)) == vec3i(-3i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_both_negative_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(-10i), vec3i(-3i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_exact_negative_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i(-9i), vec3i(3i)) == vec3i(-3i);
}

@expects(vec3<bool>(true))
fn test_div_ceil_extremes_do_not_overflow_vec3i() -> vec3<bool> {
    let max = div_ceil_vec3i(vec3i(2147483647i), vec3i(2i)) == vec3i(1073741824i);
    let min = div_ceil_vec3i(vec3i((-2147483647i - 1i)), vec3i(2i)) == vec3i(-1073741824i);
    let min_by_max = div_ceil_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i)) == vec3i(-1i);
    return max & min & min_by_max;
}

@expects(vec3<bool>(true))
fn test_div_ceil_min_by_minus_one_returns_min_vec3i() -> vec3<bool> {
    return div_ceil_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3i((-2147483647i - 1i));
}

@expects(vec3<bool>(true))
fn test_div_ceil_each_component_vec3i() -> vec3<bool> {
    let value = vec3i(-10i, 10i, -10i);
    let divisor = vec3i(3i, -3i, -3i);
    return div_ceil_vec3i(value, divisor) == vec3i(-3i, -3i, 4i);
}

@expects(vec3u(4u))
fn test_div_ceil_rounds_up_vec3u() -> vec3u {
    return div_ceil_vec3u(vec3u(10u), vec3u(3u));
}

@expects(vec3<bool>(true))
fn test_div_ceil_exact_vec3u() -> vec3<bool> {
    return div_ceil_vec3u(vec3u(9u), vec3u(3u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_div_ceil_zero_vec3u() -> vec3<bool> {
    return div_ceil_vec3u(vec3u(0u), vec3u(7u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_div_ceil_max_does_not_overflow_vec3u() -> vec3<bool> {
    return div_ceil_vec3u(vec3u(4294967295u), vec3u(2u)) == vec3u(2147483648u);
}

// A constant `value` with a divisor known only at run time.
@expects(vec3<bool>(true))
fn test_div_ceil_constant_2147483649_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let divisor = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let expected = vec3u(
            long_division(2147483649u, divisor.x).x
            + min(long_division(2147483649u, divisor.x).y, 1u),
            long_division(2147483649u, divisor.y).x
            + min(long_division(2147483649u, divisor.y).y, 1u),
            long_division(2147483649u, divisor.z).x
            + min(long_division(2147483649u, divisor.z).y, 1u),
        );
    return div_ceil_vec3u(vec3u(2147483649u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec3<bool>(true))
fn test_div_ceil_constant_4294967168_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let divisor = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let expected = vec3u(
            long_division(4294967168u, divisor.x).x
            + min(long_division(4294967168u, divisor.x).y, 1u),
            long_division(4294967168u, divisor.y).x
            + min(long_division(4294967168u, divisor.y).y, 1u),
            long_division(4294967168u, divisor.z).x
            + min(long_division(4294967168u, divisor.z).y, 1u),
        );
    return div_ceil_vec3u(vec3u(4294967168u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec3<bool>(true))
fn test_div_ceil_constant_4294967291_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let divisor = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let expected = vec3u(
            long_division(4294967291u, divisor.x).x
            + min(long_division(4294967291u, divisor.x).y, 1u),
            long_division(4294967291u, divisor.y).x
            + min(long_division(4294967291u, divisor.y).y, 1u),
            long_division(4294967291u, divisor.z).x
            + min(long_division(4294967291u, divisor.z).y, 1u),
        );
    return div_ceil_vec3u(vec3u(4294967291u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec3<bool>(true))
fn test_div_ceil_constant_4294967295_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let divisor = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let expected = vec3u(
            long_division(4294967295u, divisor.x).x
            + min(long_division(4294967295u, divisor.x).y, 1u),
            long_division(4294967295u, divisor.y).x
            + min(long_division(4294967295u, divisor.y).y, 1u),
            long_division(4294967295u, divisor.z).x
            + min(long_division(4294967295u, divisor.z).y, 1u),
        );
    return div_ceil_vec3u(vec3u(4294967295u), divisor) == expected;
}

@expects(vec4i(4i))
fn test_div_ceil_rounds_up_vec4i() -> vec4i {
    return div_ceil_vec4i(vec4i(10i), vec4i(3i));
}

@expects(vec4<bool>(true))
fn test_div_ceil_exact_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(9i), vec4i(3i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_zero_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(0i), vec4i(7i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_negative_value_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(-10i), vec4i(3i)) == vec4i(-3i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_negative_divisor_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(10i), vec4i(-3i)) == vec4i(-3i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_both_negative_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(-10i), vec4i(-3i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_exact_negative_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i(-9i), vec4i(3i)) == vec4i(-3i);
}

@expects(vec4<bool>(true))
fn test_div_ceil_extremes_do_not_overflow_vec4i() -> vec4<bool> {
    let max = div_ceil_vec4i(vec4i(2147483647i), vec4i(2i)) == vec4i(1073741824i);
    let min = div_ceil_vec4i(vec4i((-2147483647i - 1i)), vec4i(2i)) == vec4i(-1073741824i);
    let min_by_max = div_ceil_vec4i(vec4i((-2147483647i - 1i)), vec4i(2147483647i)) == vec4i(-1i);
    return max & min & min_by_max;
}

@expects(vec4<bool>(true))
fn test_div_ceil_min_by_minus_one_returns_min_vec4i() -> vec4<bool> {
    return div_ceil_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4i((-2147483647i - 1i));
}

@expects(vec4<bool>(true))
fn test_div_ceil_each_component_vec4i() -> vec4<bool> {
    let value = vec4i(-10i, 10i, -10i, 7i);
    let divisor = vec4i(3i, -3i, -3i, 7i);
    return div_ceil_vec4i(value, divisor) == vec4i(-3i, -3i, 4i, 1i);
}

@expects(vec4u(4u))
fn test_div_ceil_rounds_up_vec4u() -> vec4u {
    return div_ceil_vec4u(vec4u(10u), vec4u(3u));
}

@expects(vec4<bool>(true))
fn test_div_ceil_exact_vec4u() -> vec4<bool> {
    return div_ceil_vec4u(vec4u(9u), vec4u(3u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_div_ceil_zero_vec4u() -> vec4<bool> {
    return div_ceil_vec4u(vec4u(0u), vec4u(7u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_div_ceil_max_does_not_overflow_vec4u() -> vec4<bool> {
    return div_ceil_vec4u(vec4u(4294967295u), vec4u(2u)) == vec4u(2147483648u);
}

// A constant `value` with a divisor known only at run time.
@expects(vec4<bool>(true))
fn test_div_ceil_constant_2147483649_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let divisor = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let expected = vec4u(
            long_division(2147483649u, divisor.x).x
            + min(long_division(2147483649u, divisor.x).y, 1u),
            long_division(2147483649u, divisor.y).x
            + min(long_division(2147483649u, divisor.y).y, 1u),
            long_division(2147483649u, divisor.z).x
            + min(long_division(2147483649u, divisor.z).y, 1u),
            long_division(2147483649u, divisor.w).x
            + min(long_division(2147483649u, divisor.w).y, 1u),
        );
    return div_ceil_vec4u(vec4u(2147483649u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec4<bool>(true))
fn test_div_ceil_constant_4294967168_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let divisor = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let expected = vec4u(
            long_division(4294967168u, divisor.x).x
            + min(long_division(4294967168u, divisor.x).y, 1u),
            long_division(4294967168u, divisor.y).x
            + min(long_division(4294967168u, divisor.y).y, 1u),
            long_division(4294967168u, divisor.z).x
            + min(long_division(4294967168u, divisor.z).y, 1u),
            long_division(4294967168u, divisor.w).x
            + min(long_division(4294967168u, divisor.w).y, 1u),
        );
    return div_ceil_vec4u(vec4u(4294967168u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec4<bool>(true))
fn test_div_ceil_constant_4294967291_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let divisor = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let expected = vec4u(
            long_division(4294967291u, divisor.x).x
            + min(long_division(4294967291u, divisor.x).y, 1u),
            long_division(4294967291u, divisor.y).x
            + min(long_division(4294967291u, divisor.y).y, 1u),
            long_division(4294967291u, divisor.z).x
            + min(long_division(4294967291u, divisor.z).y, 1u),
            long_division(4294967291u, divisor.w).x
            + min(long_division(4294967291u, divisor.w).y, 1u),
        );
    return div_ceil_vec4u(vec4u(4294967291u), divisor) == expected;
}

// A constant `value` with a divisor known only at run time.
@expects(vec4<bool>(true))
fn test_div_ceil_constant_4294967295_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let divisor = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let expected = vec4u(
            long_division(4294967295u, divisor.x).x
            + min(long_division(4294967295u, divisor.x).y, 1u),
            long_division(4294967295u, divisor.y).x
            + min(long_division(4294967295u, divisor.y).y, 1u),
            long_division(4294967295u, divisor.z).x
            + min(long_division(4294967295u, divisor.z).y, 1u),
            long_division(4294967295u, divisor.w).x
            + min(long_division(4294967295u, divisor.w).y, 1u),
        );
    return div_ceil_vec4u(vec4u(4294967295u), divisor) == expected;
}
