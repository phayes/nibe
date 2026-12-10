// Generated from src/shaders/math/easing_exponential.test.wesl.j2. Do not edit.
// Exponential easing curves. Expected values are the closed forms
// `(2^(10t) - 1) / 1023`, `1 - (2^(10(1 - t)) - 1) / 1023` and the two halves
// of the in-out curve, evaluated in double precision and rounded to 9
// decimals.
//
// Tolerance: the curves call `exp2` with an argument `x` in [-10, 0]. WGSL
// bounds its error to `3 + 2|x|` ULP of a result `2^x`, which is largest in
// absolute terms near `x = 0`: 3 ULP of 1, about 3.6e-7. Rounding `10t` shifts
// the argument by at most about 5e-7, which changes a result near 1 by at most
// 3.5e-7. The subtraction, the division and the in-out mirroring add about
// 4e-7. A tolerance of 1.5e-6 covers all of this.
//
// Penner's unscaled curves, `2^(10t - 10)` and `1 - 2^(-10t)`, differ from these
// by `(1 - 2^(10t - 10)) / 1023` or `2^(-10t) / 1023`, so each scalar test has
// at least two samples where they are off by more than 2.5e-4, far beyond the
// tolerance.

import nibe_gpu::math::interpolation::ease_in_exponential_f32;

import nibe_gpu::math::interpolation::ease_in_exponential_vec2f;

import nibe_gpu::math::interpolation::ease_in_exponential_vec3f;

import nibe_gpu::math::interpolation::ease_in_exponential_vec4f;

import nibe_gpu::math::interpolation::ease_out_exponential_f32;

import nibe_gpu::math::interpolation::ease_out_exponential_vec2f;

import nibe_gpu::math::interpolation::ease_out_exponential_vec3f;

import nibe_gpu::math::interpolation::ease_out_exponential_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_exponential_f32;

import nibe_gpu::math::interpolation::ease_in_out_exponential_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_exponential_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_exponential_vec4f;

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

const tol = 0.0000015;

// Ease in: slow at first, about 0.5 at t = 0.9.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_in_exponential_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_exponential_f32(0.1), 0.000977517, tol),
            near(ease_in_exponential_f32(0.25), 0.004552155, tol),
            near(ease_in_exponential_f32(0.5), 0.030303030, tol),
            near(ease_in_exponential_f32(0.75), 0.175971980, tol),
            near(ease_in_exponential_f32(0.8), 0.249266862, tol),
            near(ease_in_exponential_f32(0.9), 0.499511241, tol),
        );
}

@expects(true)
fn test_ease_in_exponential_vec2f() -> bool {
    return near_vec2f(
            ease_in_exponential_vec2f(vec2f(0.5, 0.9)),
            vec2f(0.030303030, 0.499511241),
            tol,
        );
}

@expects(true)
fn test_ease_in_exponential_vec3f() -> bool {
    return near_vec3f(
            ease_in_exponential_vec3f(vec3f(0.8, 0.1, 0.25)),
            vec3f(0.249266862, 0.000977517, 0.004552155),
            tol,
        );
}

@expects(true)
fn test_ease_in_exponential_vec4f() -> bool {
    return near_vec4f(
            ease_in_exponential_vec4f(vec4f(0.75, 0.9, 0.5, 0.1)),
            vec4f(0.175971980, 0.499511241, 0.030303030, 0.000977517),
            tol,
        );
}

// Ease out: about 0.5 at t = 0.1, then settling slowly.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_out_exponential_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_out_exponential_f32(0.03125), 0.194945210, tol),
            near(ease_out_exponential_f32(0.1), 0.500488759, tol),
            near(ease_out_exponential_f32(0.25), 0.824028020, tol),
            near(ease_out_exponential_f32(0.5), 0.969696970, tol),
            near(ease_out_exponential_f32(0.75), 0.995447845, tol),
            near(ease_out_exponential_f32(0.9), 0.999022483, tol),
        );
}

@expects(true)
fn test_ease_out_exponential_vec2f() -> bool {
    return near_vec2f(
            ease_out_exponential_vec2f(vec2f(0.1, 0.5)),
            vec2f(0.500488759, 0.969696970),
            tol,
        );
}

@expects(true)
fn test_ease_out_exponential_vec3f() -> bool {
    return near_vec3f(
            ease_out_exponential_vec3f(vec3f(0.25, 0.9, 0.03125)),
            vec3f(0.824028020, 0.999022483, 0.194945210),
            tol,
        );
}

@expects(true)
fn test_ease_out_exponential_vec4f() -> bool {
    return near_vec4f(
            ease_out_exponential_vec4f(vec4f(0.5, 0.75, 0.1, 0.25)),
            vec4f(0.969696970, 0.995447845, 0.500488759, 0.824028020),
            tol,
        );
}

// Ease in-out: samples in both halves.

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_ease_in_out_exponential_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_out_exponential_f32(0.25), 0.015151515, tol),
            near(ease_in_out_exponential_f32(0.375), 0.087985990, tol),
            near(ease_in_out_exponential_f32(0.45), 0.249755621, tol),
            near(ease_in_out_exponential_f32(0.625), 0.912014010, tol),
            near(ease_in_out_exponential_f32(0.75), 0.984848485, tol),
            near(ease_in_out_exponential_f32(0.875), 0.997723923, tol),
        );
}

@expects(true)
fn test_ease_in_out_exponential_vec2f() -> bool {
    return near_vec2f(
            ease_in_out_exponential_vec2f(vec2f(0.45, 0.875)),
            vec2f(0.249755621, 0.997723923),
            tol,
        );
}

@expects(true)
fn test_ease_in_out_exponential_vec3f() -> bool {
    return near_vec3f(
            ease_in_out_exponential_vec3f(vec3f(0.625, 0.125, 0.375)),
            vec3f(0.912014010, 0.002276077, 0.087985990),
            tol,
        );
}

@expects(true)
fn test_ease_in_out_exponential_vec4f() -> bool {
    return near_vec4f(
            ease_in_out_exponential_vec4f(vec4f(0.75, 0.25, 0.875, 0.45)),
            vec4f(0.984848485, 0.015151515, 0.997723923, 0.249755621),
            tol,
        );
}

// The ends and the in-out midpoint are exact, and progress outside [0, 1] is
// clamped to the nearer end.

@expects(array<f32, 7>(0.0, 1.0, 0.0, 1.0, 0.0, 0.5, 1.0))
fn test_exponential_ends_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_exponential_f32(0.0),
            ease_in_exponential_f32(1.0),
            ease_out_exponential_f32(0.0),
            ease_out_exponential_f32(1.0),
            ease_in_out_exponential_f32(0.0),
            ease_in_out_exponential_f32(0.5),
            ease_in_out_exponential_f32(1.0),
        );
}

@expects(array<f32, 6>(0.0, 1.0, 0.0, 1.0, 0.0, 1.0))
fn test_exponential_clamp_f32() -> array<f32, 6> {
    return array<f32, 6>(
            ease_in_exponential_f32(-0.5),
            ease_in_exponential_f32(1.5),
            ease_out_exponential_f32(-0.5),
            ease_out_exponential_f32(1.5),
            ease_in_out_exponential_f32(-0.5),
            ease_in_out_exponential_f32(1.5),
        );
}

@expects(vec4f(0.0, 1.0, 1.0, 0.0))
fn test_exponential_ends_vec4f() -> vec4f {
    return ease_out_exponential_vec4f(vec4f(0.0, 1.0, 2.0, -1.0));
}

// Samples just inside each end, against the closed forms, so the curve must
// approach the pinned ends itself. Penner's unscaled form, which jumps by
// about 0.001 at one end, is off by at least 6.5e-6 at every sample here.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_exponential_near_ends_f32() -> array<bool, 6> {
    return array<bool, 6>(
            near(ease_in_exponential_f32(0.0009765625), 0.000006639, tol),
            near(ease_in_exponential_f32(0.9990234375), 0.993247248, tol),
            near(ease_out_exponential_f32(0.9990234375), 0.999993361, tol),
            near(ease_out_exponential_f32(0.0009765625), 0.006752752, tol),
            near(ease_in_out_exponential_f32(0.00048828125), 0.000003320, tol),
            near(ease_in_out_exponential_f32(0.99951171875), 0.999996680, tol),
        );
}

// Shape: over the samples 0, 1/2048, ..., 1, each curve stays in [0, 1] and
// never decreases. Every sample is exact in `f32`, and the grid includes both
// ends, the in-out midpoint and its neighbours on either side. The smallest
// step between neighbouring samples, about 3.3e-6 at the slow end of
// `ease_in_exponential` and `ease_out_exponential`, is far larger than the
// rounding error there, which is under 4e-7.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_exponential_bounds_and_order_f32() -> array<bool, 6> {
    var in_range = true;
    var out_range = true;
    var in_out_range = true;
    var in_order = true;
    var out_order = true;
    var in_out_order = true;
    var in_prev = 0.0;
    var out_prev = 0.0;
    var in_out_prev = 0.0;
    for(var i = 0u; i <= 2048u; i++) {
        let t = f32(i) / 2048.0;
        let a = ease_in_exponential_f32(t);
        let b = ease_out_exponential_f32(t);
        let c = ease_in_out_exponential_f32(t);
        in_range = in_range && a >= 0.0 && a <= 1.0;
        out_range = out_range && b >= 0.0 && b <= 1.0;
        in_out_range = in_out_range && c >= 0.0 && c <= 1.0;
        in_order = in_order && a >= in_prev;
        out_order = out_order && b >= out_prev;
        in_out_order = in_out_order && c >= in_out_prev;
        in_prev = a;
        out_prev = b;
        in_out_prev = c;
    }
    return array<bool, 6>(in_range, out_range, in_out_range, in_order, out_order, in_out_order);
}

// The in-out curve one `f32` step either side of the midpoint, where its
// halves meet: the lower half stays at or below 0.5 and the upper half at or
// above it, so the curve can't fall back as it crosses.
@expects(vec3<bool>(true))
fn test_ease_in_out_exponential_midpoint_order_f32() -> vec3<bool> {
    let below = ease_in_out_exponential_f32(0.49999997);
    let at = ease_in_out_exponential_f32(0.5);
    let above = ease_in_out_exponential_f32(0.50000006);
    return vec3(below <= at, at == 0.5, above >= at);
}
