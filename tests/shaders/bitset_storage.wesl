@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::bitset::bitset_none;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::device::bitset::{bitset_claim, bitset_try_clear, bitset_try_set};

// Several workgroups racing over one storage buffer, which shader tests (one
// workgroup each) can't cover. The buffer holds:
// - a 100-bit bitset in words 1 to 4, between guard words 0 and 5;
// - a one-word bitset in word 6 that every invocation sets, then clears;
// - a second 100-bit bitset in words 7 to 10, claimed from bit 0, then guard
//   word 11.
// The host fills word 0 with ones and the rest with zeros.
const BITS: u32 = 100u;
const FIRST_WORD: u32 = 1u;
const SHARED_WORD: u32 = 6u;
const SHARED_BIT: u32 = 7u;
const FROM_ZERO_WORD: u32 = 7u;

@group(0) @binding(0) var<storage, read_write> words: array<atomic<u32>>;

struct Results {
    set_winners: atomic<u32>,
    clear_winners: atomic<u32>,
    from_zero_winners: atomic<u32>,
    claimed: array<u32, 256>,
}
@group(0) @binding(1) var<storage, read_write> results: Results;

// Dispatch four workgroups: 256 invocations compete for 100 bits in each
// bitset, and all set the shared bit.
@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn claim(@builtin(global_invocation_id) id: vec3u) {
    results.claimed[id.x] = bitset_claim(&words, FIRST_WORD, BITS, id.x % BITS);
    if bitset_try_set(&words, SHARED_WORD, SHARED_BIT) {
        atomicAdd(&results.set_winners, 1u);
    }
    if bitset_claim(&words, FROM_ZERO_WORD, BITS, 0u) != bitset_none {
        atomicAdd(&results.from_zero_winners, 1u);
    }
}

// Dispatch four workgroups after `claim`: every invocation clears the shared
// bit.
@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn release() {
    if bitset_try_clear(&words, SHARED_WORD, SHARED_BIT) {
        atomicAdd(&results.clear_winners, 1u);
    }
}
