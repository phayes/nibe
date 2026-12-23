//! Search the trees compared by the BVH layout benchmark. Every search stops
//! after `step_limit` node visits, and reports `failed` if it was cut short.
//!
//! Flags: `w2`, `w4` and `w8` set the children per wide node. `sorted` means
//! `triangles` is stored in leaf order. Otherwise leaves look up triangle
//! indices in `ids` first.
import nibe_gpu::geom::box::{Box_3d_f32, box_overlaps_3d_f32, box_ray_interval_conservative_3d};
import nibe_gpu::geom::triangle::triangle_ray_intersection;
import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_ray, bvh_ray_step, bvh_ray_accept, bvh_overlap, bvh_overlap_step,
};

struct Params {
    // Leaves in a binary tree, or nodes in a tree searched by skipping.
    count: u32,
    queries: u32,
    // Root of a wide tree.
    root: u32,
    // Range of triangles for one exhaustive pass.
    first: u32,
    end: u32,
}
struct Triangle { a: vec4f, b: vec4f, c: vec4f }
// Rays store origin, t_min, direction and t_max. Boxes store low and high.
struct Query { a: vec3f, a_w: f32, b: vec3f, b_w: f32 }
struct Child { low: vec3f, link: u32, high: vec3f, extra: u32 }
struct SkipNode { low: vec3f, link: u32, high: vec3f, skip: u32 }

@if(w2) const W = 2u;
@if(w4) const W = 4u;
@if(w8) const W = 8u;
const leaf_bit = 0x80000000u;
const no_child = 0xffffffffu;
const none = 0xffffffffu;
const failed = 0xfffffffeu;
const big = 3e38;
const step_limit = 100000u;
const stack_size = 64u;

// Also test the triangle's plane against the box in overlap searches.
override EXACT: bool = false;

@group(0) @binding(0) var<uniform> params: Params;
@group(0) @binding(1) var<storage, read> triangles: array<Triangle>;
@group(0) @binding(2) var<storage, read> ids: array<u32>;
@group(0) @binding(3) var<storage, read> queries: array<Query>;
@group(0) @binding(4) var<storage, read_write> results: array<vec4u>;
@group(0) @binding(5) var<storage, read> nodes: array<BvhNode>;
@group(0) @binding(6) var<storage, read> wide: array<Child>;
@group(0) @binding(7) var<storage, read> skips: array<SkipNode>;

// ---- Rays ----

struct Best { t: f32, id: u32, tests: u32 }

fn try_triangle(best: ptr<function, Best>, tri: Triangle, at: u32, direct: bool, q: Query) {
    (*best).tests++;
    let hit = triangle_ray_intersection(tri.a.xyz, tri.b.xyz, tri.c.xyz, q.a, q.b, q.a_w, (*best).t);
    if !hit.hit { return; }
    var id = at;
    if !direct { id = ids[at]; }
    if hit.t < (*best).t || id < (*best).id {
        (*best).t = hit.t;
        (*best).id = id;
    }
}

fn ray_leaf(best: ptr<function, Best>, link: u32, q: Query) {
    let first = link & 0x0fffffffu;
    let count = ((link >> 28u) & 7u) + 1u;
    for (var j = 0u; j < count; j++) {
        let at = first + j;
        @if(sorted) { try_triangle(best, triangles[at], at, false, q); }
        @if(!sorted) { let id = ids[at]; try_triangle(best, triangles[id], id, true, q); }
    }
}

fn ray_result(best: Best, steps: u32, complete: bool) -> vec4u {
    return vec4u(select(failed, best.id, complete), select(bitcast<u32>(best.t), 0u, best.id == none), steps, best.tests);
}

// Nibe's binary tree with one triangle index per leaf.
@compute @workgroup_size(64)
fn ray_binary(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var search = bvh_ray(bvh_view(0u, params.count), q.a, q.b, q.a_w, q.b_w);
    var steps = 0u;
    for (; steps < step_limit && !search.cursor.done; steps++) {
        if !bvh_ray_step(&search, nodes[search.cursor.index]) { continue; }
        try_triangle(&best, triangles[search.id], search.id, true, q);
        search.t_max = best.t;
    }
    results[i.x] = ray_result(best, steps, search.cursor.done);
}

// The same tree and search with a run of triangles per leaf.
@compute @workgroup_size(64)
fn ray_binary_runs(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var search = bvh_ray(bvh_view(0u, params.count), q.a, q.b, q.a_w, q.b_w);
    var steps = 0u;
    for (; steps < step_limit && !search.cursor.done; steps++) {
        if !bvh_ray_step(&search, nodes[search.cursor.index]) { continue; }
        ray_leaf(&best, search.id, q);
        search.t_max = best.t;
    }
    results[i.x] = ray_result(best, steps, search.cursor.done);
}

// Climb wide nodes by parent link. Visit children by distance, then position.
@compute @workgroup_size(64)
fn ray_wide(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var node = params.root;
    var came = none;
    var done = false;
    var steps = 0u;
    for (; steps < step_limit && !done; steps++) {
        var near: array<f32, W>;
        var links: array<u32, W>;
        var parent = 0u;
        var slot = 0u;
        for (var k = 0u; k < W; k++) {
            let c = wide[node * W + k];
            let span = box_ray_interval_conservative_3d(Box_3d_f32(c.low, c.high), q.a, q.b, q.a_w, q.b_w);
            near[k] = select(big, span.x, span.x <= span.y);
            links[k] = c.link;
            if k == 0u { parent = c.extra; }
            if k == 1u { slot = c.extra; }
        }
        // Resume after the child we climbed out of.
        var last_t = -big;
        var last = -1i;
        if came != none { last_t = near[came]; last = i32(came); }
        var descend = false;
        for (var round = 0u; round < W; round++) {
            var pick = none;
            var pick_t = big;
            for (var k = 0u; k < W; k++) {
                let t = near[k];
                if t <= best.t && t < pick_t && (t > last_t || (t == last_t && i32(k) > last)) {
                    pick = k;
                    pick_t = t;
                }
            }
            if pick == none { break; }
            last = i32(pick);
            last_t = pick_t;
            let link = links[pick];
            if (link & leaf_bit) != 0u { ray_leaf(&best, link, q); continue; }
            node = link;
            came = none;
            descend = true;
            break;
        }
        if descend { continue; }
        done = node == params.root;
        came = slot;
        node = parent;
    }
    results[i.x] = ray_result(best, steps, done);
}

// Keep unvisited children on a stack instead of climbing.
@compute @workgroup_size(64)
fn ray_stack(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var stack: array<u32, stack_size>;
    var stack_t: array<f32, stack_size>;
    var top = 0u;
    var overflow = false;
    var done = false;
    var link = params.root;
    var steps = 0u;
    for (var pops = 0u; pops < step_limit && !done; pops++) {
        var next = none;
        var next_t = big;
        if (link & leaf_bit) != 0u {
            ray_leaf(&best, link, q);
        } else {
            steps++;
            var near: array<f32, W>;
            var links: array<u32, W>;
            var hits = 0u;
            for (var k = 0u; k < W; k++) {
                let c = wide[link * W + k];
                let span = box_ray_interval_conservative_3d(Box_3d_f32(c.low, c.high), q.a, q.b, q.a_w, best.t);
                let hit = span.x <= span.y;
                near[k] = select(-1.0, span.x, hit);
                links[k] = c.link;
                hits += u32(hit);
            }
            // Push from far to near and keep the nearest in hand.
            for (var h = 0u; h < hits; h++) {
                var pick = 0u;
                for (var k = 1u; k < W; k++) {
                    if near[k] > near[pick] { pick = k; }
                }
                if h + 1u == hits {
                    next = links[pick];
                    next_t = near[pick];
                } else if top < stack_size {
                    stack[top] = links[pick];
                    stack_t[top] = near[pick];
                    top++;
                } else {
                    overflow = true;
                }
                near[pick] = -1.0;
            }
        }
        // At most one extra round per stored child.
        for (var p = 0u; p < stack_size && next == none && top > 0u; p++) {
            top--;
            if stack_t[top] <= best.t { next = stack[top]; }
        }
        done = next == none;
        link = next;
    }
    results[i.x] = ray_result(best, steps, done && !overflow);
}

// One box per node in depth-first order. Skip the subtree on a miss.
@compute @workgroup_size(64)
fn ray_skip(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var at = 0u;
    var steps = 0u;
    for (; steps < step_limit * 4u && at < params.count; steps++) {
        let n = skips[at];
        let span = box_ray_interval_conservative_3d(Box_3d_f32(n.low, n.high), q.a, q.b, q.a_w, best.t);
        if span.x > span.y { at = n.skip; continue; }
        if (n.link & leaf_bit) != 0u { ray_leaf(&best, n.link, q); }
        at++;
    }
    results[i.x] = ray_result(best, steps, at >= params.count);
}

// Carry the best hit between passes in the first two result words.
@compute @workgroup_size(64)
fn ray_all(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    if params.first > 0u && results[i.x].x != none {
        best = Best(bitcast<f32>(results[i.x].y), results[i.x].x, 0u);
    }
    for (var j = params.first; j < params.end; j++) {
        try_triangle(&best, triangles[j], j, true, q);
    }
    results[i.x] = ray_result(best, 0u, true);
}

// ---- Box overlaps ----

struct Found { count: u32, sum: u32, tests: u32 }

fn scramble(id: u32) -> u32 {
    let x = (id ^ (id >> 15u)) * 0x2c1b3c6du;
    return (x ^ (x >> 12u)) * 0x297a2d39u;
}

fn plane_overlaps(tri: Triangle, q: Query) -> bool {
    let n = cross(tri.b.xyz - tri.a.xyz, tri.c.xyz - tri.a.xyz);
    let centre = 0.5 * (q.a + q.b);
    let half = 0.5 * (q.b - q.a);
    return abs(dot(n, centre - tri.a.xyz)) <= dot(abs(n), half);
}

fn add(found: ptr<function, Found>, id: u32) {
    (*found).count++;
    (*found).sum += scramble(id);
}

fn try_overlap(found: ptr<function, Found>, tri: Triangle, at: u32, direct: bool, q: Query) {
    (*found).tests++;
    let bounds = Box_3d_f32(min(min(tri.a.xyz, tri.b.xyz), tri.c.xyz), max(max(tri.a.xyz, tri.b.xyz), tri.c.xyz));
    if !box_overlaps_3d_f32(bounds, Box_3d_f32(q.a, q.b)) { return; }
    if EXACT && !plane_overlaps(tri, q) { return; }
    var id = at;
    if !direct { id = ids[at]; }
    add(found, id);
}

// The leaf's box overlaps. For one triangle that box is the triangle's own.
fn overlap_leaf(found: ptr<function, Found>, link: u32, q: Query) {
    let first = link & 0x0fffffffu;
    let count = ((link >> 28u) & 7u) + 1u;
    if count == 1u && !EXACT {
        add(found, ids[first]);
        return;
    }
    for (var j = 0u; j < count; j++) {
        let at = first + j;
        @if(sorted) { try_overlap(found, triangles[at], at, false, q); }
        @if(!sorted) { let id = ids[at]; try_overlap(found, triangles[id], id, true, q); }
    }
}

fn overlap_result(found: Found, steps: u32, complete: bool) -> vec4u {
    return vec4u(select(failed, found.count, complete), found.sum, steps, found.tests);
}

@compute @workgroup_size(64)
fn overlap_binary(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var found = Found();
    var search = bvh_overlap(bvh_view(0u, params.count), Box_3d_f32(q.a, q.b));
    var steps = 0u;
    for (; steps < step_limit && !search.cursor.done; steps++) {
        if !bvh_overlap_step(&search, nodes[search.cursor.index]) { continue; }
        if EXACT { try_overlap(&found, triangles[search.id], search.id, true, q); }
        else { add(&found, search.id); }
    }
    results[i.x] = overlap_result(found, steps, search.cursor.done);
}

@compute @workgroup_size(64)
fn overlap_binary_runs(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var found = Found();
    var search = bvh_overlap(bvh_view(0u, params.count), Box_3d_f32(q.a, q.b));
    var steps = 0u;
    for (; steps < step_limit && !search.cursor.done; steps++) {
        if !bvh_overlap_step(&search, nodes[search.cursor.index]) { continue; }
        overlap_leaf(&found, search.id, q);
    }
    results[i.x] = overlap_result(found, steps, search.cursor.done);
}

@compute @workgroup_size(64)
fn overlap_wide(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var node = params.root;
    var next = 0u;
    var done = false;
    var steps = 0u;
    for (; steps < step_limit && !done; steps++) {
        let base = node * W;
        let parent = wide[base].extra;
        let slot = wide[base + 1u].extra;
        var descend = false;
        for (var k = next; k < W; k++) {
            let c = wide[base + k];
            if !box_overlaps_3d_f32(Box_3d_f32(c.low, c.high), region) { continue; }
            if (c.link & leaf_bit) != 0u { overlap_leaf(&found, c.link, q); continue; }
            node = c.link;
            descend = true;
            break;
        }
        if descend { next = 0u; continue; }
        done = node == params.root;
        next = slot + 1u;
        node = parent;
    }
    results[i.x] = overlap_result(found, steps, done);
}

@compute @workgroup_size(64)
fn overlap_stack(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var stack: array<u32, stack_size>;
    stack[0] = params.root;
    var top = 1u;
    var overflow = false;
    var steps = 0u;
    for (; steps < step_limit && top > 0u; steps++) {
        top--;
        let node = stack[top];
        for (var k = 0u; k < W; k++) {
            let c = wide[node * W + k];
            if !box_overlaps_3d_f32(Box_3d_f32(c.low, c.high), region) { continue; }
            if (c.link & leaf_bit) != 0u { overlap_leaf(&found, c.link, q); continue; }
            if top == stack_size { overflow = true; continue; }
            stack[top] = c.link;
            top++;
        }
    }
    results[i.x] = overlap_result(found, steps, top == 0u && !overflow);
}

@compute @workgroup_size(64)
fn overlap_skip(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var at = 0u;
    var steps = 0u;
    for (; steps < step_limit * 4u && at < params.count; steps++) {
        let n = skips[at];
        if !box_overlaps_3d_f32(Box_3d_f32(n.low, n.high), region) { at = n.skip; continue; }
        if (n.link & leaf_bit) != 0u { overlap_leaf(&found, n.link, q); }
        at++;
    }
    results[i.x] = overlap_result(found, steps, at >= params.count);
}

@compute @workgroup_size(64)
fn overlap_all(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var found = Found();
    if params.first > 0u { found = Found(results[i.x].x, results[i.x].y, 0u); }
    for (var j = params.first; j < params.end; j++) {
        try_overlap(&found, triangles[j], j, true, q);
    }
    results[i.x] = overlap_result(found, 0u, true);
}

// ---- Searches written for one width ----

fn child_near(c: Child, q: Query, t_max: f32) -> f32 {
    let span = box_ray_interval_conservative_3d(Box_3d_f32(c.low, c.high), q.a, q.b, q.a_w, t_max);
    return select(big, span.x, span.x <= span.y);
}

// `ray_wide` for four children, using vectors in place of local arrays.
@if(w4) @compute @workgroup_size(64)
fn ray_climb4(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var node = params.root;
    var came = none;
    var done = false;
    var steps = 0u;
    for (; steps < step_limit && !done; steps++) {
        let a = wide[node * 4u];
        let b = wide[node * 4u + 1u];
        let c = wide[node * 4u + 2u];
        let d = wide[node * 4u + 3u];
        let near = vec4f(child_near(a, q, q.b_w), child_near(b, q, q.b_w),
            child_near(c, q, q.b_w), child_near(d, q, q.b_w));
        let links = vec4u(a.link, b.link, c.link, d.link);
        let at = vec4i(0i, 1i, 2i, 3i);
        var last_t = -big;
        var last = -1i;
        if came != none { last_t = near[came]; last = i32(came); }
        var descend = false;
        for (var round = 0u; round < 4u; round++) {
            let after = (near > vec4f(last_t)) | ((near == vec4f(last_t)) & (at > vec4i(last)));
            let open = select(vec4f(big), near, after & (near <= vec4f(best.t)));
            let t = min(min(open.x, open.y), min(open.z, open.w));
            if t == big { break; }
            last = select(select(select(3i, 2i, open.z == t), 1i, open.y == t), 0i, open.x == t);
            last_t = t;
            let link = links[last];
            if (link & leaf_bit) != 0u { ray_leaf(&best, link, q); continue; }
            node = link;
            came = none;
            descend = true;
            break;
        }
        if descend { continue; }
        done = node == params.root;
        came = b.extra;
        node = a.extra;
    }
    results[i.x] = ray_result(best, steps, done);
}

// `ray_stack` for four children, sorting them with five exchanges.
@if(w4) @compute @workgroup_size(64)
fn ray_stack4(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var stack: array<vec2u, stack_size>;
    var top = 0u;
    var overflow = false;
    var link = params.root;
    var done = false;
    var steps = 0u;
    for (var pops = 0u; pops < step_limit && !done; pops++) {
        var next = none;
        if (link & leaf_bit) != 0u {
            ray_leaf(&best, link, q);
        } else {
            steps++;
            let a = wide[link * 4u];
            let b = wide[link * 4u + 1u];
            let c = wide[link * 4u + 2u];
            let d = wide[link * 4u + 3u];
            var n = vec4f(child_near(a, q, best.t), child_near(b, q, best.t),
                child_near(c, q, best.t), child_near(d, q, best.t));
            var l = vec4u(a.link, b.link, c.link, d.link);
            // Nearest first, misses last.
            if n.y < n.x { n = n.yxzw; l = l.yxzw; }
            if n.w < n.z { n = n.xywz; l = l.xywz; }
            if n.z < n.x { n = n.zyxw; l = l.zyxw; }
            if n.w < n.y { n = n.xwzy; l = l.xwzy; }
            if n.z < n.y { n = n.xzyw; l = l.xzyw; }
            if top + 3u > stack_size {
                overflow = true;
                top = 0u;
            }
            if n.w < big { stack[top] = vec2u(l.w, bitcast<u32>(n.w)); top++; }
            if n.z < big { stack[top] = vec2u(l.z, bitcast<u32>(n.z)); top++; }
            if n.y < big { stack[top] = vec2u(l.y, bitcast<u32>(n.y)); top++; }
            if n.x < big { next = l.x; }
        }
        for (var p = 0u; p < stack_size && next == none && top > 0u; p++) {
            top--;
            let entry = stack[top];
            if bitcast<f32>(entry.y) <= best.t { next = entry.x; }
        }
        done = next == none;
        link = next;
    }
    results[i.x] = ray_result(best, steps, done && !overflow);
}

// Nibe's node layout with a stack in place of parent links.
@compute @workgroup_size(64)
fn ray_binary_stack(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    var best = Best(q.b_w, none, 0u);
    var stack: array<vec2u, stack_size>;
    var top = 0u;
    var overflow = false;
    var link = 0u;
    var done = false;
    var steps = 0u;
    for (var pops = 0u; pops < step_limit && !done; pops++) {
        var next = none;
        if (link & leaf_bit) != 0u {
            ray_leaf(&best, link, q);
        } else {
            steps++;
            let n = nodes[link];
            let a = child_near(Child(n.left_low, 0u, n.left_high, 0u), q, best.t);
            let b = child_near(Child(n.right_low, 0u, n.right_high, 0u), q, best.t);
            let left = n.left | select(0u, leaf_bit, (n.flags & 1u) != 0u);
            let right = n.right | select(0u, leaf_bit, (n.flags & 2u) != 0u);
            let swap = b < a;
            if min(a, b) < big { next = select(left, right, swap); }
            if max(a, b) < big {
                if top == stack_size {
                    overflow = true;
                    top = 0u;
                }
                stack[top] = vec2u(select(right, left, swap), bitcast<u32>(max(a, b)));
                top++;
            }
        }
        for (var p = 0u; p < stack_size && next == none && top > 0u; p++) {
            top--;
            let entry = stack[top];
            if bitcast<f32>(entry.y) <= best.t { next = entry.x; }
        }
        done = next == none;
        link = next;
    }
    results[i.x] = ray_result(best, steps, done && !overflow);
}

@compute @workgroup_size(64)
fn overlap_binary_stack(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var stack: array<u32, stack_size>;
    var top = 1u;
    var overflow = false;
    var steps = 0u;
    for (; steps < step_limit && top > 0u; steps++) {
        top--;
        let n = nodes[stack[top]];
        let left = box_overlaps_3d_f32(Box_3d_f32(n.left_low, n.left_high), region);
        let right = box_overlaps_3d_f32(Box_3d_f32(n.right_low, n.right_high), region);
        if left && (n.flags & 1u) != 0u { overlap_leaf(&found, n.left, q); }
        if right && (n.flags & 2u) != 0u { overlap_leaf(&found, n.right, q); }
        if top + 2u > stack_size {
            overflow = true;
            top = 0u;
        }
        if right && (n.flags & 2u) == 0u { stack[top] = n.right; top++; }
        if left && (n.flags & 1u) == 0u { stack[top] = n.left; top++; }
    }
    results[i.x] = overlap_result(found, steps, top == 0u && !overflow);
}

// `overlap_wide` for four children, testing all four boxes together.
@if(w4) @compute @workgroup_size(64)
fn overlap_climb4(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var node = params.root;
    var next = 0u;
    var done = false;
    var steps = 0u;
    for (; steps < step_limit && !done; steps++) {
        let a = wide[node * 4u];
        let b = wide[node * 4u + 1u];
        let c = wide[node * 4u + 2u];
        let d = wide[node * 4u + 3u];
        let links = vec4u(a.link, b.link, c.link, d.link);
        let hit = vec4<bool>(
            next < 1u && box_overlaps_3d_f32(Box_3d_f32(a.low, a.high), region),
            next < 2u && box_overlaps_3d_f32(Box_3d_f32(b.low, b.high), region),
            next < 3u && box_overlaps_3d_f32(Box_3d_f32(c.low, c.high), region),
            next < 4u && box_overlaps_3d_f32(Box_3d_f32(d.low, d.high), region),
        );
        var descend = false;
        for (var k = next; k < 4u; k++) {
            if !hit[k] { continue; }
            let link = links[k];
            if (link & leaf_bit) != 0u { overlap_leaf(&found, link, q); continue; }
            node = link;
            descend = true;
            break;
        }
        if descend { next = 0u; continue; }
        done = node == params.root;
        next = b.extra + 1u;
        node = a.extra;
    }
    results[i.x] = overlap_result(found, steps, done);
}

@if(w4) @compute @workgroup_size(64)
fn overlap_stack4(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let q = queries[i.x];
    let region = Box_3d_f32(q.a, q.b);
    var found = Found();
    var stack: array<u32, stack_size>;
    stack[0] = params.root;
    var top = 1u;
    var overflow = false;
    var steps = 0u;
    for (; steps < step_limit && top > 0u; steps++) {
        top--;
        let node = stack[top];
        for (var k = 0u; k < 4u; k++) {
            let c = wide[node * 4u + k];
            if !box_overlaps_3d_f32(Box_3d_f32(c.low, c.high), region) { continue; }
            if (c.link & leaf_bit) != 0u { overlap_leaf(&found, c.link, q); continue; }
            if top == stack_size { overflow = true; continue; }
            stack[top] = c.link;
            top++;
        }
    }
    results[i.x] = overlap_result(found, steps, top == 0u && !overflow);
}
