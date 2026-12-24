// Generated from src/shaders/colour/blend_dodge_burn.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_colour_burn_f32,
    blend_colour_burn_vec3f,
    blend_colour_dodge_f32,
    blend_colour_dodge_vec3f
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_each_vec3f};

// The expected values come from the documented formulas worked out by hand.
// Check fully clamped results exactly. For other results with exact `f32`
// expectations, `tol` allows the documented absolute error of 5e-7.
// Python 3.14.8 supplied the double-precision decimals for 2/3 and 1/3.
// Rounding those literals to `f32` accounts for the extra 1e-7 in `rounded_tol`.
const tol = 5e-7;
const rounded_tol = 6e-7;

@expects(vec4<bool>(true))
fn test_blend_colour_dodge_f32() -> vec4<bool> {
    return vec4(
            // A source of 0.5 doubles the backdrop, giving 0.25 / (1 - 0.5) = 0.5.
            approx_eq_abs_f32(blend_colour_dodge_f32(0.5, 0.25), 0.5, tol),
            // Swapping the inputs gives 0.5 / (1 - 0.25) = 2/3.
            approx_eq_abs_f32(blend_colour_dodge_f32(0.25, 0.5), 0.6666666666666666, rounded_tol),
            // A brighter source gives 0.125 / (1 - 0.75) = 0.5.
            approx_eq_abs_f32(blend_colour_dodge_f32(0.75, 0.125), 0.5, tol),
            // Black leaves the backdrop unchanged since 0.375 / 1 = 0.375.
            approx_eq_abs_f32(blend_colour_dodge_f32(0.0, 0.375), 0.375, tol),
        );
}

@expects(vec4f(1.0, 1.0, 1.0, 0.0))
fn test_blend_colour_dodge_limits_f32() -> vec4f {
    return vec4(
            // The quotient 0.5 / (1 - 0.75) = 2 clamps to white.
            blend_colour_dodge_f32(0.75, 0.5),
            // White brings even the smallest supported positive backdrop (2^-60)
            // all the way to white.
            blend_colour_dodge_f32(1.0, 0.5),
            blend_colour_dodge_f32(1.0, 8.673617379884035e-19),
            // Black is the exception. A white source leaves it black.
            blend_colour_dodge_f32(1.0, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_blend_colour_dodge_just_outside_range_f32() -> vec4<bool> {
    // Check that small rounding errors beyond [0, 1] give the same colours
    // as the nearest endpoint. The first `f32` above 1 is 1.0000001192092896.
    return vec4(
            // Just above 1, the source still turns grey to white and leaves
            // black alone. Dividing by a negative 1 - s would turn grey black.
            blend_colour_dodge_f32(1.0000001192092896, 0.3) == 1.0,
            blend_colour_dodge_f32(1.0000001192092896, 0.0) == 0.0,
            // A slightly negative backdrop stays black.
            blend_colour_dodge_f32(0.5, -1e-7) == 0.0,
            // A slightly negative source preserves the backdrop within `tol`.
            approx_eq_abs_f32(blend_colour_dodge_f32(-1e-7, 0.375), 0.375, tol),
        );
}

@expects(vec3<bool>(true))
fn test_blend_colour_dodge_vec3f() -> vec3<bool> {
    // Red gives 0.25 / 0.5 = 0.5. Green stays black under white.
    // Blue clamps 0.5 / 0.25 = 2 to 1.
    let result = blend_colour_dodge_vec3f(vec3f(0.5, 1.0, 0.75), vec3f(0.25, 0.0, 0.5));
    return approx_eq_each_vec3f(result, vec3f(0.5, 0.0, 1.0), tol, 0.0);
}

@expects(vec4<bool>(true))
fn test_blend_colour_burn_f32() -> vec4<bool> {
    return vec4(
            // A source of 0.5 gives 1 - (1 - 0.75) / 0.5 = 0.5.
            approx_eq_abs_f32(blend_colour_burn_f32(0.5, 0.75), 0.5, tol),
            // Swapping the inputs gives 1 - (1 - 0.5) / 0.75 = 1/3.
            approx_eq_abs_f32(blend_colour_burn_f32(0.75, 0.5), 0.3333333333333333, rounded_tol),
            // A darker source gives 1 - (1 - 0.875) / 0.25 = 0.5.
            approx_eq_abs_f32(blend_colour_burn_f32(0.25, 0.875), 0.5, tol),
            // White preserves the backdrop since 1 - (1 - 0.375) / 1 = 0.375.
            approx_eq_abs_f32(blend_colour_burn_f32(1.0, 0.375), 0.375, tol),
        );
}

@expects(array<f32, 6>(0.0, 0.0, 0.0, 1.0, 1.0, 0.0))
fn test_blend_colour_burn_limits_f32() -> array<f32, 6> {
    return array(
            // The result 1 - (1 - 0.5) / 0.25 = -1 clamps to black.
            blend_colour_burn_f32(0.25, 0.5),
            // A black source turns grey to black and keeps black unchanged.
            blend_colour_burn_f32(0.0, 0.5),
            blend_colour_burn_f32(0.0, 0.0),
            // A white backdrop stays white for both a zero source and the
            // smallest supported positive source (2^-60).
            blend_colour_burn_f32(0.0, 1.0),
            blend_colour_burn_f32(8.673617379884035e-19, 1.0),
            // The same source divides the smallest step below white, 2^-24, as
            // it is: 1 - 2^-24 / 2^-60 clamps to black. A divisor raised much
            // above 2^-60 would leave the backdrop almost white.
            blend_colour_burn_f32(8.673617379884035e-19, 0.9999999403953552),
        );
}

@expects(vec4<bool>(true))
fn test_blend_colour_burn_just_outside_range_f32() -> vec4<bool> {
    // Check that small rounding errors beyond [0, 1] give the same colours
    // as the nearest endpoint. The first `f32` above 1 is 1.0000001192092896.
    return vec4(
            // Even a black source leaves a backdrop just above 1 white.
            blend_colour_burn_f32(0.0, 1.0000001192092896) == 1.0,
            // A slightly negative source turns grey black. Dividing by the
            // negative source would turn grey white.
            blend_colour_burn_f32(-1e-7, 0.3) == 0.0,
            // A slightly negative backdrop stays black.
            blend_colour_burn_f32(0.5, -1e-7) == 0.0,
            // A source just above 1 preserves the backdrop within `tol`.
            approx_eq_abs_f32(blend_colour_burn_f32(1.0000001192092896, 0.375), 0.375, tol),
        );
}

@expects(vec3<bool>(true))
fn test_blend_colour_burn_vec3f() -> vec3<bool> {
    // Red gives 1 - 0.25 / 0.5 = 0.5. Green stays white under black.
    // Blue clamps 1 - 0.5 / 0.25 = -1 to 0.
    let result = blend_colour_burn_vec3f(vec3f(0.5, 0.0, 0.25), vec3f(0.75, 1.0, 0.5));
    return approx_eq_each_vec3f(result, vec3f(0.5, 1.0, 0.0), tol, 0.0);
}
