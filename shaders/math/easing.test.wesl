// Generated from src/shaders/math/easing.test.wesl.j2. Do not edit.
// Power curves: expected values are `t^p`, `1 - (1 - t)^p` and the two halves
// of `ease_in_out`, evaluated by hand at dyadic points. WGSL's `pow` inherits
// the accuracy of `exp2(p * log2(base))`:
// - `log2` is within 2^-21 absolute for bases in [0.5, 2] and within 3 ULP
//   elsewhere. Scaled by `p <= 3`, the exponent is off by at most 1.5e-6, so
//   the result is off by at most about 1e-6 relative.
// - `exp2` adds `3 + 2|p * log2(base)|` ULP. That reaches 15 ULP at
//   `|p * log2(base)| = 6`, but only where the result is 1/64.
// Every pow result here is at most 1, so its absolute error stays under 1.5e-6;
// the worst case is base 1 with power 3. The final `1 - ...` adds at most
// 6e-8. An absolute tolerance of 4e-6 covers all of this.
//
// Back curves: at dyadic `t` and `overshoot` every intermediate is exact in
// `f32`, so those tests expect exact results.
//
// Elastic curves: expected values are the closed forms
// `2^(10(t - 1)) * sin(6.5π t)` and `1 - 2^(-10t) * cos(6.5π t)`, evaluated in
// double precision and rounded to 7 decimals. WGSL bounds `sin` and `cos` only
// to 2^-11, about 4.88e-4, absolute inside [-π, π]; the decay factor, at most 1,
// scales that. `exp2` of an argument in [-10, 0] adds at most 23 ULP relative,
// under 3e-6, and rounding the phase and the final `1 + ...` adds about 1e-6.
// The 7-decimal expected values add 5e-8. A tolerance of 5e-4 covers all of
// this. It still rejects the `sin(13π t)` mistake: each scalar elastic test
// has at least two samples where that form is off by more than 0.05. The
// elastic tests compare with `near`, which rejects NaNs reliably under Metal fast math.
//
// Bounce curves: with `x = 2.75t` every parabola's centre and floor are
// dyadic, so at dyadic `t` every intermediate is exact and those tests expect
// exact results.

import nibe_gpu::math::interpolation::ease_in_f32;

import nibe_gpu::math::interpolation::ease_in_vec2f;

import nibe_gpu::math::interpolation::ease_in_vec3f;

import nibe_gpu::math::interpolation::ease_in_vec4f;

import nibe_gpu::math::interpolation::ease_out_f32;

import nibe_gpu::math::interpolation::ease_out_vec2f;

import nibe_gpu::math::interpolation::ease_out_vec3f;

import nibe_gpu::math::interpolation::ease_out_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_f32;

import nibe_gpu::math::interpolation::ease_in_out_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_vec4f;

import nibe_gpu::math::interpolation::ease_in_back_f32;

import nibe_gpu::math::interpolation::ease_in_back_vec2f;

import nibe_gpu::math::interpolation::ease_in_back_vec3f;

import nibe_gpu::math::interpolation::ease_in_back_vec4f;

import nibe_gpu::math::interpolation::ease_out_back_f32;

import nibe_gpu::math::interpolation::ease_out_back_vec2f;

import nibe_gpu::math::interpolation::ease_out_back_vec3f;

import nibe_gpu::math::interpolation::ease_out_back_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_back_f32;

import nibe_gpu::math::interpolation::ease_in_out_back_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_back_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_back_vec4f;

import nibe_gpu::math::interpolation::ease_in_elastic_f32;

import nibe_gpu::math::interpolation::ease_in_elastic_vec2f;

import nibe_gpu::math::interpolation::ease_in_elastic_vec3f;

import nibe_gpu::math::interpolation::ease_in_elastic_vec4f;

import nibe_gpu::math::interpolation::ease_out_elastic_f32;

import nibe_gpu::math::interpolation::ease_out_elastic_vec2f;

import nibe_gpu::math::interpolation::ease_out_elastic_vec3f;

import nibe_gpu::math::interpolation::ease_out_elastic_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_elastic_f32;

import nibe_gpu::math::interpolation::ease_in_out_elastic_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_elastic_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_elastic_vec4f;

import nibe_gpu::math::interpolation::ease_in_bounce_f32;

import nibe_gpu::math::interpolation::ease_in_bounce_vec2f;

import nibe_gpu::math::interpolation::ease_in_bounce_vec3f;

import nibe_gpu::math::interpolation::ease_in_bounce_vec4f;

import nibe_gpu::math::interpolation::ease_out_bounce_f32;

import nibe_gpu::math::interpolation::ease_out_bounce_vec2f;

import nibe_gpu::math::interpolation::ease_out_bounce_vec3f;

import nibe_gpu::math::interpolation::ease_out_bounce_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_bounce_f32;

import nibe_gpu::math::interpolation::ease_in_out_bounce_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_bounce_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_bounce_vec4f;

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f,
    encode_ordered_vec4f
};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec2f(value: vec2f, expected: vec2f, tolerance: f32) -> bool {
    return within_vec2f(value, expected - vec2f(tolerance), expected + vec2f(tolerance));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec3f(value: vec3f, expected: vec3f, tolerance: f32) -> bool {
    return within_vec3f(value, expected - vec3f(tolerance), expected + vec3f(tolerance));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec4f(value: vec4f, low: vec4f, high: vec4f) -> bool {
    let key = encode_ordered_vec4f(value);
    return all(key >= encode_ordered_vec4f(low)) && all(key <= encode_ordered_vec4f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec4f(value: vec4f, expected: vec4f, tolerance: f32) -> bool {
    return within_vec4f(value, expected - vec4f(tolerance), expected + vec4f(tolerance));
}

const tol = 0.000004;
const elastic_tol = 0.0005;

// Ease in.

@expects(vec4<bool>(true))
fn test_ease_in_f32() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(ease_in_f32(0.0, 2.0), 0.0, tol),
            approx_eq_abs_f32(ease_in_f32(0.25, 2.0), 0.0625, tol),
            approx_eq_abs_f32(ease_in_f32(0.25, 0.5), 0.5, tol),
            approx_eq_abs_f32(ease_in_f32(1.0, 3.0), 1.0, tol),
        );
}

@expects(true)
fn test_ease_in_vec2f() -> bool {
    return approx_eq_abs_vec2f(
            ease_in_vec2f(vec2f(0.25, 0.5), vec2f(2.0, 3.0)),
            vec2f(0.0625, 0.125),
            tol,
        );
}

@expects(true)
fn test_ease_in_vec3f() -> bool {
    return approx_eq_abs_vec3f(
            ease_in_vec3f(vec3f(0.25, 0.5, 0.0), vec3f(0.5, 3.0, 2.0)),
            vec3f(0.5, 0.125, 0.0),
            tol,
        );
}

@expects(true)
fn test_ease_in_vec4f() -> bool {
    return approx_eq_abs_vec4f(
            ease_in_vec4f(vec4f(0.25, 0.5, 0.25, 1.0), vec4f(2.0, 3.0, 0.5, 2.0)),
            vec4f(0.0625, 0.125, 0.5, 1.0),
            tol,
        );
}

// Ease out.

@expects(vec4<bool>(true))
fn test_ease_out_f32() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(ease_out_f32(0.0, 2.0), 0.0, tol),
            approx_eq_abs_f32(ease_out_f32(0.5, 2.0), 0.75, tol),
            approx_eq_abs_f32(ease_out_f32(0.75, 0.5), 0.5, tol),
            approx_eq_abs_f32(ease_out_f32(1.0, 3.0), 1.0, tol),
        );
}

@expects(true)
fn test_ease_out_vec2f() -> bool {
    return approx_eq_abs_vec2f(
            ease_out_vec2f(vec2f(0.5, 0.75), vec2f(2.0, 3.0)),
            vec2f(0.75, 0.984375),
            tol,
        );
}

@expects(true)
fn test_ease_out_vec3f() -> bool {
    return approx_eq_abs_vec3f(
            ease_out_vec3f(vec3f(0.75, 0.75, 1.0), vec3f(0.5, 3.0, 2.0)),
            vec3f(0.5, 0.984375, 1.0),
            tol,
        );
}

@expects(true)
fn test_ease_out_vec4f() -> bool {
    return approx_eq_abs_vec4f(
            ease_out_vec4f(vec4f(0.5, 0.75, 0.75, 0.0), vec4f(2.0, 3.0, 0.5, 2.0)),
            vec4f(0.75, 0.984375, 0.5, 0.0),
            tol,
        );
}

// Ease in-out: both halves, the midpoint, and both ends.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_in_out_f32() -> array<bool, 6> {
    return array<bool, 6>(
            approx_eq_abs_f32(ease_in_out_f32(0.0, 2.0), 0.0, tol),
            approx_eq_abs_f32(ease_in_out_f32(0.25, 2.0), 0.125, tol),
            approx_eq_abs_f32(ease_in_out_f32(0.5, 2.0), 0.5, tol),
            approx_eq_abs_f32(ease_in_out_f32(0.75, 2.0), 0.875, tol),
            approx_eq_abs_f32(ease_in_out_f32(1.0, 2.0), 1.0, tol),
            approx_eq_abs_f32(ease_in_out_f32(0.875, 3.0), 0.9921875, tol),
        );
}

@expects(true)
fn test_ease_in_out_vec2f() -> bool {
    return approx_eq_abs_vec2f(
            ease_in_out_vec2f(vec2f(0.25, 0.875), vec2f(2.0, 3.0)),
            vec2f(0.125, 0.9921875),
            tol,
        );
}

@expects(true)
fn test_ease_in_out_vec3f() -> bool {
    return approx_eq_abs_vec3f(
            ease_in_out_vec3f(vec3f(0.125, 0.75, 0.25), vec3f(0.5, 2.0, 3.0)),
            vec3f(0.25, 0.875, 0.0625),
            tol,
        );
}

@expects(true)
fn test_ease_in_out_vec4f() -> bool {
    return approx_eq_abs_vec4f(
            ease_in_out_vec4f(vec4f(0.125, 0.75, 0.25, 0.875), vec4f(0.5, 2.0, 3.0, 0.5)),
            vec4f(0.25, 0.875, 0.0625, 0.75),
            tol,
        );
}

// Progress outside [0, 1] is clamped, so it gives the value at the nearer end.
// At `t = 0` and `t = 1` the base of `pow` is 0 or 1, so the tolerance above
// still applies. Without the clamp several of these are NaN, so they are
// compared directly, as in the fused-arithmetic tests below.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_power_curves_clamp_f32() -> array<bool, 6> {
    return array<bool, 6>(
            abs(ease_in_f32(-0.5, 2.0)) <= tol,
            abs(ease_in_f32(1.5, 2.0) - 1.0) <= tol,
            abs(ease_out_f32(-0.5, 2.0)) <= tol,
            abs(ease_out_f32(1.5, 2.0) - 1.0) <= tol,
            abs(ease_in_out_f32(-0.5, 2.0)) <= tol,
            abs(ease_in_out_f32(1.5, 2.0) - 1.0) <= tol,
        );
}

@expects(true)
fn test_power_curves_clamp_vec2f() -> bool {
    return approx_eq_abs_vec2f(
            ease_out_vec2f(vec2f(-1.0, 2.0), vec2f(2.0, 3.0)),
            vec2f(0.0, 1.0),
            tol,
        );
}

// Shape of the power curves, checked against literal bounds. For powers above
// 1, ease in is below 0.5 at the midpoint and ease out above it; ease in-out
// is below `t` before the midpoint and above it after. The closest result to
// its bound here is `ease_in_out_f32(0.4, 1.5)`, about 0.358 against 0.4, far
// beyond the tolerance above.

@expects(vec3<bool>(true))
fn test_ease_in_below_half_at_midpoint_f32() -> vec3<bool> {
    return vec3(
            ease_in_f32(0.5, 1.5) < 0.5,
            ease_in_f32(0.5, 2.0) < 0.5,
            ease_in_f32(0.5, 4.0) < 0.5,
        );
}

@expects(vec3<bool>(true))
fn test_ease_out_above_half_at_midpoint_f32() -> vec3<bool> {
    return vec3(
            ease_out_f32(0.5, 1.5) > 0.5,
            ease_out_f32(0.5, 2.0) > 0.5,
            ease_out_f32(0.5, 4.0) > 0.5,
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_ease_in_out_against_t_f32() -> array<bool, 8> {
    return array<bool, 8>(
            ease_in_out_f32(0.1, 1.5) < 0.1,
            ease_in_out_f32(0.2, 2.0) < 0.2,
            ease_in_out_f32(0.3, 3.0) < 0.3,
            ease_in_out_f32(0.4, 1.5) < 0.4,
            ease_in_out_f32(0.6, 1.5) > 0.6,
            ease_in_out_f32(0.7, 3.0) > 0.7,
            ease_in_out_f32(0.8, 2.0) > 0.8,
            ease_in_out_f32(0.9, 1.5) > 0.9,
        );
}

// Each curve rises strictly over the samples 0, 0.1, ..., 1. The smallest step
// between neighbouring samples, about 0.001 for `ease_in` at power 3 between 0
// and 0.1, is far larger than the rounding error.

fn ease_in_increasing(power: f32) -> bool {
    var ok = true;
    for(var i = 1u; i <= 10u; i++) {
        ok = ok && ease_in_f32(f32(i) * 0.1, power) > ease_in_f32(f32(i - 1u) * 0.1, power);
    }
    return ok;
}

fn ease_out_increasing(power: f32) -> bool {
    var ok = true;
    for(var i = 1u; i <= 10u; i++) {
        ok = ok && ease_out_f32(f32(i) * 0.1, power) > ease_out_f32(f32(i - 1u) * 0.1, power);
    }
    return ok;
}

fn ease_in_out_increasing(power: f32) -> bool {
    var ok = true;
    for(var i = 1u; i <= 10u; i++) {
        ok = ok && ease_in_out_f32(f32(i) * 0.1, power) > ease_in_out_f32(f32(i - 1u) * 0.1, power);
    }
    return ok;
}

@expects(vec3<bool>(true))
fn test_ease_in_increasing_f32() -> vec3<bool> {
    return vec3(ease_in_increasing(0.5), ease_in_increasing(2.0), ease_in_increasing(3.0));
}

@expects(vec3<bool>(true))
fn test_ease_out_increasing_f32() -> vec3<bool> {
    return vec3(ease_out_increasing(0.5), ease_out_increasing(2.0), ease_out_increasing(3.0));
}

@expects(vec3<bool>(true))
fn test_ease_in_out_increasing_f32() -> vec3<bool> {
    return vec3(
            ease_in_out_increasing(0.5),
            ease_in_out_increasing(2.0),
            ease_in_out_increasing(3.0),
        );
}

// Fused arithmetic at the ends of the range. `f32(10u) * 0.1` rounds to exactly
// 1, but on Metal, in a loop that starts at 10, the multiply is fused with a
// following `1 - ...`, which then evaluates to about -1.5e-8:
// - `ease_out` and `ease_in_out` at `t = f32(10u) * 0.1` fuse it with their own
//   `1 - t`;
// - `ease_in` and `ease_in_out` at `t = 1.0 - f32(10u) * 0.1` receive a `t` of
//   about -1.5e-8 from the caller.
// Each curve must still give a finite value close to the nearer endpoint. Each
// test makes a single call and compares directly: a second call or a comparison
// helper changed the generated code enough to hide the failure. Without the
// clamp, all but `test_ease_in_out_fused_one_f32` fail on Metal; that case has
// not been seen to fuse there, but is kept for other compilers.

@expects(true)
fn test_ease_in_fused_zero_f32() -> bool {
    var r = 1.0;
    for(var i = 10u; i <= 10u; i++) {
        let t = 1.0 - f32(i) * 0.1;
        r = ease_in_f32(t, 0.5);
    }
    return abs(r) <= tol;
}

@expects(true)
fn test_ease_in_out_fused_zero_f32() -> bool {
    var r = 1.0;
    for(var i = 10u; i <= 10u; i++) {
        let t = 1.0 - f32(i) * 0.1;
        r = ease_in_out_f32(t, 0.5);
    }
    return abs(r) <= tol;
}

@expects(true)
fn test_ease_out_fused_one_f32() -> bool {
    var r = 0.0;
    for(var i = 10u; i <= 10u; i++) {
        let t = f32(i) * 0.1;
        r = ease_out_f32(t, 0.5);
    }
    return abs(r - 1.0) <= tol;
}

@expects(true)
fn test_ease_in_out_fused_one_f32() -> bool {
    var r = 0.0;
    for(var i = 10u; i <= 10u; i++) {
        let t = f32(i) * 0.1;
        r = ease_in_out_f32(t, 0.5);
    }
    return abs(r - 1.0) <= tol;
}

// Ease in with overshoot: overshoot 2 dips to -0.125 at t = 0.5; overshoot 0
// is the plain cubic; t = 2 shows the curve does not clamp.

@expects(vec4f(-0.125, 0.015625, 0.28125, 16.0))
fn test_ease_in_back_f32() -> vec4f {
    return vec4f(
            ease_in_back_f32(0.5, 2.0),
            ease_in_back_f32(0.25, 0.0),
            ease_in_back_f32(0.75, 1.0),
            ease_in_back_f32(2.0, 2.0),
        );
}

// The ends are exact even for an overshoot with no short binary expansion.
@expects(vec2f(0.0, 1.0))
fn test_ease_in_back_ends_f32() -> vec2f {
    return vec2f(ease_in_back_f32(0.0, 1.70158), ease_in_back_f32(1.0, 1.70158));
}

@expects(vec2f(-0.125, 0.28125))
fn test_ease_in_back_vec2f() -> vec2f {
    return ease_in_back_vec2f(vec2f(0.5, 0.75), vec2f(2.0, 1.0));
}

@expects(vec3f(0.015625, -0.125, 1.0))
fn test_ease_in_back_vec3f() -> vec3f {
    return ease_in_back_vec3f(vec3f(0.25, 0.5, 1.0), vec3f(0.0, 2.0, 1.70158));
}

@expects(vec4f(0.28125, 0.015625, -0.125, 0.0))
fn test_ease_in_back_vec4f() -> vec4f {
    return ease_in_back_vec4f(vec4f(0.75, 0.25, 0.5, 0.0), vec4f(1.0, 0.0, 2.0, 1.70158));
}

// Ease out with overshoot: overshoot 2 peaks past 1 at t = 0.5; overshoot 0 is
// the plain cubic `1 - (1 - t)^3`; t = -1 shows the curve does not clamp.

@expects(vec4f(1.125, 0.578125, 1.03125, -15.0))
fn test_ease_out_back_f32() -> vec4f {
    return vec4f(
            ease_out_back_f32(0.5, 2.0),
            ease_out_back_f32(0.25, 0.0),
            ease_out_back_f32(0.75, 1.0),
            ease_out_back_f32(-1.0, 2.0),
        );
}

// The ends are exact even for an overshoot with no short binary expansion.
@expects(vec2f(0.0, 1.0))
fn test_ease_out_back_ends_f32() -> vec2f {
    return vec2f(ease_out_back_f32(0.0, 1.70158), ease_out_back_f32(1.0, 1.70158));
}

@expects(vec2f(1.125, 1.03125))
fn test_ease_out_back_vec2f() -> vec2f {
    return ease_out_back_vec2f(vec2f(0.5, 0.75), vec2f(2.0, 1.0));
}

@expects(vec3f(0.578125, 1.125, 0.0))
fn test_ease_out_back_vec3f() -> vec3f {
    return ease_out_back_vec3f(vec3f(0.25, 0.5, 0.0), vec3f(0.0, 2.0, 1.70158));
}

@expects(vec4f(1.03125, 0.578125, 1.125, 1.0))
fn test_ease_out_back_vec4f() -> vec4f {
    return ease_out_back_vec4f(vec4f(0.75, 0.25, 0.5, 1.0), vec4f(1.0, 0.0, 2.0, 1.70158));
}

// Ease in-out with overshoot: overshoot 2 dips to -0.0625 at t = 0.25 and
// peaks at 1.0625 at t = 0.75, half the swing of `ease_in_back`; overshoot 0
// gives the plain cubic halves; t = -0.5 and t = 1.5 show the curve does not
// clamp.

@expects(array<f32, 8>(-0.0625, 1.0625, 0.0078125, 0.9921875, 0.140625, 0.859375, -2.5, 3.5))
fn test_ease_in_out_back_f32() -> array<f32, 8> {
    return array<f32, 8>(
            ease_in_out_back_f32(0.25, 2.0),
            ease_in_out_back_f32(0.75, 2.0),
            ease_in_out_back_f32(0.125, 0.0),
            ease_in_out_back_f32(0.875, 0.0),
            ease_in_out_back_f32(0.375, 1.0),
            ease_in_out_back_f32(0.625, 1.0),
            ease_in_out_back_f32(-0.5, 2.0),
            ease_in_out_back_f32(1.5, 2.0),
        );
}

// The ends and the midpoint are exact even for an overshoot with no short
// binary expansion.
@expects(vec3f(0.0, 0.5, 1.0))
fn test_ease_in_out_back_ends_f32() -> vec3f {
    return vec3f(
            ease_in_out_back_f32(0.0, 2.5949095),
            ease_in_out_back_f32(0.5, 2.5949095),
            ease_in_out_back_f32(1.0, 2.5949095),
        );
}

// Penner's convention, `1.70158 * 1.525`, dips to about -0.1 near t = 0.24.
// At t = 0.25 the closed form `0.125 * (0.5 - 0.5 * overshoot)` gives
// -0.0996818; rounding the overshoot to `f32` and the few products add well
// under 1e-6.
@expects(vec2<bool>(true))
fn test_ease_in_out_back_penner_overshoot_f32() -> vec2<bool> {
    return vec2(
            near(ease_in_out_back_f32(0.25, 2.5949095), -0.0996818, 0.000001),
            near(ease_in_out_back_f32(0.75, 2.5949095), 1.0996818, 0.000001),
        );
}

@expects(vec2f(-0.0625, 0.859375))
fn test_ease_in_out_back_vec2f() -> vec2f {
    return ease_in_out_back_vec2f(vec2f(0.25, 0.625), vec2f(2.0, 1.0));
}

@expects(vec3f(0.0078125, 1.0625, 0.5))
fn test_ease_in_out_back_vec3f() -> vec3f {
    return ease_in_out_back_vec3f(vec3f(0.125, 0.75, 0.5), vec3f(0.0, 2.0, 2.5949095));
}

@expects(vec4f(3.5, 0.140625, 0.9921875, 1.0))
fn test_ease_in_out_back_vec4f() -> vec4f {
    return ease_in_out_back_vec4f(vec4f(1.5, 0.375, 0.875, 1.0), vec4f(2.0, 1.0, 0.0, 2.5949095));
}

// Ease in elastic: small swings around 0 early, the deepest swing near the
// end, and a sample just below 1 that the `sin(13π t)` form gets wrong.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_in_elastic_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_elastic_f32(0.125), 0.0012904, elastic_tol),
            near(ease_in_elastic_f32(0.25), -0.0051038, elastic_tol),
            near(ease_in_elastic_f32(0.5), -0.0220971, elastic_tol),
            near(ease_in_elastic_f32(0.75), 0.0676495, elastic_tol),
            near(ease_in_elastic_f32(0.84375), -0.3381561, elastic_tol),
            near(ease_in_elastic_f32(0.96875), 0.6467790, elastic_tol),
        );
}

@expects(true)
fn test_ease_in_elastic_vec2f() -> bool {
    return near_vec2f(
            ease_in_elastic_vec2f(vec2f(0.5, 0.96875)),
            vec2f(-0.0220971, 0.6467790),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_in_elastic_vec3f() -> bool {
    return near_vec3f(
            ease_in_elastic_vec3f(vec3f(0.84375, 0.25, 0.75)),
            vec3f(-0.3381561, -0.0051038, 0.0676495),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_in_elastic_vec4f() -> bool {
    return near_vec4f(
            ease_in_elastic_vec4f(vec4f(0.75, 0.96875, 0.5, 0.84375)),
            vec4f(0.0676495, 0.6467790, -0.0220971, -0.3381561),
            elastic_tol,
        );
}

// Ease out elastic: a fast rise, the largest swing past 1 early, then
// shrinking swings around 1.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_out_elastic_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_out_elastic_f32(0.03125), 0.3532210, elastic_tol),
            near(ease_out_elastic_f32(0.125), 1.3495899, elastic_tol),
            near(ease_out_elastic_f32(0.25), 0.9323505, elastic_tol),
            near(ease_out_elastic_f32(0.5), 1.0220971, elastic_tol),
            near(ease_out_elastic_f32(0.75), 1.0051038, elastic_tol),
            near(ease_out_elastic_f32(0.9375), 0.9985588, elastic_tol),
        );
}

@expects(true)
fn test_ease_out_elastic_vec2f() -> bool {
    return near_vec2f(
            ease_out_elastic_vec2f(vec2f(0.125, 0.03125)),
            vec2f(1.3495899, 0.3532210),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_out_elastic_vec3f() -> bool {
    return near_vec3f(
            ease_out_elastic_vec3f(vec3f(0.25, 0.5, 0.125)),
            vec3f(0.9323505, 1.0220971, 1.3495899),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_out_elastic_vec4f() -> bool {
    return near_vec4f(
            ease_out_elastic_vec4f(vec4f(0.9375, 0.03125, 0.75, 0.25)),
            vec4f(0.9985588, 0.3532210, 1.0051038, 0.9323505),
            elastic_tol,
        );
}

// Ease in-out elastic: samples in both halves, including the deepest swing of
// the first half and its mirror image in the second.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_in_out_elastic_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_out_elastic_f32(0.25), -0.0110485, elastic_tol),
            near(ease_in_out_elastic_f32(0.375), 0.0338248, elastic_tol),
            near(ease_in_out_elastic_f32(0.4375), -0.1747950, elastic_tol),
            near(ease_in_out_elastic_f32(0.5625), 1.1747950, elastic_tol),
            near(ease_in_out_elastic_f32(0.625), 0.9661752, elastic_tol),
            near(ease_in_out_elastic_f32(0.875), 1.0025519, elastic_tol),
        );
}

@expects(true)
fn test_ease_in_out_elastic_vec2f() -> bool {
    return near_vec2f(
            ease_in_out_elastic_vec2f(vec2f(0.4375, 0.75)),
            vec2f(-0.1747950, 1.0110485),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_in_out_elastic_vec3f() -> bool {
    return near_vec3f(
            ease_in_out_elastic_vec3f(vec3f(0.125, 0.625, 0.5625)),
            vec3f(-0.0025519, 0.9661752, 1.1747950),
            elastic_tol,
        );
}

@expects(true)
fn test_ease_in_out_elastic_vec4f() -> bool {
    return near_vec4f(
            ease_in_out_elastic_vec4f(vec4f(0.875, 0.25, 0.375, 0.4375)),
            vec4f(1.0025519, -0.0110485, 0.0338248, -0.1747950),
            elastic_tol,
        );
}

// The elastic ends and midpoint are exact, and progress outside [0, 1] is
// clamped to the nearer end.

@expects(array<f32, 7>(0.0, 1.0, 0.0, 1.0, 0.0, 0.5, 1.0))
fn test_elastic_ends_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_elastic_f32(0.0),
            ease_in_elastic_f32(1.0),
            ease_out_elastic_f32(0.0),
            ease_out_elastic_f32(1.0),
            ease_in_out_elastic_f32(0.0),
            ease_in_out_elastic_f32(0.5),
            ease_in_out_elastic_f32(1.0),
        );
}

@expects(array<f32, 6>(0.0, 1.0, 0.0, 1.0, 0.0, 1.0))
fn test_elastic_clamp_f32() -> array<f32, 6> {
    return array<f32, 6>(
            ease_in_elastic_f32(-0.5),
            ease_in_elastic_f32(1.5),
            ease_out_elastic_f32(-0.5),
            ease_out_elastic_f32(1.5),
            ease_in_out_elastic_f32(-0.5),
            ease_in_out_elastic_f32(1.5),
        );
}

@expects(vec4f(0.0, 1.0, 1.0, 0.0))
fn test_elastic_ends_vec4f() -> vec4f {
    return ease_out_elastic_vec4f(vec4f(0.0, 1.0, 2.0, -1.0));
}

// Samples just inside each end, against the closed forms, so the curve must
// approach the pinned ends itself. A form that reached `0` or `1` only through
// the pinning, with a jump larger than the tolerance, would fail here.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_elastic_near_ends_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_elastic_f32(0.0009765625), 0.0000196, elastic_tol),
            near(ease_in_elastic_f32(0.03125), 0.0007224, elastic_tol),
            near(ease_in_elastic_f32(0.9990234375), 0.9930564, elastic_tol),
            near(ease_out_elastic_f32(0.0009765625), 0.0069436, elastic_tol),
            near(ease_out_elastic_f32(0.96875), 0.9992776, elastic_tol),
            near(ease_out_elastic_f32(0.9990234375), 0.9999804, elastic_tol),
        );
}

// Ease out bounce: samples on both sides of each break, at x = 1, 2 and 2.5
// (t = 4/11, 8/11 and 10/11), so each of the four parabolas is used.

@expects(
    array<f32, 8>(
        0.47265625,
        0.9766998291015625,
        0.9697265625,
        0.97711181640625,
        0.97265625,
        0.9619140625,
        0.99615478515625,
        0.986572265625,
    ),
)
fn test_ease_out_bounce_f32() -> array<f32, 8> {
    return array<f32, 8>(
            ease_out_bounce_f32(0.25),
            ease_out_bounce_f32(0.359375),
            ease_out_bounce_f32(0.375),
            ease_out_bounce_f32(0.71875),
            ease_out_bounce_f32(0.75),
            ease_out_bounce_f32(0.875),
            ease_out_bounce_f32(0.90625),
            ease_out_bounce_f32(0.9375),
        );
}

@expects(vec2f(0.765625, 0.9697265625))
fn test_ease_out_bounce_vec2f() -> vec2f {
    return ease_out_bounce_vec2f(vec2f(0.5, 0.375));
}

@expects(vec3f(0.97265625, 0.47265625, 0.986572265625))
fn test_ease_out_bounce_vec3f() -> vec3f {
    return ease_out_bounce_vec3f(vec3f(0.75, 0.25, 0.9375));
}

@expects(vec4f(0.99615478515625, 0.97711181640625, 0.9619140625, 0.9766998291015625))
fn test_ease_out_bounce_vec4f() -> vec4f {
    return ease_out_bounce_vec4f(vec4f(0.90625, 0.71875, 0.875, 0.359375));
}

// Ease in bounce: samples in each of the three small bounces and the final
// rise.

@expects(
    array<f32, 6>(
        0.013427734375,
        0.0380859375,
        0.02734375,
        0.0302734375,
        0.52734375,
        0.970458984375,
    ),
)
fn test_ease_in_bounce_f32() -> array<f32, 6> {
    return array<f32, 6>(
            ease_in_bounce_f32(0.0625),
            ease_in_bounce_f32(0.125),
            ease_in_bounce_f32(0.25),
            ease_in_bounce_f32(0.625),
            ease_in_bounce_f32(0.75),
            ease_in_bounce_f32(0.9375),
        );
}

@expects(vec2f(0.234375, 0.02288818359375))
fn test_ease_in_bounce_vec2f() -> vec2f {
    return ease_in_bounce_vec2f(vec2f(0.5, 0.28125));
}

@expects(vec3f(0.0380859375, 0.970458984375, 0.013427734375))
fn test_ease_in_bounce_vec3f() -> vec3f {
    return ease_in_bounce_vec3f(vec3f(0.125, 0.9375, 0.0625));
}

@expects(vec4f(0.52734375, 0.0302734375, 0.02734375, 0.234375))
fn test_ease_in_bounce_vec4f() -> vec4f {
    return ease_in_bounce_vec4f(vec4f(0.75, 0.625, 0.25, 0.5));
}

// Ease in-out bounce: samples in both halves.

@expects(array<f32, 6>(0.013671875, 0.1171875, 0.263671875, 0.736328125, 0.8828125, 0.986328125))
fn test_ease_in_out_bounce_f32() -> array<f32, 6> {
    return array<f32, 6>(
            ease_in_out_bounce_f32(0.125),
            ease_in_out_bounce_f32(0.25),
            ease_in_out_bounce_f32(0.375),
            ease_in_out_bounce_f32(0.625),
            ease_in_out_bounce_f32(0.75),
            ease_in_out_bounce_f32(0.875),
        );
}

@expects(vec2f(0.1171875, 0.986328125))
fn test_ease_in_out_bounce_vec2f() -> vec2f {
    return ease_in_out_bounce_vec2f(vec2f(0.25, 0.875));
}

@expects(vec3f(0.736328125, 0.013671875, 0.8828125))
fn test_ease_in_out_bounce_vec3f() -> vec3f {
    return ease_in_out_bounce_vec3f(vec3f(0.625, 0.125, 0.75));
}

@expects(vec4f(0.263671875, 0.8828125, 0.1171875, 0.736328125))
fn test_ease_in_out_bounce_vec4f() -> vec4f {
    return ease_in_out_bounce_vec4f(vec4f(0.375, 0.75, 0.25, 0.625));
}

// The bounce ends and midpoint are exact, and progress outside [0, 1] is
// clamped to the nearer end.

@expects(array<f32, 7>(0.0, 1.0, 0.0, 1.0, 0.0, 0.5, 1.0))
fn test_bounce_ends_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_bounce_f32(0.0),
            ease_in_bounce_f32(1.0),
            ease_out_bounce_f32(0.0),
            ease_out_bounce_f32(1.0),
            ease_in_out_bounce_f32(0.0),
            ease_in_out_bounce_f32(0.5),
            ease_in_out_bounce_f32(1.0),
        );
}

@expects(array<f32, 6>(0.0, 1.0, 0.0, 1.0, 0.0, 1.0))
fn test_bounce_clamp_f32() -> array<f32, 6> {
    return array<f32, 6>(
            ease_in_bounce_f32(-0.5),
            ease_in_bounce_f32(1.5),
            ease_out_bounce_f32(-0.5),
            ease_out_bounce_f32(1.5),
            ease_in_out_bounce_f32(-0.5),
            ease_in_out_bounce_f32(1.5),
        );
}

@expects(vec4f(0.0, 1.0, 0.0, 1.0))
fn test_bounce_clamp_vec4f() -> vec4f {
    return ease_in_out_bounce_vec4f(vec4f(-1.0, 2.0, -0.25, 1.25));
}

// Bounce shape: over the samples 0, 1/64, ..., 1, `ease_out_bounce` never
// exceeds 1, `ease_in_bounce` never drops below 0, and `ease_in_out_bounce`
// stays in [0, 1]. Every sample is dyadic, so every intermediate is exact.

@expects(vec3<bool>(true))
fn test_bounce_bounds_f32() -> vec3<bool> {
    var out_ok = true;
    var in_ok = true;
    var in_out_ok = true;
    for(var i = 0u; i <= 64u; i++) {
        let t = f32(i) / 64.0;
        out_ok = out_ok && ease_out_bounce_f32(t) <= 1.0;
        in_ok = in_ok && ease_in_bounce_f32(t) >= 0.0;
        let r = ease_in_out_bounce_f32(t);
        in_out_ok = in_out_ok && r >= 0.0 && r <= 1.0;
    }
    return vec3(out_ok, in_ok, in_out_ok);
}

// `ease_out_bounce` touches 1 at t = 4/11, 8/11 and 10/11. Those `t` round in
// `f32`, and `2.75t` rounds again, so `x` is off its break by at most about
// 2.4e-7. The parabolas' slopes there are at most 2 in `x`, and the final sum
// rounds by at most 6e-8, so the result is within 6e-7 of 1.
@expects(vec3<bool>(true))
fn test_ease_out_bounce_touches_one_f32() -> vec3<bool> {
    return vec3(
            near(ease_out_bounce_f32(4.0 / 11.0), 1.0, 0.0000006),
            near(ease_out_bounce_f32(8.0 / 11.0), 1.0, 0.0000006),
            near(ease_out_bounce_f32(10.0 / 11.0), 1.0, 0.0000006),
        );
}
