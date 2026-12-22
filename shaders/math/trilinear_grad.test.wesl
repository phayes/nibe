// Generated from src/shaders/math/trilinear_grad.test.wesl.j2. Do not edit.
// Most tests set `cXYZ` to `2^(X + 2Y + 4Z)`. Evaluate the resulting blend
// `(1 + x)(1 + 3y)(1 + 15z)` by hand. For each slope per cell, replace that
// axis's factor by its derivative (1, 3 or 15).

import nibe_gpu::math::interpolation::trilinear_grad;
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec4f, approx_eq_rel_vec4f};

// Blends using this tolerance are exact. Only division by spacing rounds, by up
// to 2.5 ULP or 3e-7 relative error.
const division_tol = 0.0000004;

fn powers(t: vec3f, spacing: vec3f) -> vec4f {
    return trilinear_grad(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, t, spacing);
}

// Factors 1.25, 3.25 and 8.5 give slopes of 27.625, 31.875 and 60.9375 per
// cell.
@expects(true)
fn test_trilinear_grad_unequal_spacing() -> bool {
    let actual = powers(vec3f(0.25, 0.75, 0.5), vec3f(0.5, 2.0, 0.25));
    return approx_eq_rel_vec4f(actual, vec4f(34.53125, 55.25, 15.9375, 243.75), division_tol);
}

// Compare opposite faces along x, y and z in order. Each slope is constant
// along its own axis.

@expects(vec3<bool>(true))
fn test_trilinear_grad_low_faces() -> vec3<bool> {
    let spacing = vec3f(0.5, 2.0, 0.25);
    return vec3(
            approx_eq_rel_vec4f(
                powers(vec3f(0.0, 0.75, 0.5), spacing),
                vec4f(27.625, 55.25, 12.75, 195.0),
                division_tol,
            ),
            approx_eq_rel_vec4f(
                powers(vec3f(0.25, 0.0, 0.5), spacing),
                vec4f(10.625, 17.0, 15.9375, 75.0),
                division_tol,
            ),
            approx_eq_rel_vec4f(
                powers(vec3f(0.25, 0.75, 0.0), spacing),
                vec4f(4.0625, 6.5, 1.875, 243.75),
                division_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_trilinear_grad_high_faces() -> vec3<bool> {
    let spacing = vec3f(0.5, 2.0, 0.25);
    return vec3(
            approx_eq_rel_vec4f(
                powers(vec3f(1.0, 0.75, 0.5), spacing),
                vec4f(55.25, 55.25, 25.5, 390.0),
                division_tol,
            ),
            approx_eq_rel_vec4f(
                powers(vec3f(0.25, 1.0, 0.5), spacing),
                vec4f(42.5, 68.0, 15.9375, 300.0),
                division_tol,
            ),
            approx_eq_rel_vec4f(
                powers(vec3f(0.25, 0.75, 1.0), spacing),
                vec4f(65.0, 104.0, 30.0, 243.75),
                division_tol,
            ),
        );
}

// Two cells share face values 1, 3, 5 and 9, with 0 before the face and 5 after
// it. At `y = 0.25` and `z = 0.5`, both give 3.75 with slopes per cell of 3
// along y and 4.5 along z. Across the face the slope jumps from 3.75 per cell
// below to 1.25 above.
@expects(vec2<bool>(true))
fn test_trilinear_grad_jumps_between_cells() -> vec2<bool> {
    let spacing = vec3f(0.5, 2.0, 0.25);
    let below = trilinear_grad(
            0.0,
            1.0,
            0.0,
            3.0,
            0.0,
            5.0,
            0.0,
            9.0,
            vec3f(1.0, 0.25, 0.5),
            spacing,
        );
    let above = trilinear_grad(
            1.0,
            5.0,
            3.0,
            5.0,
            5.0,
            5.0,
            9.0,
            5.0,
            vec3f(0.0, 0.25, 0.5),
            spacing,
        );
    return vec2(
            approx_eq_rel_vec4f(below, vec4f(3.75, 7.5, 1.5, 18.0), division_tol),
            approx_eq_rel_vec4f(above, vec4f(3.75, 2.5, 1.5, 18.0), division_tol),
        );
}

// Extrapolating to `t = (2, -1, -0.5)` gives factors 3, -2 and -6.5.
@expects(true)
fn test_trilinear_grad_extrapolates() -> bool {
    let actual = powers(vec3f(2.0, -1.0, -0.5), vec3f(1.0));
    return approx_eq_rel_vec4f(actual, vec4f(39.0, 13.0, -58.5, -90.0), division_tol);
}

// Use distinct coefficients in the trilinear polynomial and its gradient to
// distinguish axes.

fn polynomial(p: vec3f) -> f32 {
    return 3.0 + 2.0 * p.x - 5.0 * p.y + 7.0 * p.z + 4.0 * p.x * p.y - 6.0 * p.y * p.z
        + 9.0 * p.x * p.z - 8.0 * p.x * p.y * p.z;
}

fn polynomial_grad(p: vec3f) -> vec3f {
    return vec3f(
            2.0 + 4.0 * p.y + 9.0 * p.z - 8.0 * p.y * p.z,
            -5.0 + 4.0 * p.x - 6.0 * p.z - 8.0 * p.x * p.z,
            7.0 - 6.0 * p.y + 9.0 * p.x - 8.0 * p.x * p.y,
        );
}

// Sample the polynomial at the corners between `origin` and `origin + spacing`.
// Compare the blend at `t` with direct evaluation at the corresponding
// position.
fn recovers_polynomial(origin: vec3f, spacing: vec3f, t: vec3f) -> bool {
    let far = origin + spacing;
    let actual = trilinear_grad(
            polynomial(origin),
            polynomial(vec3f(far.x, origin.yz)),
            polynomial(vec3f(origin.x, far.y, origin.z)),
            polynomial(vec3f(far.xy, origin.z)),
            polynomial(vec3f(origin.xy, far.z)),
            polynomial(vec3f(far.x, origin.y, far.z)),
            polynomial(vec3f(origin.x, far.yz)),
            polynomial(far),
            t,
            spacing,
        );
    let p = origin + t * spacing;
    return approx_eq_rel_vec4f(actual, vec4f(polynomial(p), polynomial_grad(p)), division_tol);
}

// In the second cell, increasing `t` decreases x and z. Derivatives must still
// follow the physical axes.
@expects(vec2<bool>(true))
fn test_trilinear_grad_recovers_polynomial() -> vec2<bool> {
    let t = vec3f(0.25, 0.75, 0.5);
    return vec2(
            recovers_polynomial(vec3f(1.0, -2.0, 3.0), vec3f(0.5, 2.0, 0.25), t),
            recovers_polynomial(vec3f(1.0, -2.0, 3.0), vec3f(-0.5, 2.0, -0.25), t),
        );
}

// Add 2^20 to `powers` corners and use fractions without exact binary
// representations. Factors 1.1, 1.9 and 11.5 give slopes 21.85, 37.95 and
// 31.35. Corner differences are exact and at most 120, so rounding `t` and
// blending differences costs a few times 2^-18 overall. Subtracting after
// blending would cost about 1/16 because `f32` values near 2^20 are 1/8 apart.
@expects(true)
fn test_trilinear_grad_ignores_shared_offset() -> bool {
    let actual = trilinear_grad(
            1048577.0,
            1048578.0,
            1048580.0,
            1048584.0,
            1048592.0,
            1048608.0,
            1048640.0,
            1048704.0,
            vec3f(0.1, 0.3, 0.7),
            vec3f(1.0),
        );
    return approx_eq_abs_vec4f(vec4f(0.0, actual.yzw), vec4f(0.0, 21.85, 37.95, 31.35), 0.00005);
}
