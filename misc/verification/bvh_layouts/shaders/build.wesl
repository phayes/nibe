//! Build the trees compared by the BVH layout benchmark. The `w2`, `w4` and
//! `w8` flags set the number of children in a wide node.
import nibe_gpu::geom::box::Box_3d_f32;
import nibe_gpu::spatial::bvh::{BvhNode, bvh_view};
import nibe_gpu::spatial::bvh_build::{BvhItem, BvhBranch, bvh_item, bvh_build_plan, bvh_refit};

struct Params {
    scene_low: vec3f,
    // Triangles in the mesh.
    triangles: u32,
    scene_high: vec3f,
    // Triangles in each leaf.
    group: u32,
    // Leaves, or nodes to write in a wide level.
    count: u32,
    // Refit level, or 0 for the lowest wide level.
    level: u32,
    // First node to write, first input node and number of inputs.
    first: u32,
    input_first: u32,
    inputs: u32,
    // First node of the next level up.
    parent_first: u32,
}
struct Triangle { a: vec4f, b: vec4f, c: vec4f }
// One child of a wide node. `extra` holds the parent index in child 0 and
// this node's position in its parent in child 1.
struct Child { low: vec3f, link: u32, high: vec3f, extra: u32 }

@if(w2) const W = 2u;
@if(w4) const W = 4u;
@if(w8) const W = 8u;
const leaf_bit = 0x80000000u;
const no_child = 0xffffffffu;
const big = 3e38;

@group(0) @binding(0) var<uniform> params: Params;
@group(0) @binding(1) var<storage, read> triangles: array<Triangle>;
@group(0) @binding(2) var<storage, read_write> output_items: array<BvhItem>;
@group(0) @binding(3) var<storage, read_write> output_keys: array<u32>;
@group(0) @binding(4) var<storage, read> order: array<u32>;
@group(0) @binding(5) var<storage, read> items: array<BvhItem>;
@group(0) @binding(6) var<storage, read_write> output_plan: array<BvhBranch>;
@group(0) @binding(7) var<storage, read> plan: array<BvhBranch>;
@group(0) @binding(8) var<storage, read_write> output_nodes: array<BvhNode>;
@group(0) @binding(9) var<storage, read_write> output_wide: array<Child>;

// One item per triangle in its original order.
@compute @workgroup_size(64)
fn boxes(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.triangles { return; }
    let t = triangles[i.x];
    let bounds = Box_3d_f32(min(min(t.a.xyz, t.b.xyz), t.c.xyz), max(max(t.a.xyz, t.b.xyz), t.c.xyz));
    let item = bvh_item(bounds, i.x, Box_3d_f32(params.scene_low, params.scene_high));
    output_items[i.x] = item;
    output_keys[i.x] = item.key;
}

// One item per run of `group` sorted triangles. The ID is the first sorted
// position with the run length minus one in bits 28 to 30. With one triangle
// per leaf, the ID is the triangle's own index.
fn grouped(i: u32) -> BvhItem {
    let first = i * params.group;
    let count = min(params.group, params.triangles - first);
    var result = items[order[first]];
    if params.group == 1u { return result; }
    for (var j = 1u; j < count; j++) {
        let item = items[order[first + j]];
        result.low = min(result.low, item.low);
        result.high = max(result.high, item.high);
    }
    result.id = first | ((count - 1u) << 28u);
    return result;
}

@compute @workgroup_size(64)
fn arrange(@builtin(global_invocation_id) i: vec3u) {
    if i.x < params.count { output_items[i.x] = grouped(i.x); }
}

@compute @workgroup_size(64)
fn link(@builtin(global_invocation_id) i: vec3u) {
    bvh_build_plan(bvh_view(0u, params.count), i.x, 0u, &items, &output_plan);
}

@compute @workgroup_size(64)
fn fit(@builtin(global_invocation_id) i: vec3u) {
    bvh_refit(bvh_view(0u, params.count), i.x, params.level, 0u, &items, &plan, &output_nodes);
}

// Each node of a wide level encloses `W` consecutive inputs.
@compute @workgroup_size(64)
fn wide_level(@builtin(global_invocation_id) id: vec3u) {
    let i = id.x;
    if i >= params.count { return; }
    for (var k = 0u; k < W; k++) {
        let j = i * W + k;
        var child = Child(vec3f(big), no_child, vec3f(-big), 0u);
        if j < params.inputs {
            if params.level == 0u {
                let item = grouped(j);
                let first = j * params.group;
                let count = min(params.group, params.triangles - first);
                child = Child(item.low, leaf_bit | ((count - 1u) << 28u) | first, item.high, 0u);
            } else {
                let source = params.input_first + j;
                child.link = source;
                for (var m = 0u; m < W; m++) {
                    let below = output_wide[source * W + m];
                    child.low = min(child.low, below.low);
                    child.high = max(child.high, below.high);
                }
            }
        }
        if k == 0u { child.extra = params.parent_first + i / W; }
        if k == 1u { child.extra = i % W; }
        output_wide[(params.first + i) * W + k] = child;
    }
}

// ---- Merge a binary tree into wide nodes ----

struct Counters { first: u32, end: u32, next: atomic<u32> }

@group(0) @binding(10) var<storage, read> nodes: array<BvhNode>;
// For each wide node: its binary node, its parent and its position there.
@group(0) @binding(11) var<storage, read_write> origins: array<vec4u>;
@group(0) @binding(12) var<storage, read_write> counters: Counters;
@group(0) @binding(13) var<storage, read_write> dispatch: array<u32, 3>;

@compute @workgroup_size(1)
fn merge_begin() {
    origins[0] = vec4u(0u);
    counters.first = 0u;
    counters.end = 1u;
    atomicStore(&counters.next, 1u);
    dispatch = array<u32, 3>(1u, 1u, 1u);
}

// Move on to the wide nodes added by the last pass.
@compute @workgroup_size(1)
fn merge_advance() {
    let end = counters.end;
    let next = atomicLoad(&counters.next);
    counters.first = end;
    counters.end = next;
    dispatch = array<u32, 3>((next - end + 63u) / 64u, 1u, 1u);
}

fn half(node: BvhNode, right: bool) -> Child {
    if right {
        return Child(node.right_low, node.right | select(0u, leaf_bit, (node.flags & 2u) != 0u), node.right_high, 0u);
    }
    return Child(node.left_low, node.left | select(0u, leaf_bit, (node.flags & 1u) != 0u), node.left_high, 0u);
}

// Start with two children, then open the largest until the node is full.
@compute @workgroup_size(64)
fn merge(@builtin(global_invocation_id) id: vec3u) {
    let at = counters.first + id.x;
    if at >= counters.end { return; }
    let origin = origins[at];
    var kids: array<Child, W>;
    kids[0] = half(nodes[origin.x], false);
    kids[1] = half(nodes[origin.x], true);
    var count = 2u;
    for (; count < W; count++) {
        var pick = no_child;
        var largest = -1.0;
        for (var k = 0u; k < count; k++) {
            let size = kids[k].high - kids[k].low;
            let area = dot(size, size.yzx);
            if (kids[k].link & leaf_bit) == 0u && area >= largest { pick = k; largest = area; }
        }
        if pick == no_child { break; }
        let node = nodes[kids[pick].link];
        for (var k = count; k > pick + 1u; k--) { kids[k] = kids[k - 1u]; }
        kids[pick] = half(node, false);
        kids[pick + 1u] = half(node, true);
    }
    for (var k = 0u; k < W; k++) {
        var child = Child(vec3f(big), no_child, vec3f(-big), 0u);
        if k < count {
            child = kids[k];
            if (child.link & leaf_bit) == 0u {
                let to = atomicAdd(&counters.next, 1u);
                origins[to] = vec4u(child.link, at, k, 0u);
                child.link = to;
            }
        }
        if k == 0u { child.extra = origin.y; }
        if k == 1u { child.extra = origin.z; }
        output_wide[at * W + k] = child;
    }
}
