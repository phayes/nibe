// Generated from src/shaders/collections/hash_map.wesl.j2. Do not edit.
//! A concurrent [hash table](https://en.wikipedia.org/wiki/Hash_table) of
//! `u32` keys in a storage buffer you own. Many invocations, from any
//! workgroups, can insert, find and erase keys at once.
//!
//! Each key has an entry of one or more `u32` words. The table manages the
//! key word; the words after it hold the key's value, which you read and write
//! yourself. An entry never moves while it holds its key, so the functions
//! return its position in the buffer and you work with the value words
//! directly.
//!
//! Every function here takes a pointer to the buffer, which needs WGSL's
//! `unrestricted_pointer_parameters` language feature and a compiler that
//! supports it. Enable the WESL flag of the same name to make the module's
//! declarations available. Without it, `nibe_gpu::collections::hash_probe`
//! gives the same layout as value-level helpers, for writing the loops
//! yourself.
//!
//! ### Table layout
//!
//! A `HashMap` describes where a table lives in the buffer:
//!
//! - It has `capacity` entries, a power of two from `1` to `2147483648`.
//! - Each entry is `words_per_entry` consecutive `u32` words, at least `1`.
//!   Entry `i` starts at word `offset + i * words_per_entry`.
//! - Word 0 of an entry is the key. Value word `v` of an entry whose key word
//!   is at `entry_word` is at `entry_word + 1 + v`. A set needs no value words.
//! - `offset + capacity * words_per_entry` must not exceed the buffer's length
//!   in words, which must fit in `u32`.
//!
//! Nibe keeps no header in the buffer, so one buffer can hold several tables,
//! and the words around a table are yours.
//!
//! Before first use, set every key word to `probe_empty_key` (`0xffffffff`),
//! either on the host or with `hash_map_clear`, and make that write visible
//! with a dispatch boundary. Keys must not equal `probe_empty_key` or
//! `probe_erased_key` (`0xfffffffe`), which mark entries that have never held
//! a key and entries whose key was erased. Both are in `hash_probe`.
//!
//! ### Hashes
//!
//! A key's search starts at the entry its hash picks and moves forward one
//! entry at a time, wrapping from the last entry to entry `0`
//! ([linear probing](https://en.wikipedia.org/wiki/Linear_probing)). The table
//! holds no hashes, so every operation on a table must hash each key the same
//! way. The functions without a hash parameter use `lowbias32_u32` from
//! `nibe_gpu::hash::integer`. The `_hashed` functions take your own hash
//! instead. Mixing the two is only correct when your hash of every key equals
//! `lowbias32_u32(key)`. A host that builds or reads a table must hash and
//! probe the same way.
//!
//! ### Phases
//!
//! WGSL atomics are relaxed, and no fence orders storage accesses across
//! workgroups. So the operations that change a table are grouped into phases,
//! separated by a dispatch boundary. Within one workgroup, when only that
//! workgroup uses the table, `storageBarrier()` also separates phases.
//!
//! This table lists which operations may run in the same phase on one table.
//! Different tables are independent, even in the same buffer.
//!
//! | | Contains | Find and read value | Insert if absent | Insert exclusive | Erase | Update value | Clear |
//! | --- | --- | --- | --- | --- | --- | --- | --- |
//! | Contains | yes | yes | membership only | membership only | membership only | yes | no |
//! | Find and read value | yes | yes | no | no | no | no | no |
//! | Insert if absent | membership only | no | yes | no | no | atomic, on prefilled words | no |
//! | Insert exclusive | membership only | no | no | yes, one per key | no | atomic, on prefilled words | no |
//! | Erase | membership only | no | no | no | yes | no | no |
//! | Update value | yes | no | atomic, on prefilled words | atomic, on prefilled words | no | atomic words, or one owner per entry | no |
//! | Clear | no | no | no | no | no | no | partitioned |
//!
//! - "Contains" is `hash_map_contains`. "Find and read value" is
//!   `hash_map_find` or `hash_map_find_read_only` followed by reads of the
//!   entry's value words.
//! - "Membership only": `hash_map_contains` reports the key word as it was when
//!   read. It can miss a key being inserted at the same time, or report one
//!   about to be erased, and it says nothing about the value.
//! - "Update value" means atomic operations on single value words, or one
//!   invocation owning all of an entry's value words. It gives no consistent
//!   view of several value words.
//! - "Atomic, on prefilled words": while keys are being inserted, an
//!   invocation may update the value words of the entry its insert returned
//!   with atomic read-modify-writes such as `atomicAdd`, as long as those words
//!   held a known value before the phase began and nobody stores to them in
//!   the phase. See "Values become visible in the next phase" below.
//! - "Insert exclusive: yes, one per key": invocations may run
//!   `hash_map_insert_exclusive` at once as long as no two of them insert the
//!   same key.
//! - "Clear: partitioned": the invocations clearing a table together must each
//!   clear different entries. Clear also needs every earlier access finished
//!   before it starts, and synchronization after it.
//!
//! ### Values become visible in the next phase
//!
//! A key word and a value word are separate atomic locations, and WGSL orders
//! each location on its own. Another invocation can see a newly inserted key
//! before its value, or with the value an erased key left behind. Writing a
//! "ready" flag in another word does not fix this. An insert phase can fill
//! values in one of two ways, but not both in one phase:
//!
//! - The inserter writes the value. Only the invocation that got
//!   `hash_map_new` writes the entry's value words, with any stores. Other
//!   invocations read them in a later phase.
//! - Everyone updates prefilled values atomically. The value words already
//!   hold a known value when the phase starts: a fill from `hash_map_clear` or
//!   `hash_map_erase`, or one the host wrote. Every invocation that inserts the
//!   key, whether it gets `hash_map_new` or `hash_map_present`, updates them
//!   with atomic read-modify-writes, such as `atomicAdd` to count a key's
//!   occurrences or `atomicMin` to keep its smallest value. Nobody stores to
//!   them in the phase. Inserts never write value words, so no update is lost.
//!   The totals are complete in the next phase.
//!
//! ### Entry lifetime
//!
//! The entry word a function returns stays valid until the next phase that
//! erases keys, reuses erased entries, or clears the table. Until then the
//! entry holds the same key. After it, the entry may hold another key, and
//! seeing the same key there again does not prove the entry was never reused.
//! The invocation that inserted a key may use the entry at once.
//!
//! ### Full tables and erased entries
//!
//! An insert reports `hash_map_full` when it finds no entry it may use on the
//! key's search path, which covers the whole table. `hash_map_insert_if_absent`
//! uses only entries that have never held a key; `hash_map_insert_exclusive`
//! also reuses erased ones.
//!
//! Erased entries keep their place until the table is cleared. A search for a
//! missing key runs to the first never-used entry, so its cost grows with live
//! and erased entries together. If you erase keys, count both and rebuild the
//! table when they pass a limit you choose. Correctness doesn't depend on how
//! full the table is; speed does.
//!
//! ### Entry positions depend on timing
//!
//! When keys collide, the order in which concurrent inserts reach an entry
//! decides which key takes it. So which entry a key lands in, and the order of
//! keys in the buffer, can change from one run to the next with the same
//! input. Don't rely on either when you need reproducible output.
//!
//! ### Listing the keys
//!
//! To list a table's keys, read every entry's key word and skip
//! `probe_empty_key` and `probe_erased_key`; the rest are the live keys, each
//! once. Do it in a phase that doesn't change the table. Compact the result
//! with `nibe_gpu::collectives::allocate`, or sort it if you need a fixed
//! order.
//!
//! ### Keys that collide with the reserved values
//!
//! Keys must not equal `0xffffffff` or `0xfffffffe`, so a table holds at most
//! `2^32 - 2` different keys, and keys below `0xfffffffe` need no change.
//! Keys that can take any `u32` value don't all fit: give up two of them. For
//! example, if your keys never equal `0` or `1`, store `key - 2`, which maps
//! `2` to `0xffffffff` onto `0` to `0xfffffffd`, and add `2` back when you
//! list the keys.
//!
//! ### Shader stages
//!
//! The functions that take a `read_write` buffer work in compute and fragment
//! shaders, but not vertex shaders, which can't write storage buffers.
//! `hash_map_find_read_only` and `hash_map_find_read_only_hashed` work in
//! every stage.
//!
//! ### Progress
//!
//! An insert or erase retries a compare-exchange that fails spuriously at the
//! same entry, so it visits at most `capacity` entries, but the number of
//! retries has no fixed bound. No function waits for another invocation.
//!
//! ### Example
//!
//! This pair of entry points keeps, for each distinct key, the index of the
//! invocation that first inserted it. The table has 1024 two-word entries
//! starting at word 0, with every key word set to `0xffffffff` beforehand.
//!
//! ```wesl
//! import nibe_gpu::collections::hash_map::{
//!     HashMap,
//!     hash_map_find,
//!     hash_map_insert_if_absent,
//!     hash_map_new,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> table: array<atomic<u32>>;
//! @group(0) @binding(1) var<storage, read> keys: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> owners: array<u32>;
//!
//! const map = HashMap(0u, 1024u, 2u);
//!
//! // First dispatch: insert every key. Only the inserter writes the value.
//! @compute @workgroup_size(64)
//! fn insert_keys(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&keys) { return; }
//!     let inserted = hash_map_insert_if_absent(&table, map, keys[id.x]);
//!     if inserted.status == hash_map_new {
//!         atomicStore(&table[inserted.entry_word + 1u], id.x);
//!     }
//! }
//!
//! // Second dispatch: the values written above are now visible.
//! @compute @workgroup_size(64)
//! fn read_owners(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&keys) { return; }
//!     let entry = hash_map_find(&table, map, keys[id.x]);
//!     owners[id.x] = atomicLoad(&table[entry + 1u]);
//! }
//! ```
//!
//! The example ignores `hash_map_full`, and `read_owners` assumes every key
//! was inserted. Check both when the table can fill.

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::hash_probe::{
    probe_empty_key,
    probe_entry_offset,
    probe_erased_key,
    probe_first,
    probe_next
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::hash::integer::lowbias32_u32;

/// Where a hash table lives in a buffer of `u32` words.
///
/// Requires `capacity` to be a power of two from `1` to `2147483648`,
/// `words_per_entry` to be at least `1`, and
/// `offset + capacity * words_per_entry` not to exceed the buffer's length in
/// words.
@if(unrestricted_pointer_parameters)
public struct HashMap {
    /// Index of the first word of entry `0` in the buffer.
    offset: u32,

    /// Number of entries.
    capacity: u32,

    /// Number of words in each entry: the key word, then the value words.
    words_per_entry: u32,
}

/// What an insert did, and where the key's entry is.
@if(unrestricted_pointer_parameters)
public struct HashMapInsert {
    /// `hash_map_new`, `hash_map_present` or `hash_map_full`.
    status: u32,

    /// Buffer index of the entry's key word; value word `v` is at
    /// `entry_word + 1 + v`. `hash_map_missing` when `status` is
    /// `hash_map_full`.
    entry_word: u32,
}

/// Insert status: this call added the key. When the inserter writes values,
/// it alone may write the entry's value words in this phase.
@if(unrestricted_pointer_parameters)
public const hash_map_new: u32 = 0u;

/// Insert status: the key was already in the table, or another invocation
/// added it during this call.
@if(unrestricted_pointer_parameters)
public const hash_map_present: u32 = 1u;

/// Insert status: the key is not in the table and the insert found no entry it
/// may use.
@if(unrestricted_pointer_parameters)
public const hash_map_full: u32 = 2u;

/// The entry word returned when a key has no entry: a find that misses, an
/// erase that doesn't remove the key, or a full table.
@if(unrestricted_pointer_parameters)
public const hash_map_missing: u32 = 0xffffffffu;

/// Adds `key` to the table `map` in `buffer` unless it is already there, and
/// returns its entry. Uses `lowbias32_u32(key)` as the hash; see
/// `hash_map_insert_if_absent_hashed` to pass your own.
///
/// When several invocations insert the same key at once, exactly one gets
/// `hash_map_new` and the rest get `hash_map_present` with the same entry
/// word. In the same phase, other invocations may only insert with this
/// function, read with `hash_map_contains`, or update prefilled value words
/// atomically; see the module's "Phases" section. It never reuses
/// erased entries, so it returns `hash_map_full` once no entry on the key's
/// search path has been left unused since the last clear.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_if_absent(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
) -> HashMapInsert {
    return hash_map_insert_if_absent_hashed(buffer, map, key, lowbias32_u32(key));
}

/// Adds `key`, whose hash is `hash`, to the table `map` in `buffer` unless it
/// is already there, and returns its entry.
///
/// The same as `hash_map_insert_if_absent`, with your own hash. Every
/// operation on the table must hash `key` to the same `hash`. Requires the
/// WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_if_absent_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    hash: u32,
) -> HashMapInsert {
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    while probes < map.capacity {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = atomicLoad(&(*buffer)[at]);
        if stored == key {
            return HashMapInsert(hash_map_present, at);
        }

        // Claim a never-used entry. Another invocation may claim it first,
        // possibly with the same key.
        if stored == probe_empty_key {
            let claim = atomicCompareExchangeWeak(&(*buffer)[at], probe_empty_key, key);
            if claim.exchanged {
                return HashMapInsert(hash_map_new, at);
            }
            if claim.old_value == key {
                return HashMapInsert(hash_map_present, at);
            }
            // A weak exchange can fail spuriously: retry the same entry, so
            // the key never lands after an entry that is still empty.
            if claim.old_value == probe_empty_key {
                continue;
            }
        }
        slot = probe_next(slot, map.capacity);
        probes++;
    }
    return HashMapInsert(hash_map_full, hash_map_missing);
}

/// Adds `key` to the table `map` in `buffer` unless it is already there, and
/// returns its entry, reusing an erased entry where it can. Uses
/// `lowbias32_u32(key)` as the hash; see `hash_map_insert_exclusive_hashed`
/// to pass your own.
///
/// You must make sure no other invocation inserts `key` in the same phase.
/// In that phase, other invocations may only insert other keys with this
/// function, read with `hash_map_contains`, or update prefilled value words
/// atomically; see the module's "Phases" section.
///
/// It looks for `key` along its whole search path first, then takes the first
/// erased or never-used entry on that path. It returns `hash_map_full` when no
/// such entry is left when it tries to claim one: the path had none, or
/// concurrent inserts of other keys took them all.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_exclusive(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
) -> HashMapInsert {
    return hash_map_insert_exclusive_hashed(buffer, map, key, lowbias32_u32(key));
}

/// Adds `key`, whose hash is `hash`, to the table `map` in `buffer` unless it
/// is already there, and returns its entry, reusing an erased entry where it
/// can.
///
/// The same as `hash_map_insert_exclusive`, with your own hash. Every
/// operation on the table must hash `key` to the same `hash`. Requires the
/// WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_insert_exclusive_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    hash: u32,
) -> HashMapInsert {
    // Search the path for the key, noting the first entry an insert could
    // use. The key can't lie past a never-used entry, so stop there.
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    var free_slot = map.capacity;
    var free_probes = 0u;
    while probes < map.capacity {
        let stored =
            atomicLoad(&(*buffer)[probe_entry_offset(map.offset, slot, map.words_per_entry)]);
        if stored == key {
            return HashMapInsert(
                    hash_map_present,
                    probe_entry_offset(map.offset, slot, map.words_per_entry),
                );
        }
        let usable = stored == probe_empty_key || stored == probe_erased_key;
        if usable && free_slot == map.capacity {
            free_slot = slot;
            free_probes = probes;
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next(slot, map.capacity);
        probes++;
    }
    if free_slot == map.capacity {
        return HashMapInsert(hash_map_full, hash_map_missing);
    }

    // Claim the first usable entry. Concurrent inserts of other keys may
    // take it first; then move on along the path. Nothing erases in this
    // phase, so the live entries skipped before `free_slot` stay live.
    slot = free_slot;
    probes = free_probes;
    while probes < map.capacity {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = atomicLoad(&(*buffer)[at]);
        if stored == probe_empty_key || stored == probe_erased_key {
            let claim = atomicCompareExchangeWeak(&(*buffer)[at], stored, key);
            if claim.exchanged {
                return HashMapInsert(hash_map_new, at);
            }
            // A weak exchange can fail spuriously: retry the same entry.
            if claim.old_value == stored {
                continue;
            }
        }
        slot = probe_next(slot, map.capacity);
        probes++;
    }
    return HashMapInsert(hash_map_full, hash_map_missing);
}

/// Returns the buffer index of the key word of `key`'s entry in the table
/// `map` in `buffer`, or `hash_map_missing` if the key isn't there. Uses
/// `lowbias32_u32(key)` as the hash; see `hash_map_find_hashed` to pass your
/// own.
///
/// Value word `v` of the entry is at the result plus `1 + v`. Read value words
/// only in a phase after the one that wrote them; see the module's "Values
/// become visible in the next phase" section. For a table
/// bound read-only, use `hash_map_find_read_only`.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_find(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
) -> u32 {
    return hash_map_find_hashed(buffer, map, key, lowbias32_u32(key));
}

/// Returns the buffer index of the key word of `key`'s entry, whose hash is
/// `hash`, in the table `map` in `buffer`, or `hash_map_missing` if the key
/// isn't there.
///
/// The same as `hash_map_find`, with your own hash. Every operation on the
/// table must hash `key` to the same `hash`. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_find_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    hash: u32,
) -> u32 {
    var slot = probe_first(hash, map.capacity);
    for(var probes = 0u; probes < map.capacity; probes++) {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = atomicLoad(&(*buffer)[at]);
        if stored == key {
            return at;
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next(slot, map.capacity);
    }
    return hash_map_missing;
}

/// Returns true if `key` is in the table `map` in `buffer`. Uses
/// `lowbias32_u32(key)` as the hash; see `hash_map_contains_hashed` to pass
/// your own.
///
/// It may share a phase with inserts and erases, but then reports only
/// whether the key's entry held the key when this call read it; see the
/// module's "Phases" section.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_contains(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
) -> bool {
    return hash_map_find_hashed(buffer, map, key, lowbias32_u32(key)) != hash_map_missing;
}

/// Returns true if `key`, whose hash is `hash`, is in the table `map` in
/// `buffer`.
///
/// The same as `hash_map_contains`, with your own hash. Every operation on the
/// table must hash `key` to the same `hash`. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_contains_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    hash: u32,
) -> bool {
    return hash_map_find_hashed(buffer, map, key, hash) != hash_map_missing;
}

/// Removes `key` from the table `map` in `buffer`, sets each of its entry's
/// value words to `fill`, and returns the entry's key word index. Returns
/// `hash_map_missing` if the key isn't there. Uses `lowbias32_u32(key)` as the
/// hash; see `hash_map_erase_hashed` to pass your own.
///
/// When several invocations erase the same key at once, exactly one gets the
/// entry and writes `fill`; the rest get `hash_map_missing`. Only that
/// invocation may use the entry's value words in this phase. Erased entries
/// stay in use until the table is cleared; see the module's "Full tables and
/// erased entries" section.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_erase(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    fill: u32,
) -> u32 {
    return hash_map_erase_hashed(buffer, map, key, lowbias32_u32(key), fill);
}

/// Removes `key`, whose hash is `hash`, from the table `map` in `buffer`, sets
/// each of its entry's value words to `fill`, and returns the entry's key word
/// index, or `hash_map_missing` if the key isn't there.
///
/// The same as `hash_map_erase`, with your own hash. Every operation on the
/// table must hash `key` to the same `hash`. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_erase_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    key: u32,
    hash: u32,
    fill: u32,
) -> u32 {
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    while probes < map.capacity {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = atomicLoad(&(*buffer)[at]);
        if stored == probe_empty_key {
            break;
        }

        // Keys are unique in a table, so this is the only entry that can
        // hold `key`. Whoever turns it into an erased entry owns it.
        if stored == key {
            let claim = atomicCompareExchangeWeak(&(*buffer)[at], key, probe_erased_key);
            if claim.exchanged {
                for(var word = 1u; word < map.words_per_entry; word++) {
                    atomicStore(&(*buffer)[at + word], fill);
                }
                return at;
            }
            // A weak exchange can fail spuriously: retry the same entry.
            if claim.old_value == key {
                continue;
            }
            // Another invocation erased it.
            break;
        }
        slot = probe_next(slot, map.capacity);
        probes++;
    }
    return hash_map_missing;
}

/// Empties part of the table `map` in `buffer`: sets the key word of each of
/// entries `first`, `first + step`, `first + 2 * step`, ... below `capacity`
/// to `probe_empty_key`, and each of their value words to `fill`.
///
/// Spread a clear over many invocations by giving each a different `first`
/// and the same `step`, such as its global invocation index and the number of
/// invocations. Together the calls must cover every entry, each exactly once,
/// for the table to be empty. Clearing must have a phase of its own; see the
/// module's "Phases" section.
///
/// Requires `step > 0` and `capacity - 1 + step` to fit in `u32`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn hash_map_clear(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: HashMap,
    fill: u32,
    first: u32,
    step: u32,
) {
    for(var slot = first; slot < map.capacity; slot += step) {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        atomicStore(&(*buffer)[at], probe_empty_key);
        for(var word = 1u; word < map.words_per_entry; word++) {
            atomicStore(&(*buffer)[at + word], fill);
        }
    }
}

/// Returns the buffer index of the key word of `key`'s entry in the table
/// `map` in a read-only `buffer`, or `hash_map_missing` if the key isn't
/// there. Uses `lowbias32_u32(key)` as the hash; see
/// `hash_map_find_read_only_hashed` to pass your own.
///
/// Use it on a table bound as `var<storage, read>` once no phase changes it:
/// built in an earlier dispatch, or on the host. Don't use it through a second
/// binding of the same buffer while another binding changes the table.
///
/// `key` must not equal `probe_empty_key` or `probe_erased_key`.
/// `map` must describe the table as the module's "Table layout" section sets
/// out. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_find_read_only(
    buffer: ptr<storage, array<u32>, read>,
    map: HashMap,
    key: u32,
) -> u32 {
    return hash_map_find_read_only_hashed(buffer, map, key, lowbias32_u32(key));
}

/// Returns the buffer index of the key word of `key`'s entry, whose hash is
/// `hash`, in the table `map` in a read-only `buffer`, or `hash_map_missing`
/// if the key isn't there.
///
/// The same as `hash_map_find_read_only`, with your own hash. Every operation
/// on the table must hash `key` to the same `hash`. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn hash_map_find_read_only_hashed(
    buffer: ptr<storage, array<u32>, read>,
    map: HashMap,
    key: u32,
    hash: u32,
) -> u32 {
    var slot = probe_first(hash, map.capacity);
    for(var probes = 0u; probes < map.capacity; probes++) {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = (*buffer)[at];
        if stored == key {
            return at;
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next(slot, map.capacity);
    }
    return hash_map_missing;
}
