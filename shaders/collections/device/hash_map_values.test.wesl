// Generated from src/shaders/collections/device/hash_map_values.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::hash_map::{
    DeviceHashMap,
    device_hash_map_add,
    device_hash_map_clear,
    device_hash_map_compare_exchange,
    device_hash_map_exchange,
    device_hash_map_get,
    device_hash_map_get_read_only,
    device_hash_map_insert,
    device_hash_map_insert_exclusive,
    device_hash_map_remove,
    hash_map_full,
    hash_map_new,
    hash_map_present
};
import workgroup::context::WORKGROUP_SIZE;

@group(1) @binding(0)
var<storage, read_write> table: array<atomic<u32>>;
@group(1) @binding(1)
var<storage, read> frozen: array<u32>;
@group(1) @binding(2)
var<storage, read_write> counts: array<atomic<u32>>;

const small = DeviceHashMap(1u, 4u);
const single = DeviceHashMap(1u, 1u);

fn clear_small(lane: u32) {
    device_hash_map_clear(&table, small, lane, WORKGROUP_SIZE);
}

@buffer(table, 10u, 77u)
@expects(true)
@setup(clear_small)
fn test_strided_clear_preserves_neighbors(lane: u32) -> bool {
    var ok = atomicLoad(&table[0]) == 77u && atomicLoad(&table[9]) == 77u;
    for(var i = 1u; i < 9u; i += 2u) {
        ok &= atomicLoad(&table[i]) == 0xffffffffu && atomicLoad(&table[i + 1u]) == 0u;
    }
    return ok;
}

// Keys 6, 9 and 11 all start at slot 3 and wrap to slots 0 and 1.
fn build() {
    _ = device_hash_map_insert(&table, small, 6u, 60u);
    _ = device_hash_map_insert(&table, small, 9u, 0xffffffffu);
    _ = device_hash_map_insert(&table, small, 11u, 0xfffffffeu);
    _ = device_hash_map_insert(&table, small, 0u, 0u);
}

@buffer(table, 10u, 0xffffffffu)
@buffer_view(frozen, table)
@expects(vec4u(6u, 9u, 11u, 0u))
@setup(build)
fn test_wraparound_layout() -> vec4u {
    return vec4u(frozen[7], frozen[1], frozen[3], frozen[5]);
}

fn remove_first() {
    _ = device_hash_map_remove(&table, small, 6u);
}

@buffer(table, 10u, 0xffffffffu)
@expects(vec4<bool>(true))
@setup(build)
@setup(remove_first)
fn test_erased_slot_still_counts_as_full() -> vec4<bool> {
    let duplicate = device_hash_map_insert(&table, small, 9u, 17u);
    let removed = device_hash_map_insert(&table, small, 6u, 18u);
    let absent = device_hash_map_insert(&table, small, 20u, 19u);
    return vec4<bool>(
            duplicate == hash_map_present,
            removed == hash_map_full,
            absent == hash_map_full,
            atomicLoad(&table[8]) == 0u,
        );
}

fn reuse() {
    _ = device_hash_map_insert_exclusive(&table, small, 9u, 7u);
    _ = device_hash_map_insert_exclusive(&table, small, 0xfffffffdu, 123u);
}

@buffer(table, 10u, 0xffffffffu)
@expects(vec3<bool>(true))
@setup(build)
@setup(remove_first)
fn test_exclusive_status() -> vec3<bool> {
    let duplicate = device_hash_map_insert_exclusive(&table, small, 9u, 7u);
    let added = device_hash_map_insert_exclusive(&table, small, 0xfffffffdu, 123u);
    let absent = device_hash_map_insert_exclusive(&table, small, 6u, 22u);
    return vec3<bool>(
            duplicate == hash_map_present,
            added == hash_map_new,
            absent == hash_map_full,
        );
}

@buffer(table, 10u, 0xffffffffu)
@expects(true)
@setup(build)
@setup(remove_first)
@setup(reuse)
fn test_values_after_reuse() -> bool {
    let a = device_hash_map_get(&table, small, 9u);
    let b = device_hash_map_get(&table, small, 11u);
    let c = device_hash_map_get(&table, small, 0u);
    let d = device_hash_map_get(&table, small, 0xfffffffdu);
    let e = device_hash_map_get(&table, small, 6u);
    return a.found && a.value == 0xffffffffu && b.found && b.value == 0xfffffffeu && c.found
        && c.value == 0u && d.found && d.value == 123u && !e.found && e.value == 0u;
}

@buffer(table, 10u, 0xffffffffu)
@buffer_view(frozen, table)
@expects(true)
@setup(build)
@setup(remove_first)
@setup(reuse)
fn test_values_after_reuse_read_only() -> bool {
    let a = device_hash_map_get_read_only(&frozen, small, 9u);
    let b = device_hash_map_get_read_only(&frozen, small, 11u);
    let c = device_hash_map_get_read_only(&frozen, small, 0u);
    let d = device_hash_map_get_read_only(&frozen, small, 0xfffffffdu);
    let e = device_hash_map_get_read_only(&frozen, small, 6u);
    return a.found && a.value == 0xffffffffu && b.found && b.value == 0xfffffffeu && c.found
        && c.value == 0u && d.found && d.value == 123u && !e.found && e.value == 0u;
}

@buffer(table, array(55u, 0u, 0xffffffffu))
@expects(true)
fn test_update_results_and_wrap() -> bool {
    let sum = device_hash_map_add(&table, single, 0u, 3u);
    let swap = device_hash_map_exchange(&table, single, 0u, 8u);
    let mismatch = device_hash_map_compare_exchange(&table, single, 0u, 2u, 9u);
    let match_result = device_hash_map_compare_exchange(&table, single, 0u, 8u, 12u);
    return sum.found && sum.value == 0xffffffffu && swap.found && swap.value == 2u && mismatch.found
        && mismatch.value == 8u && match_result.found && match_result.value == 8u
        && atomicLoad(&table[2]) == 12u;
}

@buffer(table, array(55u, 0u, 33u))
@expects(true)
fn test_updates_miss_full_table() -> bool {
    let a = device_hash_map_add(&table, single, 1u, 3u);
    let b = device_hash_map_exchange(&table, single, 1u, 8u);
    let c = device_hash_map_compare_exchange(&table, single, 1u, 33u, 12u);
    return !a.found && !b.found && !c.found && (a.value | b.value | c.value) == 0u
        && atomicLoad(&table[0]) == 55u && atomicLoad(&table[1]) == 0u
        && atomicLoad(&table[2]) == 33u;
}

fn compete(lane: u32, @builtin(global_invocation_id) id: vec3u) {
    let status = device_hash_map_insert(&table, single, 7u, id.x + 10u);
    if status == hash_map_new {
        atomicAdd(&counts[0], 1u);
        atomicStore(&counts[1], id.x + 10u);
    } else if status == hash_map_present {
        atomicAdd(&counts[2], 1u);
    }
}

@buffer(table, 3u, 0xffffffffu)
@buffer(counts, 3u, 0u)
@expects(vec3<bool>(true))
@setup(compete, 2, 1, 1)
fn test_only_winner_publishes(lane: u32) -> vec3<bool> {
    let result = device_hash_map_get(&table, single, 7u);
    return vec3<bool>(
            atomicLoad(&counts[0]) == 1u,
            atomicLoad(&counts[2]) == 2u * WORKGROUP_SIZE - 1u,
            result.found && result.value == atomicLoad(&counts[1]),
        );
}

fn compete_remove(lane: u32) {
    if device_hash_map_remove(&table, single, 7u) {
        atomicAdd(&counts[0], 1u);
    }
}

@buffer(table, array(55u, 7u, 9u))
@buffer(counts, 1u, 0u)
@expects(true)
@setup(compete_remove, 2, 1, 1)
fn test_one_remover(lane: u32) -> bool {
    return atomicLoad(&counts[0]) == 1u && atomicLoad(&table[1]) == 0xfffffffeu
        && atomicLoad(&table[2]) == 0u;
}

fn compete_update(lane: u32) {
    let result = device_hash_map_compare_exchange(&table, single, 7u, 5u, 11u);
    if result.found && result.value == 5u {
        atomicAdd(&counts[0], 1u);
    }
}

fn accumulate(lane: u32) {
    _ = device_hash_map_add(&table, single, 7u, 3u);
}

@buffer(table, array(55u, 7u, 5u))
@buffer(counts, 1u, 0u)
@expects(true)
@setup(compete_update, 2, 1, 1)
@setup(accumulate, 2, 1, 1)
fn test_concurrent_updates(lane: u32) -> bool {
    let result = device_hash_map_get(&table, single, 7u);
    return atomicLoad(&counts[0]) == 1u && result.found
        && result.value == 11u + 6u * WORKGROUP_SIZE;
}

fn duplicate_nine() {
    let status = device_hash_map_insert(&table, small, 9u, 45u);
    atomicStore(&counts[0], status);
}

fn observe_nine() {
    let result = device_hash_map_get(&table, small, 9u);
    if result.found {
        atomicStore(&counts[1], result.value);
    }
}

fn remove_nine_twice() {
    let first = device_hash_map_remove(&table, small, 9u);
    let second = device_hash_map_remove(&table, small, 9u);
    atomicStore(&counts[2], select(0u, 1u, first) + select(0u, 2u, second));
}

fn restore_nine() {
    let status = device_hash_map_insert_exclusive(&table, small, 9u, 91u);
    atomicStore(&counts[3], status);
}

@buffer(table, array(71u, 9u, 90u, 11u, 110u, 0u, 10u, 6u, 60u, 72u))
@buffer(counts, 4u, 99u)
@expects(vec4<bool>(true))
@setup(duplicate_nine)
@setup(observe_nine)
@setup(remove_nine_twice)
@setup(restore_nine)
fn test_duplicate_remove_and_restore() -> vec4<bool> {
    let restored = device_hash_map_get(&table, small, 9u);
    return vec4<bool>(
            atomicLoad(&counts[0]) == hash_map_present && atomicLoad(&counts[1]) == 90u,
            atomicLoad(&counts[2]) == 1u && atomicLoad(&counts[3]) == hash_map_new,
            restored.found && restored.value == 91u,
            atomicLoad(&table[0]) == 71u && atomicLoad(&table[9]) == 72u
            && atomicLoad(&table[3]) == 11u && atomicLoad(&table[4]) == 110u
            && atomicLoad(&table[5]) == 0u && atomicLoad(&table[6]) == 10u
            && atomicLoad(&table[7]) == 6u && atomicLoad(&table[8]) == 60u,
        );
}

// Key 11 probes erased slot 3, then key 9 in slot 0, before reaching slot 1.
@buffer(table, array(71u, 9u, 90u, 11u, 110u, 0u, 10u, 0xfffffffeu, 0u, 72u))
@expects(vec4<bool>(true))
fn test_updates_beyond_erased_slot() -> vec4<bool> {
    let sum = device_hash_map_add(&table, small, 11u, 7u);
    let swap = device_hash_map_exchange(&table, small, 11u, 21u);
    let cas = device_hash_map_compare_exchange(&table, small, 11u, 21u, 31u);
    return vec4<bool>(
            sum.found && sum.value == 110u && swap.found && swap.value == 117u,
            cas.found && cas.value == 21u && atomicLoad(&table[4]) == 31u,
            atomicLoad(&table[1]) == 9u && atomicLoad(&table[2]) == 90u
            && atomicLoad(&table[3]) == 11u && atomicLoad(&table[5]) == 0u
            && atomicLoad(&table[6]) == 10u,
            atomicLoad(&table[0]) == 71u && atomicLoad(&table[9]) == 72u
            && atomicLoad(&table[7]) == 0xfffffffeu && atomicLoad(&table[8]) == 0u,
        );
}

fn exchange_once_per_group(lane: u32, @builtin(workgroup_id) group_id: vec3u) {
    if lane == 0u {
        let result = device_hash_map_exchange(&table, single, 7u, 20u + group_id.x);
        if result.found {
            atomicStore(&counts[group_id.x], result.value);
        }
    }
}

@buffer(table, array(55u, 7u, 15u))
@buffer(counts, 2u, 0u)
@expects(true)
@setup(exchange_once_per_group, 2, 1, 1)
fn test_two_exchanges_form_a_serial_order(lane: u32) -> bool {
    let a = atomicLoad(&counts[0]);
    let b = atomicLoad(&counts[1]);
    let result = device_hash_map_get(&table, single, 7u);
    return result.found
        && ((a == 15u && b == 20u && result.value == 21u)
            || (b == 15u && a == 21u && result.value == 20u));
}
