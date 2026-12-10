// Generated from src/shaders/signal/cosine_sum.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};

import nibe_gpu::signal::window::sine_window_f32;

import nibe_gpu::signal::window::sine_window_vec2f;

import nibe_gpu::signal::window::sine_window_vec3f;

import nibe_gpu::signal::window::sine_window_vec4f;

import nibe_gpu::signal::window::hann_window_f32;

import nibe_gpu::signal::window::hann_window_vec2f;

import nibe_gpu::signal::window::hann_window_vec3f;

import nibe_gpu::signal::window::hann_window_vec4f;

import nibe_gpu::signal::window::hamming_window_f32;

import nibe_gpu::signal::window::hamming_window_vec2f;

import nibe_gpu::signal::window::hamming_window_vec3f;

import nibe_gpu::signal::window::hamming_window_vec4f;

import nibe_gpu::signal::window::blackman_window_f32;

import nibe_gpu::signal::window::blackman_window_vec2f;

import nibe_gpu::signal::window::blackman_window_vec3f;

import nibe_gpu::signal::window::blackman_window_vec4f;

import nibe_gpu::signal::window::blackman_harris_window_f32;

import nibe_gpu::signal::window::blackman_harris_window_vec2f;

import nibe_gpu::signal::window::blackman_harris_window_vec3f;

import nibe_gpu::signal::window::blackman_harris_window_vec4f;

import nibe_gpu::signal::window::nuttall_window_f32;

import nibe_gpu::signal::window::nuttall_window_vec2f;

import nibe_gpu::signal::window::nuttall_window_vec3f;

import nibe_gpu::signal::window::nuttall_window_vec4f;

import nibe_gpu::signal::window::blackman_nuttall_window_f32;

import nibe_gpu::signal::window::blackman_nuttall_window_vec2f;

import nibe_gpu::signal::window::blackman_nuttall_window_vec3f;

import nibe_gpu::signal::window::blackman_nuttall_window_vec4f;

import nibe_gpu::signal::window::flat_top_window_f32;

import nibe_gpu::signal::window::flat_top_window_vec2f;

import nibe_gpu::signal::window::flat_top_window_vec3f;

import nibe_gpu::signal::window::flat_top_window_vec4f;

// Each tolerance is the documented bound, a multiple of 2^-11 that covers the
// error WGSL permits in `sin`, plus 1e-6 for rounding.

const sine_tolerance = 1.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_sine_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(sine_window_f32(0.0), 0.0, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.0625), 0.19509032, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.125), 0.38268343, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.25), 0.70710677, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.375), 0.9238795, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.5), 1.0, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(0.875), 0.38268343, sine_tolerance),
            approx_eq_abs_f32(sine_window_f32(1.0), 0.0, sine_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_sine_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.19509032, 0.70710677);
    return approx_eq_each_vec2f(sine_window_vec2f(position), expected, sine_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_sine_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.19509032, 0.70710677, 0.9238795);
    return approx_eq_each_vec3f(sine_window_vec3f(position), expected, sine_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_sine_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.19509032, 0.70710677, 0.9238795, 0.38268343);
    return approx_eq_each_vec4f(sine_window_vec4f(position), expected, sine_tolerance, 0.0);
}

const hann_tolerance = 2.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_hann_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(hann_window_f32(0.0), 0.0, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.0625), 0.038060233, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.125), 0.14644662, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.25), 0.5, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.375), 0.8535534, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.5), 1.0, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(0.875), 0.14644662, hann_tolerance),
            approx_eq_abs_f32(hann_window_f32(1.0), 0.0, hann_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_hann_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.038060233, 0.5);
    return approx_eq_each_vec2f(hann_window_vec2f(position), expected, hann_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_hann_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.038060233, 0.5, 0.8535534);
    return approx_eq_each_vec3f(hann_window_vec3f(position), expected, hann_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_hann_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.038060233, 0.5, 0.8535534, 0.14644662);
    return approx_eq_each_vec4f(hann_window_vec4f(position), expected, hann_tolerance, 0.0);
}

// Periodic windows spaced 1/2 of their length apart add up to 2 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn hann_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 2; j++) {
        sum += hann_window_f32(offset + f32(j) / 2.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_hann_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(hann_overlap_sum(0.03), 1.0, 2.0 * hann_tolerance),
            approx_eq_abs_f32(hann_overlap_sum(0.17), 1.0, 2.0 * hann_tolerance),
        );
}

const hamming_tolerance = 2.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_hamming_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(hamming_window_f32(0.0), 0.08, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.0625), 0.11501542, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.125), 0.21473087, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.25), 0.54, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.375), 0.8652691, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.5), 1.0, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(0.875), 0.21473087, hamming_tolerance),
            approx_eq_abs_f32(hamming_window_f32(1.0), 0.08, hamming_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_hamming_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.11501542, 0.54);
    return approx_eq_each_vec2f(hamming_window_vec2f(position), expected, hamming_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_hamming_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.11501542, 0.54, 0.8652691);
    return approx_eq_each_vec3f(hamming_window_vec3f(position), expected, hamming_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_hamming_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.11501542, 0.54, 0.8652691, 0.21473087);
    return approx_eq_each_vec4f(hamming_window_vec4f(position), expected, hamming_tolerance, 0.0);
}

// Periodic windows spaced 1/2 of their length apart add up to 2 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn hamming_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 2; j++) {
        sum += hamming_window_f32(offset + f32(j) / 2.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_hamming_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(hamming_overlap_sum(0.03), 1.08, 2.0 * hamming_tolerance),
            approx_eq_abs_f32(hamming_overlap_sum(0.17), 1.08, 2.0 * hamming_tolerance),
        );
}

const blackman_tolerance = 4.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_blackman_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(blackman_window_f32(0.0), 0.0, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.0625), 0.014628776, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.125), 0.06644661, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.25), 0.34, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.375), 0.7735534, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.5), 1.0, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(0.875), 0.06644661, blackman_tolerance),
            approx_eq_abs_f32(blackman_window_f32(1.0), 0.0, blackman_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_blackman_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.014628776, 0.34);
    return approx_eq_each_vec2f(blackman_window_vec2f(position), expected, blackman_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_blackman_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.014628776, 0.34, 0.7735534);
    return approx_eq_each_vec3f(blackman_window_vec3f(position), expected, blackman_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_blackman_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.014628776, 0.34, 0.7735534, 0.06644661);
    return approx_eq_each_vec4f(blackman_window_vec4f(position), expected, blackman_tolerance, 0.0);
}

// Periodic windows spaced 1/3 of their length apart add up to 3 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn blackman_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 3; j++) {
        sum += blackman_window_f32(offset + f32(j) / 3.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_blackman_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(blackman_overlap_sum(0.03), 1.26, 3.0 * blackman_tolerance),
            approx_eq_abs_f32(blackman_overlap_sum(0.17), 1.26, 3.0 * blackman_tolerance),
        );
}

const blackman_harris_tolerance = 5.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_blackman_harris_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(blackman_harris_window_f32(0.0), 0.00006, blackman_harris_tolerance),
            approx_eq_abs_f32(
                blackman_harris_window_f32(0.0625),
                0.0030591667,
                blackman_harris_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_harris_window_f32(0.125),
                0.021735838,
                blackman_harris_tolerance,
            ),
            approx_eq_abs_f32(blackman_harris_window_f32(0.25), 0.21747, blackman_harris_tolerance),
            approx_eq_abs_f32(
                blackman_harris_window_f32(0.375),
                0.6957642,
                blackman_harris_tolerance,
            ),
            approx_eq_abs_f32(blackman_harris_window_f32(0.5), 1.0, blackman_harris_tolerance),
            approx_eq_abs_f32(
                blackman_harris_window_f32(0.875),
                0.021735838,
                blackman_harris_tolerance,
            ),
            approx_eq_abs_f32(blackman_harris_window_f32(1.0), 0.00006, blackman_harris_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_blackman_harris_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.0030591667, 0.21747);
    return approx_eq_each_vec2f(
            blackman_harris_window_vec2f(position),
            expected,
            blackman_harris_tolerance,
            0.0,
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_blackman_harris_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.0030591667, 0.21747, 0.6957642);
    return approx_eq_each_vec3f(
            blackman_harris_window_vec3f(position),
            expected,
            blackman_harris_tolerance,
            0.0,
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_blackman_harris_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.0030591667, 0.21747, 0.6957642, 0.021735838);
    return approx_eq_each_vec4f(
            blackman_harris_window_vec4f(position),
            expected,
            blackman_harris_tolerance,
            0.0,
        );
}

// Periodic windows spaced 1/4 of their length apart add up to 4 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn blackman_harris_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 4; j++) {
        sum += blackman_harris_window_f32(offset + f32(j) / 4.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_blackman_harris_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(
                blackman_harris_overlap_sum(0.03),
                1.435,
                4.0 * blackman_harris_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_harris_overlap_sum(0.17),
                1.435,
                4.0 * blackman_harris_tolerance,
            ),
        );
}

const nuttall_tolerance = 5.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_nuttall_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(nuttall_window_f32(0.0), 0.0, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.0625), 0.0026368946, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.125), 0.020039357, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.25), 0.211536, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.375), 0.6914967, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.5), 1.0, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(0.875), 0.020039357, nuttall_tolerance),
            approx_eq_abs_f32(nuttall_window_f32(1.0), 0.0, nuttall_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_nuttall_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.0026368946, 0.211536);
    return approx_eq_each_vec2f(nuttall_window_vec2f(position), expected, nuttall_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_nuttall_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.0026368946, 0.211536, 0.6914967);
    return approx_eq_each_vec3f(nuttall_window_vec3f(position), expected, nuttall_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_nuttall_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.0026368946, 0.211536, 0.6914967, 0.020039357);
    return approx_eq_each_vec4f(nuttall_window_vec4f(position), expected, nuttall_tolerance, 0.0);
}

// Periodic windows spaced 1/4 of their length apart add up to 4 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn nuttall_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 4; j++) {
        sum += nuttall_window_f32(offset + f32(j) / 4.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_nuttall_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(nuttall_overlap_sum(0.03), 1.423072, 4.0 * nuttall_tolerance),
            approx_eq_abs_f32(nuttall_overlap_sum(0.17), 1.423072, 4.0 * nuttall_tolerance),
        );
}

const blackman_nuttall_tolerance = 5.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_blackman_nuttall_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.0),
                0.0003628,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.0625),
                0.00415908,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.125),
                0.025205566,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.25),
                0.2269824,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.375),
                0.70195824,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(blackman_nuttall_window_f32(0.5), 1.0, blackman_nuttall_tolerance),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(0.875),
                0.025205566,
                blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_window_f32(1.0),
                0.0003628,
                blackman_nuttall_tolerance,
            ),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_blackman_nuttall_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.00415908, 0.2269824);
    return approx_eq_each_vec2f(
            blackman_nuttall_window_vec2f(position),
            expected,
            blackman_nuttall_tolerance,
            0.0,
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_blackman_nuttall_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(0.00415908, 0.2269824, 0.70195824);
    return approx_eq_each_vec3f(
            blackman_nuttall_window_vec3f(position),
            expected,
            blackman_nuttall_tolerance,
            0.0,
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_blackman_nuttall_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(0.00415908, 0.2269824, 0.70195824, 0.025205566);
    return approx_eq_each_vec4f(
            blackman_nuttall_window_vec4f(position),
            expected,
            blackman_nuttall_tolerance,
            0.0,
        );
}

// Periodic windows spaced 1/4 of their length apart add up to 4 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn blackman_nuttall_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 4; j++) {
        sum += blackman_nuttall_window_f32(offset + f32(j) / 4.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_blackman_nuttall_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(
                blackman_nuttall_overlap_sum(0.03),
                1.4543276,
                4.0 * blackman_nuttall_tolerance,
            ),
            approx_eq_abs_f32(
                blackman_nuttall_overlap_sum(0.17),
                1.4543276,
                4.0 * blackman_nuttall_tolerance,
            ),
        );
}

const flat_top_tolerance = 10.0 / 2048.0 + 1e-6;

// The window at each of 0.0, 0.0625, 0.125, 0.25, 0.375, 0.5, 0.875, 1.0.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_flat_top_window_values_f32() -> array<bool, 8> {
    return array(
            approx_eq_abs_f32(flat_top_window_f32(0.0), -0.000421051, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.0625), -0.005268058, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.125), -0.026872193, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.25), -0.05473684, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.375), 0.44413537, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.5), 1.0, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(0.875), -0.026872193, flat_top_tolerance),
            approx_eq_abs_f32(flat_top_window_f32(1.0), -0.000421051, flat_top_tolerance),
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_flat_top_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(-0.005268058, -0.05473684);
    return approx_eq_each_vec2f(flat_top_window_vec2f(position), expected, flat_top_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_flat_top_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.375);
    let expected = vec3f(-0.005268058, -0.05473684, 0.44413537);
    return approx_eq_each_vec3f(flat_top_window_vec3f(position), expected, flat_top_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_flat_top_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.375, 0.875);
    let expected = vec4f(-0.005268058, -0.05473684, 0.44413537, -0.026872193);
    return approx_eq_each_vec4f(flat_top_window_vec4f(position), expected, flat_top_tolerance, 0.0);
}

// Periodic windows spaced 1/5 of their length apart add up to 5 times
// the constant coefficient, since every cosine term cancels. Checked at two
// offsets within the first spacing.
fn flat_top_overlap_sum(offset: f32) -> f32 {
    var sum = 0.0;
    for(var j = 0; j < 5; j++) {
        sum += flat_top_window_f32(offset + f32(j) / 5.0);
    }
    return sum;
}

@expects(vec2<bool>(true))
fn test_flat_top_window_overlap_add() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(flat_top_overlap_sum(0.03), 1.07789475, 5.0 * flat_top_tolerance),
            approx_eq_abs_f32(flat_top_overlap_sum(0.17), 1.07789475, 5.0 * flat_top_tolerance),
        );
}

// The windows are exactly symmetric: `1 - 0.7` is exact, and `1` minus it
// gives back `0.7`.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_cosine_sum_windows_symmetric() -> array<bool, 8> {
    let p = 0.7;
    let mirrored = 1.0 - p;
    return array(
            sine_window_f32(p) == sine_window_f32(mirrored),
            hann_window_f32(p) == hann_window_f32(mirrored),
            hamming_window_f32(p) == hamming_window_f32(mirrored),
            blackman_window_f32(p) == blackman_window_f32(mirrored),
            blackman_harris_window_f32(p) == blackman_harris_window_f32(mirrored),
            nuttall_window_f32(p) == nuttall_window_f32(mirrored),
            blackman_nuttall_window_f32(p) == blackman_nuttall_window_f32(mirrored),
            flat_top_window_f32(p) == flat_top_window_f32(mirrored),
        );
}

// Windows that end at zero never dip below it, even right at the ends.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_zero_ended_windows_not_negative() -> array<bool, 6> {
    let near_end = 1e-6;
    return array(
            hann_window_f32(0.0) >= 0.0 && hann_window_f32(1.0) >= 0.0,
            hann_window_f32(near_end) >= 0.0 && hann_window_f32(1.0 - near_end) >= 0.0,
            blackman_window_f32(0.0) >= 0.0 && blackman_window_f32(1.0) >= 0.0,
            blackman_window_f32(near_end) >= 0.0 && blackman_window_f32(1.0 - near_end) >= 0.0,
            nuttall_window_f32(0.0) >= 0.0 && nuttall_window_f32(1.0) >= 0.0,
            nuttall_window_f32(near_end) >= 0.0 && nuttall_window_f32(1.0 - near_end) >= 0.0,
        );
}
