// Generated from src/shaders/noise/split.wesl.j2. Do not edit.
//! Split coordinates: positions held as an integer lattice cell plus a
//! fraction within that cell.
//!
//! An `f32` position loses detail as it grows: at 2^20 its spacing is already
//! 1/8. A split coordinate keeps the fraction at full precision however far the
//! cell is from the origin, so noise sampled from it looks the same everywhere.
//! `nibe_gpu::noise::gradient`, `nibe_gpu::noise::value`,
//! `nibe_gpu::noise::cellular` and `nibe_gpu::noise::fractal` accept split
//! coordinates directly.
//!
//! - Build one from a small position with [`split_from`], or from a cell you
//!   already know plus a local offset with [`split_from_parts`].
//! - Move it with [`split_translate`], mirror it with [`split_negate`], and
//!   double it exactly with [`split_double`], as for each octave of a [fractal sum](https://en.wikipedia.org/wiki/Fractional_Brownian_motion).
//! - Convert back with [`split_to`], which rounds to `f32`.
//!
//! ```wesl
//! import nibe_gpu::noise::split::{Split_2d, split_double_2d, split_from_parts_2d, split_translate_2d};
//!
//! // World chunks are 256 cells square.
//! const cells_per_chunk = 256i;
//!
//! // Returns the position `local` cells into chunk `chunk`, at twice the
//! // frequency and shifted by half a cell.
//! fn next_octave(chunk: vec2i, local: vec2f) -> Split_2d {
//!     let p = split_from_parts_2d(chunk * cells_per_chunk, local);
//!     return split_translate_2d(split_double_2d(p), vec2f(0.5));
//! }
//! ```
//!
//! Every split coordinate holds a fraction at least `0` and below `1` in every
//! component, so the cell is the floor of the position it represents. Cells
//! are `i32`.

// Provenance: original Nibe code.

/// A position split into the integer lattice cell holding it and the fraction
/// of the way through that cell. The position is `cell + fraction`.
/// @family Split
/// @variant dim=2d
public struct Split_2d {
    /// The lattice cell: the floor of the position.
    cell: vec2i,

    /// The position within `cell`, at least `0` and below `1` in every component.
    fraction: vec2f,
}

/// Returns the split coordinate `cell + offset`, with `offset` of any size or
/// sign: its whole part moves to the cell and the rest becomes the fraction.
///
/// Requires, in every component:
/// - `offset` whose floor is itself in the `i32` range;
/// - `cell + floor(offset)` from the `i32` minimum to one below the `i32`
///   maximum, so a carry of one more cell still fits.
///
/// The position `cell + fraction` is within 2^-23 of `cell + offset`. The
/// fraction can round: an `offset` component just below `0` can give a fraction
/// that rounds up to `1`, and the result then moves to the next cell with a
/// fraction of `0`.
///
/// @family split_from_parts
/// @variant dim=2d
@must_use public fn split_from_parts_2d(cell: vec2i, offset: vec2f) -> Split_2d {
    let whole = floor(offset);
    // Rounding, reassociation or flushing can leave `offset - whole` slightly
    // outside [0, 1): just below 0, or exactly 1 for a tiny negative offset.
    // Clamping below and carrying above both move the position by at most
    // that rounding.
    let fraction = max(offset - whole, vec2f(0.0));
    let wrap = fraction >= vec2f(1.0);
    return Split_2d(
            cell + vec2i(whole) + select(vec2i(0i), vec2i(1i), wrap),
            select(fraction, vec2f(0.0), wrap),
        );
}

/// Returns `position` as a split coordinate.
///
/// Requires `position` whose floor is in the `i32` range and below the
/// `i32` maximum in every component. The position `cell + fraction` is within
/// 2^-23 of `position`, as [`split_from_parts`] describes.
///
/// Positions far from the origin have already lost detail as `f32` values.
/// To keep it, build the coordinate from a cell and a local offset with
/// `split_from_parts`.
///
/// @family split_from
/// @variant dim=2d
@must_use public fn split_from_2d(position: vec2f) -> Split_2d {
    return split_from_parts_2d(vec2i(0i), position);
}

/// Returns `split` as an `f32` position, `cell + fraction`, rounded to `f32`.
///
/// The result loses detail as the cell grows: beyond 2^24 it can't hold the
/// fraction at all.
///
/// @family split_to
/// @variant dim=2d
@must_use public fn split_to_2d(split: Split_2d) -> vec2f {
    return vec2f(split.cell) + split.fraction;
}

/// Returns `split` doubled.
///
/// Doubling moves the fraction's carry into the cell, so the result's cell is
/// `2 * cell` or `2 * cell + 1`. Use it to step a fractal sum from one octave to
/// the next. The result is exact when the fraction is a normal `f32` or zero;
/// a subnormal fraction may flush to zero first.
///
/// Requires every cell component from `-2^30` to `2^30 - 1`, so the result
/// stays in the `i32` range. Each doubling halves that range, so `n` doublings
/// require cells within `-2^(31 - n)` to `2^(31 - n) - 1`.
///
/// @family split_double
/// @variant dim=2d
@must_use public fn split_double_2d(split: Split_2d) -> Split_2d {
    // For a normal fraction below 1, doubling is exact and stays below 2, and
    // subtracting a carry of 1 from a value in [1, 2) is exact.
    let doubled = 2.0 * split.fraction;
    let carry = floor(doubled);
    return Split_2d(2 * split.cell + vec2i(carry), doubled - carry);
}

/// Returns `split` moved by `offset`.
///
/// Requires, in every component:
/// - `offset` whose floor is itself in the `i32` range;
/// - `split.cell + floor(offset)` from the `i32` minimum to one below the
///   `i32` maximum, so a carry of one more cell still fits.
///
/// The result's position is within 2^-21 of `split` plus `offset`, however far
/// the cell is from the origin.
///
/// @family split_translate
/// @variant dim=2d
@must_use public fn split_translate_2d(split: Split_2d, offset: vec2f) -> Split_2d {
    // Split the offset first, so the sum of the two fractions stays in [0, 2).
    let moved = split_from_parts_2d(split.cell, offset);
    return split_from_parts_2d(moved.cell, split.fraction + moved.fraction);
}

/// Returns the split coordinate of `-(cell + fraction)`.
///
/// Where a fraction component is `0`, the result's cell is `-cell` with a
/// fraction of `0`. Elsewhere it is usually `-cell - 1` with a fraction of
/// `1 - fraction`, rounded to `f32`. When that rounds to `1`, as it can for a
/// fraction below 2^-24, the result is `-cell` with a fraction of `0` instead.
/// Either way the position is within 2^-23 of the exact negation.
///
/// Requires every cell component above the `i32` minimum.
///
/// @family split_negate
/// @variant dim=2d
@must_use public fn split_negate_2d(split: Split_2d) -> Split_2d {
    // `~cell` is `-cell - 1` with no overflow; a fraction of `1 - 0` then wraps.
    return split_from_parts_2d(~split.cell, vec2f(1.0) - split.fraction);
}

/// A position split into the integer lattice cell holding it and the fraction
/// of the way through that cell. The position is `cell + fraction`.
/// @family Split
/// @variant dim=3d
public struct Split_3d {
    /// The lattice cell: the floor of the position.
    cell: vec3i,

    /// The position within `cell`, at least `0` and below `1` in every component.
    fraction: vec3f,
}

/// Returns the split coordinate `cell + offset`, with `offset` of any size or
/// sign: its whole part moves to the cell and the rest becomes the fraction.
///
/// Requires, in every component:
/// - `offset` whose floor is itself in the `i32` range;
/// - `cell + floor(offset)` from the `i32` minimum to one below the `i32`
///   maximum, so a carry of one more cell still fits.
///
/// The position `cell + fraction` is within 2^-23 of `cell + offset`. The
/// fraction can round: an `offset` component just below `0` can give a fraction
/// that rounds up to `1`, and the result then moves to the next cell with a
/// fraction of `0`.
///
/// @family split_from_parts
/// @variant dim=3d
@must_use public fn split_from_parts_3d(cell: vec3i, offset: vec3f) -> Split_3d {
    let whole = floor(offset);
    // Rounding, reassociation or flushing can leave `offset - whole` slightly
    // outside [0, 1): just below 0, or exactly 1 for a tiny negative offset.
    // Clamping below and carrying above both move the position by at most
    // that rounding.
    let fraction = max(offset - whole, vec3f(0.0));
    let wrap = fraction >= vec3f(1.0);
    return Split_3d(
            cell + vec3i(whole) + select(vec3i(0i), vec3i(1i), wrap),
            select(fraction, vec3f(0.0), wrap),
        );
}

/// Returns `position` as a split coordinate.
///
/// Requires `position` whose floor is in the `i32` range and below the
/// `i32` maximum in every component. The position `cell + fraction` is within
/// 2^-23 of `position`, as [`split_from_parts`] describes.
///
/// Positions far from the origin have already lost detail as `f32` values.
/// To keep it, build the coordinate from a cell and a local offset with
/// `split_from_parts`.
///
/// @family split_from
/// @variant dim=3d
@must_use public fn split_from_3d(position: vec3f) -> Split_3d {
    return split_from_parts_3d(vec3i(0i), position);
}

/// Returns `split` as an `f32` position, `cell + fraction`, rounded to `f32`.
///
/// The result loses detail as the cell grows: beyond 2^24 it can't hold the
/// fraction at all.
///
/// @family split_to
/// @variant dim=3d
@must_use public fn split_to_3d(split: Split_3d) -> vec3f {
    return vec3f(split.cell) + split.fraction;
}

/// Returns `split` doubled.
///
/// Doubling moves the fraction's carry into the cell, so the result's cell is
/// `2 * cell` or `2 * cell + 1`. Use it to step a fractal sum from one octave to
/// the next. The result is exact when the fraction is a normal `f32` or zero;
/// a subnormal fraction may flush to zero first.
///
/// Requires every cell component from `-2^30` to `2^30 - 1`, so the result
/// stays in the `i32` range. Each doubling halves that range, so `n` doublings
/// require cells within `-2^(31 - n)` to `2^(31 - n) - 1`.
///
/// @family split_double
/// @variant dim=3d
@must_use public fn split_double_3d(split: Split_3d) -> Split_3d {
    // For a normal fraction below 1, doubling is exact and stays below 2, and
    // subtracting a carry of 1 from a value in [1, 2) is exact.
    let doubled = 2.0 * split.fraction;
    let carry = floor(doubled);
    return Split_3d(2 * split.cell + vec3i(carry), doubled - carry);
}

/// Returns `split` moved by `offset`.
///
/// Requires, in every component:
/// - `offset` whose floor is itself in the `i32` range;
/// - `split.cell + floor(offset)` from the `i32` minimum to one below the
///   `i32` maximum, so a carry of one more cell still fits.
///
/// The result's position is within 2^-21 of `split` plus `offset`, however far
/// the cell is from the origin.
///
/// @family split_translate
/// @variant dim=3d
@must_use public fn split_translate_3d(split: Split_3d, offset: vec3f) -> Split_3d {
    // Split the offset first, so the sum of the two fractions stays in [0, 2).
    let moved = split_from_parts_3d(split.cell, offset);
    return split_from_parts_3d(moved.cell, split.fraction + moved.fraction);
}

/// Returns the split coordinate of `-(cell + fraction)`.
///
/// Where a fraction component is `0`, the result's cell is `-cell` with a
/// fraction of `0`. Elsewhere it is usually `-cell - 1` with a fraction of
/// `1 - fraction`, rounded to `f32`. When that rounds to `1`, as it can for a
/// fraction below 2^-24, the result is `-cell` with a fraction of `0` instead.
/// Either way the position is within 2^-23 of the exact negation.
///
/// Requires every cell component above the `i32` minimum.
///
/// @family split_negate
/// @variant dim=3d
@must_use public fn split_negate_3d(split: Split_3d) -> Split_3d {
    // `~cell` is `-cell - 1` with no overflow; a fraction of `1 - 0` then wraps.
    return split_from_parts_3d(~split.cell, vec3f(1.0) - split.fraction);
}
