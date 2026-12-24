// Generated from src/shaders/math/dual_functions.test.wesl.j2. Do not edit.
// Expected values are decimal literals, computed in double precision from the
// textbook derivative of each function.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};

import nibe_gpu::math::dual::{
    dual_acos_2d,
    dual_asin_2d,
    dual_atan2_2d,
    dual_atan_2d,
    dual_constant_2d,
    dual_cos_2d,
    dual_div_2d,
    dual_exp_2d,
    dual_length_2d,
    dual_log_2d,
    dual_mix_2d,
    dual_mul_2d,
    dual_point_2d,
    dual_pow_2d,
    dual_sin_2d,
    dual_tan_2d
};

import nibe_gpu::math::dual::{
    dual_acos_3d,
    dual_asin_3d,
    dual_atan2_3d,
    dual_atan_3d,
    dual_constant_3d,
    dual_cos_3d,
    dual_div_3d,
    dual_exp_3d,
    dual_length_3d,
    dual_log_3d,
    dual_mix_3d,
    dual_mul_3d,
    dual_point_3d,
    dual_pow_3d,
    dual_sin_3d,
    dual_tan_3d
};

// WGSL bounds `sin` and `cos` to 2^-11, about 4.9e-4. The input derivatives
// reach 3 in magnitude, which makes that 1.5e-3.
const sin_cos_tol = 0.002;

// `tan` combines both errors, and its slope squares the result: about 4.2e-3.
const tan_tol = 0.005;

// `atan` and `atan2` are within 4096 ULP, at most 4.9e-4 for angles up to π.
// `asin` and `acos` are built from them.
const inverse_tol = 0.0006;

// `exp` and `log` are within a few ULP. Results here stay below 8.
const exp_log_tol = 0.00001;

// `pow` is within about 2e-6 of its value here, for results up to 60.
const pow_tol = 0.0005;

// Central differences with this step differ from the exact gradient of the
// formula tested here by less than 1e-4. Rounding in values below 1 adds a few
// times 1e-7, divided by twice the step.
const difference_step = 0.015625;
const difference_tol = 0.0005;

@expects(true)
fn test_dual_sin_2d() -> bool {
    let result = dual_sin_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.5646425, 1.6506712, -2.4760067), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_2d() -> bool {
    let result = dual_cos_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.8253356, -1.129285, 1.6939274), sin_cos_tol);
}

@expects(true)
fn test_dual_tan_2d() -> bool {
    let result = dual_tan_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.6841368, 2.9360864, -4.4041295), tan_tol);
}

@expects(true)
fn test_dual_asin_2d() -> bool {
    let result = dual_asin_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.6435011, 2.5, -3.75), inverse_tol);
}

@expects(true)
fn test_dual_acos_2d() -> bool {
    let result = dual_acos_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.9272952, -2.5, 3.75), inverse_tol);
}

@expects(true)
fn test_dual_atan_2d() -> bool {
    let result = dual_atan_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.5404195, 1.4705882, -2.2058823), inverse_tol);
}

@expects(true)
fn test_dual_exp_2d() -> bool {
    let result = dual_exp_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(1.8221188, 3.6442375, -5.4663563), exp_log_tol);
}

@expects(true)
fn test_dual_log_2d() -> bool {
    let result = dual_log_2d(vec3f(0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.51082563, 3.3333333, -5.0), exp_log_tol);
}

@expects(true)
fn test_dual_sin_negative_2d() -> bool {
    let result = dual_sin_2d(vec3f(-2.5, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.5984721, -1.6022872, 2.403431), sin_cos_tol);
}

@expects(true)
fn test_dual_sin_zero_2d() -> bool {
    let result = dual_sin_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, 2.0, -3.0), sin_cos_tol);
}

@expects(true)
fn test_dual_sin_half_pi_2d() -> bool {
    let result = dual_sin_2d(vec3f(1.5707964, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(1.0, 0.0, 0.0), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_negative_2d() -> bool {
    let result = dual_cos_2d(vec3f(-2.5, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.8011436, 1.1969442, -1.7954165), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_zero_2d() -> bool {
    let result = dual_cos_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(1.0, 0.0, 0.0), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_half_pi_2d() -> bool {
    let result = dual_cos_2d(vec3f(1.5707964, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, -2.0, 3.0), sin_cos_tol);
}

@expects(true)
fn test_dual_tan_negative_2d() -> bool {
    let result = dual_tan_2d(vec3f(-0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.6841368, 2.9360864, -4.4041295), tan_tol);
}

@expects(true)
fn test_dual_tan_zero_2d() -> bool {
    let result = dual_tan_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, 2.0, -3.0), tan_tol);
}

@expects(true)
fn test_dual_asin_negative_2d() -> bool {
    let result = dual_asin_2d(vec3f(-0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.6435011, 2.5, -3.75), inverse_tol);
}

@expects(true)
fn test_dual_asin_zero_2d() -> bool {
    let result = dual_asin_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, 2.0, -3.0), inverse_tol);
}

@expects(true)
fn test_dual_acos_negative_2d() -> bool {
    let result = dual_acos_2d(vec3f(-0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(2.2142975, -2.5, 3.75), inverse_tol);
}

@expects(true)
fn test_dual_acos_zero_2d() -> bool {
    let result = dual_acos_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(1.5707964, -2.0, 3.0), inverse_tol);
}

@expects(true)
fn test_dual_atan_negative_2d() -> bool {
    let result = dual_atan_2d(vec3f(-0.6, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(-0.5404195, 1.4705882, -2.2058823), inverse_tol);
}

@expects(true)
fn test_dual_atan_zero_2d() -> bool {
    let result = dual_atan_2d(vec3f(0.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, 2.0, -3.0), inverse_tol);
}

// The slope is infinite at both ends. The last two inputs lie beyond them.
@expects(vec4<bool>(true))
fn test_dual_asin_ends_2d() -> vec4<bool> {
    let low = vec3f(-1.5707964, 0.0, 0.0);
    let high = vec3f(1.5707964, 0.0, 0.0);
    return vec4(
            approx_eq_abs_vec3f(dual_asin_2d(vec3f(-1.0, 2.0, -3.0)), low, inverse_tol),
            approx_eq_abs_vec3f(dual_asin_2d(vec3f(1.0, 2.0, -3.0)), high, inverse_tol),
            approx_eq_abs_vec3f(dual_asin_2d(vec3f(-1.25, 2.0, -3.0)), low, inverse_tol),
            approx_eq_abs_vec3f(dual_asin_2d(vec3f(1.25, 2.0, -3.0)), high, inverse_tol),
        );
}

// The slope is infinite at both ends. The last two inputs lie beyond them.
@expects(vec4<bool>(true))
fn test_dual_acos_ends_2d() -> vec4<bool> {
    let low = vec3f(3.1415927, 0.0, 0.0);
    let high = vec3f(0.0, 0.0, 0.0);
    return vec4(
            approx_eq_abs_vec3f(dual_acos_2d(vec3f(-1.0, 2.0, -3.0)), low, inverse_tol),
            approx_eq_abs_vec3f(dual_acos_2d(vec3f(1.0, 2.0, -3.0)), high, inverse_tol),
            approx_eq_abs_vec3f(dual_acos_2d(vec3f(-1.25, 2.0, -3.0)), low, inverse_tol),
            approx_eq_abs_vec3f(dual_acos_2d(vec3f(1.25, 2.0, -3.0)), high, inverse_tol),
        );
}

// Points (-3, 4), (-3, -4) and (0, 2), which reach both signs of the angle and
// a zero x.
@expects(vec3<bool>(true))
fn test_dual_atan2_2d() -> vec3<bool> {
    let x = vec3f(-3.0, 1.0, 3.0);
    let above = dual_atan2_2d(vec3f(4.0, 2.0, -1.0), x);
    let below = dual_atan2_2d(vec3f(-4.0, 2.0, -1.0), x);
    let on_axis = dual_atan2_2d(vec3f(2.0, 2.0, -1.0), vec3f(0.0, 1.0, 3.0));
    return vec3(
            approx_eq_abs_vec3f(above, vec3f(2.2142975, -0.4, -0.36), inverse_tol),
            approx_eq_abs_vec3f(below, vec3f(-2.2142975, -0.08, 0.6), inverse_tol),
            approx_eq_abs_vec3f(on_axis, vec3f(1.5707964, -0.5, -1.5), inverse_tol),
        );
}

// Compare here and return `true`: a GPU command that aborts returns zeros.
@expects(true)
fn test_dual_atan2_origin_2d() -> bool {
    return all(dual_atan2_2d(vec3f(0.0, 2.0, -1.0), vec3f(0.0, 1.0, 3.0)) == vec3f(0.0));
}

@expects(vec4<bool>(true))
fn test_dual_pow_2d() -> vec4<bool> {
    let base = vec3f(4.0, 2.0, -3.0);
    return vec4(
            approx_eq_abs_vec3f(dual_pow_2d(base, 2.5), vec3f(32.0, 40.0, -60.0), pow_tol),
            approx_eq_abs_vec3f(
                dual_pow_2d(base, -1.5),
                vec3f(0.125, -0.09375, 0.140625),
                exp_log_tol,
            ),
            approx_eq_abs_vec3f(dual_pow_2d(base, 1.0), base, exp_log_tol),
            approx_eq_abs_vec3f(dual_pow_2d(base, 0.0), vec3f(1.0, 0.0, 0.0), exp_log_tol),
        );
}

// Exponents above 1, exactly 1, between 0 and 1, and exactly 0.
@expects(vec4<bool>(true))
fn test_dual_pow_zero_base_2d() -> vec4<bool> {
    let base = vec3f(0.0, 2.0, -3.0);
    return vec4(
            all(dual_pow_2d(base, 1.5) == vec3f(0.0)),
            all(dual_pow_2d(base, 1.0) == base),
            all(dual_pow_2d(base, 0.5) == vec3f(0.0)),
            all(dual_pow_2d(base, 0.0) == vec3f(1.0, 0.0, 0.0)),
        );
}

// The documented form for a dual exponent, at 2^3. The slopes are 12 in the
// base and 8 ln(2) in the exponent.
@expects(true)
fn test_dual_variable_exponent_2d() -> bool {
    let a = vec3f(2.0, 2.0, -1.0);
    let b = vec3f(3.0, 1.0, 3.0);
    let result = dual_exp_2d(dual_mul_2d(b, dual_log_2d(a)));
    return approx_eq_abs_vec3f(result, vec3f(8.0, 29.545177, 4.6355324), pow_tol);
}

// exp(-x y) sin(x) / (1 + y²) at x = 0.5, y = 0.75.

@expects(true)
fn test_dual_composition_2d() -> bool {
    let p = dual_point_2d(vec2f(0.5, 0.75));
    let numerator = dual_mul_2d(dual_exp_2d(-dual_mul_2d(p[0], p[1])), dual_sin_2d(p[0]));
    let result = dual_div_2d(numerator, dual_constant_2d(1.0) + dual_mul_2d(p[1], p[1]));
    return approx_eq_abs_vec3f(result, vec3f(0.21088257, 0.22785604, -0.30788857), sin_cos_tol);
}

// A formula written twice, once in plain WGSL and once with dual numbers. It
// blends the distance to a unit circle into a wave near the origin.

fn blended_wave_2d(p: vec2f) -> f32 {
    let wave = p.x * p.y / (2.0 + p.x);
    return mix(length(p) - 1.0, wave, exp(-dot(p, p)));
}

fn dual_blended_wave_2d(point: vec2f) -> vec3f {
    let p = dual_point_2d(point);
    let distance = dual_length_2d(p);
    var product = dual_mul_2d(p[0], p[1]);
    let wave = dual_div_2d(product, dual_constant_2d(2.0) + p[0]);
    let weight = dual_exp_2d(-dual_mul_2d(distance, distance));
    return dual_mix_2d(distance - dual_constant_2d(1.0), wave, weight);
}

fn central_blended_wave_2d(p: vec2f) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = difference_step;
        g[k] = blended_wave_2d(p + e) - blended_wave_2d(p + -e);
    }
    return g / (2.0 * difference_step);
}

@expects(vec2<bool>(true))
fn test_dual_matches_central_differences_2d() -> vec2<bool> {
    let p = vec2f(0.7, -0.4);
    let result = dual_blended_wave_2d(p);
    return vec2(
            approx_eq_abs_f32(result.x, blended_wave_2d(p), exp_log_tol),
            approx_eq_abs_vec2f(result.yz, central_blended_wave_2d(p), difference_tol),
        );
}

@expects(true)
fn test_dual_sin_3d() -> bool {
    let result = dual_sin_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(0.5646425, 1.6506712, -2.4760067, 0.2063339),
            sin_cos_tol,
        );
}

@expects(true)
fn test_dual_cos_3d() -> bool {
    let result = dual_cos_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(0.8253356, -1.129285, 1.6939274, -0.14116062),
            sin_cos_tol,
        );
}

@expects(true)
fn test_dual_tan_3d() -> bool {
    let result = dual_tan_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.6841368, 2.9360864, -4.4041295, 0.3670108), tan_tol);
}

@expects(true)
fn test_dual_asin_3d() -> bool {
    let result = dual_asin_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.6435011, 2.5, -3.75, 0.3125), inverse_tol);
}

@expects(true)
fn test_dual_acos_3d() -> bool {
    let result = dual_acos_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.9272952, -2.5, 3.75, -0.3125), inverse_tol);
}

@expects(true)
fn test_dual_atan_3d() -> bool {
    let result = dual_atan_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(0.5404195, 1.4705882, -2.2058823, 0.18382353),
            inverse_tol,
        );
}

@expects(true)
fn test_dual_exp_3d() -> bool {
    let result = dual_exp_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(1.8221188, 3.6442375, -5.4663563, 0.4555297),
            exp_log_tol,
        );
}

@expects(true)
fn test_dual_log_3d() -> bool {
    let result = dual_log_3d(vec4f(0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(-0.51082563, 3.3333333, -5.0, 0.41666666),
            exp_log_tol,
        );
}

@expects(true)
fn test_dual_sin_negative_3d() -> bool {
    let result = dual_sin_3d(vec4f(-2.5, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(-0.5984721, -1.6022872, 2.403431, -0.2002859),
            sin_cos_tol,
        );
}

@expects(true)
fn test_dual_sin_zero_3d() -> bool {
    let result = dual_sin_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.0, 2.0, -3.0, 0.25), sin_cos_tol);
}

@expects(true)
fn test_dual_sin_half_pi_3d() -> bool {
    let result = dual_sin_3d(vec4f(1.5707964, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(1.0, 0.0, 0.0, 0.0), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_negative_3d() -> bool {
    let result = dual_cos_3d(vec4f(-2.5, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(-0.8011436, 1.1969442, -1.7954165, 0.14961803),
            sin_cos_tol,
        );
}

@expects(true)
fn test_dual_cos_zero_3d() -> bool {
    let result = dual_cos_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(1.0, 0.0, 0.0, 0.0), sin_cos_tol);
}

@expects(true)
fn test_dual_cos_half_pi_3d() -> bool {
    let result = dual_cos_3d(vec4f(1.5707964, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.0, -2.0, 3.0, -0.25), sin_cos_tol);
}

@expects(true)
fn test_dual_tan_negative_3d() -> bool {
    let result = dual_tan_3d(vec4f(-0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(-0.6841368, 2.9360864, -4.4041295, 0.3670108),
            tan_tol,
        );
}

@expects(true)
fn test_dual_tan_zero_3d() -> bool {
    let result = dual_tan_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.0, 2.0, -3.0, 0.25), tan_tol);
}

@expects(true)
fn test_dual_asin_negative_3d() -> bool {
    let result = dual_asin_3d(vec4f(-0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(-0.6435011, 2.5, -3.75, 0.3125), inverse_tol);
}

@expects(true)
fn test_dual_asin_zero_3d() -> bool {
    let result = dual_asin_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.0, 2.0, -3.0, 0.25), inverse_tol);
}

@expects(true)
fn test_dual_acos_negative_3d() -> bool {
    let result = dual_acos_3d(vec4f(-0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(2.2142975, -2.5, 3.75, -0.3125), inverse_tol);
}

@expects(true)
fn test_dual_acos_zero_3d() -> bool {
    let result = dual_acos_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(1.5707964, -2.0, 3.0, -0.25), inverse_tol);
}

@expects(true)
fn test_dual_atan_negative_3d() -> bool {
    let result = dual_atan_3d(vec4f(-0.6, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(
            result,
            vec4f(-0.5404195, 1.4705882, -2.2058823, 0.18382353),
            inverse_tol,
        );
}

@expects(true)
fn test_dual_atan_zero_3d() -> bool {
    let result = dual_atan_3d(vec4f(0.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(result, vec4f(0.0, 2.0, -3.0, 0.25), inverse_tol);
}

// The slope is infinite at both ends. The last two inputs lie beyond them.
@expects(vec4<bool>(true))
fn test_dual_asin_ends_3d() -> vec4<bool> {
    let low = vec4f(-1.5707964, 0.0, 0.0, 0.0);
    let high = vec4f(1.5707964, 0.0, 0.0, 0.0);
    return vec4(
            approx_eq_abs_vec4f(dual_asin_3d(vec4f(-1.0, 2.0, -3.0, 0.25)), low, inverse_tol),
            approx_eq_abs_vec4f(dual_asin_3d(vec4f(1.0, 2.0, -3.0, 0.25)), high, inverse_tol),
            approx_eq_abs_vec4f(dual_asin_3d(vec4f(-1.25, 2.0, -3.0, 0.25)), low, inverse_tol),
            approx_eq_abs_vec4f(dual_asin_3d(vec4f(1.25, 2.0, -3.0, 0.25)), high, inverse_tol),
        );
}

// The slope is infinite at both ends. The last two inputs lie beyond them.
@expects(vec4<bool>(true))
fn test_dual_acos_ends_3d() -> vec4<bool> {
    let low = vec4f(3.1415927, 0.0, 0.0, 0.0);
    let high = vec4f(0.0, 0.0, 0.0, 0.0);
    return vec4(
            approx_eq_abs_vec4f(dual_acos_3d(vec4f(-1.0, 2.0, -3.0, 0.25)), low, inverse_tol),
            approx_eq_abs_vec4f(dual_acos_3d(vec4f(1.0, 2.0, -3.0, 0.25)), high, inverse_tol),
            approx_eq_abs_vec4f(dual_acos_3d(vec4f(-1.25, 2.0, -3.0, 0.25)), low, inverse_tol),
            approx_eq_abs_vec4f(dual_acos_3d(vec4f(1.25, 2.0, -3.0, 0.25)), high, inverse_tol),
        );
}

// Points (-3, 4), (-3, -4) and (0, 2), which reach both signs of the angle and
// a zero x.
@expects(vec3<bool>(true))
fn test_dual_atan2_3d() -> vec3<bool> {
    let x = vec4f(-3.0, 1.0, 3.0, 2.0);
    let above = dual_atan2_3d(vec4f(4.0, 2.0, -1.0, 4.0), x);
    let below = dual_atan2_3d(vec4f(-4.0, 2.0, -1.0, 4.0), x);
    let on_axis = dual_atan2_3d(vec4f(2.0, 2.0, -1.0, 4.0), vec4f(0.0, 1.0, 3.0, 2.0));
    return vec3(
            approx_eq_abs_vec4f(above, vec4f(2.2142975, -0.4, -0.36, -0.8), inverse_tol),
            approx_eq_abs_vec4f(below, vec4f(-2.2142975, -0.08, 0.6, -0.16), inverse_tol),
            approx_eq_abs_vec4f(on_axis, vec4f(1.5707964, -0.5, -1.5, -1.0), inverse_tol),
        );
}

// Compare here and return `true`: a GPU command that aborts returns zeros.
@expects(true)
fn test_dual_atan2_origin_3d() -> bool {
    return all(dual_atan2_3d(vec4f(0.0, 2.0, -1.0, 4.0), vec4f(0.0, 1.0, 3.0, 2.0)) == vec4f(0.0));
}

@expects(vec4<bool>(true))
fn test_dual_pow_3d() -> vec4<bool> {
    let base = vec4f(4.0, 2.0, -3.0, 0.25);
    return vec4(
            approx_eq_abs_vec4f(dual_pow_3d(base, 2.5), vec4f(32.0, 40.0, -60.0, 5.0), pow_tol),
            approx_eq_abs_vec4f(
                dual_pow_3d(base, -1.5),
                vec4f(0.125, -0.09375, 0.140625, -0.01171875),
                exp_log_tol,
            ),
            approx_eq_abs_vec4f(dual_pow_3d(base, 1.0), base, exp_log_tol),
            approx_eq_abs_vec4f(dual_pow_3d(base, 0.0), vec4f(1.0, 0.0, 0.0, 0.0), exp_log_tol),
        );
}

// Exponents above 1, exactly 1, between 0 and 1, and exactly 0.
@expects(vec4<bool>(true))
fn test_dual_pow_zero_base_3d() -> vec4<bool> {
    let base = vec4f(0.0, 2.0, -3.0, 0.25);
    return vec4(
            all(dual_pow_3d(base, 1.5) == vec4f(0.0)),
            all(dual_pow_3d(base, 1.0) == base),
            all(dual_pow_3d(base, 0.5) == vec4f(0.0)),
            all(dual_pow_3d(base, 0.0) == vec4f(1.0, 0.0, 0.0, 0.0)),
        );
}

// The documented form for a dual exponent, at 2^3. The slopes are 12 in the
// base and 8 ln(2) in the exponent.
@expects(true)
fn test_dual_variable_exponent_3d() -> bool {
    let a = vec4f(2.0, 2.0, -1.0, 4.0);
    let b = vec4f(3.0, 1.0, 3.0, 2.0);
    let result = dual_exp_3d(dual_mul_3d(b, dual_log_3d(a)));
    return approx_eq_abs_vec4f(result, vec4f(8.0, 29.545177, 4.6355324, 59.090355), pow_tol);
}

// exp(-x y) sin(x) / (1 + y²) at x = 0.5, y = 0.75. The formula ignores z.

@expects(true)
fn test_dual_composition_3d() -> bool {
    let p = dual_point_3d(vec3f(0.5, 0.75, 3.0));
    let numerator = dual_mul_3d(dual_exp_3d(-dual_mul_3d(p[0], p[1])), dual_sin_3d(p[0]));
    let result = dual_div_3d(numerator, dual_constant_3d(1.0) + dual_mul_3d(p[1], p[1]));
    return approx_eq_abs_vec4f(
            result,
            vec4f(0.21088257, 0.22785604, -0.30788857, 0.0),
            sin_cos_tol,
        );
}

// A formula written twice, once in plain WGSL and once with dual numbers. It
// blends the distance to a unit sphere into a wave near the origin.

fn blended_wave_3d(p: vec3f) -> f32 {
    let wave = p.x * p.y * p.z / (2.0 + p.x);
    return mix(length(p) - 1.0, wave, exp(-dot(p, p)));
}

fn dual_blended_wave_3d(point: vec3f) -> vec4f {
    let p = dual_point_3d(point);
    let distance = dual_length_3d(p);
    var product = dual_mul_3d(p[0], p[1]);
    product = dual_mul_3d(product, p[2]);
    let wave = dual_div_3d(product, dual_constant_3d(2.0) + p[0]);
    let weight = dual_exp_3d(-dual_mul_3d(distance, distance));
    return dual_mix_3d(distance - dual_constant_3d(1.0), wave, weight);
}

fn central_blended_wave_3d(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = difference_step;
        g[k] = blended_wave_3d(p + e) - blended_wave_3d(p + -e);
    }
    return g / (2.0 * difference_step);
}

@expects(vec2<bool>(true))
fn test_dual_matches_central_differences_3d() -> vec2<bool> {
    let p = vec3f(0.7, -0.4, 0.5);
    let result = dual_blended_wave_3d(p);
    return vec2(
            approx_eq_abs_f32(result.x, blended_wave_3d(p), exp_log_tol),
            approx_eq_abs_vec3f(result.yzw, central_blended_wave_3d(p), difference_tol),
        );
}
