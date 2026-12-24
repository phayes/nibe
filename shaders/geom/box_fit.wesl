// Generated from src/shaders/geom/box_fit.wesl.j2. Do not edit.
//! Fit a small rotated box, or
//! [oriented bounding box](https://en.wikipedia.org/wiki/Minimum_bounding_box),
//! around a set of points in 2D or 3D. A box that can turn often fits much more
//! tightly than an axis-aligned one, so visibility and collision tests reject
//! more.
//!
//! ### Fitting a box
//!
//! Loop over the points three times to choose the box's orientation, then once
//! more to measure the box. Only a few extreme points are kept between loops, so
//! the set can have any size.
//!
//! ```wesl
//! import nibe_gpu::geom::box::{box_empty_3d_f32, box_expand_3d_f32};
//! import nibe_gpu::geom::box_fit::{
//!     box_frame_identity_3d, box_frame_local_3d, box_frame_pad_3d,
//!     extreme_points_init_3d, extreme_points_push_3d, min_volume_frame,
//! };
//!
//! // Choose the orientation. Each pass usually improves on the one before.
//! var frame = box_frame_identity_3d();
//! for (var pass_index = 0u; pass_index < 3u; pass_index++) {
//!     var extremes = extreme_points_init_3d(frame);
//!     for (var i = 0u; i < count; i++) {
//!         extreme_points_push_3d(&extremes, points[i]);
//!     }
//!     frame = min_volume_frame(&extremes);
//! }
//!
//! // Measure the box in that orientation, then pad it against rounding.
//! var box = box_empty_3d_f32();
//! for (var i = 0u; i < count; i++) {
//!     box = box_expand_3d_f32(box, box_frame_local_3d(frame, points[i]));
//! }
//! box = box_frame_pad_3d(box);
//! ```
//!
//! The fitted box holds the points `frame.linear * p + frame.translation` for
//! the points `p` of `box`. Pass `box`, `frame.linear` and `frame.translation`
//! to functions that take an oriented box, such as
//! [`frustum_overlaps_oriented_box`](nibe_gpu::geom::frustum::frustum_overlaps_oriented_box).
//!
//! ### Choosing what to minimize
//!
//! In 3D, use [`min_volume_frame`] or [`min_surface_area_frame`]. A smaller
//! surface area is usually better for ray tests and culling, because the chance
//! that a random line hits a box is proportional to its surface area. In 2D, use
//! [`min_area_frame`] or [`min_perimeter_frame`].
//!
//! ### How tight the box is
//!
//! The padded box always holds every point, but it is approximate: usually close
//! to the smallest possible box, not equal to it. Points that fill a box and
//! include its corners recover that box, up to rounding and padding.
//!
//! This table compares fitted boxes, before padding, with the best ones found by a
//! much slower search. It covers 216 sets of 4 to 40 points in 3D and 96 sets of 3
//! to 40 points in 2D, including boxes, random clouds, spheres, cylinders, flat
//! sets and needles. They come from random seeds 1, 2 and 3 of
//! `misc/tools/references/geom/box_fit_sweep.py`, run on an Apple M1 Max with
//! Metal. These are measurements, not guarantees.
//!
//! | Measure | Average excess, 2 passes | Worst, 2 passes | Average excess, 3 passes | Worst, 3 passes |
//! | --- | --- | --- | --- | --- |
//! | Volume | 0.6% | 18% | 0.3% | 5.1% |
//! | Surface area | 0.3% | 8.5% | 0.3% | 6.1% |
//! | Area (2D) | 1.0% | 21% | 0.2% | 2.5% |
//! | Perimeter (2D) | 0.1% | 1.6% | 0.1% | 0.9% |
//!
//! With three passes, boxes around 18 larger shapes of 4096 points were at most
//! 3.8% larger than the box along the shape's own axes.
//!
//! The third pass matters most for flat sets and long, thin ones. One pass is
//! enough for a box given by its corners.
//!
//! A fitted box can be slightly larger than the axis-aligned box. The largest
//! difference with three passes was 0.7%, in 2D. If that matters, measure both and
//! keep the smaller one.
//!
//! ### Splitting the work
//!
//! Points can be divided into groups, such as one per invocation:
//!
//! - Give every group the same starting frame, then combine the groups' extreme
//!   points with [`extreme_points_merge`].
//! - Choose the new frame once and share it. Merging in a different order can
//!   keep different points, and so give a different frame. Boxes measured in
//!   different frames cannot be combined.
//! - Combine the boxes with [`box_union`](nibe_gpu::geom::box::box_union), then pad
//!   the result once.
//!
//! [`ExtremePoints_3d`] takes 896 bytes. Storing one for each of 64 invocations
//! needs 56 KiB, more than three times WebGPU's default limit for workgroup
//! storage.

// Provenance: original Nibe code.
//
// The smallest box around a point set has sides that touch edges of the set's
// convex hull. With one axis held fixed, this makes the best turn about it a
// rectangle problem in the plane: one side of the best rectangle lies along an
// edge of the projected hull. That holds for all four measures used here. In 3D,
// the search turns about each axis in turn until no turn helps. It can stop at a
// box that only a turn about a slanted axis would improve, so it starts from
// several orientations.
//
// Only extreme points take part. In the space of a frame, which scales the
// previous box to a cube, they are the farthest points along evenly spread
// directions. Every corner of a box is the farthest point along at least one of
// them, whatever the box's rotation.
import nibe_gpu::geom::box::{Box_2d_f32, Box_3d_f32, box_is_empty_2d_f32, box_is_empty_3d_f32};
import nibe_gpu::math::vector::{normalize_or_vec2f, normalize_or_vec3f};
import nibe_gpu::transforms::frame::frame_from_tangent;
import nibe_gpu::transforms::quaternion::quat_to_mat3;

// Extents below this fraction of the set's size count as this size. A flat set
// then still gets a tight outline, although every box around it has no volume.
const min_extent = 9.5367431640625e-7;

// Turns tried from each starting orientation. Most searches stop sooner.
const max_turns = 24u;

// A turn must shrink the measure by this factor, so rounding cannot keep the
// search going.
const required_shrink = 0.999999;

// Rotations spread evenly over the distinct orientations of a cube. Every
// orientation is within about 30 degrees of one of them. Not quite unit length.
const start_count = 16u;
const start_rotations = array<vec4f, start_count>(
        vec4f(0.0, 0.0, 0.0, 1.0),
        vec4f(0.349, -0.148, -0.364, 0.851),
        vec4f(-0.012, -0.696, 0.486, 0.528),
        vec4f(0.358, 0.170, 0.916, 0.061),
        vec4f(0.150, 0.882, 0.154, 0.419),
        vec4f(-0.910, -0.016, -0.110, 0.398),
        vec4f(-0.657, -0.271, -0.643, 0.286),
        vec4f(0.022, -0.580, -0.355, 0.733),
        vec4f(0.756, 0.294, 0.585, 0.022),
        vec4f(-0.401, -0.321, -0.201, 0.834),
        vec4f(0.268, -0.659, 0.522, 0.470),
        vec4f(0.604, -0.518, 0.559, 0.232),
        vec4f(-0.513, -0.248, -0.812, 0.126),
        vec4f(-0.479, 0.708, -0.436, 0.282),
        vec4f(0.399, 0.374, -0.701, 0.458),
        vec4f(0.607, 0.438, 0.608, 0.263),
    );

/// The orientation and position of a fitted box.
///
/// Start from [`box_frame_identity`]. The functions that choose an orientation
/// return a better frame.
///
/// A point `p` in the box's own coordinates is at `linear * p + translation`.
/// @family BoxFrame
/// @variant dim=2d
public struct BoxFrame_2d {
    /// A rotation matrix. Its columns are the directions of the box's axes.
    linear: mat2x2f,

    /// A point near the centre of the box. It becomes the origin of the box's
    /// coordinates, which keeps rounding small for points far from zero.
    translation: vec2f,

    /// Approximate half-extents of the box along its axes, all above zero.
    /// These only guide the next pass. Measure the box itself with
    /// [`box_frame_local`].
    scale: vec2f,
}

/// Points of a set that lie farthest out in 16 directions.
///
/// Create one with [`extreme_points_init`], then add points with
/// [`extreme_points_push`].
/// @family ExtremePoints
/// @variant dim=2d
public struct ExtremePoints_2d {
    /// The frame given to [`extreme_points_init`].
    frame: BoxFrame_2d,

    /// Zero until a point is added, then one. While it is zero, `points` has no
    /// meaning.
    has_points: u32,

    /// The extreme points, in coordinates of `frame` divided by its `scale`. A
    /// point can appear several times.
    points: array<vec2f, 16>,
}

/// Returns a frame aligned with the coordinate axes, with its origin at zero.
/// Use it for the first pass over the points.
///
/// @family box_frame_identity
/// @variant dim=2d
@must_use public fn box_frame_identity_2d() -> BoxFrame_2d {
    let linear = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );

    return BoxFrame_2d(linear, vec2f(0.0), vec2f(1.0));
}

/// Returns `point` in the coordinates of `frame`.
///
/// Expand a [`Box_2d_f32`](nibe_gpu::geom::box::Box_2d_f32) with the
/// result for every point to measure the fitted box, then pad it with
/// [`box_frame_pad_2d`].
///
/// @family box_frame_local
/// @variant dim=2d
@must_use public fn box_frame_local_2d(frame: BoxFrame_2d, point: vec2f) -> vec2f {
    // Vector times matrix multiplies by the transpose, the inverse rotation.
    return (point - frame.translation) * frame.linear;
}

/// Returns `box` enlarged just enough to cover the rounding in
/// [`box_frame_local`], so that the fitted box really holds every point.
///
/// `box` must be measured with `box_frame_local`, in a frame returned by one of
/// this module's functions. Pad once, after adding every point.
///
/// Every side moves out by 2^-17 of the distance from the frame's origin to the
/// farthest corner of `box`. An empty box is returned unchanged.
///
/// The padding covers the box as described by the exact values of `linear` and
/// `translation`. It does not cover rounding in later calculations. For example,
/// computing a corner's position rounds it to `f32`, which matters most when
/// `translation` is large.
///
/// Known issue: with fast math enabled (the default on Metal through wgpu), the
/// compiler may rewrite `box_frame_local` to rotate the point and the translation
/// separately. Its rounding error would then grow with the distance from zero, and
/// could exceed the padding for a small box far away. This is inferred from the
/// arithmetic and has not been observed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family box_frame_pad
/// @variant dim=2d
@must_use public fn box_frame_pad_2d(box: Box_2d_f32) -> Box_2d_f32 {
    if box_is_empty_2d_f32(box) {
        return box;
    }
    // The box is defined by the exact inverse of `linear`, but `box_frame_local`
    // uses the transpose. With e = 2^-23 and d the distance from the origin, the
    // error in one coordinate has two parts. WGSL lets a sum or product round
    // either way, by up to e. It allows errors of 2e for `inverseSqrt` and 2.5e
    // for division.
    //
    // - Measuring the point: 4e * d, for the subtraction, products and sums.
    // - The matrix: if a column's length is off by k, the transpose and inverse
    //   differ by 2k along it. Three squares and their sums cost 1.5e in a length,
    //   `sqrt` 4.5e and division 2.5e, so `normalize` is off by up to 8.5e. In 3D,
    //   `frame_from_tangent` then builds the second column from two cross products,
    //   off by up to 15.2e, and the third from both, off by up to 25.8e. A cross
    //   product also tilts a column by up to 2.2e. Together: 52e * d.
    //
    // Moving the sides rounds by another e * d. That makes 57e * d in all, within
    // the margin of 64e * d. In 2D, both columns have the error of `normalize`.
    let margin = length(max(abs(box.low), abs(box.high))) * 7.62939453125e-6;
    return Box_2d_f32(box.low - margin, box.high + margin);
}

/// Returns a collection with no points, for use with [`extreme_points_push`].
///
/// `frame` chooses the directions to search. Use [`box_frame_identity`] for
/// the first pass, then the frame that the previous pass returned.
///
/// @family extreme_points_init
/// @variant dim=2d
@must_use public fn extreme_points_init_2d(frame: BoxFrame_2d) -> ExtremePoints_2d {
    return ExtremePoints_2d(frame, 0u, array<vec2f, 16>());
}

// Replaces each extreme point that `q` lies beyond. `q` is in the scaled
// coordinates of the frame. Comparing differences keeps far-off sets accurate.
fn keep_extremes_2d(extremes: ptr<function, ExtremePoints_2d>, q: vec2f) {
    let first = (*extremes).has_points == 0u;
    var offset = vec2f(0.0);

    // Farthest along (1, 0), then the opposite way.
    offset = q - (*extremes).points[0];
    (*extremes).points[0] = select((*extremes).points[0], q, first || offset.x > 0.0);
    offset = q - (*extremes).points[1];
    (*extremes).points[1] = select((*extremes).points[1], q, first || offset.x < 0.0);

    // Farthest along (0, 1), then the opposite way.
    offset = q - (*extremes).points[2];
    (*extremes).points[2] = select((*extremes).points[2], q, first || offset.y > 0.0);
    offset = q - (*extremes).points[3];
    (*extremes).points[3] = select((*extremes).points[3], q, first || offset.y < 0.0);

    // Farthest along (1, 1), then the opposite way.
    offset = q - (*extremes).points[4];
    (*extremes).points[4] = select((*extremes).points[4], q, first || offset.x + offset.y > 0.0);
    offset = q - (*extremes).points[5];
    (*extremes).points[5] = select((*extremes).points[5], q, first || offset.x + offset.y < 0.0);

    // Farthest along (1, -1), then the opposite way.
    offset = q - (*extremes).points[6];
    (*extremes).points[6] = select((*extremes).points[6], q, first || offset.x - offset.y > 0.0);
    offset = q - (*extremes).points[7];
    (*extremes).points[7] = select((*extremes).points[7], q, first || offset.x - offset.y < 0.0);

    // Farthest along (1, 0.41421356), then the opposite way.
    offset = q - (*extremes).points[8];
    (*extremes).points[8] = select(
            (*extremes).points[8],
            q,
            first || offset.x + 0.41421356 * offset.y > 0.0,
        );
    offset = q - (*extremes).points[9];
    (*extremes).points[9] = select(
            (*extremes).points[9],
            q,
            first || offset.x + 0.41421356 * offset.y < 0.0,
        );

    // Farthest along (1, -0.41421356), then the opposite way.
    offset = q - (*extremes).points[10];
    (*extremes).points[10] = select(
            (*extremes).points[10],
            q,
            first || offset.x - 0.41421356 * offset.y > 0.0,
        );
    offset = q - (*extremes).points[11];
    (*extremes).points[11] = select(
            (*extremes).points[11],
            q,
            first || offset.x - 0.41421356 * offset.y < 0.0,
        );

    // Farthest along (0.41421356, 1), then the opposite way.
    offset = q - (*extremes).points[12];
    (*extremes).points[12] = select(
            (*extremes).points[12],
            q,
            first || 0.41421356 * offset.x + offset.y > 0.0,
        );
    offset = q - (*extremes).points[13];
    (*extremes).points[13] = select(
            (*extremes).points[13],
            q,
            first || 0.41421356 * offset.x + offset.y < 0.0,
        );

    // Farthest along (-0.41421356, 1), then the opposite way.
    offset = q - (*extremes).points[14];
    (*extremes).points[14] = select(
            (*extremes).points[14],
            q,
            first || -0.41421356 * offset.x + offset.y > 0.0,
        );
    offset = q - (*extremes).points[15];
    (*extremes).points[15] = select(
            (*extremes).points[15],
            q,
            first || -0.41421356 * offset.x + offset.y < 0.0,
        );

    (*extremes).has_points = 1u;
}

/// Adds `point` to `extremes`.
///
/// `extremes` must come from [`extreme_points_init`]. When several points are
/// equally far out, the first one added is kept, so a different order can give a
/// slightly different box.
///
/// @family extreme_points_push
/// @variant dim=2d
public fn extreme_points_push_2d(extremes: ptr<function, ExtremePoints_2d>, point: vec2f) {
    let q = box_frame_local_2d((*extremes).frame, point) / (*extremes).frame.scale;
    keep_extremes_2d(extremes, q);
}

/// Returns the extreme points of the sets behind `a` and `b` together.
///
/// Both must have been created with the same frame. If one has no points, the
/// result equals the other.
///
/// @family extreme_points_merge
/// @variant dim=2d
@must_use
public fn extreme_points_merge_2d(a: ExtremePoints_2d, b: ExtremePoints_2d) -> ExtremePoints_2d {
    if a.has_points == 0u {
        return b;
    }
    var merged = a;
    if b.has_points != 0u {
        var others = b.points;
        for(var i = 0u; i < 16u; i++) {
            keep_extremes_2d(&merged, others[i]);
        }
    }
    return merged;
}

/// The orientation and position of a fitted box.
///
/// Start from [`box_frame_identity`]. The functions that choose an orientation
/// return a better frame.
///
/// A point `p` in the box's own coordinates is at `linear * p + translation`.
/// @family BoxFrame
/// @variant dim=3d
public struct BoxFrame_3d {
    /// A rotation matrix. Its columns are the directions of the box's axes.
    linear: mat3x3f,

    /// A point near the centre of the box. It becomes the origin of the box's
    /// coordinates, which keeps rounding small for points far from zero.
    translation: vec3f,

    /// Approximate half-extents of the box along its axes, all above zero.
    /// These only guide the next pass. Measure the box itself with
    /// [`box_frame_local`].
    scale: vec3f,
}

/// Points of a set that lie farthest out in 50 directions.
///
/// Create one with [`extreme_points_init`], then add points with
/// [`extreme_points_push`].
/// @family ExtremePoints
/// @variant dim=3d
public struct ExtremePoints_3d {
    /// The frame given to [`extreme_points_init`].
    frame: BoxFrame_3d,

    /// Zero until a point is added, then one. While it is zero, `points` has no
    /// meaning.
    has_points: u32,

    /// The extreme points, in coordinates of `frame` divided by its `scale`. A
    /// point can appear several times.
    points: array<vec3f, 50>,
}

/// Returns a frame aligned with the coordinate axes, with its origin at zero.
/// Use it for the first pass over the points.
///
/// @family box_frame_identity
/// @variant dim=3d
@must_use public fn box_frame_identity_3d() -> BoxFrame_3d {
    let linear = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );

    return BoxFrame_3d(linear, vec3f(0.0), vec3f(1.0));
}

/// Returns `point` in the coordinates of `frame`.
///
/// Expand a [`Box_3d_f32`](nibe_gpu::geom::box::Box_3d_f32) with the
/// result for every point to measure the fitted box, then pad it with
/// [`box_frame_pad_3d`].
///
/// @family box_frame_local
/// @variant dim=3d
@must_use public fn box_frame_local_3d(frame: BoxFrame_3d, point: vec3f) -> vec3f {
    // Vector times matrix multiplies by the transpose, the inverse rotation.
    return (point - frame.translation) * frame.linear;
}

/// Returns `box` enlarged just enough to cover the rounding in
/// [`box_frame_local`], so that the fitted box really holds every point.
///
/// `box` must be measured with `box_frame_local`, in a frame returned by one of
/// this module's functions. Pad once, after adding every point.
///
/// Every side moves out by 2^-17 of the distance from the frame's origin to the
/// farthest corner of `box`. An empty box is returned unchanged.
///
/// The padding covers the box as described by the exact values of `linear` and
/// `translation`. It does not cover rounding in later calculations. For example,
/// computing a corner's position rounds it to `f32`, which matters most when
/// `translation` is large.
///
/// Known issue: with fast math enabled (the default on Metal through wgpu), the
/// compiler may rewrite `box_frame_local` to rotate the point and the translation
/// separately. Its rounding error would then grow with the distance from zero, and
/// could exceed the padding for a small box far away. This is inferred from the
/// arithmetic and has not been observed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family box_frame_pad
/// @variant dim=3d
@must_use public fn box_frame_pad_3d(box: Box_3d_f32) -> Box_3d_f32 {
    if box_is_empty_3d_f32(box) {
        return box;
    }
    // The box is defined by the exact inverse of `linear`, but `box_frame_local`
    // uses the transpose. With e = 2^-23 and d the distance from the origin, the
    // error in one coordinate has two parts. WGSL lets a sum or product round
    // either way, by up to e. It allows errors of 2e for `inverseSqrt` and 2.5e
    // for division.
    //
    // - Measuring the point: 4e * d, for the subtraction, products and sums.
    // - The matrix: if a column's length is off by k, the transpose and inverse
    //   differ by 2k along it. Three squares and their sums cost 1.5e in a length,
    //   `sqrt` 4.5e and division 2.5e, so `normalize` is off by up to 8.5e. In 3D,
    //   `frame_from_tangent` then builds the second column from two cross products,
    //   off by up to 15.2e, and the third from both, off by up to 25.8e. A cross
    //   product also tilts a column by up to 2.2e. Together: 52e * d.
    //
    // Moving the sides rounds by another e * d. That makes 57e * d in all, within
    // the margin of 64e * d. In 2D, both columns have the error of `normalize`.
    let margin = length(max(abs(box.low), abs(box.high))) * 7.62939453125e-6;
    return Box_3d_f32(box.low - margin, box.high + margin);
}

/// Returns a collection with no points, for use with [`extreme_points_push`].
///
/// `frame` chooses the directions to search. Use [`box_frame_identity`] for
/// the first pass, then the frame that the previous pass returned.
///
/// @family extreme_points_init
/// @variant dim=3d
@must_use public fn extreme_points_init_3d(frame: BoxFrame_3d) -> ExtremePoints_3d {
    return ExtremePoints_3d(frame, 0u, array<vec3f, 50>());
}

// Replaces each extreme point that `q` lies beyond. `q` is in the scaled
// coordinates of the frame. Comparing differences keeps far-off sets accurate.
fn keep_extremes_3d(extremes: ptr<function, ExtremePoints_3d>, q: vec3f) {
    let first = (*extremes).has_points == 0u;
    var offset = vec3f(0.0);

    // Farthest along (1, 0, 0), then the opposite way.
    offset = q - (*extremes).points[0];
    (*extremes).points[0] = select((*extremes).points[0], q, first || offset.x > 0.0);
    offset = q - (*extremes).points[1];
    (*extremes).points[1] = select((*extremes).points[1], q, first || offset.x < 0.0);

    // Farthest along (0, 1, 0), then the opposite way.
    offset = q - (*extremes).points[2];
    (*extremes).points[2] = select((*extremes).points[2], q, first || offset.y > 0.0);
    offset = q - (*extremes).points[3];
    (*extremes).points[3] = select((*extremes).points[3], q, first || offset.y < 0.0);

    // Farthest along (0, 0, 1), then the opposite way.
    offset = q - (*extremes).points[4];
    (*extremes).points[4] = select((*extremes).points[4], q, first || offset.z > 0.0);
    offset = q - (*extremes).points[5];
    (*extremes).points[5] = select((*extremes).points[5], q, first || offset.z < 0.0);

    // Farthest along (1, 1, 1), then the opposite way.
    offset = q - (*extremes).points[6];
    (*extremes).points[6] = select(
            (*extremes).points[6],
            q,
            first || offset.x + offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[7];
    (*extremes).points[7] = select(
            (*extremes).points[7],
            q,
            first || offset.x + offset.y + offset.z < 0.0,
        );

    // Farthest along (1, 1, -1), then the opposite way.
    offset = q - (*extremes).points[8];
    (*extremes).points[8] = select(
            (*extremes).points[8],
            q,
            first || offset.x + offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[9];
    (*extremes).points[9] = select(
            (*extremes).points[9],
            q,
            first || offset.x + offset.y - offset.z < 0.0,
        );

    // Farthest along (1, -1, 1), then the opposite way.
    offset = q - (*extremes).points[10];
    (*extremes).points[10] = select(
            (*extremes).points[10],
            q,
            first || offset.x - offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[11];
    (*extremes).points[11] = select(
            (*extremes).points[11],
            q,
            first || offset.x - offset.y + offset.z < 0.0,
        );

    // Farthest along (1, -1, -1), then the opposite way.
    offset = q - (*extremes).points[12];
    (*extremes).points[12] = select(
            (*extremes).points[12],
            q,
            first || offset.x - offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[13];
    (*extremes).points[13] = select(
            (*extremes).points[13],
            q,
            first || offset.x - offset.y - offset.z < 0.0,
        );

    // Farthest along (1, 1, 0), then the opposite way.
    offset = q - (*extremes).points[14];
    (*extremes).points[14] = select((*extremes).points[14], q, first || offset.x + offset.y > 0.0);
    offset = q - (*extremes).points[15];
    (*extremes).points[15] = select((*extremes).points[15], q, first || offset.x + offset.y < 0.0);

    // Farthest along (1, -1, 0), then the opposite way.
    offset = q - (*extremes).points[16];
    (*extremes).points[16] = select((*extremes).points[16], q, first || offset.x - offset.y > 0.0);
    offset = q - (*extremes).points[17];
    (*extremes).points[17] = select((*extremes).points[17], q, first || offset.x - offset.y < 0.0);

    // Farthest along (1, 0, 1), then the opposite way.
    offset = q - (*extremes).points[18];
    (*extremes).points[18] = select((*extremes).points[18], q, first || offset.x + offset.z > 0.0);
    offset = q - (*extremes).points[19];
    (*extremes).points[19] = select((*extremes).points[19], q, first || offset.x + offset.z < 0.0);

    // Farthest along (1, 0, -1), then the opposite way.
    offset = q - (*extremes).points[20];
    (*extremes).points[20] = select((*extremes).points[20], q, first || offset.x - offset.z > 0.0);
    offset = q - (*extremes).points[21];
    (*extremes).points[21] = select((*extremes).points[21], q, first || offset.x - offset.z < 0.0);

    // Farthest along (0, 1, 1), then the opposite way.
    offset = q - (*extremes).points[22];
    (*extremes).points[22] = select((*extremes).points[22], q, first || offset.y + offset.z > 0.0);
    offset = q - (*extremes).points[23];
    (*extremes).points[23] = select((*extremes).points[23], q, first || offset.y + offset.z < 0.0);

    // Farthest along (0, 1, -1), then the opposite way.
    offset = q - (*extremes).points[24];
    (*extremes).points[24] = select((*extremes).points[24], q, first || offset.y - offset.z > 0.0);
    offset = q - (*extremes).points[25];
    (*extremes).points[25] = select((*extremes).points[25], q, first || offset.y - offset.z < 0.0);

    // Farthest along (2, 1, 1), then the opposite way.
    offset = q - (*extremes).points[26];
    (*extremes).points[26] = select(
            (*extremes).points[26],
            q,
            first || 2 * offset.x + offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[27];
    (*extremes).points[27] = select(
            (*extremes).points[27],
            q,
            first || 2 * offset.x + offset.y + offset.z < 0.0,
        );

    // Farthest along (2, 1, -1), then the opposite way.
    offset = q - (*extremes).points[28];
    (*extremes).points[28] = select(
            (*extremes).points[28],
            q,
            first || 2 * offset.x + offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[29];
    (*extremes).points[29] = select(
            (*extremes).points[29],
            q,
            first || 2 * offset.x + offset.y - offset.z < 0.0,
        );

    // Farthest along (2, -1, 1), then the opposite way.
    offset = q - (*extremes).points[30];
    (*extremes).points[30] = select(
            (*extremes).points[30],
            q,
            first || 2 * offset.x - offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[31];
    (*extremes).points[31] = select(
            (*extremes).points[31],
            q,
            first || 2 * offset.x - offset.y + offset.z < 0.0,
        );

    // Farthest along (2, -1, -1), then the opposite way.
    offset = q - (*extremes).points[32];
    (*extremes).points[32] = select(
            (*extremes).points[32],
            q,
            first || 2 * offset.x - offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[33];
    (*extremes).points[33] = select(
            (*extremes).points[33],
            q,
            first || 2 * offset.x - offset.y - offset.z < 0.0,
        );

    // Farthest along (1, 2, 1), then the opposite way.
    offset = q - (*extremes).points[34];
    (*extremes).points[34] = select(
            (*extremes).points[34],
            q,
            first || offset.x + 2 * offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[35];
    (*extremes).points[35] = select(
            (*extremes).points[35],
            q,
            first || offset.x + 2 * offset.y + offset.z < 0.0,
        );

    // Farthest along (1, 2, -1), then the opposite way.
    offset = q - (*extremes).points[36];
    (*extremes).points[36] = select(
            (*extremes).points[36],
            q,
            first || offset.x + 2 * offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[37];
    (*extremes).points[37] = select(
            (*extremes).points[37],
            q,
            first || offset.x + 2 * offset.y - offset.z < 0.0,
        );

    // Farthest along (-1, 2, 1), then the opposite way.
    offset = q - (*extremes).points[38];
    (*extremes).points[38] = select(
            (*extremes).points[38],
            q,
            first || -offset.x + 2 * offset.y + offset.z > 0.0,
        );
    offset = q - (*extremes).points[39];
    (*extremes).points[39] = select(
            (*extremes).points[39],
            q,
            first || -offset.x + 2 * offset.y + offset.z < 0.0,
        );

    // Farthest along (-1, 2, -1), then the opposite way.
    offset = q - (*extremes).points[40];
    (*extremes).points[40] = select(
            (*extremes).points[40],
            q,
            first || -offset.x + 2 * offset.y - offset.z > 0.0,
        );
    offset = q - (*extremes).points[41];
    (*extremes).points[41] = select(
            (*extremes).points[41],
            q,
            first || -offset.x + 2 * offset.y - offset.z < 0.0,
        );

    // Farthest along (1, 1, 2), then the opposite way.
    offset = q - (*extremes).points[42];
    (*extremes).points[42] = select(
            (*extremes).points[42],
            q,
            first || offset.x + offset.y + 2 * offset.z > 0.0,
        );
    offset = q - (*extremes).points[43];
    (*extremes).points[43] = select(
            (*extremes).points[43],
            q,
            first || offset.x + offset.y + 2 * offset.z < 0.0,
        );

    // Farthest along (1, -1, 2), then the opposite way.
    offset = q - (*extremes).points[44];
    (*extremes).points[44] = select(
            (*extremes).points[44],
            q,
            first || offset.x - offset.y + 2 * offset.z > 0.0,
        );
    offset = q - (*extremes).points[45];
    (*extremes).points[45] = select(
            (*extremes).points[45],
            q,
            first || offset.x - offset.y + 2 * offset.z < 0.0,
        );

    // Farthest along (-1, 1, 2), then the opposite way.
    offset = q - (*extremes).points[46];
    (*extremes).points[46] = select(
            (*extremes).points[46],
            q,
            first || -offset.x + offset.y + 2 * offset.z > 0.0,
        );
    offset = q - (*extremes).points[47];
    (*extremes).points[47] = select(
            (*extremes).points[47],
            q,
            first || -offset.x + offset.y + 2 * offset.z < 0.0,
        );

    // Farthest along (-1, -1, 2), then the opposite way.
    offset = q - (*extremes).points[48];
    (*extremes).points[48] = select(
            (*extremes).points[48],
            q,
            first || -offset.x - offset.y + 2 * offset.z > 0.0,
        );
    offset = q - (*extremes).points[49];
    (*extremes).points[49] = select(
            (*extremes).points[49],
            q,
            first || -offset.x - offset.y + 2 * offset.z < 0.0,
        );

    (*extremes).has_points = 1u;
}

/// Adds `point` to `extremes`.
///
/// `extremes` must come from [`extreme_points_init`]. When several points are
/// equally far out, the first one added is kept, so a different order can give a
/// slightly different box.
///
/// @family extreme_points_push
/// @variant dim=3d
public fn extreme_points_push_3d(extremes: ptr<function, ExtremePoints_3d>, point: vec3f) {
    let q = box_frame_local_3d((*extremes).frame, point) / (*extremes).frame.scale;
    keep_extremes_3d(extremes, q);
}

/// Returns the extreme points of the sets behind `a` and `b` together.
///
/// Both must have been created with the same frame. If one has no points, the
/// result equals the other.
///
/// @family extreme_points_merge
/// @variant dim=3d
@must_use
public fn extreme_points_merge_3d(a: ExtremePoints_3d, b: ExtremePoints_3d) -> ExtremePoints_3d {
    if a.has_points == 0u {
        return b;
    }
    var merged = a;
    if b.has_points != 0u {
        var others = b.points;
        for(var i = 0u; i < 50u; i++) {
            keep_extremes_3d(&merged, others[i]);
        }
    }
    return merged;
}

// Rectangles around the extreme points of a 2D set, or of a 3D set seen along
// one axis.

// Returns the measure of a rectangle around the points of `p`, with one side
// along the unit vector `along`. The measure is
// `weights.x * width * depth + weights.y * (width + depth)`.
fn rectangle_measure_2d(p: ptr<function, array<vec2f, 16>>, along: vec2f, weights: vec2f) -> f32 {
    var low = vec2f(0.0);
    var high = vec2f(0.0);
    for(var i = 0u; i < 16u; i++) {
        let offset = (*p)[i] - (*p)[0];
        let q = vec2f(dot(offset, along), along.x * offset.y - along.y * offset.x);
        low = min(low, q);
        high = max(high, q);
    }
    let size = max(high - low, vec2f(min_extent));
    return weights.x * size.x * size.y + weights.y * (size.x + size.y);
}

// Returns the direction of one side of the rectangle around the points that has
// the smallest measure. Returns (1, 0) when no direction is clearly better.
//
// Walks around the convex hull. Rounding can make the walk miss an edge or visit
// a wrong one, which affects only how good the result is: each direction is
// measured against every point.
fn best_rectangle_2d(p: ptr<function, array<vec2f, 16>>, weights: vec2f) -> vec2f {
    // The leftmost point is on the hull.
    var start = 0u;
    for(var i = 1u; i < 16u; i++) {
        let a = (*p)[i];
        let b = (*p)[start];
        if a.x < b.x || (a.x == b.x && a.y < b.y) {
            start = i;
        }
    }

    var best = vec2f(1.0, 0.0);
    var best_measure = rectangle_measure_2d(p, best, weights);
    var current = start;
    for(var step = 0u; step < 16u; step++) {
        // Find the edge that leaves every other point on its left. Of points in
        // line, take the farthest.
        let from_point = (*p)[current];
        var edge = vec2f(0.0);
        var next = current;
        for(var i = 0u; i < 16u; i++) {
            let to_point = (*p)[i] - from_point;
            let turn = edge.x * to_point.y - edge.y * to_point.x;
            if turn < 0.0 || (turn == 0.0 && dot(to_point, to_point) > dot(edge, edge)) {
                edge = to_point;
                next = i;
            }
        }

        // Measure the rectangle along it.
        let along = normalize_or_vec2f(edge, vec2f(1.0, 0.0));
        let measure = rectangle_measure_2d(p, along, weights);
        if measure < best_measure * required_shrink {
            best = along;
            best_measure = measure;
        }
        current = next;
        if current == start {
            break;
        }
    }
    return best;
}

// Returns the measure of a rectangle around the points of `p`, with one side
// along the unit vector `along`. The measure is
// `weights.x * width * depth + weights.y * (width + depth)`.
fn rectangle_measure_3d(p: ptr<function, array<vec2f, 50>>, along: vec2f, weights: vec2f) -> f32 {
    var low = vec2f(0.0);
    var high = vec2f(0.0);
    for(var i = 0u; i < 50u; i++) {
        let offset = (*p)[i] - (*p)[0];
        let q = vec2f(dot(offset, along), along.x * offset.y - along.y * offset.x);
        low = min(low, q);
        high = max(high, q);
    }
    let size = max(high - low, vec2f(min_extent));
    return weights.x * size.x * size.y + weights.y * (size.x + size.y);
}

// Returns the direction of one side of the rectangle around the points that has
// the smallest measure. Returns (1, 0) when no direction is clearly better.
//
// Walks around the convex hull. Rounding can make the walk miss an edge or visit
// a wrong one, which affects only how good the result is: each direction is
// measured against every point.
fn best_rectangle_3d(p: ptr<function, array<vec2f, 50>>, weights: vec2f) -> vec2f {
    // The leftmost point is on the hull.
    var start = 0u;
    for(var i = 1u; i < 50u; i++) {
        let a = (*p)[i];
        let b = (*p)[start];
        if a.x < b.x || (a.x == b.x && a.y < b.y) {
            start = i;
        }
    }

    var best = vec2f(1.0, 0.0);
    var best_measure = rectangle_measure_3d(p, best, weights);
    var current = start;
    for(var step = 0u; step < 50u; step++) {
        // Find the edge that leaves every other point on its left. Of points in
        // line, take the farthest.
        let from_point = (*p)[current];
        var edge = vec2f(0.0);
        var next = current;
        for(var i = 0u; i < 50u; i++) {
            let to_point = (*p)[i] - from_point;
            let turn = edge.x * to_point.y - edge.y * to_point.x;
            if turn < 0.0 || (turn == 0.0 && dot(to_point, to_point) > dot(edge, edge)) {
                edge = to_point;
                next = i;
            }
        }

        // Measure the rectangle along it.
        let along = normalize_or_vec2f(edge, vec2f(1.0, 0.0));
        let measure = rectangle_measure_3d(p, along, weights);
        if measure < best_measure * required_shrink {
            best = along;
            best_measure = measure;
        }
        current = next;
        if current == start {
            break;
        }
    }
    return best;
}

// Extreme points moved and scaled so the set is about one unit across, in the
// orientation of the frame but without its uneven scale.
struct UnitPoints_2d {
    points: array<vec2f, 16>,
    base: vec2f,
    size: f32,
}

fn unit_points_2d(extremes: ptr<function, ExtremePoints_2d>) -> UnitPoints_2d {
    let scale = (*extremes).frame.scale;
    let base = (*extremes).points[0];
    var unit: UnitPoints_2d;
    var reach = vec2f(0.0);
    for(var i = 0u; i < 16u; i++) {
        unit.points[i] = ((*extremes).points[i] - base) * scale;
        reach = max(reach, abs(unit.points[i]));
    }

    // Coincident points have no size. Divide by one and leave them at zero.
    let largest = max(reach.x, reach.y);
    let size = select(1.0, largest, largest > 0.0);
    for(var i = 0u; i < 16u; i++) {
        unit.points[i] = unit.points[i] / size;
    }
    unit.base = base * scale;
    unit.size = size;
    return unit;
}

// Returns the bounds of the points along the columns of `axes`.
fn bounds_along_2d(p: ptr<function, UnitPoints_2d>, axes: mat2x2f) -> Box_2d_f32 {
    // The first point is at zero.
    var low = vec2f(0.0);
    var high = vec2f(0.0);
    for(var i = 1u; i < 16u; i++) {
        let q = (*p).points[i] * axes;
        low = min(low, q);
        high = max(high, q);
    }
    return Box_2d_f32(low, high);
}

// Extreme points moved and scaled so the set is about one unit across, in the
// orientation of the frame but without its uneven scale.
struct UnitPoints_3d {
    points: array<vec3f, 50>,
    base: vec3f,
    size: f32,
}

fn unit_points_3d(extremes: ptr<function, ExtremePoints_3d>) -> UnitPoints_3d {
    let scale = (*extremes).frame.scale;
    let base = (*extremes).points[0];
    var unit: UnitPoints_3d;
    var reach = vec3f(0.0);
    for(var i = 0u; i < 50u; i++) {
        unit.points[i] = ((*extremes).points[i] - base) * scale;
        reach = max(reach, abs(unit.points[i]));
    }

    // Coincident points have no size. Divide by one and leave them at zero.
    let largest = max(reach.x, max(reach.y, reach.z));
    let size = select(1.0, largest, largest > 0.0);
    for(var i = 0u; i < 50u; i++) {
        unit.points[i] = unit.points[i] / size;
    }
    unit.base = base * scale;
    unit.size = size;
    return unit;
}

// Returns the bounds of the points along the columns of `axes`.
fn bounds_along_3d(p: ptr<function, UnitPoints_3d>, axes: mat3x3f) -> Box_3d_f32 {
    // The first point is at zero.
    var low = vec3f(0.0);
    var high = vec3f(0.0);
    for(var i = 1u; i < 50u; i++) {
        let q = (*p).points[i] * axes;
        low = min(low, q);
        high = max(high, q);
    }
    return Box_3d_f32(low, high);
}

// Chooses the frame for a 2D measure, with the weights of `rectangle_measure_2d`.
fn fit_frame_2d(extremes: ptr<function, ExtremePoints_2d>, weights: vec2f) -> BoxFrame_2d {
    let frame = (*extremes).frame;
    if (*extremes).has_points == 0u {
        return frame;
    }

    // Find the best rectangle around the extreme points.
    var p = unit_points_2d(extremes);
    var planar = p.points;
    let along = best_rectangle_2d(&planar, weights);
    let axes = mat2x2f(
            along,
            vec2f(-along.y, along.x),
        );
    let bounds = bounds_along_2d(&p, axes);

    // Express it in the original coordinates. Normalizing again keeps rounding
    // from building up over many passes.
    let centre = axes * ((bounds.low + bounds.high) * 0.5);
    let x_axis = normalize(frame.linear * along);
    return BoxFrame_2d(
            mat2x2f(
                x_axis,
                vec2f(-x_axis.y, x_axis.x),
            ),
            frame.translation + frame.linear * (p.base + centre * p.size),
            max((bounds.high - bounds.low) * 0.5, vec2f(min_extent)) * p.size,
        );
}

// Returns the volume of a box, or half its surface area when `by_area` is true.
fn box_measure(bounds: Box_3d_f32, by_area: bool) -> f32 {
    let size = max(bounds.high - bounds.low, vec3f(min_extent));
    return select(size.x * size.y * size.z, dot(size, size.yzx), by_area);
}

// Turns `start` about one axis at a time, each time to the best angle, until no
// turn helps.
fn settle_axes(p: ptr<function, UnitPoints_3d>, start: mat3x3f, by_area: bool) -> mat3x3f {
    var axes = start;
    var idle_turns = 0u;
    for(var turn = 0u; turn < max_turns && idle_turns < 3u; turn++) {
        // Look along the first axis.
        var planar = array<vec2f, 50>();
        var low = 0.0;
        var high = 0.0;
        for(var i = 0u; i < 50u; i++) {
            let q = (*p).points[i] * axes;
            low = min(low, q.x);
            high = max(high, q.x);
            planar[i] = q.yz;
        }
        let height = max(high - low, min_extent);
        let along = best_rectangle_3d(
                &planar,
                select(vec2f(height, 0.0), vec2f(1.0, height), by_area),
            );
        idle_turns = select(0u, idle_turns + 1u, along.x == 1.0 && along.y == 0.0);

        // Turn the other two axes, then move the next axis into first place.
        axes = mat3x3f(
                along.x * axes[1] + along.y * axes[2],
                along.x * axes[2] - along.y * axes[1],
                axes[0],
            );
    }
    return axes;
}

// Returns two orientations in the plane of a large triangle, each with its first
// axis along a side. When the points form a box, one of these sides is an edge of
// it. When they form a line, at least one first axis follows the line.
fn triangle_axes(p: ptr<function, UnitPoints_3d>) -> array<mat3x3f, 2> {
    // The first side joins the opposite extreme points that are farthest apart.
    var a = vec3f(0.0);
    var b = vec3f(0.0);
    for(var i = 0u; i < 50u; i += 2u) {
        let side = (*p).points[i + 1u] - (*p).points[i];
        if dot(side, side) > dot(b - a, b - a) {
            a = (*p).points[i];
            b = (*p).points[i + 1u];
        }
    }

    // The third corner is the point farthest from that side.
    let along = normalize_or_vec3f(b - a, vec3f(1.0, 0.0, 0.0));
    var c = a;
    var best_height = 0.0;
    for(var i = 0u; i < 50u; i++) {
        let height = length(cross((*p).points[i] - a, along));
        if height > best_height {
            c = (*p).points[i];
            best_height = height;
        }
    }

    // On a line, the corner farther from `c` still gives a side along the line.
    let side_a = normalize_or_vec3f(c - a, along);
    let side_b = normalize_or_vec3f(c - b, along);
    return array<mat3x3f, 2>(frame_from_tangent(side_a, b - a), frame_from_tangent(side_b, b - a));
}

// Returns fixed rotation `i`.
fn start_axes(i: u32) -> mat3x3f {
    return quat_to_mat3(normalize(start_rotations[i]));
}

// Chooses the frame with the smallest volume or surface area found.
fn fit_frame_3d(extremes: ptr<function, ExtremePoints_3d>, by_area: bool) -> BoxFrame_3d {
    let frame = (*extremes).frame;
    if (*extremes).has_points == 0u {
        return frame;
    }
    var p = unit_points_3d(extremes);

    // Keep the current orientation unless something better turns up. It is also
    // the first of the fixed rotations.
    var best = start_axes(0u);
    var best_measure = box_measure(bounds_along_3d(&p, best), by_area);

    // Rank the fixed rotations and keep the best three.
    var ranked = vec3u(0u);
    var measures = vec3f(best_measure, 3.4e38, 3.4e38);
    for(var i = 1u; i < start_count; i++) {
        let measure = box_measure(bounds_along_3d(&p, start_axes(i)), by_area);
        if measure < measures.x {
            measures = vec3f(measure, measures.xy);
            ranked = vec3u(i, ranked.xy);
        } else if measure < measures.y {
            measures = vec3f(measures.x, measure, measures.y);
            ranked = vec3u(ranked.x, i, ranked.y);
        } else if measure < measures.z {
            measures.z = measure;
            ranked.z = i;
        }
    }
    var triangle = triangle_axes(&p);

    // Improve each start and keep the best result.
    for(var i = 0u; i < 5u; i++) {
        var start = triangle[(i & 1u) ^ 1u];
        if i < 3u {
            start = start_axes(ranked[i]);
        }
        let axes = settle_axes(&p, start, by_area);
        let measure = box_measure(bounds_along_3d(&p, axes), by_area);
        if measure < best_measure {
            best = axes;
            best_measure = measure;
        }
    }

    // Express it in the original coordinates. Rebuilding the rotation removes
    // the rounding that the turns built up.
    let bounds = bounds_along_3d(&p, best);
    let centre = best * ((bounds.low + bounds.high) * 0.5);
    let linear = frame.linear * best;
    return BoxFrame_3d(
            frame_from_tangent(normalize(linear[0]), linear[1]),
            frame.translation + frame.linear * (p.base + centre * p.size),
            max((bounds.high - bounds.low) * 0.5, vec3f(min_extent)) * p.size,
        );
}

/// Returns a frame for a box of small volume around the points in `extremes`.
///
/// This does not measure the box. Add every point again with
/// [`box_frame_local_3d`], as the module introduction shows.
///
/// The result is approximate. In measurements with three passes, the box's volume
/// was on average 0.3% above the smallest found by a much slower search, and at
/// worst 5.1% above.
///
/// The box around the points in `extremes` is never larger than in the frame they
/// started from, up to rounding. Those are only some of the set's points, so the
/// box around the whole set can still grow. More passes usually help, but do not
/// guarantee a smaller box.
///
/// With no points, returns the frame that `extremes` started from. The box then
/// stays empty. Points on a line or in a plane, and a single point, give a box
/// with almost no size in the missing directions. When comparing boxes, sizes
/// below about 2^-20 of the set's size count as that size. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad) if you need a minimum thickness.
/// For a flat set, the box is chosen for a small area in the plane.
///
/// This is a long calculation. Run it once per set of points, not once per
/// pixel or vertex. It does not change `extremes`.
@must_use public fn min_volume_frame(extremes: ptr<function, ExtremePoints_3d>) -> BoxFrame_3d {
    return fit_frame_3d(extremes, false);
}

/// Returns a frame for a box of small surface area around the points in
/// `extremes`.
///
/// This does not measure the box. Add every point again with
/// [`box_frame_local_3d`], as the module introduction shows.
///
/// The result is approximate. In measurements with three passes, the box's
/// surface area was on average 0.3% above the smallest found by a much slower
/// search, and at worst 6.1% above.
///
/// The box around the points in `extremes` is never larger than in the frame they
/// started from, up to rounding. Those are only some of the set's points, so the
/// box around the whole set can still grow. More passes usually help, but do not
/// guarantee a smaller box.
///
/// With no points, returns the frame that `extremes` started from. The box then
/// stays empty. Points on a line or in a plane, and a single point, give a box
/// with almost no size in the missing directions. When comparing boxes, sizes
/// below about 2^-20 of the set's size count as that size. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad) if you need a minimum thickness.
///
/// This is a long calculation. Run it once per set of points, not once per
/// pixel or vertex. It does not change `extremes`.
@must_use
public fn min_surface_area_frame(extremes: ptr<function, ExtremePoints_3d>) -> BoxFrame_3d {
    return fit_frame_3d(extremes, true);
}

/// Returns a frame for a rectangle of small area around the points in
/// `extremes`.
///
/// This does not measure the rectangle. Add every point again with
/// [`box_frame_local_2d`].
///
/// The result is approximate. In measurements with three passes, the area was on
/// average 0.2% above the smallest possible, and at worst 2.5% above.
///
/// The box around the points in `extremes` is never larger than in the frame they
/// started from, up to rounding. Those are only some of the set's points, so the
/// box around the whole set can still grow. More passes usually help, but do not
/// guarantee a smaller box.
///
/// With no points, returns the frame that `extremes` started from. The box then
/// stays empty. Points on a line or in a plane, and a single point, give a box
/// with almost no size in the missing directions. When comparing boxes, sizes
/// below about 2^-20 of the set's size count as that size. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad) if you need a minimum thickness.
///
/// Does not change `extremes`.
@must_use public fn min_area_frame(extremes: ptr<function, ExtremePoints_2d>) -> BoxFrame_2d {
    return fit_frame_2d(extremes, vec2f(1.0, 0.0));
}

/// Returns a frame for a rectangle of small perimeter around the points in
/// `extremes`.
///
/// This does not measure the rectangle. Add every point again with
/// [`box_frame_local_2d`].
///
/// The result is approximate. In measurements with three passes, the perimeter was
/// on average 0.1% above the smallest possible, and at worst 0.9% above.
///
/// The box around the points in `extremes` is never larger than in the frame they
/// started from, up to rounding. Those are only some of the set's points, so the
/// box around the whole set can still grow. More passes usually help, but do not
/// guarantee a smaller box.
///
/// With no points, returns the frame that `extremes` started from. The box then
/// stays empty. Points on a line or in a plane, and a single point, give a box
/// with almost no size in the missing directions. When comparing boxes, sizes
/// below about 2^-20 of the set's size count as that size. Use
/// [`box_pad`](nibe_gpu::geom::box::box_pad) if you need a minimum thickness.
///
/// Does not change `extremes`.
@must_use public fn min_perimeter_frame(extremes: ptr<function, ExtremePoints_2d>) -> BoxFrame_2d {
    return fit_frame_2d(extremes, vec2f(0.0, 1.0));
}
