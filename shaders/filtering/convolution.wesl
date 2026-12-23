// Generated from src/shaders/filtering/convolution.wesl.j2. Do not edit.
//! Apply a dense, centred kernel to a sampled image or volume.
//! Use [`convolve`] to reverse the displacement of every tap and
//! [`correlate`] to preserve it. They agree for symmetric kernels.
//! For a seven-tap binomial blur, use the
//! [separate axis passes](../tutorial/texture_filtering.md) to reduce
//! the number of texture reads. For a one-dimensional signal in a buffer, see
//! [`signal::convolution`](signal.md#module-signalconvolution).
//!
//! The caller supplies coefficients in x-fastest order. For example,
//! `vec2u(3, 1)` with weights `[-0.5, 0, 0.5]` gives the centred X
//! difference under correlation and its negative under convolution.
//! The storage pointer requires
//! [`unrestricted_pointer_parameters`](../workgroup.md#compiler-support).
//!
//! ```wesl
//! import nibe_gpu::filtering::convolution::correlate_2d;
//!
//! @group(0) @binding(0) var src: texture_2d<f32>;
//! @group(0) @binding(1) var<storage, read> weights: array<f32>;
//!
//! fn difference_x(p: vec2i) -> vec4f {
//!     return correlate_2d(src, p, 0u, &weights, vec2u(3, 1));
//! }
//! ```
//!
//! To taper the coefficients of a smoothing kernel, multiply each by a
//! [window weight](nibe_gpu::signal::window::hann_separable) at its tap
//! position. Divide by the new sum if it is nonzero and the filter should
//! preserve constants.

import nibe_gpu::sampling::load::{load_clamped_2d_f32, load_clamped_3d_f32};

/// Returns the sum of the texels at `coord - offset` times the
/// corresponding weights, independently per channel. Clamp each read
/// to the mip edges. No normalization is applied.
///
/// Supply a sampled `texture_2d<f32>`, a valid mip `level` and an in-bounds
/// `coord`. Uses `textureLoad` without a sampler, after format conversion.
/// Each kernel dimension in `size` must be positive and odd. The tap
/// offset is its index on each axis minus half that axis length rounded
/// down. All sizes and displaced coordinates must fit in `i32`.
///
/// Supply at least `product(size)` read-only storage weights in x-fastest
/// order, starting at element zero with 4-byte stride. This count must fit
/// in `u32`. Keep both inputs immutable. Products and partial sums must stay
/// finite. Rounding grows with tap count and the sum of absolute products.
/// Cancellation can leave a large relative error.
/// @family convolve
/// @variant dim=2d
@must_use
public fn convolve_2d(
    src: texture_2d<f32>,
    coord: vec2i,
    level: u32,
    weights: ptr<storage, array<f32>, read>,
    size: vec2u,
) -> vec4f {
    let centre = vec2i(size / 2u);
    var sum = vec4f(0.0);
    var j = 0u;

    for(var y = 0u; y < size.y; y++) {
        for(var x = 0u; x < size.x; x++) {
            let offset = vec2i(i32(x), i32(y)) - centre;
            sum += (*weights)[j] * load_clamped_2d_f32(src, coord - offset, level);
            j++;
        }
    }

    return sum;
}

/// Returns the sum of the texels at `coord + offset` times the
/// corresponding weights, independently per channel. Clamp each read
/// to the mip edges. No normalization is applied.
///
/// Supply a sampled `texture_2d<f32>`, a valid mip `level` and an in-bounds
/// `coord`. Uses `textureLoad` without a sampler, after format conversion.
/// Each kernel dimension in `size` must be positive and odd. The tap
/// offset is its index on each axis minus half that axis length rounded
/// down. All sizes and displaced coordinates must fit in `i32`.
///
/// Supply at least `product(size)` read-only storage weights in x-fastest
/// order, starting at element zero with 4-byte stride. This count must fit
/// in `u32`. Keep both inputs immutable. Products and partial sums must stay
/// finite. Rounding grows with tap count and the sum of absolute products.
/// Cancellation can leave a large relative error.
/// @family correlate
/// @variant dim=2d
@must_use
public fn correlate_2d(
    src: texture_2d<f32>,
    coord: vec2i,
    level: u32,
    weights: ptr<storage, array<f32>, read>,
    size: vec2u,
) -> vec4f {
    let centre = vec2i(size / 2u);
    var sum = vec4f(0.0);
    var j = 0u;

    for(var y = 0u; y < size.y; y++) {
        for(var x = 0u; x < size.x; x++) {
            let offset = vec2i(i32(x), i32(y)) - centre;
            sum += (*weights)[j] * load_clamped_2d_f32(src, coord + offset, level);
            j++;
        }
    }

    return sum;
}

/// Returns the sum of the texels at `coord - offset` times the
/// corresponding weights, independently per channel. Clamp each read
/// to the mip edges. No normalization is applied.
///
/// Supply a sampled `texture_3d<f32>`, a valid mip `level` and an in-bounds
/// `coord`. Uses `textureLoad` without a sampler, after format conversion.
/// Each kernel dimension in `size` must be positive and odd. The tap
/// offset is its index on each axis minus half that axis length rounded
/// down. All sizes and displaced coordinates must fit in `i32`.
///
/// Supply at least `product(size)` read-only storage weights in x-fastest
/// order, starting at element zero with 4-byte stride. This count must fit
/// in `u32`. Keep both inputs immutable. Products and partial sums must stay
/// finite. Rounding grows with tap count and the sum of absolute products.
/// Cancellation can leave a large relative error.
/// @family convolve
/// @variant dim=3d
@must_use
public fn convolve_3d(
    src: texture_3d<f32>,
    coord: vec3i,
    level: u32,
    weights: ptr<storage, array<f32>, read>,
    size: vec3u,
) -> vec4f {
    let centre = vec3i(size / 2u);
    var sum = vec4f(0.0);
    var j = 0u;

    for(var z = 0u; z < size.z; z++) {
        for(var y = 0u; y < size.y; y++) {
            for(var x = 0u; x < size.x; x++) {
                let offset = vec3i(i32(x), i32(y), i32(z)) - centre;
                sum += (*weights)[j] * load_clamped_3d_f32(src, coord - offset, level);
                j++;
            }
        }
    }

    return sum;
}

/// Returns the sum of the texels at `coord + offset` times the
/// corresponding weights, independently per channel. Clamp each read
/// to the mip edges. No normalization is applied.
///
/// Supply a sampled `texture_3d<f32>`, a valid mip `level` and an in-bounds
/// `coord`. Uses `textureLoad` without a sampler, after format conversion.
/// Each kernel dimension in `size` must be positive and odd. The tap
/// offset is its index on each axis minus half that axis length rounded
/// down. All sizes and displaced coordinates must fit in `i32`.
///
/// Supply at least `product(size)` read-only storage weights in x-fastest
/// order, starting at element zero with 4-byte stride. This count must fit
/// in `u32`. Keep both inputs immutable. Products and partial sums must stay
/// finite. Rounding grows with tap count and the sum of absolute products.
/// Cancellation can leave a large relative error.
/// @family correlate
/// @variant dim=3d
@must_use
public fn correlate_3d(
    src: texture_3d<f32>,
    coord: vec3i,
    level: u32,
    weights: ptr<storage, array<f32>, read>,
    size: vec3u,
) -> vec4f {
    let centre = vec3i(size / 2u);
    var sum = vec4f(0.0);
    var j = 0u;

    for(var z = 0u; z < size.z; z++) {
        for(var y = 0u; y < size.y; y++) {
            for(var x = 0u; x < size.x; x++) {
                let offset = vec3i(i32(x), i32(y), i32(z)) - centre;
                sum += (*weights)[j] * load_clamped_3d_f32(src, coord + offset, level);
                j++;
            }
        }
    }

    return sum;
}
