// Generated from src/shaders/diff/central_curl.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_curl_2d, central_curl_3d};

// Central differences are exact for quadratic fields, and these fields and
// sample positions are small dyadic values, so every result is exact in `f32`.
// No spacing is 0.5, where `2 * spacing` would be 1 and hide a missing
// division.

// F = (xy + y², x² - 2y), with curl 2x - (x + 2y) = x - 2y.
fn field_2d(p: vec2f) -> vec2f {
    return vec2f(p.x * p.y + p.y * p.y, p.x * p.x - 2.0 * p.y);
}

// F = (y² + 2z, 3xz, x² - y), with curl (-1 - 3x, 2 - 2x, 3z - 2y).
fn field_3d(p: vec3f) -> vec3f {
    return vec3f(p.y * p.y + 2.0 * p.z, 3.0 * p.x * p.z, p.x * p.x - p.y);
}

// F = gradient of x²y + yz² = (2xy, x² + z², 2yz), whose curl is zero.
fn gradient_field_3d(p: vec3f) -> vec3f {
    return vec3f(2.0 * p.x * p.y, p.x * p.x + p.z * p.z, 2.0 * p.y * p.z);
}

fn curl_3d_at(p: vec3f, h: vec3f, use_gradient_field: bool) -> vec3f {
    var s: array<vec3f, 6>;
    let offsets = array<vec3f, 6>(
            vec3f(-h.x, 0.0, 0.0),
            vec3f(h.x, 0.0, 0.0),
            vec3f(0.0, -h.y, 0.0),
            vec3f(0.0, h.y, 0.0),
            vec3f(0.0, 0.0, -h.z),
            vec3f(0.0, 0.0, h.z),
        );
    for(var i = 0u; i < 6u; i++) {
        if use_gradient_field {
            s[i] = gradient_field_3d(p + offsets[i]);
        } else {
            s[i] = field_3d(p + offsets[i]);
        }
    }
    return central_curl_3d(s[0], s[1], s[2], s[3], s[4], s[5], h);
}

// At (0.5, 3) the curl is -5.5.
@expects(-5.5)
fn test_central_curl_2d_quadratic() -> f32 {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 0.125);
    return central_curl_2d(
            field_2d(p - vec2f(h.x, 0.0)),
            field_2d(p + vec2f(h.x, 0.0)),
            field_2d(p - vec2f(0.0, h.y)),
            field_2d(p + vec2f(0.0, h.y)),
            h,
        );
}

// The field (-y, x) turns counter-clockwise with curl 2 everywhere. These are
// its samples around (1, 1).
@expects(2.0)
fn test_central_curl_2d_counter_clockwise_is_positive() -> f32 {
    let h = vec2f(0.25, 0.125);
    return central_curl_2d(
            vec2f(-1.0, 0.75),
            vec2f(-1.0, 1.25),
            vec2f(-0.875, 1.0),
            vec2f(-1.125, 1.0),
            h,
        );
}

// At (0.5, 2, -1) the curl is (-2.5, 1, -7).
@expects(vec3f(-2.5, 1.0, -7.0))
fn test_central_curl_3d_quadratic() -> vec3f {
    return curl_3d_at(vec3f(0.5, 2.0, -1.0), vec3f(0.25, 0.125, 4.0), false);
}

// The curl of a gradient is zero.
@expects(vec3f(0.0))
fn test_central_curl_3d_gradient_field_is_zero() -> vec3f {
    return curl_3d_at(vec3f(0.5, 2.0, -1.0), vec3f(0.25, 0.125, 4.0), true);
}
