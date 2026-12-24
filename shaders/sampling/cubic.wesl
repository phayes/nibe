// Generated from src/shaders/sampling/cubic.wesl.j2. Do not edit.
//! Sample a 2D or 3D texture with a cubic filter, which gives a smoother or
//! sharper enlarged image than linear filtering.
//!
//! Each function takes the same arguments as `textureSampleLevel` and returns
//! the filtered value from one mip level. Cubic filters help when a texel
//! covers several pixels. When texels are smaller than pixels, ordinary mipmapped
//! sampling usually looks as good and costs less.
//!
//! ### Choosing a filter
//!
//! - [`sample_cubic_bspline`] blurs. The result changes smoothly and never
//!   leaves the range of the texels, but even at a texel's centre it blends in
//!   the neighbours. Use it for smooth fields such as fog density or soft light.
//! - [`sample_catmull_rom`] passes through the texels: at a texel's centre you
//!   get that texel's value. It keeps detail, but can overshoot near sharp
//!   edges. Use it to enlarge images.
//!
//! | Function | Samples in 2D | Samples in 3D |
//! | --- | --- | --- |
//! | `sample_cubic_bspline` | 4 | 8 |
//! | `sample_catmull_rom` | 9 | 27 |
//!
//! Some renderers use a 5-sample Catmull–Rom filter in 2D. It leaves out the
//! four corner samples, so it is an approximation and its results differ
//! slightly from these.
//!
//! The B-spline can pass through your texels if you prefilter them: replace
//! them beforehand with values chosen so that the blur gives back the originals.
//! Prefiltered values can lie outside the original range, so store them in a
//! format that can hold them.
//!
//! ### Setting up the sampler and texture
//!
//! - Set both `magFilter` and `minFilter` of the sampler to `linear`. A
//!   nearest sampler compiles but gives wrong results.
//! - Keep the level you ask for between the sampler's `lodMinClamp` and
//!   `lodMaxClamp`. Otherwise the sampler reads a different level.
//! - Use a filterable format, such as `rgba8unorm` or `rgba16float`.
//!   `r32float`, `rg32float` and `rgba32float` need the device feature
//!   `float32-filterable`.
//! - Keep every texel finite. An infinite or NaN texel can spoil results up to
//!   two texels away, even where its weight is zero.
//!
//! For other formats, load the texels yourself and weigh them with
//! [`cubic_bspline_weights`](nibe_gpu::sampling::filter_weights::cubic_bspline_weights)
//! or [`catmull_rom_weights`](nibe_gpu::sampling::filter_weights::catmull_rom_weights).
//!
//! ### Edges
//!
//! The sampler's address mode supplies the texels beyond each edge.
//! `clamp-to-edge` repeats the edge texel, `repeat` tiles the texture without a
//! seam, and `mirror-repeat` reflects it. Each axis can use a different mode.
//!
//! An atlas packs several images into one texture. The address mode doesn't
//! apply between them, and these filters read up to two texels past an image's
//! edge. Leave a border of two texels around each image, at every mip level you
//! sample, and fill it with the texels that should appear beyond the edge.
//!
//! ### Precision
//!
//! The GPU's linear filter rounds the position of each sample, often to 1/256
//! of a texel. WebGPU sets no limit, and Vulkan allows steps as coarse as 1/16.
//! With steps of 1/256, each axis can shift a sample's blend by up to 1/512 of
//! the difference between neighbouring texels. Some GPUs also round the blend
//! of 8-bit textures.
//!
//! These errors can show as faint bands when you enlarge a texture greatly or
//! take differences of nearby results. Load and weigh the texels yourself, as
//! above, when you need full `f32` precision.
//!
//! ### Blending mip levels
//!
//! To blend between mip levels, filter each level separately and mix the
//! results.
//!
//! ```wesl
//! import nibe_gpu::sampling::cubic::sample_catmull_rom_2d;
//!
//! @group(0) @binding(0) var albedo: texture_2d<f32>;
//! @group(0) @binding(1) var linear_sampler: sampler;
//!
//! // The colour at `uv`, where a `lod` of 1.5 is halfway between levels 1 and 2.
//! fn sharp_albedo(uv: vec2f, lod: f32) -> vec4f {
//!     let last = textureNumLevels(albedo) - 1u;
//!     let clamped = clamp(lod, 0.0, f32(last));
//!     let fine = u32(clamped);
//!     let coarse = min(fine + 1u, last);
//!     let colour = mix(
//!         sample_catmull_rom_2d(albedo, linear_sampler, uv, fine),
//!         sample_catmull_rom_2d(albedo, linear_sampler, uv, coarse),
//!         clamped - f32(fine),
//!     );
//!     // Overshoot can take a channel outside the range of the texels.
//!     return saturate(colour);
//! }
//! ```

// Provenance: original Nibe code.

import nibe_gpu::math::interpolation::{bilinear_vec4f, trilinear_vec4f};
import nibe_gpu::sampling::filter_weights::{
    catmull_rom_linear_taps_2d,
    catmull_rom_linear_taps_3d,
    cubic_bspline_linear_taps_2d,
    cubic_bspline_linear_taps_3d
};
import nibe_gpu::sampling::texel::{texel_to_uv_2d, texel_to_uv_3d, uv_to_texel_2d, uv_to_texel_3d};

/// Returns the value of `tex` at `uv` in mip level `level`, smoothed with the
/// cubic B-spline filter.
///
/// The result varies smoothly with `uv` and stays within the range of the
/// texels read. It blurs: a texel's centre blends in the neighbouring texels.
///
/// A texel has a weight of 4/9 in the result at its own centre. The filter
/// blends 16 texels using 4 samples.
///
/// Pass a sampler with linear `magFilter` and `minFilter`, a view with a
/// filterable format, and a `level` below `textureNumLevels(tex)`. The
/// sampler's address mode applies beyond the edges.
///
/// `uv` runs from `0` to `1` across the texture. It may lie outside that range,
/// but each component of `uv * vec2f(textureDimensions(tex, level))` must be
/// greater than -2^15 and less than 2^15.
///
/// @family sample_cubic_bspline
/// @variant dim=2d
@must_use
public fn sample_cubic_bspline_2d(
    tex: texture_2d<f32>,
    linear_sampler: sampler,
    uv: vec2f,
    level: u32,
) -> vec4f {
    let dims = textureDimensions(tex, level);
    let taps = cubic_bspline_linear_taps_2d(uv_to_texel_2d(uv, dims));
    let low = texel_to_uv_2d(taps.low, dims);
    let high = texel_to_uv_2d(taps.high, dims);

    // Blend the samples at every combination of `low` and `high`.
    let lod = f32(level);
    return bilinear_vec4f(
            textureSampleLevel(tex, linear_sampler, vec2f(low.x, low.y), lod),
            textureSampleLevel(tex, linear_sampler, vec2f(high.x, low.y), lod),
            textureSampleLevel(tex, linear_sampler, vec2f(low.x, high.y), lod),
            textureSampleLevel(tex, linear_sampler, vec2f(high.x, high.y), lod),
            taps.fraction,
        );
}

/// Returns the value of `tex` at `uv` in mip level `level`, smoothed with the
/// cubic B-spline filter.
///
/// The result varies smoothly with `uv` and stays within the range of the
/// texels read. It blurs: a texel's centre blends in the neighbouring texels.
///
/// A texel has a weight of 8/27 in the result at its own centre. The filter
/// blends 64 texels using 8 samples. Prefer 16-bit or floating-point formats,
/// since rounding in 8-bit blends can show in volumes.
///
/// Pass a sampler with linear `magFilter` and `minFilter`, a view with a
/// filterable format, and a `level` below `textureNumLevels(tex)`. The
/// sampler's address mode applies beyond the edges.
///
/// `uv` runs from `0` to `1` across the texture. It may lie outside that range,
/// but each component of `uv * vec3f(textureDimensions(tex, level))` must be
/// greater than -2^15 and less than 2^15.
///
/// @family sample_cubic_bspline
/// @variant dim=3d
@must_use
public fn sample_cubic_bspline_3d(
    tex: texture_3d<f32>,
    linear_sampler: sampler,
    uv: vec3f,
    level: u32,
) -> vec4f {
    let dims = textureDimensions(tex, level);
    let taps = cubic_bspline_linear_taps_3d(uv_to_texel_3d(uv, dims));
    let low = texel_to_uv_3d(taps.low, dims);
    let high = texel_to_uv_3d(taps.high, dims);

    // Blend the samples at every combination of `low` and `high`.
    let lod = f32(level);
    return trilinear_vec4f(
            textureSampleLevel(tex, linear_sampler, vec3f(low.x, low.y, low.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(high.x, low.y, low.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(low.x, high.y, low.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(high.x, high.y, low.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(low.x, low.y, high.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(high.x, low.y, high.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(low.x, high.y, high.z), lod),
            textureSampleLevel(tex, linear_sampler, vec3f(high.x, high.y, high.z), lod),
            taps.fraction,
        );
}

/// Returns the value of `tex` at `uv` in mip level `level`, filtered with the
/// Catmull–Rom cubic filter.
///
/// The filter passes through the texels: at a texel's centre the result is that
/// texel's value, within the GPU's filtering precision.
///
/// The result can overshoot the texels near sharp edges. For texels from `0` to
/// `1` it lies between `-9/32` and `41/32`, about `-0.28` and `1.28`. Clamp it
/// if that matters.
///
/// The filter blends 16 texels using 9 samples.
///
/// Pass a sampler with linear `magFilter` and `minFilter`, a view with a
/// filterable format, and a `level` below `textureNumLevels(tex)`. The
/// sampler's address mode applies beyond the edges.
///
/// `uv` runs from `0` to `1` across the texture. It may lie outside that range,
/// but each component of `uv * vec2f(textureDimensions(tex, level))` must be
/// greater than -2^15 and less than 2^15.
///
/// @family sample_catmull_rom
/// @variant dim=2d
@must_use
public fn sample_catmull_rom_2d(
    tex: texture_2d<f32>,
    linear_sampler: sampler,
    uv: vec2f,
    level: u32,
) -> vec4f {
    let dims = textureDimensions(tex, level);
    let taps = catmull_rom_linear_taps_2d(uv_to_texel_2d(uv, dims));
    let low = texel_to_uv_2d(taps.low, dims);
    let middle = texel_to_uv_2d(taps.middle, dims);
    let high = texel_to_uv_2d(taps.high, dims);

    // Filter each row along x, then add the rows by their weights on the other
    // axis.
    let lod = f32(level);
    var sum = vec4f(0.0);

    sum += taps.low_weight.y
        * (taps.low_weight.x * textureSampleLevel(tex, linear_sampler, vec2f(low.x, low.y), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(middle.x, low.y), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(high.x, low.y), lod));

    sum += taps.middle_weight.y
        * (taps.low_weight.x * textureSampleLevel(tex, linear_sampler, vec2f(low.x, middle.y), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(middle.x, middle.y), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(high.x, middle.y), lod));

    sum += taps.high_weight.y
        * (taps.low_weight.x * textureSampleLevel(tex, linear_sampler, vec2f(low.x, high.y), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(middle.x, high.y), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec2f(high.x, high.y), lod));

    return sum;
}

/// Returns the value of `tex` at `uv` in mip level `level`, filtered with the
/// Catmull–Rom cubic filter.
///
/// The filter passes through the texels: at a texel's centre the result is that
/// texel's value, within the GPU's filtering precision.
///
/// The result can overshoot the texels near sharp edges. For texels from `0` to
/// `1` it lies between `-61/128` and `189/128`, about `-0.48` and `1.48`. Clamp
/// it if that matters.
///
/// The filter blends 64 texels using 27 samples. Prefer 16-bit or
/// floating-point formats, since rounding in 8-bit blends can show in volumes.
///
/// Pass a sampler with linear `magFilter` and `minFilter`, a view with a
/// filterable format, and a `level` below `textureNumLevels(tex)`. The
/// sampler's address mode applies beyond the edges.
///
/// `uv` runs from `0` to `1` across the texture. It may lie outside that range,
/// but each component of `uv * vec3f(textureDimensions(tex, level))` must be
/// greater than -2^15 and less than 2^15.
///
/// @family sample_catmull_rom
/// @variant dim=3d
@must_use
public fn sample_catmull_rom_3d(
    tex: texture_3d<f32>,
    linear_sampler: sampler,
    uv: vec3f,
    level: u32,
) -> vec4f {
    let dims = textureDimensions(tex, level);
    let taps = catmull_rom_linear_taps_3d(uv_to_texel_3d(uv, dims));
    let low = texel_to_uv_3d(taps.low, dims);
    let middle = texel_to_uv_3d(taps.middle, dims);
    let high = texel_to_uv_3d(taps.high, dims);

    // Filter each row along x, then add the rows by their weights on the other
    // axes.
    let lod = f32(level);
    var sum = vec4f(0.0);

    sum += taps.low_weight.z * taps.low_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, low.y, low.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, low.y, low.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, low.y, low.z), lod));

    sum += taps.low_weight.z * taps.middle_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, middle.y, low.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, middle.y, low.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, middle.y, low.z), lod));

    sum += taps.low_weight.z * taps.high_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, high.y, low.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, high.y, low.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, high.y, low.z), lod));

    sum += taps.middle_weight.z * taps.low_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, low.y, middle.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, low.y, middle.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, low.y, middle.z), lod));

    sum += taps.middle_weight.z * taps.middle_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, middle.y, middle.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, middle.y, middle.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, middle.y, middle.z), lod));

    sum += taps.middle_weight.z * taps.high_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, high.y, middle.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, high.y, middle.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, high.y, middle.z), lod));

    sum += taps.high_weight.z * taps.low_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, low.y, high.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, low.y, high.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, low.y, high.z), lod));

    sum += taps.high_weight.z * taps.middle_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, middle.y, high.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, middle.y, high.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, middle.y, high.z), lod));

    sum += taps.high_weight.z * taps.high_weight.y
        * (taps.low_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(low.x, high.y, high.z), lod)
            + taps.middle_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(middle.x, high.y, high.z), lod)
            + taps.high_weight.x
            * textureSampleLevel(tex, linear_sampler, vec3f(high.x, high.y, high.z), lod));

    return sum;
}
