// Generated from src/shaders/geom/screen_barycentric.wesl.j2. Do not edit.
//! Find where a pixel lies on a projected triangle, and how that changes from
//! one pixel to the next.
//!
//! A fragment shader gets interpolated attributes and `dpdx` from the
//! rasterizer. A pass that knows only which triangle covers each pixel, such as
//! one that shades a visibility buffer in a compute shader, has to work them
//! out itself. [`screen_barycentric`] gives the triangle's three
//! [barycentric weights](https://en.wikipedia.org/wiki/Barycentric_coordinate_system) at a pixel, corrected for perspective, and
//! their screen-space gradients.
//!
//! The weights interpolate any value given at the corners. The gradients
//! interpolate the same corner values to give that value's change per pixel,
//! as `textureSampleGrad` expects:
//!
//! ```wesl
//! import nibe_gpu::geom::barycentric::barycentric_interpolate_vec2f;
//! import nibe_gpu::geom::screen_barycentric::screen_barycentric;
//! import nibe_gpu::sampling::texel::texel_centre_uv_2d;
//!
//! @group(0) @binding(0) var colour_map: texture_2d<f32>;
//! @group(0) @binding(1) var linear_repeat: sampler;
//!
//! // Samples `colour_map` at `pixel` on a triangle with clip positions `a`, `b`
//! // and `c` and texture coordinates `uv_a`, `uv_b` and `uv_c`.
//! fn sample_colour(pixel: vec2u, size: vec2u, a: vec4f, b: vec4f, c: vec4f, uv_a: vec2f, uv_b: vec2f, uv_c: vec2f) -> vec4f {
//!     let at = screen_barycentric(texel_centre_uv_2d(pixel, size), a, b, c, vec2f(size));
//!     let uv = barycentric_interpolate_vec2f(at.weights, uv_a, uv_b, uv_c);
//!     let ddx = barycentric_interpolate_vec2f(at.ddx, uv_a, uv_b, uv_c);
//!     let ddy = barycentric_interpolate_vec2f(at.ddy, uv_a, uv_b, uv_c);
//!     return textureSampleGrad(colour_map, linear_repeat, uv, ddx, ddy);
//! }
//! ```
//!
//! Attributes that share a large offset, such as positions far from the origin,
//! lose accuracy in their gradients. Subtract the offset from all three corners
//! first, for example by using positions relative to the camera.

import nibe_gpu::math::float::reciprocal::div_or_vec3f;

/// Barycentric weights of a triangle at a pixel, with their screen-space
/// gradients. The components of each field belong to corners `a`, `b` and `c`.
public struct ScreenBarycentric {
    /// Weights of the three corners, which sum to 1 up to rounding. All zero
    /// when the pixel does not see the triangle's plane.
    weights: vec3f,

    /// Change in `weights` per pixel to the right. The components sum to 0 up
    /// to rounding.
    ddx: vec3f,

    /// Change in `weights` per pixel down the screen. The components sum to 0
    /// up to rounding.
    ddy: vec3f,
}

/// Returns the perspective-correct barycentric weights of the triangle `a`,
/// `b`, `c` at the screen position `uv`, with their change per pixel.
///
/// - `uv` runs from (0, 0) at the top-left of the viewport to (1, 1) at the
///   bottom-right, as for [`clip_to_uv`](nibe_gpu::transforms::projection::clip_to_uv).
///   The centre of a pixel is at `(vec2f(pixel) + 0.5) / viewport_size`.
/// - `a`, `b` and `c` are clip-space corners in either winding order, before
///   division by `w`. Their `z` is not used. To match a rasterized image, pass
///   the positions it was drawn with, including any camera jitter.
/// - `viewport_size` is the viewport's width and height in pixels. Both must be
///   positive.
///
/// Works for perspective and orthographic projections. Corners may lie behind
/// the eye, with zero or negative `w`, so a triangle that the hardware clipped
/// needs no clipping here.
///
/// `uv` may lie outside the triangle. The weights then describe the plane
/// beyond its edges, and one or two are negative. The pixel sees the triangle
/// itself when no weight is negative and the weights are not all zero. This
/// ignores the near and far clipping planes.
///
/// `ddx` and `ddy` are exact derivatives at `uv`, scaled to one pixel, not
/// differences from the neighbouring pixels. `textureSampleGrad` uses them to
/// estimate the area of texture under this pixel. Derivatives suit that because
/// they stay meaningful where a neighbouring pixel misses the triangle or looks
/// past its horizon. `dpdx` and `dpdy` use differences, so their values differ
/// where depth changes noticeably from one pixel to the next. To get such a
/// difference, call this function for both pixels and subtract the weights,
/// unless either result is all zero.
///
/// All three fields are zero when the pixel does not see the triangle's plane
/// in front of the eye:
///
/// - The triangle has no area on screen, because its corners are collinear or
///   coincide, or because it is seen exactly edge-on. Rounding can hide this, as
///   described at the end.
/// - The plane is behind the eye at this pixel, or the pixel looks along it.
///
/// Accuracy inside a triangle depends on its shape and depth. These estimates
/// can be a few times too low. Errors in the gradients are relative to the
/// largest component of `ddx` and `ddy` together.
///
/// - **Small or thin on screen:** for a triangle no longer than the viewport,
///   expect errors in the weights and gradients of about 1e-7 times the
///   viewport's size divided by the triangle's smallest height, both in pixels.
///   That is about 2e-4 for a triangle one pixel thick in a viewport 1920 pixels
///   wide. Distance from the eye alone does not matter. A thin triangle that
///   extends far off screen can have errors hundreds of times larger.
/// - **Reaching far beyond the visible point:** the gradients, but not the
///   weights, have errors of about 1e-7 times the largest corner `w` divided by
///   the `w` of the visible point.
/// - **One corner much closer than the visible point:** the weights and
///   gradients have errors of about 1e-7 times the `w` of the visible point
///   divided by the largest magnitude among that corner's `x`, `y` and `w`.
/// - **Several of these at once:** multiply the first estimate by the larger of
///   the two ratios of `w` that apply.
///
/// When one of `ddx` and `ddy` is far smaller than the other, it can be entirely
/// wrong, because its error is on the scale of the larger one. This happens for
/// long thin triangles that run almost parallel to a screen axis. The error is
/// still small beside the larger gradient.
///
/// Inputs are always in range when:
///
/// - all three corners are on screen, with `w` from 2^-8 to 2^12,
/// - each clip `x` and `y` is zero or at least 2^-32 in magnitude,
/// - the viewport is from 1 to 16384 pixels wide and high, and
/// - the pixel is inside the triangle, at least a quarter of a pixel from every
///   edge.
///
/// Being in range does not make the result accurate: the estimates above still
/// apply.
///
/// Many other inputs are in range too. The general rule has two parts, and the
/// result is unspecified for inputs that break either.
///
/// First, every value computed along the way must be finite, and either zero or
/// at least 2^-126 in magnitude, even after rounding. These values are:
///
/// - The pixel's position in normalized device coordinates, `ndc`, which runs
///   from -1 to 1 across the screen with y up, and `2 * uv`, used to find it.
/// - Each corner's offset from the pixel, `xy - ndc * w`, and the product in it.
/// - The cross product of each two offsets, the two products it subtracts, and
///   the sums of any two and of all three cross products.
/// - The weights, each weight times its corner's `w`, and the sums of any two
///   and of all three of those products. The sum of all three is the `w` of the
///   visible point.
/// - The differences between offsets, those times the `w` of the visible point,
///   and the gradients per unit of `ndc`.
/// - The size of a pixel in `ndc`, `2 / viewport_size`, and the returned
///   gradients per pixel.
///
/// Second, the total rounding error in the sum of the three cross products must
/// be smaller than that sum, and the same for the `w` of the visible point. The
/// error can be larger when the terms of either sum nearly cancel, for example
/// when the weights are huge because the triangle is seen almost edge-on. The
/// visible point can then seem to be behind the eye, which gives zeros, or much
/// farther away than it is.
///
/// The one exception is a sum whose exact value is zero, as for collinear
/// corners or a triangle seen exactly edge-on. The result is zero if the sum is
/// also computed as zero. Otherwise it is unspecified.
@must_use
public fn screen_barycentric(
    uv: vec2f,
    a: vec4f,
    b: vec4f,
    c: vec4f,
    viewport_size: vec2f,
) -> ScreenBarycentric {
    // Move the pixel to the origin of the xy plane without dividing by any `w`.
    // Subtracting first keeps small triangles accurate.
    let ndc = vec2f(2.0 * uv.x - 1.0, 1.0 - 2.0 * uv.y);
    let w = vec3f(a.w, b.w, c.w);
    let x = vec3f(a.x, b.x, c.x) - ndc.x * w;
    let y = vec3f(a.y, b.y, c.y) - ndc.y * w;

    // The weights cancel both x and y. They are in proportion to the areas
    // `cross_2d(b, c)`, `cross_2d(c, a)` and `cross_2d(a, b)` of the moved corners.
    let areas = cross(x, y);
    let total = areas.x + areas.y + areas.z;
    let weights = div_or_vec3f(areas, vec3f(total), vec3f(0.0));

    // The clip `w` of the visible point. It is zero for an edge-on triangle,
    // where only the eye itself is on both the ray and the plane, and for zero weights.
    //
    // Its sign and size can be trusted when `Σ(e * |w|) + 3u * Σ|weights * w| < |hit_w|`, where
    // `u = 2^-23`. Here `e = (E + |weights| * T) / |total| + 2.5u * |weights|` estimates the
    // largest error of each weight, where `E` and `T` bound the rounding errors of `areas` and
    // `total`. The sum `total` can be trusted when `T < |total|`.
    let hit_w = dot(weights, w);
    if hit_w <= 0.0 {
        return ScreenBarycentric(vec3f(0.0), vec3f(0.0), vec3f(0.0));
    }

    // Differentiating `areas / total` by NDC x and y leaves only `hit_w` and
    // the opposite edge of each corner.
    let by_ndc_x = hit_w * (y.yzx - y.zxy) / total;
    let by_ndc_y = hit_w * (x.zxy - x.yzx) / total;

    // One pixel is `2 / viewport_size` in NDC, and NDC y points up the screen.
    return ScreenBarycentric(
            weights,
            by_ndc_x * (2.0 / viewport_size.x),
            by_ndc_y * (-2.0 / viewport_size.y),
        );
}
