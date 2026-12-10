// Generated from src/shaders/sampling/filter_cubic_weights.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::filter_weights::{
    catmull_rom_weights,
    cubic_bspline_weights,
    filter_taps_2d
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f, approx_eq_f32};

// Each weight is at most one and takes a few roundings of about 6e-8 each,
// including the rounding of the constant 2/3.
const weight_tolerance = 3e-7;

// Moments multiply each weight by its offset from the coordinate, up to 3
// texels, or its square, up to 9, which scales the weights' rounding.
const first_moment_tolerance = 1e-6;
const second_moment_tolerance = 3e-6;

// Tap positions relative to the centre of `base`.
const tap_offsets = vec4f(-1.0, 0.0, 1.0, 2.0);

@expects(vec4<bool>(true))
fn test_cubic_bspline_weights_values() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec4f(
                cubic_bspline_weights(0.0),
                vec4f(0.16666667, 0.6666667, 0.16666667, 0.0),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_weights(0.5),
                vec4f(0.020833334, 0.47916666, 0.47916666, 0.020833334),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_weights(1.0),
                vec4f(0.0, 0.16666667, 0.6666667, 0.16666667),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                cubic_bspline_weights(0.25),
                vec4f(0.0703125, 0.61197917, 0.31510417, 0.0026041667),
                weight_tolerance,
            ),
        );
}

// The cubic B-spline sums to one, is centred on the coordinate, and has a
// variance of 1/3 texel squared, at every fraction.
fn bspline_moments_hold(fraction: f32) -> bool {
    let weights = cubic_bspline_weights(fraction);
    let offsets = tap_offsets - fraction;
    return all(weights >= vec4f(0.0))
        && approx_eq_abs_f32(dot(weights, vec4f(1.0)), 1.0, weight_tolerance)
        && approx_eq_abs_f32(dot(weights, offsets), 0.0, first_moment_tolerance)
        && approx_eq_abs_f32(dot(weights, offsets * offsets), 0.33333334, second_moment_tolerance);
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_weights_moments() -> vec4<bool> {
    return vec4(
            bspline_moments_hold(0.1),
            bspline_moments_hold(0.3),
            bspline_moments_hold(0.7),
            bspline_moments_hold(0.95),
        );
}

// At texel centres the weights pick out a single texel exactly.
@expects(vec2<bool>(true))
fn test_catmull_rom_weights_ends() -> vec2<bool> {
    return vec2(
            all(catmull_rom_weights(0.0) == vec4f(0.0, 1.0, 0.0, 0.0)),
            all(catmull_rom_weights(1.0) == vec4f(0.0, 0.0, 1.0, 0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_catmull_rom_weights_values() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                catmull_rom_weights(0.5),
                vec4f(-0.0625, 0.5625, 0.5625, -0.0625),
                weight_tolerance,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_weights(0.25),
                vec4f(-0.0703125, 0.8671875, 0.2265625, -0.0234375),
                weight_tolerance,
            ),
        );
}

// Catmull–Rom sums to one and reproduces lines and parabolas through the
// texels, so its first and second moments about the coordinate are zero.
fn catmull_rom_moments_hold(fraction: f32) -> bool {
    let weights = catmull_rom_weights(fraction);
    let offsets = tap_offsets - fraction;
    return weights.x <= 0.0 && weights.w <= 0.0
        && approx_eq_abs_f32(dot(weights, vec4f(1.0)), 1.0, weight_tolerance)
        && approx_eq_abs_f32(dot(weights, offsets), 0.0, first_moment_tolerance)
        && approx_eq_abs_f32(dot(weights, offsets * offsets), 0.0, second_moment_tolerance);
}

@expects(vec4<bool>(true))
fn test_catmull_rom_weights_moments() -> vec4<bool> {
    return vec4(
            catmull_rom_moments_hold(0.1),
            catmull_rom_moments_hold(0.3),
            catmull_rom_moments_hold(0.7),
            catmull_rom_moments_hold(0.95),
        );
}

// A quadratic with a cross term, whose texel `(i, j)` has its centre at
// `(i + 0.5, j + 0.5)`.
fn quadratic(x: f32, y: f32) -> f32 {
    return 0.5 * x * x - 2.0 * x * y + 3.0 * y * y + x - 4.0 * y + 2.0;
}

// The full 4×4 Catmull–Rom filter of texels sampled from a quadratic gives the
// quadratic itself at the coordinate. Texel values reach about 150, and the
// sum of 16 rounded products stays within 1e-5 relative.
fn catmull_rom_reproduces_quadratic(texel: vec2f) -> bool {
    let taps = filter_taps_2d(texel);
    let wx = catmull_rom_weights(taps.fraction.x);
    let wy = catmull_rom_weights(taps.fraction.y);
    var sum = 0.0;
    for(var j = 0i; j < 4i; j++) {
        for(var k = 0i; k < 4i; k++) {
            let at = taps.base + vec2i(k - 1i, j - 1i);
            sum += wx[k] * wy[j] * quadratic(f32(at.x), f32(at.y));
        }
    }
    let centred = texel - 0.5;
    return approx_eq_f32(sum, quadratic(centred.x, centred.y), 1e-5, 1e-5);
}

@expects(vec3<bool>(true))
fn test_catmull_rom_weights_reproduce_quadratic() -> vec3<bool> {
    return vec3(
            catmull_rom_reproduces_quadratic(vec2f(3.3, 5.8)),
            catmull_rom_reproduces_quadratic(vec2f(-2.6, 1.15)),
            catmull_rom_reproduces_quadratic(vec2f(7.95, -3.4)),
        );
}
