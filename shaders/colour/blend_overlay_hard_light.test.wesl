// Generated from src/shaders/colour/blend_overlay_hard_light.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_hard_light_f32,
    blend_hard_light_vec3f,
    blend_overlay_f32,
    blend_overlay_vec3f
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_each_vec3f};

// Hard light uses the source to choose between multiply and screen.
// Overlay uses the backdrop. Inputs on opposite sides of 0.5 catch a swap.
// The hand calculations use the documented formulas and give exact binary
// fractions. Python 3.14.8 (`fractions`) provided a double-precision check
// of both cases just above 0.5. Check exact guarantees with equality and
// allow the documented absolute error of 3e-7 elsewhere.
const tol = 3e-7;

@expects(vec4<bool>(true))
fn test_blend_hard_light_f32() -> vec4<bool> {
    return vec4(
            // Multiply gives 2 * 0.125 * 0.75 = 0.1875. Overlay gives 0.5625.
            approx_eq_abs_f32(blend_hard_light_f32(0.125, 0.75), 0.1875, tol),
            // The light source screens with t = 2 * 0.875 - 1 = 0.75.
            // That gives 0.25 + 0.75 - 0.1875 = 0.8125. Overlay gives 0.4375.
            approx_eq_abs_f32(blend_hard_light_f32(0.875, 0.25), 0.8125, tol),
            // Black gives zero exactly. White gives 1 within the screen tolerance.
            blend_hard_light_f32(0.0, 0.375) == 0.0,
            approx_eq_abs_f32(blend_hard_light_f32(1.0, 0.375), 1.0, tol),
        );
}

@expects(vec3<bool>(true))
fn test_blend_hard_light_at_half_source_f32() -> vec3<bool> {
    return vec3(
            // At 0.5 the multiplier is 1, so both backdrops survive exactly.
            blend_hard_light_f32(0.5, 0.3) == 0.3,
            blend_hard_light_f32(0.5, 0.9) == 0.9,
            // The next `f32` source above 0.5 is 0.5 + 2^-24. Screening with
            // t = 2^-23 gives 0.25 + 0.75 * 2^-23, just above the backdrop.
            approx_eq_abs_f32(
                blend_hard_light_f32(0.5000000596046448, 0.25),
                0.25000008940696716,
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_hard_light_vec3f() -> vec3<bool> {
    // The dark red and blue source channels multiply, while green screens.
    // Red gives 2 * 0.125 * 0.75 = 0.1875.
    // Green gives 0.25 + 0.75 - 0.1875 = 0.8125.
    // Blue gives 2 * 0.375 * 0.625 = 0.46875.
    let result = blend_hard_light_vec3f(vec3f(0.125, 0.875, 0.375), vec3f(0.75, 0.25, 0.625));
    return approx_eq_each_vec3f(result, vec3f(0.1875, 0.8125, 0.46875), tol, 0.0);
}

@expects(vec4<bool>(true))
fn test_blend_overlay_f32() -> vec4<bool> {
    return vec4(
            // The light backdrop screens with t = 2 * 0.75 - 1 = 0.5.
            // That gives 0.125 + 0.5 - 0.0625 = 0.5625. Hard light gives 0.1875.
            approx_eq_abs_f32(blend_overlay_f32(0.125, 0.75), 0.5625, tol),
            // The dark backdrop gives 2 * 0.875 * 0.25 = 0.4375.
            // Hard light gives 0.8125.
            approx_eq_abs_f32(blend_overlay_f32(0.875, 0.25), 0.4375, tol),
            // Black stays at zero exactly. White stays at 1 within tolerance.
            blend_overlay_f32(0.375, 0.0) == 0.0,
            approx_eq_abs_f32(blend_overlay_f32(0.375, 1.0), 1.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_blend_overlay_at_half_f32() -> vec4<bool> {
    return vec4(
            // At a backdrop of 0.5 the multiplier is 1, preserving 0.3 exactly.
            blend_overlay_f32(0.3, 0.5) == 0.3,
            // A mid-grey source preserves both backdrops within tolerance.
            // Screen gives 0.5 + 0.5 - 0.25 = 0.75 and multiply gives
            // 2 * 0.5 * 0.25 = 0.25.
            approx_eq_abs_f32(blend_overlay_f32(0.5, 0.75), 0.75, tol),
            approx_eq_abs_f32(blend_overlay_f32(0.5, 0.25), 0.25, tol),
            // The next `f32` backdrop above 0.5 is 0.5 + 2^-24. Screening with
            // t = 2^-23 gives 0.25 + 0.75 * 2^-23, just above the source.
            approx_eq_abs_f32(
                blend_overlay_f32(0.25, 0.5000000596046448),
                0.25000008940696716,
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_overlay_vec3f() -> vec3<bool> {
    // The light red and blue backdrop channels screen, while green multiplies.
    // Red gives 0.125 + 0.5 - 0.0625 = 0.5625.
    // Green gives 2 * 0.875 * 0.25 = 0.4375.
    // For blue, t = 0.25 gives 0.375 + 0.25 - 0.09375 = 0.53125.
    let result = blend_overlay_vec3f(vec3f(0.125, 0.875, 0.375), vec3f(0.75, 0.25, 0.625));
    return approx_eq_each_vec3f(result, vec3f(0.5625, 0.4375, 0.53125), tol, 0.0);
}
