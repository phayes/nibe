// Generated from src/shaders/sdf/gradient.test.wesl.j2. Do not edit.
// Check distances and gradients against hand-calculated values, and check
// gradients against central differences of the scalar distance functions in
// `sdf::primitives` and `sdf::operators`.
//
// Hand-calculated values use an absolute tolerance of 1e-6: the inputs are
// near 1, so a few ULP of rounding stays well below it. Where the result is
// chosen directly, such as a face normal, the test expects it
// exactly. Every comparison is NaN-safe: exact ones go through `@expects`,
// and ranges through `within`, which compares integer keys.
//
// Central differences use a step of 1/64, exact in `f32`. Their truncation
// error is about step^2 / 6 times the third derivative of the distance. The
// points are chosen at least 0.1 from every kink and 0.5 from every centre of
// curvature, where that derivative is at most about 10, giving an error below
// 5e-4. Rounding adds about 1e-7 / step, or 7e-6. A tolerance of 1e-3 covers
// both.
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f,
    encode_ordered_vec4f
};
import nibe_gpu::sdf::gradient::{
    sdf_circle_grad_vec2f,
    sdf_rounded_box_grad_vec2f,
    sdf_rounded_box_grad_vec3f,
    sdf_smooth_intersection_grad_vec3f,
    sdf_smooth_intersection_grad_vec4f,
    sdf_smooth_subtraction_grad_vec3f,
    sdf_smooth_subtraction_grad_vec4f,
    sdf_smooth_union_grad_vec3f,
    sdf_smooth_union_grad_vec4f,
    sdf_sphere_grad_vec3f
};
import nibe_gpu::sdf::operators::{
    sdf_smooth_intersection_f32,
    sdf_smooth_subtraction_f32,
    sdf_smooth_union_f32
};
import nibe_gpu::sdf::primitives::{
    sdf_circle_vec2f,
    sdf_rounded_box_vec2f,
    sdf_rounded_box_vec3f,
    sdf_sphere_vec3f
};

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

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec2f(value: vec2f, expected: vec2f, tolerance: f32) -> bool {
    return within_vec2f(value, expected - vec2f(tolerance), expected + vec2f(tolerance));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec3f(value: vec3f, expected: vec3f, tolerance: f32) -> bool {
    return within_vec3f(value, expected - vec3f(tolerance), expected + vec3f(tolerance));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec4f(value: vec4f, low: vec4f, high: vec4f) -> bool {
    let key = encode_ordered_vec4f(value);
    return all(key >= encode_ordered_vec4f(low)) && all(key <= encode_ordered_vec4f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec4f(value: vec4f, expected: vec4f, tolerance: f32) -> bool {
    return within_vec4f(value, expected - vec4f(tolerance), expected + vec4f(tolerance));
}

const tolerance = 0.000001;
const fd_step = 0.015625;
const difference_tolerance = 0.001;

// Circles and spheres.

// Check a circle from outside, inside, and from a negative-coordinate side.
@expects(vec3<bool>(true))
fn test_sdf_circle_grad_vec2f() -> vec3<bool> {
    return vec3(
            near_vec3f(
                sdf_circle_grad_vec2f(vec2f(3.0, 4.0), 2.0),
                vec3f(3.0, 0.6, 0.8),
                tolerance,
            ),
            near_vec3f(
                sdf_circle_grad_vec2f(vec2f(-0.3, 0.4), 1.0),
                vec3f(-0.5, -0.6, 0.8),
                tolerance,
            ),
            near_vec3f(
                sdf_circle_grad_vec2f(vec2f(-5.0, -12.0), 1.0),
                vec3f(12.0, -5.0 / 13.0, -12.0 / 13.0),
                tolerance,
            ),
        );
}

// At the centre, the gradient is zero.
@expects(vec3f(-2.0, 0.0, 0.0))
fn test_sdf_circle_grad_centre_vec2f() -> vec3f {
    return sdf_circle_grad_vec2f(vec2f(0.0), 2.0);
}

// Check a sphere from outside, inside, and from negative coordinates.
@expects(vec3<bool>(true))
fn test_sdf_sphere_grad_vec3f() -> vec3<bool> {
    return vec3(
            near_vec4f(
                sdf_sphere_grad_vec3f(vec3f(2.0, 3.0, 6.0), 1.0),
                vec4f(6.0, 2.0 / 7.0, 3.0 / 7.0, 6.0 / 7.0),
                tolerance,
            ),
            near_vec4f(
                sdf_sphere_grad_vec3f(vec3f(0.0, 0.0, 0.5), 1.0),
                vec4f(-0.5, 0.0, 0.0, 1.0),
                tolerance,
            ),
            near_vec4f(
                sdf_sphere_grad_vec3f(vec3f(-0.6, 0.0, -0.8), 2.0),
                vec4f(-1.0, -0.6, 0.0, -0.8),
                tolerance,
            ),
        );
}

// At the centre, the gradient is zero.
@expects(vec4f(-1.0, 0.0, 0.0, 0.0))
fn test_sdf_sphere_grad_centre_vec3f() -> vec4f {
    return sdf_sphere_grad_vec3f(vec3f(0.0), 1.0);
}

// A point 1e-17 from the centre is below the 4.4e-16 cutoff and gets a zero
// gradient, exactly.
@expects(vec4f(-1.0, 0.0, 0.0, 0.0))
fn test_sdf_sphere_grad_below_cutoff_vec3f() -> vec4f {
    return sdf_sphere_grad_vec3f(vec3f(0.00000000000000001, 0.0, 0.0), 1.0);
}

// A point 1e-12 from the centre is above the cutoff and gets a unit gradient.
@expects(true)
fn test_sdf_sphere_grad_above_cutoff_vec3f() -> bool {
    return near_vec4f(
            sdf_sphere_grad_vec3f(vec3f(0.0, -0.000000000001, 0.0), 1.0),
            vec4f(-1.0, 0.0, -1.0, 0.0),
            tolerance,
        );
}

// Central differences of `sdf_sphere_vec3f` at a point off the axes.
fn sphere_difference(p: vec3f) -> vec3f {
    let dx = vec3f(fd_step, 0.0, 0.0);
    let dy = vec3f(0.0, fd_step, 0.0);
    let dz = vec3f(0.0, 0.0, fd_step);
    return vec3f(
            sdf_sphere_vec3f(p + dx, 1.0) - sdf_sphere_vec3f(p - dx, 1.0),
            sdf_sphere_vec3f(p + dy, 1.0) - sdf_sphere_vec3f(p - dy, 1.0),
            sdf_sphere_vec3f(p + dz, 1.0) - sdf_sphere_vec3f(p - dz, 1.0),
        ) / (2.0 * fd_step);
}

@expects(true)
fn test_sdf_sphere_grad_matches_differences_vec3f() -> bool {
    let p = vec3f(0.7, -1.3, 0.4);
    return near_vec3f(
            sdf_sphere_grad_vec3f(p, 1.0).yzw,
            sphere_difference(p),
            difference_tolerance,
        );
}

// 2D rounded boxes. Most tests use half extents (2, 1) and radius 0.25, so
// the box the rounding shrinks to has half extents (1.75, 0.75).

// Beyond the x face, beyond a rounded corner, and beyond the opposite
// corner with negative coordinates.
@expects(vec3<bool>(true))
fn test_sdf_rounded_box_grad_outside_vec2f() -> vec3<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec3(
            near_vec3f(
                sdf_rounded_box_grad_vec2f(vec2f(3.0, 0.2), half_extents, 0.25),
                vec3f(1.0, 1.0, 0.0),
                tolerance,
            ),
            near_vec3f(
                sdf_rounded_box_grad_vec2f(vec2f(2.35, 1.55), half_extents, 0.25),
                vec3f(0.75, 0.6, 0.8),
                tolerance,
            ),
            near_vec3f(
                sdf_rounded_box_grad_vec2f(vec2f(-2.35, -1.55), half_extents, 0.25),
                vec3f(0.75, -0.6, -0.8),
                tolerance,
            ),
        );
}

// Inside, nearest an x face and nearest a negative y face: the gradient is
// that face's normal, exactly.
@expects(array<f32, 4>(1.0, 0.0, 0.0, -1.0))
fn test_sdf_rounded_box_grad_inside_normals_vec2f() -> array<f32, 4> {
    let half_extents = vec2f(2.0, 1.0);
    let near_x = sdf_rounded_box_grad_vec2f(vec2f(1.5, 0.1), half_extents, 0.25);
    let near_negative_y = sdf_rounded_box_grad_vec2f(vec2f(0.3, -0.6), half_extents, 0.25);
    return array<f32, 4>(near_x.y, near_x.z, near_negative_y.y, near_negative_y.z);
}

// The distances at the same two points.
@expects(vec2<bool>(true))
fn test_sdf_rounded_box_grad_inside_distances_vec2f() -> vec2<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec2(
            near(
                sdf_rounded_box_grad_vec2f(vec2f(1.5, 0.1), half_extents, 0.25).x,
                -0.5,
                tolerance,
            ),
            near(
                sdf_rounded_box_grad_vec2f(vec2f(0.3, -0.6), half_extents, 0.25).x,
                -0.4,
                tolerance,
            ),
        );
}

// Inside the rounded corner of a box with half extents (2, 1) and radius
// 0.75, the gradient points from the shrunken box's corner (1.25, 0.25)
// towards the nearest surface point.
@expects(true)
fn test_sdf_rounded_box_grad_inside_corner_vec2f() -> bool {
    return near_vec3f(
            sdf_rounded_box_grad_vec2f(vec2f(1.61, 0.73), vec2f(2.0, 1.0), 0.75),
            vec3f(-0.15, 0.6, 0.8),
            tolerance,
        );
}

// At the centre, the y faces are nearest and the zero x coordinate counts
// as positive. At (1, 0) and on the diagonal at (-1.25, 0.25), an x face and
// a y face are equally near, and the x face wins.
@expects(array<f32, 9>(-1.0, 0.0, 1.0, -1.0, 1.0, 0.0, -0.75, -1.0, 0.0))
fn test_sdf_rounded_box_grad_ties_vec2f() -> array<f32, 9> {
    let half_extents = vec2f(2.0, 1.0);
    let centre = sdf_rounded_box_grad_vec2f(vec2f(0.0), half_extents, 0.25);
    let on_axis = sdf_rounded_box_grad_vec2f(vec2f(1.0, 0.0), half_extents, 0.25);
    let diagonal = sdf_rounded_box_grad_vec2f(vec2f(-1.25, 0.25), half_extents, 0.25);
    return array<f32, 9>(
            centre.x,
            centre.y,
            centre.z,
            on_axis.x,
            on_axis.y,
            on_axis.z,
            diagonal.x,
            diagonal.y,
            diagonal.z,
        );
}

// With zero radius the box has sharp corners, and the gradient beyond a
// corner points away from it.
@expects(true)
fn test_sdf_rounded_box_grad_zero_radius_vec2f() -> bool {
    return near_vec3f(
            sdf_rounded_box_grad_vec2f(vec2f(-5.0, 5.0), vec2f(2.0, 1.0), 0.0),
            vec3f(5.0, -0.6, 0.8),
            tolerance,
        );
}

// With the largest radius the shrunken box is a segment along x, and the
// shape is a capsule. Beside the segment the gradient is the y normal; past
// its end it points away from the end.
@expects(vec2<bool>(true))
fn test_sdf_rounded_box_grad_largest_radius_vec2f() -> vec2<bool> {
    let half_extents = vec2f(2.0, 1.0);
    return vec2(
            near_vec3f(
                sdf_rounded_box_grad_vec2f(vec2f(0.5, -0.3), half_extents, 1.0),
                vec3f(-0.7, 0.0, -1.0),
                tolerance,
            ),
            near_vec3f(
                sdf_rounded_box_grad_vec2f(vec2f(1.3, 0.4), half_extents, 1.0),
                vec3f(-0.5, 0.6, 0.8),
                tolerance,
            ),
        );
}

// The documented cutoff: a sharp box of half extents 1e-17, with the point
// outside it by (3e-17, 4e-17), is below the 4.4e-16 threshold and gets the
// nearest face's normal, exactly. Outside by (3e-15, 4e-15), above the
// threshold, it gets the corner direction.
@expects(vec2f(0.0, 1.0))
fn test_sdf_rounded_box_grad_below_cutoff_vec2f() -> vec2f {
    return sdf_rounded_box_grad_vec2f(
            vec2f(0.00000000000000004, 0.00000000000000005),
            vec2f(0.00000000000000001),
            0.0,
        ).yz;
}

@expects(true)
fn test_sdf_rounded_box_grad_above_cutoff_vec2f() -> bool {
    return near_vec2f(
            sdf_rounded_box_grad_vec2f(vec2f(0.000000000000003, 0.000000000000004), vec2f(0.0), 0.0)
                .yz,
            vec2f(0.6, 0.8),
            tolerance,
        );
}

// Central differences of a rounded box with half extents (2, 1).
fn rounded_box_difference_vec2f(p: vec2f, radius: f32) -> vec2f {
    let half_extents = vec2f(2.0, 1.0);
    let dx = vec2f(fd_step, 0.0);
    let dy = vec2f(0.0, fd_step);
    return vec2f(
            sdf_rounded_box_vec2f(p + dx, half_extents, radius)
            - sdf_rounded_box_vec2f(p - dx, half_extents, radius),
            sdf_rounded_box_vec2f(p + dy, half_extents, radius)
            - sdf_rounded_box_vec2f(p - dy, half_extents, radius),
        ) / (2.0 * fd_step);
}

// Beyond a rounded corner and inside nearest an x face, with radius 0.25;
// inside a rounded corner, with radius 0.75.
@expects(vec3<bool>(true))
fn test_sdf_rounded_box_grad_matches_differences_vec2f() -> vec3<bool> {
    let half_extents = vec2f(2.0, 1.0);
    let corner = vec2f(2.3, -1.4);
    let inside = vec2f(-1.2, 0.1);
    let inside_corner = vec2f(-1.61, 0.73);
    return vec3(
            near_vec2f(
                sdf_rounded_box_grad_vec2f(corner, half_extents, 0.25).yz,
                rounded_box_difference_vec2f(corner, 0.25),
                difference_tolerance,
            ),
            near_vec2f(
                sdf_rounded_box_grad_vec2f(inside, half_extents, 0.25).yz,
                rounded_box_difference_vec2f(inside, 0.25),
                difference_tolerance,
            ),
            near_vec2f(
                sdf_rounded_box_grad_vec2f(inside_corner, half_extents, 0.75).yz,
                rounded_box_difference_vec2f(inside_corner, 0.75),
                difference_tolerance,
            ),
        );
}

// 3D rounded boxes. Most tests use half extents (2, 1, 1.5) and radius
// 0.25, so the box the rounding shrinks to has half extents (1.75, 0.75, 1.25).

// Beyond a rounded edge, and beyond a rounded corner with mixed signs.
@expects(vec2<bool>(true))
fn test_sdf_rounded_box_grad_outside_vec3f() -> vec2<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    return vec2(
            near_vec4f(
                sdf_rounded_box_grad_vec3f(vec3f(2.35, 0.2, 2.05), half_extents, 0.25),
                vec4f(0.75, 0.6, 0.0, 0.8),
                tolerance,
            ),
            near_vec4f(
                sdf_rounded_box_grad_vec3f(vec3f(-2.23, 1.35, -1.89), half_extents, 0.25),
                vec4f(0.75, -0.48, 0.6, -0.64),
                tolerance,
            ),
        );
}

// Inside, the gradient is the normal of the nearest face, exactly. At the
// centre the y faces are nearest. At (-1, 0, 0) an x face and a y face are
// equally near; at (1, 0, 0.5) all three are; at (0.5, 0, 0.5) a y face and a
// z face are. Near (0, 0, -1) a z face is nearest.
@expects(
    array<f32, 15>(0.0, 1.0, 0.0, -1.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, -1.0),
)
fn test_sdf_rounded_box_grad_faces_vec3f() -> array<f32, 15> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    let centre = sdf_rounded_box_grad_vec3f(vec3f(0.0), half_extents, 0.25).yzw;
    let x_y = sdf_rounded_box_grad_vec3f(vec3f(-1.0, 0.0, 0.0), half_extents, 0.25).yzw;
    let x_y_z = sdf_rounded_box_grad_vec3f(vec3f(1.0, 0.0, 0.5), half_extents, 0.25).yzw;
    let y_z = sdf_rounded_box_grad_vec3f(vec3f(0.5, 0.0, 0.5), half_extents, 0.25).yzw;
    let z = sdf_rounded_box_grad_vec3f(vec3f(0.0, 0.0, -1.0), half_extents, 0.25).yzw;
    return array<f32, 15>(
            centre.x,
            centre.y,
            centre.z,
            x_y.x,
            x_y.y,
            x_y.z,
            x_y_z.x,
            x_y_z.y,
            x_y_z.z,
            y_z.x,
            y_z.y,
            y_z.z,
            z.x,
            z.y,
            z.z,
        );
}

// The distances at the face test points above, which are exact in `f32`:
// -1 at the centre and at the tie points, and -0.5 near the z face.
@expects(vec3f(-1.0, -1.0, -0.5))
fn test_sdf_rounded_box_grad_inside_distances_vec3f() -> vec3f {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    return vec3f(
            sdf_rounded_box_grad_vec3f(vec3f(0.0), half_extents, 0.25).x,
            sdf_rounded_box_grad_vec3f(vec3f(1.0, 0.0, 0.5), half_extents, 0.25).x,
            sdf_rounded_box_grad_vec3f(vec3f(0.0, 0.0, -1.0), half_extents, 0.25).x,
        );
}

// Inside a rounded edge of a box with radius 0.75, whose shrunken box has
// half extents (1.25, 0.25, 0.75): the gradient points from that box's edge
// towards the nearest surface point.
@expects(true)
fn test_sdf_rounded_box_grad_inside_edge_vec3f() -> bool {
    return near_vec4f(
            sdf_rounded_box_grad_vec3f(vec3f(1.61, -0.73, 0.55), vec3f(2.0, 1.0, 1.5), 0.75),
            vec4f(-0.15, 0.6, -0.8, 0.0),
            tolerance,
        );
}

// With zero radius, beyond a sharp corner.
@expects(true)
fn test_sdf_rounded_box_grad_zero_radius_vec3f() -> bool {
    return near_vec4f(
            sdf_rounded_box_grad_vec3f(vec3f(4.0, -3.0, 2.5), vec3f(2.0, 1.0, 1.5), 0.0),
            vec4f(3.0, 2.0 / 3.0, -2.0 / 3.0, 1.0 / 3.0),
            tolerance,
        );
}

// With the largest radius the shrunken box is a rectangle in the xz plane.
// Above it the gradient is the y normal.
@expects(true)
fn test_sdf_rounded_box_grad_largest_radius_vec3f() -> bool {
    return near_vec4f(
            sdf_rounded_box_grad_vec3f(vec3f(0.5, 0.3, -0.2), vec3f(2.0, 1.0, 1.5), 1.0),
            vec4f(-0.7, 0.0, 1.0, 0.0),
            tolerance,
        );
}

// Central differences of a rounded box with half extents (2, 1, 1.5).
fn rounded_box_difference_vec3f(p: vec3f, radius: f32) -> vec3f {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    let dx = vec3f(fd_step, 0.0, 0.0);
    let dy = vec3f(0.0, fd_step, 0.0);
    let dz = vec3f(0.0, 0.0, fd_step);
    return vec3f(
            sdf_rounded_box_vec3f(p + dx, half_extents, radius)
            - sdf_rounded_box_vec3f(p - dx, half_extents, radius),
            sdf_rounded_box_vec3f(p + dy, half_extents, radius)
            - sdf_rounded_box_vec3f(p - dy, half_extents, radius),
            sdf_rounded_box_vec3f(p + dz, half_extents, radius)
            - sdf_rounded_box_vec3f(p - dz, half_extents, radius),
        ) / (2.0 * fd_step);
}

// Beyond a rounded edge and inside nearest a z face, with radius 0.25;
// inside a rounded edge, with radius 0.75.
@expects(vec3<bool>(true))
fn test_sdf_rounded_box_grad_matches_differences_vec3f() -> vec3<bool> {
    let half_extents = vec3f(2.0, 1.0, 1.5);
    let edge = vec3f(2.3, 0.2, -1.7);
    let inside = vec3f(0.3, 0.1, 1.0);
    let inside_edge = vec3f(1.61, -0.73, -0.55);
    return vec3(
            near_vec3f(
                sdf_rounded_box_grad_vec3f(edge, half_extents, 0.25).yzw,
                rounded_box_difference_vec3f(edge, 0.25),
                difference_tolerance,
            ),
            near_vec3f(
                sdf_rounded_box_grad_vec3f(inside, half_extents, 0.25).yzw,
                rounded_box_difference_vec3f(inside, 0.25),
                difference_tolerance,
            ),
            near_vec3f(
                sdf_rounded_box_grad_vec3f(inside_edge, half_extents, 0.75).yzw,
                rounded_box_difference_vec3f(inside_edge, 0.75),
                difference_tolerance,
            ),
        );
}

// Smooth operators on made-up inputs, with width 1. In the blend, the
// inputs are 0.5 apart, so the blend factor is 0.25 or 0.75 and the
// distance moves by 0.5^2 / 4 = 0.0625. The input gradients there are not
// parallel, so swapping the weights or dropping the sign of `b` changes the
// result.

// Outside the blend each union returns the nearer input unchanged; inside it
// mixes the gradients 1:3 towards the nearer shape.
@expects(vec3<bool>(true))
fn test_sdf_smooth_union_grad_vec4f() -> vec3<bool> {
    let a = vec4f(0.2, 1.0, 0.0, 0.0);
    let b = vec4f(2.0, 0.0, 1.0, 0.0);
    return vec3(
            near_vec4f(sdf_smooth_union_grad_vec4f(a, b, 1.0), a, tolerance),
            near_vec4f(sdf_smooth_union_grad_vec4f(b, a, 1.0), a, tolerance),
            near_vec4f(
                sdf_smooth_union_grad_vec4f(
                    vec4f(0.5, 1.0, 0.0, 0.0),
                    vec4f(0.0, 0.0, 1.0, 0.0),
                    1.0,
                ),
                vec4f(-0.0625, 0.25, 0.75, 0.0),
                tolerance,
            ),
        );
}

// Equal distances with opposite gradients blend to a zero gradient.
@expects(vec3<bool>(true))
fn test_sdf_smooth_union_grad_vec3f() -> vec3<bool> {
    let a = vec3f(0.2, 0.6, 0.8);
    let b = vec3f(2.0, 0.0, -1.0);
    return vec3(
            near_vec3f(sdf_smooth_union_grad_vec3f(a, b, 1.0), a, tolerance),
            near_vec3f(
                sdf_smooth_union_grad_vec3f(vec3f(0.5, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), 1.0),
                vec3f(-0.0625, 0.25, 0.75),
                tolerance,
            ),
            near_vec3f(
                sdf_smooth_union_grad_vec3f(vec3f(0.3, 1.0, 0.0), vec3f(0.3, -1.0, 0.0), 1.0),
                vec3f(0.05, 0.0, 0.0),
                tolerance,
            ),
        );
}

// Outside the blend each intersection returns the farther input unchanged;
// inside it mixes the gradients 3:1 towards the farther shape.
@expects(vec3<bool>(true))
fn test_sdf_smooth_intersection_grad_vec4f() -> vec3<bool> {
    let a = vec4f(0.2, 1.0, 0.0, 0.0);
    let b = vec4f(2.0, 0.0, 1.0, 0.0);
    return vec3(
            near_vec4f(sdf_smooth_intersection_grad_vec4f(a, b, 1.0), b, tolerance),
            near_vec4f(sdf_smooth_intersection_grad_vec4f(b, a, 1.0), b, tolerance),
            near_vec4f(
                sdf_smooth_intersection_grad_vec4f(
                    vec4f(0.5, 1.0, 0.0, 0.0),
                    vec4f(0.0, 0.0, 0.0, 1.0),
                    1.0,
                ),
                vec4f(0.5625, 0.75, 0.0, 0.25),
                tolerance,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_sdf_smooth_intersection_grad_vec3f() -> vec2<bool> {
    let a = vec3f(0.2, 0.6, 0.8);
    let b = vec3f(2.0, 0.0, -1.0);
    return vec2(
            near_vec3f(sdf_smooth_intersection_grad_vec3f(a, b, 1.0), b, tolerance),
            near_vec3f(
                sdf_smooth_intersection_grad_vec3f(vec3f(0.5, 1.0, 0.0), vec3f(0.0, 0.0, 1.0), 1.0),
                vec3f(0.5625, 0.75, 0.25),
                tolerance,
            ),
        );
}

// Far from the cut, a subtraction returns `a` unchanged. Deep in the cut it
// returns `b` with its distance and gradient negated. In the blend it mixes
// `a`'s gradient 3:1 with the negated gradient of `b`.
@expects(vec3<bool>(true))
fn test_sdf_smooth_subtraction_grad_vec4f() -> vec3<bool> {
    let a = vec4f(0.5, 1.0, 0.0, 0.0);
    return vec3(
            near_vec4f(
                sdf_smooth_subtraction_grad_vec4f(a, vec4f(3.0, 0.0, 1.0, 0.0), 1.0),
                a,
                tolerance,
            ),
            near_vec4f(
                sdf_smooth_subtraction_grad_vec4f(a, vec4f(-2.0, 0.0, 1.0, 0.0), 1.0),
                vec4f(2.0, 0.0, -1.0, 0.0),
                tolerance,
            ),
            near_vec4f(
                sdf_smooth_subtraction_grad_vec4f(a, vec4f(0.0, 0.0, 1.0, 0.0), 1.0),
                vec4f(0.5625, 0.75, -0.25, 0.0),
                tolerance,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_sdf_smooth_subtraction_grad_vec3f() -> vec3<bool> {
    let a = vec3f(0.5, 0.6, 0.8);
    return vec3(
            near_vec3f(
                sdf_smooth_subtraction_grad_vec3f(a, vec3f(3.0, 0.0, 1.0), 1.0),
                a,
                tolerance,
            ),
            near_vec3f(
                sdf_smooth_subtraction_grad_vec3f(a, vec3f(-2.0, 0.0, 1.0), 1.0),
                vec3f(2.0, 0.0, -1.0),
                tolerance,
            ),
            near_vec3f(
                sdf_smooth_subtraction_grad_vec3f(a, vec3f(0.0, 0.0, 1.0), 1.0),
                vec3f(0.5625, 0.45, 0.35),
                tolerance,
            ),
        );
}

// Smooth operators on real shapes, against central differences of the same
// scene built from the scalar functions. Each point lies in the blend.

// A unit circle joined with a circle of radius 0.6 at (1.2, 0), width 0.5.
fn union_scene(p: vec2f) -> f32 {
    return sdf_smooth_union_f32(
            sdf_circle_vec2f(p, 1.0),
            sdf_circle_vec2f(p - vec2f(1.2, 0.0), 0.6),
            0.5,
        );
}

fn union_scene_grad(p: vec2f) -> vec3f {
    return sdf_smooth_union_grad_vec3f(
            sdf_circle_grad_vec2f(p, 1.0),
            sdf_circle_grad_vec2f(p - vec2f(1.2, 0.0), 0.6),
            0.5,
        );
}

@expects(true)
fn test_sdf_smooth_union_grad_matches_differences_vec3f() -> bool {
    let p = vec2f(0.9, 0.7);
    let dx = vec2f(fd_step, 0.0);
    let dy = vec2f(0.0, fd_step);
    let difference =
        vec2f(union_scene(p + dx) - union_scene(p - dx), union_scene(p + dy) - union_scene(p - dy))
        / (2.0 * fd_step);
    return near_vec2f(union_scene_grad(p).yz, difference, difference_tolerance);
}

// A unit sphere intersected with a sphere of radius 0.7 at (0.8, 0.3, 0), width 0.3.
fn intersection_scene(p: vec3f) -> f32 {
    return sdf_smooth_intersection_f32(
            sdf_sphere_vec3f(p, 1.0),
            sdf_sphere_vec3f(p - vec3f(0.8, 0.3, 0.0), 0.7),
            0.3,
        );
}

@expects(true)
fn test_sdf_smooth_intersection_grad_matches_differences_vec4f() -> bool {
    let p = vec3f(0.5, 0.6, 0.3);
    let common_part = sdf_smooth_intersection_grad_vec4f(
            sdf_sphere_grad_vec3f(p, 1.0),
            sdf_sphere_grad_vec3f(p - vec3f(0.8, 0.3, 0.0), 0.7),
            0.3,
        );
    let dx = vec3f(fd_step, 0.0, 0.0);
    let dy = vec3f(0.0, fd_step, 0.0);
    let dz = vec3f(0.0, 0.0, fd_step);
    let difference = vec3f(
            intersection_scene(p + dx) - intersection_scene(p - dx),
            intersection_scene(p + dy) - intersection_scene(p - dy),
            intersection_scene(p + dz) - intersection_scene(p - dz),
        ) / (2.0 * fd_step);
    return near_vec3f(common_part.yzw, difference, difference_tolerance);
}

// A unit sphere with a sphere of radius 0.5 at (1, 0, 0) cut out, width 0.4.
fn subtraction_scene(p: vec3f) -> f32 {
    return sdf_smooth_subtraction_f32(
            sdf_sphere_vec3f(p, 1.0),
            sdf_sphere_vec3f(p - vec3f(1.0, 0.0, 0.0), 0.5),
            0.4,
        );
}

fn subtraction_scene_grad(p: vec3f) -> vec4f {
    return sdf_smooth_subtraction_grad_vec4f(
            sdf_sphere_grad_vec3f(p, 1.0),
            sdf_sphere_grad_vec3f(p - vec3f(1.0, 0.0, 0.0), 0.5),
            0.4,
        );
}

@expects(true)
fn test_sdf_smooth_subtraction_grad_matches_differences_vec4f() -> bool {
    let p = vec3f(0.6, 0.55, 0.1);
    let dx = vec3f(fd_step, 0.0, 0.0);
    let dy = vec3f(0.0, fd_step, 0.0);
    let dz = vec3f(0.0, 0.0, fd_step);
    let difference = vec3f(
            subtraction_scene(p + dx) - subtraction_scene(p - dx),
            subtraction_scene(p + dy) - subtraction_scene(p - dy),
            subtraction_scene(p + dz) - subtraction_scene(p - dz),
        ) / (2.0 * fd_step);
    return near_vec3f(subtraction_scene_grad(p).yzw, difference, difference_tolerance);
}

// Gradient length on real shapes: 1 outside the blend, and shorter inside
// it, where the input gradients point in different directions. The blend
// points are those of the difference tests above, where the lengths are
// about 0.66 for the subtraction and 0.79 for the union.
@expects(vec4<bool>(true))
fn test_sdf_smooth_grad_lengths() -> vec4<bool> {
    let union_outside = length(union_scene_grad(vec2f(-1.5, 0.2)).yz);
    let union_inside = length(union_scene_grad(vec2f(0.9, 0.7)).yz);
    let cut_outside = length(subtraction_scene_grad(vec3f(-0.6, 0.5, 0.3)).yzw);
    let cut_inside = length(subtraction_scene_grad(vec3f(0.6, 0.55, 0.1)).yzw);
    return vec4(
            near(union_outside, 1.0, tolerance),
            within(union_inside, 0.0, 0.99),
            near(cut_outside, 1.0, tolerance),
            within(cut_inside, 0.0, 0.9),
        );
}
