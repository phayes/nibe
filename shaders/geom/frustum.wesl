// Generated from src/shaders/geom/frustum.wesl.j2. Do not edit.
//! Test whether spheres or boxes may be visible to a camera, using the six
//! planes of its view frustum.
//!
//! ### Frustum culling
//!
//! A camera's [view frustum](https://en.wikipedia.org/wiki/Viewing_frustum)
//! is the region it can see. Six boundary planes enclose this region, each
//! represented by a [`Plane`](nibe_gpu::geom::plane::Plane) from
//! `nibe_gpu::geom::plane` with its normal pointing into the frustum. A point
//! is inside the frustum when all six signed distances are zero or more.
//! Build the frustum from a matrix that maps your points to clip space, then
//! skip objects rejected by the frustum tests.
//!
//! ```wesl
//! import nibe_gpu::geom::frustum::{frustum_all_planes, frustum_from_matrix, frustum_overlaps_sphere};
//!
//! // Keeps a bounding sphere if it may be visible. Its centre and radius
//! // use world coordinates, matching the input of `clip_from_world`.
//! fn visible(clip_from_world: mat4x4f, centre: vec3f, radius: f32) -> bool {
//!     let frustum = frustum_from_matrix(clip_from_world);
//!     return frustum_overlaps_sphere(frustum, centre, radius, frustum_all_planes);
//! }
//! ```
//!
//! The plane tests reject an object only when it lies wholly
//! on the negative side of a selected boundary plane. Objects near edges or
//! corners can pass even when they share no point with the frustum.
//!
//! A large box beside a corner of the frustum often passes every plane test.
//! To reject it too, compute [`frustum_bounds`] once per frustum and also
//! require the box to overlap those bounds. For a rotated or otherwise
//! transformed box, [`frustum_overlaps_oriented_box`] tests the box in
//! its own orientation, which rejects more than testing its axis-aligned
//! bounds.
//! For a finite frustum, follow that test with
//! [`frustum_corners_overlap_oriented_box`] to check the box faces too.
//! Use [`frustum_overlaps_oriented_box_sat`] on its own when you also
//! need to reject boxes that miss the frustum along an edge.
//!
//! The bounds test can only reject boxes that cross a frustum plane, so run
//! it only when [`frustum_classify_box`] returns a nonzero mask. It pays
//! off mostly for boxes that are large compared with the frustum, or for thin
//! frustums such as the depth slices of clustered lighting.
//!
//! ```wesl
//! import nibe_gpu::geom::box::{Box_3d_f32, box_overlaps_3d_f32};
//! import nibe_gpu::geom::frustum::{Frustum, frustum_all_planes, frustum_overlaps_box};
//!
//! // Keeps `box` if it may be visible. Compute `bounds` once per frustum
//! // with `frustum_bounds`.
//! fn box_visible(frustum: Frustum, bounds: Box_3d_f32, box: Box_3d_f32) -> bool {
//!     return frustum_overlaps_box(frustum, box, frustum_all_planes) && box_overlaps_3d_f32(bounds, box);
//! }
//! ```
//!
//! A plane mask chooses which boundaries to test. Bit `i` selects `planes[i]`;
//! [`frustum_all_planes`] selects all six, and `frustum_all_planes & ~0x20u`
//! skips the far plane of a standard-depth projection. For nested objects,
//! such as a [bounding volume hierarchy](https://en.wikipedia.org/wiki/Bounding_volume_hierarchy),
//! classify the parent first with [`frustum_classify_sphere`] or
//! [`frustum_classify_box`]. Reject its children if the result is
//! [`frustum_outside`]; otherwise, reuse the returned mask for them. Boundaries
//! that the parent does not cross need no further tests for its children.
//!
//! ```wesl
//! import nibe_gpu::geom::box::Box_3d_f32;
//! import nibe_gpu::geom::frustum::{Frustum, frustum_all_planes, frustum_classify_box, frustum_outside, frustum_overlaps_box};
//!
//! // Tests a child box using its parent's result. `child` must be fully
//! // contained in `node`.
//! fn child_visible(frustum: Frustum, node: Box_3d_f32, child: Box_3d_f32) -> bool {
//!     let node_mask = frustum_classify_box(frustum, node, frustum_all_planes);
//!     if (node_mask == frustum_outside) {
//!         return false;
//!     }
//!     // The child only needs tests against planes the parent crosses.
//!     return frustum_overlaps_box(frustum, child, node_mask);
//! }
//! ```
//!
//! Starting with all six planes, a classification of `0` means the object and
//! all its contained children are inside the frustum. No further plane tests
//! are needed.

// Provenance: original Nibe implementation of Gribb–Hartmann plane
// extraction, using WebGPU's clip-space depth range from 0 to `w`.
import nibe_gpu::geom::box::{Box_3d_f32, box_is_empty_3d_f32};
import nibe_gpu::geom::plane::{Plane, plane_normalize, plane_signed_distance, plane_to_local};

/// A camera's visible region, bounded by six planes whose normals point
/// into the region. A point is inside the frustum when all six signed
/// distances are zero or more; this includes points on its boundary.
///
/// [`frustum_from_matrix`] returns the planes in this order:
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
public struct Frustum {
    /// Boundary planes whose normals point toward the visible region.
    planes: array<Plane, 6>,
}

/// Selects every frustum plane: the six lowest bits are set (`0x3fu`).
public const frustum_all_planes = 0x3fu;

/// Rejection result from [`frustum_classify_sphere`] and
/// [`frustum_classify_box`]: `0xffffffffu`. This is distinct from every
/// mask of crossed planes; check for it before reusing a result as a mask.
public const frustum_outside = 0xffffffffu;

/// Returns the six inward-facing boundary planes of a camera's visible
/// region. See [`Frustum`] for the plane order.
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
/// [`plane_normalize`](nibe_gpu::geom::plane::plane_normalize),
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
/// error of about `far / near` times 2^-24, about 0.4% at a ratio of
/// 2^16. Reversed-depth matrices do not have this loss.
@must_use public fn frustum_from_matrix(clip_from_world: mat4x4f) -> Frustum {
    // Convert clip bounds into plane equations using matrix rows. For example,
    // `x >= -w` becomes `dot(row_w + row_x, vec4f(point, 1.0)) >= 0`.
    let rows = transpose(clip_from_world);
    let x = rows[0];
    let y = rows[1];
    let z = rows[2];
    let w = rows[3];
    return Frustum(
            array<Plane, 6>(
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
fn plane_from_vec4(v: vec4f) -> Plane {
    return plane_normalize(Plane(v.xyz, v.w));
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
/// returned by [`frustum_from_matrix`]. The one exception is a plane with
/// a zero normal and a positive offset, such as the plane at infinity from
/// [`perspective_matrix_infinite_reversed`](nibe_gpu::transforms::projection::perspective_matrix_infinite_reversed),
/// which never rejects a sphere.
@must_use
public fn frustum_overlaps_sphere(frustum: Frustum, centre: vec3f, radius: f32, mask: u32) -> bool {
    return !any_plane_below(point_distances(frustum, centre), -radius, mask);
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
@must_use public fn frustum_overlaps_box(frustum: Frustum, box: Box_3d_f32, mask: u32) -> bool {
    // An empty box is rejected whatever its corners give: the empty-box
    // sentinel uses extreme `f32` coordinates, so its distances can overflow.
    let outside = planes_below(farthest_distances(frustum, box), 0.0) & mask;
    return !box_is_empty_3d_f32(box) & (outside == 0u);
}

// One value for each of a frustum's planes, in order: planes 0 to 3 in
// `sides` and planes 4 and 5 in `ends`.
struct PlaneDistances {
    sides: vec4f,
    ends: vec2f,
}

// The helpers below name each plane instead of looping over them. In most
// scenes, looping over a copy of the planes made these tests take two to four
// times as long on an Apple M1 Max.

// Returns the signed distance of `point` from each plane.
fn point_distances(frustum: Frustum, point: vec3f) -> PlaneDistances {
    return PlaneDistances(
            vec4f(
                plane_signed_distance(frustum.planes[0], point),
                plane_signed_distance(frustum.planes[1], point),
                plane_signed_distance(frustum.planes[2], point),
                plane_signed_distance(frustum.planes[3], point),
            ),
            vec2f(
                plane_signed_distance(frustum.planes[4], point),
                plane_signed_distance(frustum.planes[5], point),
            ),
        );
}

// Returns the signed distance from each plane of the box corner farthest
// inside it. If that corner is outside, the whole box is outside.
fn farthest_distances(frustum: Frustum, box: Box_3d_f32) -> PlaneDistances {
    return PlaneDistances(
            vec4f(
                farthest_distance(frustum.planes[0], box),
                farthest_distance(frustum.planes[1], box),
                farthest_distance(frustum.planes[2], box),
                farthest_distance(frustum.planes[3], box),
            ),
            vec2f(
                farthest_distance(frustum.planes[4], box),
                farthest_distance(frustum.planes[5], box),
            ),
        );
}

fn farthest_distance(plane: Plane, box: Box_3d_f32) -> f32 {
    return plane_signed_distance(plane, select(box.low, box.high, plane.normal > vec3f(0.0)));
}

// Returns the signed distance from each plane of the box corner farthest
// outside it. If that corner is inside, the whole box is inside.
fn nearest_distances(frustum: Frustum, box: Box_3d_f32) -> PlaneDistances {
    return PlaneDistances(
            vec4f(
                nearest_distance(frustum.planes[0], box),
                nearest_distance(frustum.planes[1], box),
                nearest_distance(frustum.planes[2], box),
                nearest_distance(frustum.planes[3], box),
            ),
            vec2f(
                nearest_distance(frustum.planes[4], box),
                nearest_distance(frustum.planes[5], box),
            ),
        );
}

fn nearest_distance(plane: Plane, box: Box_3d_f32) -> f32 {
    return plane_signed_distance(plane, select(box.high, box.low, plane.normal > vec3f(0.0)));
}

// Returns `frustum` in the coordinates that `linear * p + translation` maps
// from. An oriented box is axis-aligned there.
fn frustum_to_local(frustum: Frustum, linear: mat3x3f, translation: vec3f) -> Frustum {
    return Frustum(
            array<Plane, 6>(
                plane_to_local(frustum.planes[0], linear, translation),
                plane_to_local(frustum.planes[1], linear, translation),
                plane_to_local(frustum.planes[2], linear, translation),
                plane_to_local(frustum.planes[3], linear, translation),
                plane_to_local(frustum.planes[4], linear, translation),
                plane_to_local(frustum.planes[5], linear, translation),
            ),
        );
}

// Returns a mask with bit `i` set where the distance for plane `i` is less
// than `limit`.
fn planes_below(distances: PlaneDistances, limit: f32) -> u32 {
    let sides = select(vec4u(0u), vec4u(1u, 2u, 4u, 8u), distances.sides < vec4f(limit));
    let ends = select(vec2u(0u), vec2u(16u, 32u), distances.ends < vec2f(limit));
    return sides.x | sides.y | sides.z | sides.w | ends.x | ends.y;
}

// Returns whether the distance for any plane selected by `mask` is less than
// `limit`. Same answer as `(planes_below(distances, limit) & mask) != 0u`. In
// a culling pass on an Apple M1 Max, the sphere test was faster with this form.
fn any_plane_below(distances: PlaneDistances, limit: f32, mask: u32) -> bool {
    let sides = (vec4u(mask) & vec4u(1u, 2u, 4u, 8u)) != vec4u(0u);
    let ends = (vec2u(mask) & vec2u(16u, 32u)) != vec2u(0u);
    return any((distances.sides < vec4f(limit)) & sides)
        | any((distances.ends < vec2f(limit)) & ends);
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
/// As with [`frustum_overlaps_sphere`], this conservative test can keep
/// spheres outside the frustum near its edges and corners, and a sphere within
/// rounding of touching a plane may be classified either way. `radius` must be
/// nonnegative, and selected planes must have unit normals. As for
/// `frustum_overlaps_sphere`, a plane with a zero normal and a positive
/// offset is also allowed: it never rejects a sphere, and it leaves its bit
/// clear unless `radius` exceeds the offset.
@must_use
public fn frustum_classify_sphere(frustum: Frustum, centre: vec3f, radius: f32, mask: u32) -> u32 {
    let distances = point_distances(frustum, centre);
    let outside = planes_below(distances, -radius) & mask;
    let crossed = planes_below(distances, radius) & mask;
    return select(crossed, frustum_outside, outside != 0u);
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
/// As with [`frustum_overlaps_box`], touching a plane from outside counts
/// as crossing it, and this conservative test can keep boxes outside the
/// frustum near its edges and corners. A box within rounding of touching a
/// plane may be classified either way. Plane normals need not have unit length.
@must_use public fn frustum_classify_box(frustum: Frustum, box: Box_3d_f32, mask: u32) -> u32 {
    // The farthest inward corner determines rejection; the farthest outward
    // corner determines whether the box extends across a plane. An empty box is
    // rejected whatever its corners give, as in `frustum_overlaps_box`.
    let outside = planes_below(farthest_distances(frustum, box), 0.0) & mask;
    let crossed = planes_below(nearest_distances(frustum, box), 0.0) & mask;
    return select(crossed, frustum_outside, box_is_empty_3d_f32(box) | (outside != 0u));
}

/// Returns the eight corners of `frustum`, where three of its planes meet.
///
/// The bits of a corner's index choose one plane from each pair:
///
/// - Bit 0 chooses `planes[1]` (right) when set, or `planes[0]` (left).
/// - Bit 1 chooses `planes[3]` (top) when set, or `planes[2]` (bottom).
/// - Bit 2 chooses `planes[5]` (depth 1) when set, or `planes[4]` (depth 0).
///
/// For a standard-depth frustum from [`frustum_from_matrix`], corner 0 is
/// the near bottom-left corner and corner 7 the far top-right corner.
///
/// Each corner must be a single finite point: the normals of the three planes
/// meeting there must not lie in a common plane. A zero normal breaks this, so
/// a frustum with a boundary at infinity, such as one built from
/// [`perspective_matrix_infinite_reversed`](nibe_gpu::transforms::projection::perspective_matrix_infinite_reversed),
/// has no corners. Plane normals need not have unit length.
///
/// Corners lose accuracy at very wide fields of view, where the side planes
/// become nearly parallel to the near and far planes. For a narrow view, errors
/// are small compared with the corner's distance but can be noticeable compared
/// with the frustum's width: about 0.01% of its half-height at 0.1°. Errors also
/// grow with the camera's distance from the origin: at 10,000 units, a corner can
/// be off by a few thousandths of a unit, about 2% of a near distance of 0.1.
@must_use public fn frustum_corners(frustum: Frustum) -> array<vec3f, 8> {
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
fn plane_rescale(plane: Plane) -> Plane {
    let n = abs(plane.normal);
    let exponent = frexp(max(max(n.x, n.y), n.z)).exp;
    return Plane(ldexp(plane.normal, vec3i(-exponent)), ldexp(plane.offset, -exponent));
}

// Returns the point on all three planes, by Cramer's rule. The normals must
// not lie in a common plane.
fn planes_meet(plane_a: Plane, plane_b: Plane, plane_c: Plane) -> vec3f {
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
/// [`box_overlaps_3d_f32(bounds, box)`](nibe_gpu::geom::box::box_overlaps_3d_f32)
/// from `nibe_gpu::geom::box` rejects such a box when all eight frustum corners lie
/// beyond one of its faces. Compute the bounds once per frustum; see the
/// module introduction for an example. A box near an edge of the frustum can
/// still pass both tests while missing it.
///
/// The bounds come from all six planes, whatever mask the plane tests use. A
/// box beyond a plane that the mask leaves out, such as the far plane, can
/// therefore still be rejected by the bounds test.
///
/// Requires corners as described for [`frustum_corners`]. Rounding can
/// place a computed corner slightly inside the true frustum, so a box within
/// rounding of touching the frustum near a corner may be rejected. To keep
/// such boxes, widen the result with
/// [`box_pad_3d`](nibe_gpu::geom::box::box_pad_3d).
@must_use public fn frustum_bounds(frustum: Frustum) -> Box_3d_f32 {
    var corners = frustum_corners(frustum);
    var low = corners[0];
    var high = corners[0];
    for(var i = 1u; i < 8u; i++) {
        low = min(low, corners[i]);
        high = max(high, corners[i]);
    }
    return Box_3d_f32(low, high);
}

/// Returns whether an oriented box may overlap the selected part of
/// `frustum`. Returns `false` for an empty `box` or a box wholly outside any
/// selected plane.
///
/// The oriented box holds the points `linear * p + translation` for the
/// points `p` of `box`, as with
/// [`box_transform_3d`](nibe_gpu::geom::box::box_transform_3d) in
/// `nibe_gpu::geom::box`. `linear` rotates, scales, shears or mirrors the box,
/// and `translation` then moves it. For a box with centre `c`, half extents
/// `h` along its own axes, and those axes as the columns of a rotation matrix
/// `r`, pass
/// [`box_from_centre_half_extents_3d(vec3f(0.0), h)`](nibe_gpu::geom::box::box_from_centre_half_extents_3d),
/// `r` and `c`.
/// `linear` need not be invertible; a singular matrix flattens the box.
///
/// This rejects more boxes than testing the axis-aligned bounds from
/// `box_transform_3d`: a tilted box can lie beyond a plane that its bounds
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
/// bounds of `box` no larger than 2^40 in magnitude, so
/// that products of three of them stay finite.
@must_use
public fn frustum_overlaps_oriented_box(
    frustum: Frustum,
    box: Box_3d_f32,
    linear: mat3x3f,
    translation: vec3f,
    mask: u32,
) -> bool {
    return frustum_overlaps_box(frustum_to_local(frustum, linear, translation), box, mask);
}

/// Returns a mask of planes crossed by an oriented box, or [`frustum_outside`]
/// if `box` is empty or the oriented box is wholly outside a selected plane.
///
/// The oriented box holds the points `linear * p + translation` for the
/// points `p` of `box`; see [`frustum_overlaps_oriented_box`].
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
/// As with `frustum_overlaps_oriented_box`, touching a plane from outside
/// counts as crossing it, and this conservative test can keep boxes outside
/// the frustum near its edges and corners. A box within rounding of touching a
/// plane may be classified either way. Plane normals need not have unit
/// length, and the same magnitude limit applies.
@must_use
public fn frustum_classify_oriented_box(
    frustum: Frustum,
    box: Box_3d_f32,
    linear: mat3x3f,
    translation: vec3f,
    mask: u32,
) -> u32 {
    return frustum_classify_box(frustum_to_local(frustum, linear, translation), box, mask);
}

// Project both shapes relative to the box origin. Pull the axis back to
// local coordinates to find the two extreme box corners without an inverse.
fn axis_separates(
    axis: vec3f,
    corners: array<vec3f, 8>,
    box: Box_3d_f32,
    linear: mat3x3f,
    translation: vec3f,
) -> bool {
    // A subnormal maximum can require a power above ldexp's limit.
    const min_normal = 1.1754943508222875e-38;
    if all(abs(axis) < vec3f(min_normal)) {
        return false;
    }
    // Keep products in range even when two long edges give a large axis.
    let direction = plane_rescale(Plane(axis, 0.0)).normal;
    let local = transpose(linear) * direction;
    let positive = local > vec3f(0.0);
    let low = dot(local, select(box.high, box.low, positive));
    let high = dot(local, select(box.low, box.high, positive));

    var points = corners;
    var below = true;
    var above = true;
    for(var i = 0u; i < 8u; i++) {
        let p = dot(direction, points[i] - translation);
        below = below && p < low;
        above = above && p > high;
        if !below && !above {
            return false;
        }
    }
    return true;
}

/// Returns whether the frustum and oriented box overlap along each box
/// face normal. Returns `false` for an empty box or if all eight corners
/// lie strictly beyond a single box face. Touching counts as overlap.
///
/// Pass the finite points from [`frustum_corners`], reusable across boxes.
/// Run this after [`frustum_overlaps_oriented_box`] to reject more boxes.
/// The two tests together can still miss a gap between edges.
/// Use [`frustum_overlaps_oriented_box_sat`] for the complete test.
///
/// The box consists of `linear * p + translation` for local points `p` in
/// `box`. Shear, reflection, singular transforms and zero extents are
/// allowed. Pairs of columns supply the face normals by cross product.
/// The test skips normals with every component smaller than 2^-126 in
/// magnitude. If no normal remains, any nonempty box passes.
///
/// Entries of `linear` and nonempty box bounds must have magnitude at most
/// 2^40. Corner error and projection rounding can change the result near
/// contact, especially for nearly parallel columns or large translations.
/// Rounding can produce a nonzero normal even for parallel columns.
@must_use
public fn frustum_corners_overlap_oriented_box(
    corners: array<vec3f, 8>,
    box: Box_3d_f32,
    linear: mat3x3f,
    translation: vec3f,
) -> bool {
    if box_is_empty_3d_f32(box) {
        return false;
    }
    for(var i = 0u; i < 3u; i++) {
        let normal = cross(linear[i], linear[(i + 1u) % 3u]);
        if axis_separates(normal, corners, box, linear, translation) {
            return false;
        }
    }
    return true;
}

/// Returns whether the frustum and oriented box share a point, including
/// contact at a face, edge or corner. An empty box returns `false`.
///
/// Uses the complete separating-axis test. It first tests all six planes
/// with [`frustum_overlaps_oriented_box`], then the box face normals with
/// [`frustum_corners_overlap_oriented_box`], then axes perpendicular to
/// an edge of each shape. As for the box normals, the test skips cross
/// products whose components are all smaller than 2^-126 in magnitude.
///
/// The box consists of `linear * p + translation` for local points `p` in
/// `box`. Reflections, shears, singular transforms and zero extents are
/// allowed, including boxes reduced to a plane figure, segment or point.
///
/// Requires a bounded convex frustum with six faces and eight distinct
/// finite corners in [`frustum_corners`] order. Its computed corners and
/// edge vectors must fit the library's input range. The magnitude limits
/// of both tests above apply. Corner and projection errors can change
/// the result near contact. Rounding can produce a nonzero axis for
/// parallel edges. A skipped or inaccurately computed axis can hide a
/// gap, especially for nearly parallel edges.
@must_use
public fn frustum_overlaps_oriented_box_sat(
    frustum: Frustum,
    box: Box_3d_f32,
    linear: mat3x3f,
    translation: vec3f,
) -> bool {
    if !frustum_overlaps_oriented_box(frustum, box, linear, translation, frustum_all_planes) {
        return false;
    }
    var corners = frustum_corners(frustum);
    if !frustum_corners_overlap_oriented_box(corners, box, linear, translation) {
        return false;
    }

    // Each of the twelve edges joins indices differing in one bit.
    // Use the columns directly so a short box extent cannot shrink an axis.
    for(var bit = 1u; bit <= 4u; bit <<= 1u) {
        for(var i = 0u; i < 8u; i++) {
            if (i & bit) == 0u {
                let edge = corners[i | bit] - corners[i];
                for(var j = 0u; j < 3u; j++) {
                    if axis_separates(cross(edge, linear[j]), corners, box, linear, translation) {
                        return false;
                    }
                }
            }
        }
    }
    return true;
}
