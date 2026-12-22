// Generated from src/shaders/sdf/gradient.wesl.j2. Do not edit.
//! Signed distances that come with their gradient: the direction in which
//! the distance grows fastest, and how fast. On and near a surface, the
//! normalized gradient is the surface normal, so carrying it along avoids
//! sampling the distance several more times to estimate a normal. For
//! distances without a gradient function here, estimate one from samples
//! with [`central_gradient_3d`](nibe_gpu::diff::stencil::central_gradient_3d)
//! in `nibe_gpu::diff::stencil`.
//!
//! Every function here returns a packed vector: the signed distance in `x`,
//! followed by its gradient. A 2D result is `vec3f(distance, d/dx, d/dy)`
//! and a 3D result is `vec4f(distance, d/dx, d/dy, d/dz)`, the same layout
//! as the `_grad` functions of `noise::gradient` and `noise::value`, with the
//! distance in place of the noise value. The distances match `sdf::primitives`
//! and `sdf::operators`, up to rounding.
//!
//! For a shape stored as a grid of distances, [`sdf_extend_grad`] estimates the
//! distance from points outside the grid.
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
import nibe_gpu::sdf::primitives::{sdf_circle, sdf_rounded_box_2d, sdf_rounded_box_3d, sdf_sphere};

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
    // Measure against the box the rounding shrinks to: its gaps say how far
    // `point` extends past each face, mirrored into the positive quadrant.
    let side = select(vec2f(-1.0), vec2f(1.0), point >= vec2f(0.0));
    let gap = abs(point) - (half_extents - radius);

    // Inside, the nearest face is the one with the largest gap.
    let on_x = gap.x >= gap.y;
    let face = side * vec2f(f32(on_x), f32(!on_x));

    // Outside the shrunken box, point away from its nearest point; when no
    // gap is positive, the vector is zero and the face normal is used.
    let normal = normalize_or_vec2f(side * max(gap, vec2f(0.0)), face);
    return vec3f(sdf_rounded_box_2d(point, half_extents, radius), normal);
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

/// Returns an estimate of the signed distance from a point outside a stored
/// distance grid to the shape in the grid, with its gradient:
/// `(distance, d/dx, d/dy)`.
///
/// Clamp the point to the box whose edges pass through the centres of the
/// grid's outermost samples, and read the grid at the clamped point:
///
/// - `sample` is the distance there, with its gradient in `yz`, such as
///   [`bilinear_grad`](nibe_gpu::math::interpolation::bilinear_grad) returns.
/// - `offset` is the point minus the clamped point, along the grid's axes and
///   in the same units as the distance. A component must be exactly zero where
///   clamping left the point unchanged on that axis.
///
/// When `offset` is zero the point is inside the box, and the result is `sample`
/// unchanged, including a negative distance.
///
/// The whole shape must lie inside that box. The result is wrong for terrain
/// and for any shape that the box cuts off, since the part outside the box is
/// ignored.
///
/// With an exact `sample`, the distance outside the box is never more than the
/// true distance, and never less than about 0.707 of it, up to rounding. If
/// `sample.x` is also nonnegative, the true distance is at most
/// `sample.x + length(offset)`.
///
/// If the grid caps its distances at a maximum, the result is still never more
/// than the true distance, but it can be far less.
///
/// An error in the sampled distance changes the result by at most that error. A
/// value interpolated between samples is not exact and is often too large, so
/// the result can exceed the true distance: when ray marching, first subtract
/// the grid's largest error from the sampled distance.
///
/// The distance is continuous across the box's edges, unless the sampled distance
/// there is negative. Outside the box a negative `sample.x` counts as zero, as
/// for a shape that reaches the edge.
///
/// The gradient is that of the returned distance, assuming the sampled gradient
/// is that of the sampled distance. It jumps at the box's edges, because the part
/// of the sampled gradient along each clamped axis is dropped. It is usually
/// shorter than 1; use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get a
/// direction from it. Outside the box, a distance below about 4.4e-16 has no
/// reliable direction, and its gradient is zero.
///
/// @family sdf_extend_grad
/// @variant dim=2d
@must_use public fn sdf_extend_grad_2d(sample: vec3f, offset: vec2f) -> vec3f {
    // The distance is the length of a vector made of the sampled distance and
    // the offset to the box.
    let legs = vec3f(max(sample.x, 0.0), offset);
    let direction = normalize_or_zero_vec3f(legs);

    // Moving the point along a clamped axis leaves the clamped point in place,
    // so only the other axes change the sampled distance.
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
    // Measure against the box the rounding shrinks to: its gaps say how far
    // `point` extends past each face, mirrored into the positive quadrant.
    let side = select(vec3f(-1.0), vec3f(1.0), point >= vec3f(0.0));
    let gap = abs(point) - (half_extents - radius);

    // Inside, the nearest face is the one with the largest gap.
    let on_x = gap.x >= max(gap.y, gap.z);
    let on_y = !on_x && gap.y >= gap.z;
    let face = side * vec3f(f32(on_x), f32(on_y), f32(!on_x && !on_y));

    // Outside the shrunken box, point away from its nearest point; when no
    // gap is positive, the vector is zero and the face normal is used.
    let normal = normalize_or_vec3f(side * max(gap, vec3f(0.0)), face);
    return vec4f(sdf_rounded_box_3d(point, half_extents, radius), normal);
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

/// Returns an estimate of the signed distance from a point outside a stored
/// distance grid to the shape in the grid, with its gradient:
/// `(distance, d/dx, d/dy, d/dz)`.
///
/// Clamp the point to the box whose faces pass through the centres of the
/// grid's outermost samples, and read the grid at the clamped point:
///
/// - `sample` is the distance there, with its gradient in `yzw`, such as
///   [`trilinear_grad`](nibe_gpu::math::interpolation::trilinear_grad) returns.
/// - `offset` is the point minus the clamped point, along the grid's axes and
///   in the same units as the distance. A component must be exactly zero where
///   clamping left the point unchanged on that axis.
///
/// When `offset` is zero the point is inside the box, and the result is `sample`
/// unchanged, including a negative distance.
///
/// The whole shape must lie inside that box. The result is wrong for terrain
/// and for any shape that the box cuts off, since the part outside the box is
/// ignored.
///
/// With an exact `sample`, the distance outside the box is never more than the
/// true distance, and never less than about 0.707 of it, up to rounding. If
/// `sample.x` is also nonnegative, the true distance is at most
/// `sample.x + length(offset)`.
///
/// If the grid caps its distances at a maximum, the result is still never more
/// than the true distance, but it can be far less.
///
/// An error in the sampled distance changes the result by at most that error. A
/// value interpolated between samples is not exact and is often too large, so
/// the result can exceed the true distance: when ray marching, first subtract
/// the grid's largest error from the sampled distance.
///
/// The distance is continuous across the box's faces, unless the sampled distance
/// there is negative. Outside the box a negative `sample.x` counts as zero, as
/// for a shape that reaches the face.
///
/// The gradient is that of the returned distance, assuming the sampled gradient
/// is that of the sampled distance. It jumps at the box's faces, because the part
/// of the sampled gradient along each clamped axis is dropped. It is usually
/// shorter than 1; use
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero) to get a
/// direction from it. Outside the box, a distance below about 4.4e-16 has no
/// reliable direction, and its gradient is zero.
///
/// @family sdf_extend_grad
/// @variant dim=3d
@must_use public fn sdf_extend_grad_3d(sample: vec4f, offset: vec3f) -> vec4f {
    // The distance is the length of a vector made of the sampled distance and
    // the offset to the box.
    let legs = vec4f(max(sample.x, 0.0), offset);
    let direction = normalize_or_zero_vec4f(legs);

    // Moving the point along a clamped axis leaves the clamped point in place,
    // so only the other axes change the sampled distance.
    let is_clamped = offset != vec3f(0.0);
    let slope = select(sample.yzw, vec3f(0.0), is_clamped);

    let outside = vec4f(sqrt(dot(legs, legs)), direction.yzw + direction.x * slope);
    return select(sample, outside, any(is_clamped));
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
