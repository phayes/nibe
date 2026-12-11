// Generated from src/shaders/math/smoothing.wesl.j2. Do not edit.
//! Smooth ramps and steps for noise, transitions and drawing.
//!
//! - [`fade_cubic`] and [`fade_quintic`] are unclamped smooth ramps, with their
//!   first and second derivatives.
//! - [`smootherstep`] is a clamped `fade_quintic` between two edges, smoother
//!   than WGSL's `smoothstep` at the edges.
//! - [`smoothstep_or_step`] follows WGSL's `smoothstep` curve between two edges,
//!   and becomes a hard step when the two edges are equal.
//!
//! Both step functions accept reversed ranges, where the first edge is the
//! larger. Vector variants work component by component.

import nibe_gpu::math::interpolation::inverse_lerp_f32;

import nibe_gpu::math::interpolation::inverse_lerp_vec2f;

import nibe_gpu::math::interpolation::inverse_lerp_vec3f;

import nibe_gpu::math::interpolation::inverse_lerp_vec4f;

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=f32
@must_use public fn fade_cubic_f32(t: f32) -> f32 {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of [`fade_cubic`] at `t`: `6t(1 - t)`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=f32
@must_use public fn fade_cubic_derivative_f32(t: f32) -> f32 {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of [`fade_cubic`] at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=f32
@must_use public fn fade_cubic_second_derivative_f32(t: f32) -> f32 {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// For a clamped version between two edges, use [`smootherstep`].
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=f32
@must_use public fn fade_quintic_f32(t: f32) -> f32 {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of [`fade_quintic`] at `t`: `30t^2(t - 1)^2`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=f32
@must_use public fn fade_quintic_derivative_f32(t: f32) -> f32 {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of [`fade_quintic`] at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=f32
@must_use public fn fade_quintic_second_derivative_f32(t: f32) -> f32 {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec2f
@must_use public fn fade_cubic_vec2f(t: vec2f) -> vec2f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of [`fade_cubic`] at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec2f
@must_use public fn fade_cubic_derivative_vec2f(t: vec2f) -> vec2f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of [`fade_cubic`] at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec2f
@must_use public fn fade_cubic_second_derivative_vec2f(t: vec2f) -> vec2f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use [`smootherstep`].
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec2f
@must_use public fn fade_quintic_vec2f(t: vec2f) -> vec2f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of [`fade_quintic`] at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec2f
@must_use public fn fade_quintic_derivative_vec2f(t: vec2f) -> vec2f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of [`fade_quintic`] at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec2f
@must_use public fn fade_quintic_second_derivative_vec2f(t: vec2f) -> vec2f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec3f
@must_use public fn fade_cubic_vec3f(t: vec3f) -> vec3f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of [`fade_cubic`] at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec3f
@must_use public fn fade_cubic_derivative_vec3f(t: vec3f) -> vec3f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of [`fade_cubic`] at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec3f
@must_use public fn fade_cubic_second_derivative_vec3f(t: vec3f) -> vec3f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use [`smootherstep`].
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec3f
@must_use public fn fade_quintic_vec3f(t: vec3f) -> vec3f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of [`fade_quintic`] at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec3f
@must_use public fn fade_quintic_derivative_vec3f(t: vec3f) -> vec3f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of [`fade_quintic`] at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec3f
@must_use public fn fade_quintic_second_derivative_vec3f(t: vec3f) -> vec3f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec4f
@must_use public fn fade_cubic_vec4f(t: vec4f) -> vec4f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of [`fade_cubic`] at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec4f
@must_use public fn fade_cubic_derivative_vec4f(t: vec4f) -> vec4f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of [`fade_cubic`] at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec4f
@must_use public fn fade_cubic_second_derivative_vec4f(t: vec4f) -> vec4f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use [`smootherstep`].
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec4f
@must_use public fn fade_quintic_vec4f(t: vec4f) -> vec4f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of [`fade_quintic`] at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec4f
@must_use public fn fade_quintic_derivative_vec4f(t: vec4f) -> vec4f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of [`fade_quintic`] at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec4f
@must_use public fn fade_quintic_second_derivative_vec4f(t: vec4f) -> vec4f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// [`fade_quintic`]. Values at or beyond either edge give exactly `0` or `1`.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=f32
@must_use public fn smootherstep_f32(edge0: f32, edge1: f32, x: f32) -> f32 {
    let t = clamp(inverse_lerp_f32(edge0, edge1, x), 0.0, 1.0);
    return fade_quintic_f32(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// [`fade_quintic`]. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec2f
@must_use public fn smootherstep_vec2f(edge0: vec2f, edge1: vec2f, x: vec2f) -> vec2f {
    let t = clamp(inverse_lerp_vec2f(edge0, edge1, x), vec2f(0.0), vec2f(1.0));
    return fade_quintic_vec2f(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// [`fade_quintic`]. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec3f
@must_use public fn smootherstep_vec3f(edge0: vec3f, edge1: vec3f, x: vec3f) -> vec3f {
    let t = clamp(inverse_lerp_vec3f(edge0, edge1, x), vec3f(0.0), vec3f(1.0));
    return fade_quintic_vec3f(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// [`fade_quintic`]. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec4f
@must_use public fn smootherstep_vec4f(edge0: vec4f, edge1: vec4f, x: vec4f) -> vec4f {
    let t = clamp(inverse_lerp_vec4f(edge0, edge1, x), vec4f(0.0), vec4f(1.0));
    return fade_quintic_vec4f(t);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=f32
@must_use public fn smoothstep_or_step_f32(edge0: f32, edge1: f32, x: f32) -> f32 {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == 0.0;
    let t = clamp((x - edge0) / select(width, 1.0, hard), 0.0, 1.0);
    return select(fade_cubic_f32(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec2f
@must_use public fn smoothstep_or_step_vec2f(edge0: vec2f, edge1: vec2f, x: vec2f) -> vec2f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec2f(0.0);
    let t = clamp((x - edge0) / select(width, vec2f(1.0), hard), vec2f(0.0), vec2f(1.0));
    return select(fade_cubic_vec2f(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec3f
@must_use public fn smoothstep_or_step_vec3f(edge0: vec3f, edge1: vec3f, x: vec3f) -> vec3f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec3f(0.0);
    let t = clamp((x - edge0) / select(width, vec3f(1.0), hard), vec3f(0.0), vec3f(1.0));
    return select(fade_cubic_vec3f(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec4f
@must_use public fn smoothstep_or_step_vec4f(edge0: vec4f, edge1: vec4f, x: vec4f) -> vec4f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec4f(0.0);
    let t = clamp((x - edge0) / select(width, vec4f(1.0), hard), vec4f(0.0), vec4f(1.0));
    return select(fade_cubic_vec4f(t), step(edge0, x), hard);
}
