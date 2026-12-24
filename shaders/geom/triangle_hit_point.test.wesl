// Generated from src/shaders/geom/triangle_hit_point.test.wesl.j2. Do not edit.
// Check hit points and new ray origins against the exact plane of each triangle.
//
// In the lattice tests, corners are small integers plus a power of two, `base`.
// Every `f32` near them is then a whole number of steps of `base * 2^-23`, so
// 64-bit integers give the exact side of the plane. A larger `base` moves the
// triangle away from the world origin, where each step is larger.
import nibe_gpu::geom::triangle::{
    TriangleRayHit,
    triangle_hit_point,
    triangle_next_ray_origin,
    triangle_ray_intersection,
    triangle_ray_t_error
};
import nibe_gpu::math::integer::wide::{
    I128,
    I64,
    add_i128,
    add_i64,
    i64_from_i32,
    mul_wide_i32,
    mul_wide_i64,
    neg_i128,
    neg_i64,
    sign_i128,
    sign_i64,
    sub_i64
};

// Advance the generator and return the upper 16 bits of its new state.
fn next(state: ptr<function, u32>) -> u32 {
    *state = *state * 1664525u + 1013904223u;
    return *state >> 16u;
}

// Coordinates from 1 to 62, so points near them stay between `base` and
// `2 * base` once `base` is added.
fn lattice_point(state: ptr<function, u32>) -> vec3i {
    let x = next(state) % 62u;
    let y = next(state) % 62u;
    let z = next(state) % 62u;
    return vec3i(vec3u(x, y, z)) + 1i;
}

struct Case {
    a: vec3f,
    b: vec3f,
    c: vec3f,
    hit: TriangleRayHit,
    // The exact area vector.
    normal: vec3i,
    // Steps per unit near the triangle, `2^23 / base`.
    steps: f32,
    // Whether the shortest altitude is at least 1/100 of the longest side.
    wide: bool,
}

// Aims a ray at a point of a random triangle, sometimes on an edge or a corner.
fn random_case(state: ptr<function, u32>, base: f32) -> Case {
    let a = lattice_point(state);
    let b = lattice_point(state);
    let c = lattice_point(state);
    let origin = lattice_point(state);
    let wa = i32(next(state) % 8u);
    let wb = i32(next(state) % 8u);
    let wc = i32(1u + next(state) % 7u);
    let direction = vec3f(wa * a + wb * b + wc * c - (wa + wb + wc) * origin);
    let normal = cross_i32(b - a, c - a);

    // The shortest altitude is `length(normal)` over the longest side.
    let n = vec3f(normal);
    let ab = vec3f(b - a);
    let ac = vec3f(c - a);
    let bc = vec3f(c - b);
    let longest_squared = max(dot(ab, ab), max(dot(ac, ac), dot(bc, bc)));
    let wide = dot(n, n) * 10000.0 >= longest_squared * longest_squared;

    let fa = vec3f(a) + base;
    let fb = vec3f(b) + base;
    let fc = vec3f(c) + base;
    var hit = TriangleRayHit(false, 0.0, vec3f(0.0), false);
    if any(direction != vec3f(0.0)) {
        hit = triangle_ray_intersection(fa, fb, fc, vec3f(origin) + base, direction, -100.0, 100.0);
    }
    return Case(fa, fb, fc, hit, normal, 8388608.0 / base, wide);
}

fn cross_i32(u: vec3i, v: vec3i) -> vec3i {
    return u.yzx * v.zxy - u.zxy * v.yzx;
}

// Returns `dot(normal, point - a)` exactly, in steps. Positive in front.
fn exact_height(s: Case, point: vec3f) -> I64 {
    let offset = vec3i(point * s.steps) - vec3i(s.a * s.steps);
    let xy = add_i64(mul_wide_i32(s.normal.x, offset.x), mul_wide_i32(s.normal.y, offset.y));
    return add_i64(xy, mul_wide_i32(s.normal.z, offset.z));
}

// Returns the magnitude of `value`, rounded.
fn magnitude(value: I64) -> f32 {
    var positive = value;
    if sign_i64(value) < 0i {
        positive = neg_i64(value);
    }
    return f32(positive.words.y) * 4294967296.0 + f32(positive.words.x);
}

// Every bound must cover the exact distance to the plane, and stay within 8 steps.
// At least 1000 points must miss the plane, or a zero bound would pass.
@expects(vec4<bool>(true))
fn test_triangle_hit_point_error_near() -> vec4<bool> {
    var state = 12345u;
    var hits = 0u;
    var off_plane = 0u;
    var violations = 0u;
    var loose = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 64.0);
        if !s.hit.hit {
            continue;
        }
        let found = triangle_hit_point(s.a, s.b, s.c, s.hit);
        let height = exact_height(s, found.point);
        let allowed = dot(vec3f(abs(s.normal)), found.error) * s.steps;
        hits++;
        off_plane += select(0u, 1u, sign_i64(height) != 0i);
        violations += select(1u, 0u, magnitude(height) <= allowed);
        loose += select(1u, 0u, all(found.error * s.steps <= vec3f(8.0)));
    }
    return vec4(hits >= 3000u, off_plane >= 1000u, violations == 0u, loose == 0u);
}

// Each origin must lie strictly on the requested side of the exact plane and move
// no farther than documented.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_side_near() -> vec4<bool> {
    var state = 12345u + 1u;
    var hits = 0u;
    var wrong_side = 0u;
    var unsafe_hits = 0u;
    var long_moves = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 64.0);
        if !s.hit.hit {
            continue;
        }
        let front = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, true);
        let back = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, false);
        hits++;
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, front.origin)) > 0i);
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, back.origin)) < 0i);
        unsafe_hits += select(1u, 0u, front.safe && back.safe);

        // 2^-20 of the largest coordinate and 2^-18 of the longest side.
        let largest = max(
                max(max(s.a.x, s.a.y), s.a.z),
                max(max(max(s.b.x, s.b.y), s.b.z), max(max(s.c.x, s.c.y), s.c.z)),
            );
        let longest = max(distance(s.a, s.b), max(distance(s.b, s.c), distance(s.c, s.a)));
        let limit = 9.5367431640625e-7 * largest + 3.814697265625e-6 * longest;
        let point = triangle_hit_point(s.a, s.b, s.c, s.hit).point;
        long_moves += select(1u, 0u, distance(front.origin, point) <= limit);
    }
    return vec4(hits >= 3000u, wrong_side == 0u, unsafe_hits == 0u, long_moves == 0u);
}

// Start new rays in directions that lead away from the plane or run parallel to
// it. A wide triangle must never be hit again. On any triangle, the error in the
// new `t` must reveal the repeated hit.
@expects(vec3<bool>(true))
fn test_triangle_next_ray_origin_no_repeated_hit_near() -> vec3<bool> {
    var state = 12345u + 2u;
    var rays = 0u;
    var repeated = 0u;
    var unrevealed = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 64.0);
        var away = lattice_point(&state) - 32i;
        let front = next(&state) % 2u == 0u;

        // Every fourth direction runs along the surface.
        if i % 4u == 0u {
            away = vec3i(s.b - s.a) + i32(next(&state) % 5u) * vec3i(s.c - s.b);
        }
        let facing = dot(s.normal, away);
        if !s.hit.hit || all(away == vec3i(0i)) {
            continue;
        }
        if (facing < 0i) == front {
            away = -away;
        }

        let start = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, front);
        let direction = vec3f(away);
        let again = triangle_ray_intersection(s.a, s.b, s.c, start.origin, direction, 0.0, 1000.0);
        rays++;
        if again.hit {
            let error = triangle_ray_t_error(s.a, s.b, s.c, start.origin, direction, again);
            repeated += select(0u, 1u, s.wide);
            unrevealed += select(1u, 0u, again.t - error <= 0.0);
        }
    }
    return vec3(rays >= 3000u, repeated == 0u, unrevealed == 0u);
}

// Every bound must cover the exact distance to the plane, and stay within 8 steps.
// At least 1000 points must miss the plane, or a zero bound would pass.
@expects(vec4<bool>(true))
fn test_triangle_hit_point_error_mid() -> vec4<bool> {
    var state = 777u;
    var hits = 0u;
    var off_plane = 0u;
    var violations = 0u;
    var loose = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 4096.0);
        if !s.hit.hit {
            continue;
        }
        let found = triangle_hit_point(s.a, s.b, s.c, s.hit);
        let height = exact_height(s, found.point);
        let allowed = dot(vec3f(abs(s.normal)), found.error) * s.steps;
        hits++;
        off_plane += select(0u, 1u, sign_i64(height) != 0i);
        violations += select(1u, 0u, magnitude(height) <= allowed);
        loose += select(1u, 0u, all(found.error * s.steps <= vec3f(8.0)));
    }
    return vec4(hits >= 3000u, off_plane >= 1000u, violations == 0u, loose == 0u);
}

// Each origin must lie strictly on the requested side of the exact plane and move
// no farther than documented.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_side_mid() -> vec4<bool> {
    var state = 777u + 1u;
    var hits = 0u;
    var wrong_side = 0u;
    var unsafe_hits = 0u;
    var long_moves = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 4096.0);
        if !s.hit.hit {
            continue;
        }
        let front = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, true);
        let back = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, false);
        hits++;
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, front.origin)) > 0i);
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, back.origin)) < 0i);
        unsafe_hits += select(1u, 0u, front.safe && back.safe);

        // 2^-20 of the largest coordinate and 2^-18 of the longest side.
        let largest = max(
                max(max(s.a.x, s.a.y), s.a.z),
                max(max(max(s.b.x, s.b.y), s.b.z), max(max(s.c.x, s.c.y), s.c.z)),
            );
        let longest = max(distance(s.a, s.b), max(distance(s.b, s.c), distance(s.c, s.a)));
        let limit = 9.5367431640625e-7 * largest + 3.814697265625e-6 * longest;
        let point = triangle_hit_point(s.a, s.b, s.c, s.hit).point;
        long_moves += select(1u, 0u, distance(front.origin, point) <= limit);
    }
    return vec4(hits >= 3000u, wrong_side == 0u, unsafe_hits == 0u, long_moves == 0u);
}

// Start new rays in directions that lead away from the plane or run parallel to
// it. A wide triangle must never be hit again. On any triangle, the error in the
// new `t` must reveal the repeated hit.
@expects(vec3<bool>(true))
fn test_triangle_next_ray_origin_no_repeated_hit_mid() -> vec3<bool> {
    var state = 777u + 2u;
    var rays = 0u;
    var repeated = 0u;
    var unrevealed = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 4096.0);
        var away = lattice_point(&state) - 32i;
        let front = next(&state) % 2u == 0u;

        // Every fourth direction runs along the surface.
        if i % 4u == 0u {
            away = vec3i(s.b - s.a) + i32(next(&state) % 5u) * vec3i(s.c - s.b);
        }
        let facing = dot(s.normal, away);
        if !s.hit.hit || all(away == vec3i(0i)) {
            continue;
        }
        if (facing < 0i) == front {
            away = -away;
        }

        let start = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, front);
        let direction = vec3f(away);
        let again = triangle_ray_intersection(s.a, s.b, s.c, start.origin, direction, 0.0, 1000.0);
        rays++;
        if again.hit {
            let error = triangle_ray_t_error(s.a, s.b, s.c, start.origin, direction, again);
            repeated += select(0u, 1u, s.wide);
            unrevealed += select(1u, 0u, again.t - error <= 0.0);
        }
    }
    return vec3(rays >= 3000u, repeated == 0u, unrevealed == 0u);
}

// Every bound must cover the exact distance to the plane, and stay within 8 steps.
// At least 1000 points must miss the plane, or a zero bound would pass.
@expects(vec4<bool>(true))
fn test_triangle_hit_point_error_far() -> vec4<bool> {
    var state = 424242u;
    var hits = 0u;
    var off_plane = 0u;
    var violations = 0u;
    var loose = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 1048576.0);
        if !s.hit.hit {
            continue;
        }
        let found = triangle_hit_point(s.a, s.b, s.c, s.hit);
        let height = exact_height(s, found.point);
        let allowed = dot(vec3f(abs(s.normal)), found.error) * s.steps;
        hits++;
        off_plane += select(0u, 1u, sign_i64(height) != 0i);
        violations += select(1u, 0u, magnitude(height) <= allowed);
        loose += select(1u, 0u, all(found.error * s.steps <= vec3f(8.0)));
    }
    return vec4(hits >= 3000u, off_plane >= 1000u, violations == 0u, loose == 0u);
}

// Each origin must lie strictly on the requested side of the exact plane and move
// no farther than documented.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_side_far() -> vec4<bool> {
    var state = 424242u + 1u;
    var hits = 0u;
    var wrong_side = 0u;
    var unsafe_hits = 0u;
    var long_moves = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 1048576.0);
        if !s.hit.hit {
            continue;
        }
        let front = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, true);
        let back = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, false);
        hits++;
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, front.origin)) > 0i);
        wrong_side += select(1u, 0u, sign_i64(exact_height(s, back.origin)) < 0i);
        unsafe_hits += select(1u, 0u, front.safe && back.safe);

        // 2^-20 of the largest coordinate and 2^-18 of the longest side.
        let largest = max(
                max(max(s.a.x, s.a.y), s.a.z),
                max(max(max(s.b.x, s.b.y), s.b.z), max(max(s.c.x, s.c.y), s.c.z)),
            );
        let longest = max(distance(s.a, s.b), max(distance(s.b, s.c), distance(s.c, s.a)));
        let limit = 9.5367431640625e-7 * largest + 3.814697265625e-6 * longest;
        let point = triangle_hit_point(s.a, s.b, s.c, s.hit).point;
        long_moves += select(1u, 0u, distance(front.origin, point) <= limit);
    }
    return vec4(hits >= 3000u, wrong_side == 0u, unsafe_hits == 0u, long_moves == 0u);
}

// Start new rays in directions that lead away from the plane or run parallel to
// it. A wide triangle must never be hit again. On any triangle, the error in the
// new `t` must reveal the repeated hit.
@expects(vec3<bool>(true))
fn test_triangle_next_ray_origin_no_repeated_hit_far() -> vec3<bool> {
    var state = 424242u + 2u;
    var rays = 0u;
    var repeated = 0u;
    var unrevealed = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = random_case(&state, 1048576.0);
        var away = lattice_point(&state) - 32i;
        let front = next(&state) % 2u == 0u;

        // Every fourth direction runs along the surface.
        if i % 4u == 0u {
            away = vec3i(s.b - s.a) + i32(next(&state) % 5u) * vec3i(s.c - s.b);
        }
        let facing = dot(s.normal, away);
        if !s.hit.hit || all(away == vec3i(0i)) {
            continue;
        }
        if (facing < 0i) == front {
            away = -away;
        }

        let start = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, front);
        let direction = vec3f(away);
        let again = triangle_ray_intersection(s.a, s.b, s.c, start.origin, direction, 0.0, 1000.0);
        rays++;
        if again.hit {
            let error = triangle_ray_t_error(s.a, s.b, s.c, start.origin, direction, again);
            repeated += select(0u, 1u, s.wide);
            unrevealed += select(1u, 0u, again.t - error <= 0.0);
        }
    }
    return vec3(rays >= 3000u, repeated == 0u, unrevealed == 0u);
}

// Hit the corner `a` at the world origin. The hit point is then exact and its
// coordinates are zero, so only the extra clearance keeps the next ray from
// hitting the triangle again.
@expects(vec3<bool>(true))
fn test_triangle_next_ray_origin_clearance() -> vec3<bool> {
    var state = 9090u;
    var rays = 0u;
    var unsafe_hits = 0u;
    var repeated = 0u;
    for(var i = 0u; i < 8192u; i++) {
        let b = lattice_point(&state) - 32i;
        let c = lattice_point(&state) - 32i;
        let from_corner = vec3f(lattice_point(&state) - 32i);
        var away = lattice_point(&state) - 32i;
        let normal = cross_i32(b, c);
        let n = vec3f(normal);
        let longest = max(length(vec3f(b)), max(length(vec3f(c)), length(vec3f(c - b))));

        // Skip triangles too thin for the documented limit of 1/100.
        if all(from_corner == vec3f(0.0)) || all(away == vec3i(0i))
            || length(n) * 100.0 < longest * longest {
            continue;
        }
        let hit = triangle_ray_intersection(
                vec3f(0.0),
                vec3f(b),
                vec3f(c),
                from_corner,
                -from_corner,
                0.0,
                100.0,
            );
        if !hit.hit {
            continue;
        }
        if dot(normal, away) < 0i {
            away = -away;
        }
        let start = triangle_next_ray_origin(vec3f(0.0), vec3f(b), vec3f(c), hit, true);
        let again = triangle_ray_intersection(
                vec3f(0.0),
                vec3f(b),
                vec3f(c),
                start.origin,
                vec3f(away),
                0.0,
                1000.0,
            );
        rays++;
        unsafe_hits += select(1u, 0u, start.safe);
        repeated += select(0u, 1u, again.hit);
    }
    return vec3(rays >= 1000u, unsafe_hits == 0u, repeated == 0u);
}

// The weights 1/2, 1/4 and 1/4 are exact, so the point is too.
@expects(vec3f(1.0, 1.0, 5.0))
fn test_triangle_hit_point_exact() -> vec3f {
    let a = vec3f(0.0, 0.0, 5.0);
    let b = vec3f(4.0, 0.0, 5.0);
    let c = vec3f(0.0, 4.0, 5.0);
    let hit = triangle_ray_intersection(
            a,
            b,
            c,
            vec3f(1.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            0.0,
            100.0,
        );
    return triangle_hit_point(a, b, c, hit).point;
}

// `hit.front` must return to the side the ray came from, and its negation must
// pass through. One ray meets the back face at z = 5 and the other the front.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_follows_front() -> vec4<bool> {
    let a = vec3f(0.0, 0.0, 5.0);
    let b = vec3f(4.0, 0.0, 5.0);
    let c = vec3f(0.0, 4.0, 5.0);
    let up = triangle_ray_intersection(
            a,
            b,
            c,
            vec3f(1.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            0.0,
            100.0,
        );
    let down = triangle_ray_intersection(
            a,
            b,
            c,
            vec3f(1.0, 1.0, 9.0),
            vec3f(0.0, 0.0, -1.0),
            0.0,
            100.0,
        );
    return vec4(
            (triangle_next_ray_origin(a, b, c, up, up.front).origin.z < 5.0),
            (triangle_next_ray_origin(a, b, c, up, !up.front).origin.z > 5.0),
            (triangle_next_ray_origin(a, b, c, down, down.front).origin.z > 5.0),
            (triangle_next_ray_origin(a, b, c, down, !down.front).origin.z < 5.0),
        );
}

// Checks one order of a needle's corners. The needle lies in the plane `x = y`,
// so comparing `x` with `y` gives the exact side. Its front faces +x. The ray
// crosses halfway along the needle, midway between its two long sides.
//
// The checks are a hit, a safe origin on each side, and both moves within
// 2^-20 of the largest coordinate plus 2^-18 of the longest side.
fn needle_order(a: vec3f, b: vec3f, c: vec3f, height: f32) -> vec4<bool> {
    let hit = triangle_ray_intersection(
            a,
            b,
            c,
            vec3f(51.0, 49.0, 0.25 * height),
            vec3f(-1.0, 1.0, 0.0),
            0.0,
            10.0,
        );
    let point = triangle_hit_point(a, b, c, hit).point;
    let front = triangle_next_ray_origin(a, b, c, hit, true);
    let back = triangle_next_ray_origin(a, b, c, hit, false);
    let limit = 9.5367431640625e-7 * 100.0 + 3.814697265625e-6 * 141.0;
    let front_side = front.origin.x > front.origin.y;
    let back_side = back.origin.x < back.origin.y;
    return vec4(
            hit.hit,
            front.safe && back.safe,
            front_side && back_side,
            distance(front.origin, point) <= limit && distance(back.origin, point) <= limit,
        );
}

// Every order of the corners must work, including the two where the corner `a` is
// at an end of the short side and the one where it is the needle's tip.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_needle_orders_thin() -> vec4<bool> {
    let tip = vec3f(0.0);
    let low = vec3f(100.0, 100.0, 0.0);
    let high = vec3f(100.0, 100.0, 1e-6);
    return needle_order(tip, low, high, 1e-6) & needle_order(low, high, tip, 1e-6)
        & needle_order(high, tip, low, 1e-6);
}

// Every order of the corners must work, including the two where the corner `a` is
// at an end of the short side and the one where it is the needle's tip.
@expects(vec4<bool>(true))
fn test_triangle_next_ray_origin_needle_orders_thinner() -> vec4<bool> {
    let tip = vec3f(0.0);
    let low = vec3f(100.0, 100.0, 0.0);
    let high = vec3f(100.0, 100.0, 1e-9);
    return needle_order(tip, low, high, 1e-9) & needle_order(low, high, tip, 1e-9)
        & needle_order(high, tip, low, 1e-9);
}

// The corners lie almost on a line, with `c` near the middle of the long side.
// The doubled area is 1/2 but each product in the normal is near 2^20, so the
// normal's direction is unreliable in every order. The ray hits the corner at
// zero, where the returned origin must stay.
@expects(vec3<bool>(true))
fn test_triangle_next_ray_origin_unsafe() -> vec3<bool> {
    let a = vec3f(0.0);
    let b = vec3f(2049.0, 2048.0, 0.0);
    let c = vec3f(1025.0, 1024.5, 0.0);
    let below = vec3f(0.0, 0.0, -5.0);
    let up = vec3f(0.0, 0.0, 1.0);
    let first = triangle_ray_intersection(a, b, c, below, up, 0.0, 100.0);
    let second = triangle_ray_intersection(b, c, a, below, up, 0.0, 100.0);
    let third = triangle_ray_intersection(c, a, b, below, up, 0.0, 100.0);
    let one = triangle_next_ray_origin(a, b, c, first, true);
    let two = triangle_next_ray_origin(b, c, a, second, true);
    let three = triangle_next_ray_origin(c, a, b, third, true);
    return vec3(
            first.hit && second.hit && third.hit,
            !one.safe && !two.safe && !three.safe,
            all(one.origin == vec3f(0.0)),
        );
}

// The sliver tests place corners on a grid of 2^-30 within 1/2 of the world
// origin. The coordinates cover many magnitudes, so edges and cross products
// round. Exact heights come from 128-bit integers.
struct Sliver {
    a: vec3f,
    b: vec3f,
    c: vec3f,
    hit: TriangleRayHit,
    // The exact area vector, in units of 2^-60.
    normal: array<I64, 3>,
}

// Returns a value on the grid, up to `2^(29 - shift)` steps from zero.
fn grid_value(state: ptr<function, u32>, shift: u32) -> i32 {
    let high = next(state) << 14u;
    return (i32(high ^ next(state)) - 536870912i) >> shift;
}

fn grid_point(state: ptr<function, u32>, shift: u32) -> vec3i {
    let x = grid_value(state, shift);
    let y = grid_value(state, shift);
    let z = grid_value(state, shift);
    return vec3i(x, y, z);
}

// Converts between grid steps and positions. Rounding to `f32` keeps a whole
// number of steps, so converting back is exact.
fn grid_to_f32(steps: vec3i) -> vec3f {
    return vec3f(steps) * 9.313225746154785e-10;
}

fn f32_to_grid(position: vec3f) -> vec3i {
    return vec3i(position * 1073741824.0);
}

fn exact_cross(u: vec3i, v: vec3i) -> array<I64, 3> {
    return array(
            sub_i64(mul_wide_i32(u.y, v.z), mul_wide_i32(u.z, v.y)),
            sub_i64(mul_wide_i32(u.z, v.x), mul_wide_i32(u.x, v.z)),
            sub_i64(mul_wide_i32(u.x, v.y), mul_wide_i32(u.y, v.x)),
        );
}

// Builds one of five kinds of triangle and aims a ray at a point on it.
fn sliver_case(state: ptr<function, u32>, index: u32) -> Sliver {
    let shift = 12u + next(state) % 13u;
    var a = grid_point(state, next(state) % 8u);
    var b = grid_point(state, next(state) % 8u);
    var c = grid_point(state, next(state) % 8u);
    var weights = vec3f(vec3u(next(state) % 8u, next(state) % 8u, 1u + next(state) % 7u));
    switch index % 5u {
        // Any shape.
        case 0u {}
        // A needle with a short side.
        case 1u { c = b + grid_point(state, shift); }
        // Corners almost on a line.
        case 2u {
            c = a + ((b - a) / 16i) * i32(1u + next(state) % 15u) + grid_point(state, shift);
        }
        // A small triangle whose position dominates its size.
        case 3u {
            b = a + grid_point(state, shift);
            c = a + grid_point(state, shift);
        }
        // A hit near the world origin, far from every corner.
        default {
            a = -(b / 2i + c / 2i);
            weights = vec3f(2.0, 1.0, 1.0);
        }
    }

    // Keep corners inside the grid, then vary which one comes first.
    let bound = vec3i(536870912i);
    var corners = array(
            grid_to_f32(clamp(a, -bound, bound)),
            grid_to_f32(clamp(b, -bound, bound)),
            grid_to_f32(clamp(c, -bound, bound)),
        );
    let aim = (weights.x * corners[0] + weights.y * corners[1] + weights.z * corners[2])
        / (weights.x + weights.y + weights.z);
    let origin = 4.0 * grid_to_f32(grid_point(state, 0u));
    let first = (index / 5u) % 3u;
    let fa = corners[first];
    let fb = corners[(first + 1u) % 3u];
    let fc = corners[(first + 2u) % 3u];

    let hit = triangle_ray_intersection(fa, fb, fc, origin, aim - origin, 0.0, 10.0);
    let ga = f32_to_grid(fa);
    return Sliver(fa, fb, fc, hit, exact_cross(f32_to_grid(fb) - ga, f32_to_grid(fc) - ga));
}

// Returns the exact `dot(normal, point - a)` in units of 2^-110. Positions keep
// 20 bits below the grid, far finer than any distance checked here.
fn sliver_height(s: Sliver, point: vec3f) -> I128 {
    let steps = point * 1073741824.0;
    let whole = trunc(steps);
    let part = vec3i((steps - whole) * 1048576.0);
    let offset = vec3i(whole) - f32_to_grid(s.a);
    var sum = I128(vec4u(0u));
    for(var axis = 0u; axis < 3u; axis++) {
        let fine = add_i64(mul_wide_i32(offset[axis], 1048576i), i64_from_i32(part[axis]));
        sum = add_i128(sum, mul_wide_i64(s.normal[axis], fine));
    }
    return sum;
}

fn magnitude_i128(value: I128) -> f32 {
    var positive = value;
    if sign_i128(value) < 0i {
        positive = neg_i128(value);
    }
    let w = vec4f(positive.words);
    return ((w.w * 4294967296.0 + w.z) * 4294967296.0 + w.y) * 4294967296.0 + w.x;
}

// Every bound must cover the exact distance to the plane.
@expects(vec2<bool>(true))
fn test_triangle_hit_point_error_slivers() -> vec2<bool> {
    var state = 31337u;
    var hits = 0u;
    var violations = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = sliver_case(&state, i);
        if !s.hit.hit {
            continue;
        }
        let found = triangle_hit_point(s.a, s.b, s.c, s.hit);
        let size = vec3f(magnitude(s.normal[0]), magnitude(s.normal[1]), magnitude(s.normal[2]));

        // The bound is in units of one. 2^50 converts it to match the height.
        let allowed = dot(size, found.error * 1125899906842624.0);
        hits++;
        violations += select(1u, 0u, magnitude_i128(sliver_height(s, found.point)) <= allowed);
    }
    return vec2(hits >= 2000u, violations == 0u);
}

// Safe origins must lie strictly on the requested side and move no farther than
// documented. Only triangles with an angle within 2^-17 of a straight line may be
// unsafe, and some of those must be.
@expects(array<u32, 5>(1u, 0u, 0u, 0u, 1u))
fn test_triangle_next_ray_origin_slivers() -> array<u32, 5> {
    var state = 27182u;
    var hits = 0u;
    var wrong_side = 0u;
    var long_moves = 0u;
    var needless = 0u;
    var unsafe_hits = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let s = sliver_case(&state, i);
        if !s.hit.hit {
            continue;
        }
        hits++;
        let front = i % 2u == 0u;
        let start = triangle_next_ray_origin(s.a, s.b, s.c, s.hit, front);

        // The sine of the largest angle is the doubled area over the product of
        // the two shorter sides.
        let size = vec3f(magnitude(s.normal[0]), magnitude(s.normal[1]), magnitude(s.normal[2]));
        let sides = vec3f(distance(s.a, s.b), distance(s.b, s.c), distance(s.c, s.a));
        let longest = max(sides.x, max(sides.y, sides.z));
        let sine = length(size * 8.673617379884035e-19) * longest / (sides.x * sides.y * sides.z);
        if !start.safe {
            unsafe_hits++;
            needless += select(0u, 1u, sine >= 7.62939453125e-6);
            continue;
        }

        let side = sign_i128(sliver_height(s, start.origin));
        wrong_side += select(1u, 0u, side == select(-1i, 1i, front));
        let largest = max(max(abs(s.a), abs(s.b)), abs(s.c));
        let limit = 9.5367431640625e-7 * max(largest.x, max(largest.y, largest.z))
            + 3.814697265625e-6 * longest;
        let point = triangle_hit_point(s.a, s.b, s.c, s.hit).point;
        long_moves += select(1u, 0u, distance(start.origin, point) <= limit);
    }
    return array(
            select(0u, 1u, hits >= 2000u),
            wrong_side,
            long_moves,
            needless,
            select(0u, 1u, unsafe_hits >= 10u),
        );
}

@expects(vec4<bool>(true))
fn test_triangle_hit_point_miss() -> vec4<bool> {
    let a = vec3f(1.0, 2.0, 5.0);
    let b = vec3f(4.0, 2.0, 5.0);
    let c = vec3f(1.0, 6.0, 5.0);
    let miss = triangle_ray_intersection(
            a,
            b,
            c,
            vec3f(9.0, 9.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            0.0,
            100.0,
        );
    let found = triangle_hit_point(a, b, c, miss);
    let start = triangle_next_ray_origin(a, b, c, miss, true);
    return vec4(
            all(found.point == vec3f(0.0)),
            all(found.error == vec3f(0.0)),
            all(start.origin == vec3f(0.0)),
            !start.safe,
        );
}
