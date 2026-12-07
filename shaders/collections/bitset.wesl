// Generated from src/shaders/collections/bitset.wesl.j2. Do not edit.
//! [Bitsets](https://en.wikipedia.org/wiki/Bit_array) stored as `u32` words in
//! a buffer you own: index math for any compiler, and atomic set, clear, claim
//! and count where pointer parameters are available.
//!
//! Bit `i` of a bitset lives in word `i / 32`, at bit position `i % 32` of that
//! word. A bitset of `n` bits needs `bitset_word_count(n)` words. The last
//! word can have unused bits above bit `n - 1`.
//!
//! ### Atomic operations
//!
//! With the WESL flag `unrestricted_pointer_parameters` enabled, and a compiler
//! that supports that WGSL language feature, the module also updates the words
//! itself. Each operation comes in two forms:
//!
//! - `_storage` functions take a `ptr<storage, array<atomic<u32>>, read_write>`.
//!   Any number of invocations, from any workgroups in the dispatch, may use the
//!   same words at once. They work in compute and fragment shaders, but not in
//!   vertex shaders, which can't write storage buffers.
//! - `_workgroup` functions take a pointer to a workgroup array of
//!   `ATOMIC_SCRATCH_SIZE` atomic words, normally `atomic_scratch` with a
//!   region from `atomic_scratch_acquire`. Any invocations of the workgroup may
//!   use the same words at once. They work only in compute shaders.
//!
//! None of them is a collective: each invocation may call them on its own, in
//! any control flow. Every word they touch must lie inside the array: each
//! function states the range it needs.
//!
//! ### Ownership and visibility
//!
//! Treat a set bit as owned by the invocation that set it. The atomic results
//! are then exact:
//!
//! - Only one invocation gets true from `bitset_try_set_*` or a bit index from
//!   `bitset_claim_*` for a clear bit, however many try at once.
//! - The owner releases the bit with `bitset_try_clear_*`, which then returns
//!   true. No other invocation clears it.
//!
//! When sets and clears of the same bit race without such a protocol, each
//! call still updates the bit atomically, but which calls return true depends
//! on the order the hardware runs them in.
//!
//! You initialize the words (usually to zero) before the first call, and make
//! that write visible. A `workgroupBarrier()` (for workgroup memory) or a
//! `storageBarrier()` (for storage) publishes it within one workgroup only;
//! other workgroups see it only from a later dispatch.
//!
//! WGSL atomics are relaxed. Setting or claiming a bit makes this invocation
//! the bit's owner, but doesn't make any other write visible to the next owner
//! or to readers of the bit. Publish data that goes with a bit the same way:
//! through a barrier within the workgroup, or a later dispatch across
//! workgroups.
//!
//! ### Claiming free slots
//!
//! This example hands out free slots of a pool of `SLOTS` slots, one per
//! invocation, and frees a slot when it is done:
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::{
//!     bitset_claim_storage, bitset_none, bitset_try_clear_storage,
//! };
//! import nibe_gpu::hash::integer::lowbias32_u32;
//!
//! const SLOTS: u32 = 1000u;
//! @group(0) @binding(0) var<storage, read_write> used: array<atomic<u32>>;
//!
//! // Returns a free slot, now marked used, or `bitset_none` if none was found.
//! fn take_slot(invocation: u32) -> u32 {
//!     // Neighbouring invocations would all start in the same word, and so
//!     // compete for one atomic; a hashed start spreads them over the pool.
//!     let start = lowbias32_u32(invocation) % SLOTS;
//!     return bitset_claim_storage(&used, 0u, SLOTS, start);
//! }
//!
//! fn free_slot(slot: u32) {
//!     _ = bitset_try_clear_storage(&used, 0u, slot);
//! }
//! ```
//!
//! ### Index math
//!
//! Without the flag, you declare the buffer and do every load, store and atomic
//! yourself. This example sets a bit with `atomicOr` and reports whether this
//! call was the one that set it. `atomicAnd(&words[at], ~mask)` clears a bit the
//! same way.
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::{bitset_mask, bitset_test, bitset_word_index};
//!
//! @group(0) @binding(0) var<storage, read_write> words: array<atomic<u32>>;
//!
//! // Sets bit `bit` of the bitset starting at word `first`. Returns true if
//! // the bit was clear before.
//! fn set_bit(first: u32, bit: u32) -> bool {
//!     let before = atomicOr(&words[bitset_word_index(first, bit)], bitset_mask(bit));
//!     return !bitset_test(before, bit);
//! }
//! ```

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;

/// Returns the buffer index of the word that holds bit `bit`, for a bitset
/// whose first word is at index `first_word`.
///
/// Requires `first_word + bit / 32` to fit in `u32`.
@must_use public fn bitset_word_index(first_word: u32, bit: u32) -> u32 {
    return first_word + (bit >> 5u);
}

/// Returns the mask of bit `bit` within its word: `1u << (bit % 32)`.
///
/// Use it with `atomicOr` to set the bit, or `atomicAnd` with its complement
/// to clear it.
@must_use public fn bitset_mask(bit: u32) -> u32 {
    return 1u << (bit & 31u);
}

/// Returns whether bit `bit` is set in `word`, the word you loaded from
/// `bitset_word_index(first_word, bit)`.
///
/// Only `bit % 32` is used to pick the bit; the bitset's length is not checked.
@must_use public fn bitset_test(word: u32, bit: u32) -> bool {
    return (word & bitset_mask(bit)) != 0u;
}

/// Returns the position (`0` to `31`) of the lowest clear bit in `word`, or
/// `32` when every bit is set.
///
/// To turn a position in word `w` of the bitset (counting from its first word)
/// into a bit index, use `w * 32 + position`; check it against the bitset's
/// length, since the last word can have unused bits, or use
/// `bitset_first_clear_in` with `bitset_valid_mask`. To claim the bit, call
/// `atomicOr` with `bitset_mask(position)` and keep it only if the returned
/// word had that bit clear.
@must_use public fn bitset_first_clear(word: u32) -> u32 {
    return countTrailingZeros(~word);
}

/// Returns the position (`0` to `31`) of the lowest bit that is clear in
/// `word` and set in `candidates`, or `32` when there is none.
///
/// Use `candidates` to limit the search, for example to the bits
/// `bitset_valid_mask` returns, or to bits another bitset marks as allowed.
@must_use public fn bitset_first_clear_in(word: u32, candidates: u32) -> u32 {
    return countTrailingZeros(~word & candidates);
}

/// Returns the mask of the bits in word `word` (counting from the bitset's
/// first word) that belong to a bitset of `bits` bits.
///
/// Returns all ones for a word wholly inside the bitset, the low `bits % 32`
/// bits for its last, partly used word, and zero for words past the end.
@must_use public fn bitset_valid_mask(bits: u32, word: u32) -> u32 {
    let full_words = bits >> 5u;
    if word < full_words {
        return 0xffffffffu;
    }
    if word == full_words {
        return (1u << (bits & 31u)) - 1u;
    }
    return 0u;
}

/// Returns the number of words a bitset of `bits` bits needs: `bits / 32`,
/// rounded up.
///
/// Doesn't overflow: `bits = 4294967295` returns `134217728`.
@must_use public fn bitset_word_count(bits: u32) -> u32 {
    // Round up without forming `bits + 31`, which could overflow.
    return (bits >> 5u) + select(0u, 1u, (bits & 31u) != 0u);
}

/// The result of `bitset_claim_storage` and `bitset_claim_workgroup` when they
/// find no clear bit to claim.
public const bitset_none: u32 = 0xffffffffu;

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
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn bitset_try_set_storage(
    words: ptr<storage, array<atomic<u32>>, read_write>,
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
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn bitset_try_clear_storage(
    words: ptr<storage, array<atomic<u32>>, read_write>,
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
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn bitset_claim_in_word_storage(
    words: ptr<storage, array<atomic<u32>>, read_write>,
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
///   `bitset_try_set_*`.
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
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
public fn bitset_claim_storage(
    words: ptr<storage, array<atomic<u32>>, read_write>,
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
            let position = bitset_claim_in_word_storage(words, first_word + w, candidates);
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
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers. Requires the WESL flag `unrestricted_pointer_parameters`.
@if(unrestricted_pointer_parameters)
@must_use
public fn bitset_count_storage(
    words: ptr<storage, array<atomic<u32>>, read_write>,
    first_word: u32,
    bits: u32,
) -> u32 {
    var total = 0u;
    for(var w = 0u; w < bitset_word_count(bits); w++) {
        total += countOneBits(atomicLoad(&(*words)[first_word + w]) & bitset_valid_mask(bits, w));
    }
    return total;
}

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
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_try_set_workgroup(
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
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_try_clear_workgroup(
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
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_claim_in_word_workgroup(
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
///   `bitset_try_set_*`.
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
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
public fn bitset_claim_workgroup(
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
            let position = bitset_claim_in_word_workgroup(words, first_word + w, candidates);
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
/// **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).
@if(unrestricted_pointer_parameters)
@must_use
public fn bitset_count_workgroup(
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
