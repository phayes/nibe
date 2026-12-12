public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::scan::{
    ScanStep, exclusive_scan_sum_u32, inclusive_scan_sum_u32,
};

@group(0) @binding(0) var<uniform> params: ScanStep;
@group(0) @binding(1) var<storage, read_write> counts: array<u32>;
@group(0) @binding(2) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn scan_exclusive(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
                  @builtin(num_workgroups) groups: vec3u) {
    exclusive_scan_sum_u32(params, &counts, &workspace, group, groups, ctx);
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn scan_inclusive(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
                  @builtin(num_workgroups) groups: vec3u) {
    inclusive_scan_sum_u32(params, &counts, &workspace, group, groups, ctx);
}
