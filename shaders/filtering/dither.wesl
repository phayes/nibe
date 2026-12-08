// Generated from src/shaders/filtering/dither.wesl.j2. Do not edit.
//! Ordered dithering with Bayer matrices: per-pixel thresholds that trade
//! visible banding or hard cut-offs for a fine, regular pattern.
//!
//! A Bayer matrix of size `n` × `n`, where `n` is a power of two, orders its
//! `n * n` cells so that each prefix of the order spreads as evenly as possible
//! over the matrix. `bayer_rank` returns a pixel's place in that order, and
//! `bayer_threshold` returns it as a fraction in (0, 1), at the centre of the
//! rank's share of that range. The matrix repeats across the screen, so only
//! the low bits of each pixel coordinate matter.
//!
//! Column `x` and row `y` of the matrix belong to pixel `vec2u(x, y)`. The 2×2
//! and 4×4 ranks, with each line one row from `y = 0`, are:
//!
//! ```text
//!  0  2        0  8  2 10
//!  3  1       12  4 14  6
//!              3 11  1  9
//!             15  7 13  5
//! ```
//!
//! `dither` uses a threshold to round a value up or down to one of a few
//! output levels. Over one tile of the matrix, the dithered values average to
//! the original value rounded to the nearest of many finer steps, so a
//! gradient stored with few levels, such as in an 8-bit render target, shows
//! no bands. `dither` states the exact rounding.
//!
//! ```wesl
//! import nibe_gpu::filtering::dither::{bayer_threshold, dither_vec3f};
//!
//! @fragment
//! fn main(@builtin(position) position: vec4f) -> @location(0) vec4f {
//!     let pixel = vec2u(position.xy);
//!     let colour = vec3f(fract(position.x / 1024.0), 0.5, 0.25);
//!
//!     // Dither to the 256 levels of an 8-bit target with a 4×4 matrix.
//!     let threshold = bayer_threshold(pixel, 4u);
//!     return vec4f(dither_vec3f(colour, vec3f(threshold), vec3u(256u)), 1.0);
//! }
//! ```
//!
//! ### Dithered coverage
//!
//! A threshold also turns a fraction into a pattern of whole pixels: a pixel
//! is covered when `coverage > threshold`. A coverage of `0.0` covers no
//! pixels and `1.0` covers every pixel. In between, each `size` × `size` tile
//! covers `coverage * size * size` pixels rounded to the nearest whole number,
//! with halves rounding down, up to rounding of `coverage` itself. To fade
//! between two objects, draw one where `fade > threshold` and the other where
//! it is not, so each pixel shows exactly one of them.
//!
//! ### Input range and encoding
//!
//! `dither` accepts values in [0, 1]. Clamp brighter or negative values, such
//! as HDR colours, with `saturate` first.
//!
//! Dither the value as it will be stored, not the light it represents. For an
//! sRGB-encoded target, encode the colour to sRGB first, then dither it, so
//! the levels match the stored codes.
//!
//! ### Varying the pattern
//!
//! The same threshold on every colour channel, or in every frame, gives one
//! fixed pattern. To vary it, change the pixel coordinate before taking the
//! threshold: add an offset per frame or per channel, or swap `x` and `y`,
//! which transposes the matrix. Every `size` × `size` block of pixels still
//! holds each rank once, so the tile averages and coverage counts still hold.
//!
//! ### Signed coordinates
//!
//! For `i32` coordinates, such as a position on a world grid, pass
//! `bitcast<vec2u>(cell)`. The pattern then continues without a seam across
//! zero, because the low bits of a negative coordinate wrap like those of a
//! positive one.

// Provenance: original Nibe code. The rank is built from the matrix's
// recursive construction: each coordinate bit pair selects a 2×2 digit, and
// the lowest coordinate bits select the most significant digit.

import nibe_gpu::bits::interleave::interleave_2d;

/// Returns the rank of `pixel` in a `size` × `size` Bayer matrix, from `0` to
/// `size * size - 1`. Every rank occurs exactly once in each tile of the matrix.
///
/// `size` must be a power of two from `2` to `65536`; other sizes give
/// unspecified results. `pixel.x` is the column and `pixel.y` the row. Only the
/// low `log2(size)` bits of each component are used, so the matrix repeats
/// every `size` pixels in both directions.
///
/// Use `bayer_threshold` for the rank as a fraction in (0, 1).
@must_use public fn bayer_rank(pixel: vec2u, size: u32) -> u32 {
    // Each 2×2 digit is `2 * (x ^ y) + y` for one bit of the coordinates.
    // Interleave puts bit `k` of `x ^ y` at bit `2k` and bit `k` of `y` at
    // bit `2k + 1`.
    let digits = interleave_2d(vec2u(pixel.x ^ pixel.y, pixel.y));

    // Reversing the low `2 * log2(size)` bits makes the digit of coordinate
    // bit `0` the most significant, with `x ^ y` as its high bit.
    let order = countTrailingZeros(size);
    return reverseBits(digits) >> (32u - 2u * order);
}

/// Returns the threshold of `pixel` in a `size` × `size` Bayer matrix,
/// `(rank + 0.5) / (size * size)`.
///
/// The result is exact, an odd multiple of `1 / (2 * size * size)` from
/// `1 / (2 * size * size)` to `1 - 1 / (2 * size * size)`. It is always above
/// `0.0` and below `1.0`, and the thresholds of one tile average `0.5`.
///
/// `size` must be a power of two from `2` to `2048`; other sizes give
/// unspecified results. `pixel` is used as in `bayer_rank`.
@must_use public fn bayer_threshold(pixel: vec2u, size: u32) -> f32 {
    // `2 * rank + 1` has at most 23 bits, so it converts exactly, and
    // scaling by a power of two keeps it exact.
    let order = i32(countTrailingZeros(size));
    let twice_centre = 2u * bayer_rank(pixel, size) + 1u;
    return ldexp(f32(twice_centre), -2i * order - 1i);
}

/// Returns `value` rounded to one of `levels` evenly spaced values from
/// `0.0` to `1.0`, rounding up when the fraction past the lower level is at
/// least `1 - threshold`.
///
/// `levels` counts the output values: `levels = 3` gives `0.0`, `0.5` and
/// `1.0`, and `256` matches an 8-bit unorm channel. It must be from `2` to
/// `65536`. `value` must be in [0, 1] and `threshold` in [0, 1), such as a
/// `bayer_threshold`.
///
/// A value whose `value * (levels - 1)` is a whole number, such as `0.0`,
/// `0.5` or `1.0` at 3 levels, returns its own level. Only a threshold within
/// rounding of `1.0` can round such a value up, and never past `1.0`. A
/// `0.0` value always returns `0.0`, and `1.0` always returns `1.0`.
///
/// Over one tile of a `size` × `size` Bayer matrix, with thresholds from
/// `bayer_threshold`, the results average to `value` rounded to the nearest
/// multiple of `1 / ((levels - 1) * size * size)`, with halves rounding up.
/// For example, `0.2` at 2 levels on a 2×2 matrix becomes `1.0` in one pixel
/// of the four and `0.0` in the rest, an average of `0.25`. This holds up to
/// rounding of `value * (levels - 1) + threshold`: a value within rounding of
/// a rounding point may round either way.
///
/// A result of the lowest level is exactly `0.0`, and of the highest exactly
/// `1.0`. Other results are `level / (levels - 1)` within 2.5 ULP, under
/// WGSL's `f32` division rules (ULP is floating-point spacing).
///
/// @family dither
/// @variant type=f32
@must_use public fn dither_f32(value: f32, threshold: f32, levels: u32) -> f32 {
    // Pick the level. A value of `1.0` with a threshold just below `1.0` can
    // round to one past the top level.
    let top = f32(levels - 1u);
    let level = floor(value * top + threshold);

    // Return exactly `1.0` for the top level and anything past it, despite
    // division rounding.
    return select(level / top, 1.0, level >= top);
}

/// Returns `value` rounded to one of `levels` evenly spaced values from
/// `0.0` to `1.0`, rounding up when the fraction past the lower level is at
/// least `1 - threshold`.
///
/// Rounds each component using the matching components of `threshold` and
/// `levels`. To use one threshold for every component, splat a scalar
/// threshold into a vector.
///
/// `levels` counts the output values: `levels = 3` gives `0.0`, `0.5` and
/// `1.0`, and `256` matches an 8-bit unorm channel. It must be from `2` to
/// `65536`. `value` must be in [0, 1] and `threshold` in [0, 1), such as a
/// `bayer_threshold`.
///
/// A value whose `value * (levels - 1)` is a whole number, such as `0.0`,
/// `0.5` or `1.0` at 3 levels, returns its own level. Only a threshold within
/// rounding of `1.0` can round such a value up, and never past `1.0`. A
/// `0.0` value always returns `0.0`, and `1.0` always returns `1.0`.
///
/// Over one tile of a `size` × `size` Bayer matrix, with thresholds from
/// `bayer_threshold`, the results average to `value` rounded to the nearest
/// multiple of `1 / ((levels - 1) * size * size)`, with halves rounding up.
/// For example, `0.2` at 2 levels on a 2×2 matrix becomes `1.0` in one pixel
/// of the four and `0.0` in the rest, an average of `0.25`. This holds up to
/// rounding of `value * (levels - 1) + threshold`: a value within rounding of
/// a rounding point may round either way.
///
/// A result of the lowest level is exactly `0.0`, and of the highest exactly
/// `1.0`. Other results are `level / (levels - 1)` within 2.5 ULP, under
/// WGSL's `f32` division rules (ULP is floating-point spacing).
///
/// @family dither
/// @variant type=vec2f
@must_use public fn dither_vec2f(value: vec2f, threshold: vec2f, levels: vec2u) -> vec2f {
    // Pick the level. A value of `1.0` with a threshold just below `1.0` can
    // round to one past the top level.
    let top = vec2f(levels - vec2u(1u));
    let level = floor(value * top + threshold);

    // Return exactly `1.0` for the top level and anything past it, despite
    // division rounding.
    return select(level / top, vec2f(1.0), level >= top);
}

/// Returns `value` rounded to one of `levels` evenly spaced values from
/// `0.0` to `1.0`, rounding up when the fraction past the lower level is at
/// least `1 - threshold`.
///
/// Rounds each component using the matching components of `threshold` and
/// `levels`. To use one threshold for every component, splat a scalar
/// threshold into a vector.
///
/// `levels` counts the output values: `levels = 3` gives `0.0`, `0.5` and
/// `1.0`, and `256` matches an 8-bit unorm channel. It must be from `2` to
/// `65536`. `value` must be in [0, 1] and `threshold` in [0, 1), such as a
/// `bayer_threshold`.
///
/// A value whose `value * (levels - 1)` is a whole number, such as `0.0`,
/// `0.5` or `1.0` at 3 levels, returns its own level. Only a threshold within
/// rounding of `1.0` can round such a value up, and never past `1.0`. A
/// `0.0` value always returns `0.0`, and `1.0` always returns `1.0`.
///
/// Over one tile of a `size` × `size` Bayer matrix, with thresholds from
/// `bayer_threshold`, the results average to `value` rounded to the nearest
/// multiple of `1 / ((levels - 1) * size * size)`, with halves rounding up.
/// For example, `0.2` at 2 levels on a 2×2 matrix becomes `1.0` in one pixel
/// of the four and `0.0` in the rest, an average of `0.25`. This holds up to
/// rounding of `value * (levels - 1) + threshold`: a value within rounding of
/// a rounding point may round either way.
///
/// A result of the lowest level is exactly `0.0`, and of the highest exactly
/// `1.0`. Other results are `level / (levels - 1)` within 2.5 ULP, under
/// WGSL's `f32` division rules (ULP is floating-point spacing).
///
/// @family dither
/// @variant type=vec3f
@must_use public fn dither_vec3f(value: vec3f, threshold: vec3f, levels: vec3u) -> vec3f {
    // Pick the level. A value of `1.0` with a threshold just below `1.0` can
    // round to one past the top level.
    let top = vec3f(levels - vec3u(1u));
    let level = floor(value * top + threshold);

    // Return exactly `1.0` for the top level and anything past it, despite
    // division rounding.
    return select(level / top, vec3f(1.0), level >= top);
}

/// Returns `value` rounded to one of `levels` evenly spaced values from
/// `0.0` to `1.0`, rounding up when the fraction past the lower level is at
/// least `1 - threshold`.
///
/// Rounds each component using the matching components of `threshold` and
/// `levels`. To use one threshold for every component, splat a scalar
/// threshold into a vector.
///
/// `levels` counts the output values: `levels = 3` gives `0.0`, `0.5` and
/// `1.0`, and `256` matches an 8-bit unorm channel. It must be from `2` to
/// `65536`. `value` must be in [0, 1] and `threshold` in [0, 1), such as a
/// `bayer_threshold`.
///
/// A value whose `value * (levels - 1)` is a whole number, such as `0.0`,
/// `0.5` or `1.0` at 3 levels, returns its own level. Only a threshold within
/// rounding of `1.0` can round such a value up, and never past `1.0`. A
/// `0.0` value always returns `0.0`, and `1.0` always returns `1.0`.
///
/// Over one tile of a `size` × `size` Bayer matrix, with thresholds from
/// `bayer_threshold`, the results average to `value` rounded to the nearest
/// multiple of `1 / ((levels - 1) * size * size)`, with halves rounding up.
/// For example, `0.2` at 2 levels on a 2×2 matrix becomes `1.0` in one pixel
/// of the four and `0.0` in the rest, an average of `0.25`. This holds up to
/// rounding of `value * (levels - 1) + threshold`: a value within rounding of
/// a rounding point may round either way.
///
/// A result of the lowest level is exactly `0.0`, and of the highest exactly
/// `1.0`. Other results are `level / (levels - 1)` within 2.5 ULP, under
/// WGSL's `f32` division rules (ULP is floating-point spacing).
///
/// @family dither
/// @variant type=vec4f
@must_use public fn dither_vec4f(value: vec4f, threshold: vec4f, levels: vec4u) -> vec4f {
    // Pick the level. A value of `1.0` with a threshold just below `1.0` can
    // round to one past the top level.
    let top = vec4f(levels - vec4u(1u));
    let level = floor(value * top + threshold);

    // Return exactly `1.0` for the top level and anything past it, despite
    // division rounding.
    return select(level / top, vec4f(1.0), level >= top);
}
