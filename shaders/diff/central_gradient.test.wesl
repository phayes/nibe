// Generated from src/shaders/diff/central_gradient.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_gradient_2d, central_gradient_3d};

// Central differences are exact for quadratic fields, and these fields and
// sample positions are small dyadic values, so every result is exact in `f32`.
// No spacing is 0.5, where `2 * spacing` would be 1 and hide a missing
// division.

// f = 3x² - 2xy + 5y + 1, with gradient (6x - 2y, -2x + 5).
fn field_2d(p: vec2f) -> f32 {
    return 3.0 * p.x * p.x - 2.0 * p.x * p.y + 5.0 * p.y + 1.0;
}

// f = 3x² - 2xy + yz + 5z + 7, with gradient (6x - 2y, -2x + z, y + 5).
fn field_3d(p: vec3f) -> f32 {
    return 3.0 * p.x * p.x - 2.0 * p.x * p.y + p.y * p.z + 5.0 * p.z + 7.0;
}

// At (0.5, 3) the gradient is (-3, 4).
@expects(vec2f(-3.0, 4.0))
fn test_central_gradient_2d_quadratic() -> vec2f {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 0.125);
    return central_gradient_2d(
            field_2d(p - vec2f(h.x, 0.0)),
            field_2d(p + vec2f(h.x, 0.0)),
            field_2d(p - vec2f(0.0, h.y)),
            field_2d(p + vec2f(0.0, h.y)),
            h,
        );
}

// At (0.5, 2, -1) the gradient is (-1, -2, 7).
@expects(vec3f(-1.0, -2.0, 7.0))
fn test_central_gradient_3d_quadratic() -> vec3f {
    let p = vec3f(0.5, 2.0, -1.0);
    let h = vec3f(0.25, 0.125, 4.0);
    return central_gradient_3d(
            field_3d(p - vec3f(h.x, 0.0, 0.0)),
            field_3d(p + vec3f(h.x, 0.0, 0.0)),
            field_3d(p - vec3f(0.0, h.y, 0.0)),
            field_3d(p + vec3f(0.0, h.y, 0.0)),
            field_3d(p - vec3f(0.0, 0.0, h.z)),
            field_3d(p + vec3f(0.0, 0.0, h.z)),
            h,
        );
}

// For x³ the central difference is 3x² + h²: at x = 0.5 with
// h = 0.25 it is 0.8125, where the true derivative is 0.75. The samples are
// 0.25³ and 0.75³.
@expects(vec3f(0.8125, 0.0, 0.0))
fn test_central_gradient_3d_cubic_truncation() -> vec3f {
    return central_gradient_3d(
            0.015625,
            0.421875,
            0.125,
            0.125,
            0.125,
            0.125,
            vec3f(0.25, 0.125, 4.0),
        );
}
