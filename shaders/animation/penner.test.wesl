// Generated from src/shaders/animation/penner.test.wesl.j2. Do not edit.
import nibe_gpu::animation::penner::{back_in_out_overshoot, back_overshoot};

// Samples at 1/8, 7/8, 1/4 and 3/4. Polynomial and bounce values
// are dyadic. For bounce, the first two parabolas give (11/16)^2
// and (11/8 - 1.5)^2 + 0.75 before halving.
// Transcendental references use double precision, with unreduced
// phases and the exponential normalized by 1023. Allow WGSL's 2^-11
// trig error scaled by amplitude, plus phase and exp2 rounding.

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;
import nibe_gpu::animation::penner::ease_in_penner_elastic_f32;
import nibe_gpu::animation::penner::ease_out_penner_elastic_f32;
import nibe_gpu::animation::penner::ease_in_out_penner_elastic_f32;
import nibe_gpu::animation::penner::ease_out_in_penner_elastic_f32;
import nibe_gpu::animation::penner::ease_out_in_elastic_f32;
import nibe_gpu::animation::penner::ease_out_in_bounce_f32;
import nibe_gpu::animation::penner::ease_out_in_exponential_f32;
import nibe_gpu::animation::penner::ease_out_in_quadratic_f32;
import nibe_gpu::animation::penner::ease_out_in_cubic_f32;
import nibe_gpu::animation::penner::ease_out_in_quartic_f32;
import nibe_gpu::animation::penner::ease_out_in_quintic_f32;
import nibe_gpu::animation::penner::ease_out_in_back_f32;
import nibe_gpu::animation::penner::ease_out_in_f32;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;
import nibe_gpu::animation::penner::ease_in_penner_elastic_vec2f;
import nibe_gpu::animation::penner::ease_out_penner_elastic_vec2f;
import nibe_gpu::animation::penner::ease_in_out_penner_elastic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_penner_elastic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_elastic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_bounce_vec2f;
import nibe_gpu::animation::penner::ease_out_in_exponential_vec2f;
import nibe_gpu::animation::penner::ease_out_in_quadratic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_cubic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_quartic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_quintic_vec2f;
import nibe_gpu::animation::penner::ease_out_in_back_vec2f;
import nibe_gpu::animation::penner::ease_out_in_vec2f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::animation::penner::ease_in_penner_elastic_vec3f;
import nibe_gpu::animation::penner::ease_out_penner_elastic_vec3f;
import nibe_gpu::animation::penner::ease_in_out_penner_elastic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_penner_elastic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_elastic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_bounce_vec3f;
import nibe_gpu::animation::penner::ease_out_in_exponential_vec3f;
import nibe_gpu::animation::penner::ease_out_in_quadratic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_cubic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_quartic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_quintic_vec3f;
import nibe_gpu::animation::penner::ease_out_in_back_vec3f;
import nibe_gpu::animation::penner::ease_out_in_vec3f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;
import nibe_gpu::animation::penner::ease_in_penner_elastic_vec4f;
import nibe_gpu::animation::penner::ease_out_penner_elastic_vec4f;
import nibe_gpu::animation::penner::ease_in_out_penner_elastic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_penner_elastic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_elastic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_bounce_vec4f;
import nibe_gpu::animation::penner::ease_out_in_exponential_vec4f;
import nibe_gpu::animation::penner::ease_out_in_quadratic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_cubic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_quartic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_quintic_vec4f;
import nibe_gpu::animation::penner::ease_out_in_back_vec4f;
import nibe_gpu::animation::penner::ease_out_in_vec4f;

@expects(vec2f(1.70158, 2.5949095))
fn test_back_coefficients() -> vec2f {
    return vec2f(back_overshoot, back_in_out_overshoot);
}

@expects(true)
fn test_ease_in_penner_elastic_f32_samples() -> bool {
    let actual_0 = ease_in_penner_elastic_f32(f32(0.125));

    let actual_1 = ease_in_penner_elastic_f32(f32(0.875));

    let actual_2 = ease_in_penner_elastic_f32(f32(0.25));

    let actual_3 = ease_in_penner_elastic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.002011491), 0.0005)
        && approx_eq_abs_f32(actual_1, f32(-0.3641188), 0.0005)
        && approx_eq_abs_f32(actual_2, f32(-0.005524272), 0.0005)
        && approx_eq_abs_f32(actual_3, f32(0.088388346), 0.0005);
}

@expects(true)
fn test_ease_in_penner_elastic_f32_boundaries() -> bool {
    return ease_in_penner_elastic_f32(f32(0.0)) == f32(0.0)
        && ease_in_penner_elastic_f32(f32(1.0)) == f32(1.0)
        && ease_in_penner_elastic_f32(f32(-1.0)) == f32(0.0)
        && ease_in_penner_elastic_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_penner_elastic_f32_samples() -> bool {
    let actual_0 = ease_out_penner_elastic_f32(f32(0.125));

    let actual_1 = ease_out_penner_elastic_f32(f32(0.875));

    let actual_2 = ease_out_penner_elastic_f32(f32(0.25));

    let actual_3 = ease_out_penner_elastic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(1.3641188), 0.0005)
        && approx_eq_abs_f32(actual_1, f32(0.9979885), 0.0005)
        && approx_eq_abs_f32(actual_2, f32(0.9116117), 0.0005)
        && approx_eq_abs_f32(actual_3, f32(1.0055243), 0.0005);
}

@expects(true)
fn test_ease_out_penner_elastic_f32_boundaries() -> bool {
    return ease_out_penner_elastic_f32(f32(0.0)) == f32(0.0)
        && ease_out_penner_elastic_f32(f32(1.0)) == f32(1.0)
        && ease_out_penner_elastic_f32(f32(-1.0)) == f32(0.0)
        && ease_out_penner_elastic_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_in_out_penner_elastic_f32_samples() -> bool {
    let actual_0 = ease_in_out_penner_elastic_f32(f32(0.125));

    let actual_1 = ease_in_out_penner_elastic_f32(f32(0.875));

    let actual_2 = ease_in_out_penner_elastic_f32(f32(0.25));

    let actual_3 = ease_in_out_penner_elastic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(-0.001381068), 0.00025)
        && approx_eq_abs_f32(actual_1, f32(1.001381), 0.00025)
        && approx_eq_abs_f32(actual_2, f32(0.011969444), 0.00025)
        && approx_eq_abs_f32(actual_3, f32(0.98803055), 0.00025);
}

@expects(true)
fn test_ease_in_out_penner_elastic_f32_boundaries() -> bool {
    return ease_in_out_penner_elastic_f32(f32(0.0)) == f32(0.0)
        && ease_in_out_penner_elastic_f32(f32(1.0)) == f32(1.0)
        && ease_in_out_penner_elastic_f32(f32(0.5)) == f32(0.5)
        && ease_in_out_penner_elastic_f32(f32(-1.0)) == f32(0.0)
        && ease_in_out_penner_elastic_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_in_penner_elastic_f32_samples() -> bool {
    let actual_0 = ease_out_in_penner_elastic_f32(f32(0.125));

    let actual_1 = ease_out_in_penner_elastic_f32(f32(0.875));

    let actual_2 = ease_out_in_penner_elastic_f32(f32(0.25));

    let actual_3 = ease_out_in_penner_elastic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.45580584), 0.00025)
        && approx_eq_abs_f32(actual_1, f32(0.54419416), 0.00025)
        && approx_eq_abs_f32(actual_2, f32(0.5078125), 0.00025)
        && approx_eq_abs_f32(actual_3, f32(0.4921875), 0.00025);
}

@expects(true)
fn test_ease_out_in_penner_elastic_f32_boundaries() -> bool {
    return ease_out_in_penner_elastic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_penner_elastic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_penner_elastic_f32(f32(0.5)) == f32(0.5)
        && ease_out_in_penner_elastic_f32(f32(-1.0)) == f32(0.0)
        && ease_out_in_penner_elastic_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_in_elastic_f32_samples() -> bool {
    let actual_0 = ease_out_in_elastic_f32(f32(0.125));

    let actual_1 = ease_out_in_elastic_f32(f32(0.875));

    let actual_2 = ease_out_in_elastic_f32(f32(0.25));

    let actual_3 = ease_out_in_elastic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.46617526), 0.00025)
        && approx_eq_abs_f32(actual_1, f32(0.53382474), 0.00025)
        && approx_eq_abs_f32(actual_2, f32(0.51104856), 0.00025)
        && approx_eq_abs_f32(actual_3, f32(0.48895144), 0.00025);
}

@expects(true)
fn test_ease_out_in_elastic_f32_boundaries() -> bool {
    return ease_out_in_elastic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_elastic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_elastic_f32(f32(0.5)) == f32(0.5)
        && ease_out_in_elastic_f32(f32(-1.0)) == f32(0.0)
        && ease_out_in_elastic_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_in_bounce_f32_samples() -> bool {
    let actual_0 = ease_out_in_bounce_f32(f32(0.125));

    let actual_1 = ease_out_in_bounce_f32(f32(0.875));

    let actual_2 = ease_out_in_bounce_f32(f32(0.25));

    let actual_3 = ease_out_in_bounce_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.23632813), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.7636719), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.3828125), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.6171875), 0.0);
}

@expects(true)
fn test_ease_out_in_bounce_f32_boundaries() -> bool {
    return ease_out_in_bounce_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_bounce_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_bounce_f32(f32(0.5)) == f32(0.5)
        && ease_out_in_bounce_f32(f32(-1.0)) == f32(0.0)
        && ease_out_in_bounce_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_in_exponential_f32_samples() -> bool {
    let actual_0 = ease_out_in_exponential_f32(f32(0.125));

    let actual_1 = ease_out_in_exponential_f32(f32(0.875));

    let actual_2 = ease_out_in_exponential_f32(f32(0.25));

    let actual_3 = ease_out_in_exponential_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.412014), 0.0000015)
        && approx_eq_abs_f32(actual_1, f32(0.587986), 0.0000015)
        && approx_eq_abs_f32(actual_2, f32(0.4848485), 0.0000015)
        && approx_eq_abs_f32(actual_3, f32(0.5151515), 0.0000015);
}

@expects(true)
fn test_ease_out_in_exponential_f32_boundaries() -> bool {
    return ease_out_in_exponential_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_exponential_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_exponential_f32(f32(0.5)) == f32(0.5)
        && ease_out_in_exponential_f32(f32(-1.0)) == f32(0.0)
        && ease_out_in_exponential_f32(f32(2.0)) == f32(1.0);
}

@expects(true)
fn test_ease_out_in_quadratic_f32_samples() -> bool {
    let actual_0 = ease_out_in_quadratic_f32(f32(0.125));

    let actual_1 = ease_out_in_quadratic_f32(f32(0.875));

    let actual_2 = ease_out_in_quadratic_f32(f32(0.25));

    let actual_3 = ease_out_in_quadratic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.21875), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.78125), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.375), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.625), 0.0);
}

@expects(true)
fn test_ease_out_in_quadratic_f32_boundaries() -> bool {
    return ease_out_in_quadratic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_quadratic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_quadratic_f32(f32(0.5)) == f32(0.5);
}

@expects(true)
fn test_ease_out_in_cubic_f32_samples() -> bool {
    let actual_0 = ease_out_in_cubic_f32(f32(0.125));

    let actual_1 = ease_out_in_cubic_f32(f32(0.875));

    let actual_2 = ease_out_in_cubic_f32(f32(0.25));

    let actual_3 = ease_out_in_cubic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.2890625), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.7109375), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.4375), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_cubic_f32_boundaries() -> bool {
    return ease_out_in_cubic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_cubic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_cubic_f32(f32(0.5)) == f32(0.5);
}

@expects(true)
fn test_ease_out_in_quartic_f32_samples() -> bool {
    let actual_0 = ease_out_in_quartic_f32(f32(0.125));

    let actual_1 = ease_out_in_quartic_f32(f32(0.875));

    let actual_2 = ease_out_in_quartic_f32(f32(0.25));

    let actual_3 = ease_out_in_quartic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.34179688), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.6582031), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.46875), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.53125), 0.0);
}

@expects(true)
fn test_ease_out_in_quartic_f32_boundaries() -> bool {
    return ease_out_in_quartic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_quartic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_quartic_f32(f32(0.5)) == f32(0.5);
}

@expects(true)
fn test_ease_out_in_quintic_f32_samples() -> bool {
    let actual_0 = ease_out_in_quintic_f32(f32(0.125));

    let actual_1 = ease_out_in_quintic_f32(f32(0.875));

    let actual_2 = ease_out_in_quintic_f32(f32(0.25));

    let actual_3 = ease_out_in_quintic_f32(f32(0.75));

    return approx_eq_abs_f32(actual_0, f32(0.38134766), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.61865234), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.484375), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.515625), 0.0);
}

@expects(true)
fn test_ease_out_in_quintic_f32_boundaries() -> bool {
    return ease_out_in_quintic_f32(f32(0.0)) == f32(0.0)
        && ease_out_in_quintic_f32(f32(1.0)) == f32(1.0)
        && ease_out_in_quintic_f32(f32(0.5)) == f32(0.5);
}

@expects(true)
fn test_ease_out_in_back_f32_samples() -> bool {
    let actual_0 = ease_out_in_back_f32(f32(0.125), f32(1.0));

    let actual_1 = ease_out_in_back_f32(f32(0.875), f32(-1.0));

    let actual_2 = ease_out_in_back_f32(f32(0.25), f32(2.0));

    let actual_3 = ease_out_in_back_f32(f32(0.75), f32(0.0));

    return approx_eq_abs_f32(actual_0, f32(0.359375), 0.0)
        && approx_eq_abs_f32(actual_1, f32(0.78125), 0.0)
        && approx_eq_abs_f32(actual_2, f32(0.5625), 0.0)
        && approx_eq_abs_f32(actual_3, f32(0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_back_f32_boundaries() -> bool {
    return ease_out_in_back_f32(f32(0.0), 16777216.0) == f32(0.0)
        && ease_out_in_back_f32(f32(1.0), 16777216.0) == f32(1.0)
        && ease_out_in_back_f32(f32(0.5), 16777216.0) == f32(0.5);
}

@expects(true)
fn test_ease_out_in_f32_samples() -> bool {
    let actual_0 = ease_out_in_f32(f32(0.125), f32(2.0));

    let actual_1 = ease_out_in_f32(f32(0.875), f32(3.0));

    let actual_2 = ease_out_in_f32(f32(0.25), f32(0.5));

    let actual_3 = ease_out_in_f32(f32(0.75), f32(64.0));

    return approx_eq_abs_f32(actual_0, f32(0.21875), 0.00003)
        && approx_eq_abs_f32(actual_1, f32(0.7109375), 0.00003)
        && approx_eq_abs_f32(actual_2, f32(0.14644662), 0.00003)
        && approx_eq_abs_f32(actual_3, f32(0.5), 0.00003);
}

@expects(true)
fn test_ease_out_in_f32_boundaries() -> bool {
    return ease_out_in_f32(f32(0.0), 64.0) == f32(0.0)
        && ease_out_in_f32(f32(1.0), 64.0) == f32(1.0)
        && ease_out_in_f32(f32(0.5), 64.0) == f32(0.5)
        && ease_out_in_f32(f32(-1.0), 64.0) == f32(0.0)
        && ease_out_in_f32(f32(2.0), 64.0) == f32(1.0);
}

// At t = -0.5 and 1.5 the distance in half durations is 2.
// The four powers then give 4, 8, 16 and 32. Back with coefficient
// -2^24 gives 4 * (2 - 2^24) before scaling and translation.

@expects(vec2<bool>(true))
fn test_extend_quadratic_f32() -> vec2<bool> {
    let left = ease_out_in_quadratic_f32(-0.5);
    let right = ease_out_in_quadratic_f32(1.5);
    return vec2(approx_eq_abs_f32(left, -1.5, 0.0), approx_eq_abs_f32(right, 2.5, 0.0));
}

@expects(vec2<bool>(true))
fn test_extend_cubic_f32() -> vec2<bool> {
    let left = ease_out_in_cubic_f32(-0.5);
    let right = ease_out_in_cubic_f32(1.5);
    return vec2(approx_eq_abs_f32(left, -3.5, 0.0), approx_eq_abs_f32(right, 4.5, 0.0));
}

@expects(vec2<bool>(true))
fn test_extend_quartic_f32() -> vec2<bool> {
    let left = ease_out_in_quartic_f32(-0.5);
    let right = ease_out_in_quartic_f32(1.5);
    return vec2(approx_eq_abs_f32(left, -7.5, 0.0), approx_eq_abs_f32(right, 8.5, 0.0));
}

@expects(vec2<bool>(true))
fn test_extend_quintic_f32() -> vec2<bool> {
    let left = ease_out_in_quintic_f32(-0.5);
    let right = ease_out_in_quintic_f32(1.5);
    return vec2(approx_eq_abs_f32(left, -15.5, 0.0), approx_eq_abs_f32(right, 16.5, 0.0));
}

@expects(vec2<bool>(true))
fn test_extend_back_f32() -> vec2<bool> {
    let left = ease_out_in_back_f32(-0.5, -16777216.0);
    let right = ease_out_in_back_f32(1.5, -16777216.0);
    return vec2(
            approx_eq_abs_f32(left, 33554428.0, 0.0),
            approx_eq_abs_f32(right, -33554428.0, 0.0),
        );
}

// The lower bound maps to 2^23. The half-unit translation rounds
// away in each result, leaving exactly -2^(23n - 1).
// At the upper bound, round ((2^23 - 1)^n + 1)/2 to nearest f32.
// Only the first two binomial terms survive rounding at each power.

@expects(vec4<bool>(true))
fn test_lower_bound_f32() -> vec4<bool> {
    let x = -4194303.5;
    return vec4(
            (ease_out_in_quadratic_f32(x) == f32(-35184372088832.0)),
            (ease_out_in_cubic_f32(x) == f32(-295147905179352825856.0)),
            (ease_out_in_quartic_f32(x) == f32(-2.4758800785707605e27)),
            (ease_out_in_quintic_f32(x) == f32(-2.076918743413931e34)),
        );
}

@expects(vec4<bool>(true))
fn test_upper_bound_f32() -> vec4<bool> {
    let x = 4194304.0;
    return vec4(
            (ease_out_in_quadratic_f32(x) == f32(35184363700224.0)),
            (ease_out_in_cubic_f32(x) == f32(2.9514779962623656e20)),
            (ease_out_in_quartic_f32(x) == f32(2.4758788979791398e27)),
            (ease_out_in_quintic_f32(x) == f32(2.0769175054738918e34)),
        );
}

// At t = 2^-26 the linear term (3 + 2^24)t is about 0.25.
// Higher terms and rounding of the cubic contribute less than 2e-7.
@expects(true)
fn test_back_near_start_f32() -> bool {
    let value = ease_out_in_back_f32(f32(1.4901161193847656e-8), 16777216.0);
    return approx_eq_abs_f32(value, 0.25, 0.0000002);
}

// At 1/5 the Penner cosines are all -1/2. The bounce parabola
// gives (0.75 + 0.4^2)/2. Allow 1e-6 for rounding that parabola
// and the same transcendental tolerances as at dyadic arguments.
@expects(vec4<bool>(true))
fn test_penner_one_fifth_f32() -> vec4<bool> {
    let x = 0.2;
    return vec4(
            approx_eq_abs_f32(ease_in_penner_elastic_f32(x), -0.001953125, 0.0005),
            approx_eq_abs_f32(ease_out_penner_elastic_f32(x), 1.125, 0.0005),
            approx_eq_abs_f32(ease_in_out_penner_elastic_f32(x), -0.00390625, 0.00025),
            approx_eq_abs_f32(ease_out_in_penner_elastic_f32(x), 0.515625, 0.00025),
        );
}

@expects(vec3<bool>(true))
fn test_out_in_one_fifth_f32() -> vec3<bool> {
    let x = 0.2;
    return vec3(
            approx_eq_abs_f32(ease_out_in_elastic_f32(x), 0.5096568, 0.00025),
            approx_eq_abs_f32(ease_out_in_exponential_f32(x), 0.4692082, 0.0000015),
            approx_eq_abs_f32(ease_out_in_bounce_f32(x), 0.455, 0.000001),
        );
}

// At distance nearly one, the envelope reduces the trig error below
// 5e-7. Allow another 5e-7 for rounding, well below the smallest jump.
@expects(vec3<bool>(true))
fn test_penner_jumps_f32() -> vec3<bool> {
    let a = 0.000001;
    let b = 0.999999;
    return vec3(
            approx_eq_abs_f32(ease_in_penner_elastic_f32(a), -0.000488267, 0.000001)
            && approx_eq_abs_f32(ease_out_penner_elastic_f32(b), 1.0004883, 0.000001),
            approx_eq_abs_f32(ease_in_out_penner_elastic_f32(a), 0.000084804, 0.000001)
            && approx_eq_abs_f32(ease_in_out_penner_elastic_f32(b), 0.9999152, 0.000001),
            approx_eq_abs_f32(ease_out_in_penner_elastic_f32(0.499999), 0.50024414, 0.000001)
            && approx_eq_abs_f32(ease_out_in_penner_elastic_f32(0.500001), 0.49975586, 0.000001),
        );
}

@expects(true)
fn test_ease_in_penner_elastic_vec2f_samples() -> bool {
    let actual_0 = ease_in_penner_elastic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_in_penner_elastic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.002011491, -0.3641188), 0.0005)
        && approx_eq_abs_vec2f(actual_2, vec2f(-0.005524272, 0.088388346), 0.0005);
}

@expects(true)
fn test_ease_in_penner_elastic_vec2f_boundaries() -> bool {
    return all(ease_in_penner_elastic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_in_penner_elastic_vec2f(vec2f(-1.0, 2.0)) == vec2f(0.0, 1.0));
}

@expects(true)
fn test_ease_out_penner_elastic_vec2f_samples() -> bool {
    let actual_0 = ease_out_penner_elastic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_penner_elastic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(1.3641188, 0.9979885), 0.0005)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.9116117, 1.0055243), 0.0005);
}

@expects(true)
fn test_ease_out_penner_elastic_vec2f_boundaries() -> bool {
    return all(ease_out_penner_elastic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_penner_elastic_vec2f(vec2f(-1.0, 2.0)) == vec2f(0.0, 1.0));
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec2f_samples() -> bool {
    let actual_0 = ease_in_out_penner_elastic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_in_out_penner_elastic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(-0.001381068, 1.001381), 0.00025)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.011969444, 0.98803055), 0.00025);
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec2f_boundaries() -> bool {
    return all(ease_in_out_penner_elastic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_in_out_penner_elastic_vec2f(vec2f(0.5, -1.0)) == vec2f(0.5, 0.0))
        && all(ease_in_out_penner_elastic_vec2f(vec2f(2.0, 0.0)) == vec2f(1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_penner_elastic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_penner_elastic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.45580584, 0.54419416), 0.00025)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.5078125, 0.4921875), 0.00025);
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec2f_boundaries() -> bool {
    return all(ease_out_in_penner_elastic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_penner_elastic_vec2f(vec2f(0.5, -1.0)) == vec2f(0.5, 0.0))
        && all(ease_out_in_penner_elastic_vec2f(vec2f(2.0, 0.0)) == vec2f(1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_elastic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_elastic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_elastic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.46617526, 0.53382474), 0.00025)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.51104856, 0.48895144), 0.00025);
}

@expects(true)
fn test_ease_out_in_elastic_vec2f_boundaries() -> bool {
    return all(ease_out_in_elastic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_elastic_vec2f(vec2f(0.5, -1.0)) == vec2f(0.5, 0.0))
        && all(ease_out_in_elastic_vec2f(vec2f(2.0, 0.0)) == vec2f(1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_bounce_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_bounce_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_bounce_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.23632813, 0.7636719), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.3828125, 0.6171875), 0.0);
}

@expects(true)
fn test_ease_out_in_bounce_vec2f_boundaries() -> bool {
    return all(ease_out_in_bounce_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_bounce_vec2f(vec2f(0.5, -1.0)) == vec2f(0.5, 0.0))
        && all(ease_out_in_bounce_vec2f(vec2f(2.0, 0.0)) == vec2f(1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_exponential_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_exponential_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_exponential_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.412014, 0.587986), 0.0000015)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.4848485, 0.5151515), 0.0000015);
}

@expects(true)
fn test_ease_out_in_exponential_vec2f_boundaries() -> bool {
    return all(ease_out_in_exponential_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_exponential_vec2f(vec2f(0.5, -1.0)) == vec2f(0.5, 0.0))
        && all(ease_out_in_exponential_vec2f(vec2f(2.0, 0.0)) == vec2f(1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_quadratic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_quadratic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_quadratic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.21875, 0.78125), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.375, 0.625), 0.0);
}

@expects(true)
fn test_ease_out_in_quadratic_vec2f_boundaries() -> bool {
    return all(ease_out_in_quadratic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_quadratic_vec2f(vec2f(0.5, 0.0)) == vec2f(0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_cubic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_cubic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_cubic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.2890625, 0.7109375), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.4375, 0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_cubic_vec2f_boundaries() -> bool {
    return all(ease_out_in_cubic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_cubic_vec2f(vec2f(0.5, 0.0)) == vec2f(0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_quartic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_quartic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_quartic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.34179688, 0.6582031), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.46875, 0.53125), 0.0);
}

@expects(true)
fn test_ease_out_in_quartic_vec2f_boundaries() -> bool {
    return all(ease_out_in_quartic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_quartic_vec2f(vec2f(0.5, 0.0)) == vec2f(0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_quintic_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_quintic_vec2f(vec2f(0.125, 0.875));

    let actual_2 = ease_out_in_quintic_vec2f(vec2f(0.25, 0.75));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.38134766, 0.61865234), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.484375, 0.515625), 0.0);
}

@expects(true)
fn test_ease_out_in_quintic_vec2f_boundaries() -> bool {
    return all(ease_out_in_quintic_vec2f(vec2f(0.0, 1.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_quintic_vec2f(vec2f(0.5, 0.0)) == vec2f(0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_back_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_back_vec2f(vec2f(0.125, 0.875), vec2f(1.0, -1.0));

    let actual_2 = ease_out_in_back_vec2f(vec2f(0.25, 0.75), vec2f(2.0, 0.0));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.359375, 0.78125), 0.0)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.5625, 0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_back_vec2f_boundaries() -> bool {
    return all(ease_out_in_back_vec2f(vec2f(0.0, 1.0), vec2f(16777216.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_back_vec2f(vec2f(0.5, 0.0), vec2f(16777216.0)) == vec2f(0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_vec2f_samples() -> bool {
    let actual_0 = ease_out_in_vec2f(vec2f(0.125, 0.875), vec2f(2.0, 3.0));

    let actual_2 = ease_out_in_vec2f(vec2f(0.25, 0.75), vec2f(0.5, 64.0));

    return approx_eq_abs_vec2f(actual_0, vec2f(0.21875, 0.7109375), 0.00003)
        && approx_eq_abs_vec2f(actual_2, vec2f(0.14644662, 0.5), 0.00003);
}

@expects(true)
fn test_ease_out_in_vec2f_boundaries() -> bool {
    return all(ease_out_in_vec2f(vec2f(0.0, 1.0), vec2f(64.0)) == vec2f(0.0, 1.0))
        && all(ease_out_in_vec2f(vec2f(0.5, -1.0), vec2f(64.0)) == vec2f(0.5, 0.0))
        && all(ease_out_in_vec2f(vec2f(2.0, 0.0), vec2f(64.0)) == vec2f(1.0, 0.0));
}

// At t = -0.5 and 1.5 the distance in half durations is 2.
// The four powers then give 4, 8, 16 and 32. Back with coefficient
// -2^24 gives 4 * (2 - 2^24) before scaling and translation.

@expects(vec2<bool>(true))
fn test_extend_quadratic_vec2f() -> vec2<bool> {
    let left = ease_out_in_quadratic_vec2f(vec2f(-0.5));
    let right = ease_out_in_quadratic_vec2f(vec2f(1.5));
    return vec2(
            approx_eq_abs_vec2f(left, vec2f(-1.5), 0.0),
            approx_eq_abs_vec2f(right, vec2f(2.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_cubic_vec2f() -> vec2<bool> {
    let left = ease_out_in_cubic_vec2f(vec2f(-0.5));
    let right = ease_out_in_cubic_vec2f(vec2f(1.5));
    return vec2(
            approx_eq_abs_vec2f(left, vec2f(-3.5), 0.0),
            approx_eq_abs_vec2f(right, vec2f(4.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quartic_vec2f() -> vec2<bool> {
    let left = ease_out_in_quartic_vec2f(vec2f(-0.5));
    let right = ease_out_in_quartic_vec2f(vec2f(1.5));
    return vec2(
            approx_eq_abs_vec2f(left, vec2f(-7.5), 0.0),
            approx_eq_abs_vec2f(right, vec2f(8.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quintic_vec2f() -> vec2<bool> {
    let left = ease_out_in_quintic_vec2f(vec2f(-0.5));
    let right = ease_out_in_quintic_vec2f(vec2f(1.5));
    return vec2(
            approx_eq_abs_vec2f(left, vec2f(-15.5), 0.0),
            approx_eq_abs_vec2f(right, vec2f(16.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_back_vec2f() -> vec2<bool> {
    let left = ease_out_in_back_vec2f(vec2f(-0.5), vec2f(-16777216.0));
    let right = ease_out_in_back_vec2f(vec2f(1.5), vec2f(-16777216.0));
    return vec2(
            approx_eq_abs_vec2f(left, vec2f(33554428.0), 0.0),
            approx_eq_abs_vec2f(right, vec2f(-33554428.0), 0.0),
        );
}

// The lower bound maps to 2^23. The half-unit translation rounds
// away in each result, leaving exactly -2^(23n - 1).
// At the upper bound, round ((2^23 - 1)^n + 1)/2 to nearest f32.
// Only the first two binomial terms survive rounding at each power.

@expects(vec4<bool>(true))
fn test_lower_bound_vec2f() -> vec4<bool> {
    let x = vec2f(-4194303.5);
    return vec4(
            all(ease_out_in_quadratic_vec2f(x) == vec2f(-35184372088832.0)),
            all(ease_out_in_cubic_vec2f(x) == vec2f(-295147905179352825856.0)),
            all(ease_out_in_quartic_vec2f(x) == vec2f(-2.4758800785707605e27)),
            all(ease_out_in_quintic_vec2f(x) == vec2f(-2.076918743413931e34)),
        );
}

@expects(vec4<bool>(true))
fn test_upper_bound_vec2f() -> vec4<bool> {
    let x = vec2f(4194304.0);
    return vec4(
            all(ease_out_in_quadratic_vec2f(x) == vec2f(35184363700224.0)),
            all(ease_out_in_cubic_vec2f(x) == vec2f(2.9514779962623656e20)),
            all(ease_out_in_quartic_vec2f(x) == vec2f(2.4758788979791398e27)),
            all(ease_out_in_quintic_vec2f(x) == vec2f(2.0769175054738918e34)),
        );
}

// At t = 2^-26 the linear term (3 + 2^24)t is about 0.25.
// Higher terms and rounding of the cubic contribute less than 2e-7.
@expects(true)
fn test_back_near_start_vec2f() -> bool {
    let value = ease_out_in_back_vec2f(vec2f(1.4901161193847656e-8), vec2f(16777216.0));
    return approx_eq_abs_vec2f(value, vec2f(0.25), 0.0000002);
}

// At 1/5 the Penner cosines are all -1/2. The bounce parabola
// gives (0.75 + 0.4^2)/2. Allow 1e-6 for rounding that parabola
// and the same transcendental tolerances as at dyadic arguments.
@expects(vec4<bool>(true))
fn test_penner_one_fifth_vec2f() -> vec4<bool> {
    let x = vec2f(0.2);
    return vec4(
            approx_eq_abs_vec2f(ease_in_penner_elastic_vec2f(x), vec2f(-0.001953125), 0.0005),
            approx_eq_abs_vec2f(ease_out_penner_elastic_vec2f(x), vec2f(1.125), 0.0005),
            approx_eq_abs_vec2f(ease_in_out_penner_elastic_vec2f(x), vec2f(-0.00390625), 0.00025),
            approx_eq_abs_vec2f(ease_out_in_penner_elastic_vec2f(x), vec2f(0.515625), 0.00025),
        );
}

@expects(vec3<bool>(true))
fn test_out_in_one_fifth_vec2f() -> vec3<bool> {
    let x = vec2f(0.2);
    return vec3(
            approx_eq_abs_vec2f(ease_out_in_elastic_vec2f(x), vec2f(0.5096568), 0.00025),
            approx_eq_abs_vec2f(ease_out_in_exponential_vec2f(x), vec2f(0.4692082), 0.0000015),
            approx_eq_abs_vec2f(ease_out_in_bounce_vec2f(x), vec2f(0.455), 0.000001),
        );
}

// At distance nearly one, the envelope reduces the trig error below
// 5e-7. Allow another 5e-7 for rounding, well below the smallest jump.
@expects(vec3<bool>(true))
fn test_penner_jumps_vec2f() -> vec3<bool> {
    let a = vec2f(0.000001);
    let b = vec2f(0.999999);
    return vec3(
            approx_eq_abs_vec2f(ease_in_penner_elastic_vec2f(a), vec2f(-0.000488267), 0.000001)
            && approx_eq_abs_vec2f(ease_out_penner_elastic_vec2f(b), vec2f(1.0004883), 0.000001),
            approx_eq_abs_vec2f(ease_in_out_penner_elastic_vec2f(a), vec2f(0.000084804), 0.000001)
            && approx_eq_abs_vec2f(ease_in_out_penner_elastic_vec2f(b), vec2f(0.9999152), 0.000001),
            approx_eq_abs_vec2f(
                ease_out_in_penner_elastic_vec2f(vec2f(0.499999)),
                vec2f(0.50024414),
                0.000001,
            ) && approx_eq_abs_vec2f(
                ease_out_in_penner_elastic_vec2f(vec2f(0.500001)),
                vec2f(0.49975586),
                0.000001,
            ),
        );
}

@expects(true)
fn test_ease_in_penner_elastic_vec3f_samples() -> bool {
    let actual_0 = ease_in_penner_elastic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_in_penner_elastic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.002011491, -0.3641188, -0.005524272), 0.0005)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.088388346, 0.002011491, -0.3641188), 0.0005);
}

@expects(true)
fn test_ease_in_penner_elastic_vec3f_boundaries() -> bool {
    return all(ease_in_penner_elastic_vec3f(vec3f(0.0, 1.0, -1.0)) == vec3f(0.0, 1.0, 0.0))
        && all(ease_in_penner_elastic_vec3f(vec3f(2.0, 0.0, 1.0)) == vec3f(1.0, 0.0, 1.0));
}

@expects(true)
fn test_ease_out_penner_elastic_vec3f_samples() -> bool {
    let actual_0 = ease_out_penner_elastic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_penner_elastic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(1.3641188, 0.9979885, 0.9116117), 0.0005)
        && approx_eq_abs_vec3f(actual_3, vec3f(1.0055243, 1.3641188, 0.9979885), 0.0005);
}

@expects(true)
fn test_ease_out_penner_elastic_vec3f_boundaries() -> bool {
    return all(ease_out_penner_elastic_vec3f(vec3f(0.0, 1.0, -1.0)) == vec3f(0.0, 1.0, 0.0))
        && all(ease_out_penner_elastic_vec3f(vec3f(2.0, 0.0, 1.0)) == vec3f(1.0, 0.0, 1.0));
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec3f_samples() -> bool {
    let actual_0 = ease_in_out_penner_elastic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_in_out_penner_elastic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(-0.001381068, 1.001381, 0.011969444), 0.00025)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.98803055, -0.001381068, 1.001381), 0.00025);
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec3f_boundaries() -> bool {
    return all(ease_in_out_penner_elastic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_in_out_penner_elastic_vec3f(vec3f(-1.0, 2.0, 0.0)) == vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_penner_elastic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_penner_elastic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.45580584, 0.54419416, 0.5078125), 0.00025)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.4921875, 0.45580584, 0.54419416), 0.00025);
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec3f_boundaries() -> bool {
    return all(ease_out_in_penner_elastic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_out_in_penner_elastic_vec3f(vec3f(-1.0, 2.0, 0.0)) == vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_elastic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_elastic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_elastic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.46617526, 0.53382474, 0.51104856), 0.00025)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.48895144, 0.46617526, 0.53382474), 0.00025);
}

@expects(true)
fn test_ease_out_in_elastic_vec3f_boundaries() -> bool {
    return all(ease_out_in_elastic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_out_in_elastic_vec3f(vec3f(-1.0, 2.0, 0.0)) == vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_bounce_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_bounce_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_bounce_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.23632813, 0.7636719, 0.3828125), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.6171875, 0.23632813, 0.7636719), 0.0);
}

@expects(true)
fn test_ease_out_in_bounce_vec3f_boundaries() -> bool {
    return all(ease_out_in_bounce_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_out_in_bounce_vec3f(vec3f(-1.0, 2.0, 0.0)) == vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_exponential_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_exponential_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_exponential_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.412014, 0.587986, 0.4848485), 0.0000015)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.5151515, 0.412014, 0.587986), 0.0000015);
}

@expects(true)
fn test_ease_out_in_exponential_vec3f_boundaries() -> bool {
    return all(ease_out_in_exponential_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_out_in_exponential_vec3f(vec3f(-1.0, 2.0, 0.0)) == vec3f(0.0, 1.0, 0.0));
}

@expects(true)
fn test_ease_out_in_quadratic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_quadratic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_quadratic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.21875, 0.78125, 0.375), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.625, 0.21875, 0.78125), 0.0);
}

@expects(true)
fn test_ease_out_in_quadratic_vec3f_boundaries() -> bool {
    return all(ease_out_in_quadratic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_cubic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_cubic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_cubic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.2890625, 0.7109375, 0.4375), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.5625, 0.2890625, 0.7109375), 0.0);
}

@expects(true)
fn test_ease_out_in_cubic_vec3f_boundaries() -> bool {
    return all(ease_out_in_cubic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_quartic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_quartic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_quartic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.34179688, 0.6582031, 0.46875), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.53125, 0.34179688, 0.6582031), 0.0);
}

@expects(true)
fn test_ease_out_in_quartic_vec3f_boundaries() -> bool {
    return all(ease_out_in_quartic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_quintic_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_quintic_vec3f(vec3f(0.125, 0.875, 0.25));

    let actual_3 = ease_out_in_quintic_vec3f(vec3f(0.75, 0.125, 0.875));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.38134766, 0.61865234, 0.484375), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.515625, 0.38134766, 0.61865234), 0.0);
}

@expects(true)
fn test_ease_out_in_quintic_vec3f_boundaries() -> bool {
    return all(ease_out_in_quintic_vec3f(vec3f(0.0, 1.0, 0.5)) == vec3f(0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_back_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_back_vec3f(vec3f(0.125, 0.875, 0.25), vec3f(1.0, -1.0, 2.0));

    let actual_3 = ease_out_in_back_vec3f(vec3f(0.75, 0.125, 0.875), vec3f(0.0, 1.0, -1.0));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.359375, 0.78125, 0.5625), 0.0)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.5625, 0.359375, 0.78125), 0.0);
}

@expects(true)
fn test_ease_out_in_back_vec3f_boundaries() -> bool {
    return all(
            ease_out_in_back_vec3f(vec3f(0.0, 1.0, 0.5), vec3f(16777216.0)) == vec3f(0.0, 1.0, 0.5),
        );
}

@expects(true)
fn test_ease_out_in_vec3f_samples() -> bool {
    let actual_0 = ease_out_in_vec3f(vec3f(0.125, 0.875, 0.25), vec3f(2.0, 3.0, 0.5));

    let actual_3 = ease_out_in_vec3f(vec3f(0.75, 0.125, 0.875), vec3f(64.0, 2.0, 3.0));

    return approx_eq_abs_vec3f(actual_0, vec3f(0.21875, 0.7109375, 0.14644662), 0.00003)
        && approx_eq_abs_vec3f(actual_3, vec3f(0.5, 0.21875, 0.7109375), 0.00003);
}

@expects(true)
fn test_ease_out_in_vec3f_boundaries() -> bool {
    return all(ease_out_in_vec3f(vec3f(0.0, 1.0, 0.5), vec3f(64.0)) == vec3f(0.0, 1.0, 0.5))
        && all(ease_out_in_vec3f(vec3f(-1.0, 2.0, 0.0), vec3f(64.0)) == vec3f(0.0, 1.0, 0.0));
}

// At t = -0.5 and 1.5 the distance in half durations is 2.
// The four powers then give 4, 8, 16 and 32. Back with coefficient
// -2^24 gives 4 * (2 - 2^24) before scaling and translation.

@expects(vec2<bool>(true))
fn test_extend_quadratic_vec3f() -> vec2<bool> {
    let left = ease_out_in_quadratic_vec3f(vec3f(-0.5));
    let right = ease_out_in_quadratic_vec3f(vec3f(1.5));
    return vec2(
            approx_eq_abs_vec3f(left, vec3f(-1.5), 0.0),
            approx_eq_abs_vec3f(right, vec3f(2.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_cubic_vec3f() -> vec2<bool> {
    let left = ease_out_in_cubic_vec3f(vec3f(-0.5));
    let right = ease_out_in_cubic_vec3f(vec3f(1.5));
    return vec2(
            approx_eq_abs_vec3f(left, vec3f(-3.5), 0.0),
            approx_eq_abs_vec3f(right, vec3f(4.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quartic_vec3f() -> vec2<bool> {
    let left = ease_out_in_quartic_vec3f(vec3f(-0.5));
    let right = ease_out_in_quartic_vec3f(vec3f(1.5));
    return vec2(
            approx_eq_abs_vec3f(left, vec3f(-7.5), 0.0),
            approx_eq_abs_vec3f(right, vec3f(8.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quintic_vec3f() -> vec2<bool> {
    let left = ease_out_in_quintic_vec3f(vec3f(-0.5));
    let right = ease_out_in_quintic_vec3f(vec3f(1.5));
    return vec2(
            approx_eq_abs_vec3f(left, vec3f(-15.5), 0.0),
            approx_eq_abs_vec3f(right, vec3f(16.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_back_vec3f() -> vec2<bool> {
    let left = ease_out_in_back_vec3f(vec3f(-0.5), vec3f(-16777216.0));
    let right = ease_out_in_back_vec3f(vec3f(1.5), vec3f(-16777216.0));
    return vec2(
            approx_eq_abs_vec3f(left, vec3f(33554428.0), 0.0),
            approx_eq_abs_vec3f(right, vec3f(-33554428.0), 0.0),
        );
}

// The lower bound maps to 2^23. The half-unit translation rounds
// away in each result, leaving exactly -2^(23n - 1).
// At the upper bound, round ((2^23 - 1)^n + 1)/2 to nearest f32.
// Only the first two binomial terms survive rounding at each power.

@expects(vec4<bool>(true))
fn test_lower_bound_vec3f() -> vec4<bool> {
    let x = vec3f(-4194303.5);
    return vec4(
            all(ease_out_in_quadratic_vec3f(x) == vec3f(-35184372088832.0)),
            all(ease_out_in_cubic_vec3f(x) == vec3f(-295147905179352825856.0)),
            all(ease_out_in_quartic_vec3f(x) == vec3f(-2.4758800785707605e27)),
            all(ease_out_in_quintic_vec3f(x) == vec3f(-2.076918743413931e34)),
        );
}

@expects(vec4<bool>(true))
fn test_upper_bound_vec3f() -> vec4<bool> {
    let x = vec3f(4194304.0);
    return vec4(
            all(ease_out_in_quadratic_vec3f(x) == vec3f(35184363700224.0)),
            all(ease_out_in_cubic_vec3f(x) == vec3f(2.9514779962623656e20)),
            all(ease_out_in_quartic_vec3f(x) == vec3f(2.4758788979791398e27)),
            all(ease_out_in_quintic_vec3f(x) == vec3f(2.0769175054738918e34)),
        );
}

// At t = 2^-26 the linear term (3 + 2^24)t is about 0.25.
// Higher terms and rounding of the cubic contribute less than 2e-7.
@expects(true)
fn test_back_near_start_vec3f() -> bool {
    let value = ease_out_in_back_vec3f(vec3f(1.4901161193847656e-8), vec3f(16777216.0));
    return approx_eq_abs_vec3f(value, vec3f(0.25), 0.0000002);
}

// At 1/5 the Penner cosines are all -1/2. The bounce parabola
// gives (0.75 + 0.4^2)/2. Allow 1e-6 for rounding that parabola
// and the same transcendental tolerances as at dyadic arguments.
@expects(vec4<bool>(true))
fn test_penner_one_fifth_vec3f() -> vec4<bool> {
    let x = vec3f(0.2);
    return vec4(
            approx_eq_abs_vec3f(ease_in_penner_elastic_vec3f(x), vec3f(-0.001953125), 0.0005),
            approx_eq_abs_vec3f(ease_out_penner_elastic_vec3f(x), vec3f(1.125), 0.0005),
            approx_eq_abs_vec3f(ease_in_out_penner_elastic_vec3f(x), vec3f(-0.00390625), 0.00025),
            approx_eq_abs_vec3f(ease_out_in_penner_elastic_vec3f(x), vec3f(0.515625), 0.00025),
        );
}

@expects(vec3<bool>(true))
fn test_out_in_one_fifth_vec3f() -> vec3<bool> {
    let x = vec3f(0.2);
    return vec3(
            approx_eq_abs_vec3f(ease_out_in_elastic_vec3f(x), vec3f(0.5096568), 0.00025),
            approx_eq_abs_vec3f(ease_out_in_exponential_vec3f(x), vec3f(0.4692082), 0.0000015),
            approx_eq_abs_vec3f(ease_out_in_bounce_vec3f(x), vec3f(0.455), 0.000001),
        );
}

// At distance nearly one, the envelope reduces the trig error below
// 5e-7. Allow another 5e-7 for rounding, well below the smallest jump.
@expects(vec3<bool>(true))
fn test_penner_jumps_vec3f() -> vec3<bool> {
    let a = vec3f(0.000001);
    let b = vec3f(0.999999);
    return vec3(
            approx_eq_abs_vec3f(ease_in_penner_elastic_vec3f(a), vec3f(-0.000488267), 0.000001)
            && approx_eq_abs_vec3f(ease_out_penner_elastic_vec3f(b), vec3f(1.0004883), 0.000001),
            approx_eq_abs_vec3f(ease_in_out_penner_elastic_vec3f(a), vec3f(0.000084804), 0.000001)
            && approx_eq_abs_vec3f(ease_in_out_penner_elastic_vec3f(b), vec3f(0.9999152), 0.000001),
            approx_eq_abs_vec3f(
                ease_out_in_penner_elastic_vec3f(vec3f(0.499999)),
                vec3f(0.50024414),
                0.000001,
            ) && approx_eq_abs_vec3f(
                ease_out_in_penner_elastic_vec3f(vec3f(0.500001)),
                vec3f(0.49975586),
                0.000001,
            ),
        );
}

@expects(true)
fn test_ease_in_penner_elastic_vec4f_samples() -> bool {
    let actual_0 = ease_in_penner_elastic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(
            actual_0,
            vec4f(0.002011491, -0.3641188, -0.005524272, 0.088388346),
            0.0005,
        );
}

@expects(true)
fn test_ease_in_penner_elastic_vec4f_boundaries() -> bool {
    return all(
            ease_in_penner_elastic_vec4f(vec4f(0.0, 1.0, -1.0, 2.0)) == vec4f(0.0, 1.0, 0.0, 1.0),
        );
}

@expects(true)
fn test_ease_out_penner_elastic_vec4f_samples() -> bool {
    let actual_0 = ease_out_penner_elastic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(1.3641188, 0.9979885, 0.9116117, 1.0055243), 0.0005);
}

@expects(true)
fn test_ease_out_penner_elastic_vec4f_boundaries() -> bool {
    return all(
            ease_out_penner_elastic_vec4f(vec4f(0.0, 1.0, -1.0, 2.0)) == vec4f(0.0, 1.0, 0.0, 1.0),
        );
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec4f_samples() -> bool {
    let actual_0 = ease_in_out_penner_elastic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(
            actual_0,
            vec4f(-0.001381068, 1.001381, 0.011969444, 0.98803055),
            0.00025,
        );
}

@expects(true)
fn test_ease_in_out_penner_elastic_vec4f_boundaries() -> bool {
    return all(
            ease_in_out_penner_elastic_vec4f(vec4f(0.0, 1.0, 0.5, -1.0))
            == vec4f(0.0, 1.0, 0.5, 0.0),
        ) && all(
            ease_in_out_penner_elastic_vec4f(vec4f(2.0, 0.0, 1.0, 0.5))
            == vec4f(1.0, 0.0, 1.0, 0.5),
        );
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_penner_elastic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(
            actual_0,
            vec4f(0.45580584, 0.54419416, 0.5078125, 0.4921875),
            0.00025,
        );
}

@expects(true)
fn test_ease_out_in_penner_elastic_vec4f_boundaries() -> bool {
    return all(
            ease_out_in_penner_elastic_vec4f(vec4f(0.0, 1.0, 0.5, -1.0))
            == vec4f(0.0, 1.0, 0.5, 0.0),
        ) && all(
            ease_out_in_penner_elastic_vec4f(vec4f(2.0, 0.0, 1.0, 0.5))
            == vec4f(1.0, 0.0, 1.0, 0.5),
        );
}

@expects(true)
fn test_ease_out_in_elastic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_elastic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(
            actual_0,
            vec4f(0.46617526, 0.53382474, 0.51104856, 0.48895144),
            0.00025,
        );
}

@expects(true)
fn test_ease_out_in_elastic_vec4f_boundaries() -> bool {
    return all(ease_out_in_elastic_vec4f(vec4f(0.0, 1.0, 0.5, -1.0)) == vec4f(0.0, 1.0, 0.5, 0.0))
        && all(ease_out_in_elastic_vec4f(vec4f(2.0, 0.0, 1.0, 0.5)) == vec4f(1.0, 0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_bounce_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_bounce_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.23632813, 0.7636719, 0.3828125, 0.6171875), 0.0);
}

@expects(true)
fn test_ease_out_in_bounce_vec4f_boundaries() -> bool {
    return all(ease_out_in_bounce_vec4f(vec4f(0.0, 1.0, 0.5, -1.0)) == vec4f(0.0, 1.0, 0.5, 0.0))
        && all(ease_out_in_bounce_vec4f(vec4f(2.0, 0.0, 1.0, 0.5)) == vec4f(1.0, 0.0, 1.0, 0.5));
}

@expects(true)
fn test_ease_out_in_exponential_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_exponential_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(
            actual_0,
            vec4f(0.412014, 0.587986, 0.4848485, 0.5151515),
            0.0000015,
        );
}

@expects(true)
fn test_ease_out_in_exponential_vec4f_boundaries() -> bool {
    return all(
            ease_out_in_exponential_vec4f(vec4f(0.0, 1.0, 0.5, -1.0)) == vec4f(0.0, 1.0, 0.5, 0.0),
        ) && all(
            ease_out_in_exponential_vec4f(vec4f(2.0, 0.0, 1.0, 0.5)) == vec4f(1.0, 0.0, 1.0, 0.5),
        );
}

@expects(true)
fn test_ease_out_in_quadratic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_quadratic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.21875, 0.78125, 0.375, 0.625), 0.0);
}

@expects(true)
fn test_ease_out_in_quadratic_vec4f_boundaries() -> bool {
    return all(ease_out_in_quadratic_vec4f(vec4f(0.0, 1.0, 0.5, 0.0)) == vec4f(0.0, 1.0, 0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_cubic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_cubic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.2890625, 0.7109375, 0.4375, 0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_cubic_vec4f_boundaries() -> bool {
    return all(ease_out_in_cubic_vec4f(vec4f(0.0, 1.0, 0.5, 0.0)) == vec4f(0.0, 1.0, 0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_quartic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_quartic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.34179688, 0.6582031, 0.46875, 0.53125), 0.0);
}

@expects(true)
fn test_ease_out_in_quartic_vec4f_boundaries() -> bool {
    return all(ease_out_in_quartic_vec4f(vec4f(0.0, 1.0, 0.5, 0.0)) == vec4f(0.0, 1.0, 0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_quintic_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_quintic_vec4f(vec4f(0.125, 0.875, 0.25, 0.75));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.38134766, 0.61865234, 0.484375, 0.515625), 0.0);
}

@expects(true)
fn test_ease_out_in_quintic_vec4f_boundaries() -> bool {
    return all(ease_out_in_quintic_vec4f(vec4f(0.0, 1.0, 0.5, 0.0)) == vec4f(0.0, 1.0, 0.5, 0.0));
}

@expects(true)
fn test_ease_out_in_back_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_back_vec4f(
            vec4f(0.125, 0.875, 0.25, 0.75),
            vec4f(1.0, -1.0, 2.0, 0.0),
        );

    return approx_eq_abs_vec4f(actual_0, vec4f(0.359375, 0.78125, 0.5625, 0.5625), 0.0);
}

@expects(true)
fn test_ease_out_in_back_vec4f_boundaries() -> bool {
    return all(
            ease_out_in_back_vec4f(vec4f(0.0, 1.0, 0.5, 0.0), vec4f(16777216.0))
            == vec4f(0.0, 1.0, 0.5, 0.0),
        );
}

@expects(true)
fn test_ease_out_in_vec4f_samples() -> bool {
    let actual_0 = ease_out_in_vec4f(vec4f(0.125, 0.875, 0.25, 0.75), vec4f(2.0, 3.0, 0.5, 64.0));

    return approx_eq_abs_vec4f(actual_0, vec4f(0.21875, 0.7109375, 0.14644662, 0.5), 0.00003);
}

@expects(true)
fn test_ease_out_in_vec4f_boundaries() -> bool {
    return all(
            ease_out_in_vec4f(vec4f(0.0, 1.0, 0.5, -1.0), vec4f(64.0)) == vec4f(0.0, 1.0, 0.5, 0.0),
        ) && all(
            ease_out_in_vec4f(vec4f(2.0, 0.0, 1.0, 0.5), vec4f(64.0)) == vec4f(1.0, 0.0, 1.0, 0.5),
        );
}

// At t = -0.5 and 1.5 the distance in half durations is 2.
// The four powers then give 4, 8, 16 and 32. Back with coefficient
// -2^24 gives 4 * (2 - 2^24) before scaling and translation.

@expects(vec2<bool>(true))
fn test_extend_quadratic_vec4f() -> vec2<bool> {
    let left = ease_out_in_quadratic_vec4f(vec4f(-0.5));
    let right = ease_out_in_quadratic_vec4f(vec4f(1.5));
    return vec2(
            approx_eq_abs_vec4f(left, vec4f(-1.5), 0.0),
            approx_eq_abs_vec4f(right, vec4f(2.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_cubic_vec4f() -> vec2<bool> {
    let left = ease_out_in_cubic_vec4f(vec4f(-0.5));
    let right = ease_out_in_cubic_vec4f(vec4f(1.5));
    return vec2(
            approx_eq_abs_vec4f(left, vec4f(-3.5), 0.0),
            approx_eq_abs_vec4f(right, vec4f(4.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quartic_vec4f() -> vec2<bool> {
    let left = ease_out_in_quartic_vec4f(vec4f(-0.5));
    let right = ease_out_in_quartic_vec4f(vec4f(1.5));
    return vec2(
            approx_eq_abs_vec4f(left, vec4f(-7.5), 0.0),
            approx_eq_abs_vec4f(right, vec4f(8.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_quintic_vec4f() -> vec2<bool> {
    let left = ease_out_in_quintic_vec4f(vec4f(-0.5));
    let right = ease_out_in_quintic_vec4f(vec4f(1.5));
    return vec2(
            approx_eq_abs_vec4f(left, vec4f(-15.5), 0.0),
            approx_eq_abs_vec4f(right, vec4f(16.5), 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_extend_back_vec4f() -> vec2<bool> {
    let left = ease_out_in_back_vec4f(vec4f(-0.5), vec4f(-16777216.0));
    let right = ease_out_in_back_vec4f(vec4f(1.5), vec4f(-16777216.0));
    return vec2(
            approx_eq_abs_vec4f(left, vec4f(33554428.0), 0.0),
            approx_eq_abs_vec4f(right, vec4f(-33554428.0), 0.0),
        );
}

// The lower bound maps to 2^23. The half-unit translation rounds
// away in each result, leaving exactly -2^(23n - 1).
// At the upper bound, round ((2^23 - 1)^n + 1)/2 to nearest f32.
// Only the first two binomial terms survive rounding at each power.

@expects(vec4<bool>(true))
fn test_lower_bound_vec4f() -> vec4<bool> {
    let x = vec4f(-4194303.5);
    return vec4(
            all(ease_out_in_quadratic_vec4f(x) == vec4f(-35184372088832.0)),
            all(ease_out_in_cubic_vec4f(x) == vec4f(-295147905179352825856.0)),
            all(ease_out_in_quartic_vec4f(x) == vec4f(-2.4758800785707605e27)),
            all(ease_out_in_quintic_vec4f(x) == vec4f(-2.076918743413931e34)),
        );
}

@expects(vec4<bool>(true))
fn test_upper_bound_vec4f() -> vec4<bool> {
    let x = vec4f(4194304.0);
    return vec4(
            all(ease_out_in_quadratic_vec4f(x) == vec4f(35184363700224.0)),
            all(ease_out_in_cubic_vec4f(x) == vec4f(2.9514779962623656e20)),
            all(ease_out_in_quartic_vec4f(x) == vec4f(2.4758788979791398e27)),
            all(ease_out_in_quintic_vec4f(x) == vec4f(2.0769175054738918e34)),
        );
}

// At t = 2^-26 the linear term (3 + 2^24)t is about 0.25.
// Higher terms and rounding of the cubic contribute less than 2e-7.
@expects(true)
fn test_back_near_start_vec4f() -> bool {
    let value = ease_out_in_back_vec4f(vec4f(1.4901161193847656e-8), vec4f(16777216.0));
    return approx_eq_abs_vec4f(value, vec4f(0.25), 0.0000002);
}

// At 1/5 the Penner cosines are all -1/2. The bounce parabola
// gives (0.75 + 0.4^2)/2. Allow 1e-6 for rounding that parabola
// and the same transcendental tolerances as at dyadic arguments.
@expects(vec4<bool>(true))
fn test_penner_one_fifth_vec4f() -> vec4<bool> {
    let x = vec4f(0.2);
    return vec4(
            approx_eq_abs_vec4f(ease_in_penner_elastic_vec4f(x), vec4f(-0.001953125), 0.0005),
            approx_eq_abs_vec4f(ease_out_penner_elastic_vec4f(x), vec4f(1.125), 0.0005),
            approx_eq_abs_vec4f(ease_in_out_penner_elastic_vec4f(x), vec4f(-0.00390625), 0.00025),
            approx_eq_abs_vec4f(ease_out_in_penner_elastic_vec4f(x), vec4f(0.515625), 0.00025),
        );
}

@expects(vec3<bool>(true))
fn test_out_in_one_fifth_vec4f() -> vec3<bool> {
    let x = vec4f(0.2);
    return vec3(
            approx_eq_abs_vec4f(ease_out_in_elastic_vec4f(x), vec4f(0.5096568), 0.00025),
            approx_eq_abs_vec4f(ease_out_in_exponential_vec4f(x), vec4f(0.4692082), 0.0000015),
            approx_eq_abs_vec4f(ease_out_in_bounce_vec4f(x), vec4f(0.455), 0.000001),
        );
}

// At distance nearly one, the envelope reduces the trig error below
// 5e-7. Allow another 5e-7 for rounding, well below the smallest jump.
@expects(vec3<bool>(true))
fn test_penner_jumps_vec4f() -> vec3<bool> {
    let a = vec4f(0.000001);
    let b = vec4f(0.999999);
    return vec3(
            approx_eq_abs_vec4f(ease_in_penner_elastic_vec4f(a), vec4f(-0.000488267), 0.000001)
            && approx_eq_abs_vec4f(ease_out_penner_elastic_vec4f(b), vec4f(1.0004883), 0.000001),
            approx_eq_abs_vec4f(ease_in_out_penner_elastic_vec4f(a), vec4f(0.000084804), 0.000001)
            && approx_eq_abs_vec4f(ease_in_out_penner_elastic_vec4f(b), vec4f(0.9999152), 0.000001),
            approx_eq_abs_vec4f(
                ease_out_in_penner_elastic_vec4f(vec4f(0.499999)),
                vec4f(0.50024414),
                0.000001,
            ) && approx_eq_abs_vec4f(
                ease_out_in_penner_elastic_vec4f(vec4f(0.500001)),
                vec4f(0.49975586),
                0.000001,
            ),
        );
}
