// Generated from src/shaders/colour/tint.test.wesl.j2. Do not edit.
import nibe_gpu::colour::adjust::{retint_vec3f, tint_preserve_luminance_vec3f};
import nibe_gpu::colour::luminance::luminance_vec3f;
import nibe_gpu::math::float::comparison::{approx_eq_each_vec3f, approx_eq_rel_f32};

// Expected values were calculated in double precision from the decimal
// inputs. Relative tolerances are the documented bound plus 1e-7. That margin
// covers rounding the inputs, the luminance weights and the expected literal
// to f32, which together move these results by less than 1e-7.

@expects(vec3<bool>(true))
fn test_retint_scales_each_channel_vec3f() -> vec3<bool> {
    // new_average / average = (2, 0.4, 2), so (0.2, 0.5, 0.9) becomes
    // (0.4, 0.2, 1.8). The blue result shows that values above 1 are kept.
    let result = retint_vec3f(vec3f(0.2, 0.5, 0.9), vec3f(0.4, 0.25, 0.3), vec3f(0.8, 0.1, 0.6));
    return approx_eq_each_vec3f(result, vec3f(0.4, 0.2, 1.8), 0.0, 5e-7);
}

@expects(vec3<bool>(true))
fn test_retint_average_becomes_new_average_vec3f() -> vec3<bool> {
    // A sample equal to the old average colour becomes the new one.
    let result = retint_vec3f(
            vec3f(0.4171, 0.2544, 0.1067),
            vec3f(0.4171, 0.2544, 0.1067),
            vec3f(0.3, 0.6, 0.05),
        );
    return approx_eq_each_vec3f(result, vec3f(0.3, 0.6, 0.05), 0.0, 5e-7);
}

@expects(vec3f(8.673617379884035e-19, 1152921504606846976.0, 1152921504606846976.0))
fn test_retint_extreme_ratios_vec3f() -> vec3f {
    // Powers of two from 2^-60 to 2^60 give ratios of 2^-120, 2^120 and 1,
    // and exact results of 2^-60, 2^60 and 2^60.
    let small = 8.673617379884035e-19;
    let large = 1152921504606846976.0;
    return retint_vec3f(
            vec3f(large, small, large),
            vec3f(large, small, small),
            vec3f(small, large, small),
        );
}

@expects(vec3<bool>(true))
fn test_tint_preserve_luminance_full_vec3f() -> vec3<bool> {
    // luminance(0.5, 0.25, 1) = 0.3573 and luminance(red) = 0.2126, so a full
    // tint gives red scaled by 0.3573 / 0.2126 = 1.6806208842897459. An
    // unweighted channel average would give a different scale.
    let result = tint_preserve_luminance_vec3f(vec3f(0.5, 0.25, 1.0), vec3f(1.0, 0.0, 0.0), 1.0);
    return approx_eq_each_vec3f(result, vec3f(1.6806208842897459, 0.0, 0.0), 0.0, 2.1e-6);
}

@expects(vec3<bool>(true))
fn test_tint_preserve_luminance_blue_grows_vec3f() -> vec3<bool> {
    // Blue's weight is 0.0722, so matching mid-grey's luminance 0.5 needs a
    // blue component of 0.5 / 0.0722 = 6.925207756232687.
    let result = tint_preserve_luminance_vec3f(vec3f(0.5), vec3f(0.0, 0.0, 1.0), 1.0);
    return approx_eq_each_vec3f(result, vec3f(0.0, 0.0, 6.925207756232687), 0.0, 2.1e-6);
}

@expects(vec3<bool>(true))
fn test_tint_preserve_luminance_half_vec3f() -> vec3<bool> {
    // Halfway between (0.5, 0.25, 1) and (1.6806208842897459, 0, 0).
    let result = tint_preserve_luminance_vec3f(vec3f(0.5, 0.25, 1.0), vec3f(2.0, 0.0, 0.0), 0.5);
    return approx_eq_each_vec3f(result, vec3f(1.0903104421448728, 0.125, 0.5), 0.0, 2.1e-6);
}

@expects(vec4<bool>(true))
fn test_tint_preserve_luminance_keeps_luminance_vec3f() -> vec4<bool> {
    // Every amount keeps luminance 0.3573, including extrapolation past 1.
    // A greenish tint checks that the weights set the result. Amount 0 returns
    // the input exactly. The tolerances add 5e-7 to
    // the documented bound for the check's own `luminance_vec3f` call.
    // Extrapolating mixes terms of opposite sign, so that check allows twice
    // the rounding error.
    let rgb = vec3f(0.5, 0.25, 1.0);
    let tint = vec3f(0.1, 0.9, 0.3);
    return vec4(
            approx_eq_rel_f32(
                luminance_vec3f(tint_preserve_luminance_vec3f(rgb, tint, 0.3)),
                0.3573,
                2.5e-6,
            ),
            approx_eq_rel_f32(
                luminance_vec3f(tint_preserve_luminance_vec3f(rgb, tint, 1.0)),
                0.3573,
                2.5e-6,
            ),
            approx_eq_rel_f32(
                luminance_vec3f(tint_preserve_luminance_vec3f(rgb, tint, 1.5)),
                0.3573,
                5e-6,
            ),
            all(tint_preserve_luminance_vec3f(rgb, tint, 0.0) == rgb),
        );
}

@expects(vec3f(0.0))
fn test_tint_preserve_luminance_black_vec3f() -> vec3f {
    // Black has no luminance to keep, so it stays black at any amount.
    return tint_preserve_luminance_vec3f(vec3f(0.0), vec3f(0.2, 0.7, 0.1), 0.8);
}
