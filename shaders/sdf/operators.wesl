// Generated from src/shaders/sdf/operators.wesl.j2. Do not edit.
//! Combine, reshape, and repeat signed-distance shapes from modules such as
//! `sdf::primitives`. Blend shapes together, add flat bevels or rounded
//! fillets, round edges, or turn a solid shape into a hollow shell. To
//! repeat or mirror a shape, in a grid or around a centre, transform the
//! query point before measuring its distance.
//!
//! Twisting and bending also transform the query point, but they stretch
//! space. The distance measured at the transformed point can then exceed
//! the true distance. Each of these functions gives a factor to divide the
//! distance by to restore a bound.
//!
//! The repetition functions return a cell result you can use to give
//! each repeated copy its own material or colour. Use the
//! blend-factor functions to mix the materials or
//! colours of two shapes across a smooth join.
//!
//! Distance operators use distances measured at the same point, in the same
//! units. Results are negative inside, zero on the surface, and positive
//! outside. Each operator explains where its distance is exact and where
//! it is only a bound: inside the shape, outside it, or both. A bound has the right
//! sign and never exceeds the true distance in magnitude, making it useful
//! for ray-marching steps. These guarantees assume exact input distances;
//! inputs that are only bounds give, at best, a bound.
//!
//! For joins without a blend or bevel, use `min(a, b)` for union (exact only
//! outside), `max(a, b)` for intersection (a bound), or `max(a, -b)` to remove
//! `b` from `a` (a bound).
//!
//! This example blends a ball onto each of two opposite sides of a box, then
//! repeats the shape in a 3 by 3 grid in the xz plane, 4 units apart:
//!
//! ```wesl
//! import nibe_gpu::sdf::operators::{
//!     sdf_mirror_3d,
//!     sdf_repeat_limited_3d,
//!     sdf_smooth_union,
//! };
//! import nibe_gpu::sdf::primitives::{sdf_box_3d, sdf_sphere};
//!
//! // Measure the combined shape at `point`.
//! fn scene(point: vec3f) -> f32 {
//!     let local = sdf_repeat_limited_3d(point, vec3f(4.0), vec3u(3u, 1u, 3u)).local;
//!     let block = sdf_box_3d(local, vec3f(0.5));
//!     // Mirror the ball on the positive x side across x = 0.
//!     let side = sdf_mirror_3d(local, vec3f(1.0, 0.0, 0.0), 0.0);
//!     let balls = sdf_sphere(side - vec3f(0.9, 0.0, 0.0), 0.4);
//!     return sdf_smooth_union(block, balls, 0.2);
//! }
//! ```
//!
//! ### Repeat a shape without mirror symmetry
//!
//! [`sdf_repeat`], [`sdf_repeat_limited`] and [`sdf_repeat_polar`] pick one
//! cell. When a shape is off centre or differs from side to side, the copy in
//! another cell can be closer. The candidate functions, such as
//! [`sdf_repeat_candidate`], give the few cells that can hold the closest
//! copy. Evaluate the shape in each and keep the smallest distance:
//!
//! ```wesl
//! import nibe_gpu::sdf::operators::sdf_repeat_candidate_2d;
//! import nibe_gpu::sdf::primitives::sdf_round_cone_2d;
//!
//! // Measure a grid of leaning drops, 2 units apart.
//! fn drops(point: vec2f) -> f32 {
//!     var distance = 1e30;
//!     for (var i = 0u; i < 4u; i++) {
//!         let local = sdf_repeat_candidate_2d(point, vec2f(2.0), i).local;
//!         let drop = sdf_round_cone_2d(local, vec2f(-0.4), vec2f(0.5, 0.6), 0.4, 0.1);
//!         distance = min(distance, drop);
//!     }
//!     return distance;
//! }
//! ```
//!
//! If every other copy may be a mirror image, [`sdf_repeat_mirrored`] needs
//! only one evaluation.

import nibe_gpu::math::complex::{
    complex_arg,
    complex_conj_vec2f,
    complex_mul_vec2f,
    complex_root_of_unity
};
import nibe_gpu::math::consts::{below_pi_f32, frac_1_sqrt_2, tau};
import nibe_gpu::transforms::rotation::rotate_2d;

/// Returns a distance bound for two shapes joined with a smooth blend.
/// `a` and `b` are their signed distances at the same point.
///
/// `width` sets the blend size in distance units and must be positive.
/// When the distances differ by at least `width`, the result is `min(a, b)`.
/// Closer distances add material between the shapes: the result decreases
/// from `min(a, b)` by up to `width / 4`, reached when `a` equals `b`.
///
/// To blend three or more shapes, blend two first, then pass their result
/// into another call with the next shape's distance. Changing the order
/// can change the final shape.
///
@must_use public fn sdf_smooth_union(a: f32, b: f32, width: f32) -> f32 {
    // Subtract up to `width / 4`; stop blending when the gap reaches `width`.
    let overlap = max(width - abs(a - b), 0.0);
    return min(a, b) - overlap * overlap / (4.0 * width);
}

/// Returns a distance bound for the region shared by two shapes, with a
/// smooth blend along their join. `a` and `b` are their signed distances
/// at the same point.
///
/// `width` sets the blend size in distance units and must be positive.
/// When the distances differ by at least `width`, the result is `max(a, b)`.
/// Closer distances remove material along the join: the result increases
/// from `max(a, b)` by up to `width / 4`, reached when `a` equals `b`.
///
@must_use public fn sdf_smooth_intersection(a: f32, b: f32, width: f32) -> f32 {
    // Add the blend to remove material along the intersection.
    let overlap = max(width - abs(a - b), 0.0);
    return max(a, b) + overlap * overlap / (4.0 * width);
}

/// Returns a distance bound for a shape with another shape cut out of it,
/// with a smooth blend along the cut. `a` is the signed distance to the
/// shape to keep; `b` is the signed distance to the shape to remove.
/// Measure both at the same point.
///
/// `width` sets the blend size in distance units and must be positive.
/// The cut blends `a` with `-b`, the distance to the outside of the removed
/// shape, as in [`sdf_smooth_intersection`]. When `a` and `-b` differ by
/// at least `width`, the result is `max(a, -b)`.
///
@must_use public fn sdf_smooth_subtraction(a: f32, b: f32, width: f32) -> f32 {
    return sdf_smooth_intersection(a, -b, width);
}

/// Returns a material blend factor for [`sdf_smooth_union`]: 0 selects
/// shape `a`, 1 selects shape `b`, and values between them mix the two.
/// For example, use `mix(colour_a, colour_b, blend)` to blend their colours.
///
/// Pass the same signed distances `a` and `b` and positive `width` used for
/// the smooth union. `width` is measured in distance units.
/// The factor is 0 when `a <= b - width`, 1 when `b <= a - width`, and
/// 0.5 when `a` equals `b`. Within the blend, it increases linearly with
/// `a - b`, giving more weight to the shape with the smaller distance.
///
@must_use public fn sdf_smooth_union_blend(a: f32, b: f32, width: f32) -> f32 {
    // Give `b` more weight as its distance falls below `a`.
    return clamp(0.5 + (a - b) / (2.0 * width), 0.0, 1.0);
}

/// Returns a material blend factor for [`sdf_smooth_intersection`]:
/// 0 selects shape `a`, 1 selects shape `b`, and values between them mix
/// the two. For example, use `mix(colour_a, colour_b, blend)`.
///
/// Pass the same signed distances `a` and `b` and positive `width` used for
/// the smooth intersection. `width` is measured in distance units.
/// The factor is 0 when `b <= a - width`, 1 when `a <= b - width`, and
/// 0.5 when `a` equals `b`. Within the blend, it increases linearly with
/// `b - a`, giving more weight to the shape with the larger distance.
///
@must_use public fn sdf_smooth_intersection_blend(a: f32, b: f32, width: f32) -> f32 {
    // Give `b` more weight as its distance rises above `a`.
    return clamp(0.5 + (b - a) / (2.0 * width), 0.0, 1.0);
}

/// Returns a material blend factor for [`sdf_smooth_subtraction`]:
/// 0 selects the surface of shape `a`, and 1 selects the cut made by
/// shape `b`. Values between them mix the two. For example, use
/// `mix(colour_a, colour_cut, blend)` to give the cut its own colour.
///
/// Pass the same signed distances `a` and `b` and positive `width` used for
/// the smooth subtraction. `a` describes the shape to keep and `b` the
/// shape to remove; `width` is measured in distance units.
/// The factor is 0 when `-b <= a - width`, 1 when `a <= -b - width`, and
/// 0.5 when `a` equals `-b`.
///
@must_use public fn sdf_smooth_subtraction_blend(a: f32, b: f32, width: f32) -> f32 {
    return sdf_smooth_intersection_blend(a, -b, width);
}

/// Returns the signed distance for two shapes joined by a flat bevel
/// filling the inside corner where their surfaces cross.
/// `a` and `b` are their signed distances at the same point.
///
/// `size` sets the bevel size in distance units and must be nonnegative.
/// For flat surfaces crossing at a right angle, the bevel is a flat face
/// at 45 degrees to each surface. It meets each surface `size` from their
/// line of intersection.
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is exact outside the joined shape and a bound inside.
/// At other angles, its magnitude can exceed the true distance by up to a
/// factor of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2) (√½, from
/// `math::consts`) when a bound is needed, for example when choosing a
/// ray-marching step.
///
@must_use public fn sdf_chamfer_union(a: f32, b: f32, size: f32) -> f32 {
    // The bevel lies at `a + b = size`. The factor √½ gives a distance
    // for perpendicular surface normals.
    return min(min(a, b), (a + b - size) * frac_1_sqrt_2);
}

/// Returns the signed distance for the region shared by two shapes, with
/// a flat bevel cutting off the outside edge where their surfaces cross.
/// `a` and `b` are their signed distances at the same point.
///
/// `size` sets the bevel size in distance units and must be nonnegative.
/// For flat surfaces crossing at a right angle, the bevel is a flat face
/// at 45 degrees to each surface. It meets each surface `size` from their
/// line of intersection.
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is a bound.
/// At other angles, its magnitude can exceed the true distance by up to a
/// factor of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2) (√½, from
/// `math::consts`) when a bound is needed, for example when choosing a
/// ray-marching step.
///
@must_use public fn sdf_chamfer_intersection(a: f32, b: f32, size: f32) -> f32 {
    // The bevel lies at `a + b = -size`, with the same scale as the union.
    return max(max(a, b), (a + b + size) * frac_1_sqrt_2);
}

/// Returns the signed distance for a shape with another shape cut out of
/// it, with a flat bevel along the cut where their surfaces cross.
/// `a` is the signed distance to the shape to keep; `b` is the signed
/// distance to the shape to remove. Measure both at the same point.
///
/// `size` sets the bevel size in distance units and must be nonnegative.
/// For flat surfaces crossing at a right angle, the bevel is a flat face
/// at 45 degrees to each surface. It meets each surface `size` from their
/// line of intersection.
///
/// The cut joins `a` with `-b`, the distance to the outside of the removed
/// shape, as in [`sdf_chamfer_intersection`].
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is a bound.
/// At other angles, its magnitude can exceed the true distance by up to a
/// factor of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2) (√½, from
/// `math::consts`) when a bound is needed, for example when choosing a
/// ray-marching step.
///
@must_use public fn sdf_chamfer_subtraction(a: f32, b: f32, size: f32) -> f32 {
    return sdf_chamfer_intersection(a, -b, size);
}

/// Returns the signed distance for two shapes joined by a rounded fillet
/// filling the inside corner where their surfaces cross.
/// `a` and `b` are their signed distances at the same point.
///
/// `radius` sets the fillet radius in distance units and must be
/// nonnegative. For flat surfaces crossing at a right angle, the fillet is
/// a quarter circle of this radius, tangent to both surfaces. It meets each
/// surface `radius` from their line of intersection.
///
/// When either distance is at least `radius`, the result is `min(a, b)`.
/// Otherwise the result is below `min(a, b)`, adding material near the
/// corner. For a blend with no corner at all, use [`sdf_smooth_union`].
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is exact, both inside and outside the joined shape.
/// For flat surfaces crossing at other angles, the result is a bound when
/// the gap between the shapes, where the fillet sits, is narrower than a
/// right angle. When the gap is wider, its magnitude can exceed the true
/// distance by up to a factor of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2)
/// (√½, from `math::consts`) when a bound is needed, for example when
/// choosing a ray-marching step.
///
/// When the gap is nearly flat, with the surfaces almost continuing each
/// other, `sdf_smooth_union` stays closer to a distance bound.
/// On curved surfaces, keep `radius` small compared with their radius of
/// curvature: larger fillets are less accurate.
///
@must_use public fn sdf_fillet_union(a: f32, b: f32, radius: f32) -> f32 {
    // Within `radius` of both surfaces, measure from the circle centred
    // `radius` from each surface; elsewhere, use the nearer surface.
    let corner = max(vec2f(radius - a, radius - b), vec2f(0.0));
    return max(radius, min(a, b)) - length(corner);
}

/// Returns the signed distance for the region shared by two shapes, with
/// a rounded fillet replacing the outside edge where their surfaces cross.
/// `a` and `b` are their signed distances at the same point.
///
/// `radius` sets the fillet radius in distance units and must be
/// nonnegative. For flat surfaces crossing at a right angle, the fillet is
/// a quarter circle of this radius, tangent to both surfaces. It meets each
/// surface `radius` from their line of intersection.
///
/// When either distance is at most `-radius`, the result is `max(a, b)`.
/// Otherwise the result is above `max(a, b)`, removing material near the
/// edge. For a blend with no edge at all, use
/// [`sdf_smooth_intersection`].
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is exact, both inside and outside the shared region.
/// For flat surfaces crossing at other angles, the result is a bound when
/// the edge being rounded is sharper than a right angle. When the edge is
/// blunter, its magnitude can exceed the true distance by up to a factor
/// of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2) (√½, from
/// `math::consts`) when a bound is needed, for example when choosing a
/// ray-marching step, at the cost of shorter steps.
///
/// When the edge is nearly flat, with the surfaces almost continuing each
/// other, `sdf_smooth_intersection` stays closer to a distance bound.
/// On curved surfaces, keep `radius` small compared with their radius of
/// curvature: larger fillets are less accurate.
///
@must_use public fn sdf_fillet_intersection(a: f32, b: f32, radius: f32) -> f32 {
    // Within `radius` of both surfaces, measure from the circle centred
    // `radius` inside each surface; elsewhere, use the farther surface.
    let corner = max(vec2f(a + radius, b + radius), vec2f(0.0));
    return min(-radius, max(a, b)) + length(corner);
}

/// Returns the signed distance for a shape with another shape cut out of
/// it, with a rounded fillet replacing the edge where the cut meets the
/// surface. `a` is the signed distance to the shape to keep; `b` is the
/// signed distance to the shape to remove. Measure both at the same point.
///
/// `radius` sets the fillet radius in distance units and must be
/// nonnegative. For flat surfaces crossing at a right angle, the fillet is
/// a quarter circle of this radius, tangent to both surfaces. It meets each
/// surface `radius` from their line of intersection.
///
/// The cut joins `a` with `-b`, the distance to the outside of the removed
/// shape, as in [`sdf_fillet_intersection`].
///
/// With exact input distances and flat surfaces crossing at a right angle,
/// the result is exact, both inside and outside the remaining shape.
/// For flat surfaces crossing at other angles, the result is a bound when
/// the remaining shape's edge along the cut is sharper than a right angle.
/// When that edge is blunter, its magnitude can exceed the true distance by
/// up to a factor of √2. Multiply the result by
/// [`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2) (√½, from
/// `math::consts`) when a bound is needed, at the cost of shorter
/// ray-marching steps.
///
@must_use public fn sdf_fillet_subtraction(a: f32, b: f32, radius: f32) -> f32 {
    return sdf_fillet_intersection(a, -b, radius);
}

/// Returns the signed distance for a shape expanded outward by `radius`,
/// rounding its edges and corners. `distance` is the signed distance to
/// the original shape.
///
/// `radius` must be nonnegative. The expanded shape includes every point
/// within `radius` of the original and extends `radius` farther in each
/// direction. To round a shape without enlarging it, shrink it by `radius`
/// first, as [`sdf_rounded_box`](nibe_gpu::sdf::primitives::sdf_rounded_box)
/// does.
///
/// With an exact input distance, the result is exact outside the expanded
/// shape and a bound inside.
///
@must_use public fn sdf_round(distance: f32, radius: f32) -> f32 {
    return distance - radius;
}

/// Returns the signed distance for a hollow shell around a shape's surface.
/// `distance` is the signed distance to the original shape.
///
/// `half_thickness` must be nonnegative. The wall extends this far on each
/// side of the original surface, giving a total thickness of twice
/// `half_thickness`. Applying this operation again can split the wall into
/// two thinner walls.
///
/// With an exact input distance, the result is exact outside the shell
/// and a bound inside its wall.
///
@must_use public fn sdf_shell(distance: f32, half_thickness: f32) -> f32 {
    return abs(distance) - half_thickness;
}

/// Returns the signed distance to a solid made by giving a 2D shape
/// a uniform thickness. A circle becomes a cylinder, for example.
///
/// Use the same length units for all three arguments. For `distance`,
/// project the point onto the shape's plane and measure its signed distance
/// to the outline there, negative inside. `height` is the point's signed
/// distance from the plane.
///
/// The solid extends `half_height` on each side of the plane, with flat
/// ends. `half_height` must be nonnegative. Zero gives a flat shape, so
/// the result is never negative.
///
/// This cylinder extends from y = 0 to y = 3. Subtracting 1.5 from
/// `point.y` measures height from the middle of the cylinder.
///
/// ```wesl
/// let circle = sdf_circle(point.xz, 1.0);
/// let cylinder = sdf_extrude(circle, point.y - 1.5, 1.5);
/// ```
///
/// An exact 2D distance gives an exact 3D distance both inside and
/// outside the solid. A 2D distance bound gives a 3D distance bound.
///
@must_use public fn sdf_extrude(distance: f32, height: f32, half_height: f32) -> f32 {
    // Outside, combine the gaps beyond the side and the nearest end.
    // Inside, use the signed distance to the closer surface.
    let gap = vec2f(distance, abs(height) - half_height);
    return length(max(gap, vec2f(0.0))) + min(max(gap.x, gap.y), 0.0);
}

/// The result from [`sdf_repeat`], [`sdf_repeat_limited`],
/// [`sdf_repeat_mirrored`], [`sdf_repeat_limited_mirrored`],
/// [`sdf_repeat_candidate`] or [`sdf_repeat_limited_candidate`], identifying the
/// selected grid cell and locating the point relative to its centre.
/// @family SdfRepeatCell
/// @variant dim=2d
public struct SdfRepeatCell_2d {
    /// Point coordinates measured from the selected cell's centre. Evaluate
    /// the shape's distance at these coordinates to repeat it in this cell.
    local: vec2f,

    /// Cell number along each axis. Use it to choose a colour or material
    /// for each copy, for example by hashing it into a random seed. See
    /// the repetition function for where numbering starts.
    index: vec2i,
}

/// Returns the selected cell in an infinite grid and `point`'s coordinates
/// relative to its centre. Evaluate a shape's distance at the returned
/// `local` coordinates to repeat the shape across the grid.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering. Cell `index` is centred at `index * cell`,
/// with index zero at the origin.
///
/// Every component of `point / cell` must be less than 2^31 in
/// magnitude so the index fits in `i32`. Beyond 2^24 cells from the
/// origin, `f32` cannot distinguish every neighbouring cell, so indices
/// skip values.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates, so copies far from the origin lose detail.
///
/// A point within a few ULP of a cell boundary may be assigned to either
/// neighbouring cell. Its `local` coordinate can then exceed half a cell
/// by that small distance. Otherwise, each coordinate is within half a
/// cell of zero. `local` and `index` always describe the same cell.
///
/// For exact repeated distances, use an exact shape distance and a shape
/// that fits strictly inside one cell, without touching its boundary. The
/// shape must have mirror symmetry along every axis: changing the sign of
/// any local coordinate must leave the shape unchanged. A small sphere or
/// box centred on the origin meets these conditions.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape.
/// If these conditions are not met, a neighbouring copy may be closer
/// than the selected copy, so distances may be too large.
///
/// For a shape without that symmetry, use [`sdf_repeat_candidate`].
///
/// @family sdf_repeat
/// @variant dim=2d
@must_use public fn sdf_repeat_2d(point: vec2f, cell: vec2f) -> SdfRepeatCell_2d {
    let centre = round(point / cell);
    return SdfRepeatCell_2d(point - cell * centre, vec2i(centre));
}

/// Returns the selected cell in an infinite grid and `point`'s coordinates
/// relative to its centre, mirrored in every other cell. Evaluate a shape's
/// distance at the returned `local` coordinates to repeat the shape across
/// the grid, with each copy the mirror image of its neighbours.
///
/// Cells are selected and numbered as by [`sdf_repeat`], so cell `index` is
/// centred at `index * cell`. Along each axis where the cell index is odd,
/// the `local` coordinate has its sign changed, mirroring that copy along
/// the axis. The cell at the origin is not mirrored.
///
/// Every other copy is therefore a mirror image, so handedness alternates
/// from cell to cell: text, for example, reads backwards in cells with an
/// odd index.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing gives the same `local` coordinates as its
/// absolute value, but reverses the cell numbering.
///
/// Every component of `point / cell` must be less than 2^31 in
/// magnitude so the index fits in `i32`. Beyond 2^24 cells from the
/// origin, `f32` cannot distinguish every neighbouring cell, so indices
/// skip values.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates, so copies far from the origin lose detail.
///
/// A point within a few ULP of a cell boundary may be assigned to either
/// neighbouring cell. Its `local` coordinate can then exceed half a cell by
/// that small distance. Because neighbouring copies are mirror images, both
/// choices give nearly the same `local` coordinates. Otherwise, each
/// coordinate is within half a cell of zero. `local` and `index` always
/// describe the same cell.
///
/// With an exact shape distance, repeated distances are exact when the shape
/// fits strictly inside one cell, without touching its boundary. Asymmetric
/// shapes are supported, so a shape placed off
/// centre or with a different shape on each side still repeats exactly.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the cell boundary, only the part inside the cell and its
/// mirror images remain. In that case, the distance is a bound.
///
/// @family sdf_repeat_mirrored
/// @variant dim=2d
@must_use public fn sdf_repeat_mirrored_2d(point: vec2f, cell: vec2f) -> SdfRepeatCell_2d {
    // Change the sign of the offset along axes with an odd cell index.
    let repeated = sdf_repeat_2d(point, cell);
    let odd = (repeated.index & vec2i(1)) != vec2i(0);
    return SdfRepeatCell_2d(select(repeated.local, -repeated.local, odd), repeated.index);
}

/// Returns the nearest cell in a finite grid and `point`'s coordinates
/// relative to its centre. Evaluate a shape's distance at the returned
/// `local` coordinates to repeat the shape `count` times along each axis.
/// Points beyond the grid select the nearest edge cell.
///
/// The grid is centred on the origin. An odd count places a cell centre
/// at zero on that axis; an even count places zero halfway between the
/// two middle centres. Each component of `count` must be from 1 to
/// 2^24, inclusive.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering.
///
/// Along each axis, indices run from 0 to `count - 1`. Cell `index` is
/// centred at `(index - (count - 1) / 2) * cell`. With positive spacing,
/// index 0 is at the most negative end of the grid; with negative spacing,
/// it is at the most positive end. Every index fits in `i32`.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates.
///
/// Inside the grid, a point within a few ULP of a cell boundary may be
/// assigned to either neighbouring cell. Its `local` coordinate can then
/// exceed half a cell by that small distance. Otherwise, inside the grid,
/// each coordinate is within half a cell of zero. `local` and `index`
/// always describe the same cell.
///
/// For exact repeated distances, use an exact shape distance and a shape
/// that fits strictly inside one cell, without touching its boundary. The
/// shape must have mirror symmetry along every axis: changing the sign of
/// any local coordinate must leave the shape unchanged. A small sphere or
/// box centred on the origin meets these conditions.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape.
/// If these conditions are not met, a neighbouring copy may be closer
/// than the selected copy, so distances may be too large.
///
/// For a shape without that symmetry, use [`sdf_repeat_limited_candidate`].
///
/// Known issue: on NVIDIA GPUs with Vulkan, a point near the grid centre
/// can select a neighbouring cell when an axis has close to 2^24 cells
/// and both `point` and `count` are shader constants. Reading the inputs
/// from a buffer avoided the error. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family sdf_repeat_limited
/// @variant dim=2d
@must_use
public fn sdf_repeat_limited_2d(point: vec2f, cell: vec2f, count: vec2u) -> SdfRepeatCell_2d {
    // Measure centres from the grid midpoint in units of `cell`. Centres
    // are whole numbers for odd counts and halfway between whole numbers
    // for even counts. Round here to preserve precision near the origin
    // even in large grids, then clamp to select the nearest edge cell.
    let middle = (vec2f(count) - 1.0) * 0.5;
    let shift = middle - floor(middle);
    let centre = clamp(round(point / cell - shift) + shift, -middle, middle);

    // Shift to indices starting at zero. Both terms are integers or
    // half-integers with magnitude below 2^24, and their sum is an exactly
    // representable integer in 0..count - 1.
    return SdfRepeatCell_2d(point - cell * centre, vec2i(centre + middle));
}

/// Returns the nearest cell in a finite grid and `point`'s coordinates
/// relative to its centre, mirrored in every other cell. Evaluate a shape's
/// distance at the returned `local` coordinates to repeat the shape `count`
/// times along each axis, with each copy the mirror image of its
/// neighbours. Points beyond the grid select the nearest edge cell.
///
/// Cells are selected and numbered as by [`sdf_repeat_limited`]: along each
/// axis, indices run from 0 to `count - 1`, and cell `index` is centred at
/// `(index - (count - 1) / 2) * cell`. Each component of `count` must be
/// from 1 to 2^24, inclusive.
///
/// Along each axis where the cell index is odd, the `local` coordinate has
/// its sign changed, mirroring that copy along the axis. Cell 0, at one end
/// of the grid, is not mirrored. Handedness therefore alternates from cell
/// to cell, and with an odd count of 3, 7, 11 and so on, the copy centred
/// at the origin is mirrored.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering, so index 0 is at the most positive end of
/// the grid. With an even count, this also swaps which copies are mirrored.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates.
///
/// Inside the grid, a point within a few ULP of a cell boundary may be
/// assigned to either neighbouring cell. Its `local` coordinate can then
/// exceed half a cell by that small distance. Because neighbouring copies
/// are mirror images, both choices give nearly the same `local`
/// coordinates. Otherwise, inside the grid, each coordinate is within half
/// a cell of zero. Beyond the grid, `local` grows with the distance from
/// the edge cell's centre. `local` and `index` always describe the same
/// cell.
///
/// With an exact shape distance, repeated distances are exact when the shape
/// fits strictly inside one cell, without touching its boundary. This holds
/// beyond the grid too. Asymmetric shapes are supported, so a shape placed off
/// centre or with a different shape on
/// each side still repeats exactly.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses a boundary between two cells, it is folded there: only
/// the part inside each cell and its mirror images remain. In that case,
/// the distance is a bound. The grid's outer faces do not fold the shape,
/// so edge copies keep any part that extends beyond the grid.
///
/// Known issue: this function selects cells the same way as
/// [`sdf_repeat_limited`], which can pick a neighbouring cell near the grid
/// centre on NVIDIA GPUs with Vulkan. This can happen with constant `point`
/// and `count` and close to 2^24 cells along an axis. No incorrect result
/// has been observed for the mirrored version. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family sdf_repeat_limited_mirrored
/// @variant dim=2d
@must_use
public fn sdf_repeat_limited_mirrored_2d(
    point: vec2f,
    cell: vec2f,
    count: vec2u,
) -> SdfRepeatCell_2d {
    // Change the sign of the offset along axes with an odd cell index.
    let repeated = sdf_repeat_limited_2d(point, cell, count);
    let odd = (repeated.index & vec2i(1)) != vec2i(0);
    return SdfRepeatCell_2d(select(repeated.local, -repeated.local, odd), repeated.index);
}

/// Returns one of the cells of an infinite grid that can hold the copy of a
/// shape closest to `point`, and `point`'s coordinates relative to that cell's
/// centre. Use it to repeat a shape without mirror symmetry, for which the
/// single cell from [`sdf_repeat`] is not enough.
///
/// Call it once for each candidate, which `i` selects. Evaluate the shape at the
/// returned `local` coordinates of every candidate and take the smallest
/// distance. The `index` of the closest one can give each copy its own colour or
/// material.
///
/// There are 4 candidates, with `i` from 0 to 3. A larger `i` starts again from the
/// first, so 4 selects the same cell as 0.
///
/// The candidates are the cells whose centres surround `point`. Their order
/// says nothing about which is closest.
///
/// `cell` sets the spacing and the numbering, and limits `point`, as for
/// `sdf_repeat`. As there, each `local` coordinate has a rounding error of about
/// one ULP at the size of the matching `point` component.
///
/// With an exact shape distance, the smallest distance is exact when the shape
/// fits strictly inside one cell, without touching its boundary. The shape
/// needs no symmetry and can be anywhere in the cell.
///
/// If the shape touches the cell boundary, neighbouring copies can meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the boundary, the closest copy can be in a cell that is not
/// among the candidates, so distances may be too large.
///
/// For a shape that reaches past its cell, find the cells yourself instead.
/// Along each axis, let `h` be the farthest the shape reaches from the centre of
/// its cell, and `s` the size of the spacing. Check the `ceil(2 * h / s) + 1`
/// cells whose centres are closest to `point` along that axis, in every
/// combination across the axes. Where copies overlap, the smallest distance is a
/// bound inside the combined shape.
///
/// The shape must be the same in every cell. If it varies with `index`, the
/// closest copy can also be in another cell. While every copy stays inside its
/// own cell, those other cells are at least half a cell away. Take the smaller
/// of the result and half the smallest component of `abs(cell)` to get a bound.
///
/// @family sdf_repeat_candidate
/// @variant dim=2d
@must_use public fn sdf_repeat_candidate_2d(point: vec2f, cell: vec2f, i: u32) -> SdfRepeatCell_2d {
    // On each axis, one of the two centres on either side of the point is
    // enough. Suppose the point is at or above a centre, by at most half a
    // cell. Every part of the shape is within half a cell of its own centre,
    // so moving a copy from the cell below into this one never takes any part
    // farther from the point. Nor does moving one from two cells up into the
    // next cell. The other half of the cell is the mirror image.
    let step = (vec2u(i) >> vec2u(0u, 1u)) & vec2u(1u);
    let centre = floor(point / cell) + vec2f(step);
    return SdfRepeatCell_2d(point - cell * centre, vec2i(centre));
}

/// Returns one of the cells of a finite grid that can hold the copy of a shape
/// closest to `point`, and `point`'s coordinates relative to that cell's centre.
/// Use it to repeat a shape without mirror symmetry `count` times along each
/// axis, for which the single cell from [`sdf_repeat_limited`] is not enough.
///
/// Call it once for each candidate, which `i` selects. Evaluate the shape at the
/// returned `local` coordinates of every candidate and take the smallest
/// distance. The `index` of the closest one can give each copy its own colour or
/// material.
///
/// There are 4 candidates, with `i` from 0 to 3. A larger `i` starts again from the
/// first, so 4 selects the same cell as 0.
///
/// The candidates are the cells whose centres surround `point`. Beyond the
/// outermost centres, the edge cell stands in for the missing one, so the same
/// cell can appear more than once. The order of the candidates says nothing
/// about which is closest.
///
/// `cell` and `count` set the spacing, size and numbering of the grid, as for
/// `sdf_repeat_limited`. As there, each `local` coordinate has a rounding error
/// of about one ULP at the size of the matching `point` component.
///
/// With an exact shape distance, the smallest distance is exact when the shape
/// fits strictly inside one cell, without touching its boundary. The shape
/// needs no symmetry and can be anywhere in the cell.
///
/// If the shape touches the cell boundary, neighbouring copies can meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the boundary, the closest copy can be in a cell that is not
/// among the candidates, so distances may be too large.
///
/// For a shape that reaches past its cell, find the cells yourself instead.
/// Along each axis, let `h` be the farthest the shape reaches from the centre of
/// its cell, and `s` the size of the spacing. Check the `ceil(2 * h / s) + 1`
/// cells whose centres are closest to `point` along that axis, in every
/// combination across the axes. Where copies overlap, the smallest distance is a
/// bound inside the combined shape.
///
/// The shape must be the same in every cell. If it varies with `index`, the
/// closest copy can also be in another cell. While every copy stays inside its
/// own cell, those other cells are at least half a cell away. Take the smaller
/// of the result and half the smallest component of `abs(cell)` to get a bound.
///
/// These guarantees also hold for points beyond the grid.
///
/// This function has not been tested on NVIDIA GPUs with Vulkan, where
/// `sdf_repeat_limited` has a
/// [known issue](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan)
/// with constant inputs and very large grids.
///
/// @family sdf_repeat_limited_candidate
/// @variant dim=2d
@must_use
public fn sdf_repeat_limited_candidate_2d(
    point: vec2f,
    cell: vec2f,
    count: vec2u,
    i: u32,
) -> SdfRepeatCell_2d {
    // Measure centres from the grid midpoint in units of `cell`, as
    // `sdf_repeat_limited` does: whole numbers for odd counts, and halfway
    // between whole numbers for even counts.
    let middle = (vec2f(count) - 1.0) * 0.5;
    let shift = middle - floor(middle);

    // Take the centres on either side of the point, as `sdf_repeat_candidate`
    // does. Past an outermost centre, the edge cell alone is enough.
    let step = (vec2u(i) >> vec2u(0u, 1u)) & vec2u(1u);
    let centre = clamp(floor(point / cell - shift) + shift + vec2f(step), -middle, middle);
    return SdfRepeatCell_2d(point - cell * centre, vec2i(centre + middle));
}

/// Returns `point` reflected onto the side of a line that `normal`
/// points towards. Points already on that side or on the line stay
/// unchanged. Evaluate a shape at the returned coordinates to mirror it
/// from that side onto the other side.
///
/// `normal` must have length 1. The line is defined by
/// `dot(normal, point) + offset = 0`, matching
/// [`sdf_line`](nibe_gpu::sdf::primitives::sdf_line).
/// `offset` is in distance units; zero places the line through the
/// origin. For example, a normal pointing along positive x and an offset
/// of `-2` place the line at `x = 2` and keep the side `x >= 2`.
///
/// With an exact shape distance, mirrored distances are exact when the
/// original shape lies entirely on the side `normal` points towards,
/// without touching the line.
///
/// If the shape touches the line without crossing it, its mirror image
/// touches it there. Distances remain exact outside the joined shape, but
/// are zero where the copies meet, even when that join is inside the
/// combined shape. If the original shape crosses the line, only the
/// part on the side `normal` points towards and its reflection remain.
/// In that case, the distance is a bound.
///
/// @family sdf_mirror
/// @variant dim=2d
@must_use public fn sdf_mirror_2d(point: vec2f, normal: vec2f, offset: f32) -> vec2f {
    // Reflect points behind the line by moving twice the distance to it.
    return point - 2.0 * min(dot(point, normal) + offset, 0.0) * normal;
}

/// The result from [`sdf_repeat`], [`sdf_repeat_limited`],
/// [`sdf_repeat_mirrored`], [`sdf_repeat_limited_mirrored`],
/// [`sdf_repeat_candidate`] or [`sdf_repeat_limited_candidate`], identifying the
/// selected grid cell and locating the point relative to its centre.
/// @family SdfRepeatCell
/// @variant dim=3d
public struct SdfRepeatCell_3d {
    /// Point coordinates measured from the selected cell's centre. Evaluate
    /// the shape's distance at these coordinates to repeat it in this cell.
    local: vec3f,

    /// Cell number along each axis. Use it to choose a colour or material
    /// for each copy, for example by hashing it into a random seed. See
    /// the repetition function for where numbering starts.
    index: vec3i,
}

/// Returns the selected cell in an infinite grid and `point`'s coordinates
/// relative to its centre. Evaluate a shape's distance at the returned
/// `local` coordinates to repeat the shape across the grid.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering. Cell `index` is centred at `index * cell`,
/// with index zero at the origin.
///
/// Every component of `point / cell` must be less than 2^31 in
/// magnitude so the index fits in `i32`. Beyond 2^24 cells from the
/// origin, `f32` cannot distinguish every neighbouring cell, so indices
/// skip values.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates, so copies far from the origin lose detail.
///
/// A point within a few ULP of a cell boundary may be assigned to either
/// neighbouring cell. Its `local` coordinate can then exceed half a cell
/// by that small distance. Otherwise, each coordinate is within half a
/// cell of zero. `local` and `index` always describe the same cell.
///
/// For exact repeated distances, use an exact shape distance and a shape
/// that fits strictly inside one cell, without touching its boundary. The
/// shape must have mirror symmetry along every axis: changing the sign of
/// any local coordinate must leave the shape unchanged. A small sphere or
/// box centred on the origin meets these conditions.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape.
/// If these conditions are not met, a neighbouring copy may be closer
/// than the selected copy, so distances may be too large.
///
/// For a shape without that symmetry, use [`sdf_repeat_candidate`].
///
/// @family sdf_repeat
/// @variant dim=3d
@must_use public fn sdf_repeat_3d(point: vec3f, cell: vec3f) -> SdfRepeatCell_3d {
    let centre = round(point / cell);
    return SdfRepeatCell_3d(point - cell * centre, vec3i(centre));
}

/// Returns the selected cell in an infinite grid and `point`'s coordinates
/// relative to its centre, mirrored in every other cell. Evaluate a shape's
/// distance at the returned `local` coordinates to repeat the shape across
/// the grid, with each copy the mirror image of its neighbours.
///
/// Cells are selected and numbered as by [`sdf_repeat`], so cell `index` is
/// centred at `index * cell`. Along each axis where the cell index is odd,
/// the `local` coordinate has its sign changed, mirroring that copy along
/// the axis. The cell at the origin is not mirrored.
///
/// Every other copy is therefore a mirror image, so handedness alternates
/// from cell to cell: text, for example, reads backwards in cells with an
/// odd index.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing gives the same `local` coordinates as its
/// absolute value, but reverses the cell numbering.
///
/// Every component of `point / cell` must be less than 2^31 in
/// magnitude so the index fits in `i32`. Beyond 2^24 cells from the
/// origin, `f32` cannot distinguish every neighbouring cell, so indices
/// skip values.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates, so copies far from the origin lose detail.
///
/// A point within a few ULP of a cell boundary may be assigned to either
/// neighbouring cell. Its `local` coordinate can then exceed half a cell by
/// that small distance. Because neighbouring copies are mirror images, both
/// choices give nearly the same `local` coordinates. Otherwise, each
/// coordinate is within half a cell of zero. `local` and `index` always
/// describe the same cell.
///
/// With an exact shape distance, repeated distances are exact when the shape
/// fits strictly inside one cell, without touching its boundary. Asymmetric
/// shapes are supported, so a shape placed off
/// centre or with a different shape on each side still repeats exactly.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the cell boundary, only the part inside the cell and its
/// mirror images remain. In that case, the distance is a bound.
///
/// @family sdf_repeat_mirrored
/// @variant dim=3d
@must_use public fn sdf_repeat_mirrored_3d(point: vec3f, cell: vec3f) -> SdfRepeatCell_3d {
    // Change the sign of the offset along axes with an odd cell index.
    let repeated = sdf_repeat_3d(point, cell);
    let odd = (repeated.index & vec3i(1)) != vec3i(0);
    return SdfRepeatCell_3d(select(repeated.local, -repeated.local, odd), repeated.index);
}

/// Returns the nearest cell in a finite grid and `point`'s coordinates
/// relative to its centre. Evaluate a shape's distance at the returned
/// `local` coordinates to repeat the shape `count` times along each axis.
/// Points beyond the grid select the nearest edge cell.
///
/// The grid is centred on the origin. An odd count places a cell centre
/// at zero on that axis; an even count places zero halfway between the
/// two middle centres. Each component of `count` must be from 1 to
/// 2^24, inclusive.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering.
///
/// Along each axis, indices run from 0 to `count - 1`. Cell `index` is
/// centred at `(index - (count - 1) / 2) * cell`. With positive spacing,
/// index 0 is at the most negative end of the grid; with negative spacing,
/// it is at the most positive end. Every index fits in `i32`.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates.
///
/// Inside the grid, a point within a few ULP of a cell boundary may be
/// assigned to either neighbouring cell. Its `local` coordinate can then
/// exceed half a cell by that small distance. Otherwise, inside the grid,
/// each coordinate is within half a cell of zero. `local` and `index`
/// always describe the same cell.
///
/// For exact repeated distances, use an exact shape distance and a shape
/// that fits strictly inside one cell, without touching its boundary. The
/// shape must have mirror symmetry along every axis: changing the sign of
/// any local coordinate must leave the shape unchanged. A small sphere or
/// box centred on the origin meets these conditions.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape.
/// If these conditions are not met, a neighbouring copy may be closer
/// than the selected copy, so distances may be too large.
///
/// For a shape without that symmetry, use [`sdf_repeat_limited_candidate`].
///
/// Known issue: on NVIDIA GPUs with Vulkan, a point near the grid centre
/// can select a neighbouring cell when an axis has close to 2^24 cells
/// and both `point` and `count` are shader constants. Reading the inputs
/// from a buffer avoided the error. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family sdf_repeat_limited
/// @variant dim=3d
@must_use
public fn sdf_repeat_limited_3d(point: vec3f, cell: vec3f, count: vec3u) -> SdfRepeatCell_3d {
    // Measure centres from the grid midpoint in units of `cell`. Centres
    // are whole numbers for odd counts and halfway between whole numbers
    // for even counts. Round here to preserve precision near the origin
    // even in large grids, then clamp to select the nearest edge cell.
    let middle = (vec3f(count) - 1.0) * 0.5;
    let shift = middle - floor(middle);
    let centre = clamp(round(point / cell - shift) + shift, -middle, middle);

    // Shift to indices starting at zero. Both terms are integers or
    // half-integers with magnitude below 2^24, and their sum is an exactly
    // representable integer in 0..count - 1.
    return SdfRepeatCell_3d(point - cell * centre, vec3i(centre + middle));
}

/// Returns the nearest cell in a finite grid and `point`'s coordinates
/// relative to its centre, mirrored in every other cell. Evaluate a shape's
/// distance at the returned `local` coordinates to repeat the shape `count`
/// times along each axis, with each copy the mirror image of its
/// neighbours. Points beyond the grid select the nearest edge cell.
///
/// Cells are selected and numbered as by [`sdf_repeat_limited`]: along each
/// axis, indices run from 0 to `count - 1`, and cell `index` is centred at
/// `(index - (count - 1) / 2) * cell`. Each component of `count` must be
/// from 1 to 2^24, inclusive.
///
/// Along each axis where the cell index is odd, the `local` coordinate has
/// its sign changed, mirroring that copy along the axis. Cell 0, at one end
/// of the grid, is not mirrored. Handedness therefore alternates from cell
/// to cell, and with an odd count of 3, 7, 11 and so on, the copy centred
/// at the origin is mirrored.
///
/// Each component of `cell` sets the spacing along that axis and must be
/// nonzero. Negative spacing has the same size as its absolute value, but
/// reverses the cell numbering, so index 0 is at the most positive end of
/// the grid. With an even count, this also swaps which copies are mirrored.
///
/// Each `local` coordinate has a rounding error of about one ULP at the
/// size of the matching `point` component. A
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) is one step
/// between neighbouring floating-point values. These steps grow with the
/// magnitude of the coordinates.
///
/// Inside the grid, a point within a few ULP of a cell boundary may be
/// assigned to either neighbouring cell. Its `local` coordinate can then
/// exceed half a cell by that small distance. Because neighbouring copies
/// are mirror images, both choices give nearly the same `local`
/// coordinates. Otherwise, inside the grid, each coordinate is within half
/// a cell of zero. Beyond the grid, `local` grows with the distance from
/// the edge cell's centre. `local` and `index` always describe the same
/// cell.
///
/// With an exact shape distance, repeated distances are exact when the shape
/// fits strictly inside one cell, without touching its boundary. This holds
/// beyond the grid too. Asymmetric shapes are supported, so a shape placed off
/// centre or with a different shape on
/// each side still repeats exactly.
///
/// If the shape touches the cell boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses a boundary between two cells, it is folded there: only
/// the part inside each cell and its mirror images remain. In that case,
/// the distance is a bound. The grid's outer faces do not fold the shape,
/// so edge copies keep any part that extends beyond the grid.
///
/// Known issue: this function selects cells the same way as
/// [`sdf_repeat_limited`], which can pick a neighbouring cell near the grid
/// centre on NVIDIA GPUs with Vulkan. This can happen with constant `point`
/// and `count` and close to 2^24 cells along an axis. No incorrect result
/// has been observed for the mirrored version. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family sdf_repeat_limited_mirrored
/// @variant dim=3d
@must_use
public fn sdf_repeat_limited_mirrored_3d(
    point: vec3f,
    cell: vec3f,
    count: vec3u,
) -> SdfRepeatCell_3d {
    // Change the sign of the offset along axes with an odd cell index.
    let repeated = sdf_repeat_limited_3d(point, cell, count);
    let odd = (repeated.index & vec3i(1)) != vec3i(0);
    return SdfRepeatCell_3d(select(repeated.local, -repeated.local, odd), repeated.index);
}

/// Returns one of the cells of an infinite grid that can hold the copy of a
/// shape closest to `point`, and `point`'s coordinates relative to that cell's
/// centre. Use it to repeat a shape without mirror symmetry, for which the
/// single cell from [`sdf_repeat`] is not enough.
///
/// Call it once for each candidate, which `i` selects. Evaluate the shape at the
/// returned `local` coordinates of every candidate and take the smallest
/// distance. The `index` of the closest one can give each copy its own colour or
/// material.
///
/// There are 8 candidates, with `i` from 0 to 7. A larger `i` starts again from the
/// first, so 8 selects the same cell as 0.
///
/// The candidates are the cells whose centres surround `point`. Their order
/// says nothing about which is closest.
///
/// `cell` sets the spacing and the numbering, and limits `point`, as for
/// `sdf_repeat`. As there, each `local` coordinate has a rounding error of about
/// one ULP at the size of the matching `point` component.
///
/// With an exact shape distance, the smallest distance is exact when the shape
/// fits strictly inside one cell, without touching its boundary. The shape
/// needs no symmetry and can be anywhere in the cell.
///
/// If the shape touches the cell boundary, neighbouring copies can meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the boundary, the closest copy can be in a cell that is not
/// among the candidates, so distances may be too large.
///
/// For a shape that reaches past its cell, find the cells yourself instead.
/// Along each axis, let `h` be the farthest the shape reaches from the centre of
/// its cell, and `s` the size of the spacing. Check the `ceil(2 * h / s) + 1`
/// cells whose centres are closest to `point` along that axis, in every
/// combination across the axes. Where copies overlap, the smallest distance is a
/// bound inside the combined shape.
///
/// The shape must be the same in every cell. If it varies with `index`, the
/// closest copy can also be in another cell. While every copy stays inside its
/// own cell, those other cells are at least half a cell away. Take the smaller
/// of the result and half the smallest component of `abs(cell)` to get a bound.
///
/// @family sdf_repeat_candidate
/// @variant dim=3d
@must_use public fn sdf_repeat_candidate_3d(point: vec3f, cell: vec3f, i: u32) -> SdfRepeatCell_3d {
    // On each axis, one of the two centres on either side of the point is
    // enough. Suppose the point is at or above a centre, by at most half a
    // cell. Every part of the shape is within half a cell of its own centre,
    // so moving a copy from the cell below into this one never takes any part
    // farther from the point. Nor does moving one from two cells up into the
    // next cell. The other half of the cell is the mirror image.
    let step = (vec3u(i) >> vec3u(0u, 1u, 2u)) & vec3u(1u);
    let centre = floor(point / cell) + vec3f(step);
    return SdfRepeatCell_3d(point - cell * centre, vec3i(centre));
}

/// Returns one of the cells of a finite grid that can hold the copy of a shape
/// closest to `point`, and `point`'s coordinates relative to that cell's centre.
/// Use it to repeat a shape without mirror symmetry `count` times along each
/// axis, for which the single cell from [`sdf_repeat_limited`] is not enough.
///
/// Call it once for each candidate, which `i` selects. Evaluate the shape at the
/// returned `local` coordinates of every candidate and take the smallest
/// distance. The `index` of the closest one can give each copy its own colour or
/// material.
///
/// There are 8 candidates, with `i` from 0 to 7. A larger `i` starts again from the
/// first, so 8 selects the same cell as 0.
///
/// The candidates are the cells whose centres surround `point`. Beyond the
/// outermost centres, the edge cell stands in for the missing one, so the same
/// cell can appear more than once. The order of the candidates says nothing
/// about which is closest.
///
/// `cell` and `count` set the spacing, size and numbering of the grid, as for
/// `sdf_repeat_limited`. As there, each `local` coordinate has a rounding error
/// of about one ULP at the size of the matching `point` component.
///
/// With an exact shape distance, the smallest distance is exact when the shape
/// fits strictly inside one cell, without touching its boundary. The shape
/// needs no symmetry and can be anywhere in the cell.
///
/// If the shape touches the cell boundary, neighbouring copies can meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape. If the
/// shape crosses the boundary, the closest copy can be in a cell that is not
/// among the candidates, so distances may be too large.
///
/// For a shape that reaches past its cell, find the cells yourself instead.
/// Along each axis, let `h` be the farthest the shape reaches from the centre of
/// its cell, and `s` the size of the spacing. Check the `ceil(2 * h / s) + 1`
/// cells whose centres are closest to `point` along that axis, in every
/// combination across the axes. Where copies overlap, the smallest distance is a
/// bound inside the combined shape.
///
/// The shape must be the same in every cell. If it varies with `index`, the
/// closest copy can also be in another cell. While every copy stays inside its
/// own cell, those other cells are at least half a cell away. Take the smaller
/// of the result and half the smallest component of `abs(cell)` to get a bound.
///
/// These guarantees also hold for points beyond the grid.
///
/// This function has not been tested on NVIDIA GPUs with Vulkan, where
/// `sdf_repeat_limited` has a
/// [known issue](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan)
/// with constant inputs and very large grids.
///
/// @family sdf_repeat_limited_candidate
/// @variant dim=3d
@must_use
public fn sdf_repeat_limited_candidate_3d(
    point: vec3f,
    cell: vec3f,
    count: vec3u,
    i: u32,
) -> SdfRepeatCell_3d {
    // Measure centres from the grid midpoint in units of `cell`, as
    // `sdf_repeat_limited` does: whole numbers for odd counts, and halfway
    // between whole numbers for even counts.
    let middle = (vec3f(count) - 1.0) * 0.5;
    let shift = middle - floor(middle);

    // Take the centres on either side of the point, as `sdf_repeat_candidate`
    // does. Past an outermost centre, the edge cell alone is enough.
    let step = (vec3u(i) >> vec3u(0u, 1u, 2u)) & vec3u(1u);
    let centre = clamp(floor(point / cell - shift) + shift + vec3f(step), -middle, middle);
    return SdfRepeatCell_3d(point - cell * centre, vec3i(centre + middle));
}

/// Returns `point` reflected onto the side of a plane that `normal`
/// points towards. Points already on that side or on the plane stay
/// unchanged. Evaluate a shape at the returned coordinates to mirror it
/// from that side onto the other side.
///
/// `normal` must have length 1. The plane is defined by
/// `dot(normal, point) + offset = 0`, matching
/// [`sdf_plane`](nibe_gpu::sdf::primitives::sdf_plane).
/// `offset` is in distance units; zero places the plane through the
/// origin. For example, a normal pointing along positive x and an offset
/// of `-2` place the plane at `x = 2` and keep the side `x >= 2`.
///
/// With an exact shape distance, mirrored distances are exact when the
/// original shape lies entirely on the side `normal` points towards,
/// without touching the plane.
///
/// If the shape touches the plane without crossing it, its mirror image
/// touches it there. Distances remain exact outside the joined shape, but
/// are zero where the copies meet, even when that join is inside the
/// combined shape. If the original shape crosses the plane, only the
/// part on the side `normal` points towards and its reflection remain.
/// In that case, the distance is a bound.
///
/// @family sdf_mirror
/// @variant dim=3d
@must_use public fn sdf_mirror_3d(point: vec3f, normal: vec3f, offset: f32) -> vec3f {
    // Reflect points behind the plane by moving twice the distance to it.
    return point - 2.0 * min(dot(point, normal) + offset, 0.0) * normal;
}

/// The result from [`sdf_repeat_polar`] or
/// [`sdf_repeat_polar_candidate`], identifying the selected sector and locating
/// the point within it.
public struct SdfRepeatPolarCell {
    /// Point coordinates rotated into sector 0, which is centred on the
    /// positive x axis. Evaluate the shape's distance at these coordinates
    /// to repeat it in this sector.
    local: vec2f,

    /// Sector number, from 0 to `count - 1`, counter-clockwise from the
    /// positive x axis. Use it to choose a colour or material for each copy.
    index: u32,
}

/// Returns the selected sector when the plane is divided into `count` equal
/// angular sectors around the origin, and `point` rotated into sector 0.
/// Evaluate a shape's distance at the returned `local` coordinates to
/// repeat the shape `count` times around the origin.
///
/// Sector `index` is centred on the direction at angle
/// $`2\pi \cdot \text{index} / \text{count}`$ radians, counter-clockwise
/// from the positive x axis, and spans half a sector on either side of it.
/// Sector 0 is centred on the positive x axis. `count` must be from 1 to
/// 2^24, inclusive. With a count of 1, `local` is `point`.
///
/// To repeat around an axis in 3D, pass two coordinates of the point, such
/// as `point.xz` to repeat around the y axis, and rebuild the 3D point from
/// `local` and the remaining coordinate.
///
/// The origin selects sector 0 and has `local` coordinates of zero.
/// `local` is `point` rotated by $`-2\pi \cdot \text{index} / \text{count}`$
/// radians. Rotations by a multiple of a quarter turn are exact. Otherwise,
/// expect an absolute error of about 2^-20 times the length of `point`
/// or less in each component of `local`.
///
/// The sector is chosen from `point`'s angle as computed by
/// [`complex_arg`](nibe_gpu::math::complex::complex_arg) from
/// `math::complex`, whose error WGSL bounds to about 2.5e-4 radians.
/// A point that close to a sector boundary may be assigned to a neighbouring
/// sector, or, when sectors are narrower than that angle, to one several
/// sectors away. Its `local` coordinates are then outside sector 0 by up to
/// that angle. `local` and `index` always
/// describe the same sector.
///
/// For exact repeated distances, use an exact shape distance and a shape
/// that fits strictly inside sector 0, without touching its boundary. The
/// shape must have mirror symmetry across the x axis: changing the sign of
/// the local y coordinate must leave the shape unchanged. A circle centred
/// on the positive x axis that stays within half a sector's angle of that
/// axis meets these conditions.
///
/// If the shape touches the sector boundary, neighbouring copies meet there.
/// Distances remain exact outside the combined shape, but are zero where
/// copies meet, even when that join is inside the combined shape.
/// If these conditions are not met, a neighbouring copy may be closer
/// than the selected copy, so distances may be too large.
///
/// For a shape without that symmetry, use [`sdf_repeat_polar_candidate`].
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, so the accuracy bound of `complex_arg` is not guaranteed. A point
/// near a sector boundary may then get a different `index`, with `local` in
/// the matching sector. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn sdf_repeat_polar(point: vec2f, count: u32) -> SdfRepeatPolarCell {
    // Round the angle to the nearest sector centre. Angles from -π to π give
    // sectors from about -count / 2 to count / 2; wrap negative sectors, and
    // a sector of `count` reached by rounding, into 0..count - 1.
    let sectors = f32(count);
    let nearest = round(complex_arg(point) * sectors / tau);
    let above = select(nearest, nearest + sectors, nearest < 0.0);
    let index = u32(select(above, above - sectors, above >= sectors));

    return polar_cell(point, count, index);
}

// Returns `point` rotated from sector `index` into sector 0.
fn polar_cell(point: vec2f, count: u32, index: u32) -> SdfRepeatPolarCell {
    // Rotate back by the sector's angle: multiply by the conjugate root of unity.
    let turn = complex_conj_vec2f(complex_root_of_unity(index, count));
    return SdfRepeatPolarCell(complex_mul_vec2f(turn, point), index);
}

/// Returns one of the two sectors that can hold the copy of a shape closest to
/// `point` when the plane is divided into `count` equal angular sectors around
/// the origin, and `point` rotated from that sector into sector 0. Use it to
/// repeat a shape without mirror symmetry, for which the single sector from
/// [`sdf_repeat_polar`] is not enough.
///
/// `i` selects the candidate: 0 for the sector that contains `point`, as
/// `sdf_repeat_polar` returns it, and 1 for the sector next to it on the
/// side where `point` lies. Evaluate the shape at the returned `local`
/// coordinates of both and take the smaller distance. The `index` of the
/// closer one can give each copy its own colour or material. Any other even `i`
/// gives the same result as 0, and any other odd `i` the same as 1.
///
/// Sectors are numbered as for `sdf_repeat_polar`, and each component of `local`
/// has the same error as there. `count` must be from 1 to 2^24, inclusive. With
/// a count of 1, both candidates are sector 0.
///
/// With an exact shape distance, the smaller distance is exact when the shape
/// fits strictly inside sector 0, without touching its boundary, and `count`
/// is at most 8192. The shape needs no symmetry and can be anywhere in the
/// sector. With more sectors, the error in `point`'s angle can exceed half a
/// sector, so both candidates can miss the closest copy.
///
/// If the shape touches the sector boundary, neighbouring copies can meet
/// there. Distances remain exact outside the combined shape, but are zero
/// where copies meet, even when that join is inside the combined shape. If the
/// shape crosses the boundary, or varies with `index`, the closest copy can be
/// in another sector, so distances may be too large.
///
/// Known issue: on Metal through wgpu, the error of the angle is not
/// guaranteed, as for `sdf_repeat_polar`, so neither is the limit of 8192
/// sectors. See [known issues](../known_issues.md#fast-math-on-metal).
@must_use
public fn sdf_repeat_polar_candidate(point: vec2f, count: u32, i: u32) -> SdfRepeatPolarCell {
    // The copies of any one part of the shape are equally spaced on a circle,
    // and the closest is the one at the smallest angle from the point. As
    // in a grid, it is in one of the two sectors whose centre directions are on
    // either side of the point.
    let nearest = sdf_repeat_polar(point, count);
    if (i & 1u) == 0u {
        return nearest;
    }

    // Near a sector boundary, the point may be given the wrong one of the two
    // sectors that meet there. The other is then the neighbour picked here, so
    // the pair stays the same.
    let step = select(count - 1u, 1u, nearest.local.y >= 0.0);
    return polar_cell(point, count, (nearest.index + step) % count);
}

// Returns `angle` minus the nearest whole number of turns, within [-π, π],
// so `sin` and `cos` stay inside WGSL's accuracy bound. Subtracting the
// rounded turn count is exact, and scaling the half-turn range by
// `2 * below_pi_f32` keeps the rounded result within [-π, π]. The new error is
// the rounding of `angle / tau`, plus about one ULP of
// the result.
fn sdf_reduce_angle(angle: f32) -> f32 {
    let turns = angle / tau;
    return (2.0 * below_pi_f32) * (turns - round(turns));
}

/// Returns `point` rotated about `axis` by an angle that grows along the
/// axis. Evaluate a shape's distance at the returned coordinates to twist
/// the shape about the axis, like wringing a cloth.
///
/// `axis` must have length 1. It passes through the origin. `rate` is the
/// twist in radians per distance unit along `axis`. The slice of the shape
/// at `dot(point, axis) = h` turns by `rate * h` radians, counter-clockwise
/// when viewed from the tip of `axis` looking toward the origin. A negative
/// `rate` twists the other way. For the classic twist about the y axis,
/// pass `axis = vec3f(0.0, 1.0, 0.0)`.
///
/// Points on the axis and the slice through the origin are unchanged. The
/// result is defined everywhere, including on the axis, and has the same
/// distance from the axis as `point`.
///
/// Twisting stretches space, so the shape's distance at the returned point
/// can exceed the true distance to the twisted shape. Divide it by the
/// factor $`L`$ below to get a bound, for example when choosing a
/// ray-marching step:
///
/// ```math
/// L = \frac{|k|\,r + \sqrt{k^2 r^2 + 4}}{2}
/// ```
///
/// - Parameters: $`k`$ is `rate`. Choose $`r`$ as the larger of `point`'s
///   distance from the axis and the maximum distance of any point of the
///   shape from the axis.
/// - Simpler bound: $`1 + |k|\,r`$ is a slightly larger factor that also works.
/// - Fixed bound: choose a region enclosing the shape, such as a bounding
///   cylinder, and keep ray marching inside it. Use the region's maximum
///   distance from the axis as $`r`$ for every step.
///
/// Dividing keeps steps safe but shortens them. A tighter bounding region
/// gives a smaller factor and allows longer steps.
///
/// The angle is reduced by whole turns to the range from -π to π before
/// rotating, so the WGSL accuracy bound for `sin` and `cos` applies to
/// twists of any number of turns. For the exact angle, each component of
/// the result is within about 2^-10 times the distance from the axis
/// of the exact value, plus a few ULP of the largest component of `point`.
///
/// The angle itself has an error of about
/// $`2^{-22} \cdot |k| \sum_i |a_i\,p_i|`$ radians, where $`a`$ is `axis`
/// and $`p`$ is `point`, from rounding `dot(point, axis)` and the reduction.
/// It grows with the number of turns. When the terms of the dot product
/// cancel, it can exceed the angle itself, so a steep twist far from the
/// origin may leave a point nearly unrotated.
@must_use public fn sdf_twist(point: vec3f, axis: vec3f, rate: f32) -> vec3f {
    // Undo the slice's turn: rotate the point back by `rate * h`.
    let angle = -sdf_reduce_angle(rate * dot(point, axis));

    // Rodrigues' rotation written with terms that vanish on the axis, so
    // the sine and cosine errors scale with the distance from the axis.
    let across = cross(axis, point);
    return point + sin(angle) * across + (1.0 - cos(angle)) * cross(axis, across);
}

/// Returns `point` rotated about the origin by an angle proportional to
/// `point.x`. Evaluate a shape's distance at the returned coordinates to
/// bend the shape's x axis into a curve. This is a cheap approximation of
/// a bend: it is fast and changes lengths along the x axis.
///
/// `rate` is in radians per distance unit. Each point of the shape turns
/// counter-clockwise about the origin by `rate` times the x coordinate it
/// moves to. A positive `rate` curves both ends of the x axis toward
/// positive y, and a negative `rate` toward negative y. Near the origin,
/// the shape's x axis follows the curve $`y = x \tan(k\,x)`$, where $`k`$
/// is `rate`, which bends with radius $`1 / (2|k|)`$ at the origin.
///
/// Points with `point.x` equal to zero are unchanged. The result is defined
/// everywhere and has the same distance from the origin as `point`. Keep
/// the shape within `1 / abs(rate)` of the origin: farther out, space can
/// fold over and the bend turns inside out.
///
/// Bending stretches space, so the shape's distance at the returned point
/// can exceed the true distance to the bent shape. Divide it by the
/// factor $`L = 1 + |k|\,r`$ to get a bound, for example when choosing a
/// ray-marching step.
///
/// - Parameters: $`k`$ is `rate`. Choose $`r`$ as the larger of `point`'s
///   distance from the origin and the maximum distance of any point of the
///   shape from the origin.
/// - Fixed bound: choose a region enclosing the shape and keep ray marching
///   inside it. Use the region's maximum distance from the origin as $`r`$
///   for every step.
///
/// Dividing keeps steps safe but shortens them. A tighter bounding region
/// gives a smaller factor and allows longer steps.
///
/// The angle is reduced by whole turns to the range from -π to π before
/// rotating, so the WGSL accuracy bound for `sin` and `cos` applies at any
/// `point.x`. Each
/// component of the result is within about 2^-10 times the distance
/// from the origin of the exact value. Rounding the angle adds about
/// $`2^{-22} \cdot |k\,x|`$ radians of error.
///
/// @family sdf_bend
/// @variant dim=2d
@must_use public fn sdf_bend_2d(point: vec2f, rate: f32) -> vec2f {
    // Undo the turn the shape receives at this x coordinate.
    let angle = sdf_reduce_angle(rate * point.x);
    return rotate_2d(point, -angle);
}

/// Returns `point` rotated about the z axis by an angle proportional to
/// `point.x`. Evaluate a shape's distance at the returned coordinates to
/// bend the shape's x axis into a curve. This is a cheap approximation of
/// a bend: it is fast and changes lengths along the x axis.
///
/// The rotation is in the xy plane, so `point.z` is unchanged. To bend
/// along other axes, swap coordinates before the call and swap them back
/// in the result.
///
/// `rate` is in radians per distance unit. Each point of the shape turns
/// counter-clockwise about the z axis by `rate` times the x coordinate it
/// moves to. A positive `rate` curves both ends of the x axis toward
/// positive y, and a negative `rate` toward negative y. Near the origin,
/// the shape's x axis follows the curve $`y = x \tan(k\,x)`$, where $`k`$
/// is `rate`, which bends with radius $`1 / (2|k|)`$ at the origin.
///
/// Points with `point.x` equal to zero are unchanged. The result is defined
/// everywhere and has the same distance from the z axis as `point`. Keep
/// the shape within `1 / abs(rate)` of the z axis: farther out, space can
/// fold over and the bend turns inside out.
///
/// Bending stretches space, so the shape's distance at the returned point
/// can exceed the true distance to the bent shape. Divide it by the
/// factor $`L = 1 + |k|\,r`$ to get a bound, for example when choosing a
/// ray-marching step.
///
/// - Parameters: $`k`$ is `rate`. Choose $`r`$ as the larger of `point`'s
///   distance from the z axis and the maximum distance of any point of the
///   shape from the z axis.
/// - Fixed bound: choose a region enclosing the shape and keep ray marching
///   inside it. Use the region's maximum distance from the z axis as $`r`$
///   for every step.
///
/// Dividing keeps steps safe but shortens them. A tighter bounding region
/// gives a smaller factor and allows longer steps.
///
/// The angle is reduced by whole turns to the range from -π to π before
/// rotating, so the WGSL accuracy bound for `sin` and `cos` applies at any
/// `point.x`. Each
/// component of the result is within about 2^-10 times the distance
/// from the z axis of the exact value. Rounding the angle adds about
/// $`2^{-22} \cdot |k\,x|`$ radians of error.
///
/// @family sdf_bend
/// @variant dim=3d
@must_use public fn sdf_bend_3d(point: vec3f, rate: f32) -> vec3f {
    // Undo the turn the shape receives at this x coordinate.
    let angle = sdf_reduce_angle(rate * point.x);
    return vec3f(rotate_2d(point.xy, -angle), point.z);
}
