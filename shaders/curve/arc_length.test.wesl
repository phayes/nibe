// Generated from src/shaders/curve/arc_length.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::{CubicBezier_vec2f, QuadraticBezier_vec2f};
import nibe_gpu::curve::arc_length::{
    cubic_bezier_arc_length_vec2f,
    quadratic_bezier_arc_length_vec2f
};

import nibe_gpu::curve::bezier::{CubicBezier_vec3f, QuadraticBezier_vec3f};
import nibe_gpu::curve::arc_length::{
    cubic_bezier_arc_length_vec3f,
    quadratic_bezier_arc_length_vec3f
};

import nibe_gpu::curve::bezier::{CubicBezier_vec4f, QuadraticBezier_vec4f};
import nibe_gpu::curve::arc_length::{
    cubic_bezier_arc_length_vec4f,
    quadratic_bezier_arc_length_vec4f
};

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

// Reference lengths below come from adaptive quadrature in double precision.
// Each tolerance is the documented quadrature error for the curve's turning
// angle plus a few ULP of rounding.

// `vec2f`, with curves in the xy plane.

@expects(vec3<bool>(true))
fn test_arc_length_polynomial_speed_vec2f() -> vec3<bool> {
    // A straight cubic with evenly spaced points has constant speed 3, and a
    // quadratic with p1 = p0 has speed 6t along a line. Gauss–Legendre
    // integrates both without truncation error. A reversed range is negative.
    let straight = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(1.0, 0.0),
            vec2f(2.0, 0.0),
            vec2f(3.0, 0.0),
        );
    let accelerating = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(0.0, 0.0), vec2f(3.0, 0.0));
    return vec3(
            approx_eq_abs_f32(cubic_bezier_arc_length_vec2f(straight, 0.0, 1.0), 3.0, 0.000002),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec2f(accelerating, 0.0, 0.5),
                0.75,
                0.000002,
            ),
            approx_eq_abs_f32(cubic_bezier_arc_length_vec2f(straight, 0.75, 0.25), -1.5, 0.000002),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_arc_length_arch_vec2f() -> vec2<bool> {
    // The arch (0, 0), (1, 1), (2, 0) turns 90°: 0.01% of about 2.3 is 2.3e-4.
    // Its first half turns less, so the same tolerance covers it.
    let arch = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 1.0), vec2f(2.0, 0.0));
    return vec2(
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec2f(arch, 0.0, 1.0),
                2.295587149392638,
                0.00023,
            ),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec2f(arch, 0.0, 0.5),
                1.147793574696319,
                0.00023,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_arc_length_quarter_circle_vec2f() -> vec2<bool> {
    // The usual cubic approximation of a quarter of the unit circle, whose
    // control polygon turns 45° twice: 0.05% of about 1.57 is 7.9e-4.
    let k = 0.5522847498;
    let arc = CubicBezier_vec2f(vec2f(1.0, 0.0), vec2f(1.0, k), vec2f(k, 1.0), vec2f(0.0, 1.0));
    return vec2(
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec2f(arc, 0.0, 1.0),
                1.5710166980604843,
                0.0008,
            ),
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec2f(arc, 0.25, 0.75),
                0.7714774296188498,
                0.0008,
            ),
        );
}

// `vec3f`, with curves in the xy plane.

@expects(vec3<bool>(true))
fn test_arc_length_polynomial_speed_vec3f() -> vec3<bool> {
    // A straight cubic with evenly spaced points has constant speed 3, and a
    // quadratic with p1 = p0 has speed 6t along a line. Gauss–Legendre
    // integrates both without truncation error. A reversed range is negative.
    let straight = CubicBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(2.0, 0.0, 0.0),
            vec3f(3.0, 0.0, 0.0),
        );
    let accelerating = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 0.0),
            vec3f(3.0, 0.0, 0.0),
        );
    return vec3(
            approx_eq_abs_f32(cubic_bezier_arc_length_vec3f(straight, 0.0, 1.0), 3.0, 0.000002),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec3f(accelerating, 0.0, 0.5),
                0.75,
                0.000002,
            ),
            approx_eq_abs_f32(cubic_bezier_arc_length_vec3f(straight, 0.75, 0.25), -1.5, 0.000002),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_arc_length_arch_vec3f() -> vec2<bool> {
    // The arch (0, 0), (1, 1), (2, 0) turns 90°: 0.01% of about 2.3 is 2.3e-4.
    // Its first half turns less, so the same tolerance covers it.
    let arch = QuadraticBezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 0.0),
            vec3f(2.0, 0.0, 0.0),
        );
    return vec2(
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec3f(arch, 0.0, 1.0),
                2.295587149392638,
                0.00023,
            ),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec3f(arch, 0.0, 0.5),
                1.147793574696319,
                0.00023,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_arc_length_quarter_circle_vec3f() -> vec2<bool> {
    // The usual cubic approximation of a quarter of the unit circle, whose
    // control polygon turns 45° twice: 0.05% of about 1.57 is 7.9e-4.
    let k = 0.5522847498;
    let arc = CubicBezier_vec3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(1.0, k, 0.0),
            vec3f(k, 1.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
        );
    return vec2(
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec3f(arc, 0.0, 1.0),
                1.5710166980604843,
                0.0008,
            ),
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec3f(arc, 0.25, 0.75),
                0.7714774296188498,
                0.0008,
            ),
        );
}

// `vec4f`, with curves in the xy plane.

@expects(vec3<bool>(true))
fn test_arc_length_polynomial_speed_vec4f() -> vec3<bool> {
    // A straight cubic with evenly spaced points has constant speed 3, and a
    // quadratic with p1 = p0 has speed 6t along a line. Gauss–Legendre
    // integrates both without truncation error. A reversed range is negative.
    let straight = CubicBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
            vec4f(3.0, 0.0, 0.0, 0.0),
        );
    let accelerating = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(3.0, 0.0, 0.0, 0.0),
        );
    return vec3(
            approx_eq_abs_f32(cubic_bezier_arc_length_vec4f(straight, 0.0, 1.0), 3.0, 0.000002),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec4f(accelerating, 0.0, 0.5),
                0.75,
                0.000002,
            ),
            approx_eq_abs_f32(cubic_bezier_arc_length_vec4f(straight, 0.75, 0.25), -1.5, 0.000002),
        );
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_arc_length_arch_vec4f() -> vec2<bool> {
    // The arch (0, 0), (1, 1), (2, 0) turns 90°: 0.01% of about 2.3 is 2.3e-4.
    // Its first half turns less, so the same tolerance covers it.
    let arch = QuadraticBezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(2.0, 0.0, 0.0, 0.0),
        );
    return vec2(
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec4f(arch, 0.0, 1.0),
                2.295587149392638,
                0.00023,
            ),
            approx_eq_abs_f32(
                quadratic_bezier_arc_length_vec4f(arch, 0.0, 0.5),
                1.147793574696319,
                0.00023,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_arc_length_quarter_circle_vec4f() -> vec2<bool> {
    // The usual cubic approximation of a quarter of the unit circle, whose
    // control polygon turns 45° twice: 0.05% of about 1.57 is 7.9e-4.
    let k = 0.5522847498;
    let arc = CubicBezier_vec4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(1.0, k, 0.0, 0.0),
            vec4f(k, 1.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
        );
    return vec2(
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec4f(arc, 0.0, 1.0),
                1.5710166980604843,
                0.0008,
            ),
            approx_eq_abs_f32(
                cubic_bezier_arc_length_vec4f(arc, 0.25, 0.75),
                0.7714774296188498,
                0.0008,
            ),
        );
}
