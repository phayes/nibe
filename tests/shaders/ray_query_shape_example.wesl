import nibe_gpu::spatial::ray_query::{
    shape_ray, shape_ray_accept, shape_ray_candidate, shape_ray_desc,
};
import nibe_gpu::geom::sphere::sphere_ray_interval;

@group(0) @binding(0) var scene: acceleration_structure;
// One sphere per box, in the same order: centre, then radius.
@group(0) @binding(1) var<storage, read> spheres: array<vec4f>;

// Returns the index of the closest sphere, or -1 if the ray misses.
fn closest_sphere(eye: vec3f, forward: vec3f) -> i32 {
    var q = shape_ray(eye, forward, 0.0, 1000.0);
    var rays: ray_query;
    rayQueryInitialize(&rays, scene, shape_ray_desc(q));
    while rayQueryProceed(&rays) {
        if !shape_ray_candidate(&q, rayQueryGetCandidateIntersection(&rays)) {
            continue;
        }
        let sphere = spheres[q.id];
        let span = sphere_ray_interval(
            sphere.xyz, sphere.w, q.local_origin, q.local_direction, q.t_min, q.t_max,
        );
        if span.x <= span.y && shape_ray_accept(&q, span.x) {
            rayQueryGenerateIntersection(&rays, q.limit);
        }
    }
    return select(-1, i32(q.best_id), q.found);
}

// The code above is the example in the documentation of `spatial::ray_query`.
// The test checks that the two match.
@group(0) @binding(2) var<storage, read_write> closest: array<i32>;

// Looks down the z-axis from z = 5, with 4 units between neighbouring eyes.
@compute @workgroup_size(1)
fn main(@builtin(global_invocation_id) id: vec3u) {
    closest[id.x] = closest_sphere(vec3f(4.0 * f32(id.x), 0.0, 5.0), vec3f(0.0, 0.0, -1.0));
}
