// Generated from src/shaders/math/float/comparison.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_f32;

import nibe_gpu::math::float::comparison::approx_eq_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_mat2x2f;

import nibe_gpu::math::float::comparison::approx_eq_mat2x3f;

import nibe_gpu::math::float::comparison::approx_eq_mat2x4f;

import nibe_gpu::math::float::comparison::approx_eq_mat3x2f;

import nibe_gpu::math::float::comparison::approx_eq_mat3x3f;

import nibe_gpu::math::float::comparison::approx_eq_mat3x4f;

import nibe_gpu::math::float::comparison::approx_eq_mat4x2f;

import nibe_gpu::math::float::comparison::approx_eq_mat4x3f;

import nibe_gpu::math::float::comparison::approx_eq_mat4x4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat2x2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat2x3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat2x4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat3x2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat3x3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat3x4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat4x2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat4x3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_mat4x4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_f32;

import nibe_gpu::math::float::comparison::approx_eq_rel_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_rel_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_rel_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat2x2f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat2x3f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat2x4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat3x2f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat3x3f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat3x4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat4x2f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat4x3f;

import nibe_gpu::math::float::comparison::approx_eq_rel_mat4x4f;

import nibe_gpu::math::float::comparison::approx_eq_each_f32;

import nibe_gpu::math::float::comparison::approx_eq_each_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_each_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat2x2f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat2x3f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat2x4f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat3x2f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat3x3f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat3x4f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat4x2f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat4x3f;

import nibe_gpu::math::float::comparison::approx_eq_each_mat4x4f;

// Absolute tolerance.

@expects(true)
fn test_approx_eq_abs_within_tol_f32() -> bool {
    return approx_eq_abs_f32(1.0, 1.0005, 0.001);
}

@expects(true)
fn test_approx_eq_abs_outside_tol_f32() -> bool {
    return !approx_eq_abs_f32(1.0, 1.01, 0.001);
}

@expects(true)
fn test_approx_eq_abs_tol_is_inclusive_f32() -> bool {
    return approx_eq_abs_f32(1.0, 1.5, 0.5) & approx_eq_abs_f32(-1.0, -1.5, 0.5);
}

@expects(true)
fn test_approx_eq_abs_zero_tol_is_exact_f32() -> bool {
    return approx_eq_abs_f32(0.25, 0.25, 0.0) & !approx_eq_abs_f32(0.25, 0.2500001, 0.0);
}

// Relative tolerance.

@expects(true)
fn test_approx_eq_rel_scales_with_magnitude_f32() -> bool {
    // The same `0.5` difference is within 0.1% of `1000` and exceeds 0.1% of `1`.
    return approx_eq_rel_f32(1000.0, 1000.5, 0.001) & !approx_eq_rel_f32(1.0, 1.5, 0.001);
}

@expects(vec2<bool>(true))
fn test_approx_eq_rel_at_zero_f32() -> vec2<bool> {
    // With no absolute floor, zero matches only itself.
    return vec2(approx_eq_rel_f32(0.0, 0.0, 0.5), !approx_eq_rel_f32(0.0, 0.0001, 0.5));
}

@expects(vec2<bool>(true))
fn test_approx_eq_rel_full_range_f32() -> vec2<bool> {
    // Powers of two keep the bounds exact at the top of the `f32` range.
    let big = 1.7014118346046923e38;
    let half = 8.507059173023462e37;
    return vec2(approx_eq_rel_f32(big, half, 1.0), !approx_eq_rel_f32(big, half, 0.25));
}

// Combined tolerance.

@expects(true)
fn test_approx_eq_abs_floor_near_zero_f32() -> bool {
    return approx_eq_f32(0.0, 0.0001, 0.001, 0.5);
}

@expects(vec4<bool>(true))
fn test_approx_eq_abs_boundary_f32() -> vec4<bool> {
    // Binary fractions make these differences exact, isolating the inclusive boundary.
    let a = -0.25;
    return vec4(
            approx_eq_abs_f32(a, 0.25, 0.5),
            !approx_eq_abs_f32(a, 0.5, 0.5),
            (approx_eq_each_f32(a, 0.25, 0.5, 0.0)),
            approx_eq_abs_f32(0.0, -0.0, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_rel_uses_larger_magnitude_f32() -> vec4<bool> {
    // `0.25 * 4 = 1` accepts the difference of `1`; `0.25 * 3` would not.
    return vec4(
            approx_eq_rel_f32(3.0, 4.0, 0.25),
            approx_eq_rel_f32(4.0, 3.0, 0.25),
            approx_eq_rel_f32(-3.0, -4.0, 0.25),
            !approx_eq_rel_f32(3.0, 4.0, 0.125),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_combined_rule_f32() -> vec4<bool> {
    // Either bound alone can accept. The bounds take a max:
    // `0.5 + 0.125 * 4` would accept a difference of `1`, but `max(0.5, 0.5)` does not.
    return vec4(
            approx_eq_f32(3.0, 4.0, 1.0, 0.0),
            approx_eq_f32(3.0, 4.0, 0.0, 0.25),
            !approx_eq_f32(3.0, 4.0, 0.5, 0.125),
            approx_eq_f32(0.0, -0.0, 0.0, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_abs_boundary_vec2f() -> vec4<bool> {
    // Binary fractions make these differences exact, isolating the inclusive boundary.
    let a = vec2f(-0.25);
    return vec4(
            approx_eq_abs_vec2f(a, vec2f(0.25), 0.5),
            !approx_eq_abs_vec2f(a, vec2f(0.5), 0.5),
            all(approx_eq_each_vec2f(a, vec2f(0.25), 0.5, 0.0)),
            approx_eq_abs_vec2f(vec2f(0.0), -vec2f(0.0), 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_rel_uses_larger_magnitude_vec2f() -> vec4<bool> {
    // `0.25 * 4 = 1` accepts the difference of `1`; `0.25 * 3` would not.
    return vec4(
            approx_eq_rel_vec2f(vec2f(3.0), vec2f(4.0), 0.25),
            approx_eq_rel_vec2f(vec2f(4.0), vec2f(3.0), 0.25),
            approx_eq_rel_vec2f(-vec2f(3.0), -vec2f(4.0), 0.25),
            !approx_eq_rel_vec2f(vec2f(3.0), vec2f(4.0), 0.125),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_combined_rule_vec2f() -> vec4<bool> {
    // Either bound alone can accept. The bounds take a max:
    // `0.5 + 0.125 * 4` would accept a difference of `1`, but `max(0.5, 0.5)` does not.
    return vec4(
            approx_eq_vec2f(vec2f(3.0), vec2f(4.0), 1.0, 0.0),
            approx_eq_vec2f(vec2f(3.0), vec2f(4.0), 0.0, 0.25),
            !approx_eq_vec2f(vec2f(3.0), vec2f(4.0), 0.5, 0.125),
            approx_eq_vec2f(vec2f(0.0), -vec2f(0.0), 0.0, 0.0),
        );
}

@expects(vec2<bool>(true))
fn test_approx_eq_each_within_tol_vec2f() -> vec2<bool> {
    let a = vec2f(1.0, 2.0);
    return approx_eq_each_vec2f(a, a + vec2f(0.0005), 0.001, 0.0);
}

@expects(vec2<bool>(true))
fn test_approx_eq_each_component_vec2f() -> vec2<bool> {
    // Only component `1` differs, so only it fails; the whole value then fails too.
    let a = vec2f(1.0, 2.0);
    let b = a + vec2f(0.0, 0.5);
    let expected = vec2<bool>(true, false);
    return vec2(
            all(approx_eq_each_vec2f(a, b, 0.001, 0.0) == expected),
            !approx_eq_vec2f(a, b, 0.001, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_abs_boundary_vec3f() -> vec4<bool> {
    // Binary fractions make these differences exact, isolating the inclusive boundary.
    let a = vec3f(-0.25);
    return vec4(
            approx_eq_abs_vec3f(a, vec3f(0.25), 0.5),
            !approx_eq_abs_vec3f(a, vec3f(0.5), 0.5),
            all(approx_eq_each_vec3f(a, vec3f(0.25), 0.5, 0.0)),
            approx_eq_abs_vec3f(vec3f(0.0), -vec3f(0.0), 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_rel_uses_larger_magnitude_vec3f() -> vec4<bool> {
    // `0.25 * 4 = 1` accepts the difference of `1`; `0.25 * 3` would not.
    return vec4(
            approx_eq_rel_vec3f(vec3f(3.0), vec3f(4.0), 0.25),
            approx_eq_rel_vec3f(vec3f(4.0), vec3f(3.0), 0.25),
            approx_eq_rel_vec3f(-vec3f(3.0), -vec3f(4.0), 0.25),
            !approx_eq_rel_vec3f(vec3f(3.0), vec3f(4.0), 0.125),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_combined_rule_vec3f() -> vec4<bool> {
    // Either bound alone can accept. The bounds take a max:
    // `0.5 + 0.125 * 4` would accept a difference of `1`, but `max(0.5, 0.5)` does not.
    return vec4(
            approx_eq_vec3f(vec3f(3.0), vec3f(4.0), 1.0, 0.0),
            approx_eq_vec3f(vec3f(3.0), vec3f(4.0), 0.0, 0.25),
            !approx_eq_vec3f(vec3f(3.0), vec3f(4.0), 0.5, 0.125),
            approx_eq_vec3f(vec3f(0.0), -vec3f(0.0), 0.0, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_approx_eq_each_within_tol_vec3f() -> vec3<bool> {
    let a = vec3f(1.0, 2.0, 3.0);
    return approx_eq_each_vec3f(a, a + vec3f(0.0005), 0.001, 0.0);
}

@expects(vec2<bool>(true))
fn test_approx_eq_each_component_vec3f() -> vec2<bool> {
    // Only component `1` differs, so only it fails; the whole value then fails too.
    let a = vec3f(1.0, 2.0, 3.0);
    let b = a + vec3f(0.0, 0.5, 0.0);
    let expected = vec3<bool>(true, false, true);
    return vec2(
            all(approx_eq_each_vec3f(a, b, 0.001, 0.0) == expected),
            !approx_eq_vec3f(a, b, 0.001, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_abs_boundary_vec4f() -> vec4<bool> {
    // Binary fractions make these differences exact, isolating the inclusive boundary.
    let a = vec4f(-0.25);
    return vec4(
            approx_eq_abs_vec4f(a, vec4f(0.25), 0.5),
            !approx_eq_abs_vec4f(a, vec4f(0.5), 0.5),
            all(approx_eq_each_vec4f(a, vec4f(0.25), 0.5, 0.0)),
            approx_eq_abs_vec4f(vec4f(0.0), -vec4f(0.0), 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_rel_uses_larger_magnitude_vec4f() -> vec4<bool> {
    // `0.25 * 4 = 1` accepts the difference of `1`; `0.25 * 3` would not.
    return vec4(
            approx_eq_rel_vec4f(vec4f(3.0), vec4f(4.0), 0.25),
            approx_eq_rel_vec4f(vec4f(4.0), vec4f(3.0), 0.25),
            approx_eq_rel_vec4f(-vec4f(3.0), -vec4f(4.0), 0.25),
            !approx_eq_rel_vec4f(vec4f(3.0), vec4f(4.0), 0.125),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_combined_rule_vec4f() -> vec4<bool> {
    // Either bound alone can accept. The bounds take a max:
    // `0.5 + 0.125 * 4` would accept a difference of `1`, but `max(0.5, 0.5)` does not.
    return vec4(
            approx_eq_vec4f(vec4f(3.0), vec4f(4.0), 1.0, 0.0),
            approx_eq_vec4f(vec4f(3.0), vec4f(4.0), 0.0, 0.25),
            !approx_eq_vec4f(vec4f(3.0), vec4f(4.0), 0.5, 0.125),
            approx_eq_vec4f(vec4f(0.0), -vec4f(0.0), 0.0, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_approx_eq_each_within_tol_vec4f() -> vec4<bool> {
    let a = vec4f(1.0, 2.0, 3.0, 4.0);
    return approx_eq_each_vec4f(a, a + vec4f(0.0005), 0.001, 0.0);
}

@expects(vec2<bool>(true))
fn test_approx_eq_each_component_vec4f() -> vec2<bool> {
    // Only component `1` differs, so only it fails; the whole value then fails too.
    let a = vec4f(1.0, 2.0, 3.0, 4.0);
    let b = a + vec4f(0.0, 0.5, 0.0, 0.0);
    let expected = vec4<bool>(true, false, true, true);
    return vec2(
            all(approx_eq_each_vec4f(a, b, 0.001, 0.0) == expected),
            !approx_eq_vec4f(a, b, 0.001, 0.0),
        );
}

@must_use fn mat2x2f_ramp() -> mat2x2f {
    return mat2x2f(
            vec2f(1.0),
            vec2f(2.0),
        );
}

@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_approx_eq_each_within_tol_mat2x2f() -> mat2x2f {
    let a = mat2x2f_ramp();
    let b = a + mat2x2f(
            vec2f(0.0005),
            vec2f(0.0005),
        );
    return approx_eq_each_mat2x2f(a, b, 0.001, 0.0);
}

@expects(
    mat2x2f(
        vec2f(1.0, 0.0),
        vec2f(1.0, 1.0),
    ),
)
fn test_approx_eq_each_element_mat2x2f() -> mat2x2f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat2x2f_ramp();
    var b = a;
    b[0][1] += 0.5;
    return approx_eq_each_mat2x2f(a, b, 0.001, 0.0);
}

@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_approx_eq_each_zero_tol_mat2x2f() -> mat2x2f {
    let a = mat2x2f_ramp();
    return approx_eq_each_mat2x2f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat2x2f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat2x2f_ramp();
    var b = a;
    b[1][0] += 0.5;
    return vec4(
            approx_eq_mat2x2f(
                a,
                a + mat2x2f(
                    vec2f(0.0005),
                    vec2f(0.0005),
                ),
                0.001,
                0.0,
            ),
            !approx_eq_mat2x2f(a, b, 0.001, 0.0),
            approx_eq_abs_mat2x2f(a, a, 0.0) & !approx_eq_abs_mat2x2f(a, b, 0.25),
            approx_eq_rel_mat2x2f(a, b, 0.5) & !approx_eq_rel_mat2x2f(a, b, 0.05),
        );
}

@must_use fn mat2x3f_ramp() -> mat2x3f {
    return mat2x3f(vec3f(1.0), vec3f(2.0));
}

@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_approx_eq_each_within_tol_mat2x3f() -> mat2x3f {
    let a = mat2x3f_ramp();
    let b = a + mat2x3f(vec3f(0.0005), vec3f(0.0005));
    return approx_eq_each_mat2x3f(a, b, 0.001, 0.0);
}

@expects(mat2x3f(vec3f(1.0, 1.0, 0.0), vec3f(1.0, 1.0, 1.0)))
fn test_approx_eq_each_element_mat2x3f() -> mat2x3f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat2x3f_ramp();
    var b = a;
    b[0][2] += 0.5;
    return approx_eq_each_mat2x3f(a, b, 0.001, 0.0);
}

@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_approx_eq_each_zero_tol_mat2x3f() -> mat2x3f {
    let a = mat2x3f_ramp();
    return approx_eq_each_mat2x3f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat2x3f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat2x3f_ramp();
    var b = a;
    b[1][0] += 0.5;
    return vec4(
            approx_eq_mat2x3f(a, a + mat2x3f(vec3f(0.0005), vec3f(0.0005)), 0.001, 0.0),
            !approx_eq_mat2x3f(a, b, 0.001, 0.0),
            approx_eq_abs_mat2x3f(a, a, 0.0) & !approx_eq_abs_mat2x3f(a, b, 0.25),
            approx_eq_rel_mat2x3f(a, b, 0.5) & !approx_eq_rel_mat2x3f(a, b, 0.05),
        );
}

@must_use fn mat2x4f_ramp() -> mat2x4f {
    return mat2x4f(vec4f(1.0), vec4f(2.0));
}

@expects(mat2x4f(vec4f(1.0), vec4f(1.0)))
fn test_approx_eq_each_within_tol_mat2x4f() -> mat2x4f {
    let a = mat2x4f_ramp();
    let b = a + mat2x4f(vec4f(0.0005), vec4f(0.0005));
    return approx_eq_each_mat2x4f(a, b, 0.001, 0.0);
}

@expects(mat2x4f(vec4f(1.0, 1.0, 1.0, 0.0), vec4f(1.0, 1.0, 1.0, 1.0)))
fn test_approx_eq_each_element_mat2x4f() -> mat2x4f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat2x4f_ramp();
    var b = a;
    b[0][3] += 0.5;
    return approx_eq_each_mat2x4f(a, b, 0.001, 0.0);
}

@expects(mat2x4f(vec4f(1.0), vec4f(1.0)))
fn test_approx_eq_each_zero_tol_mat2x4f() -> mat2x4f {
    let a = mat2x4f_ramp();
    return approx_eq_each_mat2x4f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat2x4f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat2x4f_ramp();
    var b = a;
    b[1][0] += 0.5;
    return vec4(
            approx_eq_mat2x4f(a, a + mat2x4f(vec4f(0.0005), vec4f(0.0005)), 0.001, 0.0),
            !approx_eq_mat2x4f(a, b, 0.001, 0.0),
            approx_eq_abs_mat2x4f(a, a, 0.0) & !approx_eq_abs_mat2x4f(a, b, 0.25),
            approx_eq_rel_mat2x4f(a, b, 0.5) & !approx_eq_rel_mat2x4f(a, b, 0.05),
        );
}

@must_use fn mat3x2f_ramp() -> mat3x2f {
    return mat3x2f(vec2f(1.0), vec2f(2.0), vec2f(3.0));
}

@expects(mat3x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0)))
fn test_approx_eq_each_within_tol_mat3x2f() -> mat3x2f {
    let a = mat3x2f_ramp();
    let b = a + mat3x2f(vec2f(0.0005), vec2f(0.0005), vec2f(0.0005));
    return approx_eq_each_mat3x2f(a, b, 0.001, 0.0);
}

@expects(mat3x2f(vec2f(1.0, 0.0), vec2f(1.0, 1.0), vec2f(1.0, 1.0)))
fn test_approx_eq_each_element_mat3x2f() -> mat3x2f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat3x2f_ramp();
    var b = a;
    b[0][1] += 0.5;
    return approx_eq_each_mat3x2f(a, b, 0.001, 0.0);
}

@expects(mat3x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0)))
fn test_approx_eq_each_zero_tol_mat3x2f() -> mat3x2f {
    let a = mat3x2f_ramp();
    return approx_eq_each_mat3x2f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat3x2f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat3x2f_ramp();
    var b = a;
    b[2][0] += 0.5;
    return vec4(
            approx_eq_mat3x2f(
                a,
                a + mat3x2f(vec2f(0.0005), vec2f(0.0005), vec2f(0.0005)),
                0.001,
                0.0,
            ),
            !approx_eq_mat3x2f(a, b, 0.001, 0.0),
            approx_eq_abs_mat3x2f(a, a, 0.0) & !approx_eq_abs_mat3x2f(a, b, 0.25),
            approx_eq_rel_mat3x2f(a, b, 0.5) & !approx_eq_rel_mat3x2f(a, b, 0.05),
        );
}

@must_use fn mat3x3f_ramp() -> mat3x3f {
    return mat3x3f(
            vec3f(1.0),
            vec3f(2.0),
            vec3f(3.0),
        );
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_approx_eq_each_within_tol_mat3x3f() -> mat3x3f {
    let a = mat3x3f_ramp();
    let b = a + mat3x3f(
            vec3f(0.0005),
            vec3f(0.0005),
            vec3f(0.0005),
        );
    return approx_eq_each_mat3x3f(a, b, 0.001, 0.0);
}

@expects(
    mat3x3f(
        vec3f(1.0, 1.0, 0.0),
        vec3f(1.0, 1.0, 1.0),
        vec3f(1.0, 1.0, 1.0),
    ),
)
fn test_approx_eq_each_element_mat3x3f() -> mat3x3f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat3x3f_ramp();
    var b = a;
    b[0][2] += 0.5;
    return approx_eq_each_mat3x3f(a, b, 0.001, 0.0);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_approx_eq_each_zero_tol_mat3x3f() -> mat3x3f {
    let a = mat3x3f_ramp();
    return approx_eq_each_mat3x3f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat3x3f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat3x3f_ramp();
    var b = a;
    b[2][0] += 0.5;
    return vec4(
            approx_eq_mat3x3f(
                a,
                a + mat3x3f(
                    vec3f(0.0005),
                    vec3f(0.0005),
                    vec3f(0.0005),
                ),
                0.001,
                0.0,
            ),
            !approx_eq_mat3x3f(a, b, 0.001, 0.0),
            approx_eq_abs_mat3x3f(a, a, 0.0) & !approx_eq_abs_mat3x3f(a, b, 0.25),
            approx_eq_rel_mat3x3f(a, b, 0.5) & !approx_eq_rel_mat3x3f(a, b, 0.05),
        );
}

@must_use fn mat3x4f_ramp() -> mat3x4f {
    return mat3x4f(vec4f(1.0), vec4f(2.0), vec4f(3.0));
}

@expects(mat3x4f(vec4f(1.0), vec4f(1.0), vec4f(1.0)))
fn test_approx_eq_each_within_tol_mat3x4f() -> mat3x4f {
    let a = mat3x4f_ramp();
    let b = a + mat3x4f(vec4f(0.0005), vec4f(0.0005), vec4f(0.0005));
    return approx_eq_each_mat3x4f(a, b, 0.001, 0.0);
}

@expects(mat3x4f(vec4f(1.0, 1.0, 1.0, 0.0), vec4f(1.0, 1.0, 1.0, 1.0), vec4f(1.0, 1.0, 1.0, 1.0)))
fn test_approx_eq_each_element_mat3x4f() -> mat3x4f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat3x4f_ramp();
    var b = a;
    b[0][3] += 0.5;
    return approx_eq_each_mat3x4f(a, b, 0.001, 0.0);
}

@expects(mat3x4f(vec4f(1.0), vec4f(1.0), vec4f(1.0)))
fn test_approx_eq_each_zero_tol_mat3x4f() -> mat3x4f {
    let a = mat3x4f_ramp();
    return approx_eq_each_mat3x4f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat3x4f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat3x4f_ramp();
    var b = a;
    b[2][0] += 0.5;
    return vec4(
            approx_eq_mat3x4f(
                a,
                a + mat3x4f(vec4f(0.0005), vec4f(0.0005), vec4f(0.0005)),
                0.001,
                0.0,
            ),
            !approx_eq_mat3x4f(a, b, 0.001, 0.0),
            approx_eq_abs_mat3x4f(a, a, 0.0) & !approx_eq_abs_mat3x4f(a, b, 0.25),
            approx_eq_rel_mat3x4f(a, b, 0.5) & !approx_eq_rel_mat3x4f(a, b, 0.05),
        );
}

@must_use fn mat4x2f_ramp() -> mat4x2f {
    return mat4x2f(vec2f(1.0), vec2f(2.0), vec2f(3.0), vec2f(4.0));
}

@expects(mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0)))
fn test_approx_eq_each_within_tol_mat4x2f() -> mat4x2f {
    let a = mat4x2f_ramp();
    let b = a + mat4x2f(vec2f(0.0005), vec2f(0.0005), vec2f(0.0005), vec2f(0.0005));
    return approx_eq_each_mat4x2f(a, b, 0.001, 0.0);
}

@expects(mat4x2f(vec2f(1.0, 0.0), vec2f(1.0, 1.0), vec2f(1.0, 1.0), vec2f(1.0, 1.0)))
fn test_approx_eq_each_element_mat4x2f() -> mat4x2f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat4x2f_ramp();
    var b = a;
    b[0][1] += 0.5;
    return approx_eq_each_mat4x2f(a, b, 0.001, 0.0);
}

@expects(mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0)))
fn test_approx_eq_each_zero_tol_mat4x2f() -> mat4x2f {
    let a = mat4x2f_ramp();
    return approx_eq_each_mat4x2f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat4x2f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat4x2f_ramp();
    var b = a;
    b[3][0] += 0.5;
    return vec4(
            approx_eq_mat4x2f(
                a,
                a + mat4x2f(vec2f(0.0005), vec2f(0.0005), vec2f(0.0005), vec2f(0.0005)),
                0.001,
                0.0,
            ),
            !approx_eq_mat4x2f(a, b, 0.001, 0.0),
            approx_eq_abs_mat4x2f(a, a, 0.0) & !approx_eq_abs_mat4x2f(a, b, 0.25),
            approx_eq_rel_mat4x2f(a, b, 0.5) & !approx_eq_rel_mat4x2f(a, b, 0.05),
        );
}

@must_use fn mat4x3f_ramp() -> mat4x3f {
    return mat4x3f(vec3f(1.0), vec3f(2.0), vec3f(3.0), vec3f(4.0));
}

@expects(mat4x3f(vec3f(1.0), vec3f(1.0), vec3f(1.0), vec3f(1.0)))
fn test_approx_eq_each_within_tol_mat4x3f() -> mat4x3f {
    let a = mat4x3f_ramp();
    let b = a + mat4x3f(vec3f(0.0005), vec3f(0.0005), vec3f(0.0005), vec3f(0.0005));
    return approx_eq_each_mat4x3f(a, b, 0.001, 0.0);
}

@expects(
    mat4x3f(vec3f(1.0, 1.0, 0.0), vec3f(1.0, 1.0, 1.0), vec3f(1.0, 1.0, 1.0), vec3f(1.0, 1.0, 1.0)),
)
fn test_approx_eq_each_element_mat4x3f() -> mat4x3f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat4x3f_ramp();
    var b = a;
    b[0][2] += 0.5;
    return approx_eq_each_mat4x3f(a, b, 0.001, 0.0);
}

@expects(mat4x3f(vec3f(1.0), vec3f(1.0), vec3f(1.0), vec3f(1.0)))
fn test_approx_eq_each_zero_tol_mat4x3f() -> mat4x3f {
    let a = mat4x3f_ramp();
    return approx_eq_each_mat4x3f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat4x3f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat4x3f_ramp();
    var b = a;
    b[3][0] += 0.5;
    return vec4(
            approx_eq_mat4x3f(
                a,
                a + mat4x3f(vec3f(0.0005), vec3f(0.0005), vec3f(0.0005), vec3f(0.0005)),
                0.001,
                0.0,
            ),
            !approx_eq_mat4x3f(a, b, 0.001, 0.0),
            approx_eq_abs_mat4x3f(a, a, 0.0) & !approx_eq_abs_mat4x3f(a, b, 0.25),
            approx_eq_rel_mat4x3f(a, b, 0.5) & !approx_eq_rel_mat4x3f(a, b, 0.05),
        );
}

@must_use fn mat4x4f_ramp() -> mat4x4f {
    return mat4x4f(
            vec4f(1.0),
            vec4f(2.0),
            vec4f(3.0),
            vec4f(4.0),
        );
}

@expects(
    mat4x4f(
        vec4f(1.0),
        vec4f(1.0),
        vec4f(1.0),
        vec4f(1.0),
    ),
)
fn test_approx_eq_each_within_tol_mat4x4f() -> mat4x4f {
    let a = mat4x4f_ramp();
    let b = a + mat4x4f(
            vec4f(0.0005),
            vec4f(0.0005),
            vec4f(0.0005),
            vec4f(0.0005),
        );
    return approx_eq_each_mat4x4f(a, b, 0.001, 0.0);
}

@expects(
    mat4x4f(
        vec4f(1.0, 1.0, 1.0, 0.0),
        vec4f(1.0, 1.0, 1.0, 1.0),
        vec4f(1.0, 1.0, 1.0, 1.0),
        vec4f(1.0, 1.0, 1.0, 1.0),
    ),
)
fn test_approx_eq_each_element_mat4x4f() -> mat4x4f {
    // Only the last element of the first column differs, so only it is `0.0`.
    let a = mat4x4f_ramp();
    var b = a;
    b[0][3] += 0.5;
    return approx_eq_each_mat4x4f(a, b, 0.001, 0.0);
}

@expects(
    mat4x4f(
        vec4f(1.0),
        vec4f(1.0),
        vec4f(1.0),
        vec4f(1.0),
    ),
)
fn test_approx_eq_each_zero_tol_mat4x4f() -> mat4x4f {
    let a = mat4x4f_ramp();
    return approx_eq_each_mat4x4f(a, a, 0.0, 0.0);
}

@expects(vec4<bool>(true))
fn test_approx_eq_whole_value_mat4x4f() -> vec4<bool> {
    // One differing element in the last column makes every whole-value form fail.
    let a = mat4x4f_ramp();
    var b = a;
    b[3][0] += 0.5;
    return vec4(
            approx_eq_mat4x4f(
                a,
                a + mat4x4f(
                    vec4f(0.0005),
                    vec4f(0.0005),
                    vec4f(0.0005),
                    vec4f(0.0005),
                ),
                0.001,
                0.0,
            ),
            !approx_eq_mat4x4f(a, b, 0.001, 0.0),
            approx_eq_abs_mat4x4f(a, a, 0.0) & !approx_eq_abs_mat4x4f(a, b, 0.25),
            approx_eq_rel_mat4x4f(a, b, 0.5) & !approx_eq_rel_mat4x4f(a, b, 0.05),
        );
}
