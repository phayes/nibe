public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::segment_sort::{SegmentSortStep, segmented_radix_sort_indices};

@group(0) @binding(0) var<uniform> step: SegmentSortStep;
@group(0) @binding(1) var<storage, read> offsets: array<u32>;
@group(0) @binding(2) var<storage, read> keys: array<u32>;
@group(0) @binding(3) var<storage, read_write> indices: array<u32>;
@group(0) @binding(4) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn sort_rows(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
             @builtin(num_workgroups) grid: vec3u) {
    segmented_radix_sort_indices(step, &offsets, &keys, &indices,
                                 &workspace, id, grid, ctx);
}
