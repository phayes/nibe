public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::reduce::{ReduceStep, reduce_f32};

@group(0) @binding(0) var<uniform> step: ReduceStep;
@group(0) @binding(1) var<storage, read> values: array<f32>;
@group(0) @binding(2) var<storage, read_write> data: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn bounds(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
          @builtin(num_workgroups) grid: vec3u) {
    reduce_f32(step, &values, &data, id, grid, ctx);
}
