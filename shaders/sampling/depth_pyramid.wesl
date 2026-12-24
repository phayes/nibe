// Generated from src/shaders/sampling/depth_pyramid.wesl.j2. Do not edit.
//! Use a depth pyramid to avoid drawing objects hidden behind other surfaces.
//! This is called occlusion culling.
//!
//! A depth pyramid stores the depth buffer at successively lower resolutions
//! called mip levels. Each texel at a coarser level records the farthest depth
//! in the area it covers. A few reads can therefore test a large rectangle. If
//! the object's closest point is behind even the farthest depth throughout that
//! rectangle, you can skip the object.
//!
//! With the rectangle and depth bounds described below, the test never hides a
//! visible object. It may leave a hidden object to be drawn, which only costs
//! time.
//!
//! ### Depth direction
//!
//! Use the same depth convention to build and query the pyramid. For
//! reversed-Z, choose `_reversed` functions. Larger values are nearer and the
//! smallest is farthest. For standard depth, use the functions without that
//! suffix. Smaller values are nearer.
//!
//! ### Lay out the pyramid
//!
//! - Copy the full-resolution depth buffer to level `0`. Starting at half
//!   resolution gives incorrect results.
//! - For multisampling, store the farthest sample of each pixel at level `0`. A
//!   single sample can hide an object visible in another sample.
//! - Use [`mip_level_dims_2d`](nibe_gpu::sampling::texel::mip_level_dims_2d)
//!   for the dimensions of level `n`. These match WebGPU mip sizes. Store all
//!   levels counted by
//!   [`mip_count_2d`](nibe_gpu::sampling::texel::mip_count_2d), down to one
//!   texel.
//! - Store `f32` depths, for example in an `r32float` texture. A narrower
//!   format may round towards the camera and hide a visible object.
//!
//! On an axis of `size` full-resolution texels, texel `i` maps to
//! `min(i >> n, max(size >> n, 1) - 1)` at level `n`. When an odd size is
//! halved, the last texel takes three source texels instead of two. Across
//! levels its coverage can grow, but stays below `2^(n + 1)` full-resolution
//! texels, twice the usual `2^n`.
//!
//! Because coarse texels can cover unequal UV intervals, sampling directly at a
//! UV can select the wrong one. Use [`depth_pyramid_footprint`] to locate the
//! required texels.
//!
//! ### Use one view throughout
//!
//! Match the camera and time of the rectangle and nearest depth to the pyramid.
//! For a previous frame's pyramid, project the object's previous position with
//! the previous camera. This tests only that frame. A hidden object may now be
//! visible, so test it again when the current pyramid is ready.
//!
//! ### Use a texture
//!
//! Bind one mip level as `source` and the next as `destination`. Run one
//! dispatch per level and finish it before starting the next.
//!
//! ```wesl
//! import nibe_gpu::sampling::depth_pyramid::depth_pyramid_reduce_texture_reversed;
//!
//! @group(0) @binding(0) var source: texture_2d<f32>;
//! @group(0) @binding(1) var destination: texture_storage_2d<r32float, write>;
//!
//! @compute @workgroup_size(8, 8)
//! fn reduce(@builtin(global_invocation_id) id: vec3u) {
//!     if any(id.xy >= textureDimensions(destination)) { return; }
//!     let depth = depth_pyramid_reduce_texture_reversed(source, id.xy, 0u);
//!     textureStore(destination, id.xy, vec4f(depth));
//! }
//! ```
//!
//! Bind the complete chain for the visibility pass. Call
//! [`depth_pyramid_hidden_texture_reversed`] once per object.
//!
//! ### Use a buffer
//!
//! Build each level by iterating over the range from
//! [`depth_pyramid_source_texels`]. For the visibility test, read the four
//! corners of the object's footprint. Here `load_depth` reads one texel at the
//! requested level from your buffer.
//!
//! ```wesl
//! import nibe_gpu::geom::box::Box_2d_f32;
//! import nibe_gpu::sampling::depth_pyramid::{
//!     depth_pyramid_footprint,
//!     depth_pyramid_hidden_reversed,
//! };
//!
//! fn is_hidden(uv_box: Box_2d_f32, nearest_depth: f32, dims: vec2u) -> bool {
//!     let footprint = depth_pyramid_footprint(uv_box, dims);
//!     let low = footprint.texels.low;
//!     let high = footprint.texels.high;
//!     let depths = vec4f(
//!         load_depth(low, footprint.level),
//!         load_depth(vec2u(high.x, low.y), footprint.level),
//!         load_depth(vec2u(low.x, high.y), footprint.level),
//!         load_depth(high, footprint.level),
//!     );
//!     return depth_pyramid_hidden_reversed(footprint, depths, nearest_depth);
//! }
//! ```

// Provenance: original Nibe code.
//
// Convert the rectangle to integer texel indices at full resolution. Both
// passes use `min(i >> n, dims_n - 1)`. Applying this mapping one level at a
// time gives the same indices as jumping directly to level `n`, even for odd
// dimensions.

import nibe_gpu::bits::float::ulp::ulp_step_vec2f;
import nibe_gpu::bits::power_of_two::ceil_log2_u32;
import nibe_gpu::geom::box::{Box_2d_f32, Box_2d_u32, box_intersection_2d_f32, box_overlaps_2d_f32};
import nibe_gpu::sampling::texel::{mip_level_dims_2d, uv_to_texel_2d};

/// The mip level and texels needed to test a rectangle, as selected by
/// [`depth_pyramid_footprint`].
public struct DepthPyramidFootprint {
    /// Read this mip level. Full resolution is `0`. The index is always below
    /// [`mip_count_2d`](nibe_gpu::sampling::texel::mip_count_2d) for the full
    /// size.
    level: u32,

    /// Inclusive texel range at `level`. At most two texels lie along each
    /// axis, so the four corners cover the entire range.
    texels: Box_2d_u32,

    /// True if any part of the rectangle is on screen. Otherwise the range
    /// points to the first texel of level `0`. Reading it is safe but gives no
    /// information about the rectangle.
    on_screen: bool,
}

/// Returns the source rectangle for one `texel` at the next coarser level.
/// Combine its depths by taking the farthest value, the minimum for reversed-Z
/// or the maximum for standard depth.
///
/// Give the current level's width and height as `source_dims`. Both must be
/// positive. Choose `texel` within the next level of size
/// `max(source_dims >> 1, 1)`.
///
/// Include both corners. Each axis normally contributes two source texels.
///
/// - On an odd axis longer than one texel, the last destination texel takes
///   three. This gives at most nine source texels overall.
/// - An axis of length one contributes just one.
///
/// Each source texel contributes to exactly one destination texel.
@must_use public fn depth_pyramid_source_texels(texel: vec2u, source_dims: vec2u) -> Box_2d_u32 {
    let last = mip_level_dims_2d(source_dims, 1u) - 1u;
    let low = 2u * texel;

    // The final group uses all remaining texels, whether one, two or three.
    let high = select(low + 1u, source_dims - 1u, texel == last);
    return Box_2d_u32(low, high);
}

// Map the full-resolution range `texels` in a grid of size `dims` to its
// covering range at `level`.
fn texels_at_level(texels: Box_2d_u32, dims: vec2u, level: u32) -> Box_2d_u32 {
    let last = mip_level_dims_2d(dims, level) - 1u;
    return Box_2d_u32(
            min(texels.low >> vec2u(level), last),
            min(texels.high >> vec2u(level), last),
        );
}

// Four corner reads suffice if each axis spans at most two texels.
fn fits_four_reads(texels: Box_2d_u32) -> bool {
    return all(texels.high - texels.low <= vec2u(1u));
}

/// Returns the finest mip level and texel range that cover `uv_box` with at
/// most two texels per axis. Four reads always suffice.
///
/// Pass the full-resolution size as `dims`, with both components from `1` to
/// 2^24. Measure `uv_box` in screen UVs from (0, 0) at the top left to (1, 1)
/// at the bottom right.
///
/// Coverage includes every full-resolution texel the rectangle overlaps or even
/// touches. An edge exactly between two texels includes both. Rounding may also
/// include both within one floating-point step (ULP) of the line in texel
/// coordinates. This is usually a tiny fraction of a texel but can reach a
/// whole texel beyond texel 2^23.
///
/// Expand `uv_box` by the maximum rounding error in its corners to avoid
/// missing texels at the object's edge.
///
/// An exactly aligned screen tile also includes its immediate neighbours. This
/// can force a level one or more steps coarser and reject fewer objects. Only
/// if you know the area ends exactly on texel boundaries, move each edge
/// inwards slightly, for example by a quarter texel.
///
/// - Only the on-screen portion of a partly visible rectangle counts.
/// - Empty and entirely off-screen rectangles give `on_screen` equal to
///   `false`. Touching the screen boundary counts as on screen.
/// - Zero width or height gives a line or a point.
@must_use
public fn depth_pyramid_footprint(uv_box: Box_2d_f32, dims: vec2u) -> DepthPyramidFootprint {
    let screen = Box_2d_f32(vec2f(0.0), vec2f(1.0));
    if !box_overlaps_2d_f32(uv_box, screen) {
        return DepthPyramidFootprint(0u, Box_2d_u32(vec2u(0u), vec2u(0u)), false);
    }

    // Convert UVs to full-resolution indices. WGSL can round a product to
    // either adjacent `f32`. Every integer through 2^24 is representable, so
    // rounding can land on a texel boundary but cannot jump over it.
    //
    // - Truncating the high edge includes the texel starting at any boundary it
    //   reaches.
    // - At a boundary the low edge must include the preceding texel too. Step
    //   down once to include it even if rounding moved the edge up to the
    //   boundary.
    let visible = box_intersection_2d_f32(uv_box, screen);
    let low = ulp_step_vec2f(uv_to_texel_2d(visible.low, dims), vec2i(-1i));
    let high = uv_to_texel_2d(visible.high, dims);
    let texels = Box_2d_u32(vec2u(max(low, vec2f(0.0))), min(vec2u(high), dims - 1u));

    // Start at the finest possible level and move up until the range fits. If
    // the widest axis extends `reach` texels past the first,
    // `ceil(log2(reach))` always suffices. Alignment after shifting can save
    // one level and a wider final texel on an odd axis can save another.
    let extent = texels.high - texels.low;
    let reach = max(max(extent.x, extent.y), 1u);
    var level = max(ceil_log2_u32(reach), 2u) - 2u;
    level += select(1u, 0u, fits_four_reads(texels_at_level(texels, dims, level)));
    level += select(1u, 0u, fits_four_reads(texels_at_level(texels, dims, level)));

    return DepthPyramidFootprint(level, texels_at_level(texels, dims, level), true);
}

/// Returns `true` only when the supplied depths prove the object is hidden. Use
/// this version for standard depth, where smaller depths are nearer.
///
/// - Compute `footprint` with [`depth_pyramid_footprint`] for a rectangle
///   enclosing the entire projected object, padded for rounding.
/// - Supply all four corner depths of `footprint.texels` in `depths`, in any
///   order. Repeat values for corners sharing a texel.
/// - Set `nearest_depth` to the smallest depth the object can have. If
///   uncertain, round towards the camera.
///
/// Equality with the farthest depth returns `false` so objects cannot hide
/// themselves. An off-screen footprint also returns `false` because the pyramid
/// has no data there. Use a frustum test to reject off-screen objects.
///
/// The result applies only to the on-screen portion. If the object crosses the
/// near plane, treat it as visible because no valid rectangle exists.
///
/// For a depth buffer that rounds stored depths, such as `depth16unorm`, move
/// `nearest_depth` one step of that format towards the camera.
@must_use
public fn depth_pyramid_hidden(
    footprint: DepthPyramidFootprint,
    depths: vec4f,
    nearest_depth: f32,
) -> bool {
    let farthest = max(max(depths.x, depths.y), max(depths.z, depths.w));
    return footprint.on_screen && nearest_depth > farthest;
}

/// Returns the farthest depth in the part of `source` at `level` covered by
/// `texel` in the next coarser level. Store this value there. Use this version
/// for standard depth, where smaller depths are nearer.
///
/// Count `level` from the bound view's first level and keep it below
/// `textureNumLevels(source)`. Choose `texel` within the next level. Halve each
/// current dimension, round down and keep at least one texel per axis.
///
/// Reads the red channel of the range given by [`depth_pyramid_source_texels`]
/// with at most nine `textureLoad` calls.
@must_use
public fn depth_pyramid_reduce_texture(source: texture_2d<f32>, texel: vec2u, level: u32) -> f32 {
    let texels = depth_pyramid_source_texels(texel, textureDimensions(source, level));
    var farthest = -bitcast<f32>(0x7f7fffffu);
    for(var y = texels.low.y; y <= texels.high.y; y++) {
        for(var x = texels.low.x; x <= texels.high.x; x++) {
            farthest = max(farthest, textureLoad(source, vec2u(x, y), level).r);
        }
    }
    return farthest;
}

/// Returns `true` only when the depth texture proves the object is hidden. Use
/// this version for standard depth, where smaller depths are nearer.
///
/// - Bind the whole mip chain as `pyramid` with full resolution first and
///   depths in the red channel.
/// - Enclose the entire projected object in `uv_box` using screen UVs with y
///   increasing downwards. Pad for rounding.
/// - Pass the smallest possible depth of the object as `nearest_depth`.
///
/// The test uses four `textureLoad` calls. If the required mip level is
/// missing, it returns `false` without reading the texture.
///
/// See [`depth_pyramid_footprint`] for off-screen rectangles and
/// [`depth_pyramid_hidden`] for depth ties and rounding allowances
/// in `nearest_depth`.
@must_use
public fn depth_pyramid_hidden_texture(
    pyramid: texture_2d<f32>,
    uv_box: Box_2d_f32,
    nearest_depth: f32,
) -> bool {
    let footprint = depth_pyramid_footprint(uv_box, textureDimensions(pyramid));
    if footprint.level >= textureNumLevels(pyramid) {
        return false;
    }

    let low = footprint.texels.low;
    let high = footprint.texels.high;
    let depths = vec4f(
            textureLoad(pyramid, low, footprint.level).r,
            textureLoad(pyramid, vec2u(high.x, low.y), footprint.level).r,
            textureLoad(pyramid, vec2u(low.x, high.y), footprint.level).r,
            textureLoad(pyramid, high, footprint.level).r,
        );
    return depth_pyramid_hidden(footprint, depths, nearest_depth);
}

/// Returns `true` only when the supplied depths prove the object is hidden. Use
/// this version for reversed-Z, where larger depths are nearer.
///
/// - Compute `footprint` with [`depth_pyramid_footprint`] for a rectangle
///   enclosing the entire projected object, padded for rounding.
/// - Supply all four corner depths of `footprint.texels` in `depths`, in any
///   order. Repeat values for corners sharing a texel.
/// - Set `nearest_depth` to the largest depth the object can have. If
///   uncertain, round towards the camera.
///
/// Equality with the farthest depth returns `false` so objects cannot hide
/// themselves. An off-screen footprint also returns `false` because the pyramid
/// has no data there. Use a frustum test to reject off-screen objects.
///
/// The result applies only to the on-screen portion. If the object crosses the
/// near plane, treat it as visible because no valid rectangle exists.
///
/// For a depth buffer that rounds stored depths, such as `depth16unorm`, move
/// `nearest_depth` one step of that format towards the camera.
@must_use
public fn depth_pyramid_hidden_reversed(
    footprint: DepthPyramidFootprint,
    depths: vec4f,
    nearest_depth: f32,
) -> bool {
    let farthest = min(min(depths.x, depths.y), min(depths.z, depths.w));
    return footprint.on_screen && nearest_depth < farthest;
}

/// Returns the farthest depth in the part of `source` at `level` covered by
/// `texel` in the next coarser level. Store this value there. Use this version
/// for reversed-Z, where larger depths are nearer.
///
/// Count `level` from the bound view's first level and keep it below
/// `textureNumLevels(source)`. Choose `texel` within the next level. Halve each
/// current dimension, round down and keep at least one texel per axis.
///
/// Reads the red channel of the range given by [`depth_pyramid_source_texels`]
/// with at most nine `textureLoad` calls.
@must_use
public fn depth_pyramid_reduce_texture_reversed(
    source: texture_2d<f32>,
    texel: vec2u,
    level: u32,
) -> f32 {
    let texels = depth_pyramid_source_texels(texel, textureDimensions(source, level));
    var farthest = bitcast<f32>(0x7f7fffffu);
    for(var y = texels.low.y; y <= texels.high.y; y++) {
        for(var x = texels.low.x; x <= texels.high.x; x++) {
            farthest = min(farthest, textureLoad(source, vec2u(x, y), level).r);
        }
    }
    return farthest;
}

/// Returns `true` only when the depth texture proves the object is hidden. Use
/// this version for reversed-Z, where larger depths are nearer.
///
/// - Bind the whole mip chain as `pyramid` with full resolution first and
///   depths in the red channel.
/// - Enclose the entire projected object in `uv_box` using screen UVs with y
///   increasing downwards. Pad for rounding.
/// - Pass the largest possible depth of the object as `nearest_depth`.
///
/// The test uses four `textureLoad` calls. If the required mip level is
/// missing, it returns `false` without reading the texture.
///
/// See [`depth_pyramid_footprint`] for off-screen rectangles and
/// [`depth_pyramid_hidden_reversed`] for depth ties and rounding allowances
/// in `nearest_depth`.
@must_use
public fn depth_pyramid_hidden_texture_reversed(
    pyramid: texture_2d<f32>,
    uv_box: Box_2d_f32,
    nearest_depth: f32,
) -> bool {
    let footprint = depth_pyramid_footprint(uv_box, textureDimensions(pyramid));
    if footprint.level >= textureNumLevels(pyramid) {
        return false;
    }

    let low = footprint.texels.low;
    let high = footprint.texels.high;
    let depths = vec4f(
            textureLoad(pyramid, low, footprint.level).r,
            textureLoad(pyramid, vec2u(high.x, low.y), footprint.level).r,
            textureLoad(pyramid, vec2u(low.x, high.y), footprint.level).r,
            textureLoad(pyramid, high, footprint.level).r,
        );
    return depth_pyramid_hidden_reversed(footprint, depths, nearest_depth);
}
