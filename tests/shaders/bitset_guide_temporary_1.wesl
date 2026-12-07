import nibe_gpu::collections::bitset::{
    bitset_mask, bitset_test, bitset_word_index,
};

@group(0) @binding(0) var<storage, read_write> flags: array<atomic<u32>>;

// The caller provides initialized words and an in-range bit index.
fn mark_item(first_word: u32, bit: u32) -> bool {
    let at = bitset_word_index(first_word, bit);
    let before = atomicOr(&flags[at], bitset_mask(bit));
    return !bitset_test(before, bit);
}
@compute @workgroup_size(1) fn main() { _ = mark_item(0u, 37u); }
