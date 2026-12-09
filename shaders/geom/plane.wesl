// Generated from src/shaders/geom/plane.wesl.j2. Do not edit.
//! Create 3D planes, measure signed distances, find closest points, and
//! intersect rays with planes.
//!
//! A plane is a flat surface extending without an edge. Its `normal` points
//! perpendicular to the surface, and its `offset` sets its position. For a
//! point `p`, `dot(normal, p) + offset` is zero on the plane, positive on the side the
//! normal points to, and negative on the other side. With a unit normal, this
//! value is the signed distance from the plane. A unit normal has length 1.
//! With any other nonzero normal, the value is that distance multiplied by
//! the normal's length; use `plane_normalize_vec3f` when you need true distances.
//!
//! ```wesl
//! import nibe_gpu::geom::plane::{plane_from_points_vec3f, plane_ray_interval_vec3f};
//!
//! // Returns where the ray meets the plane through `a`, `b`, and `c` for
//! // 0 <= t <= 100, or `origin` on a miss. Here t measures distance only
//! // when `direction` has length 1.
//! fn hit_point(a: vec3f, b: vec3f, c: vec3f, origin: vec3f, direction: vec3f) -> vec3f {
//!     let span = plane_ray_interval_vec3f(plane_from_points_vec3f(a, b, c), origin, direction, 0.0, 100.0);
//!     return select(origin, origin + span.x * direction, span.x <= span.y);
//! }
//! ```
//!
//! For camera frustums built from planes, see `nibe_gpu::geom::frustum`.

// Provenance: original Nibe code.
import nibe_gpu::geom::triangle::triangle_normal_vec3f;
import nibe_gpu::linalg::matrix::cofactor_mat3x3f;

// Minimum squared normal length for normalization: 2^-102, the same cutoff
// used by `normalize_or` in `nibe_gpu::math::vector`.
const min_normalizable_length_squared = 1.9721522630525295e-31;

// Smallest positive normal `f32`: 2^-126. Ray tests treat a smaller absolute
// value of `dot(plane.normal, direction)` as parallel.
const min_normal = 1.1754943508222875e-38;

/// An unbounded flat surface in 3D, defined by `dot(normal, p) + offset = 0`.
/// For a point `p`, this expression is positive on the side `normal` points
/// to, negative on the other side, and zero on the plane.
///
/// In a buffer, this struct occupies 16 bytes, with the layout of a `vec4f`:
/// `normal` occupies `xyz`, and `offset` occupies `w`.
/// @family Plane
/// @variant type=vec3f
public struct Plane_vec3f {
    /// Vector perpendicular to the plane, pointing toward positive values of
    /// the plane equation. It does not have to have length 1.
    normal: vec3f,

    /// Constant added to `dot(normal, p)` to position the plane. With a unit
    /// normal, this is the origin's signed distance from the plane.
    offset: f32,
}

/// Returns a plane through `point`, perpendicular to `normal`. Values of
/// the plane equation are positive on the side `normal` points to.
///
/// `normal` must be nonzero. The returned plane keeps its length, which
/// scales signed-distance results. To measure distances in the same units as
/// `point`, pass a unit normal or call `plane_normalize_vec3f` on the result.
///
/// @family plane_from_point_normal
/// @variant type=vec3f
@must_use public fn plane_from_point_normal_vec3f(point: vec3f, normal: vec3f) -> Plane_vec3f {
    return Plane_vec3f(normal, -dot(normal, point));
}

/// Returns a plane through `a`, `b`, and `c`, with a unit normal pointing
/// toward the side from which `a`, `b`, and `c` appear counter-clockwise.
/// Signed distances are positive on that side. Swapping two points reverses
/// the normal and the signs of the distances.
///
/// If twice the triangle's area is below $`2^{-51}`$ (about 4.4e-16), returns
/// zero for both the normal and offset. This includes repeated points and
/// points on a straight line, which cannot define a unique plane.
///
/// Twice the computed triangle area must be below about 1.8e19. Rounding in
/// large edge products can exceed this limit even for a small or zero true area.
///
/// @family plane_from_points
/// @variant type=vec3f
@must_use public fn plane_from_points_vec3f(a: vec3f, b: vec3f, c: vec3f) -> Plane_vec3f {
    let normal = triangle_normal_vec3f(a, b, c);
    return Plane_vec3f(normal, -dot(normal, a));
}

/// Returns a copy of `plane` scaled to measure signed distances in position
/// units. Both the normal and offset are scaled, preserving the surface and
/// the direction of the normal. The normal's length becomes 1 within a few
/// ULP (steps between representable values).
///
/// Returns `plane` unchanged if the normal's computed squared length is below
/// $`2^{-102}`$ (about 1.97e-31), corresponding to a length below $`2^{-51}`$.
/// This includes zero normals. With a zero normal, the value
/// `dot(normal, p) + offset` is `offset` at every point.
///
/// @family plane_normalize
/// @variant type=vec3f
@must_use public fn plane_normalize_vec3f(plane: Plane_vec3f) -> Plane_vec3f {
    let length_squared = dot(plane.normal, plane.normal);
    if length_squared < min_normalizable_length_squared {
        return plane;
    }
    let scale = inverseSqrt(length_squared);
    return Plane_vec3f(plane.normal * scale, plane.offset * scale);
}

/// Returns `dot(plane.normal, point) + plane.offset`: positive on the side
/// the normal points to, negative on the other side, and zero on the plane.
///
/// With a unit normal, the result is the signed distance in position units.
/// With another nonzero normal, the result is that distance multiplied by
/// the normal's length. A zero normal returns `plane.offset` for every point.
///
/// Rounding error is a few ULP (steps between representable values) of
/// `dot(abs(plane.normal), abs(point)) + abs(plane.offset)`, the sum of the
/// magnitudes of the terms. When the terms nearly cancel, as for a point near
/// a plane far from the origin, the error can be large relative to the
/// result.
///
/// @family plane_signed_distance
/// @variant type=vec3f
@must_use public fn plane_signed_distance_vec3f(plane: Plane_vec3f, point: vec3f) -> f32 {
    return dot(plane.normal, point) + plane.offset;
}

/// Returns `plane` moved by the transform `linear * point + translation`:
/// a point on `plane` lands on the result, and points keep the side they
/// are on.
///
/// `linear` rotates, scales, shears or mirrors; `translation` then moves.
/// These are the arguments `box_transform_vec3f` in `nibe_gpu::geom::box`
/// takes, so a plane and a box move together. To use a `mat4x4f` affine
/// transform `m`, pass `mat3x3f(m[0].xyz, m[1].xyz, m[2].xyz)` and `m[3].xyz`.
///
/// The result is scaled by `abs(determinant(linear))`: for a point `p`, its
/// value at `linear * p + translation` is that factor times the value of
/// `plane` at `p`. A rotation therefore keeps a unit normal at unit length,
/// within rounding. After scaling or shearing, call `plane_normalize_vec3f`
/// on the result to measure distances in position units.
///
/// Requires `abs(determinant(linear))` of at least $`2^{-40}`$, about 9.1e-13,
/// so that the scaled result stays representable and keeps its sides. As
/// `linear` nears a singular matrix, the result loses relative accuracy, and
/// rounding can give the determinant the wrong sign, so that the result comes
/// back with its sides swapped.
///
/// Requires entries of `linear` and components of `plane.normal`,
/// `plane.offset` and `translation` no larger than $`2^{20}`$, about 1e6, in
/// magnitude, so that products of four of them stay finite.
///
/// @family plane_transform
/// @variant type=vec3f
@must_use
public fn plane_transform_vec3f(
    plane: Plane_vec3f,
    linear: mat3x3f,
    translation: vec3f,
) -> Plane_vec3f {
    // The cofactor matrix is the inverse transpose times the determinant.
    // Multiplying by the determinant's sign keeps a mirrored normal pointing
    // to the side its points moved to, and scales the plane by `|det|`.
    let cofactor = cofactor_mat3x3f(linear);
    let det = dot(linear[0], cofactor[0]);
    let side = select(1.0, -1.0, det < 0.0);
    let normal = (cofactor * plane.normal) * side;

    // Scale the offset by `|det|`, then account for the translation.
    return Plane_vec3f(normal, plane.offset * abs(det) - dot(normal, translation));
}

/// Returns `plane` expressed in an object's own coordinates, where a local
/// point `p` sits at `linear * p + translation` in the plane's coordinates.
/// The result's value at `p` equals the value of `plane` at
/// `linear * p + translation`, up to rounding.
///
/// Use it to test an object against a world-space plane in the object's own
/// frame, for example the box of a mesh against a frustum plane, without
/// inverting its transform. It works in the opposite direction from
/// `plane_transform_vec3f`, which moves a plane along with an object.
///
/// `linear` rotates, scales, shears or mirrors; `translation` then moves.
/// These are the arguments `box_transform_vec3f` in `nibe_gpu::geom::box`
/// takes. To use a `mat4x4f` affine transform `m`, pass
/// `mat3x3f(m[0].xyz, m[1].xyz, m[2].xyz)` and `m[3].xyz`. `linear` need not
/// be invertible: a singular matrix gives a plane in which some local
/// directions do not change the value, or a zero normal.
///
/// In 4×4 terms, the result is the row vector `(normal, offset)` multiplied
/// by `m`. Bringing a plane into the object's frame therefore needs only the
/// transpose of `m`, not the inverse transpose that moving a plane needs.
///
/// The result measures distance in the plane's original coordinates, not
/// the object's local ones. A unit normal stays unit length only when
/// `linear` is a rotation, with or without mirroring.
///
/// To measure distances in local units after scaling or shearing, call
/// `plane_normalize_vec3f` on the result. This works when the result's
/// normal is at least $`2^{-51}`$ long, the cutoff of `plane_normalize_vec3f`.
/// A shorter normal, such as the zero normal from a singular `linear` or one
/// from a scale near $`2^{-60}`$, comes back unchanged, still measuring in
/// the plane's original units.
///
/// A frustum from `frustum_from_matrix_vec3f(clip_from_world * world_from_local)`
/// in `nibe_gpu::geom::frustum` also has local planes, but normalized in local
/// units, so under non-uniform scale its values differ from this function's.
///
/// Requires entries of `linear` and components of `plane.normal`,
/// `plane.offset` and `translation` no larger than $`2^{62}`$, about 4.6e18,
/// in magnitude, so that products of two of them and their sums stay finite.
/// Each result component has a rounding error of a few ULP (steps between
/// representable values) of the sum of the magnitudes of its terms.
///
/// @family plane_to_local
/// @variant type=vec3f
@must_use
public fn plane_to_local_vec3f(
    plane: Plane_vec3f,
    linear: mat3x3f,
    translation: vec3f,
) -> Plane_vec3f {
    // `dot(n, linear * p + t) = dot(n * linear, p) + dot(n, t)`, and
    // `n * linear` is the transpose of `linear` applied to `n`.
    return Plane_vec3f(plane.normal * linear, plane.offset + dot(plane.normal, translation));
}

/// Returns the closest point on `plane` when the plane has a unit normal.
/// Moves `point` along the normal by the negative of its signed distance.
///
/// Use a unit normal, obtainable with `plane_normalize_vec3f` or
/// `plane_from_points_vec3f` when their normalization thresholds are met.
/// For another nonzero normal of length `k`, the movement is `k * k` times
/// the required distance, so a point off the plane does not reach it.
/// A zero normal returns `point` unchanged.
///
/// The result's error comes mostly from the signed distance; see
/// `plane_signed_distance_vec3f`.
///
/// @family plane_project_point
/// @variant type=vec3f
@must_use public fn plane_project_point_vec3f(plane: Plane_vec3f, point: vec3f) -> vec3f {
    return point - plane_signed_distance_vec3f(plane, point) * plane.normal;
}

/// Returns the range of `t` values where the ray `origin + t * direction`
/// meets `plane`, limited to `t_min <= t <= t_max`. The parameter `t` measures
/// distance only when `direction` has length 1.
/// The result is `vec2f(t_enter, t_exit)`; a hit has `t_enter <= t_exit`, as
/// with `box_ray_interval` in `nibe_gpu::geom::box`.
///
/// - A crossing in range returns `vec2f(t, t)`. Its position is
///   `origin + t * direction`.
/// - A ray lying in the plane returns the whole range, `vec2f(t_min, t_max)`.
/// - A miss returns `vec2f(1.0, 0.0)`: the crossing is out of range, the ray
///   is parallel and off the plane, or `t_min > t_max`.
///
/// A ray counts as parallel when the magnitude of the computed
/// `dot(plane.normal, direction)` is below $`2^{-126}`$. It then counts as
/// lying in the plane only if `plane_signed_distance_vec3f(plane, origin)`
/// is exactly zero. Rounding can turn a crossing near either endpoint into
/// a hit or a miss.
///
/// The computed crossing parameter `t` must fit in a finite `f32`; nearly
/// parallel rays can exceed this limit. Neither `direction` nor the plane's
/// normal needs unit length.
///
/// @family plane_ray_interval
/// @variant type=vec3f
@must_use
public fn plane_ray_interval_vec3f(
    plane: Plane_vec3f,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> vec2f {
    let miss = vec2f(1.0, 0.0);
    let start = plane_signed_distance_vec3f(plane, origin);
    let rate = dot(plane.normal, direction);

    // For a parallel ray, only an origin on the plane can give a hit.
    if abs(rate) < min_normal {
        return select(miss, vec2f(t_min, t_max), start == 0.0 && t_min <= t_max);
    }

    // Solve `start + t * rate = 0` for the crossing parameter.
    let t = -start / rate;
    return select(miss, vec2f(t), t_min <= t && t <= t_max);
}
