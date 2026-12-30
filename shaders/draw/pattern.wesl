// Generated from src/shaders/draw/pattern.wesl.j2. Do not edit.
//! Draw antialiased stripes, dashes, grid lines and checkerboards.
//!
//! Fine patterns can shimmer when a single pixel spans several details. These
//! functions average the pattern over the region a pixel covers, called its
//! footprint. This smooths edges and fades distant patterns towards their
//! average shade. Details about a pixel wide or smaller can still leave a
//! faint ripple.
//!
//! Use the coverage from `0` to `1` as alpha or to `mix` two colours. The cost
//! stays the same however many cells fit in a pixel.
//!
//! ### Finding the footprint
//!
//! Measure the full width of a pixel along each pattern axis in the same units
//! as the position. This fragment shader estimates those widths from the
//! changes in position between neighbouring fragments.
//!
//! ```wesl
//! import nibe_gpu::draw::pattern::{checkerboard_coverage, grid_coverage};
//!
//! @fragment
//! fn main(@location(0) uv: vec2f) -> @location(0) vec4f {
//!     // Measure eight cells per UV unit before wrapping or branching.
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
//! For a simpler estimate, use `fwidth(position)`. It blurs rotated patterns
//! more.
//!
//! - Compute `dpdx`, `dpdy` or `fwidth` before branching on per-pixel values.
//!   These operations compare neighbouring fragments, so all must reach the
//!   call in uniform control flow. You can call the pattern functions inside
//!   branches.
//! - Take derivatives before wrapping the position with `fract`. A jump at a
//!   seam gives an oversized footprint that can leave a visible line.
//! - In other shader stages, use the known scale, such as the number of cells
//!   per pixel.
//!
//! ### How rotation affects the average
//!
//! The average is exact up to rounding for rectangles aligned with the pattern
//! axes. Rotation or shear can make the pixel slant across the pattern. In
//! that case `fwidth` gives the enclosing rectangle, which can blur details.
//! The example uses a smaller rectangle that usually gives a closer estimate.
//!
//! ### Large worlds
//!
//! Far from the origin, `f32` positions lose fine detail. Before losing
//! precision, shift the origin near the camera by subtracting whole cell
//! counts. For checkerboards, the two counts must add up to an even number to
//! keep the colours from swapping.

// Provenance: original Nibe code.

// Returns the fraction of a positive interval of length `footprint` covered by
// bars of width `width`, one per unit cell.
//
// An interval at most one cell long can overlap two bars. Each margin measures
// the centre's signed distance from an edge, positive on the bar's side.
//
// - `nearest` uses the closer edge of the first bar.
// - `next` uses the edge of the other bar facing the first. Its far edge must
//   be at least half a cell from the centre.
fn average_bars(nearest: f32, next: f32, width: f32, footprint: f32) -> f32 {
    // Round to the nearest even number of cells to remove equal numbers from
    // both ends. Each contributes `width`. The remainder lies in [-1, 1]. A
    // negative remainder means we must subtract the excess coverage.
    let whole = 2.0 * round(0.5 * footprint);
    let rest = footprint - whole;
    let length = abs(rest);

    // Use distances within a cell to keep narrow overlaps accurate.
    let half = 0.5 * length;
    let overlap = clamp(half + nearest, 0.0, min(length, width)) + clamp(half + next, 0.0, length);

    // Division can round a full overlap to just above 1.
    return saturate((whole * width + sign(rest) * overlap) / footprint);
}

// Returns the exact signed offset of `position` from the nearest integer. The
// clamp leaves the value unchanged and stops the compiler from combining the
// subtraction with later arithmetic. That rewrite can lose the fractional part
// of large positions.
fn offset_from_integer(position: f32) -> f32 {
    return clamp(position - round(position), -0.5, 0.5);
}

/// Returns the fraction of a pixel covered by stripes. Each cycle starts at an
/// integer `position` and lasts one unit.
///
/// - `duty` is the fraction of each cycle covered by a stripe, from `0` to
///   `1`. For example, `0.25` covers the first quarter of every cycle.
/// - `footprint` is the nonnegative width of the pixel in cycles, centred on
///   `position`.
///
/// Coverage averages over the footprint. It equals `duty` for any positive
/// whole number of cycles and approaches `duty` as the footprint grows.
///
/// A zero footprint samples one point. A stripe includes its start and
/// excludes its end. Points on a stripe give `1` and others give `0`. A duty
/// of `0` covers nothing and `1` covers everything.
///
/// For dashes, divide both the distance along the line and the footprint by
/// the combined length of one dash and one gap. Set `duty` to the dash's share
/// of that length.
///
/// For the stored `f32` position, the error is at most about 1e-6 plus the
/// effect of shifting stripe edges by up to 2^-24 of a cycle. This holds at
/// any distance from zero.
@must_use public fn stripe_coverage(position: f32, duty: f32, footprint: f32) -> f32 {
    // Relative to the nearest integer, the two candidate stripes start at 0
    // and −1 and end at `duty` and `duty - 1` respectively.
    let offset = offset_from_integer(position);
    let previous_end = duty - 1.0;

    if footprint == 0.0 {
        let on_stripe = offset >= 0.0 && offset < duty;
        return select(0.0, 1.0, on_stripe || offset < previous_end);
    }
    return average_bars(min(offset, duty - offset), previous_end - offset, duty, footprint);
}

// Averages coverage along one axis for lines of width `line_width` centred on
// integers.
fn line_coverage(position: f32, line_width: f32, footprint: f32) -> f32 {
    let offset = offset_from_integer(position);
    let half_width = 0.5 * line_width;

    if footprint == 0.0 {
        // An offset of 0.5 falls on a line only at width 1, where the next
        // line starts.
        let on_line = offset >= -half_width && offset < half_width;
        return select(0.0, 1.0, on_line || 1.0 - offset <= half_width);
    }

    // Only the closer neighbour can overlap. Write its margin
    // `half_width + distance - 1` as a sum of nonpositive terms to avoid
    // cancellation.
    let distance = abs(offset);
    let next = (half_width - 0.5) + (distance - 0.5);
    return average_bars(half_width - distance, next, line_width, footprint);
}

/// Returns the fraction of a pixel covered by grid lines centred on integer
/// coordinates. Intersections count once.
///
/// - `line_width` gives each full width in cells, from `0` to `1`. Use
///   `line_width.x` for lines at integer `position.x` and `line_width.y` for
///   lines at integer `position.y`.
/// - `footprint` gives the width and height of the pixel in cells, centred on
///   `position`. Both components must be nonnegative.
///
/// Coverage averages over this rectangle. As both dimensions grow, it
/// approaches $`x + y - xy`$, where $`x`$ and $`y`$ are the two line widths.
///
/// A zero footprint on either axis samples one coordinate there. Each line
/// includes its lower coordinate and excludes its upper one. A width of `1`
/// covers everything. Set one width to `0` to hide those lines and draw only
/// the other set.
///
/// For the stored `f32` coordinates, the error is at most about 1e-6 plus the
/// effect of shifting line edges by up to 2^-24 of a cell. This holds at any
/// distance from the origin.
@must_use public fn grid_coverage(position: vec2f, line_width: vec2f, footprint: vec2f) -> f32 {
    let x = line_coverage(position.x, line_width.x, footprint.x);
    let y = line_coverage(position.y, line_width.y, footprint.y);

    // The footprint is a rectangle, so the uncovered fractions multiply.
    return saturate(x + y * (1.0 - x));
}

/// Returns the fraction of a pixel covered by the "on" squares of a
/// checkerboard. Each square spans one unit. Scale `position` to change the
/// cell size.
///
/// A cell is on if its integer coordinates add up to an even number. The cell
/// from `(0, 0)` to `(1, 1)` is on and its four direct neighbours are off.
///
/// Pass the pixel's width and height in cells as `footprint`. Both must be
/// nonnegative. Coverage averages over this rectangle centred on `position`.
/// It approaches `0.5` as the footprint grows and equals `0.5` whenever either
/// dimension spans a positive even number of cells.
///
/// A zero footprint on either axis samples one coordinate there. At a boundary
/// the cell with the higher coordinate owns the point.
///
/// For the stored `f32` coordinates, the error is at most about 1e-6 plus the
/// effect of shifting cell edges by up to 2^-23 of a cell. This holds at any
/// distance from the origin.
@must_use public fn checkerboard_coverage(position: vec2f, footprint: vec2f) -> f32 {
    // Even cells form stripes that repeat every two cells along each axis.
    let x = stripe_coverage(0.5 * position.x, 0.5, 0.5 * footprint.x);
    let y = stripe_coverage(0.5 * position.y, 0.5, 0.5 * footprint.y);

    // The sum is even where both coordinates are even or both are odd.
    return saturate(x * y + (1.0 - x) * (1.0 - y));
}
