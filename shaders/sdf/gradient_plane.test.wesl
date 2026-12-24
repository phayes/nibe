// Generated from src/shaders/sdf/gradient_plane.test.wesl.j2. Do not edit.
// Check line and plane distances against hand calculations, and their gradients
// against dual numbers and central differences.
//
// Values are at most 14, where one `f32` step is about 9.5e-7. An absolute
// tolerance of 4e-6 allows a few such steps for the dot product.
import nibe_gpu::math::dual::{dual_constant_2d, dual_constant_3d, dual_point_2d, dual_point_3d};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::sdf::gradient::{sdf_line_grad, sdf_plane_grad};
import nibe_gpu::sdf::primitives::{sdf_line, sdf_plane};

const tolerance = 0.000004;

// The distance is linear, so central differences have no truncation error.
// Rounding adds about 1e-6 / step, or 6.4e-5.
const difference_step = 0.015625;
const difference_tolerance = 0.0002;

// With normal (0.6, 0.8) and offset -2, the point (5, 5) is at 3 + 4 - 2 = 5,
// the origin is at -2, and (2, 1) is on the line, at 1.2 + 0.8 - 2 = 0.
@expects(vec3<bool>(true))
fn test_sdf_line_grad() -> vec3<bool> {
    let normal = vec2f(0.6, 0.8);
    return vec3(
            approx_eq_abs_vec3f(
                sdf_line_grad(vec2f(5.0, 5.0), normal, -2.0),
                vec3f(5.0, 0.6, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_line_grad(vec2f(0.0), normal, -2.0),
                vec3f(-2.0, 0.6, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_line_grad(vec2f(2.0, 1.0), normal, -2.0),
                vec3f(0.0, 0.6, 0.8),
                tolerance,
            ),
        );
}

// With normal (2, -3, 6) / 7 and offset 3, the point (7, -7, 7) is at
// 2 + 3 + 6 + 3 = 14, the point (-7, 7, 0) is at -2 - 3 + 3 = -2, and
// (0, 7, 0) is on the plane, at -3 + 3 = 0.
@expects(vec3<bool>(true))
fn test_sdf_plane_grad() -> vec3<bool> {
    let normal = vec3f(2.0, -3.0, 6.0) / 7.0;
    return vec3(
            approx_eq_abs_vec4f(
                sdf_plane_grad(vec3f(7.0, -7.0, 7.0), normal, 3.0),
                vec4f(14.0, 2.0 / 7.0, -3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_plane_grad(vec3f(-7.0, 7.0, 0.0), normal, 3.0),
                vec4f(-2.0, 2.0 / 7.0, -3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_plane_grad(vec3f(0.0, 7.0, 0.0), normal, 3.0),
                vec4f(0.0, 2.0 / 7.0, -3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
        );
}

// A dual number for the distance to a line: `dot(point, normal) + offset`.
fn dual_line(point: vec2f, normal: vec2f, offset: f32) -> vec3f {
    let p = dual_point_2d(point);
    return normal.x * p[0] + normal.y * p[1] + dual_constant_2d(offset);
}

// A dual number for the distance to a plane.
fn dual_plane(point: vec3f, normal: vec3f, offset: f32) -> vec4f {
    let p = dual_point_3d(point);
    return normal.x * p[0] + normal.y * p[1] + normal.z * p[2] + dual_constant_3d(offset);
}

@expects(vec2<bool>(true))
fn test_sdf_plane_grad_matches_dual() -> vec2<bool> {
    let point = vec3f(0.7, -1.3, 0.4);
    let line_normal = vec2f(-0.8, 0.6);
    let plane_normal = vec3f(-0.48, 0.6, 0.64);
    return vec2(
            approx_eq_abs_vec3f(
                sdf_line_grad(point.xy, line_normal, 0.5),
                dual_line(point.xy, line_normal, 0.5),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_plane_grad(point, plane_normal, 0.5),
                dual_plane(point, plane_normal, 0.5),
                tolerance,
            ),
        );
}

fn line_difference(p: vec2f) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = difference_step;
        g[k] = sdf_line(p + e, vec2f(-0.8, 0.6), 0.5) - sdf_line(p + -e, vec2f(-0.8, 0.6), 0.5);
    }
    return g / (2.0 * difference_step);
}

fn plane_difference(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = difference_step;
        g[k] = sdf_plane(p + e, vec3f(-0.48, 0.6, 0.64), 0.5)
            - sdf_plane(p + -e, vec3f(-0.48, 0.6, 0.64), 0.5);
    }
    return g / (2.0 * difference_step);
}

@expects(true)
fn test_sdf_line_grad_matches_differences() -> bool {
    let p = vec2f(0.7, -1.3);
    return approx_eq_abs_vec2f(
            sdf_line_grad(p, vec2f(-0.8, 0.6), 0.5).yz,
            line_difference(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_plane_grad_matches_differences() -> bool {
    let p = vec3f(0.7, -1.3, 0.4);
    return approx_eq_abs_vec3f(
            sdf_plane_grad(p, vec3f(-0.48, 0.6, 0.64), 0.5).yzw,
            plane_difference(p),
            difference_tolerance,
        );
}
