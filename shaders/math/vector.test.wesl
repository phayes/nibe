// Generated from src/shaders/math/vector.test.wesl.j2. Do not edit.
import nibe_gpu::math::vector::length_squared_vec2f;

import nibe_gpu::math::vector::length_squared_vec3f;

import nibe_gpu::math::vector::length_squared_vec4f;

import nibe_gpu::math::vector::distance_squared_vec2f;

import nibe_gpu::math::vector::distance_squared_vec3f;

import nibe_gpu::math::vector::distance_squared_vec4f;

import nibe_gpu::math::vector::normalize_or_zero_vec2f;

import nibe_gpu::math::vector::normalize_or_zero_vec3f;

import nibe_gpu::math::vector::normalize_or_zero_vec4f;

import nibe_gpu::math::vector::normalize_or_vec2f;

import nibe_gpu::math::vector::normalize_or_vec3f;

import nibe_gpu::math::vector::normalize_or_vec4f;

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};

// Normalized results lie in [-1, 1]. Their error is at most 2 ULP from
// `inverseSqrt` plus 0.5 ULP from the final multiply, relative to the result, and
// 0.5 ULP for rounding the expected decimal literal; the squared lengths below
// are exact. 4.2 * 2^-23 covers that with a small margin.
const unit_tol = 0.0000005;

// 2^61 and its products with small integers are exact `f32` values whose squares
// stay exact, giving squared lengths of 25 * 2^122, about 1.33e38, within a
// factor of 2.6 of the `f32` maximum.
const big = 2305843009213693952.0;

// `length_squared`, `vec2f`.

@expects(0.0)
fn test_length_squared_zero_vec2f() -> f32 {
    return length_squared_vec2f(vec2f(0.0));
}

@expects(vec2f(1.0, 1.0))
fn test_length_squared_unit_axes_vec2f() -> vec2f {
    // The first and last axes, one of them negative.
    return vec2f(length_squared_vec2f(vec2f(1.0, 0.0)), length_squared_vec2f(vec2f(0.0, -1.0)));
}

@expects(25.0)
fn test_length_squared_exact_vec2f() -> f32 {
    return length_squared_vec2f(vec2f(3.0, 4.0));
}

@expects(1.329227995784916e38)
fn test_length_squared_near_overflow_vec2f() -> f32 {
    // (3 * 2^61)^2 + (4 * 2^61)^2 = 25 * 2^122.
    return length_squared_vec2f(vec2f(3.0 * big, -4.0 * big));
}

// `distance_squared`, `vec2f`.

@expects(0.0)
fn test_distance_squared_same_point_vec2f() -> f32 {
    let p = vec2f(1.0, -2.0);
    return distance_squared_vec2f(p, p);
}

@expects(vec2f(25.0))
fn test_distance_squared_exact_vec2f() -> vec2f {
    // Offsetting both points from the origin catches a sum used for the difference.
    let a = vec2f(1.0, -2.0);
    let b = a + vec2f(3.0, 4.0);
    return vec2f(distance_squared_vec2f(a, b), distance_squared_vec2f(b, a));
}

@expects(1.329227995784916e38)
fn test_distance_squared_near_overflow_vec2f() -> f32 {
    // `b - a` = (3 * 2^61, -4 * 2^61, 0, ...) although each point is half as large.
    let a = vec2f(-1.5 * big, 2.0 * big);
    let b = vec2f(1.5 * big, -2.0 * big);
    return distance_squared_vec2f(a, b);
}

// `normalize_or_zero`, `vec2f`.

@expects(vec2f(0.0))
fn test_normalize_or_zero_zero_vec2f() -> vec2f {
    return normalize_or_zero_vec2f(vec2f(0.0));
}

@expects(vec2u(0u))
fn test_normalize_or_zero_negative_zero_is_positive_zero_vec2f() -> vec2u {
    let negative_zero = bitcast<vec2f>(vec2u(0x80000000u));
    return bitcast<vec2u>(normalize_or_zero_vec2f(negative_zero));
}

@expects(vec2<bool>(true))
fn test_normalize_or_zero_unit_axes_vec2f() -> vec2<bool> {
    // Scaled axis vectors normalize to the axis, keeping their sign.
    return vec2<bool>(
            approx_eq_abs_vec2f(
                normalize_or_zero_vec2f(vec2f(4.0, 0.0)),
                vec2f(1.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec2f(
                normalize_or_zero_vec2f(vec2f(0.0, -4.0)),
                vec2f(0.0, -1.0),
                unit_tol,
            ),
        );
}

@expects(true)
fn test_normalize_or_zero_exact_length_vec2f() -> bool {
    // Divides each component by `5`.
    return approx_eq_abs_vec2f(normalize_or_zero_vec2f(vec2f(3.0, 4.0)), vec2f(0.6, 0.8), unit_tol);
}

@expects(true)
fn test_normalize_or_zero_near_overflow_vec2f() -> bool {
    let value = vec2f(3.0 * big, -4.0 * big);
    return approx_eq_abs_vec2f(normalize_or_zero_vec2f(value), vec2f(0.6, -0.8), unit_tol);
}

@expects(vec4<bool>(true))
fn test_normalize_or_zero_threshold_vec2f() -> vec4<bool> {
    // Squared lengths of exactly 2^-102 and 1.5625 * 2^-102 normalize; 2^-104
    // and 0.390625 * 2^-102 are too short. Every nonzero square here is a
    // normal `f32`, so subnormal flushing cannot change the outcome.
    let at_bound = vec2f(0.0, 0.0000000000000004440892);
    let below_bound = vec2f(0.0, 0.0000000000000002220446);
    let above_two_lanes = vec2f(0.0000000000000003330669, 0.0000000000000004440892);
    let below_two_lanes = vec2f(0.00000000000000016653345, 0.0000000000000002220446);
    return vec4(
            approx_eq_abs_vec2f(normalize_or_zero_vec2f(at_bound), vec2f(0.0, 1.0), unit_tol),
            all(normalize_or_zero_vec2f(below_bound) == vec2f(0.0)),
            approx_eq_abs_vec2f(
                normalize_or_zero_vec2f(above_two_lanes),
                vec2f(0.6, 0.8),
                unit_tol,
            ),
            all(normalize_or_zero_vec2f(below_two_lanes) == vec2f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_normalize_or_zero_underflowing_squares_vec2f() -> vec2<bool> {
    // Nonzero normal components whose squares are subnormal (2^-128) or below
    // the subnormal range (2^-160). Either way the vector is too short.
    let subnormal_square = vec2f(0.0, 0.00000000000000000005421011);
    let underflowing_square = vec2f(0.0000000000000000000000008271806, 0.0);
    return vec2(
            all(normalize_or_zero_vec2f(subnormal_square) == vec2f(0.0)),
            all(normalize_or_zero_vec2f(underflowing_square) == vec2f(0.0)),
        );
}

// `normalize_or`, `vec2f`.

@expects(vec2<bool>(true))
fn test_normalize_or_underflowing_squares_return_fallback_vec2f() -> vec2<bool> {
    let fallback = vec2f(7.0, -0.5);
    let subnormal_square = vec2f(0.0, 0.00000000000000000005421011);
    let underflowing_square = vec2f(0.0000000000000000000000008271806, 0.0);
    return vec2(
            all(normalize_or_vec2f(subnormal_square, fallback) == fallback),
            all(normalize_or_vec2f(underflowing_square, fallback) == fallback),
        );
}

@expects(vec2f(7.0, -0.5))
fn test_normalize_or_zero_input_returns_fallback_vec2f() -> vec2f {
    // The fallback need not be a unit vector and is returned unchanged.
    return normalize_or_vec2f(vec2f(0.0), vec2f(7.0, -0.5));
}

@expects(vec2f(7.0, -0.5))
fn test_normalize_or_below_bound_returns_fallback_vec2f() -> vec2f {
    // Length 2^-52: nonzero, but below the 2^-51 bound.
    let value = vec2f(0.0000000000000002220446, 0.0);
    return normalize_or_vec2f(value, vec2f(7.0, -0.5));
}

@expects(vec2<bool>(true))
fn test_normalize_or_ignores_fallback_vec2f() -> vec2<bool> {
    let fallback = vec2f(7.0, -0.5);
    let at_bound = vec2f(0.0000000000000004440892, 0.0);
    return vec2(
            approx_eq_abs_vec2f(
                normalize_or_vec2f(vec2f(3.0, 4.0), fallback),
                vec2f(0.6, 0.8),
                unit_tol,
            ),
            approx_eq_abs_vec2f(normalize_or_vec2f(at_bound, fallback), vec2f(1.0, 0.0), unit_tol),
        );
}

@expects(true)
fn test_normalize_or_near_overflow_vec2f() -> bool {
    let value = vec2f(-4.0 * big, 3.0 * big);
    return approx_eq_abs_vec2f(normalize_or_vec2f(value, vec2f(0.0)), vec2f(-0.8, 0.6), unit_tol);
}

// `length_squared`, `vec3f`.

@expects(0.0)
fn test_length_squared_zero_vec3f() -> f32 {
    return length_squared_vec3f(vec3f(0.0));
}

@expects(vec2f(1.0, 1.0))
fn test_length_squared_unit_axes_vec3f() -> vec2f {
    // The first and last axes, one of them negative.
    return vec2f(
            length_squared_vec3f(vec3f(1.0, 0.0, 0.0)),
            length_squared_vec3f(vec3f(0.0, 0.0, -1.0)),
        );
}

@expects(49.0)
fn test_length_squared_exact_vec3f() -> f32 {
    return length_squared_vec3f(vec3f(2.0, -3.0, 6.0));
}

@expects(1.329227995784916e38)
fn test_length_squared_near_overflow_vec3f() -> f32 {
    // (3 * 2^61)^2 + (4 * 2^61)^2 = 25 * 2^122.
    return length_squared_vec3f(vec3f(3.0 * big, -4.0 * big, 0.0));
}

// `distance_squared`, `vec3f`.

@expects(0.0)
fn test_distance_squared_same_point_vec3f() -> f32 {
    let p = vec3f(1.0, -2.0, 3.0);
    return distance_squared_vec3f(p, p);
}

@expects(vec2f(49.0))
fn test_distance_squared_exact_vec3f() -> vec2f {
    // Offsetting both points from the origin catches a sum used for the difference.
    let a = vec3f(1.0, -2.0, 3.0);
    let b = a + vec3f(2.0, -3.0, 6.0);
    return vec2f(distance_squared_vec3f(a, b), distance_squared_vec3f(b, a));
}

@expects(1.329227995784916e38)
fn test_distance_squared_near_overflow_vec3f() -> f32 {
    // `b - a` = (3 * 2^61, -4 * 2^61, 0, ...) although each point is half as large.
    let a = vec3f(-1.5 * big, 2.0 * big, 0.0);
    let b = vec3f(1.5 * big, -2.0 * big, 0.0);
    return distance_squared_vec3f(a, b);
}

// `normalize_or_zero`, `vec3f`.

@expects(vec3f(0.0))
fn test_normalize_or_zero_zero_vec3f() -> vec3f {
    return normalize_or_zero_vec3f(vec3f(0.0));
}

@expects(vec3u(0u))
fn test_normalize_or_zero_negative_zero_is_positive_zero_vec3f() -> vec3u {
    let negative_zero = bitcast<vec3f>(vec3u(0x80000000u));
    return bitcast<vec3u>(normalize_or_zero_vec3f(negative_zero));
}

@expects(vec3<bool>(true))
fn test_normalize_or_zero_unit_axes_vec3f() -> vec3<bool> {
    // Scaled axis vectors normalize to the axis, keeping their sign.
    return vec3<bool>(
            approx_eq_abs_vec3f(
                normalize_or_zero_vec3f(vec3f(4.0, 0.0, 0.0)),
                vec3f(1.0, 0.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec3f(
                normalize_or_zero_vec3f(vec3f(0.0, -4.0, 0.0)),
                vec3f(0.0, -1.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec3f(
                normalize_or_zero_vec3f(vec3f(0.0, 0.0, 4.0)),
                vec3f(0.0, 0.0, 1.0),
                unit_tol,
            ),
        );
}

@expects(true)
fn test_normalize_or_zero_exact_length_vec3f() -> bool {
    // Divides each component by `7`.
    return approx_eq_abs_vec3f(
            normalize_or_zero_vec3f(vec3f(2.0, -3.0, 6.0)),
            vec3f(0.2857143, -0.42857143, 0.85714287),
            unit_tol,
        );
}

@expects(true)
fn test_normalize_or_zero_near_overflow_vec3f() -> bool {
    let value = vec3f(3.0 * big, -4.0 * big, 0.0);
    return approx_eq_abs_vec3f(normalize_or_zero_vec3f(value), vec3f(0.6, -0.8, 0.0), unit_tol);
}

@expects(vec4<bool>(true))
fn test_normalize_or_zero_threshold_vec3f() -> vec4<bool> {
    // Squared lengths of exactly 2^-102 and 1.5625 * 2^-102 normalize; 2^-104
    // and 0.390625 * 2^-102 are too short. Every nonzero square here is a
    // normal `f32`, so subnormal flushing cannot change the outcome.
    let at_bound = vec3f(0.0, 0.0, 0.0000000000000004440892);
    let below_bound = vec3f(0.0, 0.0, 0.0000000000000002220446);
    let above_two_lanes = vec3f(0.0000000000000003330669, 0.0000000000000004440892, 0.0);
    let below_two_lanes = vec3f(0.00000000000000016653345, 0.0000000000000002220446, 0.0);
    return vec4(
            approx_eq_abs_vec3f(normalize_or_zero_vec3f(at_bound), vec3f(0.0, 0.0, 1.0), unit_tol),
            all(normalize_or_zero_vec3f(below_bound) == vec3f(0.0)),
            approx_eq_abs_vec3f(
                normalize_or_zero_vec3f(above_two_lanes),
                vec3f(0.6, 0.8, 0.0),
                unit_tol,
            ),
            all(normalize_or_zero_vec3f(below_two_lanes) == vec3f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_normalize_or_zero_underflowing_squares_vec3f() -> vec2<bool> {
    // Nonzero normal components whose squares are subnormal (2^-128) or below
    // the subnormal range (2^-160). Either way the vector is too short.
    let subnormal_square = vec3f(0.0, 0.0, 0.00000000000000000005421011);
    let underflowing_square = vec3f(0.0000000000000000000000008271806, 0.0, 0.0);
    return vec2(
            all(normalize_or_zero_vec3f(subnormal_square) == vec3f(0.0)),
            all(normalize_or_zero_vec3f(underflowing_square) == vec3f(0.0)),
        );
}

// `normalize_or`, `vec3f`.

@expects(vec2<bool>(true))
fn test_normalize_or_underflowing_squares_return_fallback_vec3f() -> vec2<bool> {
    let fallback = vec3f(7.0, -0.5, 3.0);
    let subnormal_square = vec3f(0.0, 0.0, 0.00000000000000000005421011);
    let underflowing_square = vec3f(0.0000000000000000000000008271806, 0.0, 0.0);
    return vec2(
            all(normalize_or_vec3f(subnormal_square, fallback) == fallback),
            all(normalize_or_vec3f(underflowing_square, fallback) == fallback),
        );
}

@expects(vec3f(7.0, -0.5, 3.0))
fn test_normalize_or_zero_input_returns_fallback_vec3f() -> vec3f {
    // The fallback need not be a unit vector and is returned unchanged.
    return normalize_or_vec3f(vec3f(0.0), vec3f(7.0, -0.5, 3.0));
}

@expects(vec3f(7.0, -0.5, 3.0))
fn test_normalize_or_below_bound_returns_fallback_vec3f() -> vec3f {
    // Length 2^-52: nonzero, but below the 2^-51 bound.
    let value = vec3f(0.0000000000000002220446, 0.0, 0.0);
    return normalize_or_vec3f(value, vec3f(7.0, -0.5, 3.0));
}

@expects(vec2<bool>(true))
fn test_normalize_or_ignores_fallback_vec3f() -> vec2<bool> {
    let fallback = vec3f(7.0, -0.5, 3.0);
    let at_bound = vec3f(0.0000000000000004440892, 0.0, 0.0);
    return vec2(
            approx_eq_abs_vec3f(
                normalize_or_vec3f(vec3f(2.0, -3.0, 6.0), fallback),
                vec3f(0.2857143, -0.42857143, 0.85714287),
                unit_tol,
            ),
            approx_eq_abs_vec3f(
                normalize_or_vec3f(at_bound, fallback),
                vec3f(1.0, 0.0, 0.0),
                unit_tol,
            ),
        );
}

@expects(true)
fn test_normalize_or_near_overflow_vec3f() -> bool {
    let value = vec3f(-4.0 * big, 3.0 * big, 0.0);
    return approx_eq_abs_vec3f(
            normalize_or_vec3f(value, vec3f(0.0)),
            vec3f(-0.8, 0.6, 0.0),
            unit_tol,
        );
}

// `length_squared`, `vec4f`.

@expects(0.0)
fn test_length_squared_zero_vec4f() -> f32 {
    return length_squared_vec4f(vec4f(0.0));
}

@expects(vec2f(1.0, 1.0))
fn test_length_squared_unit_axes_vec4f() -> vec2f {
    // The first and last axes, one of them negative.
    return vec2f(
            length_squared_vec4f(vec4f(1.0, 0.0, 0.0, 0.0)),
            length_squared_vec4f(vec4f(0.0, 0.0, 0.0, -1.0)),
        );
}

@expects(25.0)
fn test_length_squared_exact_vec4f() -> f32 {
    return length_squared_vec4f(vec4f(1.0, -2.0, 2.0, 4.0));
}

@expects(1.329227995784916e38)
fn test_length_squared_near_overflow_vec4f() -> f32 {
    // (3 * 2^61)^2 + (4 * 2^61)^2 = 25 * 2^122.
    return length_squared_vec4f(vec4f(3.0 * big, -4.0 * big, 0.0, 0.0));
}

// `distance_squared`, `vec4f`.

@expects(0.0)
fn test_distance_squared_same_point_vec4f() -> f32 {
    let p = vec4f(1.0, -2.0, 3.0, -4.0);
    return distance_squared_vec4f(p, p);
}

@expects(vec2f(25.0))
fn test_distance_squared_exact_vec4f() -> vec2f {
    // Offsetting both points from the origin catches a sum used for the difference.
    let a = vec4f(1.0, -2.0, 3.0, -4.0);
    let b = a + vec4f(1.0, -2.0, 2.0, 4.0);
    return vec2f(distance_squared_vec4f(a, b), distance_squared_vec4f(b, a));
}

@expects(1.329227995784916e38)
fn test_distance_squared_near_overflow_vec4f() -> f32 {
    // `b - a` = (3 * 2^61, -4 * 2^61, 0, ...) although each point is half as large.
    let a = vec4f(-1.5 * big, 2.0 * big, 0.0, 0.0);
    let b = vec4f(1.5 * big, -2.0 * big, 0.0, 0.0);
    return distance_squared_vec4f(a, b);
}

// `normalize_or_zero`, `vec4f`.

@expects(vec4f(0.0))
fn test_normalize_or_zero_zero_vec4f() -> vec4f {
    return normalize_or_zero_vec4f(vec4f(0.0));
}

@expects(vec4u(0u))
fn test_normalize_or_zero_negative_zero_is_positive_zero_vec4f() -> vec4u {
    let negative_zero = bitcast<vec4f>(vec4u(0x80000000u));
    return bitcast<vec4u>(normalize_or_zero_vec4f(negative_zero));
}

@expects(vec4<bool>(true))
fn test_normalize_or_zero_unit_axes_vec4f() -> vec4<bool> {
    // Scaled axis vectors normalize to the axis, keeping their sign.
    return vec4<bool>(
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(vec4f(4.0, 0.0, 0.0, 0.0)),
                vec4f(1.0, 0.0, 0.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(vec4f(0.0, -4.0, 0.0, 0.0)),
                vec4f(0.0, -1.0, 0.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(vec4f(0.0, 0.0, 4.0, 0.0)),
                vec4f(0.0, 0.0, 1.0, 0.0),
                unit_tol,
            ),
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(vec4f(0.0, 0.0, 0.0, -4.0)),
                vec4f(0.0, 0.0, 0.0, -1.0),
                unit_tol,
            ),
        );
}

@expects(true)
fn test_normalize_or_zero_exact_length_vec4f() -> bool {
    // Divides each component by `5`.
    return approx_eq_abs_vec4f(
            normalize_or_zero_vec4f(vec4f(1.0, -2.0, 2.0, 4.0)),
            vec4f(0.2, -0.4, 0.4, 0.8),
            unit_tol,
        );
}

@expects(true)
fn test_normalize_or_zero_near_overflow_vec4f() -> bool {
    let value = vec4f(3.0 * big, -4.0 * big, 0.0, 0.0);
    return approx_eq_abs_vec4f(
            normalize_or_zero_vec4f(value),
            vec4f(0.6, -0.8, 0.0, 0.0),
            unit_tol,
        );
}

@expects(vec4<bool>(true))
fn test_normalize_or_zero_threshold_vec4f() -> vec4<bool> {
    // Squared lengths of exactly 2^-102 and 1.5625 * 2^-102 normalize; 2^-104
    // and 0.390625 * 2^-102 are too short. Every nonzero square here is a
    // normal `f32`, so subnormal flushing cannot change the outcome.
    let at_bound = vec4f(0.0, 0.0, 0.0, 0.0000000000000004440892);
    let below_bound = vec4f(0.0, 0.0, 0.0, 0.0000000000000002220446);
    let above_two_lanes = vec4f(0.0000000000000003330669, 0.0000000000000004440892, 0.0, 0.0);
    let below_two_lanes = vec4f(0.00000000000000016653345, 0.0000000000000002220446, 0.0, 0.0);
    return vec4(
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(at_bound),
                vec4f(0.0, 0.0, 0.0, 1.0),
                unit_tol,
            ),
            all(normalize_or_zero_vec4f(below_bound) == vec4f(0.0)),
            approx_eq_abs_vec4f(
                normalize_or_zero_vec4f(above_two_lanes),
                vec4f(0.6, 0.8, 0.0, 0.0),
                unit_tol,
            ),
            all(normalize_or_zero_vec4f(below_two_lanes) == vec4f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_normalize_or_zero_underflowing_squares_vec4f() -> vec2<bool> {
    // Nonzero normal components whose squares are subnormal (2^-128) or below
    // the subnormal range (2^-160). Either way the vector is too short.
    let subnormal_square = vec4f(0.0, 0.0, 0.0, 0.00000000000000000005421011);
    let underflowing_square = vec4f(0.0000000000000000000000008271806, 0.0, 0.0, 0.0);
    return vec2(
            all(normalize_or_zero_vec4f(subnormal_square) == vec4f(0.0)),
            all(normalize_or_zero_vec4f(underflowing_square) == vec4f(0.0)),
        );
}

// `normalize_or`, `vec4f`.

@expects(vec2<bool>(true))
fn test_normalize_or_underflowing_squares_return_fallback_vec4f() -> vec2<bool> {
    let fallback = vec4f(7.0, -0.5, 3.0, 0.25);
    let subnormal_square = vec4f(0.0, 0.0, 0.0, 0.00000000000000000005421011);
    let underflowing_square = vec4f(0.0000000000000000000000008271806, 0.0, 0.0, 0.0);
    return vec2(
            all(normalize_or_vec4f(subnormal_square, fallback) == fallback),
            all(normalize_or_vec4f(underflowing_square, fallback) == fallback),
        );
}

@expects(vec4f(7.0, -0.5, 3.0, 0.25))
fn test_normalize_or_zero_input_returns_fallback_vec4f() -> vec4f {
    // The fallback need not be a unit vector and is returned unchanged.
    return normalize_or_vec4f(vec4f(0.0), vec4f(7.0, -0.5, 3.0, 0.25));
}

@expects(vec4f(7.0, -0.5, 3.0, 0.25))
fn test_normalize_or_below_bound_returns_fallback_vec4f() -> vec4f {
    // Length 2^-52: nonzero, but below the 2^-51 bound.
    let value = vec4f(0.0000000000000002220446, 0.0, 0.0, 0.0);
    return normalize_or_vec4f(value, vec4f(7.0, -0.5, 3.0, 0.25));
}

@expects(vec2<bool>(true))
fn test_normalize_or_ignores_fallback_vec4f() -> vec2<bool> {
    let fallback = vec4f(7.0, -0.5, 3.0, 0.25);
    let at_bound = vec4f(0.0000000000000004440892, 0.0, 0.0, 0.0);
    return vec2(
            approx_eq_abs_vec4f(
                normalize_or_vec4f(vec4f(1.0, -2.0, 2.0, 4.0), fallback),
                vec4f(0.2, -0.4, 0.4, 0.8),
                unit_tol,
            ),
            approx_eq_abs_vec4f(
                normalize_or_vec4f(at_bound, fallback),
                vec4f(1.0, 0.0, 0.0, 0.0),
                unit_tol,
            ),
        );
}

@expects(true)
fn test_normalize_or_near_overflow_vec4f() -> bool {
    let value = vec4f(-4.0 * big, 3.0 * big, 0.0, 0.0);
    return approx_eq_abs_vec4f(
            normalize_or_vec4f(value, vec4f(0.0)),
            vec4f(-0.8, 0.6, 0.0, 0.0),
            unit_tol,
        );
}
