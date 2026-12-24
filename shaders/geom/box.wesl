// Generated from src/shaders/geom/box.wesl.j2. Do not edit.
//! Boxes in 2D and 3D, also known as [axis-aligned bounding boxes](https://en.wikipedia.org/wiki/Minimum_bounding_box#Axis-aligned_minimum_bounding_box) (AABBs):
//! build them, combine them, and test points, other boxes, and [rays](https://en.wikipedia.org/wiki/Ray_casting)
//! against them. Every box here is axis-aligned: its sides follow the
//! coordinate axes.
//!
//! A box holds the corners `low` and `high` and covers every point with
//! `low <= point <= high` in every component, including its boundary. Build
//! one by starting from [`box_empty`] and adding points with [`box_expand`] or
//! boxes with [`box_union`]:
//!
//! ```wesl
//! import nibe_gpu::geom::box::{box_empty_3d_f32, box_expand_3d_f32, box_ray_interval_3d};
//!
//! var bounds = box_empty_3d_f32();
//! bounds = box_expand_3d_f32(bounds, a);
//! bounds = box_expand_3d_f32(bounds, b);
//!
//! // The part of the ray, from t = 0 to t = 100, that lies inside the box.
//! let span = box_ray_interval_3d(bounds, origin, direction, 0.0, 100.0);
//! let hit = span.x <= span.y;
//! ```
//!
//! A box is empty when `low` is above `high` on any axis. Start with
//! [`box_empty`] when no points have been added yet; expanding or combining it
//! works just like expanding or combining any other box.
//!
//! Integer boxes describe blocks of grid cells, including both end cells,
//! such as the ranges returned by `nibe_gpu::spatial::grid`. Every test on
//! integer boxes is exact.
//!
//! [`box_contains_point`] and [`box_overlaps`] count the boundary as part of
//! the box. [`box_point_side`] tells points inside, on the boundary, and
//! outside apart. [`box_ray_interval`] may miss a box that a ray only grazes,
//! by rounding; [`box_ray_interval_conservative`] never does, at the cost of
//! sometimes hitting a box the ray passes very closely. To check whether a
//! circle overlaps a box, use
//! [`circle_overlaps_box`](nibe_gpu::geom::circle::circle_overlaps_box)
//! from `nibe_gpu::geom::circle`. For a sphere, use
//! [`sphere_overlaps_box`](nibe_gpu::geom::sphere::sphere_overlaps_box)
//! from `nibe_gpu::geom::sphere`.
//!
//! For repeated tests, prepare the ray once. Each box can use a different
//! range of `t`, for example as the closest known hit gets nearer.
//!
//! ```wesl
//! import nibe_gpu::geom::box::{prepare_box_ray_3d, box_ray_interval_conservative_prepared_3d};
//!
//! let ray = prepare_box_ray_3d(origin, direction);
//! let left = box_ray_interval_conservative_prepared_3d(a, ray, 0.0, t_max);
//! let right = box_ray_interval_conservative_prepared_3d(b, ray, 0.0, t_max);
//! ```
//!
//! To stop a moving box from passing through others, use [`box_sweep`]. It
//! finds when the box first touches a still box and which side it reaches.
//! Use [`box_sweep_bounds`] first to find the boxes near the path. A zero
//! `normal` means that nothing blocks the motion, as when sliding along a wall:
//!
//! ```wesl
//! import nibe_gpu::geom::box::{box_overlaps_3d_f32, box_sweep_3d, box_sweep_bounds_3d};
//!
//! // The part of `motion` that `player` can complete before a wall stops it.
//! var allowed = 1.0;
//! // Repeat for each wall.
//! if (box_overlaps_3d_f32(box_sweep_bounds_3d(player, motion), wall)) {
//!     let sweep = box_sweep_3d(player, motion, wall);
//!     if (any(sweep.normal != vec3f(0.0))) {
//!         allowed = min(allowed, sweep.t);
//!     }
//! }
//! ```

// Provenance: original Nibe code. The ray test is the standard slab method.
import nibe_gpu::bits::float::ulp::{ulp_step_vec2f, ulp_step_vec3f};

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=2d type=f32
public struct Box_2d_f32 {
    /// The corner with the smallest coordinates.
    low: vec2f,

    /// The corner with the largest coordinates.
    high: vec2f,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest finite `f32`; every component of
/// `high` is the most negative finite `f32`.
///
/// @family box_empty
/// @variant dim=2d type=f32
@must_use public fn box_empty_2d_f32() -> Box_2d_f32 {
    return Box_2d_f32(vec2f(bitcast<f32>(0x7f7fffffu)), vec2f(-bitcast<f32>(0x7f7fffffu)));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=2d type=f32
@must_use public fn box_from_point_2d_f32(point: vec2f) -> Box_2d_f32 {
    return Box_2d_f32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=2d type=f32
@must_use public fn box_expand_2d_f32(box: Box_2d_f32, point: vec2f) -> Box_2d_f32 {
    let empty = box_is_empty_2d_f32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_2d_f32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=2d type=f32
@must_use public fn box_union_2d_f32(a: Box_2d_f32, b: Box_2d_f32) -> Box_2d_f32 {
    let both = Box_2d_f32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_2d_f32(a) {
        return b;
    }
    if box_is_empty_2d_f32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=2d type=f32
@must_use public fn box_is_empty_2d_f32(box: Box_2d_f32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_2d_f32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=2d type=f32
@must_use public fn box_contains_point_2d_f32(box: Box_2d_f32, point: vec2f) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact: coordinates are compared directly, without
/// rounding.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_2d_f32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=2d type=f32
@must_use public fn box_point_side_2d_f32(box: Box_2d_f32, point: vec2f) -> i32 {
    let covered = box_contains_point_2d_f32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=2d type=f32
@must_use public fn box_overlaps_2d_f32(a: Box_2d_f32, b: Box_2d_f32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_2d_f32(a) && !box_is_empty_2d_f32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_2d_f32(a, b)`](nibe_gpu::geom::box::box_overlaps_2d_f32)
/// returns `false`.
///
/// Boxes that only touch return their shared boundary as a non-empty box.
/// To check for overlap with positive size along every axis, use
/// `all(max(a.low, b.low) < min(a.high, b.high))` instead.
///
/// @family box_intersection
/// @variant dim=2d type=f32
@must_use public fn box_intersection_2d_f32(a: Box_2d_f32, b: Box_2d_f32) -> Box_2d_f32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_2d_f32(max(a.low, b.low), min(a.high, b.high));
}

/// Returns the midpoint between the `low` and `high` corners of `box`.
///
/// The coordinates are rounded to `f32` precision.
///
/// Requires a non-empty box.
///
/// @family box_centre
/// @variant dim=2d
@must_use public fn box_centre_2d(box: Box_2d_f32) -> vec2f {
    return (box.low + box.high) * 0.5;
}

/// Returns the distance from the centre of `box` to each side along each
/// axis, also called its half-extents.
///
/// Rounding to `f32` means that rebuilding the box with
/// [`box_from_centre_half_extents_2d`] may not preserve its corners.
/// To keep every original point inside, use [`box_pad_2d`] on the
/// rebuilt box with a margin large enough to cover the rounding error.
///
/// Requires a non-empty box.
///
/// @family box_half_extents
/// @variant dim=2d
@must_use public fn box_half_extents_2d(box: Box_2d_f32) -> vec2f {
    return (box.high - box.low) * 0.5;
}

/// Returns a box centred at `centre`, with `half_extents` giving the
/// distance to each side along each axis. Its corners are
/// `centre - half_extents` and `centre + half_extents`.
///
/// A zero half-extent makes a nonempty box flat along that axis.
/// Use [`box_empty_2d_f32`] for a box containing no points.
///
/// The corners are rounded to `f32` precision.
///
/// Requires every component of `half_extents` to be nonnegative.
///
/// @family box_from_centre_half_extents
/// @variant dim=2d
@must_use
public fn box_from_centre_half_extents_2d(centre: vec2f, half_extents: vec2f) -> Box_2d_f32 {
    return Box_2d_f32(centre - half_extents, centre + half_extents);
}

/// Returns a box with corners `low - margin` and `high + margin`, moving
/// both sides on each axis by that axis's component of `margin`.
///
/// Positive margins expand the box. Negative margins shrink it and can make
/// it empty. An empty input stays empty for any margin.
///
/// The corner coordinates are rounded to `f32` precision, so a very small
/// margin may leave a coordinate unchanged.
///
/// @family box_pad
/// @variant dim=2d
@must_use public fn box_pad_2d(box: Box_2d_f32, margin: vec2f) -> Box_2d_f32 {
    if box_is_empty_2d_f32(box) {
        return box;
    }
    return Box_2d_f32(box.low - margin, box.high + margin);
}

/// Returns `box` expanded outward by `ulps` floating-point steps on every
/// side. Use this to include points that rounding may have left just outside
/// a computed box.
///
/// A ULP (unit in the last place) is the gap between neighbouring `f32`
/// values. Each coordinate of `low` steps down and each coordinate of `high`
/// steps up, following
/// [`ulp_step_vec2f`](nibe_gpu::bits::float::ulp::ulp_step_vec2f)
/// in `nibe_gpu::bits::float::ulp`.
/// The distance of each step depends on the coordinate's magnitude and can
/// change as it crosses a power of two.
///
/// Steps visit only normal values and zero; subnormals count as zero.
/// For positive `ulps`, a side at zero moves outward to at least `2^-126`
/// in magnitude. Padded coordinates are normal or zero, giving the same
/// numerical bounds on devices that replace subnormals with zero.
///
/// `ulps` of `0` returns `box` unchanged, except that subnormal coordinates
/// become zero. An empty input is returned unchanged for any `ulps`.
///
/// Choose `ulps` to cover the rounding error in the calculation that produced
/// the box; this function does not estimate that error. Use
/// [`box_pad_2d`] to expand by a distance instead.
///
/// A ULP count only covers error that is small relative to the coordinate
/// itself. When the terms that produced a coordinate nearly cancel, as in
/// [`box_transform_2d`] with a large translation, the error scales
/// with those terms and can far exceed a few ULPs of the result. Pad by a
/// distance with `box_pad_2d` in that case.
///
/// Requires every padded coordinate to remain finite: no side may move
/// beyond the largest finite `f32` in either direction.
///
/// @family box_pad_ulp
/// @variant dim=2d
@must_use public fn box_pad_ulp_2d(box: Box_2d_f32, ulps: u32) -> Box_2d_f32 {
    if box_is_empty_2d_f32(box) {
        return box;
    }
    let steps = vec2i(i32(ulps));
    return Box_2d_f32(ulp_step_vec2f(box.low, -steps), ulp_step_vec2f(box.high, steps));
}

/// Returns the bounds of `box` after applying `linear * point + translation`
/// to its points. The result stays aligned with the coordinate axes, even
/// when the transformed box is tilted.
///
/// `linear` rotates, scales or shears (slants) the box; `translation` then
/// moves it. To bound a rotated box, pass
/// [`box_from_centre_half_extents_2d(vec2f(0.0), half_extents)`](nibe_gpu::geom::box::box_from_centre_half_extents_2d),
/// its rotation matrix as `linear`, and its centre as `translation`.
///
/// An empty input returns an empty box.
///
/// The bounds are exact when every entry of `linear` is `0`, `1` or `-1`,
/// each row has at most one nonzero entry, and adding `translation` is exact.
/// This includes leaving the box unchanged, moving it, and swapping or
/// mirroring axes, provided the translation introduces no rounding.
///
/// Otherwise, the bounds are the smallest enclosing box apart from rounding
/// error. Rounding can leave some transformed points just outside the result.
/// To include them all, use [`box_pad_2d`] with a margin large enough
/// to cover that error.
///
/// @family box_transform
/// @variant dim=2d
@must_use
public fn box_transform_2d(box: Box_2d_f32, linear: mat2x2f, translation: vec2f) -> Box_2d_f32 {
    // Use zero corners to avoid calculations with an empty box's extreme
    // bounds. Return an empty box after the calculations.
    let empty = box_is_empty_2d_f32(box);
    let low = select(box.low, vec2f(0.0), empty);
    let high = select(box.high, vec2f(0.0), empty);

    // For each input axis, multiply both endpoints by its matrix column.
    // Add the smaller product on each output axis to the lower bound, and
    // the larger to the upper bound.
    var new_low = translation;
    var new_high = translation;
    let from_low_x = linear[0] * low.x;
    let from_high_x = linear[0] * high.x;
    new_low += min(from_low_x, from_high_x);
    new_high += max(from_low_x, from_high_x);
    let from_low_y = linear[1] * low.y;
    let from_high_y = linear[1] * high.y;
    new_low += min(from_low_y, from_high_y);
    new_high += max(from_low_y, from_high_y);

    if empty {
        return box_empty_2d_f32();
    }
    return Box_2d_f32(new_low, new_high);
}

/// Returns the squared distance from `point` to the nearest point of `box`:
/// zero for a point inside it.
///
/// The result is accurate to a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place).
///
/// Requires a non-empty box.
///
/// @family box_distance_squared
/// @variant dim=2d
@must_use public fn box_distance_squared_2d(box: Box_2d_f32, point: vec2f) -> f32 {
    let gap = max(max(box.low - point, point - box.high), vec2f(0.0));
    return dot(gap, gap);
}

/// Returns the interval of `t`, as `vec2f(t_enter, t_exit)`, for which the ray
/// `origin + t * direction` is inside `box`, limited to `t_min` to `t_max`.
///
/// The ray hits the box when `t_enter <= t_exit`:
///
/// - When the ray's point at `t_min` is inside the box, `t_enter` is `t_min`.
/// - Every miss, including against an empty box, returns `vec2f(1.0, 0.0)`.
/// - A zero direction component makes the ray parallel to that axis: it misses
///   unless `origin` lies within the box on it.
/// - `t_enter` and `t_exit` are accurate to a few ULP, so a ray that grazes an
///   edge or corner may hit or miss.
/// - If `t_min` is above `t_max`, the ray misses.
///
/// @family box_ray_interval
/// @variant dim=2d
@must_use
public fn box_ray_interval_2d(
    box: Box_2d_f32,
    origin: vec2f,
    direction: vec2f,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_2d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    // Divide directly. On parallel axes divide by one to avoid division
    // by zero, then test the origin against the slab below.
    let parallel = abs(direction) < vec2f(5.421011e-20);
    let divisor = select(direction, vec2f(1.0), parallel);
    let t_low = (low - origin) / divisor;
    let t_high = (high - origin) / divisor;

    let near = select(min(t_low, t_high), vec2f(t_min), parallel);
    let far = select(max(t_low, t_high), vec2f(t_max), parallel);

    let t_enter = max(t_min, max(near.x, near.y));
    let t_exit = min(t_max, min(far.x, far.y));

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// Returns the interval of `t`, as `vec2f(t_enter, t_exit)`, for which the ray
/// `origin + t * direction` is inside `box`, limited to `t_min` to `t_max`,
/// widened just enough that rounding never makes a ray miss a box it touches.
/// Use it where a false miss is worse than a false hit, such as when walking
/// a tree of bounding boxes, where a missed box hides everything inside it.
///
/// The parameters and results are those of [`box_ray_interval_2d`]:
/// the ray hits when `t_enter <= t_exit`, and every miss returns
/// `vec2f(1.0, 0.0)`. The differences are in rounding:
///
/// - The result contains the exact interval. If the exact ray is inside the
///   box at any `t` from `t_min` to `t_max`, even only at a single edge or
///   corner, the result is a hit with `t_enter <= t` and `t <= t_exit`.
/// - Each end is at most `2^-19` times its own magnitude beyond the exact
///   end, about 2 parts in a million, and never beyond `t_min` or `t_max`.
///   So a ray that passes the box by less than that margin can also hit.
/// - A ray that misses by more than that margin still misses, as does any ray
///   against an empty box, a ray parallel to an axis and outside the box on
///   it, and any ray with `t_min` above `t_max`.
///
/// The guarantee covers only the rounding inside this function. `box`,
/// `origin`, `direction`, `t_min` and `t_max` are taken as exact. If they come
/// from earlier rounded calculations, widen them first so they cover that
/// error, or the ray can still miss. For example, pad a box from
/// [`box_transform_2d`] with [`box_pad_2d`]. Similarly,
/// raise a `t_max` taken from an earlier hit by that hit test's error bound.
///
/// The guarantee also needs every `t` at which the ray crosses a face plane
/// of `box` to be either zero or at least `2^-126` in magnitude. A smaller
/// `t` can underflow to a subnormal or to zero, and the ray can then miss.
/// Inputs within the library's supported range always meet this limit.
///
/// Known issue: on Metal through wgpu, fast math can rewrite the arithmetic so
/// that the widening no longer covers the rounding, and a ray that touches a
/// box can then miss it. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family box_ray_interval_conservative
/// @variant dim=2d
@must_use
public fn box_ray_interval_conservative_2d(
    box: Box_2d_f32,
    origin: vec2f,
    direction: vec2f,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_2d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    // Divide directly. On parallel axes divide by one to avoid division
    // by zero, then test the origin against the slab below.
    let parallel = abs(direction) < vec2f(5.421011e-20);
    let divisor = select(direction, vec2f(1.0), parallel);
    let t_low = (low - origin) / divisor;
    let t_high = (high - origin) / divisor;

    let near = select(min(t_low, t_high), vec2f(t_min), parallel);
    let far = select(max(t_low, t_high), vec2f(t_max), parallel);

    let entry = max(near.x, near.y);
    let exit = min(far.x, far.y);

    // Count relative error in units of 2^-24. Nonzero slab times stay
    // normal throughout the supported range.

    // The subtraction costs at most 2 units and direct division at most
    // 5 (2.5 ULP). Including the final widening product's 2 units, the
    // compounded error is below 10 units.

    // Moving outward by 16 units therefore encloses the exact value
    // within 32 units (2^-19) for either sign. Widening is monotonic,
    // so we can widen after reducing the slabs. Clipping restores any
    // parallel-axis limits moved by the widening.
    let widen_up = 1.00000095367431640625;
    let widen_down = 0.99999904632568359375;
    let entry_low = entry * select(widen_up, widen_down, entry > 0.0);
    let exit_high = exit * select(widen_down, widen_up, exit > 0.0);

    // The ray is inside the box where it is inside every slab.
    let t_enter = max(t_min, entry_low);
    let t_exit = min(t_max, exit_high);

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// A ray for repeated box tests. Construct it with [`prepare_box_ray`] and
/// pass it unchanged. Keep this value in the shader. Its boolean mask
/// prevents using it in a storage or uniform buffer.
/// @family PreparedBoxRay
/// @variant dim=2d
public struct PreparedBoxRay_2d {
    /// The point at `t = 0`.
    origin: vec2f,

    /// Signed reciprocal direction, with one on parallel axes.
    inverse: vec2f,

    /// True where the direction component is zero.
    parallel: vec2<bool>,
}

/// Prepares `origin + t * direction` for repeated calls to
/// [`box_ray_interval_prepared`] or [`box_ray_interval_conservative_prepared`].
/// The direction need not be normalized. A zero vector tests the fixed
/// point `origin` throughout the requested interval.
///
/// @family prepare_box_ray
/// @variant dim=2d
@must_use public fn prepare_box_ray_2d(origin: vec2f, direction: vec2f) -> PreparedBoxRay_2d {
    let parallel = abs(direction) < vec2f(5.421011e-20);
    // Substitute one before division on parallel axes. Every nonzero
    // direction component in the supported range has a normal reciprocal.
    let divisor = select(direction, vec2f(1.0), parallel);
    return PreparedBoxRay_2d(origin, vec2f(1.0) / divisor, parallel);
}

/// Returns the interval from [`box_ray_interval`] for a `ray` from
/// [`prepare_box_ray`], clipped to `[t_min, t_max]`. Every miss returns
/// `vec2f(1.0, 0.0)`. Rounding can differ by a few ULP and change whether
/// a grazing ray hits.
///
/// @family box_ray_interval_prepared
/// @variant dim=2d
@must_use
public fn box_ray_interval_prepared_2d(
    box: Box_2d_f32,
    ray: PreparedBoxRay_2d,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    let origin = ray.origin;

    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_2d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    let parallel = ray.parallel;
    let t_low = (low - origin) * ray.inverse;
    let t_high = (high - origin) * ray.inverse;

    let near = select(min(t_low, t_high), vec2f(t_min), parallel);
    let far = select(max(t_low, t_high), vec2f(t_max), parallel);

    let t_enter = max(t_min, max(near.x, near.y));
    let t_exit = min(t_max, min(far.x, far.y));

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// Returns a widened interval for a `ray` from [`prepare_box_ray`] with the
/// same guarantees and input requirements as [`box_ray_interval_conservative`].
/// The interval contains every exact hit in `[t_min, t_max]` and stays
/// inside that range. Each end widens by at most 2^-19 of its magnitude,
/// including rounding during preparation. Every miss returns `vec2f(1.0, 0.0)`.
///
/// Known issue: on Metal through wgpu, [fast math](../known_issues.md#fast-math-on-metal)
/// can change the arithmetic enough to miss a grazing hit.
///
/// @family box_ray_interval_conservative_prepared
/// @variant dim=2d
@must_use
public fn box_ray_interval_conservative_prepared_2d(
    box: Box_2d_f32,
    ray: PreparedBoxRay_2d,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    let origin = ray.origin;

    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_2d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    let parallel = ray.parallel;
    let t_low = (low - origin) * ray.inverse;
    let t_high = (high - origin) * ray.inverse;

    let near = select(min(t_low, t_high), vec2f(t_min), parallel);
    let far = select(max(t_low, t_high), vec2f(t_max), parallel);

    let entry = max(near.x, near.y);
    let exit = min(far.x, far.y);

    // Count relative error in units of 2^-24. Nonzero slab times stay
    // normal throughout the supported range.

    // The reciprocal costs at most 5 units (2.5 ULP), the subtraction
    // and multiplication at most 2 each. Including the final widening
    // product's 2 units, the compounded error is below 12 units.

    // Moving outward by 16 units therefore encloses the exact value
    // within 32 units (2^-19) for either sign. Widening is monotonic,
    // so we can widen after reducing the slabs. Clipping restores any
    // parallel-axis limits moved by the widening.
    let widen_up = 1.00000095367431640625;
    let widen_down = 0.99999904632568359375;
    let entry_low = entry * select(widen_up, widen_down, entry > 0.0);
    let exit_high = exit * select(widen_down, widen_up, exit > 0.0);

    // The ray is inside the box where it is inside every slab.
    let t_enter = max(t_min, entry_low);
    let t_exit = min(t_max, exit_high);

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// The result of [`box_sweep`]: whether a moving box touches a still one, how
/// far along its path, and which side of the still box it reaches.
/// @family BoxSweepHit
/// @variant dim=2d
public struct BoxSweepHit_2d {
    /// Whether the boxes touch or overlap at any time during the motion.
    hit: bool,

    /// The fraction of the motion completed at first contact, from 0 at the
    /// start to 1 at the end. It is 1 on a miss, when the whole motion is free.
    t: f32,

    /// The direction that the side reached faces, pointing out of the still
    /// box. One component is 1 or -1 and the rest are zero. It is all zeros on
    /// a miss, and when the boxes touch or overlap at the start without the
    /// motion pressing them together.
    normal: vec2f,
}

/// Moves the box `moving` in a straight line by `motion` and returns when it
/// first touches the box `still`, and on which side.
///
/// `motion` is the whole displacement, not a unit direction. If both boxes
/// move, pass the motion of `moving` minus the motion of `still`.
///
/// Touching counts as a hit, as in [`box_overlaps`]. This includes grazing an
/// edge or corner and first contact at the very end of the motion. An empty box
/// never hits.
///
/// If the boxes touch or overlap at the start, the result is a hit with
/// `t = 0`, even with no motion. `normal` then tells whether to stop:
///
/// - If they only touch on some side and `motion` moves toward that side,
///   `normal` is that side's direction.
/// - Otherwise `normal` is zero. The boxes already overlap, or they are sliding
///   along each other or moving apart. To tell overlap from contact, use the
///   check for overlap with positive size in [`box_intersection`].
///
/// If the box reaches several sides at the same time, or within rounding of it,
/// `normal` is one of them. This happens when it meets a corner head on.
///
/// To move a box among many others, sweep it against each one nearby:
///
/// - Keep the hit with the smallest `t` among those with a nonzero `normal`. A
///   hit with a zero `normal` doesn't block the motion, so ignore it.
/// - To stop a distance `gap` before the surface, move by `motion` times
///   `max(t - gap / abs(dot(motion, normal)), 0.0)`. If no hit has a nonzero
///   `normal`, move by all of `motion`.
/// - To slide along the surface, take the `rest` of the motion, subtract
///   `normal * dot(rest, normal)`, and sweep again.
///
/// A gap also stops a box from catching on seams. Without one, a box sliding
/// along a floor made of several boxes touches the side of each next box and
/// stops there.
///
/// Rounding never hides a hit:
///
/// - `t` is never later than the exact first contact. It is earlier by at most
///   `2^-19` times its own value, about 2 parts in a million.
/// - Boxes that pass each other, or stop short, by less than about `2^-18`
///   times the length of `motion` may be reported as a hit.
/// - `t` is 0 exactly when the boxes touch or overlap at the start.
///
/// After adding `motion * t` to both corners of `moving`, the boxes touch at
/// most. Rounding can make them overlap slightly if you instead rebuild the box
/// from its centre or from one corner and a size, or if you move both boxes and
/// they travel much farther than `motion`, the difference between them. The next
/// sweep would then give a zero `normal` and let the box move through. To prevent
/// this, leave a gap of several times the spacing between neighbouring `f32`
/// values at the largest coordinate or distance moved.
///
/// Known issue: on Metal through wgpu, [fast math](../known_issues.md#fast-math-on-metal)
/// can change the arithmetic enough to miss a grazing hit or make `t` slightly
/// late.
///
/// @family box_sweep
/// @variant dim=2d
@must_use
public fn box_sweep_2d(moving: Box_2d_f32, motion: vec2f, still: Box_2d_f32) -> BoxSweepHit_2d {
    // If either box is empty, use zero corners for both, so that an empty box's
    // extreme corners can't overflow. The result is a miss either way.
    let empty = box_is_empty_2d_f32(moving) || box_is_empty_2d_f32(still);
    let moving_low = select(moving.low, vec2f(0.0), empty);
    let moving_high = select(moving.high, vec2f(0.0), empty);
    let still_low = select(still.low, vec2f(0.0), empty);
    let still_high = select(still.high, vec2f(0.0), empty);

    // On each axis the boxes overlap while `gap_low <= t * motion <= gap_high`.
    let gap_low = still_low - moving_high;
    let gap_high = still_high - moving_low;

    // Find when each axis starts and stops overlapping. An axis with no
    // motion overlaps throughout or never, so give it times outside [0, 1]
    // and check its gaps directly.
    let parallel = abs(motion) < vec2f(5.421011e-20);
    let divisor = select(motion, vec2f(1.0), parallel);
    let backward = motion < vec2f(0.0);
    let near = select(select(gap_low, gap_high, backward) / divisor, vec2f(-1.0), parallel);
    let far = select(select(gap_high, gap_low, backward) / divisor, vec2f(2.0), parallel);
    let separated = any(parallel & ((gap_low > vec2f(0.0)) | (gap_high < vec2f(0.0))));

    // The boxes touch once every axis overlaps, until the first one stops.
    let entry = max(near.x, near.y);
    let exit = min(far.x, far.y);

    // Count relative error in units of 2^-24: the subtraction costs at most 2
    // and the division at most 5 (2.5 ULP). Moving by 16 units covers both,
    // plus 2 for the widening product, and stays within 32 units (2^-19).
    // Signs are exact, so a start in contact still gives exactly 0.
    let t = max(entry, 0.0) * 0.99999904632568359375;
    let last = min(exit * 1.00000095367431640625, 1.0);
    let hit = t <= last && !empty && !separated;

    // The last axis to start overlapping is the side reached. A negative
    // entry means that every axis already overlapped before the start.
    let x_last = near.x >= near.y;
    let side = vec2<bool>(x_last, !x_last);
    let facing = select(vec2f(-1.0), vec2f(1.0), backward);
    let normal = select(vec2f(0.0), facing, side & vec2<bool>(hit && entry >= 0.0));
    return BoxSweepHit_2d(hit, select(1.0, t, hit), normal);
}

/// Returns a box covering everything `box` passes through as it moves in a
/// straight line by `motion`. Use it to look up possible hits in a grid or
/// tree of boxes, then test each one with [`box_sweep_2d`].
///
/// The result always contains the exact path, so it needs no padding for
/// rounding. It also contains the box at `box.low + motion * t` and
/// `box.high + motion * t` computed in `f32`, for any `t` from 0 to 1.
///
/// Each side that `motion` moves outward is at most 2
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) beyond the exact
/// path. A side whose exact end is zero moves to `2^-126` in magnitude instead.
/// Every other side keeps its coordinate from `box`.
///
/// An empty box is returned unchanged.
///
/// The box covers the corners that a diagonal path cuts past, so a box that
/// overlaps it may still be missed by the motion.
///
/// @family box_sweep_bounds
/// @variant dim=2d
@must_use public fn box_sweep_bounds_2d(box: Box_2d_f32, motion: vec2f) -> Box_2d_f32 {
    if box_is_empty_2d_f32(box) {
        return box;
    }

    // Each sum is rounded by less than one ULP, so one step outward covers it.
    let steps = vec2i(1i);
    let moved_low = ulp_step_vec2f(box.low + motion, -steps);
    let moved_high = ulp_step_vec2f(box.high + motion, steps);
    let low = select(box.low, moved_low, motion < vec2f(0.0));
    let high = select(box.high, moved_high, motion > vec2f(0.0));
    return Box_2d_f32(low, high);
}

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=2d type=i32
public struct Box_2d_i32 {
    /// The corner with the smallest coordinates.
    low: vec2i,

    /// The corner with the largest coordinates.
    high: vec2i,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest `i32`; every component
/// of `high` is the smallest.
///
/// @family box_empty
/// @variant dim=2d type=i32
@must_use public fn box_empty_2d_i32() -> Box_2d_i32 {
    return Box_2d_i32(vec2i(2147483647i), vec2i((-2147483647i - 1i)));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=2d type=i32
@must_use public fn box_from_point_2d_i32(point: vec2i) -> Box_2d_i32 {
    return Box_2d_i32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=2d type=i32
@must_use public fn box_expand_2d_i32(box: Box_2d_i32, point: vec2i) -> Box_2d_i32 {
    let empty = box_is_empty_2d_i32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_2d_i32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=2d type=i32
@must_use public fn box_union_2d_i32(a: Box_2d_i32, b: Box_2d_i32) -> Box_2d_i32 {
    let both = Box_2d_i32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_2d_i32(a) {
        return b;
    }
    if box_is_empty_2d_i32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=2d type=i32
@must_use public fn box_is_empty_2d_i32(box: Box_2d_i32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_2d_i32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=2d type=i32
@must_use public fn box_contains_point_2d_i32(box: Box_2d_i32, point: vec2i) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_2d_i32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=2d type=i32
@must_use public fn box_point_side_2d_i32(box: Box_2d_i32, point: vec2i) -> i32 {
    let covered = box_contains_point_2d_i32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=2d type=i32
@must_use public fn box_overlaps_2d_i32(a: Box_2d_i32, b: Box_2d_i32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_2d_i32(a) && !box_is_empty_2d_i32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_2d_i32(a, b)`](nibe_gpu::geom::box::box_overlaps_2d_i32)
/// returns `false`.
///
/// The result includes the cells at both corners. If the boxes share only
/// one layer of cells, the result is one cell thick along that axis.
///
/// @family box_intersection
/// @variant dim=2d type=i32
@must_use public fn box_intersection_2d_i32(a: Box_2d_i32, b: Box_2d_i32) -> Box_2d_i32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_2d_i32(max(a.low, b.low), min(a.high, b.high));
}

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=2d type=u32
public struct Box_2d_u32 {
    /// The corner with the smallest coordinates.
    low: vec2u,

    /// The corner with the largest coordinates.
    high: vec2u,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest `u32`; every component
/// of `high` is the smallest.
///
/// @family box_empty
/// @variant dim=2d type=u32
@must_use public fn box_empty_2d_u32() -> Box_2d_u32 {
    return Box_2d_u32(vec2u(4294967295u), vec2u(0u));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=2d type=u32
@must_use public fn box_from_point_2d_u32(point: vec2u) -> Box_2d_u32 {
    return Box_2d_u32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=2d type=u32
@must_use public fn box_expand_2d_u32(box: Box_2d_u32, point: vec2u) -> Box_2d_u32 {
    let empty = box_is_empty_2d_u32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_2d_u32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=2d type=u32
@must_use public fn box_union_2d_u32(a: Box_2d_u32, b: Box_2d_u32) -> Box_2d_u32 {
    let both = Box_2d_u32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_2d_u32(a) {
        return b;
    }
    if box_is_empty_2d_u32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=2d type=u32
@must_use public fn box_is_empty_2d_u32(box: Box_2d_u32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_2d_u32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=2d type=u32
@must_use public fn box_contains_point_2d_u32(box: Box_2d_u32, point: vec2u) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_2d_u32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=2d type=u32
@must_use public fn box_point_side_2d_u32(box: Box_2d_u32, point: vec2u) -> i32 {
    let covered = box_contains_point_2d_u32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=2d type=u32
@must_use public fn box_overlaps_2d_u32(a: Box_2d_u32, b: Box_2d_u32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_2d_u32(a) && !box_is_empty_2d_u32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_2d_u32(a, b)`](nibe_gpu::geom::box::box_overlaps_2d_u32)
/// returns `false`.
///
/// The result includes the cells at both corners. If the boxes share only
/// one layer of cells, the result is one cell thick along that axis.
///
/// @family box_intersection
/// @variant dim=2d type=u32
@must_use public fn box_intersection_2d_u32(a: Box_2d_u32, b: Box_2d_u32) -> Box_2d_u32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_2d_u32(max(a.low, b.low), min(a.high, b.high));
}

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=3d type=f32
public struct Box_3d_f32 {
    /// The corner with the smallest coordinates.
    low: vec3f,

    /// The corner with the largest coordinates.
    high: vec3f,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest finite `f32`; every component of
/// `high` is the most negative finite `f32`.
///
/// @family box_empty
/// @variant dim=3d type=f32
@must_use public fn box_empty_3d_f32() -> Box_3d_f32 {
    return Box_3d_f32(vec3f(bitcast<f32>(0x7f7fffffu)), vec3f(-bitcast<f32>(0x7f7fffffu)));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=3d type=f32
@must_use public fn box_from_point_3d_f32(point: vec3f) -> Box_3d_f32 {
    return Box_3d_f32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=3d type=f32
@must_use public fn box_expand_3d_f32(box: Box_3d_f32, point: vec3f) -> Box_3d_f32 {
    let empty = box_is_empty_3d_f32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_3d_f32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=3d type=f32
@must_use public fn box_union_3d_f32(a: Box_3d_f32, b: Box_3d_f32) -> Box_3d_f32 {
    let both = Box_3d_f32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_3d_f32(a) {
        return b;
    }
    if box_is_empty_3d_f32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=3d type=f32
@must_use public fn box_is_empty_3d_f32(box: Box_3d_f32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_3d_f32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=3d type=f32
@must_use public fn box_contains_point_3d_f32(box: Box_3d_f32, point: vec3f) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact: coordinates are compared directly, without
/// rounding.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_3d_f32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=3d type=f32
@must_use public fn box_point_side_3d_f32(box: Box_3d_f32, point: vec3f) -> i32 {
    let covered = box_contains_point_3d_f32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=3d type=f32
@must_use public fn box_overlaps_3d_f32(a: Box_3d_f32, b: Box_3d_f32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_3d_f32(a) && !box_is_empty_3d_f32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_3d_f32(a, b)`](nibe_gpu::geom::box::box_overlaps_3d_f32)
/// returns `false`.
///
/// Boxes that only touch return their shared boundary as a non-empty box.
/// To check for overlap with positive size along every axis, use
/// `all(max(a.low, b.low) < min(a.high, b.high))` instead.
///
/// @family box_intersection
/// @variant dim=3d type=f32
@must_use public fn box_intersection_3d_f32(a: Box_3d_f32, b: Box_3d_f32) -> Box_3d_f32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_3d_f32(max(a.low, b.low), min(a.high, b.high));
}

/// Returns the midpoint between the `low` and `high` corners of `box`.
///
/// The coordinates are rounded to `f32` precision.
///
/// Requires a non-empty box.
///
/// @family box_centre
/// @variant dim=3d
@must_use public fn box_centre_3d(box: Box_3d_f32) -> vec3f {
    return (box.low + box.high) * 0.5;
}

/// Returns the distance from the centre of `box` to each side along each
/// axis, also called its half-extents.
///
/// Rounding to `f32` means that rebuilding the box with
/// [`box_from_centre_half_extents_3d`] may not preserve its corners.
/// To keep every original point inside, use [`box_pad_3d`] on the
/// rebuilt box with a margin large enough to cover the rounding error.
///
/// Requires a non-empty box.
///
/// @family box_half_extents
/// @variant dim=3d
@must_use public fn box_half_extents_3d(box: Box_3d_f32) -> vec3f {
    return (box.high - box.low) * 0.5;
}

/// Returns a box centred at `centre`, with `half_extents` giving the
/// distance to each side along each axis. Its corners are
/// `centre - half_extents` and `centre + half_extents`.
///
/// A zero half-extent makes a nonempty box flat along that axis.
/// Use [`box_empty_3d_f32`] for a box containing no points.
///
/// The corners are rounded to `f32` precision.
///
/// Requires every component of `half_extents` to be nonnegative.
///
/// @family box_from_centre_half_extents
/// @variant dim=3d
@must_use
public fn box_from_centre_half_extents_3d(centre: vec3f, half_extents: vec3f) -> Box_3d_f32 {
    return Box_3d_f32(centre - half_extents, centre + half_extents);
}

/// Returns a box with corners `low - margin` and `high + margin`, moving
/// both sides on each axis by that axis's component of `margin`.
///
/// Positive margins expand the box. Negative margins shrink it and can make
/// it empty. An empty input stays empty for any margin.
///
/// The corner coordinates are rounded to `f32` precision, so a very small
/// margin may leave a coordinate unchanged.
///
/// @family box_pad
/// @variant dim=3d
@must_use public fn box_pad_3d(box: Box_3d_f32, margin: vec3f) -> Box_3d_f32 {
    if box_is_empty_3d_f32(box) {
        return box;
    }
    return Box_3d_f32(box.low - margin, box.high + margin);
}

/// Returns `box` expanded outward by `ulps` floating-point steps on every
/// side. Use this to include points that rounding may have left just outside
/// a computed box.
///
/// A ULP (unit in the last place) is the gap between neighbouring `f32`
/// values. Each coordinate of `low` steps down and each coordinate of `high`
/// steps up, following
/// [`ulp_step_vec3f`](nibe_gpu::bits::float::ulp::ulp_step_vec3f)
/// in `nibe_gpu::bits::float::ulp`.
/// The distance of each step depends on the coordinate's magnitude and can
/// change as it crosses a power of two.
///
/// Steps visit only normal values and zero; subnormals count as zero.
/// For positive `ulps`, a side at zero moves outward to at least `2^-126`
/// in magnitude. Padded coordinates are normal or zero, giving the same
/// numerical bounds on devices that replace subnormals with zero.
///
/// `ulps` of `0` returns `box` unchanged, except that subnormal coordinates
/// become zero. An empty input is returned unchanged for any `ulps`.
///
/// Choose `ulps` to cover the rounding error in the calculation that produced
/// the box; this function does not estimate that error. Use
/// [`box_pad_3d`] to expand by a distance instead.
///
/// A ULP count only covers error that is small relative to the coordinate
/// itself. When the terms that produced a coordinate nearly cancel, as in
/// [`box_transform_3d`] with a large translation, the error scales
/// with those terms and can far exceed a few ULPs of the result. Pad by a
/// distance with `box_pad_3d` in that case.
///
/// Requires every padded coordinate to remain finite: no side may move
/// beyond the largest finite `f32` in either direction.
///
/// @family box_pad_ulp
/// @variant dim=3d
@must_use public fn box_pad_ulp_3d(box: Box_3d_f32, ulps: u32) -> Box_3d_f32 {
    if box_is_empty_3d_f32(box) {
        return box;
    }
    let steps = vec3i(i32(ulps));
    return Box_3d_f32(ulp_step_vec3f(box.low, -steps), ulp_step_vec3f(box.high, steps));
}

/// Returns the bounds of `box` after applying `linear * point + translation`
/// to its points. The result stays aligned with the coordinate axes, even
/// when the transformed box is tilted.
///
/// `linear` rotates, scales or shears (slants) the box; `translation` then
/// moves it. To bound a rotated box, pass
/// [`box_from_centre_half_extents_3d(vec3f(0.0), half_extents)`](nibe_gpu::geom::box::box_from_centre_half_extents_3d),
/// its rotation matrix as `linear`, and its centre as `translation`.
///
/// An empty input returns an empty box.
///
/// The bounds are exact when every entry of `linear` is `0`, `1` or `-1`,
/// each row has at most one nonzero entry, and adding `translation` is exact.
/// This includes leaving the box unchanged, moving it, and swapping or
/// mirroring axes, provided the translation introduces no rounding.
///
/// Otherwise, the bounds are the smallest enclosing box apart from rounding
/// error. Rounding can leave some transformed points just outside the result.
/// To include them all, use [`box_pad_3d`] with a margin large enough
/// to cover that error.
///
/// @family box_transform
/// @variant dim=3d
@must_use
public fn box_transform_3d(box: Box_3d_f32, linear: mat3x3f, translation: vec3f) -> Box_3d_f32 {
    // Use zero corners to avoid calculations with an empty box's extreme
    // bounds. Return an empty box after the calculations.
    let empty = box_is_empty_3d_f32(box);
    let low = select(box.low, vec3f(0.0), empty);
    let high = select(box.high, vec3f(0.0), empty);

    // For each input axis, multiply both endpoints by its matrix column.
    // Add the smaller product on each output axis to the lower bound, and
    // the larger to the upper bound.
    var new_low = translation;
    var new_high = translation;
    let from_low_x = linear[0] * low.x;
    let from_high_x = linear[0] * high.x;
    new_low += min(from_low_x, from_high_x);
    new_high += max(from_low_x, from_high_x);
    let from_low_y = linear[1] * low.y;
    let from_high_y = linear[1] * high.y;
    new_low += min(from_low_y, from_high_y);
    new_high += max(from_low_y, from_high_y);
    let from_low_z = linear[2] * low.z;
    let from_high_z = linear[2] * high.z;
    new_low += min(from_low_z, from_high_z);
    new_high += max(from_low_z, from_high_z);

    if empty {
        return box_empty_3d_f32();
    }
    return Box_3d_f32(new_low, new_high);
}

/// Returns the squared distance from `point` to the nearest point of `box`:
/// zero for a point inside it.
///
/// The result is accurate to a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place).
///
/// Requires a non-empty box.
///
/// @family box_distance_squared
/// @variant dim=3d
@must_use public fn box_distance_squared_3d(box: Box_3d_f32, point: vec3f) -> f32 {
    let gap = max(max(box.low - point, point - box.high), vec3f(0.0));
    return dot(gap, gap);
}

/// Returns the interval of `t`, as `vec2f(t_enter, t_exit)`, for which the ray
/// `origin + t * direction` is inside `box`, limited to `t_min` to `t_max`.
///
/// The ray hits the box when `t_enter <= t_exit`:
///
/// - When the ray's point at `t_min` is inside the box, `t_enter` is `t_min`.
/// - Every miss, including against an empty box, returns `vec2f(1.0, 0.0)`.
/// - A zero direction component makes the ray parallel to that axis: it misses
///   unless `origin` lies within the box on it.
/// - `t_enter` and `t_exit` are accurate to a few ULP, so a ray that grazes an
///   edge or corner may hit or miss.
/// - If `t_min` is above `t_max`, the ray misses.
///
/// @family box_ray_interval
/// @variant dim=3d
@must_use
public fn box_ray_interval_3d(
    box: Box_3d_f32,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_3d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    // Divide directly. On parallel axes divide by one to avoid division
    // by zero, then test the origin against the slab below.
    let parallel = abs(direction) < vec3f(5.421011e-20);
    let divisor = select(direction, vec3f(1.0), parallel);
    let t_low = (low - origin) / divisor;
    let t_high = (high - origin) / divisor;

    let near = select(min(t_low, t_high), vec3f(t_min), parallel);
    let far = select(max(t_low, t_high), vec3f(t_max), parallel);

    let t_enter = max(t_min, max(max(near.x, near.y), near.z));
    let t_exit = min(t_max, min(min(far.x, far.y), far.z));

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// Returns the interval of `t`, as `vec2f(t_enter, t_exit)`, for which the ray
/// `origin + t * direction` is inside `box`, limited to `t_min` to `t_max`,
/// widened just enough that rounding never makes a ray miss a box it touches.
/// Use it where a false miss is worse than a false hit, such as when walking
/// a tree of bounding boxes, where a missed box hides everything inside it.
///
/// The parameters and results are those of [`box_ray_interval_3d`]:
/// the ray hits when `t_enter <= t_exit`, and every miss returns
/// `vec2f(1.0, 0.0)`. The differences are in rounding:
///
/// - The result contains the exact interval. If the exact ray is inside the
///   box at any `t` from `t_min` to `t_max`, even only at a single edge or
///   corner, the result is a hit with `t_enter <= t` and `t <= t_exit`.
/// - Each end is at most `2^-19` times its own magnitude beyond the exact
///   end, about 2 parts in a million, and never beyond `t_min` or `t_max`.
///   So a ray that passes the box by less than that margin can also hit.
/// - A ray that misses by more than that margin still misses, as does any ray
///   against an empty box, a ray parallel to an axis and outside the box on
///   it, and any ray with `t_min` above `t_max`.
///
/// The guarantee covers only the rounding inside this function. `box`,
/// `origin`, `direction`, `t_min` and `t_max` are taken as exact. If they come
/// from earlier rounded calculations, widen them first so they cover that
/// error, or the ray can still miss. For example, pad a box from
/// [`box_transform_3d`] with [`box_pad_3d`]. Similarly,
/// raise a `t_max` taken from an earlier hit by that hit test's error bound.
///
/// The guarantee also needs every `t` at which the ray crosses a face plane
/// of `box` to be either zero or at least `2^-126` in magnitude. A smaller
/// `t` can underflow to a subnormal or to zero, and the ray can then miss.
/// Inputs within the library's supported range always meet this limit.
///
/// Known issue: on Metal through wgpu, fast math can rewrite the arithmetic so
/// that the widening no longer covers the rounding, and a ray that touches a
/// box can then miss it. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family box_ray_interval_conservative
/// @variant dim=3d
@must_use
public fn box_ray_interval_conservative_3d(
    box: Box_3d_f32,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_3d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    // Divide directly. On parallel axes divide by one to avoid division
    // by zero, then test the origin against the slab below.
    let parallel = abs(direction) < vec3f(5.421011e-20);
    let divisor = select(direction, vec3f(1.0), parallel);
    let t_low = (low - origin) / divisor;
    let t_high = (high - origin) / divisor;

    let near = select(min(t_low, t_high), vec3f(t_min), parallel);
    let far = select(max(t_low, t_high), vec3f(t_max), parallel);

    let entry = max(max(near.x, near.y), near.z);
    let exit = min(min(far.x, far.y), far.z);

    // Count relative error in units of 2^-24. Nonzero slab times stay
    // normal throughout the supported range.

    // The subtraction costs at most 2 units and direct division at most
    // 5 (2.5 ULP). Including the final widening product's 2 units, the
    // compounded error is below 10 units.

    // Moving outward by 16 units therefore encloses the exact value
    // within 32 units (2^-19) for either sign. Widening is monotonic,
    // so we can widen after reducing the slabs. Clipping restores any
    // parallel-axis limits moved by the widening.
    let widen_up = 1.00000095367431640625;
    let widen_down = 0.99999904632568359375;
    let entry_low = entry * select(widen_up, widen_down, entry > 0.0);
    let exit_high = exit * select(widen_down, widen_up, exit > 0.0);

    // The ray is inside the box where it is inside every slab.
    let t_enter = max(t_min, entry_low);
    let t_exit = min(t_max, exit_high);

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// A ray for repeated box tests. Construct it with [`prepare_box_ray`] and
/// pass it unchanged. Keep this value in the shader. Its boolean mask
/// prevents using it in a storage or uniform buffer.
/// @family PreparedBoxRay
/// @variant dim=3d
public struct PreparedBoxRay_3d {
    /// The point at `t = 0`.
    origin: vec3f,

    /// Signed reciprocal direction, with one on parallel axes.
    inverse: vec3f,

    /// True where the direction component is zero.
    parallel: vec3<bool>,
}

/// Prepares `origin + t * direction` for repeated calls to
/// [`box_ray_interval_prepared`] or [`box_ray_interval_conservative_prepared`].
/// The direction need not be normalized. A zero vector tests the fixed
/// point `origin` throughout the requested interval.
///
/// @family prepare_box_ray
/// @variant dim=3d
@must_use public fn prepare_box_ray_3d(origin: vec3f, direction: vec3f) -> PreparedBoxRay_3d {
    let parallel = abs(direction) < vec3f(5.421011e-20);
    // Substitute one before division on parallel axes. Every nonzero
    // direction component in the supported range has a normal reciprocal.
    let divisor = select(direction, vec3f(1.0), parallel);
    return PreparedBoxRay_3d(origin, vec3f(1.0) / divisor, parallel);
}

/// Returns the interval from [`box_ray_interval`] for a `ray` from
/// [`prepare_box_ray`], clipped to `[t_min, t_max]`. Every miss returns
/// `vec2f(1.0, 0.0)`. Rounding can differ by a few ULP and change whether
/// a grazing ray hits.
///
/// @family box_ray_interval_prepared
/// @variant dim=3d
@must_use
public fn box_ray_interval_prepared_3d(
    box: Box_3d_f32,
    ray: PreparedBoxRay_3d,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    let origin = ray.origin;

    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_3d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    let parallel = ray.parallel;
    let t_low = (low - origin) * ray.inverse;
    let t_high = (high - origin) * ray.inverse;

    let near = select(min(t_low, t_high), vec3f(t_min), parallel);
    let far = select(max(t_low, t_high), vec3f(t_max), parallel);

    let t_enter = max(t_min, max(max(near.x, near.y), near.z));
    let t_exit = min(t_max, min(min(far.x, far.y), far.z));

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// Returns a widened interval for a `ray` from [`prepare_box_ray`] with the
/// same guarantees and input requirements as [`box_ray_interval_conservative`].
/// The interval contains every exact hit in `[t_min, t_max]` and stays
/// inside that range. Each end widens by at most 2^-19 of its magnitude,
/// including rounding during preparation. Every miss returns `vec2f(1.0, 0.0)`.
///
/// Known issue: on Metal through wgpu, [fast math](../known_issues.md#fast-math-on-metal)
/// can change the arithmetic enough to miss a grazing hit.
///
/// @family box_ray_interval_conservative_prepared
/// @variant dim=3d
@must_use
public fn box_ray_interval_conservative_prepared_3d(
    box: Box_3d_f32,
    ray: PreparedBoxRay_3d,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    let origin = ray.origin;

    // Use a box at the origin when `box` is empty, so its corners can't
    // overflow; the result is a miss either way.
    let empty = box_is_empty_3d_f32(box);
    let low = select(box.low, origin, empty);
    let high = select(box.high, origin, empty);

    let parallel = ray.parallel;
    let t_low = (low - origin) * ray.inverse;
    let t_high = (high - origin) * ray.inverse;

    let near = select(min(t_low, t_high), vec3f(t_min), parallel);
    let far = select(max(t_low, t_high), vec3f(t_max), parallel);

    let entry = max(max(near.x, near.y), near.z);
    let exit = min(min(far.x, far.y), far.z);

    // Count relative error in units of 2^-24. Nonzero slab times stay
    // normal throughout the supported range.

    // The reciprocal costs at most 5 units (2.5 ULP), the subtraction
    // and multiplication at most 2 each. Including the final widening
    // product's 2 units, the compounded error is below 12 units.

    // Moving outward by 16 units therefore encloses the exact value
    // within 32 units (2^-19) for either sign. Widening is monotonic,
    // so we can widen after reducing the slabs. Clipping restores any
    // parallel-axis limits moved by the widening.
    let widen_up = 1.00000095367431640625;
    let widen_down = 0.99999904632568359375;
    let entry_low = entry * select(widen_up, widen_down, entry > 0.0);
    let exit_high = exit * select(widen_down, widen_up, exit > 0.0);

    // The ray is inside the box where it is inside every slab.
    let t_enter = max(t_min, entry_low);
    let t_exit = min(t_max, exit_high);

    let outside_parallel = any(parallel & ((origin < low) | (origin > high)));
    let hit = t_enter <= t_exit && !empty && !outside_parallel;
    return select(vec2f(1.0, 0.0), vec2f(t_enter, t_exit), hit);
}

/// The result of [`box_sweep`]: whether a moving box touches a still one, how
/// far along its path, and which side of the still box it reaches.
/// @family BoxSweepHit
/// @variant dim=3d
public struct BoxSweepHit_3d {
    /// Whether the boxes touch or overlap at any time during the motion.
    hit: bool,

    /// The fraction of the motion completed at first contact, from 0 at the
    /// start to 1 at the end. It is 1 on a miss, when the whole motion is free.
    t: f32,

    /// The direction that the side reached faces, pointing out of the still
    /// box. One component is 1 or -1 and the rest are zero. It is all zeros on
    /// a miss, and when the boxes touch or overlap at the start without the
    /// motion pressing them together.
    normal: vec3f,
}

/// Moves the box `moving` in a straight line by `motion` and returns when it
/// first touches the box `still`, and on which side.
///
/// `motion` is the whole displacement, not a unit direction. If both boxes
/// move, pass the motion of `moving` minus the motion of `still`.
///
/// Touching counts as a hit, as in [`box_overlaps`]. This includes grazing an
/// edge or corner and first contact at the very end of the motion. An empty box
/// never hits.
///
/// If the boxes touch or overlap at the start, the result is a hit with
/// `t = 0`, even with no motion. `normal` then tells whether to stop:
///
/// - If they only touch on some side and `motion` moves toward that side,
///   `normal` is that side's direction.
/// - Otherwise `normal` is zero. The boxes already overlap, or they are sliding
///   along each other or moving apart. To tell overlap from contact, use the
///   check for overlap with positive size in [`box_intersection`].
///
/// If the box reaches several sides at the same time, or within rounding of it,
/// `normal` is one of them. This happens when it meets a corner head on.
///
/// To move a box among many others, sweep it against each one nearby:
///
/// - Keep the hit with the smallest `t` among those with a nonzero `normal`. A
///   hit with a zero `normal` doesn't block the motion, so ignore it.
/// - To stop a distance `gap` before the surface, move by `motion` times
///   `max(t - gap / abs(dot(motion, normal)), 0.0)`. If no hit has a nonzero
///   `normal`, move by all of `motion`.
/// - To slide along the surface, take the `rest` of the motion, subtract
///   `normal * dot(rest, normal)`, and sweep again.
///
/// A gap also stops a box from catching on seams. Without one, a box sliding
/// along a floor made of several boxes touches the side of each next box and
/// stops there.
///
/// Rounding never hides a hit:
///
/// - `t` is never later than the exact first contact. It is earlier by at most
///   `2^-19` times its own value, about 2 parts in a million.
/// - Boxes that pass each other, or stop short, by less than about `2^-18`
///   times the length of `motion` may be reported as a hit.
/// - `t` is 0 exactly when the boxes touch or overlap at the start.
///
/// After adding `motion * t` to both corners of `moving`, the boxes touch at
/// most. Rounding can make them overlap slightly if you instead rebuild the box
/// from its centre or from one corner and a size, or if you move both boxes and
/// they travel much farther than `motion`, the difference between them. The next
/// sweep would then give a zero `normal` and let the box move through. To prevent
/// this, leave a gap of several times the spacing between neighbouring `f32`
/// values at the largest coordinate or distance moved.
///
/// Known issue: on Metal through wgpu, [fast math](../known_issues.md#fast-math-on-metal)
/// can change the arithmetic enough to miss a grazing hit or make `t` slightly
/// late.
///
/// @family box_sweep
/// @variant dim=3d
@must_use
public fn box_sweep_3d(moving: Box_3d_f32, motion: vec3f, still: Box_3d_f32) -> BoxSweepHit_3d {
    // If either box is empty, use zero corners for both, so that an empty box's
    // extreme corners can't overflow. The result is a miss either way.
    let empty = box_is_empty_3d_f32(moving) || box_is_empty_3d_f32(still);
    let moving_low = select(moving.low, vec3f(0.0), empty);
    let moving_high = select(moving.high, vec3f(0.0), empty);
    let still_low = select(still.low, vec3f(0.0), empty);
    let still_high = select(still.high, vec3f(0.0), empty);

    // On each axis the boxes overlap while `gap_low <= t * motion <= gap_high`.
    let gap_low = still_low - moving_high;
    let gap_high = still_high - moving_low;

    // Find when each axis starts and stops overlapping. An axis with no
    // motion overlaps throughout or never, so give it times outside [0, 1]
    // and check its gaps directly.
    let parallel = abs(motion) < vec3f(5.421011e-20);
    let divisor = select(motion, vec3f(1.0), parallel);
    let backward = motion < vec3f(0.0);
    let near = select(select(gap_low, gap_high, backward) / divisor, vec3f(-1.0), parallel);
    let far = select(select(gap_high, gap_low, backward) / divisor, vec3f(2.0), parallel);
    let separated = any(parallel & ((gap_low > vec3f(0.0)) | (gap_high < vec3f(0.0))));

    // The boxes touch once every axis overlaps, until the first one stops.
    let entry = max(max(near.x, near.y), near.z);
    let exit = min(min(far.x, far.y), far.z);

    // Count relative error in units of 2^-24: the subtraction costs at most 2
    // and the division at most 5 (2.5 ULP). Moving by 16 units covers both,
    // plus 2 for the widening product, and stays within 32 units (2^-19).
    // Signs are exact, so a start in contact still gives exactly 0.
    let t = max(entry, 0.0) * 0.99999904632568359375;
    let last = min(exit * 1.00000095367431640625, 1.0);
    let hit = t <= last && !empty && !separated;

    // The last axis to start overlapping is the side reached. A negative
    // entry means that every axis already overlapped before the start.
    let x_last = near.x >= near.y && near.x >= near.z;
    let y_last = !x_last && near.y >= near.z;
    let side = vec3<bool>(x_last, y_last, !x_last && !y_last);

    let facing = select(vec3f(-1.0), vec3f(1.0), backward);
    let normal = select(vec3f(0.0), facing, side & vec3<bool>(hit && entry >= 0.0));
    return BoxSweepHit_3d(hit, select(1.0, t, hit), normal);
}

/// Returns a box covering everything `box` passes through as it moves in a
/// straight line by `motion`. Use it to look up possible hits in a grid or
/// tree of boxes, then test each one with [`box_sweep_3d`].
///
/// The result always contains the exact path, so it needs no padding for
/// rounding. It also contains the box at `box.low + motion * t` and
/// `box.high + motion * t` computed in `f32`, for any `t` from 0 to 1.
///
/// Each side that `motion` moves outward is at most 2
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) beyond the exact
/// path. A side whose exact end is zero moves to `2^-126` in magnitude instead.
/// Every other side keeps its coordinate from `box`.
///
/// An empty box is returned unchanged.
///
/// The box covers the corners that a diagonal path cuts past, so a box that
/// overlaps it may still be missed by the motion.
///
/// @family box_sweep_bounds
/// @variant dim=3d
@must_use public fn box_sweep_bounds_3d(box: Box_3d_f32, motion: vec3f) -> Box_3d_f32 {
    if box_is_empty_3d_f32(box) {
        return box;
    }

    // Each sum is rounded by less than one ULP, so one step outward covers it.
    let steps = vec3i(1i);
    let moved_low = ulp_step_vec3f(box.low + motion, -steps);
    let moved_high = ulp_step_vec3f(box.high + motion, steps);
    let low = select(box.low, moved_low, motion < vec3f(0.0));
    let high = select(box.high, moved_high, motion > vec3f(0.0));
    return Box_3d_f32(low, high);
}

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=3d type=i32
public struct Box_3d_i32 {
    /// The corner with the smallest coordinates.
    low: vec3i,

    /// The corner with the largest coordinates.
    high: vec3i,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest `i32`; every component
/// of `high` is the smallest.
///
/// @family box_empty
/// @variant dim=3d type=i32
@must_use public fn box_empty_3d_i32() -> Box_3d_i32 {
    return Box_3d_i32(vec3i(2147483647i), vec3i((-2147483647i - 1i)));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=3d type=i32
@must_use public fn box_from_point_3d_i32(point: vec3i) -> Box_3d_i32 {
    return Box_3d_i32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=3d type=i32
@must_use public fn box_expand_3d_i32(box: Box_3d_i32, point: vec3i) -> Box_3d_i32 {
    let empty = box_is_empty_3d_i32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_3d_i32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=3d type=i32
@must_use public fn box_union_3d_i32(a: Box_3d_i32, b: Box_3d_i32) -> Box_3d_i32 {
    let both = Box_3d_i32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_3d_i32(a) {
        return b;
    }
    if box_is_empty_3d_i32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=3d type=i32
@must_use public fn box_is_empty_3d_i32(box: Box_3d_i32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_3d_i32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=3d type=i32
@must_use public fn box_contains_point_3d_i32(box: Box_3d_i32, point: vec3i) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_3d_i32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=3d type=i32
@must_use public fn box_point_side_3d_i32(box: Box_3d_i32, point: vec3i) -> i32 {
    let covered = box_contains_point_3d_i32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=3d type=i32
@must_use public fn box_overlaps_3d_i32(a: Box_3d_i32, b: Box_3d_i32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_3d_i32(a) && !box_is_empty_3d_i32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_3d_i32(a, b)`](nibe_gpu::geom::box::box_overlaps_3d_i32)
/// returns `false`.
///
/// The result includes the cells at both corners. If the boxes share only
/// one layer of cells, the result is one cell thick along that axis.
///
/// @family box_intersection
/// @variant dim=3d type=i32
@must_use public fn box_intersection_3d_i32(a: Box_3d_i32, b: Box_3d_i32) -> Box_3d_i32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_3d_i32(max(a.low, b.low), min(a.high, b.high));
}

/// An axis-aligned box covering every point from `low` to `high`, inclusive.
/// The box is empty when `low` is above `high` in any component.
/// @family Box
/// @variant dim=3d type=u32
public struct Box_3d_u32 {
    /// The corner with the smallest coordinates.
    low: vec3u,

    /// The corner with the largest coordinates.
    high: vec3u,
}

/// Returns an empty box to use as the starting point for building bounds.
/// Expanding it by a point gives a box containing only that point; uniting it
/// with another box gives that box unchanged.
///
/// Every component of `low` is the largest `u32`; every component
/// of `high` is the smallest.
///
/// @family box_empty
/// @variant dim=3d type=u32
@must_use public fn box_empty_3d_u32() -> Box_3d_u32 {
    return Box_3d_u32(vec3u(4294967295u), vec3u(0u));
}

/// Returns the box containing only `point`.
///
/// @family box_from_point
/// @variant dim=3d type=u32
@must_use public fn box_from_point_3d_u32(point: vec3u) -> Box_3d_u32 {
    return Box_3d_u32(point, point);
}

/// Returns the smallest box containing `box` and `point`. Expanding any empty
/// box gives the box containing only `point`.
///
/// @family box_expand
/// @variant dim=3d type=u32
@must_use public fn box_expand_3d_u32(box: Box_3d_u32, point: vec3u) -> Box_3d_u32 {
    let empty = box_is_empty_3d_u32(box);
    let low = select(min(box.low, point), point, empty);
    let high = select(max(box.high, point), point, empty);
    return Box_3d_u32(low, high);
}

/// Returns the smallest box containing both `a` and `b`. Any empty box adds
/// nothing, and uniting two empty boxes gives an empty box.
///
/// @family box_union
/// @variant dim=3d type=u32
@must_use public fn box_union_3d_u32(a: Box_3d_u32, b: Box_3d_u32) -> Box_3d_u32 {
    let both = Box_3d_u32(min(a.low, b.low), max(a.high, b.high));
    if box_is_empty_3d_u32(a) {
        return b;
    }
    if box_is_empty_3d_u32(b) {
        return a;
    }
    return both;
}

/// Returns whether `box` is empty: `low` is above `high` in some component.
///
/// @family box_is_empty
/// @variant dim=3d type=u32
@must_use public fn box_is_empty_3d_u32(box: Box_3d_u32) -> bool {
    return any(box.low > box.high);
}

/// Returns whether `point` lies inside `box` or on its boundary. Returns
/// `false` for every point when the box is empty.
///
/// Use [`box_point_side_3d_u32`] to tell a point on the boundary from one
/// strictly inside.
///
/// @family box_contains_point
/// @variant dim=3d type=u32
@must_use public fn box_contains_point_3d_u32(box: Box_3d_u32, point: vec3u) -> bool {
    return all(box.low <= point) && all(point <= box.high);
}

/// Returns `-1` if `point` is strictly inside `box`, `0` if it is on the
/// boundary, or `1` if it is outside.
///
/// The result is exact.
///
/// An empty box gives `1` for every point. A box that is flat on some axis,
/// such as a box holding a single point, has no strict interior: every point
/// it contains gives `0`.
///
/// Use `box_point_side_3d_u32(...) < 0i` to accept only points strictly
/// inside the box, excluding its boundary.
///
/// @family box_point_side
/// @variant dim=3d type=u32
@must_use public fn box_point_side_3d_u32(box: Box_3d_u32, point: vec3u) -> i32 {
    let covered = box_contains_point_3d_u32(box, point);
    let inside = all(box.low < point) && all(point < box.high);
    return select(1i, select(0i, -1i, inside), covered);
}

/// Returns whether boxes `a` and `b` share at least one point. Boxes that only
/// touch on their boundaries overlap. An empty box overlaps nothing.
///
/// @family box_overlaps
/// @variant dim=3d type=u32
@must_use public fn box_overlaps_3d_u32(a: Box_3d_u32, b: Box_3d_u32) -> bool {
    let touching = all(a.low <= b.high) && all(b.low <= a.high);
    return touching && !box_is_empty_3d_u32(a) && !box_is_empty_3d_u32(b);
}

/// Returns the box containing only the region shared by `a` and `b`.
/// Use it to limit a search box to the bounds of a scene, for example.
///
/// If the boxes share nothing or either is empty, the result is empty,
/// just as
/// [`box_overlaps_3d_u32(a, b)`](nibe_gpu::geom::box::box_overlaps_3d_u32)
/// returns `false`.
///
/// The result includes the cells at both corners. If the boxes share only
/// one layer of cells, the result is one cell thick along that axis.
///
/// @family box_intersection
/// @variant dim=3d type=u32
@must_use public fn box_intersection_3d_u32(a: Box_3d_u32, b: Box_3d_u32) -> Box_3d_u32 {
    // If either input has `low > high` on an axis, these bounds keep
    // that axis empty.
    return Box_3d_u32(max(a.low, b.low), min(a.high, b.high));
}
