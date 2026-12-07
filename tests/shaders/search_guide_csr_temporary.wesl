import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_probe,
    sorted_search_result,
    sorted_search_upper_step_u32,
};

@group(0) @binding(0) var<storage, read> offsets: array<u32>;

// Requires row_count > 0 and at least row_count + 1 offsets,
// sorted from smallest to largest with offsets[0] == 0.
// entry must be less than offsets[row_count], the total entry count.
fn row_of_entry(entry: u32, row_count: u32) -> u32 {
    var search = sorted_search_begin(0u, row_count);
    while (!sorted_search_done(search)) {
        let at = sorted_search_probe(search);
        search = sorted_search_upper_step_u32(search, offsets[at], entry);
    }
    return sorted_search_result(search) - 1u;
}
@group(0) @binding(1) var<storage, read_write> output: array<u32>;
@compute @workgroup_size(1) fn main() { output[0] = row_of_entry(0u, arrayLength(&offsets) - 1u); }
