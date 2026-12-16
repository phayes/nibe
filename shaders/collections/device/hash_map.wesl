// Generated from src/shaders/collections/device/hash_map.wesl.j2. Do not edit.
//! Store `u32` keys and their values in a GPU storage buffer, with concurrent
//! insertion and lookup from many workgroups. Use a map to associate each key
//! with a record, count repeated keys, or keep a set of unique keys.
//!
//! You allocate the buffer and choose a fixed capacity. Entries stay in place
//! while their keys are live.
//!
//! Use [`DeviceHashMap`] for one `u32` value per key. For sets, wider records,
//! custom hashes or direct access to stable entry indices, use
//! [`RawDeviceHashMap`] and manage the value words yourself.
//!
//! ### Store one value per key
//!
//! Bind 2048 atomic words for this example. Call each function in a separate
//! dispatch, in order. Clear with one invocation, then insert and query with
//! as many invocations as needed.
//!
//! ```wesl
//! import nibe_gpu::collections::device::hash_map::{
//!     DeviceHashMap, HashMapValue, device_hash_map_clear, device_hash_map_insert,
//!     device_hash_map_get, hash_map_full,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> table: array<atomic<u32>>;
//! const map = DeviceHashMap(0u, 1024u);
//!
//! fn clear_table() {
//!     device_hash_map_clear(&table, map, 0u, 1u);
//! }
//!
//! fn add_owner(key: u32, owner: u32) -> bool {
//!     return device_hash_map_insert(&table, map, key, owner) != hash_map_full;
//! }
//!
//! fn lookup_owner(key: u32) -> HashMapValue {
//!     return device_hash_map_get(&table, map, key);
//! }
//! ```
//!
//! Record any [`hash_map_full`] result for the host as in the raw example
//! below. A duplicate leaves the winner's value intact. Seeing the key or
//! receiving [`hash_map_present`] does not publish that value to another
//! invocation. Follow "Scheduling operations" below for both interfaces.
//! In particular, give each of these operations its own phase per table:
//!
//! - Clear with [`device_hash_map_clear`].
//! - Insert with [`device_hash_map_insert`] or [`device_hash_map_insert_exclusive`],
//!   choosing just one for the whole phase.
//! - Read with [`device_hash_map_get`] or [`device_hash_map_get_read_only`].
//! - Update existing values with any combination of [`device_hash_map_add`],
//!   [`device_hash_map_exchange`] and [`device_hash_map_compare_exchange`].
//!   Concurrent updates to one key take effect in an unspecified order.
//! - Remove keys with [`device_hash_map_remove`].
//!
//! Repeat phases as needed. To count duplicates during insertion itself,
//! use the raw interface as in "Count occurrences of each key".
//!
//! ### Before you start
//!
//! Use a shader compiler that supports WGSL's `unrestricted_pointer_parameters`
//! language feature: every function in this module takes a pointer to storage.
//! If your compiler lacks that support, `nibe_gpu::collections::hash_probe`
//! provides the layout and probe helpers for writing your own buffer accesses.
//!
//! The usual workflow is three dispatches: clear the table, insert keys and
//! write values, then query the results. Many invocations may insert at once,
//! including invocations inserting the same key. Reading those keys' values
//! must wait until the next dispatch. Insertion and erasure also belong in
//! separate dispatches; the "Scheduling operations" section covers other
//! combinations.
//!
//! ### Allocate and initialize a table
//!
//! Declare a writable table as `var<storage, read_write>` with type
//! `array<atomic<u32>>`. Describe the table's buffer region with
//! [`RawDeviceHashMap(offset, capacity, words_per_entry)`](nibe_gpu::collections::device::hash_map::RawDeviceHashMap).
//! Each entry contains one key word followed by its value words:
//!
//! - `offset` is the buffer index of the first key word, measured in `u32`
//!   words.
//! - `capacity` is the number of entries. It must be a power of two from `1`
//!   through `2147483648`.
//! - `words_per_entry` includes the key word and must be at least `1`. Use `1`
//!   for a set, `2` for a key and one value, or more for several value words.
//!
//! For example,
//! [`RawDeviceHashMap(0u, 1024u, 2u)`](nibe_gpu::collections::device::hash_map::RawDeviceHashMap)
//! uses 2048 words, or 8192 bytes. Its
//! entries are laid out as `key, value, key, value, ...`. Entry `i` starts at
//! word `offset + i * words_per_entry`. There is no header or stored count;
//! use disjoint regions to store several tables in one buffer. This example
//! occupies words `0` through `2047`.
//!
//! The buffer must contain at least `offset + capacity * words_per_entry`
//! words. Its length and all layout calculations must fit in `u32`. Every
//! operation on a table must use the same layout.
//!
//! Before inserting anything, set every key word to
//! [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key)
//! (`0xffffffffu`). A zero-filled buffer is not an empty table: zero is a
//! valid key. [`hash_map_clear`] initializes the key words and fills every value
//! word with a value you choose. You can also initialize the buffer on the
//! host before submitting work that uses it.
//!
//! Keys may range from `0u` through `0xfffffffdu`. The two remaining values
//! are reserved:
//! [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key)
//! marks an unused entry, and
//! [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key)
//! (`0xfffffffeu`) marks a deleted one. Both constants are
//! in `nibe_gpu::collections::hash_probe`. Value words have no reserved values.
//! If your input keys use either reserved value, encode them into the valid
//! range. For example, keys that never equal `0` or `1` can be stored as
//! `key - 2u` and decoded with `key + 2u`. A single table cannot represent all
//! possible `u32` keys.
//!
//! ### Build a map and read its values
//!
//! This example associates each distinct input key with one of its input
//! indices. Duplicate keys share an entry. The invocation that inserts a key
//! first writes its index; every occurrence of that key reads the same index
//! in the query dispatch. The winning index is not necessarily the smallest
//! and may differ between runs.
//!
//! Allocate `table` with 2048 words, `owners` with one word per input key, and
//! `overflow` with one word. Keep these buffers separate from `keys` and from
//! each other. All input keys must be in the valid range described above.
//! Submit these one-dimensional dispatches in order:
//!
//! 1. `clear_table`: 16 workgroups of 64 invocations, one invocation per entry.
//! 2. `insert_keys`: enough workgroups of 64 to cover `keys`.
//! 3. `read_owners`: the same number of workgroups as `insert_keys`.
//!
//! ```wesl
//! import nibe_gpu::collections::device::hash_map::{
//!     RawDeviceHashMap,
//!     hash_map_clear,
//!     hash_map_find,
//!     hash_map_full,
//!     hash_map_insert_if_absent,
//!     hash_map_missing,
//!     hash_map_new,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> table: array<atomic<u32>>;
//! @group(0) @binding(1) var<storage, read> keys: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> owners: array<u32>;
//! @group(0) @binding(3) var<storage, read_write> overflow: atomic<u32>;
//!
//! const map = RawDeviceHashMap(0u, 1024u, 2u);
//!
//! @compute @workgroup_size(64)
//! fn clear_table(@builtin(global_invocation_id) id: vec3u) {
//!     hash_map_clear(&table, map, 0u, id.x, map.capacity);
//!     if id.x == 0u {
//!         atomicStore(&overflow, 0u);
//!     }
//! }
//!
//! @compute @workgroup_size(64)
//! fn insert_keys(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&keys) { return; }
//!     let inserted = hash_map_insert_if_absent(&table, map, keys[id.x]);
//!     if inserted.status == hash_map_full {
//!         atomicStore(&overflow, 1u);
//!         return;
//!     }
//!     if inserted.status == hash_map_new {
//!         atomicStore(&table[inserted.entry_word + 1u], id.x);
//!     }
//! }
//!
//! @compute @workgroup_size(64)
//! fn read_owners(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&keys) { return; }
//!     let entry = hash_map_find(&table, map, keys[id.x]);
//!     if entry == hash_map_missing {
//!         owners[id.x] = hash_map_missing;
//!         return;
//!     }
//!     owners[id.x] = atomicLoad(&table[entry + 1u]);
//! }
//! ```
//!
//! After insertion, `overflow` is `1u` if any key could not be added. The query
//! writes [`hash_map_missing`] for those keys. To retry the whole build, allocate
//! a larger table, update `map`
//! and the clear dispatch's workgroup count to cover its capacity, then
//! clear it and insert the input again.
//!
//! An insert returns [`RawDeviceHashMapInsert`] with one of three statuses:
//!
//! - [`hash_map_new`]: this call added the key.
//! - [`hash_map_present`]: the key was already present, or another invocation
//!   added it. Insertion leaves its value words unchanged.
//! - [`hash_map_full`]: no usable entry remained. `entry_word` is
//!   [`hash_map_missing`] and must not be used to access the buffer.
//!
//! For either successful status, `entry_word` is the buffer index of the key.
//! The first value is at `entry_word + 1u`, the second
//! at `entry_word + 2u`, and so on. When duplicates supply different values,
//! the [`hash_map_new`] branch chooses one writer. Applications that require a
//! particular value must resolve duplicates separately.
//!
//! ### Count occurrences of each key
//!
//! To combine contributions from duplicate keys, initialize the value words
//! before insertion, then use atomic read-modify-write operations. For
//! example, replace `insert_keys` above with this entry point to count keys.
//! Keep the clear dispatch's default value of `0u` and run it before counting.
//!
//! ```wesl
//! @compute @workgroup_size(64)
//! fn count_keys(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&keys) { return; }
//!     let inserted = hash_map_insert_if_absent(&table, map, keys[id.x]);
//!     if inserted.status == hash_map_full {
//!         atomicStore(&overflow, 1u);
//!         return;
//!     }
//!     atomicAdd(&table[inserted.entry_word + 1u], 1u);
//! }
//! ```
//!
//! Both [`hash_map_new`] and [`hash_map_present`] contribute to the count. Do not
//! reset a counter in the `hash_map_new` branch: another invocation may have
//! already incremented it. [`hash_map_insert_if_absent`] never writes value words.
//! The later query dispatch reads the completed counts; for input
//! `[7, 9, 7]`, it produces `[2, 1, 2]`. Counts use `u32` arithmetic and wrap
//! if they exceed `0xffffffffu`.
//!
//! The same pattern works with `atomicMin` and a suitable initial maximum,
//! or `atomicMax` and a suitable initial minimum. Choose either this pattern
//! or the single writer pattern for an insertion phase. Do not mix stores
//! with concurrent accumulation on the same values. Newly available entries
//! must have their initial values from an earlier clear, erase, or host write.
//!
//! ### Look up keys and update values
//!
//! Use [`hash_map_contains`] when you only need a membership test. Use
//! [`hash_map_find`] when you need the entry's value words, and check for
//! [`hash_map_missing`] before indexing the buffer. A table used only as a set
//! needs one word per entry and no value reads or writes.
//!
//! To replace an existing value, find its entry in a separate update dispatch
//! and write the value yourself. Inserting a key that is already present does
//! not replace its value. During updates, give each entry one writer, or use
//! atomic operations to combine writes to individual words. Read the completed
//! values in a later dispatch. Several atomic value words do not form a single
//! atomic record.
//!
//! For a table that will no longer change, bind the same storage as
//! `var<storage, read>` with type `array<u32>` and use
//! [`hash_map_find_read_only`]. It returns the same word index, but value reads
//! use ordinary indexing:
//!
//! ```wesl
//! import nibe_gpu::collections::device::hash_map::{
//!     RawDeviceHashMap, hash_map_find_read_only, hash_map_missing,
//! };
//!
//! @group(0) @binding(0) var<storage, read> frozen: array<u32>;
//!
//! // Reads the two-word table built above. The caller chooses the fallback.
//! fn lookup_owner(key: u32, fallback: u32) -> u32 {
//!     let entry = hash_map_find_read_only(&frozen, RawDeviceHashMap(0u, 1024u, 2u), key);
//!     if entry == hash_map_missing { return fallback; }
//!     return frozen[entry + 1u];
//! }
//! ```
//!
//! Use the read-only binding after the writes have finished, never alongside
//! a writable binding that is changing the table. The read-only lookup
//! functions work in every shader stage. Functions taking a writable buffer
//! work only in compute and fragment shaders.
//!
//! ### Erase keys and reuse entries
//!
//! Run [`hash_map_erase`] in a separate phase from insertion and value access.
//! It removes the key, fills all of that entry's value words with
//! `default_value`, and returns the key word's index. If the key was missing, it returns
//! [`hash_map_missing`]. If several invocations erase the same key, exactly one
//! succeeds; only that invocation may use the returned entry in that phase.
//! The default value has already replaced the old values when the call returns.
//!
//! Deletion leaves an erased marker so searches can still reach keys farther
//! along the same probe sequence. Whether a later insertion can use that
//! entry depends on which insertion function you choose:
//!
//! - [`hash_map_insert_if_absent`] accepts concurrent duplicates but only
//!   claims never-used entries. Deleting keys does not recover capacity for it.
//! - [`hash_map_insert_exclusive`] can reuse erased entries, but you must ensure
//!   each key has only one inserter in the phase. Different keys may still be
//!   inserted concurrently. Do not mix the two insertion functions in one
//!   phase.
//!
//! For example, after filling a four-entry table and erasing one key,
//! [`hash_map_insert_if_absent`] reports [`hash_map_full`] for a new key.
//! [`hash_map_insert_exclusive`] can claim the erased entry. Both functions
//! still return [`hash_map_present`] for a key that remains in the table.
//!
//! To remove everything, call [`hash_map_clear`] in its own phase. Each call
//! clears entry numbers `first`, `first + step`, and so on below `capacity`.
//! Partition those entry numbers among invocations so every entry is cleared
//! exactly once. Pass `step > 0` and keep `capacity - 1 + step` within `u32`.
//! The build example uses one invocation per entry; fewer invocations can
//! clear the table by using their total count as `step`.
//!
//! ### Scheduling operations
//!
//! A phase is a period of table access separated from the next by a dispatch
//! boundary. Finish all earlier accesses before clearing or changing the
//! kind of operation. If only one workgroup uses the table, a
//! `storageBarrier()` reached by every invocation in uniform control flow can
//! separate phases within its dispatch. It cannot synchronize workgroups.
//!
//! For each table, schedule operations as follows:
//!
//! - Clear alone, partitioning entries among callers.
//! - Insert with one insertion function, using either one writer for each
//!   new entry's values or atomic accumulation into prefilled values.
//! - Query keys and read values after the writes have finished.
//! - Update values with one writer per entry or atomic word operations.
//! - Erase without concurrent insertion, value reads, or value updates.
//!
//! Membership checks with [`hash_map_contains`] may accompany any of these
//! except clear. During insertion or erasure they report only what the lookup
//! observed: they may miss a key being inserted or find one about to be
//! erased. They do not establish that a value is ready to read.
//! Disjoint tables have independent phases, even if they share a buffer.
//!
//! These boundaries are necessary because WGSL atomics order accesses to
//! each word separately. Seeing a newly inserted key does not guarantee that
//! its value writes are visible. A ready flag in another word does not
//! publish those writes either. Read values after synchronization, as in the
//! build example.
//!
//! ### Keep entry indices and list keys
//!
//! An entry does not move while it holds its key, so you can save returned
//! word indices for later queries or updates. Treat them as invalid when
//! entering a phase that erases keys, reuses erased entries, or clears the
//! table. An old index may then refer to a different key; even finding the
//! same key there again does not prove that it is the same entry lifetime.
//!
//! To enumerate the map, scan all `capacity` entries in a phase that leaves
//! the table unchanged. Read the key at
//! `offset + slot * words_per_entry` and skip
//! [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) and
//! [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
//! Every remaining entry contains one live key and its
//! values. Insertion timing determines their positions, so sort the result
//! if you need a reproducible order.
//!
//! ### Choose capacity and hashes
//!
//! The map has a fixed capacity and never grows itself. Leave room beyond
//! the expected number of distinct keys: as live and erased entries occupy
//! more of the table, searches take longer. An erased entry still lengthens
//! searches even when exclusive insertion can reuse it. Rebuild by copying
//! live entries into a cleared table when accumulated erasures make lookups
//! too expensive. Clearing the old table alone would discard its live keys.
//!
//! By default, operations hash keys with
//! [`lowbias32`](nibe_gpu::hash::integer::lowbias32) from
//! `nibe_gpu::hash::integer`. Each `_hashed` variant accepts a hash you supply
//! alongside the original key. Use the same hash for a given key in every
//! insert, lookup, and erase. Mix default and `_hashed` calls only when the
//! supplied hash equals `lowbias32(key)`.
//!
//! The low bits of the hash select the first entry: `hash & (capacity - 1u)`.
//! Collisions advance one entry at a time, wrapping to entry zero. If the host
//! builds or reads the table directly, it must use this same hash and probe
//! sequence. Hashes are not stored in the buffer.
//!
//! A search visits at most `capacity` entries. Insertion and erasure may retry
//! a weak compare-exchange at the same entry, so their number of atomic
//! attempts has no fixed bound. No function waits for another invocation to
//! finish writing a value.

import nibe_gpu::collections::hash_probe::{
    probe_empty_key,
    probe_entry_offset,
    probe_erased_key,
    probe_first,
    probe_next
};
import nibe_gpu::hash::integer::lowbias32;

/// Buffer offset, entry capacity, and entry size of a hash table stored in
/// `u32` words. Defines the region occupied by the table, allowing several
/// tables to share one buffer.
///
/// To use an entire dedicated buffer, set `offset` to `0` and choose a
/// power-of-two `capacity` such that `capacity * words_per_entry` equals the
/// buffer's length in words. For example, `RawDeviceHashMap(0u, 1024u, 2u)` fills a
/// 2048-word buffer with entries containing one key and one value.
///
/// Requires `capacity` to be a power of two from `1` to `2147483648`,
/// `words_per_entry` to be at least `1`, and
/// `offset + capacity * words_per_entry` not to exceed the buffer's length in
/// words.
public struct RawDeviceHashMap {
    /// Index of the first word of entry `0` in the buffer.
    offset: u32,

    /// Number of entries.
    capacity: u32,

    /// Number of words in each entry: the key word, then the value words.
    words_per_entry: u32,
}

/// Insertion status and buffer index of the key's entry.
///
/// Check `status` before using `entry_word`: [`hash_map_full`] means no entry
/// was available, and `entry_word` is [`hash_map_missing`]. Otherwise,
/// `entry_word` identifies the key word, with value words immediately after
/// it. Use [`hash_map_new`] to identify the invocation responsible for
/// initializing a new entry's values.
public struct RawDeviceHashMapInsert {
    /// [`hash_map_new`], [`hash_map_present`] or [`hash_map_full`].
    status: u32,

    /// Buffer index of the entry's key word; value word `v` is at
    /// `entry_word + 1 + v`. [`hash_map_missing`] when `status` is
    /// [`hash_map_full`].
    entry_word: u32,
}

/// Insert status: this call added the key. When the inserter writes values,
/// it alone may write the entry's value words in this phase.
public const hash_map_new: u32 = 0u;

/// Insert status: the key was already in the table, or another invocation
/// added it during this call.
public const hash_map_present: u32 = 1u;

/// Insert status: the key is not in the table and the insert found no entry it
/// may use.
public const hash_map_full: u32 = 2u;

/// The entry word returned when a key has no entry: a find that misses, an
/// erase that doesn't remove the key, or a full table.
public const hash_map_missing: u32 = 0xffffffffu;

/// Adds `key` to the table `map` in `buffer` unless it is already there, and
/// returns its entry. Uses
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see
/// [`hash_map_insert_if_absent_hashed`] to pass your own.
///
/// When several invocations insert the same key at once, exactly one gets
/// [`hash_map_new`] and the rest get [`hash_map_present`] with the same entry
/// word. In the same phase, other invocations may only insert with this
/// function, read with [`hash_map_contains`], or update prefilled value words
/// atomically; see the module's "Scheduling operations" section. It never
/// reuses erased entries, so it returns [`hash_map_full`] once no entry on the
/// key's search path has been left unused since the last clear.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
public fn hash_map_insert_if_absent(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
) -> RawDeviceHashMapInsert {
    return hash_map_insert_if_absent_hashed(buffer, map, key, lowbias32(key));
}

/// Adds `key`, whose hash is `hash`, to the table `map` in `buffer` unless it
/// is already there, and returns its entry.
///
/// The same as [`hash_map_insert_if_absent`], with your own hash. Every
/// operation on the table must hash `key` to the same `hash`.
public fn hash_map_insert_if_absent_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
    hash: u32,
) -> RawDeviceHashMapInsert {
    var slot = probe_first(hash, map.capacity);
    var probes = 0u;
    while probes < map.capacity {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        let stored = atomicLoad(&(*buffer)[at]);
        if stored == key {
            return RawDeviceHashMapInsert(hash_map_present, at);
        }

        // Claim a never-used entry. Another invocation may claim it first,
        // possibly with the same key.
        if stored == probe_empty_key {
            let claim = atomicCompareExchangeWeak(&(*buffer)[at], probe_empty_key, key);
            if claim.exchanged {
                return RawDeviceHashMapInsert(hash_map_new, at);
            }
            if claim.old_value == key {
                return RawDeviceHashMapInsert(hash_map_present, at);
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
    return RawDeviceHashMapInsert(hash_map_full, hash_map_missing);
}

/// Adds `key` to the table `map` in `buffer` unless it is already there, and
/// returns its entry, reusing an erased entry where it can. Uses
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see [`hash_map_insert_exclusive_hashed`]
/// to pass your own.
///
/// You must make sure no other invocation inserts `key` in the same phase.
/// In that phase, other invocations may only insert other keys with this
/// function, read with [`hash_map_contains`], or update prefilled value words
/// atomically; see the module's "Scheduling operations" section.
///
/// It looks for `key` along its whole search path first, then takes the first
/// erased or never-used entry on that path. It returns [`hash_map_full`] when
/// no such entry is left when it tries to claim one: the path had none, or
/// concurrent inserts of other keys took them all.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
public fn hash_map_insert_exclusive(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
) -> RawDeviceHashMapInsert {
    return hash_map_insert_exclusive_hashed(buffer, map, key, lowbias32(key));
}

/// Adds `key`, whose hash is `hash`, to the table `map` in `buffer` unless it
/// is already there, and returns its entry, reusing an erased entry where it
/// can.
///
/// The same as [`hash_map_insert_exclusive`], with your own hash. Every
/// operation on the table must hash `key` to the same `hash`.
public fn hash_map_insert_exclusive_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
    hash: u32,
) -> RawDeviceHashMapInsert {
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
            return RawDeviceHashMapInsert(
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
        return RawDeviceHashMapInsert(hash_map_full, hash_map_missing);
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
                return RawDeviceHashMapInsert(hash_map_new, at);
            }
            // A weak exchange can fail spuriously: retry the same entry.
            if claim.old_value == stored {
                continue;
            }
        }
        slot = probe_next(slot, map.capacity);
        probes++;
    }
    return RawDeviceHashMapInsert(hash_map_full, hash_map_missing);
}

/// Returns the buffer index of the key word of `key`'s entry in the table
/// `map` in `buffer`, or [`hash_map_missing`] if the key isn't there. Uses
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see [`hash_map_find_hashed`] to pass your
/// own.
///
/// Value word `v` of the entry is at the result plus `1 + v`. Read value words
/// only in a phase after the one that wrote them; see the module's
/// "Scheduling operations" section. For a table bound read-only, use
/// [`hash_map_find_read_only`].
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
@must_use
public fn hash_map_find(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
) -> u32 {
    return hash_map_find_hashed(buffer, map, key, lowbias32(key));
}

/// Returns the buffer index of the key word of `key`'s entry, whose hash is
/// `hash`, in the table `map` in `buffer`, or [`hash_map_missing`] if the key
/// isn't there.
///
/// The same as [`hash_map_find`], with your own hash. Every operation on the
/// table must hash `key` to the same `hash`.
@must_use
public fn hash_map_find_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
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
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see [`hash_map_contains_hashed`] to pass
/// your own.
///
/// It may share a phase with inserts and erases, but then reports only
/// whether the key's entry held the key when this call read it; see the
/// module's "Scheduling operations" section.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
@must_use
public fn hash_map_contains(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
) -> bool {
    return hash_map_find_hashed(buffer, map, key, lowbias32(key)) != hash_map_missing;
}

/// Returns true if `key`, whose hash is `hash`, is in the table `map` in
/// `buffer`.
///
/// The same as [`hash_map_contains`], with your own hash. Every operation on the
/// table must hash `key` to the same `hash`.
@must_use
public fn hash_map_contains_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
    hash: u32,
) -> bool {
    return hash_map_find_hashed(buffer, map, key, hash) != hash_map_missing;
}

/// Removes `key` from the table `map` in `buffer`, sets each of its entry's
/// value words to `default_value`, and returns the entry's key word index.
/// Returns [`hash_map_missing`] if the key isn't there. Uses
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see [`hash_map_erase_hashed`] to pass your
/// own.
///
/// When several invocations erase the same key at once, exactly one gets the
/// entry and writes `default_value`; the rest get `hash_map_missing`. Only that
/// invocation may use the entry's value words in this phase. A later
/// [`hash_map_insert_exclusive`] can reuse the entry;
/// [`hash_map_insert_if_absent`] cannot. See "Erase keys and reuse entries".
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
public fn hash_map_erase(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
    default_value: u32,
) -> u32 {
    return hash_map_erase_hashed(buffer, map, key, lowbias32(key), default_value);
}

/// Removes `key`, whose hash is `hash`, from the table `map` in `buffer`, sets
/// each of its entry's value words to `default_value`, and returns the entry's
/// key word index, or [`hash_map_missing`] if the key isn't there.
///
/// The same as [`hash_map_erase`], with your own hash. Every operation on the
/// table must hash `key` to the same `hash`.
public fn hash_map_erase_hashed(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    key: u32,
    hash: u32,
    default_value: u32,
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
                    atomicStore(&(*buffer)[at + word], default_value);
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
/// to [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key),
/// and each of their value words to `default_value`.
///
/// Spread a clear over many invocations by giving each a different `first`
/// and the same `step`, such as its global invocation index and the number of
/// invocations. Together the calls must cover every entry, each exactly once,
/// for the table to be empty. Clearing must have a phase of its own; see the
/// module's "Scheduling operations" section.
///
/// Requires `step > 0` and `capacity - 1 + step` to fit in `u32`.
/// `map` must follow "Allocate and initialize a table" in the module guide.
public fn hash_map_clear(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: RawDeviceHashMap,
    default_value: u32,
    first: u32,
    step: u32,
) {
    for(var slot = first; slot < map.capacity; slot += step) {
        let at = probe_entry_offset(map.offset, slot, map.words_per_entry);
        atomicStore(&(*buffer)[at], probe_empty_key);
        for(var word = 1u; word < map.words_per_entry; word++) {
            atomicStore(&(*buffer)[at + word], default_value);
        }
    }
}

/// Returns the buffer index of the key word of `key`'s entry in the table
/// `map` in a read-only `buffer`, or [`hash_map_missing`] if the key isn't
/// there. Uses
/// [`lowbias32(key)`](nibe_gpu::hash::integer::lowbias32) as the hash;
/// see
/// [`hash_map_find_read_only_hashed`] to pass your own.
///
/// Use it on a table bound as `var<storage, read>` once no phase changes it:
/// built in an earlier dispatch, or on the host. Don't use it through a second
/// binding of the same buffer while another binding changes the table.
///
/// `key` must not equal
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) or
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key).
/// `map` must follow "Allocate and initialize a table" in the module guide.
@must_use
public fn hash_map_find_read_only(
    buffer: ptr<storage, array<u32>, read>,
    map: RawDeviceHashMap,
    key: u32,
) -> u32 {
    return hash_map_find_read_only_hashed(buffer, map, key, lowbias32(key));
}

/// Returns the buffer index of the key word of `key`'s entry, whose hash is
/// `hash`, in the table `map` in a read-only `buffer`, or [`hash_map_missing`]
/// if the key isn't there.
///
/// The same as [`hash_map_find_read_only`], with your own hash. Every operation
/// on the table must hash `key` to the same `hash`.
@must_use
public fn hash_map_find_read_only_hashed(
    buffer: ptr<storage, array<u32>, read>,
    map: RawDeviceHashMap,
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

/// Describes a fixed-capacity map of `u32` keys to `u32` values in the same
/// [WGSL layout](https://www.w3.org/TR/WGSL/#memory-layouts) as
/// [`RawDeviceHashMap(offset, capacity, 2u)`](nibe_gpu::collections::device::hash_map::RawDeviceHashMap).
/// Each entry occupies two consecutive 4-byte words, key first.
/// Provide at least `offset + 2 * capacity` words, with the total fitting in
/// `u32`. Use the same region and default hash throughout the table's lifetime.
///
/// Initialize with [`device_hash_map_clear`] or supply a [`RawDeviceHashMap`]
/// with the two-word layout above. Use
/// [`probe_empty_key`](nibe_gpu::collections::hash_probe::probe_empty_key) for unused keys,
/// [`probe_erased_key`](nibe_gpu::collections::hash_probe::probe_erased_key) for deletions
/// and [`lowbias32`](nibe_gpu::hash::integer::lowbias32) with linear probing
/// as described in "Choose capacity and hashes".
/// Every `device_hash_map_*` operation requires keys in `0u` through
/// `0xfffffffdu`. Values may use all 32 bits. Follow the module's phase
/// rules. Writable storage requires a compute or fragment shader.
public struct DeviceHashMap {
    /// Index of the first key in words from the start of the buffer.
    offset: u32,
    /// Number of entries, a power of two of at least 1.
    capacity: u32,
}

/// Result of a lookup or atomic update. Check `found` to distinguish a
/// missing key from a stored zero.
public struct HashMapValue {
    /// Whether the key was present.
    found: bool,
    /// Value observed before any update by this call, or zero on a miss.
    value: u32,
}

@must_use fn raw_map(map: DeviceHashMap) -> RawDeviceHashMap {
    return RawDeviceHashMap(map.offset, map.capacity, 2u);
}

/// Clears entries `first`, `first + step`, ... below `map.capacity` in
/// `buffer`, marking keys empty and zeroing values. As for [`hash_map_clear`],
/// partition entries exactly once in a dedicated phase with positive `step`
/// and `map.capacity - 1 + step` fitting in `u32`.
public fn device_hash_map_clear(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    first: u32,
    step: u32,
) {
    hash_map_clear(buffer, raw_map(map), 0u, first, step);
}

/// Adds `key` with `value` to `map` in `buffer`, returning [`hash_map_new`].
/// Returns [`hash_map_present`] without replacing an existing value, or
/// [`hash_map_full`] if the key is absent and no usable entry remains.
/// Read or update values only in a later phase.
/// Concurrent duplicates are allowed. If insertion succeeds, exactly one
/// caller stores its value and the others get [`hash_map_present`]. Erased
/// entries count as occupied. Use [`device_hash_map_insert_exclusive`] in
/// a separate phase to reclaim them.
public fn device_hash_map_insert(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
    value: u32,
) -> u32 {
    let result = hash_map_insert_if_absent(buffer, raw_map(map), key);
    if result.status == hash_map_new {
        atomicStore(&(*buffer)[result.entry_word + 1u], value);
    }
    return result.status;
}

/// Adds `key` with `value` to `map` in `buffer`, returning [`hash_map_new`].
/// Returns [`hash_map_present`] without replacing an existing value, or
/// [`hash_map_full`] if the key is absent and no usable entry remains.
/// Read or update values only in a later phase.
/// Each key must have at most one inserter in this phase. Different keys
/// can compete for empty and erased entries.
public fn device_hash_map_insert_exclusive(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
    value: u32,
) -> u32 {
    let result = hash_map_insert_exclusive(buffer, raw_map(map), key);
    if result.status == hash_map_new {
        atomicStore(&(*buffer)[result.entry_word + 1u], value);
    }
    return result.status;
}

/// Returns the value of `key` in `map` in `buffer` during a query phase.
/// Finish all writes before querying. See [`device_hash_map_get_read_only`]
/// for a read-only binding.
@must_use
public fn device_hash_map_get(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
) -> HashMapValue {
    let entry = hash_map_find(buffer, raw_map(map), key);
    if entry == hash_map_missing {
        return HashMapValue(false, 0u);
    }

    return HashMapValue(true, atomicLoad(&(*buffer)[entry + 1u]));
}

/// Atomically adds `value` to the value of `key` in `map` in `buffer`,
/// wrapping modulo 2^32.
/// Returns the old value. A missing key leaves the table unchanged and
/// returns `found = false`. Concurrent updates require a phase with fixed keys.
public fn device_hash_map_add(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
    value: u32,
) -> HashMapValue {
    let entry = hash_map_find(buffer, raw_map(map), key);
    if entry == hash_map_missing {
        return HashMapValue(false, 0u);
    }

    return HashMapValue(true, atomicAdd(&(*buffer)[entry + 1u], value));
}

/// Atomically replaces the value of `key` in `map` in `buffer` with `value`.
/// Returns the old value. A missing key leaves the table unchanged and
/// returns `found = false`. Concurrent updates require a phase with fixed keys.
public fn device_hash_map_exchange(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
    value: u32,
) -> HashMapValue {
    let entry = hash_map_find(buffer, raw_map(map), key);
    if entry == hash_map_missing {
        return HashMapValue(false, 0u);
    }

    return HashMapValue(true, atomicExchange(&(*buffer)[entry + 1u], value));
}

/// Atomically replaces the value of `key` in `map` in `buffer` with `value`
/// exactly when `result.found && result.value == expected`. Retries spurious
/// failures without a fixed bound.
/// Returns the old value. A missing key leaves the table unchanged and
/// returns `found = false`. Concurrent updates require a phase with fixed keys.
public fn device_hash_map_compare_exchange(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
    expected: u32,
    value: u32,
) -> HashMapValue {
    let entry = hash_map_find(buffer, raw_map(map), key);
    if entry == hash_map_missing {
        return HashMapValue(false, 0u);
    }

    var attempt = atomicCompareExchangeWeak(&(*buffer)[entry + 1u], expected, value);
    while !attempt.exchanged && attempt.old_value == expected {
        attempt = atomicCompareExchangeWeak(&(*buffer)[entry + 1u], expected, value);
    }
    return HashMapValue(true, attempt.old_value);
}

/// Returns the value of `key` in `map` through a read-only binding of
/// `buffer`. Use in any shader stage after all writes have finished.
@must_use
public fn device_hash_map_get_read_only(
    buffer: ptr<storage, array<u32>, read>,
    map: DeviceHashMap,
    key: u32,
) -> HashMapValue {
    let entry = hash_map_find_read_only(buffer, raw_map(map), key);
    if entry == hash_map_missing {
        return HashMapValue(false, 0u);
    }
    return HashMapValue(true, (*buffer)[entry + 1u]);
}

/// Removes `key` from `map` in `buffer` and zeros its value. Only the caller
/// that removed the key gets `true`. Run removals in their own phase.
/// Only [`device_hash_map_insert_exclusive`] can reuse the entry before clear.
public fn device_hash_map_remove(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    map: DeviceHashMap,
    key: u32,
) -> bool {
    return hash_map_erase(buffer, raw_map(map), key, 0u) != hash_map_missing;
}
