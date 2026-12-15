public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::compact::{CompactStep, compact_position};
import nibe_gpu::dispatch::linear_invocation_index;

@group(0) @binding(0) var<uniform> step: CompactStep;
@group(0) @binding(1) var<storage, read> samples: array<vec4f>;
@group(0) @binding(2) var<storage, read_write> visible: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn compact_samples(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
                   @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let keep = i < step.count && samples[i].w > 0.5;
    let pos = compact_position(step, keep, &workspace, id, grid, ctx);
    if pos.write_item {
        visible[pos.destination] = samples[pos.index];
    }
}
