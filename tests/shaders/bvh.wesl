import nibe_gpu::geom::box::Box_3d_f32;
import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_overlap, bvh_overlap_next,
    bvh_ray, bvh_ray_next, bvh_ray_accept,
    bvh_nearest, bvh_nearest_next, bvh_nearest_accept,
};
import nibe_gpu::spatial::bvh_build::{BvhItem, BvhBranch, bvh_build_plan, bvh_refit};

// Bind each writable array for reading in a subsequent dispatch.
@group(0) @binding(0) var<storage, read> params: vec2u;
@group(0) @binding(1) var<storage, read> items: array<BvhItem>;
@group(0) @binding(2) var<storage, read_write> topology: array<BvhBranch>;
@group(0) @binding(3) var<storage, read> plan: array<BvhBranch>;
@group(0) @binding(4) var<storage, read_write> output_nodes: array<BvhNode>;
@group(0) @binding(5) var<storage, read> nodes: array<BvhNode>;
@group(0) @binding(6) var<storage, read_write> results: array<vec4u>;

@compute @workgroup_size(64)
fn build(@builtin(global_invocation_id) i: vec3u) {
    bvh_build_plan(bvh_view(1u, params.x), i.x, 2u, &items, &topology);
}

@compute @workgroup_size(64)
fn fit(@builtin(global_invocation_id) i: vec3u) {
    bvh_refit(bvh_view(1u, params.x), i.x, params.y, 2u, &items, &plan, &output_nodes);
}

// Objects are points with ID equal to the original array index plus 10.
// The two guard records preceding the items are outside the view.
@compute @workgroup_size(64)
fn query(@builtin(global_invocation_id) i: vec3u) {
    let tree = bvh_view(1u, params.x);
    let p = vec3f(f32(i.x % 32u), f32(i.x / 32u), 0.0);
    var overlap = bvh_overlap(tree, Box_3d_f32(p - vec3f(2.0), p + vec3f(2.0)));
    var hits = 0u;
    var total = 0u;
    while bvh_overlap_next(&overlap, &nodes) {
        hits += 1u;
        total += overlap.id;
    }
    var ray = bvh_ray(tree, p, vec3f(1.0, 0.0, 0.0), 0.0, 16.0);
    while bvh_ray_next(&ray, &nodes) {
        let point = items[ray.id - 10u + 2u].low;
        if all(point.yz == p.yz) {
            _ = bvh_ray_accept(&ray, point.x - p.x);
        }
    }
    var nearest = bvh_nearest(tree, p, 10000.0);
    while bvh_nearest_next(&nearest, &nodes) {
        let delta = items[nearest.id - 10u + 2u].low - p;
        _ = bvh_nearest_accept(&nearest, dot(delta, delta));
    }
    results[i.x] = vec4u(hits, total, select(0u, ray.best_id, ray.found),
        select(0u, nearest.best_id, nearest.found));
}
