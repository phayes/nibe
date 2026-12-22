// Generated from src/shaders/geom/screen_bounds.wesl.j2. Do not edit.
//! Find a screen rectangle that covers a 3D box or sphere and a bound on its
//! nearest depth.
//!
//! Use these bounds for [occlusion
//! culling](https://en.wikipedia.org/wiki/Hidden-surface_determination#Occlusion_culling).
//! Skip an object if everything already drawn in its rectangle is closer than
//! the object's nearest depth. The bounds may include extra space but never
//! exclude part of the shape, so this test errs on the side of drawing the
//! object.
//!
//! Choose the version that matches your projection from
//! `nibe_gpu::transforms::projection`.
//!
//! - For standard depth, use the name without a suffix. Depth starts at 0 on
//!   the near plane and increases with distance. The smallest depth is nearest.
//! - For reversed depth, use `_reversed`. Depth starts at 1 on the near plane
//!   and decreases with distance. The largest depth is nearest.
//!
//! Both versions support perspective and orthographic projections with a finite
//! or infinite far plane.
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
//! Test whether the object is on screen separately with
//! `nibe_gpu::geom::frustum` before computing its bounds.
//!
//! Use the matrix that produced the depths you compare against. For a previous
//! frame's depth buffer, pass that frame's `clip_from_local`.
//!
//! ### Rounding margin
//!
//! The margin accounts for `f32` rounding here and when you project a point `p`
//! on the shape yourself. Use the same matrix to compute
//! `clip_from_local * vec4f(p, 1.0)`, then
//! [`clip_to_uv`](nibe_gpu::transforms::projection::clip_to_uv) and
//! `clip.z / clip.w`.
//!
//! The margin applies in two stages.
//!
//! - Each clip coordinate expands by a fraction of the sum of the magnitudes of
//!   its four products. The fraction is 2^-19 for boxes and 2^-18 for spheres.
//!   This allows more error when large translations nearly cancel.
//! - Each side of the rectangle expands by about 2^-19 of the viewport, more
//!   for points far off screen. The nearest depth moves towards the camera by
//!   2^-19 of its value.
//!
//! Both stages add a fixed allowance of at most 2^-100 for devices that round
//! very small values to zero.
//!
//! With the camera near the shape's local origin, expect a total margin of
//! about a hundredth of a pixel in a 4096-pixel viewport.
//!
//! Expand the rectangle further for errors already in the matrix, vertices
//! transformed with different matrices or a rasterizer that snaps vertices to a
//! subpixel grid. The margin excludes those effects.

// Provenance: original Nibe code.
import nibe_gpu::geom::box::{Box_2d_f32, Box_3d_f32, box_empty_2d_f32, box_is_empty_3d_f32};

/// A rectangle enclosing the projected shape and a bound on its closest depth.
///
/// Use the bounds for culling only when `bounded` is `true`.
public struct ScreenBounds {
    /// Screen coordinates run from (0, 0) at the viewport's top left to (1, 1)
    /// at its bottom right. The rectangle is unclamped and can lie partly or
    /// entirely outside the viewport.
    ///
    /// If `bounded` is `false`, the rectangle spans the full viewport from 0 to
    /// 1.
    rect: Box_2d_f32,

    /// Nearest depth in depth-buffer units, without clamping. Beyond the far
    /// plane this can exceed 1 for standard depth or fall below 0 for reversed
    /// depth.
    ///
    /// If `bounded` is `false`, this is the near-plane depth of 0 (standard) or
    /// 1 (reversed).
    nearest_depth: f32,

    /// A value of `false` means you should treat the shape as visible. It may
    /// touch, cross or lie behind the near plane or camera, or its bounds may
    /// be too large to compute.
    bounded: bool,
}

// Bounds on `clip.xyz / clip.w` before the final margin. Discard them if
// `valid` is false. Some point may have `clip.w <= 0` or a ratio too large to
// compute safely.
struct NdcBounds {
    low: vec3f,
    high: vec3f,
    valid: bool,
}

// Scale by 2^-60 to test `value / w <= 2^60` before dividing. Comparing
// `value * ratio_scale` with `w` keeps later products finite.
const ratio_scale = 8.673617379884035e-19;

// Fixed margins of 2^-100 and 2^-120 cover relative margins that disappear when
// a device flushes values below 2^-126 to zero.
const clip_floor = 7.888609052210118e-31;
const flush_floor = 7.52316384526264e-37;

// Count errors in units of 2^-24, half an `f32` step at 1. WGSL permits 2 units
// of relative error per addition or multiplication and 5 per division.
//
// Each of the four products forming a clip coordinate goes through at most four
// operations in any order. Allow 8 units of `clip_magnitude` for each
// projection, both here and in the caller.

// Bounds the sum of absolute products for each clip coordinate. Each of the
// point's coordinates has magnitude at most `reach`.
fn clip_magnitude(clip_from_local: mat4x4f, reach: vec3f) -> vec4f {
    return abs(clip_from_local[0]) * reach.x + abs(clip_from_local[1]) * reach.y
        + abs(clip_from_local[2]) * reach.z + abs(clip_from_local[3]);
}

// Bounds `clip.xyz / clip.w` for a nonempty box.
fn box_ndc_bounds(clip_from_local: mat4x4f, box: Box_3d_f32) -> NdcBounds {
    // Allow 16 units for two projections and 2 for widening. Using 32 units
    // (2^-19) also covers rounding in the margin itself.
    let margin =
        1.9073486328125e-6 * clip_magnitude(clip_from_local, max(abs(box.low), abs(box.high)))
        + clip_floor;

    // With positive `clip.w`, checking the corners captures both extremes of
    // each ratio.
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

        // Choose the endpoint of the `w` interval that widens the bound.
        let clip_low = clip.xyz - margin.xyz;
        let clip_high = clip.xyz + margin.xyz;
        let low = clip_low / select(vec3f(w_low), vec3f(w_high), clip_low >= vec3f(0.0));
        let high = clip_high / select(vec3f(w_high), vec3f(w_low), clip_high >= vec3f(0.0));
        bounds.low = select(min(bounds.low, low), low, i == 0u);
        bounds.high = select(max(bounds.high, high), high, i == 0u);
    }
    return bounds;
}

// Scale `v` before squaring so small components do not underflow together.
fn scaled_length(v: vec3f) -> f32 {
    let size = abs(v);
    let largest = max(max(size.x, size.y), size.z);
    // Treat the vector as zero if its largest component magnitude is below the
    // smallest normal value.
    if largest < 1.1754943508222875e-38 {
        return 0.0;
    }
    return largest * length(v / largest);
}

// Bounds `clip.xyz / clip.w` across the sphere.
//
// Represent sphere points as `centre + radius * n` with `|n| <= 1`. Let `a` and
// `b` be the linear parts of the selected clip row and the `w` row. For `t`
// near the centre's ratio, the difference from `t` is
//
//     (centre_x - t * centre_w + radius * dot(a - t * b, n)) / w
//
// so the ratio stays within `radius * |a - t * b| / w_low` of `t`, allowing for
// rounding.
fn sphere_ndc_bounds(clip_from_local: mat4x4f, centre: vec3f, radius: f32) -> NdcBounds {
    let clip = clip_from_local * vec4f(centre, 1.0);
    let rows = transpose(clip_from_local);

    // Allow 16 units for both projections, 7 for the centre ratio, 4 for
    // `a - t * b` and 16 for its length. Together these fit within 64 units
    // (2^-18).
    let margin = 3.814697265625e-6 * clip_magnitude(clip_from_local, abs(centre) + radius)
        + clip_floor;

    // Bound `w` from below over the entire sphere.
    let w_low = clip.w - radius * scaled_length(rows[3].xyz) - margin.w;
    if w_low <= 0.0 || any(abs(clip.xyz) * ratio_scale > vec3f(w_low)) {
        return NdcBounds(vec3f(0.0), vec3f(0.0), false);
    }

    // Bound each ratio's change from the centre. Fixed minimum margins cover a
    // ratio or product flushed to zero.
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

// Convert to screen UV and depth, widen for rounding and test the near plane.
fn screen_bounds_from_ndc(ndc: NdcBounds, reversed: bool) -> ScreenBounds {
    let near_depth = select(0.0, 1.0, reversed);
    let unbounded = ScreenBounds(Box_2d_f32(vec2f(0.0), vec2f(1.0)), near_depth, false);
    if !ndc.valid {
        return unbounded;
    }

    // Two divisions, two UV conversions and widening cost at most 24 units of
    // `0.5 * (|ndc| + 1)`. Allow 32 units, or `2^-20 * (|ndc| + 1)`. UV y
    // increases downwards, so the largest NDC `y` gives the top edge.
    let left_top = vec2f(ndc.low.x, -ndc.high.y);
    let right_bottom = vec2f(ndc.high.x, -ndc.low.y);
    let rect = Box_2d_f32(
            0.5 * left_top + 0.5 - 9.5367431640625e-7 * (abs(left_top) + 1.0),
            0.5 * right_bottom + 0.5 + 9.5367431640625e-7 * (abs(right_bottom) + 1.0),
        );

    // The clip margin covers the 18 units of depth error from two divisions and
    // widening. Move depth another 32 units (2^-19) towards the camera for
    // safety. The fixed minimum covers depths flushed to zero.
    let depth = select(ndc.low.z, ndc.high.z, reversed);
    let depth_margin = 1.9073486328125e-6 * abs(depth) + flush_floor;
    let nearest_depth = select(depth - depth_margin, depth + depth_margin, reversed);

    let past_near = select(nearest_depth <= 0.0, nearest_depth >= 1.0, reversed);
    if past_near {
        return unbounded;
    }
    return ScreenBounds(rect, nearest_depth, true);
}

/// Returns a rectangle enclosing `box` on screen and its nearest depth. Use
/// standard depth, with 0 at the near
/// plane.
///
/// Use `clip_from_local * vec4f(point, 1.0)` to map a point on the box
/// to clip space. Supply the projection matrix, usually combined with the view
/// and object matrices. Rotation, shear, reflection and different scales along
/// each axis are supported.
///
/// Treat the box as visible if `bounded` is `false`. This happens if
/// any part touches or lies behind the near plane or camera, even within the
/// rounding margin. It also happens when a UV or depth would exceed about 2^59
/// and the bounds cannot be computed safely.
///
/// In that case the rectangle covers the viewport and the depth equals the
/// near-plane depth. Even a test that ignores `bounded` then treats the
/// box as visible.
///
/// The bounds include the module's rounding margin and can extend beyond the
/// viewport and depth range.
///
/// Apart from the rounding margin, this is the tightest rectangle around the
/// projected box.
///
/// For an empty box, `bounded` is true and `rect` is empty. The `nearest_depth`
/// is the largest finite `f32`,
/// farther away than any real depth.
@must_use public fn box_screen_bounds(clip_from_local: mat4x4f, box: Box_3d_f32) -> ScreenBounds {
    // Skip projection because an empty box may contain extreme coordinates.
    if box_is_empty_3d_f32(box) {
        return ScreenBounds(box_empty_2d_f32(), 3.4028234663852886e38, true);
    }
    return screen_bounds_from_ndc(box_ndc_bounds(clip_from_local, box), false);
}

/// Returns a rectangle enclosing the sphere on screen and a bound on its
/// nearest depth. Use standard depth, with
/// 0 at the near plane.
///
/// Use `clip_from_local * vec4f(point, 1.0)` to map a point on the sphere
/// to clip space. Supply the projection matrix, usually combined with the view
/// and object matrices. Rotation, shear, reflection and different scales along
/// each axis are supported.
///
/// Treat the sphere as visible if `bounded` is `false`. This happens if
/// any part touches or lies behind the near plane or camera, even within the
/// rounding margin. It also happens when a UV or depth would exceed about 2^59
/// and the bounds cannot be computed safely.
///
/// In that case the rectangle covers the viewport and the depth equals the
/// near-plane depth. Even a test that ignores `bounded` then treats the
/// sphere as visible.
///
/// The bounds include the module's rounding margin and can extend beyond the
/// viewport and depth range.
///
/// Pass a nonnegative `radius` in local units. The matrix applies the scale, so
/// leave the radius unscaled. The bounds include the entire stretched sphere
/// under uneven scaling.
///
/// Apart from the margin, the rectangle is exact for orthographic projections.
/// Perspective can enlarge its width and height by at most a factor of
/// `sqrt((d + r) / (d - r))`. Here `d` is the distance of the centre in front
/// of the camera and `r` is the radius. With uneven scaling, use the stretched
/// sphere's reach towards the camera for `r`. The factor is about 1.11 at
/// `d = 10 r` and 1.41 at `d = 3 r`.
///
/// For every projection in `nibe_gpu::transforms::projection`, only the
/// rounding margin separates the depth bound from the exact nearest depth.
@must_use
public fn sphere_screen_bounds(
    clip_from_local: mat4x4f,
    centre: vec3f,
    radius: f32,
) -> ScreenBounds {
    return screen_bounds_from_ndc(sphere_ndc_bounds(clip_from_local, centre, radius), false);
}

/// Returns a rectangle enclosing `box` on screen and its nearest depth. Use
/// reversed depth, with 1 at the near
/// plane.
///
/// Use `clip_from_local * vec4f(point, 1.0)` to map a point on the box
/// to clip space. Supply the projection matrix, usually combined with the view
/// and object matrices. Rotation, shear, reflection and different scales along
/// each axis are supported.
///
/// Treat the box as visible if `bounded` is `false`. This happens if
/// any part touches or lies behind the near plane or camera, even within the
/// rounding margin. It also happens when a UV or depth would exceed about 2^59
/// and the bounds cannot be computed safely.
///
/// In that case the rectangle covers the viewport and the depth equals the
/// near-plane depth. Even a test that ignores `bounded` then treats the
/// box as visible.
///
/// The bounds include the module's rounding margin and can extend beyond the
/// viewport and depth range.
///
/// Apart from the rounding margin, this is the tightest rectangle around the
/// projected box.
///
/// For an empty box, `bounded` is true and `rect` is empty. The `nearest_depth`
/// is the most negative finite `f32`,
/// farther away than any real depth.
@must_use
public fn box_screen_bounds_reversed(clip_from_local: mat4x4f, box: Box_3d_f32) -> ScreenBounds {
    // Skip projection because an empty box may contain extreme coordinates.
    if box_is_empty_3d_f32(box) {
        return ScreenBounds(box_empty_2d_f32(), -3.4028234663852886e38, true);
    }
    return screen_bounds_from_ndc(box_ndc_bounds(clip_from_local, box), true);
}

/// Returns a rectangle enclosing the sphere on screen and a bound on its
/// nearest depth. Use reversed depth, with
/// 1 at the near plane.
///
/// Use `clip_from_local * vec4f(point, 1.0)` to map a point on the sphere
/// to clip space. Supply the projection matrix, usually combined with the view
/// and object matrices. Rotation, shear, reflection and different scales along
/// each axis are supported.
///
/// Treat the sphere as visible if `bounded` is `false`. This happens if
/// any part touches or lies behind the near plane or camera, even within the
/// rounding margin. It also happens when a UV or depth would exceed about 2^59
/// and the bounds cannot be computed safely.
///
/// In that case the rectangle covers the viewport and the depth equals the
/// near-plane depth. Even a test that ignores `bounded` then treats the
/// sphere as visible.
///
/// The bounds include the module's rounding margin and can extend beyond the
/// viewport and depth range.
///
/// Pass a nonnegative `radius` in local units. The matrix applies the scale, so
/// leave the radius unscaled. The bounds include the entire stretched sphere
/// under uneven scaling.
///
/// Apart from the margin, the rectangle is exact for orthographic projections.
/// Perspective can enlarge its width and height by at most a factor of
/// `sqrt((d + r) / (d - r))`. Here `d` is the distance of the centre in front
/// of the camera and `r` is the radius. With uneven scaling, use the stretched
/// sphere's reach towards the camera for `r`. The factor is about 1.11 at
/// `d = 10 r` and 1.41 at `d = 3 r`.
///
/// For every projection in `nibe_gpu::transforms::projection`, only the
/// rounding margin separates the depth bound from the exact nearest depth.
@must_use
public fn sphere_screen_bounds_reversed(
    clip_from_local: mat4x4f,
    centre: vec3f,
    radius: f32,
) -> ScreenBounds {
    return screen_bounds_from_ndc(sphere_ndc_bounds(clip_from_local, centre, radius), true);
}
