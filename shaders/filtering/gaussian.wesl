// Generated from src/shaders/filtering/gaussian.wesl.j2. Do not edit.
//! Gaussian blur of any width for images, volumes and samples you load
//! yourself.
//!
//! For a small fixed blur, the
//! [seven-tap binomial passes](nibe_gpu::filtering::texture::binomial7_x) are
//! close to a Gaussian with a standard deviation of 1.22 and cost seven loads.
//!
//! ### Blurring a texture
//!
//! Run one pass per axis, each reading the previous pass's output and writing
//! to a separate texture. The bindings, dispatch sizes and formats are the same
//! as for the [binomial passes](../tutorial/texture_filtering.md). For colour
//! images use linear values and premultiply by alpha before blurring.
//!
//! This horizontal pass writes a temporary image the same size as `src`. For
//! the vertical pass bind the temporary image as `src` and use
//! [`gaussian_blur_y_2d`]. For volumes add a third pass along Z.
//!
//! ```wesl
//! import nibe_gpu::filtering::gaussian::gaussian_blur_x_2d;
//!
//! @group(0) @binding(0) var src: texture_2d<f32>;
//! @group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;
//! @group(0) @binding(2) var<uniform> sigma: f32;
//!
//! @compute @workgroup_size(8, 8)
//! fn horizontal(@builtin(global_invocation_id) id: vec3u) {
//!     if any(id.xy >= textureDimensions(src)) { return; }
//!     textureStore(dst, id.xy, gaussian_blur_x_2d(src, vec2i(id.xy), 0u, sigma));
//! }
//! ```
//!
//! ### Choosing a width
//!
//! `sigma` is the standard deviation of the blur, in texels or samples. Each
//! pass uses the samples up to `ceil(3 * sigma)` steps away on either side,
//! called the radius, and scales their weights to sum to one.
//!
//! - From `0.6` up to the maximum, the actual standard deviation of the weights
//!   is at most 1.3% below `sigma`.
//! - Under `0.6` the grid is too coarse to follow the curve, and the blur is
//!   weaker than `sigma` suggests. The actual standard deviation is about 7%
//!   low at `0.5`, 29% low at `0.4` and 71% low at `0.3`.
//! - At `0.16` and below, including zero and negative values, there is no blur.
//!   The neighbours' weights would be too small to affect an `f32`.
//! - Above [`gaussian_max_sigma`], the blur stays at that width.
//!
//! You can animate `sigma`. Each time the radius grows by one, the result moves
//! by at most about 0.1% of the difference between the largest and smallest
//! sample in reach.
//!
//! For speed, blur a smaller mip level well before `sigma` reaches the maximum,
//! where each pass loads 193 texels per result. Each level halves the `sigma`
//! needed.
//!
//! Repeated blurs also add up. Away from the edges, blurs whose actual standard
//! deviations are $`s_1`$ and $`s_2`$ combine to $`\sqrt{s_1^2 + s_2^2}`$.
//!
//! ### Weighing your own samples
//!
//! Use [`gaussian_kernel`] and [`gaussian_weight`] to blur a buffer, or a
//! texture with another edge rule. This blurs a row of an image whose left and
//! right edges join:
//!
//! ```wesl
//! import nibe_gpu::filtering::gaussian::{gaussian_kernel, gaussian_weight};
//! import nibe_gpu::sampling::load::load_wrapped_2d_f32;
//!
//! fn blur_wrapped_x(src: texture_2d<f32>, p: vec2i, level: u32, sigma: f32) -> vec4f {
//!     let kernel = gaussian_kernel(sigma);
//!     var sum = vec4f(0.0);
//!     for (var i = -kernel.radius; i <= kernel.radius; i++) {
//!         let texel = load_wrapped_2d_f32(src, p + vec2i(i, 0), level);
//!         sum += gaussian_weight(kernel, i) * texel;
//!     }
//!     return sum;
//! }
//! ```
//!
//! To leave out missing samples, also add up the weights you use and divide by
//! that total.

import nibe_gpu::sampling::load::{load_clamped_2d_f32, load_clamped_3d_f32};

/// The largest standard deviation the functions in this module use. A larger
/// `sigma` gives the same result as this one, with a radius of 96.
public const gaussian_max_sigma: f32 = 32.0;

// The radius for `gaussian_max_sigma`. It bounds every loop in this module.
const max_radius: i32 = 96i;

// At this width a direct neighbour weighs exp(-19.5), or 3.3e-9, which is below
// half an ULP of the centre's weight.
const min_sigma: f32 = 0.16;

/// The weights of a Gaussian blur. Create it with [`gaussian_kernel`] and read
/// the weights with [`gaussian_weight`].
public struct GaussianKernel {
    /// How many samples to use on each side of the centre, from 0 to 96. The
    /// kernel covers the offsets from `-radius` to `radius`.
    radius: i32,

    /// The rate at which the weights fall with the square of the offset:
    /// $`1 / (2 \sigma^2)`$.
    falloff: f32,

    /// The weight of the centre sample.
    scale: f32,
}

// Returns the kernel for `sigma` before normalization, with a centre weight of
// one.
fn unscaled_kernel(sigma: f32) -> GaussianKernel {
    let width = clamp(sigma, min_sigma, gaussian_max_sigma);

    // The integer limit keeps loops bounded whatever the float maths gives.
    let reach = min(i32(ceil(3.0 * width)), max_radius);
    let radius = select(0i, reach, sigma > min_sigma);

    return GaussianKernel(radius, 0.5 / (width * width), 1.0);
}

/// Returns the kernel of a Gaussian blur with standard deviation `sigma`,
/// measured in samples.
///
/// The radius is `ceil(3 * sigma)`, and may be one larger when `3 * sigma` is
/// within rounding of a whole number. A `sigma` of `0.16` or less, including
/// zero and negative values, gives a radius of zero and a single weight of one.
/// A `sigma` above [`gaussian_max_sigma`] counts as that maximum.
///
/// This adds up all the weights, so call it once and reuse the result for every
/// sample.
@must_use public fn gaussian_kernel(sigma: f32) -> GaussianKernel {
    var kernel = unscaled_kernel(sigma);

    // Every weight but the centre's appears on both sides.
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        total += 2.0 * gaussian_weight(kernel, i);
    }

    kernel.scale = 1.0 / total;
    return kernel;
}

/// Returns the weight of the sample `offset` steps from the centre of `kernel`.
///
/// Opposite offsets have the same weight. Offsets beyond `kernel.radius` on
/// either side have a weight of zero. The weights from `-kernel.radius` to
/// `kernel.radius` sum to one, within 2^-16 plus the rounding of your own sum.
@must_use public fn gaussian_weight(kernel: GaussianKernel, offset: i32) -> f32 {
    let d = f32(offset);
    let weight = kernel.scale * exp(-kernel.falloff * d * d);
    return select(0.0, weight, abs(offset) <= kernel.radius);
}

/// Returns the Gaussian blur along the x axis at texel `coord`, with
/// standard deviation `sigma` in texels of mip level `level`.
///
/// Each channel is filtered independently. Samples beyond either edge repeat
/// the nearest edge texel, even on an axis shorter than the kernel.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// A call loads `2 * radius + 1` texels, with the radius that
/// [`gaussian_kernel`] describes: `ceil(3 * sigma)`, up to 96. A `sigma` of
/// `0.16` or less gives the texel itself, and a `sigma` above
/// [`gaussian_max_sigma`] counts as that maximum.
///
/// Rounding error is at most 2^-15 times the largest loaded magnitude in each
/// channel, after format conversion.
///
/// @family gaussian_blur_x
/// @variant dim=2d
@must_use
public fn gaussian_blur_x_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, sigma: f32) -> vec4f {
    let kernel = unscaled_kernel(sigma);

    // Start with the centre, then add the texels on both sides in pairs.
    var sum = load_clamped_2d_f32(tex, coord, level);
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;

        let weight = gaussian_weight(kernel, i);
        let pair = load_clamped_2d_f32(tex, before, level) + load_clamped_2d_f32(tex, after, level);
        sum += weight * pair;
        total += 2.0 * weight;
    }

    return sum / total;
}

/// Returns the Gaussian blur along the y axis at texel `coord`, with
/// standard deviation `sigma` in texels of mip level `level`.
///
/// Each channel is filtered independently. Samples beyond either edge repeat
/// the nearest edge texel, even on an axis shorter than the kernel.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// A call loads `2 * radius + 1` texels, with the radius that
/// [`gaussian_kernel`] describes: `ceil(3 * sigma)`, up to 96. A `sigma` of
/// `0.16` or less gives the texel itself, and a `sigma` above
/// [`gaussian_max_sigma`] counts as that maximum.
///
/// Rounding error is at most 2^-15 times the largest loaded magnitude in each
/// channel, after format conversion.
///
/// @family gaussian_blur_y
/// @variant dim=2d
@must_use
public fn gaussian_blur_y_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, sigma: f32) -> vec4f {
    let kernel = unscaled_kernel(sigma);

    // Start with the centre, then add the texels on both sides in pairs.
    var sum = load_clamped_2d_f32(tex, coord, level);
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;

        let weight = gaussian_weight(kernel, i);
        let pair = load_clamped_2d_f32(tex, before, level) + load_clamped_2d_f32(tex, after, level);
        sum += weight * pair;
        total += 2.0 * weight;
    }

    return sum / total;
}

/// Returns the Gaussian blur along the x axis at texel `coord`, with
/// standard deviation `sigma` in texels of mip level `level`.
///
/// Each channel is filtered independently. Samples beyond either edge repeat
/// the nearest edge texel, even on an axis shorter than the kernel.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// A call loads `2 * radius + 1` texels, with the radius that
/// [`gaussian_kernel`] describes: `ceil(3 * sigma)`, up to 96. A `sigma` of
/// `0.16` or less gives the texel itself, and a `sigma` above
/// [`gaussian_max_sigma`] counts as that maximum.
///
/// Rounding error is at most 2^-15 times the largest loaded magnitude in each
/// channel, after format conversion.
///
/// @family gaussian_blur_x
/// @variant dim=3d
@must_use
public fn gaussian_blur_x_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, sigma: f32) -> vec4f {
    let kernel = unscaled_kernel(sigma);

    // Start with the centre, then add the texels on both sides in pairs.
    var sum = load_clamped_3d_f32(tex, coord, level);
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;

        let weight = gaussian_weight(kernel, i);
        let pair = load_clamped_3d_f32(tex, before, level) + load_clamped_3d_f32(tex, after, level);
        sum += weight * pair;
        total += 2.0 * weight;
    }

    return sum / total;
}

/// Returns the Gaussian blur along the y axis at texel `coord`, with
/// standard deviation `sigma` in texels of mip level `level`.
///
/// Each channel is filtered independently. Samples beyond either edge repeat
/// the nearest edge texel, even on an axis shorter than the kernel.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// A call loads `2 * radius + 1` texels, with the radius that
/// [`gaussian_kernel`] describes: `ceil(3 * sigma)`, up to 96. A `sigma` of
/// `0.16` or less gives the texel itself, and a `sigma` above
/// [`gaussian_max_sigma`] counts as that maximum.
///
/// Rounding error is at most 2^-15 times the largest loaded magnitude in each
/// channel, after format conversion.
///
/// @family gaussian_blur_y
/// @variant dim=3d
@must_use
public fn gaussian_blur_y_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, sigma: f32) -> vec4f {
    let kernel = unscaled_kernel(sigma);

    // Start with the centre, then add the texels on both sides in pairs.
    var sum = load_clamped_3d_f32(tex, coord, level);
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;

        let weight = gaussian_weight(kernel, i);
        let pair = load_clamped_3d_f32(tex, before, level) + load_clamped_3d_f32(tex, after, level);
        sum += weight * pair;
        total += 2.0 * weight;
    }

    return sum / total;
}

/// Returns the Gaussian blur along the z axis at texel `coord`, with
/// standard deviation `sigma` in texels of mip level `level`.
///
/// Each channel is filtered independently. Samples beyond either edge repeat
/// the nearest edge texel, even on an axis shorter than the kernel.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// A call loads `2 * radius + 1` texels, with the radius that
/// [`gaussian_kernel`] describes: `ceil(3 * sigma)`, up to 96. A `sigma` of
/// `0.16` or less gives the texel itself, and a `sigma` above
/// [`gaussian_max_sigma`] counts as that maximum.
///
/// Rounding error is at most 2^-15 times the largest loaded magnitude in each
/// channel, after format conversion.
@must_use
public fn gaussian_blur_z_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, sigma: f32) -> vec4f {
    let kernel = unscaled_kernel(sigma);

    // Start with the centre, then add the texels on both sides in pairs.
    var sum = load_clamped_3d_f32(tex, coord, level);
    var total = 1.0;
    for(var i = 1i; i <= kernel.radius; i++) {
        var before = coord;
        var after = coord;
        before.z -= i;
        after.z += i;

        let weight = gaussian_weight(kernel, i);
        let pair = load_clamped_3d_f32(tex, before, level) + load_clamped_3d_f32(tex, after, level);
        sum += weight * pair;
        total += 2.0 * weight;
    }

    return sum / total;
}
