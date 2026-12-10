// Generated from src/shaders/light/attenuation.test.wesl.j2. Do not edit.
import nibe_gpu::light::attenuation::{
    inverse_square_attenuation_f32,
    range_falloff_window_f32,
    windowed_inverse_square_attenuation_f32
};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec4f, approx_eq_f32};

// The inputs are powers of two, so the expected values are exact. The
// tolerances allow the less accurate division of fast math.

@expects(vec4<bool>(true))
fn test_inverse_square_attenuation() -> vec4<bool> {
    let got = vec4f(
            // Distance 2.
            inverse_square_attenuation_f32(4.0, 0.5),
            // Distance 0.2 is inside the minimum of 0.5, so 1 / 0.25.
            inverse_square_attenuation_f32(0.04, 0.5),
            // At the light itself.
            inverse_square_attenuation_f32(0.0, 0.5),
            // Exactly at the minimum.
            inverse_square_attenuation_f32(0.25, 0.5),
        );
    return approx_eq_each_vec4f(got, vec4f(0.25, 4.0, 4.0, 4.0), 0.0, 1e-6);
}

@expects(vec4<bool>(true))
fn test_range_falloff_window_inside_range() -> vec4<bool> {
    // Range 2, so the squared range is 4.
    let got = vec4f(
            // At the light the window is 1.
            range_falloff_window_f32(0.0, 2.0),
            // A quarter of the squared range: (1 - 1/16)^2 = 225 / 256.
            range_falloff_window_f32(1.0, 2.0),
            // Half the squared range: (1 - 1/4)^2.
            range_falloff_window_f32(2.0, 2.0),
            // Three quarters: (1 - 9/16)^2 = 49 / 256.
            range_falloff_window_f32(3.0, 2.0),
        );
    return approx_eq_each_vec4f(got, vec4f(1.0, 0.87890625, 0.5625, 0.19140625), 1e-6, 1e-6);
}

@expects(vec4<bool>(true))
fn test_range_falloff_window_at_and_beyond_range() -> vec4<bool> {
    let got = vec4f(
            range_falloff_window_f32(4.0, 2.0),
            range_falloff_window_f32(9.0, 2.0),
            range_falloff_window_f32(1e6, 2.0),
            // A distant point and a tiny range, whose squared ratio would overflow
            // if it were computed directly.
            range_falloff_window_f32(
                1152921504606846976.0,
                8.67361737988403547205962240695953369140625e-19,
            ),
        );
    return approx_eq_each_vec4f(got, vec4f(0.0), 1e-6, 0.0);
}

@expects(true)
fn test_range_falloff_window_flat_at_range() -> bool {
    // Just inside the range the window is tiny: with $`x = 1 - \epsilon`$ it
    // is about $`4\epsilon^2`$, so it meets 0 with zero slope. Here
    // $`\epsilon = 1/64`$.
    return approx_eq_f32(
            range_falloff_window_f32(4.0 * (1.0 - 1.0 / 64.0), 2.0),
            0.000961363316,
            1e-7,
            1e-4,
        );
}

@expects(vec4<bool>(true))
fn test_windowed_inverse_square_attenuation() -> vec4<bool> {
    let got = vec4f(
            // Half the squared range: 0.5625 / 2.
            windowed_inverse_square_attenuation_f32(2.0, 2.0, 0.5),
            // Inside the minimum distance the window is close to 1:
            // (1 - (0.04 / 4)^2)^2 / 0.25.
            windowed_inverse_square_attenuation_f32(0.04, 2.0, 0.5),
            // At the light.
            windowed_inverse_square_attenuation_f32(0.0, 2.0, 0.5),
            // Beyond the range.
            windowed_inverse_square_attenuation_f32(5.0, 2.0, 0.5),
        );
    return approx_eq_each_vec4f(got, vec4f(0.28125, 3.99920004, 4.0, 0.0), 1e-6, 1e-6);
}
