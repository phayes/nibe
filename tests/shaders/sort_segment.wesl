// Sorts one row per workgroup with `sort_segment_u32`, many workgroups at once.
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import workgroup::scratch::scratch_max_missing;
import nibe_gpu::collectives::sort::sort_segment_u32;

// Offset in words from each row's source start to its destination start.
// Row `r` writes its sorted output starting at `offsets[r] + DST_SHIFT` in
// `dst`. A nonzero shift exercises different source and destination offsets
// and leaves a prefix available for checking unintended writes.
override DST_SHIFT: u32 = 0u;

// Row `r` covers `src[offsets[r]]` to `src[offsets[r + 1] - 1]`.
@group(0) @binding(0) var<storage, read> offsets: array<u32>;
@group(0) @binding(1) var<storage, read_write> src: array<u32>;
@group(0) @binding(2) var<storage, read_write> dst: array<u32>;
// Per row: the scratch shortfall.
@group(0) @binding(3) var<storage, read_write> missing: array<u32>;

var<workgroup> bounds: vec2u;

// Dispatch one workgroup per row.
@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let row = group.x;
    if ctx.index == 0u {
        bounds = vec2u(offsets[row], offsets[row + 1u]);
    }
    let range = workgroupUniformLoad(&bounds);
    sort_segment_u32(&src, range.x, &dst, range.x + DST_SHIFT, range.y - range.x, ctx);
    let shortfall = scratch_max_missing(ctx);
    if ctx.index == 0u {
        missing[row] = shortfall;
    }
}
