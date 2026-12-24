// Generated from src/shaders/curve/bspline.wesl.j2. Do not edit.
//! Uniform cubic [B-spline](https://en.wikipedia.org/wiki/B-spline) curve segments: points, derivatives, and their
//! conversion to cubic Bézier curves.
//!
//! A segment is shaped by four consecutive control points `p0` to `p3` of a
//! sequence, and `t` runs from 0 to 1 along it. The next segment uses the control
//! points one place further on. Derivatives are with respect to `t`.
//!
//! Segments join with matching position, velocity and acceleration, so a B-spline
//! is smoother than a Catmull–Rom spline (see `nibe_gpu::curve::hermite`). In
//! return, it only passes near its control points, staying within their
//! [convex hull](https://en.wikipedia.org/wiki/Convex_hull).
//!
//! To make a curve start at the first control point `a` of a sequence, with `b`
//! next, add one more point before it. The added point is `2 * a - b`, the mirror
//! image of `b`. The curve then leaves `a` with velocity `b - a`. Extend the end in
//! the same way. Repeating `a` three times also starts the curve there, but at
//! rest, so the derivatives at that point give no tangent or curvature.
//!
//! ```wesl
//! import nibe_gpu::curve::bspline::cubic_bspline_point_vec3f;
//!
//! // The position at `s` along a path of four segments through seven control
//! // points, for `s` from 0 to 4.
//! fn path_point(path: array<vec3f, 7>, s: f32) -> vec3f {
//!     let i = min(u32(s), 3u);
//!     return cubic_bspline_point_vec3f(path[i], path[i + 1u], path[i + 2u], path[i + 3u], s - f32(i));
//! }
//! ```
//!
//! To filter a texture or grid with the same curve, use
//! `nibe_gpu::sampling::filter_weights`.

import nibe_gpu::curve::bezier::{
    CubicBezier_f32,
    CubicBezier_vec2f,
    CubicBezier_vec3f,
    CubicBezier_vec4f
};
import nibe_gpu::sampling::filter_weights::cubic_bspline_weights;

/// Returns the point at `t` of the uniform cubic B-spline segment with control
/// points `p0` to `p3`.
///
/// It is `(p0 + 4 * p1 + p2) / 6` at `t` = 0 and `(p1 + 4 * p2 + p3) / 6` at
/// `t` = 1. Consecutive segments meet to within rounding: each component's
/// error is at most a few ULP of the largest matching control-point component.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_point
/// @variant type=f32
@must_use public fn cubic_bspline_point_f32(p0: f32, p1: f32, p2: f32, p3: f32, t: f32) -> f32 {
    let weights = cubic_bspline_weights(t);
    return p0 * weights.x + p1 * weights.y + p2 * weights.z + p3 * weights.w;
}

/// Returns the derivative with respect to `t`, the velocity, at `t` of the
/// uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It is `(p2 - p0) / 2` at `t` = 0 and `(p3 - p1) / 2` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_derivative
/// @variant type=f32
@must_use
public fn cubic_bspline_derivative_f32(p0: f32, p1: f32, p2: f32, p3: f32, t: f32) -> f32 {
    // Weigh the legs of the control polygon by the quadratic B-spline weights.
    // Differences keep the result accurate far from the origin.
    let u = 1.0 - t;
    let outer = (p1 - p0) * (u * u) + (p3 - p2) * (t * t);
    return 0.5 * outer + (p2 - p1) * (0.5 + t * u);
}

/// Returns the second derivative with respect to `t`, the acceleration, at `t`
/// of the uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It changes linearly from `p0 - 2 * p1 + p2` at `t` = 0 to
/// `p1 - 2 * p2 + p3` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_second_derivative
/// @variant type=f32
@must_use
public fn cubic_bspline_second_derivative_f32(p0: f32, p1: f32, p2: f32, p3: f32, t: f32) -> f32 {
    let a = (p2 - p1) - (p1 - p0);
    let b = (p3 - p2) - (p2 - p1);
    return a * (1.0 - t) + b * t;
}

/// Returns the cubic Bézier curve that traces the same segment as the uniform
/// cubic B-spline segment with control points `p0` to `p3`. Its control points
/// are `(p0 + 4 * p1 + p2) / 6`, `(2 * p1 + p2) / 3`, `(p1 + 2 * p2) / 3`, and
/// `(p1 + 4 * p2 + p3) / 6`.
///
/// Use it to apply the Bézier functions, such as arc length, bounds or closest
/// point, to a B-spline segment.
///
/// @family cubic_bspline_to_bezier
/// @variant type=f32
@must_use
public fn cubic_bspline_to_bezier_f32(p0: f32, p1: f32, p2: f32, p3: f32) -> CubicBezier_f32 {
    return CubicBezier_f32(
            (p0 + 4.0 * p1 + p2) / 6.0,
            (2.0 * p1 + p2) / 3.0,
            (p1 + 2.0 * p2) / 3.0,
            (p1 + 4.0 * p2 + p3) / 6.0,
        );
}

/// Returns the point at `t` of the uniform cubic B-spline segment with control
/// points `p0` to `p3`.
///
/// It is `(p0 + 4 * p1 + p2) / 6` at `t` = 0 and `(p1 + 4 * p2 + p3) / 6` at
/// `t` = 1. Consecutive segments meet to within rounding: each component's
/// error is at most a few ULP of the largest matching control-point component.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_point
/// @variant type=vec2f
@must_use
public fn cubic_bspline_point_vec2f(p0: vec2f, p1: vec2f, p2: vec2f, p3: vec2f, t: f32) -> vec2f {
    let weights = cubic_bspline_weights(t);
    return p0 * weights.x + p1 * weights.y + p2 * weights.z + p3 * weights.w;
}

/// Returns the derivative with respect to `t`, the velocity, at `t` of the
/// uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It is `(p2 - p0) / 2` at `t` = 0 and `(p3 - p1) / 2` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_derivative
/// @variant type=vec2f
@must_use
public fn cubic_bspline_derivative_vec2f(
    p0: vec2f,
    p1: vec2f,
    p2: vec2f,
    p3: vec2f,
    t: f32,
) -> vec2f {
    // Weigh the legs of the control polygon by the quadratic B-spline weights.
    // Differences keep the result accurate far from the origin.
    let u = 1.0 - t;
    let outer = (p1 - p0) * (u * u) + (p3 - p2) * (t * t);
    return 0.5 * outer + (p2 - p1) * (0.5 + t * u);
}

/// Returns the second derivative with respect to `t`, the acceleration, at `t`
/// of the uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It changes linearly from `p0 - 2 * p1 + p2` at `t` = 0 to
/// `p1 - 2 * p2 + p3` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_second_derivative
/// @variant type=vec2f
@must_use
public fn cubic_bspline_second_derivative_vec2f(
    p0: vec2f,
    p1: vec2f,
    p2: vec2f,
    p3: vec2f,
    t: f32,
) -> vec2f {
    let a = (p2 - p1) - (p1 - p0);
    let b = (p3 - p2) - (p2 - p1);
    return a * (1.0 - t) + b * t;
}

/// Returns the cubic Bézier curve that traces the same segment as the uniform
/// cubic B-spline segment with control points `p0` to `p3`. Its control points
/// are `(p0 + 4 * p1 + p2) / 6`, `(2 * p1 + p2) / 3`, `(p1 + 2 * p2) / 3`, and
/// `(p1 + 4 * p2 + p3) / 6`.
///
/// Use it to apply the Bézier functions, such as arc length, bounds or closest
/// point, to a B-spline segment.
///
/// @family cubic_bspline_to_bezier
/// @variant type=vec2f
@must_use
public fn cubic_bspline_to_bezier_vec2f(
    p0: vec2f,
    p1: vec2f,
    p2: vec2f,
    p3: vec2f,
) -> CubicBezier_vec2f {
    return CubicBezier_vec2f(
            (p0 + 4.0 * p1 + p2) / 6.0,
            (2.0 * p1 + p2) / 3.0,
            (p1 + 2.0 * p2) / 3.0,
            (p1 + 4.0 * p2 + p3) / 6.0,
        );
}

/// Returns the point at `t` of the uniform cubic B-spline segment with control
/// points `p0` to `p3`.
///
/// It is `(p0 + 4 * p1 + p2) / 6` at `t` = 0 and `(p1 + 4 * p2 + p3) / 6` at
/// `t` = 1. Consecutive segments meet to within rounding: each component's
/// error is at most a few ULP of the largest matching control-point component.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_point
/// @variant type=vec3f
@must_use
public fn cubic_bspline_point_vec3f(p0: vec3f, p1: vec3f, p2: vec3f, p3: vec3f, t: f32) -> vec3f {
    let weights = cubic_bspline_weights(t);
    return p0 * weights.x + p1 * weights.y + p2 * weights.z + p3 * weights.w;
}

/// Returns the derivative with respect to `t`, the velocity, at `t` of the
/// uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It is `(p2 - p0) / 2` at `t` = 0 and `(p3 - p1) / 2` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_derivative
/// @variant type=vec3f
@must_use
public fn cubic_bspline_derivative_vec3f(
    p0: vec3f,
    p1: vec3f,
    p2: vec3f,
    p3: vec3f,
    t: f32,
) -> vec3f {
    // Weigh the legs of the control polygon by the quadratic B-spline weights.
    // Differences keep the result accurate far from the origin.
    let u = 1.0 - t;
    let outer = (p1 - p0) * (u * u) + (p3 - p2) * (t * t);
    return 0.5 * outer + (p2 - p1) * (0.5 + t * u);
}

/// Returns the second derivative with respect to `t`, the acceleration, at `t`
/// of the uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It changes linearly from `p0 - 2 * p1 + p2` at `t` = 0 to
/// `p1 - 2 * p2 + p3` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_second_derivative
/// @variant type=vec3f
@must_use
public fn cubic_bspline_second_derivative_vec3f(
    p0: vec3f,
    p1: vec3f,
    p2: vec3f,
    p3: vec3f,
    t: f32,
) -> vec3f {
    let a = (p2 - p1) - (p1 - p0);
    let b = (p3 - p2) - (p2 - p1);
    return a * (1.0 - t) + b * t;
}

/// Returns the cubic Bézier curve that traces the same segment as the uniform
/// cubic B-spline segment with control points `p0` to `p3`. Its control points
/// are `(p0 + 4 * p1 + p2) / 6`, `(2 * p1 + p2) / 3`, `(p1 + 2 * p2) / 3`, and
/// `(p1 + 4 * p2 + p3) / 6`.
///
/// Use it to apply the Bézier functions, such as arc length, bounds or closest
/// point, to a B-spline segment.
///
/// @family cubic_bspline_to_bezier
/// @variant type=vec3f
@must_use
public fn cubic_bspline_to_bezier_vec3f(
    p0: vec3f,
    p1: vec3f,
    p2: vec3f,
    p3: vec3f,
) -> CubicBezier_vec3f {
    return CubicBezier_vec3f(
            (p0 + 4.0 * p1 + p2) / 6.0,
            (2.0 * p1 + p2) / 3.0,
            (p1 + 2.0 * p2) / 3.0,
            (p1 + 4.0 * p2 + p3) / 6.0,
        );
}

/// Returns the point at `t` of the uniform cubic B-spline segment with control
/// points `p0` to `p3`.
///
/// It is `(p0 + 4 * p1 + p2) / 6` at `t` = 0 and `(p1 + 4 * p2 + p3) / 6` at
/// `t` = 1. Consecutive segments meet to within rounding: each component's
/// error is at most a few ULP of the largest matching control-point component.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_point
/// @variant type=vec4f
@must_use
public fn cubic_bspline_point_vec4f(p0: vec4f, p1: vec4f, p2: vec4f, p3: vec4f, t: f32) -> vec4f {
    let weights = cubic_bspline_weights(t);
    return p0 * weights.x + p1 * weights.y + p2 * weights.z + p3 * weights.w;
}

/// Returns the derivative with respect to `t`, the velocity, at `t` of the
/// uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It is `(p2 - p0) / 2` at `t` = 0 and `(p3 - p1) / 2` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_derivative
/// @variant type=vec4f
@must_use
public fn cubic_bspline_derivative_vec4f(
    p0: vec4f,
    p1: vec4f,
    p2: vec4f,
    p3: vec4f,
    t: f32,
) -> vec4f {
    // Weigh the legs of the control polygon by the quadratic B-spline weights.
    // Differences keep the result accurate far from the origin.
    let u = 1.0 - t;
    let outer = (p1 - p0) * (u * u) + (p3 - p2) * (t * t);
    return 0.5 * outer + (p2 - p1) * (0.5 + t * u);
}

/// Returns the second derivative with respect to `t`, the acceleration, at `t`
/// of the uniform cubic B-spline segment with control points `p0` to `p3`.
///
/// It changes linearly from `p0 - 2 * p1 + p2` at `t` = 0 to
/// `p1 - 2 * p2 + p3` at `t` = 1.
///
/// Requires `t` from 0 to 1.
///
/// @family cubic_bspline_second_derivative
/// @variant type=vec4f
@must_use
public fn cubic_bspline_second_derivative_vec4f(
    p0: vec4f,
    p1: vec4f,
    p2: vec4f,
    p3: vec4f,
    t: f32,
) -> vec4f {
    let a = (p2 - p1) - (p1 - p0);
    let b = (p3 - p2) - (p2 - p1);
    return a * (1.0 - t) + b * t;
}

/// Returns the cubic Bézier curve that traces the same segment as the uniform
/// cubic B-spline segment with control points `p0` to `p3`. Its control points
/// are `(p0 + 4 * p1 + p2) / 6`, `(2 * p1 + p2) / 3`, `(p1 + 2 * p2) / 3`, and
/// `(p1 + 4 * p2 + p3) / 6`.
///
/// Use it to apply the Bézier functions, such as arc length, bounds or closest
/// point, to a B-spline segment.
///
/// @family cubic_bspline_to_bezier
/// @variant type=vec4f
@must_use
public fn cubic_bspline_to_bezier_vec4f(
    p0: vec4f,
    p1: vec4f,
    p2: vec4f,
    p3: vec4f,
) -> CubicBezier_vec4f {
    return CubicBezier_vec4f(
            (p0 + 4.0 * p1 + p2) / 6.0,
            (2.0 * p1 + p2) / 3.0,
            (p1 + 2.0 * p2) / 3.0,
            (p1 + 4.0 * p2 + p3) / 6.0,
        );
}
