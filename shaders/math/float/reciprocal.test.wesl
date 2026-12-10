// Generated from src/shaders/math/float/reciprocal.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::reciprocal::recip_or_f32;

import nibe_gpu::math::float::reciprocal::recip_or_vec2f;

import nibe_gpu::math::float::reciprocal::recip_or_vec3f;

import nibe_gpu::math::float::reciprocal::recip_or_vec4f;

import nibe_gpu::math::float::reciprocal::recip_or_zero_f32;

import nibe_gpu::math::float::reciprocal::recip_or_zero_vec2f;

import nibe_gpu::math::float::reciprocal::recip_or_zero_vec3f;

import nibe_gpu::math::float::reciprocal::recip_or_zero_vec4f;

import nibe_gpu::math::float::reciprocal::div_or_f32;

import nibe_gpu::math::float::reciprocal::div_or_vec2f;

import nibe_gpu::math::float::reciprocal::div_or_vec3f;

import nibe_gpu::math::float::reciprocal::div_or_vec4f;

import nibe_gpu::math::float::reciprocal::div_or_zero_f32;

import nibe_gpu::math::float::reciprocal::div_or_zero_vec2f;

import nibe_gpu::math::float::reciprocal::div_or_zero_vec3f;

import nibe_gpu::math::float::reciprocal::div_or_zero_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_f32;

import nibe_gpu::math::float::comparison::approx_eq_each_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_each_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Allow for division rounding and rounding of the expected value. For these
// test inputs, WGSL allows 2.5 ULP of division error; rounding the expected
// literal adds at most 0.5 ULP. ULP measures the spacing between representable
// values. Here, 3 ULP is at most 3.6e-7 relative error, covered by this tolerance.
// Every divisor below is exactly representable as `f32`.
const quotient_tol = 0.0000004;

// Scale factor of 2^64 for `tiny_results`. Each result is multiplied by this
// before comparison with an expected value that is already scaled. Near
// 2^-120, small differences are subnormal and may be replaced with zero,
// making an unscaled comparison unreliable. Scaling keeps those differences
// large enough to compare reliably.
const tiny_result_scale = 1.8446744073709552e19;

// Test `div_or` with the `bound` cases.

@expects(vec4<bool>(true))
fn test_div_or_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_f32(0.5, 1.1754943508222875e-38, 7.0),
                4.253529586511731e37,
                quotient_tol,
            ),
            div_or_f32(0.5, f32_from_bits(0x007fffffu), -9.0) == -9.0,
            approx_eq_rel_f32(
                div_or_f32(-0.5, -1.1754943508222875e-38, 11.0),
                4.253529586511731e37,
                quotient_tol,
            ),
            div_or_f32(-0.5, f32_from_bits(0x807fffffu), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.5, 0.5);

    let arg_1 = vec2f(1.1754943508222875e-38, f32_from_bits(0x007fffffu));

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(4.253529586511731e37, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.5, 0.5, -0.5);

    let arg_1 = vec3f(1.1754943508222875e-38, f32_from_bits(0x007fffffu), -1.1754943508222875e-38);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(4.253529586511731e37, -9.0, 4.253529586511731e37);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.5, 0.5, -0.5, -0.5);

    let arg_1 = vec4f(
            1.1754943508222875e-38,
            f32_from_bits(0x007fffffu),
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(4.253529586511731e37, -9.0, 4.253529586511731e37, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], close[2], exact[3]);
}

// Test `div_or` with the `extreme_magnitudes` cases.

@expects(vec4<bool>(true))
fn test_div_or_extreme_magnitudes_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_f32(1.2676506002282294e30, 9.5367431640625e-07, 7.0),
                1.329227995784916e36,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(-1.2676506002282294e30, 1048576.0, -9.0),
                -1.2089258196146292e24,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(1.2676506002282294e30, -1.2676506002282294e30, 11.0),
                -1.0,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(-7.888609052210118e-31, -7.888609052210118e-31, -13.0),
                1.0,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_extreme_magnitudes_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(1.2676506002282294e30, -1.2676506002282294e30);

    let arg_1 = vec2f(9.5367431640625e-07, 1048576.0);

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(1.329227995784916e36, -1.2089258196146292e24);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_extreme_magnitudes_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(1.2676506002282294e30, -1.2676506002282294e30, 1.2676506002282294e30);

    let arg_1 = vec3f(9.5367431640625e-07, 1048576.0, -1.2676506002282294e30);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(1.329227995784916e36, -1.2089258196146292e24, -1.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_extreme_magnitudes_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            1.2676506002282294e30,
            -1.2676506002282294e30,
            1.2676506002282294e30,
            -7.888609052210118e-31,
        );

    let arg_1 = vec4f(
            9.5367431640625e-07,
            1048576.0,
            -1.2676506002282294e30,
            -7.888609052210118e-31,
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(1.329227995784916e36, -1.2089258196146292e24, -1.0, 1.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or` with the `fallback_per_component` cases.

@expects(vec4<bool>(true))
fn test_div_or_fallback_per_component_f32() -> vec4<bool> {
    return vec4<bool>(
            div_or_f32(5.0, 0.0, 7.0) == 7.0,
            approx_eq_rel_f32(div_or_f32(9.0, -3.0, -9.0), -3.0, quotient_tol),
            approx_eq_rel_f32(div_or_f32(-1.0, 4.0, 11.0), -0.25, quotient_tol),
            div_or_f32(2.0, f32_from_bits(0x80000000u), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_fallback_per_component_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(5.0, 9.0);

    let arg_1 = vec2f(0.0, -3.0);

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(7.0, -3.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_fallback_per_component_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(5.0, 9.0, -1.0);

    let arg_1 = vec3f(0.0, -3.0, 4.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(7.0, -3.0, -0.25);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_fallback_per_component_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(5.0, 9.0, -1.0, 2.0);

    let arg_1 = vec4f(0.0, -3.0, 4.0, f32_from_bits(0x80000000u));

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(7.0, -3.0, -0.25, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], close[1], close[2], exact[3]);
}

// Test `div_or` with the `fallback_per_component_reversed` cases.

@expects(vec4<bool>(true))
fn test_div_or_fallback_per_component_reversed_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(div_or_f32(3.0, 8.0, 7.0), 0.375, quotient_tol),
            div_or_f32(-2.0, f32_from_bits(0x80000000u), -9.0) == -9.0,
            div_or_f32(6.0, 0.0, 11.0) == 11.0,
            approx_eq_rel_f32(div_or_f32(-5.0, -2.0, -13.0), 2.5, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_fallback_per_component_reversed_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(3.0, -2.0);

    let arg_1 = vec2f(8.0, f32_from_bits(0x80000000u));

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(0.375, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_fallback_per_component_reversed_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(3.0, -2.0, 6.0);

    let arg_1 = vec3f(8.0, f32_from_bits(0x80000000u), 0.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(0.375, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_fallback_per_component_reversed_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(3.0, -2.0, 6.0, -5.0);

    let arg_1 = vec4f(8.0, f32_from_bits(0x80000000u), 0.0, -2.0);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(0.375, -9.0, 11.0, 2.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], close[3]);
}

// Test `div_or` with the `negative_bound` cases.

@expects(vec4<bool>(true))
fn test_div_or_negative_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_f32(0.25, -1.1754943508222875e-38, 7.0),
                -4.253529586511731e37 * 0.5,
                quotient_tol,
            ),
            div_or_f32(0.25, f32_from_bits(0x807fffffu), -9.0) == -9.0,
            div_or_f32(3.0, f32_from_bits(0x00000001u), 11.0) == 11.0,
            div_or_f32(-3.0, f32_from_bits(0x80000001u), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_negative_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.25, 0.25);

    let arg_1 = vec2f(-1.1754943508222875e-38, f32_from_bits(0x807fffffu));

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(-4.253529586511731e37 * 0.5, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_negative_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.25, 0.25, 3.0);

    let arg_1 = vec3f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
        );

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(-4.253529586511731e37 * 0.5, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_negative_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.25, 0.25, 3.0, -3.0);

    let arg_1 = vec4f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000001u),
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(-4.253529586511731e37 * 0.5, -9.0, 11.0, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], exact[3]);
}

// Test `div_or` with the `ordinary` cases.

@expects(vec4<bool>(true))
fn test_div_or_ordinary_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(div_or_f32(6.0, 3.0, 7.0), 2.0, quotient_tol),
            approx_eq_rel_f32(div_or_f32(-7.0, 2.0, -9.0), -3.5, quotient_tol),
            approx_eq_rel_f32(div_or_f32(1.0, -3.0, 11.0), -0.3333333333333333, quotient_tol),
            approx_eq_rel_f32(div_or_f32(-10.0, -4.0, -13.0), 2.5, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_ordinary_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(6.0, -7.0);

    let arg_1 = vec2f(3.0, 2.0);

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(2.0, -3.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_ordinary_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(6.0, -7.0, 1.0);

    let arg_1 = vec3f(3.0, 2.0, -3.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(2.0, -3.5, -0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_ordinary_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(6.0, -7.0, 1.0, -10.0);

    let arg_1 = vec4f(3.0, 2.0, -3.0, -4.0);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(2.0, -3.5, -0.3333333333333333, 2.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or` with the `tiny_results` cases.

@expects(vec4<bool>(true))
fn test_div_or_tiny_results_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_f32(-7.888609052210118e-31, 1048576.0, 7.0) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(1.0, 4.253529586511731e37, -9.0) * tiny_result_scale,
                4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(7.888609052210118e-31, -1048576.0, 11.0) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_f32(-1.0, -1.329227995784916e36, -13.0) * tiny_result_scale,
                1.3877787807814457e-17,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_tiny_results_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-7.888609052210118e-31, 1.0);

    let arg_1 = vec2f(1048576.0, 4.253529586511731e37);

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback) * tiny_result_scale;

    let expected = vec2f(-1.3877787807814457e-17, 4.336808689942018e-19);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_tiny_results_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(-7.888609052210118e-31, 1.0, 7.888609052210118e-31);

    let arg_1 = vec3f(1048576.0, 4.253529586511731e37, -1048576.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback) * tiny_result_scale;

    let expected = vec3f(-1.3877787807814457e-17, 4.336808689942018e-19, -1.3877787807814457e-17);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_tiny_results_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(-7.888609052210118e-31, 1.0, 7.888609052210118e-31, -1.0);

    let arg_1 = vec4f(1048576.0, 4.253529586511731e37, -1048576.0, -1.329227995784916e36);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback) * tiny_result_scale;

    let expected = vec4f(
            -1.3877787807814457e-17,
            4.336808689942018e-19,
            -1.3877787807814457e-17,
            1.3877787807814457e-17,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or` with the `zero_divisors` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_divisors_f32() -> vec4<bool> {
    return vec4<bool>(
            div_or_f32(5.0, 0.0, 7.0) == 7.0,
            div_or_f32(-5.0, f32_from_bits(0x80000000u), -9.0) == -9.0,
            div_or_f32(0.0, 0.0, 11.0) == 11.0,
            div_or_f32(3.0, f32_from_bits(0x80000000u), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_divisors_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(5.0, -5.0);

    let arg_1 = vec2f(0.0, f32_from_bits(0x80000000u));

    let fallback = vec2f(7.0, -9.0);
    let result = div_or_vec2f(arg_0, arg_1, fallback);

    let expected = vec2f(7.0, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_divisors_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(5.0, -5.0, 0.0);

    let arg_1 = vec3f(0.0, f32_from_bits(0x80000000u), 0.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = div_or_vec3f(arg_0, arg_1, fallback);

    let expected = vec3f(7.0, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_divisors_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(5.0, -5.0, 0.0, 3.0);

    let arg_1 = vec4f(0.0, f32_from_bits(0x80000000u), 0.0, f32_from_bits(0x80000000u));

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = div_or_vec4f(arg_0, arg_1, fallback);

    let expected = vec4f(7.0, -9.0, 11.0, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], exact[1], exact[2], exact[3]);
}

// Test `div_or_zero` with the `bound` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_zero_f32(0.5, 1.1754943508222875e-38),
                4.253529586511731e37,
                quotient_tol,
            ),
            div_or_zero_f32(0.5, f32_from_bits(0x007fffffu)) == 0.0,
            approx_eq_rel_f32(
                div_or_zero_f32(-0.5, -1.1754943508222875e-38),
                4.253529586511731e37,
                quotient_tol,
            ),
            div_or_zero_f32(-0.5, f32_from_bits(0x807fffffu)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.5, 0.5);

    let arg_1 = vec2f(1.1754943508222875e-38, f32_from_bits(0x007fffffu));

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(4.253529586511731e37, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.5, 0.5, -0.5);

    let arg_1 = vec3f(1.1754943508222875e-38, f32_from_bits(0x007fffffu), -1.1754943508222875e-38);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(4.253529586511731e37, 0.0, 4.253529586511731e37);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.5, 0.5, -0.5, -0.5);

    let arg_1 = vec4f(
            1.1754943508222875e-38,
            f32_from_bits(0x007fffffu),
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
        );

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(4.253529586511731e37, 0.0, 4.253529586511731e37, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], close[2], exact[3]);
}

// Test `div_or_zero` with the `extreme_magnitudes` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_extreme_magnitudes_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_zero_f32(1.2676506002282294e30, 9.5367431640625e-07),
                1.329227995784916e36,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(-1.2676506002282294e30, 1048576.0),
                -1.2089258196146292e24,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(1.2676506002282294e30, -1.2676506002282294e30),
                -1.0,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(-7.888609052210118e-31, -7.888609052210118e-31),
                1.0,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_extreme_magnitudes_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(1.2676506002282294e30, -1.2676506002282294e30);

    let arg_1 = vec2f(9.5367431640625e-07, 1048576.0);

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(1.329227995784916e36, -1.2089258196146292e24);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_extreme_magnitudes_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(1.2676506002282294e30, -1.2676506002282294e30, 1.2676506002282294e30);

    let arg_1 = vec3f(9.5367431640625e-07, 1048576.0, -1.2676506002282294e30);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(1.329227995784916e36, -1.2089258196146292e24, -1.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_extreme_magnitudes_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            1.2676506002282294e30,
            -1.2676506002282294e30,
            1.2676506002282294e30,
            -7.888609052210118e-31,
        );

    let arg_1 = vec4f(
            9.5367431640625e-07,
            1048576.0,
            -1.2676506002282294e30,
            -7.888609052210118e-31,
        );

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(1.329227995784916e36, -1.2089258196146292e24, -1.0, 1.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or_zero` with the `fallback_per_component` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_fallback_per_component_f32() -> vec4<bool> {
    return vec4<bool>(
            div_or_zero_f32(5.0, 0.0) == 0.0,
            approx_eq_rel_f32(div_or_zero_f32(9.0, -3.0), -3.0, quotient_tol),
            approx_eq_rel_f32(div_or_zero_f32(-1.0, 4.0), -0.25, quotient_tol),
            div_or_zero_f32(2.0, f32_from_bits(0x80000000u)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_fallback_per_component_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(5.0, 9.0);

    let arg_1 = vec2f(0.0, -3.0);

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(0.0, -3.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_fallback_per_component_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(5.0, 9.0, -1.0);

    let arg_1 = vec3f(0.0, -3.0, 4.0);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(0.0, -3.0, -0.25);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_fallback_per_component_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(5.0, 9.0, -1.0, 2.0);

    let arg_1 = vec4f(0.0, -3.0, 4.0, f32_from_bits(0x80000000u));

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(0.0, -3.0, -0.25, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], close[1], close[2], exact[3]);
}

// Test `div_or_zero` with the `fallback_per_component_reversed` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_fallback_per_component_reversed_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(div_or_zero_f32(3.0, 8.0), 0.375, quotient_tol),
            div_or_zero_f32(-2.0, f32_from_bits(0x80000000u)) == 0.0,
            div_or_zero_f32(6.0, 0.0) == 0.0,
            approx_eq_rel_f32(div_or_zero_f32(-5.0, -2.0), 2.5, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_fallback_per_component_reversed_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(3.0, -2.0);

    let arg_1 = vec2f(8.0, f32_from_bits(0x80000000u));

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(0.375, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_fallback_per_component_reversed_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(3.0, -2.0, 6.0);

    let arg_1 = vec3f(8.0, f32_from_bits(0x80000000u), 0.0);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(0.375, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_fallback_per_component_reversed_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(3.0, -2.0, 6.0, -5.0);

    let arg_1 = vec4f(8.0, f32_from_bits(0x80000000u), 0.0, -2.0);

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(0.375, 0.0, 0.0, 2.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], close[3]);
}

// Test `div_or_zero` with the `negative_bound` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_negative_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_zero_f32(0.25, -1.1754943508222875e-38),
                -4.253529586511731e37 * 0.5,
                quotient_tol,
            ),
            div_or_zero_f32(0.25, f32_from_bits(0x807fffffu)) == 0.0,
            div_or_zero_f32(3.0, f32_from_bits(0x00000001u)) == 0.0,
            div_or_zero_f32(-3.0, f32_from_bits(0x80000001u)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_negative_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.25, 0.25);

    let arg_1 = vec2f(-1.1754943508222875e-38, f32_from_bits(0x807fffffu));

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(-4.253529586511731e37 * 0.5, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_negative_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.25, 0.25, 3.0);

    let arg_1 = vec3f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
        );

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(-4.253529586511731e37 * 0.5, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_negative_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.25, 0.25, 3.0, -3.0);

    let arg_1 = vec4f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000001u),
        );

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(-4.253529586511731e37 * 0.5, 0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], exact[3]);
}

// Test `div_or_zero` with the `ordinary` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_ordinary_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(div_or_zero_f32(6.0, 3.0), 2.0, quotient_tol),
            approx_eq_rel_f32(div_or_zero_f32(-7.0, 2.0), -3.5, quotient_tol),
            approx_eq_rel_f32(div_or_zero_f32(1.0, -3.0), -0.3333333333333333, quotient_tol),
            approx_eq_rel_f32(div_or_zero_f32(-10.0, -4.0), 2.5, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_ordinary_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(6.0, -7.0);

    let arg_1 = vec2f(3.0, 2.0);

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(2.0, -3.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_ordinary_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(6.0, -7.0, 1.0);

    let arg_1 = vec3f(3.0, 2.0, -3.0);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(2.0, -3.5, -0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_ordinary_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(6.0, -7.0, 1.0, -10.0);

    let arg_1 = vec4f(3.0, 2.0, -3.0, -4.0);

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(2.0, -3.5, -0.3333333333333333, 2.5);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or_zero` with the `tiny_results` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_tiny_results_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                div_or_zero_f32(-7.888609052210118e-31, 1048576.0) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(1.0, 4.253529586511731e37) * tiny_result_scale,
                4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(7.888609052210118e-31, -1048576.0) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                div_or_zero_f32(-1.0, -1.329227995784916e36) * tiny_result_scale,
                1.3877787807814457e-17,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_tiny_results_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-7.888609052210118e-31, 1.0);

    let arg_1 = vec2f(1048576.0, 4.253529586511731e37);

    let result = div_or_zero_vec2f(arg_0, arg_1) * tiny_result_scale;

    let expected = vec2f(-1.3877787807814457e-17, 4.336808689942018e-19);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_tiny_results_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(-7.888609052210118e-31, 1.0, 7.888609052210118e-31);

    let arg_1 = vec3f(1048576.0, 4.253529586511731e37, -1048576.0);

    let result = div_or_zero_vec3f(arg_0, arg_1) * tiny_result_scale;

    let expected = vec3f(-1.3877787807814457e-17, 4.336808689942018e-19, -1.3877787807814457e-17);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_tiny_results_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(-7.888609052210118e-31, 1.0, 7.888609052210118e-31, -1.0);

    let arg_1 = vec4f(1048576.0, 4.253529586511731e37, -1048576.0, -1.329227995784916e36);

    let result = div_or_zero_vec4f(arg_0, arg_1) * tiny_result_scale;

    let expected = vec4f(
            -1.3877787807814457e-17,
            4.336808689942018e-19,
            -1.3877787807814457e-17,
            1.3877787807814457e-17,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `div_or_zero` with the `zero_divisors` cases.

@expects(vec4<bool>(true))
fn test_div_or_zero_zero_divisors_f32() -> vec4<bool> {
    return vec4<bool>(
            div_or_zero_f32(5.0, 0.0) == 0.0,
            div_or_zero_f32(-5.0, f32_from_bits(0x80000000u)) == 0.0,
            div_or_zero_f32(0.0, 0.0) == 0.0,
            div_or_zero_f32(3.0, f32_from_bits(0x80000000u)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_zero_divisors_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(5.0, -5.0);

    let arg_1 = vec2f(0.0, f32_from_bits(0x80000000u));

    let result = div_or_zero_vec2f(arg_0, arg_1);

    let expected = vec2f(0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_div_or_zero_zero_divisors_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(5.0, -5.0, 0.0);

    let arg_1 = vec3f(0.0, f32_from_bits(0x80000000u), 0.0);

    let result = div_or_zero_vec3f(arg_0, arg_1);

    let expected = vec3f(0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_div_or_zero_zero_divisors_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(5.0, -5.0, 0.0, 3.0);

    let arg_1 = vec4f(0.0, f32_from_bits(0x80000000u), 0.0, f32_from_bits(0x80000000u));

    let result = div_or_zero_vec4f(arg_0, arg_1);

    let expected = vec4f(0.0, 0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], exact[1], exact[2], exact[3]);
}

// Test `recip_or` with the `bound` cases.

@expects(vec4<bool>(true))
fn test_recip_or_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_f32(1.1754943508222875e-38, 7.0),
                8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_f32(f32_from_bits(0x007fffffu), -9.0) == -9.0,
            approx_eq_rel_f32(
                recip_or_f32(-1.1754943508222875e-38, 11.0),
                -8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_f32(f32_from_bits(0x807fffffu), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(1.1754943508222875e-38, f32_from_bits(0x007fffffu));

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(8.507059173023462e37, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(1.1754943508222875e-38, f32_from_bits(0x007fffffu), -1.1754943508222875e-38);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(8.507059173023462e37, -9.0, -8.507059173023462e37);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            1.1754943508222875e-38,
            f32_from_bits(0x007fffffu),
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(8.507059173023462e37, -9.0, -8.507059173023462e37, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], close[2], exact[3]);
}

// Test `recip_or` with the `extreme_magnitudes` cases.

@expects(vec4<bool>(true))
fn test_recip_or_extreme_magnitudes_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_f32(-2.350988701644575e-38, 7.0),
                -4.253529586511731e37,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(7.888609052210118e-31, -9.0),
                1.2676506002282294e30,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(-1.2676506002282294e30, 11.0),
                -7.888609052210118e-31,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(7.52316384526264e-37, -13.0),
                1.329227995784916e36,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_extreme_magnitudes_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-2.350988701644575e-38, 7.888609052210118e-31);

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(-4.253529586511731e37, 1.2676506002282294e30);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_extreme_magnitudes_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(-2.350988701644575e-38, 7.888609052210118e-31, -1.2676506002282294e30);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(-4.253529586511731e37, 1.2676506002282294e30, -7.888609052210118e-31);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_extreme_magnitudes_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            -2.350988701644575e-38,
            7.888609052210118e-31,
            -1.2676506002282294e30,
            7.52316384526264e-37,
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(
            -4.253529586511731e37,
            1.2676506002282294e30,
            -7.888609052210118e-31,
            1.329227995784916e36,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or` with the `fallback_per_component` cases.

@expects(vec4<bool>(true))
fn test_recip_or_fallback_per_component_f32() -> vec4<bool> {
    return vec4<bool>(
            recip_or_f32(0.0, 7.0) == 7.0,
            approx_eq_rel_f32(recip_or_f32(-4.0, -9.0), -0.25, quotient_tol),
            approx_eq_rel_f32(recip_or_f32(3.0, 11.0), 0.3333333333333333, quotient_tol),
            recip_or_f32(f32_from_bits(0x80000000u), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_fallback_per_component_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.0, -4.0);

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(7.0, -0.25);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_fallback_per_component_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.0, -4.0, 3.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(7.0, -0.25, 0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_fallback_per_component_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.0, -4.0, 3.0, f32_from_bits(0x80000000u));

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(7.0, -0.25, 0.3333333333333333, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], close[1], close[2], exact[3]);
}

// Test `recip_or` with the `fallback_per_component_reversed` cases.

@expects(vec4<bool>(true))
fn test_recip_or_fallback_per_component_reversed_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(recip_or_f32(8.0, 7.0), 0.125, quotient_tol),
            recip_or_f32(f32_from_bits(0x80000000u), -9.0) == -9.0,
            recip_or_f32(0.0, 11.0) == 11.0,
            approx_eq_rel_f32(recip_or_f32(-3.0, -13.0), -0.3333333333333333, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_fallback_per_component_reversed_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(8.0, f32_from_bits(0x80000000u));

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(0.125, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_fallback_per_component_reversed_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(8.0, f32_from_bits(0x80000000u), 0.0);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(0.125, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_fallback_per_component_reversed_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(8.0, f32_from_bits(0x80000000u), 0.0, -3.0);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(0.125, -9.0, 11.0, -0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], close[3]);
}

// Test `recip_or` with the `negative_bound` cases.

@expects(vec4<bool>(true))
fn test_recip_or_negative_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_f32(-1.1754943508222875e-38, 7.0),
                -8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_f32(f32_from_bits(0x807fffffu), -9.0) == -9.0,
            recip_or_f32(f32_from_bits(0x00000001u), 11.0) == 11.0,
            recip_or_f32(f32_from_bits(0x80000001u), -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_negative_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-1.1754943508222875e-38, f32_from_bits(0x807fffffu));

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(-8.507059173023462e37, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_negative_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
        );

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(-8.507059173023462e37, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_negative_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000001u),
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(-8.507059173023462e37, -9.0, 11.0, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], exact[3]);
}

// Test `recip_or` with the `ordinary` cases.

@expects(vec4<bool>(true))
fn test_recip_or_ordinary_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(recip_or_f32(3.0, 7.0), 0.3333333333333333, quotient_tol),
            approx_eq_rel_f32(recip_or_f32(-5.0, -9.0), -0.2, quotient_tol),
            approx_eq_rel_f32(recip_or_f32(0.5, 11.0), 2.0, quotient_tol),
            approx_eq_rel_f32(recip_or_f32(-0.125, -13.0), -8.0, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_ordinary_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(3.0, -5.0);

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(0.3333333333333333, -0.2);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_ordinary_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(3.0, -5.0, 0.5);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(0.3333333333333333, -0.2, 2.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_ordinary_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(3.0, -5.0, 0.5, -0.125);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(0.3333333333333333, -0.2, 2.0, -8.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or` with the `tiny_results` cases.

@expects(vec4<bool>(true))
fn test_recip_or_tiny_results_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_f32(4.253529586511731e37, 7.0) * tiny_result_scale,
                4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(-4.253529586511731e37, -9.0) * tiny_result_scale,
                -4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(1.329227995784916e36, 11.0) * tiny_result_scale,
                1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_f32(-1.329227995784916e36, -13.0) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_tiny_results_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(4.253529586511731e37, -4.253529586511731e37);

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback) * tiny_result_scale;

    let expected = vec2f(4.336808689942018e-19, -4.336808689942018e-19);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_tiny_results_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(4.253529586511731e37, -4.253529586511731e37, 1.329227995784916e36);

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback) * tiny_result_scale;

    let expected = vec3f(4.336808689942018e-19, -4.336808689942018e-19, 1.3877787807814457e-17);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_tiny_results_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            4.253529586511731e37,
            -4.253529586511731e37,
            1.329227995784916e36,
            -1.329227995784916e36,
        );

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback) * tiny_result_scale;

    let expected = vec4f(
            4.336808689942018e-19,
            -4.336808689942018e-19,
            1.3877787807814457e-17,
            -1.3877787807814457e-17,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or` with the `zero_divisors` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_divisors_f32() -> vec4<bool> {
    return vec4<bool>(
            recip_or_f32(0.0, 7.0) == 7.0,
            recip_or_f32(f32_from_bits(0x80000000u), -9.0) == -9.0,
            recip_or_f32(f32_from_bits(0x80000000u), 11.0) == 11.0,
            recip_or_f32(0.0, -13.0) == -13.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_divisors_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.0, f32_from_bits(0x80000000u));

    let fallback = vec2f(7.0, -9.0);
    let result = recip_or_vec2f(arg_0, fallback);

    let expected = vec2f(7.0, -9.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_divisors_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.0, f32_from_bits(0x80000000u), f32_from_bits(0x80000000u));

    let fallback = vec3f(7.0, -9.0, 11.0);
    let result = recip_or_vec3f(arg_0, fallback);

    let expected = vec3f(7.0, -9.0, 11.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_divisors_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.0, f32_from_bits(0x80000000u), f32_from_bits(0x80000000u), 0.0);

    let fallback = vec4f(7.0, -9.0, 11.0, -13.0);
    let result = recip_or_vec4f(arg_0, fallback);

    let expected = vec4f(7.0, -9.0, 11.0, -13.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], exact[1], exact[2], exact[3]);
}

// Test `recip_or_zero` with the `bound` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_zero_f32(1.1754943508222875e-38),
                8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_zero_f32(f32_from_bits(0x007fffffu)) == 0.0,
            approx_eq_rel_f32(
                recip_or_zero_f32(-1.1754943508222875e-38),
                -8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_zero_f32(f32_from_bits(0x807fffffu)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(1.1754943508222875e-38, f32_from_bits(0x007fffffu));

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(8.507059173023462e37, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(1.1754943508222875e-38, f32_from_bits(0x007fffffu), -1.1754943508222875e-38);

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(8.507059173023462e37, 0.0, -8.507059173023462e37);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            1.1754943508222875e-38,
            f32_from_bits(0x007fffffu),
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
        );

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(8.507059173023462e37, 0.0, -8.507059173023462e37, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], close[2], exact[3]);
}

// Test `recip_or_zero` with the `extreme_magnitudes` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_extreme_magnitudes_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_zero_f32(-2.350988701644575e-38),
                -4.253529586511731e37,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(7.888609052210118e-31),
                1.2676506002282294e30,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(-1.2676506002282294e30),
                -7.888609052210118e-31,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(7.52316384526264e-37),
                1.329227995784916e36,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_extreme_magnitudes_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-2.350988701644575e-38, 7.888609052210118e-31);

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(-4.253529586511731e37, 1.2676506002282294e30);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_extreme_magnitudes_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(-2.350988701644575e-38, 7.888609052210118e-31, -1.2676506002282294e30);

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(-4.253529586511731e37, 1.2676506002282294e30, -7.888609052210118e-31);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_extreme_magnitudes_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            -2.350988701644575e-38,
            7.888609052210118e-31,
            -1.2676506002282294e30,
            7.52316384526264e-37,
        );

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(
            -4.253529586511731e37,
            1.2676506002282294e30,
            -7.888609052210118e-31,
            1.329227995784916e36,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or_zero` with the `fallback_per_component` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_fallback_per_component_f32() -> vec4<bool> {
    return vec4<bool>(
            recip_or_zero_f32(0.0) == 0.0,
            approx_eq_rel_f32(recip_or_zero_f32(-4.0), -0.25, quotient_tol),
            approx_eq_rel_f32(recip_or_zero_f32(3.0), 0.3333333333333333, quotient_tol),
            recip_or_zero_f32(f32_from_bits(0x80000000u)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_fallback_per_component_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.0, -4.0);

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(0.0, -0.25);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_fallback_per_component_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.0, -4.0, 3.0);

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(0.0, -0.25, 0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_fallback_per_component_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.0, -4.0, 3.0, f32_from_bits(0x80000000u));

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(0.0, -0.25, 0.3333333333333333, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], close[1], close[2], exact[3]);
}

// Test `recip_or_zero` with the `fallback_per_component_reversed` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_fallback_per_component_reversed_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(recip_or_zero_f32(8.0), 0.125, quotient_tol),
            recip_or_zero_f32(f32_from_bits(0x80000000u)) == 0.0,
            recip_or_zero_f32(0.0) == 0.0,
            approx_eq_rel_f32(recip_or_zero_f32(-3.0), -0.3333333333333333, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_fallback_per_component_reversed_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(8.0, f32_from_bits(0x80000000u));

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(0.125, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_fallback_per_component_reversed_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(8.0, f32_from_bits(0x80000000u), 0.0);

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(0.125, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_fallback_per_component_reversed_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(8.0, f32_from_bits(0x80000000u), 0.0, -3.0);

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(0.125, 0.0, 0.0, -0.3333333333333333);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], close[3]);
}

// Test `recip_or_zero` with the `negative_bound` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_negative_bound_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_zero_f32(-1.1754943508222875e-38),
                -8.507059173023462e37,
                quotient_tol,
            ),
            recip_or_zero_f32(f32_from_bits(0x807fffffu)) == 0.0,
            recip_or_zero_f32(f32_from_bits(0x00000001u)) == 0.0,
            recip_or_zero_f32(f32_from_bits(0x80000001u)) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_negative_bound_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(-1.1754943508222875e-38, f32_from_bits(0x807fffffu));

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(-8.507059173023462e37, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_negative_bound_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
        );

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(-8.507059173023462e37, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_negative_bound_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            -1.1754943508222875e-38,
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000001u),
        );

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(-8.507059173023462e37, 0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], exact[1], exact[2], exact[3]);
}

// Test `recip_or_zero` with the `ordinary` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_ordinary_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(recip_or_zero_f32(3.0), 0.3333333333333333, quotient_tol),
            approx_eq_rel_f32(recip_or_zero_f32(-5.0), -0.2, quotient_tol),
            approx_eq_rel_f32(recip_or_zero_f32(0.5), 2.0, quotient_tol),
            approx_eq_rel_f32(recip_or_zero_f32(-0.125), -8.0, quotient_tol),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_ordinary_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(3.0, -5.0);

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(0.3333333333333333, -0.2);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_ordinary_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(3.0, -5.0, 0.5);

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(0.3333333333333333, -0.2, 2.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_ordinary_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(3.0, -5.0, 0.5, -0.125);

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(0.3333333333333333, -0.2, 2.0, -8.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or_zero` with the `tiny_results` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_tiny_results_f32() -> vec4<bool> {
    return vec4<bool>(
            approx_eq_rel_f32(
                recip_or_zero_f32(4.253529586511731e37) * tiny_result_scale,
                4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(-4.253529586511731e37) * tiny_result_scale,
                -4.336808689942018e-19,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(1.329227995784916e36) * tiny_result_scale,
                1.3877787807814457e-17,
                quotient_tol,
            ),
            approx_eq_rel_f32(
                recip_or_zero_f32(-1.329227995784916e36) * tiny_result_scale,
                -1.3877787807814457e-17,
                quotient_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_tiny_results_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(4.253529586511731e37, -4.253529586511731e37);

    let result = recip_or_zero_vec2f(arg_0) * tiny_result_scale;

    let expected = vec2f(4.336808689942018e-19, -4.336808689942018e-19);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(close[0], close[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_tiny_results_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(4.253529586511731e37, -4.253529586511731e37, 1.329227995784916e36);

    let result = recip_or_zero_vec3f(arg_0) * tiny_result_scale;

    let expected = vec3f(4.336808689942018e-19, -4.336808689942018e-19, 1.3877787807814457e-17);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(close[0], close[1], close[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_tiny_results_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(
            4.253529586511731e37,
            -4.253529586511731e37,
            1.329227995784916e36,
            -1.329227995784916e36,
        );

    let result = recip_or_zero_vec4f(arg_0) * tiny_result_scale;

    let expected = vec4f(
            4.336808689942018e-19,
            -4.336808689942018e-19,
            1.3877787807814457e-17,
            -1.3877787807814457e-17,
        );
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(close[0], close[1], close[2], close[3]);
}

// Test `recip_or_zero` with the `zero_divisors` cases.

@expects(vec4<bool>(true))
fn test_recip_or_zero_zero_divisors_f32() -> vec4<bool> {
    return vec4<bool>(
            recip_or_zero_f32(0.0) == 0.0,
            recip_or_zero_f32(f32_from_bits(0x80000000u)) == 0.0,
            recip_or_zero_f32(f32_from_bits(0x80000000u)) == 0.0,
            recip_or_zero_f32(0.0) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_recip_or_zero_zero_divisors_vec2f() -> vec2<bool> {
    let arg_0 = vec2f(0.0, f32_from_bits(0x80000000u));

    let result = recip_or_zero_vec2f(arg_0);

    let expected = vec2f(0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec2f(result, expected, 0.0, quotient_tol);
    return vec2<bool>(exact[0], exact[1]);
}

@expects(vec3<bool>(true))
fn test_recip_or_zero_zero_divisors_vec3f() -> vec3<bool> {
    let arg_0 = vec3f(0.0, f32_from_bits(0x80000000u), f32_from_bits(0x80000000u));

    let result = recip_or_zero_vec3f(arg_0);

    let expected = vec3f(0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec3f(result, expected, 0.0, quotient_tol);
    return vec3<bool>(exact[0], exact[1], exact[2]);
}

@expects(vec4<bool>(true))
fn test_recip_or_zero_zero_divisors_vec4f() -> vec4<bool> {
    let arg_0 = vec4f(0.0, f32_from_bits(0x80000000u), f32_from_bits(0x80000000u), 0.0);

    let result = recip_or_zero_vec4f(arg_0);

    let expected = vec4f(0.0, 0.0, 0.0, 0.0);
    // Compare fallback values with exact equality (either sign of zero passes).
    // Allow rounding error only for components that perform division.
    let exact = result == expected;
    let close = approx_eq_each_vec4f(result, expected, 0.0, quotient_tol);
    return vec4<bool>(exact[0], exact[1], exact[2], exact[3]);
}

// Test `div_or` with very small numerators, allowing the quotient or zero.

@expects(vec4<bool>(true))
fn test_div_or_subnormal_numerator_f32() -> vec4<bool> {
    let result_0 = div_or_f32(f32_from_bits(0x00400000u), 1.1754943508222875e-38, 7.0);

    let result_1 = div_or_f32(f32_from_bits(0x80400000u), 1.1754943508222875e-38, -9.0);

    let result_2 = div_or_f32(f32_from_bits(0x00200000u), -1.1754943508222875e-38, 11.0);

    let result_3 = div_or_f32(f32_from_bits(0x80200000u), -1.1754943508222875e-38, -13.0);

    return vec4<bool>(
            approx_eq_rel_f32(result_0, 0.5, quotient_tol) || result_0 == 0.0,
            approx_eq_rel_f32(result_1, -0.5, quotient_tol) || result_1 == 0.0,
            approx_eq_rel_f32(result_2, -0.25, quotient_tol) || result_2 == 0.0,
            approx_eq_rel_f32(result_3, 0.25, quotient_tol) || result_3 == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_subnormal_numerator_vec2f() -> vec2<bool> {
    let numerator = vec2f(f32_from_bits(0x00400000u), f32_from_bits(0x80400000u));
    let denominator = vec2f(1.1754943508222875e-38, 1.1754943508222875e-38);

    let result = div_or_vec2f(numerator, denominator, vec2f(7.0, -9.0));

    let quotient = vec2f(0.5, -0.5);
    return approx_eq_each_vec2f(result, quotient, 0.0, quotient_tol) | (result == vec2f(0.0));
}

@expects(vec3<bool>(true))
fn test_div_or_subnormal_numerator_vec3f() -> vec3<bool> {
    let numerator = vec3f(
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00200000u),
        );
    let denominator = vec3f(
            1.1754943508222875e-38,
            1.1754943508222875e-38,
            -1.1754943508222875e-38,
        );

    let result = div_or_vec3f(numerator, denominator, vec3f(7.0, -9.0, 11.0));

    let quotient = vec3f(0.5, -0.5, -0.25);
    return approx_eq_each_vec3f(result, quotient, 0.0, quotient_tol) | (result == vec3f(0.0));
}

@expects(vec4<bool>(true))
fn test_div_or_subnormal_numerator_vec4f() -> vec4<bool> {
    let numerator = vec4f(
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00200000u),
            f32_from_bits(0x80200000u),
        );
    let denominator = vec4f(
            1.1754943508222875e-38,
            1.1754943508222875e-38,
            -1.1754943508222875e-38,
            -1.1754943508222875e-38,
        );

    let result = div_or_vec4f(numerator, denominator, vec4f(7.0, -9.0, 11.0, -13.0));

    let quotient = vec4f(0.5, -0.5, -0.25, 0.25);
    return approx_eq_each_vec4f(result, quotient, 0.0, quotient_tol) | (result == vec4f(0.0));
}

// Test `div_or_zero` with very small numerators, allowing the quotient or zero.

@expects(vec4<bool>(true))
fn test_div_or_zero_subnormal_numerator_f32() -> vec4<bool> {
    let result_0 = div_or_zero_f32(f32_from_bits(0x00400000u), 1.1754943508222875e-38);

    let result_1 = div_or_zero_f32(f32_from_bits(0x80400000u), 1.1754943508222875e-38);

    let result_2 = div_or_zero_f32(f32_from_bits(0x00200000u), -1.1754943508222875e-38);

    let result_3 = div_or_zero_f32(f32_from_bits(0x80200000u), -1.1754943508222875e-38);

    return vec4<bool>(
            approx_eq_rel_f32(result_0, 0.5, quotient_tol) || result_0 == 0.0,
            approx_eq_rel_f32(result_1, -0.5, quotient_tol) || result_1 == 0.0,
            approx_eq_rel_f32(result_2, -0.25, quotient_tol) || result_2 == 0.0,
            approx_eq_rel_f32(result_3, 0.25, quotient_tol) || result_3 == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_div_or_zero_subnormal_numerator_vec2f() -> vec2<bool> {
    let numerator = vec2f(f32_from_bits(0x00400000u), f32_from_bits(0x80400000u));
    let denominator = vec2f(1.1754943508222875e-38, 1.1754943508222875e-38);

    let result = div_or_zero_vec2f(numerator, denominator);

    let quotient = vec2f(0.5, -0.5);
    return approx_eq_each_vec2f(result, quotient, 0.0, quotient_tol) | (result == vec2f(0.0));
}

@expects(vec3<bool>(true))
fn test_div_or_zero_subnormal_numerator_vec3f() -> vec3<bool> {
    let numerator = vec3f(
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00200000u),
        );
    let denominator = vec3f(
            1.1754943508222875e-38,
            1.1754943508222875e-38,
            -1.1754943508222875e-38,
        );

    let result = div_or_zero_vec3f(numerator, denominator);

    let quotient = vec3f(0.5, -0.5, -0.25);
    return approx_eq_each_vec3f(result, quotient, 0.0, quotient_tol) | (result == vec3f(0.0));
}

@expects(vec4<bool>(true))
fn test_div_or_zero_subnormal_numerator_vec4f() -> vec4<bool> {
    let numerator = vec4f(
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00200000u),
            f32_from_bits(0x80200000u),
        );
    let denominator = vec4f(
            1.1754943508222875e-38,
            1.1754943508222875e-38,
            -1.1754943508222875e-38,
            -1.1754943508222875e-38,
        );

    let result = div_or_zero_vec4f(numerator, denominator);

    let quotient = vec4f(0.5, -0.5, -0.25, 0.25);
    return approx_eq_each_vec4f(result, quotient, 0.0, quotient_tol) | (result == vec4f(0.0));
}
