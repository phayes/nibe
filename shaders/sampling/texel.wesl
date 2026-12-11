// Generated from src/shaders/sampling/texel.wesl.j2. Do not edit.
//! Convert between texture coordinates and texels, size mip levels, and apply
//! a sampler's address modes to texture coordinates yourself.
//!
//! These functions take plain values, such as a size from `textureDimensions`,
//! so they work the same for textures and for grids stored in buffers.
//!
//! ### Coordinates
//!
//! A texture coordinate, or UV, runs from `0` at one edge of the texture to `1`
//! at the opposite edge, on each axis. A continuous texel coordinate measures
//! the same position in texels: it runs from `0` to `dims`, the texture's size
//! in texels. Texel `i` covers the texel coordinates from `i` to `i + 1`, so its
//! centre is at `i + 0.5`. These are the conventions WebGPU samplers use.
//!
//! - [`uv_to_texel`] and [`texel_to_uv`] convert between the two.
//! - [`texel_centre_uv`] gives the UV of a texel's centre, where sampling
//!   returns that texel without blending in its neighbours.
//! - [`nearest_texel`] gives the index of the texel that contains a UV, the one
//!   nearest filtering picks.
//!
//! ### Mip levels
//!
//! Each mip level halves the size of the previous one, rounding down, until
//! every axis is one texel. [`mip_level_dims`] gives the size of one level,
//! and [`mip_count`] gives the number of levels in a full mip chain.
//!
//! - The `_3d` forms are for 3D textures, whose depth halves with the other
//!   axes.
//! - For a 2D array texture, use the `_2d` forms: its layer count never halves.
//! - WebGPU allows only one mip level in a `texture_1d`, so the `_1d` forms are
//!   for grids stored in buffers.
//!
//! ### Address modes
//!
//! A sampler's address mode says what a UV outside the range `0` to `1` reads.
//! These functions apply the same rule to the UV itself, so you can choose the
//! rule per call. On each axis:
//!
//! - [`repeat_uv`] tiles the texture, connecting each edge to the opposite
//!   edge.
//! - [`mirror_repeat_uv`] tiles the texture with every other copy flipped.
//! - [`clamp_to_edge_uv`] keeps the UV within half a texel of the edges, so
//!   linear filtering reads only the edge texel there.
//!
//! The results stay inside the texture, but filtering can reach beyond them:
//!
//! - Nearest filtering reads the adjusted UV the same way regardless of the
//!   sampler's address mode.
//! - Linear filtering at the mip level sized by `dims` reads
//!   [`clamp_to_edge_uv`] results the same way for any sampler: they stop at
//!   edge texel centres. Wrapped UVs can still blend across an edge using the
//!   sampler's address mode. For example, [`repeat_uv`] with a clamp-to-edge
//!   sampler does not blend across the seam as a repeat sampler does.
//! - Coarser mip levels, anisotropic filtering, and blending between mip
//!   levels can reach past an edge even after `clamp_to_edge_uv`. The sampler's
//!   address mode still applies there.
//!
//! A UV that wraps changes suddenly at the seam, which breaks the automatic mip
//! selection of `textureSample`. Use `textureSampleLevel` or
//! `textureSampleGrad` with these results instead.
//!
//! To offset a UV, for example by a whole texel to read a neighbour, add the
//! offset before calling [`repeat_uv`] or [`mirror_repeat_uv`], never to the
//! wrapped result. An offset added afterwards can leave the texture, and in a
//! flipped copy it moves the wrong way.
//!
//! These functions adjust one UV. For filtering by hand, apply the address
//! mode to each integer texel index instead, with
//! [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
//! [`mirror_index`](nibe_gpu::memory::stride::mirror_index) or
//! [`clamp_index`](nibe_gpu::memory::stride::clamp_index) from
//! `nibe_gpu::memory::stride`, so that each tap at an edge reads the right
//! texel. That module also has
//! [`reflect_index`](nibe_gpu::memory::stride::reflect_index) and
//! [`mirror_clamp_index`](nibe_gpu::memory::stride::mirror_clamp_index).
//!
//! This example repeats one tile of a texture atlas across a surface. Clamping
//! inside the tile keeps linear filtering from blending in texels of the
//! neighbouring tiles.
//!
//! ```wesl
//! import nibe_gpu::sampling::texel::{
//!     clamp_to_edge_uv_2d,
//!     repeat_uv_2d,
//!     texel_to_uv_2d,
//!     uv_to_texel_2d,
//! };
//!
//! @group(0) @binding(0) var atlas: texture_2d<f32>;
//! @group(0) @binding(1) var linear_filter: sampler;
//!
//! // Samples the tile of `tile_dims` texels whose first texel is at
//! // `tile_origin` in the atlas, repeating it once per unit of `uv`.
//! fn sample_tile(uv: vec2f, tile_origin: vec2u, tile_dims: vec2u) -> vec4f {
//!     let in_tile = clamp_to_edge_uv_2d(repeat_uv_2d(uv), tile_dims);
//!     let texel = vec2f(tile_origin) + uv_to_texel_2d(in_tile, tile_dims);
//!     let atlas_uv = texel_to_uv_2d(texel, textureDimensions(atlas));
//!     return textureSampleLevel(atlas, linear_filter, atlas_uv, 0.0);
//! }
//! ```

// Provenance: original Nibe code.

// The largest `f32` below one, `1 - 2^-24`.
const below_one = 0.99999994;

/// Returns the continuous texel coordinate of `uv` in a texture of `dims`
/// texels: `uv * dims`. Texel `i` covers the coordinates from `i` to `i + 1`.
///
/// `dims` is converted to `f32` first, which is exact up to 2^24.
///
/// @family uv_to_texel
/// @variant type=f32
@must_use public fn uv_to_texel_1d(uv: f32, dims: u32) -> f32 {
    return uv * f32(dims);
}

/// Returns the UV of the continuous texel coordinate `texel` in a texture of
/// `dims` texels: `texel / dims`. This reverses [`uv_to_texel_1d`].
///
/// Every component of `dims` must be positive. It is converted to `f32` first,
/// which is exact up to 2^24.
///
/// @family texel_to_uv
/// @variant type=f32
@must_use public fn texel_to_uv_1d(texel: f32, dims: u32) -> f32 {
    return texel / f32(dims);
}

/// Returns the UV of the centre of the texel at `index` in a texture of `dims`
/// texels: `(index + 0.5) / dims`. Sampling there with linear filtering
/// returns that texel's value alone.
///
/// Every component of `dims` must be positive. An `index` at or beyond `dims`
/// gives the UV of that texel's centre outside the texture, above `1`. For
/// indices below `dims`, with up to 2^20 texels on each axis,
/// [`nearest_texel_1d`] maps the result back to `index`.
///
/// @family texel_centre_uv
/// @variant type=f32
@must_use public fn texel_centre_uv_1d(index: u32, dims: u32) -> f32 {
    return (f32(index) + 0.5) / f32(dims);
}

/// Returns the index of the texel that contains `uv` in a texture of `dims`
/// texels, the texel that nearest filtering reads: `floor(uv * dims)`.
///
/// A UV outside the range `0` to `1` gives an index outside the texture, which
/// can be negative. Pass it to
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
/// [`mirror_index`](nibe_gpu::memory::stride::mirror_index) or
/// [`clamp_index`](nibe_gpu::memory::stride::clamp_index) in
/// `nibe_gpu::memory::stride` to apply an address mode.
///
/// `uv * dims` must be at least -2^31 and less than 2^31 in every component.
/// It is rounded to `f32`, so a UV within rounding of the edge between two
/// texels may give either of them.
///
/// @family nearest_texel
/// @variant type=f32
@must_use public fn nearest_texel_1d(uv: f32, dims: u32) -> i32 {
    return i32(floor(uv * f32(dims)));
}

/// Returns `uv` wrapped into the range from `0` to `1`, excluding `1`, like a
/// sampler's repeat address mode. Each whole step outside the texture lands on
/// the opposite side: `1.25` and `-0.75` both give `0.25`.
///
/// The result keeps the fraction of `uv` to within rounding of `f32`, so its
/// precision falls as `uv` grows: beyond 2^23 every `f32` is a whole number and
/// gives `0`. A `uv` just below a whole number can give the largest `f32`
/// below `1`, `0.99999994`.
///
/// With up to 2^20 texels on each axis, [`nearest_texel_1d`] of the
/// result is inside the texture when multiplication rounds to nearest. WGSL
/// also allows rounding up, which can give `dims` for a size that isn't a power
/// of two. For an index that is always inside, apply
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index) from
/// `nibe_gpu::memory::stride` to the integer texel from
/// `nearest_texel_1d` instead.
///
/// @family repeat_uv
/// @variant type=f32
@must_use public fn repeat_uv_1d(uv: f32) -> f32 {
    // The subtraction can round up to exactly one for a small negative `uv`;
    // keep the result below one so that it stays inside the texture.
    return min(uv - floor(uv), f32(below_one));
}

/// Returns `uv` mirrored back and forth into the range from `0` to `1`,
/// excluding `1`, like a sampler's mirror-repeat address mode. The texture
/// repeats every two units with every other copy flipped: `1.25` gives `0.75`,
/// `-0.25` gives `0.25`, and `2.25` gives `0.25`.
///
/// An odd whole number, where the result would be `1`, gives the largest `f32`
/// below `1`, `0.99999994`. The precision of the result falls as `uv` grows,
/// and its nearest texel stays inside the texture under the same conditions,
/// as for [`repeat_uv_1d`].
///
/// A UV exactly on the edge between two texels in a flipped copy maps to the
/// edge between their mirror images. [`nearest_texel_1d`] of the
/// result then picks the texel after that edge, one more than integer
/// mirror-repeat addressing picks: with `dims` of `4`, `1.25` gives texel `3`,
/// but [`mirror_index`](nibe_gpu::memory::stride::mirror_index) of texel `5`
/// gives `2`. For exact nearest addressing,
/// apply `mirror_index` from `nibe_gpu::memory::stride` to the integer texel
/// from `nearest_texel_1d` instead.
///
/// @family mirror_repeat_uv
/// @variant type=f32
@must_use public fn mirror_repeat_uv_1d(uv: f32) -> f32 {
    // Position within one forward-and-back period, from zero to two.
    let period = uv - 2.0 * floor(uv * 0.5);

    // The second half of the period runs backwards. Keep the result below one
    // so that it stays inside the texture.
    let folded = select(period, 2.0 - period, period > 1.0);
    return min(folded, f32(below_one));
}

/// Returns `uv` limited to the centres of the edge texels of a texture with
/// `dims` texels, like a sampler's clamp-to-edge address mode. On each axis the
/// result runs from `0.5 / dims` to `1 - 0.5 / dims`. Linear filtering at a
/// clamped result reads only the edge texel, as a clamp-to-edge sampler does
/// outside the texture. An axis of one texel always gives `0.5`.
///
/// Every component of `dims` must be positive. With up to 2^20 texels on each
/// axis, [`nearest_texel_1d`] of the result is inside the texture.
///
/// @family clamp_to_edge_uv
/// @variant type=f32
@must_use public fn clamp_to_edge_uv_1d(uv: f32, dims: u32) -> f32 {
    let half_texel = 0.5 / f32(dims);
    return clamp(uv, half_texel, 1.0 - half_texel);
}

/// Returns the size of mip level `level` of a texture whose level `0` has
/// `dims` texels: `max(dims >> level, 1)`. Each axis halves at every level,
/// rounding down, and stops at one texel.
///
/// Every component of `dims` must be positive, and `level` must be less than
/// `32`. Levels past the last level of a full chain, as
/// [`mip_count_1d`] counts it, give one texel on every axis.
///
/// @family mip_level_dims
/// @variant type=u32
@must_use public fn mip_level_dims_1d(dims: u32, level: u32) -> u32 {
    return max(dims >> u32(level), 1u);
}

/// Returns the number of mip levels in a full chain for a texture whose level
/// `0` has `dims` texels: one more than the base-2 logarithm of its largest
/// axis, rounded down. The last level has one texel on every axis.
///
/// For example, sizes of `1`, `5` and 2^31 give `1`, `3` and `32` levels.
/// Every component of `dims` must be positive.
///
/// @family mip_count
/// @variant type=u32
@must_use public fn mip_count_1d(dims: u32) -> u32 {
    let largest = dims;

    return 32u - countLeadingZeros(largest);
}

/// Returns the continuous texel coordinate of `uv` in a texture of `dims`
/// texels: `uv * dims`. Texel `i` covers the coordinates from `i` to `i + 1`.
///
/// `dims` is converted to `f32` first, which is exact up to 2^24.
///
/// @family uv_to_texel
/// @variant type=vec2f
@must_use public fn uv_to_texel_2d(uv: vec2f, dims: vec2u) -> vec2f {
    return uv * vec2f(dims);
}

/// Returns the UV of the continuous texel coordinate `texel` in a texture of
/// `dims` texels: `texel / dims`. This reverses [`uv_to_texel_2d`].
///
/// Every component of `dims` must be positive. It is converted to `f32` first,
/// which is exact up to 2^24.
///
/// @family texel_to_uv
/// @variant type=vec2f
@must_use public fn texel_to_uv_2d(texel: vec2f, dims: vec2u) -> vec2f {
    return texel / vec2f(dims);
}

/// Returns the UV of the centre of the texel at `index` in a texture of `dims`
/// texels: `(index + 0.5) / dims`. Sampling there with linear filtering
/// returns that texel's value alone.
///
/// Every component of `dims` must be positive. An `index` at or beyond `dims`
/// gives the UV of that texel's centre outside the texture, above `1`. For
/// indices below `dims`, with up to 2^20 texels on each axis,
/// [`nearest_texel_2d`] maps the result back to `index`.
///
/// @family texel_centre_uv
/// @variant type=vec2f
@must_use public fn texel_centre_uv_2d(index: vec2u, dims: vec2u) -> vec2f {
    return (vec2f(index) + 0.5) / vec2f(dims);
}

/// Returns the index of the texel that contains `uv` in a texture of `dims`
/// texels, the texel that nearest filtering reads: `floor(uv * dims)`.
///
/// A UV outside the range `0` to `1` gives an index outside the texture, which
/// can be negative. Pass it to
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
/// [`mirror_index`](nibe_gpu::memory::stride::mirror_index) or
/// [`clamp_index`](nibe_gpu::memory::stride::clamp_index) in
/// `nibe_gpu::memory::stride` to apply an address mode.
///
/// `uv * dims` must be at least -2^31 and less than 2^31 in every component.
/// It is rounded to `f32`, so a UV within rounding of the edge between two
/// texels may give either of them.
///
/// @family nearest_texel
/// @variant type=vec2f
@must_use public fn nearest_texel_2d(uv: vec2f, dims: vec2u) -> vec2i {
    return vec2i(floor(uv * vec2f(dims)));
}

/// Returns `uv` wrapped into the range from `0` to `1`, excluding `1`, like a
/// sampler's repeat address mode. Each whole step outside the texture lands on
/// the opposite side: `1.25` and `-0.75` both give `0.25`.
///
/// The result keeps the fraction of `uv` to within rounding of `f32`, so its
/// precision falls as `uv` grows: beyond 2^23 every `f32` is a whole number and
/// gives `0`. A `uv` just below a whole number can give the largest `f32`
/// below `1`, `0.99999994`.
///
/// With up to 2^20 texels on each axis, [`nearest_texel_2d`] of the
/// result is inside the texture when multiplication rounds to nearest. WGSL
/// also allows rounding up, which can give `dims` for a size that isn't a power
/// of two. For an index that is always inside, apply
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index) from
/// `nibe_gpu::memory::stride` to the integer texel from
/// `nearest_texel_2d` instead.
///
/// @family repeat_uv
/// @variant type=vec2f
@must_use public fn repeat_uv_2d(uv: vec2f) -> vec2f {
    // The subtraction can round up to exactly one for a small negative `uv`;
    // keep the result below one so that it stays inside the texture.
    return min(uv - floor(uv), vec2f(below_one));
}

/// Returns `uv` mirrored back and forth into the range from `0` to `1`,
/// excluding `1`, like a sampler's mirror-repeat address mode. The texture
/// repeats every two units with every other copy flipped: `1.25` gives `0.75`,
/// `-0.25` gives `0.25`, and `2.25` gives `0.25`.
///
/// An odd whole number, where the result would be `1`, gives the largest `f32`
/// below `1`, `0.99999994`. The precision of the result falls as `uv` grows,
/// and its nearest texel stays inside the texture under the same conditions,
/// as for [`repeat_uv_2d`].
///
/// A UV exactly on the edge between two texels in a flipped copy maps to the
/// edge between their mirror images. [`nearest_texel_2d`] of the
/// result then picks the texel after that edge, one more than integer
/// mirror-repeat addressing picks: with `dims` of `4`, `1.25` gives texel `3`,
/// but [`mirror_index`](nibe_gpu::memory::stride::mirror_index) of texel `5`
/// gives `2`. For exact nearest addressing,
/// apply `mirror_index` from `nibe_gpu::memory::stride` to the integer texel
/// from `nearest_texel_2d` instead.
///
/// @family mirror_repeat_uv
/// @variant type=vec2f
@must_use public fn mirror_repeat_uv_2d(uv: vec2f) -> vec2f {
    // Position within one forward-and-back period, from zero to two.
    let period = uv - 2.0 * floor(uv * 0.5);

    // The second half of the period runs backwards. Keep the result below one
    // so that it stays inside the texture.
    let folded = select(period, 2.0 - period, period > vec2f(1.0));
    return min(folded, vec2f(below_one));
}

/// Returns `uv` limited to the centres of the edge texels of a texture with
/// `dims` texels, like a sampler's clamp-to-edge address mode. On each axis the
/// result runs from `0.5 / dims` to `1 - 0.5 / dims`. Linear filtering at a
/// clamped result reads only the edge texel, as a clamp-to-edge sampler does
/// outside the texture. An axis of one texel always gives `0.5`.
///
/// Every component of `dims` must be positive. With up to 2^20 texels on each
/// axis, [`nearest_texel_2d`] of the result is inside the texture.
///
/// @family clamp_to_edge_uv
/// @variant type=vec2f
@must_use public fn clamp_to_edge_uv_2d(uv: vec2f, dims: vec2u) -> vec2f {
    let half_texel = 0.5 / vec2f(dims);
    return clamp(uv, half_texel, 1.0 - half_texel);
}

/// Returns the size of mip level `level` of a texture whose level `0` has
/// `dims` texels: `max(dims >> level, 1)`. Each axis halves at every level,
/// rounding down, and stops at one texel.
///
/// Every component of `dims` must be positive, and `level` must be less than
/// `32`. Levels past the last level of a full chain, as
/// [`mip_count_2d`] counts it, give one texel on every axis.
///
/// @family mip_level_dims
/// @variant type=vec2u
@must_use public fn mip_level_dims_2d(dims: vec2u, level: u32) -> vec2u {
    return max(dims >> vec2u(level), vec2u(1u));
}

/// Returns the number of mip levels in a full chain for a texture whose level
/// `0` has `dims` texels: one more than the base-2 logarithm of its largest
/// axis, rounded down. The last level has one texel on every axis.
///
/// For example, sizes of `1`, `5` and 2^31 give `1`, `3` and `32` levels.
/// Every component of `dims` must be positive.
///
/// @family mip_count
/// @variant type=vec2u
@must_use public fn mip_count_2d(dims: vec2u) -> u32 {
    let largest = max(dims.x, dims.y);

    return 32u - countLeadingZeros(largest);
}

/// Returns the continuous texel coordinate of `uv` in a texture of `dims`
/// texels: `uv * dims`. Texel `i` covers the coordinates from `i` to `i + 1`.
///
/// `dims` is converted to `f32` first, which is exact up to 2^24.
///
/// @family uv_to_texel
/// @variant type=vec3f
@must_use public fn uv_to_texel_3d(uv: vec3f, dims: vec3u) -> vec3f {
    return uv * vec3f(dims);
}

/// Returns the UV of the continuous texel coordinate `texel` in a texture of
/// `dims` texels: `texel / dims`. This reverses [`uv_to_texel_3d`].
///
/// Every component of `dims` must be positive. It is converted to `f32` first,
/// which is exact up to 2^24.
///
/// @family texel_to_uv
/// @variant type=vec3f
@must_use public fn texel_to_uv_3d(texel: vec3f, dims: vec3u) -> vec3f {
    return texel / vec3f(dims);
}

/// Returns the UV of the centre of the texel at `index` in a texture of `dims`
/// texels: `(index + 0.5) / dims`. Sampling there with linear filtering
/// returns that texel's value alone.
///
/// Every component of `dims` must be positive. An `index` at or beyond `dims`
/// gives the UV of that texel's centre outside the texture, above `1`. For
/// indices below `dims`, with up to 2^20 texels on each axis,
/// [`nearest_texel_3d`] maps the result back to `index`.
///
/// @family texel_centre_uv
/// @variant type=vec3f
@must_use public fn texel_centre_uv_3d(index: vec3u, dims: vec3u) -> vec3f {
    return (vec3f(index) + 0.5) / vec3f(dims);
}

/// Returns the index of the texel that contains `uv` in a texture of `dims`
/// texels, the texel that nearest filtering reads: `floor(uv * dims)`.
///
/// A UV outside the range `0` to `1` gives an index outside the texture, which
/// can be negative. Pass it to
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index),
/// [`mirror_index`](nibe_gpu::memory::stride::mirror_index) or
/// [`clamp_index`](nibe_gpu::memory::stride::clamp_index) in
/// `nibe_gpu::memory::stride` to apply an address mode.
///
/// `uv * dims` must be at least -2^31 and less than 2^31 in every component.
/// It is rounded to `f32`, so a UV within rounding of the edge between two
/// texels may give either of them.
///
/// @family nearest_texel
/// @variant type=vec3f
@must_use public fn nearest_texel_3d(uv: vec3f, dims: vec3u) -> vec3i {
    return vec3i(floor(uv * vec3f(dims)));
}

/// Returns `uv` wrapped into the range from `0` to `1`, excluding `1`, like a
/// sampler's repeat address mode. Each whole step outside the texture lands on
/// the opposite side: `1.25` and `-0.75` both give `0.25`.
///
/// The result keeps the fraction of `uv` to within rounding of `f32`, so its
/// precision falls as `uv` grows: beyond 2^23 every `f32` is a whole number and
/// gives `0`. A `uv` just below a whole number can give the largest `f32`
/// below `1`, `0.99999994`.
///
/// With up to 2^20 texels on each axis, [`nearest_texel_3d`] of the
/// result is inside the texture when multiplication rounds to nearest. WGSL
/// also allows rounding up, which can give `dims` for a size that isn't a power
/// of two. For an index that is always inside, apply
/// [`wrap_index`](nibe_gpu::memory::stride::wrap_index) from
/// `nibe_gpu::memory::stride` to the integer texel from
/// `nearest_texel_3d` instead.
///
/// @family repeat_uv
/// @variant type=vec3f
@must_use public fn repeat_uv_3d(uv: vec3f) -> vec3f {
    // The subtraction can round up to exactly one for a small negative `uv`;
    // keep the result below one so that it stays inside the texture.
    return min(uv - floor(uv), vec3f(below_one));
}

/// Returns `uv` mirrored back and forth into the range from `0` to `1`,
/// excluding `1`, like a sampler's mirror-repeat address mode. The texture
/// repeats every two units with every other copy flipped: `1.25` gives `0.75`,
/// `-0.25` gives `0.25`, and `2.25` gives `0.25`.
///
/// An odd whole number, where the result would be `1`, gives the largest `f32`
/// below `1`, `0.99999994`. The precision of the result falls as `uv` grows,
/// and its nearest texel stays inside the texture under the same conditions,
/// as for [`repeat_uv_3d`].
///
/// A UV exactly on the edge between two texels in a flipped copy maps to the
/// edge between their mirror images. [`nearest_texel_3d`] of the
/// result then picks the texel after that edge, one more than integer
/// mirror-repeat addressing picks: with `dims` of `4`, `1.25` gives texel `3`,
/// but [`mirror_index`](nibe_gpu::memory::stride::mirror_index) of texel `5`
/// gives `2`. For exact nearest addressing,
/// apply `mirror_index` from `nibe_gpu::memory::stride` to the integer texel
/// from `nearest_texel_3d` instead.
///
/// @family mirror_repeat_uv
/// @variant type=vec3f
@must_use public fn mirror_repeat_uv_3d(uv: vec3f) -> vec3f {
    // Position within one forward-and-back period, from zero to two.
    let period = uv - 2.0 * floor(uv * 0.5);

    // The second half of the period runs backwards. Keep the result below one
    // so that it stays inside the texture.
    let folded = select(period, 2.0 - period, period > vec3f(1.0));
    return min(folded, vec3f(below_one));
}

/// Returns `uv` limited to the centres of the edge texels of a texture with
/// `dims` texels, like a sampler's clamp-to-edge address mode. On each axis the
/// result runs from `0.5 / dims` to `1 - 0.5 / dims`. Linear filtering at a
/// clamped result reads only the edge texel, as a clamp-to-edge sampler does
/// outside the texture. An axis of one texel always gives `0.5`.
///
/// Every component of `dims` must be positive. With up to 2^20 texels on each
/// axis, [`nearest_texel_3d`] of the result is inside the texture.
///
/// @family clamp_to_edge_uv
/// @variant type=vec3f
@must_use public fn clamp_to_edge_uv_3d(uv: vec3f, dims: vec3u) -> vec3f {
    let half_texel = 0.5 / vec3f(dims);
    return clamp(uv, half_texel, 1.0 - half_texel);
}

/// Returns the size of mip level `level` of a texture whose level `0` has
/// `dims` texels: `max(dims >> level, 1)`. Each axis halves at every level,
/// rounding down, and stops at one texel.
///
/// Every component of `dims` must be positive, and `level` must be less than
/// `32`. Levels past the last level of a full chain, as
/// [`mip_count_3d`] counts it, give one texel on every axis.
///
/// @family mip_level_dims
/// @variant type=vec3u
@must_use public fn mip_level_dims_3d(dims: vec3u, level: u32) -> vec3u {
    return max(dims >> vec3u(level), vec3u(1u));
}

/// Returns the number of mip levels in a full chain for a texture whose level
/// `0` has `dims` texels: one more than the base-2 logarithm of its largest
/// axis, rounded down. The last level has one texel on every axis.
///
/// For example, sizes of `1`, `5` and 2^31 give `1`, `3` and `32` levels.
/// Every component of `dims` must be positive.
///
/// @family mip_count
/// @variant type=vec3u
@must_use public fn mip_count_3d(dims: vec3u) -> u32 {
    let largest = max(max(dims.x, dims.y), dims.z);

    return 32u - countLeadingZeros(largest);
}
