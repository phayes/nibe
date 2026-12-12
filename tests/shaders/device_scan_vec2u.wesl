public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::scan::{
    ScanStep, exclusive_scan_sum_vec2u, inclusive_scan_sum_vec2u,
};

@group(0) @binding(0) var<uniform> params: ScanStep;
@group(0) @binding(1) var<storage, read_write> counts: array<vec2u>;
@group(0) @binding(2) var<storage, read_write> workspace: array<vec2u>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn scan_exclusive(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
                  @builtin(num_workgroups) groups: vec3u) {
    exclusive_scan_sum_vec2u(params, &counts, &workspace, group, groups, ctx);
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn scan_inclusive(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
                  @builtin(num_workgroups) groups: vec3u) {
    inclusive_scan_sum_vec2u(params, &counts, &workspace, group, groups, ctx);
}
