// Generated from src/shaders/spatial/bvh.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::bvh::{
    BvhNode,
    bvh_cursor,
    bvh_nearest,
    bvh_nearest_accept,
    bvh_nearest_step,
    bvh_node_count,
    bvh_overlap,
    bvh_overlap_step,
    bvh_ray,
    bvh_ray_accept,
    bvh_ray_step,
    bvh_step,
    bvh_view
};
import nibe_gpu::geom::box::Box_3d_f32;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Three point objects at x = 6, 2 and 2. Leaf ID 1 also names the
// branch on its right, which must be recognized on ascent.
fn load_node(i: u32) -> BvhNode {
    let near = vec3f(2.0, 0.0, 0.0);
    let far = vec3f(6.0, 0.0, 0.0);
    if i == 7u {
        return BvhNode(far, 1u, far, 1u, near, 0u, near, 1u);
    }
    if i == 8u {
        return BvhNode(near, 0xffffffffu, near, 3u, near, 0u, near, 3u);
    }
    return BvhNode();
}

@expects(vec4u(0u, 1u, 1u, 199u))
fn test_bvh_storage_sizes() -> vec4u {
    return vec4u(bvh_node_count(0u), bvh_node_count(1u), bvh_node_count(2u), bvh_node_count(200u));
}

@expects(true)
fn test_bvh_empty() -> bool {
    let q = bvh_nearest(bvh_view(99u, 0u), vec3f(), 0.0);
    return q.cursor.done && !q.found;
}

@expects(vec2u(1u, 42u))
fn test_bvh_singleton_ignores_unused_right_box() -> vec2u {
    let node = BvhNode(vec3f(), 42u, vec3f(), 0u, vec3f(), 0u, vec3f(), 1u);
    var q = bvh_overlap(bvh_view(0u, 1u), Box_3d_f32(vec3f(), vec3f()));
    var count = 0u;
    var id = 0u;
    for(var i = 0u; i < 4u && !q.cursor.done; i++) {
        if bvh_overlap_step(&q, node) {
            count += 1u;
            id = q.id;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, id);
}

@expects(vec3u(2u, 0xffffffffu, 3u))
fn test_bvh_overlap_touching() -> vec3u {
    var q = bvh_overlap(bvh_view(7u, 3u), Box_3d_f32(vec3f(), vec3f(2.0)));
    var result = vec3u();
    for(var i = 0u; i < 10u && !q.cursor.done; i++) {
        let node = load_node(q.cursor.index);
        if bvh_overlap_step(&q, node) {
            result.x += 1u;
            result.y = result.z;
            result.z = q.id;
        }
    }
    if !q.cursor.done {
        return vec3u();
    }
    return result;
}

@expects(vec4u(3u, 0xffffffffu, 1u, 3u))
fn test_bvh_custom_right_first() -> vec4u {
    var c = bvh_cursor(bvh_view(7u, 3u));
    var result = vec4u();
    for(var i = 0u; i < 10u && !c.done; i++) {
        let node = load_node(c.index);
        if bvh_step(&c, node, true, true, true) {
            result = vec4u(result.yz, c.id, result.w + 1u);
        }
    }
    if !c.done {
        return vec4u();
    }
    return result;
}

@expects(vec3u(2u, 1u, 0u))
fn test_bvh_ray_first_wins_lower_id_tie() -> vec3u {
    let p = vec3f(2.0, 0.0, 0.0);
    let node = BvhNode(p, 0u, p, 4u, p, 0u, p, 3u);

    var q = bvh_ray(bvh_view(0u, 2u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 2.0);
    let value = 2.0;

    var count = 0u;
    var wins = 0u;
    for(var i = 0u; i < 4u && !q.cursor.done; i++) {
        if bvh_ray_step(&q, node) {
            count += 1u;
            if bvh_ray_accept(&q, value) {
                wins += 1u;
            }
        }
    }
    return vec3u(count, wins, q.best_id);
}

@expects(vec3u(2u, 1u, 0u))
fn test_bvh_nearest_first_wins_lower_id_tie() -> vec3u {
    let p = vec3f(2.0, 0.0, 0.0);
    let node = BvhNode(p, 0u, p, 4u, p, 0u, p, 3u);

    var q = bvh_nearest(bvh_view(0u, 2u), vec3f(), 4.0);
    let value = 4.0;

    var count = 0u;
    var wins = 0u;
    for(var i = 0u; i < 4u && !q.cursor.done; i++) {
        if bvh_nearest_step(&q, node) {
            count += 1u;
            if bvh_nearest_accept(&q, value) {
                wins += 1u;
            }
        }
    }
    return vec3u(count, wins, q.best_id);
}

@expects(vec4u(2u, 3u, 2u, 2u))
fn test_bvh_ray_nearer_branch_prunes_far_and_keeps_ties() -> vec4u {
    var q = bvh_ray(bvh_view(7u, 3u), vec3f(), vec3f(1.0, 0.0, 0.0), 2.0, 6.0);
    var count = 0u;
    var wins = 0u;
    for(var i = 0u; i < 10u && !q.cursor.done; i++) {
        let node = load_node(q.cursor.index);
        if bvh_ray_step(&q, node) {
            count += 1u;
            if bvh_ray_accept(&q, 1.0) || bvh_ray_accept(&q, 7.0) {
                return vec4u();
            }
            if bvh_ray_accept(&q, select(2.0, 6.0, q.id == 1u)) {
                wins += 1u;
            }
        }
    }
    if !q.cursor.done || !q.found {
        return vec4u();
    }
    return vec4u(count, q.best_id, u32(q.t_max), wins);
}

@expects(false)
fn test_bvh_ray_parallel_outside() -> bool {
    var q = bvh_ray(bvh_view(7u, 3u), vec3f(0.0, 1.0, 0.0), vec3f(1.0, 0.0, 0.0), 0.0, 10.0);
    let hit = bvh_ray_step(&q, load_node(7u));
    return hit || !q.cursor.done;
}

@expects(true)
fn test_bvh_empty_region_inside_a_leaf() -> bool {
    let node = BvhNode(vec3f(-2.0), 3u, vec3f(2.0), 0u, vec3f(), 0u, vec3f(), 1u);
    let region = Box_3d_f32(vec3f(1.0, 0.0, 0.0), vec3f(0.0));
    var q = bvh_overlap(bvh_view(0u, 1u), region);
    let ready = bvh_overlap_step(&q, node);
    return !ready && q.cursor.done;
}

@expects(true)
fn test_bvh_ray_reversed_by_one_ulp() -> bool {
    let node = BvhNode(vec3f(-2.0), 3u, vec3f(2.0), 0u, vec3f(), 0u, vec3f(), 1u);
    var q = bvh_ray(bvh_view(0u, 1u), vec3f(), vec3f(-1.0), f32_from_bits(0x3f800001u), 1.0);
    let ready = bvh_ray_step(&q, node);
    return !ready && q.cursor.done;
}

// Keep the visit trace as well as both winning IDs. On M1 Max, removing
// the trace produced an incorrect result in this loop (see known issues).
@group(1) @binding(0)
var<storage, read_write> visits: array<u32>;

@buffer(visits, 10u, 0u)
@expects(array<u32, 7>(2u, 0xffffffffu, 3u, 2u, 1u, 3u, 1u))
fn test_bvh_negative_diagonal_ray() -> array<u32, 7> {
    var q = bvh_ray(bvh_view(7u, 3u), vec3f(4.0, 2.0, 2.0), vec3f(-2.0), 0.5, 1.0);
    var count = 0u;
    var wins = 0u;
    var ids = vec2u();
    for(var i = 0u; i < 10u && !q.cursor.done; i++) {
        visits[i] = q.cursor.index;
        let node = load_node(q.cursor.index);
        if bvh_ray_step(&q, node) {
            ids = vec2u(ids.y, q.id);
            count++;
            if bvh_ray_accept(&q, 1.0) {
                wins++;
            }
        }
    }
    // Step three still records index 8, but returns the saved leaf without
    // testing node 8 again.
    if visits[0] != 7u || visits[1] != 8u || visits[2] != 8u || visits[3] != 0u {
        return array<u32, 7>();
    }
    return array<u32, 7>(count, ids.x, ids.y, wins, u32(q.found), q.best_id, u32(q.cursor.done));
}

@expects(vec4<bool>(false, false, true, true))
fn test_bvh_rejects_nan_before_a_valid_candidate() -> vec4<bool> {
    let p = vec3f(2.0, 0.0, 0.0);
    let node = BvhNode(p, 0u, p, 1u, p, 0u, p, 3u);
    var ray = bvh_ray(bvh_view(0u, 2u), vec3f(), vec3f(1.0, 0.0, 0.0), 1.0, 5.0);
    var nearest = bvh_nearest(bvh_view(0u, 2u), vec3f(), 9.0);
    if !bvh_ray_step(&ray, node) || !bvh_nearest_step(&nearest, node) {
        return vec4<bool>(false);
    }
    let nan = f32_from_bits(0x7fc00000u);
    let bad_ray = bvh_ray_accept(&ray, nan);
    let bad_point = bvh_nearest_accept(&nearest, nan);
    if !bvh_ray_step(&ray, node) || !bvh_nearest_step(&nearest, node) {
        return vec4<bool>(false);
    }
    return vec4(bad_ray, bad_point, bvh_ray_accept(&ray, 2.0), bvh_nearest_accept(&nearest, 4.0));
}

@expects(vec3u(2u, 3u, 4u))
fn test_bvh_nearest_squared_and_tied() -> vec3u {
    var q = bvh_nearest(bvh_view(7u, 3u), vec3f(), 36.0);
    var count = 0u;
    for(var i = 0u; i < 10u && !q.cursor.done; i++) {
        let node = load_node(q.cursor.index);
        if bvh_nearest_step(&q, node) {
            count += 1u;
            if bvh_nearest_accept(&q, -1.0) {
                return vec3u();
            }
            _ = bvh_nearest_accept(&q, select(4.0, 36.0, q.id == 1u));
        }
    }
    if !q.cursor.done || !q.found {
        return vec3u();
    }
    return vec3u(count, q.best_id, u32(q.distance_squared));
}

@expects(vec2u(101u, 5050u))
fn test_bvh_unbalanced_tree() -> vec2u {
    var q = bvh_overlap(bvh_view(0u, 101u), Box_3d_f32(vec3f(), vec3f(1.0)));
    var result = vec2u();
    for(var i = 0u; i < 310u && !q.cursor.done; i++) {
        let j = q.cursor.index;
        let parent = max(j, 1u) - 1u;
        let flags = select(2u, 3u, j == 99u);
        let node = BvhNode(vec3f(), j + 1u, vec3f(), j, vec3f(), parent, vec3f(), flags);
        if bvh_overlap_step(&q, node) {
            result += vec2u(1u, q.id);
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return result;
}

// Builds a chain of 100 nodes to exceed the ray query's 32 saved children.
// Object `i` lies at `x = i + 1`. Each node pairs the farthest remaining
// point with the nearer points, alternating sides at each level.
fn load_chain(j: u32) -> BvhNode {
    let far = vec3f(f32(101u - j), 0.0, 0.0);
    let near = vec3f(1.0, 0.0, 0.0);
    let end = vec3f(f32(100u - j), 0.0, 0.0);
    let parent = max(j, 1u) - 1u;
    let last = j == 99u;
    let branch = select(j + 1u, 0u, last);
    if j % 2u == 1u {
        return BvhNode(far, 100u - j, far, branch, near, parent, end, select(1u, 3u, last));
    }
    return BvhNode(near, branch, end, 100u - j, far, parent, far, 2u);
}

@expects(vec2u(101u, 0u))
fn test_bvh_ray_deep_tree_yields_every_object_nearest_first() -> vec2u {
    var q = bvh_ray(bvh_view(0u, 101u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 200.0);
    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 310u && !q.cursor.done; i++) {
        if bvh_ray_step(&q, load_chain(q.cursor.index)) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

// Reject the first 40 candidates. Accepting object 40 at distance 41
// should rule out every remaining object.
@expects(vec3u(41u, 40u, 41u))
fn test_bvh_ray_deep_tree_stops_after_the_nearest_hit() -> vec3u {
    var q = bvh_ray(bvh_view(0u, 101u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 200.0);
    var count = 0u;
    for(var i = 0u; i < 310u && !q.cursor.done; i++) {
        if bvh_ray_step(&q, load_chain(q.cursor.index)) {
            count++;
            let x = f32(q.id + 1u);
            if q.id >= 40u {
                _ = bvh_ray_accept(&q, x);
            }
        }
    }
    if !q.cursor.done || !q.found {
        return vec3u();
    }
    return vec3u(count, q.best_id, u32(q.t_max));
}

@expects(vec2u(101u, 0u))
fn test_bvh_nearest_deep_tree_yields_every_object_nearest_first() -> vec2u {
    var q = bvh_nearest(bvh_view(0u, 101u), vec3f(), 40000.0);
    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 310u && !q.cursor.done; i++) {
        if bvh_nearest_step(&q, load_chain(q.cursor.index)) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

// Reject the first 40 candidates. Accepting object 40 at distance 41
// should rule out every remaining object.
@expects(vec3u(41u, 40u, 41u))
fn test_bvh_nearest_deep_tree_stops_after_the_nearest_hit() -> vec3u {
    var q = bvh_nearest(bvh_view(0u, 101u), vec3f(), 40000.0);
    var count = 0u;
    for(var i = 0u; i < 310u && !q.cursor.done; i++) {
        if bvh_nearest_step(&q, load_chain(q.cursor.index)) {
            count++;
            let x = f32(q.id + 1u);
            if q.id >= 40u {
                _ = bvh_nearest_accept(&q, x * x);
            }
        }
    }
    if !q.cursor.done || !q.found {
        return vec3u();
    }
    return vec3u(count, q.best_id, u32(sqrt(q.distance_squared) + 0.5));
}

// Packs two children into one node. Each vector gives the minimum and
// maximum x coordinates, the node index or object ID, and a leaf flag.
fn join(near: vec4u, far: vec4u, parent: u32, mirrored: bool) -> BvhNode {
    let a = select(near, far, mirrored);
    let b = select(far, near, mirrored);
    return BvhNode(
            vec3f(f32(a.x), 0.0, 0.0),
            a.z,
            vec3f(f32(a.y), 0.0, 0.0),
            b.z,
            vec3f(f32(b.x), 0.0, 0.0),
            parent,
            vec3f(f32(b.y), 0.0, 0.0),
            a.w | (b.w << 1u),
        );
}

// Builds two chains of `depth` nodes. Each node has a side branch with
// two farther points. Following the nearer points tests how the search
// resumes those branches when the stack fills. With `mirror`, odd nodes
// put the nearer child on the right.
fn load_ladders(i: u32, depth: u32, mirror: bool) -> BvhNode {
    let objects = 2u * depth + 1u;
    let mirrored = mirror && i % 2u == 1u;
    if i == 0u {
        return join(
                vec4u(1u, objects, 1u, 0u),
                vec4u(objects + 1u, 2u * objects, 2u * depth + 1u, 0u),
                0u,
                mirrored,
            );
    }
    let ladder = (i - 1u) / (2u * depth);
    let place = (i - 1u) % (2u * depth);
    let base = 1u + ladder * 2u * depth;
    let shift = ladder * objects;
    let rung = place % depth;
    let id = shift + 2u * (depth - 1u - rung) + 1u;
    if place >= depth {
        return join(
                vec4u(id + 1u, id + 1u, id, 1u),
                vec4u(id + 2u, id + 2u, id + 1u, 1u),
                base + rung,
                mirrored,
            );
    }
    let last = rung == depth - 1u;
    let near = vec4u(shift + 1u, id, select(base + rung + 1u, shift, last), u32(last));
    let parent = select(base + rung - 1u, 0u, rung == 0u);
    return join(near, vec4u(id + 1u, id + 2u, base + depth + rung, 0u), parent, mirrored);
}

@expects(vec2u(126u, 0u))
fn test_bvh_overlap_visits_31_waiting_branches_in_order() -> vec2u {
    var q = bvh_overlap(bvh_view(7u, 126u), Box_3d_f32(vec3f(), vec3f(1000.0)));

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 375u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 31u, false);
        if bvh_overlap_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(126u, 0u))
fn test_bvh_ray_visits_31_waiting_branches_in_order() -> vec2u {
    var q = bvh_ray(bvh_view(7u, 126u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 1000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 375u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 31u, true);
        if bvh_ray_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(126u, 0u))
fn test_bvh_nearest_visits_31_waiting_branches_in_order() -> vec2u {
    var q = bvh_nearest(bvh_view(7u, 126u), vec3f(), 1000000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 375u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 31u, true);
        if bvh_nearest_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(130u, 0u))
fn test_bvh_overlap_visits_32_waiting_branches_in_order() -> vec2u {
    var q = bvh_overlap(bvh_view(7u, 130u), Box_3d_f32(vec3f(), vec3f(1000.0)));

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 387u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 32u, false);
        if bvh_overlap_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(130u, 0u))
fn test_bvh_ray_visits_32_waiting_branches_in_order() -> vec2u {
    var q = bvh_ray(bvh_view(7u, 130u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 1000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 387u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 32u, true);
        if bvh_ray_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(130u, 0u))
fn test_bvh_nearest_visits_32_waiting_branches_in_order() -> vec2u {
    var q = bvh_nearest(bvh_view(7u, 130u), vec3f(), 1000000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 387u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 32u, true);
        if bvh_nearest_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(134u, 0u))
fn test_bvh_overlap_visits_33_waiting_branches_in_order() -> vec2u {
    var q = bvh_overlap(bvh_view(7u, 134u), Box_3d_f32(vec3f(), vec3f(1000.0)));

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 399u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 33u, false);
        if bvh_overlap_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(134u, 0u))
fn test_bvh_ray_visits_33_waiting_branches_in_order() -> vec2u {
    var q = bvh_ray(bvh_view(7u, 134u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 1000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 399u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 33u, true);
        if bvh_ray_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(134u, 0u))
fn test_bvh_nearest_visits_33_waiting_branches_in_order() -> vec2u {
    var q = bvh_nearest(bvh_view(7u, 134u), vec3f(), 1000000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 399u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 33u, true);
        if bvh_nearest_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(402u, 0u))
fn test_bvh_overlap_visits_100_waiting_branches_in_order() -> vec2u {
    var q = bvh_overlap(bvh_view(7u, 402u), Box_3d_f32(vec3f(), vec3f(1000.0)));

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 1203u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 100u, false);
        if bvh_overlap_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(402u, 0u))
fn test_bvh_ray_visits_100_waiting_branches_in_order() -> vec2u {
    var q = bvh_ray(bvh_view(7u, 402u), vec3f(), vec3f(1.0, 0.0, 0.0), 0.0, 1000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 1203u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 100u, true);
        if bvh_ray_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

@expects(vec2u(402u, 0u))
fn test_bvh_nearest_visits_100_waiting_branches_in_order() -> vec2u {
    var q = bvh_nearest(bvh_view(7u, 402u), vec3f(), 1000000.0);

    var count = 0u;
    var misplaced = 0u;
    for(var i = 0u; i < 1203u && !q.cursor.done; i++) {
        let node = load_ladders(q.cursor.index - 7u, 100u, true);
        if bvh_nearest_step(&q, node) {
            if q.id != count {
                misplaced++;
            }
            count++;
        }
    }
    if !q.cursor.done {
        return vec2u();
    }
    return vec2u(count, misplaced);
}

// The right point is closer by one `f32` step in squared distance.
// Applying the rounding allowance before sorting would hide the difference.
@expects(6u)
fn test_bvh_nearest_orders_almost_equal_distances() -> u32 {
    let a = vec3f(1.0, 0.25, 0.0003662109375);
    let b = vec3f(1.0, 0.25, 0.0);
    var q = bvh_nearest(bvh_view(0u, 2u), vec3f(), 4.0);
    if !bvh_nearest_step(&q, BvhNode(a, 5u, a, 6u, b, 0u, b, 3u)) {
        return 0u;
    }
    return q.id;
}
