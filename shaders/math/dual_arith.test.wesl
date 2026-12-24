// Generated from src/shaders/math/dual_arith.test.wesl.j2. Do not edit.
// The inputs give small whole or dyadic results, worked out by hand from the
// product, quotient and chain rules. The derivatives of the inputs all differ,
// so a swapped or dropped component changes the result.
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec3f, approx_eq_abs_vec4f};
import nibe_gpu::sdf::gradient::{
    sdf_circle_grad,
    sdf_rounded_box_grad_2d,
    sdf_rounded_box_grad_3d,
    sdf_sphere_grad
};

import nibe_gpu::math::dual::{
    dual_abs_2d,
    dual_chain_2d,
    dual_chain_grad_2d,
    dual_constant_2d,
    dual_div_2d,
    dual_hypot_2d,
    dual_length_2d,
    dual_max_2d,
    dual_min_2d,
    dual_mix_2d,
    dual_mul_2d,
    dual_point_2d,
    dual_sqrt_2d,
    dual_values_2d
};

import nibe_gpu::math::dual::{
    dual_abs_3d,
    dual_chain_3d,
    dual_chain_grad_3d,
    dual_constant_3d,
    dual_div_3d,
    dual_hypot_3d,
    dual_length_3d,
    dual_max_3d,
    dual_min_3d,
    dual_mix_3d,
    dual_mul_3d,
    dual_point_3d,
    dual_sqrt_3d,
    dual_values_3d
};

// Results stay below 8, where an `f32` step is 4.8e-7. This allows about ten
// steps for division, square roots and normalization.
const tolerance = 0.000005;

@expects(vec3f(7.0, 0.0, 0.0))
fn test_dual_constant_2d() -> vec3f {
    return dual_constant_2d(7.0);
}

@expects(vec3f(-6.0, 11.0, 3.5))
fn test_dual_mul_2d() -> vec3f {
    return dual_mul_2d(vec3f(3.0, 2.0, -1.0), vec3f(-2.0, 5.0, 0.5));
}

// The documented form for a function of two arguments, here the product.
@expects(vec3f(-6.0, 11.0, 3.5))
fn test_dual_chain_two_arguments_2d() -> vec3f {
    return dual_chain_2d(vec3f(3.0, 2.0, -1.0), -6.0, -2.0)
        + dual_chain_2d(vec3f(-2.0, 5.0, 0.5), 0.0, 3.0);
}

@expects(vec2<bool>(true))
fn test_dual_div_2d() -> vec2<bool> {
    let negative = dual_div_2d(vec3f(3.0, 2.0, -1.0), vec3f(-2.0, 5.0, 0.5));
    let positive = dual_div_2d(vec3f(3.0, 2.0, -1.0), vec3f(4.0, 8.0, -2.0));
    return vec2(
            approx_eq_abs_vec3f(negative, vec3f(-1.5, -4.75, 0.125), tolerance),
            approx_eq_abs_vec3f(positive, vec3f(0.75, -1.0, 0.125), tolerance),
        );
}

@expects(vec2<bool>(true))
fn test_dual_hypot_2d() -> vec2<bool> {
    // The unit direction is (0.6, -0.8), then (0, -1).
    let other = vec3f(-4.0, 1.0, 3.0);
    let on_axis = dual_hypot_2d(vec3f(0.0, 2.0, -1.0), other);
    return vec2(
            approx_eq_abs_vec3f(
                dual_hypot_2d(vec3f(3.0, 2.0, -1.0), other),
                vec3f(5.0, 0.4, -3.0),
                tolerance,
            ),
            approx_eq_abs_vec3f(on_axis, vec3f(4.0, -1.0, -3.0), tolerance),
        );
}

// Tests for a zero result compare here and return `true`, because a GPU command
// that aborts returns zeros.

@expects(true)
fn test_dual_hypot_zero_2d() -> bool {
    return all(dual_hypot_2d(vec3f(0.0, 2.0, -1.0), vec3f(0.0, 1.0, 3.0)) == vec3f(0.0));
}

@expects(true)
fn test_dual_length_zero_2d() -> bool {
    return all(dual_length_2d(dual_point_2d(vec2f(0.0))) == vec3f(0.0));
}

@expects(true)
fn test_dual_sqrt_2d() -> bool {
    let root = dual_sqrt_2d(vec3f(4.0, 2.0, -3.0));
    return approx_eq_abs_vec3f(root, vec3f(2.0, 0.5, -0.75), tolerance);
}

@expects(true)
fn test_dual_sqrt_zero_2d() -> bool {
    return all(dual_sqrt_2d(vec3f(0.0, 2.0, -3.0)) == vec3f(0.0));
}

@expects(true)
fn test_dual_sqrt_negative_2d() -> bool {
    return all(dual_sqrt_2d(vec3f(-0.25, 2.0, -3.0)) == vec3f(0.0));
}

// The weight is 0.25, so the blend of the derivatives gains -5 times the
// derivatives of the weight.
@expects(vec3f(1.75, -2.25, 9.375))
fn test_dual_mix_2d() -> vec3f {
    return dual_mix_2d(vec3f(3.0, 2.0, -1.0), vec3f(-2.0, 5.0, 0.5), vec3f(0.25, 1.0, -2.0));
}

@expects(vec3f(3.0, -2.0, 1.0))
fn test_dual_abs_negative_2d() -> vec3f {
    return dual_abs_2d(vec3f(-3.0, 2.0, -1.0));
}

@expects(vec3f(3.0, 2.0, -1.0))
fn test_dual_abs_positive_2d() -> vec3f {
    return dual_abs_2d(vec3f(3.0, 2.0, -1.0));
}

@expects(vec3f(0.0, 2.0, -1.0))
fn test_dual_abs_zero_2d() -> vec3f {
    return dual_abs_2d(vec3f(0.0, 2.0, -1.0));
}

// The chosen argument must be returned whole, whichever side it is on.
@expects(vec2<bool>(true))
fn test_dual_min_2d() -> vec2<bool> {
    let expected = vec3f(-2.0, 5.0, 0.5);
    return vec2(
            all(dual_min_2d(vec3f(3.0, 2.0, -1.0), vec3f(-2.0, 5.0, 0.5)) == expected),
            all(dual_min_2d(vec3f(-2.0, 5.0, 0.5), vec3f(3.0, 2.0, -1.0)) == expected),
        );
}

@expects(vec3f(3.0, 2.0, -1.0))
fn test_dual_min_tie_2d() -> vec3f {
    return dual_min_2d(vec3f(3.0, 2.0, -1.0), vec3f(3.0, 5.0, 0.5));
}

// The chosen argument must be returned whole, whichever side it is on.
@expects(vec2<bool>(true))
fn test_dual_max_2d() -> vec2<bool> {
    let expected = vec3f(3.0, 2.0, -1.0);
    return vec2(
            all(dual_max_2d(vec3f(3.0, 2.0, -1.0), vec3f(-2.0, 5.0, 0.5)) == expected),
            all(dual_max_2d(vec3f(-2.0, 5.0, 0.5), vec3f(3.0, 2.0, -1.0)) == expected),
        );
}

@expects(vec3f(3.0, 2.0, -1.0))
fn test_dual_max_tie_2d() -> vec3f {
    return dual_max_2d(vec3f(3.0, 2.0, -1.0), vec3f(3.0, 5.0, 0.5));
}

@expects(vec4f(7.0, 0.0, 0.0, 0.0))
fn test_dual_constant_3d() -> vec4f {
    return dual_constant_3d(7.0);
}

@expects(vec4f(-6.0, 11.0, 3.5, -17.0))
fn test_dual_mul_3d() -> vec4f {
    return dual_mul_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(-2.0, 5.0, 0.5, -3.0));
}

// The documented form for a function of two arguments, here the product.
@expects(vec4f(-6.0, 11.0, 3.5, -17.0))
fn test_dual_chain_two_arguments_3d() -> vec4f {
    return dual_chain_3d(vec4f(3.0, 2.0, -1.0, 4.0), -6.0, -2.0)
        + dual_chain_3d(vec4f(-2.0, 5.0, 0.5, -3.0), 0.0, 3.0);
}

@expects(vec2<bool>(true))
fn test_dual_div_3d() -> vec2<bool> {
    let negative = dual_div_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(-2.0, 5.0, 0.5, -3.0));
    let positive = dual_div_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(4.0, 8.0, -2.0, 12.0));
    return vec2(
            approx_eq_abs_vec4f(negative, vec4f(-1.5, -4.75, 0.125, 0.25), tolerance),
            approx_eq_abs_vec4f(positive, vec4f(0.75, -1.0, 0.125, -1.25), tolerance),
        );
}

@expects(vec2<bool>(true))
fn test_dual_hypot_3d() -> vec2<bool> {
    // The unit direction is (0.6, -0.8), then (0, -1).
    let other = vec4f(-4.0, 1.0, 3.0, 2.0);
    let on_axis = dual_hypot_3d(vec4f(0.0, 2.0, -1.0, 4.0), other);
    return vec2(
            approx_eq_abs_vec4f(
                dual_hypot_3d(vec4f(3.0, 2.0, -1.0, 4.0), other),
                vec4f(5.0, 0.4, -3.0, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec4f(on_axis, vec4f(4.0, -1.0, -3.0, -2.0), tolerance),
        );
}

// Tests for a zero result compare here and return `true`, because a GPU command
// that aborts returns zeros.

@expects(true)
fn test_dual_hypot_zero_3d() -> bool {
    return all(dual_hypot_3d(vec4f(0.0, 2.0, -1.0, 4.0), vec4f(0.0, 1.0, 3.0, 2.0)) == vec4f(0.0));
}

@expects(true)
fn test_dual_length_zero_3d() -> bool {
    return all(dual_length_3d(dual_point_3d(vec3f(0.0))) == vec4f(0.0));
}

@expects(true)
fn test_dual_sqrt_3d() -> bool {
    let root = dual_sqrt_3d(vec4f(4.0, 2.0, -3.0, 0.25));
    return approx_eq_abs_vec4f(root, vec4f(2.0, 0.5, -0.75, 0.0625), tolerance);
}

@expects(true)
fn test_dual_sqrt_zero_3d() -> bool {
    return all(dual_sqrt_3d(vec4f(0.0, 2.0, -3.0, 0.25)) == vec4f(0.0));
}

@expects(true)
fn test_dual_sqrt_negative_3d() -> bool {
    return all(dual_sqrt_3d(vec4f(-0.25, 2.0, -3.0, 0.25)) == vec4f(0.0));
}

// The weight is 0.25, so the blend of the derivatives gains -5 times the
// derivatives of the weight.
@expects(vec4f(1.75, -2.25, 9.375, -0.25))
fn test_dual_mix_3d() -> vec4f {
    return dual_mix_3d(
            vec4f(3.0, 2.0, -1.0, 4.0),
            vec4f(-2.0, 5.0, 0.5, -3.0),
            vec4f(0.25, 1.0, -2.0, 0.5),
        );
}

@expects(vec4f(3.0, -2.0, 1.0, -4.0))
fn test_dual_abs_negative_3d() -> vec4f {
    return dual_abs_3d(vec4f(-3.0, 2.0, -1.0, 4.0));
}

@expects(vec4f(3.0, 2.0, -1.0, 4.0))
fn test_dual_abs_positive_3d() -> vec4f {
    return dual_abs_3d(vec4f(3.0, 2.0, -1.0, 4.0));
}

@expects(vec4f(0.0, 2.0, -1.0, 4.0))
fn test_dual_abs_zero_3d() -> vec4f {
    return dual_abs_3d(vec4f(0.0, 2.0, -1.0, 4.0));
}

// The chosen argument must be returned whole, whichever side it is on.
@expects(vec2<bool>(true))
fn test_dual_min_3d() -> vec2<bool> {
    let expected = vec4f(-2.0, 5.0, 0.5, -3.0);
    return vec2(
            all(dual_min_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(-2.0, 5.0, 0.5, -3.0)) == expected),
            all(dual_min_3d(vec4f(-2.0, 5.0, 0.5, -3.0), vec4f(3.0, 2.0, -1.0, 4.0)) == expected),
        );
}

@expects(vec4f(3.0, 2.0, -1.0, 4.0))
fn test_dual_min_tie_3d() -> vec4f {
    return dual_min_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(3.0, 5.0, 0.5, -3.0));
}

// The chosen argument must be returned whole, whichever side it is on.
@expects(vec2<bool>(true))
fn test_dual_max_3d() -> vec2<bool> {
    let expected = vec4f(3.0, 2.0, -1.0, 4.0);
    return vec2(
            all(dual_max_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(-2.0, 5.0, 0.5, -3.0)) == expected),
            all(dual_max_3d(vec4f(-2.0, 5.0, 0.5, -3.0), vec4f(3.0, 2.0, -1.0, 4.0)) == expected),
        );
}

@expects(vec4f(3.0, 2.0, -1.0, 4.0))
fn test_dual_max_tie_3d() -> vec4f {
    return dual_max_3d(vec4f(3.0, 2.0, -1.0, 4.0), vec4f(3.0, 5.0, 0.5, -3.0));
}

@expects(true)
fn test_dual_length_2d() -> bool {
    // The unit direction is (0.6, -0.8).
    let length = dual_length_2d(mat2x3f(vec3f(3.0, 2.0, -1.0), vec3f(-4.0, 1.0, 3.0)));
    return approx_eq_abs_vec3f(length, vec3f(5.0, 0.4, -3.0), tolerance);
}

@expects(true)
fn test_dual_length_3d() -> bool {
    // The unit direction is (2, -3, 6) / 7.
    let v = mat3x4f(
            vec4f(2.0, 7.0, 0.0, 14.0),
            vec4f(-3.0, 0.0, 7.0, 7.0),
            vec4f(6.0, 7.0, 7.0, 0.0),
        );
    return approx_eq_abs_vec4f(dual_length_3d(v), vec4f(7.0, 8.0, 3.0, 1.0), tolerance);
}

// The documented way to apply a matrix. Each output coordinate's derivatives
// are a row of the matrix, which is not symmetric.

@expects(mat2x3f(vec3f(2.0, 1.0, 3.0), vec3f(6.0, 2.0, 4.0)))
fn test_dual_point_matrix_2d() -> mat2x3f {
    let m = mat2x2f(
            vec2f(1.0, 2.0),
            vec2f(3.0, 4.0),
        );
    return dual_point_2d(vec2f(5.0, -1.0)) * transpose(m);
}

@expects(
    mat3x4f(vec4f(11.0, 1.0, 4.0, 7.0), vec4f(13.0, 2.0, 5.0, 8.0), vec4f(17.0, 3.0, 6.0, 10.0)),
)
fn test_dual_point_matrix_3d() -> mat3x4f {
    let m = mat3x3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(4.0, 5.0, 6.0),
            vec3f(7.0, 8.0, 10.0),
        );
    return dual_point_3d(vec3f(1.0, -1.0, 2.0)) * transpose(m);
}

// Results of existing `_grad` functions are valid inputs. The distance is 4
// and its gradient is (0.6, 0.8) in 2D or (0, 0.6, 0.8) in 3D.
@expects(vec2<bool>(true))
fn test_dual_accepts_sdf_grad() -> vec2<bool> {
    let circle = dual_sqrt_2d(sdf_circle_grad(vec2f(3.0, 4.0), 1.0));
    let sphere = dual_sqrt_3d(sdf_sphere_grad(vec3f(0.0, 3.0, 4.0), 1.0));
    return vec2(
            approx_eq_abs_vec3f(circle, vec3f(2.0, 0.15, 0.2), tolerance),
            approx_eq_abs_vec4f(sphere, vec4f(2.0, 0.0, 0.15, 0.2), tolerance),
        );
}

// A warp whose matrix of derivatives is not symmetric. At (3, 2) and
// (3, 2, 5) its derivatives are the rows (1, 4), (2, 3) and (1, 4, 0),
// (2, 3, 0), (5, 1, 3).

fn warp_2d(point: vec2f) -> mat2x3f {
    let p = dual_point_2d(point);
    return mat2x3f(p[0] + dual_mul_2d(p[1], p[1]), dual_mul_2d(p[0], p[1]));
}

fn warp_3d(point: vec3f) -> mat3x4f {
    let p = dual_point_3d(point);
    return mat3x4f(
            p[0] + dual_mul_3d(p[1], p[1]),
            dual_mul_3d(p[0], p[1]),
            dual_mul_3d(p[2], p[0]) + p[1],
        );
}

@expects(vec2f(7.0, 6.0))
fn test_dual_values_2d() -> vec2f {
    return dual_values_2d(warp_2d(vec2f(3.0, 2.0)));
}

@expects(vec3f(7.0, 6.0, 17.0))
fn test_dual_values_3d() -> vec3f {
    return dual_values_3d(warp_3d(vec3f(3.0, 2.0, 5.0)));
}

@expects(vec3f(9.0, -4.0, -1.0))
fn test_dual_chain_grad_warp_2d() -> vec3f {
    return dual_chain_grad_2d(warp_2d(vec2f(3.0, 2.0)), vec3f(9.0, 2.0, -3.0));
}

@expects(vec4f(9.0, 16.0, 3.0, 12.0))
fn test_dual_chain_grad_warp_3d() -> vec4f {
    return dual_chain_grad_3d(warp_3d(vec3f(3.0, 2.0, 5.0)), vec4f(9.0, 2.0, -3.0, 4.0));
}

// A box measured at a rotated point, with sine 0.8 and cosine 0.6. The rotated
// points are (5, 4) and (3, 4, 7), so the gaps to a unit box are (4, 3) and
// (2, 3, 6). Rotating the box's gradient back gives the expected one.

@expects(true)
fn test_dual_chain_grad_rotated_box_2d() -> bool {
    let rotation = mat2x2f(
            vec2f(0.6, 0.8),
            vec2f(-0.8, 0.6),
        );
    let q = dual_point_2d(vec2f(6.2, -1.6)) * transpose(rotation);
    let result = dual_chain_grad_2d(q, sdf_rounded_box_grad_2d(dual_values_2d(q), vec2f(1.0), 0.0));
    return approx_eq_abs_vec3f(result, vec3f(5.0, 0.96, -0.28), tolerance);
}

@expects(true)
fn test_dual_chain_grad_rotated_box_3d() -> bool {
    let rotation = mat3x3f(
            vec3f(0.6, 0.8, 0.0),
            vec3f(-0.8, 0.6, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let q = dual_point_3d(vec3f(5.0, 0.0, 7.0)) * transpose(rotation);
    let result = dual_chain_grad_3d(q, sdf_rounded_box_grad_3d(dual_values_3d(q), vec3f(1.0), 0.0));
    return approx_eq_abs_vec4f(result, vec4f(7.0, 3.6 / 7.0, 0.2 / 7.0, 6.0 / 7.0), tolerance);
}

// The module examples.

fn bent_circle(point: vec2f, radius: f32) -> vec3f {
    let p = dual_point_2d(point);
    let q = mat2x3f(p[0] + dual_mul_2d(p[1], p[1]), p[1]);
    return dual_chain_grad_2d(q, sdf_circle_grad(dual_values_2d(q), radius));
}

@expects(true)
fn test_module_example_bent_circle() -> bool {
    // The bent point is (3, 4), where the circle's gradient is (0.6, 0.8). The
    // slope of the bend at height 4 is 8, so d/dy is 0.6 * 8 + 0.8.
    return approx_eq_abs_vec3f(
            bent_circle(vec2f(-13.0, 4.0), 1.0),
            vec3f(4.0, 0.6, 5.6),
            tolerance,
        );
}

fn torus(point: vec3f, ring_radius: f32, tube_radius: f32) -> vec4f {
    let p = dual_point_3d(point);
    let from_ring = dual_hypot_3d(p[0], p[2]) - dual_constant_3d(ring_radius);
    return dual_hypot_3d(from_ring, p[1]) - dual_constant_3d(tube_radius);
}

@expects(true)
fn test_module_example_torus() -> bool {
    // The point is 5 from the axis, so 3 outside the ring and 4 above it.
    let distance = torus(vec3f(3.0, 4.0, 4.0), 2.0, 0.5);
    return approx_eq_abs_vec4f(distance, vec4f(4.5, 0.36, 0.8, 0.48), tolerance);
}
