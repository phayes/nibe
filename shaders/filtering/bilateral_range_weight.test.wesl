// Generated from src/shaders/filtering/bilateral_range_weight.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;

import nibe_gpu::filtering::bilateral::bilateral_range_weight_f32;

import nibe_gpu::filtering::bilateral::bilateral_range_weight_vec2f;

import nibe_gpu::filtering::bilateral::bilateral_range_weight_vec3f;

import nibe_gpu::filtering::bilateral::bilateral_range_weight_vec4f;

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

// Relative error allowed in a weight. For exponents down to -8, `exp` may be
// off by 19 ULP and the exponent's own rounding adds up to about 60 ULP more.
const tol = 1e-5;

// Differences whose components all differ and whose lengths are whole numbers:
// 6, 5, 3 and 6. Leaving out any component changes the length.

// At one, two and four widths apart the weights are exp(-1/2), exp(-2) and
// exp(-8). Swapping the arguments must not matter.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_f32() -> vec4<bool> {
    let value = 7.0;
    let centre = 1.0;
    return vec4<bool>(
            near(bilateral_range_weight_f32(value, centre, 6.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_f32(centre, value, 6.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_f32(value, centre, 3.0), 0.13533528, 0.13533528 * tol),
            near(
                bilateral_range_weight_f32(value, centre, 1.5),
                0.00033546263,
                0.00033546263 * tol,
            ),
        );
}

// Equal values keep all their weight at every width.
@expects(vec4f(1.0))
fn test_bilateral_range_weight_equal_values_f32() -> vec4f {
    let centre = 1.0;
    return vec4f(
            bilateral_range_weight_f32(centre, centre, 0.0),
            bilateral_range_weight_f32(centre, centre, -3.0),
            bilateral_range_weight_f32(centre, centre, 0.5),
            bilateral_range_weight_f32(centre, centre, 1e18),
        );
}

// Different values have no weight at a zero or negative width, or from 16
// widths apart, even when squaring the number of widths would overflow.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vanishes_f32() -> vec4<bool> {
    let value = 7.0;
    let centre = 1.0;
    return vec4<bool>(
            bilateral_range_weight_f32(value, centre, 0.0) == 0.0,
            bilateral_range_weight_f32(value, centre, -3.0) == 0.0,
            bilateral_range_weight_f32(value, centre, 0.1) == 0.0,
            bilateral_range_weight_f32(1e18 * value, centre, 1e-18) == 0.0,
        );
}

// A width far above the difference leaves the weight at one.
@expects(1.0)
fn test_bilateral_range_weight_wide_f32() -> f32 {
    return bilateral_range_weight_f32(7.0, 1.0, 1e18);
}

// At one, two and four widths apart the weights are exp(-1/2), exp(-2) and
// exp(-8). Swapping the arguments must not matter.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vec2f() -> vec4<bool> {
    let value = vec2f(-2.0, 2.0);
    let centre = vec2f(1.0, -2.0);
    return vec4<bool>(
            near(bilateral_range_weight_vec2f(value, centre, 5.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec2f(centre, value, 5.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec2f(value, centre, 2.5), 0.13533528, 0.13533528 * tol),
            near(
                bilateral_range_weight_vec2f(value, centre, 1.25),
                0.00033546263,
                0.00033546263 * tol,
            ),
        );
}

// Equal values keep all their weight at every width.
@expects(vec4f(1.0))
fn test_bilateral_range_weight_equal_values_vec2f() -> vec4f {
    let centre = vec2f(1.0, -2.0);
    return vec4f(
            bilateral_range_weight_vec2f(centre, centre, 0.0),
            bilateral_range_weight_vec2f(centre, centre, -3.0),
            bilateral_range_weight_vec2f(centre, centre, 0.5),
            bilateral_range_weight_vec2f(centre, centre, 1e18),
        );
}

// Different values have no weight at a zero or negative width, or from 16
// widths apart, even when squaring the number of widths would overflow.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vanishes_vec2f() -> vec4<bool> {
    let value = vec2f(-2.0, 2.0);
    let centre = vec2f(1.0, -2.0);
    return vec4<bool>(
            bilateral_range_weight_vec2f(value, centre, 0.0) == 0.0,
            bilateral_range_weight_vec2f(value, centre, -3.0) == 0.0,
            bilateral_range_weight_vec2f(value, centre, 0.1) == 0.0,
            bilateral_range_weight_vec2f(1e18 * value, centre, 1e-18) == 0.0,
        );
}

// A width far above the difference leaves the weight at one.
@expects(1.0)
fn test_bilateral_range_weight_wide_vec2f() -> f32 {
    return bilateral_range_weight_vec2f(vec2f(-2.0, 2.0), vec2f(1.0, -2.0), 1e18);
}

// At one, two and four widths apart the weights are exp(-1/2), exp(-2) and
// exp(-8). Swapping the arguments must not matter.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vec3f() -> vec4<bool> {
    let value = vec3f(2.0, -4.0, 2.5);
    let centre = vec3f(1.0, -2.0, 0.5);
    return vec4<bool>(
            near(bilateral_range_weight_vec3f(value, centre, 3.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec3f(centre, value, 3.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec3f(value, centre, 1.5), 0.13533528, 0.13533528 * tol),
            near(
                bilateral_range_weight_vec3f(value, centre, 0.75),
                0.00033546263,
                0.00033546263 * tol,
            ),
        );
}

// Equal values keep all their weight at every width.
@expects(vec4f(1.0))
fn test_bilateral_range_weight_equal_values_vec3f() -> vec4f {
    let centre = vec3f(1.0, -2.0, 0.5);
    return vec4f(
            bilateral_range_weight_vec3f(centre, centre, 0.0),
            bilateral_range_weight_vec3f(centre, centre, -3.0),
            bilateral_range_weight_vec3f(centre, centre, 0.5),
            bilateral_range_weight_vec3f(centre, centre, 1e18),
        );
}

// Different values have no weight at a zero or negative width, or from 16
// widths apart, even when squaring the number of widths would overflow.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vanishes_vec3f() -> vec4<bool> {
    let value = vec3f(2.0, -4.0, 2.5);
    let centre = vec3f(1.0, -2.0, 0.5);
    return vec4<bool>(
            bilateral_range_weight_vec3f(value, centre, 0.0) == 0.0,
            bilateral_range_weight_vec3f(value, centre, -3.0) == 0.0,
            bilateral_range_weight_vec3f(value, centre, 0.1) == 0.0,
            bilateral_range_weight_vec3f(1e18 * value, centre, 1e-18) == 0.0,
        );
}

// A width far above the difference leaves the weight at one.
@expects(1.0)
fn test_bilateral_range_weight_wide_vec3f() -> f32 {
    return bilateral_range_weight_vec3f(vec3f(2.0, -4.0, 2.5), vec3f(1.0, -2.0, 0.5), 1e18);
}

// At one, two and four widths apart the weights are exp(-1/2), exp(-2) and
// exp(-8). Swapping the arguments must not matter.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vec4f() -> vec4<bool> {
    let value = vec4f(2.0, 1.0, -4.5, 4.0);
    let centre = vec4f(1.0, -2.0, 0.5, 3.0);
    return vec4<bool>(
            near(bilateral_range_weight_vec4f(value, centre, 6.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec4f(centre, value, 6.0), 0.60653066, 0.60653066 * tol),
            near(bilateral_range_weight_vec4f(value, centre, 3.0), 0.13533528, 0.13533528 * tol),
            near(
                bilateral_range_weight_vec4f(value, centre, 1.5),
                0.00033546263,
                0.00033546263 * tol,
            ),
        );
}

// Equal values keep all their weight at every width.
@expects(vec4f(1.0))
fn test_bilateral_range_weight_equal_values_vec4f() -> vec4f {
    let centre = vec4f(1.0, -2.0, 0.5, 3.0);
    return vec4f(
            bilateral_range_weight_vec4f(centre, centre, 0.0),
            bilateral_range_weight_vec4f(centre, centre, -3.0),
            bilateral_range_weight_vec4f(centre, centre, 0.5),
            bilateral_range_weight_vec4f(centre, centre, 1e18),
        );
}

// Different values have no weight at a zero or negative width, or from 16
// widths apart, even when squaring the number of widths would overflow.
@expects(vec4<bool>(true))
fn test_bilateral_range_weight_vanishes_vec4f() -> vec4<bool> {
    let value = vec4f(2.0, 1.0, -4.5, 4.0);
    let centre = vec4f(1.0, -2.0, 0.5, 3.0);
    return vec4<bool>(
            bilateral_range_weight_vec4f(value, centre, 0.0) == 0.0,
            bilateral_range_weight_vec4f(value, centre, -3.0) == 0.0,
            bilateral_range_weight_vec4f(value, centre, 0.1) == 0.0,
            bilateral_range_weight_vec4f(1e18 * value, centre, 1e-18) == 0.0,
        );
}

// A width far above the difference leaves the weight at one.
@expects(1.0)
fn test_bilateral_range_weight_wide_vec4f() -> f32 {
    return bilateral_range_weight_vec4f(
            vec4f(2.0, 1.0, -4.5, 4.0),
            vec4f(1.0, -2.0, 0.5, 3.0),
            1e18,
        );
}
