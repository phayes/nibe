// Generated from src/shaders/collections/workgroup/id_counter.wesl.j2. Do not edit.
//! Allocate unique IDs within one workgroup from a counter in Nibe's workgroup
//! scratch memory. Create a counter, take IDs from any invocation, then
//! destroy it. You pass only the counter's handle.
//!
//! The counter's words live at the pool end of `atomic_scratch` (see
//! `nibe_gpu::workgroup::scratch`), so counters may be destroyed in any order
//! and stay live across other collectives. To place a counter in your own
//! array, use `nibe_gpu::collections::workgroup::raw::id_counter`, which also
//! declares the handle types `IdCounter` and `IdCounterSet_*`, the grant
//! types, and `id_counter_none`, and explains the rules that apply here.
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
//! **Unstable API:** may change incompatibly in any release. Its layout in Nibe's scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounter,
    IdCounterGrant,
    id_counter_take as raw_take,
    id_counter_take_batch as raw_take_batch,
    id_counter_take_up_to as raw_take_up_to
};

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec2u,
    IdCounterSet_vec2u,
    id_counter_set_take_batch_vec2u as raw_set_take_batch_vec2u,
    id_counter_set_take_up_to_batch_vec2u as raw_set_take_up_to_batch_vec2u,
    id_counter_set_take_up_to_vec2u as raw_set_take_up_to_vec2u,
    id_counter_set_take_vec2u as raw_set_take_vec2u
};

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec3u,
    IdCounterSet_vec3u,
    id_counter_set_take_batch_vec3u as raw_set_take_batch_vec3u,
    id_counter_set_take_up_to_batch_vec3u as raw_set_take_up_to_batch_vec3u,
    id_counter_set_take_up_to_vec3u as raw_set_take_up_to_vec3u,
    id_counter_set_take_vec3u as raw_set_take_vec3u
};

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::id_counter::{
    IdCounterSetGrant_vec4u,
    IdCounterSet_vec4u,
    id_counter_set_take_batch_vec4u as raw_set_take_batch_vec4u,
    id_counter_set_take_up_to_batch_vec4u as raw_set_take_up_to_batch_vec4u,
    id_counter_set_take_up_to_vec4u as raw_set_take_up_to_vec4u,
    id_counter_set_take_vec4u as raw_set_take_vec4u
};

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{
    atomic_scratch,
    atomic_scratch_pool_acquire,
    atomic_scratch_pool_release
};

/// Creates a counter whose next ID is `start` and whose IDs are all below
/// `capacity`, and returns its handle. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. Requires `start <= capacity` and
/// `capacity <= 0xffffffff`. The result is workgroup-uniform. Check it with
/// `id_counter_ok`; on failure nothing stays allocated and the shortfall is
/// recorded. Uses three workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_create(start: u32, capacity: u32, ctx: WorkgroupContext) -> IdCounter {
    let first = atomic_scratch_pool_acquire(2u, ctx);
    if first == ARENA_EXHAUSTED {
        return IdCounter(ARENA_EXHAUSTED, ARENA_EXHAUSTED, capacity);
    }
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[first], start);
        atomicStore(&atomic_scratch[first + 1u], 0u);
    }
    // Every invocation sees the initial words before taking IDs.
    workgroupBarrier();
    return IdCounter(first, first + 1u, capacity);
}

/// Returns true if `counter` is a counter `id_counter_create` succeeded in creating.
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_ok(counter: IdCounter) -> bool {
    return counter.next_word != ARENA_EXHAUSTED;
}

/// Frees the counter `counter`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `counter`,
/// a successful result of `id_counter_create` not yet destroyed, passing the
/// entry point's `ctx` unchanged, after finishing with it. Never pass a failed
/// handle. Uses two workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_destroy(counter: IdCounter, ctx: WorkgroupContext) {
    atomic_scratch_pool_release(counter.next_word, 2u, ctx);
}

/// Returns the counter's next ID: the lowest ID not yet handed out. Read it
/// after a barrier that follows every take. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_next(counter: IdCounter) -> u32 {
    return atomicLoad(&atomic_scratch[counter.next_word]);
}

/// Returns how many requested IDs the counter has refused, saturating at
/// `0xffffffff`. Read it after a barrier that follows every take.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_refused(counter: IdCounter) -> u32 {
    return atomicLoad(&atomic_scratch[counter.refused_word]);
}

/// Takes `count` consecutive IDs, all or none, and returns the first or
/// `id_counter_none`; as the raw module's `id_counter_take`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_take(counter: IdCounter, count: u32) -> u32 {
    return raw_take(&atomic_scratch, counter, count);
}

/// Takes as many as `count` consecutive IDs as are left; as the raw module's
/// `id_counter_take_up_to`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_take_up_to(counter: IdCounter, count: u32) -> IdCounterGrant {
    return raw_take_up_to(&atomic_scratch, counter, count);
}

/// Every lane takes `count` IDs in one request for the whole workgroup; as the
/// raw module's `id_counter_take_batch`, including its caller requirements.
/// Workgroup collective; compute stage only.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_take_batch(counter: IdCounter, count: u32, ctx: WorkgroupContext) -> u32 {
    return raw_take_batch(&atomic_scratch, counter, count, ctx);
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
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_create_vec2u(
    start: vec2u,
    capacity: vec2u,
    ctx: WorkgroupContext,
) -> IdCounterSet_vec2u {
    let first = atomic_scratch_pool_acquire(6u, ctx);
    if first == ARENA_EXHAUSTED {
        let none = vec2u(ARENA_EXHAUSTED);
        return IdCounterSet_vec2u(none, none, none, capacity);
    }
    // Next words, then reserved words, then refused words.
    let next_words = first + vec2u(0u, 1u);
    let counters = IdCounterSet_vec2u(next_words, next_words + 2u, next_words + 4u, capacity);
    if ctx.index == 0u {
        for(var k = 0u; k < 2u; k++) {
            atomicStore(&atomic_scratch[counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.refused_words[k]], 0u);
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
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_set_ok_vec2u(counters: IdCounterSet_vec2u) -> bool {
    return counters.next_words.x != ARENA_EXHAUSTED;
}

/// Frees the counters `counters`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec2u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers.
/// @family id_counter_set_destroy
/// @variant type=vec2u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_destroy_vec2u(counters: IdCounterSet_vec2u, ctx: WorkgroupContext) {
    atomic_scratch_pool_release(counters.next_words.x, 6u, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec2u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec2u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec2u(
    counters: IdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_vec2u(&atomic_scratch, counters, per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec2u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec2u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec2u(
    counters: IdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_up_to_vec2u(&atomic_scratch, counters, per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec2u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec2u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec2u(
    counters: IdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_batch_vec2u(&atomic_scratch, counters, per_unit, units, ctx);
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec2u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec2u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec2u(
    counters: IdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return raw_set_take_up_to_batch_vec2u(&atomic_scratch, counters, per_unit, units, ctx);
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
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_create_vec3u(
    start: vec3u,
    capacity: vec3u,
    ctx: WorkgroupContext,
) -> IdCounterSet_vec3u {
    let first = atomic_scratch_pool_acquire(9u, ctx);
    if first == ARENA_EXHAUSTED {
        let none = vec3u(ARENA_EXHAUSTED);
        return IdCounterSet_vec3u(none, none, none, capacity);
    }
    // Next words, then reserved words, then refused words.
    let next_words = first + vec3u(0u, 1u, 2u);
    let counters = IdCounterSet_vec3u(next_words, next_words + 3u, next_words + 6u, capacity);
    if ctx.index == 0u {
        for(var k = 0u; k < 3u; k++) {
            atomicStore(&atomic_scratch[counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.refused_words[k]], 0u);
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
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_set_ok_vec3u(counters: IdCounterSet_vec3u) -> bool {
    return counters.next_words.x != ARENA_EXHAUSTED;
}

/// Frees the counters `counters`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec3u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers.
/// @family id_counter_set_destroy
/// @variant type=vec3u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_destroy_vec3u(counters: IdCounterSet_vec3u, ctx: WorkgroupContext) {
    atomic_scratch_pool_release(counters.next_words.x, 9u, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec3u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec3u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec3u(
    counters: IdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_vec3u(&atomic_scratch, counters, per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec3u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec3u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec3u(
    counters: IdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_up_to_vec3u(&atomic_scratch, counters, per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec3u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec3u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec3u(
    counters: IdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_batch_vec3u(&atomic_scratch, counters, per_unit, units, ctx);
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec3u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec3u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec3u(
    counters: IdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return raw_set_take_up_to_batch_vec3u(&atomic_scratch, counters, per_unit, units, ctx);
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
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_create_vec4u(
    start: vec4u,
    capacity: vec4u,
    ctx: WorkgroupContext,
) -> IdCounterSet_vec4u {
    let first = atomic_scratch_pool_acquire(12u, ctx);
    if first == ARENA_EXHAUSTED {
        let none = vec4u(ARENA_EXHAUSTED);
        return IdCounterSet_vec4u(none, none, none, capacity);
    }
    // Next words, then reserved words, then refused words.
    let next_words = first + vec4u(0u, 1u, 2u, 3u);
    let counters = IdCounterSet_vec4u(next_words, next_words + 4u, next_words + 8u, capacity);
    if ctx.index == 0u {
        for(var k = 0u; k < 4u; k++) {
            atomicStore(&atomic_scratch[counters.next_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.reserved_words[k]], start[k]);
            atomicStore(&atomic_scratch[counters.refused_words[k]], 0u);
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
@if(unrestricted_pointer_parameters)
@must_use public fn id_counter_set_ok_vec4u(counters: IdCounterSet_vec4u) -> bool {
    return counters.next_words.x != ARENA_EXHAUSTED;
}

/// Frees the counters `counters`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `counters`, a successful result of `id_counter_set_create_vec4u` not yet
/// destroyed, passing the entry point's `ctx` unchanged, after finishing with
/// them. Never pass a failed handle. Uses two workgroup barriers.
/// @family id_counter_set_destroy
/// @variant type=vec4u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_destroy_vec4u(counters: IdCounterSet_vec4u, ctx: WorkgroupContext) {
    atomic_scratch_pool_release(counters.next_words.x, 12u, ctx);
}

/// Takes `units` units from every counter, all or none; as the raw module's
/// `id_counter_set_take_vec4u`. Invocation-local.
/// @family id_counter_set_take
/// @variant type=vec4u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec4u(
    counters: IdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_vec4u(&atomic_scratch, counters, per_unit, units);
}

/// Takes as many as `units` units as fit in every counter; as the raw module's
/// `id_counter_set_take_up_to_vec4u`. Invocation-local.
/// @family id_counter_set_take_up_to
/// @variant type=vec4u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec4u(
    counters: IdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_up_to_vec4u(&atomic_scratch, counters, per_unit, units);
}

/// Every lane takes `units` units in one request for the whole workgroup, all
/// or none; as the raw module's `id_counter_set_take_batch_vec4u`, including
/// its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_batch
/// @variant type=vec4u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec4u(
    counters: IdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_batch_vec4u(&atomic_scratch, counters, per_unit, units, ctx);
}

/// Every lane takes up to `units` units in one request for the whole
/// workgroup; as the raw module's `id_counter_set_take_up_to_batch_vec4u`,
/// including its caller requirements. Workgroup collective; compute stage only.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec4u
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec4u(
    counters: IdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return raw_set_take_up_to_batch_vec4u(&atomic_scratch, counters, per_unit, units, ctx);
}
