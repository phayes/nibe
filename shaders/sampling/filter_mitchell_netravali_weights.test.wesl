// Generated from src/shaders/sampling/filter_mitchell_netravali_weights.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::filter_weights::{
    catmull_rom_derivative_weights,
    catmull_rom_weights,
    cubic_bspline_derivative_weights,
    cubic_bspline_weights,
    mitchell_netravali_derivative_weights,
    mitchell_netravali_weights
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f};

// Weights are at most 1 and derivative weights at most about 1.4 in
// magnitude, for the parameters tested. Each takes a few roundings of about
// 1e-7, including those of the parameters and constants such as 1/3.
const weight_tolerance = 5e-7;

// Comparing two computed results allows the rounding of both.
const pair_tolerance = 1e-6;

// Moments multiply each weight by its offset from the coordinate, up to 2
// texels, which scales the weights' rounding.
const first_moment_tolerance = 2e-6;

// Tap positions relative to the centre of `base`.
const tap_offsets = vec4f(-1.0, 0.0, 1.0, 2.0);

// The five-point difference step, as in the B-spline and Catmull–Rom
// derivative tests: exact for cubics, leaving 24 times the weights' rounding.
const step = 0.0625;
const difference_tolerance = 1e-5;

const third = 1.0 / 3.0;

// Mitchell and Netravali's recommended filter, `b` and `c` of 1/3.
@expects(vec4<bool>(true))
fn test_mitchell_netravali_weights_recommended_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.0, third, third),
                vec4f(0.055555556, 0.8888889, 0.055555556, 0.0),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.25, third, third),
                vec4f(-0.0234375, 0.7821181, 0.2560764, -0.014756944),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.5, third, third),
                vec4f(-0.034722224, 0.5347222, 0.5347222, -0.034722224),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(1.0, third, third),
                vec4f(0.0, 0.055555556, 0.8888889, 0.055555556),
                weight_tolerance,
            ),
        );
}

// Keys' cubic with `a` of -3/4, and a filter off the `b + 2c = 1` line.
@expects(vec4<bool>(true))
fn test_mitchell_netravali_weights_other_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.25, 0.0, 0.75),
                vec4f(-0.10546875, 0.87890625, 0.26171875, -0.03515625),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.5, 0.0, 0.75),
                vec4f(-0.09375, 0.59375, 0.59375, -0.09375),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.0, 0.6, 0.1),
                vec4f(0.1, 0.8, 0.1, 0.0),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_weights(0.3, 0.6, 0.1),
                vec4f(0.0196, 0.674, 0.31, -0.0036),
                weight_tolerance,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_mitchell_netravali_derivative_weights_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.25, third, third),
                vec4f(-0.15625, -0.78125, 1.03125, -0.09375),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.5, third, third),
                vec4f(0.041666668, -1.125, 1.125, -0.041666668),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.0, 0.0, 0.75),
                vec4f(-0.75, 0.0, 0.75, 0.0),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.3, 0.6, 0.1),
                vec4f(-0.154, -0.75, 0.91, -0.006),
                weight_tolerance,
            ),
        );
}

// `(1, 0)` is the cubic B-spline and `(0, 1/2)` is Catmull–Rom, for both the
// weights and their derivatives.
fn matches_named_filters(fraction: f32) -> bool {
    return approx_eq_abs_vec4f(
            mitchell_netravali_weights(fraction, 1.0, 0.0),
            cubic_bspline_weights(fraction),
            pair_tolerance,
        ) && approx_eq_abs_vec4f(
            mitchell_netravali_weights(fraction, 0.0, 0.5),
            catmull_rom_weights(fraction),
            pair_tolerance,
        ) && approx_eq_abs_vec4f(
            mitchell_netravali_derivative_weights(fraction, 1.0, 0.0),
            cubic_bspline_derivative_weights(fraction),
            pair_tolerance,
        ) && approx_eq_abs_vec4f(
            mitchell_netravali_derivative_weights(fraction, 0.0, 0.5),
            catmull_rom_derivative_weights(fraction),
            pair_tolerance,
        );
}

@expects(vec4<bool>(true))
fn test_mitchell_netravali_weights_match_named_filters() -> vec4<bool> {
    return vec4(
            matches_named_filters(0.1),
            matches_named_filters(0.3),
            matches_named_filters(0.7),
            matches_named_filters(0.95),
        );
}

// For any `b` and `c`, the weights sum to one and the derivative weights to
// zero. The first moment about the coordinate is
// `fraction (fraction - 1) (2 fraction - 1) (b + 2c - 1)`, zero only on the
// line `b + 2c = 1`.
fn sums_and_moment_hold(fraction: f32, b: f32, c: f32, first_moment: f32) -> bool {
    let weights = mitchell_netravali_weights(fraction, b, c);
    let slopes = mitchell_netravali_derivative_weights(fraction, b, c);
    return approx_eq_abs_f32(dot(weights, vec4f(1.0)), 1.0, weight_tolerance)
        && approx_eq_abs_f32(dot(slopes, vec4f(1.0)), 0.0, weight_tolerance) && approx_eq_abs_f32(
            dot(weights, tap_offsets - fraction),
            first_moment,
            first_moment_tolerance,
        );
}

@expects(vec4<bool>(true))
fn test_mitchell_netravali_weights_sums_and_moment() -> vec4<bool> {
    return vec4(
            sums_and_moment_hold(0.2, 0.0, 0.75, 0.048),
            sums_and_moment_hold(0.7, 0.0, 0.75, -0.042),
            sums_and_moment_hold(0.2, 0.6, 0.1, -0.0192),
            sums_and_moment_hold(0.7, third, third, 0.0),
        );
}

// At the edge of the `b` and `c` domain, the documented rounding bounds,
// `2e-6` and `5e-6` times the largest of 1, `abs(b)` and `abs(c)`, which is 16.
const edge_weight_tolerance = 3.2e-5;
const edge_slope_tolerance = 8e-5;

fn edge_holds(b: f32, c: f32, weights: vec4f, slopes: vec4f) -> bool {
    let actual_weights = mitchell_netravali_weights(0.3, b, c);
    let actual_slopes = mitchell_netravali_derivative_weights(0.3, b, c);
    return approx_eq_abs_vec4f(actual_weights, weights, edge_weight_tolerance)
        && approx_eq_abs_vec4f(actual_slopes, slopes, edge_slope_tolerance)
        && approx_eq_abs_f32(dot(actual_weights, vec4f(1.0)), 1.0, edge_weight_tolerance)
        && approx_eq_abs_f32(dot(actual_slopes, vec4f(1.0)), 0.0, edge_slope_tolerance);
}

@expects(vec2<bool>(true))
fn test_mitchell_netravali_weights_domain_edge() -> vec2<bool> {
    return vec2(
            edge_holds(
                16.0,
                -16.0,
                vec4f(3.2666667, -3.3253333, -0.021333333, 1.08),
                vec4f(-2.8, 6.18, -9.38, 6.0),
            ),
            edge_holds(
                -16.0,
                16.0,
                vec4f(-3.2666667, 4.8933333, 0.45333333, -1.08),
                vec4f(2.8, -8.7, 11.9, -6.0),
            ),
        );
}

// The five-point difference of the value weights around `fraction`, which
// must lie from `2 * step` to `1 - 2 * step` so every point stays on one
// cubic piece.
fn difference(fraction: f32, b: f32, c: f32) -> vec4f {
    let far = mitchell_netravali_weights(fraction + 2.0 * step, b, c)
        - mitchell_netravali_weights(fraction - 2.0 * step, b, c);
    let near = mitchell_netravali_weights(fraction + step, b, c)
        - mitchell_netravali_weights(fraction - step, b, c);
    return (8.0 * near - far) / (12.0 * step);
}

// The derivative weights are the derivatives of the value weights.
@expects(vec3<bool>(true))
fn test_mitchell_netravali_derivative_weights_match_difference() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.3, third, third),
                difference(0.3, third, third),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.55, 0.0, 0.75),
                difference(0.55, 0.0, 0.75),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                mitchell_netravali_derivative_weights(0.8, 0.6, 0.1),
                difference(0.8, 0.6, 0.1),
                difference_tolerance,
            ),
        );
}

// A `fraction` of 1 gives the weights and slopes of the next `base` with a
// `fraction` of 0, shifted down one tap, for any `b` and `c`.
fn continuous_across_centre(b: f32, c: f32) -> bool {
    let at_zero = mitchell_netravali_weights(0.0, b, c);
    let slopes_at_zero = mitchell_netravali_derivative_weights(0.0, b, c);
    return approx_eq_abs_vec4f(
            mitchell_netravali_weights(1.0, b, c),
            vec4f(0.0, at_zero.xyz),
            pair_tolerance,
        ) && at_zero.w == 0.0 && approx_eq_abs_vec4f(
            mitchell_netravali_derivative_weights(1.0, b, c),
            vec4f(0.0, slopes_at_zero.xyz),
            pair_tolerance,
        ) && slopes_at_zero.w == 0.0;
}

@expects(vec3<bool>(true))
fn test_mitchell_netravali_weights_continuous_across_centres() -> vec3<bool> {
    return vec3(
            continuous_across_centre(third, third),
            continuous_across_centre(0.0, 0.75),
            continuous_across_centre(0.6, 0.1),
        );
}
