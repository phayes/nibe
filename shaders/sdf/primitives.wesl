// Generated from src/shaders/sdf/primitives.wesl.j2. Do not edit.
//! Measure how far a point is from a basic 2D or 3D shape. Signed distance
//! functions (SDFs) are useful for drawing outlines, testing collisions, and
//! ray marching: moving along a ray in steps based on the distance to a surface.
//!
//! Each function returns a negative distance inside the shape, zero on its
//! surface, and positive outside, in the units of `point`. The result is the
//! exact distance unless the function says it is a bound: a value with the
//! right sign that is never larger in magnitude than the true distance, so a
//! ray-marching step of that size never crosses the surface.
//!
//! Most shapes sit at the origin, aligned with the axes; the torus and the
//! cylinders without endpoints run along y. The capsule, oriented box and
//! oriented cylinder instead take endpoints `a` and `b` in the same frame as
//! `point`. To place a shape elsewhere, pass the point in the shape's own
//! frame: `point - centre` to move it, `transpose(rotation) * (point - centre)`
//! to rotate it with an orthonormal matrix. For a uniform scale `s > 0`, pass
//! `point / s` and multiply the result by `s`.
//!
//! This example places a unit sphere at `centre` and a box beside it.
//! Taking the smaller distance combines the two shapes:
//!
//! ```wesl
//! import nibe_gpu::sdf::primitives::{sdf_box_vec3f, sdf_sphere_vec3f};
//!
//! // Negative inside either shape; zero on their surfaces.
//! fn scene(point: vec3f, centre: vec3f) -> f32 {
//!     let ball = sdf_sphere_vec3f(point - centre, 1.0);
//!     let block = sdf_box_vec3f(point - centre - vec3f(2.0, 0.0, 0.0), vec3f(0.5));
//!     return min(ball, block);
//! }
//! ```
//!
//! Rounding error is a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place)
//! (steps between representable numbers) at the largest coordinate or size
//! involved. Close to a large or distant shape's surface, this error can be
//! large compared with the small distance being measured.

import nibe_gpu::geom::segment::{segment_distance_vec2f, segment_distance_vec3f};

/// Returns the signed distance from `point` to a circle with the given
/// `radius`, centred on the origin.
///
/// With zero radius, this is the distance to the origin. A negative radius
/// describes no surface: the result is `length(point) + abs(radius)`, which
/// is positive everywhere and is not a distance to a shape.
///
/// @family sdf_circle
/// @variant type=vec2f
@must_use public fn sdf_circle_vec2f(point: vec2f, radius: f32) -> f32 {
    return length(point) - radius;
}

/// Returns the signed distance from `point` to an axis-aligned box.
/// `half_extents` gives the distance from its centre at the origin to each
/// face, so the full size along each axis is twice that component.
///
/// Every component of `half_extents` must be nonnegative. A zero component
/// makes the box flat, with no interior and no negative distances.
///
/// @family sdf_box
/// @variant type=vec2f
@must_use public fn sdf_box_vec2f(point: vec2f, half_extents: vec2f) -> f32 {
    // Positive gaps measure how far the point extends beyond the box on
    // each axis. Combine them for the outside distance; inside, use the
    // negative gap to the nearest face.
    let gap = abs(point) - half_extents;
    return length(max(gap, vec2f(0.0))) + min(max(gap.x, gap.y), 0.0);
}

/// Returns the signed distance from `point` to a box with rounded corners.
/// The box is centred on the origin and aligned with the coordinate axes.
///
/// `half_extents` sets the outer size: the shape reaches that far from the
/// centre along each axis. `radius` controls the inward rounding
/// of the box, without enlarging the box. Zero radius gives `sdf_box`.
///
/// `radius` must be nonnegative and no greater than the smallest component
/// of `half_extents`.
///
/// @family sdf_rounded_box
/// @variant type=vec2f
@must_use public fn sdf_rounded_box_vec2f(point: vec2f, half_extents: vec2f, radius: f32) -> f32 {
    // Round a smaller box outward to keep the requested outer dimensions.
    return sdf_box_vec2f(point, half_extents - radius) - radius;
}

/// Returns the signed distance from `point` to an infinite line. The negative
/// side is a half-plane: everything on the side opposite `normal`.
///
/// This is not a line segment. For a segment, use `sdf_capsule` with a
/// `radius` of zero.
///
/// `normal` must have length 1 and points toward the side with positive results.
/// The result is `dot(point, normal) + offset`: zero on the boundary,
/// positive on the side `normal` points toward, and negative on the other side.
/// `offset` is the result at the origin.
///
/// @family sdf_line
/// @variant type=vec2f
@must_use public fn sdf_line_vec2f(point: vec2f, normal: vec2f, offset: f32) -> f32 {
    return dot(point, normal) + offset;
}

/// Returns the signed distance from `point` to a capsule, a segment with
/// rounded ends. The capsule contains all points within `radius` of the
/// segment from `a` to `b`.
///
/// `radius` must be nonnegative. Zero radius gives the distance to the
/// segment, with no negative results.
///
/// If `a` and `b` coincide, or their separation is less than about $`2^{-63}`$,
/// the result is the distance to a circle of `radius` centred on `a`.
///
/// @family sdf_capsule
/// @variant type=vec2f
@must_use public fn sdf_capsule_vec2f(point: vec2f, a: vec2f, b: vec2f, radius: f32) -> f32 {
    return segment_distance_vec2f(point, a, b) - radius;
}

/// Returns the signed distance from `point` to a sphere with the given
/// `radius`, centred on the origin.
///
/// With zero radius, this is the distance to the origin. A negative radius
/// describes no surface: the result is `length(point) + abs(radius)`, which
/// is positive everywhere and is not a distance to a shape.
///
/// @family sdf_sphere
/// @variant type=vec3f
@must_use public fn sdf_sphere_vec3f(point: vec3f, radius: f32) -> f32 {
    return length(point) - radius;
}

/// Returns the signed distance from `point` to an axis-aligned box.
/// `half_extents` gives the distance from its centre at the origin to each
/// face, so the full size along each axis is twice that component.
///
/// Every component of `half_extents` must be nonnegative. A zero component
/// makes the box flat, with no interior and no negative distances.
///
/// @family sdf_box
/// @variant type=vec3f
@must_use public fn sdf_box_vec3f(point: vec3f, half_extents: vec3f) -> f32 {
    // Positive gaps measure how far the point extends beyond the box on
    // each axis. Combine them for the outside distance; inside, use the
    // negative gap to the nearest face.
    let gap = abs(point) - half_extents;
    return length(max(gap, vec3f(0.0))) + min(max(max(gap.x, gap.y), gap.z), 0.0);
}

/// Returns the signed distance from `point` to a box with rounded edges and corners.
/// The box is centred on the origin and aligned with the coordinate axes.
///
/// `half_extents` sets the outer size: the shape reaches that far from the
/// centre along each axis. `radius` controls the inward rounding
/// of the box, without enlarging the box. Zero radius gives `sdf_box`.
///
/// `radius` must be nonnegative and no greater than the smallest component
/// of `half_extents`.
///
/// @family sdf_rounded_box
/// @variant type=vec3f
@must_use public fn sdf_rounded_box_vec3f(point: vec3f, half_extents: vec3f, radius: f32) -> f32 {
    // Round a smaller box outward to keep the requested outer dimensions.
    return sdf_box_vec3f(point, half_extents - radius) - radius;
}

/// Returns the signed distance from `point` to an infinite plane. The negative
/// side is a half-space: everything on the side opposite `normal`.
///
/// `normal` must have length 1 and points toward the side with positive results.
/// The result is `dot(point, normal) + offset`: zero on the boundary,
/// positive on the side `normal` points toward, and negative on the other side.
/// `offset` is the result at the origin.
///
/// @family sdf_plane
/// @variant type=vec3f
@must_use public fn sdf_plane_vec3f(point: vec3f, normal: vec3f, offset: f32) -> f32 {
    return dot(point, normal) + offset;
}

/// Returns the signed distance from `point` to a capsule, a segment with
/// rounded ends. The capsule contains all points within `radius` of the
/// segment from `a` to `b`.
///
/// `radius` must be nonnegative. Zero radius gives the distance to the
/// segment, with no negative results.
///
/// If `a` and `b` coincide, or their separation is less than about $`2^{-63}`$,
/// the result is the distance to a sphere of `radius` centred on `a`.
///
/// @family sdf_capsule
/// @variant type=vec3f
@must_use public fn sdf_capsule_vec3f(point: vec3f, a: vec3f, b: vec3f, radius: f32) -> f32 {
    return segment_distance_vec3f(point, a, b) - radius;
}

/// Returns the signed distance from `point` to a torus (a ring-shaped tube)
/// centred on the origin, with its axis of symmetry along y.
///
/// The tube follows a circle of `major_radius` in the xz plane. Its thickness
/// is set by `minor_radius`: the shape contains all points within that
/// distance of the circle.
///
/// Both radii must be nonnegative. The distance is exact when `minor_radius`
/// is no greater than `major_radius`. A thicker tube overlaps itself near
/// the y axis; the result is then exact outside but only a bound inside.
///
@must_use public fn sdf_torus_vec3f(point: vec3f, major_radius: f32, minor_radius: f32) -> f32 {
    // Measure radial and vertical separation from the tube's centre circle.
    let offset = vec2f(length(point.xz) - major_radius, point.y);
    return length(offset) - minor_radius;
}

/// Returns the signed distance from `point` to a solid cylinder with flat ends.
/// The cylinder is centred on the origin with its axis along y.
///
/// `radius` sets the distance from the axis to the curved side. `half_height`
/// sets the end positions at y = `-half_height` and y = `half_height`, so the
/// full height is twice `half_height`. Both parameters must be nonnegative.
///
@must_use public fn sdf_capped_cylinder_vec3f(point: vec3f, radius: f32, half_height: f32) -> f32 {
    // Use radial distance and height as the coordinates of a 2D box query.
    return sdf_box_vec2f(vec2f(length(point.xz), point.y), vec2f(radius, half_height));
}

/// Returns the signed distance from `point` to a solid cylinder with flat
/// ends at `a` and `b`. The cylinder's axis is the segment from `a` to `b`,
/// and its curved side is `radius` from that axis.
///
/// `a` and `b` must differ. `radius` must be nonnegative; zero radius gives
/// the distance to the segment, with no negative results.
///
/// For a cylinder centred on the origin along y, use
/// `sdf_capped_cylinder_vec3f`. For rounded ends, use `sdf_capsule_vec3f`.
///
@must_use
public fn sdf_oriented_cylinder_vec3f(point: vec3f, a: vec3f, b: vec3f, radius: f32) -> f32 {
    // Express the point as distance from the axis and position along it,
    // measured from the midpoint of the segment.
    let axis = b - a;
    let half_length = 0.5 * length(axis);
    let direction = axis / (2.0 * half_length);
    let offset = point - 0.5 * (a + b);
    let along = dot(offset, direction);
    let radial = length(offset - along * direction);

    // In those coordinates the cylinder's cross-section is a rectangle.
    return sdf_box_vec2f(vec2f(radial, along), vec2f(radius, half_length));
}

/// Returns the signed distance from `point` to a solid cylinder of unlimited
/// length, with its axis along y through the origin.
///
/// `radius` sets the distance from the axis to the curved side and must be
/// nonnegative. Zero radius gives the distance to the y axis.
///
@must_use public fn sdf_infinite_cylinder_vec3f(point: vec3f, radius: f32) -> f32 {
    return length(point.xz) - radius;
}

/// Returns the signed distance from `point` to a solid cylinder whose rims are
/// rounded. The cylinder is centred on the origin with its axis along y.
///
/// `radius` and `half_height` set the outer size, as for
/// `sdf_capped_cylinder_vec3f`: the shape reaches `radius` from the axis and
/// `half_height` above and below the origin. `edge_radius` controls the inward
/// rounding of both rims, without enlarging the cylinder. Zero `edge_radius`
/// gives `sdf_capped_cylinder_vec3f`.
///
/// `edge_radius` must be nonnegative and no greater than the smaller of
/// `radius` and `half_height`.
///
@must_use
public fn sdf_rounded_cylinder_vec3f(
    point: vec3f,
    radius: f32,
    half_height: f32,
    edge_radius: f32,
) -> f32 {
    // Round a smaller cylinder outward to keep the requested outer dimensions.
    return sdf_capped_cylinder_vec3f(point, radius - edge_radius, half_height - edge_radius)
        - edge_radius;
}

/// Returns the signed distance from `point` to a rectangle at any angle. One
/// pair of opposite sides is centred on `a` and `b`; the other pair is
/// parallel to the segment from `a` to `b`, `half_width` to either side of it.
///
/// `a` and `b` must differ. `half_width` must be nonnegative; zero
/// `half_width` gives the distance to the segment, with no negative results.
///
/// For a rectangle aligned with the axes, use `sdf_box_vec2f`. For rounded
/// ends, use `sdf_capsule_vec2f`.
///
@must_use
public fn sdf_oriented_box_vec2f(point: vec2f, a: vec2f, b: vec2f, half_width: f32) -> f32 {
    // Rotate the offset from the segment's midpoint into a frame whose x
    // axis runs from `a` toward `b`.
    let axis = b - a;
    let half_length = 0.5 * length(axis);
    let direction = axis / (2.0 * half_length);
    let offset = point - 0.5 * (a + b);
    let local = vec2f(dot(offset, direction), dot(offset, vec2f(-direction.y, direction.x)));

    return sdf_box_vec2f(local, vec2f(half_length, half_width));
}

/// Returns the signed distance from `point` to an axis-aligned rectangle whose
/// four corners can have different rounding radii. The rectangle is centred
/// on the origin.
///
/// `half_extents` sets the outer size, as for `sdf_rounded_box_vec2f`.
/// `radii` gives the rounding radius of each corner, without enlarging the
/// rectangle:
///
/// - `radii.x`: the corner at positive x and positive y.
/// - `radii.y`: the corner at positive x and negative y.
/// - `radii.z`: the corner at negative x and positive y.
/// - `radii.w`: the corner at negative x and negative y.
///
/// Each radius must be nonnegative and no greater than the smaller component
/// of `half_extents`. When all four radii are equal, `sdf_rounded_box_vec2f`
/// gives the same result.
///
@must_use
public fn sdf_rounded_box_corners_vec2f(point: vec2f, half_extents: vec2f, radii: vec4f) -> f32 {
    // Each corner's rounding stays within its own quadrant, so only the
    // radius of the point's quadrant affects the result.
    let column = select(radii.zw, radii.xy, point.x > 0.0);
    let radius = select(column.y, column.x, point.y > 0.0);

    // Round a smaller box outward to keep the requested outer dimensions.
    return sdf_box_vec2f(point, half_extents - radius) - radius;
}
