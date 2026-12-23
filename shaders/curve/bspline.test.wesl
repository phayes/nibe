// Generated from src/shaders/curve/bspline.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bspline::cubic_bspline_point_f32;

import nibe_gpu::curve::bspline::cubic_bspline_derivative_f32;

import nibe_gpu::curve::bspline::cubic_bspline_second_derivative_f32;

import nibe_gpu::curve::bspline::cubic_bspline_to_bezier_f32;

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::curve::bspline::cubic_bspline_point_vec2f;

import nibe_gpu::curve::bspline::cubic_bspline_derivative_vec2f;

import nibe_gpu::curve::bspline::cubic_bspline_second_derivative_vec2f;

import nibe_gpu::curve::bspline::cubic_bspline_to_bezier_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::bspline::cubic_bspline_point_vec3f;

import nibe_gpu::curve::bspline::cubic_bspline_derivative_vec3f;

import nibe_gpu::curve::bspline::cubic_bspline_second_derivative_vec3f;

import nibe_gpu::curve::bspline::cubic_bspline_to_bezier_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::curve::bspline::cubic_bspline_point_vec4f;

import nibe_gpu::curve::bspline::cubic_bspline_derivative_vec4f;

import nibe_gpu::curve::bspline::cubic_bspline_second_derivative_vec4f;

import nibe_gpu::curve::bspline::cubic_bspline_to_bezier_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

// The expected values were worked out by hand from the 1D control points
// 6, 12, -6, 18, 30. 2e-5 allows a few ULP of the largest component, 120.
const tol = 0.00002;

@expects(vec4<bool>(true))
fn test_cubic_bspline_point_f32() -> vec4<bool> {
    // The weights at t = 1/2 are (1, 23, 23, 1) / 48, giving 162 / 48. The last
    // case is the start of the next segment, which must meet the end of this one.
    return vec4(
            approx_eq_abs_f32(cubic_bspline_point_f32(6.0, 12.0, -6.0, 18.0, 0.0), 8.0, tol),
            approx_eq_abs_f32(cubic_bspline_point_f32(6.0, 12.0, -6.0, 18.0, 0.5), 3.375, tol),
            approx_eq_abs_f32(cubic_bspline_point_f32(6.0, 12.0, -6.0, 18.0, 1.0), 1.0, tol),
            approx_eq_abs_f32(cubic_bspline_point_f32(12.0, -6.0, 18.0, 30.0, 0.0), 1.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_f32() -> vec4<bool> {
    // The derivative weights at t = 1/2 are (-1, -5, 5, 1) / 8, giving -78 / 8.
    return vec4(
            approx_eq_abs_f32(cubic_bspline_derivative_f32(6.0, 12.0, -6.0, 18.0, 0.0), -6.0, tol),
            approx_eq_abs_f32(cubic_bspline_derivative_f32(6.0, 12.0, -6.0, 18.0, 0.5), -9.75, tol),
            approx_eq_abs_f32(cubic_bspline_derivative_f32(6.0, 12.0, -6.0, 18.0, 1.0), 3.0, tol),
            approx_eq_abs_f32(cubic_bspline_derivative_f32(12.0, -6.0, 18.0, 30.0, 0.0), 3.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_f32() -> vec4<bool> {
    // Second differences -24 and 42, blended 3 to 1 at t = 1/4.
    return vec4(
            approx_eq_abs_f32(
                cubic_bspline_second_derivative_f32(6.0, 12.0, -6.0, 18.0, 0.0),
                -24.0,
                tol,
            ),
            approx_eq_abs_f32(
                cubic_bspline_second_derivative_f32(6.0, 12.0, -6.0, 18.0, 0.25),
                -7.5,
                tol,
            ),
            approx_eq_abs_f32(
                cubic_bspline_second_derivative_f32(6.0, 12.0, -6.0, 18.0, 1.0),
                42.0,
                tol,
            ),
            approx_eq_abs_f32(
                cubic_bspline_second_derivative_f32(12.0, -6.0, 18.0, 30.0, 0.0),
                42.0,
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_to_bezier_f32() -> vec4<bool> {
    let curve = cubic_bspline_to_bezier_f32(6.0, 12.0, -6.0, 18.0);
    return vec4(
            approx_eq_abs_f32(curve.p0, 8.0, tol),
            approx_eq_abs_f32(curve.p1, 6.0, tol),
            approx_eq_abs_f32(curve.p2, 0.0, tol),
            approx_eq_abs_f32(curve.p3, 1.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_point_vec2f() -> vec4<bool> {
    // The weights at t = 1/2 are (1, 23, 23, 1) / 48, giving 162 / 48. The last
    // case is the start of the next segment, which must meet the end of this one.
    return vec4(
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.0,
                ),
                vec2f(8.0, 16.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.5,
                ),
                vec2f(3.375, 6.75),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    1.0,
                ),
                vec2f(1.0, 2.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    vec2f(30.0, 60.0),
                    0.0,
                ),
                vec2f(1.0, 2.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_vec2f() -> vec4<bool> {
    // The derivative weights at t = 1/2 are (-1, -5, 5, 1) / 8, giving -78 / 8.
    return vec4(
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.0,
                ),
                vec2f(-6.0, -12.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.5,
                ),
                vec2f(-9.75, -19.5),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    1.0,
                ),
                vec2f(3.0, 6.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    vec2f(30.0, 60.0),
                    0.0,
                ),
                vec2f(3.0, 6.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_vec2f() -> vec4<bool> {
    // Second differences -24 and 42, blended 3 to 1 at t = 1/4.
    return vec4(
            approx_eq_abs_vec2f(
                cubic_bspline_second_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.0,
                ),
                vec2f(-24.0, -48.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_second_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    0.25,
                ),
                vec2f(-7.5, -15.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_second_derivative_vec2f(
                    vec2f(6.0, 12.0),
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    1.0,
                ),
                vec2f(42.0, 84.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_second_derivative_vec2f(
                    vec2f(12.0, 24.0),
                    vec2f(-6.0, -12.0),
                    vec2f(18.0, 36.0),
                    vec2f(30.0, 60.0),
                    0.0,
                ),
                vec2f(42.0, 84.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_to_bezier_vec2f() -> vec4<bool> {
    let curve = cubic_bspline_to_bezier_vec2f(
            vec2f(6.0, 12.0),
            vec2f(12.0, 24.0),
            vec2f(-6.0, -12.0),
            vec2f(18.0, 36.0),
        );
    return vec4(
            approx_eq_abs_vec2f(curve.p0, vec2f(8.0, 16.0), tol),
            approx_eq_abs_vec2f(curve.p1, vec2f(6.0, 12.0), tol),
            approx_eq_abs_vec2f(curve.p2, vec2f(0.0), tol),
            approx_eq_abs_vec2f(curve.p3, vec2f(1.0, 2.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_point_vec3f() -> vec4<bool> {
    // The weights at t = 1/2 are (1, 23, 23, 1) / 48, giving 162 / 48. The last
    // case is the start of the next segment, which must meet the end of this one.
    return vec4(
            approx_eq_abs_vec3f(
                cubic_bspline_point_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.0,
                ),
                vec3f(8.0, 16.0, 24.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_point_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.5,
                ),
                vec3f(3.375, 6.75, 10.125),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_point_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    1.0,
                ),
                vec3f(1.0, 2.0, 3.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_point_vec3f(
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    vec3f(30.0, 60.0, 90.0),
                    0.0,
                ),
                vec3f(1.0, 2.0, 3.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_vec3f() -> vec4<bool> {
    // The derivative weights at t = 1/2 are (-1, -5, 5, 1) / 8, giving -78 / 8.
    return vec4(
            approx_eq_abs_vec3f(
                cubic_bspline_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.0,
                ),
                vec3f(-6.0, -12.0, -18.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.5,
                ),
                vec3f(-9.75, -19.5, -29.25),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    1.0,
                ),
                vec3f(3.0, 6.0, 9.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_derivative_vec3f(
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    vec3f(30.0, 60.0, 90.0),
                    0.0,
                ),
                vec3f(3.0, 6.0, 9.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_vec3f() -> vec4<bool> {
    // Second differences -24 and 42, blended 3 to 1 at t = 1/4.
    return vec4(
            approx_eq_abs_vec3f(
                cubic_bspline_second_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.0,
                ),
                vec3f(-24.0, -48.0, -72.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_second_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    0.25,
                ),
                vec3f(-7.5, -15.0, -22.5),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_second_derivative_vec3f(
                    vec3f(6.0, 12.0, 18.0),
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    1.0,
                ),
                vec3f(42.0, 84.0, 126.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_bspline_second_derivative_vec3f(
                    vec3f(12.0, 24.0, 36.0),
                    vec3f(-6.0, -12.0, -18.0),
                    vec3f(18.0, 36.0, 54.0),
                    vec3f(30.0, 60.0, 90.0),
                    0.0,
                ),
                vec3f(42.0, 84.0, 126.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_to_bezier_vec3f() -> vec4<bool> {
    let curve = cubic_bspline_to_bezier_vec3f(
            vec3f(6.0, 12.0, 18.0),
            vec3f(12.0, 24.0, 36.0),
            vec3f(-6.0, -12.0, -18.0),
            vec3f(18.0, 36.0, 54.0),
        );
    return vec4(
            approx_eq_abs_vec3f(curve.p0, vec3f(8.0, 16.0, 24.0), tol),
            approx_eq_abs_vec3f(curve.p1, vec3f(6.0, 12.0, 18.0), tol),
            approx_eq_abs_vec3f(curve.p2, vec3f(0.0), tol),
            approx_eq_abs_vec3f(curve.p3, vec3f(1.0, 2.0, 3.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_point_vec4f() -> vec4<bool> {
    // The weights at t = 1/2 are (1, 23, 23, 1) / 48, giving 162 / 48. The last
    // case is the start of the next segment, which must meet the end of this one.
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_point_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.0,
                ),
                vec4f(8.0, 16.0, 24.0, 32.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_point_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.5,
                ),
                vec4f(3.375, 6.75, 10.125, 13.5),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_point_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    1.0,
                ),
                vec4f(1.0, 2.0, 3.0, 4.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_point_vec4f(
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    vec4f(30.0, 60.0, 90.0, 120.0),
                    0.0,
                ),
                vec4f(1.0, 2.0, 3.0, 4.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_vec4f() -> vec4<bool> {
    // The derivative weights at t = 1/2 are (-1, -5, 5, 1) / 8, giving -78 / 8.
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.0,
                ),
                vec4f(-6.0, -12.0, -18.0, -24.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.5,
                ),
                vec4f(-9.75, -19.5, -29.25, -39.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    1.0,
                ),
                vec4f(3.0, 6.0, 9.0, 12.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_vec4f(
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    vec4f(30.0, 60.0, 90.0, 120.0),
                    0.0,
                ),
                vec4f(3.0, 6.0, 9.0, 12.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_vec4f() -> vec4<bool> {
    // Second differences -24 and 42, blended 3 to 1 at t = 1/4.
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.0,
                ),
                vec4f(-24.0, -48.0, -72.0, -96.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    0.25,
                ),
                vec4f(-7.5, -15.0, -22.5, -30.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_vec4f(
                    vec4f(6.0, 12.0, 18.0, 24.0),
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    1.0,
                ),
                vec4f(42.0, 84.0, 126.0, 168.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_vec4f(
                    vec4f(12.0, 24.0, 36.0, 48.0),
                    vec4f(-6.0, -12.0, -18.0, -24.0),
                    vec4f(18.0, 36.0, 54.0, 72.0),
                    vec4f(30.0, 60.0, 90.0, 120.0),
                    0.0,
                ),
                vec4f(42.0, 84.0, 126.0, 168.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_to_bezier_vec4f() -> vec4<bool> {
    let curve = cubic_bspline_to_bezier_vec4f(
            vec4f(6.0, 12.0, 18.0, 24.0),
            vec4f(12.0, 24.0, 36.0, 48.0),
            vec4f(-6.0, -12.0, -18.0, -24.0),
            vec4f(18.0, 36.0, 54.0, 72.0),
        );
    return vec4(
            approx_eq_abs_vec4f(curve.p0, vec4f(8.0, 16.0, 24.0, 32.0), tol),
            approx_eq_abs_vec4f(curve.p1, vec4f(6.0, 12.0, 18.0, 24.0), tol),
            approx_eq_abs_vec4f(curve.p2, vec4f(0.0), tol),
            approx_eq_abs_vec4f(curve.p3, vec4f(1.0, 2.0, 3.0, 4.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bspline_repeated_point_starts_curve() -> vec2<bool> {
    // Repeating a point three times starts the curve there, at rest.
    let p = vec2f(3.0, -7.0);
    let q = vec2f(5.0, 11.0);
    return vec2(
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(p, p, p, q, 0.0),
                vec2f(3.0, -7.0),
                0.000002,
            ),
            all(cubic_bspline_derivative_vec2f(p, p, p, q, 0.0) == vec2f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_mirrored_point_starts_and_ends_curve() -> vec4<bool> {
    // The points a = (3, -7), b = (5, 11), c = (-2, 4), with 2 a - b = (1, -25)
    // added before them and 2 c - b = (-9, -3) after. The curve leaves `a` with
    // velocity b - a, and reaches `c` with velocity c - b.
    let before = vec2f(1.0, -25.0);
    let a = vec2f(3.0, -7.0);
    let b = vec2f(5.0, 11.0);
    let c = vec2f(-2.0, 4.0);
    let after = vec2f(-9.0, -3.0);
    return vec4(
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(before, a, b, c, 0.0),
                vec2f(3.0, -7.0),
                0.000004,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(before, a, b, c, 0.0),
                vec2f(2.0, 18.0),
                0.000004,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_point_vec2f(a, b, c, after, 1.0),
                vec2f(-2.0, 4.0),
                0.000004,
            ),
            approx_eq_abs_vec2f(
                cubic_bspline_derivative_vec2f(a, b, c, after, 1.0),
                vec2f(-7.0, -7.0),
                0.000004,
            ),
        );
}
