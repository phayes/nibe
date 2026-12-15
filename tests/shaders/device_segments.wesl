public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::segments::{SegmentStep, segmented_reduce_f32, segmented_scan_u32};

@group(0) @binding(0) var<uniform> step: SegmentStep;
@group(0) @binding(1) var<storage, read> offsets: array<u32>;
@group(0) @binding(2) var<storage, read> values: array<f32>;
@group(0) @binding(3) var<storage, read_write> data: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn rows(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
        @builtin(num_workgroups) grid: vec3u) {
    segmented_reduce_f32(step, &offsets, &values, &data, id, grid, ctx);
}

@group(0) @binding(4) var<storage, read> costs: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn prefixes(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
            @builtin(num_workgroups) grid: vec3u) {
    segmented_scan_u32(step, &offsets, &costs, &data, id, grid, ctx);
}
