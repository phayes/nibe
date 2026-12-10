public import workgroup::context::WORKGROUP_SIZE;
public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::raw::histogram::RawWorkgroupHistogram;
import nibe_gpu::collectives::sort::bucket_rank;

@group(0) @binding(0) var<storage, read> keys: array<u32>;
@group(0) @binding(1) var<storage, read> digit_offsets: array<u32, 16>;
@group(0) @binding(2) var<storage, read_write> sorted: array<u32>;

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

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
    let placed = bucket_rank(&pool, RawWorkgroupHistogram(0u, 16u), digit, ctx);
    if in_range {
        sorted[digit_offsets[digit] + placed.rank] = key;
    }
}
