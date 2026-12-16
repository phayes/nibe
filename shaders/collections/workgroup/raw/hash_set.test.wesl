// Generated from src/shaders/collections/workgroup/raw/hash_set.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::raw::hash_set::{
    RawWorkgroupHashSet,
    hash_set_clear,
    hash_set_contains,
    hash_set_contains_hashed,
    hash_set_insert,
    hash_set_insert_exclusive,
    hash_set_insert_exclusive_hashed,
    hash_set_insert_hashed,
    hash_set_remove,
    hash_set_remove_hashed
};
import nibe_gpu::collections::workgroup::hash_map::{hash_map_new, hash_map_present};
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;

var<workgroup> keys: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
var<workgroup> results: array<u32, 16>;

// Keys 10 through 14 step by 3 modulo 4. Starting at slot 1 visits
// slots 1, 0, 3, 2, or words 3, 2, 5, 4 in this array.
@expects(array<u32, 16>(0u, 0u, 0u, 0u, 2u, 1u, 0u, 0xfffffffeu, 1u, 0u, 2u, 1u, 0u, 2u, 14u, 13u))
fn test_hash_set_collision_chain(ctx: WorkgroupContext) -> array<u32, 16> {
    let table = RawWorkgroupHashSet(2u, 4u);
    hash_set_clear(&keys, table, ctx);
    if ctx.index == 0u {
        for(var i = 0u; i < 5u; i++) {
            results[i] = hash_set_insert_hashed(&keys, table, 10u + i, 1u);
        }
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[5] = u32(hash_set_remove_hashed(&keys, table, 11u, 1u));
        results[6] = u32(hash_set_remove_hashed(&keys, table, 11u, 1u));
        results[7] = atomicLoad(&keys[2]);
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[8] = u32(hash_set_contains_hashed(&keys, table, 13u, 1u));
        results[9] = u32(hash_set_contains_hashed(&keys, table, 11u, 1u));
        results[10] = hash_set_insert_hashed(&keys, table, 14u, 1u);
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[11] = hash_set_insert_exclusive_hashed(&keys, table, 13u, 1u);
        results[12] = hash_set_insert_exclusive_hashed(&keys, table, 14u, 1u);
        results[13] = hash_set_insert_exclusive_hashed(&keys, table, 15u, 1u);
        results[14] = atomicLoad(&keys[2]);
        results[15] = atomicLoad(&keys[4]);
    }
    workgroupBarrier();
    return results;
}

@expects(array<u32, 9>(123u, 456u, 0u, 2u, 1u, 0u, 0xfffffffdu, 0u, 1u))
fn test_hash_set_single_entry_reuse_and_clear(ctx: WorkgroupContext) -> array<u32, 9> {
    let table = RawWorkgroupHashSet(1u, 1u);
    if ctx.index == 0u {
        atomicStore(&keys[0], 123u);
        atomicStore(&keys[2], 456u);
    }
    hash_set_clear(&keys, table, ctx);
    if ctx.index == 0u {
        results[2] = hash_set_insert(&keys, table, 0u);
        results[3] = hash_set_insert(&keys, table, 0xfffffffdu);
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[4] = u32(hash_set_remove(&keys, table, 0u));
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[5] = hash_set_insert_exclusive(&keys, table, 0xfffffffdu);
    }
    workgroupBarrier();
    let stored = atomicLoad(&keys[1]);
    hash_set_clear(&keys, table, ctx);
    let absent = !hash_set_contains(&keys, table, 0xfffffffdu);
    workgroupBarrier();
    if ctx.index == 0u {
        results[6] = hash_set_insert(&keys, table, 0u);
    }
    workgroupBarrier();
    return array<u32, 9>(
            atomicLoad(&keys[0]),
            atomicLoad(&keys[2]),
            results[2],
            results[3],
            results[4],
            results[5],
            stored,
            results[6],
            u32(absent),
        );
}

var<workgroup> added: atomic<u32>;
var<workgroup> present: atomic<u32>;
var<workgroup> removed: atomic<u32>;

@expects(vec4u(1u, 1u, 1u, 1u))
fn test_hash_set_duplicate_contention(ctx: WorkgroupContext) -> vec4u {
    let table = RawWorkgroupHashSet(0u, 8u);
    hash_set_clear(&keys, table, ctx);
    let status = hash_set_insert(&keys, table, 0xfffffffdu);
    atomicAdd(&added, u32(status == hash_map_new));
    atomicAdd(&present, u32(status == hash_map_present));
    workgroupBarrier();
    let found = hash_set_contains(&keys, table, 0xfffffffdu);
    workgroupBarrier();
    atomicAdd(&removed, u32(hash_set_remove(&keys, table, 0xfffffffdu)));
    workgroupBarrier();
    let gone = !hash_set_contains(&keys, table, 0xfffffffdu);
    return vec4u(
            atomicLoad(&added),
            u32(atomicLoad(&present) == WORKGROUP_SIZE - 1u),
            atomicLoad(&removed),
            u32(found && gone),
        );
}

// The default hash of zero starts at slot 0, which stays empty.
@expects(array<u32, 5>(0u, 1u, 1u, 0xfffffffeu, 0xffffffffu))
fn test_hash_set_custom_start(ctx: WorkgroupContext) -> array<u32, 5> {
    let table = RawWorkgroupHashSet(0u, 8u);
    hash_set_clear(&keys, table, ctx);
    if ctx.index == 0u {
        results[0] = hash_set_insert_exclusive_hashed(&keys, table, 0u, 15u);
    }
    workgroupBarrier();
    let first = atomicLoad(&keys[0]);
    let found = hash_set_contains_hashed(&keys, table, 0u, 15u);
    workgroupBarrier();
    if ctx.index == 0u {
        results[1] = u32(hash_set_remove_hashed(&keys, table, 0u, 15u));
    }
    workgroupBarrier();
    return array<u32, 5>(results[0], u32(found), results[1], atomicLoad(&keys[7]), first);
}

// In two slots every odd stride from slot 0 leads to slot 1.
@expects(vec4u(1u, 0u, 0xfffffffeu, 42u))
fn test_hash_set_insert_skips_tombstone(ctx: WorkgroupContext) -> vec4u {
    let table = RawWorkgroupHashSet(0u, 2u);
    hash_set_clear(&keys, table, ctx);
    if ctx.index == 0u {
        hash_set_insert_hashed(&keys, table, 41u, 0u);
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[0] = u32(hash_set_remove_hashed(&keys, table, 41u, 0u));
    }
    workgroupBarrier();
    if ctx.index == 0u {
        results[1] = hash_set_insert_hashed(&keys, table, 42u, 0u);
    }
    workgroupBarrier();
    return vec4u(results[0], results[1], atomicLoad(&keys[0]), atomicLoad(&keys[1]));
}

// All four new keys compete for the same first tombstone. Distribute
// them across the available lanes even when the workgroup has fewer than four.
@expects(vec4u(4u, 4u, 4u, 4u))
fn test_hash_set_exclusive_contention(ctx: WorkgroupContext) -> vec4u {
    let table = RawWorkgroupHashSet(0u, 4u);
    hash_set_clear(&keys, table, ctx);
    for(var i = ctx.index; i < 4u; i += WORKGROUP_SIZE) {
        hash_set_insert_hashed(&keys, table, i, 0u);
    }
    workgroupBarrier();
    for(var i = ctx.index; i < 4u; i += WORKGROUP_SIZE) {
        atomicAdd(&removed, u32(hash_set_remove_hashed(&keys, table, i, 0u)));
    }
    workgroupBarrier();
    var tombstones = 0u;
    for(var i = 0u; i < 4u; i++) {
        tombstones += u32(atomicLoad(&keys[i]) == 0xfffffffeu);
    }
    workgroupBarrier();
    for(var i = ctx.index; i < 4u; i += WORKGROUP_SIZE) {
        let status = hash_set_insert_exclusive_hashed(&keys, table, 10u + i, 0u);
        atomicAdd(&added, u32(status == hash_map_new));
    }
    workgroupBarrier();
    var found = 0u;
    for(var i = 0u; i < 4u; i++) {
        found += u32(hash_set_contains_hashed(&keys, table, 10u + i, 0u));
    }
    return vec4u(atomicLoad(&removed), tombstones, atomicLoad(&added), found);
}
