// Generated from src/shaders/filtering/bayer_rank.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::dither::bayer_rank;

// Expected tables come from the block construction
// `M(2n) = [[4 M(n), 4 M(n) + 2], [4 M(n) + 3, 4 M(n) + 1]]`, listed one row
// (`y`) at a time from `x = 0`.

// Returns the ranks of every pixel of one `size` × `size` tile, row by row.
fn tile_ranks_4() -> array<u32, 16> {
    var ranks: array<u32, 16>;
    for(var i = 0u; i < 16u; i++) {
        ranks[i] = bayer_rank(vec2u(i % 4u, i / 4u), 4u);
    }
    return ranks;
}

fn tile_ranks_8() -> array<u32, 64> {
    var ranks: array<u32, 64>;
    for(var i = 0u; i < 64u; i++) {
        ranks[i] = bayer_rank(vec2u(i % 8u, i / 8u), 8u);
    }
    return ranks;
}

// Returns whether every rank of a `size` × `size` tile is below `size²` and
// occurs exactly once. `size` must be at most 64.
fn is_permutation(size: u32) -> bool {
    var seen: array<u32, 128>;
    var ok = true;
    for(var i = 0u; i < size * size; i++) {
        let rank = bayer_rank(vec2u(i % size, i / size), size);
        if rank >= size * size {
            ok = false;
            continue;
        }
        let bit = 1u << (rank % 32u);
        ok = ok && (seen[rank / 32u] & bit) == 0u;
        seen[rank / 32u] |= bit;
    }
    return ok;
}

// The 2×2 matrix in the order (0, 0), (1, 0), (0, 1), (1, 1).
@expects(vec4u(0u, 2u, 3u, 1u))
fn test_bayer_rank_2x2() -> vec4u {
    return vec4u(
            bayer_rank(vec2u(0u, 0u), 2u),
            bayer_rank(vec2u(1u, 0u), 2u),
            bayer_rank(vec2u(0u, 1u), 2u),
            bayer_rank(vec2u(1u, 1u), 2u),
        );
}

@expects(array<u32, 16>(0u, 8u, 2u, 10u, 12u, 4u, 14u, 6u, 3u, 11u, 1u, 9u, 15u, 7u, 13u, 5u))
fn test_bayer_rank_4x4() -> array<u32, 16> {
    return tile_ranks_4();
}

@expects(
    array<u32, 64>(
        0u,
        32u,
        8u,
        40u,
        2u,
        34u,
        10u,
        42u,
        48u,
        16u,
        56u,
        24u,
        50u,
        18u,
        58u,
        26u,
        12u,
        44u,
        4u,
        36u,
        14u,
        46u,
        6u,
        38u,
        60u,
        28u,
        52u,
        20u,
        62u,
        30u,
        54u,
        22u,
        3u,
        35u,
        11u,
        43u,
        1u,
        33u,
        9u,
        41u,
        51u,
        19u,
        59u,
        27u,
        49u,
        17u,
        57u,
        25u,
        15u,
        47u,
        7u,
        39u,
        13u,
        45u,
        5u,
        37u,
        63u,
        31u,
        55u,
        23u,
        61u,
        29u,
        53u,
        21u,
    ),
)
fn test_bayer_rank_8x8() -> array<u32, 64> {
    return tile_ranks_8();
}

// Selected cells of the 16×16 matrix: (0, 8), (1, 1), (15, 15) and (5, 11).
@expects(vec4u(3u, 64u, 85u, 123u))
fn test_bayer_rank_16x16() -> vec4u {
    return vec4u(
            bayer_rank(vec2u(0u, 8u), 16u),
            bayer_rank(vec2u(1u, 1u), 16u),
            bayer_rank(vec2u(15u, 15u), 16u),
            bayer_rank(vec2u(5u, 11u), 16u),
        );
}

// Every rank of the 16×16 and 64×64 matrices occurs exactly once per tile.
@expects(vec2<bool>(true))
fn test_bayer_rank_permutation() -> vec2<bool> {
    return vec2(is_permutation(16u), is_permutation(64u));
}

// The largest size uses all 32 bits of the rank. Pixel (1, 0) has digit 2 in
// the most significant place, (0, 1) has 3, and a row or column of all ones
// gives the same digit in every place. Coordinate 65536 wraps to 0.
@expects(array<u32, 6>(0x80000000u, 0xc0000000u, 0xaaaaaaaau, 0x55555555u, 0xffffffffu, 0u))
fn test_bayer_rank_65536() -> array<u32, 6> {
    return array<u32, 6>(
            bayer_rank(vec2u(1u, 0u), 65536u),
            bayer_rank(vec2u(0u, 1u), 65536u),
            bayer_rank(vec2u(65535u, 0u), 65536u),
            bayer_rank(vec2u(65535u, 65535u), 65536u),
            bayer_rank(vec2u(0u, 65535u), 65536u),
            bayer_rank(vec2u(65536u, 65536u), 65536u),
        );
}

// The matrix repeats every `size` pixels, high coordinate bits are ignored,
// and negative coordinates passed through `bitcast` continue the pattern:
// (5, 6) is cell (1, 2) of the 4×4 matrix, (0xffffffff, 0xfffffffc) is (3, 0),
// (-1, -3) is (3, 1), and (0xffffffff, 0xffffffff) is (7, 7) of the 8×8.
@expects(vec4u(11u, 10u, 6u, 21u))
fn test_bayer_rank_tiles() -> vec4u {
    return vec4u(
            bayer_rank(vec2u(5u, 6u), 4u),
            bayer_rank(vec2u(0xffffffffu, 0xfffffffcu), 4u),
            bayer_rank(bitcast<vec2u>(vec2i(-1i, -3i)), 4u),
            bayer_rank(vec2u(0xffffffffu, 0xffffffffu), 8u),
        );
}
