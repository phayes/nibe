// Generated from src/shaders/draw/gradient.wesl.j2. Do not edit.
//! Radial gradients between two circles, as HTML canvas and SVG define them.
//!
//! A gradient gives every point a number `t`: `0` where the gradient starts and
//! `1` where it ends. You choose the colours by mixing or looking them up by
//! `t`. For a radial gradient, [`radial_gradient_parameter`] returns `t`, and
//! whether the gradient reaches the point at all.
//!
//! ```wesl
//! import nibe_gpu::draw::gradient::radial_gradient_parameter;
//!
//! // A ball lit from the upper left, in pixels with y pointing down. The light
//! // colour starts at the highlight and reaches the dark colour at the rim.
//! fn ball_colour(point: vec2f) -> vec4f {
//!     let gradient = radial_gradient_parameter(point, vec2f(70.0, 60.0), 5.0, vec2f(100.0), 80.0);
//!     if (!gradient.valid) {
//!         return vec4f();
//!     }
//!     let light = vec4f(1.0, 0.9, 0.7, 1.0);
//!     let dark = vec4f(0.4, 0.05, 0.0, 1.0);
//!     return mix(light, dark, saturate(gradient.t));
//! }
//! ```
//!
//! ### Beyond the ends
//!
//! `t` is below `0` or above `1` for points past the first or last colour.
//! Choose what to paint there before you use it:
//!
//! - **Extend the end colours**: `saturate(t)`, as canvas does.
//! - **Repeat the gradient**: [`repeat_uv_1d`](nibe_gpu::sampling::texel::repeat_uv_1d)
//!   from `nibe_gpu::sampling::texel`.
//! - **Repeat it back and forth**:
//!   [`mirror_repeat_uv_1d`](nibe_gpu::sampling::texel::mirror_repeat_uv_1d)
//!   from the same module.
//!
//! Dropping points where `t` is above `1` is not the same as stopping the
//! gradient at its second circle. Where circles overlap, a smaller `t` between
//! `0` and `1` can also fit the point, and [`radial_gradient_parameter`] returns
//! only the largest.
//!
//! ### Linear and conic gradients
//!
//! These need only one line each:
//!
//! ```wesl
//! import nibe_gpu::geom::segment::segment_closest_parameter_2d;
//! import nibe_gpu::math::complex::complex_arg;
//! import nibe_gpu::math::consts::frac_1_tau;
//! import nibe_gpu::math::vector::distance_squared_vec2f;
//! import nibe_gpu::sampling::texel::repeat_uv_1d;
//!
//! // From 0 at `start` to 1 at `end`, with the end colours extended.
//! fn linear_parameter(point: vec2f, start: vec2f, end: vec2f) -> f32 {
//!     return segment_closest_parameter_2d(point, start, end);
//! }
//!
//! // The same, but continuing past both ends, for repeating or mirroring.
//! fn unclamped_linear_parameter(point: vec2f, start: vec2f, end: vec2f) -> f32 {
//!     return dot(point - start, end - start) / distance_squared_vec2f(start, end);
//! }
//!
//! // From 0 to 1 over one turn about `centre`, starting on the +x axis and
//! // turning toward +y.
//! fn conic_parameter(point: vec2f, centre: vec2f) -> f32 {
//!     return repeat_uv_1d(complex_arg(point - centre) * frac_1_tau);
//! }
//! ```

import nibe_gpu::math::vector::cross_2d;

// Provenance: original Nibe code.

// 2^-20. The circles count as internally tangent when the squared distance
// between the centres and the squared difference of the radii differ by at most
// this fraction of the first. Rounding in a pair meant to be tangent can reach
// about half of it.
const tangent_tolerance = 9.5367431640625e-7;

/// A position along a radial gradient, returned by
/// [`radial_gradient_parameter`].
public struct RadialGradientParameter {
    /// Which of the gradient's circles gives the point its colour: `0` is the
    /// first circle and `1` the second. It can be any value, including below `0`
    /// and above `1`. Zero when `valid` is `false`.
    t: f32,

    /// Whether the gradient reaches the point. Paint nothing where this is
    /// `false`.
    valid: bool,
}

// Returns a power of two that scales `largest` into [1, 2), and its reciprocal.
// Scaling by powers of two is exact. A zero `largest` gives finite factors.
fn unit_scale(largest: f32) -> vec2f {
    let exponent = clamp(bitcast<u32>(largest) & 0x7f800000u, 0x00800000u, 0x7e800000u);
    return vec2f(bitcast<f32>(0x7f000000u - exponent), bitcast<f32>(exponent));
}

// How it works
//
// First swap the circles if needed, so that the radius grows with `t`; the
// caller's `t` is then `1 - t`. Measured from the smaller circle's centre, with
// `q` the point, `r` the smaller radius, `d` the step between the centres and
// `dr` the growth in radius, squaring `|q - t d| = r + t dr` gives
//
//     a t² - 2 b t + c = 0,    a = d·d - dr²,  b = q·d + r dr,  c = q·q - r²
//
// Squaring also adds the points where the radius `r + t dr` is negative.
//
// - `a > 0`: neither circle contains the other. The two roots have radii of the
//   same sign, that of `d · w` below. Both are admissible or neither is.
// - `a < 0`: one circle contains the other. There are always two roots, with
//   radii of opposite signs. The admissible one is the larger, since the radius
//   grows with `t`.
// - `a = 0`: the circles touch from inside, and one root has gone to infinity.
//   The other has radius `|w|² / (2 b dr)`, so it is admissible when `b > 0`.
//
// `b² - a c` loses the width of a thin cone or strip to rounding, which would
// paint it visibly too wide or too narrow. It also equals `|w|² - (q × d)²` for
// `w = r d + dr q`. That form compares the point's distance from the axis with
// the width directly. This is why `math::polynomial::quadratic_roots` isn't used.
//
// The radius is zero at the tip, `t = -r / dr`. Near it, `w` and `b` are small
// differences of large terms. When the radius grows by at least half the
// distance between the centres, the tip is at most `2 r` from the smaller centre,
// so measure from the tip instead. The same formulas hold with `r = 0`, and
// rounding the tip's position only moves the point slightly. It also makes the
// radius `t dr`, which can't be negative for the root chosen above. In a
// shallower cone or a strip the tip is far away or missing, but `a` is then large
// enough that dividing by it doesn't magnify the cancellation.

/// Returns where `point` lies along the radial gradient from the circle at
/// `centre0` with radius `radius0` to the circle at `centre1` with radius
/// `radius1`.
///
/// The gradient is a series of circles, one for each `t`. Their centres and
/// radii change steadily, from the first circle at `t = 0` to the second at
/// `t = 1`, and on past both for as long as the radius isn't negative. The
/// result is the `t` of the circle that passes through `point`. When several
/// do, it is the largest `t`, the circle that canvas paints on top.
///
/// - **One circle inside the other**: every point is valid.
/// - **Neither inside the other**: the circles sweep out a cone, or a strip when
///   the radii are equal. Points outside it are invalid.
/// - **Touching from inside**: points are valid on the side of the shared
///   tangent line that holds the circles, and invalid on the line itself. Close
///   to the line, `t` can be extremely large, or extremely negative when
///   `radius1` is the smaller radius.
/// - **The same circle twice, or two zero radii**: every point is invalid.
///
/// The radii must not be negative; zero is allowed. For the common gradient
/// spreading out from a single point, pass a `radius0` of `0`.
///
/// SVG differs from canvas in one case. When a repeating gradient spreads out
/// from a point on the edge of its second circle, SVG paints the invalid side in
/// the average of the gradient's colours.
///
/// `t` is not clamped. See the module introduction for extending, repeating or
/// mirroring the colours past the ends.
///
/// Rounding has the same effect as moving the point slightly, by up to about
/// 2^-19 of the largest distance or radius involved. Beyond the ends of the
/// gradient, this grows in proportion to `|t|`. The radius of the circle at `t`
/// can come out below zero by no more than that. The figure is measured with a CPU
/// model of the `f32` arithmetic, not proven.
///
/// So `t` is accurate where it changes slowly from point to point, and less so
/// where it changes fast: near the edge of the cone or strip, and wherever the
/// circles crowd together. A point within rounding of the edge can come out
/// valid or invalid.
///
/// Circles that nearly touch from inside are the hardest case, because a tiny
/// change decides whether the far side is painted at all. They count as touching
/// when the distance between the centres and the difference of the radii agree to
/// within about 2^-21 of their size. Coordinates far from zero may be too coarse
/// for that, so give circles meant to touch coordinates near the origin.
///
/// `t` must stay within the `f32` range. A point extremely far away compared with
/// the difference between the circles can exceed it.
@must_use
public fn radial_gradient_parameter(
    point: vec2f,
    centre0: vec2f,
    radius0: f32,
    centre1: vec2f,
    radius1: f32,
) -> RadialGradientParameter {
    // Measure from the smaller circle, so that the radius grows with `t`.
    let shrinking = radius1 < radius0;
    let origin = select(centre0, centre1, shrinking);
    let step = select(centre1, centre0, shrinking) - origin;
    let growth = abs(radius1 - radius0);
    let radius = min(radius0, radius1);
    let offset = point - origin;

    // Scale the change between the circles and the point's position separately
    // to about one, so that no product overflows or underflows.
    let change = max(max(abs(step.x), abs(step.y)), growth);
    let change_scale = unit_scale(change);
    let place_scale = unit_scale(max(max(abs(offset.x), abs(offset.y)), radius));
    let d = step * change_scale.x;
    let dr = growth * change_scale.x;
    var q = offset * place_scale.x;
    var r = radius * place_scale.x;

    // Unless the cone is shallow, measure `q` and `t` from its tip.
    let spacing = dot(d, d);
    var tip = 0.0;
    if dr > 0.0 && 4.0 * dr * dr >= spacing {
        tip = r / dr;
        q += tip * d;
        r = 0.0;
    }

    // The quadratic's coefficients, and its discriminant divided by four.
    let a = spacing - dr * dr;
    let b = dot(q, d) + r * dr;
    let c = dot(q, q) - r * r;
    let w = r * d + dr * q;
    let across = cross_2d(q, d);
    let discriminant = dot(w, w) - across * across;

    var t = 0.0;
    var valid = false;
    if abs(a) <= tangent_tolerance * spacing {
        // Touching from inside, with a single root, or the same circle twice,
        // where `b` is zero.
        valid = b > 0.0;
        if valid {
            t = 0.5 * c / b;
        }
    } else {
        valid = a < 0.0 || (discriminant >= 0.0 && dot(d, w) >= 0.0);
        if valid {
            // The root is `(b + root) / a`, or equally `c / (b - root)`. Use the
            // one that adds magnitudes. For `a > 0`, the largest `t` is the
            // smallest one here if the circles were swapped.
            let size = sqrt(max(discriminant, 0.0));
            let root = select(-size, size, a > 0.0 && !shrinking);
            if b * root >= 0.0 {
                t = (b + root) / a;
            } else {
                t = c / (b - root);
            }
        }
    }
    if !valid || max(radius0, radius1) == 0.0 {
        return RadialGradientParameter(0.0, false);
    }

    // Undo the move to the tip, the scaling and the swap.
    t = (t - tip) * (place_scale.y * change_scale.x);
    return RadialGradientParameter(select(t, 1.0 - t, shrinking), true);
}
