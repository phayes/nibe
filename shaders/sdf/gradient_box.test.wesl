// Generated from src/shaders/sdf/gradient_box.test.wesl.j2. Do not edit.
// Check sharp box distances and gradients against hand calculations, dual
// numbers and central differences. Most tests use half extents (2, 1) in 2D and
// (2, 1, 1.5) in 3D.
//
// Values are at most 7, where one `f32` step is about 4.8e-7. An absolute
// tolerance of 4e-6 allows about eight such steps. Face normals are chosen
// directly, so tests expect them exactly.
import nibe_gpu::math::dual::{
    dual_abs_2d,
    dual_abs_3d,
    dual_constant_2d,
    dual_constant_3d,
    dual_hypot_2d,
    dual_length_3d,
    dual_max_2d,
    dual_max_3d,
    dual_min_2d,
    dual_min_3d,
    dual_point_2d,
    dual_point_3d
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::sdf::gradient::{sdf_box_grad_2d, sdf_box_grad_3d};
import nibe_gpu::sdf::primitives::{sdf_box_2d, sdf_box_3d};

const tolerance = 0.000004;

// Central differences are off by about step² / 6 times the third derivative.
// The points are at least 0.1 from every crease and 0.5 from every edge or
// corner they are nearest to, where that derivative is at most about 10, giving
// an error below 5e-4. Rounding adds about 1e-7 / step, or 7e-6.
const difference_step = 0.015625;
const difference_tolerance = 0.001;

// Beyond the x face, beyond the negative y face, and beyond two corners by
// (3, 4) and (-3, -4).
@expects(vec4<bool>(true))
fn test_sdf_box_grad_outside_2d() -> vec4<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec4(
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(vec2f(3.0, 0.2), half_extents),
                vec3f(1.0, 1.0, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(vec2f(1.9, -1.25), half_extents),
                vec3f(0.25, 0.0, -1.0),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(vec2f(5.0, 5.0), half_extents),
                vec3f(5.0, 0.6, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(vec2f(-5.0, -5.0), half_extents),
                vec3f(5.0, -0.6, -0.8),
                tolerance,
            ),
        );
}

// Beyond the negative z face, beyond an edge by (3, 0, 4), and beyond a corner
// by (-2, 3, -6), which has length 7.
@expects(vec3<bool>(true))
fn test_sdf_box_grad_outside_3d() -> vec3<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    return vec3(
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(vec3f(0.5, -0.5, -2.0), half_extents),
                vec4f(0.5, 0.0, 0.0, -1.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(vec3f(5.0, -0.5, 5.5), half_extents),
                vec4f(5.0, 0.6, 0.0, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(vec3f(-4.0, 4.0, -7.5), half_extents),
                vec4f(7.0, -2.0 / 7.0, 3.0 / 7.0, -6.0 / 7.0),
                tolerance,
            ),
        );
}

// Inside, nearest the negative x face at depth 0.5, and nearest the y face at
// depth 0.25. All inputs are exact in `f32`.
@expects(vec2<bool>(true))
fn test_sdf_box_grad_inside_2d() -> vec2<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec2(
            all(sdf_box_grad_2d(vec2f(-1.5, 0.25), half_extents) == vec3f(-0.5, -1.0, 0.0)),
            all(sdf_box_grad_2d(vec2f(-1.0, 0.75), half_extents) == vec3f(-0.25, 0.0, 1.0)),
        );
}

// Inside, nearest each axis's face in turn, with depths 0.5, 0.25 and 0.125.
@expects(vec3<bool>(true))
fn test_sdf_box_grad_inside_3d() -> vec3<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    return vec3(
            all(
                sdf_box_grad_3d(vec3f(1.5, 0.25, -0.5), half_extents) == vec4f(-0.5, 1.0, 0.0, 0.0),
            ),
            all(
                sdf_box_grad_3d(vec3f(1.5, -0.75, 0.5), half_extents)
                == vec4f(-0.25, 0.0, -1.0, 0.0),
            ),
            all(
                sdf_box_grad_3d(vec3f(-1.5, 0.25, -1.375), half_extents)
                == vec4f(-0.125, 0.0, 0.0, -1.0),
            ),
        );
}

// Equally near faces: at the centre the two y faces are, and the positive one
// wins. On the diagonal at (-1.5, 0.5), the x face wins over the y face.
@expects(vec2<bool>(true))
fn test_sdf_box_grad_ties_2d() -> vec2<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec2(
            all(sdf_box_grad_2d(vec2f(0.0), half_extents) == vec3f(-1.0, 0.0, 1.0)),
            all(sdf_box_grad_2d(vec2f(-1.5, 0.5), half_extents) == vec3f(-0.5, -1.0, 0.0)),
        );
}

// Ties between x and y, x and z, y and z, and all three.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_ties_3d() -> vec4<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    return vec4(
            all(
                sdf_box_grad_3d(vec3f(-1.5, 0.5, 0.0), half_extents) == vec4f(-0.5, -1.0, 0.0, 0.0),
            ),
            all(sdf_box_grad_3d(vec3f(1.5, 0.0, -1.0), half_extents) == vec4f(-0.5, 1.0, 0.0, 0.0)),
            all(
                sdf_box_grad_3d(vec3f(0.0, -0.5, 1.0), half_extents) == vec4f(-0.5, 0.0, -1.0, 0.0),
            ),
            all(
                sdf_box_grad_3d(vec3f(-1.5, 0.5, 1.0), half_extents) == vec4f(-0.5, -1.0, 0.0, 0.0),
            ),
        );
}

// On the surface: on a face the gradient is its normal. At a corner, x wins.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_on_surface() -> vec4<bool> {
    let half2 = vec2f(2.0, 1.0);
    let half3 = vec3f(2.0, 1.0, 1.5);
    return vec4(
            all(sdf_box_grad_2d(vec2f(0.5, -1.0), half2) == vec3f(0.0, 0.0, -1.0)),
            all(sdf_box_grad_2d(vec2f(-2.0, 1.0), half2) == vec3f(0.0, -1.0, 0.0)),
            all(sdf_box_grad_3d(vec3f(0.5, 0.5, 1.5), half3) == vec4f(0.0, 0.0, 0.0, 1.0)),
            all(sdf_box_grad_3d(vec3f(2.0, -1.0, 1.5), half3) == vec4f(0.0, 1.0, 0.0, 0.0)),
        );
}

// A zero half extent makes the box flat. On it, the positive side's normal is
// used. Off it, the gradient points away from it on either side.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_flat() -> vec4<bool> {
    let half2 = vec2f(2.0, 0.0);
    let half3 = vec3f(2.0, 1.0, 0.0);
    return vec4(
            all(sdf_box_grad_2d(vec2f(0.5, 0.0), half2) == vec3f(0.0, 0.0, 1.0)),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(vec2f(0.5, -0.25), half2),
                vec3f(0.25, 0.0, -1.0),
                tolerance,
            ),
            all(sdf_box_grad_3d(vec3f(0.5, 0.25, 0.0), half3) == vec4f(0.0, 0.0, 0.0, 1.0)),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(vec3f(5.0, 0.25, -4.0), half3),
                vec4f(5.0, 0.6, 0.0, -0.8),
                tolerance,
            ),
        );
}

// The cutoff is 2^-51. Beyond the corner of a box of zero size by 2^-53 times
// (3, 4), a length of 5 × 2^-53, the direction is still used. A quarter as
// far, the result is the normal of the nearest face, which is the y face.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_cutoff() -> vec4<bool> {
    let above = 1.1102230246251565e-16 * vec3f(3.0, -4.0, 0.0);
    let below = 0.25 * above;
    return vec4(
            all(sdf_box_grad_2d(below.xy, vec2f(0.0)).yz == vec2f(0.0, -1.0)),
            approx_eq_abs_vec2f(
                sdf_box_grad_2d(above.xy, vec2f(0.0)).yz,
                vec2f(0.6, -0.8),
                tolerance,
            ),
            all(sdf_box_grad_3d(below, vec3f(0.0)).yzw == vec3f(0.0, -1.0, 0.0)),
            approx_eq_abs_vec3f(
                sdf_box_grad_3d(above, vec3f(0.0)).yzw,
                vec3f(0.6, -0.8, 0.0),
                tolerance,
            ),
        );
}

// How far `point - distance * gradient` lands from the surface.
fn box_miss_2d(point: vec2f, half_extents: vec2f) -> f32 {
    let sample = sdf_box_grad_2d(point, half_extents);
    return sdf_box_2d(point - sample.x * sample.yz, half_extents);
}

fn box_miss_3d(point: vec3f, half_extents: vec3f) -> f32 {
    let sample = sdf_box_grad_3d(point, half_extents);
    return sdf_box_3d(point - sample.x * sample.yzw, half_extents);
}

// Moving back along the gradient by the distance lands on the surface, from
// beyond a corner and from inside.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_reaches_surface() -> vec4<bool> {
    let half2 = vec2f(2.0, 1.0);
    let half3 = vec3f(2.0, 1.0, 1.5);
    return vec4(
            approx_eq_abs_f32(box_miss_2d(vec2f(-2.9, 1.4), half2), 0.0, tolerance),
            approx_eq_abs_f32(box_miss_2d(vec2f(1.6, 0.3), half2), 0.0, tolerance),
            approx_eq_abs_f32(box_miss_3d(vec3f(-2.9, 1.4, -1.8), half3), 0.0, tolerance),
            approx_eq_abs_f32(box_miss_3d(vec3f(1.6, 0.3, -1.2), half3), 0.0, tolerance),
        );
}

// The same distances written with dual numbers.
fn dual_box_2d(point: vec2f, half_extents: vec2f) -> vec3f {
    let p = dual_point_2d(point);
    let zero = dual_constant_2d(0.0);
    let gap_x = dual_abs_2d(p[0]) - dual_constant_2d(half_extents.x);
    let gap_y = dual_abs_2d(p[1]) - dual_constant_2d(half_extents.y);
    let outside = dual_hypot_2d(dual_max_2d(gap_x, zero), dual_max_2d(gap_y, zero));
    return outside + dual_min_2d(dual_max_2d(gap_x, gap_y), zero);
}

fn dual_box_3d(point: vec3f, half_extents: vec3f) -> vec4f {
    let p = dual_point_3d(point);
    let zero = dual_constant_3d(0.0);
    let gap_x = dual_abs_3d(p[0]) - dual_constant_3d(half_extents.x);
    let gap_y = dual_abs_3d(p[1]) - dual_constant_3d(half_extents.y);
    let gap_z = dual_abs_3d(p[2]) - dual_constant_3d(half_extents.z);
    let outside = dual_length_3d(
            mat3x4f(dual_max_3d(gap_x, zero), dual_max_3d(gap_y, zero), dual_max_3d(gap_z, zero)),
        );
    return outside + dual_min_3d(dual_max_3d(dual_max_3d(gap_x, gap_y), gap_z), zero);
}

// Beyond a face, beyond a corner, inside, and at a tie inside.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_matches_dual_2d() -> vec4<bool> {
    let half_extents = vec2f(2.0, 1.0);
    let face = vec2f(0.3, -1.7);
    let corner = vec2f(-2.9, 1.4);
    let inside = vec2f(1.6, 0.3);
    let tie = vec2f(1.5, -0.5);
    return vec4(
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(face, half_extents),
                dual_box_2d(face, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(corner, half_extents),
                dual_box_2d(corner, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(inside, half_extents),
                dual_box_2d(inside, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_box_grad_2d(tie, half_extents),
                dual_box_2d(tie, half_extents),
                tolerance,
            ),
        );
}

// Beyond an edge, beyond a corner, inside, and at a tie inside.
@expects(vec4<bool>(true))
fn test_sdf_box_grad_matches_dual_3d() -> vec4<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    let edge = vec3f(0.3, -1.7, 2.1);
    let corner = vec3f(-2.9, 1.4, -1.8);
    let inside = vec3f(1.6, 0.3, -1.2);
    let tie = vec3f(0.5, -0.5, 1.0);
    return vec4(
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(edge, half_extents),
                dual_box_3d(edge, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(corner, half_extents),
                dual_box_3d(corner, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(inside, half_extents),
                dual_box_3d(inside, half_extents),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_box_grad_3d(tie, half_extents),
                dual_box_3d(tie, half_extents),
                tolerance,
            ),
        );
}

fn box_difference_2d(p: vec2f) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = difference_step;
        g[k] = sdf_box_2d(p + e, vec2f(2.0, 1.0)) - sdf_box_2d(p + -e, vec2f(2.0, 1.0));
    }
    return g / (2.0 * difference_step);
}

fn box_difference_3d(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = difference_step;
        g[k] = sdf_box_3d(p + e, vec3f(2.0, 1.0, 1.5)) - sdf_box_3d(p + -e, vec3f(2.0, 1.0, 1.5));
    }
    return g / (2.0 * difference_step);
}

@expects(true)
fn test_sdf_box_grad_matches_differences_face_2d() -> bool {
    let p = vec2f(0.3, -1.7);
    return approx_eq_abs_vec2f(
            sdf_box_grad_2d(p, vec2f(2.0, 1.0)).yz,
            box_difference_2d(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_box_grad_matches_differences_corner_2d() -> bool {
    let p = vec2f(-2.9, 1.4);
    return approx_eq_abs_vec2f(
            sdf_box_grad_2d(p, vec2f(2.0, 1.0)).yz,
            box_difference_2d(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_box_grad_matches_differences_inside_2d() -> bool {
    let p = vec2f(1.6, 0.3);
    return approx_eq_abs_vec2f(
            sdf_box_grad_2d(p, vec2f(2.0, 1.0)).yz,
            box_difference_2d(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_box_grad_matches_differences_edge_3d() -> bool {
    let p = vec3f(0.3, -1.7, 2.1);
    return approx_eq_abs_vec3f(
            sdf_box_grad_3d(p, vec3f(2.0, 1.0, 1.5)).yzw,
            box_difference_3d(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_box_grad_matches_differences_corner_3d() -> bool {
    let p = vec3f(-2.9, 1.4, -1.8);
    return approx_eq_abs_vec3f(
            sdf_box_grad_3d(p, vec3f(2.0, 1.0, 1.5)).yzw,
            box_difference_3d(p),
            difference_tolerance,
        );
}

@expects(true)
fn test_sdf_box_grad_matches_differences_inside_3d() -> bool {
    let p = vec3f(1.6, 0.3, -1.3);
    return approx_eq_abs_vec3f(
            sdf_box_grad_3d(p, vec3f(2.0, 1.0, 1.5)).yzw,
            box_difference_3d(p),
            difference_tolerance,
        );
}
