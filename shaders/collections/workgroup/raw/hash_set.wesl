// Generated from src/shaders/collections/workgroup/raw/hash_set.wesl.j2. Do not edit.
//! Deduplicate `u32` keys in a caller-owned workgroup array. Each entry
//! occupies one atomic word. Use these functions only in compute
//! shaders with `unrestricted_pointer_parameters`. Set the `WORKGROUP_SIZE`
//! override from `workgroup::context` to the entry point's total number of
//! invocations per workgroup.
//!
//! ```wesl
//! // With keys declared as var<workgroup> keys: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
//! let table = RawWorkgroupHashSet(0u, 16u);
//! hash_set_clear(&keys, table, ctx);
//! let status = hash_set_insert(&keys, table, ctx.index % 16u);
//! workgroupBarrier();
//! let found = hash_set_contains(&keys, table, 0u);
//! ```
//!
//! ### Storage and keys
//!
//! Use `ATOMIC_SCRATCH_SIZE` from `workgroup::scratch` for the array length.
//! Reserve the region described by [`RawWorkgroupHashSet`] exclusively for
//! this set until all invocations finish accessing it. Synchronize with
//! `workgroupBarrier()` before repurposing the words.
//!
//! Keys range from `0u` through `0xfffffffdu`. The remaining words are
//! [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key)
//! (`0xffffffffu`, unused) and
//! [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key)
//! (`0xfffffffeu`, a tombstone that keeps the probe chain intact).
//! Zero is a valid key, so zero-initialized
//! memory does not represent an empty set.
//!
//! Searches start at `hash & (capacity - 1u)` and advance by
//! [`probe_stride(key)`](nibe_gpu::collections::hash_probe::probe_stride).
//! The default `hash` is [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32).
//! Use the same starting hash for each key throughout its use in the set.
//! Each search visits at most `capacity` entries. Exclusive insertion may
//! make a second pass to claim an entry. Inserts and removals may retry
//! weak compare-and-exchange on one entry without a fixed retry bound.
//!
//! ### Phases
//!
//! Call [`hash_set_clear`] before first use. All other operations are
//! invocation-local. Separate insertion, exclusive insertion, removal and
//! stable membership queries with `workgroupBarrier()` in uniform control
//! flow. Within an insertion phase use the same insertion function throughout,
//! including the choice between default and `_hashed` versions.
//! Membership queries may also run alongside updates if either observation
//! of a changing key is acceptable.
//!
//! Both insertion modes return a `u32` status from
//! `nibe_gpu::collections::workgroup::hash_map`.
//! - [`hash_map_new`](nibe_gpu::collections::workgroup::hash_map::hash_map_new)
//!   means this invocation added the key.
//! - [`hash_map_present`](nibe_gpu::collections::workgroup::hash_map::hash_map_present)
//!   means the key was already present.
//! - [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full)
//!   means the key was absent and the insertion mode had no usable entry.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. The workgroup array type may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

import nibe_gpu::collections::workgroup::raw::hash_map::{
    RawWorkgroupHashMap,
    hash_map_clear_keys,
    hash_map_contains,
    hash_map_contains_hashed,
    hash_map_erase_key,
    hash_map_erase_key_hashed,
    hash_map_insert_exclusive,
    hash_map_insert_exclusive_hashed,
    hash_map_insert_if_absent,
    hash_map_insert_if_absent_hashed
};
import workgroup::context::WorkgroupContext;
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;

/// Describes a contiguous region of `keys`. Requires
/// `keys_first + capacity <= ATOMIC_SCRATCH_SIZE` without wrapping.
public struct RawWorkgroupHashSet {
    /// Word offset of the first entry.
    keys_first: u32,
    /// Number of entries, a power of two from 1 through 2^31.
    capacity: u32,
}

@must_use fn key_table(table: RawWorkgroupHashSet) -> RawWorkgroupHashMap {
    return RawWorkgroupHashMap(table.keys_first, 0u, table.capacity, 0u);
}

/// Clears all keys and tombstones, restoring the full capacity.
/// Every invocation must call this collective in uniform control flow with
/// the same array and descriptor and its unchanged entry-point `ctx`.
/// Workgroup barriers precede and follow the writes.
public fn hash_set_clear(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    ctx: WorkgroupContext,
) {
    hash_map_clear_keys(keys, key_table(table), ctx);
}

/// Adds `key` if absent and returns the insertion status. When concurrent
/// inserts of the same absent key claim an unused entry, exactly one gets
/// `hash_map_new` and the others get `hash_map_present`. If no unused entry
/// remains and the key is absent, all get `hash_map_full` even if there
/// are tombstones.
public fn hash_set_insert(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
) -> u32 {
    return hash_map_insert_if_absent(keys, key_table(table), key).status;
}

/// Like [`hash_set_insert`] with `hash` as the starting hash for `key`.
public fn hash_set_insert_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
    hash: u32,
) -> u32 {
    return hash_map_insert_if_absent_hashed(keys, key_table(table), key, hash).status;
}

/// Adds `key` if absent and returns the insertion status. Reuses tombstones
/// after checking for an existing key farther along the probe chain.
/// Only one invocation may insert a given key in this phase. Different
/// invocations may insert different keys concurrently.
public fn hash_set_insert_exclusive(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
) -> u32 {
    return hash_map_insert_exclusive(keys, key_table(table), key).status;
}

/// Like [`hash_set_insert_exclusive`] with `hash` as the starting hash for `key`.
public fn hash_set_insert_exclusive_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
    hash: u32,
) -> u32 {
    return hash_map_insert_exclusive_hashed(keys, key_table(table), key, hash).status;
}

/// Returns whether the search observed `key`. Wait for the update phase
/// to finish for a stable answer.
@must_use
public fn hash_set_contains(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
) -> bool {
    return hash_map_contains(keys, key_table(table), key);
}

/// Like [`hash_set_contains`] with `hash` as the starting hash for `key`.
@must_use
public fn hash_set_contains_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
    hash: u32,
) -> bool {
    return hash_map_contains_hashed(keys, key_table(table), key, hash);
}

/// Replaces `key` with a tombstone and returns true if this call removed it.
/// Concurrent removals of a present key return true exactly once.
public fn hash_set_remove(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
) -> bool {
    return hash_map_erase_key(keys, key_table(table), key);
}

/// Like [`hash_set_remove`] with `hash` as the starting hash for `key`.
public fn hash_set_remove_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    table: RawWorkgroupHashSet,
    key: u32,
    hash: u32,
) -> bool {
    return hash_map_erase_key_hashed(keys, key_table(table), key, hash);
}
