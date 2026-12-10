// Generated from src/shaders/collections/workgroup/hash_map.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::hash_map::{
    WorkgroupHashMap,
    hash_map_clear,
    hash_map_create,
    hash_map_destroy,
    hash_map_full,
    hash_map_get,
    hash_map_insert,
    hash_map_new,
    hash_map_ok,
    hash_map_present,
    hash_map_remove
};
import nibe_gpu::collectives::reduce::{reduce_max_u32, reduce_min_u32, reduce_sum_u32};
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch_acquire,
    atomic_scratch_max_missing,
    atomic_scratch_release,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};

// Results of single-invocation sequences, published by lane 0 to every lane.
var<workgroup> outcome: array<u32, 8>;

// The tests that reduce use 64 atomic words, in one-word pool blocks, and
// 1100 ordinary words, in 18-word pool blocks. A map's values then take one
// block at the top, leaving the reductions' `WORKGROUP_SIZE` stack words free
// at every tested size up to 1024.

// Every lane inserts the shared key 42 and its own key `index % 7`, each with
// a value unique to the lane. Exactly one insert of each key wins, and after a
// barrier every lane reads the winner's value. A second insert of each key
// reports `present` and leaves the value unchanged.
@expects(array<bool, 6>(true, true, true, true, true, true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1100u)
fn test_hash_map_default_duplicate_inserts_keep_first_value(
    ctx: WorkgroupContext,
) -> array<bool, 6> {
    let map: WorkgroupHashMap = hash_map_create(16u, ctx);
    var result = array<bool, 6>();
    if hash_map_ok(map) {
        let key = ctx.index % 7u;
        let shared_status = hash_map_insert(map, 42u, 1000u + ctx.index);
        let own_status = hash_map_insert(map, key, 100u + ctx.index);
        workgroupBarrier();
        let first_value = hash_map_get(map, 42u, 0xffffffffu);
        let own = hash_map_get(map, key, 0xffffffffu);

        // Keys go at the top of the atomic buffer, values at the top of the
        // ordinary one.
        result[0] = map.keys.first == 48u && map.values.first == 1082u;

        // One winner for the shared key, and every lane reads its value.
        let shared_winners = reduce_sum_u32(u32(shared_status == hash_map_new), ctx);
        let shared_low = reduce_min_u32(first_value, ctx);
        let shared_high = reduce_max_u32(first_value, ctx);
        result[1] = shared_winners == 1u && shared_low == shared_high
            && first_value - 1000u < WORKGROUP_SIZE;
        result[2] = shared_status != hash_map_new || first_value == 1000u + ctx.index;

        // One winner per own key. The winner of key `k` is read by every lane
        // whose index is `k` modulo 7, so the lanes' reads sum to each winning
        // value times its key's lane count.
        let own_winners = reduce_sum_u32(u32(own_status == hash_map_new), ctx);
        let key_lanes = (WORKGROUP_SIZE + 6u - key) / 7u;
        let winner_total = reduce_sum_u32(
                select(0u, (100u + ctx.index) * key_lanes, own_status == hash_map_new),
                ctx,
            );
        let read_total = reduce_sum_u32(own, ctx);
        result[3] = own_winners == min(WORKGROUP_SIZE, 7u) && read_total == winner_total
            && own % 7u == (100u + key) % 7u;
        result[4] = own_status != hash_map_new || own == 100u + ctx.index;
        workgroupBarrier();

        // Inserting again finds the key and keeps the first value.
        let again = hash_map_insert(map, 42u, 7u) == hash_map_present
            && hash_map_insert(map, key, 7u) == hash_map_present;
        workgroupBarrier();
        result[5] = again && hash_map_get(map, 42u, 0u) == first_value
            && hash_map_get(map, key, 0u) == own;
        workgroupBarrier();
        hash_map_destroy(map, ctx);
    }
    return result;
}

// A full map of four keys refuses a fifth with `full`, still reports its own
// keys as `present` without changing their values, and returns the fallback
// for keys it doesn't hold.
@expects(array<u32, 8>(0u, 2u, 1u, 20u, 21u, 22u, 23u, 777u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_default_full_present_and_fallback(ctx: WorkgroupContext) -> array<u32, 8> {
    let map: WorkgroupHashMap = hash_map_create(4u, ctx);
    var result = array<u32, 8>();
    if hash_map_ok(map) {
        if ctx.index == 0u {
            var news = 0u;
            for(var i = 0u; i < 4u; i++) {
                news += u32(hash_map_insert(map, 10u + i, 20u + i) == hash_map_new);
            }
            outcome[0] = 4u - news;
            outcome[1] = hash_map_insert(map, 14u, 30u);
            outcome[2] = hash_map_insert(map, 11u, 31u);
        }
        workgroupBarrier();
        result[0] = outcome[0];
        result[1] = outcome[1];
        result[2] = outcome[2];
        for(var i = 0u; i < 4u; i++) {
            result[3u + i] = hash_map_get(map, 10u + i, 777u);
        }
        result[7] = hash_map_get(map, 14u, 777u);
        workgroupBarrier();
        hash_map_destroy(map, ctx);
    }
    return result;
}

// Every lane removes each of a full map's four keys, plus a missing key:
// exactly one removal of each key wins. Removed keys read as the fallback, and
// the map stays full, even for a removed key, until a clear. After the clear
// the old keys are gone, though their value words still hold old values, and
// the map takes four new entries again.
@expects(array<u32, 8>(4u, 777u, 2u, 2u, 0u, 50u, 777u, 2u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1100u)
fn test_hash_map_default_remove_then_clear(ctx: WorkgroupContext) -> array<u32, 8> {
    let map: WorkgroupHashMap = hash_map_create(4u, ctx);
    var result = array<u32, 8>();
    if hash_map_ok(map) {
        if ctx.index == 0u {
            for(var i = 0u; i < 4u; i++) {
                _ = hash_map_insert(map, 10u + i, 20u + i);
            }
        }
        workgroupBarrier();
        var removed = 0u;
        for(var i = 0u; i < 5u; i++) {
            removed += u32(hash_map_remove(map, 10u + i));
        }
        result[0] = reduce_sum_u32(removed, ctx);
        workgroupBarrier();
        // Any stored value (20 to 23) would pull the minimum below the fallback.
        var lowest = 0xffffffffu;
        for(var i = 0u; i < 4u; i++) {
            lowest = min(lowest, hash_map_get(map, 10u + i, 777u));
        }
        result[1] = lowest;
        workgroupBarrier();
        if ctx.index == 0u {
            outcome[0] = hash_map_insert(map, 14u, 30u);
            outcome[1] = hash_map_insert(map, 10u, 30u);
        }
        workgroupBarrier();
        result[2] = outcome[0];
        result[3] = outcome[1];

        // Clear, then reuse: one key with a new value, then three more fill
        // the map before a fifth is refused.
        hash_map_clear(map, ctx);
        if ctx.index == 0u {
            outcome[2] = hash_map_insert(map, 11u, 50u);
            for(var i = 0u; i < 3u; i++) {
                _ = hash_map_insert(map, 20u + i, 60u + i);
            }
            outcome[3] = hash_map_insert(map, 23u, 63u);
        }
        workgroupBarrier();
        result[4] = outcome[2];
        result[5] = hash_map_get(map, 11u, 777u);
        result[6] = hash_map_get(map, 12u, 777u);
        result[7] = outcome[3];
        workgroupBarrier();
        hash_map_destroy(map, ctx);
    }
    return result;
}

// Too few atomic words: creation fails before taking value words, records
// the atomic shortfall, and leaves both buffers free.
@expects(vec4u(4294967295u, 24u, 0u, 0u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 40u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_default_create_fails_without_key_room(ctx: WorkgroupContext) -> vec4u {
    let map: WorkgroupHashMap = hash_map_create(64u, ctx);
    let keys_missing = atomic_scratch_max_missing(ctx);
    let values_missing = scratch_max_missing(ctx);
    let whole = scratch_acquire(64u, ctx);
    if allocation_ok(whole) {
        scratch_release(whole, ctx);
    }
    return vec4u(map.keys.first, keys_missing, values_missing, whole.first);
}

// Insufficient value capacity after allocating keys: creation gives the keys
// back, so the whole
// atomic buffer is free again, and records the ordinary shortfall of 64 value
// words, in one-word blocks, against 40 available.
@expects(vec4u(4294967295u, 0u, 0u, 24u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 40u)
fn test_hash_map_default_create_releases_keys_when_values_fail(ctx: WorkgroupContext) -> vec4u {
    let map: WorkgroupHashMap = hash_map_create(64u, ctx);
    let atomic_whole = atomic_scratch_acquire(64u, ctx);
    if allocation_ok(atomic_whole) {
        atomic_scratch_release(atomic_whole, ctx);
    }
    return vec4u(
            map.keys.first,
            atomic_whole.first,
            atomic_scratch_max_missing(ctx),
            scratch_max_missing(ctx),
        );
}

// Maps destroyed out of order free their blocks for reuse: destroying the
// first of two maps lets a third take its place, each map keeps its own
// values, and destroying the rest frees both buffers.
@expects(array<u32, 10>(56u, 56u, 48u, 48u, 56u, 56u, 0u, 1u, 0u, 0u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_map_default_maps_destroy_in_any_order(ctx: WorkgroupContext) -> array<u32, 10> {
    let a = hash_map_create(8u, ctx);
    let b = hash_map_create(8u, ctx);
    // The stack end keeps the 48 words below b's values.
    let stack = scratch_acquire(48u, ctx);
    if allocation_ok(stack) {
        scratch_release(stack, ctx);
    }
    if hash_map_ok(a) {
        hash_map_destroy(a, ctx);
    }
    let c = hash_map_create(8u, ctx);
    var kept = 0u;
    if hash_map_ok(b) && hash_map_ok(c) {
        if ctx.index == 0u {
            _ = hash_map_insert(b, 5u, 7u);
            _ = hash_map_insert(c, 5u, 8u);
        }
        workgroupBarrier();
        kept = u32(
                hash_map_get(b, 5u, 0u) == 7u && hash_map_get(c, 5u, 0u) == 8u
                && hash_map_get(b, 6u, 0u) == 0u,
            );
        workgroupBarrier();
        hash_map_destroy(b, ctx);
        hash_map_destroy(c, ctx);
    }
    let atomic_whole = atomic_scratch_acquire(64u, ctx);
    if allocation_ok(atomic_whole) {
        atomic_scratch_release(atomic_whole, ctx);
    }
    let whole = scratch_acquire(64u, ctx);
    if allocation_ok(whole) {
        scratch_release(whole, ctx);
    }
    return array<u32, 10>(
            a.keys.first,
            a.values.first,
            b.keys.first,
            b.values.first,
            c.keys.first,
            c.values.first,
            stack.first,
            kept,
            atomic_whole.first,
            whole.first,
        );
}
