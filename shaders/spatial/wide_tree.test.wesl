// Generated from src/shaders/spatial/wide_tree.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::wide_tree::{wide_tree_children, wide_tree_level, wide_tree_plan};

fn plan_is(n: u32, nodes: u32, levels: u32) -> bool {
    let plan = wide_tree_plan(n);
    return plan.node_count == nodes && plan.level_count == levels;
}

fn level_is(n: u32, level: u32, expected: vec4u) -> bool {
    let row = wide_tree_level(n, level);
    return all(vec4u(row.first, row.count, row.inputs.first, row.inputs.count) == expected);
}

fn children_are(n: u32, level: u32, i: u32, first: u32, count: u32) -> bool {
    let children = wide_tree_children(wide_tree_level(n, level), i);
    return children.first == first && children.count == count;
}

@expects(true)
fn test_no_reduction() -> bool {
    return plan_is(0u, 0u, 0u) && plan_is(1u, 0u, 0u) && level_is(0u, 0u, vec4u(0u))
        && level_is(1u, 0u, vec4u(0u)) && children_are(0u, 0u, 0u, 0u, 0u)
        && children_are(1u, 0u, 0u, 0u, 0u) && plan_is(2u, 1u, 1u)
        && children_are(2u, 0u, 0u, 0u, 2u);
}

@expects(true)
fn test_powers_of_eight() -> bool {
    // A full tree has seven more leaves per internal node. Adding
    // one leaf adds one node per old level and a new two-child root.
    for(var h = 1u; h <= 10u; h++) {
        let n = 1u << (3u * h);
        let full = (n - 1u) / 7u;
        if !plan_is(n - 1u, full, h) || !plan_is(n, full, h)
            || !plan_is(n + 1u, full + h + 1u, h + 1u) || !level_is(n, h, vec4u(0u))
            || !level_is(n + 1u, h, vec4u(full + h, 1u, full + h - 2u, 2u))
            || !children_are(n - 1u, 0u, (n >> 3u) - 1u, n - 8u, 7u)
            || !children_are(n, 0u, (n >> 3u) - 1u, n - 8u, 8u)
            || !children_are(n + 1u, 0u, n >> 3u, n, 1u) {
            return false;
        }
    }
    return true;
}

@expects(true)
fn test_maximum_item_count() -> bool {
    let n = 0xffffffffu;
    return plan_is(n, 613566757u, 11u) && level_is(n, 0u, vec4u(0u, 536870912u, 0u, n))
        && children_are(n, 0u, 536870911u, 4294967288u, 7u)
        && children_are(n, 0u, 536870912u, 0u, 0u) && children_are(n, 0u, n, 0u, 0u)
        && level_is(n, 10u, vec4u(613566756u, 1u, 613566752u, 4u))
        && children_are(n, 10u, 0u, 613566752u, 4u) && level_is(n, 11u, vec4u(0u))
        && level_is(n, n, vec4u(0u));
}

@expects(true)
fn test_ordered_partition() -> bool {
    // 515 items give 65, 9, 2 and 1 nodes. Walk every child in order.
    let starts = array(0u, 0u, 65u, 74u, 76u);
    let sizes = array(515u, 65u, 9u, 2u, 1u);
    for(var l = 0u; l < 4u; l++) {
        if !level_is(515u, l, vec4u(starts[l + 1u], sizes[l + 1u], starts[l], sizes[l])) {
            return false;
        }
        var cursor = starts[l];
        for(var i = 0u; i < sizes[l + 1u]; i++) {
            let children = wide_tree_children(wide_tree_level(515u, l), i);
            if children.first != cursor || children.count == 0u || children.count > 8u
                || (i + 1u < sizes[l + 1u] && children.count != 8u) {
                return false;
            }
            cursor += children.count;
        }
        if cursor != starts[l] + sizes[l] || !children_are(515u, l, sizes[l + 1u], 0u, 0u) {
            return false;
        }
    }
    return plan_is(515u, 77u, 4u);
}

@expects(true)
fn test_summary_layout() -> bool {
    return plan_is(83u, 14u, 3u) && level_is(83u, 0u, vec4u(0u, 11u, 0u, 83u))
        && level_is(83u, 1u, vec4u(11u, 2u, 0u, 11u)) && level_is(83u, 2u, vec4u(13u, 1u, 11u, 2u))
        && children_are(83u, 2u, 0u, 11u, 2u) && level_is(83u, 3u, vec4u(0u));
}

// Caller-defined summaries hold first value, last value, length and sum.
// Items are the odd numbers starting at one.
@group(1) @binding(0)
var<storage, read_write> nodes: array<vec4u>;

fn reduce_node(l: u32, i: u32) {
    let row = wide_tree_level(83u, l);
    let children = wide_tree_children(row, i);
    if children.count == 0u {
        return;
    }
    var summary = vec4u(0u);
    for(var j = 0u; j < children.count; j++) {
        let k = children.first + j;
        let value = 2u * k + 1u;
        var child = vec4u(value, value, 1u, value);
        if l > 0u {
            child = nodes[1u + k];
        }
        if j == 0u {
            summary.x = child.x;
        }
        summary.y = child.y;
        summary.z += child.z;
        summary.w += child.w;
    }
    nodes[1u + row.first + i] = summary;
}

fn reduce_level_0(@builtin(global_invocation_id) id: vec3u) {
    reduce_node(0u, id.x);
}

fn reduce_level_1(@builtin(global_invocation_id) id: vec3u) {
    reduce_node(1u, id.x);
}

fn reduce_level_2(@builtin(global_invocation_id) id: vec3u) {
    reduce_node(2u, id.x);
}

@buffer(nodes, 64u, 0xdeadbeefu)
@expects(
    array<u32, 64>(
        0xdeadbeefu,
        0xdeadbeefu,
        0xdeadbeefu,
        0xdeadbeefu,
        1u,
        15u,
        8u,
        64u,
        17u,
        31u,
        8u,
        192u,
        33u,
        47u,
        8u,
        320u,
        49u,
        63u,
        8u,
        448u,
        65u,
        79u,
        8u,
        576u,
        81u,
        95u,
        8u,
        704u,
        97u,
        111u,
        8u,
        832u,
        113u,
        127u,
        8u,
        960u,
        129u,
        143u,
        8u,
        1088u,
        145u,
        159u,
        8u,
        1216u,
        161u,
        165u,
        3u,
        489u,
        1u,
        127u,
        64u,
        4096u,
        129u,
        165u,
        19u,
        2793u,
        1u,
        165u,
        83u,
        6889u,
        0xdeadbeefu,
        0xdeadbeefu,
        0xdeadbeefu,
        0xdeadbeefu,
    ),
)
@setup(reduce_level_0, 12, 1, 1)
@setup(reduce_level_1, 3, 1, 1)
@setup(reduce_level_2, 2, 1, 1)
fn test_parallel_summaries_and_guards(lane: u32) -> array<u32, 64> {
    var result: array<u32, 64>;
    for(var i = 0u; i < 64u; i++) {
        result[i] = nodes[i >> 2u][i & 3u];
    }
    return result;
}

// Each pair stores a polynomial hash and base^length modulo 2^32.
// Concatenating two runs shifts the left hash by the right run's length.
@group(1) @binding(1)
var<storage, read_write> hashes: array<vec2u>;

fn hash_node(level: u32, i: u32) {
    let row = wide_tree_level(515u, level);
    let children = wide_tree_children(row, i);
    if children.count == 0u {
        return;
    }
    var run = vec2u(0u, 1u);
    for(var j = 0u; j < children.count; j++) {
        let k = children.first + j;
        var child = vec2u(k + 1u, 16777619u);
        if level > 0u {
            child = hashes[k];
        }
        run = vec2u(run.x * child.y + child.x, run.y * child.y);
    }
    hashes[row.first + i] = run;
}

fn hash_level_0(@builtin(global_invocation_id) id: vec3u) {
    hash_node(0u, id.x);
}

fn hash_level_1(@builtin(global_invocation_id) id: vec3u) {
    hash_node(1u, id.x);
}

fn hash_level_2(@builtin(global_invocation_id) id: vec3u) {
    hash_node(2u, id.x);
}

fn hash_level_3(@builtin(global_invocation_id) id: vec3u) {
    hash_node(3u, id.x);
}

// Independent serial fold of 1 through 515 with h = h * 16777619 + item
// starting at zero, and 16777619^515, both reduced modulo 2^32.
@buffer(hashes, 154u, 0xdeadbeefu)
@expects(vec2u(2186761874u, 4232629067u))
@setup(hash_level_0, 65, 1, 1)
@setup(hash_level_1, 9, 1, 1)
@setup(hash_level_2, 2, 1, 1)
@setup(hash_level_3, 1, 1, 1)
fn test_ordered_hash(lane: u32) -> vec2u {
    return hashes[76];
}
