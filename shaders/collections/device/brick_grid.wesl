// Generated from src/shaders/collections/device/brick_grid.wesl.j2. Do not edit.
//! Store a sparse 3D scalar field as dense 4 × 4 × 4 bricks. Only bricks
//! touched by input points need voxel storage. A dense directory maps each
//! brick coordinate to its pool ID in constant time. Its cost is four bytes
//! per possible brick, including empty bricks, plus eight bytes for counters.
//!
//! ### Storage
//!
//! Supply two disjoint read-write storage arrays. Both have 4-byte alignment
//! and stride under the [WGSL layout rules](https://www.w3.org/TR/WGSL/#memory-layouts).
//! All offsets and lengths count words. Both exclusive ends must fit in `u32`
//! and the respective buffers. Pointer calls require `unrestricted_pointer_parameters`.
//!
//! - `state` holds atomic unsigned words starting at `grid.offset`. The first
//!   two count allocated and refused **distinct bricks**, respectively.
//!   Next comes one word per brick in x-fastest order, then y, then z.
//!   Each holds an ID below `capacity`, [`brick_empty`] or [`brick_refused`].
//! - `voxels` holds `64 * capacity` unsigned words starting at `grid.base`.
//!   Each word stores the bits of one `f32`. Brick IDs index consecutive
//!   blocks of 64 words in the same axis order as the directory.
//!
//! The pointer functions use read-write storage in compute shaders. Even
//! lookup, load and sampling require a read-write binding for the atomic
//! directory. The two address helpers work in any shader stage.
//!
//! ### Dispatch order
//!
//! Use separate compute dispatches for each step, with the same descriptor
//! and storage. Calls are invocation-local. Keep the regions exclusive to
//! these operations until the last reader finishes.
//!
//! 1. Reset every state word. Old pool contents are unreachable.
//! 2. Allocate once per point, in any order across workgroups. Only the
//!    first claim per brick takes an ID and fills the brick. The counter's
//!    weak exchanges must eventually succeed without contention. No caller
//!    waits for another workgroup or reads voxel data in this phase.
//! 3. Inspect the counts with `atomicLoad`. If any bricks were refused,
//!    use the partial field or reset and rebuild with more capacity.
//!    Optionally write voxels by index, with one writer per voxel.
//! 4. Read the field. Finish all reads before resetting for another build.
//!    Atomic directory updates alone do not publish voxel writes.
//!
//! Each section below belongs in a separate dispatch. Recreate the same
//! `grid` value in each shader.
//!
//! ```wesl
//! // One invocation in the reset dispatch for a 3 × 2 × 1 directory.
//! let grid = RawDeviceBrickGrid(vec3u(3, 2, 1), 0u, 0u, 4u);
//! for (var i = 0u; i < 8u; i++) {
//!     brick_grid_reset_word(&state, grid, i);
//! }
//! // Allocation dispatch, once per point.
//! brick_grid_allocate(&state, &voxels, grid, point, 0.0);
//! // Write dispatch, once per distinct voxel.
//! let word = brick_grid_lookup(&state, grid, point);
//! if word != brick_empty {
//!     voxels[word] = bitcast<u32>(value);
//! }
//! // Sampling dispatch.
//! let density = brick_grid_sample(&state, &voxels, grid, position, 0.0);
//! ```

import nibe_gpu::collections::device::id_counter::{
    RawDeviceIdCounter,
    id_counter_none,
    id_counter_take
};
import nibe_gpu::memory::index::flatten_3d;
import nibe_gpu::math::interpolation::trilinear_f32;

/// Layout of a brick grid with its first voxel at the origin.
public struct RawDeviceBrickGrid {
    /// Positive brick counts along each axis. Each must be at most 2^29
    /// and their product plus two must fit in `u32`.
    dims: vec3u,

    /// First counter word in `state`.
    offset: u32,

    /// First pool word in `voxels`.
    base: u32,

    /// Maximum number of allocated bricks. Zero is allowed.
    capacity: u32,
}

/// An untouched directory entry or a missing word index.
public const brick_empty: u32 = 0xffffffffu;

/// A claimed directory entry that has no ID yet or ran out of capacity.
public const brick_refused: u32 = 0xfffffffeu;

/// Returns the absolute directory word for voxel `p`, or [`brick_empty`]
/// outside the grid. Each axis runs from zero through `4 * dims - 1`.
@must_use public fn brick_grid_entry(grid: RawDeviceBrickGrid, p: vec3i) -> u32 {
    let brick = vec3u(p) >> vec3u(2u);
    if any(brick >= grid.dims) {
        return brick_empty;
    }
    return grid.offset + 2u + flatten_3d(brick, grid.dims);
}

/// Returns the absolute pool word for voxel `p` in its brick with ID `id`.
/// Returns [`brick_empty`] for any ID outside the pool, including both
/// directory sentinels. Only the low two bits of each coordinate are used.
@must_use public fn brick_grid_word(grid: RawDeviceBrickGrid, id: u32, p: vec3i) -> u32 {
    if id >= grid.capacity {
        return brick_empty;
    }
    return grid.base + 64u * id + flatten_3d(vec3u(p) & vec3u(3u), vec3u(4u));
}

/// Initializes one relative state word. Call once per index from zero
/// through the product of `grid.dims` plus one in the reset dispatch.
public fn brick_grid_reset_word(
    state: ptr<storage, array<atomic<u32>>, read_write>,
    grid: RawDeviceBrickGrid,
    i: u32,
) {
    atomicStore(&(*state)[grid.offset + i], select(brick_empty, 0u, i < 2u));
}

/// Requests the brick containing voxel `p` in the allocation dispatch.
/// Ignores points outside the grid. Pass the same `fill` for all calls.
/// Each new brick starts with all 64 voxels set to `fill`.
///
/// When capacity runs out, which bricks get IDs is unspecified. Each
/// refused brick increments `state[grid.offset + 1]` once and stays
/// missing until reset. Both counts are bounded by the directory length.
public fn brick_grid_allocate(
    state: ptr<storage, array<atomic<u32>>, read_write>,
    voxels: ptr<storage, array<u32>, read_write>,
    grid: RawDeviceBrickGrid,
    p: vec3i,
    fill: f32,
) {
    let entry = brick_grid_entry(grid, p);
    if entry == brick_empty {
        return;
    }
    // IDs are smaller than both sentinels, so later claims preserve them.
    if atomicMin(&(*state)[entry], brick_refused) != brick_empty {
        return;
    }
    let counter = RawDeviceIdCounter(grid.offset, grid.offset + 1u, grid.capacity);
    let id = id_counter_take(state, counter, 1u);
    if id == id_counter_none {
        return;
    }
    let start = brick_grid_word(grid, id, vec3i(0));
    for(var i = 0u; i < 64u; i++) {
        (*voxels)[start + i] = bitcast<u32>(fill);
    }
    atomicStore(&(*state)[entry], id);
}

/// Returns the absolute pool word for voxel `p` after allocation, or
/// [`brick_empty`] for absent, refused or out-of-grid voxels.
@must_use
public fn brick_grid_lookup(
    state: ptr<storage, array<atomic<u32>>, read_write>,
    grid: RawDeviceBrickGrid,
    p: vec3i,
) -> u32 {
    let entry = brick_grid_entry(grid, p);
    if entry == brick_empty {
        return brick_empty;
    }
    return brick_grid_word(grid, atomicLoad(&(*state)[entry]), p);
}

/// Reads voxel `p` after writes finish. Returns `background` for absent,
/// refused or out-of-grid voxels.
@must_use
public fn brick_grid_load(
    state: ptr<storage, array<atomic<u32>>, read_write>,
    voxels: ptr<storage, array<u32>, read_write>,
    grid: RawDeviceBrickGrid,
    p: vec3i,
    background: f32,
) -> f32 {
    let word = brick_grid_lookup(state, grid, p);
    if word == brick_empty {
        return background;
    }
    return bitcast<f32>((*voxels)[word]);
}

/// Samples the finished field with voxel centers at integer coordinates.
/// Each missing corner contributes `background` with its usual weight.
/// Requires each component of `position` in [-2^31, 2^31).
/// Rounding follows [`trilinear_f32`](nibe_gpu::math::interpolation::trilinear_f32),
/// including possible loss of small corner values near large ones.
@must_use
public fn brick_grid_sample(
    state: ptr<storage, array<atomic<u32>>, read_write>,
    voxels: ptr<storage, array<u32>, read_write>,
    grid: RawDeviceBrickGrid,
    position: vec3f,
    background: f32,
) -> f32 {
    // On DX12, DXC can make `fract(position)` return `0.75` instead of `0.25`
    // for a constant such as `-0.75`. Subtracting the floor avoids this.
    let corner = floor(position);
    let p = vec3i(corner);
    return trilinear_f32(
            brick_grid_load(state, voxels, grid, p + vec3i(0, 0, 0), background),
            brick_grid_load(state, voxels, grid, p + vec3i(1, 0, 0), background),
            brick_grid_load(state, voxels, grid, p + vec3i(0, 1, 0), background),
            brick_grid_load(state, voxels, grid, p + vec3i(1, 1, 0), background),
            brick_grid_load(state, voxels, grid, p + vec3i(0, 0, 1), background),
            brick_grid_load(state, voxels, grid, p + vec3i(1, 0, 1), background),
            brick_grid_load(state, voxels, grid, p + vec3i(0, 1, 1), background),
            brick_grid_load(state, voxels, grid, p + vec3i(1, 1, 1), background),
            position - corner,
        );
}
