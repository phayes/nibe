// Many workgroups taking IDs from one counter at once, which shader tests (one
// workgroup each) can't cover. Workgroup `w` uses `id_counter_take` when
// `w % 3 == 0`, `id_counter_take_up_to` when it is 1, and
// `id_counter_take_batch` when it is 2. Invocation `i` asks for `i % 5` IDs.
// Needs the `unrestricted_pointer_parameters` flag; without it, this fixture is empty.
@if(unrestricted_pointer_parameters)
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::device::id_counter::{
    IdCounter,
    id_counter_none,
    id_counter_take,
    id_counter_take_batch,
    id_counter_take_up_to,
};

// The number of IDs the counter hands out.
@if(unrestricted_pointer_parameters)
override CAPACITY: u32 = 0u;

// Word 1 is the counter's `next` and word 2 its `refused`, between guard words
// 0 and 3.
@if(unrestricted_pointer_parameters)
@group(0) @binding(0) var<storage, read_write> counter_words: array<atomic<u32>>;
// Per invocation `i`: word `2 * i` is its first ID or `id_counter_none`, and
// word `2 * i + 1` the number of IDs it got.
@if(unrestricted_pointer_parameters)
@group(0) @binding(1) var<storage, read_write> results: array<u32>;

@if(unrestricted_pointer_parameters)
@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u, @builtin(global_invocation_id) id: vec3u) {
    let counter = IdCounter(1u, 2u, CAPACITY);
    let count = id.x % 5u;
    var first = id_counter_none;
    var granted = 0u;
    switch group.x % 3u {
        case 0u: {
            first = id_counter_take(&counter_words, counter, count);
            granted = select(0u, count, first != id_counter_none);
        }
        case 1u: {
            let grant = id_counter_take_up_to(&counter_words, counter, count);
            first = grant.first;
            granted = grant.count;
        }
        default: {
            first = id_counter_take_batch(&counter_words, counter, count, ctx);
            granted = select(0u, count, first != id_counter_none);
        }
    }
    results[2u * id.x] = first;
    results[2u * id.x + 1u] = granted;
}
