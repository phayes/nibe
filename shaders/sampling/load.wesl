// Generated from src/shaders/sampling/load.wesl.j2. Do not edit.
//! Read a 2D or 3D texture without a sampler, with an explicit rule for
//! coordinates outside it: one texel at a time, or blended linearly between
//! texels.
//!
//! ### Choosing a boundary rule
//!
//! Each rule has a function that reads one texel and one that blends:
//!
//! - [`load_clamped`] and [`load_linear_clamped`] extend the nearest edge.
//! - [`load_wrapped`] and [`load_linear_wrapped`] repeat the image or volume.
//! - [`load_mirrored`] and [`load_linear_mirrored`] reflect with repeated edge
//!   texels.
//! - [`load_reflected`] and [`load_linear_reflected`] reflect without repeating
//!   the edges.
//! - [`load_border`] and [`load_linear_border`] substitute a constant outside
//!   the grid.
//!
//! See [how the edge rules differ](../tutorial/texture_filtering.md#choose-an-edge-rule)
//! or use a [direct blur pass](nibe_gpu::filtering::texture::binomial7_x)
//! for clamped edges.
//!
//! ### Reading one texel
//!
//! These functions take a signed integer coordinate. For a coordinate already
//! inside the mip level, use `textureLoad` directly.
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
//! The `load_linear` functions blend the texels around a continuous texel
//! coordinate: four in 2D (bilinear filtering) and eight in 3D (trilinear
//! filtering). Use them for formats that a sampler can't filter, such as
//! `r32float` without the `float32-filterable` feature, for the reflected and
//! border rules, which WebGPU samplers don't have, or for finer blending than
//! the hardware's. Otherwise `textureSampleLevel` with a linear sampler is
//! usually faster.
//!
//! Texel `i` has its centre at `i + 0.5`, as in `nibe_gpu::sampling::texel`.
//! To start from a UV, convert it with
//! [`uv_to_texel`](nibe_gpu::sampling::texel::uv_to_texel) and the size of the
//! mip level you read. The boundary rule applies to each texel read, so a
//! wrapped load blends smoothly across the seam.
//!
//! They take only `f32` textures and read a single mip level. To blend between
//! mip levels, load from each level at its own texel coordinate and `mix` the
//! two results. For smoother filters, see `nibe_gpu::sampling::filter_weights`.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid read the nearest edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends four texels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_clamped
/// @variant dim=2d
@must_use
public fn load_linear_clamped_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid read the nearest edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends eight texels. All three axes are spatial: this doesn't blend
/// between mip levels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_clamped
/// @variant dim=3d
@must_use
public fn load_linear_clamped_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid wrap around to the opposite edge, so the blend is continuous across the seam. SciPy calls this rule `grid-wrap`; its `wrap` rule has a different period.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends four texels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_wrapped
/// @variant dim=2d
@must_use
public fn load_linear_wrapped_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid wrap around to the opposite edge, so the blend is continuous across the seam. SciPy calls this rule `grid-wrap`; its `wrap` rule has a different period.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends eight texels. All three axes are spatial: this doesn't blend
/// between mip levels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_wrapped
/// @variant dim=3d
@must_use
public fn load_linear_wrapped_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid are mirrored back into it, repeating each edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends four texels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_mirrored
/// @variant dim=2d
@must_use
public fn load_linear_mirrored_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid are mirrored back into it, repeating each edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends eight texels. All three axes are spatial: this doesn't blend
/// between mip levels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_mirrored
/// @variant dim=3d
@must_use
public fn load_linear_mirrored_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid are reflected back into it without repeating the edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends four texels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_reflected
/// @variant dim=2d
@must_use
public fn load_linear_reflected_2d(tex: texture_2d<f32>, texel: vec2f, level: u32) -> vec4f {
    let taps = filter_taps_2d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid are reflected back into it without repeating the edge texel.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends eight texels. All three axes are spatial: this doesn't blend
/// between mip levels.
///
/// Every blended texel must be finite, and so must the differences between
/// them. This includes texels with zero weight: next to an infinite or NaN
/// texel, the result can be NaN even at a texel's centre. In a distance grid,
/// mark empty texels with a large finite value instead of infinity.
///
/// The position along an axis of one texel doesn't change the result beyond
/// rounding.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
///
/// @family load_linear_reflected
/// @variant dim=3d
@must_use
public fn load_linear_reflected_3d(tex: texture_3d<f32>, texel: vec3f, level: u32) -> vec4f {
    let taps = filter_taps_3d(texel);

    // The rule treats each axis separately, so the indices of two opposite
    // corners give those of every tap.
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

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid count as `border`.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends four texels.
///
/// The result fades from the edge texel to `border` over one texel, starting
/// half a texel inside the edge. This applies to an axis of one texel too.
/// SciPy calls this rule `grid-constant`; its `constant` rule doesn't fade.
/// `border` is used as given, without the view's format conversion or channel
/// mapping.
///
/// Every blended texel and `border` must be finite, and so must the
/// differences between them. This includes texels with zero weight: next to an
/// infinite or NaN texel, or with an infinite `border`, the result can be NaN
/// even at a texel's centre. In a distance grid, mark empty texels with a large
/// finite value instead of infinity.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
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

    // Whether a tap is outside depends on all its axes, so check each tap.
    return bilinear_vec4f(
            load_border_2d_f32(tex, taps.base + vec2i(0i, 0i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(1i, 0i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(0i, 1i), level, border),
            load_border_2d_f32(tex, taps.base + vec2i(1i, 1i), level, border),
            taps.fraction,
        );
}

/// Returns mip level `level` of `tex` at the continuous texel coordinate
/// `texel`, blended linearly between the nearest texels on each axis.
/// Texels outside the grid count as `border`.
///
/// Texel `i` has its centre at `i + 0.5`, where the result is that texel's
/// value. `texel` is measured in texels of `level`, so the grid runs from `0`
/// to `textureDimensions(tex, level)`.
///
/// Blends eight texels. All three axes are spatial: this doesn't blend
/// between mip levels.
///
/// The result fades from the edge texel to `border` over one texel, starting
/// half a texel inside the edge. This applies to an axis of one texel too.
/// SciPy calls this rule `grid-constant`; its `constant` rule doesn't fade.
/// `border` is used as given, without the view's format conversion or channel
/// mapping.
///
/// Every blended texel and `border` must be finite, and so must the
/// differences between them. This includes texels with zero weight: next to an
/// infinite or NaN texel, or with an infinite `border`, the result can be NaN
/// even at a texel's centre. In a distance grid, mark empty texels with a large
/// finite value instead of infinity.
///
/// Every component of `texel` must be greater than -2^23 and less than 2^23.
/// The blend gets coarser as `texel` grows, since an `f32` near 2^22 resolves
/// only half a texel.
///
/// Supply a level below `textureNumLevels(tex)`. The view's format conversion
/// and channel mapping apply before blending, as in `textureLoad`. The format
/// needn't be filterable.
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

    // Whether a tap is outside depends on all its axes, so check each tap.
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
