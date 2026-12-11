// Generated from src/shaders/geom/line.wesl.j2. Do not edit.
//! Infinite lines through two points: where two 2D lines cross, and how far a
//! point is from a line.
//!
//! The line through `a` and `b` is the set of points `a + t * (b - a)` for
//! every real `t`; `t` is the point's parameter. For segments,
//! which stop at their endpoints, see `nibe_gpu::geom::segment`.
//!
//! Two points whose difference has a computed squared length below 2^-126, the
//! smallest normal `f32`, define no line: roughly, points closer than
//! 2^-63. Every function applies this rule before anything else.

import nibe_gpu::math::vector::cross_2d;

// The smallest normal `f32`, 2^-126. Squared lengths and cross products below
// it count as zero.
const min_normal = 1.1754943508222875e-38;

/// Intersection flags and line parameters returned by
/// [`line_intersection`].
///
/// When `crosses` is true, reconstruct the intersection as
/// `p0 + t * (p1 - p0)` or `q0 + u * (q1 - q0)`. These parameters can lie
/// outside `[0, 1]` because the lines extend beyond their defining points.
/// When `coincident` is true, the lines overlap everywhere and there is no
/// unique intersection point.
public struct LineIntersection {
    /// Whether the lines cross at exactly one point.
    crosses: bool,

    /// Whether the lines are the same line, so every point of one lies on the
    /// other.
    coincident: bool,

    /// Parameter of the crossing point along the first line, through `p0` and
    /// `p1`. Zero when `crosses` is `false`.
    t: f32,

    /// Parameter of the crossing point along the second line, through `q0` and
    /// `q1`. Zero when `crosses` is `false`.
    u: f32,
}

/// Returns where the 2D line through `p0` and `p1` meets the line through `q0`
/// and `q1`.
///
/// - **Crossing**: `crosses` is `true`, and the crossing point is
///   `p0 + t * (p1 - p0)` and `q0 + u * (q1 - q0)`. The parameters can have any
///   value.
/// - **Parallel**: `crosses` and `coincident` are `false`, and `t` and `u` are 0.
/// - **Coincident**: `coincident` is `true`, `crosses` is `false`, and `t` and
///   `u` are 0.
/// - **No line**: when `p0` and `p1`, or `q0` and `q1`, define no line as the
///   module defines it, every field is `false` or 0.
///
/// The lines count as parallel when the computed cross product of their
/// directions is below 2^-126 in magnitude: when the product of the two point
/// spacings and the sine of the angle between the lines is that small. Near
/// that bound, rounding decides. Parallel lines count as coincident only when
/// the computed cross product of `q0 - p0` with the first direction is exactly
/// zero. Use
/// [`orient2d_grid`](nibe_gpu::geom::predicates::orient2d_grid) from
/// `nibe_gpu::geom::predicates` for exact decisions on grid coordinates.
///
/// Requires parameters within the finite `f32` range, which nearly parallel
/// lines can exceed.
@must_use
public fn line_intersection(p0: vec2f, p1: vec2f, q0: vec2f, q1: vec2f) -> LineIntersection {
    let none = LineIntersection(false, false, 0.0, 0.0);
    let r = p1 - p0;
    let s = q1 - q0;
    let w = q0 - p0;

    // Pairs of points that define no line first.
    if dot(r, r) < min_normal || dot(s, s) < min_normal {
        return none;
    }

    // Lines that cross: solve `p0 + t * r = q0 + u * s`.
    let denominator = cross_2d(r, s);
    if abs(denominator) >= min_normal {
        return LineIntersection(
                true,
                false,
                cross_2d(w, s) / denominator,
                cross_2d(w, r) / denominator,
            );
    }

    // Parallel lines are the same line when `q0` lies on the first.
    return LineIntersection(false, cross_2d(w, r) == 0.0, 0.0, 0.0);
}

/// Returns the signed distance from `p` to the 2D line through `a` and `b`:
/// positive when `p` lies to the left, looking from `a` toward `b`, negative to
/// the right, and zero on the line.
///
/// When `a` and `b` define no line, as the module defines it, returns the
/// distance from `p` to `a`, which is never negative.
///
/// For points very close to the line, rounding can give the wrong sign; use
/// [`orient2d_grid`](nibe_gpu::geom::predicates::orient2d_grid) from
/// `nibe_gpu::geom::predicates` when the side must be exact.
@must_use public fn line_signed_distance(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let ab = b - a;
    let ap = p - a;

    // Two points that define no line first: the distance to `a`.
    let length_squared = dot(ab, ab);
    if length_squared < min_normal {
        return length(ap);
    }
    return cross_2d(ab, ap) / sqrt(length_squared);
}

/// Returns the distance from `p` to the line through `a` and `b`, which is
/// never negative.
///
/// When `a` and `b` define no line, as the module defines it, returns the
/// distance from `p` to `a`.
///
/// When every component of the offset from the line to `p` is below 2^-63 in
/// magnitude, the squares of those components may flush to zero, and so may the
/// result. This covers some distances up to about 1.4 × 2^-63, sqrt(2) times that bound.
///
/// @family line_distance
/// @variant dim=2d
@must_use public fn line_distance_2d(p: vec2f, a: vec2f, b: vec2f) -> f32 {
    let ab = b - a;
    let ap = p - a;

    // Two points that define no line first: the distance to `a`.
    let length_squared = dot(ab, ab);
    if length_squared < min_normal {
        return length(ap);
    }

    // The part of `p - a` perpendicular to the line, measured from `a` so it
    // keeps its bits far from the origin.
    let offset = ap - ab * (dot(ap, ab) / length_squared);
    return length(offset);
}

/// Returns the distance from `p` to the line through `a` and `b`, which is
/// never negative.
///
/// When `a` and `b` define no line, as the module defines it, returns the
/// distance from `p` to `a`.
///
/// When every component of the offset from the line to `p` is below 2^-63 in
/// magnitude, the squares of those components may flush to zero, and so may the
/// result. This covers some distances up to about 1.7 × 2^-63, sqrt(3) times that bound.
///
/// @family line_distance
/// @variant dim=3d
@must_use public fn line_distance_3d(p: vec3f, a: vec3f, b: vec3f) -> f32 {
    let ab = b - a;
    let ap = p - a;

    // Two points that define no line first: the distance to `a`.
    let length_squared = dot(ab, ab);
    if length_squared < min_normal {
        return length(ap);
    }

    // The part of `p - a` perpendicular to the line, measured from `a` so it
    // keeps its bits far from the origin.
    let offset = ap - ab * (dot(ap, ab) / length_squared);
    return length(offset);
}
