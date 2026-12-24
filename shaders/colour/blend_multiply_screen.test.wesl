// Generated from src/shaders/colour/blend_multiply_screen.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_multiply_f32,
    blend_multiply_vec3f,
    blend_screen_f32,
    blend_screen_vec3f
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_each_vec3f};

// The expected values come from the documented formulas worked out by hand.
// All the products here fit exactly in `f32`. Screen preserves the other
// input exactly when either input is black. For the remaining screen cases,
// `screen_tol` allows the documented absolute error of 3e-7.
const screen_tol = 3e-7;

@expects(vec4f(0.125, 0.375, 0.0, 1.5))
fn test_blend_multiply_f32() -> vec4f {
    return vec4(
            blend_multiply_f32(0.25, 0.5),
            // White keeps 0.375 unchanged. Black gives 0 for any backdrop.
            blend_multiply_f32(1.0, 0.375),
            blend_multiply_f32(0.0, 0.75),
            // The product 3 * 0.5 = 1.5 stays above 1 without clamping.
            blend_multiply_f32(3.0, 0.5),
        );
}

@expects(vec3f(0.25, 0.1875, 0.375))
fn test_blend_multiply_vec3f() -> vec3f {
    // Red gives 0.5 * 0.5 = 0.25, green gives 0.25 * 0.75 = 0.1875,
    // and blue keeps 1 * 0.375 = 0.375.
    return blend_multiply_vec3f(vec3f(0.5, 0.25, 1.0), vec3f(0.5, 0.75, 0.375));
}

@expects(vec4<bool>(true))
fn test_blend_screen_f32() -> vec4<bool> {
    return vec4(
            // Swapping the inputs leaves 0.25 + 0.5 - 0.125 = 0.625 unchanged.
            approx_eq_abs_f32(blend_screen_f32(0.25, 0.5), 0.625, screen_tol),
            approx_eq_abs_f32(blend_screen_f32(0.5, 0.25), 0.625, screen_tol),
            // Subtracting the product gives 0.75 + 0.75 - 0.5625 = 0.9375.
            approx_eq_abs_f32(blend_screen_f32(0.75, 0.75), 0.9375, screen_tol),
            // In exact arithmetic, 1 + 0.3 - 0.3 = 1. Rounding the sum can
            // leave the final result one `f32` step below 1, so allow the
            // documented screen error.
            approx_eq_abs_f32(blend_screen_f32(1.0, 0.3), 1.0, screen_tol),
        );
}

@expects(vec4<bool>(true))
fn test_blend_screen_black_returns_other_exactly_f32() -> vec4<bool> {
    // Black must preserve the other input exactly in either order.
    // In `f32`, 1 - 1e-10 rounds to 1, so inverting both inputs first
    // would lose the small value and give zero.
    return vec4(
            blend_screen_f32(0.0, 0.3) == 0.3,
            blend_screen_f32(0.3, 0.0) == 0.3,
            blend_screen_f32(0.0, 1e-10) == 1e-10,
            blend_screen_f32(1e-10, 0.0) == 1e-10,
        );
}

@expects(vec3<bool>(true))
fn test_blend_screen_vec3f() -> vec3<bool> {
    // Red gives 0.25 + 0.5 - 0.125 = 0.625.
    // Green gives 0.5 + 0.125 - 0.0625 = 0.5625.
    // Blue gives 0.75 + 0.75 - 0.5625 = 0.9375.
    let result = blend_screen_vec3f(vec3f(0.25, 0.5, 0.75), vec3f(0.5, 0.125, 0.75));
    return approx_eq_each_vec3f(result, vec3f(0.625, 0.5625, 0.9375), screen_tol, 0.0);
}
