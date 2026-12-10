// The example from `collections::device::id_counter`'s module documentation: copies the
// nonzero values of `input` into `output` from any number of workgroups.
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collections::device::id_counter::{RawDeviceIdCounter, id_counter_none, id_counter_take_batch};

@group(0) @binding(0) var<storage, read> input: array<u32>;
@group(0) @binding(1) var<storage, read_write> output: array<u32>;
@group(0) @binding(2) var<storage, read_write> counter: array<atomic<u32>>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(global_invocation_id) id: vec3u) {
    // Every lane calls `id_counter_take_batch`, asking for zero IDs if it has no value.
    var value = 0u;
    if id.x < arrayLength(&input) {
        value = input[id.x];
    }
    let keep = value != 0u;
    let ids = RawDeviceIdCounter(0u, 1u, arrayLength(&output));
    let slot = id_counter_take_batch(&counter, ids, select(0u, 1u, keep), ctx);
    if slot != id_counter_none {
        output[slot] = value;
    }
}
