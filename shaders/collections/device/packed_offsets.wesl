// Generated from src/shaders/collections/device/packed_offsets.wesl.j2. Do not edit.
//! Compress a block of `u32` values by subtracting its minimum and packing
//! the offsets at the smallest width that holds the largest offset.
//! Keep the four words of [`OffsetBlock`] metadata separately from the
//! payload, even for constant blocks.
//! To pack many blocks tightly, reduce each block, prefix sum their
//! `words` counts, then pack each block at its exclusive prefix.
//!
//! Bind distinct storage arrays of `u32` with [WGSL layout](https://www.w3.org/TR/WGSL/#memory-layouts)
//! (4-byte alignment and stride). Starts and lengths count words and
//! must describe in-bounds slices. For nonempty slices the last indices
//! `start + count - 1` and `first + block.words - 1` must fit in `u32`.
//! The bit length of the payload may exceed 2^32 - 1.
//! Keep the source initialized and unchanged
//! through both passes. Each output word belongs to one workgroup. Separate
//! conflicting accesses with a uniform `storageBarrier()` within a workgroup
//! or separate dispatches across workgroups. The pointer functions require
//! `unrestricted_pointer_parameters`.
//!
//! Configure `WORKGROUP_SIZE` independently for each reduction and packing
//! dispatch to match the entry point's total invocation count per workgroup.
//! The two passes may use different workgroup sizes.
//!
//! With `2 * WORKGROUP_SIZE` free ordinary scratch words, one workgroup
//! can pack a nonempty block into at most `count` payload words and read
//! its last value on every lane. If `scratch_max_missing(ctx)` is nonzero,
//! discard the descriptor before packing or reading.
//!
//! ```wesl
//! let block = reduce_offset_block(&source, 0u, count, ctx);
//! pack_offsets(&source, 0u, block, &words, 0u, ctx);
//! storageBarrier();
//! let last = offset_read(&words, 0u, block, count - 1u);
//! ```

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::collectives::reduce::reduce_min_max_u32;
import nibe_gpu::collections::device::packed_array::{
    packed_block_words,
    packed_field_at,
    packed_read,
    packed_read_only
};

/// Metadata for one word-aligned block. In storage the fields occupy
/// consecutive words in declaration order, with a 16-byte array stride.
public struct OffsetBlock {
    /// Smallest value, or zero for an empty block.
    minimum: u32,
    /// Bits per offset, from 0 to 32. Empty and constant blocks use zero.
    width: u32,
    /// Number of source values.
    count: u32,
    /// Payload length in words, rounded up.
    words: u32,
}

/// Returns the layout for `count` values beginning at `start` in read-only
/// storage. The width is the bit length of the difference between the
/// maximum and minimum.
///
/// Compute workgroup collective. All lanes call in uniform control flow
/// with the same slice and their entry-point context. Every lane receives
/// the workgroup-uniform result.
///
/// Borrows `2 * WORKGROUP_SIZE` free ordinary scratch words until return.
/// With `subgroups`, the reduction also uses 4-byte and 16-byte workgroup
/// variables counting as 16 bytes each toward the device limit. Exhaustion
/// records the shortfall without touching the failed region. Discard the
/// result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_offset_block(
    source: ptr<storage, array<u32>, read>,
    start: u32,
    count: u32,
    ctx: WorkgroupContext,
) -> OffsetBlock {
    var low = 0xffffffffu;
    var high = 0u;
    for(var i = ctx.index; i < count; i += min(WORKGROUP_SIZE, count - i)) {
        let value = (*source)[start + i];
        low = min(low, value);
        high = max(high, value);
    }
    let bounds = reduce_min_max_u32(low, high, ctx);
    if bounds.min >= bounds.max {
        return OffsetBlock(bounds.max, 0u, count, 0u);
    }
    let width = 32u - countLeadingZeros(bounds.max - bounds.min);
    return OffsetBlock(bounds.min, width, count, packed_block_words(count, width));
}

/// Writes `block.words` whole words starting at `first` in read-write storage.
/// Pass the same read-only source and start as in [`reduce_offset_block`]
/// and its unchanged result. Offsets appear in source order, low bits
/// first, with zero high padding. Zero width writes nothing. Width 32
/// stores one offset per word. Output needs no initialization.
///
/// Compute workgroup collective. All lanes call in uniform control flow
/// with identical slices and metadata and their entry-point context.
/// Synchronize storage before other lanes read or reuse the output.
public fn pack_offsets(
    source: ptr<storage, array<u32>, read>,
    start: u32,
    block: OffsetBlock,
    words: ptr<storage, array<u32>, read_write>,
    first: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let width = block.width;
    for(var w = ctx.index; w < block.words; w += min(WORKGROUP_SIZE, block.words - w)) {
        // Each group of 32 offsets occupies exactly width words. Locate
        // this word's first bit without forming a large bit index.
        let bit = (w % width) * 32u;
        var i = (w / width) * 32u + bit / width;
        let skip = bit % width;
        var word = ((*source)[start + i] - block.minimum) >> skip;
        i++;
        for(var shift = width - skip; shift < 32u && i < block.count; shift += width) {
            word |= ((*source)[start + i] - block.minimum) << shift;
            i++;
        }
        (*words)[first + w] = word;
    }
}

/// Returns the original value at zero-based `index < block.count` from
/// `read` storage. Pass the payload start and metadata used by
/// [`pack_offsets`]. For widths 1 to 32 the field's last word
/// `first + floor(((index + 1) * block.width - 1) / 32)` must fit in
/// `u32` and lie in the initialized payload. Keep it free of concurrent writes.
/// Constant blocks return their minimum without a load.
@must_use
public fn offset_read_only(
    words: ptr<storage, array<u32>, read>,
    first: u32,
    block: OffsetBlock,
    index: u32,
) -> u32 {
    if block.width == 0u {
        return block.minimum;
    }
    return block.minimum + packed_read_only(words, packed_field_at(first, index, block.width));
}

/// Returns the original value at zero-based `index < block.count` from
/// `read_write` storage. Pass the payload start and metadata used by
/// [`pack_offsets`]. For widths 1 to 32 the field's last word
/// `first + floor(((index + 1) * block.width - 1) / 32)` must fit in
/// `u32` and lie in the initialized payload. Keep it free of concurrent writes.
/// Constant blocks return their minimum without a load.
/// Compute and fragment stages only.
@must_use
public fn offset_read(
    words: ptr<storage, array<u32>, read_write>,
    first: u32,
    block: OffsetBlock,
    index: u32,
) -> u32 {
    if block.width == 0u {
        return block.minimum;
    }
    return block.minimum + packed_read(words, packed_field_at(first, index, block.width));
}
