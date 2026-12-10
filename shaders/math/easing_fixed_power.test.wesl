// Generated from src/shaders/math/easing_fixed_power.test.wesl.j2. Do not edit.
// Fixed-power easing curves. Every sample is dyadic with few significant bits,
// so every product, `1 - t` and `1 - half` is exact in `f32`, and the tests
// expect exact results. The expected values are `t^p`, `1 - (1 - t)^p` and the
// two halves of the in-out curve, worked out by hand.
//
// The samples are 0, 0.25, 0.5, 0.75 and 1, then -0.5 and 1.5, which show that
// the curves do not clamp. Vector tests use the same samples in a different
// order in each component.

import nibe_gpu::math::interpolation::ease_in_cubic_f32;

import nibe_gpu::math::interpolation::ease_in_cubic_vec2f;

import nibe_gpu::math::interpolation::ease_in_cubic_vec3f;

import nibe_gpu::math::interpolation::ease_in_cubic_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_cubic_f32;

import nibe_gpu::math::interpolation::ease_in_out_cubic_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_cubic_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_cubic_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_quadratic_f32;

import nibe_gpu::math::interpolation::ease_in_out_quadratic_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_quadratic_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_quadratic_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_quartic_f32;

import nibe_gpu::math::interpolation::ease_in_out_quartic_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_quartic_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_quartic_vec4f;

import nibe_gpu::math::interpolation::ease_in_out_quintic_f32;

import nibe_gpu::math::interpolation::ease_in_out_quintic_vec2f;

import nibe_gpu::math::interpolation::ease_in_out_quintic_vec3f;

import nibe_gpu::math::interpolation::ease_in_out_quintic_vec4f;

import nibe_gpu::math::interpolation::ease_in_quadratic_f32;

import nibe_gpu::math::interpolation::ease_in_quadratic_vec2f;

import nibe_gpu::math::interpolation::ease_in_quadratic_vec3f;

import nibe_gpu::math::interpolation::ease_in_quadratic_vec4f;

import nibe_gpu::math::interpolation::ease_in_quartic_f32;

import nibe_gpu::math::interpolation::ease_in_quartic_vec2f;

import nibe_gpu::math::interpolation::ease_in_quartic_vec3f;

import nibe_gpu::math::interpolation::ease_in_quartic_vec4f;

import nibe_gpu::math::interpolation::ease_in_quintic_f32;

import nibe_gpu::math::interpolation::ease_in_quintic_vec2f;

import nibe_gpu::math::interpolation::ease_in_quintic_vec3f;

import nibe_gpu::math::interpolation::ease_in_quintic_vec4f;

import nibe_gpu::math::interpolation::ease_out_cubic_f32;

import nibe_gpu::math::interpolation::ease_out_cubic_vec2f;

import nibe_gpu::math::interpolation::ease_out_cubic_vec3f;

import nibe_gpu::math::interpolation::ease_out_cubic_vec4f;

import nibe_gpu::math::interpolation::ease_out_quadratic_f32;

import nibe_gpu::math::interpolation::ease_out_quadratic_vec2f;

import nibe_gpu::math::interpolation::ease_out_quadratic_vec3f;

import nibe_gpu::math::interpolation::ease_out_quadratic_vec4f;

import nibe_gpu::math::interpolation::ease_out_quartic_f32;

import nibe_gpu::math::interpolation::ease_out_quartic_vec2f;

import nibe_gpu::math::interpolation::ease_out_quartic_vec3f;

import nibe_gpu::math::interpolation::ease_out_quartic_vec4f;

import nibe_gpu::math::interpolation::ease_out_quintic_f32;

import nibe_gpu::math::interpolation::ease_out_quintic_vec2f;

import nibe_gpu::math::interpolation::ease_out_quintic_vec3f;

import nibe_gpu::math::interpolation::ease_out_quintic_vec4f;

import nibe_gpu::bits::float::ordered::encode_ordered_f32;

@expects(array<f32, 7>(0.0, 0.015625, 0.125, 0.421875, 1.0, -0.125, 3.375))
fn test_ease_in_cubic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_cubic_f32(0.0),
            ease_in_cubic_f32(0.25),
            ease_in_cubic_f32(0.5),
            ease_in_cubic_f32(0.75),
            ease_in_cubic_f32(1.0),
            ease_in_cubic_f32(-0.5),
            ease_in_cubic_f32(1.5),
        );
}

@expects(vec2f(0.421875, 3.375))
fn test_ease_in_cubic_vec2f() -> vec2f {
    return ease_in_cubic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.015625, -0.125, 0.125))
fn test_ease_in_cubic_vec3f() -> vec3f {
    return ease_in_cubic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(3.375, 0.015625, 0.421875, 0.0))
fn test_ease_in_cubic_vec4f() -> vec4f {
    return ease_in_cubic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.0625, 0.5, 0.9375, 1.0, -0.5, 1.5))
fn test_ease_in_out_cubic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_out_cubic_f32(0.0),
            ease_in_out_cubic_f32(0.25),
            ease_in_out_cubic_f32(0.5),
            ease_in_out_cubic_f32(0.75),
            ease_in_out_cubic_f32(1.0),
            ease_in_out_cubic_f32(-0.5),
            ease_in_out_cubic_f32(1.5),
        );
}

@expects(vec2f(0.9375, 1.5))
fn test_ease_in_out_cubic_vec2f() -> vec2f {
    return ease_in_out_cubic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.0625, -0.5, 0.5))
fn test_ease_in_out_cubic_vec3f() -> vec3f {
    return ease_in_out_cubic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(1.5, 0.0625, 0.9375, 0.0))
fn test_ease_in_out_cubic_vec4f() -> vec4f {
    return ease_in_out_cubic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.125, 0.5, 0.875, 1.0, 0.5, 0.5))
fn test_ease_in_out_quadratic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_out_quadratic_f32(0.0),
            ease_in_out_quadratic_f32(0.25),
            ease_in_out_quadratic_f32(0.5),
            ease_in_out_quadratic_f32(0.75),
            ease_in_out_quadratic_f32(1.0),
            ease_in_out_quadratic_f32(-0.5),
            ease_in_out_quadratic_f32(1.5),
        );
}

@expects(vec2f(0.875, 0.5))
fn test_ease_in_out_quadratic_vec2f() -> vec2f {
    return ease_in_out_quadratic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.125, 0.5, 0.5))
fn test_ease_in_out_quadratic_vec3f() -> vec3f {
    return ease_in_out_quadratic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(0.5, 0.125, 0.875, 0.0))
fn test_ease_in_out_quadratic_vec4f() -> vec4f {
    return ease_in_out_quadratic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.03125, 0.5, 0.96875, 1.0, 0.5, 0.5))
fn test_ease_in_out_quartic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_out_quartic_f32(0.0),
            ease_in_out_quartic_f32(0.25),
            ease_in_out_quartic_f32(0.5),
            ease_in_out_quartic_f32(0.75),
            ease_in_out_quartic_f32(1.0),
            ease_in_out_quartic_f32(-0.5),
            ease_in_out_quartic_f32(1.5),
        );
}

@expects(vec2f(0.96875, 0.5))
fn test_ease_in_out_quartic_vec2f() -> vec2f {
    return ease_in_out_quartic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.03125, 0.5, 0.5))
fn test_ease_in_out_quartic_vec3f() -> vec3f {
    return ease_in_out_quartic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(0.5, 0.03125, 0.96875, 0.0))
fn test_ease_in_out_quartic_vec4f() -> vec4f {
    return ease_in_out_quartic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.015625, 0.5, 0.984375, 1.0, -0.5, 1.5))
fn test_ease_in_out_quintic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_out_quintic_f32(0.0),
            ease_in_out_quintic_f32(0.25),
            ease_in_out_quintic_f32(0.5),
            ease_in_out_quintic_f32(0.75),
            ease_in_out_quintic_f32(1.0),
            ease_in_out_quintic_f32(-0.5),
            ease_in_out_quintic_f32(1.5),
        );
}

@expects(vec2f(0.984375, 1.5))
fn test_ease_in_out_quintic_vec2f() -> vec2f {
    return ease_in_out_quintic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.015625, -0.5, 0.5))
fn test_ease_in_out_quintic_vec3f() -> vec3f {
    return ease_in_out_quintic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(1.5, 0.015625, 0.984375, 0.0))
fn test_ease_in_out_quintic_vec4f() -> vec4f {
    return ease_in_out_quintic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.0625, 0.25, 0.5625, 1.0, 0.25, 2.25))
fn test_ease_in_quadratic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_quadratic_f32(0.0),
            ease_in_quadratic_f32(0.25),
            ease_in_quadratic_f32(0.5),
            ease_in_quadratic_f32(0.75),
            ease_in_quadratic_f32(1.0),
            ease_in_quadratic_f32(-0.5),
            ease_in_quadratic_f32(1.5),
        );
}

@expects(vec2f(0.5625, 2.25))
fn test_ease_in_quadratic_vec2f() -> vec2f {
    return ease_in_quadratic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.0625, 0.25, 0.25))
fn test_ease_in_quadratic_vec3f() -> vec3f {
    return ease_in_quadratic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(2.25, 0.0625, 0.5625, 0.0))
fn test_ease_in_quadratic_vec4f() -> vec4f {
    return ease_in_quadratic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.00390625, 0.0625, 0.31640625, 1.0, 0.0625, 5.0625))
fn test_ease_in_quartic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_quartic_f32(0.0),
            ease_in_quartic_f32(0.25),
            ease_in_quartic_f32(0.5),
            ease_in_quartic_f32(0.75),
            ease_in_quartic_f32(1.0),
            ease_in_quartic_f32(-0.5),
            ease_in_quartic_f32(1.5),
        );
}

@expects(vec2f(0.31640625, 5.0625))
fn test_ease_in_quartic_vec2f() -> vec2f {
    return ease_in_quartic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.00390625, 0.0625, 0.0625))
fn test_ease_in_quartic_vec3f() -> vec3f {
    return ease_in_quartic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(5.0625, 0.00390625, 0.31640625, 0.0))
fn test_ease_in_quartic_vec4f() -> vec4f {
    return ease_in_quartic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.0009765625, 0.03125, 0.2373046875, 1.0, -0.03125, 7.59375))
fn test_ease_in_quintic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_in_quintic_f32(0.0),
            ease_in_quintic_f32(0.25),
            ease_in_quintic_f32(0.5),
            ease_in_quintic_f32(0.75),
            ease_in_quintic_f32(1.0),
            ease_in_quintic_f32(-0.5),
            ease_in_quintic_f32(1.5),
        );
}

@expects(vec2f(0.23730469, 7.59375))
fn test_ease_in_quintic_vec2f() -> vec2f {
    return ease_in_quintic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.0009765625, -0.03125, 0.03125))
fn test_ease_in_quintic_vec3f() -> vec3f {
    return ease_in_quintic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(7.59375, 0.0009765625, 0.23730469, 0.0))
fn test_ease_in_quintic_vec4f() -> vec4f {
    return ease_in_quintic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.578125, 0.875, 0.984375, 1.0, -2.375, 1.125))
fn test_ease_out_cubic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_out_cubic_f32(0.0),
            ease_out_cubic_f32(0.25),
            ease_out_cubic_f32(0.5),
            ease_out_cubic_f32(0.75),
            ease_out_cubic_f32(1.0),
            ease_out_cubic_f32(-0.5),
            ease_out_cubic_f32(1.5),
        );
}

@expects(vec2f(0.984375, 1.125))
fn test_ease_out_cubic_vec2f() -> vec2f {
    return ease_out_cubic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.578125, -2.375, 0.875))
fn test_ease_out_cubic_vec3f() -> vec3f {
    return ease_out_cubic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(1.125, 0.578125, 0.984375, 0.0))
fn test_ease_out_cubic_vec4f() -> vec4f {
    return ease_out_cubic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.4375, 0.75, 0.9375, 1.0, -1.25, 0.75))
fn test_ease_out_quadratic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_out_quadratic_f32(0.0),
            ease_out_quadratic_f32(0.25),
            ease_out_quadratic_f32(0.5),
            ease_out_quadratic_f32(0.75),
            ease_out_quadratic_f32(1.0),
            ease_out_quadratic_f32(-0.5),
            ease_out_quadratic_f32(1.5),
        );
}

@expects(vec2f(0.9375, 0.75))
fn test_ease_out_quadratic_vec2f() -> vec2f {
    return ease_out_quadratic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.4375, -1.25, 0.75))
fn test_ease_out_quadratic_vec3f() -> vec3f {
    return ease_out_quadratic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(0.75, 0.4375, 0.9375, 0.0))
fn test_ease_out_quadratic_vec4f() -> vec4f {
    return ease_out_quadratic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.68359375, 0.9375, 0.99609375, 1.0, -4.0625, 0.9375))
fn test_ease_out_quartic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_out_quartic_f32(0.0),
            ease_out_quartic_f32(0.25),
            ease_out_quartic_f32(0.5),
            ease_out_quartic_f32(0.75),
            ease_out_quartic_f32(1.0),
            ease_out_quartic_f32(-0.5),
            ease_out_quartic_f32(1.5),
        );
}

@expects(vec2f(0.99609375, 0.9375))
fn test_ease_out_quartic_vec2f() -> vec2f {
    return ease_out_quartic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.68359375, -4.0625, 0.9375))
fn test_ease_out_quartic_vec3f() -> vec3f {
    return ease_out_quartic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(0.9375, 0.68359375, 0.99609375, 0.0))
fn test_ease_out_quartic_vec4f() -> vec4f {
    return ease_out_quartic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

@expects(array<f32, 7>(0.0, 0.7626953125, 0.96875, 0.9990234375, 1.0, -6.59375, 1.03125))
fn test_ease_out_quintic_f32() -> array<f32, 7> {
    return array<f32, 7>(
            ease_out_quintic_f32(0.0),
            ease_out_quintic_f32(0.25),
            ease_out_quintic_f32(0.5),
            ease_out_quintic_f32(0.75),
            ease_out_quintic_f32(1.0),
            ease_out_quintic_f32(-0.5),
            ease_out_quintic_f32(1.5),
        );
}

@expects(vec2f(0.99902344, 1.03125))
fn test_ease_out_quintic_vec2f() -> vec2f {
    return ease_out_quintic_vec2f(vec2f(0.75, 1.5));
}

@expects(vec3f(0.7626953, -6.59375, 0.96875))
fn test_ease_out_quintic_vec3f() -> vec3f {
    return ease_out_quintic_vec3f(vec3f(0.25, -0.5, 0.5));
}

@expects(vec4f(1.03125, 0.7626953, 0.99902344, 0.0))
fn test_ease_out_quintic_vec4f() -> vec4f {
    return ease_out_quintic_vec4f(vec4f(1.5, 0.25, 0.75, 0.0));
}

// Between the dyadic samples, against the closed forms at `t = 0.3` and
// `t = 0.6`, evaluated in double precision. Rounding `t` to `f32` and the
// products add well under 1e-6, so a tolerance of 1e-6 is ample, and every
// power differs from its neighbours by more than 0.01 here.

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

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_fixed_power_between_samples_f32() -> array<bool, 8> {
    return array<bool, 8>(
            near(ease_in_quadratic_f32(0.3), 0.09, 0.000001),
            near(ease_out_cubic_f32(0.3), 0.657, 0.000001),
            near(ease_in_out_quartic_f32(0.3), 0.0648, 0.000001),
            near(ease_in_out_quintic_f32(0.6), 0.83616, 0.000001),
            near(ease_in_quintic_f32(0.6), 0.07776, 0.000001),
            near(ease_out_quartic_f32(0.6), 0.9744, 0.000001),
            near(ease_in_out_cubic_f32(0.6), 0.744, 0.000001),
            near(ease_in_out_quadratic_f32(0.3), 0.18, 0.000001),
        );
}
