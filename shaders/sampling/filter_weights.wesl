// Generated from src/shaders/sampling/filter_weights.wesl.j2. Do not edit.
//! Find the texels and weights for filtering a texture or grid by hand:
//! linear, cubic B-spline and Catmull–Rom filtering in 1D, 2D and 3D.
//!
//! Filter by hand when the hardware can't: for formats that aren't filterable,
//! such as `r32float` and integer formats, for storage textures and buffers, and
//! for volumes that need a smoother filter than linear. These functions take a
//! continuous texel coordinate, such as one from `uv_to_texel` in
//! `nibe_gpu::sampling::texel`, where texel `i` has its centre at `i + 0.5`.
//!
//! ### Choosing the texels
//!
//! `filter_taps` returns `base`, the texel whose centre is at or just below the
//! coordinate on each axis, and `fraction`, how far the coordinate lies past
//! that centre towards the next one, from `0` to `1`.
//!
//! - Linear filtering reads texels `base` and `base + 1` on each axis. Pass
//!   them with `fraction` to `bilinear` or `trilinear` in
//!   `nibe_gpu::math::interpolation`.
//! - Cubic filtering reads texels `base - 1` to `base + 2` on each axis: 16
//!   texels in 2D and 64 in 3D. Weigh them with `cubic_bspline_weights` or
//!   `catmull_rom_weights` of each axis's `fraction`, multiplying the weights
//!   of the axes together.
//!
//! Some of these texels lie outside the texture near its edges, and their
//! indices can be negative. In 2D and 3D, pass each one to `wrap_index`,
//! `clamp_index`, `mirror_index`, `reflect_index` or `mirror_clamp_index` in
//! `nibe_gpu::memory::stride` to apply an address mode.
//!
//! ### Choosing a cubic filter
//!
//! - The cubic B-spline is smooth, with continuous first and second
//!   derivatives, but it blurs: the result at a texel centre blends in its
//!   neighbours. Its weights are never negative, so the result stays within
//!   the range of the texels read.
//! - Catmull–Rom keeps detail: the result at a texel centre is that texel's
//!   value. Its outer weights are negative, so the result can overshoot the
//!   texels read near sharp edges. Clamp it if that matters.
//!
//! This example filters an `r32float` texture, which the hardware can't filter,
//! with clamp-to-edge addressing.
//!
//! ```wesl
//! import nibe_gpu::math::interpolation::bilinear_f32;
//! import nibe_gpu::memory::stride::clamp_index_2d;
//! import nibe_gpu::sampling::filter_weights::{catmull_rom_weights, filter_taps_2d};
//! import nibe_gpu::sampling::texel::uv_to_texel_2d;
//!
//! @group(0) @binding(0) var heights: texture_2d<f32>;
//!
//! fn load_height(texel: vec2i) -> f32 {
//!     return textureLoad(heights, clamp_index_2d(texel, textureDimensions(heights)), 0).r;
//! }
//!
//! fn linear_height(uv: vec2f) -> f32 {
//!     let taps = filter_taps_2d(uv_to_texel_2d(uv, textureDimensions(heights)));
//!     return bilinear_f32(
//!         load_height(taps.base),
//!         load_height(taps.base + vec2i(1, 0)),
//!         load_height(taps.base + vec2i(0, 1)),
//!         load_height(taps.base + vec2i(1, 1)),
//!         taps.fraction,
//!     );
//! }
//!
//! fn catmull_rom_height(uv: vec2f) -> f32 {
//!     let taps = filter_taps_2d(uv_to_texel_2d(uv, textureDimensions(heights)));
//!     let weights_x = catmull_rom_weights(taps.fraction.x);
//!     let weights_y = catmull_rom_weights(taps.fraction.y);
//!     var sum = 0.0;
//!     for (var j = 0; j < 4; j++) {
//!         var row = 0.0;
//!         for (var i = 0; i < 4; i++) {
//!             row += weights_x[i] * load_height(taps.base + vec2i(i - 1, j - 1));
//!         }
//!         sum += weights_y[j] * row;
//!     }
//!     return sum;
//! }
//! ```
//!
//! ### Cubic filtering with fewer reads
//!
//! For a texture the hardware can filter, a linear sample between two
//! neighbouring texels blends them in any proportion with positive weights. So
//! one linear sample can stand for a pair of cubic taps whose weights are both
//! positive.
//!
//! - `cubic_bspline_linear_taps` gives the cubic B-spline filter from 2 linear
//!   samples on each axis: 4 in 2D and 8 in 3D, instead of 16 and 64 texel
//!   loads. Sample at every combination of the `low` and `high` coordinates on
//!   each axis, then blend the samples with `bilinear` or `trilinear` at
//!   `fraction`.
//! - `catmull_rom_linear_taps` gives the Catmull–Rom filter from 3 samples on
//!   each axis: 9 in 2D and 27 in 3D. Only its middle pair of taps can share a
//!   sample, because its outer weights are negative. Sample at every
//!   combination of the `low`, `middle` and `high` coordinates on each axis,
//!   and weigh each sample by the product of its axes' weights.
//!
//! The samples need a linear sampler, and they match filtering by hand only
//! approximately:
//!
//! - The samples match the cubic filter only on the mip level whose size gave
//!   the texel coordinate. Use `textureSampleLevel` at that level. To filter
//!   between mip levels, filter the two nearest levels, each with its own size,
//!   and blend the results by the fractional level.
//! - Near an edge, the sampler's address mode decides which texels are read:
//!   a repeat, mirror-repeat or clamp-to-edge sampler matches filtering by hand
//!   with `wrap_index`, `mirror_index` or `clamp_index`.
//! - The hardware rounds the position of each sample within a texel. WebGPU
//!   doesn't say how finely; Vulkan requires steps of at least 1/16 of a texel
//!   (`subTexelPrecisionBits` of 4), and steps of 1/256 in its 2022 roadmap
//!   profile.
//! - The hardware may also blend in reduced precision. With 8-bit textures this
//!   can be too coarse for 3D cubic filtering, where each result blends 64
//!   texels; prefer 16-bit or floating-point textures there.
//!
//! ```wesl
//! import nibe_gpu::math::interpolation::bilinear_vec4f;
//! import nibe_gpu::sampling::filter_weights::cubic_bspline_linear_taps_2d;
//! import nibe_gpu::sampling::texel::{texel_to_uv_2d, uv_to_texel_2d};
//!
//! @group(0) @binding(0) var albedo: texture_2d<f32>;
//! @group(0) @binding(1) var linear_filter: sampler;
//!
//! fn smooth_albedo(uv: vec2f) -> vec4f {
//!     let dims = textureDimensions(albedo);
//!     let taps = cubic_bspline_linear_taps_2d(uv_to_texel_2d(uv, dims));
//!     let low = texel_to_uv_2d(taps.low, dims);
//!     let high = texel_to_uv_2d(taps.high, dims);
//!     return bilinear_vec4f(
//!         textureSampleLevel(albedo, linear_filter, low, 0.0),
//!         textureSampleLevel(albedo, linear_filter, vec2f(high.x, low.y), 0.0),
//!         textureSampleLevel(albedo, linear_filter, vec2f(low.x, high.y), 0.0),
//!         textureSampleLevel(albedo, linear_filter, high, 0.0),
//!         taps.fraction,
//!     );
//! }
//! ```

// Provenance: original Nibe code.

import nibe_gpu::curve::hermite::catmull_rom_point_vec4f;

/// The texels around a continuous texel coordinate, and the position of the
/// coordinate between their centres.
///
/// @family FilterTaps
/// @variant type=f32
public struct FilterTaps_f32 {
    /// The texel whose centre is at or below the coordinate on each axis.
    /// Linear filtering reads `base` and `base + 1`; cubic filtering reads
    /// `base - 1` to `base + 2`.
    base: i32,

    /// How far the coordinate lies from the centre of `base` towards the centre
    /// of `base + 1`, from `0` to `1` on each axis. It is the weight of
    /// `base + 1` in linear filtering.
    fraction: f32,
}

/// Returns the texels to read for filtering at the continuous texel coordinate
/// `texel`, and where `texel` lies between their centres: `base` is
/// `floor(texel - 0.5)` and `fraction` is `texel - 0.5 - base`.
///
/// For example, `2.5`, the centre of texel `2`, gives `base` `2` and
/// `fraction` `0`; `0.25` gives `base` `-1` and `fraction` `0.75`.
///
/// `fraction` can round to exactly `1` for a coordinate just below a texel
/// centre. The filter weights are continuous there, so the filtered result
/// is the same as for `base + 1` and a `fraction` of `0`.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// `fraction` keeps fewer bits as `texel` grows, since an `f32` near 2^22
/// resolves only half a texel.
///
/// @family filter_taps
/// @variant type=f32
@must_use public fn filter_taps_1d(texel: f32) -> FilterTaps_f32 {
    let centred = texel - 0.5;
    let base = floor(centred);
    return FilterTaps_f32(i32(base), centred - base);
}

/// The texels around a continuous texel coordinate, and the position of the
/// coordinate between their centres.
///
/// @family FilterTaps
/// @variant type=vec2f
public struct FilterTaps_vec2f {
    /// The texel whose centre is at or below the coordinate on each axis.
    /// Linear filtering reads `base` and `base + 1`; cubic filtering reads
    /// `base - 1` to `base + 2`.
    base: vec2i,

    /// How far the coordinate lies from the centre of `base` towards the centre
    /// of `base + 1`, from `0` to `1` on each axis. It is the weight of
    /// `base + 1` in linear filtering.
    fraction: vec2f,
}

/// Returns the texels to read for filtering at the continuous texel coordinate
/// `texel`, and where `texel` lies between their centres: `base` is
/// `floor(texel - 0.5)` and `fraction` is `texel - 0.5 - base`.
///
/// For example, `2.5`, the centre of texel `2`, gives `base` `2` and
/// `fraction` `0`; `0.25` gives `base` `-1` and `fraction` `0.75`.
///
/// `fraction` can round to exactly `1` for a coordinate just below a texel
/// centre. The filter weights are continuous there, so the filtered result
/// is the same as for `base + 1` and a `fraction` of `0`.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// `fraction` keeps fewer bits as `texel` grows, since an `f32` near 2^22
/// resolves only half a texel.
///
/// @family filter_taps
/// @variant type=vec2f
@must_use public fn filter_taps_2d(texel: vec2f) -> FilterTaps_vec2f {
    let centred = texel - 0.5;
    let base = floor(centred);
    return FilterTaps_vec2f(vec2i(base), centred - base);
}

/// The texels around a continuous texel coordinate, and the position of the
/// coordinate between their centres.
///
/// @family FilterTaps
/// @variant type=vec3f
public struct FilterTaps_vec3f {
    /// The texel whose centre is at or below the coordinate on each axis.
    /// Linear filtering reads `base` and `base + 1`; cubic filtering reads
    /// `base - 1` to `base + 2`.
    base: vec3i,

    /// How far the coordinate lies from the centre of `base` towards the centre
    /// of `base + 1`, from `0` to `1` on each axis. It is the weight of
    /// `base + 1` in linear filtering.
    fraction: vec3f,
}

/// Returns the texels to read for filtering at the continuous texel coordinate
/// `texel`, and where `texel` lies between their centres: `base` is
/// `floor(texel - 0.5)` and `fraction` is `texel - 0.5 - base`.
///
/// For example, `2.5`, the centre of texel `2`, gives `base` `2` and
/// `fraction` `0`; `0.25` gives `base` `-1` and `fraction` `0.75`.
///
/// `fraction` can round to exactly `1` for a coordinate just below a texel
/// centre. The filter weights are continuous there, so the filtered result
/// is the same as for `base + 1` and a `fraction` of `0`.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// `fraction` keeps fewer bits as `texel` grows, since an `f32` near 2^22
/// resolves only half a texel.
///
/// @family filter_taps
/// @variant type=vec3f
@must_use public fn filter_taps_3d(texel: vec3f) -> FilterTaps_vec3f {
    let centred = texel - 0.5;
    let base = floor(centred);
    return FilterTaps_vec3f(vec3i(base), centred - base);
}

// The cubic B-spline weight of a tap from one to two texel centres from the
// coordinate, where `x` is two minus the distance between them: `x^3 / 6`.
fn bspline_outer_weight_f32(x: f32) -> f32 {
    return x * x * x * (1.0 / 6.0);
}

// The cubic B-spline weight of a tap up to one texel centre from the
// coordinate, where `x` is the distance between them: `2/3 - x^2 + x^3 / 2`.
fn bspline_inner_weight_f32(x: f32) -> f32 {
    return (2.0 / 3.0) + x * x * (0.5 * x - 1.0);
}

// The cubic B-spline weight of a tap from one to two texel centres from the
// coordinate, where `x` is two minus the distance between them: `x^3 / 6`.
fn bspline_outer_weight_vec2f(x: vec2f) -> vec2f {
    return x * x * x * (1.0 / 6.0);
}

// The cubic B-spline weight of a tap up to one texel centre from the
// coordinate, where `x` is the distance between them: `2/3 - x^2 + x^3 / 2`.
fn bspline_inner_weight_vec2f(x: vec2f) -> vec2f {
    return (2.0 / 3.0) + x * x * (0.5 * x - 1.0);
}

// The cubic B-spline weight of a tap from one to two texel centres from the
// coordinate, where `x` is two minus the distance between them: `x^3 / 6`.
fn bspline_outer_weight_vec3f(x: vec3f) -> vec3f {
    return x * x * x * (1.0 / 6.0);
}

// The cubic B-spline weight of a tap up to one texel centre from the
// coordinate, where `x` is the distance between them: `2/3 - x^2 + x^3 / 2`.
fn bspline_inner_weight_vec3f(x: vec3f) -> vec3f {
    return (2.0 / 3.0) + x * x * (0.5 * x - 1.0);
}

/// Returns the cubic B-spline weights of the four texels `base - 1` to
/// `base + 2` along one axis, for the `fraction` from `filter_taps`.
///
/// The weights are never negative and sum to `1` within rounding. At a texel
/// centre, a `fraction` of `0`, they are `(1/6, 2/3, 1/6, 0)`; halfway between
/// centres they are `(1/48, 23/48, 23/48, 1/48)`.
///
/// Requires `fraction` from `0` to `1`.
@must_use public fn cubic_bspline_weights(fraction: f32) -> vec4f {
    let rest = 1.0 - fraction;
    return vec4f(
            bspline_outer_weight_f32(rest),
            bspline_inner_weight_f32(fraction),
            bspline_inner_weight_f32(rest),
            bspline_outer_weight_f32(fraction),
        );
}

/// Returns the Catmull–Rom weights of the four texels `base - 1` to
/// `base + 2` along one axis, for the `fraction` from `filter_taps`.
///
/// The weights sum to `1` within rounding. The outer two are negative or zero,
/// within rounding.
/// A `fraction` of `0` gives exactly `(0, 1, 0, 0)` and `1` gives exactly
/// `(0, 0, 1, 0)`, so the result at a texel centre is that texel's value.
/// Halfway between centres they are `(-1/16, 9/16, 9/16, -1/16)`.
///
/// To filter one row of four values, `catmull_rom_point` in
/// `nibe_gpu::curve::hermite` gives the same result directly.
///
/// Requires `fraction` from `0` to `1`.
@must_use public fn catmull_rom_weights(fraction: f32) -> vec4f {
    // The curve is linear in its points, so its point for the unit vectors
    // is the weight of each point.
    return catmull_rom_point_vec4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 1.0),
            fraction,
        );
}

/// The positions of two linear samples on each axis that together give a cubic
/// B-spline filter, and how to blend them.
///
/// @family CubicBsplineLinearTaps
/// @variant type=f32
public struct CubicBsplineLinearTaps_f32 {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis.
    low: f32,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis.
    high: f32,

    /// The weight of the `high` sample on each axis, from `1/6` to `5/6`.
    /// The `low` sample has the rest.
    fraction: f32,
}

/// Returns the positions and blend weights of linear samples that give the
/// cubic B-spline filter at the continuous texel coordinate `texel`, with
/// `base` as `filter_taps_1d` gives it.
///
/// Sample with a linear sampler at every combination of `low` and `high` on
/// each axis, then blend the samples, giving `high` the weight `fraction` on
/// each axis.
/// That is `mix(low_sample, high_sample, fraction)`.
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `2.3`, between
/// texels `1` and `2`; `high` `3.5`, the centre of texel `3`; and `fraction`
/// `1/6`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_linear_taps
/// @variant type=f32
@must_use public fn cubic_bspline_linear_taps_1d(texel: f32) -> CubicBsplineLinearTaps_f32 {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The weights of the two pairs of texels, `base - 1` and `base`, and
    // `base + 1` and `base + 2`. Each pair weighs at least 1/6.
    let inner_low = bspline_inner_weight_f32(fraction);
    let outer_high = bspline_outer_weight_f32(fraction);
    let low_weight = bspline_outer_weight_f32(rest) + inner_low;
    let high_weight = bspline_inner_weight_f32(rest) + outer_high;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / low_weight;
    let high = base + 1.5 + outer_high / high_weight;
    return CubicBsplineLinearTaps_f32(low, high, high_weight);
}

/// The positions of two linear samples on each axis that together give a cubic
/// B-spline filter, and how to blend them.
///
/// @family CubicBsplineLinearTaps
/// @variant type=vec2f
public struct CubicBsplineLinearTaps_vec2f {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis.
    low: vec2f,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis.
    high: vec2f,

    /// The weight of the `high` sample on each axis, from `1/6` to `5/6`.
    /// The `low` sample has the rest.
    fraction: vec2f,
}

/// Returns the positions and blend weights of linear samples that give the
/// cubic B-spline filter at the continuous texel coordinate `texel`, with
/// `base` as `filter_taps_2d` gives it.
///
/// Sample with a linear sampler at every combination of `low` and `high` on
/// each axis, then blend the samples, giving `high` the weight `fraction` on
/// each axis.
/// `bilinear` from `nibe_gpu::math::interpolation` does this when you pass it
/// the samples at `(low.x, low.y)`, `(high.x, low.y)`, `(low.x, high.y)` and
/// `(high.x, high.y)`, in that order.
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `2.3`, between
/// texels `1` and `2`; `high` `3.5`, the centre of texel `3`; and `fraction`
/// `1/6`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_linear_taps
/// @variant type=vec2f
@must_use public fn cubic_bspline_linear_taps_2d(texel: vec2f) -> CubicBsplineLinearTaps_vec2f {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The weights of the two pairs of texels, `base - 1` and `base`, and
    // `base + 1` and `base + 2`. Each pair weighs at least 1/6.
    let inner_low = bspline_inner_weight_vec2f(fraction);
    let outer_high = bspline_outer_weight_vec2f(fraction);
    let low_weight = bspline_outer_weight_vec2f(rest) + inner_low;
    let high_weight = bspline_inner_weight_vec2f(rest) + outer_high;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / low_weight;
    let high = base + 1.5 + outer_high / high_weight;
    return CubicBsplineLinearTaps_vec2f(low, high, high_weight);
}

/// The positions of two linear samples on each axis that together give a cubic
/// B-spline filter, and how to blend them.
///
/// @family CubicBsplineLinearTaps
/// @variant type=vec3f
public struct CubicBsplineLinearTaps_vec3f {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis.
    low: vec3f,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis.
    high: vec3f,

    /// The weight of the `high` sample on each axis, from `1/6` to `5/6`.
    /// The `low` sample has the rest.
    fraction: vec3f,
}

/// Returns the positions and blend weights of linear samples that give the
/// cubic B-spline filter at the continuous texel coordinate `texel`, with
/// `base` as `filter_taps_3d` gives it.
///
/// Sample with a linear sampler at every combination of `low` and `high` on
/// each axis, then blend the samples, giving `high` the weight `fraction` on
/// each axis.
/// `trilinear` from `nibe_gpu::math::interpolation` does this when you pass it
/// the eight samples in the order of its corners: `x` changes fastest, then
/// `y`, then `z`.
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `2.3`, between
/// texels `1` and `2`; `high` `3.5`, the centre of texel `3`; and `fraction`
/// `1/6`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_linear_taps
/// @variant type=vec3f
@must_use public fn cubic_bspline_linear_taps_3d(texel: vec3f) -> CubicBsplineLinearTaps_vec3f {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The weights of the two pairs of texels, `base - 1` and `base`, and
    // `base + 1` and `base + 2`. Each pair weighs at least 1/6.
    let inner_low = bspline_inner_weight_vec3f(fraction);
    let outer_high = bspline_outer_weight_vec3f(fraction);
    let low_weight = bspline_outer_weight_vec3f(rest) + inner_low;
    let high_weight = bspline_inner_weight_vec3f(rest) + outer_high;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / low_weight;
    let high = base + 1.5 + outer_high / high_weight;
    return CubicBsplineLinearTaps_vec3f(low, high, high_weight);
}

/// The positions and weights of three linear samples on each axis that
/// together give a Catmull–Rom filter.
///
/// @family CatmullRomLinearTaps
/// @variant type=f32
public struct CatmullRomLinearTaps_f32 {
    /// The continuous texel coordinate of the centre of texel `base - 1` on
    /// each axis.
    low: f32,

    /// The continuous texel coordinate of the sample that blends texels `base`
    /// and `base + 1` on each axis.
    middle: f32,

    /// The continuous texel coordinate of the centre of texel `base + 2` on
    /// each axis.
    high: f32,

    /// The weight of the `low` sample on each axis, from `-2/27` to `0`.
    low_weight: f32,

    /// The weight of the `middle` sample on each axis, from `1` to `9/8`.
    middle_weight: f32,

    /// The weight of the `high` sample on each axis, from `-2/27` to `0`.
    high_weight: f32,
}

/// Returns the positions and weights of linear samples that give the
/// Catmull–Rom filter at the continuous texel coordinate `texel`, with `base`
/// as `filter_taps_1d` gives it.
///
/// Sample with a linear sampler at `low`, `middle` and `high`, then add the
/// samples multiplied by `low_weight`, `middle_weight` and `high_weight`.
///
/// The weights on each axis sum to `1` within rounding. The outer weights are
/// negative or zero within rounding, so the result can overshoot the values
/// of the texels read. `low` and `high` fall on texel centres, where a linear
/// sample reads one texel.
///
/// For example, `2.5`, the centre of texel `2`, gives `middle` `2.5` with the
/// weight `1`, and `low` `1.5` and `high` `4.5` with the weight `0`. Halfway
/// between texel centres, at `3.0`, `middle` is `3.0` with the weight `9/8`,
/// and the outer samples weigh `-1/16`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family catmull_rom_linear_taps
/// @variant type=f32
@must_use public fn catmull_rom_linear_taps_1d(texel: f32) -> CatmullRomLinearTaps_f32 {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;

    // The four weights of each axis, for texels `base - 1` to `base + 2`.
    let weights_x = catmull_rom_weights(fraction);
    let low_weight = f32(weights_x.x);
    let inner_low = f32(weights_x.y);
    let inner_high = f32(weights_x.z);
    let high_weight = f32(weights_x.w);

    // The middle pair has positive weights summing to at least one, so one
    // linear sample between their centres, closer to the heavier texel,
    // blends them in proportion. The outer texels have negative weights and
    // keep a sample each, at their centres.
    let middle_weight = inner_low + inner_high;
    let middle = base + 0.5 + inner_high / middle_weight;
    return CatmullRomLinearTaps_f32(
            base - 0.5,
            middle,
            base + 2.5,
            low_weight,
            middle_weight,
            high_weight,
        );
}

/// The positions and weights of three linear samples on each axis that
/// together give a Catmull–Rom filter.
///
/// @family CatmullRomLinearTaps
/// @variant type=vec2f
public struct CatmullRomLinearTaps_vec2f {
    /// The continuous texel coordinate of the centre of texel `base - 1` on
    /// each axis.
    low: vec2f,

    /// The continuous texel coordinate of the sample that blends texels `base`
    /// and `base + 1` on each axis.
    middle: vec2f,

    /// The continuous texel coordinate of the centre of texel `base + 2` on
    /// each axis.
    high: vec2f,

    /// The weight of the `low` sample on each axis, from `-2/27` to `0`.
    low_weight: vec2f,

    /// The weight of the `middle` sample on each axis, from `1` to `9/8`.
    middle_weight: vec2f,

    /// The weight of the `high` sample on each axis, from `-2/27` to `0`.
    high_weight: vec2f,
}

/// Returns the positions and weights of linear samples that give the
/// Catmull–Rom filter at the continuous texel coordinate `texel`, with `base`
/// as `filter_taps_2d` gives it.
///
/// Sample with a linear sampler at every combination of `low`, `middle` and
/// `high` on each axis, then add the samples, each multiplied by the product
/// of the matching weight on each axis.
///
/// The sample at `(low.x, middle.y)`, for instance, has the weight
/// `low_weight.x * middle_weight.y`.
///
/// The weights on each axis sum to `1` within rounding. The outer weights are
/// negative or zero within rounding, so the result can overshoot the values
/// of the texels read. `low` and `high` fall on texel centres, where a linear
/// sample reads one texel.
///
/// For example, `2.5`, the centre of texel `2`, gives `middle` `2.5` with the
/// weight `1`, and `low` `1.5` and `high` `4.5` with the weight `0`. Halfway
/// between texel centres, at `3.0`, `middle` is `3.0` with the weight `9/8`,
/// and the outer samples weigh `-1/16`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family catmull_rom_linear_taps
/// @variant type=vec2f
@must_use public fn catmull_rom_linear_taps_2d(texel: vec2f) -> CatmullRomLinearTaps_vec2f {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;

    // The four weights of each axis, for texels `base - 1` to `base + 2`.
    let weights_x = catmull_rom_weights(fraction.x);
    let weights_y = catmull_rom_weights(fraction.y);
    let low_weight = vec2f(weights_x.x, weights_y.x);
    let inner_low = vec2f(weights_x.y, weights_y.y);
    let inner_high = vec2f(weights_x.z, weights_y.z);
    let high_weight = vec2f(weights_x.w, weights_y.w);

    // The middle pair has positive weights summing to at least one, so one
    // linear sample between their centres, closer to the heavier texel,
    // blends them in proportion. The outer texels have negative weights and
    // keep a sample each, at their centres.
    let middle_weight = inner_low + inner_high;
    let middle = base + 0.5 + inner_high / middle_weight;
    return CatmullRomLinearTaps_vec2f(
            base - 0.5,
            middle,
            base + 2.5,
            low_weight,
            middle_weight,
            high_weight,
        );
}

/// The positions and weights of three linear samples on each axis that
/// together give a Catmull–Rom filter.
///
/// @family CatmullRomLinearTaps
/// @variant type=vec3f
public struct CatmullRomLinearTaps_vec3f {
    /// The continuous texel coordinate of the centre of texel `base - 1` on
    /// each axis.
    low: vec3f,

    /// The continuous texel coordinate of the sample that blends texels `base`
    /// and `base + 1` on each axis.
    middle: vec3f,

    /// The continuous texel coordinate of the centre of texel `base + 2` on
    /// each axis.
    high: vec3f,

    /// The weight of the `low` sample on each axis, from `-2/27` to `0`.
    low_weight: vec3f,

    /// The weight of the `middle` sample on each axis, from `1` to `9/8`.
    middle_weight: vec3f,

    /// The weight of the `high` sample on each axis, from `-2/27` to `0`.
    high_weight: vec3f,
}

/// Returns the positions and weights of linear samples that give the
/// Catmull–Rom filter at the continuous texel coordinate `texel`, with `base`
/// as `filter_taps_3d` gives it.
///
/// Sample with a linear sampler at every combination of `low`, `middle` and
/// `high` on each axis, then add the samples, each multiplied by the product
/// of the matching weight on each axis.
///
/// The sample at `(low.x, middle.y, high.z)`, for instance, has the weight
/// `low_weight.x * middle_weight.y * high_weight.z`.
///
/// The weights on each axis sum to `1` within rounding. The outer weights are
/// negative or zero within rounding, so the result can overshoot the values
/// of the texels read. `low` and `high` fall on texel centres, where a linear
/// sample reads one texel.
///
/// For example, `2.5`, the centre of texel `2`, gives `middle` `2.5` with the
/// weight `1`, and `low` `1.5` and `high` `4.5` with the weight `0`. Halfway
/// between texel centres, at `3.0`, `middle` is `3.0` with the weight `9/8`,
/// and the outer samples weigh `-1/16`.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family catmull_rom_linear_taps
/// @variant type=vec3f
@must_use public fn catmull_rom_linear_taps_3d(texel: vec3f) -> CatmullRomLinearTaps_vec3f {
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;

    // The four weights of each axis, for texels `base - 1` to `base + 2`.
    let weights_x = catmull_rom_weights(fraction.x);
    let weights_y = catmull_rom_weights(fraction.y);
    let weights_z = catmull_rom_weights(fraction.z);
    let low_weight = vec3f(weights_x.x, weights_y.x, weights_z.x);
    let inner_low = vec3f(weights_x.y, weights_y.y, weights_z.y);
    let inner_high = vec3f(weights_x.z, weights_y.z, weights_z.z);
    let high_weight = vec3f(weights_x.w, weights_y.w, weights_z.w);

    // The middle pair has positive weights summing to at least one, so one
    // linear sample between their centres, closer to the heavier texel,
    // blends them in proportion. The outer texels have negative weights and
    // keep a sample each, at their centres.
    let middle_weight = inner_low + inner_high;
    let middle = base + 0.5 + inner_high / middle_weight;
    return CatmullRomLinearTaps_vec3f(
            base - 0.5,
            middle,
            base + 2.5,
            low_weight,
            middle_weight,
            high_weight,
        );
}
