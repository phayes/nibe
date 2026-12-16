// Generated from src/shaders/filtering/texture.wesl.j2. Do not edit.
//! Blur one texel along an axis of an image or volume. Each pass uses
//! the [seven-tap binomial filter](nibe_gpu::filtering::binomial::binomial7)
//! and extends the edge texels. See [Blur an image or volume](../tutorial/texture_filtering.md)
//! for both passes, texture bindings and dispatch sizes.
//!
//! For another edge rule, gather the samples with
//! [boundary-aware loads](../tutorial/texture_filtering.md#choose-an-edge-rule)
//! and pass them to [`binomial7_vec4f`](nibe_gpu::filtering::binomial::binomial7_vec4f).
//! For a custom kernel, use [convolution](nibe_gpu::filtering::convolution::convolve).
//!
//! Dispatch one pass per axis. Bind the previous pass's output as the next
//! input and write to a separate destination to avoid races between neighbours.
//! For colour images use linear values and premultiply by alpha before blurring.
//!
//! This horizontal pass writes a temporary image the same size as `src`.
//! For the vertical pass bind the temporary image as `src` and use
//! [`binomial7_y_2d_f32`]. For volumes add a third pass along Z.
//!
//! ```wesl
//! import nibe_gpu::filtering::texture::binomial7_x_2d_f32;
//!
//! @group(0) @binding(0) var src: texture_2d<f32>;
//! @group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;
//!
//! @compute @workgroup_size(8, 8)
//! fn horizontal(@builtin(global_invocation_id) id: vec3u) {
//!     if any(id.xy >= textureDimensions(src)) { return; }
//!     textureStore(dst, id.xy, binomial7_x_2d_f32(src, vec2i(id.xy), 0u));
//! }
//! ```

import nibe_gpu::filtering::binomial::binomial7_vec4f;
import nibe_gpu::sampling::load::{load_clamped_2d_f32, load_clamped_3d_f32};

/// Returns the seven-tap binomial blur along the x axis at texel
/// `coord`. Each channel is filtered independently. Taps beyond either
/// edge repeat the nearest edge texel, even on an axis shorter than seven.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// The weighted sum in each channel must stay finite before division by 64.
/// Rounding error is a few ULP of the largest loaded magnitude in each
/// channel after format conversion.
///
/// @family binomial7_x
/// @variant dim=2d
@must_use public fn binomial7_x_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for(var i = 0i; i < 7i; i++) {
        var p = coord;
        p.x += i - 3i;
        taps[i] = load_clamped_2d_f32(tex, p, level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}

/// Returns the seven-tap binomial blur along the y axis at texel
/// `coord`. Each channel is filtered independently. Taps beyond either
/// edge repeat the nearest edge texel, even on an axis shorter than seven.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// The weighted sum in each channel must stay finite before division by 64.
/// Rounding error is a few ULP of the largest loaded magnitude in each
/// channel after format conversion.
///
/// @family binomial7_y
/// @variant dim=2d
@must_use public fn binomial7_y_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for(var i = 0i; i < 7i; i++) {
        var p = coord;
        p.y += i - 3i;
        taps[i] = load_clamped_2d_f32(tex, p, level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}

/// Returns the seven-tap binomial blur along the x axis at texel
/// `coord`. Each channel is filtered independently. Taps beyond either
/// edge repeat the nearest edge texel, even on an axis shorter than seven.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// The weighted sum in each channel must stay finite before division by 64.
/// Rounding error is a few ULP of the largest loaded magnitude in each
/// channel after format conversion.
///
/// @family binomial7_x
/// @variant dim=3d
@must_use public fn binomial7_x_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for(var i = 0i; i < 7i; i++) {
        var p = coord;
        p.x += i - 3i;
        taps[i] = load_clamped_3d_f32(tex, p, level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}

/// Returns the seven-tap binomial blur along the y axis at texel
/// `coord`. Each channel is filtered independently. Taps beyond either
/// edge repeat the nearest edge texel, even on an axis shorter than seven.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// The weighted sum in each channel must stay finite before division by 64.
/// Rounding error is a few ULP of the largest loaded magnitude in each
/// channel after format conversion.
///
/// @family binomial7_y
/// @variant dim=3d
@must_use public fn binomial7_y_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for(var i = 0i; i < 7i; i++) {
        var p = coord;
        p.y += i - 3i;
        taps[i] = load_clamped_3d_f32(tex, p, level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}

/// Returns the seven-tap binomial blur along the z axis at texel
/// `coord`. Each channel is filtered independently. Taps beyond either
/// edge repeat the nearest edge texel, even on an axis shorter than seven.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler.
///
/// The weighted sum in each channel must stay finite before division by 64.
/// Rounding error is a few ULP of the largest loaded magnitude in each
/// channel after format conversion.
@must_use public fn binomial7_z_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for(var i = 0i; i < 7i; i++) {
        var p = coord;
        p.z += i - 3i;
        taps[i] = load_clamped_3d_f32(tex, p, level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}
