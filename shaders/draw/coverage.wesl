// Generated from src/shaders/draw/coverage.wesl.j2. Do not edit.
//! Measure the exact fraction of a pixel covered by an edge, line, box or
//! polygon. Use this fraction as alpha to smooth the shape's edges. A value of
//! `0` leaves the pixel untouched and `1` covers it completely.
//!
//! Work in pixels with the current pixel's centre at the origin. Subtract that
//! centre from each position and convert lengths to pixels. The pixel then
//! spans `-0.5` to `0.5` on each axis.
//!
//! - [`half_plane_coverage`] covers one side of a straight edge.
//! - [`strip_coverage`] covers a straight line of a given width.
//! - [`box_coverage`] covers an axis-aligned box.
//! - [`segment_area_contribution`] gives one edge's share of a polygon's
//!   area inside the pixel. Add up all the edges of an outline.
//!
//! For example, pass the triangle's corners in framebuffer coordinates and the
//! pixel centre as `position`. In a fragment shader, use the `xy` components
//! of `@builtin(position)` for the centre.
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
//! When two shapes meet along an edge, their coverages add up to the coverage
//! of the combined shape. Blending them separately can leave a faint seam of
//! background colour. If both shapes have the same colour, add their coverages
//! and blend once.
//!
//! ### Describing an edge
//!
//! For [`half_plane_coverage`] and [`strip_coverage`], give the value of a
//! function at the pixel centre and its gradient. The gradient tells you how
//! much the value changes per pixel along x and y. Coverage is exact when the
//! rate of change is constant across the pixel. For curved edges it is
//! approximate.
//!
//! These functions work in every shader stage because they take no
//! derivatives. Calculate the gradient directly or use
//! `vec2f(dpdx(value), dpdy(value))` in a fragment shader.
//!
//! ### Choosing between this module and `sdf::draw`
//!
//! Use exact areas to keep thin lines visible, make adjoining shapes fill a
//! pixel, keep edges equally sharp at every angle or draw polygons.
//!
//! If you know only the signed distance or want to control edge softness, use
//! [`sdf_fill_coverage`](nibe_gpu::sdf::draw::sdf_fill_coverage) or a related
//! function in `sdf::draw`. These approximate coverage with a `smoothstep`
//! curve and need no gradient.

// Provenance: original Nibe code, derived from the area of a unit square cut by
// a line. The condition for applying a fill rule to a summed area follows the
// paper "Windfoil: Closed-Form Coverage for Real-Time and Differentiable Vector
// Graphics" (arXiv 2610.02468). No external code was used.
import nibe_gpu::geom::box::Box_2d_f32;

// Returns the fraction of the pixel beyond `s` along the gradient.
//
// After dividing by the largest absolute gradient component, the coordinate
// along the gradient is distributed like `u + spread * v`. Here `u` and `v`
// are independent and uniform on [-0.5, 0.5], and `spread` runs from 0 to 1.
// The density is 1 in the middle. At either end it falls linearly to zero over
// a width of `spread` as the edge cuts across a corner.
fn fraction_above(s: f32, spread: f32) -> f32 {
    // Measure from the nearer end of the distribution towards the centre.
    let depth = 0.5 + 0.5 * spread - abs(s);
    let in_ramp = clamp(depth, 0.0, spread);

    // Each ramp has area `spread / 2`. Using a minimum divisor of 2^-24
    // changes the result by less than 2^-24 and avoids division by zero.
    let tail = 0.5 * in_ramp * in_ramp / max(spread, 5.9604644775390625e-8)
        + max(depth - spread, 0.0);
    return select(tail, 1.0 - tail, s < 0.0);
}

/// Returns the fraction of the pixel where a linear function is zero or
/// negative. Its zero line marks the edge.
///
/// Pass the function's value at the pixel centre as `value` and its change per
/// pixel along x and y as `gradient`. At offset `p` the function is
/// `value + dot(gradient, p)`. You can use any units. Multiplying both inputs
/// by the same positive factor preserves coverage up to rounding.
///
/// The error is at most 2^-20 (about 1e-6) at any angle. A zero gradient makes
/// the value constant across the pixel, so coverage is `1` if `value <= 0` and
/// `0` otherwise.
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
/// width. The line covers points where a linear function is within
/// `half_width` of zero.
///
/// Pass the function's value at the pixel centre as `value` and its change per
/// pixel along x and y as `gradient`. At offset `p` the function is
/// `value + dot(gradient, p)`.
///
/// Use a nonnegative `half_width` in the same units as `value`. To specify it
/// in pixels, use a signed distance in pixels and a unit gradient. For other
/// gradients, multiply the half width in pixels by `length(gradient)`.
///
/// The error is at most 2^-20 (about 1e-6) at any angle. Even very thin lines
/// fade in proportion to their width without rounding away, except when an
/// edge passes within rounding distance of a pixel corner.
///
/// A zero width always gives `0`. For a positive width and zero gradient,
/// coverage is `1` if `abs(value) <= half_width` and `0` otherwise.
///
/// For softer edges, or when only a distance is known, use
/// [`sdf_stroke_coverage`](nibe_gpu::sdf::draw::sdf_stroke_coverage).
@must_use public fn strip_coverage(value: f32, gradient: vec2f, half_width: f32) -> f32 {
    // Reflect the strip so its centreline lies on the positive side.
    let centre = abs(value);
    let slope = abs(gradient);
    let steepest = max(slope.x, slope.y);
    if steepest == 0.0 {
        return select(0.0, 1.0, centre <= half_width && half_width > 0.0);
    }

    // Subtract before scaling to locate the near edge of a wide strip
    // accurately.
    let spread = min(slope.x, slope.y) / steepest;
    let near = (centre - half_width) / steepest;
    let far = (centre + half_width) / steepest;
    let thickness = 2.0 * half_width / steepest;

    // If the density is constant or linear across the strip, its average is
    // the density at the centreline. Multiply by the thickness to avoid losing
    // thin strips when subtracting nearly equal areas.
    let ramp_start = 0.5 - 0.5 * spread;
    let ramp_end = 0.5 + 0.5 * spread;
    if far <= ramp_start {
        return thickness;
    }
    if near >= ramp_start && far <= ramp_end {
        // The first test ruled out `far <= ramp_start`, so `spread` is
        // positive. Divide first to avoid underflow for thin strips near a
        // corner.
        return thickness * (max(ramp_end - centre / steepest, 0.0) / spread);
    }

    return max(fraction_above(near, spread) - fraction_above(far, spread), 0.0);
}

/// Returns the fraction of the pixel covered by an axis-aligned `box`.
///
/// Subtract the pixel centre from both corners. If the coordinates use other
/// units, divide each component by the pixel size along that axis.
///
/// The error is at most 2^-22. Even a box narrower than one pixel contributes
/// its actual area. A box with zero width or height gives `0`, as does an
/// empty box such as [`box_empty`](nibe_gpu::geom::box::box_empty).
@must_use public fn box_coverage(box: Box_2d_f32) -> f32 {
    // Clip before subtracting to avoid overflow for `box_empty`.
    let low = clamp(box.low, vec2f(-0.5), vec2f(0.5));
    let high = clamp(box.high, vec2f(-0.5), vec2f(0.5));

    // Discard negative lengths separately so two negatives cannot give a
    // positive area.
    let overlap = max(high - low, vec2f(0.0));
    return overlap.x * overlap.y;
}

/// Returns the signed area that the polygon edge from `a` to `b` contributes
/// inside the pixel. Give both endpoints in pixels relative to the pixel
/// centre. Either can lie outside the pixel.
///
/// Walk around the outline and add the contributions in order. Include the
/// edge back to the first corner. With +y up, a counter-clockwise outline gives
/// a positive sum. In framebuffer coordinates (+y down), an outline that
/// looks counter-clockwise on screen gives a negative sum.
///
/// For an outline that never crosses or overlaps itself, use
/// `min(abs(sum), 1.0)` as coverage. Trace holes in the opposite direction to
/// the surrounding outline.
///
/// Each edge contributes the area to its left (smaller x) within the range of
/// y it spans. Travel towards +y adds area and travel towards −y subtracts it.
///
/// - Include edges to the right of the pixel. They still contribute.
/// - Horizontal edges contribute `0`, as do edges entirely to the left, above
///   or below.
/// - Reversing an edge negates its contribution. A shared edge cancels when
///   both polygons have the same orientation.
///
/// Overlapping outlines count the shared area once per outline. Opposite
/// directions cancel. A sum of `1` could mean a full pixel or two outlines
/// covering the same half. In general the sum alone cannot resolve overlaps
/// for either the nonzero or the even-odd fill rule.
///
/// A point's winding number counts how many times the outlines go round it,
/// counting opposite turns negatively. If the pixel contains at most two
/// consecutive winding numbers, such as `1` and `2`, these rules give exact
/// coverage.
///
/// - For nonzero fill, use `min(abs(sum), 1.0)`.
/// - For even-odd fill, set `r = abs(sum) % 2.0` and use `min(r, 2.0 - r)`.
///
/// Otherwise, for example at a self-crossing, these formulas can leave seams
/// or holes. Resolve overlaps first or sample several points per pixel.
///
/// The error per edge is at most 2^-20 (about 1e-6) if either endpoint has
/// both coordinates between `-1` and `1` inclusive. Otherwise, compute
/// `max(abs(x), abs(y))` for each endpoint and multiply the bound by the
/// smaller result. Add the bounds for all edges to bound the error in the sum.
@must_use public fn segment_area_contribution(a: vec2f, b: vec2f) -> f32 {
    // Use increasing y in both directions so reversing an edge preserves
    // rounding.
    let upwards = a.y <= b.y;
    let bottom = select(b, a, upwards);
    let top = select(a, b, upwards);

    // Clip in y and skip edges with no height to avoid division by zero.
    // Reject edges wholly to the left before rounding can move them inside.
    let y_low = clamp(bottom.y, -0.5, 0.5);
    let y_high = clamp(top.y, -0.5, 0.5);
    if y_low == y_high || max(bottom.x, top.x) <= -0.5 {
        return 0.0;
    }

    // Measure x from the pixel's left edge. Keep unclipped endpoints exact.
    // For clipped ends, interpolate from the endpoint closer in y to reduce
    // the error from rounding `run`.
    let run = (top.x - bottom.x) / (top.y - bottom.y);
    let nearer = select(top, bottom, abs(bottom.y) < abs(top.y));
    let clipped_low = nearer.x + (y_low - nearer.y) * run;
    let clipped_high = nearer.x + (y_high - nearer.y) * run;
    let x_low = select(clipped_low, bottom.x, y_low == bottom.y) + 0.5;
    let x_high = select(clipped_high, top.x, y_high == top.y) + 0.5;

    // Average the width to the left of the edge. It grows linearly inside the
    // pixel and stays at 1 beyond the right side.
    let left = min(x_low, x_high);
    let right = max(x_low, x_high);
    let inner_left = saturate(left);
    let inner_right = saturate(right);
    var width = inner_left;
    // Different clipped values imply `right > left`, so division is safe.
    if inner_right > inner_left {
        let sloped = 0.5 * (inner_right - inner_left) * (inner_left + inner_right);
        let full = max(right - max(left, 1.0), 0.0);
        width = (sloped + full) / (right - left);
    }

    let area = (y_high - y_low) * width;
    return select(-area, area, upwards);
}
