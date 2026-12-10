// Generated from src/shaders/spatial/lbvh.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::lbvh::{
    LbvhSearch,
    lbvh_common_prefix,
    lbvh_search_begin,
    lbvh_search_done,
    lbvh_search_probe,
    lbvh_search_result,
    lbvh_search_step
};

// Prefix lengths: codes that differ in the top bit, equal codes at indices 0
// and 1 (32 + 31), equal codes at indices 0 and 4 (32 + 29), codes differing
// in bit 0, and codes first differing in bit 29.
@expects(vec4u(0u, 63u, 61u, 31u))
fn test_lbvh_common_prefix() -> vec4u {
    return vec4u(
            lbvh_common_prefix(0u, 0u, 0x80000000u, 1u),
            lbvh_common_prefix(7u, 0u, 7u, 1u),
            lbvh_common_prefix(7u, 0u, 7u, 4u),
            lbvh_common_prefix(5u, 2u, 4u, 3u),
        );
}

@expects(2u)
fn test_lbvh_common_prefix_high_bits() -> u32 {
    return lbvh_common_prefix(0x40000000u, 0u, 0x60000000u, 1u);
}

// Each case lists sorted codes and the expected (first, last, split) of every
// internal node. Expected nodes come from an independent top-down build that
// splits each key range at the highest bit where its first and last keys
// differ, comparing codes and then indices; Codex's separate Karras port
// agreed on every case. Codes are returned from a `switch`.

fn code_top_bit(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 2147483648u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_top_bit(node: u32) -> vec3u {
    let count = 2u;
    let code = code_top_bit(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_top_bit(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_top_bit_node_0() -> vec3u {
    return search_top_bit(0u);
}

fn code_duplicate_pair(key: u32) -> u32 {
    switch key {
        case 0u { return 7u; }
        case 1u { return 7u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_duplicate_pair(node: u32) -> vec3u {
    let count = 2u;
    let code = code_duplicate_pair(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_duplicate_pair(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_duplicate_pair_node_0() -> vec3u {
    return search_duplicate_pair(0u);
}

fn code_three_keys(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 1u; }
        case 2u { return 2u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_three_keys(node: u32) -> vec3u {
    let count = 3u;
    let code = code_three_keys(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_three_keys(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 2u, 1u))
fn test_lbvh_search_three_keys_node_0() -> vec3u {
    return search_three_keys(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_three_keys_node_1() -> vec3u {
    return search_three_keys(1u);
}

fn code_five_keys(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 1u; }
        case 2u { return 2u; }
        case 3u { return 3u; }
        case 4u { return 4u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_five_keys(node: u32) -> vec3u {
    let count = 5u;
    let code = code_five_keys(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_five_keys(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 4u, 3u))
fn test_lbvh_search_five_keys_node_0() -> vec3u {
    return search_five_keys(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_five_keys_node_1() -> vec3u {
    return search_five_keys(1u);
}

@expects(vec3u(2u, 3u, 2u))
fn test_lbvh_search_five_keys_node_2() -> vec3u {
    return search_five_keys(2u);
}

@expects(vec3u(0u, 3u, 1u))
fn test_lbvh_search_five_keys_node_3() -> vec3u {
    return search_five_keys(3u);
}

fn code_all_duplicates(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 0u; }
        case 2u { return 0u; }
        case 3u { return 0u; }
        case 4u { return 0u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_all_duplicates(node: u32) -> vec3u {
    let count = 5u;
    let code = code_all_duplicates(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_all_duplicates(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 4u, 3u))
fn test_lbvh_search_all_duplicates_node_0() -> vec3u {
    return search_all_duplicates(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_all_duplicates_node_1() -> vec3u {
    return search_all_duplicates(1u);
}

@expects(vec3u(2u, 3u, 2u))
fn test_lbvh_search_all_duplicates_node_2() -> vec3u {
    return search_all_duplicates(2u);
}

@expects(vec3u(0u, 3u, 1u))
fn test_lbvh_search_all_duplicates_node_3() -> vec3u {
    return search_all_duplicates(3u);
}

fn code_runs_of_duplicates(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 0u; }
        case 2u { return 1u; }
        case 3u { return 1u; }
        case 4u { return 1u; }
        case 5u { return 2u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_runs_of_duplicates(node: u32) -> vec3u {
    let count = 6u;
    let code = code_runs_of_duplicates(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_runs_of_duplicates(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 5u, 4u))
fn test_lbvh_search_runs_of_duplicates_node_0() -> vec3u {
    return search_runs_of_duplicates(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_runs_of_duplicates_node_1() -> vec3u {
    return search_runs_of_duplicates(1u);
}

@expects(vec3u(2u, 4u, 3u))
fn test_lbvh_search_runs_of_duplicates_node_2() -> vec3u {
    return search_runs_of_duplicates(2u);
}

@expects(vec3u(2u, 3u, 2u))
fn test_lbvh_search_runs_of_duplicates_node_3() -> vec3u {
    return search_runs_of_duplicates(3u);
}

@expects(vec3u(0u, 4u, 1u))
fn test_lbvh_search_runs_of_duplicates_node_4() -> vec3u {
    return search_runs_of_duplicates(4u);
}

fn code_powers_of_two(key: u32) -> u32 {
    switch key {
        case 0u { return 0u; }
        case 1u { return 1u; }
        case 2u { return 2u; }
        case 3u { return 4u; }
        case 4u { return 8u; }
        case 5u { return 16u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_powers_of_two(node: u32) -> vec3u {
    let count = 6u;
    let code = code_powers_of_two(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_powers_of_two(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 5u, 4u))
fn test_lbvh_search_powers_of_two_node_0() -> vec3u {
    return search_powers_of_two(0u);
}

@expects(vec3u(0u, 1u, 0u))
fn test_lbvh_search_powers_of_two_node_1() -> vec3u {
    return search_powers_of_two(1u);
}

@expects(vec3u(0u, 2u, 1u))
fn test_lbvh_search_powers_of_two_node_2() -> vec3u {
    return search_powers_of_two(2u);
}

@expects(vec3u(0u, 3u, 2u))
fn test_lbvh_search_powers_of_two_node_3() -> vec3u {
    return search_powers_of_two(3u);
}

@expects(vec3u(0u, 4u, 3u))
fn test_lbvh_search_powers_of_two_node_4() -> vec3u {
    return search_powers_of_two(4u);
}

fn code_eight_keys(key: u32) -> u32 {
    switch key {
        case 0u { return 3u; }
        case 1u { return 5u; }
        case 2u { return 6u; }
        case 3u { return 9u; }
        case 4u { return 12u; }
        case 5u { return 20u; }
        case 6u { return 21u; }
        case 7u { return 30u; }
        default { return 0u; }
    }
}

// Runs the search for `node`. Returns (first, last, split), or all ones if a
// probe is out of range or the node itself, or if the search doesn't finish.
fn search_eight_keys(node: u32) -> vec3u {
    let count = 8u;
    let code = code_eight_keys(node);
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 32u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node, code_eight_keys(other), other),
            );
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 7u, 4u))
fn test_lbvh_search_eight_keys_node_0() -> vec3u {
    return search_eight_keys(0u);
}

@expects(vec3u(1u, 2u, 1u))
fn test_lbvh_search_eight_keys_node_1() -> vec3u {
    return search_eight_keys(1u);
}

@expects(vec3u(0u, 2u, 0u))
fn test_lbvh_search_eight_keys_node_2() -> vec3u {
    return search_eight_keys(2u);
}

@expects(vec3u(3u, 4u, 3u))
fn test_lbvh_search_eight_keys_node_3() -> vec3u {
    return search_eight_keys(3u);
}

@expects(vec3u(0u, 4u, 2u))
fn test_lbvh_search_eight_keys_node_4() -> vec3u {
    return search_eight_keys(4u);
}

@expects(vec3u(5u, 7u, 6u))
fn test_lbvh_search_eight_keys_node_5() -> vec3u {
    return search_eight_keys(5u);
}

@expects(vec3u(5u, 6u, 5u))
fn test_lbvh_search_eight_keys_node_6() -> vec3u {
    return search_eight_keys(6u);
}

// The largest supported tree: 2^31 keys whose codes equal their indices.
// The root covers every key and splits at 2^30 - 1. Node 2^30 - 1 extends
// backward to key 0 and splits at 2^29 - 1. The last internal node covers the
// last two keys. These check the distance limits at both ends of the keys.
fn search_identity(node: u32) -> vec3u {
    let count = 0x80000000u;
    var search = lbvh_search_begin(node, count);
    for(var steps = 0u; steps < 128u && !lbvh_search_done(search); steps++) {
        let other = lbvh_search_probe(search);
        if other >= count || other == node {
            return vec3u(0xffffffffu);
        }
        search = lbvh_search_step(search, lbvh_common_prefix(node, node, other, other));
    }
    if !lbvh_search_done(search) {
        return vec3u(0xffffffffu);
    }
    let range = lbvh_search_result(search);
    return vec3u(range.first, range.last, range.split);
}

@expects(vec3u(0u, 0x7fffffffu, 0x3fffffffu))
fn test_lbvh_search_largest_tree_root() -> vec3u {
    return search_identity(0u);
}

@expects(vec3u(0u, 0x3fffffffu, 0x1fffffffu))
fn test_lbvh_search_largest_tree_backward_node() -> vec3u {
    return search_identity(0x3fffffffu);
}

@expects(vec3u(0x7ffffffeu, 0x7fffffffu, 0x7ffffffeu))
fn test_lbvh_search_largest_tree_last_node() -> vec3u {
    return search_identity(0x7ffffffeu);
}
