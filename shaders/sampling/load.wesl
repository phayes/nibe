// Generated from src/shaders/sampling/load.wesl.j2. Do not edit.
//! Read one texel or blend neighbouring texels in a 2D or 3D texture without a
//! sampler. Choose how to handle coordinates beyond the edges.
//!
//! ### Choosing a boundary rule
//!
//! Each pair below provides a single-texel read and a linear blend.
//!
//! - [`load_clamped`] and [`load_linear_clamped`] reuse the closest edge texel.
//! - [`load_wrapped`] and [`load_linear_wrapped`] tile the image or volume.
//! - [`load_mirrored`] and [`load_linear_mirrored`] reverse direction at each
//!   edge and repeat the edge texel.
//! - [`load_reflected`] and [`load_linear_reflected`] reverse direction without
//!   repeating the edge texel.
//! - [`load_border`] and [`load_linear_border`] use a constant outside the
//!   grid.
//!
//! Compare [how the edge rules
//! differ](../tutorial/texture_filtering.md#choose-an-edge-rule). For a blur
//! with clamped edges, see the [direct blur
//! pass](nibe_gpu::filtering::texture::binomial7_x).
//!
//! ### Reading one texel
//!
//! Pass signed integer coordinates for a single texel. If you already know the
//! coordinates lie inside the mip level, use `textureLoad` directly.
//!
//! The suffix gives the texture dimension and sampled component type.
//! For example, [`load_clamped_2d_f32`] takes a `texture_2d<f32>` and
//! returns a `vec4f` for `r32float`, `rg32float` and `rgba8unorm` views.
//! Use `.r` for a scalar or `.rg` for a velocity field, as in
//! `load_clamped_2d_f32(velocity, p, 0u).rg`. Level zero selects the
//! first mip in the bound view.
//!
//! ### Blending between texels
//!
//! Use `load_linear` functions for fractional texel positions. They blend four
//! neighbours in 2D (bilinear filtering) or eight in 3D (trilinear filtering).
//!
//! These functions work with formats a sampler cannot filter, such as
//! `r32float` without `float32-filterable`. They also offer finer blending than
//! hardware and the reflected and border rules missing from WebGPU samplers.
//! Otherwise `textureSampleLevel` with a linear sampler is usually faster.
//!
//! The centre of texel `i` is `i + 0.5`, following `nibe_gpu::sampling::texel`.
//! Convert UVs with [`uv_to_texel`](nibe_gpu::sampling::texel::uv_to_texel)
//! using the selected mip level's size. Each neighbouring texel follows the
//! boundary rule separately, so wrapping blends smoothly across seams.
//!
//! Each call reads one mip level of an `f32` texture. To blend two levels,
//! compute the texel position for each level separately and `mix` the results.
//! See `nibe_gpu::sampling::filter_weights` for smoother filters.
//!
//! ```wesl
//! import nibe_gpu::sampling::load::load_linear_wrapped_2d;
//! import nibe_gpu::sampling::texel::uv_to_texel_2d;
//!
//! @group(0) @binding(0) var heights: texture_2d<f32>;
//!
//! // The height at `uv` in mip level `level`, tiled in both directions.
//! fn tiled_height(uv: vec2f, level: u32) -> f32 {
//!     let texel = uv_to_texel_2d(uv, textureDimensions(heights, level));
//!     return load_linear_wrapped_2d(heights, texel, level).r;
//! }
//! ```

import nibe_gpu::math::interpolation::{bilinear_vec4f, trilinear_vec4f};
import nibe_gpu::memory::stride::{
    border_index_2d,
    border_index_3d,
    border_index_outside,
    clamp_index_2d,
    clamp_index_3d,
    mirror_index_2d,
    mirror_index_3d,
    reflect_index_2d,
    reflect_index_3d,
    wrap_index_2d,
    wrap_index_3d
};
import nibe_gpu::sampling::filter_weights::{filter_taps_2d, filter_taps_3d};

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_2d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=2d type=f32
@must_use public fn load_clamped_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    let p = clamp_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_2d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=2d type=i32
@must_use public fn load_clamped_2d_i32(tex: texture_2d<i32>, coord: vec2i, level: u32) -> vec4i {
    let p = clamp_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_2d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=2d type=u32
@must_use public fn load_clamped_2d_u32(tex: texture_2d<u32>, coord: vec2i, level: u32) -> vec4u {
    let p = clamp_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_3d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=3d type=f32
@must_use public fn load_clamped_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    let p = clamp_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_3d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=3d type=i32
@must_use public fn load_clamped_3d_i32(tex: texture_3d<i32>, coord: vec3i, level: u32) -> vec4i {
    let p = clamp_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Clamp each axis to the nearest texel.
///
/// Supply a sampled `texture_3d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_clamped
/// @variant dim=3d type=u32
@must_use public fn load_clamped_3d_u32(tex: texture_3d<u32>, coord: vec3i, level: u32) -> vec4u {
    let p = clamp_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_2d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=2d type=f32
@must_use public fn load_wrapped_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    let p = wrap_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_2d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=2d type=i32
@must_use public fn load_wrapped_2d_i32(tex: texture_2d<i32>, coord: vec2i, level: u32) -> vec4i {
    let p = wrap_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_2d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=2d type=u32
@must_use public fn load_wrapped_2d_u32(tex: texture_2d<u32>, coord: vec2i, level: u32) -> vec4u {
    let p = wrap_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_3d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=3d type=f32
@must_use public fn load_wrapped_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    let p = wrap_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_3d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=3d type=i32
@must_use public fn load_wrapped_3d_i32(tex: texture_3d<i32>, coord: vec3i, level: u32) -> vec4i {
    let p = wrap_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Wrap each axis modulo its length.
///
/// Supply a sampled `texture_3d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_wrapped
/// @variant dim=3d type=u32
@must_use public fn load_wrapped_3d_u32(tex: texture_3d<u32>, coord: vec3i, level: u32) -> vec4u {
    let p = wrap_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_2d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=2d type=f32
@must_use public fn load_mirrored_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    let p = mirror_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_2d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=2d type=i32
@must_use public fn load_mirrored_2d_i32(tex: texture_2d<i32>, coord: vec2i, level: u32) -> vec4i {
    let p = mirror_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_2d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=2d type=u32
@must_use public fn load_mirrored_2d_u32(tex: texture_2d<u32>, coord: vec2i, level: u32) -> vec4u {
    let p = mirror_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_3d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=3d type=f32
@must_use public fn load_mirrored_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    let p = mirror_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_3d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=3d type=i32
@must_use public fn load_mirrored_3d_i32(tex: texture_3d<i32>, coord: vec3i, level: u32) -> vec4i {
    let p = mirror_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Mirror each axis, repeating each edge texel.
///
/// Supply a sampled `texture_3d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_mirrored
/// @variant dim=3d type=u32
@must_use public fn load_mirrored_3d_u32(tex: texture_3d<u32>, coord: vec3i, level: u32) -> vec4u {
    let p = mirror_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_2d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=2d type=f32
@must_use public fn load_reflected_2d_f32(tex: texture_2d<f32>, coord: vec2i, level: u32) -> vec4f {
    let p = reflect_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_2d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=2d type=i32
@must_use public fn load_reflected_2d_i32(tex: texture_2d<i32>, coord: vec2i, level: u32) -> vec4i {
    let p = reflect_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_2d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=2d type=u32
@must_use public fn load_reflected_2d_u32(tex: texture_2d<u32>, coord: vec2i, level: u32) -> vec4u {
    let p = reflect_index_2d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_3d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=3d type=f32
@must_use public fn load_reflected_3d_f32(tex: texture_3d<f32>, coord: vec3i, level: u32) -> vec4f {
    let p = reflect_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_3d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=3d type=i32
@must_use public fn load_reflected_3d_i32(tex: texture_3d<i32>, coord: vec3i, level: u32) -> vec4i {
    let p = reflect_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Reflect each axis without repeating the edge texel. A singleton axis always reads index zero.
///
/// Supply a sampled `texture_3d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_reflected
/// @variant dim=3d type=u32
@must_use public fn load_reflected_3d_u32(tex: texture_3d<u32>, coord: vec3i, level: u32) -> vec4u {
    let p = reflect_index_3d(coord, textureDimensions(tex, level));

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_2d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=2d type=f32
@must_use
public fn load_border_2d_f32(
    tex: texture_2d<f32>,
    coord: vec2i,
    level: u32,
    border: vec4f,
) -> vec4f {
    let p = border_index_2d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_2d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=2d type=i32
@must_use
public fn load_border_2d_i32(
    tex: texture_2d<i32>,
    coord: vec2i,
    level: u32,
    border: vec4i,
) -> vec4i {
    let p = border_index_2d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_2d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=2d type=u32
@must_use
public fn load_border_2d_u32(
    tex: texture_2d<u32>,
    coord: vec2i,
    level: u32,
    border: vec4u,
) -> vec4u {
    let p = border_index_2d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_3d<f32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=3d type=f32
@must_use
public fn load_border_3d_f32(
    tex: texture_3d<f32>,
    coord: vec3i,
    level: u32,
    border: vec4f,
) -> vec4f {
    let p = border_index_3d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_3d<i32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=3d type=i32
@must_use
public fn load_border_3d_i32(
    tex: texture_3d<i32>,
    coord: vec3i,
    level: u32,
    border: vec4i,
) -> vec4i {
    let p = border_index_3d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the texel at `coord` from mip level `level` of `tex`.
/// Return `border` unchanged if any axis lies outside the grid.
///
/// Supply a sampled `texture_3d<u32>` and a level below `textureNumLevels(tex)`.
/// Uses the view's format conversion and channel mapping, as in `textureLoad`.
/// No sampler or filtering is involved.
///
/// @family load_border
/// @variant dim=3d type=u32
@must_use
public fn load_border_3d_u32(
    tex: texture_3d<u32>,
    coord: vec3i,
    level: u32,
    border: vec4u,
) -> vec4u {
    let p = border_index_3d(coord, textureDimensions(tex, level));

    if p.x == border_index_outside {
        return border;
    }

    return textureLoad(tex, p, level);
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid read the nearest edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 2D blend uses four texels.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_clamped
/// @variant dim=2d
@must_use
public fn load_linear_clamped_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = clamp_index_2d(taps.base, dims);
    let high = clamp_index_2d(taps.base + vec2i(1i), dims);

    return bilinear_vec4f(
            textureLoad(tex, vec2u(low.x, low.y), level),
            textureLoad(tex, vec2u(high.x, low.y), level),
            textureLoad(tex, vec2u(low.x, high.y), level),
            textureLoad(tex, vec2u(high.x, high.y), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid read the nearest edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 3D blend uses eight texels across three spatial axes within a single mip
/// level.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_clamped
/// @variant dim=3d
@must_use
public fn load_linear_clamped_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = clamp_index_3d(taps.base, dims);
    let high = clamp_index_3d(taps.base + vec3i(1i), dims);

    return trilinear_vec4f(
            textureLoad(tex, vec3u(low.x, low.y, low.z), level),
            textureLoad(tex, vec3u(high.x, low.y, low.z), level),
            textureLoad(tex, vec3u(low.x, high.y, low.z), level),
            textureLoad(tex, vec3u(high.x, high.y, low.z), level),
            textureLoad(tex, vec3u(low.x, low.y, high.z), level),
            textureLoad(tex, vec3u(high.x, low.y, high.z), level),
            textureLoad(tex, vec3u(low.x, high.y, high.z), level),
            textureLoad(tex, vec3u(high.x, high.y, high.z), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid wrap around to the opposite edge, so the blend is continuous across the seam. SciPy calls this rule `grid-wrap`; its `wrap` rule has a different period.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 2D blend uses four texels.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_wrapped
/// @variant dim=2d
@must_use
public fn load_linear_wrapped_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = wrap_index_2d(taps.base, dims);
    let high = wrap_index_2d(taps.base + vec2i(1i), dims);

    return bilinear_vec4f(
            textureLoad(tex, vec2u(low.x, low.y), level),
            textureLoad(tex, vec2u(high.x, low.y), level),
            textureLoad(tex, vec2u(low.x, high.y), level),
            textureLoad(tex, vec2u(high.x, high.y), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid wrap around to the opposite edge, so the blend is continuous across the seam. SciPy calls this rule `grid-wrap`; its `wrap` rule has a different period.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 3D blend uses eight texels across three spatial axes within a single mip
/// level.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_wrapped
/// @variant dim=3d
@must_use
public fn load_linear_wrapped_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = wrap_index_3d(taps.base, dims);
    let high = wrap_index_3d(taps.base + vec3i(1i), dims);

    return trilinear_vec4f(
            textureLoad(tex, vec3u(low.x, low.y, low.z), level),
            textureLoad(tex, vec3u(high.x, low.y, low.z), level),
            textureLoad(tex, vec3u(low.x, high.y, low.z), level),
            textureLoad(tex, vec3u(high.x, high.y, low.z), level),
            textureLoad(tex, vec3u(low.x, low.y, high.z), level),
            textureLoad(tex, vec3u(high.x, low.y, high.z), level),
            textureLoad(tex, vec3u(low.x, high.y, high.z), level),
            textureLoad(tex, vec3u(high.x, high.y, high.z), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid are mirrored back into it, repeating each edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 2D blend uses four texels.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_mirrored
/// @variant dim=2d
@must_use
public fn load_linear_mirrored_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = mirror_index_2d(taps.base, dims);
    let high = mirror_index_2d(taps.base + vec2i(1i), dims);

    return bilinear_vec4f(
            textureLoad(tex, vec2u(low.x, low.y), level),
            textureLoad(tex, vec2u(high.x, low.y), level),
            textureLoad(tex, vec2u(low.x, high.y), level),
            textureLoad(tex, vec2u(high.x, high.y), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid are mirrored back into it, repeating each edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 3D blend uses eight texels across three spatial axes within a single mip
/// level.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_mirrored
/// @variant dim=3d
@must_use
public fn load_linear_mirrored_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = mirror_index_3d(taps.base, dims);
    let high = mirror_index_3d(taps.base + vec3i(1i), dims);

    return trilinear_vec4f(
            textureLoad(tex, vec3u(low.x, low.y, low.z), level),
            textureLoad(tex, vec3u(high.x, low.y, low.z), level),
            textureLoad(tex, vec3u(low.x, high.y, low.z), level),
            textureLoad(tex, vec3u(high.x, high.y, low.z), level),
            textureLoad(tex, vec3u(low.x, low.y, high.z), level),
            textureLoad(tex, vec3u(high.x, low.y, high.z), level),
            textureLoad(tex, vec3u(low.x, high.y, high.z), level),
            textureLoad(tex, vec3u(high.x, high.y, high.z), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid are reflected back into it without repeating the edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 2D blend uses four texels.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_reflected
/// @variant dim=2d
@must_use
public fn load_linear_reflected_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = reflect_index_2d(taps.base, dims);
    let high = reflect_index_2d(taps.base + vec2i(1i), dims);

    return bilinear_vec4f(
            textureLoad(tex, vec2u(low.x, low.y), level),
            textureLoad(tex, vec2u(high.x, low.y), level),
            textureLoad(tex, vec2u(low.x, high.y), level),
            textureLoad(tex, vec2u(high.x, high.y), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid are reflected back into it without repeating the edge texel.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 3D blend uses eight texels across three spatial axes within a single mip
/// level.
///
/// Keep all participating texels and their differences finite, even for zero
/// weights. An infinite or NaN neighbour can give NaN even at a texel centre.
/// Mark empty distance-grid texels with a large finite value instead of
/// infinity.
///
/// Moving along an axis of length one affects only rounding.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_reflected
/// @variant dim=3d
@must_use
public fn load_linear_reflected_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // Each axis maps independently. Combine indices from two opposite corners
    // to locate every neighbour.
    let dims = textureDimensions(tex, level);
    let low = reflect_index_3d(taps.base, dims);
    let high = reflect_index_3d(taps.base + vec3i(1i), dims);

    return trilinear_vec4f(
            textureLoad(tex, vec3u(low.x, low.y, low.z), level),
            textureLoad(tex, vec3u(high.x, low.y, low.z), level),
            textureLoad(tex, vec3u(low.x, high.y, low.z), level),
            textureLoad(tex, vec3u(high.x, high.y, low.z), level),
            textureLoad(tex, vec3u(low.x, low.y, high.z), level),
            textureLoad(tex, vec3u(high.x, low.y, high.z), level),
            textureLoad(tex, vec3u(low.x, high.y, high.z), level),
            textureLoad(tex, vec3u(high.x, high.y, high.z), level),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid count as `border`.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 2D blend uses four texels.
///
/// The blend fades to `border` over one texel starting half a texel inside the
/// edge, even on an axis of length one. This matches SciPy's `grid-constant`
/// rule. Its `constant` rule has no fade. The view's format conversion and
/// channel mapping leave `border` untouched.
///
/// Keep `border`, all participating texels and their differences finite, even
/// for zero weights. An infinite `border` or an infinite or NaN neighbour can
/// give NaN even at a texel centre. Mark empty distance-grid texels with a
/// large finite value instead of infinity.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_border
/// @variant dim=2d
@must_use
public fn load_linear_border_2d(
    tex: texture_2d<f32>,
    texel: vec2f,
    level: u32,
    border: vec4f,
) -> vec4f {
    let taps = filter_taps_2d(texel);

    // Check each neighbour separately because any axis can put it outside the
    // texture.
    return bilinear_vec4f(
            load_border_2d_f32(tex, taps.base + vec2i(0i, 0i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(1i, 0i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(0i, 1i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(1i, 1i), level, border),
            taps.fraction,
        );
}

/// Returns the value of `tex` at position `texel` in mip level `level` by
/// blending the nearest texels linearly along each axis. Texels outside the grid count as `border`.
///
/// Measure `texel` in units of the selected level, from `0` to
/// `textureDimensions(tex, level)` across the grid. At `i + 0.5`, the centre of
/// texel `i`, you get its value.
///
/// The 3D blend uses eight texels across three spatial axes within a single mip
/// level.
///
/// The blend fades to `border` over one texel starting half a texel inside the
/// edge, even on an axis of length one. This matches SciPy's `grid-constant`
/// rule. Its `constant` rule has no fade. The view's format conversion and
/// channel mapping leave `border` untouched.
///
/// Keep `border`, all participating texels and their differences finite, even
/// for zero weights. An infinite `border` or an infinite or NaN neighbour can
/// give NaN even at a texel centre. Mark empty distance-grid texels with a
/// large finite value instead of infinity.
///
/// Keep each component of `texel` strictly between -2^23 and 2^23. Large
/// coordinates reduce blending precision. Near 2^22, adjacent `f32` positions
/// are half a texel apart.
///
/// Choose `level` below `textureNumLevels(tex)`. As with `textureLoad`, the
/// view converts the format and maps channels before blending. Unfilterable
/// formats work too.
///
/// @family load_linear_border
/// @variant dim=3d
@must_use
public fn load_linear_border_3d(
    tex: texture_3d<f32>,
    texel: vec3f,
    level: u32,
    border: vec4f,
) -> vec4f {
    let taps = filter_taps_3d(texel);

    // Check each neighbour separately because any axis can put it outside the
    // texture.
    return trilinear_vec4f(
            load_border_3d_f32(tex, taps.base + vec3i(0i, 0i, 0i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(1i, 0i, 0i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(0i, 1i, 0i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(1i, 1i, 0i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(0i, 0i, 1i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(1i, 0i, 1i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(0i, 1i, 1i), level, border),
            load_border_3d_f32(tex, taps.base + vec3i(1i, 1i, 1i), level, border),
            taps.fraction,
        );
}
