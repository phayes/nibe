// Generated from src/shaders/collections/device/hash_map.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::hash_map::{
    RawDeviceHashMap,
    hash_map_clear,
    hash_map_contains,
    hash_map_contains_hashed,
    hash_map_erase,
    hash_map_erase_hashed,
    hash_map_find,
    hash_map_find_hashed,
    hash_map_find_read_only,
    hash_map_find_read_only_hashed,
    hash_map_insert_exclusive,
    hash_map_insert_exclusive_hashed,
    hash_map_insert_if_absent,
    hash_map_insert_if_absent_hashed,
    hash_map_missing,
    hash_map_new,
    hash_map_present
};
import workgroup::context::WORKGROUP_SIZE;

// The table buffer is filled with 0xffffffff (the empty key) unless a test
// says otherwise. `records` holds per-lane results and counters, starting at 0.
@group(1) @binding(0)
var<storage, read_write> table: array<atomic<u32>>;
@group(1) @binding(1)
var<storage, read_write> records: array<atomic<u32>>;
@group(1) @binding(2)
var<storage, read> frozen: array<u32>;

const empty = 0xffffffffu;
const erased = 0xfffffffeu;

// Four two-word entries in words 2 to 9 of a 12-word buffer. Entry `i`'s key
// word is word `2 + 2 * i`: 2, 4, 6, 8.
const small = RawDeviceHashMap(2u, 4u, 2u);

// Eight three-word entries in words 4 to 27 of a 32-word buffer. Entry `i`'s
// key word is word `4 + 3 * i`.
const wide = RawDeviceHashMap(4u, 8u, 3u);

// 2048 one-word entries in words 8 to 2055 of a 2064-word buffer, enough for
// two keys per lane at the largest workgroup size.
const big = RawDeviceHashMap(8u, 2048u, 1u);

// `records` layout for lane tests: one result word per lane from word 0, a
// second per lane from word 1024, and counters from word 2048.
const second_result = 1024u;
const counter = 2048u;

fn key_at(map: RawDeviceHashMap, slot: u32) -> u32 {
    return atomicLoad(&table[map.offset + slot * map.words_per_entry]);
}

// Number of key words in `map` equal to `key`.
fn copies(map: RawDeviceHashMap, key: u32) -> u32 {
    var count = 0u;
    for(var slot = 0u; slot < map.capacity; slot++) {
        count += select(0u, 1u, key_at(map, slot) == key);
    }
    return count;
}

fn is_live(key: u32) -> bool {
    return key != empty && key != erased;
}

// Whole-table checks for after a concurrent phase: true if, among entries
// `lane`, `lane + WORKGROUP_SIZE`, ..., every live key is found at that same
// entry. That shows each key is reachable from its hash and has no earlier
// copy. The first form is for tables built with the default hash, the second
// for tables where every key was inserted with `hash`.
fn default_keys_found_in_place(map: RawDeviceHashMap, lane: u32) -> bool {
    var ok = true;
    for(var slot = lane; slot < map.capacity; slot += WORKGROUP_SIZE) {
        let key = key_at(map, slot);
        if is_live(key) {
            ok &= hash_map_find(&table, map, key) == map.offset + slot * map.words_per_entry;
        }
    }
    return ok;
}

fn hashed_keys_found_in_place(map: RawDeviceHashMap, lane: u32, hash: u32) -> bool {
    var ok = true;
    for(var slot = lane; slot < map.capacity; slot += WORKGROUP_SIZE) {
        let key = key_at(map, slot);
        if is_live(key) {
            ok &= hash_map_find_hashed(&table, map, key, hash)
                == map.offset + slot * map.words_per_entry;
        }
    }
    return ok;
}

// Inserts keys 10, 11 and 12, all with hash 3, so they take entries 3, 0, 1.
fn insert_three_wrapping() {
    _ = hash_map_insert_if_absent_hashed(&table, small, 10u, 3u);
    _ = hash_map_insert_if_absent_hashed(&table, small, 11u, 3u);
    _ = hash_map_insert_if_absent_hashed(&table, small, 12u, 3u);
}

// ---------------------------------------------------------------------------
// One invocation, precomputed hashes

// Keys with hash 3 start at the last entry and wrap to entries 0 and 1.
// Inserting 11 again with hash 7 (also entry 3 of 4) finds it.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(8u, 2u, 4u, 2u))
fn test_insert_hashed_wraps_around() -> vec4u {
    let a = hash_map_insert_if_absent_hashed(&table, small, 10u, 3u);
    let b = hash_map_insert_if_absent_hashed(&table, small, 11u, 3u);
    let c = hash_map_insert_if_absent_hashed(&table, small, 12u, 3u);
    let again = hash_map_insert_if_absent_hashed(&table, small, 11u, 7u);
    return vec4u(a.entry_word, b.entry_word, c.entry_word, again.entry_word);
}

@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(0u, 0u, 0u, 1u))
fn test_insert_hashed_reports_new_then_present() -> vec4u {
    let a = hash_map_insert_if_absent_hashed(&table, small, 10u, 3u);
    let b = hash_map_insert_if_absent_hashed(&table, small, 11u, 3u);
    let c = hash_map_insert_if_absent_hashed(&table, small, 12u, 3u);
    let again = hash_map_insert_if_absent_hashed(&table, small, 11u, 3u);
    return vec4u(a.status, b.status, c.status, again.status);
}

// The insert writes only key words: entry 2's key and every value word and
// the words around the table keep the fill.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(10u, 11u, 12u, 0xffffffffu))
fn test_insert_writes_only_key_words() -> vec4u {
    insert_three_wrapping();
    var others = empty;
    for(var word = 0u; word < 12u; word++) {
        if word != 2u && word != 4u && word != 8u {
            others &= atomicLoad(&table[word]);
        }
    }
    return vec4u(atomicLoad(&table[8u]), atomicLoad(&table[2u]), atomicLoad(&table[4u]), others);
}

// Finding 12 follows the wrap; 13 is missing once the search reaches the empty
// entry 2.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4<bool>(true))
fn test_find_hashed_follows_wrap_and_stops_at_empty() -> vec4<bool> {
    insert_three_wrapping();
    return vec4(
            hash_map_find_hashed(&table, small, 12u, 3u) == 4u,
            hash_map_find_hashed(&table, small, 13u, 3u) == hash_map_missing,
            hash_map_contains_hashed(&table, small, 10u, 3u),
            !hash_map_contains_hashed(&table, small, 13u, 3u),
        );
}

// The fourth key takes the last free entry, 2; a fifth finds the table full,
// and a search for a missing key in the full table ends.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(6u, 2u, 0xffffffffu, 0xffffffffu))
fn test_insert_if_absent_full_table() -> vec4u {
    insert_three_wrapping();
    let fourth = hash_map_insert_if_absent_hashed(&table, small, 13u, 3u);
    let fifth = hash_map_insert_if_absent_hashed(&table, small, 14u, 1u);
    return vec4u(
            fourth.entry_word,
            fifth.status,
            fifth.entry_word,
            hash_map_find_hashed(&table, small, 14u, 1u),
        );
}

// With one key erased from a full table, insert-if-absent still reports full,
// but insert-exclusive reuses the erased entry.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(2u, 2u, 0u, 2u))
fn test_only_insert_exclusive_reuses_erased_entries() -> vec4u {
    insert_three_wrapping();
    _ = hash_map_insert_if_absent_hashed(&table, small, 13u, 3u);
    let erased_word = hash_map_erase_hashed(&table, small, 11u, 3u, 0u);
    let if_absent = hash_map_insert_if_absent_hashed(&table, small, 14u, 3u);
    let exclusive = hash_map_insert_exclusive_hashed(&table, small, 14u, 3u);
    return vec4u(erased_word, if_absent.status, exclusive.status, exclusive.entry_word);
}

// Insert-exclusive is full only when no erased or empty entry remains.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(2u, 0xffffffffu, 0u, 6u))
fn test_insert_exclusive_full_table() -> vec4u {
    insert_three_wrapping();
    _ = hash_map_insert_if_absent_hashed(&table, small, 13u, 3u);
    let full = hash_map_insert_exclusive_hashed(&table, small, 20u, 0u);
    // Erase the key in entry 2; a new key starting at entry 0 skips the live
    // entries 0 and 1 and takes it.
    _ = hash_map_erase_hashed(&table, small, 13u, 3u, 0u);
    let reused = hash_map_insert_exclusive_hashed(&table, small, 20u, 0u);
    return vec4u(full.status, full.entry_word, reused.status, reused.entry_word);
}

// Table [erased, K, empty, empty]: inserting K exclusively must find its
// existing entry beyond the erased slot.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(1u, 4u, 0xfffffffeu, 1u))
fn test_insert_exclusive_finds_key_after_erased_entry() -> vec4u {
    _ = hash_map_insert_if_absent_hashed(&table, small, 20u, 0u);
    _ = hash_map_insert_if_absent_hashed(&table, small, 21u, 0u);
    _ = hash_map_erase_hashed(&table, small, 20u, 0u, 0u);
    let again = hash_map_insert_exclusive_hashed(&table, small, 21u, 0u);
    return vec4u(again.status, again.entry_word, key_at(small, 0u), copies(small, 21u));
}

// In the same table a new key reuses the erased entry 0, and the rest stay put.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(0u, 2u, 21u, 0xffffffffu))
fn test_insert_exclusive_reuses_first_erased_entry() -> vec4u {
    _ = hash_map_insert_if_absent_hashed(&table, small, 20u, 0u);
    _ = hash_map_insert_if_absent_hashed(&table, small, 21u, 0u);
    _ = hash_map_erase_hashed(&table, small, 20u, 0u, 0u);
    let added = hash_map_insert_exclusive_hashed(&table, small, 22u, 0u);
    return vec4u(added.status, added.entry_word, key_at(small, 1u), key_at(small, 2u));
}

// Keys 30 and 31 (hash 2) in entries 2 and 3 of `wide`, whose key words are
// 10 and 13, with value words 11, 12 and 14, 15.
fn insert_two_with_values() {
    _ = hash_map_insert_if_absent_hashed(&table, wide, 30u, 2u);
    _ = hash_map_insert_if_absent_hashed(&table, wide, 31u, 2u);
    atomicStore(&table[11u], 111u);
    atomicStore(&table[12u], 222u);
    atomicStore(&table[14u], 333u);
    atomicStore(&table[15u], 444u);
}

// Erase marks the key word erased and fills only its own value words.
@buffer(table, 32u, 0xffffffffu)
@expects(vec4u(10u, 0xfffffffeu, 9u, 9u))
fn test_erase_writes_fill_to_value_words() -> vec4u {
    insert_two_with_values();
    let at = hash_map_erase_hashed(&table, wide, 30u, 2u, 9u);
    return vec4u(at, atomicLoad(&table[10u]), atomicLoad(&table[11u]), atomicLoad(&table[12u]));
}

@buffer(table, 32u, 0xffffffffu)
@expects(vec4u(31u, 333u, 444u, 0xffffffffu))
fn test_erase_leaves_next_entry_and_neighbours() -> vec4u {
    insert_two_with_values();
    _ = hash_map_erase_hashed(&table, wide, 30u, 2u, 9u);
    // Word 9 is the last value word of entry 1, just before the erased entry.
    return vec4u(
            atomicLoad(&table[13u]),
            atomicLoad(&table[14u]),
            atomicLoad(&table[15u]),
            atomicLoad(&table[9u]),
        );
}

// After an erase, the key is gone, a second erase misses, and searches for
// later keys step over the erased entry.
@buffer(table, 32u, 0xffffffffu)
@expects(vec4<bool>(true))
fn test_erase_then_search() -> vec4<bool> {
    insert_two_with_values();
    _ = hash_map_erase_hashed(&table, wide, 30u, 2u, 9u);
    return vec4(
            hash_map_find_hashed(&table, wide, 30u, 2u) == hash_map_missing,
            hash_map_erase_hashed(&table, wide, 30u, 2u, 5u) == hash_map_missing,
            hash_map_find_hashed(&table, wide, 31u, 2u) == 13u,
            atomicLoad(&table[11u]) == 9u,
        );
}

// Reinserting an erased key with insert-if-absent puts it in the next empty
// entry, 4 (key word 16), and leaves one copy.
@buffer(table, 32u, 0xffffffffu)
@expects(vec4u(0u, 16u, 16u, 1u))
fn test_erase_then_reinsert_one_copy() -> vec4u {
    insert_two_with_values();
    _ = hash_map_erase_hashed(&table, wide, 30u, 2u, 9u);
    let again = hash_map_insert_if_absent_hashed(&table, wide, 30u, 2u);
    return vec4u(
            again.status,
            again.entry_word,
            hash_map_find_hashed(&table, wide, 30u, 2u),
            copies(wide, 30u),
        );
}

// With every entry erased and none empty, searches and erases stop after
// `capacity` entries and miss, and insert-if-absent finds the table full.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(0xffffffffu, 2u, 0xffffffffu, 0xffffffffu))
fn test_all_entries_erased() -> vec4u {
    insert_three_wrapping();
    _ = hash_map_insert_if_absent_hashed(&table, small, 13u, 3u);
    for(var key = 10u; key <= 13u; key++) {
        _ = hash_map_erase_hashed(&table, small, key, 3u, 0u);
    }
    let insert = hash_map_insert_if_absent_hashed(&table, small, 14u, 1u);
    return vec4u(
            hash_map_find_hashed(&table, small, 12u, 3u),
            insert.status,
            insert.entry_word,
            hash_map_erase(&table, small, 99u, 0u),
        );
}

// In a table where every entry holds a key, erasing a missing key stops and
// misses, and erasing a present key still works.
@buffer(table, 12u, 0xffffffffu)
@expects(vec4u(0xffffffffu, 6u, 4u, 0xfffffffeu))
fn test_erase_in_table_of_live_keys() -> vec4u {
    insert_three_wrapping();
    _ = hash_map_insert_if_absent_hashed(&table, small, 13u, 3u);
    let missing = hash_map_erase_hashed(&table, small, 99u, 0u, 0u);
    let removed = hash_map_erase_hashed(&table, small, 13u, 3u, 0u);
    return vec4u(missing, removed, hash_map_find_hashed(&table, small, 12u, 3u), key_at(small, 2u));
}

// A one-entry table of two-word entries in word 1 (key) and 2 (value), with
// guard words 0 and 3.
const single = RawDeviceHashMap(1u, 1u, 2u);

// Insert, full, erase, and insert-if-absent still full on the erased entry.
@buffer(table, 4u, 0xffffffffu)
@expects(vec4u(1u, 2u, 1u, 2u))
fn test_capacity_one_insert_full_erase() -> vec4u {
    let first = hash_map_insert_if_absent(&table, single, 5u);
    let second = hash_map_insert_if_absent(&table, single, 6u);
    let removed = hash_map_erase(&table, single, 5u, 3u);
    let again = hash_map_insert_if_absent(&table, single, 6u);
    return vec4u(first.entry_word, second.status, removed, again.status);
}

// Insert-exclusive reuses the erased entry, which keeps the erase's default value.
@buffer(table, 4u, 0xffffffffu)
@expects(vec4u(0u, 1u, 3u, 0xffffffffu))
fn test_capacity_one_insert_exclusive_reuses_entry() -> vec4u {
    _ = hash_map_insert_if_absent(&table, single, 5u);
    _ = hash_map_erase(&table, single, 5u, 3u);
    let reused = hash_map_insert_exclusive(&table, single, 6u);
    let found = hash_map_find(&table, single, 6u);
    return vec4u(
            reused.status,
            select(0u, reused.entry_word, found == reused.entry_word),
            atomicLoad(&table[2u]),
            atomicLoad(&table[0u]) & atomicLoad(&table[3u]),
        );
}

// ---------------------------------------------------------------------------
// One invocation, the default hash

// A 16-entry table of one-word entries in words 0 to 15. `lowbias32_u32` puts
// keys 1, 2, 4 and 3 at entries 0, 1, 1 and 13, so key 4 moves on to entry 2.
const sixteen = RawDeviceHashMap(0u, 16u, 1u);

fn insert_default_keys() {
    _ = hash_map_insert_if_absent(&table, sixteen, 1u);
    _ = hash_map_insert_if_absent(&table, sixteen, 2u);
    _ = hash_map_insert_if_absent(&table, sixteen, 4u);
    _ = hash_map_insert_if_absent(&table, sixteen, 3u);
}

@buffer(table, 16u, 0xffffffffu)
@expects(vec4u(1u, 2u, 4u, 3u))
fn test_default_hash_places_keys() -> vec4u {
    insert_default_keys();
    return vec4u(
            key_at(sixteen, 0u),
            key_at(sixteen, 1u),
            key_at(sixteen, 2u),
            key_at(sixteen, 13u),
        );
}

@buffer(table, 16u, 0xffffffffu)
@expects(vec4u(2u, 13u, 0xffffffffu, 1u))
fn test_default_hash_find_and_insert_exclusive() -> vec4u {
    insert_default_keys();
    let present = hash_map_insert_exclusive(&table, sixteen, 3u);
    return vec4u(
            hash_map_find(&table, sixteen, 4u),
            present.entry_word,
            hash_map_find(&table, sixteen, 5u),
            present.status,
        );
}

// Erasing key 2 (entry 1) leaves key 4 reachable in entry 2.
@buffer(table, 16u, 0xffffffffu)
@expects(vec4<bool>(true))
fn test_default_hash_erase_and_contains() -> vec4<bool> {
    insert_default_keys();
    let at = hash_map_erase(&table, sixteen, 2u, 0u);
    return vec4(
            at == 1u,
            !hash_map_contains(&table, sixteen, 2u),
            hash_map_contains(&table, sixteen, 4u),
            !hash_map_contains(&table, sixteen, 5u),
        );
}

// The buffer format, pinned for tables built or read by other code. A table
// of 16 two-word entries at word 3: `lowbias32_u32` sends keys 1, 2, 4 and 3
// to entries 0, 1, 1 and 13, so key 4 moves on to entry 2, and the key words
// are words 3, 5, 7 and 29.
const pinned = RawDeviceHashMap(3u, 16u, 2u);

@buffer(table, 36u, 0xffffffffu)
@expects(vec4u(3u, 5u, 7u, 29u))
fn test_default_insert_entry_words() -> vec4u {
    let a = hash_map_insert_if_absent(&table, pinned, 1u);
    let b = hash_map_insert_if_absent(&table, pinned, 2u);
    let c = hash_map_insert_if_absent(&table, pinned, 4u);
    let d = hash_map_insert_if_absent(&table, pinned, 3u);
    return vec4u(a.entry_word, b.entry_word, c.entry_word, d.entry_word);
}

// Writes the same table directly, as a host-side builder would, with value 44
// for key 4.
fn lay_out_pinned_by_hand() {
    atomicStore(&table[3u], 1u);
    atomicStore(&table[5u], 2u);
    atomicStore(&table[7u], 4u);
    atomicStore(&table[8u], 44u);
    atomicStore(&table[29u], 3u);
}

@buffer(table, 36u, 0xffffffffu)
@expects(vec4u(3u, 5u, 7u, 29u))
@setup(lay_out_pinned_by_hand)
fn test_find_in_table_laid_out_by_hand() -> vec4u {
    return vec4u(
            hash_map_find(&table, pinned, 1u),
            hash_map_find(&table, pinned, 2u),
            hash_map_find(&table, pinned, 4u),
            hash_map_find(&table, pinned, 3u),
        );
}

// Key 5 starts at the empty entry 14.
@buffer(table, 36u, 0xffffffffu)
@buffer_view(frozen, table)
@expects(vec4u(7u, 29u, 0xffffffffu, 44u))
@setup(lay_out_pinned_by_hand)
fn test_find_read_only_in_table_laid_out_by_hand() -> vec4u {
    let found = hash_map_find_read_only(&frozen, pinned, 4u);
    return vec4u(
            found,
            hash_map_find_read_only(&frozen, pinned, 3u),
            hash_map_find_read_only(&frozen, pinned, 5u),
            frozen[found + 1u],
        );
}

// ---------------------------------------------------------------------------
// Many invocations

fn count_up(index: u32) {
    atomicAdd(&records[counter + index], 1u);
}

fn count(index: u32) -> u32 {
    return atomicLoad(&records[counter + index]);
}

// Every lane inserts key 42 with hash 5 into an 8-entry table of two-word
// entries at word 4, so its key word is word 14.
const shared_key_table = RawDeviceHashMap(4u, 8u, 2u);

fn insert_same_key(lane: u32) {
    let inserted = hash_map_insert_if_absent_hashed(&table, shared_key_table, 42u, 5u);
    atomicStore(&records[lane], inserted.entry_word);
    atomicStore(&records[second_result + lane], inserted.status);
    if inserted.status == hash_map_new {
        count_up(0u);
    }
}

@buffer(table, 24u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_same_key)
fn test_concurrent_duplicate_insert_one_new(lane: u32) -> vec4<bool> {
    let status = atomicLoad(&records[second_result + lane]);
    var occupied = 0u;
    for(var slot = 0u; slot < 8u; slot++) {
        occupied += select(0u, 1u, key_at(shared_key_table, slot) != empty);
    }
    return vec4(
            count(0u) == 1u,
            atomicLoad(&records[lane]) == 14u,
            status == hash_map_new || status == hash_map_present,
            occupied == 1u && atomicLoad(&table[14u]) == 42u
            && hashed_keys_found_in_place(shared_key_table, lane, 5u),
        );
}

// Lanes 2k and 2k+1 both insert key k + 1, with the default hash.
fn insert_pairs(lane: u32) {
    let inserted = hash_map_insert_if_absent(&table, big, lane / 2u + 1u);
    atomicStore(&records[lane], inserted.entry_word);
    if inserted.status == hash_map_new {
        count_up(0u);
    }
}

// Counts the table's occupied key words, each lane taking every
// `WORKGROUP_SIZE`th entry.
fn count_occupied(lane: u32) {
    for(var slot = lane; slot < big.capacity; slot += WORKGROUP_SIZE) {
        let key = key_at(big, slot);
        if key != empty && key != erased {
            count_up(1u);
        }
    }
}

@buffer(table, 2064u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_pairs)
@setup(count_occupied)
fn test_concurrent_inserts_with_duplicates(lane: u32) -> vec4<bool> {
    let key = lane / 2u + 1u;
    let at = atomicLoad(&records[lane]);
    let partner = min(lane ^ 1u, WORKGROUP_SIZE - 1u);
    let distinct = (WORKGROUP_SIZE + 1u) / 2u;
    return vec4(
            count(0u) == distinct && count(1u) == distinct,
            atomicLoad(&table[at]) == key,
            hash_map_find(&table, big, key) == at,
            atomicLoad(&records[partner]) == at && default_keys_found_in_place(big, lane),
        );
}

// Keys 50, 51 and 52 with hash 6 in `wide` take entries 6, 7 and 0 (key words
// 22, 25 and 4). Entry 7 has values 1, 2 and entry 0 has values 7, 8.
fn insert_three_wide(lane: u32) {
    if lane == 0u {
        _ = hash_map_insert_if_absent_hashed(&table, wide, 50u, 6u);
        _ = hash_map_insert_if_absent_hashed(&table, wide, 51u, 6u);
        _ = hash_map_insert_if_absent_hashed(&table, wide, 52u, 6u);
        atomicStore(&table[26u], 1u);
        atomicStore(&table[27u], 2u);
        atomicStore(&table[5u], 7u);
        atomicStore(&table[6u], 8u);
    }
}

// Every lane erases 51 with its own default value, `lane + 100`, and the winner records
// its lane in counter 2.
fn erase_51_everywhere(lane: u32) {
    let at = hash_map_erase_hashed(&table, wide, 51u, 6u, lane + 100u);
    atomicStore(&records[lane], at);
    if at != hash_map_missing {
        count_up(0u);
        atomicStore(&records[counter + 2u], lane);
    }
}

@buffer(table, 32u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_three_wide)
@setup(erase_51_everywhere)
fn test_concurrent_erase_one_winner(lane: u32) -> vec4<bool> {
    let at = atomicLoad(&records[lane]);
    let winner = count(2u);
    let winner_fill = winner + 100u;
    return vec4(
            count(0u) == 1u && (at == 25u) == (lane == winner)
            && (at == 25u || at == hash_map_missing),
            atomicLoad(&table[25u]) == erased && atomicLoad(&table[26u]) == winner_fill
            && atomicLoad(&table[27u]) == winner_fill,
            atomicLoad(&table[4u]) == 52u && atomicLoad(&table[5u]) == 7u
            && atomicLoad(&table[6u]) == 8u,
            hash_map_find_hashed(&table, wide, 52u, 6u) == 4u
            && hashed_keys_found_in_place(wide, lane, 6u),
        );
}

fn reinsert_51_everywhere(lane: u32) {
    let inserted = hash_map_insert_if_absent_hashed(&table, wide, 51u, 6u);
    atomicStore(&records[second_result + lane], inserted.entry_word);
    if inserted.status == hash_map_new {
        count_up(1u);
    }
}

// After the erase, every lane reinserts 51: exactly one adds it, in entry 1
// (key word 7), the first empty entry after 52.
@buffer(table, 32u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_three_wide)
@setup(erase_51_everywhere)
@setup(reinsert_51_everywhere)
fn test_concurrent_reinsert_after_erase_one_copy(lane: u32) -> vec4<bool> {
    return vec4(
            count(1u) == 1u,
            atomicLoad(&records[second_result + lane]) == 7u,
            copies(wide, 51u) == 1u,
            hash_map_find_hashed(&table, wide, 51u, 6u) == 7u
            && hashed_keys_found_in_place(wide, lane, 6u),
        );
}

// Every lane inserts key lane + 1; even lanes then erase theirs and
// insert-exclusive a new key lane + 4097 while odd lanes insert-exclusive
// their existing key again.
fn insert_lane_keys(lane: u32) {
    _ = hash_map_insert_if_absent(&table, big, lane + 1u);
}

fn erase_even_lane_keys(lane: u32) {
    if lane % 2u == 0u {
        _ = hash_map_erase(&table, big, lane + 1u, 0u);
    }
}

fn insert_exclusive_lane_keys(lane: u32) {
    let key = select(lane + 1u, lane + 4097u, lane % 2u == 0u);
    let inserted = hash_map_insert_exclusive(&table, big, key);
    atomicStore(&records[lane], inserted.entry_word);
    atomicStore(&records[second_result + lane], inserted.status);
}

@buffer(table, 2064u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_lane_keys)
@setup(erase_even_lane_keys)
@setup(insert_exclusive_lane_keys)
@setup(count_occupied)
fn test_concurrent_insert_exclusive_distinct_keys(lane: u32) -> vec4<bool> {
    let even = lane % 2u == 0u;
    let key = select(lane + 1u, lane + 4097u, even);
    let at = atomicLoad(&records[lane]);
    let expected_status = select(hash_map_present, hash_map_new, even);
    // Every lane's key is findable and the table holds exactly one live key
    // per lane, so no key has two copies.
    return vec4(
            atomicLoad(&records[second_result + lane]) == expected_status,
            atomicLoad(&table[at]) == key && hash_map_find(&table, big, key) == at,
            !even || !hash_map_contains(&table, big, lane + 1u),
            count(1u) == WORKGROUP_SIZE && default_keys_found_in_place(big, lane),
        );
}

// Sixteen keys inserted with hash 100 fill entries 100 to 115 of `big` and are
// then erased. Every lane then inserts its own key lane + 1, also with hash
// 100, so all lanes race for the same erased entries.
fn lay_erased_run(lane: u32) {
    if lane == 0u {
        for(var i = 0u; i < 16u; i++) {
            _ = hash_map_insert_if_absent_hashed(&table, big, 9000u + i, 100u);
        }
        for(var i = 0u; i < 16u; i++) {
            _ = hash_map_erase_hashed(&table, big, 9000u + i, 100u, 0u);
        }
    }
}

fn race_for_erased_entries(lane: u32) {
    let inserted = hash_map_insert_exclusive_hashed(&table, big, lane + 1u, 100u);
    atomicStore(&records[lane], inserted.entry_word);
    atomicStore(&records[second_result + lane], inserted.status);
}

// The lanes' keys fill entries 100 to 100 + WORKGROUP_SIZE - 1 with no gap:
// no erased entry before them is skipped. Any erased entries left over
// follow, then an empty one.
@buffer(table, 2064u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(lay_erased_run)
@setup(race_for_erased_entries)
fn test_concurrent_insert_exclusive_contends_for_erased_entries(lane: u32) -> vec4<bool> {
    let at = atomicLoad(&records[lane]);
    var tail = true;
    if lane == 0u {
        let run_end = 100u + max(WORKGROUP_SIZE, 16u);
        for(var slot = 100u + WORKGROUP_SIZE; slot < run_end; slot++) {
            tail &= key_at(big, slot) == erased;
        }
        tail &= key_at(big, run_end) == empty && key_at(big, 99u) == empty;
    }
    return vec4(
            atomicLoad(&records[second_result + lane]) == hash_map_new
            && atomicLoad(&table[at]) == lane + 1u,
            hash_map_find_hashed(&table, big, lane + 1u, 100u) == at,
            is_live(key_at(big, 100u + lane)) && tail,
            hashed_keys_found_in_place(big, lane, 100u),
        );
}

// Two tables in one buffer, used in the same phase: `left` has 64 one-word
// entries in words 2 to 65, and `right` 32 two-word entries in words 68 to
// 131. Words 0, 1, 66, 67, 132 and 133 are guards. Lanes insert keys
// lane % 40 + 1 into `left` and lane % 20 + 1 into `right`.
const left = RawDeviceHashMap(2u, 64u, 1u);
const right = RawDeviceHashMap(68u, 32u, 2u);

fn insert_into_two_tables(lane: u32) {
    if hash_map_insert_if_absent(&table, left, lane % 40u + 1u).status == hash_map_new {
        count_up(0u);
    }
    if hash_map_insert_if_absent(&table, right, lane % 20u + 1u).status == hash_map_new {
        count_up(1u);
    }
}

@buffer(table, 134u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_into_two_tables)
fn test_two_tables_in_one_buffer(lane: u32) -> vec4<bool> {
    var guards = empty;
    guards &= atomicLoad(&table[0u]) & atomicLoad(&table[1u]);
    guards &= atomicLoad(&table[66u]) & atomicLoad(&table[67u]);
    guards &= atomicLoad(&table[132u]) & atomicLoad(&table[133u]);
    // Inserts write only key words, so the right table's value words keep
    // the fill.
    var values = empty;
    for(var slot = 0u; slot < 32u; slot++) {
        values &= atomicLoad(&table[69u + 2u * slot]);
    }
    return vec4(
            count(0u) == min(WORKGROUP_SIZE, 40u) && count(1u) == min(WORKGROUP_SIZE, 20u),
            default_keys_found_in_place(left, lane) && default_keys_found_in_place(right, lane),
            hash_map_find(&table, left, lane % 40u + 1u) != hash_map_missing
            && hash_map_find(&table, right, lane % 20u + 1u) != hash_map_missing,
            guards == empty && values == empty,
        );
}

// Skewed keys: three lanes in four insert one of three hot keys (1, 2, 3),
// and the rest each insert their own key, 100 + lane.
fn skewed_key(lane: u32) -> u32 {
    return select(100u + lane, lane % 3u + 1u, lane % 4u != 0u);
}

fn insert_skewed(lane: u32) {
    let inserted = hash_map_insert_if_absent(&table, big, skewed_key(lane));
    atomicStore(&records[lane], inserted.entry_word);
    if inserted.status == hash_map_new {
        count_up(0u);
    }
}

// Lanes 1, 2 and 3 bring the hot keys in, so `min(n - 1, 3)` hot keys and
// one cold key per lane divisible by four.
@buffer(table, 2064u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@expects(vec4<bool>(true))
@setup(insert_skewed)
@setup(count_occupied)
fn test_concurrent_skewed_keys(lane: u32) -> vec4<bool> {
    let distinct = min(WORKGROUP_SIZE - 1u, 3u) + (WORKGROUP_SIZE + 3u) / 4u;
    let at = atomicLoad(&records[lane]);
    return vec4(
            count(0u) == distinct && count(1u) == distinct,
            atomicLoad(&table[at]) == skewed_key(lane),
            hash_map_find(&table, big, skewed_key(lane)) == at,
            default_keys_found_in_place(big, lane),
        );
}

// Counting keys in one phase: the value words are cleared to 0 first, then
// every lane inserts key lane % 5 + 1 and adds 1 to its entry's value word,
// whether its insert was new or present. The table has 64 two-word entries
// at word 8 of a 144-word buffer.
const counted = RawDeviceHashMap(8u, 64u, 2u);

fn clear_counted(lane: u32) {
    hash_map_clear(&table, counted, 0u, lane, WORKGROUP_SIZE);
}

fn count_keys(lane: u32) {
    let inserted = hash_map_insert_if_absent(&table, counted, lane % 5u + 1u);
    atomicAdd(&table[inserted.entry_word + 1u], 1u);
}

// Key k + 1 is inserted by lanes k, k + 5, ..., which is (n - k + 4) / 5
// lanes for a workgroup of n.
@buffer(table, 144u, 0xffffffffu)
@expects(vec4<bool>(true))
@setup(clear_counted)
@setup(count_keys)
fn test_insert_and_count_in_one_phase(lane: u32) -> vec4<bool> {
    let at = hash_map_find(&table, counted, lane % 5u + 1u);
    var live = 0u;
    for(var slot = 0u; slot < counted.capacity; slot++) {
        live += select(0u, 1u, is_live(key_at(counted, slot)));
    }
    return vec4(
            at != hash_map_missing,
            atomicLoad(&table[at + 1u]) == (WORKGROUP_SIZE - lane % 5u + 4u) / 5u,
            live == min(WORKGROUP_SIZE, 5u),
            default_keys_found_in_place(counted, lane),
        );
}

// Clears a 256-entry table of three-word entries in words 5 to 772 of an
// 800-word buffer filled with 0x5a5a5a5a, split over the lanes.
const cleared = RawDeviceHashMap(5u, 256u, 3u);

fn clear_by_lane(lane: u32) {
    hash_map_clear(&table, cleared, 7u, lane, WORKGROUP_SIZE);
}

@buffer(table, 800u, 0x5a5a5a5au)
@expects(true)
@setup(clear_by_lane)
fn test_clear_partitioned_over_lanes(lane: u32) -> bool {
    var ok = true;
    for(var word = lane; word < 800u; word += WORKGROUP_SIZE) {
        var expected = 7u;
        if word < 5u || word >= 773u {
            expected = 0x5a5a5a5au;
        } else if (word - 5u) % 3u == 0u {
            expected = empty;
        }
        ok &= atomicLoad(&table[word]) == expected;
    }
    return ok;
}

// One-word entries have no value words to fill.
@buffer(table, 18u, 0x5a5a5a5au)
@expects(vec4u(0x5a5a5a5au, 0xffffffffu, 0xffffffffu, 0x5a5a5a5au))
fn test_clear_one_word_entries() -> vec4u {
    hash_map_clear(&table, RawDeviceHashMap(1u, 16u, 1u), 7u, 0u, 1u);
    return vec4u(
            atomicLoad(&table[0u]),
            atomicLoad(&table[1u]),
            atomicLoad(&table[16u]),
            atomicLoad(&table[17u]),
        );
}

// Clearing entries 1, 4 and 7 of an 8-entry table of two-word entries at word
// 1 (key words 3, 9, 15) leaves entries 0, 2 and 3 (key words 1, 5, 7) and the
// last word as they were.
@buffer(table, 18u, 0x5a5a5a5au)
@expects(vec4<bool>(true))
fn test_clear_steps_between_entries() -> vec4<bool> {
    hash_map_clear(&table, RawDeviceHashMap(1u, 8u, 2u), 7u, 1u, 3u);
    var cleared_keys = true;
    var filled = true;
    for(var key_word = 3u; key_word < 17u; key_word += 6u) {
        cleared_keys &= atomicLoad(&table[key_word]) == empty;
        filled &= atomicLoad(&table[key_word + 1u]) == 7u;
    }
    let untouched = atomicLoad(&table[1u]) == 0x5a5a5a5au && atomicLoad(&table[5u]) == 0x5a5a5a5au
        && atomicLoad(&table[7u]) == 0x5a5a5a5au;
    return vec4(cleared_keys, filled, untouched, atomicLoad(&table[17u]) == 0x5a5a5a5au);
}

// ---------------------------------------------------------------------------
// Read-only find after an insert dispatch

fn insert_lane_keys_recording(lane: u32) {
    let inserted = hash_map_insert_if_absent(&table, big, lane * 3u + 1u);
    atomicStore(&records[lane], inserted.entry_word);
}

@buffer(table, 2064u, 0xffffffffu)
@buffer(records, 2056u, 0u)
@buffer_view(frozen, table)
@expects(vec4<bool>(true))
@setup(insert_lane_keys_recording)
fn test_find_read_only_after_insert_dispatch(lane: u32) -> vec4<bool> {
    let at = atomicLoad(&records[lane]);
    let found = hash_map_find_read_only(&frozen, big, lane * 3u + 1u);
    return vec4(
            found == at,
            frozen[found] == lane * 3u + 1u,
            hash_map_find_read_only(&frozen, big, lane * 3u + 2u) == hash_map_missing,
            found >= 8u && found < 2056u,
        );
}

fn insert_three_wrapping_setup() {
    insert_three_wrapping();
}

@buffer(table, 12u, 0xffffffffu)
@buffer_view(frozen, table)
@expects(vec4u(8u, 2u, 4u, 0xffffffffu))
@setup(insert_three_wrapping_setup)
fn test_find_read_only_hashed_follows_wrap() -> vec4u {
    return vec4u(
            hash_map_find_read_only_hashed(&frozen, small, 10u, 3u),
            hash_map_find_read_only_hashed(&frozen, small, 11u, 3u),
            hash_map_find_read_only_hashed(&frozen, small, 12u, 3u),
            hash_map_find_read_only_hashed(&frozen, small, 13u, 3u),
        );
}
