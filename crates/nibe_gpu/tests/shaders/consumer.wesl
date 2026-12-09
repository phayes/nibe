// A downstream kernel that reaches a workgroup collective, which uses Nibe's
// workgroup scratch, and a storage-pointer function from
// `collections::device`.

public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
import nibe_gpu::workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collections::device::bitset::bitset_try_set;

@group(0) @binding(0) var<storage, read_write> sums: array<u32>;
@group(0) @binding(1) var<storage, read_write> flags: array<atomic<u32>>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let changed = bitset_try_set(&flags, 0u, ctx.index % 7u);
    let total = reduce_sum_u32(select(0u, 1u, changed), ctx);
    if ctx.index == 0u {
        sums[group.x] = total;
    }
}
