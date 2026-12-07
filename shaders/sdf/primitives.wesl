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
//! `sdf_gyroid_vec3f` is the exception: it returns a field that is zero on
//! its surface but is neither a distance nor a bound, as its documentation
//! explains.
//!
//! Most shapes sit at the origin, aligned with the axes; the torus, the
//! capped torus and the cylinders without endpoints run along y. The capsule, oriented box and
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
import nibe_gpu::math::consts::{below_pi_f32, tau};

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

/// Returns the signed distance from `point` to a capped torus: part of a
/// torus, cut off with rounded ends. It is centred on the origin with its
/// axis of symmetry along y, like `sdf_torus_vec3f`.
///
/// The tube follows an arc of the circle of `major_radius` in the xz plane.
/// The arc is centred on the +z axis and extends by the same angle toward
/// +x and toward −x. The shape contains all points within `minor_radius` of
/// the arc, so each end is a hemisphere.
///
/// `half_angle_sin_cos` is `vec2f(sin(a), cos(a))`, where `a` is the angle
/// from +z to each end of the arc. It must have length 1, and `a` must be
/// greater than 0 and no greater than π, so the first component is
/// nonnegative. For a full ring, pass `vec2f(0.0, -1.0)` or use
/// `sdf_torus_vec3f`.
///
/// Both radii must be nonnegative. The result is exact outside the shape.
/// Inside, it is exact when `minor_radius` is no greater than `major_radius`
/// and the tube doesn't overlap itself across the gap between its ends;
/// otherwise it is a bound.
///
@must_use
public fn sdf_capped_torus_vec3f(
    point: vec3f,
    major_radius: f32,
    minor_radius: f32,
    half_angle_sin_cos: vec2f,
) -> f32 {
    // The shape is symmetric across the yz plane, so fold x to positive
    // and measure in the plane of the ring.
    let ring_point = vec2f(abs(point.x), point.z);

    // Within the arc's angle, the nearest arc point is on the circle in
    // the point's direction; beyond it, the nearest is the end of the arc.
    let to_circle = vec2f(length(ring_point) - major_radius, point.y);
    let to_end = vec3f(ring_point - major_radius * half_angle_sin_cos, point.y);
    let within_arc = ring_point.x * half_angle_sin_cos.y <= ring_point.y * half_angle_sin_cos.x;
    return select(length(to_end), length(to_circle), within_arc) - minor_radius;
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
    return sdf_circle_vec2f(point.xz, radius);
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

/// Returns the signed distance from `point` to the frame of a box: its
/// twelve edges, each a solid bar with a square cross-section, and no
/// faces. The box is centred on the origin and aligned with the axes.
///
/// `half_extents` sets the outer size, as for `sdf_box_vec3f`. Each bar is
/// `2 * half_thickness` wide and flush with the outer faces, so it reaches
/// that far inward from each face it touches.
///
/// Every component of `half_extents` must be nonnegative. `half_thickness`
/// must be nonnegative and no greater than the smallest component of
/// `half_extents`. Zero `half_thickness` gives the distance to the box's
/// edges, with no negative results. At the largest `half_thickness`,
/// opposite bars meet in the middle; for a cube, the frame becomes a solid
/// box.
///
/// The result is exact outside the frame and a bound inside it:
///
/// - Where bars meet at a corner, points near the inner edges between them
///   are deeper than the result says.
/// - Where opposite bars overlap across the middle of the box, the result
///   can be much less deep than the true distance.
/// - When `2 * half_thickness` equals a component of `half_extents`,
///   opposite bars just touch on the middle plane across that axis, and
///   the result is zero there instead of negative.
///
@must_use
public fn sdf_box_frame_vec3f(point: vec3f, half_extents: vec3f, half_thickness: f32) -> f32 {
    // The frame is symmetric across each coordinate plane, so fold the
    // point into the positive octant. There, each axis has one bar, centred
    // `half_thickness` inside the two faces it touches.
    let folded = abs(point);
    let from_bar = folded - (half_extents - half_thickness);

    // Take the nearest of the three bars.
    let along_x = sdf_box_vec3f(
            vec3f(folded.x, from_bar.y, from_bar.z),
            vec3f(half_extents.x, half_thickness, half_thickness),
        );
    let along_y = sdf_box_vec3f(
            vec3f(from_bar.x, folded.y, from_bar.z),
            vec3f(half_thickness, half_extents.y, half_thickness),
        );
    let along_z = sdf_box_vec3f(
            vec3f(from_bar.x, from_bar.y, folded.z),
            vec3f(half_thickness, half_thickness, half_extents.z),
        );
    return min(min(along_x, along_y), along_z);
}

/// Returns a signed distance bound from `point` to an ellipsoid centred on
/// the origin and aligned with the axes. `radii` gives the distance from
/// the centre to the surface along each axis.
///
/// Every component of `radii` must be positive. The components of
/// `point / radii` and `point / (radii * radii)` must be less than
/// $`2^{63}`$ in magnitude, which a point far from a very small ellipsoid
/// can exceed.
///
/// When all three radii are equal, the ellipsoid is a sphere and the
/// result is exact. Otherwise the result is a bound:
///
/// - Outside, it approaches the true distance near the surface and along
///   the axes. Elsewhere it falls short by a factor that depends on the
///   direction and grows with the difference between the radii.
/// - Inside, it is exact at the centre but elsewhere can be much less deep
///   than the true distance, most of all in a strongly flattened or
///   elongated ellipsoid.
///
/// The result's gradient changes length, but not direction, as it crosses
/// the surface. For the most consistent normals, estimate them from points
/// just outside, as a ray march does.
///
@must_use public fn sdf_ellipsoid_vec3f(point: vec3f, radii: vec3f) -> f32 {
    // `scaled` is 1 on the surface and grows by at most 1 / min(radii) per
    // unit of distance, so scaling its deficit by the smallest radius
    // gives an inside bound. At the centre, the smallest radius is also the
    // true depth.
    let scaled = length(point / radii);
    if scaled <= 1.0 {
        return (scaled - 1.0) * min(min(radii.x, radii.y), radii.z);
    }

    // Outside, `scaled` is convex, so its excess divided by its gradient
    // length is a bound. That gradient length is
    // `length(point / (radii * radii)) / scaled`, which is positive here.
    return scaled * (scaled - 1.0) / length(point / (radii * radii));
}

/// Returns a field for a gyroid, a smooth surface that repeats in every
/// direction and divides space into two interlocking channels. The
/// surface is where the result is zero: the result is negative in one
/// channel and positive in the other.
///
/// The field is `(sin(x) cos(y) + sin(y) cos(z) + sin(z) cos(x)) / scale`,
/// where `x`, `y` and `z` are the components of `point * scale`. The pattern
/// repeats every $`2\pi / |scale|`$ along each axis. `scale` must be nonzero;
/// its sign does not change the result.
///
/// The two channels are mirror images of each other, so each is a twisting
/// labyrinth of opposite handedness. The negative channel is the one
/// containing the point `(-π / (2 |scale|), 0, 0)`; negate the result to
/// make the other channel the inside. Some libraries use the mirror-image
/// formula `sin(x) cos(z) + sin(y) cos(x) + sin(z) cos(y)`; to match it,
/// pass `point.yxz`.
///
/// The result is not a distance or a bound. Its magnitude can exceed the
/// distance to the surface by up to a factor of √3, and can also be much
/// smaller than it. Divide the result by `sqrt_3` (from `math::consts`)
/// when a bound is needed, for example when choosing a ray-marching step.
/// For a sheet around the surface, pass the bound to `sdf_shell_f32` in
/// `sdf::operators`. The sheet is thicker where the field changes slowly,
/// so its thickness varies over the surface: `half_thickness` sets the
/// thinnest part, not a uniform wall.
///
/// The result is within about $`3 \cdot 2^{-10} / |scale|`$ of the exact
/// field for the rounded phase `point * scale / tau`; this accounts for the
/// error WGSL permits in `sin` and `cos`. The phase counts periods along
/// each axis; adding whole periods to its rounded value does not change
/// the result, regardless of the phase magnitude. About
/// $`23 - \log_2(|point \cdot scale / 2\pi|)`$ bits of a period remain in
/// each component of the phase, so keep it small for smooth results.
///
@must_use public fn sdf_gyroid_vec3f(point: vec3f, scale: f32) -> f32 {
    // Remove whole periods from each coordinate's phase. The subtraction is
    // exact and leaves at most half a period, so the arguments to `sin` and
    // `cos` stay within [-π, π], where WGSL bounds their error.
    let phase = point * (scale / tau);
    let angle = (2.0 * below_pi_f32) * (phase - round(phase));

    // The √3 factor in the documentation: the x component of the field's
    // gradient, `cos(x) cos(y) - sin(x) sin(z)`, is at most
    // `sqrt(cos(y)² + sin(z)²)` in magnitude by the Cauchy–Schwarz
    // inequality, and likewise for y and z. Those three bounds' squares sum
    // to 3, so the gradient length is at most √3, reached at the origin.
    return dot(sin(angle), cos(angle.yzx)) / scale;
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
    return sdf_rounded_box_vec2f(point, half_extents, radius);
}
