// Generated from src/shaders/collections/workgroup/raw/hash_map.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::hash_map::{hash_map_full, hash_map_new, hash_map_present};
import nibe_gpu::collections::hash_probe::probe_empty_key;
import nibe_gpu::collections::workgroup::raw::hash_map::{
    RawWorkgroupHashMap,
    hash_map_clear,
    hash_map_clear_keys,
    hash_map_contains,
    hash_map_contains_hashed,
    hash_map_erase,
    hash_map_erase_hashed,
    hash_map_erase_key,
    hash_map_erase_key_hashed,
    hash_map_find,
    hash_map_find_hashed,
    hash_map_insert_exclusive,
    hash_map_insert_exclusive_hashed,
    hash_map_insert_if_absent,
    hash_map_insert_if_absent_hashed,
    hash_map_missing,
    hash_map_value_index
};
import nibe_gpu::hash::integer::lowbias32_u32;
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_release,
    scratch,
    scratch_acquire,
    scratch_release
};

// Single-invocation sequences run on lane 0, which publishes its results here
// for every lane to return.
var<workgroup> outcome: array<u32, 12>;

// Tables start one word into their regions, so offsets matter. Stride
// literals below come from an independent CPU evaluation of probe_stride:
// modulo 8, keys 1, 10 and 12 step by 7, key 13 by 3 and key 7 by 5; modulo 4,
// keys 10 to 14 step by 3.

@expects(vec4u(5u, 12u, 28u, 5u))
fn test_hash_map_value_index_lays_out_entries() -> vec4u {
    let map = RawWorkgroupHashMap(3u, 5u, 8u, 3u);
    let keys_only = RawWorkgroupHashMap(3u, 5u, 8u, 0u);
    return vec4u(
            hash_map_value_index(map, 0u, 0u),
            hash_map_value_index(map, 2u, 1u),
            hash_map_value_index(map, 7u, 2u),
            hash_map_value_index(keys_only, 6u, 0u),
        );
}

// With every key starting at entry 0, each search follows its key's stride:
// 13 goes to 3, 7 to 5, 1 to 7, and 12 wraps from 7 to 6.
@expects(array<u32, 8>(0u, 3u, 5u, 7u, 6u, 6u, 4294967295u, 1u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_double_hashing_follows_each_key_stride(ctx: WorkgroupContext) -> array<u32, 8> {
    let keys = atomic_scratch_acquire(9u, ctx);
    let values = scratch_acquire(9u, ctx);
    var result = array<u32, 8>();
    if allocation_ok(keys) && allocation_ok(values) {
        let map = RawWorkgroupHashMap(keys.first + 1u, values.first + 1u, 8u, 1u);
        // Guard words just before the table, which clearing must not touch.
        if ctx.index == 0u {
            atomicStore(&atomic_scratch[keys.first], 0x5eedu);
            scratch[values.first] = 0x5eedu;
        }
        hash_map_clear(&atomic_scratch, &scratch, map, 0u, ctx);
        if ctx.index == 0u {
            let k = array<u32, 5>(10u, 13u, 7u, 1u, 12u);
            for(var i = 0u; i < 5u; i++) {
                let inserted = hash_map_insert_if_absent_hashed(&atomic_scratch, map, k[i], 0u);
                outcome[i] = select(
                        hash_map_missing,
                        inserted.slot,
                        inserted.status == hash_map_new,
                    );
            }
            outcome[5] = hash_map_find_hashed(&atomic_scratch, map, 12u, 0u);
            // Key 11's path 0, 7, 6, 5 ends at the empty entry 4.
            outcome[6] = hash_map_find_hashed(&atomic_scratch, map, 11u, 0u);
            // The guard words before the table are untouched.
            outcome[7] = u32(
                    atomicLoad(&atomic_scratch[keys.first]) == 0x5eedu
                    && scratch[values.first] == 0x5eedu,
                );
        }
        workgroupBarrier();
        for(var i = 0u; i < 8u; i++) {
            result[i] = outcome[i];
        }
        scratch_release(values, ctx);
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// A full four-entry table: erasing 11 leaves a tombstone at entry 3.
@expects(array<u32, 12>(0u, 3u, 2u, 1u, 3u, 77u, 2u, 1u, 2u, 3u, 4294967295u, 3u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_erase_and_exclusive_reuse_of_tombstones(ctx: WorkgroupContext) -> array<u32, 12> {
    let keys = atomic_scratch_acquire(4u, ctx);
    let values = scratch_acquire(8u, ctx);
    var result = array<u32, 12>();
    if allocation_ok(keys) && allocation_ok(values) {
        let map = RawWorkgroupHashMap(keys.first, values.first, 4u, 2u);
        hash_map_clear(&atomic_scratch, &scratch, map, 5u, ctx);
        if ctx.index == 0u {
            for(var i = 0u; i < 4u; i++) {
                outcome[i] = hash_map_insert_if_absent_hashed(&atomic_scratch, map, 10u + i, 0u)
                        .slot;
            }
            outcome[4] = hash_map_erase_hashed(&atomic_scratch, &scratch, map, 11u, 0u, 77u);
            let both =
                scratch[hash_map_value_index(map, 3u, 0u)] == 77u
                && scratch[hash_map_value_index(map, 3u, 1u)] == 77u
                && scratch[hash_map_value_index(map, 2u, 1u)] == 5u;
            outcome[5] = select(0u, 77u, both);
            // Never-used entries are gone, so insert-if-absent can't use the tombstone.
            outcome[6] = hash_map_insert_if_absent_hashed(&atomic_scratch, map, 14u, 0u).status;
            // Key 12 lies past the tombstone and resolves to its existing entry.
            let again = hash_map_insert_exclusive_hashed(&atomic_scratch, map, 12u, 0u);
            outcome[7] = again.status;
            outcome[8] = again.slot;
            let reused = hash_map_insert_exclusive_hashed(&atomic_scratch, map, 14u, 0u);
            outcome[9] = select(hash_map_missing, reused.slot, reused.status == hash_map_new);
            outcome[10] = hash_map_find_hashed(&atomic_scratch, map, 11u, 0u);
            outcome[11] = hash_map_find_hashed(&atomic_scratch, map, 14u, 0u);
        }
        workgroupBarrier();
        for(var i = 0u; i < 12u; i++) {
            result[i] = outcome[i];
        }
        scratch_release(values, ctx);
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// `hash_map_clear_keys` empties the keys but leaves the value words, and the
// guard words before the table, as they were. Then, with home entry 1 for
// every key, keys 10 to 13 step by 3 into entries 1, 0, 3 and 2.
// `hash_map_erase_key_hashed` removes 11 once, leaves its value word alone,
// and key 12 is still found past the erased entry.
@expects(array<u32, 12>(1u, 1u, 0u, 3u, 2u, 1u, 0u, 4294967295u, 3u, 40u, 0u, 0u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_clear_keys_and_erase_key_leave_values(ctx: WorkgroupContext) -> array<u32, 12> {
    let keys = atomic_scratch_acquire(5u, ctx);
    let values = scratch_acquire(5u, ctx);
    var result = array<u32, 12>();
    if allocation_ok(keys) && allocation_ok(values) {
        let map = RawWorkgroupHashMap(keys.first + 1u, values.first + 1u, 4u, 1u);
        // Guard words before the table, stale keys, and value words 40 to 43.
        if ctx.index == 0u {
            atomicStore(&atomic_scratch[keys.first], 0x5eedu);
            scratch[values.first] = 0x5eedu;
            for(var i = 0u; i < 4u; i++) {
                atomicStore(&atomic_scratch[keys.first + 1u + i], 7u);
                scratch[values.first + 1u + i] = 40u + i;
            }
        }
        hash_map_clear_keys(&atomic_scratch, map, ctx);
        if ctx.index == 0u {
            var kept = atomicLoad(&atomic_scratch[keys.first]) == 0x5eedu
                && scratch[values.first] == 0x5eedu;
            for(var i = 0u; i < 4u; i++) {
                kept = kept && atomicLoad(&atomic_scratch[keys.first + 1u + i]) == probe_empty_key
                    && scratch[values.first + 1u + i] == 40u + i;
            }
            outcome[0] = u32(kept);
            for(var i = 0u; i < 4u; i++) {
                outcome[1u + i] = hash_map_insert_if_absent_hashed(
                        &atomic_scratch,
                        map,
                        10u + i,
                        1u,
                    ).slot;
            }
            outcome[5] = u32(hash_map_erase_key_hashed(&atomic_scratch, map, 11u, 1u));
            outcome[6] = u32(hash_map_erase_key_hashed(&atomic_scratch, map, 11u, 1u));
            outcome[7] = hash_map_find_hashed(&atomic_scratch, map, 11u, 1u);
            outcome[8] = hash_map_find_hashed(&atomic_scratch, map, 12u, 1u);
            outcome[9] = scratch[hash_map_value_index(map, 0u, 0u)];
            outcome[10] = u32(hash_map_erase_key_hashed(&atomic_scratch, map, 14u, 1u));
            // The erased entry isn't reused by insert-if-absent: the table is full.
            outcome[11] = u32(
                    hash_map_insert_if_absent_hashed(&atomic_scratch, map, 14u, 1u).status
                    != hash_map_full,
                );
        }
        workgroupBarrier();
        for(var i = 0u; i < 12u; i++) {
            result[i] = outcome[i];
        }
        scratch_release(values, ctx);
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// A set of keys 0 to 4. Every lane erases key `index % 5` and the missing key
// 5 with `hash_map_erase_key`: each key that some lane erases has exactly one
// winner, and keys no lane reaches stay in the set.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_hash_map_erase_key_concurrent_duplicates_have_one_winner(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let keys = atomic_scratch_acquire(8u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(keys) {
        let map = RawWorkgroupHashMap(keys.first, 0u, 8u, 0u);
        hash_map_clear_keys(&atomic_scratch, map, ctx);
        if ctx.index == 0u {
            for(var k = 0u; k < 5u; k++) {
                _ = hash_map_insert_if_absent(&atomic_scratch, map, k);
            }
        }
        workgroupBarrier();
        let won = hash_map_erase_key(&atomic_scratch, map, ctx.index % 5u);
        let missing_won = hash_map_erase_key(&atomic_scratch, map, 5u);
        let winners = reduce_sum_u32(u32(won), ctx);
        let missing_winners = reduce_sum_u32(u32(missing_won), ctx);
        workgroupBarrier();
        result.x = winners == min(WORKGROUP_SIZE, 5u);
        result.y = missing_winners == 0u;
        var remaining = 0u;
        var stale = false;
        for(var k = 0u; k < 5u; k++) {
            let held = hash_map_contains(&atomic_scratch, map, k);
            remaining += u32(held);
            stale = stale || (held && k < WORKGROUP_SIZE);
        }
        result.z = remaining == 5u - min(WORKGROUP_SIZE, 5u);
        result.w = !stale;
        workgroupBarrier();
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// Every lane inserts key `index % 5`: each distinct key gets exactly one
// `new`, duplicates share its slot, and the winner's value is visible to every
// lane after a barrier. The ordinary buffer leaves room for the reductions'
// `WORKGROUP_SIZE` words at every tested size up to 1024.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_hash_map_concurrent_duplicates_have_one_winner(ctx: WorkgroupContext) -> vec4<bool> {
    let keys = atomic_scratch_acquire(8u, ctx);
    let values = scratch_acquire(8u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(keys) && allocation_ok(values) {
        let map = RawWorkgroupHashMap(keys.first, values.first, 8u, 1u);
        hash_map_clear(&atomic_scratch, &scratch, map, 0u, ctx);
        let key = ctx.index % 5u;
        let inserted = hash_map_insert_if_absent(&atomic_scratch, map, key);
        if inserted.status == hash_map_new {
            scratch[hash_map_value_index(map, inserted.slot, 0u)] = 100u + key;
        }
        let winners = reduce_sum_u32(u32(inserted.status == hash_map_new), ctx);
        let present = reduce_sum_u32(u32(inserted.status == hash_map_present), ctx);
        workgroupBarrier();
        let found = hash_map_find(&atomic_scratch, map, key);
        result.x = winners == min(WORKGROUP_SIZE, 5u) && present == WORKGROUP_SIZE - winners;
        result.y = found == inserted.slot;
        result.z = scratch[hash_map_value_index(map, found, 0u)] == 100u + key;
        result.w = !hash_map_contains(&atomic_scratch, map, 5u);
        workgroupBarrier();
        scratch_release(values, ctx);
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// A four-entry set: once full, new keys report full and existing keys are
// still found as present. Clearing after cross-lane reads empties it for reuse.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
fn test_hash_map_full_set_then_clear_and_rebuild(ctx: WorkgroupContext) -> vec4<bool> {
    let keys = atomic_scratch_acquire(4u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(keys) {
        let map = RawWorkgroupHashMap(keys.first, 0u, 4u, 0u);
        hash_map_clear_keys(&atomic_scratch, map, ctx);
        let inserted = hash_map_insert_if_absent(&atomic_scratch, map, ctx.index);
        let stored = min(WORKGROUP_SIZE, 4u);
        let winners = reduce_sum_u32(u32(inserted.status == hash_map_new), ctx);
        let full = reduce_sum_u32(
                u32(inserted.status == hash_map_full && inserted.slot == hash_map_missing),
                ctx,
            );
        result.x = winners == stored && full == WORKGROUP_SIZE - stored;
        workgroupBarrier();
        // In the full table, a stored key is found again at its slot, and a
        // key that didn't fit still doesn't.
        let again = hash_map_insert_if_absent(&atomic_scratch, map, ctx.index);
        let consistent = select(
                again.status == hash_map_full,
                again.status == hash_map_present && again.slot == inserted.slot
                && hash_map_find(&atomic_scratch, map, ctx.index) == inserted.slot,
                inserted.status == hash_map_new,
            );
        result.y = reduce_sum_u32(u32(consistent), ctx) == WORKGROUP_SIZE;
        hash_map_clear_keys(&atomic_scratch, map, ctx);
        var empty = true;
        for(var slot = 0u; slot < 4u; slot++) {
            empty = empty && atomicLoad(&atomic_scratch[keys.first + slot]) == probe_empty_key;
        }
        result.z = empty && !hash_map_contains(&atomic_scratch, map, ctx.index);
        let rebuilt = hash_map_insert_if_absent(&atomic_scratch, map, 1000u + ctx.index);
        let rebuilt_winners = reduce_sum_u32(u32(rebuilt.status == hash_map_new), ctx);
        result.w = rebuilt_winners == stored;
        workgroupBarrier();
        atomic_scratch_release(keys, ctx);
    }
    return result;
}

// Every lane inserts its own key exclusively, erases it with the default
// hash, then inserts it again into the erased entries. Each phase gives every
// lane its own entry, and the erase fills that entry's value word.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2048u)
@pipeline_override(SCRATCH_SIZE, 3072u)
fn test_hash_map_exclusive_inserts_and_erases_of_distinct_keys(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let keys = atomic_scratch_acquire(2048u, ctx);
    let values = scratch_acquire(2048u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(keys) && allocation_ok(values) {
        let map = RawWorkgroupHashMap(keys.first, values.first, 2048u, 1u);
        hash_map_clear(&atomic_scratch, &scratch, map, 0u, ctx);
        let key = 3u * ctx.index;
        let first = hash_map_insert_exclusive(&atomic_scratch, map, key);
        let new_count = reduce_sum_u32(u32(first.status == hash_map_new), ctx);
        workgroupBarrier();
        result.x =
            new_count == WORKGROUP_SIZE && hash_map_find(&atomic_scratch, map, key) == first.slot
            && hash_map_contains_hashed(&atomic_scratch, map, key, lowbias32_u32(key));
        workgroupBarrier();
        let erased = hash_map_erase(&atomic_scratch, &scratch, map, key, 60u);
        let erase_count = reduce_sum_u32(u32(erased == first.slot), ctx);
        workgroupBarrier();
        result.y = erase_count == WORKGROUP_SIZE && !hash_map_contains(&atomic_scratch, map, key)
            && scratch[hash_map_value_index(map, first.slot, 0u)] == 60u;
        workgroupBarrier();
        let again = hash_map_insert_exclusive(&atomic_scratch, map, key);
        let again_count = reduce_sum_u32(u32(again.status == hash_map_new), ctx);
        workgroupBarrier();
        result.z = again_count == WORKGROUP_SIZE
            && hash_map_find(&atomic_scratch, map, key) == again.slot;
        // Keys never inserted stay missing.
        result.w = !hash_map_contains(&atomic_scratch, map, key + 1u);
        workgroupBarrier();
        scratch_release(values, ctx);
        atomic_scratch_release(keys, ctx);
    }
    return result;
}
