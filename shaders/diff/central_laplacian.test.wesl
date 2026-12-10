// Generated from src/shaders/diff/central_laplacian.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_laplacian_2d, central_laplacian_3d};

// The 5- and 7-point Laplacians are exact for cubic fields, and these fields
// and sample positions are small dyadic values, so every result is exact in
// `f32`.

// f = x³ + 2y² - xy + 3, with Laplacian 6x + 4.
fn cubic_2d(p: vec2f) -> f32 {
    return p.x * p.x * p.x + 2.0 * p.y * p.y - p.x * p.y + 3.0;
}

// f = x³ + 2y² - z² + xyz + 3, with Laplacian 6x + 2.
fn cubic_3d(p: vec3f) -> f32 {
    return p.x * p.x * p.x + 2.0 * p.y * p.y - p.z * p.z + p.x * p.y * p.z + 3.0;
}

// f = 2x - 3y + z + 1024, with Laplacian 0.
fn linear_3d(p: vec3f) -> f32 {
    return 2.0 * p.x - 3.0 * p.y + p.z + 1024.0;
}

fn laplacian_3d_of_cubic(p: vec3f, h: vec3f) -> f32 {
    return central_laplacian_3d(
            cubic_3d(p),
            cubic_3d(p - vec3f(h.x, 0.0, 0.0)),
            cubic_3d(p + vec3f(h.x, 0.0, 0.0)),
            cubic_3d(p - vec3f(0.0, h.y, 0.0)),
            cubic_3d(p + vec3f(0.0, h.y, 0.0)),
            cubic_3d(p - vec3f(0.0, 0.0, h.z)),
            cubic_3d(p + vec3f(0.0, 0.0, h.z)),
            h,
        );
}

// At (0.5, 3) the Laplacian is 7.
@expects(7.0)
fn test_central_laplacian_2d_cubic() -> f32 {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 0.125);
    return central_laplacian_2d(
            cubic_2d(p),
            cubic_2d(p - vec2f(h.x, 0.0)),
            cubic_2d(p + vec2f(h.x, 0.0)),
            cubic_2d(p - vec2f(0.0, h.y)),
            cubic_2d(p + vec2f(0.0, h.y)),
            h,
        );
}

// At (0.5, 2, -1) the Laplacian is 5, and at (-1.5, 2, -1) it is -7.
@expects(vec2f(5.0, -7.0))
fn test_central_laplacian_3d_cubic() -> vec2f {
    let h = vec3f(0.25, 0.125, 4.0);
    return vec2f(
            laplacian_3d_of_cubic(vec3f(0.5, 2.0, -1.0), h),
            laplacian_3d_of_cubic(vec3f(-1.5, 2.0, -1.0), h),
        );
}

// A linear field has no curvature, whatever its offset.
@expects(0.0)
fn test_central_laplacian_3d_linear_is_zero() -> f32 {
    let p = vec3f(0.5, 2.0, -1.0);
    let h = vec3f(0.25, 0.125, 4.0);
    return central_laplacian_3d(
            linear_3d(p),
            linear_3d(p - vec3f(h.x, 0.0, 0.0)),
            linear_3d(p + vec3f(h.x, 0.0, 0.0)),
            linear_3d(p - vec3f(0.0, h.y, 0.0)),
            linear_3d(p + vec3f(0.0, h.y, 0.0)),
            linear_3d(p - vec3f(0.0, 0.0, h.z)),
            linear_3d(p + vec3f(0.0, 0.0, h.z)),
            h,
        );
}
