// Needs the `unrestricted_pointer_parameters` flag; without it, this fixture is empty.
@if(unrestricted_pointer_parameters)
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
@if(unrestricted_pointer_parameters)
public import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::raw::histogram::Histogram;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::sort::bucket_rank;

@if(unrestricted_pointer_parameters)
@group(0) @binding(0) var<storage, read> keys: array<u32>;
@if(unrestricted_pointer_parameters)
@group(0) @binding(1) var<storage, read> digit_offsets: array<u32, 16>;
@if(unrestricted_pointer_parameters)
@group(0) @binding(2) var<storage, read_write> sorted: array<u32>;

@if(unrestricted_pointer_parameters)
var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

@if(unrestricted_pointer_parameters)
@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    // Lanes past the end of `keys` pass digit `16`, which ranks after every digit.
    let in_range = ctx.index < arrayLength(&keys);
    var key = 0u;
    var digit = 16u;
    if in_range {
        key = keys[ctx.index];
        digit = key & 15u;
    }
    // Every lane calls `bucket_rank`; only lanes with a key write one.
    let placed = bucket_rank(&pool, Histogram(0u, 16u), digit, ctx);
    if in_range {
        sorted[digit_offsets[digit] + placed.rank] = key;
    }
}
