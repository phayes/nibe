// Generated from src/shaders/collections/workgroup/hash_set.wesl.j2. Do not edit.
//! Deduplicate `u32` keys across one workgroup using only atomic scratch.
//! Use these functions in compute shaders with `unrestricted_pointer_parameters`.
//! Set `WORKGROUP_SIZE` to the entry point's total invocations per workgroup.
//!
//! ```wesl
//! // Each invocation checks whether any invocation inserted zero.
//! let handle = hash_set_create(16u, ctx);
//! if hash_set_ok(handle) {
//!     _ = hash_set_insert(handle, ctx.index & 15u);
//!     workgroupBarrier();
//!     let has_zero = hash_set_contains(handle, 0u);
//!     hash_set_destroy(handle, ctx);
//! }
//! ```
//!
//! ### Storage and lifetime
//!
//! Each set owns one `atomic_scratch` word per entry at the pool end,
//! rounded up to whole blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words.
//! The pool holds at most 64 blocks. Each block defaults to
//! `ATOMIC_SCRATCH_SIZE` divided by 64, rounded up. A set needs one
//! contiguous run of blocks. Padding adds no entries.
//! Check [`hash_set_ok`] before use. Pass the successful handle unchanged
//! until you destroy it. Sets may stay live across collectives and be
//! destroyed in any order.
//!
//! Keys range from `0u` through `0xfffffffdu`. The two largest words mark
//! empty and removed entries. Only [`hash_set_clear`] recovers removed
//! entries. For tombstone reuse, custom hashes or caller-owned arrays, use
//! `nibe_gpu::collections::workgroup::raw::hash_set`.
//!
//! ### Concurrent access
//!
//! Any invocations may insert together or remove together. Separate inserts
//! from removals with `workgroupBarrier()` in uniform control flow. For
//! stable membership queries, use barriers to separate reads from updates.
//! Each search visits at most `capacity` entries. Updates may retry weak
//! compare-and-exchange without a fixed bound.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in atomic scratch may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

import nibe_gpu::collections::workgroup::raw::hash_set::{
    RawWorkgroupHashSet,
    hash_set_clear as raw_clear,
    hash_set_contains as raw_contains,
    hash_set_insert as raw_insert,
    hash_set_remove as raw_remove
};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::context::WorkgroupContext;
import workgroup::scratch::{atomic_scratch, atomic_scratch_pool_acquire, atomic_scratch_release};

/// Handle returned by [`hash_set_create`].
public struct WorkgroupHashSet {
    /// Pool allocation in `atomic_scratch`, or a failed allocation.
    keys: Allocation,
    /// Number of entries, excluding any pool padding.
    capacity: u32,
}

@must_use fn table(handle: WorkgroupHashSet) -> RawWorkgroupHashSet {
    return RawWorkgroupHashSet(handle.keys.first, handle.capacity);
}

/// Creates an empty set with room for `capacity` keys. Every invocation
/// must call in uniform control flow with the same power of two from 1
/// through 2^31 and its unchanged entry-point `ctx`. The result is
/// workgroup-uniform.
///
/// Requires `capacity` free contiguous atomic pool words rounded up to whole
/// blocks. On exhaustion, returns a failed handle without holding storage.
/// The pool records missing blocks beyond the longest free run in words.
/// `atomic_scratch_max_missing(ctx)` reports the workgroup's largest atomic
/// scratch shortfall in words.
public fn hash_set_create(capacity: u32, ctx: WorkgroupContext) -> WorkgroupHashSet {
    let handle = WorkgroupHashSet(atomic_scratch_pool_acquire(capacity, ctx), capacity);
    if hash_set_ok(handle) {
        hash_set_clear(handle, ctx);
    }
    return handle;
}

/// Returns whether [`hash_set_create`] succeeded.
@must_use public fn hash_set_ok(handle: WorkgroupHashSet) -> bool {
    return allocation_ok(handle.keys);
}

/// Releases the set's atomic pool allocation. Returns true on success or
/// false if the allocation was rejected and remains allocated. The result
/// is workgroup-uniform.
///
/// After finishing all accesses, every invocation must call in uniform
/// control flow with the same live set and its unchanged entry-point `ctx`.
public fn hash_set_destroy(handle: WorkgroupHashSet, ctx: WorkgroupContext) -> bool {
    return atomic_scratch_release(handle.keys, ctx);
}

/// Removes every key and tombstone from the set's atomic words, restoring
/// full capacity. Every invocation must call in uniform control flow with
/// the same live set and its unchanged entry-point `ctx`. Workgroup barriers
/// precede and follow the writes.
public fn hash_set_clear(handle: WorkgroupHashSet, ctx: WorkgroupContext) {
    raw_clear(&atomic_scratch, table(handle), ctx);
}

/// Adds `key` if absent. `key` must be at most `0xfffffffdu`.
/// Returns a status from `nibe_gpu::collections::workgroup::hash_map`.
/// When concurrent inserts add the same key, exactly one returns
/// [`hash_map_new`](nibe_gpu::collections::workgroup::hash_map::hash_map_new).
/// The others and later duplicates return
/// [`hash_map_present`](nibe_gpu::collections::workgroup::hash_map::hash_map_present).
/// An absent key with no unused entry returns
/// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full),
/// even if there are tombstones.
public fn hash_set_insert(handle: WorkgroupHashSet, key: u32) -> u32 {
    return raw_insert(&atomic_scratch, table(handle), key);
}

/// Returns whether the search observed `key`. During a concurrent update
/// of that key, either result is possible. `key` must be at most `0xfffffffdu`.
@must_use public fn hash_set_contains(handle: WorkgroupHashSet, key: u32) -> bool {
    return raw_contains(&atomic_scratch, table(handle), key);
}

/// Replaces `key` with a tombstone and returns whether this call removed it.
/// `key` must be at most `0xfffffffdu`.
/// Concurrent removals of a present key return true exactly once.
public fn hash_set_remove(handle: WorkgroupHashSet, key: u32) -> bool {
    return raw_remove(&atomic_scratch, table(handle), key);
}
