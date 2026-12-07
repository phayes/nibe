import nibe_gpu::collections::bitset::{
    bitset_mask, bitset_test, bitset_word_index,
};

fn local_flags() -> bool {
    var words: array<u32, 3>; // Zero-initialized; room for 70 flags.
    let at = bitset_word_index(0u, 37u);
    let mask = bitset_mask(37u);
    words[at] |= mask;
    let present = bitset_test(words[at], 37u); // true
    words[at] &= ~mask;
    return present;
}
@compute @workgroup_size(1) fn main() { _ = local_flags(); }
