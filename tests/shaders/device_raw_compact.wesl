public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::compact::CompactStep;
import nibe_gpu::device::raw::compact::compact_indices;

@group(0) @binding(0) var<uniform> step: CompactStep;
@group(0) @binding(1) var<storage, read_write> arena: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn compact(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
           @builtin(num_workgroups) grid: vec3u) {
    compact_indices(step, &arena, id, grid, ctx);
}
