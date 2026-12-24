// Generated from src/shaders/bits/rank.wesl.j2. Do not edit.
//! Find a record in a packed array using a 32-bit or 64-bit mask.
//!
//! Store one record for each set bit, from least to most significant.
//! [`mask_rank_u32`] and [`mask_rank_u64`] return the number of set bits
//! below the requested bit (its **exclusive rank**) and whether it is set.
//!
//! For example, the mask `0xB` has bits `0`, `1` and `3` set. Bit `3` maps
//! to record `2`. Bit `2` has the same rank, but `present` is false.
//! For a missing bit within the mask's width, `rank` is where you would
//! insert its record. This can be the end of the array, so check `present`
//! before reading.
//!
//! ```wesl
//! import nibe_gpu::bits::rank::mask_rank_u32;
//!
//! @group(0) @binding(0) var<storage, read> values: array<f32>;
//!
//! // The packed records start at values[base].
//! fn lookup(mask: u32, bit: u32, base: u32, fallback: f32) -> f32 {
//!     let item = mask_rank_u32(mask, bit);
//!     if !item.present { return fallback; }
//!     return values[base + item.rank];
//! }
//! ```

import nibe_gpu::bits::mask::low_mask_u32;
import nibe_gpu::math::integer::wide::U64;

/// Position of one bit in a packed array.
public struct MaskRank {
    /// Number of set bits strictly below the requested bit.
    rank: u32,
    /// Whether the requested bit is set.
    present: bool,
}

/// Returns the exclusive rank and membership of `bit` in `mask`, counting
/// from bit `0` at the least significant end.
///
/// For `bit >= 32`, `present` is false and `rank` is the total
/// number of set bits in `mask`.
@must_use public fn mask_rank_u32(mask: u32, bit: u32) -> MaskRank {
    let below = low_mask_u32(bit);
    // Adding one isolates the requested bit. For bit >= 32, all ones wrap to zero.
    let flag = below + 1u;
    return MaskRank(countOneBits(mask & below), (mask & flag) != 0u);
}

/// Returns the exclusive rank and membership of `bit` in a 64-bit
/// [`U64`](nibe_gpu::math::integer::wide::U64) mask. Bits `0` through `31`
/// are in `mask.words.x` and bits `32` through `63` are in `mask.words.y`.
/// Both words count from their least significant bit.
///
/// For `bit >= 64`, `present` is false and `rank` is the total
/// number of set bits in both words.
@must_use public fn mask_rank_u64(mask: U64, bit: u32) -> MaskRank {
    if bit < 32u {
        return mask_rank_u32(mask.words.x, bit);
    }
    let high = mask_rank_u32(mask.words.y, bit - 32u);
    return MaskRank(countOneBits(mask.words.x) + high.rank, high.present);
}
