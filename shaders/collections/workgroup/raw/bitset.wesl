// Generated from src/shaders/collections/workgroup/raw/bitset.wesl.j2. Do not edit.
//! Share a bitset in workgroup memory between the invocations of one
//! workgroup, using atomic operations on words you pass in. Use it for flags or
//! free slots that only one workgroup needs, without a storage buffer.
//!
//! This is the raw layer: each function takes a pointer to an atomic workgroup
//! array and the bitset's first word in it. For a bitset that Nibe places in
//! its own scratch memory, use `nibe_gpu::collections::workgroup::bitset`. The
//! layout and the value-level helpers, such as `bitset_word_index`, are in
//! `nibe_gpu::collections::bitset`; the storage-buffer form is
//! `nibe_gpu::collections::device::bitset`, with the same operations.
//!
//! ### Before you start
//!
//! Enable the WESL flag `unrestricted_pointer_parameters` and use a compiler
//! that supports the WGSL feature of the same name. The functions take a
//! pointer to an `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>`, where
//! `ATOMIC_SCRATCH_SIZE` comes from `nibe_gpu::workgroup::scratch`: usually
//! `atomic_scratch` itself, or your own array of that exact type. They run in
//! compute shaders only.
//!
//! To use a region of `atomic_scratch`, collectively acquire
//! `bitset_word_count(bits)` words with `atomic_scratch_acquire` or
//! `atomic_scratch_pool_acquire`, check for `ARENA_EXHAUSTED`, and pass the
//! returned offset as `first_word`. Release the region after every invocation
//! has finished accessing it. Acquisition and release are workgroup
//! collectives; individual invocations can call the bitset operations.
//!
//! ### Operations
//!
//! `bitset_try_set`, `bitset_try_clear`, `bitset_claim`, `bitset_claim_in_word`
//! and `bitset_count` behave as in `nibe_gpu::collections::device::bitset`,
//! including its slot ownership rules, for the invocations of one workgroup.
//!
//! ### Initialize and synchronize shared data
//!
//! Initialize all words before any invocation starts using the bitset:
//! invocations can initialize separate words, then all execute
//! `workgroupBarrier()` before using it. Atomic bit updates do not make
//! associated data visible; separate writing and reading phases with
//! `workgroupBarrier()`, and apply the same rule before reusing a released slot
//! whose previous contents matter.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::bitset::{
    bitset_first_clear_in,
    bitset_mask,
    bitset_none,
    bitset_valid_mask,
    bitset_word_count,
    bitset_word_index
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;

/// Sets bit `bit` of the bitset whose first word is `(*words)[first_word]`.
/// Returns true only if this call changed the bit from clear to set.
///
/// When several invocations set the same clear bit at once, and none clears
/// it meanwhile, exactly one of them gets true and owns the bit; see the
/// module's ownership protocol. Invocation-local; doesn't check `bit` against
/// the bitset's length.
///
/// Requires `bitset_word_index(first_word, bit)` to fit in `u32` and to be
/// less than the length of the array `words` points to.
///
/// `words` is a workgroup array of `ATOMIC_SCRATCH_SIZE` atomic words, normally
/// `atomic_scratch`. Any invocations of the workgroup may update the same words
/// at once. Compute stage only. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_try_set(
    words: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    first_word: u32,
    bit: u32,
) -> bool {
    let mask = bitset_mask(bit);
    return (atomicOr(&(*words)[bitset_word_index(first_word, bit)], mask) & mask) == 0u;
}

/// Clears bit `bit` of the bitset whose first word is `(*words)[first_word]`.
/// Returns true only if this call changed the bit from set to clear.
///
/// When several invocations clear the same set bit at once, and none sets it
/// meanwhile, exactly one of them gets true. Under the module's ownership
/// protocol only the owner clears a bit, so the owner always gets true.
/// Invocation-local; doesn't check `bit` against the bitset's length.
///
/// Requires `bitset_word_index(first_word, bit)` to fit in `u32` and to be
/// less than the length of the array `words` points to.
///
/// `words` is a workgroup array of `ATOMIC_SCRATCH_SIZE` atomic words, normally
/// `atomic_scratch`. Any invocations of the workgroup may update the same words
/// at once. Compute stage only. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_try_clear(
    words: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    first_word: u32,
    bit: u32,
) -> bool {
    let mask = bitset_mask(bit);
    return (atomicAnd(&(*words)[bitset_word_index(first_word, bit)], ~mask) & mask) != 0u;
}

/// Sets one clear bit of word `(*words)[at]` among the bits set in
/// `candidates`, and returns its position (`0` to `31`), or `32` if it set
/// none.
///
/// It takes the lowest such bit that is clear when it looks. When another
/// invocation sets that bit first, it moves on to the next candidate, so it
/// tries each candidate at most once. A result of `32` therefore means no
/// candidate was clear when tried, not that the word is full now: another
/// invocation may have cleared one since.
///
/// Use `candidates` to keep the claim inside the bitset (see
/// `bitset_valid_mask`) or to bits another bitset allows. A successful claim
/// makes this invocation the bit's owner. Invocation-local.
///
/// Requires `at` to be less than the length of the array `words` points to,
/// even when `candidates` is `0`: the word is always read.
///
/// `words` is a workgroup array of `ATOMIC_SCRATCH_SIZE` atomic words, normally
/// `atomic_scratch`. Any invocations of the workgroup may update the same words
/// at once. Compute stage only. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_claim_in_word(
    words: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    at: u32,
    candidates: u32,
) -> u32 {
    var remaining = candidates;
    var seen = atomicLoad(&(*words)[at]);
    var position = bitset_first_clear_in(seen, remaining);
    while position != 32u {
        // The bit is ours only if it was clear just before our write.
        let mask = bitset_mask(position);
        let before = atomicOr(&(*words)[at], mask);
        if (before & mask) == 0u {
            break;
        }
        // Another invocation took it: search the word as it is now, without
        // trying this bit again.
        remaining &= ~mask;
        seen = before;
        position = bitset_first_clear_in(seen, remaining);
    }
    return position;
}

/// Sets one clear bit of a bitset of `bits` bits, whose first word is
/// `(*words)[first_word]`, and returns its index, or `bitset_none` if it set
/// none.
///
/// It searches upward from bit `start`, wrapping round to bit 0 once, and
/// takes the first bit it finds clear. It never sets the unused bits past the
/// end of the last word.
///
/// - With `start = 0` and no other invocation changing the bitset, the result
///   is the lowest clear bit. Many invocations starting at 0 fill the low bits
///   first, but all compete for the first word.
/// - Starting different invocations at different bits spreads them over
///   different words and so reduces contention. Neighbouring invocations
///   should not get neighbouring starts, which share a word; hash the
///   invocation index instead (see the module example).
/// - A successful claim makes this invocation the bit's owner, as for
///   `bitset_try_set`.
/// - `bitset_none` means it found no clear bit when it looked at each word,
///   not that the bitset is full: another invocation may have cleared a bit
///   since.
///
/// When `bits` is `0`, it returns `bitset_none` without accessing `words`,
/// whatever `start` is. Otherwise it requires `start < bits`, and
/// `first_word + bitset_word_count(bits)` to fit in `u32` and to be at most the
/// length of the array `words` points to. Invocation-local. A search that
/// finds nothing reads every word, so its cost grows with the bitset's length
/// when most bits are set.
///
/// `words` is a workgroup array of `ATOMIC_SCRATCH_SIZE` atomic words, normally
/// `atomic_scratch`. Any invocations of the workgroup may update the same words
/// at once. Compute stage only. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_claim(
    words: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    first_word: u32,
    bits: u32,
    start: u32,
) -> u32 {
    let word_count = bitset_word_count(bits);
    let start_word = start >> 5u;
    let at_or_above_start = 0xffffffffu << (start & 31u);

    // Visit the start word's bits from `start` up, then every other word in
    // order, then the start word's bits below `start`.
    for(var i = 0u; i <= word_count; i++) {
        var w = start_word + i;
        if w >= word_count {
            w -= word_count;
        }
        var candidates = bitset_valid_mask(bits, w);
        if i == 0u {
            candidates &= at_or_above_start;
        } else if i == word_count {
            candidates &= ~at_or_above_start;
        }
        if candidates != 0u {
            let position = bitset_claim_in_word(words, first_word + w, candidates);
            if position != 32u {
                return w * 32u + position;
            }
        }
    }
    return bitset_none;
}

/// Returns how many of the `bits` bits of the bitset whose first word is
/// `(*words)[first_word]` are set.
///
/// Ignores the unused bits past the end of the last word. Each word is read
/// atomically, but not all at the same moment: while other invocations change
/// the bitset, the total may match no single state of it.
///
/// Requires `first_word + bitset_word_count(bits)` to fit in `u32` and to be at
/// most the length of the array `words` points to. Returns `0` without
/// accessing `words` when `bits` is `0`. Invocation-local.
///
/// `words` is a workgroup array of `ATOMIC_SCRATCH_SIZE` atomic words, normally
/// `atomic_scratch`. Any invocations of the workgroup may update the same words
/// at once. Compute stage only. Requires the WESL flag
/// `unrestricted_pointer_parameters`.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
@must_use
public fn bitset_count(
    words: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    first_word: u32,
    bits: u32,
) -> u32 {
    var total = 0u;
    for(var w = 0u; w < bitset_word_count(bits); w++) {
        total += countOneBits(atomicLoad(&(*words)[first_word + w]) & bitset_valid_mask(bits, w));
    }
    return total;
}
