// Generated from src/shaders/math/float/comparison_nonfinite.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_f32,
    approx_eq_each_vec4f,
    approx_eq_f32,
    approx_eq_mat2x2f,
    approx_eq_rel_f32,
    approx_eq_rel_vec3f,
    approx_eq_vec4f
};

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Each test returns one flag per comparison, true when the comparison reports
// a match. Inputs are built from bits at runtime so that the shader compiler
// can't fold them. NaNs come from bit patterns only: WGSL doesn't guarantee
// that arithmetic such as `sqrt(-1.0)` produces one.

@expects(vec4<bool>(false))
fn test_nan_never_matches_f32() -> vec4<bool> {
    // A tolerance of 1 would accept any finite value near 0 or 1.
    let nan = f32_from_bits(0x7fc00000u);
    let negative_nan = f32_from_bits(0xffc00001u);
    return vec4(
            approx_eq_abs_f32(nan, 0.0, 1.0),
            approx_eq_f32(nan, nan, 1.0, 1.0),
            approx_eq_rel_f32(1.0, negative_nan, 1.0),
            approx_eq_each_f32(negative_nan, 0.0, 1.0, 0.0),
        );
}

@expects(vec4<bool>(false))
fn test_infinity_never_matches_f32() -> vec4<bool> {
    // An infinity minus a finite value is infinite, and so is `rel_tol` times
    // the larger magnitude, so the tolerance rule alone would accept the
    // second and fourth comparisons.
    let inf = f32_from_bits(0x7f800000u);
    let negative_inf = f32_from_bits(0xff800000u);
    return vec4(
            approx_eq_abs_f32(inf, inf, 1.0),
            approx_eq_rel_f32(inf, 1.0e38, 0.5),
            approx_eq_abs_f32(negative_inf, negative_inf, 1.0),
            approx_eq_f32(-3.0e38, negative_inf, 1.0, 1.0),
        );
}

@expects(vec4<bool>(true, false, true, false))
fn test_nonfinite_component_each_vec4f() -> vec4<bool> {
    // Only the finite components can match, including the largest finite
    // magnitude. The last pair differs by an infinite amount but would pass
    // the tolerance rule with `rel_tol = 0.5`.
    let inf = f32_from_bits(0x7f800000u);
    let largest = f32_from_bits(0x7f7fffffu);
    let a = vec4f(largest, f32_from_bits(0x7fc00000u), 1.0, inf);
    let b = vec4f(largest, 0.0, 1.0, 1.0e38);
    return approx_eq_each_vec4f(a, b, 1.0, 0.5);
}

@expects(vec4<bool>(true, false, false, false))
fn test_nonfinite_component_fails_whole_comparison() -> vec4<bool> {
    // The finite comparisons match; replacing one component with a NaN or an
    // infinity makes the whole comparison fail.
    let inf = f32_from_bits(0x7f800000u);
    let nan = f32_from_bits(0x7fc00000u);
    return vec4(
            approx_eq_vec4f(vec4f(1.0, 2.0, 3.0, 4.0), vec4f(1.0, 2.0, 3.0, 4.0), 0.5, 0.5),
            approx_eq_vec4f(vec4f(1.0, 2.0, nan, 4.0), vec4f(1.0, 2.0, 3.0, 4.0), 0.5, 0.5),
            approx_eq_rel_vec3f(vec3f(1.0, inf, 3.0), vec3f(1.0, 3.0e38, 3.0), 0.5),
            approx_eq_mat2x2f(
                mat2x2f(
                    1.0, 2.0,
                    3.0, inf,
                ),
                mat2x2f(
                    1.0, 2.0,
                    3.0, 3.0e38,
                ),
                0.5,
                0.5,
            ),
        );
}
