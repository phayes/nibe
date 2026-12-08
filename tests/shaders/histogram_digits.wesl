// Needs the `unrestricted_pointer_parameters` flag; without it, this fixture is empty.
@if(unrestricted_pointer_parameters)
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
@if(unrestricted_pointer_parameters)
public import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::raw::histogram::{
    Histogram, histogram, histogram_read,
};

@if(unrestricted_pointer_parameters)
@group(0) @binding(0) var<storage, read> keys: array<u32>;
@if(unrestricted_pointer_parameters)
@group(0) @binding(1) var<storage, read_write> counts: array<u32, 16>;
@if(unrestricted_pointer_parameters)
var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

@if(unrestricted_pointer_parameters)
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
