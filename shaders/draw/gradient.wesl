// Generated from src/shaders/draw/gradient.wesl.j2. Do not edit.
//! Find a point's position along a two-circle radial gradient as used in HTML
//! canvas and SVG.
//!
//! [`radial_gradient_parameter`] tells you whether the gradient reaches a
//! point and gives its position `t`. Use `t` to mix colours or look them up in
//! a palette. The first circle corresponds to `0` and the second to `1`.
//!
//! This example shades a ball lit from the upper left in pixel coordinates
//! with +y pointing down. Apply it inside the ball's outline. The gradient
//! extends the dark rim colour beyond the outline too.
//!
//! ```wesl
//! import nibe_gpu::draw::gradient::radial_gradient_parameter;
//!
//! // Blend from the small circle at the highlight to the large one at the rim.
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
//! Values below `0` or above `1` extend past the end colours. Choose how to
//! handle them before looking up a colour.
//!
//! - Use `saturate(t)` to extend the end colours as canvas does.
//! - Use [`repeat_uv_1d`](nibe_gpu::sampling::texel::repeat_uv_1d) to repeat
//!   the colours.
//! - Use
//!   [`mirror_repeat_uv_1d`](nibe_gpu::sampling::texel::mirror_repeat_uv_1d)
//!   to alternate the direction of each repeat.
//!
//! Discarding values above `1` can leave gaps when circles overlap. A circle
//! between `0` and `1` may also pass through the point, but
//! [`radial_gradient_parameter`] returns only the largest `t`.
//!
//! ### Linear and conic gradients
//!
//! For a linear gradient, measure progress along a segment. For a conic
//! gradient, measure the turn around a centre.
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
//! // Keep values beyond both ends to repeat or mirror the gradient.
//! fn unclamped_linear_parameter(point: vec2f, start: vec2f, end: vec2f) -> f32 {
//!     return dot(point - start, end - start) / distance_squared_vec2f(start, end);
//! }
//!
//! // From 0 to 1 over one turn about `centre`, starting on the +x axis and
//! // turning towards +y.
//! fn conic_parameter(point: vec2f, centre: vec2f) -> f32 {
//!     return repeat_uv_1d(complex_arg(point - centre) * frac_1_tau);
//! }
//! ```

import nibe_gpu::math::vector::cross_2d;

// Provenance: original Nibe code.

// Treat the circles as touching from inside if the squared centre distance and
// the squared radius difference differ by at most 2^-20 times the squared
// centre distance. Rounding alone can account for about half this tolerance.
const tangent_tolerance = 9.5367431640625e-7;

/// The result of [`radial_gradient_parameter`] at one point.
public struct RadialGradientParameter {
    /// Position along the gradient, from `0` at the first circle to `1` at the
    /// second. Values can extend past either end. If `valid` is `false`, `t`
    /// is `0`.
    t: f32,

    /// Whether the gradient reaches the point. Paint nothing where this is
    /// `false`.
    valid: bool,
}

// Returns a power of two in `x` and its reciprocal in `y`. Multiplying a
// supported positive `largest` by `x` puts it in [1, 2) without rounding. Both
// factors stay finite even when `largest` is zero.
fn unit_scale(largest: f32) -> vec2f {
    let exponent = clamp(bitcast<u32>(largest) & 0x7f800000u, 0x00800000u, 0x7e800000u);
    return vec2f(bitcast<f32>(0x7f000000u - exponent), bitcast<f32>(exponent));
}

// Work from the smaller circle so the radius grows with `t`. If the circles
// were swapped, the caller's parameter is `1 - t`. Relative to the smaller
// centre, `q` is the point, `r` the radius, `d` the step between centres and
// `dr` the growth in radius. Squaring `|q - t d| = r + t dr` gives
//
//     a t² - 2 b t + c = 0,    a = d·d - dr²,  b = q·d + r dr,  c = q·q - r²
//
// Squaring admits negative radii. Use the sign of `a` to choose a solution.
//
// - For `a > 0`, neither circle contains the other. Both real roots have radii
//   with the sign of `d · w`, so both qualify or neither does.
// - For `a < 0`, one circle contains the other. The two roots give opposite
//   radius signs except at the tip. Choose the larger root.
// - For `a = 0` and distinct circles, the circles touch from inside. One root
//   goes to infinity. The remaining radius is `|w|² / (2 b dr)`, so accept it
//   when `b > 0`.
//
// With `w = r d + dr q`, the expression `|w|² - (q × d)²` compares the width
// directly with the distance from the axis. The equivalent `b² - a c` used in
// a general quadratic solver can lose the width of a thin cone or strip to
// rounding.
//
// Near the tip at `t = -r / dr`, subtracting large terms loses precision in
// `w` and `b`. If the radius grows by at least half the centre distance, the
// tip lies within `2 r` of the smaller centre. Moving the origin there sets
// `r` to zero, keeps the chosen radius `t dr` nonnegative and turns rounding
// into a small shift of the point. For a shallow cone or strip the tip is
// distant or absent, but `a` is large enough that division does not amplify
// the error.

/// Returns the position `t` of `point` along a radial gradient and whether the
/// gradient reaches it.
///
/// The first circle has centre `centre0` and radius `radius0`. The second has
/// centre `centre1` and radius `radius1`. Both radii must be nonnegative. Set
/// `radius0` to zero to start at a point.
///
/// Imagine a circle moving from the first position at `t = 0` to the second at
/// `t = 1`. Its centre and radius change at constant rates. Continue in both
/// directions while the radius stays nonnegative. If several circles pass
/// through `point`, the result uses the largest `t`, which canvas paints on
/// top.
///
/// - If one circle lies strictly inside the other, every point is valid.
/// - If neither contains the other, the circles sweep out a cone, or a strip
///   for equal radii. Points outside it are invalid.
/// - If the circles touch from inside, only points on the circles' side of the
///   shared tangent line are valid. The line itself is invalid. Near it, `t`
///   can become very large, or very negative if `radius1` is smaller.
/// - Identical circles or two zero radii make every point invalid.
///
/// The result leaves `t` unclamped. See the module introduction for ways to
/// extend, repeat or mirror the colours. SVG differs from canvas for a
/// repeating gradient that starts at a point on the second circle's edge. SVG
/// fills the invalid side with the average gradient colour.
///
/// Rounding can shift the apparent position by up to about 2^-19 of the
/// largest distance or radius involved. Beyond the ends this estimate grows in
/// proportion to $`|t|`$. The computed radius can fall below zero by at most
/// the same amount. These estimates come from a CPU model of `f32` arithmetic
/// and have no formal proof.
///
/// Expect less accuracy in `t` where it changes rapidly, especially near the
/// edge of a cone or strip or where circles crowd together. A point within
/// rounding distance of the edge can be valid or invalid.
///
/// Near internal contact, a small change can decide whether the gradient
/// reaches the far side at all. The circles count as touching when the centre
/// distance and absolute radius difference agree to within about 2^-21 of
/// their size. For circles meant to touch, use coordinates near the origin to
/// retain enough precision.
///
/// Keep `t` within the `f32` range. It can overflow when the point is
/// extremely far away compared with the difference between the circles.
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

    // Scale the circle changes and point coordinates separately to bring each
    // group near one and avoid overflow or underflow in products.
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
        // Internal contact leaves one root. Identical circles give `b = 0` and
        // fail this test.
        valid = b > 0.0;
        if valid {
            t = 0.5 * c / b;
        }
    } else {
        valid = a < 0.0 || (discriminant >= 0.0 && dot(d, w) >= 0.0);
        if valid {
            // Choose between `(b + root) / a` and `c / (b - root)` to add
            // magnitudes without cancellation. For `a > 0`, swapping circles
            // makes the smaller root correspond to the caller's larger `t`.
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
