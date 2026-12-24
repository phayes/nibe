// Generated from src/shaders/filtering/morphology.wesl.j2. Do not edit.
//! Grow or shrink the bright areas of an image or volume.
//!
//! Dilation replaces each texel with the largest value in a window around it,
//! so bright areas grow. Erosion takes the smallest value, so they shrink. Use
//! them to widen or trim a mask, or combine them to remove specks and fill
//! holes.
//!
//! ### Running the passes
//!
//! The window is a square or cube reaching `radius` texels to each side. Run one
//! pass per axis, in any order, each reading the previous pass's output and
//! writing to a separate texture. The result is exactly that of the whole
//! window. The bindings and dispatch sizes are the same as for the
//! [blur passes](../tutorial/texture_filtering.md).
//!
//! This is the horizontal pass of an erosion with a 5 × 5 window. For the
//! vertical pass bind its output as `src` and use [`erode_y_2d`]. For volumes
//! add a third pass along Z.
//!
//! ```wesl
//! import nibe_gpu::filtering::morphology::erode_x_2d;
//!
//! @group(0) @binding(0) var src: texture_2d<f32>;
//! @group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;
//!
//! @compute @workgroup_size(8, 8)
//! fn erode_horizontal(@builtin(global_invocation_id) id: vec3u) {
//!     if any(id.xy >= textureDimensions(src)) { return; }
//!     textureStore(dst, id.xy, erode_x_2d(src, vec2i(id.xy), 0u, 2u));
//! }
//! ```
//!
//! Repeated passes add up: two erosions with radii 3 and 5 equal one with a
//! radius of 8. Use this to go beyond [`morphology_max_radius`].
//!
//! ### Large windows with fewer loads
//!
//! A pass loads `2 * radius + 1` texels per result. Once you have a result, two
//! loads are enough to widen it along the same axis. From a radius of `a`,
//! combine the texels `shift` steps to either side, with `max` for a dilation or
//! `min` for an erosion. The radius becomes exactly `a + shift`, up to the edges
//! too:
//!
//! ```wesl
//! import nibe_gpu::sampling::load::load_clamped_2d_f32;
//!
//! // Widens `dilated`, the output of `dilate_x_2d`, by `shift` texels.
//! fn widen_dilation_x(dilated: texture_2d<f32>, p: vec2i, shift: i32) -> vec4f {
//!     let before = load_clamped_2d_f32(dilated, p - vec2i(shift, 0), 0u);
//!     let after = load_clamped_2d_f32(dilated, p + vec2i(shift, 0), 0u);
//!     return max(before, after);
//! }
//! ```
//!
//! Keep `shift` from `1` to `a`. At `a + 1` the two windows no longer meet, and
//! the result misses the texel at `p`.
//!
//! For a radius of 64, start with a pass of radius 8 and widen it by 8, 16 and
//! 32. The radius grows from 8 to 16, 32 and 64, with 23 loads per texel in all
//! instead of 129. In return, each axis takes four passes instead of one, and
//! each pass writes an intermediate texture that the next one reads. Measure
//! both on your hardware before choosing.
//!
//! ### Removing specks and filling holes
//!
//! Run an erosion and a dilation with the same radius, finishing every axis of
//! the first before starting the second:
//!
//! | Operation | First | Then | Effect |
//! | --- | --- | --- | --- |
//! | Opening | erode | dilate | Removes bright areas too small to hold the window. |
//! | Closing | dilate | erode | Fills dark areas too small to hold the window. |
//!
//! In 2D, an opening is four passes: erode X, erode Y, dilate X, dilate Y. Larger
//! areas keep their size, but lose any part too narrow for the square window,
//! so round and slanted outlines become blocky.
//!
//! A dilation minus an erosion gives the outlines of the bright areas.
//!
//! ### Colour
//!
//! Each channel is handled separately, so the result can combine channels from
//! different texels into a colour that is not in the image. These functions
//! suit masks, heights and distances best.

import nibe_gpu::sampling::load::{load_clamped_2d_f32, load_clamped_3d_f32};

/// The largest `radius` the functions in this module use, in texels. A larger
/// one gives the same result as this one.
public const morphology_max_radius: u32 = 64u;

/// Returns the smallest value along the x axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family erode_x
/// @variant dim=2d
@must_use
public fn erode_x_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_2d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;
        let pair = min(
                load_clamped_2d_f32(tex, before, level),
                load_clamped_2d_f32(tex, after, level),
            );
        result = min(result, pair);
    }
    return result;
}

/// Returns the smallest value along the y axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family erode_y
/// @variant dim=2d
@must_use
public fn erode_y_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_2d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;
        let pair = min(
                load_clamped_2d_f32(tex, before, level),
                load_clamped_2d_f32(tex, after, level),
            );
        result = min(result, pair);
    }
    return result;
}

/// Returns the smallest value along the x axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family erode_x
/// @variant dim=3d
@must_use
public fn erode_x_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;
        let pair = min(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = min(result, pair);
    }
    return result;
}

/// Returns the smallest value along the y axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family erode_y
/// @variant dim=3d
@must_use
public fn erode_y_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;
        let pair = min(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = min(result, pair);
    }
    return result;
}

/// Returns the smallest value along the z axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
@must_use
public fn erode_z_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.z -= i;
        after.z += i;
        let pair = min(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = min(result, pair);
    }
    return result;
}

/// Returns the largest value along the x axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family dilate_x
/// @variant dim=2d
@must_use
public fn dilate_x_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_2d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;
        let pair = max(
                load_clamped_2d_f32(tex, before, level),
                load_clamped_2d_f32(tex, after, level),
            );
        result = max(result, pair);
    }
    return result;
}

/// Returns the largest value along the y axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_2d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family dilate_y
/// @variant dim=2d
@must_use
public fn dilate_y_2d(tex: texture_2d<f32>, coord: vec2i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_2d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;
        let pair = max(
                load_clamped_2d_f32(tex, before, level),
                load_clamped_2d_f32(tex, after, level),
            );
        result = max(result, pair);
    }
    return result;
}

/// Returns the largest value along the x axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family dilate_x
/// @variant dim=3d
@must_use
public fn dilate_x_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.x -= i;
        after.x += i;
        let pair = max(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = max(result, pair);
    }
    return result;
}

/// Returns the largest value along the y axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
///
/// @family dilate_y
/// @variant dim=3d
@must_use
public fn dilate_y_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.y -= i;
        after.y += i;
        let pair = max(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = max(result, pair);
    }
    return result;
}

/// Returns the largest value along the z axis within `radius`
/// texels of `coord`, separately for each channel. The window includes `coord`
/// and both ends, `2 * radius + 1` texels in all.
///
/// Texels beyond either edge are ignored. A `radius` of zero gives the texel
/// itself, and a `radius` above [`morphology_max_radius`] counts as that
/// maximum.
///
/// Supply a sampled `texture_3d<f32>` and an in-bounds coordinate at mip level
/// `level` of the bound view. Uses `textureLoad` without a sampler, once for
/// each texel in the window. Each channel of the result is exactly one of the
/// loaded values.
@must_use
public fn dilate_z_3d(tex: texture_3d<f32>, coord: vec3i, level: u32, radius: u32) -> vec4f {
    let reach = i32(min(radius, morphology_max_radius));

    // Clamped loads repeat the edge texel, which is already in the window, so
    // they never change the result.
    var result = load_clamped_3d_f32(tex, coord, level);
    for(var i = 1i; i <= reach; i++) {
        var before = coord;
        var after = coord;
        before.z -= i;
        after.z += i;
        let pair = max(
                load_clamped_3d_f32(tex, before, level),
                load_clamped_3d_f32(tex, after, level),
            );
        result = max(result, pair);
    }
    return result;
}
