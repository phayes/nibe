// Generated from src/shaders/sampling/depth_pyramid.wesl.j2. Do not edit.
//! Build a depth pyramid and use it to skip objects hidden behind others
//! (occlusion culling).
//!
//! A depth pyramid is a mip chain of a depth buffer. Each coarser texel stores
//! the farthest depth in the area it covers. If an object's nearest point is
//! behind the farthest depth everywhere it could appear, the object is hidden.
//! A few reads from a coarse level can test a large area of the screen.
//!
//! The test can report a hidden object as visible, which only costs time. It
//! doesn't report a visible object as hidden, provided the rectangle and depth
//! you pass bound the object as described below.
//!
//! ### Depth direction
//!
//! Functions ending in `_reversed` are for reversed-Z, where larger depths are
//! nearer and the farthest depth is the smallest. The others are for standard
//! depth, where smaller depths are nearer. Use the same form to build and to
//! test.
//!
//! ### Lay out the pyramid
//!
//! - Level `0` is a copy of the depth buffer at full resolution. A chain that
//!   starts at half resolution doesn't work with these functions.
//! - If the depth buffer is multisampled, store the farthest of each pixel's
//!   samples in level `0`. Copying one sample can hide something visible in
//!   another.
//! - Level `n` has the size
//!   [`mip_level_dims_2d`](nibe_gpu::sampling::texel::mip_level_dims_2d) gives,
//!   which is also the size of a WebGPU mip level. Store every level that
//!   [`mip_count_2d`](nibe_gpu::sampling::texel::mip_count_2d) counts, down to
//!   one texel.
//! - Store depths as `f32`, for example in an `r32float` texture. A narrower
//!   format can round a depth nearer and hide something visible.
//!
//! On an axis of `size` texels, level `n` stores full-resolution texel `i` in
//! texel `min(i >> n, max(size >> n, 1) - 1)`. When a size is odd, the last
//! texel of the next level covers three texels instead of two. Over several
//! levels the last texel grows wider still, but always covers fewer than
//! `2^(n + 1)` full-resolution texels, twice the usual `2^n`.
//!
//! Coarse texels therefore don't cover equal shares of the UV range, and
//! sampling the pyramid at a UV can read the wrong texel. Use
//! [`depth_pyramid_footprint`] to find the texels to read.
//!
//! ### Use one view throughout
//!
//! The rectangle, the nearest depth and the pyramid must all describe the same
//! camera at the same moment. To test against the previous frame's pyramid,
//! project the object with the previous frame's camera and the object's previous
//! position. The answer is then about the previous frame: something hidden in
//! it may be visible now, so test it again once this frame has a pyramid.
//!
//! ### Use a texture
//!
//! Dispatch this once per level, binding one level as `source` and the next as
//! `destination`. Finish each level before starting the next.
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
//! Then bind the whole chain and call [`depth_pyramid_hidden_texture_reversed`]
//! for each object.
//!
//! ### Use a buffer
//!
//! Loop over [`depth_pyramid_source_texels`] to build each level. To test an
//! object, read the four corners of its footprint. This example assumes a
//! `load_depth` function that reads one texel of a level from your buffer.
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
// Rectangles become integer texel ranges once, at full resolution. Both the
// reduction and the lookup then use the same integer map between levels:
// `min(i >> n, dims_n - 1)`. The maps for single levels compose to the map for
// several, so the footprints nest exactly for odd sizes too.

import nibe_gpu::bits::float::ulp::ulp_step_vec2f;
import nibe_gpu::bits::power_of_two::ceil_log2_u32;
import nibe_gpu::geom::box::{Box_2d_f32, Box_2d_u32, box_intersection_2d_f32, box_overlaps_2d_f32};
import nibe_gpu::sampling::texel::{mip_level_dims_2d, uv_to_texel_2d};

/// The texels of a depth pyramid to read when testing a screen rectangle.
/// Made by [`depth_pyramid_footprint`].
public struct DepthPyramidFootprint {
    /// Mip level to read, where `0` is full resolution. Always less than
    /// [`mip_count_2d`](nibe_gpu::sampling::texel::mip_count_2d) of the
    /// full-resolution size.
    level: u32,

    /// Texels to read at `level`, including both corners. There are at most two
    /// on each axis, so reading the four corners reads them all.
    texels: Box_2d_u32,

    /// Whether any of the rectangle is on screen. When `false`, `level` and
    /// `texels` name the first texel of level `0`: it is safe to read, but says
    /// nothing about the rectangle.
    on_screen: bool,
}

/// Returns the texels to combine into `texel` of the next coarser level. Store
/// the farthest of their depths: the smallest for reversed-Z, or the largest
/// for standard depth.
///
/// `source_dims` is the size of the level being read, and every component must
/// be positive. `texel` must be inside the next level, whose size is
/// `max(source_dims >> 1, 1)`.
///
/// The box includes both corners. Each axis has two texels, with these
/// exceptions:
///
/// - The last texel of an odd axis has three, so there are at most nine in all.
/// - An axis of one texel has one.
///
/// Every source texel belongs to exactly one texel of the next level.
@must_use public fn depth_pyramid_source_texels(texel: vec2u, source_dims: vec2u) -> Box_2d_u32 {
    let last = mip_level_dims_2d(source_dims, 1u) - 1u;
    let low = 2u * texel;

    // The last texel takes everything that remains: one, two or three texels.
    let high = select(low + 1u, source_dims - 1u, texel == last);
    return Box_2d_u32(low, high);
}

// Returns the texels of level `level` that store the full-resolution texels
// `texels`, in a pyramid whose level 0 has `dims` texels.
fn texels_at_level(texels: Box_2d_u32, dims: vec2u, level: u32) -> Box_2d_u32 {
    let last = mip_level_dims_2d(dims, level) - 1u;
    return Box_2d_u32(
            min(texels.low >> vec2u(level), last),
            min(texels.high >> vec2u(level), last),
        );
}

// Returns whether `texels` has at most two texels on each axis.
fn fits_four_reads(texels: Box_2d_u32) -> bool {
    return all(texels.high - texels.low <= vec2u(1u));
}

/// Returns the texels to read to test the screen rectangle `uv_box`, in a
/// pyramid whose level `0` has `dims` texels. It picks the finest level where at
/// most two texels on each axis cover the rectangle, so there are never more
/// than four reads.
///
/// `uv_box` is in screen UVs: (0, 0) is the top-left of the screen and (1, 1)
/// is the bottom-right. Every component of `dims` must be from `1` to 2^24.
///
/// The texels cover every full-resolution texel that the rectangle overlaps or
/// touches, so an edge on the line between two texels counts both. Rounding can
/// also count both when the edge is within one ULP of the line, measured in
/// texels. That is a tiny fraction of a texel at common sizes, but up to a whole
/// texel beyond texel 2^23.
///
/// Computing `uv_box` usually rounds its corners. Pad it by the most they can be
/// off, or a texel at the object's edge could be missed.
///
/// A rectangle that follows texel lines exactly, such as a screen tile, also
/// counts the texels just outside it. That can raise the level by one or more
/// and hide less. If you know the area ends on those lines, move each edge
/// inwards by a small part of a texel, such as a quarter.
///
/// - A rectangle partly off screen is cut to the part on screen.
/// - A rectangle entirely off screen, or empty, gives `on_screen` as `false`.
///   One that only touches the edge of the screen counts as on screen.
/// - A rectangle with no width or height is treated as a line or a point.
@must_use
public fn depth_pyramid_footprint(uv_box: Box_2d_f32, dims: vec2u) -> DepthPyramidFootprint {
    let screen = Box_2d_f32(vec2f(0.0), vec2f(1.0));
    if !box_overlaps_2d_f32(uv_box, screen) {
        return DepthPyramidFootprint(0u, Box_2d_u32(vec2u(0u), vec2u(0u)), false);
    }

    // Convert to full-resolution texels. WGSL may round a product to either
    // neighbouring `f32`, but whole numbers up to 2^24 are `f32` values, so
    // rounding can reach a line between texels and never cross it.
    //
    // - A high edge at or past a line stays there, so truncating it keeps every
    //   texel it touches.
    // - A low edge on a line, or rounded up to one, also touches the texel
    //   before the line. One step down reaches that texel.
    let visible = box_intersection_2d_f32(uv_box, screen);
    let low = ulp_step_vec2f(uv_to_texel_2d(visible.low, dims), vec2i(-1i));
    let high = uv_to_texel_2d(visible.high, dims);
    let texels = Box_2d_u32(vec2u(max(low, vec2f(0.0))), min(vec2u(high), dims - 1u));

    // Start at the finest level that could fit, then go up as needed. For a
    // widest axis reaching `reach` texels past its first, `ceil(log2(reach))`
    // always fits. Shifting can save one level, and the wider last texel of an
    // odd axis can save one more.
    let extent = texels.high - texels.low;
    let reach = max(max(extent.x, extent.y), 1u);
    var level = max(ceil_log2_u32(reach), 2u) - 2u;
    level += select(1u, 0u, fits_four_reads(texels_at_level(texels, dims, level)));
    level += select(1u, 0u, fits_four_reads(texels_at_level(texels, dims, level)));

    return DepthPyramidFootprint(level, texels_at_level(texels, dims, level), true);
}

/// Returns `true` if an object is certainly hidden, from depths you have read
/// from the pyramid. For standard depth, where smaller depths are nearer.
///
/// - `footprint` is the result of [`depth_pyramid_footprint`] for a rectangle
///   that contains the whole object on screen, padded for rounding.
/// - `depths` holds the depths at the four corners of `footprint.texels`, in
///   any order. Repeat a depth when corners share a texel.
/// - `nearest_depth` is the depth of the object's nearest point, the
///   smallest it can have. If you can't compute it exactly, round it nearer.
///
/// Returns `false` when `nearest_depth` equals the farthest depth read, so an
/// object doesn't hide itself. Also returns `false` when the footprint is off
/// screen, because the pyramid has no depths there. Use a frustum test to
/// reject those objects.
///
/// The result covers only the part of the object on screen. An object that
/// crosses the camera's near plane has no valid rectangle: treat it as visible.
///
/// If the depth buffer has a format such as `depth16unorm`, its stored depths
/// are rounded. Move `nearest_depth` nearer by one step of that format.
@must_use
public fn depth_pyramid_hidden(
    footprint: DepthPyramidFootprint,
    depths: vec4f,
    nearest_depth: f32,
) -> bool {
    let farthest = max(max(depths.x, depths.y), max(depths.z, depths.w));
    return footprint.on_screen && nearest_depth > farthest;
}

/// Returns the depth to store at `texel` of the next coarser level: the
/// farthest of the texels it covers in mip level `level` of `source`. For
/// standard depth, where smaller depths are nearer.
///
/// `level` must be less than `textureNumLevels(source)`, counting from the first
/// level of the bound view. `texel` must be inside the next level, whose size is
/// half that of `level`, rounded down, and at least one.
///
/// Reads the red channel with `textureLoad`, at most nine times. See
/// [`depth_pyramid_source_texels`] for the texels it reads.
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

/// Returns `true` if an object is certainly hidden, reading the depth pyramid
/// from a texture. For standard depth, where smaller depths are nearer.
///
/// - `pyramid` is a view of the whole mip chain, with depths in the red
///   channel. Its first level must be the full-resolution one.
/// - `uv_box` contains the whole object on screen, in screen UVs with y down,
///   padded for rounding.
/// - `nearest_depth` is the depth of the object's nearest point, the
///   smallest it can have.
///
/// Makes four `textureLoad` calls. If `pyramid` lacks the level it needs, makes
/// none and returns `false`.
///
/// See [`depth_pyramid_footprint`] for how it treats rectangles that leave the
/// screen, and [`depth_pyramid_hidden`] for equal depths and for
/// what `nearest_depth` must allow for.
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

/// Returns `true` if an object is certainly hidden, from depths you have read
/// from the pyramid. For reversed-Z, where larger depths are nearer.
///
/// - `footprint` is the result of [`depth_pyramid_footprint`] for a rectangle
///   that contains the whole object on screen, padded for rounding.
/// - `depths` holds the depths at the four corners of `footprint.texels`, in
///   any order. Repeat a depth when corners share a texel.
/// - `nearest_depth` is the depth of the object's nearest point, the
///   largest it can have. If you can't compute it exactly, round it nearer.
///
/// Returns `false` when `nearest_depth` equals the farthest depth read, so an
/// object doesn't hide itself. Also returns `false` when the footprint is off
/// screen, because the pyramid has no depths there. Use a frustum test to
/// reject those objects.
///
/// The result covers only the part of the object on screen. An object that
/// crosses the camera's near plane has no valid rectangle: treat it as visible.
///
/// If the depth buffer has a format such as `depth16unorm`, its stored depths
/// are rounded. Move `nearest_depth` nearer by one step of that format.
@must_use
public fn depth_pyramid_hidden_reversed(
    footprint: DepthPyramidFootprint,
    depths: vec4f,
    nearest_depth: f32,
) -> bool {
    let farthest = min(min(depths.x, depths.y), min(depths.z, depths.w));
    return footprint.on_screen && nearest_depth < farthest;
}

/// Returns the depth to store at `texel` of the next coarser level: the
/// farthest of the texels it covers in mip level `level` of `source`. For
/// reversed-Z, where larger depths are nearer.
///
/// `level` must be less than `textureNumLevels(source)`, counting from the first
/// level of the bound view. `texel` must be inside the next level, whose size is
/// half that of `level`, rounded down, and at least one.
///
/// Reads the red channel with `textureLoad`, at most nine times. See
/// [`depth_pyramid_source_texels`] for the texels it reads.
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

/// Returns `true` if an object is certainly hidden, reading the depth pyramid
/// from a texture. For reversed-Z, where larger depths are nearer.
///
/// - `pyramid` is a view of the whole mip chain, with depths in the red
///   channel. Its first level must be the full-resolution one.
/// - `uv_box` contains the whole object on screen, in screen UVs with y down,
///   padded for rounding.
/// - `nearest_depth` is the depth of the object's nearest point, the
///   largest it can have.
///
/// Makes four `textureLoad` calls. If `pyramid` lacks the level it needs, makes
/// none and returns `false`.
///
/// See [`depth_pyramid_footprint`] for how it treats rectangles that leave the
/// screen, and [`depth_pyramid_hidden_reversed`] for equal depths and for
/// what `nearest_depth` must allow for.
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
