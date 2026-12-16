// Generated from src/shaders/diff/higher_derivatives.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_rel_f32;
import nibe_gpu::diff::stencil::{
    central_first_derivative_f32,
    central_fourth_derivative_f32,
    central_second_derivative_f32,
    central_third_derivative_f32
};

import nibe_gpu::math::float::comparison::approx_eq_rel_vec2f;
import nibe_gpu::diff::stencil::{
    central_first_derivative_vec2f,
    central_fourth_derivative_vec2f,
    central_second_derivative_vec2f,
    central_third_derivative_vec2f
};

import nibe_gpu::math::float::comparison::approx_eq_rel_vec3f;
import nibe_gpu::diff::stencil::{
    central_first_derivative_vec3f,
    central_fourth_derivative_vec3f,
    central_second_derivative_vec3f,
    central_third_derivative_vec3f
};

import nibe_gpu::math::float::comparison::approx_eq_rel_vec4f;
import nibe_gpu::diff::stencil::{
    central_first_derivative_vec4f,
    central_fourth_derivative_vec4f,
    central_second_derivative_vec4f,
    central_third_derivative_vec4f
};

// At zero, derivative n is the coefficient of x^n times n factorial.
fn quartic(x: f32) -> vec4f {
    let a = vec4f(-3.0, 2.0, 5.0, -1.0);
    let b = vec4f(2.0, -1.0, 3.0, -4.0);
    let c = vec4f(-2.0, 3.0, -1.0, 4.0);
    let d = vec4f(1.0, -3.0, 4.0, 2.0);
    return vec4f(9.0) + x * (a + x * (b + x * (c + x * d)));
}

fn quintic(x: f32) -> vec4f {
    return quartic(x) + x * x * x * x * x;
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_first_derivative_f32() -> bool {
    let d = central_first_derivative_f32(
            quartic(-4.0).x,
            quartic(-2.0).x,
            quartic(2.0).x,
            quartic(4.0).x,
            2.0,
        );
    return approx_eq_rel_f32(d, vec4f(-3.0, 2.0, 5.0, -1.0).x, 0.0000005);
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_second_derivative_f32() -> bool {
    let d = central_second_derivative_f32(
            quintic(-4.0).x,
            quintic(-2.0).x,
            quintic(0.0).x,
            quintic(2.0).x,
            quintic(4.0).x,
            2.0,
        );
    return approx_eq_rel_f32(d, vec4f(4.0, -2.0, 6.0, -8.0).x, 0.0000005);
}

@expects(vec4f(-12.0, 18.0, -6.0, 24.0).x)
fn test_central_third_derivative_f32() -> f32 {
    return central_third_derivative_f32(
            quartic(-4.0).x,
            quartic(-2.0).x,
            quartic(2.0).x,
            quartic(4.0).x,
            2.0,
        );
}

@expects(vec4f(24.0, -72.0, 96.0, 48.0).x)
fn test_central_fourth_derivative_f32() -> f32 {
    return central_fourth_derivative_f32(
            quintic(-4.0).x,
            quintic(-2.0).x,
            quintic(0.0).x,
            quintic(2.0).x,
            quintic(4.0).x,
            2.0,
        );
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_first_derivative_vec2f() -> bool {
    let d = central_first_derivative_vec2f(
            quartic(-4.0).xy,
            quartic(-2.0).xy,
            quartic(2.0).xy,
            quartic(4.0).xy,
            2.0,
        );
    return approx_eq_rel_vec2f(d, vec4f(-3.0, 2.0, 5.0, -1.0).xy, 0.0000005);
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_second_derivative_vec2f() -> bool {
    let d = central_second_derivative_vec2f(
            quintic(-4.0).xy,
            quintic(-2.0).xy,
            quintic(0.0).xy,
            quintic(2.0).xy,
            quintic(4.0).xy,
            2.0,
        );
    return approx_eq_rel_vec2f(d, vec4f(4.0, -2.0, 6.0, -8.0).xy, 0.0000005);
}

@expects(vec4f(-12.0, 18.0, -6.0, 24.0).xy)
fn test_central_third_derivative_vec2f() -> vec2f {
    return central_third_derivative_vec2f(
            quartic(-4.0).xy,
            quartic(-2.0).xy,
            quartic(2.0).xy,
            quartic(4.0).xy,
            2.0,
        );
}

@expects(vec4f(24.0, -72.0, 96.0, 48.0).xy)
fn test_central_fourth_derivative_vec2f() -> vec2f {
    return central_fourth_derivative_vec2f(
            quintic(-4.0).xy,
            quintic(-2.0).xy,
            quintic(0.0).xy,
            quintic(2.0).xy,
            quintic(4.0).xy,
            2.0,
        );
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_first_derivative_vec3f() -> bool {
    let d = central_first_derivative_vec3f(
            quartic(-4.0).xyz,
            quartic(-2.0).xyz,
            quartic(2.0).xyz,
            quartic(4.0).xyz,
            2.0,
        );
    return approx_eq_rel_vec3f(d, vec4f(-3.0, 2.0, 5.0, -1.0).xyz, 0.0000005);
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_second_derivative_vec3f() -> bool {
    let d = central_second_derivative_vec3f(
            quintic(-4.0).xyz,
            quintic(-2.0).xyz,
            quintic(0.0).xyz,
            quintic(2.0).xyz,
            quintic(4.0).xyz,
            2.0,
        );
    return approx_eq_rel_vec3f(d, vec4f(4.0, -2.0, 6.0, -8.0).xyz, 0.0000005);
}

@expects(vec4f(-12.0, 18.0, -6.0, 24.0).xyz)
fn test_central_third_derivative_vec3f() -> vec3f {
    return central_third_derivative_vec3f(
            quartic(-4.0).xyz,
            quartic(-2.0).xyz,
            quartic(2.0).xyz,
            quartic(4.0).xyz,
            2.0,
        );
}

@expects(vec4f(24.0, -72.0, 96.0, 48.0).xyz)
fn test_central_fourth_derivative_vec3f() -> vec3f {
    return central_fourth_derivative_vec3f(
            quintic(-4.0).xyz,
            quintic(-2.0).xyz,
            quintic(0.0).xyz,
            quintic(2.0).xyz,
            quintic(4.0).xyz,
            2.0,
        );
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_first_derivative_vec4f() -> bool {
    let d = central_first_derivative_vec4f(
            quartic(-4.0).xyzw,
            quartic(-2.0).xyzw,
            quartic(2.0).xyzw,
            quartic(4.0).xyzw,
            2.0,
        );
    return approx_eq_rel_vec4f(d, vec4f(-3.0, 2.0, 5.0, -1.0).xyzw, 0.0000005);
}

// Allow a few ulps for division by a multiple of three.
@expects(true)
fn test_central_second_derivative_vec4f() -> bool {
    let d = central_second_derivative_vec4f(
            quintic(-4.0).xyzw,
            quintic(-2.0).xyzw,
            quintic(0.0).xyzw,
            quintic(2.0).xyzw,
            quintic(4.0).xyzw,
            2.0,
        );
    return approx_eq_rel_vec4f(d, vec4f(4.0, -2.0, 6.0, -8.0).xyzw, 0.0000005);
}

@expects(vec4f(-12.0, 18.0, -6.0, 24.0).xyzw)
fn test_central_third_derivative_vec4f() -> vec4f {
    return central_third_derivative_vec4f(
            quartic(-4.0).xyzw,
            quartic(-2.0).xyzw,
            quartic(2.0).xyzw,
            quartic(4.0).xyzw,
            2.0,
        );
}

@expects(vec4f(24.0, -72.0, 96.0, 48.0).xyzw)
fn test_central_fourth_derivative_vec4f() -> vec4f {
    return central_fourth_derivative_vec4f(
            quintic(-4.0).xyzw,
            quintic(-2.0).xyzw,
            quintic(0.0).xyzw,
            quintic(2.0).xyzw,
            quintic(4.0).xyzw,
            2.0,
        );
}

// Samples of (x/h)^3 and (x/h)^4 at the spacing limits.
// The derivatives at zero are 6/h³ and 24/h⁴.
@expects(vec2f(6.0 * 1.329227995784916e36, 6.0 * 7.52316384526264e-37))
fn test_third_derivative_spacing_limits() -> vec2f {
    return vec2f(
            central_third_derivative_f32(-8.0, -1.0, 1.0, 8.0, 9.094947017729282e-13),
            central_third_derivative_f32(-8.0, -1.0, 1.0, 8.0, 1099511627776.0),
        );
}

@expects(vec2f(24.0 * 1.329227995784916e36, 24.0 * 7.52316384526264e-37))
fn test_fourth_derivative_spacing_limits() -> vec2f {
    return vec2f(
            central_fourth_derivative_f32(16.0, 1.0, 0.0, 1.0, 16.0, 9.313225746154785e-10),
            central_fourth_derivative_f32(16.0, 1.0, 0.0, 1.0, 16.0, 1073741824.0),
        );
}

// At zero the first and third derivatives of x⁵ and the second and fourth
// derivatives of x⁶ vanish. The stencil errors are -4h⁴, -8h⁴, 30h² and
// 120h² in derivative order. All samples are dyadic. Allow a few ulps for
// division by a multiple of three in the first two components.
fn truncation_errors(h: f32) -> vec4f {
    let inner5 = h * h * h * h * h;
    let outer5 = 32.0 * inner5;
    let inner6 = h * inner5;
    let outer6 = 64.0 * inner6;
    return vec4f(
            central_first_derivative_f32(-outer5, -inner5, inner5, outer5, h),
            central_second_derivative_f32(outer6, inner6, 0.0, inner6, outer6, h),
            central_third_derivative_f32(-outer5, -inner5, inner5, outer5, h),
            central_fourth_derivative_f32(outer6, inner6, 0.0, inner6, outer6, h),
        );
}

@expects(true)
fn test_truncation_errors_half_step() -> bool {
    return approx_eq_rel_vec4f(truncation_errors(0.5), vec4f(-0.25, -0.5, 7.5, 30.0), 0.0000005);
}

@expects(true)
fn test_truncation_errors_quarter_step() -> bool {
    return approx_eq_rel_vec4f(
            truncation_errors(0.25),
            vec4f(-0.015625, -0.03125, 1.875, 7.5),
            0.0000005,
        );
}

// For 32768 + x⁴ the nearest samples differ from the centre by one f32 ulp.
@expects(24.0)
fn test_fourth_derivative_nearly_constant() -> f32 {
    return central_fourth_derivative_f32(
            32768.0625,
            32768.00390625,
            32768.0,
            32768.00390625,
            32768.0625,
            0.25,
        );
}
