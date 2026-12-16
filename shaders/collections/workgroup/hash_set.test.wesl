// Generated from src/shaders/collections/workgroup/hash_set.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::hash_set::{
    hash_set_clear,
    hash_set_contains,
    hash_set_create,
    hash_set_destroy,
    hash_set_insert,
    hash_set_ok,
    hash_set_remove
};
import nibe_gpu::collections::workgroup::hash_map::{hash_map_full, hash_map_new, hash_map_present};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_POOL_BLOCK_WORDS,
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch_acquire,
    atomic_scratch_max_missing,
    atomic_scratch_release,
    scratch_acquire,
    scratch_release
};

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(ATOMIC_SCRATCH_POOL_BLOCK_WORDS, 4u)
fn test_hash_set_duplicate_winners_and_tombstones(ctx: WorkgroupContext) -> array<bool, 8> {
    let handle = hash_set_create(2u, ctx);
    var result = array<bool, 8>();
    if hash_set_ok(handle) {
        let high = 0xfffffffdu;
        // The two entries occupy one four-word block at the pool end.
        result[6] = handle.keys.first == 60u;
        result[7] = !hash_set_contains(handle, 0u) && !hash_set_contains(handle, high);
        workgroupBarrier();
        let status = hash_set_insert(handle, 0u);
        _ = hash_set_insert(handle, high);
        workgroupBarrier();
        let winners = reduce_sum_u32(u32(status == hash_map_new), ctx);
        result[0] = winners == 1u && (status == hash_map_new || status == hash_map_present);
        result[1] = hash_set_contains(handle, 0u) && hash_set_contains(handle, high)
            && !hash_set_contains(handle, 1u);
        workgroupBarrier();

        result[2] = hash_set_insert(handle, 1u) == hash_map_full
            && hash_set_insert(handle, high) == hash_map_present;
        workgroupBarrier();
        let removed = hash_set_remove(handle, 0u);
        let removals = reduce_sum_u32(u32(removed), ctx);
        workgroupBarrier();
        result[3] = removals == 1u && !hash_set_contains(handle, 0u)
            && hash_set_contains(handle, high);
        workgroupBarrier();
        result[4] = hash_set_insert(handle, 0u) == hash_map_full
            && hash_set_insert(handle, 1u) == hash_map_full;

        hash_set_clear(handle, ctx);
        let empty = !hash_set_contains(handle, high);
        workgroupBarrier();
        _ = hash_set_insert(handle, 1u);
        _ = hash_set_insert(handle, 2u);
        workgroupBarrier();
        result[5] = empty && hash_set_contains(handle, 1u) && hash_set_contains(handle, 2u);
        hash_set_destroy(handle, ctx);
    }
    return result;
}

// Every lane reads the next lane's key, including the wrap back to lane zero.
@expects(vec3<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1024u)
fn test_hash_set_distinct_keys_across_lanes(ctx: WorkgroupContext) -> vec3<bool> {
    let handle = hash_set_create(1024u, ctx);
    var result = vec3<bool>();
    if hash_set_ok(handle) {
        result.x = hash_set_insert(handle, ctx.index) == hash_map_new;
        workgroupBarrier();
        let next = select(ctx.index + 1u, 0u, ctx.index + 1u == WORKGROUP_SIZE);
        result.y = hash_set_contains(handle, next);
        result.z = hash_set_destroy(handle, ctx);
    }
    return result;
}

// Occupy all ordinary scratch. Two live sets must use distinct atomic
// regions, and destroying the older one must leave the younger one intact.
@expects(array<bool, 6>(true, true, true, true, true, true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 64u)
fn test_hash_set_offsets_and_pool_reuse(ctx: WorkgroupContext) -> array<bool, 6> {
    let ordinary = scratch_acquire(64u, ctx);
    let a = hash_set_create(32u, ctx);
    let b = hash_set_create(32u, ctx);
    var result = array<bool, 6>();
    if hash_set_ok(a) && hash_set_ok(b) {
        result[0] = a.keys.first == 32u && b.keys.first == 0u;
        _ = hash_set_insert(a, 7u);
        _ = hash_set_insert(b, 9u);
        workgroupBarrier();
        result[1] = hash_set_contains(a, 7u) && !hash_set_contains(b, 7u);
        result[2] = hash_set_destroy(a, ctx);
        let c = hash_set_create(32u, ctx);
        if hash_set_ok(c) {
            result[3] = c.keys.first == 32u && !hash_set_contains(c, 7u)
                && hash_set_contains(b, 9u);
            hash_set_destroy(c, ctx);
        }
        hash_set_destroy(b, ctx);
    }
    if allocation_ok(ordinary) {
        result[4] = scratch_release(ordinary, ctx);
    }
    let whole = atomic_scratch_acquire(64u, ctx);
    if allocation_ok(whole) {
        result[5] = atomic_scratch_release(whole, ctx);
    }
    return result;
}

@expects(vec4u(1u, 1u, 1u, 1u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
fn test_hash_set_exhaustion_preserves_live_set(ctx: WorkgroupContext) -> vec4u {
    let single = hash_set_create(1u, ctx);
    var result = vec4u();
    if hash_set_ok(single) {
        _ = hash_set_insert(single, 42u);
        workgroupBarrier();
        let failed = hash_set_create(64u, ctx);
        result.x = u32(!hash_set_ok(failed));
        result.y = atomic_scratch_max_missing(ctx);
        result.z = u32(hash_set_contains(single, 42u));
        hash_set_destroy(single, ctx);
        let retry = hash_set_create(64u, ctx);
        if hash_set_ok(retry) {
            result.w = u32(hash_set_destroy(retry, ctx));
        }
    }
    return result;
}
