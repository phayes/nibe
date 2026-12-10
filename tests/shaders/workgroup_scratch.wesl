public import workgroup::context::WORKGROUP_SIZE;
public import workgroup::scratch::{SCRATCH_SIZE, ATOMIC_SCRATCH_SIZE};
import workgroup::context::WorkgroupContext;
import workgroup::arena::allocation_ok;
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import workgroup::scratch::{atomic_scratch, atomic_scratch_acquire, atomic_scratch_release};
import nibe_gpu::collectives::raw::histogram::{RawWorkgroupHistogram, histogram};

@group(0) @binding(0) var<storage, read_write> output: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    if allocation_ok(parent) {
        scratch[parent.first + ctx.index] = 23u + ctx.index;
        let total = reduce_sum_u32(ctx.index, ctx);
        let next = (ctx.index + 1u) % WORKGROUP_SIZE;
        output[ctx.index] = total + scratch[parent.first + next];
        let bins = atomic_scratch_acquire(16u, ctx);
        if allocation_ok(bins) {
            let counted = histogram(&atomic_scratch, RawWorkgroupHistogram(bins.first, 16u), ctx.index % 16u, ctx.index % 16u, ctx);
            output[ctx.index] += counted.count;
            atomic_scratch_release(bins, ctx);
        }
        scratch_release(parent, ctx);
    }
}
