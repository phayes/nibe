// Generated from src/shaders/sampling/load.wesl.j2. Do not edit.
//! Read a texel at a signed coordinate with an explicit boundary rule.
//! For a coordinate already inside the mip level, use `textureLoad` directly.
//!
//! - [`load_clamped`] extends the nearest edge.
//! - [`load_wrapped`] repeats the image or volume.
//! - [`load_mirrored`] reflects with repeated edge texels.
//! - [`load_reflected`] reflects without repeating the edges.
//! - [`load_border`] substitutes a constant outside the grid.
//!
//! The suffix gives the texture dimension and sampled component type.
//! For example, [`load_clamped_2d_f32`] takes a `texture_2d<f32>` and
//! returns a `vec4f` for `r32float`, `rg32float` and `rgba8unorm` views.
//! Use `.r` for a scalar or `.rg` for a velocity field, as in
//! `load_clamped_2d_f32(velocity, p, 0u).rg`. Level zero selects the
//! first mip in the bound view.
//!
//! See [how the edge rules differ](../tutorial/texture_filtering.md#choose-an-edge-rule)
//! or use a [direct blur pass](nibe_gpu::filtering::texture::binomial7_x)
//! for clamped edges.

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
