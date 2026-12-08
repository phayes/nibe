public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
public import nibe_gpu::workgroup::scratch::{SCRATCH_SIZE, ATOMIC_SCRATCH_SIZE};
import nibe_gpu::workgroup::context::WorkgroupContext;
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
import nibe_gpu::workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{atomic_scratch, atomic_scratch_acquire, atomic_scratch_release};
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::raw::histogram::{Histogram, histogram};

@group(0) @binding(0) var<storage, read_write> output: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    if parent != ARENA_EXHAUSTED {
        scratch[parent + ctx.index] = 23u + ctx.index;
        let total = reduce_sum_u32(ctx.index, ctx);
        let next = (ctx.index + 1u) % WORKGROUP_SIZE;
        output[ctx.index] = total + scratch[parent + next];
        @if(unrestricted_pointer_parameters) {
            let bins = atomic_scratch_acquire(16u, ctx);
            if bins != ARENA_EXHAUSTED {
                let counted = histogram(&atomic_scratch, Histogram(bins, 16u), ctx.index % 16u, ctx.index % 16u, ctx);
                output[ctx.index] += counted.count;
                atomic_scratch_release(bins, ctx);
            }
        }
        scratch_release(parent, ctx);
    }
}
