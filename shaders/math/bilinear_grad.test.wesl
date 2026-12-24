// Generated from src/shaders/math/bilinear_grad.test.wesl.j2. Do not edit.
// For corners 1, 2, 4 and 8, evaluate `(1 + x)(1 + 3y)` by hand.
// Differentiating gives slopes per cell of `1 + 3y` along x and `3(1 + x)`
// along y.

import nibe_gpu::math::interpolation::bilinear_grad;
import nibe_gpu::math::float::comparison::approx_eq_rel_vec3f;

// All blends are exact here. Dividing by spacing can cost 2.5 ULP, at most 3e-7
// relative error.
const division_tol = 0.0000004;

// Before dividing by spacing, expect slopes of 3.25 and 3.75.
@expects(true)
fn test_bilinear_grad_unequal_spacing() -> bool {
    let actual = bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(0.25, 0.75), vec2f(0.5, 4.0));
    return approx_eq_rel_vec3f(actual, vec3f(4.0625, 6.5, 0.9375), division_tol);
}

// Reversing one axis changes only the sign of its slope.
@expects(true)
fn test_bilinear_grad_negative_spacing() -> bool {
    let actual = bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(0.25, 0.75), vec2f(0.5, -4.0));
    return approx_eq_rel_vec3f(actual, vec3f(4.0625, 6.5, -0.9375), division_tol);
}

// Check both ends of each axis. Its slope should stay constant along that axis.
@expects(vec4<bool>(true))
fn test_bilinear_grad_edges() -> vec4<bool> {
    let spacing = vec2f(0.5, 4.0);
    return vec4(
            approx_eq_rel_vec3f(
                bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(0.0, 0.75), spacing),
                vec3f(3.25, 6.5, 0.75),
                division_tol,
            ),
            approx_eq_rel_vec3f(
                bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(1.0, 0.75), spacing),
                vec3f(6.5, 6.5, 1.5),
                division_tol,
            ),
            approx_eq_rel_vec3f(
                bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(0.25, 0.0), spacing),
                vec3f(1.25, 2.0, 0.9375),
                division_tol,
            ),
            approx_eq_rel_vec3f(
                bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(0.25, 1.0), spacing),
                vec3f(5.0, 8.0, 0.9375),
                division_tol,
            ),
        );
}

// Neighbouring cells share edge values 1 and 3, with 0 before the edge and 5
// after it. A quarter of the way along, both cells give 1.5 and a slope of 2
// per cell along the edge. Across it the slope jumps from 1.5 per cell below to
// 3.5 above.
@expects(vec2<bool>(true))
fn test_bilinear_grad_jumps_between_cells() -> vec2<bool> {
    let spacing = vec2f(0.5, 4.0);
    let below = bilinear_grad(0.0, 1.0, 0.0, 3.0, vec2f(1.0, 0.25), spacing);
    let above = bilinear_grad(1.0, 5.0, 3.0, 5.0, vec2f(0.0, 0.25), spacing);
    return vec2(
            approx_eq_rel_vec3f(below, vec3f(1.5, 3.0, 0.5), division_tol),
            approx_eq_rel_vec3f(above, vec3f(1.5, 7.0, 0.5), division_tol),
        );
}

// Extrapolating to `t = (2, -1)` gives factors 3 and -2.
@expects(true)
fn test_bilinear_grad_extrapolates() -> bool {
    let actual = bilinear_grad(1.0, 2.0, 4.0, 8.0, vec2f(2.0, -1.0), vec2f(1.0));
    return approx_eq_rel_vec3f(actual, vec3f(-6.0, -2.0, 9.0), division_tol);
}
