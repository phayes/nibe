// Generated from src/shaders/collectives/histogram.test.wesl.j2. Do not edit.
import nibe_gpu::collectives::histogram::{
    BinRange,
    WorkgroupHistogram,
    histogram,
    histogram_add,
    histogram_begin,
    histogram_claim,
    histogram_claim_start,
    histogram_create,
    histogram_finish,
    histogram_ok,
    histogram_read,
    histogram_release
};
import nibe_gpu::collections::bitset::bitset_none;
import nibe_gpu::collections::workgroup::bitset::{
    bitset_claim,
    bitset_count,
    bitset_create,
    bitset_destroy,
    bitset_ok
};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_max_missing,
    atomic_scratch_release
};

// The ordinary buffer leaves room for the reductions' `WORKGROUP_SIZE` words
// at every tested size up to 1024.

// Two nested histograms: the outer one's counts survive the inner one, and
// each histogram's cursors sit right after its counts.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_histogram_default_nested_counts_and_claims(ctx: WorkgroupContext) -> vec4<bool> {
    let outer: WorkgroupHistogram = histogram_create(4u, ctx);
    var result = vec4<bool>(false);
    if histogram_ok(outer) {
        let digit = ctx.index % 4u;
        let counted: BinRange = histogram(outer, digit, digit, ctx);
        let inner = histogram_create(3u, ctx);
        if histogram_ok(inner) {
            // Each lane adds two items to bin `index % 3`.
            histogram_begin(inner, ctx);
            histogram_add(inner, ctx.index % 3u);
            histogram_add(inner, ctx.index % 3u);
            histogram_finish(inner, ctx);
            let range = histogram_read(inner, 2u);
            result.x =
                outer.region.first == 0u && inner.region.first == 8u
                && range.count == 2u * (WORKGROUP_SIZE / 3u)
                && range.start == 2u * (WORKGROUP_SIZE - WORKGROUP_SIZE / 3u);
            histogram_release(inner, ctx);
        }
        let kept = histogram_read(outer, digit);
        // Lanes below `WORKGROUP_SIZE` whose index leaves remainder `digit`.
        let expected = (WORKGROUP_SIZE - digit + 3u) / 4u;
        result.y = counted.count == expected && kept.count == expected
            && kept.start == counted.start;

        // Each lane claims one slot in its bin; claims fill each range exactly.
        histogram_claim_start(outer, ctx);
        let slot = histogram_claim(outer, digit);
        let in_range = slot >= kept.start && slot < kept.start + kept.count;
        result.z = reduce_sum_u32(u32(in_range), ctx) == WORKGROUP_SIZE;
        workgroupBarrier();
        // Each bin's cursor, just after the counts, has counted its claims.
        result.w = atomicLoad(&atomic_scratch[outer.region.first + 4u + digit]) == kept.count;
        workgroupBarrier();
        histogram_release(outer, ctx);
    }
    return result;
}

// Without room for counts and cursors, creation fails and records the shortfall.
@expects(vec3u(4294967295u, 8u, 0u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 40u)
fn test_histogram_default_create_fails_without_room(ctx: WorkgroupContext) -> vec3u {
    let h = histogram_create(24u, ctx);
    let whole = atomic_scratch_acquire(40u, ctx);
    if allocation_ok(whole) {
        atomic_scratch_release(whole, ctx);
    }
    return vec3u(h.region.first, atomic_scratch_max_missing(ctx), whole.first);
}

// A histogram at the stack end of `atomic_scratch` and a bitset at its pool
// end stay live together, and each keeps its own words.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_histogram_default_coexists_with_a_pool_collection(ctx: WorkgroupContext) -> vec4<bool> {
    let flags = bitset_create(64u, ctx);
    let h = histogram_create(8u, ctx);
    var result = vec4<bool>(false);
    if bitset_ok(flags) && histogram_ok(h) {
        let bin = ctx.index % 8u;
        let counted: BinRange = histogram(h, bin, bin, ctx);
        let claimed = bitset_claim(flags, ctx.index % 64u);
        workgroupBarrier();
        result.x = h.region.first == 0u && flags.region.first == 62u;
        result.y = counted.count == (WORKGROUP_SIZE - bin + 7u) / 8u
            && histogram_read(h, bin).count == counted.count;
        let winners = reduce_sum_u32(u32(claimed != bitset_none), ctx);
        result.z = winners == min(WORKGROUP_SIZE, 64u) && bitset_count(flags) == winners;
        workgroupBarrier();
        histogram_release(h, ctx);
        // The bitset's bits survive the histogram's release.
        result.w = bitset_count(flags) == min(WORKGROUP_SIZE, 64u);
        workgroupBarrier();
        bitset_destroy(flags, ctx);
    }
    return result;
}
