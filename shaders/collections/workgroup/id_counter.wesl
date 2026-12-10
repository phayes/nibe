// Generated from src/shaders/collections/workgroup/id_counter.wesl.j2. Do not edit.
//! Allocate unique IDs within one workgroup from a counter in the shared
//! workgroup scratch memory of `workgroup::scratch`. Create a counter, take IDs from any invocation, then
//! destroy it. You pass only the counter's handle.
//!
//! The counter's words live at the pool end of `atomic_scratch` (see
//! `workgroup::scratch`), so counters may be destroyed in any order
//! and stay live across other collectives. The handles are `ScratchIdCounter`
//! and `ScratchIdCounterSet_*`, which record the counters' allocation. To place
//! a counter in your own array, use
//! `nibe_gpu::collections::workgroup::raw::id_counter`, which also declares
//! the grant types and `id_counter_none`, and explains the rules that apply
//! here.
//!
//! A counter uses two atomic words, and a set of `n` counters `3 * n`, each
//! rounded up to whole blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words.
//! Check `id_counter_ok` or `id_counter_set_ok_*` before using one: creation
//! fails when the buffer lacks room, and records the shortfall that
//! `atomic_scratch_max_missing` reports.
//!
//! Separate writes of the data you associate with IDs from reads with
//! `workgroupBarrier()`, which every invocation reaches. Read a counter's
//! words with `id_counter_next` and `id_counter_refused` after such a barrier.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in the scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounter,
    IdCounterGrant,
    id_counter_take as raw_take,
    id_counter_take_batch as raw_take_batch,
    id_counter_take_up_to as raw_take_up_to
};

import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec2u,
    IdCounterSet_vec2u,
    id_counter_set_take_batch_vec2u as raw_set_take_batch_vec2u,
    id_counter_set_take_up_to_batch_vec2u as raw_set_take_up_to_batch_vec2u,
    id_counter_set_take_up_to_vec2u as raw_set_take_up_to_vec2u,
    id_counter_set_take_vec2u as raw_set_take_vec2u
};

import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec3u,
    IdCounterSet_vec3u,
    id_counter_set_take_batch_vec3u as raw_set_take_batch_vec3u,
    id_counter_set_take_up_to_batch_vec3u as raw_set_take_up_to_batch_vec3u,
    id_counter_set_take_up_to_vec3u as raw_set_take_up_to_vec3u,
    id_counter_set_take_vec3u as raw_set_take_vec3u
};

import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec4u,
    IdCounterSet_vec4u,
    id_counter_set_take_batch_vec4u as raw_set_take_batch_vec4u,
    id_counter_set_take_up_to_batch_vec4u as raw_set_take_up_to_batch_vec4u,
    id_counter_set_take_up_to_vec4u as raw_set_take_up_to_vec4u,
    id_counter_set_take_vec4u as raw_set_take_vec4u
};

import workgroup::arena::{Allocation, allocation_ok};
import workgroup::context::WorkgroupContext;
import workgroup::scratch::{atomic_scratch, atomic_scratch_pool_acquire, atomic_scratch_release};

/// A counter in `atomic_scratch`. Create one with `id_counter_create`.
public struct ScratchIdCounter {
    /// The `atomic_scratch` words holding the next ID, then the refused count.
    /// A failed allocation for a counter that could not be created.
    region: Allocation,
    /// Number of IDs: every ID handed out is below it.
    capacity: u32,
}

// Returns the raw layer's view of `counter`.
fn words(counter: ScratchIdCounter) -> IdCounter {
    return IdCounter(counter.region.first, counter.region.first + 1u, counter.capacity);
}

/// Creates a counter whose next ID is `start` and whose IDs are all below
/// `capacity`, and returns its handle. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. Requires `start <= capacity` and
/// `capacity <= 0xffffffff`. The result is workgroup-uniform. Check it with
/// `id_counter_ok`; on failure nothing stays allocated and the shortfall is
/// recorded. Uses three workgroup barriers.
public fn id_counter_create(start: u32, capacity: u32, ctx: WorkgroupContext) -> ScratchIdCounter {
    let counter = ScratchIdCounter(atomic_scratch_pool_acquire(2u, ctx), capacity);
    if !id_counter_ok(counter) {
        return counter;
    }
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[words(counter).next_word], start);
        atomicStore(&atomic_scratch[words(counter).refused_word], 0u);
    }
    // Every invocation sees the initial words before taking IDs.
    workgroupBarrier();
    return counter;
}

/// Returns true if `counter` is a counter `id_counter_create` succeeded in creating.
@must_use public fn id_counter_ok(counter: ScratchIdCounter) -> bool {
    return allocation_ok(counter.region);
}

/// Frees the counter `counter` and returns true, or returns false and frees
/// nothing if `atomic_scratch_release` rejects its region. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `counter`,
/// a successful result of `id_counter_create` not yet destroyed, passing the
/// entry point's `ctx` unchanged, after finishing with it. Never pass a failed
/// handle. Uses two workgroup barriers. The result is workgroup-uniform.
public fn id_counter_destroy(counter: ScratchIdCounter, ctx: WorkgroupContext) -> bool {
    return atomic_scratch_release(counter.region, ctx);
}

/// Returns the counter's next ID: the lowest ID not yet handed out. Read it
/// after a barrier that follows every take. Invocation-local.
@must_use public fn id_counter_next(counter: ScratchIdCounter) -> u32 {
    return atomicLoad(&atomic_scratch[words(counter).next_word]);
}

/// Returns how many requested IDs the counter has refused, saturating at
/// `0xffffffff`. Read it after a barrier that follows every take.
/// Invocation-local.
@must_use public fn id_counter_refused(counter: ScratchIdCounter) -> u32 {
    return atomicLoad(&atomic_scratch[words(counter).refused_word]);
}

/// Takes `count` consecutive IDs, all or none, and returns the first or
/// `id_counter_none`; as the raw module's `id_counter_take`. Invocation-local.
public fn id_counter_take(counter: ScratchIdCounter, count: u32) -> u32 {
    return raw_take(&atomic_scratch, words(counter), count);
}

/// Takes as many as `count` consecutive IDs as are left; as the raw module's
/// `id_counter_take_up_to`. Invocation-local.
public fn id_counter_take_up_to(counter: ScratchIdCounter, count: u32) -> IdCounterGrant {
    return raw_take_up_to(&atomic_scratch, words(counter), count);
}

/// Every lane takes `count` IDs in one request for the whole workgroup; as the
/// raw module's `id_counter_take_batch`, including its caller requirements.
/// Workgroup collective; compute stage only.
public fn id_counter_take_batch(
    counter: ScratchIdCounter,
    count: u32,
    ctx: WorkgroupContext,
) -> u32 {
    return raw_take_batch(&atomic_scratch, words(counter), count, ctx);
}

/// 2 counters in `atomic_scratch` that hand out IDs together. Create them
/// with `id_counter_set_create_vec2u`.
/// @family ScratchIdCounterSet
/// @variant type=vec2u
public struct ScratchIdCounterSet_vec2u {
    /// The `atomic_scratch` words holding every counter's next word, then
    /// reserved word, then refused word. A failed allocation for a set that
    /// could not be created.
    region: Allocation,
    /// Each counter's number of IDs: every ID it hands out is below it.
    capacity: vec2u,
}

// Returns the raw layer's view of `counters`.
fn set_words_vec2u(counters: ScratchIdCounterSet_vec2u) -> IdCounterSet_vec2u {
    let next_words = counters.region.first + vec2u(0u, 1u);
    return IdCounterSet_vec2u(next_words, next_words + 2u, next_words + 4u, counters.capacity);
}

/// Creates 2 counters that hand out IDs together, with next IDs `start`
/// and capacities `capacity`, and returns their handle. Workgroup collective;
/// compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. Requires `start <= capacity` in
/// every component. The result is workgroup-uniform. Check it with
/// `id_counter_set_ok_vec2u`; on failure nothing stays allocated and the
/// shortfall is recorded. Uses three workgroup barriers.
/// @family id_counter_set_create
/// @variant type=vec2u
public fn id_counter_set_create_vec2u(
    start: vec2u,
    capacity: vec2u,
    ctx: WorkgroupContext,
) -> ScratchIdCounterSet_vec2u {
    let counters = ScratchIdCounterSet_vec2u(atomic_scratch_pool_acquire(6u, ctx), capacity);
    if !id_counter_set_ok_vec2u(counters) {
        return counters;
    }
    let raw_counters = set_words_vec2u(counters);
    if ctx.index == 0u {
        for(var k = 0u; k < 2u; k++) {
            atomicStore(&atomic_scratch[raw_counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.refused_words[k]], 0u);
        }
    }
    // Every invocation sees the initial words before taking IDs.
    workgroupBarrier();
    return counters;
}

/// Returns true if `counters` is a set `id_counter_set_create_vec2u`
/// succeeded in creating.
/// @family id_counter_set_ok
/// @variant type=vec2u
@must_use public fn id_counter_set_ok_vec2u(counters: ScratchIdCounterSet_vec2u) -> bool {
    return allocation_ok(counters.region);
}

/// Frees the counters `counters` and returns true, or returns false and frees
/// nothing if `atomic_scratch_release` rejects their region. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec2u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers. The result
/// is workgroup-uniform.
/// @family id_counter_set_destroy
/// @variant type=vec2u
public fn id_counter_set_destroy_vec2u(
    counters: ScratchIdCounterSet_vec2u,
    ctx: WorkgroupContext,
) -> bool {
    return atomic_scratch_release(counters.region, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec2u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec2u
public fn id_counter_set_take_vec2u(
    counters: ScratchIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_vec2u(&atomic_scratch, set_words_vec2u(counters), per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec2u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec2u
public fn id_counter_set_take_up_to_vec2u(
    counters: ScratchIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_up_to_vec2u(&atomic_scratch, set_words_vec2u(counters), per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec2u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec2u
public fn id_counter_set_take_batch_vec2u(
    counters: ScratchIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_batch_vec2u(
            &atomic_scratch,
            set_words_vec2u(counters),
            per_unit,
            units,
            ctx,
        );
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec2u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec2u
public fn id_counter_set_take_up_to_batch_vec2u(
    counters: ScratchIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_up_to_batch_vec2u(
            &atomic_scratch,
            set_words_vec2u(counters),
            per_unit,
            units,
            ctx,
        );
}

/// 3 counters in `atomic_scratch` that hand out IDs together. Create them
/// with `id_counter_set_create_vec3u`.
/// @family ScratchIdCounterSet
/// @variant type=vec3u
public struct ScratchIdCounterSet_vec3u {
    /// The `atomic_scratch` words holding every counter's next word, then
    /// reserved word, then refused word. A failed allocation for a set that
    /// could not be created.
    region: Allocation,
    /// Each counter's number of IDs: every ID it hands out is below it.
    capacity: vec3u,
}

// Returns the raw layer's view of `counters`.
fn set_words_vec3u(counters: ScratchIdCounterSet_vec3u) -> IdCounterSet_vec3u {
    let next_words = counters.region.first + vec3u(0u, 1u, 2u);
    return IdCounterSet_vec3u(next_words, next_words + 3u, next_words + 6u, counters.capacity);
}

/// Creates 3 counters that hand out IDs together, with next IDs `start`
/// and capacities `capacity`, and returns their handle. Workgroup collective;
/// compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. Requires `start <= capacity` in
/// every component. The result is workgroup-uniform. Check it with
/// `id_counter_set_ok_vec3u`; on failure nothing stays allocated and the
/// shortfall is recorded. Uses three workgroup barriers.
/// @family id_counter_set_create
/// @variant type=vec3u
public fn id_counter_set_create_vec3u(
    start: vec3u,
    capacity: vec3u,
    ctx: WorkgroupContext,
) -> ScratchIdCounterSet_vec3u {
    let counters = ScratchIdCounterSet_vec3u(atomic_scratch_pool_acquire(9u, ctx), capacity);
    if !id_counter_set_ok_vec3u(counters) {
        return counters;
    }
    let raw_counters = set_words_vec3u(counters);
    if ctx.index == 0u {
        for(var k = 0u; k < 3u; k++) {
            atomicStore(&atomic_scratch[raw_counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.refused_words[k]], 0u);
        }
    }
    // Every invocation sees the initial words before taking IDs.
    workgroupBarrier();
    return counters;
}

/// Returns true if `counters` is a set `id_counter_set_create_vec3u`
/// succeeded in creating.
/// @family id_counter_set_ok
/// @variant type=vec3u
@must_use public fn id_counter_set_ok_vec3u(counters: ScratchIdCounterSet_vec3u) -> bool {
    return allocation_ok(counters.region);
}

/// Frees the counters `counters` and returns true, or returns false and frees
/// nothing if `atomic_scratch_release` rejects their region. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec3u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers. The result
/// is workgroup-uniform.
/// @family id_counter_set_destroy
/// @variant type=vec3u
public fn id_counter_set_destroy_vec3u(
    counters: ScratchIdCounterSet_vec3u,
    ctx: WorkgroupContext,
) -> bool {
    return atomic_scratch_release(counters.region, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec3u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec3u
public fn id_counter_set_take_vec3u(
    counters: ScratchIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_vec3u(&atomic_scratch, set_words_vec3u(counters), per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec3u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec3u
public fn id_counter_set_take_up_to_vec3u(
    counters: ScratchIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_up_to_vec3u(&atomic_scratch, set_words_vec3u(counters), per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec3u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec3u
public fn id_counter_set_take_batch_vec3u(
    counters: ScratchIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_batch_vec3u(
            &atomic_scratch,
            set_words_vec3u(counters),
            per_unit,
            units,
            ctx,
        );
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec3u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec3u
public fn id_counter_set_take_up_to_batch_vec3u(
    counters: ScratchIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_up_to_batch_vec3u(
            &atomic_scratch,
            set_words_vec3u(counters),
            per_unit,
            units,
            ctx,
        );
}

/// 4 counters in `atomic_scratch` that hand out IDs together. Create them
/// with `id_counter_set_create_vec4u`.
/// @family ScratchIdCounterSet
/// @variant type=vec4u
public struct ScratchIdCounterSet_vec4u {
    /// The `atomic_scratch` words holding every counter's next word, then
    /// reserved word, then refused word. A failed allocation for a set that
    /// could not be created.
    region: Allocation,
    /// Each counter's number of IDs: every ID it hands out is below it.
    capacity: vec4u,
}

// Returns the raw layer's view of `counters`.
fn set_words_vec4u(counters: ScratchIdCounterSet_vec4u) -> IdCounterSet_vec4u {
    let next_words = counters.region.first + vec4u(0u, 1u, 2u, 3u);
    return IdCounterSet_vec4u(next_words, next_words + 4u, next_words + 8u, counters.capacity);
}

/// Creates 4 counters that hand out IDs together, with next IDs `start`
/// and capacities `capacity`, and returns their handle. Workgroup collective;
/// compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. Requires `start <= capacity` in
/// every component. The result is workgroup-uniform. Check it with
/// `id_counter_set_ok_vec4u`; on failure nothing stays allocated and the
/// shortfall is recorded. Uses three workgroup barriers.
/// @family id_counter_set_create
/// @variant type=vec4u
public fn id_counter_set_create_vec4u(
    start: vec4u,
    capacity: vec4u,
    ctx: WorkgroupContext,
) -> ScratchIdCounterSet_vec4u {
    let counters = ScratchIdCounterSet_vec4u(atomic_scratch_pool_acquire(12u, ctx), capacity);
    if !id_counter_set_ok_vec4u(counters) {
        return counters;
    }
    let raw_counters = set_words_vec4u(counters);
    if ctx.index == 0u {
        for(var k = 0u; k < 4u; k++) {
            atomicStore(&atomic_scratch[raw_counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[raw_counters.refused_words[k]], 0u);
        }
    }
    // Every invocation sees the initial words before taking IDs.
    workgroupBarrier();
    return counters;
}

/// Returns true if `counters` is a set `id_counter_set_create_vec4u`
/// succeeded in creating.
/// @family id_counter_set_ok
/// @variant type=vec4u
@must_use public fn id_counter_set_ok_vec4u(counters: ScratchIdCounterSet_vec4u) -> bool {
    return allocation_ok(counters.region);
}

/// Frees the counters `counters` and returns true, or returns false and frees
/// nothing if `atomic_scratch_release` rejects their region. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec4u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers. The result
/// is workgroup-uniform.
/// @family id_counter_set_destroy
/// @variant type=vec4u
public fn id_counter_set_destroy_vec4u(
    counters: ScratchIdCounterSet_vec4u,
    ctx: WorkgroupContext,
) -> bool {
    return atomic_scratch_release(counters.region, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec4u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec4u
public fn id_counter_set_take_vec4u(
    counters: ScratchIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_vec4u(&atomic_scratch, set_words_vec4u(counters), per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec4u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec4u
public fn id_counter_set_take_up_to_vec4u(
    counters: ScratchIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_up_to_vec4u(&atomic_scratch, set_words_vec4u(counters), per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec4u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec4u
public fn id_counter_set_take_batch_vec4u(
    counters: ScratchIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_batch_vec4u(
            &atomic_scratch,
            set_words_vec4u(counters),
            per_unit,
            units,
            ctx,
        );
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec4u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec4u
public fn id_counter_set_take_up_to_batch_vec4u(
    counters: ScratchIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_up_to_batch_vec4u(
            &atomic_scratch,
            set_words_vec4u(counters),
            per_unit,
            units,
            ctx,
        );
}
