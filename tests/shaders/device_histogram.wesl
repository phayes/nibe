public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::histogram::{HistogramStep, histogram_u32};

@group(0) @binding(0) var<uniform> step: HistogramStep;
@group(0) @binding(1) var<storage, read> ids: array<u32>;
@group(0) @binding(2) var<storage, read_write> counts: array<atomic<u32>>;
@group(0) @binding(3) var<storage, read_write> offsets: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn count_bins(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
              @builtin(num_workgroups) grid: vec3u) {
    histogram_u32(step, step.capacity, &ids, &counts, &offsets, id, grid, ctx);
}
