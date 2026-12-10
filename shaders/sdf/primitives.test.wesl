// Generated from src/shaders/sdf/primitives.test.wesl.j2. Do not edit.
// Check distances against hand-calculated values, using right triangles with
// simple side lengths where needed. The absolute tolerance of 1e-5 allows
// for floating-point rounding at the coordinate sizes used here.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::math::consts::{pi, tau};
import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;
import nibe_gpu::sdf::primitives::{
    sdf_box_frame_vec3f,
    sdf_box_vec2f,
    sdf_box_vec3f,
    sdf_capped_cone_vec3f,
    sdf_capped_cylinder_vec3f,
    sdf_capped_torus_vec3f,
    sdf_capsule_vec2f,
    sdf_capsule_vec3f,
    sdf_circle_vec2f,
    sdf_ellipsoid_vec3f,
    sdf_equilateral_triangle_vec2f,
    sdf_gyroid_vec3f,
    sdf_hexagon_vec2f,
    sdf_hexagonal_prism_vec3f,
    sdf_infinite_cylinder_vec3f,
    sdf_line_vec2f,
    sdf_octahedron_vec3f,
    sdf_oriented_box_vec2f,
    sdf_oriented_cylinder_vec3f,
    sdf_plane_vec3f,
    sdf_rhombus_vec2f,
    sdf_round_cone_vec2f,
    sdf_round_cone_vec3f,
    sdf_rounded_box_corners_vec2f,
    sdf_rounded_box_vec2f,
    sdf_rounded_box_vec3f,
    sdf_rounded_cylinder_vec3f,
    sdf_sphere_vec3f,
    sdf_square_pyramid_vec3f,
    sdf_torus_vec3f,
    sdf_triangular_prism_vec3f
};

const tolerance = 0.00001;

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

// Returns whether each component of `result` is within `tolerance` of the
// matching component of `expected`. A NaN never matches, so degenerate
// parameters that divide by zero fail.
fn near_each(result: vec4f, expected: vec4f) -> vec4<bool> {
    return vec4(
            near(result.x, expected.x, tolerance),
            near(result.y, expected.y, tolerance),
            near(result.z, expected.z, tolerance),
            near(result.w, expected.w, tolerance),
        );
}

// Circle and sphere distances, including negative-radius behaviour.

// Check a circle from outside, at its centre, and on its boundary, then
// check the positive result for a negative radius.
@expects(vec4<bool>(true))
fn test_sdf_circle_vec2f() -> vec4<bool> {
    let result = vec4f(
            sdf_circle_vec2f(vec2f(3.0, 4.0), 2.0),
            sdf_circle_vec2f(vec2f(0.0, 0.0), 2.0),
            sdf_circle_vec2f(vec2f(0.0, -2.0), 2.0),
            sdf_circle_vec2f(vec2f(3.0, 4.0), -1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, -2.0, 0.0, 6.0), tolerance, 0.0);
}

// Check a sphere from outside, inside, and on its surface, then check the
// positive result for a negative radius.
@expects(vec4<bool>(true))
fn test_sdf_sphere_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_sphere_vec3f(vec3f(2.0, 3.0, 6.0), 1.0),
            sdf_sphere_vec3f(vec3f(0.0, 0.0, 0.5), 1.0),
            sdf_sphere_vec3f(vec3f(0.0, 1.0, 0.0), 1.0),
            sdf_sphere_vec3f(vec3f(2.0, 3.0, 6.0), -2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(6.0, -0.5, 0.0, 9.0), tolerance, 0.0);
}

// Axis-aligned boxes, including a flat box.

// For a box of full size (4, 2), check distances beyond a face and a corner,
// inside near a y face, and exactly on a face. The corner uses negative coordinates.
@expects(vec4<bool>(true))
fn test_sdf_box_vec2f() -> vec4<bool> {
    let half_extents = vec2f(2.0, 1.0);
    let result = vec4f(
            sdf_box_vec2f(vec2f(5.0, 0.5), half_extents),
            sdf_box_vec2f(vec2f(-5.0, -5.0), half_extents),
            sdf_box_vec2f(vec2f(0.5, 0.25), half_extents),
            sdf_box_vec2f(vec2f(2.0, 0.3), half_extents),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 5.0, -0.75, 0.0), tolerance, 0.0);
}

// For a box of full size (2, 4, 6), check distances beyond a face, an edge,
// and a corner, then inside near an x face.
@expects(vec4<bool>(true))
fn test_sdf_box_vec3f() -> vec4<bool> {
    let half_extents = vec3f(1.0, 2.0, 3.0);
    let result = vec4f(
            sdf_box_vec3f(vec3f(0.0, 0.0, -7.0), half_extents),
            sdf_box_vec3f(vec3f(4.0, 6.0, 0.0), half_extents),
            sdf_box_vec3f(vec3f(-3.0, 5.0, -9.0), half_extents),
            sdf_box_vec3f(vec3f(0.5, -1.0, 1.0), half_extents),
        );
    return approx_eq_each_vec4f(result, vec4f(4.0, 5.0, 7.0, -0.5), tolerance, 0.0);
}

// A box with zero z extent is a flat square: check zero distance on the
// square and positive distance below it.
@expects(vec2<bool>(true))
fn test_sdf_box_vec3f_flat() -> vec2<bool> {
    let half_extents = vec3f(1.0, 1.0, 0.0);
    return vec2(
            sdf_box_vec3f(vec3f(0.0, 0.0, 0.0), half_extents) == 0.0,
            abs(sdf_box_vec3f(vec3f(0.5, 0.0, -2.0), half_extents) - 2.0) <= tolerance,
        );
}

// Rounded boxes retain their outer dimensions while their corners change shape.
// The first lane of each test would be 1 less if the rounding grew the box,
// and the second lane differs from the plain box's distance.

// For a rounded box of full size (6, 4) and radius 1, check a face, an
// outside corner, the centre, and a point on the rounded boundary.
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_vec2f() -> vec4<bool> {
    let half_extents = vec2f(3.0, 2.0);
    let result = vec4f(
            sdf_rounded_box_vec2f(vec2f(5.0, 0.0), half_extents, 1.0),
            sdf_rounded_box_vec2f(vec2f(5.0, 5.0), half_extents, 1.0),
            sdf_rounded_box_vec2f(vec2f(0.0, 0.0), half_extents, 1.0),
            sdf_rounded_box_vec2f(vec2f(2.6, 1.8), half_extents, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 4.0, -2.0, 0.0), tolerance, 0.0);
}

// For a rounded box of full size (6, 4, 8) and radius 1, check beyond a
// face and a corner, on a rounded edge, and inside near a y face.
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_vec3f() -> vec4<bool> {
    let half_extents = vec3f(3.0, 2.0, 4.0);
    let result = vec4f(
            sdf_rounded_box_vec3f(vec3f(0.0, 0.0, 6.0), half_extents, 1.0),
            sdf_rounded_box_vec3f(vec3f(3.0, 3.0, 5.0), half_extents, 1.0),
            sdf_rounded_box_vec3f(vec3f(2.6, 1.8, 0.0), half_extents, 1.0),
            sdf_rounded_box_vec3f(vec3f(0.5, 0.0, 0.0), half_extents, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, 0.0, -2.0), tolerance, 0.0);
}

// With zero rounding radius, the distance beyond a corner is that of a plain box.
@expects(true)
fn test_sdf_rounded_box_vec2f_zero_radius() -> bool {
    return abs(sdf_rounded_box_vec2f(vec2f(5.0, 5.0), vec2f(2.0, 1.0), 0.0) - 5.0) <= tolerance;
}

// Lines and planes: check which side is positive and how the offset places them.

// Check the positive and negative sides of a line with offset -2, then a
// line with offset 1, and finally a point on the first line.
// Results in order: 3, -2, -4, 0.
@expects(vec4<bool>(true))
fn test_sdf_line_vec2f() -> vec4<bool> {
    let normal = vec2f(0.6, 0.8);
    let result = vec4f(
            sdf_line_vec2f(vec2f(3.0, 4.0), normal, -2.0),
            sdf_line_vec2f(vec2f(0.0, 0.0), normal, -2.0),
            sdf_line_vec2f(vec2f(-3.0, -4.0), normal, 1.0),
            sdf_line_vec2f(vec2f(1.2, 1.6), normal, -2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, -2.0, -4.0, 0.0), tolerance, 0.0);
}

// Check the positive and negative sides of a plane with offset -1, then the
// origin with offset 2, and finally a point on the plane x = 3.
// Results in order: 4, -1.8, 2, 0.
@expects(vec4<bool>(true))
fn test_sdf_plane_vec3f() -> vec4<bool> {
    let normal = vec3f(0.0, 0.6, 0.8);
    let result = vec4f(
            sdf_plane_vec3f(vec3f(5.0, 3.0, 4.0), normal, -1.0),
            sdf_plane_vec3f(vec3f(0.0, 0.0, -1.0), normal, -1.0),
            sdf_plane_vec3f(vec3f(0.0, 0.0, 0.0), normal, 2.0),
            sdf_plane_vec3f(vec3f(3.0, 7.0, 9.0), vec3f(1.0, 0.0, 0.0), -3.0),
        );
    return approx_eq_each_vec4f(result, vec4f(4.0, -1.8, 2.0, 0.0), tolerance, 0.0);
}

// Capsules: distances beside the segment and around its rounded ends.
// Subtracting the radius twice would make the first two lanes of each test
// 2 less.

// For the segment (0, 0) to (4, 0) with radius 2, check beside its middle,
// beyond its end, and on the segment. Coincident endpoints at (1, 1) with
// radius 1 should give a circle.
@expects(vec4<bool>(true))
fn test_sdf_capsule_vec2f() -> vec4<bool> {
    let a = vec2f(0.0, 0.0);
    let b = vec2f(4.0, 0.0);
    let result = vec4f(
            sdf_capsule_vec2f(vec2f(2.0, 5.0), a, b, 2.0),
            sdf_capsule_vec2f(vec2f(7.0, 4.0), a, b, 2.0),
            sdf_capsule_vec2f(vec2f(1.0, 0.0), a, b, 2.0),
            sdf_capsule_vec2f(vec2f(4.0, 5.0), vec2f(1.0, 1.0), vec2f(1.0, 1.0), 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 3.0, -2.0, 4.0), tolerance, 0.0);
}

// For the segment (0, 0, -2) to (0, 0, 2) with radius 2, check beside its
// middle, beyond its upper end, inside, and on the lower rounded surface.
@expects(vec4<bool>(true))
fn test_sdf_capsule_vec3f() -> vec4<bool> {
    let a = vec3f(0.0, 0.0, -2.0);
    let b = vec3f(0.0, 0.0, 2.0);
    let result = vec4f(
            sdf_capsule_vec3f(vec3f(3.0, 4.0, 0.0), a, b, 2.0),
            sdf_capsule_vec3f(vec3f(2.0, 3.0, 8.0), a, b, 2.0),
            sdf_capsule_vec3f(vec3f(0.0, 0.5, 1.0), a, b, 2.0),
            sdf_capsule_vec3f(vec3f(0.0, 0.0, -4.0), a, b, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 5.0, -1.5, 0.0), tolerance, 0.0);
}

// Torus and capped cylinder distances use y as the symmetry axis. The first
// lane of each test changes if the axis is x or z instead.

// With major radius 3 and tube radius 1, check outside above the ring,
// in the central hole, at the tube centre, and on the y axis above the ring.
@expects(vec4<bool>(true))
fn test_sdf_torus_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_torus_vec3f(vec3f(-8.0, 12.0, 0.0), 3.0, 1.0),
            sdf_torus_vec3f(vec3f(0.0, 0.0, 0.0), 3.0, 1.0),
            sdf_torus_vec3f(vec3f(0.0, 0.0, 3.0), 3.0, 1.0),
            sdf_torus_vec3f(vec3f(0.0, 4.0, 0.0), 3.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(12.0, 2.0, -1.0, 4.0), tolerance, 0.0);
}

// For a cylinder of radius 2 and full height 6, check beyond the curved
// side, above a flat end, beyond the lower rim, and inside near the side.
@expects(vec4<bool>(true))
fn test_sdf_capped_cylinder_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cylinder_vec3f(vec3f(3.0, 0.0, 4.0), 2.0, 3.0),
            sdf_capped_cylinder_vec3f(vec3f(0.6, 5.0, 0.8), 2.0, 3.0),
            sdf_capped_cylinder_vec3f(vec3f(0.0, -7.0, -5.0), 2.0, 3.0),
            sdf_capped_cylinder_vec3f(vec3f(1.0, 0.0, 0.0), 2.0, 3.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 2.0, 5.0, -1.0), tolerance, 0.0);
}

// At the centre of a cylinder of radius 2 and full height 6, the nearest
// surface is the curved side, 2 away.
@expects(true)
fn test_sdf_capped_cylinder_vec3f_centre() -> bool {
    return abs(sdf_capped_cylinder_vec3f(vec3f(0.0), 2.0, 3.0) + 2.0) <= tolerance;
}

// Documented boundaries.

// With radius zero, a circle and sphere shrink to the origin, giving
// distances 5 and 7. A capsule shrinks to its line segment: the 2D point
// is 3 away, and the 3D point lies on the segment, giving 0.
@expects(vec4<bool>(true))
fn test_sdf_zero_radius() -> vec4<bool> {
    let result = vec4f(
            sdf_circle_vec2f(vec2f(3.0, 4.0), 0.0),
            sdf_sphere_vec3f(vec3f(2.0, 3.0, 6.0), 0.0),
            sdf_capsule_vec2f(vec2f(2.0, -3.0), vec2f(0.0, 0.0), vec2f(4.0, 0.0), 0.0),
            sdf_capsule_vec3f(
                vec3f(0.0, 0.0, 1.0),
                vec3f(0.0, 0.0, -2.0),
                vec3f(0.0, 0.0, 2.0),
                0.0,
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, 7.0, 3.0, 0.0), tolerance, 0.0);
}

// A capsule whose ends meet becomes a sphere of radius 1. Check a point
// outside (6), the centre (-1), the surface (0), and another point outside (4).
@expects(vec4<bool>(true))
fn test_sdf_capsule_vec3f_coincident_ends() -> vec4<bool> {
    let a = vec3f(1.0, 2.0, 3.0);
    let result = vec4f(
            sdf_capsule_vec3f(vec3f(3.0, 5.0, 9.0), a, a, 1.0),
            sdf_capsule_vec3f(a, a, a, 1.0),
            sdf_capsule_vec3f(vec3f(1.0, 2.0, 4.0), a, a, 1.0),
            sdf_capsule_vec3f(vec3f(1.0, -1.0, -1.0), a, a, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(6.0, -1.0, 0.0, 4.0), tolerance, 0.0);
}

// A cylinder with radius zero becomes a line segment: check a point beside
// it (5) and beyond its end (2). With height zero it becomes a flat disc:
// check its centre (0) and a point above and beyond its rim (5).
@expects(vec4<bool>(true))
fn test_sdf_capped_cylinder_vec3f_zero_dimensions() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cylinder_vec3f(vec3f(3.0, 0.0, 4.0), 0.0, 3.0),
            sdf_capped_cylinder_vec3f(vec3f(0.0, 5.0, 0.0), 0.0, 3.0),
            sdf_capped_cylinder_vec3f(vec3f(0.0, 0.0, 0.0), 2.0, 0.0),
            sdf_capped_cylinder_vec3f(vec3f(0.0, 4.0, 5.0), 2.0, 0.0),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, 2.0, 0.0, 5.0), tolerance, 0.0);
}

// At the largest allowed corner radius, a square becomes a circle: check
// its centre (-2) and a point outside (3). A wider rectangle becomes a
// capsule, a line segment with rounded ends: check its centre (-2) and
// a point outside a rounded end (3).
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_vec2f_max_radius() -> vec4<bool> {
    let result = vec4f(
            sdf_rounded_box_vec2f(vec2f(0.0, 0.0), vec2f(2.0, 2.0), 2.0),
            sdf_rounded_box_vec2f(vec2f(3.0, 4.0), vec2f(2.0, 2.0), 2.0),
            sdf_rounded_box_vec2f(vec2f(0.0, 0.0), vec2f(3.0, 2.0), 2.0),
            sdf_rounded_box_vec2f(vec2f(4.0, 4.0), vec2f(3.0, 2.0), 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(-2.0, 3.0, -2.0, 3.0), tolerance, 0.0);
}

// At the largest allowed corner radius, a cube becomes a sphere: check
// its centre (-2) and a point outside (3). For a box with unequal side
// lengths, check its centre (-2) and a point outside a rounded corner (3).
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_vec3f_max_radius() -> vec4<bool> {
    let result = vec4f(
            sdf_rounded_box_vec3f(vec3f(0.0, 0.0, 0.0), vec3f(2.0), 2.0),
            sdf_rounded_box_vec3f(vec3f(0.0, 3.0, 4.0), vec3f(2.0), 2.0),
            sdf_rounded_box_vec3f(vec3f(0.0, 0.0, 0.0), vec3f(3.0, 2.0, 4.0), 2.0),
            sdf_rounded_box_vec3f(vec3f(4.0, 4.0, 2.0), vec3f(3.0, 2.0, 4.0), 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(-2.0, 3.0, -2.0, 3.0), tolerance, 0.0);
}

// This torus has a tube radius of 5 around a circle of radius 3, so the
// tube is thick enough to fill the central hole. Check these points in order:
// - Outside the torus: exact distance 5.
// - On the surface at y = 4 on the y axis: 0.
// - At the origin: a bound of -2, although the true depth is 4. The result
//   correctly places the point inside, but underestimates its depth.
// - On the circle through the tube's centre: exact distance -5.
@expects(vec4<bool>(true))
fn test_sdf_torus_vec3f_thick() -> vec4<bool> {
    let result = vec4f(
            sdf_torus_vec3f(vec3f(0.0, 6.0, 11.0), 3.0, 5.0),
            sdf_torus_vec3f(vec3f(0.0, 4.0, 0.0), 3.0, 5.0),
            sdf_torus_vec3f(vec3f(0.0, 0.0, 0.0), 3.0, 5.0),
            sdf_torus_vec3f(vec3f(3.0, 0.0, 0.0), 3.0, 5.0),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, 0.0, -2.0, -5.0), tolerance, 0.0);
}

// Shapes between endpoints. Each test uses a tilted axis that starts away
// from the origin, and places the test points at simple offsets from the
// segment's midpoint along and across it. Incorrectly measuring from `a` would
// change the lane beyond the far end.

// The cylinder runs from (1, 1, 1) to (3, 4, 7): length 7 along the unit
// direction (2, 3, 6) / 7, with midpoint (2, 2.5, 4). The directions
// (6, 2, -3) / 7 and (3, -6, 2) / 7 are perpendicular to it.
const cylinder_a = vec3f(1.0, 1.0, 1.0);
const cylinder_b = vec3f(3.0, 4.0, 7.0);
const cylinder_mid = vec3f(2.0, 2.5, 4.0);
const cylinder_along = vec3f(2.0, 3.0, 6.0) / 7.0;
const cylinder_across = vec3f(6.0, 2.0, -3.0) / 7.0;
const cylinder_across_2 = vec3f(3.0, -6.0, 2.0) / 7.0;

// With radius 2, check beside the middle (5), beyond the end at `b` (3.5),
// beyond the rim at `a`, 3 out and 4 past the end (5), and inside nearer
// the curved side than either end (-1.5).
@expects(vec4<bool>(true))
fn test_sdf_oriented_cylinder_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_oriented_cylinder_vec3f(
                cylinder_mid + 7.0 * cylinder_across,
                cylinder_a,
                cylinder_b,
                2.0,
            ),
            sdf_oriented_cylinder_vec3f(
                cylinder_mid + 7.0 * cylinder_along,
                cylinder_a,
                cylinder_b,
                2.0,
            ),
            sdf_oriented_cylinder_vec3f(
                cylinder_mid - 7.5 * cylinder_along + 5.0 * cylinder_across_2,
                cylinder_a,
                cylinder_b,
                2.0,
            ),
            sdf_oriented_cylinder_vec3f(
                cylinder_mid + cylinder_along + 0.5 * cylinder_across,
                cylinder_a,
                cylinder_b,
                2.0,
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, 3.5, 5.0, -1.5), tolerance, 0.0);
}

// With radius zero the cylinder is its axis segment: check beside it (3)
// and beyond its end (2). With radius 2, a point on the flat end at `a` is
// on the surface (0), and the midpoint is 2 inside, nearest the curved side.
@expects(vec4<bool>(true))
fn test_sdf_oriented_cylinder_vec3f_boundaries() -> vec4<bool> {
    let result = vec4f(
            sdf_oriented_cylinder_vec3f(
                cylinder_mid + 3.0 * cylinder_across,
                cylinder_a,
                cylinder_b,
                0.0,
            ),
            sdf_oriented_cylinder_vec3f(
                cylinder_mid + 5.5 * cylinder_along,
                cylinder_a,
                cylinder_b,
                0.0,
            ),
            sdf_oriented_cylinder_vec3f(
                cylinder_a + cylinder_across_2,
                cylinder_a,
                cylinder_b,
                2.0,
            ),
            sdf_oriented_cylinder_vec3f(cylinder_mid, cylinder_a, cylinder_b, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 2.0, 0.0, -2.0), tolerance, 0.0);
}

// The box runs from (1, 1) to (7, 9): length 10 along (0.6, 0.8), with
// midpoint (4, 5). The direction (-0.8, 0.6) is perpendicular to it.
// With half-width 2, check beside the middle (3), beyond the end at `b` (3),
// beyond a corner at `a`, 3 past the end and 4 out (5), and inside nearer
// a long side than either end (-1.5).
@expects(vec4<bool>(true))
fn test_sdf_oriented_box_vec2f() -> vec4<bool> {
    let a = vec2f(1.0, 1.0);
    let b = vec2f(7.0, 9.0);
    let result = vec4f(
            sdf_oriented_box_vec2f(vec2f(0.0, 8.0), a, b, 2.0),
            sdf_oriented_box_vec2f(vec2f(8.8, 11.4), a, b, 2.0),
            sdf_oriented_box_vec2f(vec2f(4.0, -5.0), a, b, 2.0),
            sdf_oriented_box_vec2f(vec2f(4.2, 6.1), a, b, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 3.0, 5.0, -1.5), tolerance, 0.0);
}

// With zero half-width the box is the segment from (1, 1) to (7, 9): check
// beside its middle (3), beyond its end at `b` (2), and its midpoint (0).
// With half-width 2, `a` lies on the middle of an end side (0).
@expects(vec4<bool>(true))
fn test_sdf_oriented_box_vec2f_boundaries() -> vec4<bool> {
    let a = vec2f(1.0, 1.0);
    let b = vec2f(7.0, 9.0);
    let result = vec4f(
            sdf_oriented_box_vec2f(vec2f(1.6, 6.8), a, b, 0.0),
            sdf_oriented_box_vec2f(vec2f(8.2, 10.6), a, b, 0.0),
            sdf_oriented_box_vec2f(vec2f(4.0, 5.0), a, b, 0.0),
            sdf_oriented_box_vec2f(a, a, b, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 2.0, 0.0, 0.0), tolerance, 0.0);
}

// Cylinders without endpoints run along y. The first lane of each test
// changes if the axis is x or z instead.

// With radius 2, check outside far along the axis (3), on the axis (-2),
// and on the surface (0). With radius zero, the result is the distance to
// the y axis (10).
@expects(vec4<bool>(true))
fn test_sdf_infinite_cylinder_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_infinite_cylinder_vec3f(vec3f(3.0, 100.0, 4.0), 2.0),
            sdf_infinite_cylinder_vec3f(vec3f(0.0, -50.0, 0.0), 2.0),
            sdf_infinite_cylinder_vec3f(vec3f(1.2, 7.0, 1.6), 2.0),
            sdf_infinite_cylinder_vec3f(vec3f(6.0, 3.0, 8.0), 0.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, -2.0, 0.0, 10.0), tolerance, 0.0);
}

// For a cylinder of radius 3 and full height 4 with rims rounded by 1,
// check beside the curved side (2; 1 if the rounding grew the cylinder),
// above a flat end (2), beyond the upper rim (4; a sharp rim would give
// about 3.6), and on the lower rounded rim (0).
@expects(vec4<bool>(true))
fn test_sdf_rounded_cylinder_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_rounded_cylinder_vec3f(vec3f(5.0, 0.0, 0.0), 3.0, 2.0, 1.0),
            sdf_rounded_cylinder_vec3f(vec3f(0.0, 4.0, 0.0), 3.0, 2.0, 1.0),
            sdf_rounded_cylinder_vec3f(vec3f(3.0, 5.0, 4.0), 3.0, 2.0, 1.0),
            sdf_rounded_cylinder_vec3f(vec3f(0.0, -1.8, -2.6), 3.0, 2.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, 4.0, 0.0), tolerance, 0.0);
}

// Zero rounding gives a sharp rim: a point 3 out and 4 above it is 5 away.
// Rounding by the full half-height of 2 leaves no flat side: the centre is
// 2 inside, and a point 3 out and 4 above the rounding's centre circle is
// 3 away. Rounding by the full radius of 2 leaves no flat end: a point 3
// out from the axis and 4 above the rounding's centre is also 3 away.
@expects(vec4<bool>(true))
fn test_sdf_rounded_cylinder_vec3f_boundaries() -> vec4<bool> {
    let result = vec4f(
            sdf_rounded_cylinder_vec3f(vec3f(0.0, 6.0, 6.0), 3.0, 2.0, 0.0),
            sdf_rounded_cylinder_vec3f(vec3f(0.0, 0.0, 0.0), 3.0, 2.0, 2.0),
            sdf_rounded_cylinder_vec3f(vec3f(4.0, 4.0, 0.0), 3.0, 2.0, 2.0),
            sdf_rounded_cylinder_vec3f(vec3f(1.8, 5.0, 2.4), 2.0, 3.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, -2.0, 3.0, 3.0), tolerance, 0.0);
}

// For a rectangle of full size (8, 6) with a different radius at each
// corner, check a point 3 across and 4 up or down beyond the centre of each
// corner's rounding. Each result is 5 minus that corner's radius, so using
// the wrong corner's radius changes the lane.
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_corners_vec2f() -> vec4<bool> {
    let half_extents = vec2f(4.0, 3.0);
    let radii = vec4f(0.5, 2.0, 1.0, 1.5);
    let result = vec4f(
            sdf_rounded_box_corners_vec2f(vec2f(6.5, 6.5), half_extents, radii),
            sdf_rounded_box_corners_vec2f(vec2f(-6.0, 6.0), half_extents, radii),
            sdf_rounded_box_corners_vec2f(vec2f(-5.5, -5.5), half_extents, radii),
            sdf_rounded_box_corners_vec2f(vec2f(5.0, -5.0), half_extents, radii),
        );
    return approx_eq_each_vec4f(result, vec4f(4.5, 4.0, 3.5, 3.0), tolerance, 0.0);
}

// For the same rectangle: with no rounding, a point beyond a corner is
// 5 away. With the largest allowed radius, 3, on one corner only, a point
// beyond that corner is 2 away, and a point inside under that rounding,
// 2 from its centre, is 1 inside (a sharp corner would give 1.4). A point
// on the arc of a corner rounded by 2 is on the surface.
@expects(vec4<bool>(true))
fn test_sdf_rounded_box_corners_vec2f_boundaries() -> vec4<bool> {
    let half_extents = vec2f(4.0, 3.0);
    let result = vec4f(
            sdf_rounded_box_corners_vec2f(vec2f(7.0, 7.0), half_extents, vec4f(0.0)),
            sdf_rounded_box_corners_vec2f(vec2f(4.0, 4.0), half_extents, vec4f(3.0, 0.0, 0.0, 0.0)),
            sdf_rounded_box_corners_vec2f(vec2f(2.2, 1.6), half_extents, vec4f(3.0, 0.0, 0.0, 0.0)),
            sdf_rounded_box_corners_vec2f(
                vec2f(3.2, -2.6),
                half_extents,
                vec4f(0.0, 2.0, 0.0, 0.0),
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(5.0, 2.0, -1.0, 0.0), tolerance, 0.0);
}

// Capped tori lie in the xz plane like `sdf_torus_vec3f`, with the arc
// centred on +z. Each test places points beyond the ends, where a full
// torus would give a smaller distance.

// A half ring of major radius 3 and tube radius 1, over z >= 0, with ends
// at (±3, 0, 0). Check the tube centre on +z (-1), above it (3), 4 below
// the end at +x (3; a full torus gives 1), and 3 out and 4 below the end
// at -x (4).
@expects(vec4<bool>(true))
fn test_sdf_capped_torus_vec3f() -> vec4<bool> {
    let half_angle = vec2f(1.0, 0.0);
    let result = vec4f(
            sdf_capped_torus_vec3f(vec3f(0.0, 0.0, 3.0), 3.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(0.0, 4.0, 3.0), 3.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(3.0, 0.0, -4.0), 3.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(-6.0, 0.0, -4.0), 3.0, 1.0, half_angle),
        );
    return approx_eq_each_vec4f(result, vec4f(-1.0, 3.0, 3.0, 4.0), tolerance, 0.0);
}

// An arc of major radius 5 and tube radius 1, reaching (sin, cos) =
// (0.6, 0.8) either side of +z, so its ends are at (±3, 0, 4). Check the
// tube centre on +z (-1), and points 5 beyond each end along the circle's
// tangent (4 each; a full torus gives about 1.07). A point 1 outside the
// circle in the direction of the end is on the surface (0).
@expects(vec4<bool>(true))
fn test_sdf_capped_torus_vec3f_partial_arc() -> vec4<bool> {
    let half_angle = vec2f(0.6, 0.8);
    let result = vec4f(
            sdf_capped_torus_vec3f(vec3f(0.0, 0.0, 5.0), 5.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(7.0, 0.0, 1.0), 5.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(-7.0, 0.0, 1.0), 5.0, 1.0, half_angle),
            sdf_capped_torus_vec3f(vec3f(3.6, 0.0, 4.8), 5.0, 1.0, half_angle),
        );
    return approx_eq_each_vec4f(result, vec4f(-1.0, 4.0, 4.0, 0.0), tolerance, 0.0);
}

// Points on the symmetry plane x = 0. A full ring of major radius 3 and
// tube radius 1 has points 2 outside its circle on +z and -z (1 each).
// For the arc of the previous test, a point at y = 4 beyond the gap, on
// -z, is 13 from either end (12), and one at y = 4 on +z is 5 from the
// circle (4).
@expects(vec4<bool>(true))
fn test_sdf_capped_torus_vec3f_symmetry_plane() -> vec4<bool> {
    let full = vec2f(0.0, -1.0);
    let partial = vec2f(0.6, 0.8);
    let result = vec4f(
            sdf_capped_torus_vec3f(vec3f(0.0, 0.0, 5.0), 3.0, 1.0, full),
            sdf_capped_torus_vec3f(vec3f(0.0, 0.0, -5.0), 3.0, 1.0, full),
            sdf_capped_torus_vec3f(vec3f(0.0, 4.0, -8.0), 5.0, 1.0, partial),
            sdf_capped_torus_vec3f(vec3f(0.0, 4.0, 8.0), 5.0, 1.0, partial),
        );
    return approx_eq_each_vec4f(result, vec4f(1.0, 1.0, 12.0, 4.0), tolerance, 0.0);
}

// Box frames: the outer size matches `sdf_box_vec3f`, but the faces are open.

// For a frame of full size (6, 4, 2) with bars 0.5 wide, check the centre
// of the +z face (1.5 to the nearest bar; a solid box gives 0), beyond a
// corner with negative coordinates (5), the middle of a bar (-0.25), and
// a point on a bar's inner face (0).
@expects(vec4<bool>(true))
fn test_sdf_box_frame_vec3f() -> vec4<bool> {
    let half_extents = vec3f(3.0, 2.0, 1.0);
    let result = vec4f(
            sdf_box_frame_vec3f(vec3f(0.0, 0.0, 1.0), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(-6.0, 6.0, -1.0), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(0.0, -1.75, 0.75), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(1.0, 1.5, 0.9), half_extents, 0.25),
        );
    return approx_eq_each_vec4f(result, vec4f(1.5, 5.0, -0.25, 0.0), tolerance, 0.0);
}

// With zero thickness the frame is the box's edges: the centre of the +z
// face of the box above is 2 from the nearest edge, and (0, 5, 5) is 5
// from the edge at y = 2, z = 1. With the largest `half_thickness`, a cube of
// half-size 2 is solid: its centre is 2 inside, and (0, 0, 5) is 3 away.
@expects(vec4<bool>(true))
fn test_sdf_box_frame_vec3f_boundaries() -> vec4<bool> {
    let half_extents = vec3f(3.0, 2.0, 1.0);
    let result = vec4f(
            sdf_box_frame_vec3f(vec3f(0.0, 0.0, 1.0), half_extents, 0.0),
            sdf_box_frame_vec3f(vec3f(0.0, 5.0, 5.0), half_extents, 0.0),
            sdf_box_frame_vec3f(vec3f(0.0, 0.0, 0.0), vec3f(2.0), 2.0),
            sdf_box_frame_vec3f(vec3f(0.0, 0.0, 5.0), vec3f(2.0), 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 5.0, -2.0, 3.0), tolerance, 0.0);
}

// For the frame of full size (6, 4, 2) with bars 0.5 wide, check points
// whose nearest bar runs along y or z: the centre of the +x face
// (0.5 to a y bar), the middle of a y bar (-0.25), the middle of a z bar
// (-0.25), and a point 1 beyond a z bar in both x and y (√2).
@expects(vec4<bool>(true))
fn test_sdf_box_frame_vec3f_each_axis() -> vec4<bool> {
    let half_extents = vec3f(3.0, 2.0, 1.0);
    let result = vec4f(
            sdf_box_frame_vec3f(vec3f(3.0, 0.0, 0.0), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(2.75, 0.0, 0.75), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(2.75, 1.75, 0.0), half_extents, 0.25),
            sdf_box_frame_vec3f(vec3f(4.0, 3.0, 0.0), half_extents, 0.25),
        );
    return approx_eq_each_vec4f(result, vec4f(0.5, -0.25, -0.25, sqrt(2.0)), tolerance, 0.0);
}

// Inside a corner of a cube frame of half-size 2 with bars 1 wide, the
// point (1.3, 1.3, 1.5) is 0.3 from two inner faces of the vertical bar,
// but those faces are covered by the other bars. Its true depth is
// 0.3√2 ≈ 0.424, to the inner edge along x = y = 1. The result must be
// negative and no deeper than that.
@expects(vec2<bool>(true))
fn test_sdf_box_frame_vec3f_inner_corner_bound() -> vec2<bool> {
    let result = sdf_box_frame_vec3f(vec3f(1.3, 1.3, 1.5), vec3f(2.0), 0.5);
    return vec2(0.0 > result, result >= -0.3 * sqrt(2.0) - tolerance);
}

// At the centre of a cube frame of half-size 2, the bars on opposite sides
// approach and then overlap as `half_thickness` grows:
// - 0.5: the centre is outside, √2 from the nearest bars.
// - 1: opposite bars touch on the middle planes, so the centre lies in
//   the frame, but the result is 0 on that seam.
// - 1.5: the bars overlap, and the result -1 is less deep than the true
//   depth of 2, since the overlapping bars fill the cube.
// - 2: the frame is a solid cube, exact at its centre (-2).
@expects(vec4<bool>(true))
fn test_sdf_box_frame_vec3f_overlapping_bars() -> vec4<bool> {
    let half_extents = vec3f(2.0);
    let centre = vec3f(0.0);
    let result = vec4f(
            sdf_box_frame_vec3f(centre, half_extents, 0.5),
            sdf_box_frame_vec3f(centre, half_extents, 1.0),
            sdf_box_frame_vec3f(centre, half_extents, 1.5),
            sdf_box_frame_vec3f(centre, half_extents, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(sqrt(2.0), 0.0, -1.0, -2.0), tolerance, 0.0);
}

// Ellipsoids: exact on the axes outside, at the centre, and for spheres.

// With radii (1, 2, 3), check beyond each axis's surface point (2, 3, 4)
// and a point on the surface in the xy plane (0).
@expects(vec4<bool>(true))
fn test_sdf_ellipsoid_vec3f() -> vec4<bool> {
    let radii = vec3f(1.0, 2.0, 3.0);
    let result = vec4f(
            sdf_ellipsoid_vec3f(vec3f(3.0, 0.0, 0.0), radii),
            sdf_ellipsoid_vec3f(vec3f(0.0, -5.0, 0.0), radii),
            sdf_ellipsoid_vec3f(vec3f(0.0, 0.0, 7.0), radii),
            sdf_ellipsoid_vec3f(vec3f(0.6, 1.6, 0.0), radii),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 3.0, 4.0, 0.0), tolerance, 0.0);
}

// The centre of an ellipsoid with radii (1, 2, 3) is 1 from the nearest
// surface point (-1). A sphere of radius 2 is exact outside (3), inside
// (-1), and on its surface (0).
@expects(vec4<bool>(true))
fn test_sdf_ellipsoid_vec3f_centre_and_sphere() -> vec4<bool> {
    let result = vec4f(
            sdf_ellipsoid_vec3f(vec3f(0.0), vec3f(1.0, 2.0, 3.0)),
            sdf_ellipsoid_vec3f(vec3f(0.0, 3.0, 4.0), vec3f(2.0)),
            sdf_ellipsoid_vec3f(vec3f(1.0, 0.0, 0.0), vec3f(2.0)),
            sdf_ellipsoid_vec3f(vec3f(0.0, -1.2, 1.6), vec3f(2.0)),
        );
    return approx_eq_each_vec4f(result, vec4f(-1.0, 3.0, -1.0, 0.0), tolerance, 0.0);
}

// The centre's depth is the smallest radius, whichever axis it is on:
// y for radii (3, 1, 2) and (3, 1.5, 2), z for (2, 3, 1), and x for
// (4, 6, 5).
@expects(vec4<bool>(true))
fn test_sdf_ellipsoid_vec3f_centre_smallest_radius() -> vec4<bool> {
    let result = vec4f(
            sdf_ellipsoid_vec3f(vec3f(0.0), vec3f(3.0, 1.0, 2.0)),
            sdf_ellipsoid_vec3f(vec3f(0.0), vec3f(2.0, 3.0, 1.0)),
            sdf_ellipsoid_vec3f(vec3f(0.0), vec3f(3.0, 1.5, 2.0)),
            sdf_ellipsoid_vec3f(vec3f(0.0), vec3f(4.0, 6.0, 5.0)),
        );
    return approx_eq_each_vec4f(result, vec4f(-1.0, -1.0, -1.5, -4.0), tolerance, 0.0);
}

// Off the axes, check the bound against known surface points of the
// ellipsoid with radii (1, 2, 3):
// - (0, 0, 2) is inside, √5/3 ≈ 0.745 from the surface point
//   (√5/3, 0, 2), so its depth is at most that. Dividing by the gradient
//   length here would give a depth of 1.
// - (3, 4, 0) is outside, 2.4√2 ≈ 3.39 from the surface point
//   (0.6, 1.6, 0), so its distance is at most that.
@expects(vec4<bool>(true))
fn test_sdf_ellipsoid_vec3f_bound() -> vec4<bool> {
    let radii = vec3f(1.0, 2.0, 3.0);
    let inside = sdf_ellipsoid_vec3f(vec3f(0.0, 0.0, 2.0), radii);
    let outside = sdf_ellipsoid_vec3f(vec3f(3.0, 4.0, 0.0), radii);
    return vec4(
            0.0 > inside,
            inside >= -sqrt(5.0) / 3.0 - tolerance,
            outside > 0.0,
            outside <= 2.4 * sqrt(2.0) + tolerance,
        );
}

// Points along the surface normal off the axes. For a surface point `s`
// with outward unit normal `n`, an ellipsoid is convex, so `s + t n` is
// exactly `t` outside, and `s - t n` is at most `t` deep. With radii
// (1, 2, 3), the normal at `s` points along `s / radii²`.
// - At s = (0.6, 1.6, 0), with n along (3, 2, 0), and at
//   s = (2/3, 4/3, 1), with n along (6, 3, 1), a point 0.1 outside gives
//   at most 0.1 and, this close to the surface, at least 0.097.
// - At the same surface points, a point 0.5 inside gives a depth of at
//   most 0.5. Dividing by the gradient length there gives about 0.57 and
//   0.59, overstating the depth.
@expects(vec4<bool>(true))
fn test_sdf_ellipsoid_vec3f_along_normal() -> vec4<bool> {
    let radii = vec3f(1.0, 2.0, 3.0);
    let s1 = vec3f(0.6, 1.6, 0.0);
    let n1 = normalize(vec3f(3.0, 2.0, 0.0));
    let s2 = vec3f(2.0, 4.0, 3.0) / 3.0;
    let n2 = normalize(vec3f(6.0, 3.0, 1.0));
    let outside = vec2f(
            sdf_ellipsoid_vec3f(s1 + 0.1 * n1, radii),
            sdf_ellipsoid_vec3f(s2 + 0.1 * n2, radii),
        );
    let inside = vec2f(
            sdf_ellipsoid_vec3f(s1 - 0.5 * n1, radii),
            sdf_ellipsoid_vec3f(s2 - 0.5 * n2, radii),
        );
    let outside_ok = (outside >= vec2f(0.097)) & (outside <= vec2f(0.1 + tolerance));
    let inside_ok = (inside < vec2f(0.0)) & (inside >= vec2f(-0.5 - tolerance));
    return vec4(outside_ok, inside_ok);
}

// Gyroids: WGSL permits an error of 2^-11 in each `sin` and `cos`, so the
// three products can together be off by about 6 * 2^-11 ≈ 0.003.
const gyroid_tolerance = 0.004;

// At (π/2, 0, 0) with scale 1, only sin(x) cos(y) is nonzero (1). Halving
// the point and doubling the scale halves the result (0.5), and negating
// the scale leaves it unchanged. At (π/2, π, 0) the field is -1; the
// mirror-image gyroid, with sin(x) cos(z) and so on, gives 1.
@expects(vec4<bool>(true))
fn test_sdf_gyroid_vec3f() -> vec4<bool> {
    let result = vec4f(
            sdf_gyroid_vec3f(vec3f(0.5 * pi, 0.0, 0.0), 1.0),
            sdf_gyroid_vec3f(vec3f(0.25 * pi, 0.0, 0.0), 2.0),
            sdf_gyroid_vec3f(vec3f(0.25 * pi, 0.0, 0.0), -2.0),
            sdf_gyroid_vec3f(vec3f(0.5 * pi, pi, 0.0), 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(1.0, 0.5, 0.5, -1.0), gyroid_tolerance, 0.0);
}

// The origin is on the surface (0), and (-π/2, 0, 0) is on the negative
// side (-1). A thousand periods away along x or y, in either direction,
// the field repeats the value at (±π/2, 0, 0).
@expects(vec4<bool>(true))
fn test_sdf_gyroid_vec3f_sign_and_period() -> vec4<bool> {
    let result = vec4f(
            sdf_gyroid_vec3f(vec3f(0.0), 1.0),
            sdf_gyroid_vec3f(vec3f(-0.5 * pi, 0.0, 0.0), 1.0),
            sdf_gyroid_vec3f(vec3f(0.5 * pi, 1000.0 * tau, 0.0), 1.0),
            sdf_gyroid_vec3f(vec3f(-0.5 * pi - 1000.0 * tau, 0.0, 0.0), 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.0, -1.0, 1.0, -1.0), gyroid_tolerance, 0.0);
}

// Phases at and above 2^23, where an `f32` holds no fraction, are whole
// periods. With scale 2π, each unit of a coordinate is one period, so a
// coordinate of 2^23 acts as 0, and 0.25 and 0.75 as π/2 and 3π/2:
// - x = 2^23, z = 0.25: only sin(z) cos(x) is nonzero (1 / 2π).
// - x = 0.25, y = 2^23: only sin(x) cos(y) is nonzero (1 / 2π).
// - y = 0.25, z = -2^24: only sin(y) cos(z) is nonzero (1 / 2π).
// - x = 2^23 + 1, z = 0.75: only sin(z) cos(x) is nonzero (-1 / 2π).
// Wrapping a half-period-shifted phase would lose the shift here and
// negate each lane.
@expects(vec4<bool>(true))
fn test_sdf_gyroid_vec3f_large_phase() -> vec4<bool> {
    let scale = f32(tau);
    let result = vec4f(
            sdf_gyroid_vec3f(vec3f(8388608.0, 0.0, 0.25), scale),
            sdf_gyroid_vec3f(vec3f(0.25, 8388608.0, 0.0), scale),
            sdf_gyroid_vec3f(vec3f(0.0, 0.25, -16777216.0), scale),
            sdf_gyroid_vec3f(vec3f(8388609.0, 0.0, 0.75), scale),
        );
    let expected = vec4f(1.0, 1.0, 1.0, -1.0) / tau;
    return approx_eq_each_vec4f(result, expected, gyroid_tolerance, 0.0);
}

// The field's gradient is at most √3 long, so dividing by √3 gives a
// bound. Estimate the gradient by central differences over a 7 × 7 × 7
// grid covering one period at scale 2, and check that the longest is at
// most √3 and, at the origin, close to it. A missing division by `scale`
// would double every gradient.
//
// The tolerance covers two errors in each gradient component. Each
// result may be off by 0.003 / 2, and the difference divides by
// 2 * step = 0.1, giving 0.03. The central difference also falls short
// by a factor of about 1 - (step * scale)² / 6 ≈ 0.998. Over three
// components, the length is within about 0.06 of the true value.
@expects(vec2<bool>(true))
fn test_sdf_gyroid_vec3f_gradient_bound() -> vec2<bool> {
    let scale = 2.0;
    let step = 0.05;
    let spacing = tau / (scale * 7.0);
    var longest = 0.0;
    for(var i = 0u; i < 343u; i++) {
        let point = vec3f(f32(i % 7u), f32((i / 7u) % 7u), f32(i / 49u)) * spacing;
        let gradient = vec3f(
                sdf_gyroid_vec3f(point + vec3f(step, 0.0, 0.0), scale)
                - sdf_gyroid_vec3f(point - vec3f(step, 0.0, 0.0), scale),
                sdf_gyroid_vec3f(point + vec3f(0.0, step, 0.0), scale)
                - sdf_gyroid_vec3f(point - vec3f(0.0, step, 0.0), scale),
                sdf_gyroid_vec3f(point + vec3f(0.0, 0.0, step), scale)
                - sdf_gyroid_vec3f(point - vec3f(0.0, 0.0, step), scale),
            ) / (2.0 * step);
        longest = max(longest, length(gradient));
    }
    let gradient_tolerance = 0.07;
    return vec2(
            longest <= sqrt(3.0) + gradient_tolerance,
            longest >= sqrt(3.0) - gradient_tolerance,
        );
}

// Round cones. With axis length 5 and radii 4 and 1, the side's normal in
// (along, across) coordinates is (0.6, 0.8), so the side is the line
// 0.6 along + 0.8 across = 4. Taking the distance to either end's sphere
// everywhere would give 1.66 for the first lane and -3 for the last.

// With `a` at the origin and `b` at (0, 5, 0), check beside the side, behind
// `a`, beyond `b` at an angle, and inside, where the side is nearer than the
// sphere around `a`.
@expects(vec4<bool>(true))
fn test_sdf_round_cone_vec3f() -> vec4<bool> {
    let a = vec3f(0.0, 0.0, 0.0);
    let b = vec3f(0.0, 5.0, 0.0);
    let result = vec4f(
            sdf_round_cone_vec3f(vec3f(0.0, 4.0, -4.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(0.0, -6.0, 0.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(3.0, 9.0, 0.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(0.0, 1.0, 0.0), a, b, 4.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(1.6, 2.0, 4.0, -3.4), tolerance, 0.0);
}

// The same cone with its ends swapped, so the smaller radius is at `a`.
@expects(vec4<bool>(true))
fn test_sdf_round_cone_vec3f_swapped() -> vec4<bool> {
    let a = vec3f(0.0, 5.0, 0.0);
    let b = vec3f(0.0, 0.0, 0.0);
    let result = vec4f(
            sdf_round_cone_vec3f(vec3f(4.0, 4.0, 0.0), a, b, 1.0, 4.0),
            sdf_round_cone_vec3f(vec3f(0.0, -6.0, 0.0), a, b, 1.0, 4.0),
            sdf_round_cone_vec3f(vec3f(0.0, 9.0, -3.0), a, b, 1.0, 4.0),
            sdf_round_cone_vec3f(vec3f(0.0, 1.0, 0.0), a, b, 1.0, 4.0),
        );
    return approx_eq_each_vec4f(result, vec4f(1.6, 2.0, 4.0, -3.4), tolerance, 0.0);
}

// The same values in 2D, with the axis along x and negative coordinates.
@expects(vec4<bool>(true))
fn test_sdf_round_cone_vec2f() -> vec4<bool> {
    let a = vec2f(0.0, 0.0);
    let b = vec2f(-5.0, 0.0);
    let result = vec4f(
            sdf_round_cone_vec2f(vec2f(-4.0, -4.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec2f(vec2f(6.0, 0.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec2f(vec2f(-9.0, 3.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec2f(vec2f(-1.0, 0.0), a, b, 4.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(1.6, 2.0, 4.0, -3.4), tolerance, 0.0);
}

// When one sphere contains the other, the result is the larger sphere's
// distance, whichever end it is at, including for coincident ends. Equal
// radii give a capsule.
@expects(vec4<bool>(true))
fn test_sdf_round_cone_vec3f_degenerate() -> vec4<bool> {
    let origin = vec3f(0.0, 0.0, 0.0);
    let x = vec3f(1.0, 0.0, 0.0);
    let result = vec4f(
            sdf_round_cone_vec3f(vec3f(-5.0, 0.0, 0.0), origin, x, 3.0, 1.0),
            sdf_round_cone_vec3f(vec3f(-5.0, 0.0, 0.0), origin, x, 1.0, 3.0),
            sdf_round_cone_vec3f(vec3f(1.0, 1.0, 4.0), vec3f(1.0), vec3f(1.0), 1.0, 2.0),
            sdf_round_cone_vec3f(vec3f(3.0, 2.0, 0.0), origin, vec3f(0.0, 4.0, 0.0), 1.0, 1.0),
        );
    return near_each(result, vec4f(2.0, 3.0, 1.0, 2.0));
}

// Zero radii give the distance to the segment, which is zero on it.
@expects(vec2<bool>(true))
fn test_sdf_round_cone_vec3f_zero_radii() -> vec2<bool> {
    let a = vec3f(0.0, 0.0, 0.0);
    let b = vec3f(0.0, 4.0, 0.0);
    return vec2(
            sdf_round_cone_vec3f(vec3f(0.0, 2.0, 0.0), a, b, 0.0, 0.0) == 0.0,
            near(sdf_round_cone_vec3f(vec3f(0.0, 7.0, 4.0), a, b, 0.0, 0.0), 5.0, tolerance),
        );
}

// Points on the lines where the nearest part switches between an end and
// the side, for the cone in `test_sdf_round_cone_vec3f`. Each line runs
// through an end's centre along the side's normal (0.6, 0.8). Check 5 from
// `a` and 3 beyond `b` outside, then 2.5 from `a` and 0.5 from `b` inside.
// Both parts give the same distance there, so these fail only if a region
// is measured wrongly.
@expects(vec4<bool>(true))
fn test_sdf_round_cone_vec3f_region_boundaries() -> vec4<bool> {
    let a = vec3f(0.0, 0.0, 0.0);
    let b = vec3f(0.0, 5.0, 0.0);
    let result = vec4f(
            sdf_round_cone_vec3f(vec3f(0.0, 3.0, 4.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(2.4, 6.8, 0.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(0.0, 1.5, -2.0), a, b, 4.0, 1.0),
            sdf_round_cone_vec3f(vec3f(0.4, 5.3, 0.0), a, b, 4.0, 1.0),
        );
    return near_each(result, vec4f(1.0, 2.0, -1.5, -0.5));
}

// Capped cones. With bottom radius 4, top radius 1 and half-height 2, the
// side runs from (4, -2) to (1, 2) in (radial, y) coordinates, with outward
// normal (0.8, 0.6): the side is the line 4 radial + 3 y = 10.

// Check beside the side, measuring the radial distance in the xz plane;
// above the top; below the bottom; and beyond the top rim.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_outside() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(2.4, 2.0, -3.2), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.5, 5.0, 0.0), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, -3.0, -3.0), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(-2.0, 3.0, 0.0), 4.0, 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.4, 3.0, 1.0, sqrt(2.0)), tolerance, 0.0);
}

// Check inside near the bottom, where the bottom is nearer than the side;
// near the top, where the side is nearer; just outside the side above the
// middle; and at the centre.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_inside() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(0.0, -1.5, 2.0), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(1.0, 1.0, 0.0), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(2.0, 1.0, 0.0), 4.0, 1.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 0.0, 0.0), 4.0, 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(-0.5, -0.6, 0.2, -2.0), tolerance, 0.0);
}

// A pointed cone with its tip at the bottom: check below the tip and beside
// the side, whose outward normal is (0.8, -0.6). Equal radii give a capped
// cylinder: check outside and at the centre.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_pointed_and_cylinder() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(0.0, -5.0, 0.0), 0.0, 3.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(-4.0, -2.0, 0.0), 0.0, 3.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 0.0, -3.0), 2.0, 2.0, 1.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 0.0, 0.0), 2.0, 2.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(3.0, 3.2, 1.0, -1.0), tolerance, 0.0);
}

// Zero half-height gives a disc with the larger radius, 3, with zero distance
// at its centre. Zero radii give the segment along y from -2 to 2.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_degenerate() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(0.0, 0.0, 5.0), 1.0, 3.0, 0.0),
            sdf_capped_cone_vec3f(vec3f(0.0, -2.0, 2.0), 1.0, 3.0, 0.0),
            sdf_capped_cone_vec3f(vec3f(3.0, 0.0, 4.0), 0.0, 0.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 3.0, 0.0), 0.0, 0.0, 2.0),
        );
    let flat_centre = sdf_capped_cone_vec3f(vec3f(0.0, 0.0, 0.0), 1.0, 3.0, 0.0);
    return near_each(result, vec4f(2.0, 2.0, 5.0, 1.0)) & vec4(flat_centre == 0.0);
}

// A cone wider at the top: bottom radius 1, top radius 4, half-height 2. The
// side runs from (1, -2) to (4, 2) in (radial, y) coordinates, with outward
// normal (0.8, -0.6): the side is the line 4 radial - 3 y = 10.

// Check above the top inside its rim, below the bottom, beyond the top rim
// at (1, 1) from it, and 2 out from the side's middle.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_top_wider_outside() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(0.0, 5.0, 3.0), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.5, -4.0, 0.0), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 3.0, -5.0), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(4.1, -1.2, 0.0), 1.0, 4.0, 2.0),
        );
    return near_each(result, vec4f(3.0, 2.0, sqrt(2.0), 2.0));
}

// Check beside the side at mid-height, measuring the radial distance in the
// xz plane; inside near the top, which is nearer than the side; inside near
// the side; and at the centre.
@expects(vec4<bool>(true))
fn test_sdf_capped_cone_vec3f_top_wider_inside() -> vec4<bool> {
    let result = vec4f(
            sdf_capped_cone_vec3f(vec3f(-2.4, 0.0, -3.2), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 1.5, 0.0), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(2.0, 0.0, 0.0), 1.0, 4.0, 2.0),
            sdf_capped_cone_vec3f(vec3f(0.0, 0.0, 0.0), 1.0, 4.0, 2.0),
        );
    return near_each(result, vec4f(1.2, -0.5, -0.4, -2.0));
}

// Octahedra with radius 1. Outside, the nearest point can be a corner, an
// edge or a face; a distance measured to the face's plane alone would give
// 1.1547 and 1.7321 for the first two lanes.

// Check beyond a corner, beyond the middle of an edge, beyond the middle of a
// face, and beyond a corner from a point off the axis, in different octants.
@expects(vec4<bool>(true))
fn test_sdf_octahedron_vec3f_outside() -> vec4<bool> {
    let result = vec4f(
            sdf_octahedron_vec3f(vec3f(-3.0, 0.0, 0.0), 1.0),
            sdf_octahedron_vec3f(vec3f(0.0, -2.0, 2.0), 1.0),
            sdf_octahedron_vec3f(vec3f(-1.0, 1.0, -1.0), 1.0),
            sdf_octahedron_vec3f(vec3f(1.0, 0.0, -2.0), 1.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(2.0, 1.5 * sqrt(2.0), 2.0 / sqrt(3.0), sqrt(2.0)),
            tolerance,
            0.0,
        );
}

// Inside, the depth is the distance to the nearest face's plane: check the
// centre and a point near a corner, where the corner's distance along the
// axis, 0.1, would be wrong. Zero radius gives the distance to the origin.
@expects(vec4<bool>(true))
fn test_sdf_octahedron_vec3f_inside_and_point() -> vec4<bool> {
    let result = vec4f(
            sdf_octahedron_vec3f(vec3f(0.0, 0.0, 0.0), 1.0),
            sdf_octahedron_vec3f(vec3f(0.0, 0.0, -0.9), 1.0),
            sdf_octahedron_vec3f(vec3f(0.0, 0.0, 0.0), 2.0),
            sdf_octahedron_vec3f(vec3f(3.0, -4.0, 0.0), 0.0),
        );
    return near_each(result, vec4f(-1.0 / sqrt(3.0), -0.1 / sqrt(3.0), -2.0 / sqrt(3.0), 5.0));
}

// Hexagonal prisms with apothem 1 and half-height 2: flat sides face ±z,
// and corners lie on the x axis at 2 / sqrt(3).

// Check 3 units from the centre along the normals of four different sides,
// one in each quadrant of the xz plane, at different heights.
@expects(vec4<bool>(true))
fn test_sdf_hexagonal_prism_vec3f_sides() -> vec4<bool> {
    let c = 1.5 * sqrt(3.0);
    let result = vec4f(
            sdf_hexagonal_prism_vec3f(vec3f(0.0, 1.0, 3.0), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(c, -1.0, 1.5), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(-c, 0.0, -1.5), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(-c, 0.5, 1.5), 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0), tolerance, 0.0);
}

// Check beyond the corner on -x, beyond an end, beyond the edge where an end
// meets the side facing -z, and inside at (0.5, 0.5) in the xz plane. There
// the nearest side is the one with outward normal (sqrt(3) / 2, 1 / 2), at
// (3 - sqrt(3)) / 4, nearer than the side facing +z at 0.5.
@expects(vec4<bool>(true))
fn test_sdf_hexagonal_prism_vec3f_corners_and_ends() -> vec4<bool> {
    let result = vec4f(
            sdf_hexagonal_prism_vec3f(vec3f(-3.0, 0.0, 0.0), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.0, -5.0, 0.0), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.0, 3.0, -2.0), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.5, 0.0, 0.5), 1.0, 2.0),
        );
    let expected = vec4f(3.0 - 2.0 / sqrt(3.0), 3.0, sqrt(2.0), (sqrt(3.0) - 3.0) / 4.0);
    return approx_eq_each_vec4f(result, expected, tolerance, 0.0);
}

// Inside near an end; zero apothem, giving the segment along y; and zero
// half-height, giving a flat hexagon, above it and at its centre.
@expects(vec4<bool>(true))
fn test_sdf_hexagonal_prism_vec3f_degenerate() -> vec4<bool> {
    let result = vec4f(
            sdf_hexagonal_prism_vec3f(vec3f(0.0, 1.5, 0.0), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(3.0, 1.0, 4.0), 0.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.0, 2.0, 0.0), 1.0, 0.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.0, 0.0, 0.0), 1.0, 0.0),
        );
    return near_each(result, vec4f(-0.5, 5.0, 2.0, 0.0));
}

// Points on the lines at 60° and 240° from +x in the xz plane, where the
// folding reflects the point. Outside they are nearest a corner, 2 / sqrt(3)
// from the centre; inside, 0.5 from the centre, two sides are equally near.
@expects(vec4<bool>(true))
fn test_sdf_hexagonal_prism_vec3f_fold_lines() -> vec4<bool> {
    let c = 0.5 * sqrt(3.0);
    let result = vec4f(
            sdf_hexagonal_prism_vec3f(vec3f(1.5, 0.5, 3.0 * c), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(-1.5, 0.0, -3.0 * c), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(0.25, 0.0, 0.5 * c), 1.0, 2.0),
            sdf_hexagonal_prism_vec3f(vec3f(-0.25, -1.0, -0.5 * c), 1.0, 2.0),
        );
    let inside = 0.25 * sqrt(3.0) - 1.0;
    return near_each(result, vec4f(3.0 - 2.0 / sqrt(3.0), 3.0 - 2.0 / sqrt(3.0), inside, inside));
}

// Triangular prisms with apothem 1 and half-height 2: one side lies along
// z = -1, between corners at x = ±sqrt(3), and the third corner is at z = 2.

// Check 3 units from the centre along the normal of each side, then beyond
// the corner on +z.
@expects(vec4<bool>(true))
fn test_sdf_triangular_prism_vec3f_sides() -> vec4<bool> {
    let c = 1.5 * sqrt(3.0);
    let result = vec4f(
            sdf_triangular_prism_vec3f(vec3f(0.0, 1.0, -3.0), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(c, -1.0, 1.5), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(-c, 0.0, 1.5), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, 0.5, 5.0), 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, 2.0, 3.0), tolerance, 0.0);
}

// Check 2 units beyond each lower corner, away from the centre; inside near
// the +z corner, where the two sides that meet there are nearer than the
// side along z = -1; and at the centre.
@expects(vec4<bool>(true))
fn test_sdf_triangular_prism_vec3f_corners_and_inside() -> vec4<bool> {
    let c = 2.0 * sqrt(3.0);
    let result = vec4f(
            sdf_triangular_prism_vec3f(vec3f(c, 0.0, -2.0), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(-c, 0.0, -2.0), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, 0.0, 1.5), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, 0.0, 0.0), 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, -0.25, -1.0), tolerance, 0.0);
}

// Beyond the edge where an end meets the side along z = -1; inside near an
// end; zero apothem, giving the segment along y; and zero half-height, giving
// a flat triangle.
@expects(vec4<bool>(true))
fn test_sdf_triangular_prism_vec3f_ends_and_degenerate() -> vec4<bool> {
    let result = vec4f(
            sdf_triangular_prism_vec3f(vec3f(0.0, -3.0, -2.0), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, 1.5, 0.0), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(3.0, -1.0, 4.0), 0.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, -1.0, 0.0), 1.0, 0.0),
        );
    return near_each(result, vec4f(sqrt(2.0), -0.5, 5.0, 1.0));
}

// Points on the lines where the folding reflects the point: the x = 0
// plane, and the lines from the centre toward the lower corners, at -30°
// and 210° from +x in the xz plane. Inside, two sides are equally near, at
// 0.75. The last point is outside on x = 0, 2 below the side along z = -1.
@expects(vec4<bool>(true))
fn test_sdf_triangular_prism_vec3f_fold_lines() -> vec4<bool> {
    let c = 0.25 * sqrt(3.0);
    let result = vec4f(
            sdf_triangular_prism_vec3f(vec3f(c, 0.0, -0.25), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(-c, 1.0, -0.25), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, 0.0, 0.5), 1.0, 2.0),
            sdf_triangular_prism_vec3f(vec3f(0.0, -1.0, -3.0), 1.0, 2.0),
        );
    return near_each(result, vec4f(-0.75, -0.75, -0.75, 2.0));
}

// Square pyramids with half-base 3 and height 4: each sloping face is 5 long
// from base edge to apex, and the face toward +x has outward normal
// (0.8, 0.6, 0).

// Check 2 units out from the middle of a face, toward +x and toward -z;
// beyond a base corner; and beside a sloping edge, whose distance from
// (3, 3, 3) is 9 / sqrt(17).
@expects(vec4<bool>(true))
fn test_sdf_square_pyramid_vec3f_outside() -> vec4<bool> {
    let result = vec4f(
            sdf_square_pyramid_vec3f(vec3f(3.1, 3.2, 0.0), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(0.0, 3.2, -3.1), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(-4.0, -1.0, 5.0), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(3.0, 3.0, -3.0), 3.0, 4.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(2.0, 2.0, sqrt(6.0), 9.0 / sqrt(17.0)),
            tolerance,
            0.0,
        );
}

// Check below the base, above the apex, and inside, nearer the base and
// then nearer a sloping face.
@expects(vec4<bool>(true))
fn test_sdf_square_pyramid_vec3f_base_apex_inside() -> vec4<bool> {
    let result = vec4f(
            sdf_square_pyramid_vec3f(vec3f(1.0, -2.0, -1.0), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(0.0, 6.0, 0.0), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(0.0, 1.0, 0.0), 3.0, 4.0),
            sdf_square_pyramid_vec3f(vec3f(-1.5, 1.0, -2.0), 3.0, 4.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, -1.0, -0.2), tolerance, 0.0);
}

// Beyond a base edge, below the base and outside it, the nearest point is
// on that edge: (5, -1, 0) is (2, -1) from the edge at x = 3. The same
// offset toward -z with the point moved along the edge gives the same
// distance.
@expects(vec2<bool>(true))
fn test_sdf_square_pyramid_vec3f_base_edge() -> vec2<bool> {
    return vec2(
            near(sdf_square_pyramid_vec3f(vec3f(5.0, -1.0, 0.0), 3.0, 4.0), sqrt(5.0), tolerance),
            near(sdf_square_pyramid_vec3f(vec3f(1.0, -1.0, -5.0), 3.0, 4.0), sqrt(5.0), tolerance),
        );
}

// Zero height gives a flat square: check above it, beside it, and at its
// centre. Zero half-base gives the segment from the origin to the apex.
@expects(vec4<bool>(true))
fn test_sdf_square_pyramid_vec3f_degenerate() -> vec4<bool> {
    let result = vec4f(
            sdf_square_pyramid_vec3f(vec3f(1.0, 2.0, -1.0), 3.0, 0.0),
            sdf_square_pyramid_vec3f(vec3f(0.0, 0.0, 5.0), 3.0, 0.0),
            sdf_square_pyramid_vec3f(vec3f(0.0, 0.0, 0.0), 3.0, 0.0),
            sdf_square_pyramid_vec3f(vec3f(3.0, 2.0, 4.0), 0.0, 4.0),
        );
    return near_each(result, vec4f(2.0, 2.0, 0.0, 5.0));
}

// Rhombi with half-diagonals (4, 3): each side is 5 long, and the side in
// the positive quadrant is the line 3x + 4y = 12.

// Check the centre, beyond the middle of a side in the negative quadrant,
// beyond the corner on +x, and inside near that corner.
@expects(vec4<bool>(true))
fn test_sdf_rhombus_vec2f() -> vec4<bool> {
    let half_diagonals = vec2f(4.0, 3.0);
    let result = vec4f(
            sdf_rhombus_vec2f(vec2f(0.0, 0.0), half_diagonals),
            sdf_rhombus_vec2f(vec2f(-4.0, -3.0), half_diagonals),
            sdf_rhombus_vec2f(vec2f(6.0, 0.0), half_diagonals),
            sdf_rhombus_vec2f(vec2f(3.5, 0.0), half_diagonals),
        );
    return approx_eq_each_vec4f(result, vec4f(-2.4, 2.4, 2.0, -0.3), tolerance, 0.0);
}

// One zero half-diagonal gives a segment, with zero distance on it; two give
// a point.
@expects(vec4<bool>(true))
fn test_sdf_rhombus_vec2f_degenerate() -> vec4<bool> {
    let result = vec4f(
            sdf_rhombus_vec2f(vec2f(-2.0, 1.0), vec2f(4.0, 0.0)),
            sdf_rhombus_vec2f(vec2f(0.0, 0.0), vec2f(4.0, 0.0)),
            sdf_rhombus_vec2f(vec2f(3.0, -2.0), vec2f(0.0, 3.0)),
            sdf_rhombus_vec2f(vec2f(3.0, -4.0), vec2f(0.0, 0.0)),
        );
    return near_each(result, vec4f(1.0, 0.0, 3.0, 5.0));
}

// Regular hexagons with apothem 1: flat sides at y = ±1, and corners on the
// x axis at 2 / sqrt(3), then every 60°.

// Check 3 from the centre along the normals of three different sides, in
// different quadrants, and beyond the corner on -x.
@expects(vec4<bool>(true))
fn test_sdf_hexagon_vec2f_outside() -> vec4<bool> {
    let c = 1.5 * sqrt(3.0);
    let result = vec4f(
            sdf_hexagon_vec2f(vec2f(0.0, 3.0), 1.0),
            sdf_hexagon_vec2f(vec2f(-c, -1.5), 1.0),
            sdf_hexagon_vec2f(vec2f(c, -1.5), 1.0),
            sdf_hexagon_vec2f(vec2f(-3.0, 0.0), 1.0),
        );
    return near_each(result, vec4f(2.0, 2.0, 2.0, 3.0 - 2.0 / sqrt(3.0)));
}

// Check points on the 60° and 240° lines, where the folding reflects the
// point: 3 from the centre they are beyond a corner; 0.5 from the centre,
// two sides are equally near.
@expects(vec4<bool>(true))
fn test_sdf_hexagon_vec2f_fold_lines() -> vec4<bool> {
    let c = 0.5 * sqrt(3.0);
    let result = vec4f(
            sdf_hexagon_vec2f(vec2f(1.5, 3.0 * c), 1.0),
            sdf_hexagon_vec2f(vec2f(-1.5, -3.0 * c), 1.0),
            sdf_hexagon_vec2f(vec2f(0.25, 0.5 * c), 1.0),
            sdf_hexagon_vec2f(vec2f(-0.25, -0.5 * c), 1.0),
        );
    let corner = 3.0 - 2.0 / sqrt(3.0);
    let inside = 0.25 * sqrt(3.0) - 1.0;
    return near_each(result, vec4f(corner, corner, inside, inside));
}

// Check the centre and inside near the top side. Zero apothem gives the
// distance to the origin, zero at the origin itself.
@expects(vec4<bool>(true))
fn test_sdf_hexagon_vec2f_inside_and_point() -> vec4<bool> {
    let result = vec4f(
            sdf_hexagon_vec2f(vec2f(0.0, 0.0), 1.0),
            sdf_hexagon_vec2f(vec2f(0.0, 0.9), 1.0),
            sdf_hexagon_vec2f(vec2f(3.0, -4.0), 0.0),
            sdf_hexagon_vec2f(vec2f(0.0, 0.0), 0.0),
        );
    return near_each(result, vec4f(-1.0, -0.1, 5.0, 0.0));
}

// Equilateral triangles with apothem 1: one side along y = -1 between
// corners at x = ±sqrt(3), and the third corner at (0, 2).

// Check 3 from the centre along the normal of each side, and beyond the
// corner on +y.
@expects(vec4<bool>(true))
fn test_sdf_equilateral_triangle_vec2f_outside() -> vec4<bool> {
    let c = 1.5 * sqrt(3.0);
    let result = vec4f(
            sdf_equilateral_triangle_vec2f(vec2f(0.0, -3.0), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(c, 1.5), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(-c, 1.5), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(0.0, 5.0), 1.0),
        );
    return near_each(result, vec4f(2.0, 2.0, 2.0, 3.0));
}

// Check points on the lines from the centre through the lower corners, at
// -30° and 210°, where the folding reflects the point: 2 beyond each corner,
// and 0.5 from the centre, where two sides are equally near. Points on the
// y axis, the other fold line, are in the other tests.
@expects(vec4<bool>(true))
fn test_sdf_equilateral_triangle_vec2f_fold_lines() -> vec4<bool> {
    let c = 0.25 * sqrt(3.0);
    let result = vec4f(
            sdf_equilateral_triangle_vec2f(vec2f(2.0 * sqrt(3.0), -2.0), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(-2.0 * sqrt(3.0), -2.0), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(c, -0.25), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(-c, -0.25), 1.0),
        );
    return near_each(result, vec4f(2.0, 2.0, -0.75, -0.75));
}

// Check the centre and inside on the y axis, nearer the two upper sides than
// the lower one. Zero apothem gives the distance to the origin, zero at the
// origin itself.
@expects(vec4<bool>(true))
fn test_sdf_equilateral_triangle_vec2f_inside_and_point() -> vec4<bool> {
    let result = vec4f(
            sdf_equilateral_triangle_vec2f(vec2f(0.0, 0.0), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(0.0, 0.5), 1.0),
            sdf_equilateral_triangle_vec2f(vec2f(3.0, 4.0), 0.0),
            sdf_equilateral_triangle_vec2f(vec2f(0.0, 0.0), 0.0),
        );
    return near_each(result, vec4f(-1.0, -0.75, 5.0, 0.0));
}
