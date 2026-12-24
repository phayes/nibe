// Generated from src/shaders/sdf/gradient.wesl.j2. Do not edit.
//! Signed distances that come with their gradient: the direction in which
//! the distance grows fastest, and how fast. On and near a surface, the
//! normalized gradient is the surface normal, so carrying it along avoids
//! sampling the distance several more times to estimate a normal.
//!
//! For distances without a gradient function here, write the formula with the
//! dual numbers of `nibe_gpu::math::dual`, starting from
//! [`dual_point`](nibe_gpu::math::dual::dual_point). If you can only sample
//! the distance, estimate its gradient with
//! [`central_gradient_3d`](nibe_gpu::diff::stencil::central_gradient_3d) in
//! `nibe_gpu::diff::stencil`.
//!
//! Every function here returns a packed vector: the signed distance in `x`,
//! followed by its gradient. A 2D result is `vec3f(distance, d/dx, d/dy)`
//! and a 3D result is `vec4f(distance, d/dx, d/dy, d/dz)`, the same layout
//! as the `_grad` functions of `noise::gradient` and `noise::value`, with the
//! distance in place of the noise value. The distances match `sdf::primitives`
//! and `sdf::operators`, up to rounding.
//!
//! For a stored distance grid, use [`sdf_extend_grad`] to estimate distance and
//! slope beyond the outermost samples.
//!
//! This example carves a smooth dent into a ball and returns the
//! surface normal along with the distance:
//!
//! ```wesl
//! import nibe_gpu::math::vector::normalize_or_zero_vec3f;
//! import nibe_gpu::sdf::gradient::{sdf_smooth_subtraction_grad_3d, sdf_sphere_grad};
//!
//! // Returns the distance in `x` and the unit surface normal in `yzw`.
//! fn dented_ball(point: vec3f) -> vec4f {
//!     let ball = sdf_sphere_grad(point, 1.0);
//!     let cutter = sdf_sphere_grad(point - vec3f(1.0, 0.0, 0.0), 0.5);
//!     let shape = sdf_smooth_subtraction_grad_3d(ball, cutter, 0.2);
//!     return vec4f(shape.x, normalize_or_zero_vec3f(shape.yzw));
//! }
//! ```

import nibe_gpu::geom::segment::{segment_offset_2d, segment_offset_3d};
import nibe_gpu::math::vector::{
    normalize_or_vec2f,
    normalize_or_vec3f,
    normalize_or_zero_vec2f,
    normalize_or_zero_vec3f,
    normalize_or_zero_vec4f
};
import nibe_gpu::sdf::operators::{
    sdf_smooth_intersection,
    sdf_smooth_intersection_blend,
    sdf_smooth_subtraction,
    sdf_smooth_subtraction_blend,
    sdf_smooth_union,
    sdf_smooth_union_blend
};
import nibe_gpu::sdf::primitives::{
    sdf_box_2d,
    sdf_box_3d,
    sdf_circle,
    sdf_line,
    sdf_plane,
    sdf_sphere
};

/// Returns the signed distance from `point` to a circle with the given
/// `radius`, centred on the origin, with its gradient:
/// `(distance, d/dx, d/dy)`.
///
/// The distance is the same as
/// [`sdf_circle`](nibe_gpu::sdf::primitives::sdf_circle) gives. The
/// gradient is the unit vector pointing from the centre towards `point`,
/// within a few ULP of length 1.
///
/// At the centre the gradient is undefined, and the result's gradient is
/// zero. This also happens for points closer to the centre than about
/// 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
@must_use public fn sdf_circle_grad(point: vec2f, radius: f32) -> vec3f {
    return vec3f(sdf_circle(point, radius), normalize_or_zero_vec2f(point));
}

/// Returns the signed distance from `point` to an infinite line, with its
/// gradient: `(distance, d/dx, d/dy)`. The negative side is a
/// half-plane: everything on the side opposite `normal`.
///
/// `normal` and `offset` are as in
/// [`sdf_line`](nibe_gpu::sdf::primitives::sdf_line), and the distance
/// is the same as it gives. `normal` must have length 1.
///
/// The gradient is `normal` everywhere, on both sides.
@must_use public fn sdf_line_grad(point: vec2f, normal: vec2f, offset: f32) -> vec3f {
    return vec3f(sdf_line(point, normal, offset), normal);
}

/// Returns the signed distance from `point` to a box with sharp corners,
/// with its gradient: `(distance, d/dx, d/dy)`. The box is centred
/// on the origin and aligned with the coordinate axes.
///
/// `half_extents` is as in [`sdf_box`](nibe_gpu::sdf::primitives::sdf_box),
/// and the distance is the same as it gives. Every component must be
/// nonnegative.
///
/// The gradient always has unit length, within a few ULP. Outside the box it
/// points away from the nearest point of the box. Inside, it is the outward
/// normal of the nearest face.
///
/// Where two faces are equally near, such as along the box's diagonals, the
/// gradient is undefined. The result then uses the face crossing the x axis
/// over the one crossing the y axis.
/// A point with a zero coordinate counts as being on the positive side of
/// that axis.
///
/// On the surface, and outside it by less than about 4.4e-16, the threshold
/// of [`normalize_or`](nibe_gpu::math::vector::normalize_or), the result uses
/// the normal of the nearest face, as it does inside.
///
/// For a box with rounded corners, use [`sdf_rounded_box_grad`].
///
/// @family sdf_box_grad
/// @variant dim=2d
@must_use public fn sdf_box_grad_2d(point: vec2f, half_extents: vec2f) -> vec3f {
    // The gaps say how far `point` extends past each face, mirrored into the
    // positive quadrant.
    let side = select(vec2f(-1.0), vec2f(1.0), point >= vec2f(0.0));
    let gap = abs(point) - half_extents;

    // Inside, the nearest face is the one with the largest gap.
    let on_x = gap.x >= gap.y;
    let face = side * vec2f(f32(on_x), f32(!on_x));

    // Outside, point away from the nearest point of the box. When no gap is
    // positive, the vector is zero and the face normal is used.
    let normal = normalize_or_vec2f(side * max(gap, vec2f(0.0)), face);
    return vec3f(sdf_box_2d(point, half_extents), normal);
}

/// Returns the signed distance from `point` to a box with rounded corners,
/// with its gradient: `(distance, d/dx, d/dy)`. The box is centred
/// on the origin and aligned with the coordinate axes.
///
/// `half_extents` and `radius` are as in
/// [`sdf_rounded_box`](nibe_gpu::sdf::primitives::sdf_rounded_box), and the
/// distance is the same as it gives. Zero radius gives a box with sharp
/// corners. `radius` must be nonnegative and no greater than the smallest
/// component of `half_extents`.
///
/// The gradient always has unit length, within a few ULP. It is the outward
/// surface normal at the nearest point of the surface: outside the box it
/// points away from that point, and inside it points towards it.
///
/// Where two faces are equally near, such as along the box's diagonals, the
/// gradient is undefined. The result then uses the face crossing the x axis
/// over the one crossing the y axis.
/// A point with a zero coordinate counts as being on the positive side of
/// that axis.
///
/// Within the rounding, the gradient points away from the nearest point of
/// the box with half extents `half_extents - radius`. When `point` lies
/// outside that box by less than about 4.4e-16, the threshold of
/// [`normalize_or`](nibe_gpu::math::vector::normalize_or), the result uses
/// the normal of the nearest face instead, as it does inside. With zero radius, this happens within about 4.4e-16
/// of the surface.
///
/// @family sdf_rounded_box_grad
/// @variant dim=2d
@must_use
public fn sdf_rounded_box_grad_2d(point: vec2f, half_extents: vec2f, radius: f32) -> vec3f {
    // Growing the smaller box outward by `radius` lowers the distance and
    // leaves the gradient unchanged.
    let inner = sdf_box_grad_2d(point, half_extents - radius);
    return vec3f(inner.x - radius, inner.yz);
}

/// Returns the signed distance to a capsule and its gradient at `point`,
/// packed as `(distance, d/dx, d/dy)`.
///
/// The capsule contains all points within `radius` of the segment from `a`
/// to `b`. Use a nonnegative `radius`. If the endpoints coincide or are
/// less than about 2^-63 apart, the capsule is a circle centred on `a`.
///
/// The distance matches [`sdf_capsule`](nibe_gpu::sdf::primitives::sdf_capsule).
/// It is negative inside, zero on the surface and positive outside.
///
/// The gradient points from the closest point on the segment towards
/// `point`. A nonzero gradient has length within a few ULP of 1 and
/// gives the outward normal on the surface.
///
/// On the segment there is no unique direction. The function returns a
/// zero gradient when the computed distance to the segment falls below
/// about 4.4e-16, the cutoff for
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// Close to the segment, rounding can change the direction even when the
/// gradient has unit length. Estimate the error by dividing a few ULP of
/// the segment length by the distance to the segment. For example, if the
/// segment is 100,000 times as long as the radius, the direction error at
/// the surface can be about 2%.
///
/// @family sdf_capsule_grad
/// @variant dim=2d
@must_use public fn sdf_capsule_grad_2d(point: vec2f, a: vec2f, b: vec2f, radius: f32) -> vec3f {
    let offset = segment_offset_2d(point, a, b);
    return vec3f(sqrt(dot(offset, offset)) - radius, normalize_or_zero_vec2f(offset));
}

/// Returns the estimated signed distance to a shape stored in a grid and its
/// gradient at a point outside the grid, packed as
/// `(distance, d/dx, d/dy)`.
///
/// First clamp the point to the box whose
/// edges pass through the
/// outermost sample centres. Read the grid at that clamped point.
///
/// - Pass the distance and gradient there as `sample` in `yz`, as returned
///   by
///   [`bilinear_grad`](nibe_gpu::math::interpolation::bilinear_grad).
/// - For `offset`, subtract the clamped point from the original point. Use grid
///   axes and the same units as the distance. Set each component to exactly
///   zero where clamping left that coordinate unchanged.
///
/// A zero `offset` means the point lies in the box. The function returns
/// `sample` unchanged, even for negative distances.
///
/// The box must contain the entire shape. This estimate ignores anything
/// outside the box, so it gives incorrect results for terrain and shapes cut
/// off by the grid.
///
/// With an exact `sample`, the estimate outside the box lies between about
/// 0.707 times the true distance and the true distance, up to rounding. If
/// `sample.x` is also nonnegative, `sample.x + length(offset)` is an upper
/// bound on the true distance.
///
/// Capping grid distances at a maximum still gives a lower bound, but the
/// estimate can fall far below the true distance.
///
/// An error in the sampled distance changes the estimate by at most that
/// amount. Interpolation often overestimates distance and can put the result
/// above the true distance. For ray marching, subtract the grid's maximum error
/// from the sampled distance first.
///
/// Distance varies continuously across the box's
/// edges unless the sampled
/// distance there is negative. Outside the box, negative `sample.x` acts like
/// zero, as if the shape reached the
/// edge.
///
/// If the input gradient describes the sampled distance, the output gradient
/// describes the returned distance. It drops the sampled slope along each
/// clamped axis, so it jumps at the box's
/// edges.
///
/// The gradient usually has length below 1. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) for a
/// direction. Outside the box, distances below about 4.4e-16 have no reliable
/// direction and give a zero gradient.
///
/// @family sdf_extend_grad
/// @variant dim=2d
@must_use public fn sdf_extend_grad_2d(sample: vec3f, offset: vec2f) -> vec3f {
    // Combine the sampled distance and the offset as perpendicular components
    // of one length.
    let legs = vec3f(max(sample.x, 0.0), offset);
    let direction = normalize_or_zero_vec3f(legs);

    // Along a clamped axis the grid lookup stays fixed. Only unclamped axes
    // contribute to the sampled slope.
    let is_clamped = offset != vec2f(0.0);
    let slope = select(sample.yz, vec2f(0.0), is_clamped);

    let outside = vec3f(sqrt(dot(legs, legs)), direction.yz + direction.x * slope);
    return select(sample, outside, any(is_clamped));
}

/// Returns the signed distance from `point` to a sphere with the given
/// `radius`, centred on the origin, with its gradient:
/// `(distance, d/dx, d/dy, d/dz)`.
///
/// The distance is the same as
/// [`sdf_sphere`](nibe_gpu::sdf::primitives::sdf_sphere) gives. The
/// gradient is the unit vector pointing from the centre towards `point`,
/// within a few ULP of length 1.
///
/// At the centre the gradient is undefined, and the result's gradient is
/// zero. This also happens for points closer to the centre than about
/// 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
@must_use public fn sdf_sphere_grad(point: vec3f, radius: f32) -> vec4f {
    return vec4f(sdf_sphere(point, radius), normalize_or_zero_vec3f(point));
}

/// Returns the signed distance from `point` to an infinite plane, with its
/// gradient: `(distance, d/dx, d/dy, d/dz)`. The negative side is a
/// half-space: everything on the side opposite `normal`.
///
/// `normal` and `offset` are as in
/// [`sdf_plane`](nibe_gpu::sdf::primitives::sdf_plane), and the distance
/// is the same as it gives. `normal` must have length 1.
///
/// The gradient is `normal` everywhere, on both sides.
@must_use public fn sdf_plane_grad(point: vec3f, normal: vec3f, offset: f32) -> vec4f {
    return vec4f(sdf_plane(point, normal, offset), normal);
}

/// Returns the signed distance from `point` to a box with sharp edges and corners,
/// with its gradient: `(distance, d/dx, d/dy, d/dz)`. The box is centred
/// on the origin and aligned with the coordinate axes.
///
/// `half_extents` is as in [`sdf_box`](nibe_gpu::sdf::primitives::sdf_box),
/// and the distance is the same as it gives. Every component must be
/// nonnegative.
///
/// The gradient always has unit length, within a few ULP. Outside the box it
/// points away from the nearest point of the box. Inside, it is the outward
/// normal of the nearest face.
///
/// Where two faces are equally near, such as along the box's diagonal planes, the
/// gradient is undefined. The result then uses the face crossing the x axis
/// over the one crossing the y axis, and either of those over the one crossing the z axis.
/// A point with a zero coordinate counts as being on the positive side of
/// that axis.
///
/// On the surface, and outside it by less than about 4.4e-16, the threshold
/// of [`normalize_or`](nibe_gpu::math::vector::normalize_or), the result uses
/// the normal of the nearest face, as it does inside.
///
/// For a box with rounded edges and corners, use [`sdf_rounded_box_grad`].
///
/// @family sdf_box_grad
/// @variant dim=3d
@must_use public fn sdf_box_grad_3d(point: vec3f, half_extents: vec3f) -> vec4f {
    // The gaps say how far `point` extends past each face, mirrored into the
    // positive octant.
    let side = select(vec3f(-1.0), vec3f(1.0), point >= vec3f(0.0));
    let gap = abs(point) - half_extents;

    // Inside, the nearest face is the one with the largest gap.
    let on_x = gap.x >= max(gap.y, gap.z);
    let on_y = !on_x && gap.y >= gap.z;
    let face = side * vec3f(f32(on_x), f32(on_y), f32(!on_x && !on_y));

    // Outside, point away from the nearest point of the box. When no gap is
    // positive, the vector is zero and the face normal is used.
    let normal = normalize_or_vec3f(side * max(gap, vec3f(0.0)), face);
    return vec4f(sdf_box_3d(point, half_extents), normal);
}

/// Returns the signed distance from `point` to a box with rounded edges and corners,
/// with its gradient: `(distance, d/dx, d/dy, d/dz)`. The box is centred
/// on the origin and aligned with the coordinate axes.
///
/// `half_extents` and `radius` are as in
/// [`sdf_rounded_box`](nibe_gpu::sdf::primitives::sdf_rounded_box), and the
/// distance is the same as it gives. Zero radius gives a box with sharp
/// corners. `radius` must be nonnegative and no greater than the smallest
/// component of `half_extents`.
///
/// The gradient always has unit length, within a few ULP. It is the outward
/// surface normal at the nearest point of the surface: outside the box it
/// points away from that point, and inside it points towards it.
///
/// Where two faces are equally near, such as along the box's diagonal planes, the
/// gradient is undefined. The result then uses the face crossing the x axis
/// over the one crossing the y axis, and either of those over the one crossing the z axis.
/// A point with a zero coordinate counts as being on the positive side of
/// that axis.
///
/// Within the rounding, the gradient points away from the nearest point of
/// the box with half extents `half_extents - radius`. When `point` lies
/// outside that box by less than about 4.4e-16, the threshold of
/// [`normalize_or`](nibe_gpu::math::vector::normalize_or), the result uses
/// the normal of the nearest face instead, as it does inside. With zero radius, this happens within about 4.4e-16
/// of the surface.
///
/// @family sdf_rounded_box_grad
/// @variant dim=3d
@must_use
public fn sdf_rounded_box_grad_3d(point: vec3f, half_extents: vec3f, radius: f32) -> vec4f {
    // Growing the smaller box outward by `radius` lowers the distance and
    // leaves the gradient unchanged.
    let inner = sdf_box_grad_3d(point, half_extents - radius);
    return vec4f(inner.x - radius, inner.yzw);
}

/// Returns the signed distance to a capsule and its gradient at `point`,
/// packed as `(distance, d/dx, d/dy, d/dz)`.
///
/// The capsule contains all points within `radius` of the segment from `a`
/// to `b`. Use a nonnegative `radius`. If the endpoints coincide or are
/// less than about 2^-63 apart, the capsule is a sphere centred on `a`.
///
/// The distance matches [`sdf_capsule`](nibe_gpu::sdf::primitives::sdf_capsule).
/// It is negative inside, zero on the surface and positive outside.
///
/// The gradient points from the closest point on the segment towards
/// `point`. A nonzero gradient has length within a few ULP of 1 and
/// gives the outward normal on the surface.
///
/// On the segment there is no unique direction. The function returns a
/// zero gradient when the computed distance to the segment falls below
/// about 4.4e-16, the cutoff for
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// Close to the segment, rounding can change the direction even when the
/// gradient has unit length. Estimate the error by dividing a few ULP of
/// the segment length by the distance to the segment. For example, if the
/// segment is 100,000 times as long as the radius, the direction error at
/// the surface can be about 2%.
///
/// @family sdf_capsule_grad
/// @variant dim=3d
@must_use public fn sdf_capsule_grad_3d(point: vec3f, a: vec3f, b: vec3f, radius: f32) -> vec4f {
    let offset = segment_offset_3d(point, a, b);
    return vec4f(sqrt(dot(offset, offset)) - radius, normalize_or_zero_vec3f(offset));
}

/// Returns the estimated signed distance to a shape stored in a grid and its
/// gradient at a point outside the grid, packed as
/// `(distance, d/dx, d/dy, d/dz)`.
///
/// First clamp the point to the box whose
/// faces pass through the
/// outermost sample centres. Read the grid at that clamped point.
///
/// - Pass the distance and gradient there as `sample` in `yzw`, as returned
///   by
///   [`trilinear_grad`](nibe_gpu::math::interpolation::trilinear_grad).
/// - For `offset`, subtract the clamped point from the original point. Use grid
///   axes and the same units as the distance. Set each component to exactly
///   zero where clamping left that coordinate unchanged.
///
/// A zero `offset` means the point lies in the box. The function returns
/// `sample` unchanged, even for negative distances.
///
/// The box must contain the entire shape. This estimate ignores anything
/// outside the box, so it gives incorrect results for terrain and shapes cut
/// off by the grid.
///
/// With an exact `sample`, the estimate outside the box lies between about
/// 0.707 times the true distance and the true distance, up to rounding. If
/// `sample.x` is also nonnegative, `sample.x + length(offset)` is an upper
/// bound on the true distance.
///
/// Capping grid distances at a maximum still gives a lower bound, but the
/// estimate can fall far below the true distance.
///
/// An error in the sampled distance changes the estimate by at most that
/// amount. Interpolation often overestimates distance and can put the result
/// above the true distance. For ray marching, subtract the grid's maximum error
/// from the sampled distance first.
///
/// Distance varies continuously across the box's
/// faces unless the sampled
/// distance there is negative. Outside the box, negative `sample.x` acts like
/// zero, as if the shape reached the
/// face.
///
/// If the input gradient describes the sampled distance, the output gradient
/// describes the returned distance. It drops the sampled slope along each
/// clamped axis, so it jumps at the box's
/// faces.
///
/// The gradient usually has length below 1. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) for a
/// direction. Outside the box, distances below about 4.4e-16 have no reliable
/// direction and give a zero gradient.
///
/// @family sdf_extend_grad
/// @variant dim=3d
@must_use public fn sdf_extend_grad_3d(sample: vec4f, offset: vec3f) -> vec4f {
    // Combine the sampled distance and the offset as perpendicular components
    // of one length.
    let legs = vec4f(max(sample.x, 0.0), offset);
    let direction = normalize_or_zero_vec4f(legs);

    // Along a clamped axis the grid lookup stays fixed. Only unclamped axes
    // contribute to the sampled slope.
    let is_clamped = offset != vec3f(0.0);
    let slope = select(sample.yzw, vec3f(0.0), is_clamped);

    let outside = vec4f(sqrt(dot(legs, legs)), direction.yzw + direction.x * slope);
    return select(sample, outside, any(is_clamped));
}

/// Returns the signed distance from `point` to a torus (a ring-shaped tube),
/// with its gradient: `(distance, d/dx, d/dy, d/dz)`. The torus is centred on
/// the origin with its axis of symmetry along y.
///
/// `major_radius` and `minor_radius` are as in
/// [`sdf_torus`](nibe_gpu::sdf::primitives::sdf_torus), and the distance is the
/// same as it gives. Both must be nonnegative.
///
/// The gradient points from the nearest point of the circle at the tube's
/// centre towards `point`. It has unit length, within a few ULP, except where
/// that direction is undefined:
///
/// - On the y axis, every point of the circle is equally near, and the
///   sideways parts of the gradient are zero. What remains is
///   $`y / \sqrt{y^2 + R^2}`$ along y, where $`R`$ is `major_radius`. It is
///   shorter than 1 unless `major_radius` is zero, and it is zero at the
///   origin.
/// - On the circle at the tube's centre, the gradient is zero.
///
/// Both exceptions also apply to points closer than about 4.4e-16 to the axis
/// or the circle, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// Elsewhere, `point - distance * gradient` is the nearest point of the
/// surface when `minor_radius` is no greater than `major_radius`. Where the
/// gradient is shorter than 1, that formula does not reach the surface.
///
/// When `minor_radius` is greater than `major_radius`, the tube overlaps
/// itself near the y axis. Inside the shape, the distance is then only a bound,
/// and the gradient can belong to a part of the tube's surface that is buried
/// inside the shape. It need not point away from the nearest point of the outer
/// surface. Outside the shape, both are still exact.
///
/// Close to the circle, rounding can change the direction even when the
/// gradient has unit length. Estimate the error by dividing a few ULP of
/// `major_radius` by the distance to the circle. In a tube 100,000 times
/// thinner than the ring, the direction error at the surface can be about 2%.
@must_use public fn sdf_torus_grad(point: vec3f, major_radius: f32, minor_radius: f32) -> vec4f {
    // Measure radial and vertical separation from the tube's centre circle.
    let offset = vec2f(length(point.xz) - major_radius, point.y);
    let direction = normalize_or_zero_vec2f(offset);

    // Turn the radial part back towards `point` around the axis.
    let sideways = direction.x * normalize_or_zero_vec2f(point.xz);
    return vec4f(length(offset) - minor_radius, sideways.x, direction.y, sideways.y);
}

/// Returns a distance bound for two shapes joined with a smooth blend, with
/// its gradient. The distance is the same as
/// [`sdf_smooth_union`](nibe_gpu::sdf::operators::sdf_smooth_union)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 2D signed distance in `x` and its gradient in
/// `yz`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where the distances differ by at least `width`, the
/// result is the input with the smaller distance.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yz, b.yz, blend)`, where `blend` is the factor
/// that [`sdf_smooth_union_blend`](nibe_gpu::sdf::operators::sdf_smooth_union_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_union_grad
/// @variant dim=2d
@must_use public fn sdf_smooth_union_grad_2d(a: vec3f, b: vec3f, width: f32) -> vec3f {
    // The blend factor is the weight of `b` in the gradient.
    let weight = sdf_smooth_union_blend(a.x, b.x, width);
    return vec3f(sdf_smooth_union(a.x, b.x, width), mix(a.yz, b.yz, weight));
}

/// Returns a distance bound for the region shared by two shapes, with a
/// smooth blend along their join, and its gradient. The distance is the
/// same as
/// [`sdf_smooth_intersection`](nibe_gpu::sdf::operators::sdf_smooth_intersection)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 2D signed distance in `x` and its gradient in
/// `yz`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where the distances differ by at least `width`, the
/// result is the input with the larger distance.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yz, b.yz, blend)`, where `blend` is the factor
/// that [`sdf_smooth_intersection_blend`](nibe_gpu::sdf::operators::sdf_smooth_intersection_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_intersection_grad
/// @variant dim=2d
@must_use public fn sdf_smooth_intersection_grad_2d(a: vec3f, b: vec3f, width: f32) -> vec3f {
    // The blend factor is the weight of `b` in the gradient.
    let weight = sdf_smooth_intersection_blend(a.x, b.x, width);
    return vec3f(sdf_smooth_intersection(a.x, b.x, width), mix(a.yz, b.yz, weight));
}

/// Returns a distance bound for a shape with another shape cut out of it,
/// with a smooth blend along the cut, and its gradient. `a` is the shape to
/// keep and `b` the shape to remove. The distance is the same as
/// [`sdf_smooth_subtraction`](nibe_gpu::sdf::operators::sdf_smooth_subtraction)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 2D signed distance in `x` and its gradient in
/// `yz`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where `a.x` and `-b.x` differ by at least `width`, the
/// result is `a` when `a.x` is larger, and `b` with its distance and
/// gradient negated when `-b.x` is larger.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yz, -b.yz, blend)`, where `blend` is the factor
/// that [`sdf_smooth_subtraction_blend`](nibe_gpu::sdf::operators::sdf_smooth_subtraction_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_subtraction_grad
/// @variant dim=2d
@must_use public fn sdf_smooth_subtraction_grad_2d(a: vec3f, b: vec3f, width: f32) -> vec3f {
    // The blend factor is the weight of the cut, whose gradient is `-b`'s.
    let weight = sdf_smooth_subtraction_blend(a.x, b.x, width);
    return vec3f(sdf_smooth_subtraction(a.x, b.x, width), mix(a.yz, -b.yz, weight));
}

/// Returns a distance bound for two shapes joined with a smooth blend, with
/// its gradient. The distance is the same as
/// [`sdf_smooth_union`](nibe_gpu::sdf::operators::sdf_smooth_union)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 3D signed distance in `x` and its gradient in
/// `yzw`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where the distances differ by at least `width`, the
/// result is the input with the smaller distance.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yzw, b.yzw, blend)`, where `blend` is the factor
/// that [`sdf_smooth_union_blend`](nibe_gpu::sdf::operators::sdf_smooth_union_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_union_grad
/// @variant dim=3d
@must_use public fn sdf_smooth_union_grad_3d(a: vec4f, b: vec4f, width: f32) -> vec4f {
    // The blend factor is the weight of `b` in the gradient.
    let weight = sdf_smooth_union_blend(a.x, b.x, width);
    return vec4f(sdf_smooth_union(a.x, b.x, width), mix(a.yzw, b.yzw, weight));
}

/// Returns a distance bound for the region shared by two shapes, with a
/// smooth blend along their join, and its gradient. The distance is the
/// same as
/// [`sdf_smooth_intersection`](nibe_gpu::sdf::operators::sdf_smooth_intersection)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 3D signed distance in `x` and its gradient in
/// `yzw`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where the distances differ by at least `width`, the
/// result is the input with the larger distance.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yzw, b.yzw, blend)`, where `blend` is the factor
/// that [`sdf_smooth_intersection_blend`](nibe_gpu::sdf::operators::sdf_smooth_intersection_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_intersection_grad
/// @variant dim=3d
@must_use public fn sdf_smooth_intersection_grad_3d(a: vec4f, b: vec4f, width: f32) -> vec4f {
    // The blend factor is the weight of `b` in the gradient.
    let weight = sdf_smooth_intersection_blend(a.x, b.x, width);
    return vec4f(sdf_smooth_intersection(a.x, b.x, width), mix(a.yzw, b.yzw, weight));
}

/// Returns a distance bound for a shape with another shape cut out of it,
/// with a smooth blend along the cut, and its gradient. `a` is the shape to
/// keep and `b` the shape to remove. The distance is the same as
/// [`sdf_smooth_subtraction`](nibe_gpu::sdf::operators::sdf_smooth_subtraction)
/// gives for `a.x` and `b.x`.
///
/// `a` and `b` each hold a 3D signed distance in `x` and its gradient in
/// `yzw`, measured at the same point, as the shape functions in this module
/// return them. `width` sets the blend size in distance units and must be
/// positive.
///
/// Outside the blend, where `a.x` and `-b.x` differ by at least `width`, the
/// result is `a` when `a.x` is larger, and `b` with its distance and
/// gradient negated when `-b.x` is larger.
///
/// The gradient is that of the returned distance, assuming the input
/// gradients are those of the input distances. It is
/// `mix(a.yzw, -b.yzw, blend)`, where `blend` is the factor
/// that [`sdf_smooth_subtraction_blend`](nibe_gpu::sdf::operators::sdf_smooth_subtraction_blend) gives for the
/// same distances and `width`. A material mixed with that factor follows the
/// same weights.
///
/// Within the blend the gradient is no longer than the longer input
/// gradient. It can be shorter, or even zero, for example midway between
/// two equal shapes with opposite gradients. Use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get
/// a surface normal from it.
///
/// @family sdf_smooth_subtraction_grad
/// @variant dim=3d
@must_use public fn sdf_smooth_subtraction_grad_3d(a: vec4f, b: vec4f, width: f32) -> vec4f {
    // The blend factor is the weight of the cut, whose gradient is `-b`'s.
    let weight = sdf_smooth_subtraction_blend(a.x, b.x, width);
    return vec4f(sdf_smooth_subtraction(a.x, b.x, width), mix(a.yzw, -b.yzw, weight));
}
