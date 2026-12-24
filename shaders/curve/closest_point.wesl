// Generated from src/shaders/curve/closest_point.wesl.j2. Do not edit.
//! The point of a Bézier curve closest to a given point.
//!
//! A curve can bend toward a point in several places, so the distance to it can
//! have several local minima. These functions compare all of them, and both ends
//! of the curve, and return the nearest. Use them to snap to a path, find the
//! distance to a stroke, or project a point onto a curve.
//!
//! To use Hermite, Catmull–Rom and B-spline segments, first convert them to cubic
//! Bézier curves with the functions in `nibe_gpu::curve::hermite` and
//! `nibe_gpu::curve::bspline`. For straight lines, `nibe_gpu::geom::segment` is much
//! cheaper.
//!
//! ```wesl
//! import nibe_gpu::curve::bezier::CubicBezier_vec2f;
//! import nibe_gpu::curve::closest_point::cubic_bezier_closest_point_vec2f;
//!
//! // Whether `p` is on a stroke of the given width along `curve`.
//! fn on_stroke(curve: CubicBezier_vec2f, width: f32, p: vec2f) -> bool {
//!     return cubic_bezier_closest_point_vec2f(curve, p).distance <= 0.5 * width;
//! }
//! ```
//!
//! ### Cost
//!
//! On random curves, a call evaluates the curve about 15 times for a quadratic
//! and 21 times for a cubic, usually together with its velocity. A cubic also needs
//! about 25 evaluations of a polynomial in one variable. Sharp turns close to the
//! given point can take twice as many. The most any input can take is 58
//! evaluations of a quadratic curve, or 87 of a cubic curve and 128 of a
//! polynomial.
//!
//! When you search many curves for the nearest, first skip those that cannot
//! beat the best distance so far. A curve always lies inside the box around its
//! control points, so it is never nearer than that box.
//!
//! ### Accuracy
//!
//! The search has no starting guess or samples that could settle on the wrong
//! local minimum. Only rounding separates the result from the true closest point,
//! including for curves with coincident or collinear control points.
//!
//! Two errors matter: the error of the returned `distance`, and how much further
//! the curve is at the returned `t` than at its true closest point. Both scale
//! with the distance from the given point to the furthest control point:
//!
//! - On most curves, both stay below 2^-22 times that distance.
//! - The worst case is a curve that nearly stops very close to the given point,
//!   such as at a hairpin turn. There, both stay below 2^-18 times that distance
//!   for a quadratic curve, and 2^-16 for a cubic one.
//!
//! These bounds are measured, not proven. They come from searches over millions
//! of curves in 2D, 3D and 4D on an Apple M1 Max through Metal.
//!
//! When several points of the curve are equally near, to within rounding, the
//! result can be any of them. For the same reason, `t` can be much less accurate
//! than the distance, for example at a cusp or when the given point is near the
//! centre of a circular arc.

import nibe_gpu::curve::bezier::{
    CubicBezier_vec2f,
    QuadraticBezier_vec2f,
    cubic_bezier_point_vec2f,
    quadratic_bezier_point_vec2f
};

import nibe_gpu::curve::bezier::{
    CubicBezier_vec3f,
    QuadraticBezier_vec3f,
    cubic_bezier_point_vec3f,
    quadratic_bezier_point_vec3f
};

import nibe_gpu::curve::bezier::{
    CubicBezier_vec4f,
    QuadraticBezier_vec4f,
    cubic_bezier_point_vec4f,
    quadratic_bezier_point_vec4f
};

// How the search works. Let `q(t)` be the vector from the given point to the
// curve. The squared distance is stationary where `g(t) = dot(q, q')` is zero.
// `g` is a polynomial of degree 3 for a quadratic curve and 5 for a cubic one.
//
// Between neighbouring zeros of its derivative, a polynomial is monotone and so
// has at most one zero. The search starts from the derivative of degree 2,
// whose zeros have a closed form, and works up one degree at a time to `g`,
// solving each monotone interval by bracketing.
//
// The derivatives of `g` are in Bernstein form on [0, 1], which bounds the
// rounding error by the size of the coefficients. They omit constant factors, as
// only their zeros matter. `g` itself is evaluated from `q` and `q'`. Its
// coefficients would lose accuracy at a sharp turn close to the given point,
// where both vectors are short.
//
// If rounding hides a pair of nearly equal zeros of `g`, then `g` is within
// rounding of zero between them, so the squared distance is too flat there for
// the lost minimum to matter.

// The final search stops at intervals of 2^-24, the spacing of `f32` values just
// below 1. A split point only has to separate zeros, and moving it by `e` changes
// the next polynomial there by the order of `e^2`, so 2^-16 is enough.
const root_tolerance = 5.9604644775390625e-8;
const split_tolerance = 0.0000152587890625;

// The smallest normal `f32`, 2^-126. Curves smaller than this are single points.
const min_normal = 1.1754943508222875e-38;

// Returns `n / (n + d)` clamped to [0, 1], for each component. When `n` and `d`
// have the same sign, the sum cannot cancel. Otherwise the quotient lies outside
// [0, 1], below it when `n` is smaller than `d` in magnitude and above it when
// larger. Returns 0 when both are zero.
fn unit_ratio_f32(n: f32, d: f32) -> f32 {
    let size_n = abs(n);
    let sum = size_n + abs(d);
    let inside = size_n / select(sum, 1.0, sum == 0.0);
    let outside = select(0.0, 1.0, size_n > abs(d));
    let opposite = ((n < 0.0) & (d > 0.0)) | ((n > 0.0) & (d < 0.0));
    return select(inside, outside, opposite);
}

// Returns the two roots of `c0 (1-t)² + 2 c1 t (1-t) + c2 t²`, for each
// component, each clamped to [0, 1], in no particular order.
//
// Without real roots, both results are a parameter in [0, 1]. As the roots meet
// and vanish, it tends to the double root, where the quadratic is closest to zero.
fn unit_quadratic_roots_f32(c0: f32, c1: f32, c2: f32) -> array<f32, 2> {
    // Solve for `t / (1 - t)`, whose two values are `q / c2` and `c0 / q`. The
    // sign of the square root is chosen so that `q` does not cancel.
    let root = sqrt(max(c1 * c1 - c0 * c2, 0.0));
    let q = -(c1 + select(root, -root, c1 < 0.0));
    return array(unit_ratio_f32(q, c2), unit_ratio_f32(c0, q));
}

// Returns the two results of `unit_quadratic_roots_f32` in ascending order.
fn sorted_quadratic_roots(c0: f32, c1: f32, c2: f32) -> array<f32, 2> {
    let roots = unit_quadratic_roots_f32(c0, c1, c2);
    return array(min(roots[0], roots[1]), max(roots[0], roots[1]));
}

// Returns the value at `t` of the polynomial of degree 3 with Bernstein
// coefficients `c`.
fn bernstein_3(c: array<f32, 4>, t: f32) -> f32 {
    let u = 1.0 - t;
    let tt = t * t;
    return ((c[0] * u + 3.0 * c[1] * t) * u + 3.0 * c[2] * tt) * u + c[3] * (tt * t);
}

// Returns the value at `t` of the polynomial of degree 4 with Bernstein
// coefficients `c`.
fn bernstein_4(c: array<f32, 5>, t: f32) -> f32 {
    let u = 1.0 - t;
    let tt = t * t;
    return (((c[0] * u + 4.0 * c[1] * t) * u + 6.0 * c[2] * tt) * u + 4.0 * c[3] * (tt * t)) * u
        + c[4] * (tt * tt);
}

// Returns the next point to test in the bracket from `lo` to `hi`, whose ends
// have values `f_lo` and `f_hi` of opposite signs.
//
// This is a step of the ITP method (interpolate, truncate, project). It tests
// where a straight line between the ends crosses zero, moved a little toward the
// middle so that both ends of the bracket keep closing in. The result stays close
// enough to the middle that the next bracket is at most half of `budget`.
//
// The move toward the middle is `pull` times the squared width of the bracket,
// and at least `min_pull`.
fn next_test_point(
    lo: f32,
    hi: f32,
    f_lo: f32,
    f_hi: f32,
    budget: f32,
    pull: f32,
    min_pull: f32,
) -> f32 {
    let width = hi - lo;
    let middle = lo + 0.5 * width;
    let crossing = lo + width * (f_lo / (f_lo - f_hi));

    let to_middle = middle - crossing;
    let shift = max(pull * width * width, min_pull);
    let pulled = select(crossing + sign(to_middle) * shift, middle, abs(to_middle) <= shift);

    let reach = max(0.5 * (budget - width), 0.0);
    return clamp(pulled, middle - reach, middle + reach);
}

// Returns where the polynomial of degree 3 with Bernstein coefficients `c` is
// zero, to within `split_tolerance`.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn bernstein_zeros_3(c: array<f32, 4>, splits: array<f32, 2>) -> array<f32, 3> {
    var ends = array<f32, 3>(splits[0], splits[1], 1.0);
    var zeros: array<f32, 3>;
    var start = 0.0;
    var f_start = bernstein_3(c, 0.0);
    for(var i = 0u; i < 3u; i++) {
        let end = ends[i];
        let f_end = bernstein_3(c, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if (f_lo < 0.0 && f_hi > 0.0) || (f_lo > 0.0 && f_hi < 0.0) {
            let pull = 0.2 / max(hi - lo, split_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > split_tolerance && hi - lo > split_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * split_tolerance);
                let f_x = bernstein_3(c, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

// Returns where the polynomial of degree 4 with Bernstein coefficients `c` is
// zero, to within `split_tolerance`.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn bernstein_zeros_4(c: array<f32, 5>, splits: array<f32, 3>) -> array<f32, 4> {
    var ends = array<f32, 4>(splits[0], splits[1], splits[2], 1.0);
    var zeros: array<f32, 4>;
    var start = 0.0;
    var f_start = bernstein_4(c, 0.0);
    for(var i = 0u; i < 4u; i++) {
        let end = ends[i];
        let f_end = bernstein_4(c, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if (f_lo < 0.0 && f_hi > 0.0) || (f_lo > 0.0 && f_hi < 0.0) {
            let pull = 0.2 / max(hi - lo, split_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > split_tolerance && hi - lo > split_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * split_tolerance);
                let f_x = bernstein_4(c, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

// Returns the largest component of `v` in magnitude.
fn largest_component_vec2f(v: vec2f) -> f32 {
    let size = abs(v);
    return max(size.x, size.y);
}

/// The point of a curve closest to a given point.
/// @family BezierClosestPoint
/// @variant type=vec2f
public struct BezierClosestPoint_vec2f {
    /// Parameter of the closest point, from 0 to 1.
    t: f32,

    /// The closest point: the curve evaluated at `t`.
    point: vec2f,

    /// Distance from the given point to the curve. More accurate than measuring
    /// from `point` when the curve is far from the origin.
    distance: f32,
}

// Returns the vector from the start of a quadratic curve to its point at `t`. The
// differences between its control points are `d0, d1`.
fn quadratic_travel_vec2f(d0: vec2f, d1: vec2f, t: f32) -> vec2f {
    let u = 1.0 - t;

    return d0 * (t * (2.0 * u + t)) + d1 * (t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn quadratic_slope_vec2f(a0: vec2f, ratio: f32, d0: vec2f, d1: vec2f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * quadratic_travel_vec2f(d0, d1, t);

    return dot(q, d0 * u + d1 * t);
}

// Returns where `quadratic_slope_vec2f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn quadratic_slope_zeros_vec2f(
    a0: vec2f,
    ratio: f32,
    d0: vec2f,
    d1: vec2f,
    splits: array<f32, 2>,
) -> array<f32, 3> {
    var ends = array<f32, 3>(splits[0], splits[1], 1.0);
    var zeros: array<f32, 3>;
    var start = 0.0;
    var f_start = quadratic_slope_vec2f(a0, ratio, d0, d1, 0.0);
    for(var i = 0u; i < 3u; i++) {
        let end = ends[i];
        let f_end = quadratic_slope_vec2f(a0, ratio, d0, d1, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = quadratic_slope_vec2f(a0, ratio, d0, d1, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p2`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family quadratic_bezier_closest_point
/// @variant type=vec2f
@must_use
public fn quadratic_bezier_closest_point_vec2f(
    curve: QuadraticBezier_vec2f,
    p: vec2f,
) -> BezierClosestPoint_vec2f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    let size = largest_component_vec2f(max(max(abs(a0), abs(a1)), abs(a2)));
    let leg = largest_component_vec2f(max(abs(d0), abs(d1)));

    if leg < min_normal {
        return BezierClosestPoint_vec2f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (2.0 * dot(a1, d0) + dot(a0, d1)) / 3.0;
    let c2 = (dot(a2, d0) + 2.0 * dot(a1, d1)) / 3.0;
    let c3 = dot(a2, d1);
    let splits = sorted_quadratic_roots(c1 - c0, c2 - c1, c3 - c2);

    var candidates = quadratic_slope_zeros_vec2f(a0, ratio, d0, d1, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec2f(0.0);
    var q = a0;
    let s_end = (curve.p2 - curve.p0) * (1.0 / leg);
    if dot(s_end, a2 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a2;
    }
    for(var i = 0u; i < 3u; i++) {
        let new_s = quadratic_travel_vec2f(d0, d1, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec2f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec2f(t, quadratic_bezier_point_vec2f(curve, t), size * length(q));
}

// Returns the vector from the start of a cubic curve to its point at `t`. The
// differences between its control points are `d0, d1, d2`.
fn cubic_travel_vec2f(d0: vec2f, d1: vec2f, d2: vec2f, t: f32) -> vec2f {
    let u = 1.0 - t;

    return d0 * (t * (3.0 * u + t * t)) + d1 * (t * t * (3.0 * u + t)) + d2 * (t * t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn cubic_slope_vec2f(a0: vec2f, ratio: f32, d0: vec2f, d1: vec2f, d2: vec2f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * cubic_travel_vec2f(d0, d1, d2, t);

    return dot(q, d0 * (u * u) + d1 * (2.0 * u * t) + d2 * (t * t));
}

// Returns where `cubic_slope_vec2f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn cubic_slope_zeros_vec2f(
    a0: vec2f,
    ratio: f32,
    d0: vec2f,
    d1: vec2f,
    d2: vec2f,
    splits: array<f32, 4>,
) -> array<f32, 5> {
    var ends = array<f32, 5>(splits[0], splits[1], splits[2], splits[3], 1.0);
    var zeros: array<f32, 5>;
    var start = 0.0;
    var f_start = cubic_slope_vec2f(a0, ratio, d0, d1, d2, 0.0);
    for(var i = 0u; i < 5u; i++) {
        let end = ends[i];
        let f_end = cubic_slope_vec2f(a0, ratio, d0, d1, d2, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = cubic_slope_vec2f(a0, ratio, d0, d1, d2, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p3`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family cubic_bezier_closest_point
/// @variant type=vec2f
@must_use
public fn cubic_bezier_closest_point_vec2f(
    curve: CubicBezier_vec2f,
    p: vec2f,
) -> BezierClosestPoint_vec2f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var a3 = curve.p3 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    var d2 = curve.p3 - curve.p2;

    let size = largest_component_vec2f(max(max(abs(a0), abs(a1)), max(abs(a2), abs(a3))));
    let leg = largest_component_vec2f(max(max(abs(d0), abs(d1)), abs(d2)));

    if leg < min_normal {
        return BezierClosestPoint_vec2f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    a3 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    d2 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (3.0 * dot(a1, d0) + 2.0 * dot(a0, d1)) / 5.0;
    let c2 = (3.0 * dot(a2, d0) + 6.0 * dot(a1, d1) + dot(a0, d2)) / 10.0;
    let c3 = (dot(a3, d0) + 6.0 * dot(a2, d1) + 3.0 * dot(a1, d2)) / 10.0;
    let c4 = (2.0 * dot(a3, d1) + 3.0 * dot(a2, d2)) / 5.0;
    let c5 = dot(a3, d2);
    let first = array(c1 - c0, c2 - c1, c3 - c2, c4 - c3, c5 - c4);
    let second = array(
            first[1] - first[0],
            first[2] - first[1],
            first[3] - first[2],
            first[4] - first[3],
        );
    let second_splits = sorted_quadratic_roots(
            second[1] - second[0],
            second[2] - second[1],
            second[3] - second[2],
        );
    let first_splits = bernstein_zeros_3(second, second_splits);
    let splits = bernstein_zeros_4(first, first_splits);

    var candidates = cubic_slope_zeros_vec2f(a0, ratio, d0, d1, d2, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec2f(0.0);
    var q = a0;
    let s_end = (curve.p3 - curve.p0) * (1.0 / leg);
    if dot(s_end, a3 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a3;
    }
    for(var i = 0u; i < 5u; i++) {
        let new_s = cubic_travel_vec2f(d0, d1, d2, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec2f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec2f(t, cubic_bezier_point_vec2f(curve, t), size * length(q));
}

// Returns the largest component of `v` in magnitude.
fn largest_component_vec3f(v: vec3f) -> f32 {
    let size = abs(v);
    return max(max(size.x, size.y), size.z);
}

/// The point of a curve closest to a given point.
/// @family BezierClosestPoint
/// @variant type=vec3f
public struct BezierClosestPoint_vec3f {
    /// Parameter of the closest point, from 0 to 1.
    t: f32,

    /// The closest point: the curve evaluated at `t`.
    point: vec3f,

    /// Distance from the given point to the curve. More accurate than measuring
    /// from `point` when the curve is far from the origin.
    distance: f32,
}

// Returns the vector from the start of a quadratic curve to its point at `t`. The
// differences between its control points are `d0, d1`.
fn quadratic_travel_vec3f(d0: vec3f, d1: vec3f, t: f32) -> vec3f {
    let u = 1.0 - t;

    return d0 * (t * (2.0 * u + t)) + d1 * (t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn quadratic_slope_vec3f(a0: vec3f, ratio: f32, d0: vec3f, d1: vec3f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * quadratic_travel_vec3f(d0, d1, t);

    return dot(q, d0 * u + d1 * t);
}

// Returns where `quadratic_slope_vec3f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn quadratic_slope_zeros_vec3f(
    a0: vec3f,
    ratio: f32,
    d0: vec3f,
    d1: vec3f,
    splits: array<f32, 2>,
) -> array<f32, 3> {
    var ends = array<f32, 3>(splits[0], splits[1], 1.0);
    var zeros: array<f32, 3>;
    var start = 0.0;
    var f_start = quadratic_slope_vec3f(a0, ratio, d0, d1, 0.0);
    for(var i = 0u; i < 3u; i++) {
        let end = ends[i];
        let f_end = quadratic_slope_vec3f(a0, ratio, d0, d1, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = quadratic_slope_vec3f(a0, ratio, d0, d1, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p2`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family quadratic_bezier_closest_point
/// @variant type=vec3f
@must_use
public fn quadratic_bezier_closest_point_vec3f(
    curve: QuadraticBezier_vec3f,
    p: vec3f,
) -> BezierClosestPoint_vec3f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    let size = largest_component_vec3f(max(max(abs(a0), abs(a1)), abs(a2)));
    let leg = largest_component_vec3f(max(abs(d0), abs(d1)));

    if leg < min_normal {
        return BezierClosestPoint_vec3f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (2.0 * dot(a1, d0) + dot(a0, d1)) / 3.0;
    let c2 = (dot(a2, d0) + 2.0 * dot(a1, d1)) / 3.0;
    let c3 = dot(a2, d1);
    let splits = sorted_quadratic_roots(c1 - c0, c2 - c1, c3 - c2);

    var candidates = quadratic_slope_zeros_vec3f(a0, ratio, d0, d1, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec3f(0.0);
    var q = a0;
    let s_end = (curve.p2 - curve.p0) * (1.0 / leg);
    if dot(s_end, a2 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a2;
    }
    for(var i = 0u; i < 3u; i++) {
        let new_s = quadratic_travel_vec3f(d0, d1, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec3f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec3f(t, quadratic_bezier_point_vec3f(curve, t), size * length(q));
}

// Returns the vector from the start of a cubic curve to its point at `t`. The
// differences between its control points are `d0, d1, d2`.
fn cubic_travel_vec3f(d0: vec3f, d1: vec3f, d2: vec3f, t: f32) -> vec3f {
    let u = 1.0 - t;

    return d0 * (t * (3.0 * u + t * t)) + d1 * (t * t * (3.0 * u + t)) + d2 * (t * t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn cubic_slope_vec3f(a0: vec3f, ratio: f32, d0: vec3f, d1: vec3f, d2: vec3f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * cubic_travel_vec3f(d0, d1, d2, t);

    return dot(q, d0 * (u * u) + d1 * (2.0 * u * t) + d2 * (t * t));
}

// Returns where `cubic_slope_vec3f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn cubic_slope_zeros_vec3f(
    a0: vec3f,
    ratio: f32,
    d0: vec3f,
    d1: vec3f,
    d2: vec3f,
    splits: array<f32, 4>,
) -> array<f32, 5> {
    var ends = array<f32, 5>(splits[0], splits[1], splits[2], splits[3], 1.0);
    var zeros: array<f32, 5>;
    var start = 0.0;
    var f_start = cubic_slope_vec3f(a0, ratio, d0, d1, d2, 0.0);
    for(var i = 0u; i < 5u; i++) {
        let end = ends[i];
        let f_end = cubic_slope_vec3f(a0, ratio, d0, d1, d2, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = cubic_slope_vec3f(a0, ratio, d0, d1, d2, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p3`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family cubic_bezier_closest_point
/// @variant type=vec3f
@must_use
public fn cubic_bezier_closest_point_vec3f(
    curve: CubicBezier_vec3f,
    p: vec3f,
) -> BezierClosestPoint_vec3f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var a3 = curve.p3 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    var d2 = curve.p3 - curve.p2;

    let size = largest_component_vec3f(max(max(abs(a0), abs(a1)), max(abs(a2), abs(a3))));
    let leg = largest_component_vec3f(max(max(abs(d0), abs(d1)), abs(d2)));

    if leg < min_normal {
        return BezierClosestPoint_vec3f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    a3 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    d2 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (3.0 * dot(a1, d0) + 2.0 * dot(a0, d1)) / 5.0;
    let c2 = (3.0 * dot(a2, d0) + 6.0 * dot(a1, d1) + dot(a0, d2)) / 10.0;
    let c3 = (dot(a3, d0) + 6.0 * dot(a2, d1) + 3.0 * dot(a1, d2)) / 10.0;
    let c4 = (2.0 * dot(a3, d1) + 3.0 * dot(a2, d2)) / 5.0;
    let c5 = dot(a3, d2);
    let first = array(c1 - c0, c2 - c1, c3 - c2, c4 - c3, c5 - c4);
    let second = array(
            first[1] - first[0],
            first[2] - first[1],
            first[3] - first[2],
            first[4] - first[3],
        );
    let second_splits = sorted_quadratic_roots(
            second[1] - second[0],
            second[2] - second[1],
            second[3] - second[2],
        );
    let first_splits = bernstein_zeros_3(second, second_splits);
    let splits = bernstein_zeros_4(first, first_splits);

    var candidates = cubic_slope_zeros_vec3f(a0, ratio, d0, d1, d2, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec3f(0.0);
    var q = a0;
    let s_end = (curve.p3 - curve.p0) * (1.0 / leg);
    if dot(s_end, a3 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a3;
    }
    for(var i = 0u; i < 5u; i++) {
        let new_s = cubic_travel_vec3f(d0, d1, d2, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec3f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec3f(t, cubic_bezier_point_vec3f(curve, t), size * length(q));
}

// Returns the largest component of `v` in magnitude.
fn largest_component_vec4f(v: vec4f) -> f32 {
    let size = abs(v);
    return max(max(size.x, size.y), max(size.z, size.w));
}

/// The point of a curve closest to a given point.
/// @family BezierClosestPoint
/// @variant type=vec4f
public struct BezierClosestPoint_vec4f {
    /// Parameter of the closest point, from 0 to 1.
    t: f32,

    /// The closest point: the curve evaluated at `t`.
    point: vec4f,

    /// Distance from the given point to the curve. More accurate than measuring
    /// from `point` when the curve is far from the origin.
    distance: f32,
}

// Returns the vector from the start of a quadratic curve to its point at `t`. The
// differences between its control points are `d0, d1`.
fn quadratic_travel_vec4f(d0: vec4f, d1: vec4f, t: f32) -> vec4f {
    let u = 1.0 - t;

    return d0 * (t * (2.0 * u + t)) + d1 * (t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn quadratic_slope_vec4f(a0: vec4f, ratio: f32, d0: vec4f, d1: vec4f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * quadratic_travel_vec4f(d0, d1, t);

    return dot(q, d0 * u + d1 * t);
}

// Returns where `quadratic_slope_vec4f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn quadratic_slope_zeros_vec4f(
    a0: vec4f,
    ratio: f32,
    d0: vec4f,
    d1: vec4f,
    splits: array<f32, 2>,
) -> array<f32, 3> {
    var ends = array<f32, 3>(splits[0], splits[1], 1.0);
    var zeros: array<f32, 3>;
    var start = 0.0;
    var f_start = quadratic_slope_vec4f(a0, ratio, d0, d1, 0.0);
    for(var i = 0u; i < 3u; i++) {
        let end = ends[i];
        let f_end = quadratic_slope_vec4f(a0, ratio, d0, d1, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = quadratic_slope_vec4f(a0, ratio, d0, d1, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p2`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family quadratic_bezier_closest_point
/// @variant type=vec4f
@must_use
public fn quadratic_bezier_closest_point_vec4f(
    curve: QuadraticBezier_vec4f,
    p: vec4f,
) -> BezierClosestPoint_vec4f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    let size = largest_component_vec4f(max(max(abs(a0), abs(a1)), abs(a2)));
    let leg = largest_component_vec4f(max(abs(d0), abs(d1)));

    if leg < min_normal {
        return BezierClosestPoint_vec4f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (2.0 * dot(a1, d0) + dot(a0, d1)) / 3.0;
    let c2 = (dot(a2, d0) + 2.0 * dot(a1, d1)) / 3.0;
    let c3 = dot(a2, d1);
    let splits = sorted_quadratic_roots(c1 - c0, c2 - c1, c3 - c2);

    var candidates = quadratic_slope_zeros_vec4f(a0, ratio, d0, d1, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec4f(0.0);
    var q = a0;
    let s_end = (curve.p2 - curve.p0) * (1.0 / leg);
    if dot(s_end, a2 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a2;
    }
    for(var i = 0u; i < 3u; i++) {
        let new_s = quadratic_travel_vec4f(d0, d1, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec4f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec4f(t, quadratic_bezier_point_vec4f(curve, t), size * length(q));
}

// Returns the vector from the start of a cubic curve to its point at `t`. The
// differences between its control points are `d0, d1, d2`.
fn cubic_travel_vec4f(d0: vec4f, d1: vec4f, d2: vec4f, t: f32) -> vec4f {
    let u = 1.0 - t;

    return d0 * (t * (3.0 * u + t * t)) + d1 * (t * t * (3.0 * u + t)) + d2 * (t * t * t);
}

// Returns `dot(q, q')` at `t`, apart from a positive constant factor. The vector
// `q` starts as `a0` and changes by `ratio` times the curve's travel.
fn cubic_slope_vec4f(a0: vec4f, ratio: f32, d0: vec4f, d1: vec4f, d2: vec4f, t: f32) -> f32 {
    let u = 1.0 - t;
    let q = a0 + ratio * cubic_travel_vec4f(d0, d1, d2, t);

    return dot(q, d0 * (u * u) + d1 * (2.0 * u * t) + d2 * (t * t));
}

// Returns where `cubic_slope_vec4f` changes from negative to positive, to within
// `root_tolerance`. These are the local minima of the distance. Changes from
// positive to negative are its maxima, and count as no zero.
//
// `splits` must be ascending, with the polynomial monotone between them. The
// result has one parameter from each interval, in ascending order: the zero
// there, or, when there is none, the end with the value closer to zero.
fn cubic_slope_zeros_vec4f(
    a0: vec4f,
    ratio: f32,
    d0: vec4f,
    d1: vec4f,
    d2: vec4f,
    splits: array<f32, 4>,
) -> array<f32, 5> {
    var ends = array<f32, 5>(splits[0], splits[1], splits[2], splits[3], 1.0);
    var zeros: array<f32, 5>;
    var start = 0.0;
    var f_start = cubic_slope_vec4f(a0, ratio, d0, d1, d2, 0.0);
    for(var i = 0u; i < 5u; i++) {
        let end = ends[i];
        let f_end = cubic_slope_vec4f(a0, ratio, d0, d1, d2, end);
        var lo = start;
        var hi = end;
        var f_lo = f_start;
        var f_hi = f_end;

        // Shrink the bracket around a change of sign. `budget` halves every
        // time and the bracket is never wider, so at most 25 steps are needed.
        if f_lo < 0.0 && f_hi > 0.0 {
            let pull = 0.2 / max(hi - lo, root_tolerance);
            for(
                var budget = 2.0 * (hi - lo);
                budget > root_tolerance && hi - lo > root_tolerance;
                budget *= 0.5
            ) {
                let x = next_test_point(lo, hi, f_lo, f_hi, budget, pull, 0.5 * root_tolerance);
                let f_x = cubic_slope_vec4f(a0, ratio, d0, d1, d2, x);
                if f_x == 0.0 {
                    lo = x;
                    f_lo = 0.0;
                    break;
                }
                if (f_x < 0.0) == (f_lo < 0.0) {
                    lo = x;
                    f_lo = f_x;
                } else {
                    hi = x;
                    f_hi = f_x;
                }
            }
        }
        zeros[i] = select(lo, hi, abs(f_hi) < abs(f_lo));

        start = end;
        f_start = f_end;
    }
    return zeros;
}

/// Returns the point of `curve` closest to `p`, with its parameter and its
/// distance from `p`.
///
/// The ends of the curve count, so the result can be `p0` or `p3`. When `p` equals
/// one of them, the result is that end and the distance is exactly 0. The module
/// introduction describes the accuracy and cost.
///
/// When all the control points coincide, the result is `p0`, with `t` = 0.
///
/// @family cubic_bezier_closest_point
/// @variant type=vec4f
@must_use
public fn cubic_bezier_closest_point_vec4f(
    curve: CubicBezier_vec4f,
    p: vec4f,
) -> BezierClosestPoint_vec4f {
    // Vectors from `p` to the control points and between neighbouring control
    // points, each set scaled so that its largest component is 1.

    var a0 = curve.p0 - p;

    var a1 = curve.p1 - p;

    var a2 = curve.p2 - p;

    var a3 = curve.p3 - p;

    var d0 = curve.p1 - curve.p0;

    var d1 = curve.p2 - curve.p1;

    var d2 = curve.p3 - curve.p2;

    let size = largest_component_vec4f(max(max(abs(a0), abs(a1)), max(abs(a2), abs(a3))));
    let leg = largest_component_vec4f(max(max(abs(d0), abs(d1)), abs(d2)));

    if leg < min_normal {
        return BezierClosestPoint_vec4f(0.0, curve.p0, length(a0));
    }

    a0 *= 1.0 / size;

    a1 *= 1.0 / size;

    a2 *= 1.0 / size;

    a3 *= 1.0 / size;

    d0 *= 1.0 / leg;

    d1 *= 1.0 / leg;

    d2 *= 1.0 / leg;

    let ratio = leg / size;

    // Split [0, 1] where the derivative of `dot(q, q')` is zero, working up from
    // the Bernstein coefficients `c` of `dot(q, q')`.

    let c0 = dot(a0, d0);
    let c1 = (3.0 * dot(a1, d0) + 2.0 * dot(a0, d1)) / 5.0;
    let c2 = (3.0 * dot(a2, d0) + 6.0 * dot(a1, d1) + dot(a0, d2)) / 10.0;
    let c3 = (dot(a3, d0) + 6.0 * dot(a2, d1) + 3.0 * dot(a1, d2)) / 10.0;
    let c4 = (2.0 * dot(a3, d1) + 3.0 * dot(a2, d2)) / 5.0;
    let c5 = dot(a3, d2);
    let first = array(c1 - c0, c2 - c1, c3 - c2, c4 - c3, c5 - c4);
    let second = array(
            first[1] - first[0],
            first[2] - first[1],
            first[3] - first[2],
            first[4] - first[3],
        );
    let second_splits = sorted_quadratic_roots(
            second[1] - second[0],
            second[2] - second[1],
            second[3] - second[2],
        );
    let first_splits = bernstein_zeros_3(second, second_splits);
    let splits = bernstein_zeros_4(first, first_splits);

    var candidates = cubic_slope_zeros_vec4f(a0, ratio, d0, d1, d2, splits);

    // Keep the nearest candidate, starting from both ends. `s` is the travel from
    // `p0` and `q` the vector from `p`. A difference of squared distances is
    // `dot(q1 - q0, q1 + q0)`, which stays accurate when `p` is far away. Its
    // rounding must not replace an end that `p` lies on, where `q` is zero.
    var t = 0.0;
    var s = vec4f(0.0);
    var q = a0;
    let s_end = (curve.p3 - curve.p0) * (1.0 / leg);
    if dot(s_end, a3 + a0) < 0.0 {
        t = 1.0;
        s = s_end;
        q = a3;
    }
    for(var i = 0u; i < 5u; i++) {
        let new_s = cubic_travel_vec4f(d0, d1, d2, candidates[i]);
        let new_q = a0 + ratio * new_s;
        if dot(new_s - s, new_q + q) < 0.0 && any(q != vec4f(0.0)) {
            t = candidates[i];
            s = new_s;
            q = new_q;
        }
    }
    return BezierClosestPoint_vec4f(t, cubic_bezier_point_vec4f(curve, t), size * length(q));
}
