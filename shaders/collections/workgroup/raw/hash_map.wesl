// Generated from src/shaders/collections/workgroup/raw/hash_map.wesl.j2. Do not edit.
//! Store `u32` keys and their values in workgroup memory, shared by the
//! invocations of one workgroup. Use it to remove duplicates within a
//! workgroup, count repeated keys, or associate each key with a record, without
//! a storage buffer.
//!
//! Insert statuses are declared in `nibe_gpu::collections::workgroup::hash_map`.
//!
//! This is the raw layer: each function takes the workgroup arrays that hold
//! the table, and a [`RawWorkgroupHashMap`] describing where in them it lives. For
//! a table that Nibe places in its own scratch memory, use
//! `nibe_gpu::collections::workgroup::hash_map`. For a table in a storage
//! buffer shared by many workgroups, use `nibe_gpu::collections::device::hash_map`.
//!
//! ### Before you start
//!
//! Use a compiler that supports WGSL's `unrestricted_pointer_parameters`
//! language feature. The functions run in compute
//! shaders only.
//!
//! A table keeps its keys and its values in separate arrays:
//!
//! - **Keys** are atomic words in an `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>`,
//!   usually `atomic_scratch`, one word per entry starting at `keys_first`.
//!   Inserts claim keys with atomic compare-and-exchange, so any invocations
//!   may insert at once.
//! - **Values** are ordinary words in an `array<u32, SCRATCH_SIZE>`, usually
//!   `scratch`: `values_per_entry` consecutive words per entry, starting at
//!   `values_first`. The invocation that adds a key writes its values; others
//!   read them after a barrier.
//!
//! Both array sizes come from `workgroup::scratch`. To use your own
//! arrays instead, declare them with exactly these types.
//!
//! `capacity` is the number of entries: a power of two from `1` through
//! `2147483648`. The keys need `capacity` words from `keys_first`, and the
//! values `capacity * values_per_entry` words from `values_first`; both
//! regions, and those sums, must fit in their arrays. Use `values_per_entry =
//! 0` for a set, which needs no value words.
//!
//! [`hash_map_clear_keys`] and [`hash_map_erase_key`] take only the keys array.
//! Use them for a set, or for a table whose values are always written by the
//! insert that adds their key, so the values need no clearing or filling.
//!
//! Keys may range from `0u` through `0xfffffffdu`.
//! [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key)
//! (`0xffffffffu`) marks an unused entry and
//! [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key)
//! (`0xfffffffeu`) a deleted one; both are in `nibe_gpu::collections::hash_probe`.
//!
//! ### Phases
//!
//! All invocations of the workgroup share the table. A **phase** is the time
//! between two `workgroupBarrier()` calls that every invocation reaches, in
//! workgroup-uniform control flow. Within each phase, choose one kind of
//! operation:
//!
//! - **Clear** with [`hash_map_clear`] or [`hash_map_clear_keys`], workgroup
//!   collectives that bring their own barriers. Call one before first use.
//! - **Insert** using the same insertion function throughout the phase. The invocation
//!   that gets
//!   [`hash_map_new`](nibe_gpu::collections::workgroup::hash_map::hash_map_new)
//!   may write that entry's value words; nobody reads
//!   them until a later phase.
//! - **Read**: find keys and read value words. Updates to value words need one
//!   writer per entry and readers in a later phase.
//! - **Erase** keys. The invocation that erases a key owns its entry for the
//!   rest of the phase.
//!
//! [`hash_map_contains`] may accompany insertion or erasure, but then reports
//! only what it saw: it may miss a key being inserted or find one about to be
//! erased. Seeing a key does not mean its values are ready to read. Value words
//! are ordinary memory, so a value written in one phase is visible to other
//! invocations only after the barrier that ends it.
//!
//! ### Erase and reuse entries
//!
//! [`hash_map_erase`] turns a key's entry into an erased entry and fills its
//! values. [`hash_map_erase_key`] does the same without touching values.
//! [`hash_map_insert_if_absent`] never reuses erased entries, so erasing
//! does not recover capacity for it. [`hash_map_insert_exclusive`] reuses them,
//! but only one invocation may insert any one key in a phase; different keys
//! may still be inserted at once. Slots from earlier phases become invalid in a
//! phase that erases, reuses erased entries, or clears.
//!
//! ### Probe order and hashes
//!
//! A key's search starts at entry `lowbias32_u32(key) & (capacity - 1u)` and
//! steps by
//! [`probe_stride(key)`](nibe_gpu::collections::hash_probe::probe_stride),
//! wrapping round the table (double hashing; see
//! `nibe_gpu::collections::hash_probe`). Each `_hashed` function takes your own
//! starting hash instead; the stride always comes from the key. Use the same
//! hash for a key in every operation on a table.
//!
//! A search visits at most `capacity` entries. Inserts and erases may retry a
//! weak compare-and-exchange on the same entry, so their number of atomic
//! attempts has no fixed bound.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

import nibe_gpu::collections::workgroup::hash_map::{hash_map_full, hash_map_new, hash_map_present};
import nibe_gpu::collections::hash_probe::{
    probe_empty_key,
    probe_erased_key,
    probe_first,
    probe_next_stride,
    probe_stride
};
import nibe_gpu::hash::integer::lowbias32_u32;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::scratch::{ATOMIC_SCRATCH_SIZE, SCRATCH_SIZE};

/// Where a workgroup hash table's keys and values live, and its size.
///
/// Requires `capacity` to be a power of two from `1` to `2147483648`, and the
/// key and value regions described in the module guide to fit in their arrays.
public struct RawWorkgroupHashMap {
    /// Index in the key array of entry `0`'s key word.
    keys_first: u32,
    /// Index in the value array of entry `0`'s first value word.
    values_first: u32,
    /// Number of entries.
    capacity: u32,
    /// Number of value words in each entry; `0` for a set.
    values_per_entry: u32,
}

/// Insertion status and entry number of the key.
///
/// Check `status` before using `slot`:
/// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full)
/// means no entry was available, and `slot` is [`hash_map_missing`].
public struct RawWorkgroupHashMapInsert {
    /// [`hash_map_new`](nibe_gpu::collections::workgroup::hash_map::hash_map_new),
    /// [`hash_map_present`](nibe_gpu::collections::workgroup::hash_map::hash_map_present)
    /// or
    /// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full).
    status: u32,
    /// The key's entry number, from `0` to `capacity - 1`, or
    /// [`hash_map_missing`] when `status` is
    /// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full).
    slot: u32,
}

/// The slot returned when a key has no entry: a find that misses, an erase that
/// doesn't remove the key, or a full table.
public const hash_map_missing: u32 = 0xffffffffu;

/// Returns the index in the value array of value word `word` of entry `slot`:
/// `values_first + slot * values_per_entry + word`.
///
/// Requires `slot < capacity`, `word < values_per_entry`, and the result to fit
/// in `u32`.
@must_use public fn hash_map_value_index(map: RawWorkgroupHashMap, slot: u32, word: u32) -> u32 {
    return map.values_first + slot * map.values_per_entry + word;
}

/// Empties the table `map`: sets every key word to
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) and
/// every value word to `default_value`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `map` and
/// `default_value`, passing the entry point's `ctx` unchanged. Uses two
/// workgroup barriers: the first lets earlier accesses to the table finish, the
/// second publishes the empty table. Each invocation clears its own share of entries.
/// Slots from before the call become invalid.
public fn hash_map_clear(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    values: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    default_value: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    // Let every invocation finish its earlier reads and writes.
    workgroupBarrier();
    empty_own_keys(keys, map, ctx);
    for(var slot = ctx.index; slot < map.capacity; slot += WORKGROUP_SIZE) {
        for(var word = 0u; word < map.values_per_entry; word++) {
            (*values)[hash_map_value_index(map, slot, word)] = default_value;
        }
    }
    workgroupBarrier();
}

/// Empties the table `map`: sets every key word to
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key),
/// leaving the value words as they are. Workgroup collective; compute stage only.
///
/// Use it for a table with no value words, or one whose values are always
/// written by the insert that adds their key, so it needs no values array.
/// Every invocation must call in uniform control flow with the same `map`,
/// passing the entry point's `ctx` unchanged. Uses two workgroup barriers: the
/// first lets earlier accesses to the table finish, the second publishes the
/// empty table. Slots from before the call become invalid.
public fn hash_map_clear_keys(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    // Let every invocation finish its earlier reads and writes.
    workgroupBarrier();
    empty_own_keys(keys, map, ctx);
    workgroupBarrier();
}

// Sets this invocation's share of `map`'s key words to `probe_empty_key`,
// with no barriers.
fn empty_own_keys(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    ctx: WorkgroupContext,
) {
    for(var slot = ctx.index; slot < map.capacity; slot += WORKGROUP_SIZE) {
        atomicStore(&(*keys)[map.keys_first + slot], probe_empty_key);
    }
}

/// Adds `key` to the table `map` unless it is already there, and returns its
/// slot. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as the
/// starting hash; see
/// [`hash_map_insert_if_absent_hashed`] to pass your own.
///
/// When several invocations insert the same key at once, exactly one gets
/// [`hash_map_new`](nibe_gpu::collections::workgroup::hash_map::hash_map_new)
/// and the rest get
/// [`hash_map_present`](nibe_gpu::collections::workgroup::hash_map::hash_map_present)
/// with the same slot. It never reuses erased entries, so it returns
/// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full)
/// once no entry on the key's search path has been left unused since the last
/// clear. Other invocations may insert with this function or call
/// [`hash_map_contains`] in the same phase; see the module's "Phases" section.
/// Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
public fn hash_map_insert_if_absent(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
) -> RawWorkgroupHashMapInsert {
    return hash_map_insert_if_absent_hashed(keys, map, key, lowbias32_u32(key));
}

/// Adds `key`, whose starting hash is `hash`, to the table `map` unless it is
/// already there, and returns its slot.
///
/// The same as [`hash_map_insert_if_absent`], with your own starting hash.
/// Every operation on the table must use the same `hash` for `key`.
public fn hash_map_insert_if_absent_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> RawWorkgroupHashMapInsert {
    let stride = probe_stride(key);
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    while probes < map.capacity {
        let at = map.keys_first + slot;
        let stored = atomicLoad(&(*keys)[at]);
        if stored == key {
            return RawWorkgroupHashMapInsert(hash_map_present, slot);
        }

        // Claim a never-used entry. Another invocation may claim it first,
        // possibly with the same key.
        if stored == probe_empty_key {
            let claim = atomicCompareExchangeWeak(&(*keys)[at], probe_empty_key, key);
            if claim.exchanged {
                return RawWorkgroupHashMapInsert(hash_map_new, slot);
            }
            if claim.old_value == key {
                return RawWorkgroupHashMapInsert(hash_map_present, slot);
            }
            // A weak exchange can fail spuriously: retry the same entry, so
            // the key never lands after an entry that is still empty.
            if claim.old_value == probe_empty_key {
                continue;
            }
        }
        slot = probe_next_stride(slot, stride, map.capacity);
        probes++;
    }
    return RawWorkgroupHashMapInsert(hash_map_full, hash_map_missing);
}

/// Adds `key` to the table `map` unless it is already there, and returns its
/// slot, reusing an erased entry where it can. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as the
/// starting hash; see [`hash_map_insert_exclusive_hashed`] to pass your own.
///
/// You must make sure no other invocation inserts `key` in the same phase.
/// Others may insert different keys with this function, or call
/// [`hash_map_contains`]. It looks for `key` along its whole search path first,
/// then takes the first erased or never-used entry on that path, and returns
/// [`hash_map_full`](nibe_gpu::collections::workgroup::hash_map::hash_map_full)
/// when none is left. Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
public fn hash_map_insert_exclusive(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
) -> RawWorkgroupHashMapInsert {
    return hash_map_insert_exclusive_hashed(keys, map, key, lowbias32_u32(key));
}

/// Adds `key`, whose starting hash is `hash`, to the table `map` unless it is
/// already there, and returns its slot, reusing an erased entry where it can.
///
/// The same as [`hash_map_insert_exclusive`], with your own starting hash.
/// Every operation on the table must use the same `hash` for `key`.
public fn hash_map_insert_exclusive_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> RawWorkgroupHashMapInsert {
    let stride = probe_stride(key);

    // Search the path for the key, noting the first entry an insert could
    // use. The key can't lie past a never-used entry, so stop there.
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    var free_slot = hash_map_missing;
    var free_probes = 0u;
    while probes < map.capacity {
        let stored = atomicLoad(&(*keys)[map.keys_first + slot]);
        if stored == key {
            return RawWorkgroupHashMapInsert(hash_map_present, slot);
        }
        let usable = stored == probe_empty_key || stored == probe_erased_key;
        if usable && free_slot == hash_map_missing {
            free_slot = slot;
            free_probes = probes;
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next_stride(slot, stride, map.capacity);
        probes++;
    }
    if free_slot == hash_map_missing {
        return RawWorkgroupHashMapInsert(hash_map_full, hash_map_missing);
    }

    // Claim the first usable entry. Concurrent inserts of other keys may take
    // it first; then move on along the path. Nothing erases in this phase, so
    // the live entries skipped before `free_slot` stay live.
    slot = free_slot;
    probes = free_probes;
    while probes < map.capacity {
        let at = map.keys_first + slot;
        let stored = atomicLoad(&(*keys)[at]);
        if stored == probe_empty_key || stored == probe_erased_key {
            let claim = atomicCompareExchangeWeak(&(*keys)[at], stored, key);
            if claim.exchanged {
                return RawWorkgroupHashMapInsert(hash_map_new, slot);
            }
            // A weak exchange can fail spuriously: retry the same entry.
            if claim.old_value == stored {
                continue;
            }
        }
        slot = probe_next_stride(slot, stride, map.capacity);
        probes++;
    }
    return RawWorkgroupHashMapInsert(hash_map_full, hash_map_missing);
}

/// Returns the slot of `key`'s entry in the table `map`, or
/// [`hash_map_missing`] if the key isn't there. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as
/// the starting hash; see [`hash_map_find_hashed`] to pass your own.
///
/// Read the entry's value words with [`hash_map_value_index`], in a phase after
/// the one that wrote them. Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
@must_use
public fn hash_map_find(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
) -> u32 {
    return hash_map_find_hashed(keys, map, key, lowbias32_u32(key));
}

/// Returns the slot of the entry of `key`, whose starting hash is `hash`, in
/// the table `map`, or [`hash_map_missing`] if the key isn't there.
///
/// The same as [`hash_map_find`], with your own starting hash. Every operation
/// on the table must use the same `hash` for `key`.
@must_use
public fn hash_map_find_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> u32 {
    let stride = probe_stride(key);
    var slot = probe_first(hash, map.capacity);
    for(var probes = 0u; probes < map.capacity; probes++) {
        let stored = atomicLoad(&(*keys)[map.keys_first + slot]);
        if stored == key {
            return slot;
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next_stride(slot, stride, map.capacity);
    }
    return hash_map_missing;
}

/// Returns true if `key` is in the table `map`. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as
/// the starting hash; see [`hash_map_contains_hashed`] to pass your own.
///
/// It may share a phase with inserts and erases, but then reports only whether
/// the key's entry held the key when this call read it. Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
@must_use
public fn hash_map_contains(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
) -> bool {
    return hash_map_find_hashed(keys, map, key, lowbias32_u32(key)) != hash_map_missing;
}

/// Returns true if `key`, whose starting hash is `hash`, is in the table `map`.
///
/// The same as [`hash_map_contains`], with your own starting hash. Every
/// operation on the table must use the same `hash` for `key`.
@must_use
public fn hash_map_contains_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> bool {
    return hash_map_find_hashed(keys, map, key, hash) != hash_map_missing;
}

/// Removes `key` from the table `map`, sets each of its entry's value words to
/// `default_value`, and returns the entry's slot, or [`hash_map_missing`] if
/// the key isn't there. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as the
/// starting hash; see
/// [`hash_map_erase_hashed`] to pass your own.
///
/// When several invocations erase the same key at once, exactly one gets the
/// slot and writes `default_value`; the rest get `hash_map_missing`. Only that
/// invocation may use the entry's value words in this phase. A later
/// [`hash_map_insert_exclusive`] can reuse the entry;
/// [`hash_map_insert_if_absent`] cannot. Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
public fn hash_map_erase(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    values: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    default_value: u32,
) -> u32 {
    return hash_map_erase_hashed(keys, values, map, key, lowbias32_u32(key), default_value);
}

/// Removes `key`, whose starting hash is `hash`, from the table `map`, sets each
/// of its entry's value words to `default_value`, and returns the entry's slot,
/// or [`hash_map_missing`] if the key isn't there.
///
/// The same as [`hash_map_erase`], with your own starting hash. Every operation
/// on the table must use the same `hash` for `key`.
public fn hash_map_erase_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    values: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
    default_value: u32,
) -> u32 {
    let slot = erase_key_slot(keys, map, key, hash);
    if slot != hash_map_missing {
        for(var word = 0u; word < map.values_per_entry; word++) {
            (*values)[hash_map_value_index(map, slot, word)] = default_value;
        }
    }
    return slot;
}

/// Removes `key` from the table `map`, leaving its value words as they are,
/// and returns true if this call removed it. Uses
/// [`lowbias32_u32(key)`](nibe_gpu::hash::integer::lowbias32_u32) as the
/// starting hash; see [`hash_map_erase_key_hashed`] to pass your own.
///
/// Use it for a table with no value words, or one whose values are always
/// written by the insert that adds their key, so it needs no values array.
/// When several invocations erase the same key at once, exactly one gets true.
/// Reuse of the entry is as for [`hash_map_erase`]. Invocation-local.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow the module guide.
public fn hash_map_erase_key(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
) -> bool {
    return erase_key_slot(keys, map, key, lowbias32_u32(key)) != hash_map_missing;
}

/// Removes `key`, whose starting hash is `hash`, from the table `map`, leaving
/// its value words as they are, and returns true if this call removed it.
///
/// The same as [`hash_map_erase_key`], with your own starting hash. Every
/// operation on the table must use the same `hash` for `key`.
public fn hash_map_erase_key_hashed(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> bool {
    return erase_key_slot(keys, map, key, hash) != hash_map_missing;
}

// Turns `key`'s entry into an erased entry and returns its slot, or returns
// `hash_map_missing` if the key isn't there or another invocation erased it
// first. Touches only the key words.
fn erase_key_slot(
    keys: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    map: RawWorkgroupHashMap,
    key: u32,
    hash: u32,
) -> u32 {
    let stride = probe_stride(key);
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    while probes < map.capacity {
        let at = map.keys_first + slot;
        let stored = atomicLoad(&(*keys)[at]);
        if stored == probe_empty_key {
            break;
        }

        // Keys are unique in a table, so this is the only entry that can hold
        // `key`. Whoever turns it into an erased entry owns it.
        if stored == key {
            let claim = atomicCompareExchangeWeak(&(*keys)[at], key, probe_erased_key);
            if claim.exchanged {
                return slot;
            }
            // A weak exchange can fail spuriously: retry the same entry.
            if claim.old_value == key {
                continue;
            }
            // Another invocation erased it.
            break;
        }
        slot = probe_next_stride(slot, stride, map.capacity);
        probes++;
    }
    return hash_map_missing;
}
