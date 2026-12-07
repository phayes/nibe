import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_lower_step_u32,
    sorted_search_probe,
    sorted_search_result,
};

@group(0) @binding(0) var<storage, read> keys: array<u32>;

// Requires keys sorted from smallest to largest and
// start <= end <= arrayLength(&keys).
fn contains(value: u32, start: u32, end: u32) -> bool {
    var search = sorted_search_begin(start, end);
    while (!sorted_search_done(search)) {
        let at = sorted_search_probe(search);
        search = sorted_search_lower_step_u32(search, keys[at], value);
    }
    let at = sorted_search_result(search);
    if (at == end) {
        return false;
    }
    return keys[at] == value;
}
@group(0) @binding(1) var<storage, read_write> output: array<u32>;
@compute @workgroup_size(1) fn main() { output[0] = u32(contains(3u, 0u, arrayLength(&keys))); }
