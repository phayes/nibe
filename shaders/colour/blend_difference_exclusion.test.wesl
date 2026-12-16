// Generated from src/shaders/colour/blend_difference_exclusion.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_difference_f32,
    blend_difference_vec3f,
    blend_exclusion_f32,
    blend_exclusion_vec3f
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_each_vec3f};

// The expected values come from the documented formulas worked out by hand.
// Each difference here fits exactly in `f32`. Exclusion preserves the backdrop
// exactly under a black source. For other sources, allow the documented
// absolute error of 3e-7.
const exclusion_tol = 3e-7;

@expects(array<f32, 6>(0.5, 0.5, 0.375, 0.75, 0.0, 4.0))
fn test_blend_difference_f32() -> array<f32, 6> {
    return array(
            // Both 0.75 - 0.25 and 0.25 - 0.75 have magnitude 0.5.
            blend_difference_f32(0.75, 0.25),
            blend_difference_f32(0.25, 0.75),
            // Black keeps 0.375. White gives 1 - 0.25 = 0.75.
            blend_difference_f32(0.0, 0.375),
            blend_difference_f32(1.0, 0.25),
            // Matching values cancel to zero.
            blend_difference_f32(0.625, 0.625),
            // Without clamping, 3 - (-1) = 4.
            blend_difference_f32(3.0, -1.0),
        );
}

@expects(vec3f(0.5, 0.625, 0.0))
fn test_blend_difference_vec3f() -> vec3f {
    // Red and green differ in opposite directions. Their magnitudes are
    // 0.75 - 0.25 = 0.5 and 0.875 - 0.25 = 0.625. Blue matches exactly.
    return blend_difference_vec3f(vec3f(0.75, 0.25, 0.5), vec3f(0.25, 0.875, 0.5));
}

@expects(vec4<bool>(true))
fn test_blend_exclusion_f32() -> vec4<bool> {
    return vec4(
            // In either order, 0.25 + 0.75 - 2 * 0.1875 = 0.625.
            // Difference would give 0.5.
            approx_eq_abs_f32(blend_exclusion_f32(0.25, 0.75), 0.625, exclusion_tol),
            approx_eq_abs_f32(blend_exclusion_f32(0.75, 0.25), 0.625, exclusion_tol),
            // Matching inputs can give grey since 0.75 + 0.75 - 2 * 0.5625 = 0.375.
            approx_eq_abs_f32(blend_exclusion_f32(0.75, 0.75), 0.375, exclusion_tol),
            // Mid-grey gives 0.5 + 0.375 - 2 * 0.1875 = 0.5.
            approx_eq_abs_f32(blend_exclusion_f32(0.5, 0.375), 0.5, exclusion_tol),
        );
}

@expects(vec4<bool>(true))
fn test_blend_exclusion_black_and_white_f32() -> vec4<bool> {
    return vec4(
            // With black, both source terms vanish and 0.3 survives exactly.
            blend_exclusion_f32(0.0, 0.3) == 0.3,
            // White inverts 0.25 to 1 - 0.25 = 0.75.
            approx_eq_abs_f32(blend_exclusion_f32(1.0, 0.25), 0.75, exclusion_tol),
            // White on white gives 1 + 1 - 2 = 0. Two blacks give zero exactly.
            approx_eq_abs_f32(blend_exclusion_f32(1.0, 1.0), 0.0, exclusion_tol),
            blend_exclusion_f32(0.0, 0.0) == 0.0,
        );
}

@expects(vec3<bool>(true))
fn test_blend_exclusion_vec3f() -> vec3<bool> {
    // Red gives 0.25 + 0.75 - 0.375 = 0.625.
    // Green gives 0.75 + 0.75 - 1.125 = 0.375.
    // Blue gives 1 + 0.25 - 0.5 = 0.75.
    let result = blend_exclusion_vec3f(vec3f(0.25, 0.75, 1.0), vec3f(0.75, 0.75, 0.25));
    return approx_eq_each_vec3f(result, vec3f(0.625, 0.375, 0.75), exclusion_tol, 0.0);
}
