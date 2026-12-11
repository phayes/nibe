// Generated from src/shaders/sampling/filter_weights.wesl.j2. Do not edit.
//! Find the texels and weights for filtering a texture or grid by hand:
//! linear, cubic B-spline, Catmull–Rom and other Mitchell–Netravali cubic
//! filtering in 1D, 2D and 3D, and the slope and curvature of the filtered
//! value.
//!
//! Filter by hand when the hardware can't: for formats that aren't filterable,
//! such as `r32float` and integer formats, for storage textures and buffers, and
//! for volumes that need a smoother filter than linear. These functions take a
//! continuous texel coordinate, such as one from
//! [`uv_to_texel`](nibe_gpu::sampling::texel::uv_to_texel) in
//! `nibe_gpu::sampling::texel`, where texel `i` has its centre at `i + 0.5`.
//!
//! ### Choosing the texels
//!
//! [`filter_taps`] returns `base`, the texel whose centre is at or just below
//! the coordinate on each axis, and `fraction`, how far the coordinate lies
//! past that centre towards the next one, from `0` to `1`.
//!
//! - Linear filtering reads texels `base` and `base + 1` on each axis. Pass
//!   them with `fraction` to
//!   [`bilinear`](nibe_gpu::math::interpolation::bilinear) or
//!   [`trilinear`](nibe_gpu::math::interpolation::trilinear) in
//!   `nibe_gpu::math::interpolation`.
//! - Cubic filtering reads texels `base - 1` to `base + 2` on each axis: 16
//!   texels in 2D and 64 in 3D. Weigh them with [`cubic_bspline_weights`],
//!   [`catmull_rom_weights`] or [`mitchell_netravali_weights`] of each axis's
//!   `fraction`, multiplying the weights of the axes together.
//!
//! Some of these texels lie outside the texture near its edges, and their
//! indices can be negative. In 2D and 3D, pass each one to
//! [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
//! [`clamp_index`](nibe_gpu::memory::stride::clamp_index),
//! [`mirror_index`](nibe_gpu::memory::stride::mirror_index),
//! [`reflect_index`](nibe_gpu::memory::stride::reflect_index) or
//! [`mirror_clamp_index`](nibe_gpu::memory::stride::mirror_clamp_index) in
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
//! - [`mitchell_netravali_weights`] covers both and the filters between them,
//!   chosen by two parameters `b` and `c`. Mitchell and Netravali recommend
//!   `b` and `c` of `1/3`, which blurs less than the B-spline and overshoots
//!   less than Catmull–Rom.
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
//! ### Slopes of a filtered value
//!
//! [`cubic_bspline_derivative_weights`], [`catmull_rom_derivative_weights`]
//! and [`mitchell_netravali_derivative_weights`] weigh the same texels to give
//! how fast the filtered value changes along an axis, per texel. For the
//! gradient in 2D or 3D, use the derivative weights on the axis of each
//! component and the ordinary weights on the other axes. Multiply by the
//! texture's size to get the slope per unit of UV.
//!
//! This example finds the slope of a height field smoothed with the cubic
//! B-spline, whose slope changes smoothly, such as for lighting the surface.
//!
//! ```wesl
//! import nibe_gpu::memory::stride::clamp_index_2d;
//! import nibe_gpu::sampling::filter_weights::{cubic_bspline_derivative_weights, cubic_bspline_weights, filter_taps_2d};
//! import nibe_gpu::sampling::texel::uv_to_texel_2d;
//!
//! @group(0) @binding(0) var heights: texture_2d<f32>;
//!
//! fn height_slope(uv: vec2f) -> vec2f {
//!     let dims = textureDimensions(heights);
//!     let taps = filter_taps_2d(uv_to_texel_2d(uv, dims));
//!     let weights_x = cubic_bspline_weights(taps.fraction.x);
//!     let weights_y = cubic_bspline_weights(taps.fraction.y);
//!     let slopes_x = cubic_bspline_derivative_weights(taps.fraction.x);
//!     let slopes_y = cubic_bspline_derivative_weights(taps.fraction.y);
//!     var slope = vec2f(0.0);
//!     for (var j = 0; j < 4; j++) {
//!         for (var i = 0; i < 4; i++) {
//!             let texel = clamp_index_2d(taps.base + vec2i(i - 1, j - 1), dims);
//!             let height = textureLoad(heights, texel, 0).r;
//!             slope += height * vec2f(slopes_x[i] * weights_y[j], weights_x[i] * slopes_y[j]);
//!         }
//!     }
//!     // Height per texel to height per unit of UV.
//!     return slope * vec2f(dims);
//! }
//! ```
//!
//! [`cubic_bspline_second_derivative_weights`] goes one step further, to the
//! curvature of the B-spline filtered value, for Hessians. Multiply by the
//! square of the texture's size for the curvature per unit of UV squared.
//!
//! ### Cubic filtering with fewer reads
//!
//! For a texture the hardware can filter, a linear sample between two
//! neighbouring texels blends them in any proportion with positive weights. So
//! one linear sample can stand for a pair of cubic taps whose weights have the
//! same sign, scaled by their sum.
//!
//! - [`cubic_bspline_linear_taps`] gives the cubic B-spline filter from 2
//!   linear samples on each axis: 4 in 2D and 8 in 3D. Sample at every
//!   combination of the `low` and `high` coordinates on
//!   each axis, then blend the samples with
//!   [`bilinear`](nibe_gpu::math::interpolation::bilinear) or
//!   [`trilinear`](nibe_gpu::math::interpolation::trilinear) at `fraction`.
//! - [`catmull_rom_linear_taps`] gives the Catmull–Rom filter from 3 samples on
//!   each axis: 9 in 2D and 27 in 3D. Only its middle pair of taps can share a
//!   sample, because its outer weights are negative. Sample at every
//!   combination of the `low`, `middle` and `high` coordinates on each axis,
//!   and weigh each sample by the product of its axes' weights.
//! - [`cubic_bspline_derivative_linear_taps`] gives the slope of the cubic
//!   B-spline filtered value along each axis from 2 samples on that axis. The
//!   two taps below the coordinate have negative slope weights and the two
//!   above it positive ones, so each pair shares a sample, and the slope is
//!   the difference of the two samples. On the other axes, use the samples of
//!   `cubic_bspline_linear_taps`: the gradient takes 8 samples in 2D and 24 in 3D.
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
//!   with [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
//!   [`mirror_index`](nibe_gpu::memory::stride::mirror_index) or
//!   [`clamp_index`](nibe_gpu::memory::stride::clamp_index).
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
//!
//! This example finds the slope of a smoothed height field from 8 linear
//! samples. Each component samples the derivative taps on its own axis and the
//! filter's taps on the other.
//!
//! ```wesl
//! import nibe_gpu::sampling::filter_weights::{cubic_bspline_derivative_linear_taps_2d, cubic_bspline_linear_taps_2d};
//! import nibe_gpu::sampling::texel::{texel_to_uv_2d, uv_to_texel_2d};
//!
//! @group(0) @binding(0) var heights: texture_2d<f32>;
//! @group(0) @binding(1) var linear_filter: sampler;
//!
//! fn sample_height(texel: vec2f, dims: vec2u) -> f32 {
//!     return textureSampleLevel(heights, linear_filter, texel_to_uv_2d(texel, dims), 0.0).r;
//! }
//!
//! fn height_slope(uv: vec2f) -> vec2f {
//!     let dims = textureDimensions(heights);
//!     let texel = uv_to_texel_2d(uv, dims);
//!     let value = cubic_bspline_linear_taps_2d(texel);
//!     let slope = cubic_bspline_derivative_linear_taps_2d(texel);
//!
//!     // Along x: the difference of the samples at `slope.low.x` and
//!     // `slope.high.x`, each blended along y like the filtered value.
//!     let low_x = mix(
//!         sample_height(vec2f(slope.low.x, value.low.y), dims),
//!         sample_height(vec2f(slope.low.x, value.high.y), dims),
//!         value.fraction.y,
//!     );
//!     let high_x = mix(
//!         sample_height(vec2f(slope.high.x, value.low.y), dims),
//!         sample_height(vec2f(slope.high.x, value.high.y), dims),
//!         value.fraction.y,
//!     );
//!
//!     // Along y, the same with the axes swapped.
//!     let low_y = mix(
//!         sample_height(vec2f(value.low.x, slope.low.y), dims),
//!         sample_height(vec2f(value.high.x, slope.low.y), dims),
//!         value.fraction.x,
//!     );
//!     let high_y = mix(
//!         sample_height(vec2f(value.low.x, slope.high.y), dims),
//!         sample_height(vec2f(value.high.x, slope.high.y), dims),
//!         value.fraction.x,
//!     );
//!
//!     // Height per texel to height per unit of UV.
//!     return slope.weight * vec2f(high_x - low_x, high_y - low_y) * vec2f(dims);
//! }
//! ```

// Provenance: original Nibe code.

import nibe_gpu::curve::hermite::{catmull_rom_derivative_vec4f, catmull_rom_point_vec4f};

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
/// `base + 2` along one axis, for the `fraction` from [`filter_taps`].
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
/// `base + 2` along one axis, for the `fraction` from [`filter_taps`].
///
/// The weights sum to `1` within rounding. The outer two are negative or zero,
/// within rounding.
/// A `fraction` of `0` gives exactly `(0, 1, 0, 0)` and `1` gives exactly
/// `(0, 0, 1, 0)`, so the result at a texel centre is that texel's value.
/// Halfway between centres they are `(-1/16, 9/16, 9/16, -1/16)`.
///
/// To filter one row of four values,
/// [`catmull_rom_point`](nibe_gpu::curve::hermite::catmull_rom_point) in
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

/// Returns how fast the cubic B-spline weights of the four texels `base - 1`
/// to `base + 2` change as the texel coordinate moves along one axis, for the
/// `fraction` from [`filter_taps`].
///
/// Weighing the texels with these gives the slope of the B-spline filtered
/// value along that axis, per texel. Multiply it by the texture's size along
/// the axis for the slope per unit of UV. For a gradient in 2D or 3D, use these
/// weights on one axis and [`cubic_bspline_weights`] on the others.
///
/// The weights sum to `0` within rounding. At a texel centre, a `fraction` of
/// `0`, they are `(-1/2, 0, 1/2, 0)`; halfway between centres they are
/// `(-1/8, -5/8, 5/8, 1/8)`. For texel values on a straight line the result
/// is the line's slope.
///
/// The slope is continuous across texel centres, so a `fraction` of `1` gives
/// the same slope as the next `base` with a `fraction` of `0`.
///
/// Requires `fraction` from `0` to `1`.
@must_use public fn cubic_bspline_derivative_weights(fraction: f32) -> vec4f {
    // The derivatives of `bspline_outer_weight` and `bspline_inner_weight`,
    // negated for the taps whose argument is `1 - fraction`.
    let rest = 1.0 - fraction;
    return vec4f(
            -0.5 * rest * rest,
            fraction * (1.5 * fraction - 2.0),
            rest * (2.0 - 1.5 * rest),
            0.5 * fraction * fraction,
        );
}

/// Returns how fast the slopes given by [`cubic_bspline_derivative_weights`]
/// change as the texel coordinate moves along one axis: the second derivative
/// of the cubic B-spline weights of the four texels `base - 1` to `base + 2`,
/// for the `fraction` from [`filter_taps`].
///
/// Weighing the texels with these gives the curvature of the B-spline filtered
/// value along that axis, per texel squared. Multiply it by the square of the
/// texture's size along the axis for the curvature per unit of UV squared.
///
/// For a Hessian in 2D or 3D:
///
/// - Each diagonal entry, such as the second derivative along `x`, uses these
///   weights on its axis and [`cubic_bspline_weights`] on the others.
/// - Each mixed entry, such as the derivative along `y` of the slope along
///   `x`, uses `cubic_bspline_derivative_weights` on both of its axes and
///   `cubic_bspline_weights` on the third axis in 3D.
///
/// The weights sum to `0` within rounding and change linearly with
/// `fraction`. At a texel centre, a `fraction` of `0`, they are
/// `(1, -2, 1, 0)`, the second difference of the texels around it; halfway
/// between centres they are `(1/2, -1/2, -1/2, 1/2)`. For texel values on a
/// cubic the result is the cubic's second derivative at the coordinate.
///
/// The curvature is continuous across texel centres, so a `fraction` of `1`
/// gives the same weights as the next `base` with a `fraction` of `0`. It
/// changes slope there, so the curvature of a B-spline filtered texture shows
/// creases along texel centres.
///
/// With hardware linear filtering, the curvature at continuous texel coordinate
/// `x` is `lin(x - 1) - 2 * lin(x) + lin(x + 1)`, where `lin` samples at that
/// texel coordinate.
///
/// - In 2D and 3D, shift only the coordinate on the curvature's axis. Filter
///   the other axes with [`cubic_bspline_linear_taps`], blending at its
///   `fraction`.
/// - Each diagonal Hessian entry takes 3 samples in 1D, 6 in 2D, or 12 in 3D.
///
/// The caveats of linear samples in the module introduction apply.
///
/// Requires `fraction` from `0` to `1`.
@must_use public fn cubic_bspline_second_derivative_weights(fraction: f32) -> vec4f {
    // Blend the second differences (1, -2, 1, 0) and (0, 1, -2, 1) by
    // `fraction`. Hardware linear samples perform the same blend, giving
    // lin(x - 1) - 2 * lin(x) + lin(x + 1) without computed weights.
    // The second derivatives of `bspline_outer_weight` and
    // `bspline_inner_weight`. Two negations cancel for the taps whose argument
    // is `1 - fraction`.
    let rest = 1.0 - fraction;
    return vec4f(rest, 3.0 * fraction - 2.0, 3.0 * rest - 2.0, fraction);
}

/// Returns how fast the Catmull–Rom weights of the four texels `base - 1` to
/// `base + 2` change as the texel coordinate moves along one axis, for the
/// `fraction` from [`filter_taps`].
///
/// Weighing the texels with these gives the slope of the Catmull–Rom filtered
/// value along that axis, per texel. Multiply it by the texture's size along
/// the axis for the slope per unit of UV. For a gradient in 2D or 3D, use these
/// weights on one axis and [`catmull_rom_weights`] on the others.
///
/// The weights sum to `0` within rounding. At a texel centre, a `fraction` of
/// `0`, they are `(-1/2, 0, 1/2, 0)`, the central difference of the texels
/// either side; halfway between centres they are `(1/8, -11/8, 11/8, -1/8)`.
/// For texel values on a parabola the result is the parabola's slope at the
/// coordinate.
///
/// The slope is continuous across texel centres, so a `fraction` of `1` gives
/// the same slope as the next `base` with a `fraction` of `0`.
///
/// To find the slope along one row of four values,
/// [`catmull_rom_derivative`](nibe_gpu::curve::hermite::catmull_rom_derivative)
/// in `nibe_gpu::curve::hermite` gives the same result directly.
///
/// Requires `fraction` from `0` to `1`.
@must_use public fn catmull_rom_derivative_weights(fraction: f32) -> vec4f {
    // As in `catmull_rom_weights`, the derivative for the unit vectors is the
    // derivative of each point's weight.
    return catmull_rom_derivative_vec4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 1.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 1.0),
            fraction,
        );
}

// The Mitchell–Netravali weight of a tap up to one texel centre from the
// coordinate, where `x` is the distance between them:
// `1 - b/3 + (2 * b + c - 3) x^2 + (2 - 3 * b / 2 - c) x^3`.
fn mitchell_netravali_inner_weight(x: f32, b: f32, c: f32) -> f32 {
    return 1.0 - b * (1.0 / 3.0) + x * x * ((2.0 * b + c - 3.0) + (2.0 - 1.5 * b - c) * x);
}

// The Mitchell–Netravali weight of a tap from one to two texel centres from
// the coordinate, where `x` is two minus the distance between them:
// `(b/6 + c) x^3 - c x^2`.
fn mitchell_netravali_outer_weight(x: f32, b: f32, c: f32) -> f32 {
    return x * x * ((b * (1.0 / 6.0) + c) * x - c);
}

// The derivative of `mitchell_netravali_inner_weight` with respect to `x`.
fn mitchell_netravali_inner_slope(x: f32, b: f32, c: f32) -> f32 {
    return x * ((4.0 * b + 2.0 * c - 6.0) + (6.0 - 4.5 * b - 3.0 * c) * x);
}

// The derivative of `mitchell_netravali_outer_weight` with respect to `x`.
fn mitchell_netravali_outer_slope(x: f32, b: f32, c: f32) -> f32 {
    return x * ((0.5 * b + 3.0 * c) * x - 2.0 * c);
}

/// Returns the weights of the four texels `base - 1` to `base + 2` along one
/// axis for the Mitchell–Netravali cubic filter with parameters `b` and `c`,
/// for the `fraction` from [`filter_taps`].
///
/// `b` and `c` trade blur against sharpness and ringing:
///
/// - `(1, 0)` is the cubic B-spline of [`cubic_bspline_weights`].
/// - `(0, 1/2)` is the Catmull–Rom filter of [`catmull_rom_weights`].
/// - `(1/3, 1/3)` is the filter Mitchell and Netravali recommend, a little
///   blur and a little ringing.
/// - `(0, 0)` is the Hermite filter, which blends only the two nearest texels.
/// - `b` of `0` and `c` of `-a` give Keys' cubic with parameter `a`. Keys'
///   `a` of `-1/2` is Catmull–Rom, and `a` of `-3/4`, `(0, 3/4)`, is a common
///   sharper choice.
///
/// The weights sum to `1` for any `b` and `c`, within about
/// `2e-6 * max(1, abs(b), abs(c))`. At a texel centre, a `fraction` of `0`,
/// they are `(b/6, 1 - b/3, b/6, 0)`, so the result there is that texel's
/// value only when `b` is `0`. When `c` is positive the outer weights are
/// negative near texel centres, so the result can overshoot the texels read.
///
/// For texel values on a straight line, the result is the line's value at the
/// coordinate only for filters on the line `b + 2 * c = 1`, such as those with
/// `c` of `(1 - b) / 2`. The B-spline, Catmull–Rom and the recommended filter
/// lie on it; the Hermite filter and Keys' `a` of `-3/4` don't. Off the line,
/// the result is that of a coordinate up to `0.1 * abs(b + 2 * c - 1)` texels
/// away, and exact only at texel centres and halfway between them.
///
/// Requires `fraction` from `0` to `1`, and `b` and `c` from `-16` to `16`.
@must_use public fn mitchell_netravali_weights(fraction: f32, b: f32, c: f32) -> vec4f {
    let rest = 1.0 - fraction;
    return vec4f(
            mitchell_netravali_outer_weight(rest, b, c),
            mitchell_netravali_inner_weight(fraction, b, c),
            mitchell_netravali_inner_weight(rest, b, c),
            mitchell_netravali_outer_weight(fraction, b, c),
        );
}

/// Returns how fast the Mitchell–Netravali weights of the four texels
/// `base - 1` to `base + 2`, with parameters `b` and `c`, change as the texel
/// coordinate moves along one axis, for the `fraction` from [`filter_taps`].
///
/// Weighing the texels with these gives the slope of the filtered value along
/// that axis, per texel. Multiply it by the texture's size along the axis for
/// the slope per unit of UV. For a gradient in 2D or 3D, use these weights on
/// one axis and [`mitchell_netravali_weights`] with the same `b` and `c` on the
/// others. `mitchell_netravali_weights` describes the choice of `b` and `c`.
///
/// The weights sum to `0` for any `b` and `c`, within about
/// `5e-6 * max(1, abs(b), abs(c))`. At a texel centre, a `fraction`
/// of `0`, they are `(-(b/2 + c), 0, b/2 + c, 0)`. For texel values on a
/// straight line the result is the line's slope only when `b + 2 * c` is `1`,
/// which also makes the weights at a texel centre `(-1/2, 0, 1/2, 0)`.
///
/// The slope is continuous across texel centres for any `b` and `c`, so a
/// `fraction` of `1` gives the same slope as the next `base` with a `fraction`
/// of `0`.
///
/// Requires `fraction` from `0` to `1`, and `b` and `c` from `-16` to `16`.
@must_use public fn mitchell_netravali_derivative_weights(fraction: f32, b: f32, c: f32) -> vec4f {
    // The taps whose argument is `1 - fraction` change in the opposite
    // direction to the coordinate.
    let rest = 1.0 - fraction;
    return vec4f(
            -mitchell_netravali_outer_slope(rest, b, c),
            mitchell_netravali_inner_slope(fraction, b, c),
            -mitchell_netravali_inner_slope(rest, b, c),
            mitchell_netravali_outer_slope(fraction, b, c),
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
/// `base` as [`filter_taps_1d`] gives it.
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
/// `base` as [`filter_taps_2d`] gives it.
///
/// Sample with a linear sampler at every combination of `low` and `high` on
/// each axis, then blend the samples, giving `high` the weight `fraction` on
/// each axis.
/// [`bilinear`](nibe_gpu::math::interpolation::bilinear) from
/// `nibe_gpu::math::interpolation` does this when you pass it the samples at
/// `(low.x, low.y)`, `(high.x, low.y)`, `(low.x, high.y)` and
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
/// `base` as [`filter_taps_3d`] gives it.
///
/// Sample with a linear sampler at every combination of `low` and `high` on
/// each axis, then blend the samples, giving `high` the weight `fraction` on
/// each axis.
/// [`trilinear`](nibe_gpu::math::interpolation::trilinear) from
/// `nibe_gpu::math::interpolation` does this when you pass it the eight
/// samples in the order of its corners: `x` changes fastest, then `y`, then
/// `z`.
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

/// The positions of two linear samples on each axis whose difference gives the
/// slope of the cubic B-spline filtered value along that axis, and how much to
/// weigh the difference.
///
/// @family CubicBsplineDerivativeLinearTaps
/// @variant type=f32
public struct CubicBsplineDerivativeLinearTaps_f32 {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis, from the centre of `base - 1` to the
    /// centre of `base`.
    low: f32,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis, from the centre of `base + 1` to
    /// the centre of `base + 2`.
    high: f32,

    /// The weight of the difference between the `high` and `low` samples on
    /// each axis, from `1/2` to `3/4`.
    weight: f32,
}

/// Returns the positions of linear samples, and the weight of their
/// difference, that give the slope of the cubic B-spline filtered value at the
/// continuous texel coordinate `texel`, along each axis, with `base` as
/// [`filter_taps_1d`] gives it.
///
/// Sample with a linear sampler at `low` and `high`. The slope per texel is
/// `weight * (high_sample - low_sample)`, the same as weighing the four texels
/// with [`cubic_bspline_derivative_weights`].
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `1.5` and `high`
/// `3.5`, the centres of texels `1` and `3`, and `weight` `1/2`: the central
/// difference of the texels either side. Halfway between texel centres, at
/// `3.0`, `low` is `2.333…`, `high` is `3.666…`, and `weight` is `3/4`.
///
/// Each slope is the difference of two samples that can be close in value,
/// so the hardware's rounding of sample positions and of its blend, described
/// in the module introduction, costs more precision here than in the filtered
/// value. Prefer 16-bit or floating-point textures.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_derivative_linear_taps
/// @variant type=f32
@must_use
public fn cubic_bspline_derivative_linear_taps_1d(
    texel: f32,
) -> CubicBsplineDerivativeLinearTaps_f32 {
    // In 3D, for a mixed Hessian entry on x and y, differencing these taps on both
    // axes and blending B-spline taps on z is equivalent to weighting texels
    // with cubic_bspline_derivative_weights on x and y and cubic_bspline_weights
    // on z.
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The derivative weights of texels `base - 1` and `base` are negative or
    // zero, those of `base + 1` and `base + 2` positive or zero, and each pair
    // sums to `weight` in magnitude, which is at least 1/2. Only the inner
    // weight of the low pair and the outer weight of the high pair are needed
    // for the sample positions.
    let weight = 0.5 + fraction * rest;
    let inner_low = fraction * (2.0 - 1.5 * fraction);
    let outer_high = 0.5 * fraction * fraction;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / weight;
    let high = base + 1.5 + outer_high / weight;
    return CubicBsplineDerivativeLinearTaps_f32(low, high, weight);
}

/// The positions of two linear samples on each axis whose difference gives the
/// slope of the cubic B-spline filtered value along that axis, and how much to
/// weigh the difference.
///
/// @family CubicBsplineDerivativeLinearTaps
/// @variant type=vec2f
public struct CubicBsplineDerivativeLinearTaps_vec2f {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis, from the centre of `base - 1` to the
    /// centre of `base`.
    low: vec2f,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis, from the centre of `base + 1` to
    /// the centre of `base + 2`.
    high: vec2f,

    /// The weight of the difference between the `high` and `low` samples on
    /// each axis, from `1/2` to `3/4`.
    weight: vec2f,
}

/// Returns the positions of linear samples, and the weight of their
/// difference, that give the slope of the cubic B-spline filtered value at the
/// continuous texel coordinate `texel`, along each axis, with `base` as
/// [`filter_taps_2d`] gives it.
///
/// The slope along one axis needs the cubic B-spline filter on the other
/// axes, so pair these taps with [`cubic_bspline_linear_taps_2d`] of
/// the same `texel`. For the slope along `x`:
///
/// - Sample with a linear sampler at `low.x` and at `high.x` on the `x` axis,
///   and at every combination of the `low` and `high` from
///   `cubic_bspline_linear_taps_2d` on the other axes: 4 samples.
/// - Blend the samples at `low.x` as `cubic_bspline_linear_taps_2d`
///   describes, giving its `high` the weight of its `fraction` on each other
///   axis, and blend the samples at `high.x` the same way.
/// - The slope per texel is `weight.x` times the blend at `high.x` minus the
///   blend at `low.x`.
///
/// The other axes work the same way, so the gradient takes 8 samples
/// in all, none of them shared with the filtered value. The result is the
/// same as weighing the texels with [`cubic_bspline_derivative_weights`] on
/// one axis and [`cubic_bspline_weights`] on the others.
///
///
/// The same taps give the mixed entry of a Hessian, the derivative along `y`
/// of the slope along `x`. Sample at `(low.x, low.y)`, `(high.x, low.y)`,
/// `(low.x, high.y)` and `(high.x, high.y)`: `s_ll`, `s_hl`, `s_lh` and
/// `s_hh`. The entry per texel squared is
/// `weight.x * weight.y * (s_hh - s_hl - s_lh + s_ll)`, the same as weighing
/// the texels with `cubic_bspline_derivative_weights` on both axes.
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `1.5` and `high`
/// `3.5`, the centres of texels `1` and `3`, and `weight` `1/2`: the central
/// difference of the texels either side. Halfway between texel centres, at
/// `3.0`, `low` is `2.333…`, `high` is `3.666…`, and `weight` is `3/4`.
///
/// Each slope is the difference of two samples that can be close in value,
/// so the hardware's rounding of sample positions and of its blend, described
/// in the module introduction, costs more precision here than in the filtered
/// value. Prefer 16-bit or floating-point textures.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_derivative_linear_taps
/// @variant type=vec2f
@must_use
public fn cubic_bspline_derivative_linear_taps_2d(
    texel: vec2f,
) -> CubicBsplineDerivativeLinearTaps_vec2f {
    // In 3D, for a mixed Hessian entry on x and y, differencing these taps on both
    // axes and blending B-spline taps on z is equivalent to weighting texels
    // with cubic_bspline_derivative_weights on x and y and cubic_bspline_weights
    // on z.
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The derivative weights of texels `base - 1` and `base` are negative or
    // zero, those of `base + 1` and `base + 2` positive or zero, and each pair
    // sums to `weight` in magnitude, which is at least 1/2. Only the inner
    // weight of the low pair and the outer weight of the high pair are needed
    // for the sample positions.
    let weight = 0.5 + fraction * rest;
    let inner_low = fraction * (2.0 - 1.5 * fraction);
    let outer_high = 0.5 * fraction * fraction;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / weight;
    let high = base + 1.5 + outer_high / weight;
    return CubicBsplineDerivativeLinearTaps_vec2f(low, high, weight);
}

/// The positions of two linear samples on each axis whose difference gives the
/// slope of the cubic B-spline filtered value along that axis, and how much to
/// weigh the difference.
///
/// @family CubicBsplineDerivativeLinearTaps
/// @variant type=vec3f
public struct CubicBsplineDerivativeLinearTaps_vec3f {
    /// The continuous texel coordinate of the sample that blends texels
    /// `base - 1` and `base` on each axis, from the centre of `base - 1` to the
    /// centre of `base`.
    low: vec3f,

    /// The continuous texel coordinate of the sample that blends texels
    /// `base + 1` and `base + 2` on each axis, from the centre of `base + 1` to
    /// the centre of `base + 2`.
    high: vec3f,

    /// The weight of the difference between the `high` and `low` samples on
    /// each axis, from `1/2` to `3/4`.
    weight: vec3f,
}

/// Returns the positions of linear samples, and the weight of their
/// difference, that give the slope of the cubic B-spline filtered value at the
/// continuous texel coordinate `texel`, along each axis, with `base` as
/// [`filter_taps_3d`] gives it.
///
/// The slope along one axis needs the cubic B-spline filter on the other
/// axes, so pair these taps with [`cubic_bspline_linear_taps_3d`] of
/// the same `texel`. For the slope along `x`:
///
/// - Sample with a linear sampler at `low.x` and at `high.x` on the `x` axis,
///   and at every combination of the `low` and `high` from
///   `cubic_bspline_linear_taps_3d` on the other axes: 8 samples.
/// - Blend the samples at `low.x` as `cubic_bspline_linear_taps_3d`
///   describes, giving its `high` the weight of its `fraction` on each other
///   axis, and blend the samples at `high.x` the same way.
/// - The slope per texel is `weight.x` times the blend at `high.x` minus the
///   blend at `low.x`.
///
/// The other axes work the same way, so the gradient takes 24 samples
/// in all, none of them shared with the filtered value. The result is the
/// same as weighing the texels with [`cubic_bspline_derivative_weights`] on
/// one axis and [`cubic_bspline_weights`] on the others.
///
///
/// To compute a mixed Hessian entry, such as the derivative along `y` of the
/// slope along `x`:
///
/// 1. Take 8 linear samples: every combination of these taps' `low` and `high`
///    on `x` and `y`, and `cubic_bspline_linear_taps_3d`'s `low` and `high` on `z`.
/// 2. Blend each pair along `z` at that function's `fraction.z`, giving `s_ll`,
///    `s_hl`, `s_lh` and `s_hh`. The subscripts select low or high on `x`, then
///    `y`; for example, `s_hl` is the blend at `high.x` and `low.y`.
/// 3. The entry per texel squared is
///    `weight.x * weight.y * (s_hh - s_hl - s_lh + s_ll)`.
///
/// For example, `2.5`, the centre of texel `2`, gives `low` `1.5` and `high`
/// `3.5`, the centres of texels `1` and `3`, and `weight` `1/2`: the central
/// difference of the texels either side. Halfway between texel centres, at
/// `3.0`, `low` is `2.333…`, `high` is `3.666…`, and `weight` is `3/4`.
///
/// Each slope is the difference of two samples that can be close in value,
/// so the hardware's rounding of sample positions and of its blend, described
/// in the module introduction, costs more precision here than in the filtered
/// value. Prefer 16-bit or floating-point textures.
///
/// Every component of `texel` must be greater than -2^15 and less than 2^15.
/// There each returned coordinate is within 2^-9 of a texel of its exact
/// value, finer than the hardware's rounding of sample positions. Beyond that
/// range the coordinates lose too many bits for the filter to hold.
///
/// @family cubic_bspline_derivative_linear_taps
/// @variant type=vec3f
@must_use
public fn cubic_bspline_derivative_linear_taps_3d(
    texel: vec3f,
) -> CubicBsplineDerivativeLinearTaps_vec3f {
    // In 3D, for a mixed Hessian entry on x and y, differencing these taps on both
    // axes and blending B-spline taps on z is equivalent to weighting texels
    // with cubic_bspline_derivative_weights on x and y and cubic_bspline_weights
    // on z.
    // The coordinate's position past the centre of `base`, as in `filter_taps`.
    let centred = texel - 0.5;
    let base = floor(centred);
    let fraction = centred - base;
    let rest = 1.0 - fraction;

    // The derivative weights of texels `base - 1` and `base` are negative or
    // zero, those of `base + 1` and `base + 2` positive or zero, and each pair
    // sums to `weight` in magnitude, which is at least 1/2. Only the inner
    // weight of the low pair and the outer weight of the high pair are needed
    // for the sample positions.
    let weight = 0.5 + fraction * rest;
    let inner_low = fraction * (2.0 - 1.5 * fraction);
    let outer_high = 0.5 * fraction * fraction;

    // Each sample sits between the centres of its pair, closer to the texel
    // with more weight, so that linear filtering blends them in proportion.
    let low = base - 0.5 + inner_low / weight;
    let high = base + 1.5 + outer_high / weight;
    return CubicBsplineDerivativeLinearTaps_vec3f(low, high, weight);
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
/// as [`filter_taps_1d`] gives it.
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
/// as [`filter_taps_2d`] gives it.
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
/// as [`filter_taps_3d`] gives it.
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
