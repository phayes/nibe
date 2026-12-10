// Generated from src/shaders/collections/workgroup/raw/id_counter.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::id_counter::id_counter_none;
import nibe_gpu::collections::workgroup::raw::id_counter::{
    RawWorkgroupIdCounter,
    RawWorkgroupIdCounterSet_vec2u,
    id_counter_set_take_vec2u,
    id_counter_take,
    id_counter_take_batch,
    id_counter_take_up_to
};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_release
};

// Counters live one word into an atomic scratch region, after a guard word.
// Marks count how often each ID was handed out. The ordinary buffer leaves room
// for the reductions' `WORKGROUP_SIZE` words at every tested size up to 1024.

const guard = 0x5a5a5a5au;

// Results of single-invocation sequences, published by lane 0 to every lane.
var<workgroup> outcome: vec3u;

// Lane 0 writes the guard and `words`, then every lane waits for them.
fn init_words(base: u32, words: array<u32, 4>, count: u32, ctx: WorkgroupContext) {
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[base], guard);
        for(var i = 0u; i < count; i++) {
            atomicStore(&atomic_scratch[base + 1u + i], words[i]);
        }
    }
    workgroupBarrier();
}

// Adds 1 to the mark of each ID from `first` up to `first + count`, for IDs
// from `low` on; marks start at `marks`.
fn mark(marks: u32, low: u32, first: u32, count: u32) {
    for(var id = first; id < first + count; id++) {
        atomicAdd(&atomic_scratch[marks + id - low], 1u);
    }
}

// Every lane asks for one ID from a counter with 10 left: exactly
// min(WORKGROUP_SIZE, 10) lanes get one, each ID once, and the rest are refused.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_take_hands_out_each_id_once(ctx: WorkgroupContext) -> vec4<bool> {
    let base_region = atomic_scratch_acquire(3u, ctx);
    let marks_region = atomic_scratch_acquire(10u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(base_region) && allocation_ok(marks_region) {
        let base = base_region.first;
        let marks = marks_region.first;
        if ctx.index < 10u {
            atomicStore(&atomic_scratch[marks + ctx.index], 0u);
        }
        init_words(base, array<u32, 4>(10u, 0u, 0u, 0u), 2u, ctx);
        let counter = RawWorkgroupIdCounter(base + 1u, base + 2u, 20u);
        let id = id_counter_take(&atomic_scratch, counter, 1u);
        if id != id_counter_none {
            mark(marks, 10u, id, 1u);
        }
        let granted = reduce_sum_u32(u32(id != id_counter_none), ctx);
        workgroupBarrier();
        let expected = min(WORKGROUP_SIZE, 10u);
        var once = true;
        for(var i = 0u; i < expected; i++) {
            once = once && atomicLoad(&atomic_scratch[marks + i]) == 1u;
        }
        result.x = granted == expected && once;
        result.y = id == id_counter_none || (id >= 10u && id < 20u);
        result.z = atomicLoad(&atomic_scratch[base + 1u]) == 10u + expected
            && atomicLoad(&atomic_scratch[base + 2u]) == WORKGROUP_SIZE - expected;
        result.w = atomicLoad(&atomic_scratch[base]) == guard
            && id_counter_take(&atomic_scratch, counter, 0u) == id_counter_none;
        workgroupBarrier();
        atomic_scratch_release(marks_region, ctx);
        atomic_scratch_release(base_region, ctx);
    }
    return result;
}

// One invocation asks for 5 IDs with 2 left: it gets IDs 18 and 19, and the
// other 3 are refused. An exact take of 1 then fails and is refused too.
@expects(vec4u(18u, 2u, 4294967295u, 4u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
fn test_id_counter_take_up_to_grants_what_is_left(ctx: WorkgroupContext) -> vec4u {
    let base_region = atomic_scratch_acquire(3u, ctx);
    var result = vec4u(0u);
    if allocation_ok(base_region) {
        let base = base_region.first;
        init_words(base, array<u32, 4>(18u, 0u, 0u, 0u), 2u, ctx);
        let counter = RawWorkgroupIdCounter(base + 1u, base + 2u, 20u);
        if ctx.index == 0u {
            let partial = id_counter_take_up_to(&atomic_scratch, counter, 5u);
            let exact = id_counter_take(&atomic_scratch, counter, 1u);
            outcome = vec3u(partial.first, partial.count, exact);
        }
        workgroupBarrier();
        result = vec4u(outcome, atomicLoad(&atomic_scratch[base + 2u]));
        workgroupBarrier();
        atomic_scratch_release(base_region, ctx);
    }
    return result;
}

// Every lane asks for `index % 3` IDs in one batch. With room for all, each
// ID goes to one lane; with too little room, every lane gets none and the
// whole total is refused.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2112u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_take_batch_is_all_or_nothing(ctx: WorkgroupContext) -> vec4<bool> {
    let base_region = atomic_scratch_acquire(3u, ctx);
    let marks_region = atomic_scratch_acquire(2048u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(base_region) && allocation_ok(marks_region) {
        let base = base_region.first;
        let marks = marks_region.first;
        for(var i = ctx.index; i < 2048u; i += WORKGROUP_SIZE) {
            atomicStore(&atomic_scratch[marks + i], 0u);
        }
        init_words(base, array<u32, 4>(0u, 0u, 0u, 0u), 2u, ctx);
        let count = ctx.index % 3u;
        let total = reduce_sum_u32(count, ctx);
        let roomy = RawWorkgroupIdCounter(base + 1u, base + 2u, 2048u);
        let first = id_counter_take_batch(&atomic_scratch, roomy, count, ctx);
        if first != id_counter_none {
            mark(marks, 0u, first, count);
        }
        let marked = reduce_sum_u32(u32(first != id_counter_none) * count, ctx);
        workgroupBarrier();
        var once = true;
        for(var i = 0u; i < total; i++) {
            once = once && atomicLoad(&atomic_scratch[marks + i]) == 1u;
        }
        result.x = marked == total && once && atomicLoad(&atomic_scratch[base + 1u]) == total;
        result.y = (count == 0u) == (first == id_counter_none);
        // A counter with one ID fewer than the total refuses the whole batch.
        let tight = RawWorkgroupIdCounter(base + 1u, base + 2u, 2u * total - 1u);
        let denied = id_counter_take_batch(&atomic_scratch, tight, count, ctx);
        workgroupBarrier();
        result.z = denied == id_counter_none || total == 0u;
        result.w = atomicLoad(&atomic_scratch[base + 1u]) == total
            && atomicLoad(&atomic_scratch[base + 2u]) == total;
        workgroupBarrier();
        atomic_scratch_release(marks_region, ctx);
        atomic_scratch_release(base_region, ctx);
    }
    return result;
}

// Every lane takes one unit of (1, 2) IDs from two counters with 50 and 100
// IDs: min(WORKGROUP_SIZE, 50) lanes succeed, and both counters advance and
// refuse together.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_set_takes_from_every_counter_or_none(ctx: WorkgroupContext) -> vec4<bool> {
    let base_region = atomic_scratch_acquire(7u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(base_region) {
        let base = base_region.first;
        if ctx.index == 0u {
            for(var i = 0u; i < 6u; i++) {
                atomicStore(&atomic_scratch[base + 1u + i], 0u);
            }
        }
        init_words(base, array<u32, 4>(0u, 0u, 0u, 0u), 0u, ctx);
        let words = vec2u(base + 1u, base + 2u);
        let counters = RawWorkgroupIdCounterSet_vec2u(
                words,
                words + 2u,
                words + 4u,
                vec2u(50u, 100u),
            );
        let grant = id_counter_set_take_vec2u(&atomic_scratch, counters, vec2u(1u, 2u), 1u);
        let granted = reduce_sum_u32(grant.units, ctx);
        workgroupBarrier();
        let expected = min(WORKGROUP_SIZE, 50u);
        let refused = WORKGROUP_SIZE - expected;
        result.x = granted == expected;
        result.y = select(
                all(grant.first == vec2u(id_counter_none)),
                grant.first.x < 50u && grant.first.y < 100u && grant.first.y % 2u == 0u,
                grant.units == 1u,
            );
        result.z = atomicLoad(&atomic_scratch[base + 1u]) == expected
            && atomicLoad(&atomic_scratch[base + 2u]) == 2u * expected;
        result.w = atomicLoad(&atomic_scratch[base + 5u]) == refused
            && atomicLoad(&atomic_scratch[base + 6u]) == 2u * refused;
        workgroupBarrier();
        atomic_scratch_release(base_region, ctx);
    }
    return result;
}
