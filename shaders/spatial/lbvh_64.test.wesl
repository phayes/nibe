// Generated from src/shaders/spatial/lbvh_64.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::wide::U64;
import nibe_gpu::spatial::lbvh::{
    lbvh_common_prefix_64,
    lbvh_search_begin,
    lbvh_search_done,
    lbvh_search_probe,
    lbvh_search_result,
    lbvh_search_step
};

// A difference in the high word determines the prefix, even when the low
// words also differ. These pairs share `0` and `31` leading bits.
@expects(vec2u(0u, 31u))
fn test_lbvh_common_prefix_64_high_word() -> vec2u {
    return vec2u(
            lbvh_common_prefix_64(U64(vec2u(0u, 0u)), 0u, U64(vec2u(0u, 0x80000000u)), 1u),
            lbvh_common_prefix_64(U64(vec2u(0u, 6u)), 0u, U64(vec2u(0x80000000u, 7u)), 1u),
        );
}

// Matching high words contribute `32` leading bits. The low words add
// `0`, `2`, and `31` matching bits in these three pairs.
@expects(vec3u(32u, 34u, 63u))
fn test_lbvh_common_prefix_64_low_word() -> vec3u {
    return vec3u(
            lbvh_common_prefix_64(U64(vec2u(0u, 9u)), 0u, U64(vec2u(0x80000000u, 9u)), 1u),
            lbvh_common_prefix_64(U64(vec2u(0x40000000u, 9u)), 0u, U64(vec2u(0x60000000u, 9u)), 1u),
            lbvh_common_prefix_64(U64(vec2u(4u, 9u)), 2u, U64(vec2u(5u, 9u)), 3u),
        );
}

// Duplicate codes contribute `64` matching bits. Comparing the indices
// adds `31`, `29`, and `0` bits, so duplicate keys remain distinguishable.
@expects(vec3u(95u, 93u, 64u))
fn test_lbvh_common_prefix_64_equal_codes() -> vec3u {
    let code = U64(vec2u(0x12345678u, 0x9abcdef0u));
    return vec3u(
            lbvh_common_prefix_64(code, 0u, code, 1u),
            lbvh_common_prefix_64(code, 0u, code, 4u),
            lbvh_common_prefix_64(code, 0u, code, 0x80000000u),
        );
}

// The second component is the high word. A difference in its lowest bit
// leaves `31` matching leading bits; in the low word, it leaves `63`.
@expects(vec2u(31u, 63u))
fn test_lbvh_common_prefix_64_word_order() -> vec2u {
    return vec2u(
            lbvh_common_prefix_64(U64(vec2u(0u, 0u)), 0u, U64(vec2u(0u, 1u)), 1u),
            lbvh_common_prefix_64(U64(vec2u(0u, 0u)), 0u, U64(vec2u(1u, 0u)), 1u),
        );
}

// Each case lists sorted codes as `(low word, high word)` and the expected
// `(first, last, split)` for each internal node, in node-index order.
// Expected ranges and splits were calculated independently of this search.
// These cases check that both words affect the tree in the correct order,
// and that duplicate codes are distinguished by their indices.
// `top_of_range` checks the tree for three copies of the largest unsigned
// 64-bit code alongside smaller codes. These include codes that differ only
// in the highest or lowest bit, so both ends of the code matter.

fn code_words_both_matter(key: u32) -> U64 {
    switch key {
        case 0u { return U64(vec2u(4294967295u, 0u)); }
        case 1u { return U64(vec2u(0u, 1u)); }
        case 2u { return U64(vec2u(1u, 1u)); }
        case 3u { return U64(vec2u(5u, 1u)); }
        case 4u { return U64(vec2u(0u, 2u)); }
        case 5u { return U64(vec2u(0u, 3u)); }
        case 6u { return U64(vec2u(0u, 2147483648u)); }
        default { return U64(vec2u(0u)); }
    }
}

// Returns `(first, last, split)` for `node`. Returns `vec3u(0xffffffffu)`
// if a probe is out of range, refers to the node's own key, or the search
// has not finished after `32` steps.
fn search_words_both_matter(node: u32) -> vec3u {
    let count = 7u;
    let code = code_words_both_matter(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix_64(code, node, code_words_both_matter(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 6u, 5u))
fn test_lbvh_search_64_words_both_matter_node_0() -> vec3u {
    return search_words_both_matter(0u);
}

@expects(vec3u(1u, 3u, 2u))
fn test_lbvh_search_64_words_both_matter_node_1() -> vec3u {
    return search_words_both_matter(1u);
}

@expects(vec3u(1u, 2u, 1u))
fn test_lbvh_search_64_words_both_matter_node_2() -> vec3u {
    return search_words_both_matter(2u);
}

@expects(vec3u(0u, 3u, 0u))
fn test_lbvh_search_64_words_both_matter_node_3() -> vec3u {
    return search_words_both_matter(3u);
}

@expects(vec3u(4u, 5u, 4u))
fn test_lbvh_search_64_words_both_matter_node_4() -> vec3u {
    return search_words_both_matter(4u);
}

@expects(vec3u(0u, 5u, 3u))
fn test_lbvh_search_64_words_both_matter_node_5() -> vec3u {
    return search_words_both_matter(5u);
}

fn code_duplicates_beside_neighbours(key: u32) -> U64 {
    switch key {
        case 0u { return U64(vec2u(0u, 0u)); }
        case 1u { return U64(vec2u(1u, 0u)); }
        case 2u { return U64(vec2u(1u, 0u)); }
        case 3u { return U64(vec2u(0u, 1u)); }
        case 4u { return U64(vec2u(0u, 1u)); }
        case 5u { return U64(vec2u(1u, 1u)); }
        default { return U64(vec2u(0u)); }
    }
}

// Returns `(first, last, split)` for `node`. Returns `vec3u(0xffffffffu)`
// if a probe is out of range, refers to the node's own key, or the search
// has not finished after `32` steps.
fn search_duplicates_beside_neighbours(node: u32) -> vec3u {
    let count = 6u;
    let code = code_duplicates_beside_neighbours(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix_64(code, node, code_duplicates_beside_neighbours(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 5u, 2u))
fn test_lbvh_search_64_duplicates_beside_neighbours_node_0() -> vec3u {
    return search_duplicates_beside_neighbours(0u);
}

@expects(vec3u(1u, 2u, 1u))
fn test_lbvh_search_64_duplicates_beside_neighbours_node_1() -> vec3u {
    return search_duplicates_beside_neighbours(1u);
}

@expects(vec3u(0u, 2u, 0u))
fn test_lbvh_search_64_duplicates_beside_neighbours_node_2() -> vec3u {
    return search_duplicates_beside_neighbours(2u);
}

@expects(vec3u(3u, 5u, 4u))
fn test_lbvh_search_64_duplicates_beside_neighbours_node_3() -> vec3u {
    return search_duplicates_beside_neighbours(3u);
}

@expects(vec3u(3u, 4u, 3u))
fn test_lbvh_search_64_duplicates_beside_neighbours_node_4() -> vec3u {
    return search_duplicates_beside_neighbours(4u);
}

fn code_top_of_range(key: u32) -> U64 {
    switch key {
        case 0u { return U64(vec2u(0u, 0u)); }
        case 1u { return U64(vec2u(4294967295u, 2147483647u)); }
        case 2u { return U64(vec2u(4294967294u, 4294967295u)); }
        case 3u { return U64(vec2u(4294967295u, 4294967295u)); }
        case 4u { return U64(vec2u(4294967295u, 4294967295u)); }
        case 5u { return U64(vec2u(4294967295u, 4294967295u)); }
        default { return U64(vec2u(0u)); }
    }
}

// Returns `(first, last, split)` for `node`. Returns `vec3u(0xffffffffu)`
// if a probe is out of range, refers to the node's own key, or the search
// has not finished after `32` steps.
fn search_top_of_range(node: u32) -> vec3u {
    let count = 6u;
    let code = code_top_of_range(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix_64(code, node, code_top_of_range(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 5u, 1u))
fn test_lbvh_search_64_top_of_range_node_0() -> vec3u {
    return search_top_of_range(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_64_top_of_range_node_1() -> vec3u {
    return search_top_of_range(1u);
}

@expects(vec3u(2u, 5u, 2u))
fn test_lbvh_search_64_top_of_range_node_2() -> vec3u {
    return search_top_of_range(2u);
}

@expects(vec3u(3u, 5u, 3u))
fn test_lbvh_search_64_top_of_range_node_3() -> vec3u {
    return search_top_of_range(3u);
}

@expects(vec3u(4u, 5u, 4u))
fn test_lbvh_search_64_top_of_range_node_4() -> vec3u {
    return search_top_of_range(4u);
}

// Returns `(first, last, split)` for a node in the largest supported tree,
// with `2^31` keys. Codes differ only in the high word when `duplicates` is
// `false`; otherwise all codes match and the indices determine the tree.
// Both cases produce the same ranges and splits. The tests below check the
// root, a node whose range extends backward, and the last pair of leaves.
// Returns `vec3u(0xffffffffu)` for an out-of-range probe, a probe of the
// node's own key, or a search that has not finished after `128` steps.
fn search_largest(node: u32, duplicates: bool) -> vec3u {
    let count = 0x80000000u;
    let code = U64(select(vec2u(5u, node), vec2u(5u, 7u), duplicates));
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 128u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        let other_code = U64(select(vec2u(5u, other), vec2u(5u, 7u), duplicates));
        search = lbvh_search_step(search, lbvh_common_prefix_64(code, node, other_code, other));
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 0x7fffffffu, 0x3fffffffu))
fn test_lbvh_search_64_largest_tree_high_words_root() -> vec3u {
    return search_largest(0u, false);
}

@expects(vec3u(0u, 0x3fffffffu, 0x1fffffffu))
fn test_lbvh_search_64_largest_tree_high_words_backward_node() -> vec3u {
    return search_largest(0x3fffffffu, false);
}

@expects(vec3u(0x7ffffffeu, 0x7fffffffu, 0x7ffffffeu))
fn test_lbvh_search_64_largest_tree_high_words_last_node() -> vec3u {
    return search_largest(0x7ffffffeu, false);
}

@expects(vec3u(0u, 0x7fffffffu, 0x3fffffffu))
fn test_lbvh_search_64_largest_tree_duplicates_root() -> vec3u {
    return search_largest(0u, true);
}

@expects(vec3u(0u, 0x3fffffffu, 0x1fffffffu))
fn test_lbvh_search_64_largest_tree_duplicates_backward_node() -> vec3u {
    return search_largest(0x3fffffffu, true);
}

@expects(vec3u(0x7ffffffeu, 0x7fffffffu, 0x7ffffffeu))
fn test_lbvh_search_64_largest_tree_duplicates_last_node() -> vec3u {
    return search_largest(0x7ffffffeu, true);
}
