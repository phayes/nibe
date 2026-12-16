// Generated from src/shaders/filtering/binomial.wesl.j2. Do not edit.
//! Binomial smoothing filters over samples the caller has already loaded.
//! For sampled images and volumes with clamped edges, the
//! [texture passes](nibe_gpu::filtering::texture::binomial7_x) load the taps
//! for you. See [Blur an image or volume](../tutorial/texture_filtering.md).
//!
//! The 7-tap binomial filter weights seven neighbouring samples by
//! 1, 6, 15, 20, 15, 6 and 1, out of 64. It is a close, cheap approximation of
//! a Gaussian blur with a standard deviation of about 1.22 samples.
//!
//! This filter smooths values that sit on the grid. To read a texture or grid
//! between its texels, use the reconstruction weights in
//! `nibe_gpu::sampling::filter_weights` instead.
//!
//! Each function takes the seven samples in order, from three before the centre
//! to three after it, so tap `3` is the centre. A `valid` mask says which taps
//! to use: bit `k` selects tap `k`. Taps left out of the mask are dropped and
//! the remaining weights are scaled up to sum to one. This keeps the edges of a
//! row from darkening or brightening, and can also skip missing samples.
//! [`binomial7_range_mask`] builds the mask for a centre near the ends of a
//! row.
//!
//! ```wesl
//! import nibe_gpu::filtering::binomial::{binomial7_f32, binomial7_range_mask};
//!
//! @group(0) @binding(0) var<storage, read> row: array<f32>;
//!
//! // Blurs element `x` of `row`, which holds `width` values.
//! fn blur(x: u32, width: u32) -> f32 {
//!     let valid = binomial7_range_mask(x, width);
//!     var taps: array<f32, 7>;
//!     for (var k = 0u; k < 7u; k++) {
//!         if ((valid & (1u << k)) != 0u) {
//!             taps[k] = row[x + k - 3u];
//!         }
//!     }
//!     return binomial7_f32(taps, valid);
//! }
//! ```
//!
//! ### Filtering a grid
//!
//! The filter is separable: to blur a 2D grid, filter every row, then filter
//! the columns of that result, each pass with the mask for its own axis.
//!
//! This matches a single 2D filter that drops the same samples only when the
//! valid samples form a rectangle, such as a whole grid with its outside
//! dropped. With holes inside the grid, the column pass gives a row that lost
//! taps as much weight as a complete row, so the result differs.
//!
//! ### Edges
//!
//! Near an edge, the kept weights are lopsided, so the result leans towards
//! the inside of the row. For example, a straight-line ramp is not preserved
//! within three samples of an edge. For other boundary rules, remap the
//! coordinates with `nibe_gpu::memory::stride` or use a texture load such as
//! [`load_reflected`](nibe_gpu::sampling::load::load_reflected).
//! Pass a full mask, `0x7fu`, when all seven taps have values.

/// Returns the mask of the taps of a 7-tap filter centred on `centre` that
/// fall inside a row of `count` elements.
///
/// Tap `k` reads element `centre + k - 3`. Bit `k` of the result is set when
/// that element is in the range from zero to `count - 1`. Bits above 6 are
/// always clear.
///
/// Accepts every `centre` and `count`, including a `centre` outside the row.
/// Returns zero only when `count` is zero or `centre` is at least `count + 3`.
/// A zero mask is not a valid input to the filter functions.
///
@must_use public fn binomial7_range_mask(centre: u32, count: u32) -> u32 {
    // Taps below the first element: the lowest `3 - centre` taps when
    // `centre` is less than 3.
    let low = 0x7fu << (3u - min(centre, 3u));

    // Taps past the last element. The number of taps up to and including the
    // last element is `count + 3 - centre`, limited to the range zero to 7.
    // Each branch avoids overflow near the `u32` maximum.
    let kept = select(3u - min(centre - count, 3u), 3u + min(count - centre, 4u), count > centre);
    let high = (1u << kept) - 1u;

    return low & high;
}

/// Returns the sum of the integer binomial weights, 1, 6, 15, 20, 15, 6 and 1,
/// of the taps selected by `valid`.
///
/// Bit `k` of `valid` selects tap `k`; bits above 6 are ignored. A full mask
/// gives 64. Together with [`binomial7_sum`], this gives integer callers
/// the exact numerator and denominator of the renormalized filter.
///
@must_use public fn binomial7_weight_total(valid: u32) -> u32 {
    let low = (vec4u(valid) >> vec4u(0u, 1u, 2u, 3u)) & vec4u(1u);
    let high = (vec3u(valid) >> vec3u(4u, 5u, 6u)) & vec3u(1u);
    return dot(low, vec4u(1u, 6u, 15u, 20u)) + dot(high, vec3u(15u, 6u, 1u));
}

/// Returns the binomial-weighted sum of the samples selected by `valid`,
/// without dividing by the weights.
///
/// Each selected sample is multiplied by its integer weight, 1, 6, 15, 20,
/// 15, 6 or 1, and the products are added. Bit `k` of `valid` selects
/// `samples[k]`; bits above 6 are ignored, and unselected samples have no
/// effect, whatever they hold.
///
/// Divide by
/// [`binomial7_weight_total(valid)`](nibe_gpu::filtering::binomial::binomial7_weight_total)
/// to get the filtered value. Integer division rounds down;
/// `(sum + total / 2u) / total` rounds to nearest.
///
/// The sum must fit in `u32`, which every sample up to `67108863` (`2^26 - 1`)
/// guarantees. A larger sum wraps modulo 2^32.
///
/// To filter a 2D grid exactly, filter each row with this function, filter the
/// column of row sums with it again, and divide once by the product of the two
/// weight totals. This needs every sample to be at most `1048575` (`2^20 - 1`).
/// The same bound lets a caller multiply a one-pass sum by 64 before dividing,
/// to keep the scale of a full filter.
@must_use public fn binomial7_sum(samples: array<u32, 7>, valid: u32) -> u32 {
    // Zero the unselected samples, then add symmetric pairs before weighting.
    let s0 = select(0u, samples[0], (valid & 0x01u) != 0u);
    let s1 = select(0u, samples[1], (valid & 0x02u) != 0u);
    let s2 = select(0u, samples[2], (valid & 0x04u) != 0u);
    let s3 = select(0u, samples[3], (valid & 0x08u) != 0u);
    let s4 = select(0u, samples[4], (valid & 0x10u) != 0u);
    let s5 = select(0u, samples[5], (valid & 0x20u) != 0u);
    let s6 = select(0u, samples[6], (valid & 0x40u) != 0u);
    return 20u * s3 + 15u * (s2 + s4) + 6u * (s1 + s5) + (s0 + s6);
}

/// Returns the 7-tap binomial filter of `samples`, using only the taps
/// selected by `valid` and renormalizing their weights to sum to one.
///
/// `samples[3]` is the centre sample; `samples[k]` lies `k - 3` steps from it.
/// The weights are 1, 6, 15, 20, 15, 6 and 1, divided by the sum of the
/// weights of the selected taps.
///
/// Bit `k` of `valid` selects `samples[k]`; bits above 6 are ignored, and
/// unselected samples have no effect, whatever they hold. At least one of
/// bits 0 to 6 must be set. Use [`binomial7_range_mask`] to drop the taps past
/// the ends of a row.
///
/// The weighted sum must stay finite before division. With all taps selected,
/// the weights sum to 64, so equal samples produce 64 times their value
/// before normalization.
///
/// The rounding error is at most a few ULP of the largest selected sample
/// magnitude, so it can be large relative to a result near zero.
///
/// @family binomial7
/// @variant type=f32
@must_use public fn binomial7_f32(samples: array<f32, 7>, valid: u32) -> f32 {
    // Zero the unselected samples, then add symmetric pairs before weighting.
    let zero = 0.0;
    let s0 = select(zero, samples[0], (valid & 0x01u) != 0u);
    let s1 = select(zero, samples[1], (valid & 0x02u) != 0u);
    let s2 = select(zero, samples[2], (valid & 0x04u) != 0u);
    let s3 = select(zero, samples[3], (valid & 0x08u) != 0u);
    let s4 = select(zero, samples[4], (valid & 0x10u) != 0u);
    let s5 = select(zero, samples[5], (valid & 0x20u) != 0u);
    let s6 = select(zero, samples[6], (valid & 0x40u) != 0u);
    let sum = 20.0 * s3 + 15.0 * (s2 + s4) + 6.0 * (s1 + s5) + (s0 + s6);
    return sum / f32(binomial7_weight_total(valid));
}

/// Returns the 7-tap binomial filter of `samples`, using only the taps
/// selected by `valid` and renormalizing their weights to sum to one.
///
/// `samples[3]` is the centre sample; `samples[k]` lies `k - 3` steps from it.
/// The weights are 1, 6, 15, 20, 15, 6 and 1, divided by the sum of the
/// weights of the selected taps.
///
/// Bit `k` of `valid` selects `samples[k]`; bits above 6 are ignored, and
/// unselected samples have no effect, whatever they hold. At least one of
/// bits 0 to 6 must be set. Use [`binomial7_range_mask`] to drop the taps past
/// the ends of a row.
///
/// Filters each component independently.
///
/// The weighted sum must stay finite before division. With all taps selected,
/// the weights sum to 64, so equal samples produce 64 times their value
/// before normalization.
///
/// The rounding error is at most a few ULP of the largest selected sample
/// magnitude, so it can be large relative to a result near zero.
///
/// @family binomial7
/// @variant type=vec2f
@must_use public fn binomial7_vec2f(samples: array<vec2f, 7>, valid: u32) -> vec2f {
    // Zero the unselected samples, then add symmetric pairs before weighting.
    let zero = vec2f(0.0);
    let s0 = select(zero, samples[0], (valid & 0x01u) != 0u);
    let s1 = select(zero, samples[1], (valid & 0x02u) != 0u);
    let s2 = select(zero, samples[2], (valid & 0x04u) != 0u);
    let s3 = select(zero, samples[3], (valid & 0x08u) != 0u);
    let s4 = select(zero, samples[4], (valid & 0x10u) != 0u);
    let s5 = select(zero, samples[5], (valid & 0x20u) != 0u);
    let s6 = select(zero, samples[6], (valid & 0x40u) != 0u);
    let sum = 20.0 * s3 + 15.0 * (s2 + s4) + 6.0 * (s1 + s5) + (s0 + s6);
    return sum / f32(binomial7_weight_total(valid));
}

/// Returns the 7-tap binomial filter of `samples`, using only the taps
/// selected by `valid` and renormalizing their weights to sum to one.
///
/// `samples[3]` is the centre sample; `samples[k]` lies `k - 3` steps from it.
/// The weights are 1, 6, 15, 20, 15, 6 and 1, divided by the sum of the
/// weights of the selected taps.
///
/// Bit `k` of `valid` selects `samples[k]`; bits above 6 are ignored, and
/// unselected samples have no effect, whatever they hold. At least one of
/// bits 0 to 6 must be set. Use [`binomial7_range_mask`] to drop the taps past
/// the ends of a row.
///
/// Filters each component independently.
///
/// The weighted sum must stay finite before division. With all taps selected,
/// the weights sum to 64, so equal samples produce 64 times their value
/// before normalization.
///
/// The rounding error is at most a few ULP of the largest selected sample
/// magnitude, so it can be large relative to a result near zero.
///
/// @family binomial7
/// @variant type=vec3f
@must_use public fn binomial7_vec3f(samples: array<vec3f, 7>, valid: u32) -> vec3f {
    // Zero the unselected samples, then add symmetric pairs before weighting.
    let zero = vec3f(0.0);
    let s0 = select(zero, samples[0], (valid & 0x01u) != 0u);
    let s1 = select(zero, samples[1], (valid & 0x02u) != 0u);
    let s2 = select(zero, samples[2], (valid & 0x04u) != 0u);
    let s3 = select(zero, samples[3], (valid & 0x08u) != 0u);
    let s4 = select(zero, samples[4], (valid & 0x10u) != 0u);
    let s5 = select(zero, samples[5], (valid & 0x20u) != 0u);
    let s6 = select(zero, samples[6], (valid & 0x40u) != 0u);
    let sum = 20.0 * s3 + 15.0 * (s2 + s4) + 6.0 * (s1 + s5) + (s0 + s6);
    return sum / f32(binomial7_weight_total(valid));
}

/// Returns the 7-tap binomial filter of `samples`, using only the taps
/// selected by `valid` and renormalizing their weights to sum to one.
///
/// `samples[3]` is the centre sample; `samples[k]` lies `k - 3` steps from it.
/// The weights are 1, 6, 15, 20, 15, 6 and 1, divided by the sum of the
/// weights of the selected taps.
///
/// Bit `k` of `valid` selects `samples[k]`; bits above 6 are ignored, and
/// unselected samples have no effect, whatever they hold. At least one of
/// bits 0 to 6 must be set. Use [`binomial7_range_mask`] to drop the taps past
/// the ends of a row.
///
/// Filters each component independently.
///
/// The weighted sum must stay finite before division. With all taps selected,
/// the weights sum to 64, so equal samples produce 64 times their value
/// before normalization.
///
/// The rounding error is at most a few ULP of the largest selected sample
/// magnitude, so it can be large relative to a result near zero.
///
/// @family binomial7
/// @variant type=vec4f
@must_use public fn binomial7_vec4f(samples: array<vec4f, 7>, valid: u32) -> vec4f {
    // Zero the unselected samples, then add symmetric pairs before weighting.
    let zero = vec4f(0.0);
    let s0 = select(zero, samples[0], (valid & 0x01u) != 0u);
    let s1 = select(zero, samples[1], (valid & 0x02u) != 0u);
    let s2 = select(zero, samples[2], (valid & 0x04u) != 0u);
    let s3 = select(zero, samples[3], (valid & 0x08u) != 0u);
    let s4 = select(zero, samples[4], (valid & 0x10u) != 0u);
    let s5 = select(zero, samples[5], (valid & 0x20u) != 0u);
    let s6 = select(zero, samples[6], (valid & 0x40u) != 0u);
    let sum = 20.0 * s3 + 15.0 * (s2 + s4) + 6.0 * (s1 + s5) + (s0 + s6);
    return sum / f32(binomial7_weight_total(valid));
}
