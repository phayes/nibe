// Generated from src/shaders/bits/rank.test.wesl.j2. Do not edit.
import nibe_gpu::bits::rank::{mask_rank_u32, mask_rank_u64};
import nibe_gpu::math::integer::wide::U64;

@expects(vec2u(0u, 1u))
fn test_rank_u32_at_0() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 0u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(1u, 0u))
fn test_rank_u32_at_1() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 1u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(1u, 1u))
fn test_rank_u32_at_3() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 3u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(2u, 0u))
fn test_rank_u32_at_4() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 4u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(2u, 0u))
fn test_rank_u32_at_30() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 30u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(2u, 1u))
fn test_rank_u32_at_31() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 31u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(3u, 0u))
fn test_rank_u32_at_32() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 32u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(3u, 0u))
fn test_rank_u32_at_33() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 33u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(3u, 0u))
fn test_rank_u32_at_4294967295() -> vec2u {
    let item = mask_rank_u32(0x80000009u, 4294967295u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(0u, 1u))
fn test_rank_u64_at_0() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 0u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(1u, 0u))
fn test_rank_u64_at_2() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 2u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(1u, 1u))
fn test_rank_u64_at_3() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 3u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(2u, 1u))
fn test_rank_u64_at_31() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 31u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(3u, 1u))
fn test_rank_u64_at_32() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 32u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(4u, 0u))
fn test_rank_u64_at_33() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 33u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(4u, 1u))
fn test_rank_u64_at_37() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 37u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(5u, 0u))
fn test_rank_u64_at_62() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 62u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(5u, 1u))
fn test_rank_u64_at_63() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 63u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(6u, 0u))
fn test_rank_u64_at_64() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 64u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(6u, 0u))
fn test_rank_u64_at_65() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 65u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec2u(6u, 0u))
fn test_rank_u64_at_4294967295() -> vec2u {
    let item = mask_rank_u64(U64(vec2u(0x80000009u, 0x80000021u)), 4294967295u);
    return vec2u(item.rank, u32(item.present));
}

@expects(vec4u(0u, 0u, 0u, 0u))
fn test_empty_masks() -> vec4u {
    let a = mask_rank_u32(0u, 0u);
    let b = mask_rank_u64(U64(vec2u(0u)), 63u);
    return vec4u(a.rank, u32(a.present), b.rank, u32(b.present));
}

@expects(vec4u(31u, 1u, 32u, 0u))
fn test_full_word() -> vec4u {
    let a = mask_rank_u32(0xFFFFFFFFu, 31u);
    let b = mask_rank_u32(0xFFFFFFFFu, 32u);
    return vec4u(a.rank, u32(a.present), b.rank, u32(b.present));
}

@expects(vec4u(63u, 1u, 64u, 0u))
fn test_full_pair() -> vec4u {
    let a = mask_rank_u64(U64(vec2u(0xFFFFFFFFu)), 63u);
    let b = mask_rank_u64(U64(vec2u(0xFFFFFFFFu)), 64u);
    return vec4u(a.rank, u32(a.present), b.rank, u32(b.present));
}

// The words have 22 and 18 set bits. Bit 50 would be inserted just before 51.
// Expected values from bitvec 1.1.1 using Lsb0 and bits[..bit].count_ones().
@expects(vec4u(33u, 0u, 33u, 1u))
fn test_insertion_rank_across_words() -> vec4u {
    let mask = U64(vec2u(0x76F3BE5Du, 0x53C97D36u));
    let a = mask_rank_u64(mask, 50u);
    let b = mask_rank_u64(mask, 51u);
    return vec4u(a.rank, u32(a.present), b.rank, u32(b.present));
}

// Every possible one-bit mask, queried before, at and after the set bit.
// Expected values use only the two bit positions.
@expects(true)
fn test_single_bit_ranks() -> bool {
    for(var set_bit = 0u; set_bit < 64u; set_bit++) {
        var words = vec2u(0u);
        words[set_bit / 32u] = 1u << (set_bit % 32u);
        for(var bit = 0u; bit <= 64u; bit++) {
            let item = mask_rank_u64(U64(words), bit);
            if item.rank != u32(set_bit < bit) || item.present != (set_bit == bit) {
                return false;
            }
        }
    }
    return true;
}
