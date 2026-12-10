public import workgroup::context::WORKGROUP_SIZE;
public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram_add,
    histogram_begin,
    histogram_claim,
    histogram_claim_start,
    histogram_finish,
    histogram_read,
};

@group(0) @binding(0) var<storage, read> edges: array<vec2<u32>>;
@group(0) @binding(1) var<storage, read_write> row_starts: array<u32, 257>;
@group(0) @binding(2) var<storage, read_write> neighbours: array<u32>;

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    // Words 0 to 255 hold the counts; words 256 to 511 the claim cursors.
    let degrees = RawWorkgroupHistogram(0u, 256u);
    let cursors = 256u;
    // Count: each lane counts both endpoints of every `WORKGROUP_SIZE`th edge.
    // Vertices from 256 up are past the last bin and not counted.
    histogram_begin(&pool, degrees, ctx);
    for (var e = ctx.index; e < arrayLength(&edges); e += WORKGROUP_SIZE) {
        histogram_add(&pool, degrees, edges[e].x);
        histogram_add(&pool, degrees, edges[e].y);
    }
    // Plan: give each vertex a row of `neighbours` as long as its count.
    histogram_finish(&pool, degrees, ctx);
    // Fill: each endpoint claims a slot in its own row for the other endpoint.
    histogram_claim_start(&pool, degrees, cursors, ctx);
    for (var e = ctx.index; e < arrayLength(&edges); e += WORKGROUP_SIZE) {
        let edge = edges[e];
        if edge.x < 256u {
            neighbours[histogram_claim(&pool, degrees, cursors, edge.x)] = edge.y;
        }
        if edge.y < 256u {
            neighbours[histogram_claim(&pool, degrees, cursors, edge.y)] = edge.x;
        }
    }
    // Vertex `v`'s neighbours are `neighbours[row_starts[v]]` up to
    // `neighbours[row_starts[v + 1]]`, in no particular order. Bin 256 is past
    // the last, so its start is the total.
    for (var v = ctx.index; v <= 256u; v += WORKGROUP_SIZE) {
        row_starts[v] = histogram_read(&pool, degrees, v).start;
    }
}
