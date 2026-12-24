// Generated from src/shaders/sdf/gradient_torus.test.wesl.j2. Do not edit.
// Check torus distances and gradients against hand calculations, dual numbers
// and central differences.
//
// In each hand calculation, the point's offset from the tube's centre circle
// has a radial part, `length(point.xz) - major_radius`, and a vertical part,
// `point.y`. The distance is the offset's length minus the tube's radius.
// Dividing the offset by its length gives the gradient's radial and vertical
// parts, and the radial part points along `point.xz`. Right triangles with
// integer sides keep these simple.
//
// Values are at most 7, where one `f32` step is about 4.8e-7. An absolute
// tolerance of 4e-6 allows about eight such steps.
import nibe_gpu::math::dual::{dual_constant_3d, dual_hypot_3d, dual_point_3d};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::sdf::gradient::sdf_torus_grad;
import nibe_gpu::sdf::primitives::sdf_torus;

const tolerance = 0.000004;

// Central differences are off by about step² / 6 times the third derivative.
// The points are at least 0.5 from the axis and from the tube's centre circle,
// where that derivative is at most about 10, giving an error below 5e-4.
// Rounding adds about 1e-7 / step, or 7e-6.
const difference_step = 0.015625;
const difference_tolerance = 0.001;

// Outside, `point.xz` is (3, 4) with length 5, so the offset from the ring of
// radius 2 is (3, 4). Its length of 5 gives a distance of 4.5 and the radial
// part 0.6 points along (0.6, 0.8). Mirroring the point mirrors the gradient.
@expects(vec2<bool>(true))
fn test_sdf_torus_grad_outside() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(3.0, 4.0, 4.0), 2.0, 0.5),
                vec4f(4.5, 0.36, 0.8, 0.48),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(-3.0, -4.0, 4.0), 2.0, 0.5),
                vec4f(4.5, -0.36, -0.8, 0.48),
                tolerance,
            ),
        );
}

// In the hole, one unit from the axis, the offset is (-1, 0) and the gradient
// points towards the axis. Inside the tube, the offset is (0.2, -0.15) with
// length 0.25.
@expects(vec2<bool>(true))
fn test_sdf_torus_grad_hole_and_inside() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(-0.6, 0.0, 0.8), 2.0, 0.5),
                vec4f(0.5, 0.6, 0.0, -0.8),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(0.0, -0.15, -2.2), 2.0, 0.5),
                vec4f(-0.25, 0.0, -0.6, -0.8),
                tolerance,
            ),
        );
}

// On the axis the offset from a ring of radius 3 is (-3, ±4) with length 5.
// The sideways parts are zero, which leaves ±4/5 along y. At the origin
// nothing is left.
@expects(vec3<bool>(true))
fn test_sdf_torus_grad_on_axis() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(0.0, 4.0, 0.0), 3.0, 1.0),
                vec4f(4.0, 0.0, 0.8, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(0.0, -4.0, 0.0), 3.0, 1.0),
                vec4f(4.0, 0.0, -0.8, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(0.0), 3.0, 1.0),
                vec4f(2.0, 0.0, 0.0, 0.0),
                tolerance,
            ),
        );
}

// A ring radius of 2^-48. Points on the ring are far enough from the axis to
// have a sideways direction. A length this small that is wrong by a few ULP is
// off by less than 2^-68, so the offset from the ring is still below the cutoff
// of 2^-51 on GPUs whose `length` is not exact.
const tiny_ring = 3.552713678800501e-15;

// On the tube's centre circle the gradient is exactly zero.
@expects(vec2<bool>(true))
fn test_sdf_torus_grad_on_circle() -> vec2<bool> {
    let along_x = sdf_torus_grad(vec3f(tiny_ring, 0.0, 0.0), tiny_ring, 0.5);
    let along_z = sdf_torus_grad(vec3f(0.0, 0.0, -tiny_ring), tiny_ring, 0.5);
    return vec2(
            all(along_x == vec4f(-0.5, 0.0, 0.0, 0.0)),
            all(along_z == vec4f(-0.5, 0.0, 0.0, 0.0)),
        );
}

// The cutoff is 2^-51. Next to the circle, a height of 2^-52 gives a zero
// gradient and 2^-50 gives a unit one. Next to the axis, 2^-52 leaves only the
// part along y, and 2^-50 also gives the part towards the axis.
@expects(vec4<bool>(true))
fn test_sdf_torus_grad_cutoffs() -> vec4<bool> {
    let below = 2.220446049250313e-16;
    let above = 8.881784197001252e-16;
    return vec4(
            all(
                sdf_torus_grad(vec3f(tiny_ring, below, 0.0), tiny_ring, 0.5)
                == vec4f(-0.5, 0.0, 0.0, 0.0),
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(tiny_ring, above, 0.0), tiny_ring, 0.5),
                vec4f(-0.5, 0.0, 1.0, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(below, 4.0, 0.0), 3.0, 1.0),
                vec4f(4.0, 0.0, 0.8, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(above, 4.0, 0.0), 3.0, 1.0),
                vec4f(4.0, -0.6, 0.8, 0.0),
                tolerance,
            ),
        );
}

// A zero major radius gives a sphere: (2, 3, 6) has length 7. On the axis the
// gradient then has unit length.
@expects(vec2<bool>(true))
fn test_sdf_torus_grad_zero_major_radius() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(2.0, 3.0, 6.0), 0.0, 1.0),
                vec4f(6.0, 2.0 / 7.0, 3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(vec3f(0.0, -2.0, 0.0), 0.0, 1.0),
                vec4f(1.0, 0.0, -1.0, 0.0),
                tolerance,
            ),
        );
}

// A tube thicker than the ring overlaps itself. Half a unit from the axis, the
// offset from the ring of radius 1 is (-0.5, 0) and the distance is 0.5 - 2.
@expects(true)
fn test_sdf_torus_grad_thick_tube() -> bool {
    return approx_eq_abs_vec4f(
            sdf_torus_grad(vec3f(0.5, 0.0, 0.0), 1.0, 2.0),
            vec4f(-1.5, -1.0, 0.0, 0.0),
            tolerance,
        );
}

// How far `point - distance * gradient` lands from the surface.
fn torus_miss(point: vec3f, major_radius: f32, minor_radius: f32) -> f32 {
    let sample = sdf_torus_grad(point, major_radius, minor_radius);
    return sdf_torus(point - sample.x * sample.yzw, major_radius, minor_radius);
}

// Moving back along the gradient by the distance lands on the surface, from
// outside, from the hole and from inside the tube.
@expects(vec3<bool>(true))
fn test_sdf_torus_grad_reaches_surface() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(torus_miss(vec3f(1.7, 0.9, -1.4), 1.5, 0.4), 0.0, tolerance),
            approx_eq_abs_f32(torus_miss(vec3f(-0.4, -0.3, 0.5), 1.5, 0.4), 0.0, tolerance),
            approx_eq_abs_f32(torus_miss(vec3f(-1.3, 0.2, 0.8), 1.5, 0.4), 0.0, tolerance),
        );
}

// The same distance written with dual numbers.
fn dual_torus(point: vec3f, major_radius: f32, minor_radius: f32) -> vec4f {
    let p = dual_point_3d(point);
    let from_ring = dual_hypot_3d(p[0], p[2]) - dual_constant_3d(major_radius);
    return dual_hypot_3d(from_ring, p[1]) - dual_constant_3d(minor_radius);
}

// Outside, in the hole, inside the tube, and on the axis.
@expects(vec4<bool>(true))
fn test_sdf_torus_grad_matches_dual() -> vec4<bool> {
    let outside = vec3f(1.7, 0.9, -1.4);
    let hole = vec3f(-0.4, -0.3, 0.5);
    let inside = vec3f(-1.3, 0.2, 0.8);
    let axis = vec3f(0.0, 0.7, 0.0);
    return vec4(
            approx_eq_abs_vec4f(
                sdf_torus_grad(outside, 1.5, 0.4),
                dual_torus(outside, 1.5, 0.4),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(hole, 1.5, 0.4),
                dual_torus(hole, 1.5, 0.4),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(inside, 1.5, 0.4),
                dual_torus(inside, 1.5, 0.4),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_torus_grad(axis, 1.5, 0.4),
                dual_torus(axis, 1.5, 0.4),
                tolerance,
            ),
        );
}

fn torus_difference(p: vec3f, major_radius: f32, minor_radius: f32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = difference_step;
        g[k] = sdf_torus(p + e, major_radius, minor_radius)
            - sdf_torus(p + -e, major_radius, minor_radius);
    }
    return g / (2.0 * difference_step);
}

@expects(true)
fn test_sdf_torus_grad_matches_differences_outside() -> bool {
    let p = vec3f(1.7, 0.9, -1.4);
    return approx_eq_abs_vec3f(
            sdf_torus_grad(p, 1.5, 0.4).yzw,
            torus_difference(p, 1.5, 0.4),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_torus_grad_matches_differences_hole() -> bool {
    let p = vec3f(-0.4, -0.3, 0.5);
    return approx_eq_abs_vec3f(
            sdf_torus_grad(p, 1.5, 0.4).yzw,
            torus_difference(p, 1.5, 0.4),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_torus_grad_matches_differences_inside() -> bool {
    let p = vec3f(-1.3, 0.5, 1.6);
    return approx_eq_abs_vec3f(
            sdf_torus_grad(p, 1.5, 1.2).yzw,
            torus_difference(p, 1.5, 1.2),
            difference_tolerance,
        );
}
