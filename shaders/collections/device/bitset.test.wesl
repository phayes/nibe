// Generated from src/shaders/collections/device/bitset.test.wesl.j2. Do not edit.
import nibe_gpu::collections::bitset::bitset_none;
import nibe_gpu::collections::device::bitset::{
    bitset_claim,
    bitset_claim_in_word,
    bitset_count,
    bitset_try_clear,
    bitset_try_set
};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

@group(1) @binding(0)
var<storage, read_write> words: array<atomic<u32>>;

// Every lane sets, then clears, bit 37 of a two-word bitset that starts one
// word into the test's words. Exactly one lane changes it each time, and the
// word before the bitset, which no call should touch, stays zero.
@buffer(words, 64u, 0u)
@expects(vec4u(1u, 0x00000020u, 1u, 0u))
fn test_bitset_try_set_and_clear_have_one_winner(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        for(var i = 0u; i < 3u; i++) {
            atomicStore(&words[base + i], 0u);
        }
    }
    storageBarrier();

    let set_winners = reduce_sum_u32(u32(bitset_try_set(&words, base + 1u, 37u)), ctx);
    storageBarrier();
    let after_set = atomicLoad(&words[base + 2u]);
    storageBarrier();

    let clear_winners = reduce_sum_u32(u32(bitset_try_clear(&words, base + 1u, 37u)), ctx);
    storageBarrier();
    let after_clear = atomicLoad(&words[base + 2u]) | atomicLoad(&words[base])
        | atomicLoad(&words[base + 1u]);

    return vec4u(set_winners, after_set, clear_winners, after_clear);
}

// Every lane claims a bit of a 37-bit bitset, starting at its own index
// modulo 37. With fewer bits than lanes, exactly 37 lanes win and the rest
// find none. The words around the bitset and its unused bits must not change.
@buffer(words, 64u, 0u)
@expects(vec4<bool>(true))
fn test_bitset_claim_gives_each_bit_to_one_lane(ctx: WorkgroupContext) -> vec4<bool> {
    let bits = 37u;
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffffu);
        atomicStore(&words[base + 1u], 0u);
        atomicStore(&words[base + 2u], 0u);
        atomicStore(&words[base + 3u], 0u);
    }
    storageBarrier();

    let claimed = bitset_claim(&words, base + 1u, bits, ctx.index % bits);
    let winners = reduce_sum_u32(u32(claimed != bitset_none), ctx);
    storageBarrier();

    let low = atomicLoad(&words[base + 1u]);
    let high = atomicLoad(&words[base + 2u]);
    let set_bits = countOneBits(low) + countOneBits(high);
    let untouched = atomicLoad(&words[base]) == 0xffffffffu && atomicLoad(&words[base + 3u]) == 0u
        && (high & ~0x1fu) == 0u;
    var own = claimed == bitset_none;
    if claimed < bits {
        own = (select(low, high, claimed >= 32u) & (1u << (claimed % 32u))) != 0u;
    }

    return vec4(winners == min(WORKGROUP_SIZE, bits), set_bits == winners, untouched, own);
}

// Every lane claims a bit of a 37-bit bitset starting at bit 0. With no
// clears, the bits set are exactly the lowest `min(WORKGROUP_SIZE, 37)`.
@buffer(words, 64u, 0u)
@expects(vec3<bool>(true))
fn test_bitset_claim_from_zero_fills_lowest_bits(ctx: WorkgroupContext) -> vec3<bool> {
    let bits = 37u;
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0u);
        atomicStore(&words[base + 1u], 0u);
    }
    storageBarrier();

    let claimed = bitset_claim(&words, base, bits, 0u);
    let winners = reduce_sum_u32(u32(claimed != bitset_none), ctx);
    storageBarrier();

    // Masks of the lowest `n` bits, written so no shift reaches 32 even after
    // the override is folded.
    let filled = min(WORKGROUP_SIZE, bits);
    let low_count = min(filled, 32u);
    let high_count = filled - low_count;
    let expected_low = select(
            (0xffffffffu >> (31u - min(low_count, 31u))) >> 1u,
            0xffffffffu,
            low_count == 32u,
        );
    let expected_high = (0xffffffffu >> (31u - high_count)) >> 1u;
    let words_match = atomicLoad(&words[base]) == expected_low
        && atomicLoad(&words[base + 1u]) == expected_high;
    // Which lanes win is unspecified; each result is none or a filled bit.
    let own_in_range = claimed == bitset_none || claimed < filled;

    return vec3(words_match, winners == filled, own_in_range);
}

// Every lane claims a bit, releases it, then claims again, while other lanes
// do the same. Afterwards:
// - at least one first claim succeeded, and every release of a claimed bit
//   succeeded (the first claim to reach a clear bit always wins, so at least
//   one succeeds at any workgroup size);
// - no two lanes hold the same bit: each holder marks its bit in a second,
//   independent bitmap with a plain `atomicOr`, and must find it unmarked;
// - the bitset holds exactly the holders' bits, and its unused bits are clear.
@buffer(words, 64u, 0u)
@expects(vec4<bool>(true))
fn test_bitset_claims_race_with_clears(ctx: WorkgroupContext) -> vec4<bool> {
    let bits = 37u;
    // Words 0 and 1 hold the bitset; words 2 and 3 record the final holders.
    let base = 3u;
    if ctx.index == 0u {
        for(var i = 0u; i < 4u; i++) {
            atomicStore(&words[base + i], 0u);
        }
    }
    storageBarrier();

    let first = bitset_claim(&words, base, bits, (ctx.index * 7u) % bits);
    var released = true;
    if first != bitset_none {
        released = bitset_try_clear(&words, base, first);
    }
    let held = bitset_claim(&words, base, bits, (ctx.index * 11u) % bits);
    let first_winners = reduce_sum_u32(u32(first != bitset_none), ctx);
    let failed_releases = reduce_sum_u32(u32(!released), ctx);
    storageBarrier();

    // Record each holder's bit; a bit already recorded has two holders.
    var duplicate = false;
    if held < bits {
        let mask = 1u << (held % 32u);
        duplicate = (atomicOr(&words[base + 2u + held / 32u], mask) & mask) != 0u;
    }
    let holders = reduce_sum_u32(u32(held != bitset_none), ctx);
    let duplicates = reduce_sum_u32(u32(duplicate), ctx);
    storageBarrier();

    let low = atomicLoad(&words[base]);
    let high = atomicLoad(&words[base + 1u]);
    let matches_holders = low == atomicLoad(&words[base + 2u])
        && high == atomicLoad(&words[base + 3u]);
    storageBarrier();

    return vec4(
            first_winners >= 1u && failed_releases == 0u,
            duplicates == 0u,
            matches_holders && countOneBits(low) + countOneBits(high) == holders,
            (high & ~0x1fu) == 0u,
        );
}

// One lane claims from a 70-bit bitset whose bits 0 to 35 are set, and whose
// unused bit 74 is also set, starting at 0, at 65, then twice at 69. The last
// claim finds bit 69 taken and wraps round to the lowest clear bit.
@buffer(words, 64u, 0u)
@expects(vec4u(36u, 65u, 69u, 37u))
fn test_bitset_claim_searches_up_from_start_and_wraps(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0u);
        atomicStore(&words[base + 1u], 0xffffffffu);
        atomicStore(&words[base + 2u], 0x0000000fu);
        atomicStore(&words[base + 3u], 0x00000400u);
        let first = base + 1u;
        atomicStore(&words[base + 4u], bitset_claim(&words, first, 70u, 0u));
        atomicStore(&words[base + 5u], bitset_claim(&words, first, 70u, 65u));
        atomicStore(&words[base + 6u], bitset_claim(&words, first, 70u, 69u));
        atomicStore(&words[base + 7u], bitset_claim(&words, first, 70u, 69u));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 4u]),
            atomicLoad(&words[base + 5u]),
            atomicLoad(&words[base + 6u]),
            atomicLoad(&words[base + 7u]),
        );

    return result;
}

// The last pass of a search takes the start word's bits below `start`:
// - a 32-bit bitset whose only clear bits are 2 to 4, from start 5, gives 2;
// - a 70-bit bitset whose only clear bit is 35, from start 40 (in the same
//   word, above it), gives 35. Its unused bits are set and must stay set.
@buffer(words, 64u, 0u)
@expects(vec4u(2u, 35u, 0xffffffe7u, 0xffffffffu))
fn test_bitset_claim_last_pass_takes_bits_below_start(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffe3u);
        atomicStore(&words[base + 1u], 0xffffffffu);
        atomicStore(&words[base + 2u], 0xfffffff7u);
        atomicStore(&words[base + 3u], 0xffffffffu);
        atomicStore(&words[base + 4u], bitset_claim(&words, base, 32u, 5u));
        atomicStore(&words[base + 5u], bitset_claim(&words, base + 1u, 70u, 40u));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 4u]),
            atomicLoad(&words[base + 5u]),
            atomicLoad(&words[base]),
            atomicLoad(&words[base + 3u]),
        );

    return result;
}

// Bitsets of exactly 32 and 64 bits, with no unused bits, side by side:
// - the 32-bit one has only bit 31 clear: the first claim gets it, the next
//   finds none;
// - the 64-bit one has only bit 32 clear: a claim from 40 wraps round to it,
//   and the next finds none.
@buffer(words, 64u, 0u)
@expects(vec4u(31u, 0xffffffffu, 32u, 0xffffffffu))
fn test_bitset_claim_on_whole_words(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0x7fffffffu);
        atomicStore(&words[base + 1u], 0xffffffffu);
        atomicStore(&words[base + 2u], 0xfffffffeu);
        atomicStore(&words[base + 3u], bitset_claim(&words, base, 32u, 0u));
        atomicStore(&words[base + 4u], bitset_claim(&words, base, 32u, 31u));
        atomicStore(&words[base + 5u], bitset_claim(&words, base + 1u, 64u, 40u));
        atomicStore(&words[base + 6u], bitset_claim(&words, base + 1u, 64u, 0u));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 3u]),
            atomicLoad(&words[base + 4u]),
            atomicLoad(&words[base + 5u]),
            atomicLoad(&words[base + 6u]),
        );

    return result;
}

// A 33-bit bitset with every bit set has nothing to claim, from any start,
// and its unused bits stay clear. An empty bitset has nothing to claim
// either, and leaves the word at `first_word` unchanged.
@buffer(words, 64u, 0u)
@expects(vec4u(0xffffffffu, 0xffffffffu, 1u, 0u))
fn test_bitset_claim_finds_none_when_full_or_empty(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffffu);
        atomicStore(&words[base + 1u], 1u);
        atomicStore(&words[base + 2u], bitset_claim(&words, base, 33u, 0u));
        atomicStore(&words[base + 3u], bitset_claim(&words, base, 33u, 32u));
        atomicStore(&words[base + 4u], 0u);
        let empty = vec2u(
                bitset_claim(&words, base + 4u, 0u, 0u),
                bitset_claim(&words, base + 4u, 0u, 5u),
            );
        // Zero only if both claims found none and the word stayed clear.
        atomicStore(&words[base + 5u], (~empty.x | ~empty.y) | atomicLoad(&words[base + 4u]));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 2u]),
            atomicLoad(&words[base + 3u]),
            atomicLoad(&words[base + 1u]),
            atomicLoad(&words[base + 5u]),
        );

    return result;
}

// A 40-bit bitset whose unused bits 40 to 63 are all set, with bits 0 to 32
// set and 33 to 39 clear. A claim gets 33, the count ignores the unused bits,
// and the unused bits stay as they were.
@buffer(words, 64u, 0u)
@expects(vec3u(33u, 34u, 0xffffff03u))
fn test_bitset_claim_and_count_ignore_set_unused_bits(ctx: WorkgroupContext) -> vec3u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffffu);
        atomicStore(&words[base + 1u], 0xffffff01u);
        atomicStore(&words[base + 2u], bitset_claim(&words, base, 40u, 0u));
    }
    storageBarrier();
    let result = vec3u(
            atomicLoad(&words[base + 2u]),
            bitset_count(&words, base, 40u),
            atomicLoad(&words[base + 1u]),
        );
    storageBarrier();

    return result;
}

// Claims within one word whose bits 0 to 2 are set take only candidates:
// candidates 2 and 3 give 3, candidates 1 and 2 give none, and candidate 13
// gives 13. The word then holds bits 0 to 3 and 13.
@buffer(words, 64u, 0u)
@expects(vec4u(3u, 32u, 13u, 0x0000200fu))
fn test_bitset_claim_in_word_takes_only_candidates(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0x00000007u);
        atomicStore(&words[base + 1u], bitset_claim_in_word(&words, base, 0x0000000cu));
        atomicStore(&words[base + 2u], bitset_claim_in_word(&words, base, 0x00000006u));
        atomicStore(&words[base + 3u], bitset_claim_in_word(&words, base, 0x00002000u));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 1u]),
            atomicLoad(&words[base + 2u]),
            atomicLoad(&words[base + 3u]),
            atomicLoad(&words[base]),
        );

    return result;
}

// Sparse candidates 13 and 31, in a word where only those two are clear,
// give 13, then 31, then none. Empty candidates give none and leave a clear
// word clear.
@buffer(words, 64u, 0u)
@expects(vec4u(13u, 31u, 32u, 0u))
fn test_bitset_claim_in_word_sparse_and_empty_candidates(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0x7fffdfffu);
        atomicStore(&words[base + 1u], 0u);
        atomicStore(&words[base + 2u], bitset_claim_in_word(&words, base, 0x80002000u));
        atomicStore(&words[base + 3u], bitset_claim_in_word(&words, base, 0x80002000u));
        atomicStore(&words[base + 4u], bitset_claim_in_word(&words, base, 0x80002000u));
        let empty = bitset_claim_in_word(&words, base + 1u, 0u);
        // Zero only if the empty claim found none and the word stayed clear.
        atomicStore(&words[base + 5u], (empty ^ 32u) | atomicLoad(&words[base + 1u]));
    }
    storageBarrier();
    let result = vec4u(
            atomicLoad(&words[base + 2u]),
            atomicLoad(&words[base + 3u]),
            atomicLoad(&words[base + 4u]),
            atomicLoad(&words[base + 5u]),
        );

    return result;
}

// Counts set bits up to the bitset's length. The last word's unused bits and
// the words after it are all set, so counting them would change the totals.
@buffer(words, 64u, 0u)
@expects(vec4u(46u, 40u, 1u, 8u))
fn test_bitset_count_masks_to_length(ctx: WorkgroupContext) -> vec4u {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffffu);
        atomicStore(&words[base + 1u], 0x0000f0f0u);
        atomicStore(&words[base + 2u], 0xffffffffu);
        atomicStore(&words[base + 3u], 0xffffffffu);
    }
    storageBarrier();
    let result = vec4u(
            bitset_count(&words, base, 70u),
            bitset_count(&words, base, 64u),
            bitset_count(&words, base, 1u),
            bitset_count(&words, base + 1u, 32u),
        );
    storageBarrier();

    return result;
}

// An empty bitset counts as zero, even with set words where it starts.
@buffer(words, 64u, 0u)
@expects(0u)
fn test_bitset_count_empty_is_zero(ctx: WorkgroupContext) -> u32 {
    let base = 3u;
    if ctx.index == 0u {
        atomicStore(&words[base], 0xffffffffu);
    }
    storageBarrier();
    let result = bitset_count(&words, base, 0u);
    storageBarrier();

    return result;
}
