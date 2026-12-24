// Generated from src/shaders/filtering/bilateral.wesl.j2. Do not edit.
//! Bilateral filter: smooth an image or volume while keeping its edges sharp.
//!
//! Like a [Gaussian blur](nibe_gpu::filtering::gaussian::gaussian_blur_x), the
//! filter averages the neighbours of each texel and gives nearer ones more
//! weight. It also gives less weight to neighbours whose value differs from the
//! centre's, so texels across an edge hardly mix. Use it to remove noise.
//!
//! This pass smooths `src` into a texture of the same size:
//!
//! ```wesl
//! import nibe_gpu::filtering::bilateral::bilateral_filter_2d;
//!
//! @group(0) @binding(0) var src: texture_2d<f32>;
//! @group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;
//!
//! @compute @workgroup_size(8, 8)
//! fn denoise(@builtin(global_invocation_id) id: vec3u) {
//!     if any(id.xy >= textureDimensions(src)) { return; }
//!     textureStore(dst, id.xy, bilateral_filter_2d(src, vec2i(id.xy), 0u, 1.5, 0.1));
//! }
//! ```
//!
//! ### Choosing the two widths
//!
//! - `sigma` is the reach of the filter in texels, as for the Gaussian blur.
//! - `range_sigma` is how far apart two values can be and still mix, in the
//!   units of the texture. A neighbour that differs by `range_sigma` keeps 61%
//!   of its weight, one that differs by three times as much keeps 1.1%, and one
//!   that differs by 16 times as much has none.
//!
//! Set `range_sigma` above the noise and well below the edges to keep. A very
//! large value gives a plain Gaussian blur, and zero leaves the image as it is.
//!
//! The difference between two texels covers all their channels together. A grey
//! step of `d` in red, green and blue counts as `1.73 * d`, so an RGB image
//! needs a larger `range_sigma` than a single channel with the same steps.
//!
//! ### Limits
//!
//! A single texel far brighter or darker than its surroundings stays, because
//! nothing nearby is similar to it. If you sharpen an image by amplifying what
//! the filter removed, edges can gain thin bands of reversed contrast.
//!
//! ### Cost
//!
//! The filter can't be split into one pass per axis, because the weights
//! depend on the centre's value. Each call reads a whole square or cube, so its
//! cost grows quickly with `sigma`:
//!
//! | `sigma` | Loads in 2D | Loads in 3D |
//! | --- | --- | --- |
//! | `1` | 49 | 343 |
//! | `2` | 169 | 2197 |
//! | `5` | 961 | 2197, capped at `2` |
//!
//! ### Finding edges in another texture
//!
//! To smooth one image along the edges of another, write the loop yourself.
//! Multiply the distance weights by a [`bilateral_range_weight`] for each guide,
//! and divide by the total.
//!
//! This smooths noisy lighting over each surface of a scene. It measures how far
//! a neighbour lies from the flat plane through the centre, so a sloped surface
//! is smoothed as well as one that faces the camera. Comparing depths alone
//! would treat a steep slope as a row of edges.
//!
//! ```wesl
//! import nibe_gpu::filtering::bilateral::{
//!     bilateral_range_weight_f32,
//!     bilateral_range_weight_vec3f,
//! };
//! import nibe_gpu::filtering::gaussian::{gaussian_kernel, gaussian_weight};
//! import nibe_gpu::sampling::load::load_clamped_2d_f32;
//!
//! // Smooths `lighting` at texel `p`. `normals` holds unit normals and
//! // `positions` holds points in the same space.
//! fn smooth_lighting(
//!     lighting: texture_2d<f32>, normals: texture_2d<f32>, positions: texture_2d<f32>, p: vec2i,
//! ) -> vec4f {
//!     let kernel = gaussian_kernel(1.0);
//!     let normal = load_clamped_2d_f32(normals, p, 0u).xyz;
//!     let position = load_clamped_2d_f32(positions, p, 0u).xyz;
//!     var sum = vec4f(0.0);
//!     var total = 0.0;
//!     for (var y = -kernel.radius; y <= kernel.radius; y++) {
//!         for (var x = -kernel.radius; x <= kernel.radius; x++) {
//!             let q = p + vec2i(x, y);
//!             let offset = load_clamped_2d_f32(positions, q, 0u).xyz - position;
//!             let weight = gaussian_weight(kernel, x) * gaussian_weight(kernel, y)
//!                 * bilateral_range_weight_vec3f(load_clamped_2d_f32(normals, q, 0u).xyz, normal, 0.2)
//!                 * bilateral_range_weight_f32(dot(normal, offset), 0.0, 0.05);
//!             sum += weight * load_clamped_2d_f32(lighting, q, 0u);
//!             total += weight;
//!         }
//!     }
//!     return sum / total;
//! }
//! ```
//!
//! The total is never zero, because the centre always matches itself.
//!
//! The width for the plane, `0.05` here, is in the units of `positions`. Keep it
//! above their rounding error. If you have depths but no positions, pass the
//! neighbour's depth as `value` and the depth you expect there from the slope
//! at the centre as `centre`.
//!
//! Some renderers weigh unit normals by `pow(dot(a, b), k)`. For small angles, a
//! `range_sigma` of `1 / sqrt(k)` does the same, such as `0.09` for a power of
//! `128`.

import nibe_gpu::filtering::gaussian::{gaussian_kernel, gaussian_weight};
import nibe_gpu::sampling::load::{load_clamped_2d_f32, load_clamped_3d_f32};

/// The largest `sigma` that [`bilateral_filter_2d`] uses. A larger one gives
/// the same result as this one, with a radius of 15.
public const bilateral_max_sigma_2d: f32 = 5.0;

/// The largest `sigma` that [`bilateral_filter_3d`] uses. A larger one gives
/// the same result as this one, with a radius of 6.
public const bilateral_max_sigma_3d: f32 = 2.0;

// The smallest range width, 2^-60, avoids dividing by zero.
const min_range_sigma: f32 = 8.673617379884035e-19;

// A component this many widths away gives exp(-128), which is zero in `f32`.
// Limiting it there keeps its square finite.
const max_steps: f32 = 16.0;

/// Returns how much a sample counts towards a bilateral filter, judged only by
/// how far its `value` lies from the `centre` value. For a distance of $`d`$ and
/// a `range_sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{d^2}{2 \sigma^2}\right)
/// ```
///
/// It is `1` for equal values, about `0.61` at a distance of `range_sigma`, and
/// `0` from 16 times `range_sigma`. The weights of several samples don't sum to
/// one, so divide by their total.
///
/// A `range_sigma` of zero or less gives `1` for equal values and `0` for
/// others.
///
/// @family bilateral_range_weight
/// @variant type=f32
@must_use public fn bilateral_range_weight_f32(value: f32, centre: f32, range_sigma: f32) -> f32 {
    let steps = min(abs(value - centre) / max(range_sigma, min_range_sigma), max_steps);
    return exp(-0.5 * steps * steps);
}

/// Returns how much a sample counts towards a bilateral filter, judged only by
/// how far its `value` lies from the `centre` value. For a distance of $`d`$ and
/// a `range_sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{d^2}{2 \sigma^2}\right)
/// ```
///
/// It is `1` for equal values, about `0.61` at a distance of `range_sigma`, and
/// `0` from 16 times `range_sigma`. The weights of several samples don't sum to
/// one, so divide by their total.
///
/// The distance is the length of the difference between the two vectors.
///
/// A `range_sigma` of zero or less gives `1` for equal values and `0` for
/// others.
///
/// @family bilateral_range_weight
/// @variant type=vec2f
@must_use
public fn bilateral_range_weight_vec2f(value: vec2f, centre: vec2f, range_sigma: f32) -> f32 {
    let steps = min(abs(value - centre) / max(range_sigma, min_range_sigma), vec2f(max_steps));
    return exp(-0.5 * dot(steps, steps));
}

/// Returns how much a sample counts towards a bilateral filter, judged only by
/// how far its `value` lies from the `centre` value. For a distance of $`d`$ and
/// a `range_sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{d^2}{2 \sigma^2}\right)
/// ```
///
/// It is `1` for equal values, about `0.61` at a distance of `range_sigma`, and
/// `0` from 16 times `range_sigma`. The weights of several samples don't sum to
/// one, so divide by their total.
///
/// The distance is the length of the difference between the two vectors.
///
/// A `range_sigma` of zero or less gives `1` for equal values and `0` for
/// others.
///
/// @family bilateral_range_weight
/// @variant type=vec3f
@must_use
public fn bilateral_range_weight_vec3f(value: vec3f, centre: vec3f, range_sigma: f32) -> f32 {
    let steps = min(abs(value - centre) / max(range_sigma, min_range_sigma), vec3f(max_steps));
    return exp(-0.5 * dot(steps, steps));
}

/// Returns how much a sample counts towards a bilateral filter, judged only by
/// how far its `value` lies from the `centre` value. For a distance of $`d`$ and
/// a `range_sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{d^2}{2 \sigma^2}\right)
/// ```
///
/// It is `1` for equal values, about `0.61` at a distance of `range_sigma`, and
/// `0` from 16 times `range_sigma`. The weights of several samples don't sum to
/// one, so divide by their total.
///
/// The distance is the length of the difference between the two vectors.
///
/// A `range_sigma` of zero or less gives `1` for equal values and `0` for
/// others.
///
/// @family bilateral_range_weight
/// @variant type=vec4f
@must_use
public fn bilateral_range_weight_vec4f(value: vec4f, centre: vec4f, range_sigma: f32) -> f32 {
    let steps = min(abs(value - centre) / max(range_sigma, min_range_sigma), vec4f(max_steps));
    return exp(-0.5 * dot(steps, steps));
}

/// Returns the bilateral filter of `tex` at texel `coord`: a Gaussian blur in
/// which neighbours count less the more their value differs from the centre's.
///
/// `sigma` is the standard deviation over distance, in texels of mip level
/// `level`. `range_sigma` is the standard deviation over difference in value,
/// in the units of the loaded texels. The difference is the length of the
/// `vec4f` between two texels, so all four channels share one weight and keep
/// their edges in the same place.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler. Samples
/// beyond an edge repeat the nearest edge texel.
///
/// A call loads `(2 * radius + 1)^2` texels, with a radius of `ceil(3 * sigma)`
/// as in [`gaussian_kernel`](nibe_gpu::filtering::gaussian::gaussian_kernel). A
/// `sigma` above [`bilateral_max_sigma_2d`] counts as that maximum, which loads
/// 961 texels.
///
/// Special widths:
///
/// - A `sigma` of `0.16` or less gives the texel itself.
/// - A `range_sigma` of zero or less mixes only texels equal to the centre, so
///   it also gives the texel itself.
/// - A `range_sigma` far above every difference gives the plain Gaussian blur.
///
/// Rounding error is at most 2^-14 times the largest loaded magnitude in any
/// channel, after format conversion.
///
/// @family bilateral_filter
/// @variant dim=2d
@must_use
public fn bilateral_filter_2d(
    tex: texture_2d<f32>,
    coord: vec2i,
    level: u32,
    sigma: f32,
    range_sigma: f32,
) -> vec4f {
    let kernel = gaussian_kernel(min(sigma, bilateral_max_sigma_2d));
    let centre = load_clamped_2d_f32(tex, coord, level);

    // The integer limit keeps the loops short whatever the float maths gives.
    let radius = min(kernel.radius, 15i);

    // Add up each row before weighing it by its distance along the other axes.
    // The total never drops to zero, because the centre has a range weight of
    // one.
    var sum = vec4f(0.0);
    var total = 0.0;

    for(var y = -radius; y <= radius; y++) {
        var row_sum = vec4f(0.0);
        var row_total = 0.0;
        for(var x = -radius; x <= radius; x++) {
            let texel = load_clamped_2d_f32(tex, coord + vec2i(x, y), level);
            let weight = gaussian_weight(kernel, x)
                * bilateral_range_weight_vec4f(texel, centre, range_sigma);
            row_sum += weight * texel;
            row_total += weight;
        }

        let row_weight = gaussian_weight(kernel, y);
        sum += row_weight * row_sum;
        total += row_weight * row_total;
    }

    return sum / total;
}

/// Returns the bilateral filter of `tex` at texel `coord`: a Gaussian blur in
/// which neighbours count less the more their value differs from the centre's.
///
/// `sigma` is the standard deviation over distance, in texels of mip level
/// `level`. `range_sigma` is the standard deviation over difference in value,
/// in the units of the loaded texels. The difference is the length of the
/// `vec4f` between two texels, so all four channels share one weight and keep
/// their edges in the same place.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler. Samples
/// beyond an edge repeat the nearest edge texel.
///
/// A call loads `(2 * radius + 1)^3` texels, with a radius of `ceil(3 * sigma)`
/// as in [`gaussian_kernel`](nibe_gpu::filtering::gaussian::gaussian_kernel). A
/// `sigma` above [`bilateral_max_sigma_3d`] counts as that maximum, which loads
/// 2197 texels.
///
/// Special widths:
///
/// - A `sigma` of `0.16` or less gives the texel itself.
/// - A `range_sigma` of zero or less mixes only texels equal to the centre, so
///   it also gives the texel itself.
/// - A `range_sigma` far above every difference gives the plain Gaussian blur.
///
/// Rounding error is at most 2^-14 times the largest loaded magnitude in any
/// channel, after format conversion.
///
/// @family bilateral_filter
/// @variant dim=3d
@must_use
public fn bilateral_filter_3d(
    tex: texture_3d<f32>,
    coord: vec3i,
    level: u32,
    sigma: f32,
    range_sigma: f32,
) -> vec4f {
    let kernel = gaussian_kernel(min(sigma, bilateral_max_sigma_3d));
    let centre = load_clamped_3d_f32(tex, coord, level);

    // The integer limit keeps the loops short whatever the float maths gives.
    let radius = min(kernel.radius, 6i);

    // Add up each row before weighing it by its distance along the other axes.
    // The total never drops to zero, because the centre has a range weight of
    // one.
    var sum = vec4f(0.0);
    var total = 0.0;

    for(var z = -radius; z <= radius; z++) {
        for(var y = -radius; y <= radius; y++) {
            var row_sum = vec4f(0.0);
            var row_total = 0.0;
            for(var x = -radius; x <= radius; x++) {
                let texel = load_clamped_3d_f32(tex, coord + vec3i(x, y, z), level);
                let weight = gaussian_weight(kernel, x)
                    * bilateral_range_weight_vec4f(texel, centre, range_sigma);
                row_sum += weight * texel;
                row_total += weight;
            }

            let row_weight = gaussian_weight(kernel, y) * gaussian_weight(kernel, z);
            sum += row_weight * row_sum;
            total += row_weight * row_total;
        }
    }

    return sum / total;
}
