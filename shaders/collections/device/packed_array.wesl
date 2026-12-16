// Generated from src/shaders/collections/device/packed_array.wesl.j2. Do not edit.
//! Pack unsigned fields of 1 to 32 bits into word-aligned blocks.
//! Bit zero is the least significant bit of the block's first word.
//! Each field starts with its least significant bit and continues into
//! the low bits of the next word if needed. No value is reserved.
//!
//! ### Layout and ownership
//!
//! Bind a storage `array<u32>` with [WGSL layout](https://www.w3.org/TR/WGSL/#memory-layouts)
//! (4-byte alignment and stride). For `n` equal blocks starting at word
//! `base`, allocate at least `base + n * stride` words, where `stride` is
//! [`packed_block_words`] for one block. For mixed widths, round the sum
//! of each block's field widths up to whole words. Keep each field inside
//! its block. All word indices and bit offsets passed in must fit in `u32`.
//! Initialize words before use, for example to zero for all-zero fields.
//!
//! Readers can share words. A writer needs exclusive access to every word
//! it touches, even when other fields in the word are disjoint. Writes
//! update words in place without atomics. Different workgroups can pack
//! separate blocks concurrently. Within a workgroup, use one writer per
//! block or partition by whole words. Separate conflicting accesses by
//! different lanes with a uniform `storageBarrier()` within a workgroup
//! or separate dispatches across workgroups. Reuse storage after the last
//! reader or writer finishes.
//!
//! ### Pack a block
//!
//! One invocation per block stores seven 5-bit values in two words,
//! leaving the upper 29 bits of the second word unchanged.
//!
//! ```wesl
//! import nibe_gpu::collections::device::packed_array::{
//!     packed_block_words, packed_block_start, packed_field_at, packed_write,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> words: array<u32>;
//!
//! fn pack(block: u32, values: array<u32, 7>) {
//!     let first = packed_block_start(0u, block, packed_block_words(7u, 5u));
//!     for (var i = 0u; i < 7u; i++) {
//!         packed_write(&words, packed_field_at(first, i, 5u), values[i]);
//!     }
//! }
//! ```
//!
//! The pointer functions need `unrestricted_pointer_parameters`. To do
//! your own loads and stores, use [`packed_extract`] and [`packed_insert`]
//! with the same [`PackedField`]. Access the second word only when
//! `field.high_bits != 0u`.

import nibe_gpu::collections::bitset::{bitset_word_count, bitset_word_index};

/// Returns the word count for `count` fields of `width` bits, rounded up.
/// Requires `1 <= width <= 32`. Zero fields take zero words. The bit
/// count may exceed 2^32 - 1.
@must_use public fn packed_block_words(count: u32, width: u32) -> u32 {
    // Each group of 32 fields occupies exactly width words.
    return (count >> 5u) * width + bitset_word_count((count & 31u) * width);
}

/// Returns the first word index of zero-based block `block` in an array
/// starting at word `base`. The stride in words includes any padding.
/// Requires `base + block * stride` to fit in `u32`.
@must_use public fn packed_block_start(base: u32, block: u32, stride: u32) -> u32 {
    return base + block * stride;
}

/// Location and split of one field. Construct with [`packed_field`] or [`packed_field_at`].
public struct PackedField {
    /// Absolute index of the first word.
    word: u32,
    /// Starting bit in that word, from 0 to 31.
    shift: u32,
    /// Number of low field bits in the first word.
    low_bits: u32,
    /// Number of remaining bits in the next word, zero for a single word.
    high_bits: u32,
}

/// Locates a field starting `bit` bits from word index `first_word`.
/// Requires `1 <= width <= 32` and both the first and last word indices
/// of the field to fit in `u32`. For equal widths, [`packed_field_at`]
/// accepts an element index even when its bit offset exceeds 2^32 - 1.
@must_use public fn packed_field(first_word: u32, bit: u32, width: u32) -> PackedField {
    let shift = bit & 31u;
    let low = min(width, 32u - shift);
    return PackedField(bitset_word_index(first_word, bit), shift, low, width - low);
}

/// Locates zero-based element `index` in a block of `width`-bit fields
/// packed consecutively from the low bit of word `first_word`.
/// Requires `1 <= width <= 32` and the last word index
/// `first_word + floor((index * width + width - 1) / 32)` to fit in
/// `u32`. The bit offset itself need not fit in `u32`.
@must_use public fn packed_field_at(first_word: u32, index: u32, width: u32) -> PackedField {
    // Skip whole groups of 32 fields before converting the remainder to bits.
    let group_start = first_word + (index >> 5u) * width;
    return packed_field(group_start, (index & 31u) * width, width);
}

/// Returns the zero-extended field from `words.x` at `field.word` and
/// `words.y` at the next index. The second value is ignored for a
/// single-word field.
@must_use public fn packed_extract(field: PackedField, words: vec2u) -> u32 {
    let low = extractBits(words.x, field.shift, field.low_bits);
    if field.high_bits == 0u {
        return low;
    }
    return low | (extractBits(words.y, 0u, field.high_bits) << field.low_bits);
}

/// Returns the pair of words with the low bits of `value` replacing the
/// field. Preserves all other bits, including all of `words.y` for a
/// single-word field. Pass the words in [`packed_extract`] order.
@must_use public fn packed_insert(field: PackedField, words: vec2u, value: u32) -> vec2u {
    let low = insertBits(words.x, value, field.shift, field.low_bits);
    if field.high_bits == 0u {
        return vec2u(low, words.y);
    }
    return vec2u(low, insertBits(words.y, value >> field.low_bits, 0u, field.high_bits));
}

/// Reads the zero-extended field from a `read` storage buffer.
/// The one or two words described by `field` must be in bounds,
/// initialized and free of concurrent writes.
@must_use
public fn packed_read_only(words: ptr<storage, array<u32>, read>, field: PackedField) -> u32 {
    var pair = vec2u((*words)[field.word], 0u);
    if field.high_bits != 0u {
        pair.y = (*words)[field.word + 1u];
    }
    return packed_extract(field, pair);
}

/// Reads the zero-extended field from a `read_write` storage buffer.
/// The one or two words described by `field` must be in bounds,
/// initialized and free of concurrent writes.
/// Compute and fragment stages only.
@must_use
public fn packed_read(words: ptr<storage, array<u32>, read_write>, field: PackedField) -> u32 {
    var pair = vec2u((*words)[field.word], 0u);
    if field.high_bits != 0u {
        pair.y = (*words)[field.word + 1u];
    }
    return packed_extract(field, pair);
}

/// Writes the low bits of `value` into the field in a `read_write` storage
/// buffer, preserving adjacent bits and padding. The caller must exclusively
/// own the one or two initialized, in-bounds words described by `field`.
/// Compute and fragment stages only.
public fn packed_write(
    words: ptr<storage, array<u32>, read_write>,
    field: PackedField,
    value: u32,
) {
    var pair = vec2u((*words)[field.word], 0u);
    if field.high_bits != 0u {
        pair.y = (*words)[field.word + 1u];
    }
    let updated = packed_insert(field, pair, value);
    (*words)[field.word] = updated.x;
    if field.high_bits != 0u {
        (*words)[field.word + 1u] = updated.y;
    }
}
