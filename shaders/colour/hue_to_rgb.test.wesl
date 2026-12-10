// Generated from src/shaders/colour/hue_to_rgb.test.wesl.j2. Do not edit.
import nibe_gpu::colour::hsl_hsv::hue_to_rgb_vec3f;
import nibe_gpu::math::float::comparison::{approx_eq_each_vec3f, approx_eq_vec3f};

// Expected values were worked out by hand and checked in double precision.
// The tolerance is the documented bound plus 1e-7, which covers rounding the
// inputs and expected literals to `f32`.
const rgb_tol = 2.1e-6;

@expects(vec3<bool>(true))
fn test_hue_to_rgb_orange_vec3f() -> vec3<bool> {
    // Hue 1/12 lies between red and yellow, so each channel takes a different
    // part of its trapezoid: full, rising halfway, and off.
    return approx_eq_each_vec3f(hue_to_rgb_vec3f(1.0 / 12.0), vec3f(1.0, 0.5, 0.0), rgb_tol, 0.0);
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_hue_to_rgb_primaries_and_secondaries_vec3f() -> array<bool, 6> {
    // Each sixth of a turn is a primary or secondary colour, in wheel order.
    return array(
            approx_eq_vec3f(hue_to_rgb_vec3f(0.0), vec3f(1.0, 0.0, 0.0), rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(1.0 / 6.0), vec3f(1.0, 1.0, 0.0), rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(1.0 / 3.0), vec3f(0.0, 1.0, 0.0), rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(0.5), vec3f(0.0, 1.0, 1.0), rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(2.0 / 3.0), vec3f(0.0, 0.0, 1.0), rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(5.0 / 6.0), vec3f(1.0, 0.0, 1.0), rgb_tol, 0.0),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_hue_to_rgb_wraps_any_hue_vec3f() -> array<bool, 8> {
    // Quarter-turn hues plus whole turns, all exactly representable, give
    // chartreuse (0.5, 1, 0); most lie well outside [-1, 2]. A tiny negative
    // hue, which `fract` may round up to a whole turn, is red, and so are
    // whole-number hues of 2^23 and 2^24: adding the green and blue offsets
    // to them unreduced would round to other colours.
    let chartreuse = vec3f(0.5, 1.0, 0.0);
    let red = vec3f(1.0, 0.0, 0.0);
    return array(
            approx_eq_vec3f(hue_to_rgb_vec3f(-0.75), chartreuse, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(7.25), chartreuse, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(-6.75), chartreuse, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(-100.75), chartreuse, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(4096.25), chartreuse, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(-1e-9), red, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(8388609.0), red, rgb_tol, 0.0),
            approx_eq_vec3f(hue_to_rgb_vec3f(16777216.0), red, rgb_tol, 0.0),
        );
}
