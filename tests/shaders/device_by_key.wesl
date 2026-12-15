public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::by_key::{ReduceByKeyStep,reduce_by_key_u32};
@group(0) @binding(0) var<uniform> step:ReduceByKeyStep;
@group(0) @binding(1) var<storage,read> keys:array<u32>;
@group(0) @binding(2) var<storage,read> values:array<u32>;
@group(0) @binding(3) var<storage,read_write> data:array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn combine(ctx:WorkgroupContext,@builtin(workgroup_id) id:vec3u,
           @builtin(num_workgroups) grid:vec3u){
    reduce_by_key_u32(step,step.runs.capacity,&keys,&values,&data,id,grid,ctx);
}
