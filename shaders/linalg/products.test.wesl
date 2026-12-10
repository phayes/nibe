// Generated from src/shaders/linalg/products.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::matrix::outer_product_mat2x2f;

import nibe_gpu::linalg::matrix::outer_product_mat2x3f;

import nibe_gpu::linalg::matrix::outer_product_mat2x4f;

import nibe_gpu::linalg::matrix::outer_product_mat3x2f;

import nibe_gpu::linalg::matrix::outer_product_mat3x3f;

import nibe_gpu::linalg::matrix::outer_product_mat3x4f;

import nibe_gpu::linalg::matrix::outer_product_mat4x2f;

import nibe_gpu::linalg::matrix::outer_product_mat4x3f;

import nibe_gpu::linalg::matrix::outer_product_mat4x4f;

import nibe_gpu::linalg::matrix::cross_matrix_vec3f;

// `outer_product`: entry (i, j) is a[i] * b[j], so column j is a scaled by
// b[j]. Distinct factors in `a` and `b` catch swapped arguments and a
// transposed result. Every product is exact.

@expects(
    mat2x2f(
        vec2f(5.0, -10.0),
        vec2f(7.0, -14.0),
    ),
)
fn test_outer_product_mat2x2f() -> mat2x2f {
    return outer_product_mat2x2f(vec2f(1.0, -2.0), vec2f(5.0, 7.0));
}

@expects(mat2x3f(vec3f(5.0, -10.0, 15.0), vec3f(7.0, -14.0, 21.0)))
fn test_outer_product_mat2x3f() -> mat2x3f {
    return outer_product_mat2x3f(vec3f(1.0, -2.0, 3.0), vec2f(5.0, 7.0));
}

@expects(mat2x4f(vec4f(5.0, -10.0, 15.0, 2.5), vec4f(7.0, -14.0, 21.0, 3.5)))
fn test_outer_product_mat2x4f() -> mat2x4f {
    return outer_product_mat2x4f(vec4f(1.0, -2.0, 3.0, 0.5), vec2f(5.0, 7.0));
}

@expects(mat3x2f(vec2f(5.0, -10.0), vec2f(7.0, -14.0), vec2f(-1.0, 2.0)))
fn test_outer_product_mat3x2f() -> mat3x2f {
    return outer_product_mat3x2f(vec2f(1.0, -2.0), vec3f(5.0, 7.0, -1.0));
}

@expects(
    mat3x3f(
        vec3f(5.0, -10.0, 15.0),
        vec3f(7.0, -14.0, 21.0),
        vec3f(-1.0, 2.0, -3.0),
    ),
)
fn test_outer_product_mat3x3f() -> mat3x3f {
    return outer_product_mat3x3f(vec3f(1.0, -2.0, 3.0), vec3f(5.0, 7.0, -1.0));
}

@expects(
    mat3x4f(
        vec4f(5.0, -10.0, 15.0, 2.5),
        vec4f(7.0, -14.0, 21.0, 3.5),
        vec4f(-1.0, 2.0, -3.0, -0.5),
    ),
)
fn test_outer_product_mat3x4f() -> mat3x4f {
    return outer_product_mat3x4f(vec4f(1.0, -2.0, 3.0, 0.5), vec3f(5.0, 7.0, -1.0));
}

@expects(mat4x2f(vec2f(5.0, -10.0), vec2f(7.0, -14.0), vec2f(-1.0, 2.0), vec2f(4.0, -8.0)))
fn test_outer_product_mat4x2f() -> mat4x2f {
    return outer_product_mat4x2f(vec2f(1.0, -2.0), vec4f(5.0, 7.0, -1.0, 4.0));
}

@expects(
    mat4x3f(
        vec3f(5.0, -10.0, 15.0),
        vec3f(7.0, -14.0, 21.0),
        vec3f(-1.0, 2.0, -3.0),
        vec3f(4.0, -8.0, 12.0),
    ),
)
fn test_outer_product_mat4x3f() -> mat4x3f {
    return outer_product_mat4x3f(vec3f(1.0, -2.0, 3.0), vec4f(5.0, 7.0, -1.0, 4.0));
}

@expects(
    mat4x4f(
        vec4f(5.0, -10.0, 15.0, 2.5),
        vec4f(7.0, -14.0, 21.0, 3.5),
        vec4f(-1.0, 2.0, -3.0, -0.5),
        vec4f(4.0, -8.0, 12.0, 2.0),
    ),
)
fn test_outer_product_mat4x4f() -> mat4x4f {
    return outer_product_mat4x4f(vec4f(1.0, -2.0, 3.0, 0.5), vec4f(5.0, 7.0, -1.0, 4.0));
}

// `cross_matrix`.

@expects(
    mat3x3f(
        vec3f(0.0, 3.0, -2.0),
        vec3f(-3.0, 0.0, 1.0),
        vec3f(2.0, -1.0, 0.0),
    ),
)
fn test_cross_matrix_entries() -> mat3x3f {
    return cross_matrix_vec3f(vec3f(1.0, 2.0, 3.0));
}

@expects(vec3f(27.0, 6.0, -13.0))
fn test_cross_matrix_times_vector() -> vec3f {
    // cross((1, 2, 3), (4, -5, 6)) = (2 * 6 + 3 * 5, 3 * 4 - 1 * 6, -1 * 5 - 2 * 4).
    return cross_matrix_vec3f(vec3f(1.0, 2.0, 3.0)) * vec3f(4.0, -5.0, 6.0);
}

@expects(vec3f(-27.0, -6.0, 13.0))
fn test_cross_matrix_vector_times() -> vec3f {
    // A row vector times the matrix gives cross(w, v), the negation.
    return vec3f(4.0, -5.0, 6.0) * cross_matrix_vec3f(vec3f(1.0, 2.0, 3.0));
}
