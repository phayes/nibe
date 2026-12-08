@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::device::hash_map::{
    HashMap,
    HashMapInsert,
    hash_map_erase,
    hash_map_insert_exclusive,
    hash_map_insert_exclusive_hashed,
    hash_map_insert_if_absent,
    hash_map_missing,
    hash_map_new,
};

// Several workgroups racing on one hash table in a storage buffer, which
// shader tests (one workgroup each) can't cover. Dispatch each entry point
// with four workgroups of 64, in the order insert, erase, insert_exclusive.
//
// `table` holds 256 two-word entries in words 4 to 515, between guard words
// 0 to 3 and 516 to 519. `keys` holds 100 old keys, then 50 new keys.
// `results` starts at zero; its regions are listed below.
const map_offset = 4u;
const map_capacity = 256u;
const old_keys = 100u;
const new_keys = 50u;

// Per invocation: the entry word and status of its insert.
const insert_entry = 0u;
const insert_status = 256u;
// Per old key: how many inserts got `hash_map_new`.
const new_count = 512u;
// Per old key: how many erases won, and the invocation that won.
const erase_winners = 612u;
const erase_winner = 712u;
// Per invocation: the result of its erase.
const erase_result = 812u;
// Per invocation: the entry word and status of its exclusive insert.
const exclusive_entry = 1068u;
const exclusive_status = 1324u;

@group(0) @binding(0) var<storage, read_write> table: array<atomic<u32>>;
@group(0) @binding(1) var<storage, read> keys: array<u32>;
@group(0) @binding(2) var<storage, read_write> results: array<atomic<u32>>;

// Every invocation inserts old key `id % 100`, so two or three invocations
// from different workgroups insert each key.
@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn insert(@builtin(global_invocation_id) id: vec3u) {
    let map = HashMap(map_offset, map_capacity, 2u);
    let k = id.x % old_keys;
    let inserted = hash_map_insert_if_absent(&table, map, keys[k]);
    atomicStore(&results[insert_entry + id.x], inserted.entry_word);
    atomicStore(&results[insert_status + id.x], inserted.status);
    if inserted.status == hash_map_new {
        atomicAdd(&results[new_count + k], 1u);
    }
}

// Every invocation erases even old key `(id % 50) * 2` with its own default value,
// `id + 1000`, so five or six invocations erase each of those keys.
@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn erase(@builtin(global_invocation_id) id: vec3u) {
    let map = HashMap(map_offset, map_capacity, 2u);
    let k = (id.x % 50u) * 2u;
    let at = hash_map_erase(&table, map, keys[k], id.x + 1000u);
    atomicStore(&results[erase_result + id.x], at);
    if at != hash_map_missing {
        atomicAdd(&results[erase_winners + k], 1u);
        atomicStore(&results[erase_winner + k], id.x);
    }
}

// Invocation `5j` (j below 50, spread over all four workgroups) inserts new
// key j with the shared hash `new_key_hash`, so every new key's search starts
// at entry 0 and they race for the same erased and empty entries. Invocation
// `5j + 1` inserts odd old key `2j + 1` again, with the default hash; it is
// still present. Each key has one inserter.
const new_key_hash = 0u;

@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn insert_exclusive(@builtin(global_invocation_id) id: vec3u) {
    let map = HashMap(map_offset, map_capacity, 2u);
    let j = id.x / 5u;
    if j >= new_keys || id.x % 5u > 1u {
        return;
    }
    var inserted: HashMapInsert;
    if id.x % 5u == 0u {
        inserted = hash_map_insert_exclusive_hashed(&table, map, keys[old_keys + j], new_key_hash);
    } else {
        inserted = hash_map_insert_exclusive(&table, map, keys[2u * j + 1u]);
    }
    atomicStore(&results[exclusive_entry + id.x], inserted.entry_word);
    atomicStore(&results[exclusive_status + id.x], inserted.status);
}
