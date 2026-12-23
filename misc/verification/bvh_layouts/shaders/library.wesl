//! Benchmark Nibe queries on the same binary tree. Enable `before` to use
//! the parent-link searches in `bvh_before.wesl`. Enable `next` to let Nibe
//! load nodes from storage. Otherwise this shader loads one node per step.
import nibe_gpu::geom::box::{Box_3d_f32, box_overlaps_3d_f32};
import nibe_gpu::geom::triangle::{triangle_ray_intersection, triangle_closest_point_3d};
@if(!before) import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_ray, bvh_ray_step, bvh_ray_next, bvh_ray_accept,
    bvh_overlap, bvh_overlap_step, bvh_overlap_next,
    bvh_nearest, bvh_nearest_step, bvh_nearest_next, bvh_nearest_accept,
};
@if(before) import package::bvh_before::{
    BvhNode, bvh_view, bvh_ray, bvh_ray_step, bvh_ray_next, bvh_ray_accept,
    bvh_overlap, bvh_overlap_step, bvh_overlap_next,
    bvh_nearest, bvh_nearest_step, bvh_nearest_next, bvh_nearest_accept,
};

struct Params { count: u32, queries: u32, root: u32, first: u32, end: u32 }
struct Triangle { a: vec4f, b: vec4f, c: vec4f }
struct Query { a: vec3f, a_w: f32, b: vec3f, b_w: f32 }
const none = 0xffffffffu;
const failed = 0xfffffffeu;

// Reject overlap candidates whose triangle plane misses the query box.
override EXACT: bool = false;

@group(0) @binding(0) var<uniform> params: Params;
@group(0) @binding(1) var<storage, read> triangles: array<Triangle>;
@group(0) @binding(3) var<storage, read> queries: array<Query>;
@group(0) @binding(4) var<storage, read_write> results: array<vec4u>;
@group(0) @binding(5) var<storage, read> nodes: array<BvhNode>;

fn answer(found: bool, id: u32, value: f32, steps: u32, tests: u32, complete: bool) -> vec4u {
    return vec4u(select(failed, select(none, id, found), complete), select(0u, bitcast<u32>(value), found), steps, tests);
}

@compute @workgroup_size(64)
fn ray_library(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let r = queries[i.x];
    var q = bvh_ray(bvh_view(0u, params.count), r.a, r.b, r.a_w, r.b_w);
    var steps = 0u;
    var tests = 0u;
    @if(next) while bvh_ray_next(&q, &nodes) {
        tests++;
        let tri = triangles[q.id];
        let hit = triangle_ray_intersection(tri.a.xyz, tri.b.xyz, tri.c.xyz, r.a, r.b, r.a_w, q.t_max);
        if hit.hit { _ = bvh_ray_accept(&q, hit.t); }
    }
    @if(!next) for (; steps < 3u * params.count && !q.cursor.done; steps++) {
        if !bvh_ray_step(&q, nodes[q.cursor.index]) { continue; }
        tests++;
        let tri = triangles[q.id];
        let hit = triangle_ray_intersection(tri.a.xyz, tri.b.xyz, tri.c.xyz, r.a, r.b, r.a_w, q.t_max);
        if hit.hit { _ = bvh_ray_accept(&q, hit.t); }
    }
    results[i.x] = answer(q.found, q.best_id, q.t_max, steps, tests, q.cursor.done);
}

@compute @workgroup_size(64)
fn nearest_library(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let r = queries[i.x];
    var q = bvh_nearest(bvh_view(0u, params.count), r.a, r.b_w);
    var steps = 0u;
    var tests = 0u;
    @if(next) while bvh_nearest_next(&q, &nodes) {
        tests++;
        let tri = triangles[q.id];
        let hit = triangle_closest_point_3d(r.a, tri.a.xyz, tri.b.xyz, tri.c.xyz);
        _ = bvh_nearest_accept(&q, hit.distance_squared);
    }
    @if(!next) for (; steps < 3u * params.count && !q.cursor.done; steps++) {
        if !bvh_nearest_step(&q, nodes[q.cursor.index]) { continue; }
        tests++;
        let tri = triangles[q.id];
        let hit = triangle_closest_point_3d(r.a, tri.a.xyz, tri.b.xyz, tri.c.xyz);
        _ = bvh_nearest_accept(&q, hit.distance_squared);
    }
    results[i.x] = answer(q.found, q.best_id, q.distance_squared, steps, tests, q.cursor.done);
}

// Keep the closest triangle ID and squared distance across passes.
@compute @workgroup_size(64)
fn nearest_all(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let r = queries[i.x];
    var best = r.b_w;
    var id = none;
    if params.first > 0u && results[i.x].x != none {
        id = results[i.x].x;
        best = bitcast<f32>(results[i.x].y);
    }
    for (var j = params.first; j < params.end; j++) {
        let tri = triangles[j];
        let hit = triangle_closest_point_3d(r.a, tri.a.xyz, tri.b.xyz, tri.c.xyz);
        if hit.distance_squared < best || (hit.distance_squared == best && j < id) {
            best = hit.distance_squared;
            id = j;
        }
    }
    results[i.x] = answer(id != none, id, best, 0u, 0u, true);
}

// Match `search.wesl` so both benchmarks can compare overlap checksums.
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

@compute @workgroup_size(64)
fn overlap_library(@builtin(global_invocation_id) i: vec3u) {
    if i.x >= params.queries { return; }
    let r = queries[i.x];
    var q = bvh_overlap(bvh_view(0u, params.count), Box_3d_f32(r.a, r.b));
    var steps = 0u;
    var count = 0u;
    var sum = 0u;
    @if(next) while bvh_overlap_next(&q, &nodes) {
        if EXACT && !plane_overlaps(triangles[q.id], r) { continue; }
        count++;
        sum += scramble(q.id);
    }
    @if(!next) for (; steps < 3u * params.count && !q.cursor.done; steps++) {
        if !bvh_overlap_step(&q, nodes[q.cursor.index]) { continue; }
        if EXACT && !plane_overlaps(triangles[q.id], r) { continue; }
        count++;
        sum += scramble(q.id);
    }
    results[i.x] = vec4u(select(failed, count, q.cursor.done), sum, steps, count);
}
