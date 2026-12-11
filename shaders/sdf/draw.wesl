// Generated from src/shaders/sdf/draw.wesl.j2. Do not edit.
//! Turn a signed distance into antialiased coverage, for drawing shapes from
//! modules such as `sdf::primitives` and `sdf::operators`.
//!
//! Coverage runs from `0` (the pixel shows none of the shape) to `1` (fully
//! covered). Use it as an alpha value, or to `mix` between a background and
//! a shape colour.
//!
//! - `sdf_fill_coverage` draws the shape as a solid: `1` inside, `0` outside.
//! - `sdf_stroke_coverage` draws an outline of the shape's surface.
//!
//! Both soften the edge over a transition width, measured in the same units
//! as the distance and centred on the edge. The `_fwidth` variants take
//! that width from how fast the distance changes between neighbouring
//! pixels, which gives an edge about one pixel wide. They work only in
//! fragment shaders. Elsewhere, or where the scale is known in advance,
//! pass a width to the other variants: for example, the size of one pixel
//! in distance units.
//!
//! This fragment shader draws a disc with a darker outline:
//!
//! ```wesl
//! import nibe_gpu::sdf::draw::{sdf_fill_coverage_fwidth_f32, sdf_stroke_coverage_fwidth_f32};
//! import nibe_gpu::sdf::primitives::sdf_circle_vec2f;
//!
//! @fragment
//! fn main(@location(0) uv: vec2f) -> @location(0) vec4f {
//!     let distance = sdf_circle_vec2f(uv - vec2f(0.5), 0.3);
//!     let disc = sdf_fill_coverage_fwidth_f32(distance);
//!     let outline = sdf_stroke_coverage_fwidth_f32(distance, 0.01);
//!     let background = vec3f(1.0);
//!     let colour = mix(mix(background, vec3f(0.9, 0.5, 0.1), disc), vec3f(0.3, 0.1, 0.0), outline);
//!     return vec4f(colour, 1.0);
//! }
//! ```

import nibe_gpu::math::smoothing::smoothstep_or_step_f32;

/// Returns the coverage of a solid shape at a point with the given signed
/// `distance`: `1` inside the shape and `0` outside, with a smooth edge of
/// width `smoothing` centred on the surface.
///
/// `smoothing` must be positive, in the same units as `distance`. The edge
/// is `smoothing` wide where `distance` changes by one unit per unit moved,
/// as an exact signed distance does. Some fields change faster or slower,
/// such as [`sdf_gyroid_vec3f`](nibe_gpu::sdf::primitives::sdf_gyroid_vec3f),
/// the bound of
/// [`sdf_ellipsoid_vec3f`](nibe_gpu::sdf::primitives::sdf_ellipsoid_vec3f)
/// and the inside of
/// [`sdf_box_frame_vec3f`](nibe_gpu::sdf::primitives::sdf_box_frame_vec3f);
/// their edges come out narrower or wider.
/// The `_fwidth` variants measure the actual change, so they adapt.
///
/// Coverage follows WGSL's `smoothstep` curve from exactly `1` at
/// `distance <= -smoothing / 2` to exactly `0` at `distance >= smoothing / 2`.
/// At the surface it is `0.5`, up to rounding. The edge is steepest there,
/// where coverage changes at a rate of `1.5 / smoothing` per unit of
/// distance.
///
/// For an edge about one pixel wide in a fragment shader, use
/// [`sdf_fill_coverage_fwidth_f32`].
@must_use public fn sdf_fill_coverage_f32(distance: f32, smoothing: f32) -> f32 {
    let half = 0.5 * smoothing;
    return smoothstep(-half, half, -distance);
}

/// Returns the coverage of an outline along a shape's surface, at a point
/// with the given signed `distance` to the shape: `1` on the line and `0`
/// away from it, with smooth edges of width `smoothing`.
///
/// `half_width` must be nonnegative. The line extends this far on each side
/// of the surface, for a total width of twice `half_width`. To draw the line
/// just outside the surface, pass
/// [`sdf_round_f32(distance, half_width)`](nibe_gpu::sdf::operators::sdf_round_f32)
/// from `sdf::operators`; just inside, pass `distance + half_width`.
///
/// `smoothing` must be positive, in the same units as `distance`. The edge
/// is `smoothing` wide where `distance` changes by one unit per unit moved,
/// as an exact signed distance does. Some fields change faster or slower,
/// such as [`sdf_gyroid_vec3f`](nibe_gpu::sdf::primitives::sdf_gyroid_vec3f),
/// the bound of
/// [`sdf_ellipsoid_vec3f`](nibe_gpu::sdf::primitives::sdf_ellipsoid_vec3f)
/// and the inside of
/// [`sdf_box_frame_vec3f`](nibe_gpu::sdf::primitives::sdf_box_frame_vec3f);
/// their edges come out narrower or wider.
/// The `_fwidth` variants measure the actual change, so they adapt.
///
/// Coverage is the fill coverage of the shape grown by `half_width`, minus
/// that of the shape shrunk by `half_width`. Each edge of the line follows
/// WGSL's `smoothstep` curve, centred `half_width` from the surface.
///
/// - Coverage is exactly `0` where `abs(distance)` is at least
///   `half_width + smoothing / 2`, and exactly `1` where it is at most
///   `half_width - smoothing / 2`.
/// - When `half_width` is at least `smoothing / 2`, the result matches
///   [`sdf_fill_coverage_f32`] of
///   [`sdf_shell_f32(distance, half_width)`](nibe_gpu::sdf::operators::sdf_shell_f32),
///   up to rounding.
/// - A thinner line fades out: its coverage at the
///   surface is `2 * sdf_fill_coverage_f32(-half_width, smoothing) - 1`, up to
///   rounding, below `1`. A line of zero width gives exactly `0` everywhere.
/// - Coverage never falls as `half_width` grows, up to rounding.
///
/// For edges about one pixel wide in a fragment shader, use
/// [`sdf_stroke_coverage_fwidth_f32`].
@must_use public fn sdf_stroke_coverage_f32(distance: f32, half_width: f32, smoothing: f32) -> f32 {
    // Summed over all distances, this coverage equals the line's width, so a
    // thin line keeps its total weight.
    let grown = sdf_fill_coverage_f32(distance - half_width, smoothing);
    let shrunk = sdf_fill_coverage_f32(distance + half_width, smoothing);
    // Rounding can make `shrunk` exceed `grown` by a few ULP for a very thin
    // line; clamp so coverage never falls below zero.
    return max(0.0, grown - shrunk);
}

/// Returns the coverage of a solid shape at a point with the given signed
/// `distance`, with an edge about one pixel wide: `1` inside the shape and `0`
/// outside.
///
/// This is [`sdf_fill_coverage_f32`] with `fwidth(distance)` as the edge
/// width.
///
/// Fragment stage only, in uniform control flow: `fwidth` compares
/// `distance` with the neighbouring fragments of a 2×2 quad, so those
/// fragments must make the same call. Call it before any branch that
/// depends on per-pixel values; WGSL rejects a call in non-uniform control
/// flow by default. Where that check is turned off with the
/// `derivative_uniformity` diagnostic, the result is indeterminate. To draw
/// inside such a branch, compute `fwidth(distance)` before it and pass that
/// to [`sdf_fill_coverage_f32`], which requires the width to be positive.
///
/// `fwidth` adds the absolute change of `distance` across one pixel
/// horizontally and one vertically, so the edge is about one pixel wide,
/// and up to about 1.4 pixels on diagonal edges.
///
/// Where `distance` does not change across neighbouring pixels, `fwidth` is
/// `0` and the edge becomes a hard step: `1` for `distance <= 0`, `0`
/// otherwise.
@must_use public fn sdf_fill_coverage_fwidth_f32(distance: f32) -> f32 {
    // `fwidth` can be zero, which `sdf_fill_coverage_f32` doesn't accept.
    let half = 0.5 * fwidth(distance);
    return smoothstep_or_step_f32(-half, half, -distance);
}

/// Returns the coverage of an outline along a shape's surface, at a point
/// with the given signed `distance` to the shape, with edges about one pixel
/// wide: `1` on the line and `0` away from it.
///
/// This is [`sdf_stroke_coverage_f32`] with `fwidth(distance)` as the edge
/// width. `half_width` must be nonnegative; the line extends this far on
/// each side of the surface. A line thinner than a pixel fades out, and a
/// line of zero width gives exactly `0`.
///
/// Fragment stage only, in uniform control flow: `fwidth` compares
/// `distance` with the neighbouring fragments of a 2×2 quad, so those
/// fragments must make the same call. Call it before any branch that
/// depends on per-pixel values; WGSL rejects a call in non-uniform control
/// flow by default. Where that check is turned off with the
/// `derivative_uniformity` diagnostic, the result is indeterminate. To draw
/// inside such a branch, compute `fwidth(distance)` before it and pass that
/// to [`sdf_stroke_coverage_f32`], which requires the width to be positive.
///
/// `fwidth` adds the absolute change of `distance` across one pixel
/// horizontally and one vertically, so the edge is about one pixel wide,
/// and up to about 1.4 pixels on diagonal edges.
///
/// Where `distance` does not change across neighbouring pixels, `fwidth` is
/// `0` and the edges become hard steps: `1` for
/// `-half_width < distance <= half_width`, `0` otherwise.
@must_use public fn sdf_stroke_coverage_fwidth_f32(distance: f32, half_width: f32) -> f32 {
    // `fwidth` can be zero, which `sdf_fill_coverage_f32` doesn't accept.
    let half = 0.5 * fwidth(distance);
    let grown = smoothstep_or_step_f32(-half, half, half_width - distance);
    let shrunk = smoothstep_or_step_f32(-half, half, -half_width - distance);
    // Rounding can make `shrunk` exceed `grown` by a few ULP for a very thin
    // line; clamp so coverage never falls below zero.
    return max(0.0, grown - shrunk);
}
