// Generated from src/shaders/collections/bitset.wesl.j2. Do not edit.
//! Store membership flags or track free slots with one bit per item. A bitset
//! is an array of words that you allocate and initialize; this module lays out
//! its bits and provides value-level helpers to address and search them.
//!
//! To share a bitset between invocations with atomic operations, use one of:
//!
//! - `nibe_gpu::collections::device::bitset`, for words in a storage buffer
//!   that invocations of any workgroup update;
//! - `nibe_gpu::collections::workgroup::bitset`, for a bitset Nibe places in
//!   its workgroup scratch memory;
//! - `nibe_gpu::collections::workgroup::raw::bitset`, for workgroup words you
//!   provide.
//!
//! ### Lay out a bitset
//!
//! Number the bits from `0` to `bits - 1`. Each `u32` word holds 32 bits,
//! starting with its least significant bit. Allocate
//! [`bitset_word_count(bits)`](nibe_gpu::collections::bitset::bitset_word_count)
//! words, or four times that many bytes. For example, 70 bits need three words
//! (12 bytes): two full words and the low six bits of the third word.
//!
//! A bitset can occupy part of a larger array. Pass its starting word index as
//! `first_word`; bit indices remain relative to the bitset. For example, bit 37
//! of a bitset starting at word 10 is in array element 11, at bit position 5.
//! [`bitset_word_index(10u, 37u)`](nibe_gpu::collections::bitset::bitset_word_index)
//! returns `11u`, and
//! [`bitset_mask(37u)`](nibe_gpu::collections::bitset::bitset_mask) returns
//! `0x20u`.
//!
//! Use `u32` words when one invocation owns the data or when all accesses are
//! reads. Use `atomic<u32>` words for concurrent updates, even if invocations
//! change different bits: two bits can share the same word. Initialize the
//! words to zero for an empty set. For an initially full set, use
//! [`bitset_valid_mask(bits, w)`](nibe_gpu::collections::bitset::bitset_valid_mask)
//! for each word `w`, counted from the bitset's
//! first word.
//!
//! Keep bit indices below `bits`, and ensure the whole word range fits in the
//! array. The index and single-bit helpers do not check the bitset's length.
//! Offset calculations must fit in `u32`.
//!
//! ### Read and change individual bits
//!
//! Load the word at
//! [`bitset_word_index(first_word, bit)`](nibe_gpu::collections::bitset::bitset_word_index),
//! then use [`bitset_test(word, bit)`](nibe_gpu::collections::bitset::bitset_test)
//! to read the flag. Set it with `| bitset_mask(bit)`
//! and clear it with `& ~bitset_mask(bit)`.
//!
//! This local bitset starts empty, adds item 37, checks it, then removes it:
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::{
//!     bitset_mask, bitset_test, bitset_word_index,
//! };
//!
//! fn local_flags() -> bool {
//!     var words: array<u32, 3>; // Zero-initialized; room for 70 flags.
//!     let at = bitset_word_index(0u, 37u);
//!     let mask = bitset_mask(37u);
//!     words[at] |= mask;
//!     let present = bitset_test(words[at], 37u); // true
//!     words[at] &= ~mask;
//!     return present;
//! }
//! ```
//!
//! To update shared flags with your own buffer accesses, use the word helpers
//! with WGSL's atomic builtins. This is equivalent to
//! [`bitset_try_set`](nibe_gpu::collections::device::bitset::bitset_try_set) in
//! `nibe_gpu::collections::device::bitset`:
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::{
//!     bitset_mask, bitset_test, bitset_word_index,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> flags: array<atomic<u32>>;
//!
//! // The caller provides initialized words and an in-range bit index.
//! fn mark_item(first_word: u32, bit: u32) -> bool {
//!     let at = bitset_word_index(first_word, bit);
//!     let before = atomicOr(&flags[at], bitset_mask(bit));
//!     return !bitset_test(before, bit);
//! }
//! ```
//!
//! Use `atomicAnd(&flags[at], ~bitset_mask(bit))` to clear a bit. Both builtins
//! return the word as it was before the update.
//!
//! ### Search within a word
//!
//! [`bitset_first_clear(word)`](nibe_gpu::collections::bitset::bitset_first_clear)
//! finds the lowest clear bit in a loaded word.
//! Its result is a position from 0 to 31, or `32u` if the word is full. To
//! restrict the search, use
//! [`bitset_first_clear_in(word, candidates)`](nibe_gpu::collections::bitset::bitset_first_clear_in), where
//! each set bit of `candidates` marks a permitted position. These helpers
//! inspect a value and leave allocation to the caller.
//!
//! For example, the last word of a 70-bit set has only six valid positions.
//! If it contains `0x0fu`, then
//! [`bitset_first_clear_in(0x0fu, bitset_valid_mask(70u, 2u))`](nibe_gpu::collections::bitset::bitset_first_clear_in)
//! returns `4u`.
//! That is bit `2u * 32u + 4u`, or 68, in the bitset. Masking the candidates
//! prevents a search from selecting one of the word's unused high bits.
//!
//! The atomic modules provide `bitset_claim_in_word` to reserve such a
//! candidate.
//!
//! ### Count members
//!
//! For ordinary words, sum `countOneBits(word & bitset_valid_mask(bits, w))`
//! over the bitset's words. An empty bitset has a count of zero. The atomic
//! modules provide `bitset_count`.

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
/// [`bitset_word_index(first_word, bit)`](nibe_gpu::collections::bitset::bitset_word_index).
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
/// [`bitset_first_clear_in`] with [`bitset_valid_mask`]. To claim the bit, call
/// `atomicOr` with
/// [`bitset_mask(position)`](nibe_gpu::collections::bitset::bitset_mask) and keep it only if the returned
/// word had that bit clear.
@must_use public fn bitset_first_clear(word: u32) -> u32 {
    return countTrailingZeros(~word);
}

/// Returns the position (`0` to `31`) of the lowest bit that is clear in
/// `word` and set in `candidates`, or `32` when there is none.
///
/// Use `candidates` to limit the search, for example to the bits
/// [`bitset_valid_mask`] returns, or to bits another bitset marks as allowed.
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

/// The result of `bitset_claim` in the device and workgroup bitset modules when
/// it finds no clear bit to claim.
public const bitset_none: u32 = 0xffffffffu;
