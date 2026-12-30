// Generated from src/shaders/draw/pattern.wesl.j2. Do not edit.
//! Draw antialiased stripes, dashes, grid lines and checkerboards.
//!
//! Sampling a repeating pattern once per pixel makes it shimmer when its
//! details are smaller than a pixel. These functions instead average the
//! pattern over the area that a pixel covers, called its footprint. Edges
//! come out antialiased, and a distant pattern fades towards its average
//! shade. This greatly reduces aliasing, but can leave a faint ripple where
//! the details are close to the size of a pixel or smaller.
//!
//! The result is a coverage from `0` to `1`. Use it as an alpha value, or to
//! `mix` between two colours. The cost is the same however many cells the
//! footprint covers.
//!
//! ### Finding the footprint
//!
//! The footprint is the full width that a pixel covers on each pattern axis,
//! in the same units as the position. In a fragment shader, combine the
//! derivatives of the pattern position along each axis:
//!
//! ```wesl
//! import nibe_gpu::draw::pattern::{checkerboard_coverage, grid_coverage};
//!
//! @fragment
//! fn main(@location(0) uv: vec2f) -> @location(0) vec4f {
//!     // Eight cells across the surface, before any wrapping or branching.
//!     let position = uv * 8.0;
//!     let dx = dpdx(position);
//!     let dy = dpdy(position);
//!     let footprint = vec2f(length(vec2f(dx.x, dy.x)), length(vec2f(dx.y, dy.y)));
//!
//!     let checks = checkerboard_coverage(position, footprint);
//!     let lines = grid_coverage(position, vec2f(0.05), footprint);
//!     let colour = mix(vec3f(0.2), vec3f(0.8), checks);
//!     return vec4f(mix(colour, vec3f(0.0), lines), 1.0);
//! }
//! ```
//!
//! `fwidth(position)` is a simpler choice that blurs rotated patterns more.
//!
//! - Call `dpdx`, `dpdy` and `fwidth` in uniform control flow, before any
//!   branch that depends on per-pixel values. They compare neighbouring
//!   fragments, so those fragments must all make the call. The functions in
//!   this module can be called anywhere.
//! - Take derivatives of the continuous position. A position wrapped with
//!   `fract` jumps at each seam, which gives a huge footprint and a visible
//!   line there.
//!
//! In other shader stages, compute the footprint from the known scale, such as
//! the number of cells per pixel.
//!
//! ### Exactness
//!
//! The averages are exact, up to rounding, for a footprint that is a rectangle
//! aligned with the pattern axes. On a rotated or sheared surface, a pixel
//! covers a slanted shape, so any rectangle is an approximation. `fwidth`
//! gives the size of the rectangle around that shape, which blurs more than
//! necessary. The lengths in the example give a smaller rectangle that is
//! usually closer to the true average.
//!
//! ### Large worlds
//!
//! Far from the origin, an `f32` position is too coarse for fine detail.
//! Before that precision is lost, subtract a whole number of cells near the
//! camera from the position. For a checkerboard, the numbers subtracted from
//! `x` and `y` must add up to an even number, or the colours swap.

// Provenance: original Nibe code.

// Returns the average of a pattern of bars, one per unit cell, over an interval
// of positive length `footprint`.
//
// `width` is the width of each bar. An interval of length 1 or less can reach
// two bars. The margins locate the centre of the interval relative to them,
// as the signed distance to an edge, positive on the bar's side:
//
// - `nearest` is the margin for one bar, from the closer of its two edges.
// - `next` is the margin for the other bar, from the edge that faces the first
//   bar. Its far edge must be at least half a cell from the centre.
fn average_bars(nearest: f32, next: f32, width: f32, footprint: f32) -> f32 {
    // Remove an even number of whole cells, half from each end, so the centre
    // stays put. Each removed cell holds exactly `width`. The rest is between
    // -1 and 1; a negative rest means that too many cells were removed.
    let whole = 2.0 * round(0.5 * footprint);
    let rest = footprint - whole;
    let length = abs(rest);

    // Measure the overlap with each bar from the margins. Differences of
    // positions within the cell keep narrow footprints accurate.
    let half = 0.5 * length;
    let overlap = clamp(half + nearest, 0.0, min(length, width)) + clamp(half + next, 0.0, length);

    // Division can round a full overlap to just above 1.
    return saturate((whole * width + sign(rest) * overlap) / footprint);
}

// Returns the signed distance from the nearest integer to `position`. The
// subtraction is exact. The clamp never changes the value: it stops the
// compiler from merging the subtraction with later arithmetic, which would
// lose the fraction of large positions.
fn offset_from_integer(position: f32) -> f32 {
    return clamp(position - round(position), -0.5, 0.5);
}

/// Returns how much of a pixel is covered by stripes that repeat once per unit
/// of `position`.
///
/// - `duty` is the covered fraction of each cycle, from `0` to `1`. The stripe
///   starts at each integer: with a duty of `0.25`, it covers `0` to `0.25`,
///   `1` to `1.25`, and so on.
/// - `footprint` is the width of the pixel in cycles, centred on `position`.
///   It must not be negative.
///
/// The result is the average over the footprint. It is `duty` when the
/// footprint is a positive whole number of cycles, and approaches `duty` as
/// the footprint grows.
///
/// A footprint of `0` samples a single point: `1` on the stripe and `0` off
/// it. The start of each stripe counts as covered and its end does not, so a
/// duty of `0` gives `0` everywhere and a duty of `1` gives `1` everywhere.
///
/// For regular dashes along a line, divide the distance along the line by the
/// length of one dash and gap, and divide its footprint by the same length.
/// `duty` is then the dash's share of that length.
///
/// The error is at most about `1e-6`, plus the effect of moving the stripe's
/// edges by up to 2^-24 of a cycle. This holds at any distance from zero, for
/// `position` as stored in an `f32`.
@must_use public fn stripe_coverage(position: f32, duty: f32, footprint: f32) -> f32 {
    // The stripes within reach run from 0 to `duty` and from -1 to `duty - 1`.
    let offset = offset_from_integer(position);
    let previous_end = duty - 1.0;

    if footprint == 0.0 {
        let on_stripe = offset >= 0.0 && offset < duty;
        return select(0.0, 1.0, on_stripe || offset < previous_end);
    }
    return average_bars(min(offset, duty - offset), previous_end - offset, duty, footprint);
}

// Returns the average coverage along one axis of lines of width `line_width`
// centred on the integers.
fn line_coverage(position: f32, line_width: f32, footprint: f32) -> f32 {
    let offset = offset_from_integer(position);
    let half_width = 0.5 * line_width;

    if footprint == 0.0 {
        // Halfway between integers, `offset` can be 0.5. Only lines of width 1
        // reach it, and there it is the start of the next line.
        let on_line = offset >= -half_width && offset < half_width;
        return select(0.0, 1.0, on_line || 1.0 - offset <= half_width);
    }

    // By symmetry, only the line on the near side can be the second one. Its
    // margin is `half_width + distance - 1`, written as two terms that are
    // never positive, so they can't cancel.
    let distance = abs(offset);
    let next = (half_width - 0.5) + (distance - 0.5);
    return average_bars(half_width - distance, next, line_width, footprint);
}

/// Returns how much of a pixel is covered by the lines of a grid with one line
/// centred on every integer of each axis.
///
/// - `line_width` is the full width of the lines as a fraction of a cell, from
///   `0` to `1`. Its `x` applies to the lines at whole values of `position.x`,
///   and its `y` to those at whole values of `position.y`.
/// - `footprint` is the size of the pixel in cells along each axis, centred on
///   `position`. Neither component may be negative.
///
/// The result is the average over the rectangular footprint. Places where two
/// lines cross count once. As the footprint grows in both axes, the result
/// approaches `x + y - x * y`, where `x` and `y` are the two line widths.
///
/// An axis with a footprint of `0` is sampled at a single point. The lower edge
/// of each line counts as covered and the upper edge does not, so lines of
/// width `0` are never visible and lines of width `1` cover everything.
///
/// To draw the lines of one axis only, set the other line width to `0`.
///
/// The error is at most about `1e-6`, plus the effect of moving the edges of
/// the lines by up to 2^-24 of a cell. This holds at any distance from the
/// origin, for `position` as stored in `f32` components.
@must_use public fn grid_coverage(position: vec2f, line_width: vec2f, footprint: vec2f) -> f32 {
    let x = line_coverage(position.x, line_width.x, footprint.x);
    let y = line_coverage(position.y, line_width.y, footprint.y);

    // The footprint is a rectangle, so the uncovered fractions multiply.
    return saturate(x + y * (1.0 - x));
}

/// Returns how much of a pixel is covered by the "on" squares of a checkerboard
/// with cells of size 1.
///
/// A cell is on when its integer coordinates add up to an even number. The
/// cell from `(0, 0)` to `(1, 1)` is on, and its four direct neighbours are
/// off. Scale `position` to change the size of the cells.
///
/// `footprint` is the size of the pixel in cells along each axis, centred on
/// `position`. Neither component may be negative.
///
/// The result is the average over the rectangular footprint. It is `0.5` when
/// the footprint is a positive even number of cells along either axis, and
/// approaches `0.5` as the footprint grows.
///
/// An axis with a footprint of `0` is sampled at a single point. A point on the
/// boundary between two cells belongs to the cell with the higher coordinate.
///
/// The error is at most about `1e-6`, plus the effect of moving the cell edges
/// by up to 2^-23 of a cell. This holds at any distance from the origin, for
/// `position` as stored in `f32` components.
@must_use public fn checkerboard_coverage(position: vec2f, footprint: vec2f) -> f32 {
    // Along each axis, find the fraction of the footprint in even cells: a
    // stripe pattern with a period of two cells.
    let x = stripe_coverage(0.5 * position.x, 0.5, 0.5 * footprint.x);
    let y = stripe_coverage(0.5 * position.y, 0.5, 0.5 * footprint.y);

    // The sum is even where both coordinates are even or both are odd.
    return saturate(x * y + (1.0 - x) * (1.0 - y));
}
