// Generated from src/shaders/collectives/exchange.wesl.j2. Do not edit.
//! [Move a tile of scalars](../tutorial/exchange.md) between storage,
//! blocked lane vectors and striped lane vectors. A vector has one
//! component per item. For three lanes with two items each, blocked
//! order gives `(0,1), (2,3), (4,5)` and striped order gives
//! `(0,3), (1,4), (2,5)`. The storage array always contains scalars.
//!
//! Use `unrestricted_pointer_parameters`. For a partial tile give every
//! lane the same start and live count. Exchange the padding along with
//! the items. Store with the original count in the new layout.
//! The loads and stores contain no barriers. The exchanges are
//! workgroup collectives and synchronize only workgroup memory.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::arena::allocation_ok;
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec2f as raw_bs_vec2f,
    striped_to_blocked_vec2f as raw_sb_vec2f
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec2i as raw_bs_vec2i,
    striped_to_blocked_vec2i as raw_sb_vec2i
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec2u as raw_bs_vec2u,
    striped_to_blocked_vec2u as raw_sb_vec2u
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec3f as raw_bs_vec3f,
    striped_to_blocked_vec3f as raw_sb_vec3f
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec3i as raw_bs_vec3i,
    striped_to_blocked_vec3i as raw_sb_vec3i
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec3u as raw_bs_vec3u,
    striped_to_blocked_vec3u as raw_sb_vec3u
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec4f as raw_bs_vec4f,
    striped_to_blocked_vec4f as raw_sb_vec4f
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec4i as raw_bs_vec4i,
    striped_to_blocked_vec4i as raw_sb_vec4i
};

import nibe_gpu::collectives::raw::exchange::{
    blocked_to_striped_vec4u as raw_bs_vec4u,
    striped_to_blocked_vec4u as raw_sb_vec4u
};

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec2f
public fn load_blocked_vec2f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec2f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2f(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec2f
public fn store_blocked_vec2f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec2f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec2f
public fn blocked_to_striped_vec2f(items: vec2f, ctx: WorkgroupContext) -> vec2f {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2f();
    }
    let result = raw_bs_vec2f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec2i
public fn load_blocked_vec2i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec2i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2i(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec2i
public fn store_blocked_vec2i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec2i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec2i
public fn blocked_to_striped_vec2i(items: vec2i, ctx: WorkgroupContext) -> vec2i {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2i();
    }
    let result = raw_bs_vec2i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec2u
public fn load_blocked_vec2u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec2u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2u(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 2u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec2u
public fn store_blocked_vec2u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec2u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index * 2u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec2u
public fn blocked_to_striped_vec2u(items: vec2u, ctx: WorkgroupContext) -> vec2u {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2u();
    }
    let result = raw_bs_vec2u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec3f
public fn load_blocked_vec3f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec3f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3f(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec3f
public fn store_blocked_vec3f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec3f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec3f
public fn blocked_to_striped_vec3f(items: vec3f, ctx: WorkgroupContext) -> vec3f {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3f();
    }
    let result = raw_bs_vec3f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec3i
public fn load_blocked_vec3i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec3i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3i(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec3i
public fn store_blocked_vec3i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec3i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec3i
public fn blocked_to_striped_vec3i(items: vec3i, ctx: WorkgroupContext) -> vec3i {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3i();
    }
    let result = raw_bs_vec3i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec3u
public fn load_blocked_vec3u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec3u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3u(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 3u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec3u
public fn store_blocked_vec3u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec3u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index * 3u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec3u
public fn blocked_to_striped_vec3u(items: vec3u, ctx: WorkgroupContext) -> vec3u {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3u();
    }
    let result = raw_bs_vec3u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec4f
public fn load_blocked_vec4f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec4f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4f(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec4f
public fn store_blocked_vec4f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec4f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec4f
public fn blocked_to_striped_vec4f(items: vec4f, ctx: WorkgroupContext) -> vec4f {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4f();
    }
    let result = raw_bs_vec4f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec4i
public fn load_blocked_vec4i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec4i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4i(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec4i
public fn store_blocked_vec4i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec4i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec4i
public fn blocked_to_striped_vec4i(items: vec4i, ctx: WorkgroupContext) -> vec4i {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4i();
    }
    let result = raw_bs_vec4i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's blocked items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_blocked
/// @variant type=vec4u
public fn load_blocked_vec4u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec4u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4u(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's blocked items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index * 4u + k`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_blocked
/// @variant type=vec4u
public fn store_blocked_vec4u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec4u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index * 4u + k;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes blocked lane vectors to striped order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family blocked_to_striped
/// @variant type=vec4u
public fn blocked_to_striped_vec4u(items: vec4u, ctx: WorkgroupContext) -> vec4u {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4u();
    }
    let result = raw_bs_vec4u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec2f
public fn load_striped_vec2f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec2f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2f(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec2f
public fn store_striped_vec2f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec2f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec2f
public fn striped_to_blocked_vec2f(items: vec2f, ctx: WorkgroupContext) -> vec2f {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2f();
    }
    let result = raw_sb_vec2f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec2i
public fn load_striped_vec2i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec2i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2i(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec2i
public fn store_striped_vec2i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec2i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec2i
public fn striped_to_blocked_vec2i(items: vec2i, ctx: WorkgroupContext) -> vec2i {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2i();
    }
    let result = raw_sb_vec2i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec2u
public fn load_striped_vec2u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec2u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec2u(padding);
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec2u
public fn store_striped_vec2u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec2u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 2u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec2u
public fn striped_to_blocked_vec2u(items: vec2u, ctx: WorkgroupContext) -> vec2u {
    let region = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec2u();
    }
    let result = raw_sb_vec2u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec3f
public fn load_striped_vec3f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec3f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3f(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec3f
public fn store_striped_vec3f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec3f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec3f
public fn striped_to_blocked_vec3f(items: vec3f, ctx: WorkgroupContext) -> vec3f {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3f();
    }
    let result = raw_sb_vec3f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec3i
public fn load_striped_vec3i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec3i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3i(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec3i
public fn store_striped_vec3i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec3i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec3i
public fn striped_to_blocked_vec3i(items: vec3i, ctx: WorkgroupContext) -> vec3i {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3i();
    }
    let result = raw_sb_vec3i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec3u
public fn load_striped_vec3u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec3u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec3u(padding);
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec3u
public fn store_striped_vec3u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec3u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 3u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `3 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec3u
public fn striped_to_blocked_vec3u(items: vec3u, ctx: WorkgroupContext) -> vec3u {
    let region = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec3u();
    }
    let result = raw_sb_vec3u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec4f
public fn load_striped_vec4f(
    input: ptr<storage, array<f32>, read>,
    first: u32,
    count: u32,
    padding: f32,
    ctx: WorkgroupContext,
) -> vec4f {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4f(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec4f
public fn store_striped_vec4f(
    output: ptr<storage, array<f32>, read_write>,
    first: u32,
    count: u32,
    items: vec4f,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec4f
public fn striped_to_blocked_vec4f(items: vec4f, ctx: WorkgroupContext) -> vec4f {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4f();
    }
    let result = raw_sb_vec4f(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec4i
public fn load_striped_vec4i(
    input: ptr<storage, array<i32>, read>,
    first: u32,
    count: u32,
    padding: i32,
    ctx: WorkgroupContext,
) -> vec4i {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4i(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec4i
public fn store_striped_vec4i(
    output: ptr<storage, array<i32>, read_write>,
    first: u32,
    count: u32,
    items: vec4i,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec4i
public fn striped_to_blocked_vec4i(items: vec4i, ctx: WorkgroupContext) -> vec4i {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4i();
    }
    let result = raw_sb_vec4i(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Loads this lane's striped items from scalar storage.
/// Missing items receive `padding`. The load clamps `count` to the
/// available elements starting at `first` and the tile width.
///
/// Component `k` reads `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Keep the input
/// immutable through the load. No scratch or synchronization is needed.
/// @family load_striped
/// @variant type=vec4u
public fn load_striped_vec4u(
    input: ptr<storage, array<u32>, read>,
    first: u32,
    count: u32,
    padding: u32,
    ctx: WorkgroupContext,
) -> vec4u {
    require_workgroup_config();
    let size = arrayLength(input);
    let n = min(count, size - min(first, size));
    var result = vec4u(padding);
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            result[k] = (*input)[first + j];
        }
    }
    return result;
}

/// Stores this lane's striped items in scalar storage. The store
/// skips positions outside `count` or past the binding, including when
/// `first` exceeds the array length.
///
/// Component `k` writes `first + ctx.index + k * WORKGROUP_SIZE`.
///
/// Compute only. Invocation-local with unchanged context. Give all lanes
/// the same tile bounds and keep concurrent tiles disjoint. Uses no
/// scratch or barriers. Synchronize before reading the new values.
/// @family store_striped
/// @variant type=vec4u
public fn store_striped_vec4u(
    output: ptr<storage, array<u32>, read_write>,
    first: u32,
    count: u32,
    items: vec4u,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let size = arrayLength(output);
    let n = min(count, size - min(first, size));
    for(var k = 0u; k < 4u; k++) {
        let j = ctx.index + k * WORKGROUP_SIZE;
        if j < n {
            (*output)[first + j] = items[k];
        }
    }
}

/// Changes striped lane vectors to blocked order. Preserves the logical
/// sequence, including any padding. See the module example for both layouts.
///
/// Compute only. Every lane calls uniformly with unchanged context.
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// Releases the temporary region before returning. On failure records
/// the shortfall and returns zero. Discard results on exhaustion.
/// @family striped_to_blocked
/// @variant type=vec4u
public fn striped_to_blocked_vec4u(items: vec4u, ctx: WorkgroupContext) -> vec4u {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return vec4u();
    }
    let result = raw_sb_vec4u(&scratch, region, items, ctx);
    _ = scratch_release(region, ctx);
    return result;
}
