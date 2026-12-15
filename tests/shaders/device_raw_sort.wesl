public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::raw::sort::{RawSortStep, radix_sort_indices};

@group(0) @binding(0) var<uniform> step: RawSortStep;
@group(0) @binding(1) var<storage, read_write> arena: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn sort_indices(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
                @builtin(num_workgroups) grid: vec3u) {
    radix_sort_indices(step, &arena, id, grid, ctx);
}
