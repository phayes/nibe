public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::runs::{RunLengthStep, run_length_encode};

@group(0) @binding(0) var<uniform> step: RunLengthStep;
@group(0) @binding(1) var<storage, read> keys: array<u32>;
@group(0) @binding(2) var<storage, read_write> data: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn encode(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
          @builtin(num_workgroups) grid: vec3u) {
    run_length_encode(step, step.capacity, &keys, &data, id, grid, ctx);
}
