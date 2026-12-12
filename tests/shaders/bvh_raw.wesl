// Custom loads work without storage pointer parameters.
import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_nearest, bvh_nearest_step, bvh_nearest_accept,
    bvh_ray, bvh_ray_step, bvh_ray_accept, bvh_overlap, bvh_overlap_step,
};
import nibe_gpu::geom::box::Box_3d_f32;

@group(0) @binding(0) var<storage, read> nodes: array<BvhNode>;
@group(0) @binding(1) var<storage, read> points: array<vec3f>;
@group(0) @binding(2) var<storage, read_write> result: vec3u;

@compute @workgroup_size(1)
fn main() {
    let tree = bvh_view(0u, arrayLength(&points));
    var q = bvh_nearest(tree, vec3f(), 100.0);
    while !q.cursor.done {
        let node = nodes[q.cursor.index];
        if bvh_nearest_step(&q, node) {
            let p = points[q.id];
            _ = bvh_nearest_accept(&q, dot(p, p));
        }
    }
    var ray = bvh_ray(tree, vec3f(8.0), vec3f(-1.0), 0.5, 9.0);
    while !ray.cursor.done {
        let node = nodes[ray.cursor.index];
        if bvh_ray_step(&ray, node) {
            let p = points[ray.id];
            if all(p == vec3f(p.x)) {
                _ = bvh_ray_accept(&ray, 8.0 - p.x);
            }
        }
    }
    var overlap = bvh_overlap(tree, Box_3d_f32(vec3f(1.0), vec3f(4.0)));
    var mask = 0u;
    while !overlap.cursor.done {
        let node = nodes[overlap.cursor.index];
        if bvh_overlap_step(&overlap, node) {
            mask |= 1u << overlap.id;
        }
    }
    result = vec3u(select(0xffffffffu, q.best_id, q.found),
        select(0xffffffffu, ray.best_id, ray.found), mask);
}
