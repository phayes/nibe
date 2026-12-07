// Generated from src/shaders/collections/bitset.wesl.j2. Do not edit.
//! Store membership flags or track free slots with one bit per item. A bitset
//! is an array of words that you allocate and initialize; this module provides
//! helpers to address its bits and atomic operations to share it between
//! invocations.
//!
//! ### Lay out a bitset
//!
//! Number the bits from `0` to `bits - 1`. Each `u32` word holds 32 bits,
//! starting with its least significant bit. Allocate `bitset_word_count(bits)`
//! words, or four times that many bytes. For example, 70 bits need three words
//! (12 bytes): two full words and the low six bits of the third word.
//!
//! A bitset can occupy part of a larger array. Pass its starting word index as
//! `first_word`; bit indices remain relative to the bitset. For example, bit 37
//! of a bitset starting at word 10 is in array element 11, at bit position 5.
//! `bitset_word_index(10u, 37u)` returns `11u`, and `bitset_mask(37u)` returns
//! `0x20u`.
//!
//! Use `u32` words when one invocation owns the data or when all accesses are
//! reads. Use `atomic<u32>` words for concurrent updates, even if invocations
//! change different bits: two bits can share the same word. Initialize the
//! words to zero for an empty set. For an initially full set, use
//! `bitset_valid_mask(bits, w)` for each word `w`, counted from the bitset's
//! first word.
//!
//! Keep bit indices below `bits`, and ensure the whole word range fits in the
//! array. The index and single-bit helpers do not check the bitset's length.
//! Offset calculations must fit in `u32`.
//!
//! ### Read and change individual bits
//!
//! The word helpers work with ordinary values and need no feature flags.
//! Load the word at `bitset_word_index(first_word, bit)`, then use
//! `bitset_test(word, bit)` to read the flag. Set it with `| bitset_mask(bit)`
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
//! For shared flags, enable the WESL flag `unrestricted_pointer_parameters`
//! and use a compiler that supports the WGSL feature of the same name. This
//! makes the atomic functions available:
//!
//! - `bitset_try_set_storage(&words, first_word, bit)` sets a bit and returns
//!   `true` if this call changed it from clear to set.
//! - `bitset_try_clear_storage(&words, first_word, bit)` clears a bit and
//!   returns `true` if this call changed it from set to clear.
//!
//! These functions take a storage array of `atomic<u32>` and can be called
//! from compute or fragment shaders. Invocations in any workgroup may update
//! the same words. Each call acts independently and requires no collective
//! participation. To read a shared flag, pass the result of `atomicLoad` to
//! `bitset_test`.
//!
//! If the pointer feature is unavailable, use the word helpers with WGSL's
//! atomic builtins. This is equivalent to `bitset_try_set_storage`:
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
//! ### Allocate and release slots
//!
//! To use a bitset as a slot pool, let a clear bit mean free and a set bit mean
//! in use. `bitset_claim_storage(&words, first_word, bits, start)` finds a free
//! slot and sets its bit in one operation. It returns a bit index relative to
//! the bitset, or `bitset_none` (`0xffffffffu`) if it found nothing to claim.
//! Always check that result before using it as an index.
//!
//! The search runs upward from `start`, wrapping to bit 0 once. Pass
//! `start < bits`; for an empty bitset, any start is accepted and the result
//! is `bitset_none`. Unused bits in the last word are never claimed.
//!
//! This compute shader allocates one slot per invocation. Before dispatch,
//! zero the 32 words in `used` (128 bytes) and allocate one `slots` element
//! per dispatched invocation. Dispatch in one dimension. Each result is a
//! slot from 0 to 999 or `bitset_none` when allocation fails. After all uses of
//! the slots have finished, dispatch `release` with the same grid to free them.
//!
//! ```wesl
//! import nibe_gpu::collections::bitset::{
//!     bitset_claim_storage, bitset_none, bitset_try_clear_storage,
//! };
//! import nibe_gpu::hash::integer::lowbias32_u32;
//!
//! const SLOTS: u32 = 1000u;
//! @group(0) @binding(0) var<storage, read_write> used: array<atomic<u32>>;
//! @group(0) @binding(1) var<storage, read_write> slots: array<u32>;
//!
//! @compute @workgroup_size(64)
//! fn allocate(@builtin(global_invocation_id) id: vec3u) {
//!     let start = lowbias32_u32(id.x) % SLOTS;
//!     slots[id.x] = bitset_claim_storage(&used, 0u, SLOTS, start);
//! }
//!
//! @compute @workgroup_size(64)
//! fn release(@builtin(global_invocation_id) id: vec3u) {
//!     let slot = slots[id.x];
//!     if slot != bitset_none {
//!         _ = bitset_try_clear_storage(&used, 0u, slot);
//!     }
//! }
//! ```
//!
//! Only the owner of an allocated slot should release it. While its bit stays
//! set, no other claim can return that slot. The same rule applies when
//! claiming a particular slot with `bitset_try_set_storage`: proceed only if
//! it returns `true`. With no intervening clear, exactly one competing caller
//! can change a given bit from clear to set.
//!
//! Use `start = 0u` to prefer low indices. With many callers, different starts
//! spread the atomic updates across words; hashing the invocation index, as
//! above, avoids having neighbouring invocations all start in the same word.
//! A failed search visits every word, so allocation gets more expensive as a
//! large pool fills up. If slots are released during a search, `bitset_none`
//! means no slot was found during that search; a slot may now be available.
//!
//! ### Search within a word
//!
//! `bitset_first_clear(word)` finds the lowest clear bit in a loaded word.
//! Its result is a position from 0 to 31, or `32u` if the word is full. To
//! restrict the search, use `bitset_first_clear_in(word, candidates)`, where
//! each set bit of `candidates` marks a permitted position. These helpers
//! inspect a value; they do not reserve a bit.
//!
//! For example, the last word of a 70-bit set has only six valid positions.
//! If it contains `0x0fu`, then
//! `bitset_first_clear_in(0x0fu, bitset_valid_mask(70u, 2u))` returns `4u`.
//! That is bit `2u * 32u + 4u`, or 68, in the bitset. Masking the candidates
//! prevents a search from selecting one of the word's unused high bits.
//!
//! To reserve a candidate atomically, use
//! `bitset_claim_in_word_storage(&words, first_word + w, candidates)`. It
//! returns a position within word `w`, also using `32u` for failure. Check for
//! that sentinel before converting to a bitset index with `w * 32u + position`.
//! Unlike the whole-bitset claim, this function needs you to mask out unused
//! positions. It reads the word even when `candidates` is zero, so the word
//! index must always be valid.
//!
//! ### Count members
//!
//! `bitset_count_storage(&words, first_word, bits)` counts the set bits,
//! ignoring unused positions in the last word. It reads each word atomically,
//! but the reads happen at different times. To obtain an exact total, finish
//! updates and synchronize before counting. During concurrent updates, the
//! total may not describe any single state of the bitset.
//!
//! For ordinary words, sum `countOneBits(word & bitset_valid_mask(bits, w))`
//! over the bitset's words. An empty bitset has a count of zero.
//!
//! ### Use workgroup memory
//!
//! Each atomic function also has a `_workgroup` form with the same arguments
//! and results. These forms are compute-only and take a pointer to an
//! `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>`, where `ATOMIC_SCRATCH_SIZE` comes
//! from `nibe_gpu::workgroup::scratch`. Only invocations in that workgroup
//! share the bitset. The pointer feature is required here too.
//!
//! You can use a region of `workgroup::scratch::atomic_scratch`: collectively
//! acquire `bitset_word_count(bits)` words with `atomic_scratch_acquire`, check
//! for `ARENA_EXHAUSTED`, and pass the returned offset as `first_word`.
//! Initialize the region before use, then release it with
//! `atomic_scratch_release` after every invocation has finished accessing it.
//! Release regions in reverse acquisition order. Acquisition and release are
//! workgroup collectives; individual invocations can call the bitset operations.
//!
//! ### Initialize and synchronize shared data
//!
//! Initialize all words before any invocation starts using the bitset. For a
//! storage bitset shared across workgroups, initialize it from the host or in
//! an earlier dispatch. Within one workgroup, invocations can initialize
//! separate words, then all execute `storageBarrier()` for storage memory or
//! `workgroupBarrier()` for workgroup memory before using the bitset. A shader
//! barrier does not synchronize different workgroups.
//!
//! Atomic bit updates do not make associated data visible. For example,
//! claiming a slot and writing a record into it does not let another
//! invocation safely read that record just because it sees the bit set.
//! Separate writing and reading phases with the appropriate barrier within
//! one workgroup, or with ordered dispatches across workgroups. Apply the same
//! rule before reusing a released slot whose previous contents matter.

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
