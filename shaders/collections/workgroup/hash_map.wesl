// Generated from src/shaders/collections/workgroup/hash_map.wesl.j2. Do not edit.
//! Store `u32` keys and their values in Nibe's workgroup scratch memory, shared
//! by the invocations of one workgroup. Create a table, insert and look up keys
//! from any invocation, then destroy it. You pass only the table's handle.
//!
//! The table's keys live at the pool end of `atomic_scratch` and its values at
//! the pool end of `scratch` (see `nibe_gpu::workgroup::scratch`), so tables
//! may be destroyed in any order and stay live across other collectives. To
//! place a table in your own arrays, use
//! `nibe_gpu::collections::workgroup::raw::hash_map`, which also explains the
//! phases, erasing, and probing that apply here. The handle type
//! `WorkgroupHashMap` and the statuses `hash_map_new`, `hash_map_present`,
//! `hash_map_full` and `hash_map_missing` are declared there.
//!
//! ### Size the scratch buffers
//!
//! A table of `capacity` entries uses `capacity` atomic words and
//! `capacity * values_per_entry` ordinary words, each rounded up to whole
//! blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` and `SCRATCH_POOL_BLOCK_WORDS`
//! words. `ATOMIC_SCRATCH_SIZE` defaults to one word per invocation, at least
//! 32; raise it with its pipeline override for larger tables.
//!
//! ### Example
//!
//! Each invocation inserts its key; the invocation that adds a key records its
//! own index as the value, and after a barrier every invocation reads the
//! index recorded for its key. Every invocation calls the collective functions
//! in uniform control flow.
//!
//! ```wesl
//! import nibe_gpu::collections::workgroup::hash_map::{
//!     hash_map_create, hash_map_destroy, hash_map_find, hash_map_insert_if_absent,
//!     hash_map_ok, hash_map_read_value, hash_map_write_value,
//! };
//! import nibe_gpu::collections::workgroup::raw::hash_map::{hash_map_missing, hash_map_new};
//! import nibe_gpu::workgroup::context::WorkgroupContext;
//!
//! // Returns the index of an invocation that inserted `key`, or `hash_map_missing`.
//! fn first_holder(key: u32, ctx: WorkgroupContext) -> u32 {
//!     let map = hash_map_create(64u, 1u, 0u, ctx);
//!     var holder = hash_map_missing;
//!     if hash_map_ok(map) {
//!         let inserted = hash_map_insert_if_absent(map, key);
//!         if inserted.status == hash_map_new {
//!             hash_map_write_value(map, inserted.slot, 0u, ctx.index);
//!         }
//!         workgroupBarrier();
//!         let slot = hash_map_find(map, key);
//!         if slot != hash_map_missing {
//!             holder = hash_map_read_value(map, slot, 0u);
//!         }
//!         hash_map_destroy(map, ctx);
//!     }
//!     return holder;
//! }
//! ```
//!
//! Check `hash_map_ok` before using a table: creation fails when either buffer
//! lacks room, and records the shortfall that `scratch_max_missing` and
//! `atomic_scratch_max_missing` report.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in Nibe's scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::hash_map::{
    WorkgroupHashMap,
    WorkgroupHashMapInsert,
    hash_map_clear as raw_clear,
    hash_map_contains as raw_contains,
    hash_map_contains_hashed as raw_contains_hashed,
    hash_map_erase as raw_erase,
    hash_map_erase_hashed as raw_erase_hashed,
    hash_map_find as raw_find,
    hash_map_find_hashed as raw_find_hashed,
    hash_map_insert_exclusive as raw_insert_exclusive,
    hash_map_insert_exclusive_hashed as raw_insert_exclusive_hashed,
    hash_map_insert_if_absent as raw_insert_if_absent,
    hash_map_insert_if_absent_hashed as raw_insert_if_absent_hashed,
    hash_map_value_index
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{
    atomic_scratch,
    atomic_scratch_pool_acquire,
    atomic_scratch_pool_release,
    scratch,
    scratch_pool_acquire,
    scratch_pool_release
};

/// Creates an empty table of `capacity` entries, each with `values_per_entry`
/// value words set to `default_value`, and returns its handle. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same arguments,
/// passing the entry point's `ctx` unchanged. `capacity` must be a power of
/// two, and `capacity * values_per_entry` must fit in `u32`. The result is
/// workgroup-uniform.
///
/// Check the result with `hash_map_ok`. On failure, nothing stays allocated,
/// and the buffer that lacked room records the shortfall. Destroy a successful
/// table with `hash_map_destroy`. Uses up to six workgroup barriers.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_create(
    capacity: u32,
    values_per_entry: u32,
    default_value: u32,
    ctx: WorkgroupContext,
) -> WorkgroupHashMap {
    let failed = WorkgroupHashMap(ARENA_EXHAUSTED, ARENA_EXHAUSTED, capacity, values_per_entry);
    let keys = atomic_scratch_pool_acquire(capacity, ctx);
    if keys == ARENA_EXHAUSTED {
        return failed;
    }
    // A set needs no value words.
    var values = 0u;
    if values_per_entry != 0u {
        values = scratch_pool_acquire(capacity * values_per_entry, ctx);
        if values == ARENA_EXHAUSTED {
            atomic_scratch_pool_release(keys, capacity, ctx);
            return failed;
        }
    }
    let map = WorkgroupHashMap(keys, values, capacity, values_per_entry);
    raw_clear(&atomic_scratch, &scratch, map, default_value, ctx);
    return map;
}

/// Returns true if `map` is a table `hash_map_create` succeeded in creating.
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_ok(map: WorkgroupHashMap) -> bool {
    return map.keys_first != ARENA_EXHAUSTED;
}

/// Frees the table `map`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `map`,
/// a successful result of `hash_map_create` not yet destroyed, passing the
/// entry point's `ctx` unchanged. Every invocation must have finished using
/// the table. Never pass a failed handle. Uses up to four workgroup barriers.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_destroy(map: WorkgroupHashMap, ctx: WorkgroupContext) {
    if map.values_per_entry != 0u {
        scratch_pool_release(map.values_first, map.capacity * map.values_per_entry, ctx);
    }
    atomic_scratch_pool_release(map.keys_first, map.capacity, ctx);
}

/// Empties the table `map` and sets every value word to `default_value`.
/// Workgroup collective with two barriers, as in the raw module's
/// `hash_map_clear`.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_clear(map: WorkgroupHashMap, default_value: u32, ctx: WorkgroupContext) {
    raw_clear(&atomic_scratch, &scratch, map, default_value, ctx);
}

/// Returns value word `word` of entry `slot` of the table `map`.
///
/// Read only in a phase after the one that wrote the word. Requires
/// `slot < capacity` and `word < values_per_entry`. Invocation-local.
/// @scratch bits
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_read_value(map: WorkgroupHashMap, slot: u32, word: u32) -> u32 {
    return scratch[hash_map_value_index(map, slot, word)];
}

/// Sets value word `word` of entry `slot` of the table `map` to `value`.
///
/// Only one invocation may write an entry's words in a phase, such as the one
/// whose insert returned `hash_map_new`. Requires `slot < capacity` and
/// `word < values_per_entry`. Invocation-local.
/// @scratch bits
@if(unrestricted_pointer_parameters)
public fn hash_map_write_value(map: WorkgroupHashMap, slot: u32, word: u32, value: u32) {
    scratch[hash_map_value_index(map, slot, word)] = value;
}

/// Adds `key` unless it is already there; as the raw module's
/// `hash_map_insert_if_absent`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_if_absent(map: WorkgroupHashMap, key: u32) -> WorkgroupHashMapInsert {
    return raw_insert_if_absent(&atomic_scratch, map, key);
}

/// Adds `key`, whose starting hash is `hash`, unless it is already there; as
/// the raw module's `hash_map_insert_if_absent_hashed`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_if_absent_hashed(
    map: WorkgroupHashMap,
    key: u32,
    hash: u32,
) -> WorkgroupHashMapInsert {
    return raw_insert_if_absent_hashed(&atomic_scratch, map, key, hash);
}

/// Adds `key` unless it is already there, reusing erased entries; as the raw
/// module's `hash_map_insert_exclusive`, with one inserter per key in a phase.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_exclusive(map: WorkgroupHashMap, key: u32) -> WorkgroupHashMapInsert {
    return raw_insert_exclusive(&atomic_scratch, map, key);
}

/// Adds `key`, whose starting hash is `hash`, unless it is already there,
/// reusing erased entries; as the raw module's
/// `hash_map_insert_exclusive_hashed`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_exclusive_hashed(
    map: WorkgroupHashMap,
    key: u32,
    hash: u32,
) -> WorkgroupHashMapInsert {
    return raw_insert_exclusive_hashed(&atomic_scratch, map, key, hash);
}

/// Returns the slot of `key`'s entry, or `hash_map_missing`; as the raw
/// module's `hash_map_find`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_find(map: WorkgroupHashMap, key: u32) -> u32 {
    return raw_find(&atomic_scratch, map, key);
}

/// Returns the slot of the entry of `key`, whose starting hash is `hash`, or
/// `hash_map_missing`; as the raw module's `hash_map_find_hashed`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_find_hashed(map: WorkgroupHashMap, key: u32, hash: u32) -> u32 {
    return raw_find_hashed(&atomic_scratch, map, key, hash);
}

/// Returns true if `key` is in the table; as the raw module's
/// `hash_map_contains`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_contains(map: WorkgroupHashMap, key: u32) -> bool {
    return raw_contains(&atomic_scratch, map, key);
}

/// Returns true if `key`, whose starting hash is `hash`, is in the table; as
/// the raw module's `hash_map_contains_hashed`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn hash_map_contains_hashed(map: WorkgroupHashMap, key: u32, hash: u32) -> bool {
    return raw_contains_hashed(&atomic_scratch, map, key, hash);
}

/// Removes `key`, fills its value words with `default_value`, and returns its
/// slot, or `hash_map_missing`; as the raw module's `hash_map_erase`.
/// Invocation-local.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_erase(map: WorkgroupHashMap, key: u32, default_value: u32) -> u32 {
    return raw_erase(&atomic_scratch, &scratch, map, key, default_value);
}

/// Removes `key`, whose starting hash is `hash`, fills its value words with
/// `default_value`, and returns its slot, or `hash_map_missing`; as the raw
/// module's `hash_map_erase_hashed`. Invocation-local.
/// @scratch bits atomic
@if(unrestricted_pointer_parameters)
public fn hash_map_erase_hashed(
    map: WorkgroupHashMap,
    key: u32,
    hash: u32,
    default_value: u32,
) -> u32 {
    return raw_erase_hashed(&atomic_scratch, &scratch, map, key, hash, default_value);
}
