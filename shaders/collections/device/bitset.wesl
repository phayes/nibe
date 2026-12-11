// Generated from src/shaders/collections/device/bitset.wesl.j2. Do not edit.
//! Share a bitset in a storage buffer between invocations of any workgroups,
//! using atomic operations to set, clear and claim bits. Use it for membership
//! flags many invocations update at once, or to allocate free slots across a
//! whole dispatch.
//!
//! The bitset's layout and the value-level helpers, such as
//! [`bitset_word_index`](nibe_gpu::collections::bitset::bitset_word_index) and
//! [`bitset_mask`](nibe_gpu::collections::bitset::bitset_mask), are in
//! `nibe_gpu::collections::bitset`.
//! For a bitset in workgroup memory, use `nibe_gpu::collections::workgroup::bitset`
//! or `nibe_gpu::collections::workgroup::raw::bitset`.
//!
//! ### Before you start
//!
//! Use a compiler that supports WGSL's `unrestricted_pointer_parameters`
//! language feature, which every function
//! in this module requires. Without it, use the value-level helpers with WGSL's
//! atomic builtins, as `nibe_gpu::collections::bitset` shows.
//!
//! Declare the words as `var<storage, read_write>` with type
//! `array<atomic<u32>>`. Use atomic words for concurrent updates, even if
//! invocations change different bits: two bits can share the same word.
//!
//! ### Set and clear bits
//!
//! - [`bitset_try_set(&words, first_word, bit)`](nibe_gpu::collections::device::bitset::bitset_try_set)
//!   sets a bit and returns `true` if this call changed it from clear to set.
//! - [`bitset_try_clear(&words, first_word, bit)`](nibe_gpu::collections::device::bitset::bitset_try_clear)
//!   clears a bit and returns `true` if this call changed it from set to
//!   clear.
//!
//! These functions can be called from compute or fragment shaders. Invocations
//! in any workgroup may update the same words. Each call acts independently and
//! requires no collective participation. To read a shared flag, pass the
//! result of `atomicLoad` to
//! [`bitset_test`](nibe_gpu::collections::bitset::bitset_test).
//!
//! ### Allocate and release slots
//!
//! To use a bitset as a slot pool, let a clear bit mean free and a set bit mean
//! in use.
//! [`bitset_claim(&words, first_word, bits, start)`](nibe_gpu::collections::device::bitset::bitset_claim)
//! finds a free slot and sets its bit in one operation. It returns a bit index relative to the
//! bitset, or [`bitset_none`](nibe_gpu::collections::bitset::bitset_none)
//! (`0xffffffffu`) if it found nothing to claim.
//! Always check that result before using it as an index.
//!
//! The search runs upward from `start`, wrapping to bit 0 once. Pass
//! `start < bits`; for an empty bitset, any start is accepted and the result
//! is [`bitset_none`](nibe_gpu::collections::bitset::bitset_none). Unused bits in the last word are never claimed.
//!
//! This compute shader allocates one slot per invocation. Before dispatch,
//! zero the 32 words in `used` (128 bytes) and allocate one `slots` element
//! per dispatched invocation. Dispatch in one dimension. Each result is a
//! slot from 0 to 999 or
//! [`bitset_none`](nibe_gpu::collections::bitset::bitset_none) when allocation
//! fails. After all uses of the slots have finished, dispatch `release` with
//! the same grid to free them.
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::bitset_none;
//! import nibe_gpu::collections::device::bitset::{bitset_claim, bitset_try_clear};
//! import nibe_gpu::hash::integer::lowbias32_u32;
//!
//! const SLOTS: u32 = 1000u;
//! @group(0) @binding(0) var<storage, read_write> used: array<atomic<u32>>;
//! @group(0) @binding(1) var<storage, read_write> slots: array<u32>;
//!
//! @compute @workgroup_size(64)
//! fn allocate(@builtin(global_invocation_id) id: vec3u) {
//!     let start = lowbias32_u32(id.x) % SLOTS;
//!     slots[id.x] = bitset_claim(&used, 0u, SLOTS, start);
//! }
//!
//! @compute @workgroup_size(64)
//! fn release(@builtin(global_invocation_id) id: vec3u) {
//!     let slot = slots[id.x];
//!     if slot != bitset_none {
//!         _ = bitset_try_clear(&used, 0u, slot);
//!     }
//! }
//! ```
//!
//! Only the owner of an allocated slot should release it. While its bit stays
//! set, no other claim can return that slot. The same rule applies when
//! claiming a particular slot with [`bitset_try_set`]: proceed only if it
//! returns `true`. With no intervening clear, exactly one competing caller can
//! change a given bit from clear to set.
//!
//! Use `start = 0u` to prefer low indices. With many callers, different starts
//! spread the atomic updates across words; hashing the invocation index, as
//! above, avoids having neighbouring invocations all start in the same word.
//! A failed search visits every word, so allocation gets more expensive as a
//! large pool fills up. If slots are released during a search,
//! [`bitset_none`](nibe_gpu::collections::bitset::bitset_none) means no slot was found during that search; a slot may now be available.
//!
//! To reserve a candidate within one word, use
//! [`bitset_claim_in_word(&words, first_word + w, candidates)`](nibe_gpu::collections::device::bitset::bitset_claim_in_word).
//! It returns a
//! position within word `w`, using `32u` for failure. Check for that sentinel
//! before converting to a bitset index with `w * 32u + position`. This function
//! needs you to mask out unused positions, for example with
//! [`bitset_valid_mask`](nibe_gpu::collections::bitset::bitset_valid_mask).
//! It reads the word even when `candidates` is zero, so the word index must
//! always be valid.
//!
//! ### Count members
//!
//! [`bitset_count(&words, first_word, bits)`](nibe_gpu::collections::device::bitset::bitset_count)
//! counts the set bits, ignoring
//! unused positions in the last word. It reads each word atomically, but the
//! reads happen at different times. To obtain an exact total, finish updates
//! and synchronize before counting. During concurrent updates, the total may
//! not describe any single state of the bitset.
//!
//! ### Initialize and synchronize shared data
//!
//! Initialize all words before any invocation starts using the bitset, from the
//! host or in an earlier dispatch. Within one workgroup, invocations can
//! initialize separate words, then all execute `storageBarrier()` before using
//! the bitset. A shader barrier does not synchronize different workgroups.
//!
//! Atomic bit updates do not make associated data visible. For example,
//! claiming a slot and writing a record into it does not let another
//! invocation safely read that record just because it sees the bit set.
//! Separate writing and reading phases with a barrier within one workgroup, or
//! with ordered dispatches across workgroups. Apply the same rule before
//! reusing a released slot whose previous contents matter.

import nibe_gpu::collections::bitset::{
    bitset_first_clear_in,
    bitset_mask,
    bitset_none,
    bitset_valid_mask,
    bitset_word_count,
    bitset_word_index
};

/// Sets bit `bit` of the bitset whose first word is `(*words)[first_word]`.
/// Returns true only if this call changed the bit from clear to set.
///
/// When several invocations set the same clear bit at once, and none clears
/// it meanwhile, exactly one of them gets true and owns the bit; see the
/// module's ownership protocol. Invocation-local; doesn't check `bit` against
/// the bitset's length.
///
/// Requires
/// [`bitset_word_index(first_word, bit)`](nibe_gpu::collections::bitset::bitset_word_index)
/// to fit in `u32` and to be less than the length of the array `words` points
/// to.
///
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers.
public fn bitset_try_set(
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
/// Requires
/// [`bitset_word_index(first_word, bit)`](nibe_gpu::collections::bitset::bitset_word_index)
/// to fit in `u32` and to be less than the length of the array `words` points
/// to.
///
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers.
public fn bitset_try_clear(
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
/// tries each candidate at most once. A result of `32` therefore means every
/// candidate was occupied when tried: another
/// invocation may have cleared one since.
///
/// Use `candidates` to keep the claim inside the bitset (see
/// [`bitset_valid_mask`](nibe_gpu::collections::bitset::bitset_valid_mask)) or
/// to bits another bitset allows. A successful claim
/// makes this invocation the bit's owner. Invocation-local.
///
/// Requires `at` to be less than the length of the array `words` points to,
/// even when `candidates` is `0`: the word is always read.
///
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers.
public fn bitset_claim_in_word(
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
/// `(*words)[first_word]`, and returns its index, or
/// [`bitset_none`](nibe_gpu::collections::bitset::bitset_none) if it set none.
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
///   [`bitset_try_set`].
/// - `bitset_none` means it found no clear bit when it looked at each word:
///   another invocation may have cleared a bit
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
/// storage buffers.
public fn bitset_claim(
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
/// Ignores the unused bits past the end of the last word. Each word is read in
/// a separate atomic operation: while other invocations change
/// the bitset, the total may match no single state of it.
///
/// Requires `first_word + bitset_word_count(bits)` to fit in `u32` and to be at
/// most the length of the array `words` points to. Returns `0` without
/// accessing `words` when `bits` is `0`. Invocation-local.
///
/// Any number of invocations, from any workgroups, may update the same words
/// at once. Compute and fragment stages only; vertex shaders can't write
/// storage buffers.
@must_use
public fn bitset_count(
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
