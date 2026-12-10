// Generated from src/shaders/diff/central_divergence.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_divergence_2d, central_divergence_3d};

// Central differences are exact for quadratic fields, and these fields and
// sample positions are small dyadic values, so every result is exact in `f32`.
// No spacing is 0.5, where `2 * spacing` would be 1 and hide a missing
// division.
//
// Every component varies along every axis, and at the test point the
// derivatives along each axis differ between components, so reading the wrong
// component of any sample changes the result.

// F = (x² + 3y, xy + y²). At (0.5, 3):
// along x, dF = (2x, y) = (1, 3); along y, dF = (3, x + 2y) = (3, 6.5).
// The divergence is 1 + 6.5 = 7.5.
fn field_2d(p: vec2f) -> vec2f {
    return vec2f(p.x * p.x + 3.0 * p.y, p.x * p.y + p.y * p.y);
}

// F = (x² + 3y - z, xy + y² - 2z, 5x + yz + 3z). At (0.5, 2, -1):
// along x, dF = (2x, y, 5) = (1, 2, 5);
// along y, dF = (3, x + 2y, z) = (3, 4.5, -1);
// along z, dF = (-1, -2, y + 3) = (-1, -2, 5).
// The divergence is 1 + 4.5 + 5 = 10.5.
fn field_3d(p: vec3f) -> vec3f {
    return vec3f(
            p.x * p.x + 3.0 * p.y - p.z,
            p.x * p.y + p.y * p.y - 2.0 * p.z,
            5.0 * p.x + p.y * p.z + 3.0 * p.z,
        );
}

@expects(7.5)
fn test_central_divergence_2d_quadratic() -> f32 {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 0.125);
    return central_divergence_2d(
            field_2d(p - vec2f(h.x, 0.0)),
            field_2d(p + vec2f(h.x, 0.0)),
            field_2d(p - vec2f(0.0, h.y)),
            field_2d(p + vec2f(0.0, h.y)),
            h,
        );
}

@expects(10.5)
fn test_central_divergence_3d_quadratic() -> f32 {
    let p = vec3f(0.5, 2.0, -1.0);
    let h = vec3f(0.25, 0.125, 4.0);
    return central_divergence_3d(
            field_3d(p - vec3f(h.x, 0.0, 0.0)),
            field_3d(p + vec3f(h.x, 0.0, 0.0)),
            field_3d(p - vec3f(0.0, h.y, 0.0)),
            field_3d(p + vec3f(0.0, h.y, 0.0)),
            field_3d(p - vec3f(0.0, 0.0, h.z)),
            field_3d(p + vec3f(0.0, 0.0, h.z)),
            h,
        );
}
