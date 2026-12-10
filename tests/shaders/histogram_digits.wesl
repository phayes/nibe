public import workgroup::context::WORKGROUP_SIZE;
public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::raw::histogram::{
    Histogram, histogram, histogram_read,
};

@group(0) @binding(0) var<storage, read> keys: array<u32>;
@group(0) @binding(1) var<storage, read_write> counts: array<u32, 16>;
var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    let digits = Histogram(0u, 16u);
    var digit = 16u;
    if ctx.index < arrayLength(&keys) {
        digit = keys[ctx.index] & 15u;
    }
    let own_bin = histogram(&pool, digits, digit, digit, ctx);

    // Read every bin, including when there are fewer invocations than bins.
    for (var bin = ctx.index; bin < 16u; bin += WORKGROUP_SIZE) {
        counts[bin] = histogram_read(&pool, digits, bin).count;
    }
}
