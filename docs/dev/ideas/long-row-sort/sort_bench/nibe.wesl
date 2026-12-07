// One workgroup per row, sorted with `nibe_gpu::collectives::sort::sort_segment_u32`.
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
import nibe_gpu::workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::sort::sort_segment_u32;

@group(0) @binding(0) var<storage, read> offsets: array<u32>;
@group(0) @binding(1) var<storage, read_write> src: array<u32>;
@group(0) @binding(2) var<storage, read_write> dst: array<u32>;

var<workgroup> bounds: vec2u;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let row = group.x;
    if ctx.index == 0u {
        bounds = vec2u(offsets[row], offsets[row + 1u]);
    }
    let range = workgroupUniformLoad(&bounds);
    sort_segment_u32(&src, range.x, &dst, range.x, range.y - range.x, ctx);
}
