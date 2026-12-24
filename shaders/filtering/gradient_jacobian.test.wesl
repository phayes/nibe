// Generated from src/shaders/filtering/gradient_jacobian.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::{
    prewitt_jacobian_vec2f,
    scharr_jacobian_vec2f,
    sobel_jacobian_vec2f
};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x2f;

import nibe_gpu::filtering::edge::{
    prewitt_jacobian_vec3f,
    scharr_jacobian_vec3f,
    sobel_jacobian_vec3f
};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x3f;

import nibe_gpu::filtering::edge::{
    prewitt_jacobian_vec4f,
    scharr_jacobian_vec4f,
    sobel_jacobian_vec4f
};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x4f;

// Each channel holds its own 3×3 block of distinct samples. Worked by hand,
// the row differences along x and the column differences along y are:
// - channel 0: (3, 5, 11) and (4, 5, 12)
// - channel 1: (7, 9, 17) and (4, 6, 14)
// - channel 2: (9, 12, 20) and (17, 13, 28)
// - channel 3: (-2, -4, 7) and (4, 2, 13)
// The centre sample is large and must not affect any result.

fn row_minus_vec2f() -> array<vec2f, 3> {
    return array(vec2f(1.0, 6.0), vec2f(2.0, 9.0), vec2f(4.0, 13.0));
}

fn row_centre_vec2f() -> array<vec2f, 3> {
    return array(vec2f(3.0, 2.0), vec2f(100.0, 1000.0), vec2f(8.0, 11.0));
}

fn row_plus_vec2f() -> array<vec2f, 3> {
    return array(vec2f(5.0, 10.0), vec2f(7.0, 15.0), vec2f(16.0, 27.0));
}

// Weights 1, 2, 1 over 8 · (0.25, 2).
@expects(
    mat2x2f(
        vec2f(12.0, 21.0),
        vec2f(1.625, 1.875),
    ),
)
fn test_sobel_jacobian_weights_vec2f() -> mat2x2f {
    return sobel_jacobian_vec2f(
            row_minus_vec2f(),
            row_centre_vec2f(),
            row_plus_vec2f(),
            vec2f(0.25, 2.0),
        );
}

// Weights 3, 10, 3 over 32 · (0.25, 2).
@expects(
    mat2x2f(
        vec2f(11.5, 20.25),
        vec2f(1.53125, 1.78125),
    ),
)
fn test_scharr_jacobian_weights_vec2f() -> mat2x2f {
    return scharr_jacobian_vec2f(
            row_minus_vec2f(),
            row_centre_vec2f(),
            row_plus_vec2f(),
            vec2f(0.25, 2.0),
        );
}

// Equal weights over 6 · (0.25, 2): (19, 33, 41, 1) / 1.5 along x and
// (21, 24, 58, 19) / 12 along y. The tolerance covers the inexact division.
@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_prewitt_jacobian_weights_vec2f() -> mat2x2f {
    let actual = prewitt_jacobian_vec2f(
            row_minus_vec2f(),
            row_centre_vec2f(),
            row_plus_vec2f(),
            vec2f(0.25, 2.0),
        );
    let expected = mat2x2f(
            vec2f(19.0, 33.0) / 1.5,
            vec2f(21.0, 24.0) / 12.0,
        );
    return approx_eq_each_mat2x2f(actual, expected, 0.0, 1e-6);
}

fn row_minus_vec3f() -> array<vec3f, 3> {
    return array(vec3f(1.0, 6.0, 3.0), vec3f(2.0, 9.0, 4.0), vec3f(4.0, 13.0, 12.0));
}

fn row_centre_vec3f() -> array<vec3f, 3> {
    return array(vec3f(3.0, 2.0, 9.0), vec3f(100.0, 1000.0, 500.0), vec3f(8.0, 11.0, 21.0));
}

fn row_plus_vec3f() -> array<vec3f, 3> {
    return array(vec3f(5.0, 10.0, 20.0), vec3f(7.0, 15.0, 17.0), vec3f(16.0, 27.0, 40.0));
}

// Weights 1, 2, 1 over 8 · (0.25, 2).
@expects(mat2x3f(vec3f(12.0, 21.0, 26.5), vec3f(1.625, 1.875, 4.4375)))
fn test_sobel_jacobian_weights_vec3f() -> mat2x3f {
    return sobel_jacobian_vec3f(
            row_minus_vec3f(),
            row_centre_vec3f(),
            row_plus_vec3f(),
            vec2f(0.25, 2.0),
        );
}

// Weights 3, 10, 3 over 32 · (0.25, 2).
@expects(mat2x3f(vec3f(11.5, 20.25, 25.875), vec3f(1.53125, 1.78125, 4.140625)))
fn test_scharr_jacobian_weights_vec3f() -> mat2x3f {
    return scharr_jacobian_vec3f(
            row_minus_vec3f(),
            row_centre_vec3f(),
            row_plus_vec3f(),
            vec2f(0.25, 2.0),
        );
}

// Equal weights over 6 · (0.25, 2): (19, 33, 41, 1) / 1.5 along x and
// (21, 24, 58, 19) / 12 along y. The tolerance covers the inexact division.
@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_prewitt_jacobian_weights_vec3f() -> mat2x3f {
    let actual = prewitt_jacobian_vec3f(
            row_minus_vec3f(),
            row_centre_vec3f(),
            row_plus_vec3f(),
            vec2f(0.25, 2.0),
        );
    let expected = mat2x3f(vec3f(19.0, 33.0, 41.0) / 1.5, vec3f(21.0, 24.0, 58.0) / 12.0);
    return approx_eq_each_mat2x3f(actual, expected, 0.0, 1e-6);
}

fn row_minus_vec4f() -> array<vec4f, 3> {
    return array(
            vec4f(1.0, 6.0, 3.0, 0.0),
            vec4f(2.0, 9.0, 4.0, 1.0),
            vec4f(4.0, 13.0, 12.0, -2.0),
        );
}

fn row_centre_vec4f() -> array<vec4f, 3> {
    return array(
            vec4f(3.0, 2.0, 9.0, 5.0),
            vec4f(100.0, 1000.0, 500.0, -700.0),
            vec4f(8.0, 11.0, 21.0, 1.0),
        );
}

fn row_plus_vec4f() -> array<vec4f, 3> {
    return array(
            vec4f(5.0, 10.0, 20.0, 4.0),
            vec4f(7.0, 15.0, 17.0, 3.0),
            vec4f(16.0, 27.0, 40.0, 11.0),
        );
}

// Weights 1, 2, 1 over 8 · (0.25, 2).
@expects(mat2x4f(vec4f(12.0, 21.0, 26.5, -1.5), vec4f(1.625, 1.875, 4.4375, 1.3125)))
fn test_sobel_jacobian_weights_vec4f() -> mat2x4f {
    return sobel_jacobian_vec4f(
            row_minus_vec4f(),
            row_centre_vec4f(),
            row_plus_vec4f(),
            vec2f(0.25, 2.0),
        );
}

// Weights 3, 10, 3 over 32 · (0.25, 2).
@expects(mat2x4f(vec4f(11.5, 20.25, 25.875, -3.125), vec4f(1.53125, 1.78125, 4.140625, 1.109375)))
fn test_scharr_jacobian_weights_vec4f() -> mat2x4f {
    return scharr_jacobian_vec4f(
            row_minus_vec4f(),
            row_centre_vec4f(),
            row_plus_vec4f(),
            vec2f(0.25, 2.0),
        );
}

// Equal weights over 6 · (0.25, 2): (19, 33, 41, 1) / 1.5 along x and
// (21, 24, 58, 19) / 12 along y. The tolerance covers the inexact division.
@expects(mat2x4f(vec4f(1.0), vec4f(1.0)))
fn test_prewitt_jacobian_weights_vec4f() -> mat2x4f {
    let actual = prewitt_jacobian_vec4f(
            row_minus_vec4f(),
            row_centre_vec4f(),
            row_plus_vec4f(),
            vec2f(0.25, 2.0),
        );
    let expected = mat2x4f(
            vec4f(19.0, 33.0, 41.0, 1.0) / 1.5,
            vec4f(21.0, 24.0, 58.0, 19.0) / 12.0,
        );
    return approx_eq_each_mat2x4f(actual, expected, 0.0, 1e-6);
}
