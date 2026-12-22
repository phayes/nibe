import nibe_gpu::geom::triangle::triangle_ray_intersection;
import nibe_gpu::spatial::ray_query::{trace_any, trace_closest};

struct Ray {
    origin: vec3f,
    t_min: f32,
    direction: vec3f,
    t_max: f32,
}

struct Found {
    weights: vec3f,
    t: f32,
    hit: u32,
    front: u32,
    // `trace` writes the instance index, its custom data, the geometry index
    // and the triangle index. `search` writes the index in the flat triangle
    // list to `ids.x` and sets the other components to zero.
    ids: vec4u,
    // `search` counts hits within 0.001 of the closest `t`, including the
    // closest hit itself. `trace` leaves this at zero.
    near_ties: u32,
    // `trace` records `trace_any` here. `search` repeats its own `hit` flag.
    blocked: u32,
}

@group(0) @binding(0) var scene: acceleration_structure;
@group(0) @binding(1) var<storage, read> rays: array<Ray>;
// `search` reads each triangle as three world-space positions and ignores `w`.
@group(0) @binding(2) var<storage, read> corners: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> traced: array<Found>;
@group(0) @binding(4) var<storage, read_write> searched: array<Found>;

@compute @workgroup_size(64)
fn trace(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    let ray = rays[id.x];
    let found = trace_closest(scene, ray.origin, ray.direction, ray.t_min, ray.t_max);
    let ids = vec4u(found.instance, found.instance_data, found.geometry, found.primitive);
    let blocked = trace_any(scene, ray.origin, ray.direction, ray.t_min, ray.t_max);
    traced[id.x] = Found(found.weights, found.t, u32(found.hit), u32(found.front), ids, 0u, u32(blocked));
}

@compute @workgroup_size(64)
fn search(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    let ray = rays[id.x];
    var best = Found();
    best.t = ray.t_max;
    for (var i = 0u; i < arrayLength(&corners) / 3u; i++) {
        let found = triangle_ray_intersection(
            corners[3u * i].xyz, corners[3u * i + 1u].xyz, corners[3u * i + 2u].xyz,
            ray.origin, ray.direction, ray.t_min, best.t,
        );
        if found.hit {
            best = Found(found.weights, found.t, 1u, u32(found.front), vec4u(i, 0u, 0u, 0u), 0u, 1u);
        }
    }
    if best.hit == 1u {
        for (var i = 0u; i < arrayLength(&corners) / 3u; i++) {
            let found = triangle_ray_intersection(
                corners[3u * i].xyz, corners[3u * i + 1u].xyz, corners[3u * i + 2u].xyz,
                ray.origin, ray.direction, ray.t_min, best.t + 0.001,
            );
            best.near_ties += u32(found.hit);
        }
    }
    searched[id.x] = best;
}
