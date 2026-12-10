// Generated from src/shaders/curve/bezier.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::{CubicBezier_f32, QuadraticBezier_f32};

import nibe_gpu::curve::bezier::quadratic_bezier_point_f32;

import nibe_gpu::curve::bezier::quadratic_bezier_derivative_f32;

import nibe_gpu::curve::bezier::quadratic_bezier_second_derivative_f32;

import nibe_gpu::curve::bezier::quadratic_bezier_split_f32;

import nibe_gpu::curve::bezier::cubic_bezier_point_f32;

import nibe_gpu::curve::bezier::cubic_bezier_derivative_f32;

import nibe_gpu::curve::bezier::cubic_bezier_second_derivative_f32;

import nibe_gpu::curve::bezier::cubic_bezier_split_f32;

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::curve::bezier::{CubicBezier_vec2f, QuadraticBezier_vec2f};

import nibe_gpu::curve::bezier::quadratic_bezier_point_vec2f;

import nibe_gpu::curve::bezier::quadratic_bezier_derivative_vec2f;

import nibe_gpu::curve::bezier::quadratic_bezier_second_derivative_vec2f;

import nibe_gpu::curve::bezier::quadratic_bezier_split_vec2f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec2f;

import nibe_gpu::curve::bezier::cubic_bezier_derivative_vec2f;

import nibe_gpu::curve::bezier::cubic_bezier_second_derivative_vec2f;

import nibe_gpu::curve::bezier::cubic_bezier_split_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::bezier::{CubicBezier_vec3f, QuadraticBezier_vec3f};

import nibe_gpu::curve::bezier::quadratic_bezier_point_vec3f;

import nibe_gpu::curve::bezier::quadratic_bezier_derivative_vec3f;

import nibe_gpu::curve::bezier::quadratic_bezier_second_derivative_vec3f;

import nibe_gpu::curve::bezier::quadratic_bezier_split_vec3f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec3f;

import nibe_gpu::curve::bezier::cubic_bezier_derivative_vec3f;

import nibe_gpu::curve::bezier::cubic_bezier_second_derivative_vec3f;

import nibe_gpu::curve::bezier::cubic_bezier_split_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::curve::bezier::{CubicBezier_vec4f, QuadraticBezier_vec4f};

import nibe_gpu::curve::bezier::quadratic_bezier_point_vec4f;

import nibe_gpu::curve::bezier::quadratic_bezier_derivative_vec4f;

import nibe_gpu::curve::bezier::quadratic_bezier_second_derivative_vec4f;

import nibe_gpu::curve::bezier::quadratic_bezier_split_vec4f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec4f;

import nibe_gpu::curve::bezier::cubic_bezier_derivative_vec4f;

import nibe_gpu::curve::bezier::cubic_bezier_second_derivative_vec4f;

import nibe_gpu::curve::bezier::cubic_bezier_split_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

import nibe_gpu::curve::bezier::{
    cubic_bezier_tangent_vec2f,
    quadratic_bezier_length_estimate_vec2f,
    quadratic_bezier_tangent_vec2f
};

import nibe_gpu::curve::bezier::{
    cubic_bezier_tangent_vec3f,
    quadratic_bezier_length_estimate_vec3f,
    quadratic_bezier_tangent_vec3f
};

import nibe_gpu::curve::bezier::{
    cubic_bezier_tangent_vec4f,
    quadratic_bezier_length_estimate_vec4f,
    quadratic_bezier_tangent_vec4f
};

// The 1D control points below are small integers and t = 0.25, so every step is
// a dyadic rational and the expected values were worked out by hand. 1e-5
// allows a few ULP of values below 40.
const tol = 0.00001;

// Quadratic 1, 5, -3 and cubic 1, 5, -3, 2, for `f32`.

fn quadratic_f32() -> QuadraticBezier_f32 {
    return QuadraticBezier_f32(1.0, 5.0, -3.0);
}

fn cubic_f32() -> CubicBezier_f32 {
    return CubicBezier_f32(1.0, 5.0, -3.0, 2.0);
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_point_f32() -> vec4<bool> {
    // 0.5625 * 1 + 0.375 * 5 + 0.0625 * -3 = 2.25 at t = 0.25.
    let c = quadratic_f32();
    return vec4(
            all(quadratic_bezier_point_f32(c, 0.0) == c.p0),
            all(quadratic_bezier_point_f32(c, 1.0) == c.p2),
            approx_eq_abs_f32(quadratic_bezier_point_f32(c, 0.25), 2.25, tol),
            approx_eq_abs_f32(quadratic_bezier_point_f32(c, 0.5), 2.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_derivatives_f32() -> vec4<bool> {
    // 2 * (4 * 0.75 - 8 * 0.25) = 2 at t = 0.25; the ends give 2 * 4 and
    // 2 * -8; the second derivative is 2 * (1 - 10 - 3) = -24.
    let c = quadratic_f32();
    return vec4(
            approx_eq_abs_f32(quadratic_bezier_derivative_f32(c, 0.25), 2.0, tol),
            approx_eq_abs_f32(quadratic_bezier_derivative_f32(c, 0.0), 8.0, tol),
            approx_eq_abs_f32(quadratic_bezier_derivative_f32(c, 1.0), -16.0, tol),
            approx_eq_abs_f32(quadratic_bezier_second_derivative_f32(c), -24.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_point_f32() -> vec4<bool> {
    // 0.421875 * 1 + 0.421875 * 5 + 0.140625 * -3 + 0.015625 * 2 = 2.140625.
    let c = cubic_f32();
    return vec4(
            all(cubic_bezier_point_f32(c, 0.0) == c.p0),
            all(cubic_bezier_point_f32(c, 1.0) == c.p3),
            approx_eq_abs_f32(cubic_bezier_point_f32(c, 0.25), 2.140625, tol),
            approx_eq_abs_f32(cubic_bezier_point_f32(c, 0.5), 1.125, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_derivatives_f32() -> vec4<bool> {
    // Leg differences 4, -8, 5: 3 * (4 * 0.5625 - 8 * 0.375 + 5 * 0.0625)
    // = -1.3125 at t = 0.25, and 3 * 5 = 15 at t = 1. Second differences -12
    // and 13: 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at t = 0.25, and 6 * 13 at
    // t = 1.
    let c = cubic_f32();
    return vec4(
            approx_eq_abs_f32(cubic_bezier_derivative_f32(c, 0.25), -1.3125, tol),
            approx_eq_abs_f32(cubic_bezier_derivative_f32(c, 1.0), 15.0, tol),
            approx_eq_abs_f32(cubic_bezier_second_derivative_f32(c, 0.25), -34.5, tol),
            approx_eq_abs_f32(cubic_bezier_second_derivative_f32(c, 1.0), 78.0, tol),
        );
}

@expects(vec2<bool>(true))
fn test_bezier_derivative_finite_difference_f32() -> vec2<bool> {
    // Central differences with step h = 2^-8 at t = 0.6. They are exact for the
    // quadratic apart from rounding; for the cubic the truncation error is
    // h^2 / 6 times the third derivative, 6 * 25, which is about 3.8e-4 per unit
    // of the per-component factor (up to 4). Rounding adds about 2^-23 * 50 / h.
    let h = 0.00390625;
    let q = quadratic_f32();
    let c = cubic_f32();
    let q_difference =
        (quadratic_bezier_point_f32(q, 0.6 + h) - quadratic_bezier_point_f32(q, 0.6 - h))
        / (2.0 * h);
    let c_difference = (cubic_bezier_point_f32(c, 0.6 + h) - cubic_bezier_point_f32(c, 0.6 - h))
        / (2.0 * h);
    return vec2(
            approx_eq_abs_f32(quadratic_bezier_derivative_f32(q, 0.6), q_difference, 0.002),
            approx_eq_abs_f32(cubic_bezier_derivative_f32(c, 0.6), c_difference, 0.004),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_split_f32() -> vec2<bool> {
    // At t = 0.25: first legs 2 and 3, then the split point 2.25.
    let halves = quadratic_bezier_split_f32(quadratic_f32(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == 1.0) && approx_eq_abs_f32(first.p1, 2.0, tol)
            && approx_eq_abs_f32(first.p2, 2.25, tol),
            all(second.p0 == first.p2) && approx_eq_abs_f32(second.p1, 3.0, tol)
            && all(second.p2 == -3.0),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_split_f32() -> vec2<bool> {
    // At t = 0.25: levels (2, 3, -1.75), (2.25, 1.8125), then the split point
    // 2.140625, which is the point at t = 0.25.
    let halves = cubic_bezier_split_f32(cubic_f32(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == 1.0) && approx_eq_abs_f32(first.p1, 2.0, tol)
            && approx_eq_abs_f32(first.p2, 2.25, tol) && approx_eq_abs_f32(first.p3, 2.140625, tol),
            all(second.p0 == first.p3) && approx_eq_abs_f32(second.p1, 1.8125, tol)
            && approx_eq_abs_f32(second.p2, -1.75, tol) && all(second.p3 == 2.0),
        );
}

// Quadratic 1, 5, -3 and cubic 1, 5, -3, 2, for `vec2f`.

fn quadratic_vec2f() -> QuadraticBezier_vec2f {
    return QuadraticBezier_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 10.0), vec2f(-3.0, -6.0));
}

fn cubic_vec2f() -> CubicBezier_vec2f {
    return CubicBezier_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 10.0), vec2f(-3.0, -6.0), vec2f(2.0, 4.0));
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_point_vec2f() -> vec4<bool> {
    // 0.5625 * 1 + 0.375 * 5 + 0.0625 * -3 = 2.25 at t = 0.25.
    let c = quadratic_vec2f();
    return vec4(
            all(quadratic_bezier_point_vec2f(c, 0.0) == c.p0),
            all(quadratic_bezier_point_vec2f(c, 1.0) == c.p2),
            approx_eq_abs_vec2f(quadratic_bezier_point_vec2f(c, 0.25), vec2f(2.25, 4.5), tol),
            approx_eq_abs_vec2f(quadratic_bezier_point_vec2f(c, 0.5), vec2f(2.0, 4.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_derivatives_vec2f() -> vec4<bool> {
    // 2 * (4 * 0.75 - 8 * 0.25) = 2 at t = 0.25; the ends give 2 * 4 and
    // 2 * -8; the second derivative is 2 * (1 - 10 - 3) = -24.
    let c = quadratic_vec2f();
    return vec4(
            approx_eq_abs_vec2f(quadratic_bezier_derivative_vec2f(c, 0.25), vec2f(2.0, 4.0), tol),
            approx_eq_abs_vec2f(quadratic_bezier_derivative_vec2f(c, 0.0), vec2f(8.0, 16.0), tol),
            approx_eq_abs_vec2f(
                quadratic_bezier_derivative_vec2f(c, 1.0),
                vec2f(-16.0, -32.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                quadratic_bezier_second_derivative_vec2f(c),
                vec2f(-24.0, -48.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_point_vec2f() -> vec4<bool> {
    // 0.421875 * 1 + 0.421875 * 5 + 0.140625 * -3 + 0.015625 * 2 = 2.140625.
    let c = cubic_vec2f();
    return vec4(
            all(cubic_bezier_point_vec2f(c, 0.0) == c.p0),
            all(cubic_bezier_point_vec2f(c, 1.0) == c.p3),
            approx_eq_abs_vec2f(cubic_bezier_point_vec2f(c, 0.25), vec2f(2.140625, 4.28125), tol),
            approx_eq_abs_vec2f(cubic_bezier_point_vec2f(c, 0.5), vec2f(1.125, 2.25), tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_derivatives_vec2f() -> vec4<bool> {
    // Leg differences 4, -8, 5: 3 * (4 * 0.5625 - 8 * 0.375 + 5 * 0.0625)
    // = -1.3125 at t = 0.25, and 3 * 5 = 15 at t = 1. Second differences -12
    // and 13: 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at t = 0.25, and 6 * 13 at
    // t = 1.
    let c = cubic_vec2f();
    return vec4(
            approx_eq_abs_vec2f(
                cubic_bezier_derivative_vec2f(c, 0.25),
                vec2f(-1.3125, -2.625),
                tol,
            ),
            approx_eq_abs_vec2f(cubic_bezier_derivative_vec2f(c, 1.0), vec2f(15.0, 30.0), tol),
            approx_eq_abs_vec2f(
                cubic_bezier_second_derivative_vec2f(c, 0.25),
                vec2f(-34.5, -69.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bezier_second_derivative_vec2f(c, 1.0),
                vec2f(78.0, 156.0),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_bezier_derivative_finite_difference_vec2f() -> vec2<bool> {
    // Central differences with step h = 2^-8 at t = 0.6. They are exact for the
    // quadratic apart from rounding; for the cubic the truncation error is
    // h^2 / 6 times the third derivative, 6 * 25, which is about 3.8e-4 per unit
    // of the per-component factor (up to 4). Rounding adds about 2^-23 * 50 / h.
    let h = 0.00390625;
    let q = quadratic_vec2f();
    let c = cubic_vec2f();
    let q_difference =
        (quadratic_bezier_point_vec2f(q, 0.6 + h) - quadratic_bezier_point_vec2f(q, 0.6 - h))
        / (2.0 * h);
    let c_difference = (cubic_bezier_point_vec2f(c, 0.6 + h) - cubic_bezier_point_vec2f(c, 0.6 - h))
        / (2.0 * h);
    return vec2(
            approx_eq_abs_vec2f(quadratic_bezier_derivative_vec2f(q, 0.6), q_difference, 0.002),
            approx_eq_abs_vec2f(cubic_bezier_derivative_vec2f(c, 0.6), c_difference, 0.004),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_split_vec2f() -> vec2<bool> {
    // At t = 0.25: first legs 2 and 3, then the split point 2.25.
    let halves = quadratic_bezier_split_vec2f(quadratic_vec2f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec2f(1.0, 2.0)) && approx_eq_abs_vec2f(first.p1, vec2f(2.0, 4.0), tol)
            && approx_eq_abs_vec2f(first.p2, vec2f(2.25, 4.5), tol),
            all(second.p0 == first.p2) && approx_eq_abs_vec2f(second.p1, vec2f(3.0, 6.0), tol)
            && all(second.p2 == vec2f(-3.0, -6.0)),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_split_vec2f() -> vec2<bool> {
    // At t = 0.25: levels (2, 3, -1.75), (2.25, 1.8125), then the split point
    // 2.140625, which is the point at t = 0.25.
    let halves = cubic_bezier_split_vec2f(cubic_vec2f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec2f(1.0, 2.0)) && approx_eq_abs_vec2f(first.p1, vec2f(2.0, 4.0), tol)
            && approx_eq_abs_vec2f(first.p2, vec2f(2.25, 4.5), tol)
            && approx_eq_abs_vec2f(first.p3, vec2f(2.140625, 4.28125), tol),
            all(second.p0 == first.p3) && approx_eq_abs_vec2f(second.p1, vec2f(1.8125, 3.625), tol)
            && approx_eq_abs_vec2f(second.p2, vec2f(-1.75, -3.5), tol)
            && all(second.p3 == vec2f(2.0, 4.0)),
        );
}

// Quadratic 1, 5, -3 and cubic 1, 5, -3, 2, for `vec3f`.

fn quadratic_vec3f() -> QuadraticBezier_vec3f {
    return QuadraticBezier_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(5.0, 10.0, 15.0),
            vec3f(-3.0, -6.0, -9.0),
        );
}

fn cubic_vec3f() -> CubicBezier_vec3f {
    return CubicBezier_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(5.0, 10.0, 15.0),
            vec3f(-3.0, -6.0, -9.0),
            vec3f(2.0, 4.0, 6.0),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_point_vec3f() -> vec4<bool> {
    // 0.5625 * 1 + 0.375 * 5 + 0.0625 * -3 = 2.25 at t = 0.25.
    let c = quadratic_vec3f();
    return vec4(
            all(quadratic_bezier_point_vec3f(c, 0.0) == c.p0),
            all(quadratic_bezier_point_vec3f(c, 1.0) == c.p2),
            approx_eq_abs_vec3f(quadratic_bezier_point_vec3f(c, 0.25), vec3f(2.25, 4.5, 6.75), tol),
            approx_eq_abs_vec3f(quadratic_bezier_point_vec3f(c, 0.5), vec3f(2.0, 4.0, 6.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_derivatives_vec3f() -> vec4<bool> {
    // 2 * (4 * 0.75 - 8 * 0.25) = 2 at t = 0.25; the ends give 2 * 4 and
    // 2 * -8; the second derivative is 2 * (1 - 10 - 3) = -24.
    let c = quadratic_vec3f();
    return vec4(
            approx_eq_abs_vec3f(
                quadratic_bezier_derivative_vec3f(c, 0.25),
                vec3f(2.0, 4.0, 6.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quadratic_bezier_derivative_vec3f(c, 0.0),
                vec3f(8.0, 16.0, 24.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quadratic_bezier_derivative_vec3f(c, 1.0),
                vec3f(-16.0, -32.0, -48.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quadratic_bezier_second_derivative_vec3f(c),
                vec3f(-24.0, -48.0, -72.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_point_vec3f() -> vec4<bool> {
    // 0.421875 * 1 + 0.421875 * 5 + 0.140625 * -3 + 0.015625 * 2 = 2.140625.
    let c = cubic_vec3f();
    return vec4(
            all(cubic_bezier_point_vec3f(c, 0.0) == c.p0),
            all(cubic_bezier_point_vec3f(c, 1.0) == c.p3),
            approx_eq_abs_vec3f(
                cubic_bezier_point_vec3f(c, 0.25),
                vec3f(2.140625, 4.28125, 6.421875),
                tol,
            ),
            approx_eq_abs_vec3f(cubic_bezier_point_vec3f(c, 0.5), vec3f(1.125, 2.25, 3.375), tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_derivatives_vec3f() -> vec4<bool> {
    // Leg differences 4, -8, 5: 3 * (4 * 0.5625 - 8 * 0.375 + 5 * 0.0625)
    // = -1.3125 at t = 0.25, and 3 * 5 = 15 at t = 1. Second differences -12
    // and 13: 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at t = 0.25, and 6 * 13 at
    // t = 1.
    let c = cubic_vec3f();
    return vec4(
            approx_eq_abs_vec3f(
                cubic_bezier_derivative_vec3f(c, 0.25),
                vec3f(-1.3125, -2.625, -3.9375),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bezier_derivative_vec3f(c, 1.0),
                vec3f(15.0, 30.0, 45.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bezier_second_derivative_vec3f(c, 0.25),
                vec3f(-34.5, -69.0, -103.5),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bezier_second_derivative_vec3f(c, 1.0),
                vec3f(78.0, 156.0, 234.0),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_bezier_derivative_finite_difference_vec3f() -> vec2<bool> {
    // Central differences with step h = 2^-8 at t = 0.6. They are exact for the
    // quadratic apart from rounding; for the cubic the truncation error is
    // h^2 / 6 times the third derivative, 6 * 25, which is about 3.8e-4 per unit
    // of the per-component factor (up to 4). Rounding adds about 2^-23 * 50 / h.
    let h = 0.00390625;
    let q = quadratic_vec3f();
    let c = cubic_vec3f();
    let q_difference =
        (quadratic_bezier_point_vec3f(q, 0.6 + h) - quadratic_bezier_point_vec3f(q, 0.6 - h))
        / (2.0 * h);
    let c_difference = (cubic_bezier_point_vec3f(c, 0.6 + h) - cubic_bezier_point_vec3f(c, 0.6 - h))
        / (2.0 * h);
    return vec2(
            approx_eq_abs_vec3f(quadratic_bezier_derivative_vec3f(q, 0.6), q_difference, 0.002),
            approx_eq_abs_vec3f(cubic_bezier_derivative_vec3f(c, 0.6), c_difference, 0.004),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_split_vec3f() -> vec2<bool> {
    // At t = 0.25: first legs 2 and 3, then the split point 2.25.
    let halves = quadratic_bezier_split_vec3f(quadratic_vec3f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec3f(1.0, 2.0, 3.0))
            && approx_eq_abs_vec3f(first.p1, vec3f(2.0, 4.0, 6.0), tol)
            && approx_eq_abs_vec3f(first.p2, vec3f(2.25, 4.5, 6.75), tol),
            all(second.p0 == first.p2) && approx_eq_abs_vec3f(second.p1, vec3f(3.0, 6.0, 9.0), tol)
            && all(second.p2 == vec3f(-3.0, -6.0, -9.0)),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_split_vec3f() -> vec2<bool> {
    // At t = 0.25: levels (2, 3, -1.75), (2.25, 1.8125), then the split point
    // 2.140625, which is the point at t = 0.25.
    let halves = cubic_bezier_split_vec3f(cubic_vec3f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec3f(1.0, 2.0, 3.0))
            && approx_eq_abs_vec3f(first.p1, vec3f(2.0, 4.0, 6.0), tol)
            && approx_eq_abs_vec3f(first.p2, vec3f(2.25, 4.5, 6.75), tol)
            && approx_eq_abs_vec3f(first.p3, vec3f(2.140625, 4.28125, 6.421875), tol),
            all(second.p0 == first.p3)
            && approx_eq_abs_vec3f(second.p1, vec3f(1.8125, 3.625, 5.4375), tol)
            && approx_eq_abs_vec3f(second.p2, vec3f(-1.75, -3.5, -5.25), tol)
            && all(second.p3 == vec3f(2.0, 4.0, 6.0)),
        );
}

// Quadratic 1, 5, -3 and cubic 1, 5, -3, 2, for `vec4f`.

fn quadratic_vec4f() -> QuadraticBezier_vec4f {
    return QuadraticBezier_vec4f(
            vec4f(1.0, 2.0, 3.0, 4.0),
            vec4f(5.0, 10.0, 15.0, 20.0),
            vec4f(-3.0, -6.0, -9.0, -12.0),
        );
}

fn cubic_vec4f() -> CubicBezier_vec4f {
    return CubicBezier_vec4f(
            vec4f(1.0, 2.0, 3.0, 4.0),
            vec4f(5.0, 10.0, 15.0, 20.0),
            vec4f(-3.0, -6.0, -9.0, -12.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_point_vec4f() -> vec4<bool> {
    // 0.5625 * 1 + 0.375 * 5 + 0.0625 * -3 = 2.25 at t = 0.25.
    let c = quadratic_vec4f();
    return vec4(
            all(quadratic_bezier_point_vec4f(c, 0.0) == c.p0),
            all(quadratic_bezier_point_vec4f(c, 1.0) == c.p2),
            approx_eq_abs_vec4f(
                quadratic_bezier_point_vec4f(c, 0.25),
                vec4f(2.25, 4.5, 6.75, 9.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                quadratic_bezier_point_vec4f(c, 0.5),
                vec4f(2.0, 4.0, 6.0, 8.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_derivatives_vec4f() -> vec4<bool> {
    // 2 * (4 * 0.75 - 8 * 0.25) = 2 at t = 0.25; the ends give 2 * 4 and
    // 2 * -8; the second derivative is 2 * (1 - 10 - 3) = -24.
    let c = quadratic_vec4f();
    return vec4(
            approx_eq_abs_vec4f(
                quadratic_bezier_derivative_vec4f(c, 0.25),
                vec4f(2.0, 4.0, 6.0, 8.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                quadratic_bezier_derivative_vec4f(c, 0.0),
                vec4f(8.0, 16.0, 24.0, 32.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                quadratic_bezier_derivative_vec4f(c, 1.0),
                vec4f(-16.0, -32.0, -48.0, -64.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                quadratic_bezier_second_derivative_vec4f(c),
                vec4f(-24.0, -48.0, -72.0, -96.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_point_vec4f() -> vec4<bool> {
    // 0.421875 * 1 + 0.421875 * 5 + 0.140625 * -3 + 0.015625 * 2 = 2.140625.
    let c = cubic_vec4f();
    return vec4(
            all(cubic_bezier_point_vec4f(c, 0.0) == c.p0),
            all(cubic_bezier_point_vec4f(c, 1.0) == c.p3),
            approx_eq_abs_vec4f(
                cubic_bezier_point_vec4f(c, 0.25),
                vec4f(2.140625, 4.28125, 6.421875, 8.5625),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_point_vec4f(c, 0.5),
                vec4f(1.125, 2.25, 3.375, 4.5),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_derivatives_vec4f() -> vec4<bool> {
    // Leg differences 4, -8, 5: 3 * (4 * 0.5625 - 8 * 0.375 + 5 * 0.0625)
    // = -1.3125 at t = 0.25, and 3 * 5 = 15 at t = 1. Second differences -12
    // and 13: 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at t = 0.25, and 6 * 13 at
    // t = 1.
    let c = cubic_vec4f();
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bezier_derivative_vec4f(c, 0.25),
                vec4f(-1.3125, -2.625, -3.9375, -5.25),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_derivative_vec4f(c, 1.0),
                vec4f(15.0, 30.0, 45.0, 60.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_second_derivative_vec4f(c, 0.25),
                vec4f(-34.5, -69.0, -103.5, -138.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_second_derivative_vec4f(c, 1.0),
                vec4f(78.0, 156.0, 234.0, 312.0),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_bezier_derivative_finite_difference_vec4f() -> vec2<bool> {
    // Central differences with step h = 2^-8 at t = 0.6. They are exact for the
    // quadratic apart from rounding; for the cubic the truncation error is
    // h^2 / 6 times the third derivative, 6 * 25, which is about 3.8e-4 per unit
    // of the per-component factor (up to 4). Rounding adds about 2^-23 * 50 / h.
    let h = 0.00390625;
    let q = quadratic_vec4f();
    let c = cubic_vec4f();
    let q_difference =
        (quadratic_bezier_point_vec4f(q, 0.6 + h) - quadratic_bezier_point_vec4f(q, 0.6 - h))
        / (2.0 * h);
    let c_difference = (cubic_bezier_point_vec4f(c, 0.6 + h) - cubic_bezier_point_vec4f(c, 0.6 - h))
        / (2.0 * h);
    return vec2(
            approx_eq_abs_vec4f(quadratic_bezier_derivative_vec4f(q, 0.6), q_difference, 0.002),
            approx_eq_abs_vec4f(cubic_bezier_derivative_vec4f(c, 0.6), c_difference, 0.004),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_split_vec4f() -> vec2<bool> {
    // At t = 0.25: first legs 2 and 3, then the split point 2.25.
    let halves = quadratic_bezier_split_vec4f(quadratic_vec4f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec4f(1.0, 2.0, 3.0, 4.0))
            && approx_eq_abs_vec4f(first.p1, vec4f(2.0, 4.0, 6.0, 8.0), tol)
            && approx_eq_abs_vec4f(first.p2, vec4f(2.25, 4.5, 6.75, 9.0), tol),
            all(second.p0 == first.p2)
            && approx_eq_abs_vec4f(second.p1, vec4f(3.0, 6.0, 9.0, 12.0), tol)
            && all(second.p2 == vec4f(-3.0, -6.0, -9.0, -12.0)),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_split_vec4f() -> vec2<bool> {
    // At t = 0.25: levels (2, 3, -1.75), (2.25, 1.8125), then the split point
    // 2.140625, which is the point at t = 0.25.
    let halves = cubic_bezier_split_vec4f(cubic_vec4f(), 0.25);
    let first = halves[0];
    let second = halves[1];
    return vec2(
            all(first.p0 == vec4f(1.0, 2.0, 3.0, 4.0))
            && approx_eq_abs_vec4f(first.p1, vec4f(2.0, 4.0, 6.0, 8.0), tol)
            && approx_eq_abs_vec4f(first.p2, vec4f(2.25, 4.5, 6.75, 9.0), tol)
            && approx_eq_abs_vec4f(first.p3, vec4f(2.140625, 4.28125, 6.421875, 8.5625), tol),
            all(second.p0 == first.p3)
            && approx_eq_abs_vec4f(second.p1, vec4f(1.8125, 3.625, 5.4375, 7.25), tol)
            && approx_eq_abs_vec4f(second.p2, vec4f(-1.75, -3.5, -5.25, -7.0), tol)
            && all(second.p3 == vec4f(2.0, 4.0, 6.0, 8.0)),
        );
}

// Tangents and the length estimate, `vec2f`, in the xy plane.

@expects(vec4<bool>(true))
fn test_bezier_tangent_vec2f() -> vec4<bool> {
    // The arch (0, 0), (1, 1), (2, 0) leaves along (1, 1) and is level at its
    // middle. The cubic (0, 0), (1, 2), (3, 2), (4, 0) is level at t = 0.5,
    // where its derivative is (4.5, 0), and arrives along (1, -2) / sqrt(5).
    let arch = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 1.0), vec2f(2.0, 0.0));
    let hump = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(1.0, 2.0),
            vec2f(3.0, 2.0),
            vec2f(4.0, 0.0),
        );
    return vec4(
            approx_eq_abs_vec2f(
                quadratic_bezier_tangent_vec2f(arch, 0.0),
                vec2f(0.70710677, 0.70710677),
                tol,
            ),
            approx_eq_abs_vec2f(quadratic_bezier_tangent_vec2f(arch, 0.5), vec2f(1.0, 0.0), tol),
            approx_eq_abs_vec2f(cubic_bezier_tangent_vec2f(hump, 0.5), vec2f(1.0, 0.0), tol),
            approx_eq_abs_vec2f(
                cubic_bezier_tangent_vec2f(hump, 1.0),
                vec2f(0.4472136, -0.8944272),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bezier_tangent_fallback_vec2f() -> vec4<bool> {
    // A control point on the start point makes the derivative at t = 0 zero;
    // the tangent falls back to the direction from the first to the last point.
    // With every point equal, it is zero.
    let quadratic = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(0.0, 0.0), vec2f(3.0, 4.0));
    let cubic = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 0.0),
            vec2f(0.0, 3.0),
        );
    let point = QuadraticBezier_vec2f(vec2f(1.0, 2.0), vec2f(1.0, 2.0), vec2f(1.0, 2.0));
    return vec4(
            approx_eq_abs_vec2f(
                quadratic_bezier_tangent_vec2f(quadratic, 0.0),
                vec2f(0.6, 0.8),
                tol,
            ),
            approx_eq_abs_vec2f(cubic_bezier_tangent_vec2f(cubic, 0.0), vec2f(0.0, 1.0), tol),
            approx_eq_abs_vec2f(cubic_bezier_tangent_vec2f(cubic, 1.0), vec2f(0.0, 1.0), tol),
            all(quadratic_bezier_tangent_vec2f(point, 0.5) == vec2f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_length_estimate_vec2f() -> vec2<bool> {
    // A straight segment with its control point at the middle has length 2.
    // The arch has chord 2 and polygon 2 sqrt(2), so the estimate is
    // (4 + 2 sqrt(2)) / 3; its true length, about 2.2956, is within 0.9%.
    let straight = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 0.0), vec2f(2.0, 0.0));
    let arch = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 1.0), vec2f(2.0, 0.0));
    let estimate = quadratic_bezier_length_estimate_vec2f(arch);
    return vec2(
            approx_eq_abs_f32(quadratic_bezier_length_estimate_vec2f(straight), 2.0, tol),
            approx_eq_abs_f32(estimate, 2.2761423749153966, tol)
            && abs(estimate - 2.295587149392638) < 0.02 * 2.295587149392638,
        );
}

// Tangents and the length estimate, `vec3f`, in the xy plane.

@expects(vec4<bool>(true))
fn test_bezier_tangent_vec3f() -> vec4<bool> {
    // The arch (0, 0), (1, 1), (2, 0) leaves along (1, 1) and is level at its
    // middle. The cubic (0, 0), (1, 2), (3, 2), (4, 0) is level at t = 0.5,
    // where its derivative is (4.5, 0), and arrives along (1, -2) / sqrt(5).
    let arch = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 0.0),
            vec3f(2.0, 0.0, 0.0),
        );
    let hump = CubicBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 2.0, 0.0),
            vec3f(3.0, 2.0, 0.0),
            vec3f(4.0, 0.0, 0.0),
        );
    return vec4(
            approx_eq_abs_vec3f(
                quadratic_bezier_tangent_vec3f(arch, 0.0),
                vec3f(0.70710677, 0.70710677, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                quadratic_bezier_tangent_vec3f(arch, 0.5),
                vec3f(1.0, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(cubic_bezier_tangent_vec3f(hump, 0.5), vec3f(1.0, 0.0, 0.0), tol),
            approx_eq_abs_vec3f(
                cubic_bezier_tangent_vec3f(hump, 1.0),
                vec3f(0.4472136, -0.8944272, 0.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bezier_tangent_fallback_vec3f() -> vec4<bool> {
    // A control point on the start point makes the derivative at t = 0 zero;
    // the tangent falls back to the direction from the first to the last point.
    // With every point equal, it is zero.
    let quadratic = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(3.0, 4.0, 0.0),
        );
    let cubic = CubicBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 3.0, 0.0),
        );
    let point = QuadraticBezier_vec3f(
            vec3f(1.0, 2.0, 0.0),
            vec3f(1.0, 2.0, 0.0),
            vec3f(1.0, 2.0, 0.0),
        );
    return vec4(
            approx_eq_abs_vec3f(
                quadratic_bezier_tangent_vec3f(quadratic, 0.0),
                vec3f(0.6, 0.8, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(cubic_bezier_tangent_vec3f(cubic, 0.0), vec3f(0.0, 1.0, 0.0), tol),
            approx_eq_abs_vec3f(cubic_bezier_tangent_vec3f(cubic, 1.0), vec3f(0.0, 1.0, 0.0), tol),
            all(quadratic_bezier_tangent_vec3f(point, 0.5) == vec3f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_length_estimate_vec3f() -> vec2<bool> {
    // A straight segment with its control point at the middle has length 2.
    // The arch has chord 2 and polygon 2 sqrt(2), so the estimate is
    // (4 + 2 sqrt(2)) / 3; its true length, about 2.2956, is within 0.9%.
    let straight = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(2.0, 0.0, 0.0),
        );
    let arch = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 0.0),
            vec3f(2.0, 0.0, 0.0),
        );
    let estimate = quadratic_bezier_length_estimate_vec3f(arch);
    return vec2(
            approx_eq_abs_f32(quadratic_bezier_length_estimate_vec3f(straight), 2.0, tol),
            approx_eq_abs_f32(estimate, 2.2761423749153966, tol)
            && abs(estimate - 2.295587149392638) < 0.02 * 2.295587149392638,
        );
}

// Tangents and the length estimate, `vec4f`, in the xy plane.

@expects(vec4<bool>(true))
fn test_bezier_tangent_vec4f() -> vec4<bool> {
    // The arch (0, 0), (1, 1), (2, 0) leaves along (1, 1) and is level at its
    // middle. The cubic (0, 0), (1, 2), (3, 2), (4, 0) is level at t = 0.5,
    // where its derivative is (4.5, 0), and arrives along (1, -2) / sqrt(5).
    let arch = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
        );
    let hump = CubicBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 2.0, 0.0, 0.0),
            vec4f(3.0, 2.0, 0.0, 0.0),
            vec4f(4.0, 0.0, 0.0, 0.0),
        );
    return vec4(
            approx_eq_abs_vec4f(
                quadratic_bezier_tangent_vec4f(arch, 0.0),
                vec4f(0.70710677, 0.70710677, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                quadratic_bezier_tangent_vec4f(arch, 0.5),
                vec4f(1.0, 0.0, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_tangent_vec4f(hump, 0.5),
                vec4f(1.0, 0.0, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_tangent_vec4f(hump, 1.0),
                vec4f(0.4472136, -0.8944272, 0.0, 0.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bezier_tangent_fallback_vec4f() -> vec4<bool> {
    // A control point on the start point makes the derivative at t = 0 zero;
    // the tangent falls back to the direction from the first to the last point.
    // With every point equal, it is zero.
    let quadratic = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(3.0, 4.0, 0.0, 0.0),
        );
    let cubic = CubicBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 3.0, 0.0, 0.0),
        );
    let point = QuadraticBezier_vec4f(
            vec4f(1.0, 2.0, 0.0, 0.0),
            vec4f(1.0, 2.0, 0.0, 0.0),
            vec4f(1.0, 2.0, 0.0, 0.0),
        );
    return vec4(
            approx_eq_abs_vec4f(
                quadratic_bezier_tangent_vec4f(quadratic, 0.0),
                vec4f(0.6, 0.8, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_tangent_vec4f(cubic, 0.0),
                vec4f(0.0, 1.0, 0.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bezier_tangent_vec4f(cubic, 1.0),
                vec4f(0.0, 1.0, 0.0, 0.0),
                tol,
            ),
            all(quadratic_bezier_tangent_vec4f(point, 0.5) == vec4f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_length_estimate_vec4f() -> vec2<bool> {
    // A straight segment with its control point at the middle has length 2.
    // The arch has chord 2 and polygon 2 sqrt(2), so the estimate is
    // (4 + 2 sqrt(2)) / 3; its true length, about 2.2956, is within 0.9%.
    let straight = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
        );
    let arch = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
        );
    let estimate = quadratic_bezier_length_estimate_vec4f(arch);
    return vec2(
            approx_eq_abs_f32(quadratic_bezier_length_estimate_vec4f(straight), 2.0, tol),
            approx_eq_abs_f32(estimate, 2.2761423749153966, tol)
            && abs(estimate - 2.295587149392638) < 0.02 * 2.295587149392638,
        );
}
