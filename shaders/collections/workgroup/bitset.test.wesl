// Generated from src/shaders/collections/workgroup/bitset.test.wesl.j2. Do not edit.
import nibe_gpu::collections::bitset::bitset_none;
import nibe_gpu::collections::workgroup::bitset::{
    bitset_claim,
    bitset_claim_in_word,
    bitset_clear,
    bitset_contains,
    bitset_count,
    bitset_create,
    bitset_destroy,
    bitset_ok,
    bitset_try_clear,
    bitset_try_set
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

// With 64 atomic words, pool blocks hold one word. The ordinary buffer leaves
// room for the reductions' `WORKGROUP_SIZE` words at every tested size up to 1024.

// A 40-bit set takes two words from the top of the buffer, starts clear even
// over earlier data, and hands each of its bits to one lane.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_bitset_default_create_claim_and_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Leave nonzero words where the bitset will go.
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[62u], 0xffffffffu);
        atomicStore(&atomic_scratch[63u], 0xffffffffu);
    }
    let flags = bitset_create(40u, ctx);
    var result = vec4<bool>(false);
    if bitset_ok(flags) {
        result.x = flags.region.first == 62u && bitset_count(flags) == 0u;
        // Wait for all lanes to check that the set is empty before claiming bits.
        workgroupBarrier();
        let claimed = bitset_claim(flags, ctx.index % 40u);
        let winners = reduce_sum_u32(u32(claimed != bitset_none), ctx);
        workgroupBarrier();
        let expected = min(WORKGROUP_SIZE, 40u);
        result.y = winners == expected && bitset_count(flags) == expected;
        result.z = claimed == bitset_none || (claimed < 40u && bitset_contains(flags, claimed));
        workgroupBarrier();
        bitset_clear(flags, ctx);
        // Exactly one lane sets bit 33, then exactly one clears it.
        let set_once = reduce_sum_u32(u32(bitset_try_set(flags, 33u)), ctx);
        workgroupBarrier();
        let present = bitset_contains(flags, 33u) && !bitset_contains(flags, 32u);
        // Keep bit 33 set until every lane has checked it.
        workgroupBarrier();
        let clear_once = reduce_sum_u32(u32(bitset_try_clear(flags, 33u)), ctx);
        // Word 1 holds bits 32 to 39; only bit 2 of the candidates is clear.
        workgroupBarrier();
        var in_word = 32u;
        if ctx.index == 0u {
            _ = bitset_try_set(flags, 32u);
            _ = bitset_try_set(flags, 33u);
            in_word = bitset_claim_in_word(flags, 1u, 0x7u);
        }
        let in_word_total = reduce_sum_u32(select(0u, in_word, ctx.index == 0u), ctx);
        result.w = set_once == 1u && present && clear_once == 1u && in_word_total == 2u;
        workgroupBarrier();
        bitset_destroy(flags, ctx);
    }
    return result;
}

// Creation fails cleanly without room, and bitsets destroyed out of order free
// their blocks for reuse.
@expects(array<u32, 6>(4294967295u, 1u, 63u, 60u, 63u, 0u))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
fn test_bitset_default_failure_and_any_order_destroy(ctx: WorkgroupContext) -> array<u32, 6> {
    // 2049 bits need 65 words, more than the pool's 64 one-word blocks.
    let too_big = bitset_create(2049u, ctx);
    let missing = atomic_scratch_max_missing(ctx);
    let a = bitset_create(32u, ctx);
    let b = bitset_create(70u, ctx);
    if bitset_ok(a) {
        bitset_destroy(a, ctx);
    }
    let c = bitset_create(1u, ctx);
    if bitset_ok(b) {
        bitset_destroy(b, ctx);
    }
    if bitset_ok(c) {
        bitset_destroy(c, ctx);
    }
    let whole = atomic_scratch_acquire(64u, ctx);
    if allocation_ok(whole) {
        atomic_scratch_release(whole, ctx);
    }
    return array<u32, 6>(
            too_big.region.first,
            missing,
            a.region.first,
            b.region.first,
            c.region.first,
            whole.first,
        );
}
