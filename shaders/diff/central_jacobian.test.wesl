// Generated from src/shaders/diff/central_jacobian.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_jacobian_2d, central_jacobian_3d};

fn field_2d(x: f32, y: f32) -> vec2f {
    return vec2f(x * x + x * y, y * y - 4.0 * x * y);
}

fn field_3d(x: f32, y: f32, z: f32) -> vec3f {
    return vec3f(field_2d(x, y) + vec2f(5.0, -7.0) * z, z * z + 6.0 * x - 9.0 * y);
}

// At (2, -1), the columns are (2x+y, -4y) and (x, 2y-4x).
@expects(
    mat2x2f(
        vec2f(3.0, 4.0),
        vec2f(2.0, -10.0),
    ),
)
fn test_central_jacobian_2d_columns() -> mat2x2f {
    return central_jacobian_2d(
            field_2d(1.75, -1.0),
            field_2d(2.25, -1.0),
            field_2d(2.0, -3.0),
            field_2d(2.0, 1.0),
            vec2f(0.25, 2.0),
        );
}

// At (2, -1, 3), the new row is (6, -9, 2z).
@expects(
    mat3x3f(
        vec3f(3.0, 4.0, 6.0),
        vec3f(2.0, -10.0, -9.0),
        vec3f(5.0, -7.0, 6.0),
    ),
)
fn test_central_jacobian_3d_columns() -> mat3x3f {
    return central_jacobian_3d(
            field_3d(1.75, -1.0, 3.0),
            field_3d(2.25, -1.0, 3.0),
            field_3d(2.0, -3.0, 3.0),
            field_3d(2.0, 1.0, 3.0),
            field_3d(2.0, -1.0, -1.0),
            field_3d(2.0, -1.0, 7.0),
            vec3f(0.25, 2.0, 4.0),
        );
}
