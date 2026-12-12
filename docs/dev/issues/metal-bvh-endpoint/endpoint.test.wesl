// Uninstrumented control for test_bvh_negative_diagonal_ray.
// Keep the loop free of storage writes. See docs/known_issues.md.
import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_ray, bvh_ray_step, bvh_ray_accept,
    bvh_nearest, bvh_nearest_step, bvh_nearest_accept,
};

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

@expects(array<u32, 7>(2u, 0xffffffffu, 3u, 2u, 1u, 3u, 1u))
fn test_ray_endpoint() -> array<u32, 7> {
    var q = bvh_ray(bvh_view(7u, 3u), vec3f(4.0, 2.0, 2.0), vec3f(-2.0), 0.5, 1.0);
    var count = 0u;
    var wins = 0u;
    var ids = vec2u();
    for (var i = 0u; i < 10u && !q.cursor.done; i++) {
        let node = load_node(q.cursor.index);
        if bvh_ray_step(&q, node) {
            ids = vec2u(ids.y, q.id);
            count++;
            if bvh_ray_accept(&q, 1.0) { wins++; }
        }
    }
    return array<u32, 7>(count, ids.x, ids.y, wins, u32(q.found), q.best_id, u32(q.cursor.done));
}

@expects(array<u32, 7>(2u, 0xffffffffu, 3u, 2u, 1u, 3u, 1u))
fn test_nearest_endpoint() -> array<u32, 7> {
    var q = bvh_nearest(bvh_view(7u, 3u), vec3f(2.0, 1.0, 0.0), 1.0);
    var count = 0u;
    var wins = 0u;
    var ids = vec2u();
    for (var i = 0u; i < 10u && !q.cursor.done; i++) {
        let node = load_node(q.cursor.index);
        if bvh_nearest_step(&q, node) {
            ids = vec2u(ids.y, q.id);
            count++;
            if bvh_nearest_accept(&q, 1.0) { wins++; }
        }
    }
    return array<u32, 7>(count, ids.x, ids.y, wins, u32(q.found), q.best_id, u32(q.cursor.done));
}
