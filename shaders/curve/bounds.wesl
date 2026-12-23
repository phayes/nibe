// Generated from src/shaders/curve/bounds.wesl.j2. Do not edit.
//! Tight axis-aligned bounding boxes of Bézier curves.
//!
//! The box around a curve's control points always contains the curve but can be
//! much larger. These functions find where the curve turns back along each axis
//! and return the box that just fits it, as a `Box` from `nibe_gpu::geom::box`.
//!
//! To bound Hermite, Catmull–Rom and B-spline segments, first convert them to
//! cubic Bézier curves with the functions in `nibe_gpu::curve::hermite` and
//! `nibe_gpu::curve::bspline`.
//!
//! Rounding can leave points of the curve slightly outside the box. When every
//! point must be inside, as for culling, pad it:
//!
//! ```wesl
//! import nibe_gpu::curve::bezier::CubicBezier_vec2f;
//! import nibe_gpu::curve::bounds::cubic_bezier_bounds_2d;
//! import nibe_gpu::geom::box::{Box_2d_f32, box_pad_2d};
//!
//! // A box containing every point that `cubic_bezier_point_vec2f` returns.
//! fn safe_bounds(curve: CubicBezier_vec2f) -> Box_2d_f32 {
//!     let largest = max(max(abs(curve.p0), abs(curve.p1)), max(abs(curve.p2), abs(curve.p3)));
//!     return box_pad_2d(cubic_bezier_bounds_2d(curve), largest * 0.0000019073486328125); // 2^-19
//! }
//! ```

import nibe_gpu::curve::bezier::{CubicBezier_vec2f, QuadraticBezier_vec2f};
import nibe_gpu::geom::box::Box_2d_f32;

import nibe_gpu::curve::bezier::{CubicBezier_vec3f, QuadraticBezier_vec3f};
import nibe_gpu::geom::box::Box_3d_f32;

// Returns `n / (n + d)` clamped to [0, 1], for each component. When `n` and `d`
// have the same sign, the sum cannot cancel. Otherwise the quotient lies outside
// [0, 1], below it when `n` is smaller than `d` in magnitude and above it when
// larger. Returns 0 when both are zero.
fn unit_ratio_vec2f(n: vec2f, d: vec2f) -> vec2f {
    let size_n = abs(n);
    let sum = size_n + abs(d);
    let inside = size_n / select(sum, vec2f(1.0), sum == vec2f(0.0));
    let outside = select(vec2f(0.0), vec2f(1.0), size_n > abs(d));
    let opposite = ((n < vec2f(0.0)) & (d > vec2f(0.0))) | ((n > vec2f(0.0)) & (d < vec2f(0.0)));
    return select(inside, outside, opposite);
}

// Returns the two roots of `c0 (1-t)² + 2 c1 t (1-t) + c2 t²`, for each
// component, each clamped to [0, 1], in no particular order.
//
// Without real roots, both results are a parameter in [0, 1]. As the roots meet
// and vanish, it tends to the double root, where the quadratic is closest to zero.
fn unit_quadratic_roots_vec2f(c0: vec2f, c1: vec2f, c2: vec2f) -> array<vec2f, 2> {
    // Solve for `t / (1 - t)`, whose two values are `q / c2` and `c0 / q`. The
    // sign of the square root is chosen so that `q` does not cancel.
    let root = sqrt(max(c1 * c1 - c0 * c2, vec2f(0.0)));
    let q = -(c1 + select(root, -root, c1 < vec2f(0.0)));
    return array(unit_ratio_vec2f(q, c2), unit_ratio_vec2f(c0, q));
}

/// Returns the smallest box containing `curve`, up to rounding.
///
/// The box always contains `p0` and `p2` exactly. Elsewhere, rounding can
/// leave a point of the curve outside by a few ULP of the largest matching
/// control-point component. Padding each axis by 2^-19 times that component
/// covers this error and that of evaluating the point. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad), as the module introduction shows.
/// [`box_pad_ulp`](nibe_gpu::geom::box::box_pad_ulp) is not enough where a side
/// lies much closer to zero than the control points do.
///
/// @family quadratic_bezier_bounds
/// @variant dim=2d
@must_use public fn quadratic_bezier_bounds_2d(curve: QuadraticBezier_vec2f) -> Box_2d_f32 {
    // Each component turns back where its derivative is zero. A turn outside
    // [0, 1] is clamped to an end, which the box contains anyway.
    let t = unit_ratio_vec2f(curve.p1 - curve.p0, curve.p1 - curve.p2);
    let u = 1.0 - t;
    let turn = curve.p0 * (u * u) + curve.p1 * (2.0 * u * t) + curve.p2 * (t * t);

    let low = min(min(curve.p0, curve.p2), turn);
    let high = max(max(curve.p0, curve.p2), turn);
    return Box_2d_f32(low, high);
}

// Returns each component of `curve` at that component's own parameter in `t`.
fn cubic_components_vec2f(curve: CubicBezier_vec2f, t: vec2f) -> vec2f {
    let u = 1.0 - t;
    let uu = u * u;
    let tt = t * t;
    return curve.p0 * (uu * u) + curve.p1 * (3.0 * uu * t) + curve.p2 * (3.0 * u * tt)
        + curve.p3 * (tt * t);
}

/// Returns the smallest box containing `curve`, up to rounding.
///
/// The box always contains `p0` and `p3` exactly. Elsewhere, rounding can
/// leave a point of the curve outside by a few ULP of the largest matching
/// control-point component. Padding each axis by 2^-19 times that component
/// covers this error and that of evaluating the point. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad), as the module introduction shows.
/// [`box_pad_ulp`](nibe_gpu::geom::box::box_pad_ulp) is not enough where a side
/// lies much closer to zero than the control points do.
///
/// @family cubic_bezier_bounds
/// @variant dim=2d
@must_use public fn cubic_bezier_bounds_2d(curve: CubicBezier_vec2f) -> Box_2d_f32 {
    // Each component turns back at most twice, where its derivative is zero.
    // Any parameter in [0, 1] gives a point of the curve, so turns that don't
    // exist need no special case.
    let turns = unit_quadratic_roots_vec2f(
            curve.p1 - curve.p0,
            curve.p2 - curve.p1,
            curve.p3 - curve.p2,
        );
    let a = cubic_components_vec2f(curve, turns[0]);
    let b = cubic_components_vec2f(curve, turns[1]);

    let low = min(min(curve.p0, curve.p3), min(a, b));
    let high = max(max(curve.p0, curve.p3), max(a, b));
    return Box_2d_f32(low, high);
}

// Returns `n / (n + d)` clamped to [0, 1], for each component. When `n` and `d`
// have the same sign, the sum cannot cancel. Otherwise the quotient lies outside
// [0, 1], below it when `n` is smaller than `d` in magnitude and above it when
// larger. Returns 0 when both are zero.
fn unit_ratio_vec3f(n: vec3f, d: vec3f) -> vec3f {
    let size_n = abs(n);
    let sum = size_n + abs(d);
    let inside = size_n / select(sum, vec3f(1.0), sum == vec3f(0.0));
    let outside = select(vec3f(0.0), vec3f(1.0), size_n > abs(d));
    let opposite = ((n < vec3f(0.0)) & (d > vec3f(0.0))) | ((n > vec3f(0.0)) & (d < vec3f(0.0)));
    return select(inside, outside, opposite);
}

// Returns the two roots of `c0 (1-t)² + 2 c1 t (1-t) + c2 t²`, for each
// component, each clamped to [0, 1], in no particular order.
//
// Without real roots, both results are a parameter in [0, 1]. As the roots meet
// and vanish, it tends to the double root, where the quadratic is closest to zero.
fn unit_quadratic_roots_vec3f(c0: vec3f, c1: vec3f, c2: vec3f) -> array<vec3f, 2> {
    // Solve for `t / (1 - t)`, whose two values are `q / c2` and `c0 / q`. The
    // sign of the square root is chosen so that `q` does not cancel.
    let root = sqrt(max(c1 * c1 - c0 * c2, vec3f(0.0)));
    let q = -(c1 + select(root, -root, c1 < vec3f(0.0)));
    return array(unit_ratio_vec3f(q, c2), unit_ratio_vec3f(c0, q));
}

/// Returns the smallest box containing `curve`, up to rounding.
///
/// The box always contains `p0` and `p2` exactly. Elsewhere, rounding can
/// leave a point of the curve outside by a few ULP of the largest matching
/// control-point component. Padding each axis by 2^-19 times that component
/// covers this error and that of evaluating the point. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad), as the module introduction shows.
/// [`box_pad_ulp`](nibe_gpu::geom::box::box_pad_ulp) is not enough where a side
/// lies much closer to zero than the control points do.
///
/// @family quadratic_bezier_bounds
/// @variant dim=3d
@must_use public fn quadratic_bezier_bounds_3d(curve: QuadraticBezier_vec3f) -> Box_3d_f32 {
    // Each component turns back where its derivative is zero. A turn outside
    // [0, 1] is clamped to an end, which the box contains anyway.
    let t = unit_ratio_vec3f(curve.p1 - curve.p0, curve.p1 - curve.p2);
    let u = 1.0 - t;
    let turn = curve.p0 * (u * u) + curve.p1 * (2.0 * u * t) + curve.p2 * (t * t);

    let low = min(min(curve.p0, curve.p2), turn);
    let high = max(max(curve.p0, curve.p2), turn);
    return Box_3d_f32(low, high);
}

// Returns each component of `curve` at that component's own parameter in `t`.
fn cubic_components_vec3f(curve: CubicBezier_vec3f, t: vec3f) -> vec3f {
    let u = 1.0 - t;
    let uu = u * u;
    let tt = t * t;
    return curve.p0 * (uu * u) + curve.p1 * (3.0 * uu * t) + curve.p2 * (3.0 * u * tt)
        + curve.p3 * (tt * t);
}

/// Returns the smallest box containing `curve`, up to rounding.
///
/// The box always contains `p0` and `p3` exactly. Elsewhere, rounding can
/// leave a point of the curve outside by a few ULP of the largest matching
/// control-point component. Padding each axis by 2^-19 times that component
/// covers this error and that of evaluating the point. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad), as the module introduction shows.
/// [`box_pad_ulp`](nibe_gpu::geom::box::box_pad_ulp) is not enough where a side
/// lies much closer to zero than the control points do.
///
/// @family cubic_bezier_bounds
/// @variant dim=3d
@must_use public fn cubic_bezier_bounds_3d(curve: CubicBezier_vec3f) -> Box_3d_f32 {
    // Each component turns back at most twice, where its derivative is zero.
    // Any parameter in [0, 1] gives a point of the curve, so turns that don't
    // exist need no special case.
    let turns = unit_quadratic_roots_vec3f(
            curve.p1 - curve.p0,
            curve.p2 - curve.p1,
            curve.p3 - curve.p2,
        );
    let a = cubic_components_vec3f(curve, turns[0]);
    let b = cubic_components_vec3f(curve, turns[1]);

    let low = min(min(curve.p0, curve.p3), min(a, b));
    let high = max(max(curve.p0, curve.p3), max(a, b));
    return Box_3d_f32(low, high);
}
