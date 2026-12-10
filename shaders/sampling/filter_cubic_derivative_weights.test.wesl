// Generated from src/shaders/sampling/filter_cubic_derivative_weights.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::filter_weights::{
    catmull_rom_derivative_weights,
    catmull_rom_weights,
    cubic_bspline_derivative_weights,
    cubic_bspline_second_derivative_weights,
    cubic_bspline_weights,
    filter_taps_2d
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f};

// Each derivative weight is at most 11/8 in magnitude and takes a few
// roundings of about 1e-7 each.
const slope_tolerance = 5e-7;

// Moments multiply each weight by its offset from the coordinate, up to 2
// texels, or its square, up to 4, which scales the weights' rounding.
const first_moment_tolerance = 2e-6;
const second_moment_tolerance = 4e-6;

// Tap positions relative to the centre of `base`.
const tap_offsets = vec4f(-1.0, 0.0, 1.0, 2.0);

// The five-point difference step. The difference is exact for cubics, so only
// rounding remains: each weight is off by up to about 2e-7, including the
// rounding of `fraction ± step`, and the stencil multiplies that by
// (1 + 8 + 8 + 1) / (12 * step) = 24.
const step = 0.0625;
const difference_tolerance = 1e-5;

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_weights_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.0),
                vec4f(-0.5, 0.0, 0.5, 0.0),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.5),
                vec4f(-0.125, -0.625, 0.625, 0.125),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(1.0),
                vec4f(0.0, -0.5, 0.0, 0.5),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.25),
                vec4f(-0.28125, -0.40625, 0.65625, 0.03125),
                slope_tolerance,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_derivative_weights_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.0),
                vec4f(-0.5, 0.0, 0.5, 0.0),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.5),
                vec4f(0.125, -1.375, 1.375, -0.125),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(1.0),
                vec4f(0.0, -0.5, 0.0, 0.5),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.25),
                vec4f(-0.09375, -0.96875, 1.21875, -0.15625),
                slope_tolerance,
            ),
        );
}

// The derivative weights sum to zero, give a slope of one for texels on a
// line, and give the slope of a parabola through the texels, so their
// second moment about the coordinate is zero. Both filters reproduce the
// slope of a parabola: Catmull–Rom reproduces the parabola itself, and the
// B-spline reproduces it plus a constant.
fn derivative_moments_hold(slopes: vec4f, fraction: f32) -> bool {
    let offsets = tap_offsets - fraction;
    return approx_eq_abs_f32(dot(slopes, vec4f(1.0)), 0.0, slope_tolerance)
        && approx_eq_abs_f32(dot(slopes, offsets), 1.0, first_moment_tolerance)
        && approx_eq_abs_f32(dot(slopes, offsets * offsets), 0.0, second_moment_tolerance);
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_weights_moments() -> vec4<bool> {
    return vec4(
            derivative_moments_hold(cubic_bspline_derivative_weights(0.1), 0.1),
            derivative_moments_hold(cubic_bspline_derivative_weights(0.3), 0.3),
            derivative_moments_hold(cubic_bspline_derivative_weights(0.7), 0.7),
            derivative_moments_hold(cubic_bspline_derivative_weights(0.95), 0.95),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_derivative_weights_moments() -> vec4<bool> {
    return vec4(
            derivative_moments_hold(catmull_rom_derivative_weights(0.1), 0.1),
            derivative_moments_hold(catmull_rom_derivative_weights(0.3), 0.3),
            derivative_moments_hold(catmull_rom_derivative_weights(0.7), 0.7),
            derivative_moments_hold(catmull_rom_derivative_weights(0.95), 0.95),
        );
}

// The five-point difference of the value weights around `fraction`, which
// must lie from `2 * step` to `1 - 2 * step` so every point stays on one
// cubic piece.
fn bspline_difference(fraction: f32) -> vec4f {
    let far = cubic_bspline_weights(fraction + 2.0 * step)
        - cubic_bspline_weights(fraction - 2.0 * step);
    let near = cubic_bspline_weights(fraction + step) - cubic_bspline_weights(fraction - step);
    return (8.0 * near - far) / (12.0 * step);
}

fn catmull_rom_difference(fraction: f32) -> vec4f {
    let far = catmull_rom_weights(fraction + 2.0 * step)
        - catmull_rom_weights(fraction - 2.0 * step);
    let near = catmull_rom_weights(fraction + step) - catmull_rom_weights(fraction - step);
    return (8.0 * near - far) / (12.0 * step);
}

// The derivative weights are the derivatives of the value weights.
@expects(vec3<bool>(true))
fn test_cubic_bspline_derivative_weights_match_difference() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.3),
                bspline_difference(0.3),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.55),
                bspline_difference(0.55),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_derivative_weights(0.8),
                bspline_difference(0.8),
                difference_tolerance,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_catmull_rom_derivative_weights_match_difference() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.3),
                catmull_rom_difference(0.3),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.55),
                catmull_rom_difference(0.55),
                difference_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_weights(0.8),
                catmull_rom_difference(0.8),
                difference_tolerance,
            ),
        );
}

// A quadratic with a cross term, whose texel `(i, j)` has its centre at
// `(i + 0.5, j + 0.5)`, and its gradient.
fn quadratic(x: f32, y: f32) -> f32 {
    return 0.5 * x * x - 2.0 * x * y + 3.0 * y * y + x - 4.0 * y + 2.0;
}

fn quadratic_gradient(x: f32, y: f32) -> vec2f {
    return vec2f(x - 2.0 * y + 1.0, -2.0 * x + 6.0 * y - 4.0);
}

// The 4×4 Catmull–Rom gradient of texels sampled from a quadratic, with
// derivative weights on one axis and value weights on the other, is the
// quadratic's gradient at the coordinate. Texel values reach about 150 and
// the weight products' magnitudes sum to under 4, so the 16 products add up
// to at most about 600 in magnitude, and a few roundings of each leave errors
// near 1e-4.
fn catmull_rom_gradient_matches_quadratic(texel: vec2f) -> bool {
    let taps = filter_taps_2d(texel);
    let wx = catmull_rom_weights(taps.fraction.x);
    let wy = catmull_rom_weights(taps.fraction.y);
    let dx = catmull_rom_derivative_weights(taps.fraction.x);
    let dy = catmull_rom_derivative_weights(taps.fraction.y);
    var gradient = vec2f(0.0);
    for(var j = 0i; j < 4i; j++) {
        for(var k = 0i; k < 4i; k++) {
            let at = taps.base + vec2i(k - 1i, j - 1i);
            gradient += vec2f(dx[k] * wy[j], wx[k] * dy[j]) * quadratic(f32(at.x), f32(at.y));
        }
    }
    let centred = texel - 0.5;
    let expected = quadratic_gradient(centred.x, centred.y);
    return approx_eq_abs_f32(gradient.x, expected.x, 5e-4)
        && approx_eq_abs_f32(gradient.y, expected.y, 5e-4);
}

@expects(vec3<bool>(true))
fn test_catmull_rom_derivative_weights_gradient_of_quadratic() -> vec3<bool> {
    return vec3(
            catmull_rom_gradient_matches_quadratic(vec2f(3.3, 5.8)),
            catmull_rom_gradient_matches_quadratic(vec2f(-2.6, 1.15)),
            catmull_rom_gradient_matches_quadratic(vec2f(7.95, -3.4)),
        );
}

// The second-derivative weights at a texel centre, halfway, at the far end
// and at a quarter. Every weight is a small multiple of 1/4, so one rounding
// at most remains.
@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_weights_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.0),
                vec4f(1.0, -2.0, 1.0, 0.0),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.5),
                vec4f(0.5, -0.5, -0.5, 0.5),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(1.0),
                vec4f(0.0, 1.0, -2.0, 1.0),
                slope_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.25),
                vec4f(0.75, -1.25, 0.25, 0.25),
                slope_tolerance,
            ),
        );
}

// The second-derivative weights sum to zero, give zero for texels on a line,
// two for texels on the parabola `x^2` about the coordinate, and zero for the
// cubic `x^3` about it, whose second derivative there is zero. The moments
// multiply weights of up to 2 in magnitude by offsets of up to 2, 4 and 8.
fn second_derivative_moments_hold(curvatures: vec4f, fraction: f32) -> vec4<bool> {
    let offsets = tap_offsets - fraction;
    return vec4(
            approx_eq_abs_f32(dot(curvatures, vec4f(1.0)), 0.0, slope_tolerance),
            approx_eq_abs_f32(dot(curvatures, offsets), 0.0, first_moment_tolerance),
            approx_eq_abs_f32(
                dot(curvatures, offsets * offsets),
                2.0,
                2.0 * second_moment_tolerance,
            ),
            approx_eq_abs_f32(
                dot(curvatures, offsets * offsets * offsets),
                0.0,
                4.0 * second_moment_tolerance,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_weights_moments() -> vec4<bool> {
    return second_derivative_moments_hold(cubic_bspline_second_derivative_weights(0.1), 0.1)
        & second_derivative_moments_hold(cubic_bspline_second_derivative_weights(0.3), 0.3)
        & second_derivative_moments_hold(cubic_bspline_second_derivative_weights(0.7), 0.7)
        & second_derivative_moments_hold(cubic_bspline_second_derivative_weights(0.95), 0.95);
}

// The derivative weights are quadratic in `fraction`, so their central
// difference is exact and only rounding remains: each derivative weight is
// off by up to about 2e-7, including the rounding of `fraction ± step`, and
// the difference divides two of those by `2 * step`, or 1/8.
fn bspline_slope_difference(fraction: f32) -> vec4f {
    let forward = cubic_bspline_derivative_weights(fraction + step);
    let backward = cubic_bspline_derivative_weights(fraction - step);
    return (forward - backward) / (2.0 * step);
}

// The second-derivative weights are the derivatives of the derivative
// weights.
@expects(vec3<bool>(true))
fn test_cubic_bspline_second_derivative_weights_match_difference() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.3),
                bspline_slope_difference(0.3),
                5e-6,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.55),
                bspline_slope_difference(0.55),
                5e-6,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_second_derivative_weights(0.8),
                bspline_slope_difference(0.8),
                5e-6,
            ),
        );
}

// A cubic with cross terms, whose texel `(i, j)` has its centre at
// `(i + 0.5, j + 0.5)`, and its second derivatives along `x` and along `y`.
fn cubic(x: f32, y: f32) -> f32 {
    return 0.125 * x * x * x - 0.5 * x * x * y + 0.75 * x * y * y - 0.25 * y * y * y + x * x
        - 2.0 * x * y + 3.0 * y * y + x - y + 1.0;
}

fn cubic_curvatures(x: f32, y: f32) -> vec2f {
    return vec2f(0.75 * x - y + 2.0, 1.5 * x - 1.5 * y + 6.0);
}

// The diagonal of the 4×4 B-spline Hessian of texels sampled from a cubic,
// with second-derivative weights on one axis and value weights on the other,
// is the cubic's second derivatives at the coordinate. The second derivatives
// are linear, so blurring them along the other axis leaves them unchanged.
// Texel values stay below about 200 and the weight products' magnitudes sum
// to at most 4, so the 16 products add up to at most about 800 in magnitude,
// and a few roundings of each leave errors near 2e-4.
fn bspline_curvatures_match_cubic(texel: vec2f) -> bool {
    let taps = filter_taps_2d(texel);
    let wx = cubic_bspline_weights(taps.fraction.x);
    let wy = cubic_bspline_weights(taps.fraction.y);
    let cx = cubic_bspline_second_derivative_weights(taps.fraction.x);
    let cy = cubic_bspline_second_derivative_weights(taps.fraction.y);
    var curvatures = vec2f(0.0);
    for(var j = 0i; j < 4i; j++) {
        for(var k = 0i; k < 4i; k++) {
            let at = taps.base + vec2i(k - 1i, j - 1i);
            curvatures += vec2f(cx[k] * wy[j], wx[k] * cy[j]) * cubic(f32(at.x), f32(at.y));
        }
    }
    let centred = texel - 0.5;
    let expected = cubic_curvatures(centred.x, centred.y);
    return approx_eq_abs_f32(curvatures.x, expected.x, 5e-4)
        && approx_eq_abs_f32(curvatures.y, expected.y, 5e-4);
}

@expects(vec3<bool>(true))
fn test_cubic_bspline_second_derivative_weights_hessian_of_cubic() -> vec3<bool> {
    return vec3(
            bspline_curvatures_match_cubic(vec2f(2.3, 4.8)),
            bspline_curvatures_match_cubic(vec2f(-2.6, 1.15)),
            bspline_curvatures_match_cubic(vec2f(3.95, -1.4)),
        );
}
