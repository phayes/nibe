// Generated from src/shaders/geom/screen_bounds.wesl.j2. Do not edit.
//! Bound the part of the screen that a 3D box or sphere covers, and how close
//! it comes to the camera.
//!
//! The usual use is [occlusion culling](https://en.wikipedia.org/wiki/Hidden-surface_determination#Occlusion_culling):
//! skip an object when everything already drawn over its screen rectangle is
//! nearer than its nearest depth. The bounds are conservative: they may be
//! slightly too large, but never too small, so an object is not skipped by
//! mistake.
//!
//! Each function comes in two versions. Use the one that matches your
//! projection from `nibe_gpu::transforms::projection`:
//!
//! - Without a suffix, for standard depth: 0 at the near plane, growing with
//!   distance. The nearest depth is the smallest.
//! - `_reversed`, for reversed depth: 1 at the near plane, shrinking with
//!   distance. The nearest depth is the largest.
//!
//! Both work with perspective and orthographic projections, with a finite or
//! infinite far plane.
//!
//! ```wesl
//! import nibe_gpu::geom::box::{Box_2d_f32, Box_3d_f32};
//! import nibe_gpu::geom::screen_bounds::box_screen_bounds_reversed;
//!
//! // Returns whether `box` may be visible. `farthest_drawn` stands for your own
//! // lookup of the farthest depth already drawn in a screen rectangle.
//! fn box_visible(clip_from_local: mat4x4f, box: Box_3d_f32) -> bool {
//!     let bounds = box_screen_bounds_reversed(clip_from_local, box);
//!     if (!bounds.bounded) {
//!         return true;
//!     }
//!     return bounds.nearest_depth >= farthest_drawn(bounds.rect);
//! }
//! ```
//!
//! These functions do not test whether the object is on screen. Use
//! `nibe_gpu::geom::frustum` for that first.
//!
//! The matrix must match the depths you compare with. To test against depths
//! drawn in the previous frame, pass the previous frame's `clip_from_local`.
//!
//! ### Rounding margin
//!
//! The bounds include a margin for `f32` rounding. It covers rounding in these
//! functions, and in your own projection of a point `p` of the shape when you
//! compute `clip_from_local * vec4f(p, 1.0)` with the same matrix, then use
//! [`clip_to_uv`](nibe_gpu::transforms::projection::clip_to_uv) and
//! `clip.z / clip.w`.
//!
//! The margin has two parts:
//!
//! - Each clip coordinate is widened by 2^-19 (boxes) or 2^-18 (spheres) of the
//!   sum of the magnitudes of the four products that form it. This grows when
//!   large translations nearly cancel, because the rounding error does too.
//! - The rectangle is widened by about 2^-19 of the viewport on each side, and
//!   by more for points far off screen. The depth is moved towards the
//!   camera by 2^-19 of its value.
//!
//! Both also include a tiny fixed amount, no more than 2^-100, for devices that
//! replace very small values with zero.
//!
//! For a camera near the shape's own origin, the total is around a hundredth of
//! a pixel on a 4096-pixel viewport.
//!
//! The margin does not cover error already present in the matrix, a
//! vertex transformed through different matrices, or a rasterizer that snaps
//! vertices to a subpixel grid. Expand the rectangle yourself to allow for those.

// Provenance: original Nibe code.
import nibe_gpu::geom::box::{Box_2d_f32, Box_3d_f32, box_empty_2d_f32, box_is_empty_3d_f32};

/// The screen area that a shape covers and its nearest depth.
///
/// Check `bounded` before using the other fields.
public struct ScreenBounds {
    /// The screen rectangle in UV coordinates: (0, 0) at the top-left of the
    /// viewport and (1, 1) at the bottom-right. It is not clamped, so it can
    /// extend past the viewport or lie wholly outside it.
    ///
    /// Covers the whole viewport, from 0 to 1, when `bounded` is `false`.
    rect: Box_2d_f32,

    /// The depth of the shape's point nearest the camera, as stored in a depth
    /// buffer. It is not clamped: a shape beyond the far plane gives a depth
    /// above 1 (standard) or below 0 (reversed).
    ///
    /// The near plane's depth, 0 (standard) or 1 (reversed), when `bounded` is
    /// `false`.
    nearest_depth: f32,

    /// Whether the shape has bounds. `false` means that it touches, crosses or
    /// lies behind the near plane or the camera, or that its bounds are too large
    /// to compute. Treat it as visible.
    bounded: bool,
}

// Bounds of `clip.xyz / clip.w` over a shape, before the final margin.
// `valid` is false when some point may have `clip.w <= 0`, or when a ratio is
// too large to compute safely; the bounds then mean nothing.
struct NdcBounds {
    low: vec3f,
    high: vec3f,
    valid: bool,
}

// 2^-60. Comparing `value * ratio_scale` with `w` tells whether `value / w` is
// at most 2^60, without dividing first. That keeps every later product finite.
const ratio_scale = 8.673617379884035e-19;

// 2^-100 and 2^-120. A device may replace any value below 2^-126 with zero, so
// relative margins vanish for tiny values. These cover what that loses.
const clip_floor = 7.888609052210118e-31;
const flush_floor = 7.52316384526264e-37;

// The error bounds below count units of 2^-24, half an `f32` step at 1. WGSL
// allows each addition or multiplication 2 units of relative error, and each
// division 5.
//
// A clip coordinate is a sum of four products. Each product passes through at
// most four operations in any order, so the error is at most 8 units of
// `clip_magnitude`. The bounds must cover that error twice: once here and once
// in the caller's own projection.

// Returns the sum of the magnitudes of the four products in each clip
// coordinate, for a point whose coordinates are at most `reach` in magnitude.
fn clip_magnitude(clip_from_local: mat4x4f, reach: vec3f) -> vec4f {
    return abs(clip_from_local[0]) * reach.x + abs(clip_from_local[1]) * reach.y
        + abs(clip_from_local[2]) * reach.z + abs(clip_from_local[3]);
}

// Returns bounds of `clip.xyz / clip.w` over a nonempty box.
fn box_ndc_bounds(clip_from_local: mat4x4f, box: Box_3d_f32) -> NdcBounds {
    // Two projections cost 16 units and widening by the margin costs 2 more.
    // A margin of 32 units (2^-19) also covers the error in the margin itself.
    let margin =
        1.9073486328125e-6 * clip_magnitude(clip_from_local, max(abs(box.low), abs(box.high)))
        + clip_floor;

    // While `clip.w` is positive, each ratio takes its extremes at corners.
    var bounds = NdcBounds(vec3f(0.0), vec3f(0.0), true);
    for(var i = 0u; i < 8u; i++) {
        let corner = select(box.low, box.high, (vec3u(i) & vec3u(1u, 2u, 4u)) != vec3u(0u));
        let clip = clip_from_local * vec4f(corner, 1.0);
        let w_low = clip.w - margin.w;
        let w_high = clip.w + margin.w;
        let largest = abs(clip.xyz) + margin.xyz;
        if w_low <= 0.0 || any(largest * ratio_scale > vec3f(w_low)) {
            return NdcBounds(vec3f(0.0), vec3f(0.0), false);
        }

        // Divide by whichever end of the `w` range moves the ratio outward.
        let clip_low = clip.xyz - margin.xyz;
        let clip_high = clip.xyz + margin.xyz;
        let low = clip_low / select(vec3f(w_low), vec3f(w_high), clip_low >= vec3f(0.0));
        let high = clip_high / select(vec3f(w_high), vec3f(w_low), clip_high >= vec3f(0.0));
        bounds.low = select(min(bounds.low, low), low, i == 0u);
        bounds.high = select(max(bounds.high, high), high, i == 0u);
    }
    return bounds;
}

// Returns the length of `v`, without losing small vectors to underflow when
// their components are squared.
fn scaled_length(v: vec3f) -> f32 {
    let size = abs(v);
    let largest = max(max(size.x, size.y), size.z);
    // Below the smallest normal value, the vector counts as zero.
    if largest < 1.1754943508222875e-38 {
        return 0.0;
    }
    return largest * length(v / largest);
}

// Returns bounds of `clip.xyz / clip.w` over a sphere.
//
// Write a point of the sphere as `centre + radius * n` with `|n| <= 1`. For a
// clip row with linear part `a`, and `b` for the `w` row, the ratio differs from
// any value `t` near the centre's own ratio by
//
//     (centre_x - t * centre_w + radius * dot(a - t * b, n)) / w
//
// so it stays within `radius * |a - t * b| / w_low` of `t`, plus rounding.
fn sphere_ndc_bounds(clip_from_local: mat4x4f, centre: vec3f, radius: f32) -> NdcBounds {
    let clip = clip_from_local * vec4f(centre, 1.0);
    let rows = transpose(clip_from_local);

    // Two projections cost 16 units, the ratio at the centre 7, the vector
    // `a - t * b` 4 and its length 16. A margin of 64 units (2^-18) covers them.
    let margin = 3.814697265625e-6 * clip_magnitude(clip_from_local, abs(centre) + radius)
        + clip_floor;

    // Find the smallest `w` over the sphere.
    let w_low = clip.w - radius * scaled_length(rows[3].xyz) - margin.w;
    if w_low <= 0.0 || any(abs(clip.xyz) * ratio_scale > vec3f(w_low)) {
        return NdcBounds(vec3f(0.0), vec3f(0.0), false);
    }

    // Find how far each ratio can move from its value at the centre. The floors
    // allow for a ratio, or a product with it, that was replaced with zero.
    let ratio = clip.xyz / clip.w;
    let spread = radius * (flush_floor + vec3f(
                scaled_length(rows[0].xyz - ratio.x * rows[3].xyz),
                scaled_length(rows[1].xyz - ratio.y * rows[3].xyz),
                scaled_length(rows[2].xyz - ratio.z * rows[3].xyz),
            ));
    let change = spread + margin.xyz + (abs(ratio) + clip_floor) * margin.w;
    if any(change * ratio_scale > vec3f(w_low)) {
        return NdcBounds(vec3f(0.0), vec3f(0.0), false);
    }
    let deviation = change / w_low;
    return NdcBounds(ratio - deviation, ratio + deviation, true);
}

// Converts normalized device coordinates to UV and depth, adds the final margin
// and applies the near plane test.
fn screen_bounds_from_ndc(ndc: NdcBounds, reversed: bool) -> ScreenBounds {
    let near_depth = select(0.0, 1.0, reversed);
    let unbounded = ScreenBounds(Box_2d_f32(vec2f(0.0), vec2f(1.0)), near_depth, false);
    if !ndc.valid {
        return unbounded;
    }

    // Two divisions, two conversions to UV and the widening cost at most 24
    // units of `0.5 * (|ndc| + 1)`. Widen by 32 units: 2^-20 * (|ndc| + 1).
    // UV points down, so the top edge comes from the largest `y`.
    let left_top = vec2f(ndc.low.x, -ndc.high.y);
    let right_bottom = vec2f(ndc.high.x, -ndc.low.y);
    let rect = Box_2d_f32(
            0.5 * left_top + 0.5 - 9.5367431640625e-7 * (abs(left_top) + 1.0),
            0.5 * right_bottom + 0.5 + 9.5367431640625e-7 * (abs(right_bottom) + 1.0),
        );

    // Two divisions and the widening cost at most 18 units of the depth. By this
    // count the clip margin already covers them, but moving the depth towards the
    // camera by another 32 units (2^-19) is cheap and errs on the safe side. The
    // floor covers a depth that was replaced with zero.
    let depth = select(ndc.low.z, ndc.high.z, reversed);
    let depth_margin = 1.9073486328125e-6 * abs(depth) + flush_floor;
    let nearest_depth = select(depth - depth_margin, depth + depth_margin, reversed);

    let past_near = select(nearest_depth <= 0.0, nearest_depth >= 1.0, reversed);
    if past_near {
        return unbounded;
    }
    return ScreenBounds(rect, nearest_depth, true);
}

/// Returns the screen rectangle and nearest depth of `box`, for a projection
/// with standard depth: 0 at the near plane.
///
/// `clip_from_local` maps the box's coordinates to clip space with
/// `clip_from_local * vec4f(point, 1.0)`: a projection matrix, usually
/// multiplied by view and object matrices. It can rotate, shear, mirror and
/// scale by different amounts along each axis.
///
/// `bounded` is `false` when any part of the box touches or lies behind the near
/// plane or the camera, or comes within the rounding margin of doing so. It is
/// also `false` in extreme cases where the bounds can't be computed safely,
/// because a UV or depth would be larger than about 2^59.
///
/// When `bounded` is `false`, the rectangle is the whole viewport and the depth is
/// the near plane's, so a caller that ignores `bounded` still treats the box as
/// visible.
///
/// The bounds include the rounding margin described in the module introduction.
/// They are not clamped to the viewport or the depth range.
///
/// The rectangle is the smallest one around the projected box, apart from that
/// margin.
///
/// An empty box covers nothing: the result has `bounded` set, an empty `rect`,
/// and the largest finite `f32` as `nearest_depth`, which is farther than any
/// real depth.
@must_use public fn box_screen_bounds(clip_from_local: mat4x4f, box: Box_3d_f32) -> ScreenBounds {
    // Return before projecting: an empty box can hold extreme coordinates.
    if box_is_empty_3d_f32(box) {
        return ScreenBounds(box_empty_2d_f32(), 3.4028234663852886e38, true);
    }
    return screen_bounds_from_ndc(box_ndc_bounds(clip_from_local, box), false);
}

/// Returns a screen rectangle and nearest depth that contain a sphere, for a
/// projection with standard depth: 0 at the near plane.
///
/// `clip_from_local` maps the sphere's coordinates to clip space with
/// `clip_from_local * vec4f(point, 1.0)`: a projection matrix, usually
/// multiplied by view and object matrices. It can rotate, shear, mirror and
/// scale by different amounts along each axis.
///
/// `bounded` is `false` when any part of the sphere touches or lies behind the near
/// plane or the camera, or comes within the rounding margin of doing so. It is
/// also `false` in extreme cases where the bounds can't be computed safely,
/// because a UV or depth would be larger than about 2^59.
///
/// When `bounded` is `false`, the rectangle is the whole viewport and the depth is
/// the near plane's, so a caller that ignores `bounded` still treats the sphere as
/// visible.
///
/// The bounds include the rounding margin described in the module introduction.
/// They are not clamped to the viewport or the depth range.
///
/// `radius` must not be negative. It is measured before the matrix is
/// applied, so do not scale it yourself. Under uneven scaling, the bounds
/// contain the stretched sphere.
///
/// The rectangle is exact for an orthographic projection, apart from the margin.
/// For a perspective projection it is somewhat larger than the smallest one. With
/// `r` the sphere's radius and `d` the distance of its centre in front of the
/// camera, its width and height are too large by a factor of at most
/// `sqrt((d + r) / (d - r))`: about 1.11 at `d = 10 r` and 1.41 at `d = 3 r`.
/// If the matrix scales unevenly, `r` is how far the stretched sphere reaches
/// towards the camera.
///
/// The nearest depth is exact, apart from the margin, for every projection in
/// `nibe_gpu::transforms::projection`.
@must_use
public fn sphere_screen_bounds(
    clip_from_local: mat4x4f,
    centre: vec3f,
    radius: f32,
) -> ScreenBounds {
    return screen_bounds_from_ndc(sphere_ndc_bounds(clip_from_local, centre, radius), false);
}

/// Returns the screen rectangle and nearest depth of `box`, for a projection
/// with reversed depth: 1 at the near plane.
///
/// `clip_from_local` maps the box's coordinates to clip space with
/// `clip_from_local * vec4f(point, 1.0)`: a projection matrix, usually
/// multiplied by view and object matrices. It can rotate, shear, mirror and
/// scale by different amounts along each axis.
///
/// `bounded` is `false` when any part of the box touches or lies behind the near
/// plane or the camera, or comes within the rounding margin of doing so. It is
/// also `false` in extreme cases where the bounds can't be computed safely,
/// because a UV or depth would be larger than about 2^59.
///
/// When `bounded` is `false`, the rectangle is the whole viewport and the depth is
/// the near plane's, so a caller that ignores `bounded` still treats the box as
/// visible.
///
/// The bounds include the rounding margin described in the module introduction.
/// They are not clamped to the viewport or the depth range.
///
/// The rectangle is the smallest one around the projected box, apart from that
/// margin.
///
/// An empty box covers nothing: the result has `bounded` set, an empty `rect`,
/// and the most negative finite `f32` as `nearest_depth`, which is farther than any
/// real depth.
@must_use
public fn box_screen_bounds_reversed(clip_from_local: mat4x4f, box: Box_3d_f32) -> ScreenBounds {
    // Return before projecting: an empty box can hold extreme coordinates.
    if box_is_empty_3d_f32(box) {
        return ScreenBounds(box_empty_2d_f32(), -3.4028234663852886e38, true);
    }
    return screen_bounds_from_ndc(box_ndc_bounds(clip_from_local, box), true);
}

/// Returns a screen rectangle and nearest depth that contain a sphere, for a
/// projection with reversed depth: 1 at the near plane.
///
/// `clip_from_local` maps the sphere's coordinates to clip space with
/// `clip_from_local * vec4f(point, 1.0)`: a projection matrix, usually
/// multiplied by view and object matrices. It can rotate, shear, mirror and
/// scale by different amounts along each axis.
///
/// `bounded` is `false` when any part of the sphere touches or lies behind the near
/// plane or the camera, or comes within the rounding margin of doing so. It is
/// also `false` in extreme cases where the bounds can't be computed safely,
/// because a UV or depth would be larger than about 2^59.
///
/// When `bounded` is `false`, the rectangle is the whole viewport and the depth is
/// the near plane's, so a caller that ignores `bounded` still treats the sphere as
/// visible.
///
/// The bounds include the rounding margin described in the module introduction.
/// They are not clamped to the viewport or the depth range.
///
/// `radius` must not be negative. It is measured before the matrix is
/// applied, so do not scale it yourself. Under uneven scaling, the bounds
/// contain the stretched sphere.
///
/// The rectangle is exact for an orthographic projection, apart from the margin.
/// For a perspective projection it is somewhat larger than the smallest one. With
/// `r` the sphere's radius and `d` the distance of its centre in front of the
/// camera, its width and height are too large by a factor of at most
/// `sqrt((d + r) / (d - r))`: about 1.11 at `d = 10 r` and 1.41 at `d = 3 r`.
/// If the matrix scales unevenly, `r` is how far the stretched sphere reaches
/// towards the camera.
///
/// The nearest depth is exact, apart from the margin, for every projection in
/// `nibe_gpu::transforms::projection`.
@must_use
public fn sphere_screen_bounds_reversed(
    clip_from_local: mat4x4f,
    centre: vec3f,
    radius: f32,
) -> ScreenBounds {
    return screen_bounds_from_ndc(sphere_ndc_bounds(clip_from_local, centre, radius), true);
}
