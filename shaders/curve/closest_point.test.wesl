// Generated from src/shaders/curve/closest_point.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::{
    CubicBezier_vec2f,
    QuadraticBezier_vec2f,
    cubic_bezier_point_vec2f,
    quadratic_bezier_point_vec2f
};
import nibe_gpu::curve::closest_point::{
    BezierClosestPoint_vec2f,
    cubic_bezier_closest_point_vec2f,
    quadratic_bezier_closest_point_vec2f
};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::bezier::{
    CubicBezier_vec3f,
    QuadraticBezier_vec3f,
    cubic_bezier_point_vec3f,
    quadratic_bezier_point_vec3f
};
import nibe_gpu::curve::closest_point::{
    BezierClosestPoint_vec3f,
    cubic_bezier_closest_point_vec3f,
    quadratic_bezier_closest_point_vec3f
};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::curve::bezier::{
    CubicBezier_vec4f,
    QuadraticBezier_vec4f,
    cubic_bezier_point_vec4f,
    quadratic_bezier_point_vec4f
};
import nibe_gpu::curve::closest_point::{
    BezierClosestPoint_vec4f,
    cubic_bezier_closest_point_vec4f,
    quadratic_bezier_closest_point_vec4f
};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_rel_f32};
import nibe_gpu::hash::integer::pcg3d;

// Expected values marked "reference" come from polynomial roots at 50 digits in
// mpmath 1.3.0, computed by misc/tools/references/curve/curve.py.

// A few ULP of the sizes below, which are at most 8.
const tol = 0.000003;

// The parameter is the least accurate result, by the ratio of the size to the
// curve's speed and bend. All the minima below are well separated.
const t_tol = 0.00001;

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_quadratic_two_minima_vec2f() -> vec3<bool> {
    let curve = QuadraticBezier_vec2f(vec2f(-2.0, 4.0), vec2f(0.0, -4.0), vec2f(2.0, 4.0));
    let found = quadratic_bezier_closest_point_vec2f(curve, vec2f(0.0625, 3.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.896838039443, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(1.5873522, 2.519687), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 1.59871035627, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_quadratic_two_minima_mirrored_vec2f() -> vec3<bool> {
    let curve = QuadraticBezier_vec2f(vec2f(-2.0, 4.0), vec2f(0.0, -4.0), vec2f(2.0, 4.0));
    let found = quadratic_bezier_closest_point_vec2f(curve, vec2f(-0.0625, 3.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.103161960557, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(-1.5873522, 2.519687), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 1.59871035627, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_three_minima_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(4.0, 3.0),
            vec2f(-3.0, 3.0),
            vec2f(1.0, 0.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(0.4375, 1.5));
    return vec3(
            approx_eq_abs_f32(found.t, 0.844076359948, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(-0.15218025, 1.1845031), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.668775806886, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_s_shape_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(6.0, 1.0),
            vec2f(-5.0, 2.0),
            vec2f(1.0, 3.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(0.4375, 1.5));
    return vec3(
            approx_eq_abs_f32(found.t, 0.507184661228, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(0.44612765, 1.521554), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.0232166010033, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_near_cusp_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(1.0, 1.0),
            vec2f(0.0, 1.0),
            vec2f(1.0, 0.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(0.5, 0.875));
    return vec3(
            approx_eq_abs_f32(found.t, 0.5, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(0.5, 0.75), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.125, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_quadratic_sharp_bend_vec2f() -> vec3<bool> {
    let curve = QuadraticBezier_vec2f(vec2f(0.0, -4.0), vec2f(1.0, 2.0), vec2f(1.0, -1.0));
    let found = quadratic_bezier_closest_point_vec2f(curve, vec2f(1.0, -3.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.103168859735, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(0.19569391, -2.857768), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.816785304271, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_beside_bend_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(3.0, 3.0),
            vec2f(4.0, 4.0),
            vec2f(-2.0, 3.0),
            vec2f(-4.0, 2.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(-1.0, 3.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.658326770894, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(-0.98783195, 2.9452455), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.0560903320774, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_power_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(5.0, 0.0),
            vec2f(10.0, 0.0),
            vec2f(15.0, 15.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(6.0, 3.875));
    return vec3(
            approx_eq_abs_f32(found.t, 0.5, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(7.5, 1.875), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 2.5, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_power_rotated_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(3.0, 4.0),
            vec2f(6.0, 8.0),
            vec2f(-3.0, 21.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(0.5, 7.125));
    return vec3(
            approx_eq_abs_f32(found.t, 0.5, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(3.0, 7.125), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 2.5, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_nearly_coincident_vec2f() -> vec3<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(0.0000009536743, 0.0),
            vec2f(4.0, 0.0),
            vec2f(4.0, 0.0),
        );
    let found = cubic_bezier_closest_point_vec2f(curve, vec2f(2.0, 3.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.499999940395, t_tol),
            approx_eq_abs_vec2f(found.point, vec2f(2.0, 0.0), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 3, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_quadratic_vec3f() -> vec3<bool> {
    let curve = QuadraticBezier_vec3f(
            vec3f(1.0, 0.0, 2.0),
            vec3f(3.0, 5.0, -1.0),
            vec3f(-2.0, 1.0, 4.0),
        );
    let found = quadratic_bezier_closest_point_vec3f(curve, vec3f(1.0, 2.0, 1.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.252291244758, t_tol),
            approx_eq_abs_vec3f(found.point, vec3f(1.5636089, 1.9500546, 0.9954595), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.565835772842, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_vec3f() -> vec3<bool> {
    let curve = CubicBezier_vec3f(
            vec3f(1.0, 0.0, 2.0),
            vec3f(3.0, 5.0, -1.0),
            vec3f(-2.0, 1.0, 4.0),
            vec3f(0.0, -3.0, 1.0),
        );
    let found = cubic_bezier_closest_point_vec3f(curve, vec3f(1.0, 1.0, 1.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.0863121503722, t_tol),
            approx_eq_abs_vec3f(found.point, vec3f(1.3704295, 1.0993251, 1.3916974), 8.0 * t_tol),
            approx_eq_abs_f32(found.distance, 0.548188228894, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_quadratic_vec4f() -> vec3<bool> {
    let curve = QuadraticBezier_vec4f(
            vec4f(1.0, 0.0, 2.0, 1.0),
            vec4f(3.0, 5.0, -1.0, 0.0),
            vec4f(-2.0, 1.0, 4.0, 2.0),
        );
    let found = quadratic_bezier_closest_point_vec4f(curve, vec4f(1.0, 2.0, 1.0, 1.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.246510709721, t_tol),
            approx_eq_abs_vec4f(
                found.point,
                vec4f(1.5606701, 1.9181993, 1.007076, 0.68928117),
                8.0 * t_tol,
            ),
            approx_eq_abs_f32(found.distance, 0.646249645199, tol),
        );
}

// Reference.
@expects(vec3<bool>(true))
fn test_closest_point_cubic_vec4f() -> vec3<bool> {
    let curve = CubicBezier_vec4f(
            vec4f(1.0, 0.0, 2.0, 1.0),
            vec4f(3.0, 5.0, -1.0, 0.0),
            vec4f(-2.0, 1.0, 4.0, 2.0),
            vec4f(0.0, -3.0, 1.0, 1.0),
        );
    let found = cubic_bezier_closest_point_vec4f(curve, vec4f(1.0, 1.0, 1.0, 1.0));
    return vec3(
            approx_eq_abs_f32(found.t, 0.0841870501381, t_tol),
            approx_eq_abs_vec4f(
                found.point,
                vec4f(1.364639, 1.0768144, 1.4028689, 0.807646),
                8.0 * t_tol,
            ),
            approx_eq_abs_f32(found.distance, 0.581519960617, tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_closest_point_ends_vec2f() -> vec4<bool> {
    // Points beyond each end of the curve, at offsets (-3, -4) and (5, -12).
    let curve = QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 2.0), vec2f(2.0, 0.0));
    let start = quadratic_bezier_closest_point_vec2f(curve, vec2f(-3.0, -4.0));
    let end = quadratic_bezier_closest_point_vec2f(curve, vec2f(7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec2f(0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec2f(2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_closest_point_ends_vec2f() -> vec4<bool> {
    let curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(0.0, 2.0),
            vec2f(2.0, 2.0),
            vec2f(2.0, 0.0),
        );
    let start = cubic_bezier_closest_point_vec2f(curve, vec2f(-3.0, -4.0));
    let end = cubic_bezier_closest_point_vec2f(curve, vec2f(7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec2f(0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec2f(2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_closest_point_at_last_control_point_vec2f() -> vec4f {
    // `p` is the end of the curve, so the parameter and distance are exact. The
    // interior search alone stops just short of it in both cases.
    let quadratic = quadratic_bezier_closest_point_vec2f(
            QuadraticBezier_vec2f(vec2f(-5.0, 4.0), vec2f(4.0, -4.0), vec2f(1.0, -6.0)),
            vec2f(1.0, -6.0),
        );
    let cubic = cubic_bezier_closest_point_vec2f(
            CubicBezier_vec2f(
                vec2f(1.0, -1.0),
                vec2f(-3.0, -6.0),
                vec2f(-2.0, 0.0),
                vec2f(-2.0, -1.0),
            ),
            vec2f(-2.0, -1.0),
        );
    return vec4f(quadratic.t, quadratic.distance, cubic.t, cubic.distance);
}

@expects(vec4<bool>(true))
fn test_closest_point_scale_vec2f() -> vec4<bool> {
    // Reference: the two-minima quadratic and the three-minima cubic above, scaled by
    // 2^-50 and 2^50. Unscaled products of these would leave the range of `f32`.
    let tiny = 8.881784197001252e-16;
    let huge = 1125899906842624.0;
    let small_curve = QuadraticBezier_vec2f(
            vec2f(-2.0, 4.0) * tiny,
            vec2f(0.0, -4.0) * tiny,
            vec2f(2.0, 4.0) * tiny,
        );
    let large_curve = CubicBezier_vec2f(
            vec2f(0.0, 0.0) * huge,
            vec2f(4.0, 3.0) * huge,
            vec2f(-3.0, 3.0) * huge,
            vec2f(1.0, 0.0) * huge,
        );
    let small = quadratic_bezier_closest_point_vec2f(small_curve, vec2f(0.0625, 3.0) * tiny);
    let large = cubic_bezier_closest_point_vec2f(large_curve, vec2f(0.4375, 1.5) * huge);
    return vec4(
            approx_eq_abs_f32(small.t, 0.896838039443, t_tol),
            approx_eq_rel_f32(small.distance, 1.59871035627 * tiny, 0.000002),
            approx_eq_abs_f32(large.t, 0.844076359948, t_tol),
            approx_eq_rel_f32(large.distance, 0.668775806886 * huge, 0.000003),
        );
}

@expects(vec4<bool>(true))
fn test_closest_point_coincident_control_points_vec2f() -> vec4<bool> {
    // A single point, then curves that trace the straight segment from the origin
    // to (4, 0) with control points that coincide with its ends. With the first
    // two points at the start and the rest at the end, x is 4 t² for the quadratic and
    // 4 (3 t² - 2 t³) for the cubic.
    let p = vec2f(2.0, 3.0);
    let q = vec2f(-1.0, -1.0);
    let start = vec2f(0.0, 0.0);
    let end = vec2f(4.0, 0.0);
    let single_quadratic = quadratic_bezier_closest_point_vec2f(QuadraticBezier_vec2f(q, q, q), p);
    let single_cubic = cubic_bezier_closest_point_vec2f(CubicBezier_vec2f(q, q, q, q), p);
    let quadratic = quadratic_bezier_closest_point_vec2f(
            QuadraticBezier_vec2f(start, start, end),
            p,
        );
    let cubic = cubic_bezier_closest_point_vec2f(CubicBezier_vec2f(start, start, end, end), p);
    return vec4(
            single_quadratic.t == 0.0 && all(single_quadratic.point == q)
            && approx_eq_abs_f32(single_quadratic.distance, 5.0, tol),
            single_cubic.t == 0.0 && all(single_cubic.point == q)
            && approx_eq_abs_f32(single_cubic.distance, 5.0, tol),
            approx_eq_abs_f32(quadratic.t, 0.7071067811865476, t_tol)
            && approx_eq_abs_f32(quadratic.distance, 3.0, tol),
            approx_eq_abs_f32(cubic.t, 0.5, t_tol) && approx_eq_abs_f32(cubic.distance, 3.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_closest_point_ends_vec3f() -> vec4<bool> {
    // Points beyond each end of the curve, at offsets (-3, -4) and (5, -12).
    let curve = QuadraticBezier_vec3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 2.0),
            vec3f(1.0, 2.0, 0.0),
        );
    let start = quadratic_bezier_closest_point_vec3f(curve, vec3f(1.0, -3.0, -4.0));
    let end = quadratic_bezier_closest_point_vec3f(curve, vec3f(1.0, 7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec3f(1.0, 0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec3f(1.0, 2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_closest_point_ends_vec3f() -> vec4<bool> {
    let curve = CubicBezier_vec3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(1.0, 0.0, 2.0),
            vec3f(1.0, 2.0, 2.0),
            vec3f(1.0, 2.0, 0.0),
        );
    let start = cubic_bezier_closest_point_vec3f(curve, vec3f(1.0, -3.0, -4.0));
    let end = cubic_bezier_closest_point_vec3f(curve, vec3f(1.0, 7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec3f(1.0, 0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec3f(1.0, 2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_closest_point_at_last_control_point_vec3f() -> vec4f {
    // `p` is the end of the curve, so the parameter and distance are exact. The
    // interior search alone stops just short of it in both cases.
    let quadratic = quadratic_bezier_closest_point_vec3f(
            QuadraticBezier_vec3f(
                vec3f(1.0, -5.0, 4.0),
                vec3f(1.0, 4.0, -4.0),
                vec3f(1.0, 1.0, -6.0),
            ),
            vec3f(1.0, 1.0, -6.0),
        );
    let cubic = cubic_bezier_closest_point_vec3f(
            CubicBezier_vec3f(
                vec3f(1.0, 1.0, -1.0),
                vec3f(1.0, -3.0, -6.0),
                vec3f(1.0, -2.0, 0.0),
                vec3f(1.0, -2.0, -1.0),
            ),
            vec3f(1.0, -2.0, -1.0),
        );
    return vec4f(quadratic.t, quadratic.distance, cubic.t, cubic.distance);
}

@expects(vec4<bool>(true))
fn test_closest_point_scale_vec3f() -> vec4<bool> {
    // Reference: the two-minima quadratic and the three-minima cubic above, scaled by
    // 2^-50 and 2^50. Unscaled products of these would leave the range of `f32`.
    let tiny = 8.881784197001252e-16;
    let huge = 1125899906842624.0;
    let small_curve = QuadraticBezier_vec3f(
            vec3f(1.0, -2.0, 4.0) * tiny,
            vec3f(1.0, 0.0, -4.0) * tiny,
            vec3f(1.0, 2.0, 4.0) * tiny,
        );
    let large_curve = CubicBezier_vec3f(
            vec3f(1.0, 0.0, 0.0) * huge,
            vec3f(1.0, 4.0, 3.0) * huge,
            vec3f(1.0, -3.0, 3.0) * huge,
            vec3f(1.0, 1.0, 0.0) * huge,
        );
    let small = quadratic_bezier_closest_point_vec3f(small_curve, vec3f(1.0, 0.0625, 3.0) * tiny);
    let large = cubic_bezier_closest_point_vec3f(large_curve, vec3f(1.0, 0.4375, 1.5) * huge);
    return vec4(
            approx_eq_abs_f32(small.t, 0.896838039443, t_tol),
            approx_eq_rel_f32(small.distance, 1.59871035627 * tiny, 0.000002),
            approx_eq_abs_f32(large.t, 0.844076359948, t_tol),
            approx_eq_rel_f32(large.distance, 0.668775806886 * huge, 0.000003),
        );
}

@expects(vec4<bool>(true))
fn test_closest_point_coincident_control_points_vec3f() -> vec4<bool> {
    // A single point, then curves that trace the straight segment from the origin
    // to (4, 0) with control points that coincide with its ends. With the first
    // two points at the start and the rest at the end, x is 4 t² for the quadratic and
    // 4 (3 t² - 2 t³) for the cubic.
    let p = vec3f(1.0, 2.0, 3.0);
    let q = vec3f(1.0, -1.0, -1.0);
    let start = vec3f(1.0, 0.0, 0.0);
    let end = vec3f(1.0, 4.0, 0.0);
    let single_quadratic = quadratic_bezier_closest_point_vec3f(QuadraticBezier_vec3f(q, q, q), p);
    let single_cubic = cubic_bezier_closest_point_vec3f(CubicBezier_vec3f(q, q, q, q), p);
    let quadratic = quadratic_bezier_closest_point_vec3f(
            QuadraticBezier_vec3f(start, start, end),
            p,
        );
    let cubic = cubic_bezier_closest_point_vec3f(CubicBezier_vec3f(start, start, end, end), p);
    return vec4(
            single_quadratic.t == 0.0 && all(single_quadratic.point == q)
            && approx_eq_abs_f32(single_quadratic.distance, 5.0, tol),
            single_cubic.t == 0.0 && all(single_cubic.point == q)
            && approx_eq_abs_f32(single_cubic.distance, 5.0, tol),
            approx_eq_abs_f32(quadratic.t, 0.7071067811865476, t_tol)
            && approx_eq_abs_f32(quadratic.distance, 3.0, tol),
            approx_eq_abs_f32(cubic.t, 0.5, t_tol) && approx_eq_abs_f32(cubic.distance, 3.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_closest_point_ends_vec4f() -> vec4<bool> {
    // Points beyond each end of the curve, at offsets (-3, -4) and (5, -12).
    let curve = QuadraticBezier_vec4f(
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(1.0, 1.0, 1.0, 2.0),
            vec4f(1.0, 1.0, 2.0, 0.0),
        );
    let start = quadratic_bezier_closest_point_vec4f(curve, vec4f(1.0, 1.0, -3.0, -4.0));
    let end = quadratic_bezier_closest_point_vec4f(curve, vec4f(1.0, 1.0, 7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec4f(1.0, 1.0, 0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec4f(1.0, 1.0, 2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_closest_point_ends_vec4f() -> vec4<bool> {
    let curve = CubicBezier_vec4f(
            vec4f(1.0, 1.0, 0.0, 0.0),
            vec4f(1.0, 1.0, 0.0, 2.0),
            vec4f(1.0, 1.0, 2.0, 2.0),
            vec4f(1.0, 1.0, 2.0, 0.0),
        );
    let start = cubic_bezier_closest_point_vec4f(curve, vec4f(1.0, 1.0, -3.0, -4.0));
    let end = cubic_bezier_closest_point_vec4f(curve, vec4f(1.0, 1.0, 7.0, -12.0));
    return vec4(
            start.t == 0.0 && all(start.point == vec4f(1.0, 1.0, 0.0, 0.0)),
            approx_eq_abs_f32(start.distance, 5.0, tol),
            end.t == 1.0 && all(end.point == vec4f(1.0, 1.0, 2.0, 0.0)),
            approx_eq_abs_f32(end.distance, 13.0, tol),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_closest_point_at_last_control_point_vec4f() -> vec4f {
    // `p` is the end of the curve, so the parameter and distance are exact. The
    // interior search alone stops just short of it in both cases.
    let quadratic = quadratic_bezier_closest_point_vec4f(
            QuadraticBezier_vec4f(
                vec4f(1.0, 1.0, -5.0, 4.0),
                vec4f(1.0, 1.0, 4.0, -4.0),
                vec4f(1.0, 1.0, 1.0, -6.0),
            ),
            vec4f(1.0, 1.0, 1.0, -6.0),
        );
    let cubic = cubic_bezier_closest_point_vec4f(
            CubicBezier_vec4f(
                vec4f(1.0, 1.0, 1.0, -1.0),
                vec4f(1.0, 1.0, -3.0, -6.0),
                vec4f(1.0, 1.0, -2.0, 0.0),
                vec4f(1.0, 1.0, -2.0, -1.0),
            ),
            vec4f(1.0, 1.0, -2.0, -1.0),
        );
    return vec4f(quadratic.t, quadratic.distance, cubic.t, cubic.distance);
}

@expects(vec4<bool>(true))
fn test_closest_point_scale_vec4f() -> vec4<bool> {
    // Reference: the two-minima quadratic and the three-minima cubic above, scaled by
    // 2^-50 and 2^50. Unscaled products of these would leave the range of `f32`.
    let tiny = 8.881784197001252e-16;
    let huge = 1125899906842624.0;
    let small_curve = QuadraticBezier_vec4f(
            vec4f(1.0, 1.0, -2.0, 4.0) * tiny,
            vec4f(1.0, 1.0, 0.0, -4.0) * tiny,
            vec4f(1.0, 1.0, 2.0, 4.0) * tiny,
        );
    let large_curve = CubicBezier_vec4f(
            vec4f(1.0, 1.0, 0.0, 0.0) * huge,
            vec4f(1.0, 1.0, 4.0, 3.0) * huge,
            vec4f(1.0, 1.0, -3.0, 3.0) * huge,
            vec4f(1.0, 1.0, 1.0, 0.0) * huge,
        );
    let small = quadratic_bezier_closest_point_vec4f(
            small_curve,
            vec4f(1.0, 1.0, 0.0625, 3.0) * tiny,
        );
    let large = cubic_bezier_closest_point_vec4f(large_curve, vec4f(1.0, 1.0, 0.4375, 1.5) * huge);
    return vec4(
            approx_eq_abs_f32(small.t, 0.896838039443, t_tol),
            approx_eq_rel_f32(small.distance, 1.59871035627 * tiny, 0.000002),
            approx_eq_abs_f32(large.t, 0.844076359948, t_tol),
            approx_eq_rel_f32(large.distance, 0.668775806886 * huge, 0.000003),
        );
}

@expects(vec4<bool>(true))
fn test_closest_point_coincident_control_points_vec4f() -> vec4<bool> {
    // A single point, then curves that trace the straight segment from the origin
    // to (4, 0) with control points that coincide with its ends. With the first
    // two points at the start and the rest at the end, x is 4 t² for the quadratic and
    // 4 (3 t² - 2 t³) for the cubic.
    let p = vec4f(1.0, 1.0, 2.0, 3.0);
    let q = vec4f(1.0, 1.0, -1.0, -1.0);
    let start = vec4f(1.0, 1.0, 0.0, 0.0);
    let end = vec4f(1.0, 1.0, 4.0, 0.0);
    let single_quadratic = quadratic_bezier_closest_point_vec4f(QuadraticBezier_vec4f(q, q, q), p);
    let single_cubic = cubic_bezier_closest_point_vec4f(CubicBezier_vec4f(q, q, q, q), p);
    let quadratic = quadratic_bezier_closest_point_vec4f(
            QuadraticBezier_vec4f(start, start, end),
            p,
        );
    let cubic = cubic_bezier_closest_point_vec4f(CubicBezier_vec4f(start, start, end, end), p);
    return vec4(
            single_quadratic.t == 0.0 && all(single_quadratic.point == q)
            && approx_eq_abs_f32(single_quadratic.distance, 5.0, tol),
            single_cubic.t == 0.0 && all(single_cubic.point == q)
            && approx_eq_abs_f32(single_cubic.distance, 5.0, tol),
            approx_eq_abs_f32(quadratic.t, 0.7071067811865476, t_tol)
            && approx_eq_abs_f32(quadratic.distance, 3.0, tol),
            approx_eq_abs_f32(cubic.t, 0.5, t_tol) && approx_eq_abs_f32(cubic.distance, 3.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_closest_point_collinear_overshoot() -> vec4<bool> {
    // Straight curves that pass their end and turn back. The quadratic
    // 4 t - 3 t² reaches 4/3 at t = 2/3. The cubic 0, 3, -2, 1 reaches 1 at t = 1/4, back
    // to 0 at t = 3/4, and 1 again at t = 1. `p` is level with the turning point
    // for the quadratic. For the cubic it is level with x = 1/2, which the curve
    // passes three times.
    let quadratic = quadratic_bezier_closest_point_vec2f(
            QuadraticBezier_vec2f(vec2f(0.0, 0.0), vec2f(2.0, 0.0), vec2f(1.0, 0.0)),
            vec2f(5.0, 0.0),
        );
    let cubic = cubic_bezier_closest_point_vec2f(
            CubicBezier_vec2f(vec2f(0.0, 0.0), vec2f(3.0, 0.0), vec2f(-2.0, 0.0), vec2f(1.0, 0.0)),
            vec2f(0.5, 2.0),
        );
    return vec4(
            approx_eq_abs_f32(quadratic.t, 0.6666666666666666, t_tol),
            approx_eq_abs_f32(quadratic.distance, 3.6666666666666665, tol),
            approx_eq_abs_vec2f(cubic.point, vec2f(0.5, 0.0), 8.0 * tol),
            approx_eq_abs_f32(cubic.distance, 2.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_closest_point_distance_far_from_origin() -> vec4<bool> {
    // The straight lines t (6, 8) h and t (9, 12) h from (1024, 1024), with `p`
    // h to the right of their start. The distance is 4/5 h. The nearest point is
    // h (0.36, 0.48) from the start, but `f32` can only hold multiples of h here, so
    // its distance from `p` is wrong by at least h/5.
    let h = 0.0001220703125;
    let start = vec2f(1024.0);
    let step = vec2f(3.0, 4.0) * h;
    let p = start + vec2f(h, 0.0);
    let quadratic = quadratic_bezier_closest_point_vec2f(
            QuadraticBezier_vec2f(start, start + step, start + 2.0 * step),
            p,
        );
    let cubic = cubic_bezier_closest_point_vec2f(
            CubicBezier_vec2f(start, start + step, start + 2.0 * step, start + 3.0 * step),
            p,
        );
    return vec4(
            approx_eq_abs_f32(quadratic.t, 0.06, t_tol),
            approx_eq_rel_f32(quadratic.distance, 0.00009765625, 0.00001),
            approx_eq_abs_f32(cubic.t, 0.04, t_tol),
            approx_eq_rel_f32(cubic.distance, 0.00009765625, 0.00001),
        );
}

@expects(vec2<bool>(true))
fn test_closest_point_far_from_small_curve() -> vec2<bool> {
    // The curve (1024, 0) + 2^-10 (4 t (1 - t), 2 t - 1), a small arc bulging away
    // from the origin. The nearest points are its two ends, almost exactly
    // 1024 away, while its middle is 2^-10 further. Then a point on the other
    // side, from which the middle is nearest.
    let h = 0.0009765625;
    let curve = QuadraticBezier_vec2f(
            vec2f(1024.0, -h),
            vec2f(1024.0 + 2.0 * h, 0.0),
            vec2f(1024.0, h),
        );
    let near = quadratic_bezier_closest_point_vec2f(curve, vec2f(0.0));
    let beyond = quadratic_bezier_closest_point_vec2f(curve, vec2f(2048.0, 0.0));
    return vec2(near.t == 0.0 || near.t == 1.0, approx_eq_abs_f32(beyond.t, 0.5, 0.001));
}

@expects(vec4<bool>(true))
fn test_closest_point_at_hairpin() -> vec4<bool> {
    // Reference: these curves double back almost exactly at `p`, and pass within
    // 1e-7 of it. The tolerance is the documented bound: 2^-18 of the size for the
    // quadratic, 0.587, and 2^-16 for the cubics, 0.796, 5.289 and 0.500. The loop
    // matters, because a compiler can round differently inside one.
    let quadratic = QuadraticBezier_vec2f(
            vec2f(0.103620529, 0.876929283),
            vec2f(0.757304072, 0.329093575),
            vec2f(0.0456866398, 0.91844672),
        );
    let cubics = array(
            CubicBezier_vec2f(
                vec2f(0.961334825, 0.742880702),
                vec2f(1.61873841, 0.0164834261),
                vec2f(0.901204765, 0.588612795),
                vec2f(1.62723398, 0.143199325),
            ),
            CubicBezier_vec2f(
                vec2f(1.25, -1.0),
                vec2f(6.3269134, -6.0769134),
                vec2f(0.39213657, -0.14213657),
                vec2f(7.3297334, -7.0797334),
            ),
            CubicBezier_vec2f(vec2f(1.5, -0.5), vec2f(1.5, 0.5), vec2f(1.5, -0.5), vec2f(1.5, 0.5)),
        );
    let points = array(
            vec2f(1.26720715, 0.337450087),
            vec2f(3.5907056, -3.3407056),
            vec2f(1.5, 0.00000062343071),
        );
    let bounds = array(0.0000121, 0.0000807, 0.00000762);
    var within = vec4<bool>(
            quadratic_bezier_closest_point_vec2f(quadratic, vec2f(0.416579872, 0.613011897))
                .distance < 0.00000223,
        );
    for(var i = 0u; i < 3u; i++) {
        within[i + 1u] = cubic_bezier_closest_point_vec2f(cubics[i], points[i]).distance
            < bounds[i];
    }
    return within;
}

// Pseudorandom vector `i` of case `n`, with components in [-1, 1], or for a quarter
// of the cases on a grid of the values -1.5, -0.5, 0.5 and 1.5.
fn random_vector(n: u32, i: u32) -> vec2f {
    let bits = pcg3d(vec3u(n, i, 7u)).xy;
    let smooth_vector = vec2f(bits >> vec2u(8u)) / 8388608.0 - 1.0;
    let grid_vector = vec2f((bits >> vec2u(16u)) & vec2u(3u)) - 1.5;
    return select(smooth_vector, grid_vector, n % 4u == 0u);
}

@expects(vec2<bool>(true))
fn test_quadratic_closest_point_beats_every_sample(lane: u32) -> vec2<bool> {
    // Ordinary curves, curves with coincident and collinear control points, and
    // points on the curve itself.
    var curve = QuadraticBezier_vec2f(
            random_vector(lane, 0u),
            random_vector(lane, 1u),
            random_vector(lane, 2u),
        );
    if lane % 7u == 3u {
        curve.p1 = curve.p0;
    }
    if lane % 7u == 5u {
        curve.p1 = mix(curve.p0, curve.p2, 2.0);
    }
    var p = 1.5 * random_vector(lane, 9u);
    if lane % 5u == 2u {
        p = quadratic_bezier_point_vec2f(curve, 0.5 + 0.5 * p.x / 2.25);
    }

    let found = quadratic_bezier_closest_point_vec2f(curve, p);
    var nearest = distance(curve.p0, p);
    for(var i = 1u; i <= 256u; i++) {
        nearest = min(nearest, distance(quadratic_bezier_point_vec2f(curve, f32(i) / 256.0), p));
    }

    // No sample is nearer, beyond rounding for sizes up to 5.4. The distance
    // belongs to the returned point.
    return vec2(
            found.distance <= nearest + 0.000003,
            approx_eq_abs_f32(distance(found.point, p), found.distance, 0.000003),
        );
}

@expects(vec2f(0.0))
fn test_quadratic_closest_point_is_exact_at_both_ends(lane: u32) -> vec2f {
    // The largest distances found for 64 curves, with `p` at each end. In a third of
    // them, the ends are about 2^-21 apart.
    var largest = vec2f(0.0);
    for(var i = 0u; i < 64u; i++) {
        let n = 64u * lane + i;
        var curve = QuadraticBezier_vec2f(
                random_vector(n, 0u),
                random_vector(n, 1u),
                random_vector(n, 2u),
            );
        if n % 3u == 1u {
            curve.p2 = curve.p0 + 0.0000005 * random_vector(n, 8u);
        }
        let first = quadratic_bezier_closest_point_vec2f(curve, curve.p0);
        let last = quadratic_bezier_closest_point_vec2f(curve, curve.p2);
        largest = max(largest, vec2f(first.distance, last.distance));
    }
    return largest;
}

@expects(vec2<bool>(true))
fn test_cubic_closest_point_beats_every_sample(lane: u32) -> vec2<bool> {
    // Ordinary curves, curves with coincident and collinear control points, and
    // points on the curve itself.
    var curve = CubicBezier_vec2f(
            random_vector(lane, 0u),
            random_vector(lane, 1u),
            random_vector(lane, 2u),
            random_vector(lane, 3u),
        );
    if lane % 7u == 3u {
        curve.p1 = curve.p0;
    }
    if lane % 7u == 5u {
        curve.p1 = mix(curve.p0, curve.p2, 2.0);
    }
    var p = 1.5 * random_vector(lane, 9u);
    if lane % 5u == 2u {
        p = cubic_bezier_point_vec2f(curve, 0.5 + 0.5 * p.x / 2.25);
    }

    let found = cubic_bezier_closest_point_vec2f(curve, p);
    var nearest = distance(curve.p0, p);
    for(var i = 1u; i <= 256u; i++) {
        nearest = min(nearest, distance(cubic_bezier_point_vec2f(curve, f32(i) / 256.0), p));
    }

    // No sample is nearer, beyond rounding for sizes up to 5.4. The distance
    // belongs to the returned point.
    return vec2(
            found.distance <= nearest + 0.000003,
            approx_eq_abs_f32(distance(found.point, p), found.distance, 0.000003),
        );
}

@expects(vec2f(0.0))
fn test_cubic_closest_point_is_exact_at_both_ends(lane: u32) -> vec2f {
    // The largest distances found for 64 curves, with `p` at each end. In a third of
    // them, the ends are about 2^-21 apart.
    var largest = vec2f(0.0);
    for(var i = 0u; i < 64u; i++) {
        let n = 64u * lane + i;
        var curve = CubicBezier_vec2f(
                random_vector(n, 0u),
                random_vector(n, 1u),
                random_vector(n, 2u),
                random_vector(n, 3u),
            );
        if n % 3u == 1u {
            curve.p3 = curve.p0 + 0.0000005 * random_vector(n, 8u);
        }
        let first = cubic_bezier_closest_point_vec2f(curve, curve.p0);
        let last = cubic_bezier_closest_point_vec2f(curve, curve.p3);
        largest = max(largest, vec2f(first.distance, last.distance));
    }
    return largest;
}
