// Generated from src/shaders/colour/band.test.wesl.j2. Do not edit.
import nibe_gpu::colour::adjust::{band_lighting_vec3f, band_luminance_vec3f};
import nibe_gpu::math::float::comparison::approx_eq_each_vec3f;

// Expected values were calculated in double precision from the decimal
// inputs. Relative tolerances are the documented bound plus 1e-7. That margin
// covers rounding the inputs, the luminance weights and the expected literal
// to f32, which together move these results by less than 1e-7.
// Inputs keep the scaled level well away from halfway points, and together
// they tell nearest rounding apart from rounding down or up.

@expects(vec3<bool>(true))
fn test_band_luminance_rounds_down_vec3f() -> vec3<bool> {
    // luminance(0.5, 0.25, 1) = 0.3573; with 4 steps, 1.4292 rounds to 1, so
    // the luminance becomes 0.25 and every channel is scaled by 0.25 / 0.3573.
    let result = band_luminance_vec3f(vec3f(0.5, 0.25, 1.0), 4.0);
    return approx_eq_each_vec3f(
            result,
            vec3f(0.3498460677301987, 0.17492303386509936, 0.6996921354603974),
            0.0,
            2.1e-6,
        );
}

@expects(vec3<bool>(true))
fn test_band_luminance_rounds_up_vec3f() -> vec3<bool> {
    // luminance(0.8, 0.6, 0.2) = 0.61364; with 3 steps, 1.84092 rounds to 2, so
    // the luminance becomes 2/3 and every channel is scaled by (2/3) / 0.61364.
    let result = band_luminance_vec3f(vec3f(0.8, 0.6, 0.2), 3.0);
    return approx_eq_each_vec3f(
            result,
            vec3f(0.8691306520652717, 0.6518479890489538, 0.21728266301631793),
            0.0,
            2.1e-6,
        );
}

@expects(vec3<bool>(true))
fn test_band_luminance_above_one_vec3f() -> vec3<bool> {
    // luminance(1.5, 2, 2.5) = 1.9298; with 2 steps, 3.8596 rounds to 4, so
    // the luminance becomes 2. Levels above 1 are not clamped.
    let result = band_luminance_vec3f(vec3f(1.5, 2.0, 2.5), 2.0);
    return approx_eq_each_vec3f(
            result,
            vec3f(1.5545652399212353, 2.0727536532283137, 2.5909420665353924),
            0.0,
            2.1e-6,
        );
}

@expects(vec3<bool>(true))
fn test_band_luminance_fractional_steps_vec3f() -> vec3<bool> {
    // With 2.5 steps, 0.3573 * 2.5 = 0.89325 rounds to 1, so the luminance
    // becomes 1 / 2.5 = 0.4 and every channel is scaled by 0.4 / 0.3573.
    let result = band_luminance_vec3f(vec3f(0.5, 0.25, 1.0), 2.5);
    return approx_eq_each_vec3f(
            result,
            vec3f(0.5597537108708455, 0.27987685543542273, 1.119507421741691),
            0.0,
            2.1e-6,
        );
}

@expects(vec3<bool>(true))
fn test_band_luminance_one_step_vec3f() -> vec3<bool> {
    // With 1 step, luminance 0.61364 rounds to 1, so every channel is scaled
    // by 1 / 0.61364.
    let result = band_luminance_vec3f(vec3f(0.8, 0.6, 0.2), 1.0);
    return approx_eq_each_vec3f(
            result,
            vec3f(1.3036959780979078, 0.9777719835734306, 0.32592399452447696),
            0.0,
            2.1e-6,
        );
}

@expects(array<f32, 6>(0.0, 0.0, 0.0, 0.0, 0.0, 0.0))
fn test_band_luminance_to_black_vec3f() -> array<f32, 6> {
    // Black stays black, and a dark colour whose level rounds to 0 becomes black.
    let black = band_luminance_vec3f(vec3f(0.0), 4.0);
    let dark = band_luminance_vec3f(vec3f(0.05, 0.02, 0.1), 4.0);
    return array(black.r, black.g, black.b, dark.r, dark.g, dark.b);
}

@expects(vec3<bool>(true))
fn test_band_lighting_rounds_up_vec3f() -> vec3<bool> {
    // `lit` is 0.7 times `base`; with 4 steps, 2.8 rounds to 3, so the result
    // is 0.75 times `base`.
    let base = vec3f(0.8, 0.6, 0.2);
    let result = band_lighting_vec3f(base * 0.7, base, 4.0);
    return approx_eq_each_vec3f(result, vec3f(0.6, 0.45, 0.15), 0.0, 1.1e-6);
}

@expects(vec3<bool>(true))
fn test_band_lighting_keeps_base_colour_vec3f() -> vec3<bool> {
    // Grey light of luminance 0.3 on a base of luminance 0.61364 gives level
    // 0.48889; with 3 steps, 1.46666 rounds to 1. The result is `base / 3`,
    // with the colour of `base`.
    let result = band_lighting_vec3f(vec3f(0.3), vec3f(0.8, 0.6, 0.2), 3.0);
    return approx_eq_each_vec3f(
            result,
            vec3f(0.26666666666666666, 0.2, 0.06666666666666667),
            0.0,
            1.1e-6,
        );
}

@expects(vec3<bool>(true))
fn test_band_lighting_fractional_steps_vec3f() -> vec3<bool> {
    // `lit` is 0.7 times `base`; with 2.5 steps, 1.75 rounds to 2, so the
    // result is 2 / 2.5 = 0.8 times `base`.
    let base = vec3f(0.8, 0.6, 0.2);
    let result = band_lighting_vec3f(base * 0.7, base, 2.5);
    return approx_eq_each_vec3f(result, vec3f(0.64, 0.48, 0.16), 0.0, 1.1e-6);
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_band_lighting_either_side_of_halfway_vec3f() -> array<bool, 6> {
    // With 4 steps, levels 0.62 and 0.63 scale to 2.48 and 2.52, either side
    // of the halfway point 2.5 and far beyond rounding error from it. They
    // band to 0.5 and 0.75 times `base`; rounding down would give 0.5 for both.
    let base = vec3f(0.8, 0.6, 0.2);
    let below = approx_eq_each_vec3f(
            band_lighting_vec3f(base * 0.62, base, 4.0),
            vec3f(0.4, 0.3, 0.1),
            0.0,
            1.1e-6,
        );
    let above = approx_eq_each_vec3f(
            band_lighting_vec3f(base * 0.63, base, 4.0),
            vec3f(0.6, 0.45, 0.15),
            0.0,
            1.1e-6,
        );
    return array(below.x, below.y, below.z, above.x, above.y, above.z);
}

@expects(vec3f(0.0))
fn test_band_lighting_unlit_vec3f() -> vec3f {
    // No light gives level 0 and a black result.
    return band_lighting_vec3f(vec3f(0.0), vec3f(0.8, 0.6, 0.2), 3.0);
}
