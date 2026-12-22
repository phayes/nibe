// Generated from src/shaders/math/trilinear_grad.test.wesl.j2. Do not edit.
// Most cases use corner `cXYZ` = `2^(X + 2Y + 4Z)`, whose blend has the closed
// form `(1 + x)(1 + 3y)(1 + 15z)`. The slopes per cell are the products with one
// factor replaced by its own slope, 1, 3 or 15. Expected values are evaluated by
// hand.

import nibe_gpu::math::interpolation::trilinear_grad;
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec4f, approx_eq_rel_vec4f};

// Every blend with this tolerance is exact, so the only error is the division
// by the spacing: 2.5 ULP, at most 3e-7 relative.
const division_tol = 0.0000004;

fn powers(t: vec3f, spacing: vec3f) -> vec4f {
    return trilinear_grad(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, t, spacing);
}

// The factors are 1.25, 3.25 and 8.5, so the slopes per cell are 27.625, 31.875
// and 60.9375.
@expects(true)
fn test_trilinear_grad_unequal_spacing() -> bool {
    let actual = powers(vec3f(0.25, 0.75, 0.5), vec3f(0.5, 2.0, 0.25));
    return approx_eq_rel_vec4f(actual, vec4f(34.53125, 55.25, 15.9375, 243.75), division_tol);
}

// Both faces on each axis, in the order x, y, z. The slope along an axis
// doesn't depend on the position along it.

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

// Two cells share the face with samples 1, 3, 5 and 9; the samples before it are
// 0 and those after it are 5. At `y = 0.25`, `z = 0.5` on the face the value is
// 3.75 from both sides, with slopes per cell of 3 along y and 4.5 along z. The
// slope across the face is 3.75 per cell below it and 1.25 above.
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

// At `t = (2, -1, -0.5)` the factors are 3, -2 and -6.5.
@expects(true)
fn test_trilinear_grad_extrapolates() -> bool {
    let actual = powers(vec3f(2.0, -1.0, -0.5), vec3f(1.0));
    return approx_eq_rel_vec4f(actual, vec4f(39.0, 13.0, -58.5, -90.0), division_tol);
}

// A trilinear polynomial of position with a different coefficient on every
// term, and its gradient.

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

// Samples the polynomial at the corners of the cell from `origin` to
// `origin + spacing`, and compares the blend at `t` with the polynomial there.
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

// The second cell runs backwards along x and z, so the position there falls as
// `t` grows, and the derivatives must still be those of position.
@expects(vec2<bool>(true))
fn test_trilinear_grad_recovers_polynomial() -> vec2<bool> {
    let t = vec3f(0.25, 0.75, 0.5);
    return vec2(
            recovers_polynomial(vec3f(1.0, -2.0, 3.0), vec3f(0.5, 2.0, 0.25), t),
            recovers_polynomial(vec3f(1.0, -2.0, 3.0), vec3f(-0.5, 2.0, -0.25), t),
        );
}

// The corners of `powers` plus 2^20, with fractions that have no exact binary
// form. The factors are 1.1, 1.9 and 11.5, so the slopes are 21.85, 37.95 and
// 31.35. The differences between corners are exact, so the only errors are in
// `t` and in blending differences of at most 120: a few times 2^-18 in all.
// Differences of blended corners would be off by about 1/16, since `f32` values
// are 1/8 apart at 2^20.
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
