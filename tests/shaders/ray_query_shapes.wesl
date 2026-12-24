import nibe_gpu::spatial::bvh::{BvhNode, bvh_ray, bvh_ray_accept, bvh_ray_step, bvh_view};
import nibe_gpu::spatial::ray_query::{
    ShapeRayQuery, shape_ray, shape_ray_accept, shape_ray_candidate, shape_ray_desc,
    trace_any, trace_closest,
};

struct Ray {
    origin: vec3f,
    t_min: f32,
    direction: vec3f,
    t_max: f32,
}

struct Found {
    // Box index, geometry index, instance index and custom data of the best hit.
    ids: vec4u,
    t: f32,
    hit: u32,
    candidates: u32,
    // `trace` sets bit 0 for a hit from `trace_closest` and bit 1 for one from
    // `trace_any`. `accept_offers` counts accepted values. Others write zero.
    extra: u32,
}

// A made-up candidate for `accept_offers`, with the value to accept for it.
struct Offer {
    // In the same order as `Found.ids`.
    ids: vec4u,
    t: f32,
    kind: u32,
    // The ray that receives this offer.
    ray: u32,
    unused: u32,
}

@group(0) @binding(0) var scene: acceleration_structure;
@group(0) @binding(1) var<storage, read> rays: array<Ray>;
// A sphere's centre and radius, or one of the kinds below in place of a radius.
@group(0) @binding(2) var<storage, read> shapes: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> results: array<Found>;
@group(0) @binding(4) var<storage, read> nodes: array<BvhNode>;
@group(0) @binding(5) var<storage, read> offers: array<Offer>;

// Every candidate of this shape hits at `t = x`.
const fixed_hit = -1.0;
// Every candidate of this shape hits at the start of the range.
const hit_at_start = -2.0;
// Every candidate of this shape accepts `x`, `y` and `z` in turn.
const three_hits = -3.0;
// Every candidate of this shape hits where the ray crosses the plane z = 0.
const plane_hit = -4.0;

// Shapes of group `n` in a mesh start this many places after group `n - 1`.
const group_stride = 40u;

// Returns the first crossing of a sphere's surface from `t_min` onwards, or -1.
fn first_crossing(shape: vec4f, origin: vec3f, direction: vec3f, t_min: f32) -> f32 {
    let from_centre = origin - shape.xyz;
    let a = dot(direction, direction);
    let middle = -dot(from_centre, direction) / a;
    let nearest = from_centre + middle * direction;
    let half2 = (shape.w * shape.w - dot(nearest, nearest)) / a;
    let half = sqrt(max(half2, 0.0));
    let t = select(middle + half, middle - half, middle - half >= t_min);
    let plane = -origin.z / direction.z;
    let special = select(
        select(shape.x, t_min, shape.w == hit_at_start), plane, shape.w == plane_hit,
    );
    return select(select(-1.0, t, half2 >= 0.0), special, shape.w < 0.0);
}

fn found(q: ShapeRayQuery, candidates: u32, extra: u32) -> Found {
    let ids = vec4u(q.best_id, q.best_geometry, q.best_instance, q.best_instance_data);
    return Found(ids, q.t_max, u32(q.found), candidates, extra);
}

// Finds the closest shape. With `prune` off, it never tells the GPU about hits.
fn search(ray: Ray, prune: bool, extra: u32) -> Found {
    var candidates = 0u;
    var q = shape_ray(ray.origin, ray.direction, ray.t_min, ray.t_max);
    var query: ray_query;
    rayQueryInitialize(&query, scene, shape_ray_desc(q));
    while rayQueryProceed(&query) {
        if !shape_ray_candidate(&q, rayQueryGetCandidateIntersection(&query)) {
            continue;
        }
        candidates += 1u;
        let shape = shapes[q.instance_data + group_stride * q.geometry + q.id];
        let t = first_crossing(shape, q.local_origin, q.local_direction, q.t_min);
        var accepted = shape_ray_accept(&q, t);
        if shape.w == three_hits {
            let second = shape_ray_accept(&q, shape.y);
            let third = shape_ray_accept(&q, shape.z);
            accepted = accepted || second || third;
        }
        if accepted && prune {
            rayQueryGenerateIntersection(&query, q.limit);
        }
    }
    return found(q, candidates, extra);
}

@compute @workgroup_size(64)
fn trace(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    let ray = rays[id.x];
    let closest = trace_closest(scene, ray.origin, ray.direction, ray.t_min, ray.t_max);
    let any = trace_any(scene, ray.origin, ray.direction, ray.t_min, ray.t_max);
    results[id.x] = search(ray, true, u32(closest.hit) | (u32(any) << 1u));
}

@compute @workgroup_size(64)
fn trace_without_pruning(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    results[id.x] = search(rays[id.x], false, 0u);
}

// Passes made-up candidates to the library in the order `offers` lists them.
// The driver's own order varies, so a real scene can't test both orders of a tie.
@compute @workgroup_size(1)
fn accept_offers(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    let ray = rays[id.x];
    var q = shape_ray(ray.origin, ray.direction, ray.t_min, ray.t_max);
    var candidates = 0u;
    var accepted = 0u;
    for (var i = 0u; i < arrayLength(&offers); i++) {
        let offer = offers[i];
        if offer.ray != id.x { continue; }
        var candidate: RayIntersection;
        candidate.kind = offer.kind;
        candidate.primitive_index = offer.ids.x;
        candidate.geometry_index = offer.ids.y;
        candidate.instance_index = offer.ids.z;
        candidate.instance_custom_data = offer.ids.w;
        if shape_ray_candidate(&q, candidate) {
            candidates += 1u;
            accepted += u32(shape_ray_accept(&q, offer.t));
        }
    }
    results[id.x] = found(q, candidates, accepted);
}

// Searches a tree built from the same boxes. Only for scenes whose single
// instance leaves its one group of boxes in place.
@compute @workgroup_size(64)
fn walk(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&rays) { return; }
    let ray = rays[id.x];
    let tree = bvh_view(0u, arrayLength(&shapes));
    var candidates = 0u;
    var q = bvh_ray(tree, ray.origin, ray.direction, ray.t_min, ray.t_max);
    while !q.cursor.done {
        let node = nodes[q.cursor.index];
        if bvh_ray_step(&q, node) {
            candidates += 1u;
            let t = first_crossing(shapes[q.id], q.origin, q.direction, q.t_min);
            _ = bvh_ray_accept(&q, t);
        }
    }
    results[id.x] = Found(vec4u(q.best_id, 0u, 0u, 0u), q.t_max, u32(q.found), candidates, 0u);
}
