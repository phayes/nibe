// Generated from src/shaders/geom/triangle_ray_box_padding.test.wesl.j2. Do not edit.
// Check that a padded box never rejects a ray that hits its triangle.
import nibe_gpu::geom::triangle::{triangle_ray_box_padding, triangle_ray_intersection};
import nibe_gpu::geom::box::{
    Box_3d_f32,
    box_expand_3d_f32,
    box_from_point_3d_f32,
    box_pad_3d,
    box_ray_interval_3d,
    box_ray_interval_conservative_3d
};

// Worked by hand in units of 2^-20. The distances to the far side are 10 and 30,
// the size is 4 and the largest coordinate adds 4/4. A far box then
// checks the coordinate term: 1 + 1 + 2^20/4. Every value is exact.
@expects(vec3<bool>(true))
fn test_triangle_ray_box_padding_values() -> vec3<bool> {
    let bounds = Box_3d_f32(vec3f(0.0), vec3f(4.0, 0.0, 2.0));
    let point = box_from_point_3d_f32(vec3f(0.0, 0.0, -8.0));
    let region = Box_3d_f32(vec3f(-20.0, 0.0, -8.0), vec3f(30.0, 1.0, 1.0));
    let far = Box_3d_f32(vec3f(-1048576.0, 0.0, 0.0), vec3f(-1048575.0, 1.0, 1.0));
    let unit = 9.5367431640625e-7;
    return vec3(
            triangle_ray_box_padding(bounds, point) == 15.0 * unit,
            triangle_ray_box_padding(bounds, region) == 35.0 * unit,
            triangle_ray_box_padding(far, box_from_point_3d_f32(far.low)) == 262146.0 * unit,
        );
}

// Advance the generator and return a value from 0 to 1. Dividing by a prime fills
// every bit of the result. Dividing by a power of two would leave short
// fractions, whose differences are exact and need no padding.
fn next(state: ptr<function, u32>) -> f32 {
    *state = *state * 1664525u + 1013904223u;
    return f32(*state >> 16u) / 65537.0;
}

// Aim just outside an edge that lies along a face of the triangle's box. Half of
// the triangles are flat in z, so a ray past the edge misses the box completely.
//
// Every hit must pass the padded box test, with the padding computed for one ray
// or for a region holding every origin. At least 100 hits must fail the plain
// box test without padding, or this test would prove nothing.
@expects(vec4<bool>(true))
fn test_triangle_ray_box_padding_covers_hits_near() -> vec4<bool> {
    var state = 11u;
    let centre = vec3f(0.0);
    let origins = Box_3d_f32(centre - 80.0, centre + 80.0);
    var hits = 0u;
    var unpadded_rejects = 0u;
    var ray_rejects = 0u;
    var region_rejects = 0u;
    for(var i = 0u; i < 16384u; i++) {
        // Put the edge from `a` to `b` along x, with `c` below it.
        let tilt = select(0.0, 1.0, i % 2u == 1u);
        let a = centre + vec3f(next(&state), next(&state), next(&state));
        let b = a + vec3f(1.0 + next(&state), 0.0, tilt * (next(&state) - 0.5));
        let drop = 1.0 * (0.3 + next(&state));
        let c = a + vec3f(2.0 * next(&state) - 0.5, -drop, tilt * (next(&state) - 0.5));

        // Look from between about 0.05 and 60 units away, through a point up to
        // 6e-8 of that distance past the edge. Some rays aim at the corner.
        let sideways = vec3f(next(&state), next(&state), next(&state)) - 0.5;
        let range = 0.1 * exp2(9.0 * next(&state));
        let along = select(next(&state), 0.0, i % 3u == 0u);
        let edge_point = a + along * (b - a);
        let origin = edge_point - range * sideways;
        let away = abs(edge_point - origin);
        let past = 6e-8 * next(&state) * max(away.x, max(away.y, away.z));
        let direction = edge_point - origin + vec3f(0.0, past, 0.0);
        if abs(direction.z) < 0.01 * range {
            continue;
        }

        let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 1000.0);
        if !hit.hit {
            continue;
        }
        let bounds = box_expand_3d_f32(box_expand_3d_f32(box_from_point_3d_f32(a), b), c);
        let for_ray = triangle_ray_box_padding(bounds, box_from_point_3d_f32(origin));
        let for_region = triangle_ray_box_padding(bounds, origins);
        let ray_box = box_pad_3d(bounds, vec3f(for_ray));
        let region_box = box_pad_3d(bounds, vec3f(for_region));

        let unpadded = box_ray_interval_3d(bounds, origin, direction, 0.0, 1000.0);
        let widened = box_ray_interval_conservative_3d(ray_box, origin, direction, 0.0, 1000.0);
        let region = box_ray_interval_conservative_3d(region_box, origin, direction, 0.0, 1000.0);
        hits++;
        unpadded_rejects += select(1u, 0u, unpadded.x <= unpadded.y);
        ray_rejects += select(1u, 0u, widened.x <= widened.y);
        region_rejects += select(1u, 0u, region.x <= region.y);
    }
    return vec4(hits >= 2000u, unpadded_rejects >= 100u, ray_rejects == 0u, region_rejects == 0u);
}

// Aim just outside an edge that lies along a face of the triangle's box. Half of
// the triangles are flat in z, so a ray past the edge misses the box completely.
//
// Every hit must pass the padded box test, with the padding computed for one ray
// or for a region holding every origin. At least 100 hits must fail the plain
// box test without padding, or this test would prove nothing.
@expects(vec4<bool>(true))
fn test_triangle_ray_box_padding_covers_hits_thin() -> vec4<bool> {
    var state = 22u;
    let centre = vec3f(0.0);
    let origins = Box_3d_f32(centre - 80.0, centre + 80.0);
    var hits = 0u;
    var unpadded_rejects = 0u;
    var ray_rejects = 0u;
    var region_rejects = 0u;
    for(var i = 0u; i < 16384u; i++) {
        // Put the edge from `a` to `b` along x, with `c` below it.
        let tilt = select(0.0, 1.0, i % 2u == 1u);
        let a = centre + vec3f(next(&state), next(&state), next(&state));
        let b = a + vec3f(1.0 + next(&state), 0.0, tilt * (next(&state) - 0.5));
        let drop = 0.002 * (0.3 + next(&state));
        let c = a + vec3f(2.0 * next(&state) - 0.5, -drop, tilt * (next(&state) - 0.5));

        // Look from between about 0.05 and 60 units away, through a point up to
        // 6e-8 of that distance past the edge. Some rays aim at the corner.
        let sideways = vec3f(next(&state), next(&state), next(&state)) - 0.5;
        let range = 0.1 * exp2(9.0 * next(&state));
        let along = select(next(&state), 0.0, i % 3u == 0u);
        let edge_point = a + along * (b - a);
        let origin = edge_point - range * sideways;
        let away = abs(edge_point - origin);
        let past = 6e-8 * next(&state) * max(away.x, max(away.y, away.z));
        let direction = edge_point - origin + vec3f(0.0, past, 0.0);
        if abs(direction.z) < 0.01 * range {
            continue;
        }

        let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 1000.0);
        if !hit.hit {
            continue;
        }
        let bounds = box_expand_3d_f32(box_expand_3d_f32(box_from_point_3d_f32(a), b), c);
        let for_ray = triangle_ray_box_padding(bounds, box_from_point_3d_f32(origin));
        let for_region = triangle_ray_box_padding(bounds, origins);
        let ray_box = box_pad_3d(bounds, vec3f(for_ray));
        let region_box = box_pad_3d(bounds, vec3f(for_region));

        let unpadded = box_ray_interval_3d(bounds, origin, direction, 0.0, 1000.0);
        let widened = box_ray_interval_conservative_3d(ray_box, origin, direction, 0.0, 1000.0);
        let region = box_ray_interval_conservative_3d(region_box, origin, direction, 0.0, 1000.0);
        hits++;
        unpadded_rejects += select(1u, 0u, unpadded.x <= unpadded.y);
        ray_rejects += select(1u, 0u, widened.x <= widened.y);
        region_rejects += select(1u, 0u, region.x <= region.y);
    }
    return vec4(hits >= 2000u, unpadded_rejects >= 100u, ray_rejects == 0u, region_rejects == 0u);
}

// Aim just outside an edge that lies along a face of the triangle's box. Half of
// the triangles are flat in z, so a ray past the edge misses the box completely.
//
// Every hit must pass the padded box test, with the padding computed for one ray
// or for a region holding every origin. At least 100 hits must fail the plain
// box test without padding, or this test would prove nothing.
@expects(vec4<bool>(true))
fn test_triangle_ray_box_padding_covers_hits_far() -> vec4<bool> {
    var state = 33u;
    let centre = vec3f(5000.0);
    let origins = Box_3d_f32(centre - 80.0, centre + 80.0);
    var hits = 0u;
    var unpadded_rejects = 0u;
    var ray_rejects = 0u;
    var region_rejects = 0u;
    for(var i = 0u; i < 16384u; i++) {
        // Put the edge from `a` to `b` along x, with `c` below it.
        let tilt = select(0.0, 1.0, i % 2u == 1u);
        let a = centre + vec3f(next(&state), next(&state), next(&state));
        let b = a + vec3f(1.0 + next(&state), 0.0, tilt * (next(&state) - 0.5));
        let drop = 1.0 * (0.3 + next(&state));
        let c = a + vec3f(2.0 * next(&state) - 0.5, -drop, tilt * (next(&state) - 0.5));

        // Look from between about 0.05 and 60 units away, through a point up to
        // 6e-8 of that distance past the edge. Some rays aim at the corner.
        let sideways = vec3f(next(&state), next(&state), next(&state)) - 0.5;
        let range = 0.1 * exp2(9.0 * next(&state));
        let along = select(next(&state), 0.0, i % 3u == 0u);
        let edge_point = a + along * (b - a);
        let origin = edge_point - range * sideways;
        let away = abs(edge_point - origin);
        let past = 6e-8 * next(&state) * max(away.x, max(away.y, away.z));
        let direction = edge_point - origin + vec3f(0.0, past, 0.0);
        if abs(direction.z) < 0.01 * range {
            continue;
        }

        let hit = triangle_ray_intersection(a, b, c, origin, direction, 0.0, 1000.0);
        if !hit.hit {
            continue;
        }
        let bounds = box_expand_3d_f32(box_expand_3d_f32(box_from_point_3d_f32(a), b), c);
        let for_ray = triangle_ray_box_padding(bounds, box_from_point_3d_f32(origin));
        let for_region = triangle_ray_box_padding(bounds, origins);
        let ray_box = box_pad_3d(bounds, vec3f(for_ray));
        let region_box = box_pad_3d(bounds, vec3f(for_region));

        let unpadded = box_ray_interval_3d(bounds, origin, direction, 0.0, 1000.0);
        let widened = box_ray_interval_conservative_3d(ray_box, origin, direction, 0.0, 1000.0);
        let region = box_ray_interval_conservative_3d(region_box, origin, direction, 0.0, 1000.0);
        hits++;
        unpadded_rejects += select(1u, 0u, unpadded.x <= unpadded.y);
        ray_rejects += select(1u, 0u, widened.x <= widened.y);
        region_rejects += select(1u, 0u, region.x <= region.y);
    }
    return vec4(hits >= 2000u, unpadded_rejects >= 100u, ray_rejects == 0u, region_rejects == 0u);
}

// Closed mesh for the leak test: the surface of a cube of 2 x 2 x 2 cells with
// two triangles per square. Corners are shifted by up to 3/16 of a cell within
// the faces they lie on, so the faces stay flat and their boxes have no
// thickness. Coordinates are whole multiples of 2^-15, so triangles that share a
// corner always agree on it exactly.
const cells = 2i;
const triangle_count = 12i * cells * cells;

fn mesh_shift(corner: vec3i, axis: i32) -> i32 {
    var h = u32(corner.x + 8i * corner.y + 64i * corner.z + 512i * axis) * 2654435769u;
    h = (h ^ (h >> 15u)) * 2246822519u;
    return i32((h >> 16u) % 12289u) - 6144i;
}

fn mesh_corner(corner: vec3i, centre: i32) -> vec3f {
    let shift = vec3i(mesh_shift(corner, 0i), mesh_shift(corner, 1i), mesh_shift(corner, 2i));
    let on_face = (corner == vec3i(0i)) | (corner == vec3i(cells));
    let offset = select(shift, vec3i(0i), on_face);
    return vec3f((corner + centre - cells / 2i) * 32768i + offset) / 32768.0;
}

// Returns the lattice point `(u, v)` on one of the cube's six faces.
fn face_corner(face: i32, u: i32, v: i32) -> vec3i {
    let side = select(0i, cells, face >= 3i);
    if face % 3i == 0i {
        return vec3i(side, u, v);
    }
    if face % 3i == 1i {
        return vec3i(v, side, u);
    }
    return vec3i(u, v, side);
}

// Shoot rays from inside the mesh at its edges and corners, skipping every
// triangle whose padded box the ray misses. Each ray must still hit something.
// At least a third of the triangles must be skipped, so the boxes matter.
//
// The rays start much closer to the surface than the size of a triangle. That is
// where missing padding shows: a ray can pass just outside the box of the only
// triangle that reports a hit.
@expects(vec3<bool>(true))
fn test_triangle_ray_box_padding_closed_mesh_near() -> vec3<bool> {
    var state = 5150u;
    let centre = vec3f(f32(0i));
    let half_size = 0.5 * f32(cells);
    let origins = Box_3d_f32(centre - half_size, centre + half_size);

    // Build every triangle and its padded box once.
    var corners: array<array<vec3f, 3>, triangle_count>;
    var boxes: array<Box_3d_f32, triangle_count>;
    for(var index = 0i; index < triangle_count; index++) {
        let square = index / 2i;
        let f = square / (cells * cells);
        let x = square % cells;
        let y = (square / cells) % cells;
        let a = mesh_corner(face_corner(f, x, y), 0i);
        let b = mesh_corner(face_corner(f, x + (index % 2i), y + 1i - (index % 2i)), 0i);
        let c = mesh_corner(face_corner(f, x + 1i, y + 1i), 0i);
        let bounds = box_expand_3d_f32(box_expand_3d_f32(box_from_point_3d_f32(a), b), c);
        corners[index] = array(a, b, c);
        boxes[index] = box_pad_3d(bounds, vec3f(triangle_ray_box_padding(bounds, origins)));
    }

    var rays = 0u;
    var leaks = 0u;
    var skipped = 0u;
    for(var i = 0u; i < 8192u; i++) {
        // Aim along a side of a random square. Of every four rays, one aims
        // exactly at a corner and one along a diagonal.
        let face = i32(6.0 * next(&state));
        let u = i32(f32(cells) * next(&state));
        let v = i32(f32(cells) * next(&state));
        let start = mesh_corner(face_corner(face, u, v), 0i);
        let end = mesh_corner(face_corner(face, u + 1i, v + select(0i, 1i, i % 4u == 1u)), 0i);
        let along = select(next(&state), 0.0, i % 4u == 0u);
        let aim = start + along * (end - start);

        // Start at 1/512 to 1/8192 of the way from the surface to a random
        // point inside, and shift the aim by less than the rounding error of
        // the triangle test. Leave out origins that round onto the surface.
        let inside = centre
            + half_size * (2.0 * vec3f(next(&state), next(&state), next(&state)) - 1.0);
        let origin = mix(aim, inside, exp2(-9.0 - f32((i / 4u) % 5u)));
        let shift = 3e-8 * (2.0 * vec3f(next(&state), next(&state), next(&state)) - 1.0);
        let direction = aim - origin + shift;
        if any(abs(origin - centre) >= vec3f(half_size)) {
            continue;
        }
        rays++;

        var hits = 0u;
        for(var index = 0i; index < triangle_count; index++) {
            let span = box_ray_interval_conservative_3d(
                    boxes[index],
                    origin,
                    direction,
                    0.0,
                    1000.0,
                );
            if span.x > span.y {
                skipped++;
                continue;
            }
            let t = corners[index];
            hits += select(
                    0u,
                    1u,
                    triangle_ray_intersection(t[0], t[1], t[2], origin, direction, 0.0, 1000.0).hit,
                );
        }
        leaks += select(0u, 1u, hits == 0u);
    }
    return vec3(rays >= 7000u, leaks == 0u, skipped * 3u >= rays * u32(triangle_count));
}

// Shoot rays from inside the mesh at its edges and corners, skipping every
// triangle whose padded box the ray misses. Each ray must still hit something.
// At least a third of the triangles must be skipped, so the boxes matter.
//
// The rays start much closer to the surface than the size of a triangle. That is
// where missing padding shows: a ray can pass just outside the box of the only
// triangle that reports a hit.
@expects(vec3<bool>(true))
fn test_triangle_ray_box_padding_closed_mesh_far() -> vec3<bool> {
    var state = 6160u;
    let centre = vec3f(f32(40i));
    let half_size = 0.5 * f32(cells);
    let origins = Box_3d_f32(centre - half_size, centre + half_size);

    // Build every triangle and its padded box once.
    var corners: array<array<vec3f, 3>, triangle_count>;
    var boxes: array<Box_3d_f32, triangle_count>;
    for(var index = 0i; index < triangle_count; index++) {
        let square = index / 2i;
        let f = square / (cells * cells);
        let x = square % cells;
        let y = (square / cells) % cells;
        let a = mesh_corner(face_corner(f, x, y), 40i);
        let b = mesh_corner(face_corner(f, x + (index % 2i), y + 1i - (index % 2i)), 40i);
        let c = mesh_corner(face_corner(f, x + 1i, y + 1i), 40i);
        let bounds = box_expand_3d_f32(box_expand_3d_f32(box_from_point_3d_f32(a), b), c);
        corners[index] = array(a, b, c);
        boxes[index] = box_pad_3d(bounds, vec3f(triangle_ray_box_padding(bounds, origins)));
    }

    var rays = 0u;
    var leaks = 0u;
    var skipped = 0u;
    for(var i = 0u; i < 8192u; i++) {
        // Aim along a side of a random square. Of every four rays, one aims
        // exactly at a corner and one along a diagonal.
        let face = i32(6.0 * next(&state));
        let u = i32(f32(cells) * next(&state));
        let v = i32(f32(cells) * next(&state));
        let start = mesh_corner(face_corner(face, u, v), 40i);
        let end = mesh_corner(face_corner(face, u + 1i, v + select(0i, 1i, i % 4u == 1u)), 40i);
        let along = select(next(&state), 0.0, i % 4u == 0u);
        let aim = start + along * (end - start);

        // Start at 1/512 to 1/8192 of the way from the surface to a random
        // point inside, and shift the aim by less than the rounding error of
        // the triangle test. Leave out origins that round onto the surface.
        let inside = centre
            + half_size * (2.0 * vec3f(next(&state), next(&state), next(&state)) - 1.0);
        let origin = mix(aim, inside, exp2(-9.0 - f32((i / 4u) % 5u)));
        let shift = 3e-8 * (2.0 * vec3f(next(&state), next(&state), next(&state)) - 1.0);
        let direction = aim - origin + shift;
        if any(abs(origin - centre) >= vec3f(half_size)) {
            continue;
        }
        rays++;

        var hits = 0u;
        for(var index = 0i; index < triangle_count; index++) {
            let span = box_ray_interval_conservative_3d(
                    boxes[index],
                    origin,
                    direction,
                    0.0,
                    1000.0,
                );
            if span.x > span.y {
                skipped++;
                continue;
            }
            let t = corners[index];
            hits += select(
                    0u,
                    1u,
                    triangle_ray_intersection(t[0], t[1], t[2], origin, direction, 0.0, 1000.0).hit,
                );
        }
        leaks += select(0u, 1u, hits == 0u);
    }
    return vec3(rays >= 7000u, leaks == 0u, skipped * 3u >= rays * u32(triangle_count));
}
