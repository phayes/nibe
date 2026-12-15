public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::compact::{CompactStep, compact_indices};

@group(0) @binding(0) var<uniform> step: CompactStep;
@group(0) @binding(1) var<storage, read> flags: array<u32>;
@group(0) @binding(2) var<storage, read_write> indices: array<u32>;
@group(0) @binding(3) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn compact(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
           @builtin(num_workgroups) grid: vec3u) {
    compact_indices(step, &flags, &indices, &workspace, id, grid, ctx);
}
