// Generated from src/shaders/draw/coverage.wesl.j2. Do not edit.
//! Compute exactly how much of a pixel a shape covers, for antialiased edges,
//! lines, boxes and polygons.
//!
//! Every function treats the pixel as a unit square centred at the origin,
//! from `-0.5` to `0.5` on both axes. Move and scale the shape into this
//! space first: subtract the pixel's centre from its positions, and measure
//! lengths in pixels. Coverage runs from `0` (the pixel shows none of the
//! shape) to `1` (fully covered). Use it as an alpha value.
//!
//! - [`half_plane_coverage`] covers one side of a straight edge.
//! - [`strip_coverage`] covers a straight line of a given width.
//! - [`box_coverage`] covers an axis-aligned box.
//! - [`segment_area_contribution`] gives one edge's share of a polygon's
//!   area inside the pixel. Add up all the edges of an outline.
//!
//! This function gives the coverage of a triangle, with its corners in
//! framebuffer coordinates. `position` is the centre of the pixel, such as
//! the `xy` of `@builtin(position)`:
//!
//! ```wesl
//! import nibe_gpu::draw::coverage::segment_area_contribution;
//!
//! fn triangle_coverage(a: vec2f, b: vec2f, c: vec2f, position: vec2f) -> f32 {
//!     let p = a - position;
//!     let q = b - position;
//!     let r = c - position;
//!     let area = segment_area_contribution(p, q)
//!         + segment_area_contribution(q, r)
//!         + segment_area_contribution(r, p);
//!     return min(abs(area), 1.0);
//! }
//! ```
//!
//! ### Shapes that share an edge
//!
//! The coverages of neighbouring shapes that share an edge add up to the
//! coverage of the two together. Drawing one after the other with alpha
//! blending does not add them: the background shows through as a faint seam.
//! For shapes of one colour, add the coverages first, then blend once.
//!
//! ### Coverage from a function that varies across the screen
//!
//! [`half_plane_coverage`] and [`strip_coverage`] describe an edge by a value
//! at the pixel's centre and its gradient: how much the value changes per
//! pixel along x and along y. The result is exact when the value changes at a
//! constant rate across the pixel, and an approximation when the edge curves.
//!
//! No function here takes derivatives, so all of them work in every shader
//! stage. Compute the gradient from a formula, or in a fragment shader use
//! `vec2f(dpdx(value), dpdy(value))`.
//!
//! ### Choosing between this module and `sdf::draw`
//!
//! Use this module when the area itself matters: thin lines that must keep
//! their weight, neighbouring shapes that must add up to a full pixel, edges
//! that must look equally sharp at every angle, or polygons.
//!
//! Use [`sdf_fill_coverage`](nibe_gpu::sdf::draw::sdf_fill_coverage) and its
//! neighbours to draw a shape from a signed distance alone. They need no
//! gradient, and you choose how soft the edge is. The edge follows a
//! smoothstep curve, which only approximates the covered area.

// Provenance: original Nibe code, derived from the area of a unit square cut by
// a line. The condition for applying a fill rule to a summed area follows the
// paper "Windfoil: Closed-Form Coverage for Real-Time and Differentiable Vector
// Graphics" (arXiv 2610.02468). No external code was used.
import nibe_gpu::geom::box::Box_2d_f32;

// Returns the fraction of the pixel farther than `s` along the gradient.
//
// Divide the edge function by the larger gradient component. Over the pixel it
// then has the distribution of `u + spread * v`, with `u` and `v` uniform in
// `[-0.5, 0.5]` and `spread` from 0 to 1. Its density is 1 near the centre and
// falls linearly to 0 across a ramp of width `spread` on either side, where the
// edge cuts off a corner of the pixel.
fn fraction_above(s: f32, spread: f32) -> f32 {
    // Measure inwards from the far end of the ramp, on the side nearer to `s`.
    let depth = 0.5 + 0.5 * spread - abs(s);
    let in_ramp = clamp(depth, 0.0, spread);

    // The whole ramp holds at most `spread / 2`, so the floor on the divisor
    // of 2^-24 changes the result by less than that.
    let tail = 0.5 * in_ramp * in_ramp / max(spread, 5.9604644775390625e-8)
        + max(depth - spread, 0.0);
    return select(tail, 1.0 - tail, s < 0.0);
}

/// Returns the fraction of the pixel on the side of a straight edge where a
/// linear function is zero or negative.
///
/// The function equals `value` at the pixel's centre and
/// `value + dot(gradient, p)` at a point `p` of the pixel. `gradient` is its
/// change per pixel along x and y. Scaling both by the same positive factor
/// gives the same coverage up to rounding, so `value` need not be a distance
/// in pixels.
///
/// The result is the exact area at every edge angle, within 2^-20 (about
/// 1e-6).
///
/// When both components of `gradient` are zero, the function is the same all
/// over the pixel: the result is `1` if `value <= 0`, and `0` otherwise.
///
/// For a softer edge, or when only a distance is known, use
/// [`sdf_fill_coverage`](nibe_gpu::sdf::draw::sdf_fill_coverage).
@must_use public fn half_plane_coverage(value: f32, gradient: vec2f) -> f32 {
    let slope = abs(gradient);
    let steepest = max(slope.x, slope.y);
    if steepest == 0.0 {
        return select(0.0, 1.0, value <= 0.0);
    }
    return fraction_above(value / steepest, min(slope.x, slope.y) / steepest);
}

/// Returns the fraction of the pixel covered by a straight line of constant
/// width: the area where a linear function is within `half_width` of zero.
///
/// The function equals `value` at the pixel's centre and
/// `value + dot(gradient, p)` at a point `p` of the pixel. `gradient` is its
/// change per pixel along x and y.
///
/// `half_width` must be nonnegative and in the same units as `value`. For a
/// width in pixels, pass a signed distance in pixels as `value`, with a
/// gradient of length `1`; or multiply half the width by `length(gradient)`.
///
/// The result is the exact area at every angle, within 2^-20 (about 1e-6).
/// Very thin lines fade smoothly and keep their proportions instead of
/// rounding to zero, except where an edge of the line passes within rounding
/// of a corner of the pixel. A line of zero width gives `0`.
///
/// When both components of `gradient` are zero, the function is the same all
/// over the pixel: the result is `1` if `abs(value) <= half_width` and
/// `half_width` is above zero, and `0` otherwise.
///
/// For softer edges, or when only a distance is known, use
/// [`sdf_stroke_coverage`](nibe_gpu::sdf::draw::sdf_stroke_coverage).
@must_use public fn strip_coverage(value: f32, gradient: vec2f, half_width: f32) -> f32 {
    // By symmetry, only the distance from the centre line matters.
    let centre = abs(value);
    let slope = abs(gradient);
    let steepest = max(slope.x, slope.y);
    if steepest == 0.0 {
        return select(0.0, 1.0, centre <= half_width && half_width > 0.0);
    }

    // Subtract before dividing, so a wide strip keeps an accurate near edge.
    let spread = min(slope.x, slope.y) / steepest;
    let near = (centre - half_width) / steepest;
    let far = (centre + half_width) / steepest;
    let thickness = 2.0 * half_width / steepest;

    // Where the density of `fraction_above` is linear over the whole strip,
    // multiply the thickness by the density at the centre line. Subtracting
    // two areas would lose a thin strip to rounding.
    let ramp_start = 0.5 - 0.5 * spread;
    let ramp_end = 0.5 + 0.5 * spread;
    if far <= ramp_start {
        return thickness;
    }
    if near >= ramp_start && far <= ramp_end {
        // Here `ramp_end > ramp_start`, so `spread` is above zero. Divide first:
        // a thin strip times a small distance could underflow.
        return thickness * (max(ramp_end - centre / steepest, 0.0) / spread);
    }

    return max(fraction_above(near, spread) - fraction_above(far, spread), 0.0);
}

/// Returns the fraction of the pixel covered by an axis-aligned `box`.
///
/// Give the box in pixels, relative to the pixel's centre. To do so, subtract
/// the centre from both corners, then divide by the pixel's size if the box
/// is in other units.
///
/// The result is the exact area, within 2^-22. A box thinner than a
/// pixel gives its true area, however small. A box with no width or no height
/// gives `0`, and so does an empty box, such as
/// [`box_empty`](nibe_gpu::geom::box::box_empty).
@must_use public fn box_coverage(box: Box_2d_f32) -> f32 {
    // Clamp the corners before subtracting, since the huge corners of
    // `box_empty` would overflow.
    let low = clamp(box.low, vec2f(-0.5), vec2f(0.5));
    let high = clamp(box.high, vec2f(-0.5), vec2f(0.5));

    // Clamp each axis before multiplying: a box empty on both axes would
    // otherwise give a positive product.
    let overlap = max(high - low, vec2f(0.0));
    return overlap.x * overlap.y;
}

/// Returns the signed area that the straight edge from `a` to `b` adds to the
/// part of a polygon inside the pixel.
///
/// Add the results for every edge of a closed outline, in order, including the
/// edge from the last corner back to the first. The sum is the outline's
/// area inside the pixel, positive when the corners run counterclockwise with
/// +y up. In framebuffer coordinates, where +y points down, the signs are
/// reversed: outlines that look counterclockwise on screen give a negative
/// sum.
///
/// Give `a` and `b` in pixels, relative to the pixel's centre. They can lie
/// anywhere, inside the pixel or outside.
///
/// The result is the area of the part of the pixel to the left of the edge,
/// within the range of y that the edge spans. It is positive when the edge goes
/// towards +y and negative when it goes towards −y.
///
/// - Edges to the right of the pixel still contribute, so don't skip them.
/// - Edges entirely to the left of, above, or below the pixel give `0`, as do
///   horizontal edges.
/// - Swapping `a` and `b` negates the result, so an edge shared by two polygons
///   with the same orientation cancels.
///
/// For a simple outline, one that never crosses or overlaps itself,
/// `min(abs(sum), 1.0)` is its coverage. The sum also handles holes that run
/// in the opposite direction to the outline around them.
///
/// Where outlines overlap within a pixel, the sum counts the shared area once
/// for each outline, and areas of opposite direction cancel. One number can't
/// tell these cases apart: a sum of `1` can mean a full pixel, or two outlines
/// covering the same half. The sum is therefore not enough to apply the nonzero
/// or even-odd fill rule there.
///
/// The winding number of a point is how many times the outlines go around it,
/// counting opposite directions as negative. While it takes at most two
/// neighbouring values within the pixel, such as `1` and `2`, the sum gives
/// the exact coverage:
///
/// - For the nonzero rule, use `min(abs(sum), 1.0)`.
/// - For the even-odd rule, use `min(r, 2.0 - r)` with `r = abs(sum) % 2.0`.
///
/// In other pixels, such as where an outline crosses itself, these formulas can
/// leave a visible seam or hole. Resolve the overlaps first, or test several
/// points in each pixel.
///
/// The result is within 2^-20 (about 1e-6) of the exact area when at least one
/// endpoint has both coordinates from `-1` to `1`. Otherwise, multiply this
/// bound by the larger of `abs(x)` and `abs(y)` for the endpoint where that is
/// smaller. The errors of all the edges add up in a sum.
@must_use public fn segment_area_contribution(a: vec2f, b: vec2f) -> f32 {
    // Work from the lower endpoint to the upper one, so that both directions
    // round the same way.
    let upwards = a.y <= b.y;
    let bottom = select(b, a, upwards);
    let top = select(a, b, upwards);

    // Clip to the pixel's rows. Edges with no height left end here, which also
    // keeps horizontal edges out of the division below. So do edges to the left
    // of the pixel, which rounding could otherwise move into it.
    let y_low = clamp(bottom.y, -0.5, 0.5);
    let y_high = clamp(top.y, -0.5, 0.5);
    if y_low == y_high || max(bottom.x, top.x) <= -0.5 {
        return 0.0;
    }

    // Find where the clipped edge starts and ends, measured from the pixel's
    // left side. Unclipped endpoints keep their exact position. Measure the
    // others from the endpoint nearer to the pixel's rows, since the rounding
    // error of `run` grows with the distance.
    let run = (top.x - bottom.x) / (top.y - bottom.y);
    let nearer = select(top, bottom, abs(bottom.y) < abs(top.y));
    let clipped_low = nearer.x + (y_low - nearer.y) * run;
    let clipped_high = nearer.x + (y_high - nearer.y) * run;
    let x_low = select(clipped_low, bottom.x, y_low == bottom.y) + 0.5;
    let x_high = select(clipped_high, top.x, y_high == top.y) + 0.5;

    // Average the width to the left of the edge, clamped to the pixel. The
    // average has a part that slopes across the pixel and a part beyond the
    // right side, where the width is 1.
    let left = min(x_low, x_high);
    let right = max(x_low, x_high);
    let inner_left = saturate(left);
    let inner_right = saturate(right);
    var width = inner_left;
    // This holds only when `right > left`, so the division is safe.
    if inner_right > inner_left {
        let sloped = 0.5 * (inner_right - inner_left) * (inner_left + inner_right);
        let full = max(right - max(left, 1.0), 0.0);
        width = (sloped + full) / (right - left);
    }

    let area = (y_high - y_low) * width;
    return select(-area, area, upwards);
}
