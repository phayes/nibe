// Generated from src/shaders/collections/workgroup/hash_map.wesl.j2. Do not edit.
//! Map `u32` keys to `u32` values in Nibe's workgroup scratch memory, shared
//! by the invocations of one workgroup. Create a map, insert and look up keys
//! from any invocation, then destroy it. You pass only the map's handle.
//!
//! The map's keys live at the pool end of `atomic_scratch` and its values at
//! the pool end of `scratch` (see `nibe_gpu::workgroup::scratch`), so maps may
//! be destroyed in any order and stay live across other collectives. The
//! handle type `WorkgroupHashMap` and the statuses `hash_map_new`,
//! `hash_map_present` and `hash_map_full` are declared in
//! `nibe_gpu::collections::workgroup::raw::hash_map`. That module also places
//! a table in your own arrays, with several value words per key, entry slots,
//! custom hashes and erased entries that inserts can reuse.
//!
//! Keys may range from `0u` through `0xfffffffdu`; the two largest values are
//! reserved.
//!
//! ### Phases
//!
//! A **phase** is the time between two `workgroupBarrier()` calls that every
//! invocation reaches, in workgroup-uniform control flow. The collective
//! functions bring their own barriers. Within each phase, choose one kind of
//! operation:
//!
//! - **Insert** keys with `hash_map_insert`, from any invocations at once.
//! - **Get** values with `hash_map_get`. A value written in an insert phase is
//!   visible only after the barrier that ends that phase.
//! - **Remove** keys with `hash_map_remove`, from any invocations at once.
//!
//! Removing a key frees no room for later inserts. Only `hash_map_clear`
//! recovers capacity.
//!
//! ### Size the scratch buffers
//!
//! A map of `capacity` entries uses `capacity` atomic words and `capacity`
//! ordinary words, each rounded up to whole blocks of
//! `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` and `SCRATCH_POOL_BLOCK_WORDS` words.
//! `ATOMIC_SCRATCH_SIZE` defaults to one word per invocation, at least 32;
//! raise it with its pipeline override for larger maps. Searches slow down as
//! a map fills, so choose a capacity above the number of keys you expect.
//!
//! ### Example
//!
//! Each invocation inserts its key with its own index as the value. Only the
//! first insert of each key stores its value, so after a barrier every
//! invocation reads the index of one invocation that holds its key. Every
//! invocation calls the collective functions in uniform control flow.
//!
//! ```wesl
//! import nibe_gpu::collections::workgroup::hash_map::{
//!     hash_map_create, hash_map_destroy, hash_map_get, hash_map_insert, hash_map_ok,
//! };
//! import nibe_gpu::workgroup::context::WorkgroupContext;
//!
//! // Returns the index of an invocation that inserted `key`, or `0xffffffffu`
//! // if the map could not be created or was full.
//! fn first_holder(key: u32, ctx: WorkgroupContext) -> u32 {
//!     let map = hash_map_create(64u, ctx);
//!     var holder = 0xffffffffu;
//!     if hash_map_ok(map) {
//!         _ = hash_map_insert(map, key, ctx.index);
//!         workgroupBarrier();
//!         holder = hash_map_get(map, key, 0xffffffffu);
//!         hash_map_destroy(map, ctx);
//!     }
//!     return holder;
//! }
//! ```
//!
//! Check `hash_map_ok` before using a map: creation fails when either buffer
//! lacks room, and records the shortfall that `scratch_max_missing` and
//! `atomic_scratch_max_missing` report.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in Nibe's scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::hash_probe::{probe_empty_key, probe_erased_key};
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::hash_map::{
    WorkgroupHashMap,
    hash_map_find as raw_find,
    hash_map_insert_if_absent as raw_insert_if_absent,
    hash_map_missing,
    hash_map_new,
    hash_map_value_index
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{
    atomic_scratch,
    atomic_scratch_pool_acquire,
    atomic_scratch_pool_release,
    scratch,
    scratch_pool_acquire,
    scratch_pool_release
};

/// Creates an empty map with room for `capacity` keys and returns its handle.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same
/// `capacity`, a power of two, passing the entry point's `ctx` unchanged. The
/// result is workgroup-uniform.
///
/// Check the result with `hash_map_ok`. On failure, nothing stays allocated,
/// and the buffer that lacked room records the shortfall. Destroy a successful
/// map with `hash_map_destroy`. Uses up to six workgroup barriers.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_create(capacity: u32, ctx: WorkgroupContext) -> WorkgroupHashMap {
    let failed = WorkgroupHashMap(ARENA_EXHAUSTED, ARENA_EXHAUSTED, capacity, 1u);

    // Take the keys, then the values, giving the keys back if the values fail.
    let keys = atomic_scratch_pool_acquire(capacity, ctx);
    if keys == ARENA_EXHAUSTED {
        return failed;
    }
    let values = scratch_pool_acquire(capacity, ctx);
    if values == ARENA_EXHAUSTED {
        atomic_scratch_pool_release(keys, capacity, ctx);
        return failed;
    }

    // Values need no initial contents: each one is written by the insert that
    // adds its key.
    let map = WorkgroupHashMap(keys, values, capacity, 1u);
    hash_map_clear(map, ctx);
    return map;
}

/// Returns true if `map` is a map `hash_map_create` succeeded in creating.
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_ok(map: WorkgroupHashMap) -> bool {
    return map.keys_first != ARENA_EXHAUSTED;
}

/// Frees the map `map`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `map`,
/// a successful result of `hash_map_create` not yet destroyed, passing the
/// entry point's `ctx` unchanged. Every invocation must have finished using
/// the map. Never pass a failed handle. Uses up to four workgroup barriers.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_destroy(map: WorkgroupHashMap, ctx: WorkgroupContext) {
    scratch_pool_release(map.values_first, map.capacity, ctx);
    atomic_scratch_pool_release(map.keys_first, map.capacity, ctx);
}

/// Removes every key from `map`, restoring its full capacity. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `map`,
/// passing the entry point's `ctx` unchanged. Uses two workgroup barriers: the
/// first lets earlier accesses to the map finish, the second publishes the
/// empty map.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_clear(map: WorkgroupHashMap, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    for(var slot = ctx.index; slot < map.capacity; slot += WORKGROUP_SIZE) {
        atomicStore(&atomic_scratch[map.keys_first + slot], probe_empty_key);
    }
    workgroupBarrier();
}

/// Adds `key` with the value `value`, unless `key` is already in `map`.
/// Invocation-local.
///
/// Returns `hash_map_new` if this call added the key and stored `value`;
/// `hash_map_present` if the key was already there, or another invocation
/// added it during this call, leaving its value unchanged; or `hash_map_full`
/// if the map has no room for the key. When several invocations insert the
/// same key at once, exactly one gets `hash_map_new`, and its value is the
/// one kept. Other invocations can read the value with `hash_map_get` only
/// after the next barrier.
///
/// Call only in a phase of inserts; see the module's "Phases" section. `key`
/// must be at most `0xfffffffdu`.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_insert(map: WorkgroupHashMap, key: u32, value: u32) -> u32 {
    let inserted = raw_insert_if_absent(&atomic_scratch, map, key);
    if inserted.status == hash_map_new {
        scratch[hash_map_value_index(map, inserted.slot, 0u)] = value;
    }
    return inserted.status;
}

/// Returns the value of `key` in `map`, or `fallback` if the key isn't there.
/// Invocation-local.
///
/// Sees inserts and their values from before the last barrier. Call in a
/// phase of gets, not during inserts or removes; see the module's "Phases"
/// section. `key` must be at most `0xfffffffdu`.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_get(map: WorkgroupHashMap, key: u32, fallback: u32) -> u32 {
    let slot = raw_find(&atomic_scratch, map, key);
    if slot == hash_map_missing {
        return fallback;
    }
    return scratch[hash_map_value_index(map, slot, 0u)];
}

/// Removes `key` from `map`, and returns true if this call removed it.
/// Invocation-local.
///
/// When several invocations remove the same key at once, exactly one gets
/// true. Removing a key frees no room for later inserts; only
/// `hash_map_clear` does. Call only in a phase of removes; see the module's
/// "Phases" section. `key` must be at most `0xfffffffdu`.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_remove(map: WorkgroupHashMap, key: u32) -> bool {
    let slot = raw_find(&atomic_scratch, map, key);
    if slot == hash_map_missing {
        return false;
    }

    // Keys are unique in a map, so only this entry can hold `key`. Whoever
    // turns it into an erased entry removed the key.
    // A weak exchange can fail spuriously: retry while the key is there.
    let at = map.keys_first + slot;
    var claim = atomicCompareExchangeWeak(&atomic_scratch[at], key, probe_erased_key);
    while !claim.exchanged && claim.old_value == key {
        claim = atomicCompareExchangeWeak(&atomic_scratch[at], key, probe_erased_key);
    }
    return claim.exchanged;
}
