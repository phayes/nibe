// Generated from src/shaders/geom/triangle_ray_t_error.test.wesl.j2. Do not edit.
// Check that each bound covers the observed error without growing too large.
// The fixed cases isolate rounding in depth, projected edges or transformed
// corners. Their reference values come from intersecting the ray or segment
// with the plane in double precision using the supplied `f32` inputs.
// Each reference rounds to `f32` when passed to the check.
import nibe_gpu::geom::triangle::{
    prepare_triangle_segment,
    triangle_ray_intersection,
    triangle_ray_t_error,
    triangle_segment_intersection,
    triangle_segment_intersection_prepared,
    triangle_segment_t_error,
    triangle_segment_t_error_prepared
};

// Report three checks in order for each ray or segment. It must hit, the
// bound must cover the difference from `exact`, and it must stay within
// `limit` so an excessively large bound fails the test.
fn ray_check(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    origin: vec3f,
    direction: vec3f,
    exact: f32,
    limit: f32,
) -> vec3<bool> {
    let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 1000.0);
    let error = triangle_ray_t_error(a, b, c, origin, direction, hit);
    return vec3(hit.hit, abs(hit.t - exact) <= error, error <= limit);
}

fn segment_check(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    p0: vec3f,
    p1: vec3f,
    exact: f32,
    limit: f32,
) -> vec3<bool> {
    let hit = triangle_segment_intersection(a, b, c, p0, p1);
    let error = triangle_segment_t_error(a, b, c, p0, p1, hit);
    return vec3(hit.hit, abs(hit.t - exact) <= error, error <= limit);
}

fn prepared_check(
    a: vec3f,
    b: vec3f,
    c: vec3f,
    p0: vec3f,
    p1: vec3f,
    exact: f32,
    limit: f32,
) -> vec3<bool> {
    let segment = prepare_triangle_segment(p0, p1);
    let hit = triangle_segment_intersection_prepared(a, b, c, segment);
    let error = triangle_segment_t_error_prepared(a, b, c, segment, hit);
    return vec3(hit.hit, abs(hit.t - exact) <= error, error <= limit);
}

// All corners have the same z coordinate, so moving sideways cannot
// change the depth of the plane crossing.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_depth() -> vec3<bool> {
    return ray_check(
            vec3f(-0.25743046, 0.12515867, 0.9160947),
            vec3f(-0.4241165, -0.3572562, 0.9160947),
            vec3f(-0.95411533, 1.2816589, 0.9160947),
            vec3f(-2.36653, -24.191294, -87.797874),
            vec3f(0.0027552308, 0.03293058, 0.12055283),
            735.8928768250481,
            9.0e-4,
        );
}

// This triangle is so thin that rounding the projected edge values
// accounts for most of the error in `t`.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_edges() -> vec3<bool> {
    return ray_check(
            vec3f(0.044782713, -0.19332401, -0.36738837),
            vec3f(0.7055336, 0.28464237, -1.2031704),
            vec3f(-0.041074462, -0.25542912, -0.25878844),
            vec3f(0.629376, 0.3941344, -0.43636093),
            vec3f(-0.34643278, -0.54549694, -0.7631628),
            0.5580969706126976,
            0.27,
        );
}

// Here the projected area is too small to trust the edge values.
// The distances to the corners still give a useful bound.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_unreliable_edges() -> vec3<bool> {
    return ray_check(
            vec3f(-1.1709678, -1.1656476, 0.16431585),
            vec3f(-1.1709051, -1.1653476, 0.16431585),
            vec3f(-0.793885, 0.6281961, 0.16431585),
            vec3f(-0.4588915, 0.046366863, 0.100413375),
            vec3f(-5.5358977, 5.698108, 0.94095814),
            0.067912133461053,
            0.101,
        );
}

// Viewed from far away, the corners lose precision as they are aligned
// with the ray. The plane's tilt turns that sideways error into depth error.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_corners() -> vec3<bool> {
    return ray_check(
            vec3f(-0.7006652, 1.4138528, -0.26844326),
            vec3f(0.32125193, 0.7231348, 0.68276304),
            vec3f(-0.7115591, 0.63161945, 0.80788517),
            vec3f(-2.1008995, 4.9892454, -5.1929116),
            vec3f(0.024847925, -0.071980916, 0.09912784),
            57.78068077793359,
            7.8e-2,
        );
}

@expects(vec3<bool>(true))
fn test_triangle_segment_t_error_depth() -> vec3<bool> {
    return segment_check(
            vec3f(1.0937759, 0.10367059, -0.515118),
            vec3f(0.84398806, 1.0068848, -0.515118),
            vec3f(1.8099955, 0.11240271, -0.515118),
            vec3f(-0.9776452, 15.7590685, -87.08295),
            vec3f(2.2709994, -9.832183, 60.08236),
            0.5882353054105108,
            7.3e-7,
        );
}

@expects(vec3<bool>(true))
fn test_triangle_segment_t_error_edges() -> vec3<bool> {
    return segment_check(
            vec3f(0.09288804, -0.13397376, 1.2256055),
            vec3f(1.4597417, 0.10284613, 0.05736619),
            vec3f(0.090343036, -0.13441533, 1.22778),
            vec3f(1.0535555, 0.17613208, 1.0579684),
            vec3f(0.38070646, -0.18466991, 0.5222024),
            0.5882352934467636,
            0.51,
        );
}

@expects(vec3<bool>(true))
fn test_triangle_segment_t_error_prepared_corners() -> vec3<bool> {
    return prepared_check(
            vec3f(1.3562713, 0.5037241, -0.4850611),
            vec3f(0.7544283, 1.4957294, 0.33744207),
            vec3f(1.3187672, 0.9381799, -0.14186607),
            vec3f(0.19401348, 6.1853113, 4.0638223),
            vec3f(1.9994115, -2.6665807, -3.0243583),
            0.5882330447124697,
            2.2e-4,
        );
}

// Advance the generator and return the upper 16 bits of its new state.
fn next(state: ptr<function, u32>) -> u32 {
    *state = *state * 1664525u + 1013904223u;
    return *state >> 16u;
}

fn lattice_point(state: ptr<function, u32>) -> vec3f {
    let x = next(state) % 64u;
    let y = next(state) % 64u;
    let z = next(state) % 64u;
    return vec3f(vec3u(x, y, z)) - 32.0;
}

// A ray and a triangle with a known target point. The ray reaches that
// point on the triangle at `t = 1 / total`.
struct LatticeCase {
    a: vec3f,
    b: vec3f,
    c: vec3f,
    origin: vec3f,
    direction: vec3f,
    total: u32,
}

// Choose a target by weighting the three corners. One zero weight puts
// the target on an edge and two put it at a corner. Scale the direction
// by the sum of the weights so its coordinates stay exact integers.
fn lattice_case(state: ptr<function, u32>) -> LatticeCase {
    let a = lattice_point(state);
    let b = lattice_point(state);
    let c = lattice_point(state);
    let origin = lattice_point(state);
    let wa = next(state) % 8u;
    let wb = next(state) % 8u;
    let wc = 1u + next(state) % 7u;
    let total = wa + wb + wc;
    let direction = f32(wa) * a + f32(wb) * b + f32(wc) * c - f32(total) * origin;
    return LatticeCase(a, b, c, origin, direction, total);
}

// Require at least 3000 hits in 4096 cases. For every hit, the reported
// bound must cover the difference between `hit.t` and `1 / total`.
// To check that the bound is useful, require it to be less than 1/4096
// of the reference value for at least 90% of hits.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_lattice() -> vec3<bool> {
    var state = 12345u;
    var hits = 0u;
    var violations = 0u;
    var small = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = lattice_case(&state);
        if all(s.direction == vec3f(0.0)) {
            continue;
        }
        let total = f32(s.total);
        let hit = triangle_ray_intersection(s.a, s.b, s.c, s.origin, s.direction, -100.0, 100.0);
        if hit.hit {
            let error = triangle_ray_t_error(s.a, s.b, s.c, s.origin, s.direction, hit);
            hits++;
            violations += select(1u, 0u, abs(hit.t - 1.0 / total) <= error);
            small += select(0u, 1u, error * total < 0.000244140625);
        }
    }
    return vec3(violations == 0u, hits >= 3000u, small * 10u >= hits * 9u);
}

// Is `t` strictly before the crossing at `1 / total`? Compare with integers
// so rounding the fraction cannot change the answer. Requires `1 <= total < 32`.
fn before_crossing(t: f32, total: u32) -> bool {
    if t <= 0.0 {
        return true;
    }
    let bits = bitcast<u32>(t);
    let shift = 150i - i32((bits >> 23u) & 0xffu);
    if shift >= 30i {
        return true;
    }
    if shift < 0i {
        return false;
    }
    let m = (bits & 0x7fffffu) | 0x800000u;
    return m * total < (1u << u32(shift));
}

// Check that `hit.t - error` stays on the side of the plane where the ray
// started and `hit.t + error` reaches or passes the plane. Require at least
// 3000 hits so the test cannot pass by missing most triangles.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_incoming_side() -> vec3<bool> {
    var state = 67890u;
    var hits = 0u;
    var early_crossings = 0u;
    var late_crossings = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = lattice_case(&state);
        if all(s.direction == vec3f(0.0)) {
            continue;
        }
        let hit = triangle_ray_intersection(s.a, s.b, s.c, s.origin, s.direction, -100.0, 100.0);
        if hit.hit {
            let error = triangle_ray_t_error(s.a, s.b, s.c, s.origin, s.direction, hit);
            hits++;
            early_crossings += select(1u, 0u, before_crossing(hit.t - error, s.total));
            late_crossings += select(0u, 1u, before_crossing(hit.t + error, s.total));
        }
    }
    return vec3(early_crossings == 0u, late_crossings == 0u, hits >= 3000u);
}

// Both rays lie in the same plane as their triangles (`8z = 7x - 3y`),
// so neither has a unique crossing. Rounding produces a hit in each case.
// Check each hit and require the largest finite `f32` for its bound.
@expects(vec4<bool>(true))
fn test_triangle_ray_t_error_unbounded() -> vec4<bool> {
    let a = vec3f(-1951.0, -308.0, -1591.625);
    let b = vec3f(1584.0, -575.0, 1601.625);
    let c = vec3f(1388.0, 1263.0, 740.875);
    let first_origin = vec3f(167.0, -462.0, 319.375);
    let first_direction = vec3f(-1162.0, 288.0, -1124.75);
    let first = triangle_ray_intersection(a, b, c, first_origin, first_direction, -1e30, 1e30);
    let first_error = triangle_ray_t_error(a, b, c, first_origin, first_direction, first);

    let d = vec3f(147.0, -1684.0, 760.125);
    let e = vec3f(-1254.0, -347.0, -967.125);
    let f = vec3f(-982.0, 970.0, -1223.0);
    let second_origin = vec3f(1298.0, -451.0, 1304.875);
    let second_direction = vec3f(-64.0, -619.0, 176.125);
    let second = triangle_ray_intersection(d, e, f, second_origin, second_direction, -1e30, 1e30);
    let second_error = triangle_ray_t_error(d, e, f, second_origin, second_direction, second);
    return vec4(
            first.hit,
            bitcast<u32>(first_error) == 0x7f7fffffu,
            second.hit,
            bitcast<u32>(second_error) == 0x7f7fffffu,
        );
}

// The exact crossing is at `t = 2^-121 / 3`, which `f32` can't represent.
// Its relative error is too small for a normal `f32`, but the bound must not
// underflow to zero. Check the hit, then that the bound is at least `2^-126`
// and still tiny.
@expects(vec3<bool>(true))
fn test_triangle_ray_t_error_underflow() -> vec3<bool> {
    let a = vec3f(0.0);
    let b = vec3f(1073741824.0, 0.0, 4.656612873077393e-10);
    let c = vec3f(0.0, 1.0, 0.0);
    let origin = vec3f(8.673617379884035e-19, 0.0, 0.0);
    let direction = vec3f(0.0, 0.0, 3.0);
    let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 1.0);
    let error = triangle_ray_t_error(a, b, c, origin, direction, hit);
    return vec3(hit.hit, error >= 1.1754943508222875e-38, error <= 1e-30);
}

// Each miss must give a zero bound. The ray passes beside the triangle,
// one segment has zero length and the other ends before the plane.
@expects(vec3<bool>(true))
fn test_triangle_t_error_miss() -> vec3<bool> {
    let a = vec3f(0.0, 0.0, 5.0);
    let b = vec3f(4.0, 0.0, 5.0);
    let c = vec3f(0.0, 4.0, 5.0);
    let up = vec3f(0.0, 0.0, 1.0);
    let point = vec3f(1.0, 1.0, 5.0);
    let short_end = vec3f(1.0, 1.0, 4.0);
    let below = vec3f(1.0, 1.0, 0.0);
    let beside = triangle_ray_intersection(a, b, c, vec3f(9.0, 9.0, 0.0), up, 0.0, 100.0);
    let empty = triangle_segment_intersection(a, b, c, point, point);
    let short = triangle_segment_intersection(a, b, c, below, short_end);
    return vec3(
            !beside.hit && triangle_ray_t_error(a, b, c, vec3f(9.0, 9.0, 0.0), up, beside) == 0.0,
            !empty.hit && triangle_segment_t_error(a, b, c, point, point, empty) == 0.0,
            !short.hit && triangle_segment_t_error(a, b, c, below, short_end, short) == 0.0,
        );
}

// Aim along two edges shared by four triangles around `m`. In the plane
// `x = y`, the two products in the edge test are equal. Fusing a multiply
// with the subtraction can leave a small value of either sign. Even then,
// at least one triangle must catch each ray, including those aimed at `m`.
@expects(true)
fn test_triangle_ray_cancelling_edges_watertight() -> bool {
    let m = vec3f(0.137, 0.137, 3.171);
    let p = vec3f(2.713, 2.713, 3.917);
    let q = vec3f(-1.931, -1.931, 2.873);
    let left = vec3f(-1.719, 2.331, 3.391);
    let right = vec3f(2.153, -1.877, 3.553);
    var slipped = 0u;
    for(var i = 0u; i < 512u; i++) {
        let eye = 0.0031 * f32(i % 31u) - 0.047;
        let origin = vec3f(eye, eye, -1.3);
        let along = f32(i / 2u) / 256.0;
        let end = select(p, q, i % 2u == 1u);
        // The fourth power clusters targets near the shared corner `m`.
        let target_point = m + (end - m) * (0.99 * along * along * along * along);
        let direction = target_point - origin;
        let any_hit =
            triangle_ray_intersection(m, p, left, origin, direction, 0.0, 100.0).hit
            || triangle_ray_intersection(m, left, q, origin, direction, 0.0, 100.0).hit
            || triangle_ray_intersection(m, q, right, origin, direction, 0.0, 100.0).hit
            || triangle_ray_intersection(m, right, p, origin, direction, 0.0, 100.0).hit;
        slipped += select(1u, 0u, any_hit);
    }
    return slipped == 0u;
}
