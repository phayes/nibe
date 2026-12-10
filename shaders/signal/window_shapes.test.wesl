// Generated from src/shaders/signal/window_shapes.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_rel_f32
};

import nibe_gpu::signal::window::tukey_window_f32;

import nibe_gpu::signal::window::tukey_window_vec2f;

import nibe_gpu::signal::window::tukey_window_vec3f;

import nibe_gpu::signal::window::tukey_window_vec4f;

import nibe_gpu::signal::window::triangular_window_f32;

import nibe_gpu::signal::window::triangular_window_vec2f;

import nibe_gpu::signal::window::triangular_window_vec3f;

import nibe_gpu::signal::window::triangular_window_vec4f;

import nibe_gpu::signal::window::welch_window_f32;

import nibe_gpu::signal::window::welch_window_vec2f;

import nibe_gpu::signal::window::welch_window_vec3f;

import nibe_gpu::signal::window::welch_window_vec4f;

import nibe_gpu::signal::window::gaussian_window_f32;

import nibe_gpu::signal::window::gaussian_window_vec2f;

import nibe_gpu::signal::window::gaussian_window_vec3f;

import nibe_gpu::signal::window::gaussian_window_vec4f;

import nibe_gpu::signal::window::lanczos_window_f32;

import nibe_gpu::signal::window::lanczos_window_vec2f;

import nibe_gpu::signal::window::lanczos_window_vec3f;

import nibe_gpu::signal::window::lanczos_window_vec4f;

// Reference values use 30-digit arithmetic (mpmath 1.3), rounded to `f32`.

// The documented `sin` error bound of the Tukey taper, 2 * 2^-11, plus 1e-6
// for rounding.
const tukey_tolerance = 2.0 / 2048.0 + 1e-6;

// The documented bound of the Lanczos window.
const lanczos_tolerance = 1.0 / 4194304.0;

// `exp` is within a few ULP, and its argument a few ULP of its size, so a
// relative tolerance of 1e-6 covers both at these small arguments.
const gaussian_tolerance = 1e-6;

// With a taper of `0.5`, each end tapers over a quarter of the window: a Hann
// rise of `sin²(2πp)` up to `0.25`, then exactly `1`.
@expects(array<bool, 7>(true, true, true, true, true, true, true))
fn test_tukey_window_values_f32() -> array<bool, 7> {
    return array(
            approx_eq_abs_f32(tukey_window_f32(0.0, 0.5), 0.0, tukey_tolerance),
            approx_eq_abs_f32(tukey_window_f32(0.0625, 0.5), 0.14644662, tukey_tolerance),
            approx_eq_abs_f32(tukey_window_f32(0.125, 0.5), 0.5, tukey_tolerance),
            tukey_window_f32(0.25, 0.5) == 1.0,
            tukey_window_f32(0.5, 0.5) == 1.0,
            tukey_window_f32(0.75, 0.5) == 1.0,
            approx_eq_abs_f32(tukey_window_f32(0.9375, 0.5), 0.14644662, tukey_tolerance),
        );
}

// A taper of `1` is the Hann window, `sin²(πp)`, with exactly `1` at the
// centre.
@expects(vec3<bool>(true))
fn test_tukey_window_full_taper_f32() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(tukey_window_f32(0.125, 1.0), 0.14644662, tukey_tolerance),
            approx_eq_abs_f32(tukey_window_f32(0.875, 1.0), 0.14644662, tukey_tolerance),
            tukey_window_f32(0.5, 1.0) == 1.0,
        );
}

// A tiny taper is flat right up to its ends.
@expects(vec3<bool>(true))
fn test_tukey_window_narrow_taper_f32() -> vec3<bool> {
    return vec3(
            tukey_window_f32(0.001, 0.001) == 1.0,
            approx_eq_abs_f32(tukey_window_f32(0.00025, 0.001), 0.5, tukey_tolerance),
            approx_eq_abs_f32(tukey_window_f32(1.0, 0.001), 0.0, tukey_tolerance),
        );
}

// Each lane has its own position and taper.
@expects(vec2<bool>(true))
fn test_tukey_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.125, 0.125);
    let taper = vec2f(0.5, 1.0);
    let expected = vec2f(0.5, 0.14644662);
    return approx_eq_each_vec2f(
            tukey_window_vec2f(position, taper),
            expected,
            tukey_tolerance,
            0.0,
        );
}

// Each lane has its own position and taper.
@expects(vec3<bool>(true))
fn test_tukey_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.125, 0.125, 0.25);
    let taper = vec3f(0.5, 1.0, 0.25);
    let expected = vec3f(0.5, 0.14644662, 1.0);
    return approx_eq_each_vec3f(
            tukey_window_vec3f(position, taper),
            expected,
            tukey_tolerance,
            0.0,
        );
}

// Each lane has its own position and taper.
@expects(vec4<bool>(true))
fn test_tukey_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.125, 0.125, 0.25, 0.875);
    let taper = vec4f(0.5, 1.0, 0.25, 1.0);
    let expected = vec4f(0.5, 0.14644662, 1.0, 0.14644662);
    return approx_eq_each_vec4f(
            tukey_window_vec4f(position, taper),
            expected,
            tukey_tolerance,
            0.0,
        );
}

// The triangular window is exact: doubling the distance to the nearer end.
@expects(array<f32, 7>(0.0, 0.2, 0.5, 1.0, 0.5, 0.25, 0.0))
fn test_triangular_window_values_f32() -> array<f32, 7> {
    return array(
            triangular_window_f32(0.0),
            triangular_window_f32(0.1),
            triangular_window_f32(0.25),
            triangular_window_f32(0.5),
            triangular_window_f32(0.75),
            triangular_window_f32(0.875),
            triangular_window_f32(1.0),
        );
}

@expects(vec2f(0.125, 1.0))
fn test_triangular_window_values_vec2f() -> vec2f {
    return triangular_window_vec2f(vec2f(0.0625, 0.5));
}

@expects(vec3f(0.125, 1.0, 0.5))
fn test_triangular_window_values_vec3f() -> vec3f {
    return triangular_window_vec3f(vec3f(0.0625, 0.5, 0.75));
}

@expects(vec4f(0.125, 1.0, 0.5, 0.0))
fn test_triangular_window_values_vec4f() -> vec4f {
    return triangular_window_vec4f(vec4f(0.0625, 0.5, 0.75, 1.0));
}

// `4q(1 - q)` is exact at these positions.
@expects(array<f32, 6>(0.0, 0.4375, 0.75, 1.0, 0.75, 0.0))
fn test_welch_window_values_f32() -> array<f32, 6> {
    return array(
            welch_window_f32(0.0),
            welch_window_f32(0.125),
            welch_window_f32(0.25),
            welch_window_f32(0.5),
            welch_window_f32(0.75),
            welch_window_f32(1.0),
        );
}

@expects(vec2f(0.234375, 1.0))
fn test_welch_window_values_vec2f() -> vec2f {
    return welch_window_vec2f(vec2f(0.0625, 0.5));
}

@expects(vec3f(0.234375, 1.0, 0.4375))
fn test_welch_window_values_vec3f() -> vec3f {
    return welch_window_vec3f(vec3f(0.0625, 0.5, 0.875));
}

@expects(vec4f(0.234375, 1.0, 0.4375, 0.0))
fn test_welch_window_values_vec4f() -> vec4f {
    return welch_window_vec4f(vec4f(0.0625, 0.5, 0.875, 0.0));
}

// With `sigma` of `0.25`, a position `0.25` from the centre is one standard
// deviation out, `exp(-1/2)`, and an end is two, `exp(-2)`.
@expects(array<bool, 5>(true, true, true, true, true))
fn test_gaussian_window_values_f32() -> array<bool, 5> {
    return array(
            approx_eq_rel_f32(gaussian_window_f32(0.5, 0.25), 1.0, gaussian_tolerance),
            approx_eq_rel_f32(gaussian_window_f32(0.25, 0.25), 0.60653067, gaussian_tolerance),
            approx_eq_rel_f32(gaussian_window_f32(0.75, 0.25), 0.60653067, gaussian_tolerance),
            approx_eq_rel_f32(gaussian_window_f32(0.0, 0.25), 0.13533528, gaussian_tolerance),
            approx_eq_rel_f32(gaussian_window_f32(1.0, 0.25), 0.13533528, gaussian_tolerance),
        );
}

// A narrow bell, `sigma` of 2^-7: two standard deviations out, at
// `0.5 - 2^-6`, the window is `exp(-2)`. The ends are 64 standard deviations
// out, where the exact value, `exp(-2048)`, is far below the smallest `f32`,
// so the result is exactly `0`.
@expects(array<bool, 3>(true, true, true))
fn test_gaussian_window_narrow_f32() -> array<bool, 3> {
    let sigma = 0.0078125;
    return array(
            approx_eq_rel_f32(gaussian_window_f32(0.484375, sigma), 0.13533528, gaussian_tolerance),
            gaussian_window_f32(0.0, sigma) == 0.0,
            gaussian_window_f32(1.0, sigma) == 0.0,
        );
}

// Each lane has its own position and width.
@expects(vec2<bool>(true))
fn test_gaussian_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.25, 0.0);
    let sigma = vec2f(0.25, 0.5);
    let expected = vec2f(0.60653067, 0.60653067);
    return approx_eq_each_vec2f(
            gaussian_window_vec2f(position, sigma),
            expected,
            0.0,
            gaussian_tolerance,
        );
}

// Each lane has its own position and width.
@expects(vec3<bool>(true))
fn test_gaussian_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.25, 0.0, 0.375);
    let sigma = vec3f(0.25, 0.5, 0.25);
    let expected = vec3f(0.60653067, 0.60653067, 0.8824969);
    return approx_eq_each_vec3f(
            gaussian_window_vec3f(position, sigma),
            expected,
            0.0,
            gaussian_tolerance,
        );
}

// Each lane has its own position and width.
@expects(vec4<bool>(true))
fn test_gaussian_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.25, 0.0, 0.375, 1.0);
    let sigma = vec4f(0.25, 0.5, 0.25, 0.25);
    let expected = vec4f(0.60653067, 0.60653067, 0.8824969, 0.13533528);
    return approx_eq_each_vec4f(
            gaussian_window_vec4f(position, sigma),
            expected,
            0.0,
            gaussian_tolerance,
        );
}

// `sinc(2p - 1)`: `2/π` at `0.25`, `sin(π/4) / (π/4)` at `0.375`.
@expects(array<bool, 7>(true, true, true, true, true, true, true))
fn test_lanczos_window_values_f32() -> array<bool, 7> {
    return array(
            approx_eq_abs_f32(lanczos_window_f32(0.0625), 0.13921362, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.125), 0.30010545, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.25), 0.63661975, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.375), 0.9003163, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.4375), 0.97449535, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.5), 1.0, lanczos_tolerance),
            approx_eq_abs_f32(lanczos_window_f32(0.875), 0.30010545, lanczos_tolerance),
        );
}

// The ends are exactly zero, and the window stays positive just inside them.
@expects(vec4<bool>(true))
fn test_lanczos_window_ends_f32() -> vec4<bool> {
    return vec4(
            lanczos_window_f32(0.0) == 0.0,
            lanczos_window_f32(1.0) == 0.0,
            lanczos_window_f32(1e-6) > 0.0,
            lanczos_window_f32(1.0 - 1e-6) > 0.0,
        );
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec2<bool>(true))
fn test_lanczos_window_values_vec2f() -> vec2<bool> {
    let position = vec2f(0.0625, 0.25);
    let expected = vec2f(0.13921362, 0.63661975);
    return approx_eq_each_vec2f(lanczos_window_vec2f(position), expected, lanczos_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec3<bool>(true))
fn test_lanczos_window_values_vec3f() -> vec3<bool> {
    let position = vec3f(0.0625, 0.25, 0.5);
    let expected = vec3f(0.13921362, 0.63661975, 1.0);
    return approx_eq_each_vec3f(lanczos_window_vec3f(position), expected, lanczos_tolerance, 0.0);
}

// Each lane is at a different position, so swapped or shared lanes fail.
@expects(vec4<bool>(true))
fn test_lanczos_window_values_vec4f() -> vec4<bool> {
    let position = vec4f(0.0625, 0.25, 0.5, 0.625);
    let expected = vec4f(0.13921362, 0.63661975, 1.0, 0.9003163);
    return approx_eq_each_vec4f(lanczos_window_vec4f(position), expected, lanczos_tolerance, 0.0);
}
