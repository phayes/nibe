// Generated from src/shaders/geom/frustum.wesl.j2. Do not edit.
//! Test whether spheres or boxes may be visible to a camera, using the six
//! planes of its view frustum.
//!
//! ### Frustum culling
//!
//! A camera's [view frustum](https://en.wikipedia.org/wiki/Viewing_frustum)
//! is the region it can see. Six boundary planes enclose this region, each
//! represented by a [`Plane_vec3f`](nibe_gpu::geom::plane::Plane_vec3f) from
//! `nibe_gpu::geom::plane` with its normal pointing into the frustum. A point
//! is inside the frustum when all six signed distances are zero or more.
//! Build the frustum from a matrix that maps your points to clip space, then
//! skip objects rejected by the frustum tests.
//!
//! ```wesl
//! import nibe_gpu::geom::frustum::{frustum_all_planes, frustum_from_matrix_vec3f, frustum_overlaps_sphere_vec3f};
//!
//! // Keeps a bounding sphere if it may be visible. Its centre and radius
//! // use world coordinates, matching the input of `clip_from_world`.
//! fn visible(clip_from_world: mat4x4f, centre: vec3f, radius: f32) -> bool {
//!     let frustum = frustum_from_matrix_vec3f(clip_from_world);
//!     return frustum_overlaps_sphere_vec3f(frustum, centre, radius, frustum_all_planes);
//! }
//! ```
//!
//! The tests are conservative: they reject an object only when it lies wholly
//! on the negative side of a selected boundary plane. Objects near edges or
//! corners can pass even when they share no point with the frustum.
//!
//! A large box beside a corner of the frustum often passes every plane test.
//! To reject it too, compute [`frustum_bounds_vec3f`] once per frustum and also
//! require the box to overlap those bounds. For a rotated or otherwise
//! transformed box, [`frustum_overlaps_oriented_box_vec3f`] tests the box in
//! its own orientation, which rejects more than testing its axis-aligned
//! bounds.
//!
//! The bounds test can only reject boxes that cross a frustum plane, so run
//! it only when [`frustum_classify_box_vec3f`] returns a nonzero mask. It pays
//! off mostly for boxes that are large compared with the frustum, or for thin
//! frustums such as the depth slices of clustered lighting.
//!
//! ```wesl
//! import nibe_gpu::geom::box::{Box_vec3f, box_overlaps_vec3f};
//! import nibe_gpu::geom::frustum::{Frustum_vec3f, frustum_all_planes, frustum_overlaps_box_vec3f};
//!
//! // Keeps `box` if it may be visible. Compute `bounds` once per frustum
//! // with `frustum_bounds_vec3f`.
//! fn box_visible(frustum: Frustum_vec3f, bounds: Box_vec3f, box: Box_vec3f) -> bool {
//!     return frustum_overlaps_box_vec3f(frustum, box, frustum_all_planes) && box_overlaps_vec3f(bounds, box);
//! }
//! ```
//!
//! A plane mask chooses which boundaries to test. Bit `i` selects `planes[i]`;
//! [`frustum_all_planes`] selects all six, and `frustum_all_planes & ~0x20u`
//! skips the far plane of a standard-depth projection. For nested objects,
//! such as a [bounding volume hierarchy](https://en.wikipedia.org/wiki/Bounding_volume_hierarchy),
//! classify the parent first with [`frustum_classify_sphere_vec3f`] or
//! [`frustum_classify_box_vec3f`]. Reject its children if the result is
//! [`frustum_outside`]; otherwise, reuse the returned mask for them. Boundaries
//! that the parent does not cross need no further tests for its children.
//!
//! ```wesl
//! import nibe_gpu::geom::box::Box_vec3f;
//! import nibe_gpu::geom::frustum::{Frustum_vec3f, frustum_all_planes, frustum_classify_box_vec3f, frustum_outside, frustum_overlaps_box_vec3f};
//!
//! // Tests a child box using its parent's result. `child` must be fully
//! // contained in `node`.
//! fn child_visible(frustum: Frustum_vec3f, node: Box_vec3f, child: Box_vec3f) -> bool {
//!     let node_mask = frustum_classify_box_vec3f(frustum, node, frustum_all_planes);
//!     if (node_mask == frustum_outside) {
//!         return false;
//!     }
//!     // The child only needs tests against planes the parent crosses.
//!     return frustum_overlaps_box_vec3f(frustum, child, node_mask);
//! }
//! ```
//!
//! Starting with all six planes, a classification of `0` means the object and
//! all its contained children are inside the frustum. No further plane tests
//! are needed.

// Provenance: original Nibe implementation of Gribb–Hartmann plane
// extraction, using WebGPU's clip-space depth range from 0 to `w`.
import nibe_gpu::geom::box::{Box_vec3f, box_is_empty_vec3f};
import nibe_gpu::geom::plane::{
    Plane_vec3f,
    plane_normalize_vec3f,
    plane_signed_distance_vec3f,
    plane_to_local_vec3f
};

/// A camera's visible region, bounded by six planes whose normals point
/// into the region. A point is inside the frustum when all six signed
/// distances are zero or more; this includes points on its boundary.
///
/// [`frustum_from_matrix_vec3f`] returns the planes in this order:
///
/// - `planes[0]`: left boundary, at clip-space `x = -w`.
/// - `planes[1]`: right boundary, at `x = w`.
/// - `planes[2]`: bottom boundary, at `y = -w`.
/// - `planes[3]`: top boundary, at `y = w`.
/// - `planes[4]`: depth 0, at `z = 0`. The near boundary with standard depth,
///   or the far boundary with reversed depth.
/// - `planes[5]`: depth 1, at `z = w`. The far boundary with standard depth,
///   or the near boundary with reversed depth.
///
/// In a buffer, this struct occupies 96 bytes, with 16 bytes per plane.
/// @family Frustum
/// @variant type=vec3f
public struct Frustum_vec3f {
    /// Boundary planes whose normals point toward the visible region.
    planes: array<Plane_vec3f, 6>,
}

/// Selects every frustum plane: the six lowest bits are set (`0x3fu`).
public const frustum_all_planes = 0x3fu;

/// Rejection result from [`frustum_classify_sphere_vec3f`] and
/// [`frustum_classify_box_vec3f`]: `0xffffffffu`. This is distinct from every
/// mask of crossed planes; check for it before reusing a result as a mask.
public const frustum_outside = 0xffffffffu;

/// Returns the six inward-facing boundary planes of a camera's visible
/// region. See [`Frustum_vec3f`] for the plane order.
///
/// `clip_from_world` transforms a point with
/// `clip_from_world * vec4f(point, 1.0)`. The returned planes use the input
/// coordinate space: a projection matrix gives view-space planes; projection
/// multiplied by a view matrix gives world-space planes.
///
/// Uses WebGPU's clip bounds: `-w <= x <= w`, `-w <= y <= w`, and
/// `0 <= z <= w`. Depth ranges from 0 to 1, matching
/// `nibe_gpu::transforms::projection`; OpenGL's -1 to 1 depth is not supported.
/// Reversed depth swaps the near and far roles of `planes[4]` and `planes[5]`.
///
/// Planes are normalized with
/// [`plane_normalize_vec3f`](nibe_gpu::geom::plane::plane_normalize_vec3f),
/// which leaves normals below its length threshold unscaled. The matrix rows
/// must produce normals long enough to normalize, except for a boundary at
/// infinity. For
/// [`perspective_matrix_infinite_reversed`](nibe_gpu::transforms::projection::perspective_matrix_infinite_reversed),
/// that boundary is `planes[4]`:
/// its normal is zero and its offset is the near distance, placing every
/// point inside it.
///
/// For a standard-depth perspective matrix, the far plane (`planes[5]`) loses
/// accuracy as `far / near` grows: its distance from the camera has a relative
/// error of about `far / near` times $`2^{-24}`$, about 0.4% at a ratio of
/// $`2^{16}`$. Reversed-depth matrices do not have this loss.
///
/// @family frustum_from_matrix
/// @variant type=vec3f
@must_use public fn frustum_from_matrix_vec3f(clip_from_world: mat4x4f) -> Frustum_vec3f {
    // Convert clip bounds into plane equations using matrix rows. For example,
    // `x >= -w` becomes `dot(row_w + row_x, vec4f(point, 1.0)) >= 0`.
    let rows = transpose(clip_from_world);
    let x = rows[0];
    let y = rows[1];
    let z = rows[2];
    let w = rows[3];
    return Frustum_vec3f(
            array<Plane_vec3f, 6>(
                plane_from_vec4(w + x),
                plane_from_vec4(w - x),
                plane_from_vec4(w + y),
                plane_from_vec4(w - y),
                plane_from_vec4(z),
                plane_from_vec4(w - z),
            ),
        );
}

// Reads `v.xyz` as a normal and `v.w` as an offset, then normalizes the
// plane unless its normal is below the normalization threshold.
fn plane_from_vec4(v: vec4f) -> Plane_vec3f {
    return plane_normalize_vec3f(Plane_vec3f(v.xyz, v.w));
}

/// Returns whether a sphere may overlap the selected part of `frustum`.
/// The sphere is rejected only if a selected plane's signed distance at
/// `centre` is less than `-radius`.
///
/// Bit `i` of `mask` selects `frustum.planes[i]`. Use [`frustum_all_planes`]
/// for all six planes. Bits above 5 are ignored; selecting no planes returns
/// `true`.
///
/// Touching a plane from outside counts as overlap. This is a conservative
/// visibility test: near an edge or corner, it can keep a sphere that shares
/// no point with the frustum. A sphere within rounding of touching a plane may
/// be reported either way.
///
/// `radius` must be nonnegative. Selected planes must have unit normals, as
/// returned by [`frustum_from_matrix_vec3f`]. The one exception is a plane with
/// a zero normal and a positive offset, such as the plane at infinity from
/// [`perspective_matrix_infinite_reversed`](nibe_gpu::transforms::projection::perspective_matrix_infinite_reversed),
/// which never rejects a sphere.
///
/// @family frustum_overlaps_sphere
/// @variant type=vec3f
@must_use
public fn frustum_overlaps_sphere_vec3f(
    frustum: Frustum_vec3f,
    centre: vec3f,
    radius: f32,
    mask: u32,
) -> bool {
    var planes = frustum.planes;
    for(var i = 0u; i < 6u; i++) {
        if (mask & (1u << i)) != 0u && plane_signed_distance_vec3f(planes[i], centre) < -radius {
            return false;
        }
    }
    return true;
}

/// Returns whether `box` may overlap the selected part of `frustum`.
/// Returns `false` for an empty box or a box wholly outside any selected plane.
///
/// Bit `i` of `mask` selects `frustum.planes[i]`. Use [`frustum_all_planes`]
/// for all six planes. Bits above 5 are ignored; selecting no planes returns
/// `true` for every nonempty box.
///
/// Touching a plane from outside counts as overlap. This is a conservative
/// visibility test: near an edge or corner, it can keep a box that shares
/// no point with the frustum. A box within rounding of touching a plane may be
/// reported either way. Plane normals need not have unit length.
///
/// @family frustum_overlaps_box
/// @variant type=vec3f
@must_use
public fn frustum_overlaps_box_vec3f(frustum: Frustum_vec3f, box: Box_vec3f, mask: u32) -> bool {
    // Reject empty boxes before evaluating corners: the empty-box sentinel
    // uses extreme `f32` coordinates.
    if box_is_empty_vec3f(box) {
        return false;
    }
    var planes = frustum.planes;
    for(var i = 0u; i < 6u; i++) {
        // If even the corner farthest inward is outside, the whole box is outside.
        let farthest = select(box.low, box.high, planes[i].normal > vec3f(0.0));
        if (mask & (1u << i)) != 0u && plane_signed_distance_vec3f(planes[i], farthest) < 0.0 {
            return false;
        }
    }
    return true;
}

/// Returns a mask of planes crossed by the sphere, or [`frustum_outside`]
/// if a selected plane rejects it.
///
/// Bit `i` of `mask` selects `frustum.planes[i]`; bits above 5 are ignored.
/// Use [`frustum_all_planes`] to test all six. For each selected plane, let `d`
/// be its signed distance at `centre`:
///
/// - `d < -radius` rejects the sphere and returns `frustum_outside`.
/// - Otherwise, `d < radius` sets bit `i` in the result.
/// - `d >= radius` leaves bit `i` clear: the sphere is wholly inside that plane,
///   possibly touching it.
///
/// Thus a sphere touching a plane from outside counts as crossing it. A result
/// of `0` means no selected planes need further testing; a mask selecting no
/// planes always returns `0`. After checking for `frustum_outside`, pass the
/// result as the mask for objects contained in this sphere.
///
/// As with [`frustum_overlaps_sphere_vec3f`], this conservative test can keep
/// spheres outside the frustum near its edges and corners, and a sphere within
/// rounding of touching a plane may be classified either way. `radius` must be
/// nonnegative, and selected planes must have unit normals. As for
/// `frustum_overlaps_sphere_vec3f`, a plane with a zero normal and a positive
/// offset is also allowed: it never rejects a sphere, and it leaves its bit
/// clear unless `radius` exceeds the offset.
///
/// @family frustum_classify_sphere
/// @variant type=vec3f
@must_use
public fn frustum_classify_sphere_vec3f(
    frustum: Frustum_vec3f,
    centre: vec3f,
    radius: f32,
    mask: u32,
) -> u32 {
    var planes = frustum.planes;
    var crossed = 0u;
    for(var i = 0u; i < 6u; i++) {
        let bit = 1u << i;
        if (mask & bit) != 0u {
            let centre_distance = plane_signed_distance_vec3f(planes[i], centre);
            if centre_distance < -radius {
                return frustum_outside;
            }
            if centre_distance < radius {
                crossed |= bit;
            }
        }
    }
    return crossed;
}

/// Returns a mask of planes crossed by `box`, or [`frustum_outside`] if the
/// box is empty or wholly outside a selected plane.
///
/// Bit `i` of `mask` selects `frustum.planes[i]`; bits above 5 are ignored.
/// Use [`frustum_all_planes`] to test all six. A result bit is set when the box
/// has points on both sides of that plane, or touches it from outside. A box
/// wholly inside a plane, even if touching it, leaves that bit clear.
///
/// A result of `0` means the box is inside every selected plane. Selecting no
/// planes returns `0` for a nonempty box. After checking for `frustum_outside`,
/// pass the result as the mask for objects contained in this box.
///
/// As with [`frustum_overlaps_box_vec3f`], touching a plane from outside counts
/// as crossing it, and this conservative test can keep boxes outside the
/// frustum near its edges and corners. A box within rounding of touching a
/// plane may be classified either way. Plane normals need not have unit length.
///
/// @family frustum_classify_box
/// @variant type=vec3f
@must_use
public fn frustum_classify_box_vec3f(frustum: Frustum_vec3f, box: Box_vec3f, mask: u32) -> u32 {
    // Reject empty boxes before evaluating corners: the empty-box sentinel
    // uses extreme `f32` coordinates.
    if box_is_empty_vec3f(box) {
        return frustum_outside;
    }
    var planes = frustum.planes;
    var crossed = 0u;
    for(var i = 0u; i < 6u; i++) {
        let bit = 1u << i;
        if (mask & bit) != 0u {
            // The farthest inward corner determines rejection; the farthest outward
            // corner determines whether the box extends across this plane.
            let positive = planes[i].normal > vec3f(0.0);
            let farthest = select(box.low, box.high, positive);
            let nearest = select(box.high, box.low, positive);
            if plane_signed_distance_vec3f(planes[i], farthest) < 0.0 {
                return frustum_outside;
            }
            if plane_signed_distance_vec3f(planes[i], nearest) < 0.0 {
                crossed |= bit;
            }
        }
    }
    return crossed;
}

/// Returns the eight corners of `frustum`, where three of its planes meet.
///
/// The bits of a corner's index choose one plane from each pair:
///
/// - Bit 0 chooses `planes[1]` (right) when set, or `planes[0]` (left).
/// - Bit 1 chooses `planes[3]` (top) when set, or `planes[2]` (bottom).
/// - Bit 2 chooses `planes[5]` (depth 1) when set, or `planes[4]` (depth 0).
///
/// For a standard-depth frustum from [`frustum_from_matrix_vec3f`], corner 0 is
/// the near bottom-left corner and corner 7 the far top-right corner.
///
/// Each corner must be a single finite point: the normals of the three planes
/// meeting there must not lie in a common plane. A zero normal breaks this, so
/// a frustum with a boundary at infinity, such as one built from
/// [`perspective_matrix_infinite_reversed`](nibe_gpu::transforms::projection::perspective_matrix_infinite_reversed),
/// has no corners. Plane normals need not have unit length.
///
/// Corners lose accuracy as the three normals meeting there approach a common
/// plane, as at the corners of a frustum with a very narrow field of view.
///
/// @family frustum_corners
/// @variant type=vec3f
@must_use public fn frustum_corners_vec3f(frustum: Frustum_vec3f) -> array<vec3f, 8> {
    var planes = frustum.planes;
    var corners: array<vec3f, 8>;
    for(var i = 0u; i < 8u; i++) {
        corners[i] = planes_meet(
                planes[i & 1u],
                planes[2u + ((i >> 1u) & 1u)],
                planes[4u + (i >> 2u)],
            );
    }
    return corners;
}

// Returns `plane` scaled by a power of two so that its largest normal
// component has magnitude in [0.5, 1). The scaling is exact and keeps the
// surface and sides. The normal must be nonzero.
fn plane_rescale(plane: Plane_vec3f) -> Plane_vec3f {
    let n = abs(plane.normal);
    let exponent = frexp(max(max(n.x, n.y), n.z)).exp;
    return Plane_vec3f(ldexp(plane.normal, vec3i(-exponent)), ldexp(plane.offset, -exponent));
}

// Returns the point on all three planes, by Cramer's rule. The normals must
// not lie in a common plane.
fn planes_meet(plane_a: Plane_vec3f, plane_b: Plane_vec3f, plane_c: Plane_vec3f) -> vec3f {
    // Rescale first: products of three normal components would otherwise
    // overflow or underflow for very long or very short normals.
    let a = plane_rescale(plane_a);
    let b = plane_rescale(plane_b);
    let c = plane_rescale(plane_c);
    let bc = cross(b.normal, c.normal);
    let ca = cross(c.normal, a.normal);
    let ab = cross(a.normal, b.normal);
    return -(a.offset * bc + b.offset * ca + c.offset * ab) / dot(a.normal, bc);
}

/// Returns the smallest axis-aligned box containing the corners of
/// `frustum`, which therefore contains the whole frustum, up to rounding.
///
/// Use it for an extra test that rejects boxes the plane tests keep. A large
/// box can reach inside every plane yet miss the frustum, as when it lies
/// beside a corner.
/// [`box_overlaps_vec3f(bounds, box)`](nibe_gpu::geom::box::box_overlaps_vec3f)
/// from `nibe_gpu::geom::box` rejects such a box when all eight frustum corners lie
/// beyond one of its faces. Compute the bounds once per frustum; see the
/// module introduction for an example. A box near an edge of the frustum can
/// still pass both tests while missing it.
///
/// The bounds come from all six planes, whatever mask the plane tests use. A
/// box beyond a plane that the mask leaves out, such as the far plane, can
/// therefore still be rejected by the bounds test.
///
/// Requires corners as described for [`frustum_corners_vec3f`]. Rounding can
/// place a computed corner slightly inside the true frustum, so a box within
/// rounding of touching the frustum near a corner may be rejected. To keep
/// such boxes, widen the result with
/// [`box_pad_vec3f`](nibe_gpu::geom::box::box_pad_vec3f).
///
/// @family frustum_bounds
/// @variant type=vec3f
@must_use public fn frustum_bounds_vec3f(frustum: Frustum_vec3f) -> Box_vec3f {
    var corners = frustum_corners_vec3f(frustum);
    var low = corners[0];
    var high = corners[0];
    for(var i = 1u; i < 8u; i++) {
        low = min(low, corners[i]);
        high = max(high, corners[i]);
    }
    return Box_vec3f(low, high);
}

/// Returns whether an oriented box may overlap the selected part of
/// `frustum`. Returns `false` for an empty `box` or a box wholly outside any
/// selected plane.
///
/// The oriented box holds the points `linear * p + translation` for the
/// points `p` of `box`, as with
/// [`box_transform_vec3f`](nibe_gpu::geom::box::box_transform_vec3f) in
/// `nibe_gpu::geom::box`. `linear` rotates, scales, shears or mirrors the box,
/// and `translation` then moves it. For a box with centre `c`, half extents
/// `h` along its own axes, and those axes as the columns of a rotation matrix
/// `r`, pass
/// [`box_from_centre_half_extents_vec3f(vec3f(0.0), h)`](nibe_gpu::geom::box::box_from_centre_half_extents_vec3f),
/// `r` and `c`.
/// `linear` need not be invertible; a singular matrix flattens the box.
///
/// This rejects more boxes than testing the axis-aligned bounds from
/// `box_transform_vec3f`: a tilted box can lie beyond a plane that its bounds
/// cross.
///
/// Bit `i` of `mask` selects `frustum.planes[i]`. Use [`frustum_all_planes`]
/// for all six planes. Bits above 5 are ignored; selecting no planes returns
/// `true` for every nonempty box.
///
/// Touching a plane from outside counts as overlap. This is a conservative
/// visibility test: near an edge or corner, it can keep a box that shares
/// no point with the frustum. A box within rounding of touching a plane may be
/// reported either way. Plane normals need not have unit length.
///
/// Requires entries of `linear`, components of the plane normals, and the
/// bounds of `box` no larger than $`2^{40}`$, about 1e12, in magnitude, so
/// that products of three of them stay finite.
///
/// @family frustum_overlaps_oriented_box
/// @variant type=vec3f
@must_use
public fn frustum_overlaps_oriented_box_vec3f(
    frustum: Frustum_vec3f,
    box: Box_vec3f,
    linear: mat3x3f,
    translation: vec3f,
    mask: u32,
) -> bool {
    // Reject empty boxes before evaluating corners: the empty-box sentinel
    // uses extreme `f32` coordinates.
    if box_is_empty_vec3f(box) {
        return false;
    }
    var planes = frustum.planes;
    for(var i = 0u; i < 6u; i++) {
        if (mask & (1u << i)) != 0u {
            // In the box's own coordinates the box is axis-aligned, so the
            // corner farthest inward decides rejection.
            let local = plane_to_local_vec3f(planes[i], linear, translation);
            let farthest = select(box.low, box.high, local.normal > vec3f(0.0));
            if plane_signed_distance_vec3f(local, farthest) < 0.0 {
                return false;
            }
        }
    }
    return true;
}

/// Returns a mask of planes crossed by an oriented box, or [`frustum_outside`]
/// if `box` is empty or the oriented box is wholly outside a selected plane.
///
/// The oriented box holds the points `linear * p + translation` for the
/// points `p` of `box`; see [`frustum_overlaps_oriented_box_vec3f`].
///
/// Bit `i` of `mask` selects `frustum.planes[i]`; bits above 5 are ignored.
/// Use [`frustum_all_planes`] to test all six. A result bit is set when the box
/// has points on both sides of that plane, or touches it from outside. A box
/// wholly inside a plane, even if touching it, leaves that bit clear.
///
/// A result of `0` means the box is inside every selected plane. Selecting no
/// planes returns `0` for a nonempty box. After checking for `frustum_outside`,
/// pass the result as the mask for objects contained in this box.
///
/// As with `frustum_overlaps_oriented_box_vec3f`, touching a plane from outside
/// counts as crossing it, and this conservative test can keep boxes outside
/// the frustum near its edges and corners. A box within rounding of touching a
/// plane may be classified either way. Plane normals need not have unit
/// length, and the same magnitude limit applies.
///
/// @family frustum_classify_oriented_box
/// @variant type=vec3f
@must_use
public fn frustum_classify_oriented_box_vec3f(
    frustum: Frustum_vec3f,
    box: Box_vec3f,
    linear: mat3x3f,
    translation: vec3f,
    mask: u32,
) -> u32 {
    // Reject empty boxes before evaluating corners: the empty-box sentinel
    // uses extreme `f32` coordinates.
    if box_is_empty_vec3f(box) {
        return frustum_outside;
    }
    var planes = frustum.planes;
    var crossed = 0u;
    for(var i = 0u; i < 6u; i++) {
        let bit = 1u << i;
        if (mask & bit) != 0u {
            // In the box's own coordinates, the farthest inward corner decides
            // rejection and the farthest outward corner decides crossing.
            let local = plane_to_local_vec3f(planes[i], linear, translation);
            let positive = local.normal > vec3f(0.0);
            let farthest = select(box.low, box.high, positive);
            let nearest = select(box.high, box.low, positive);
            if plane_signed_distance_vec3f(local, farthest) < 0.0 {
                return frustum_outside;
            }
            if plane_signed_distance_vec3f(local, nearest) < 0.0 {
                crossed |= bit;
            }
        }
    }
    return crossed;
}
