// Generated from src/shaders/geom/marching_mesh.test.wesl.j2. Do not edit.
// Whole contours and surfaces. Connections are checked exactly, through the
// integer vertex ids of the module guide. Positions are checked separately,
// with tolerances. One invocation visits the cells in order, so a running total
// stands in for the device scan.

import nibe_gpu::hash::integer::lowbias32;
import nibe_gpu::memory::index::{flatten_2d, flatten_3d};
import nibe_gpu::geom::marching::{
    marching_case_2d,
    marching_case_3d,
    marching_corner_2d,
    marching_corner_3d,
    marching_edge_2d,
    marching_edge_3d,
    marching_segment_count,
    marching_segment_edges,
    marching_triangle_count,
    marching_triangle_edges,
    marching_vertex_2d,
    marching_vertex_3d
};

// Samples per axis, and their number in 3D.
const side = 11u;
const cube = 1331u;

// Two evaluations of one vertex may differ by this much. Coordinates are below
// 16, where one ULP is 9.5e-7. Each evaluation rounds the sum by up to one ULP
// and the crossing by up to 3.5 ULP of a value below 1, or 2.1e-7.
const same_point = 2.4e-6;

// Vertex id of each primitive corner, in output order.
@group(1) @binding(0)
var<storage, read_write> ids: array<u32>;

// Position bits of each vertex id, three words each. Filled with all ones.
@group(1) @binding(1)
var<storage, read_write> positions: array<u32>;

// Bits of the field at each grid point, evaluated once.
@group(1) @binding(2)
var<storage, read_write> samples: array<u32>;

struct Mesh {
    // Number of primitive corners written.
    corners: u32,
    // Corners placed away from an earlier use of the same id.
    moved: u32,
}

fn grid_point(index: u32) -> vec3u {
    return vec3u(index % side, (index / side) % side, index / (side * side));
}

fn sample_at(p: vec3u) -> f32 {
    return bitcast<f32>(samples[flatten_3d(p, vec3u(side))]);
}

// Every field is outside on the outermost samples.
fn fill_sphere() {
    for(var index = 0u; index < cube; index++) {
        let distance = length(vec3f(grid_point(index)) - vec3f(5.1, 4.9, 5.05)) - 4.3;
        samples[index] = bitcast<u32>(distance);
    }
}

// Integers, so that samples on the sphere of radius 3 are exactly zero.
fn fill_tied_sphere() {
    for(var index = 0u; index < cube; index++) {
        let d = vec3f(grid_point(index)) - vec3f(5.0);
        samples[index] = bitcast<u32>(dot(d, d) - 9.0);
    }
}

// Unrelated values on 5 by 5 by 5 samples. A larger `offset` puts more inside.
fn fill_scrambled(seed: u32, offset: f32) {
    for(var index = 0u; index < cube; index++) {
        let p = grid_point(index);
        let filled = all(p >= vec3u(1u)) && all(p <= vec3u(5u));
        let value = f32(lowbias32(index + seed) & 1023u) - offset;
        samples[index] = bitcast<u32>(select(1.0, value, filled));
    }
}

fn position(id: u32) -> vec3f {
    return bitcast<vec3f>(
            vec3u(positions[3u * id], positions[3u * id + 1u], positions[3u * id + 2u]),
        );
}

// Stores the first position of each id. Returns true if a later one is away
// from it.
fn place(id: u32, point: vec3f) -> bool {
    if positions[3u * id] != 0xffffffffu {
        return any(abs(position(id) - point) > vec3f(same_point));
    }
    let bits = bitcast<vec3u>(point);
    positions[3u * id] = bits.x;
    positions[3u * id + 1u] = bits.y;
    positions[3u * id + 2u] = bits.z;
    return false;
}

fn build_surface() -> Mesh {
    var mesh = Mesh();
    for(var index = 0u; index < cube; index++) {
        let cell = grid_point(index);
        if any(cell == vec3u(side - 1u)) {
            continue;
        }

        var lower = vec4f(0.0);
        var upper = vec4f(0.0);
        for(var c = 0u; c < 4u; c++) {
            lower[c] = sample_at(cell + marching_corner_3d(c));
            upper[c] = sample_at(cell + marching_corner_3d(c + 4u));
        }
        let cell_case = marching_case_3d(lower, upper, 0.0);
        let count = marching_triangle_count(cell_case);
        for(var i = 0u; i < count; i++) {
            let edges = marching_triangle_edges(cell_case, i);
            for(var k = 0u; k < 3u; k++) {
                let edge = marching_edge_3d(edges[k]);
                let id = 3u * flatten_3d(cell + marching_corner_3d(edge.low), vec3u(side))
                    + edge.axis;
                ids[mesh.corners + 3u * i + k] = id;
                mesh.moved += u32(place(id, marching_vertex_3d(cell, edges[k], lower, upper, 0.0)));
            }
        }
        mesh.corners += 3u * count;
    }
    return mesh;
}

fn next_corner(i: u32) -> u32 {
    return select(i + 1u, i - 2u, i % 3u == 2u);
}

// Counts triangle sides that are not used once in each direction.
fn unpaired_sides(corners: u32) -> u32 {
    var bad = 0u;
    for(var i = 0u; i < corners; i++) {
        let a = ids[i];
        let b = ids[next_corner(i)];
        var same = 0u;
        var opposite = 0u;
        for(var j = 0u; j < corners; j++) {
            let c = ids[j];
            let d = ids[next_corner(j)];
            same += u32(a == c && b == d);
            opposite += u32(a == d && b == c);
        }
        bad += u32(same != 1u || opposite != 1u);
    }
    return bad;
}

// The helpers below use the signs of the samples alone, not the module.

// Points past the grid are outside.
fn inside(p: vec3u) -> bool {
    let nearest = sample_at(min(p, vec3u(side - 1u)));
    return all(p < vec3u(side)) && nearest < 0.0;
}

// Grid edges between an inside and an outside sample: the mesh's vertices.
fn crossed_grid_edges() -> u32 {
    var count = 0u;
    for(var index = 0u; index < cube; index++) {
        let p = grid_point(index);
        for(var axis = 0u; axis < 3u; axis++) {
            let next = p + vec3u(vec3u(0u, 1u, 2u) == vec3u(axis));
            count += u32(next[axis] < side && inside(p) != inside(next));
        }
    }
    return count;
}

// Number of groups of inside corners joined along the edges of a cell.
fn corner_groups(corners: u32) -> i32 {
    var groups = 0i;
    var left = corners;
    for(var i = 0u; i < 4u && left != 0u; i++) {
        var group = left & (~left + 1u);

        // No two corners of a cell are more than seven edges apart.
        for(var step = 0u; step < 7u; step++) {
            let along_x = ((group & 0x55u) << 1u) | ((group & 0xaau) >> 1u);
            let along_y = ((group & 0x33u) << 2u) | ((group & 0xccu) >> 2u);
            let along_z = ((group & 0x0fu) << 4u) | ((group & 0xf0u) >> 4u);
            group |= (along_x | along_y | along_z) & corners;
        }
        left &= ~group;
        groups++;
    }
    return groups;
}

// Euler characteristic of the inside region when it is joined along grid edges
// only: inside samples, minus edges, plus squares with every corner inside,
// plus a term per cell. Each group of inside corners is one solid piece of its
// cell, with a characteristic of 1. The term is what those pieces add to the
// corners, edges and squares on the cell's surface.
fn inside_characteristic() -> i32 {
    var total = 0i;
    for(var index = 0u; index < cube; index++) {
        let p = grid_point(index);
        var corners = 0u;
        for(var c = 0u; c < 8u; c++) {
            corners |= u32(inside(p + vec3u(c & 1u, (c >> 1u) & 1u, c >> 2u))) << c;
        }

        // Samples, edges and squares that start at `p`.
        total += i32(corners & 1u);
        total -= i32((corners & 3u) == 3u) + i32((corners & 5u) == 5u)
            + i32((corners & 17u) == 17u);
        total += i32((corners & 15u) == 15u) + i32((corners & 51u) == 51u)
            + i32((corners & 85u) == 85u);

        // All edges and squares of the cell.
        let edges =
            countOneBits(corners & (corners >> 1u) & 0x55u)
            + countOneBits(corners & (corners >> 2u) & 0x33u)
            + countOneBits(corners & (corners >> 4u) & 0x0fu);
        let squares =
            u32((corners & 0x55u) == 0x55u) + u32((corners & 0xaau) == 0xaau)
            + u32((corners & 0x33u) == 0x33u) + u32((corners & 0xccu) == 0xccu)
            + u32((corners & 0x0fu) == 0x0fu) + u32((corners & 0xf0u) == 0xf0u);
        total += corner_groups(corners) - (i32(countOneBits(corners)) - i32(edges) + i32(squares));
    }
    return total;
}

// Unpaired sides, moved vertices, and the Euler characteristic of a closed
// triangle mesh, V - F / 2, which is 2 for one sphere.

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec3u(0u, 0u, 2u))
fn test_marching_sphere_is_closed() -> vec3u {
    fill_sphere();
    let mesh = build_surface();
    return vec3u(
            unpaired_sides(mesh.corners),
            mesh.moved,
            crossed_grid_edges() - mesh.corners / 6u,
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec3u(0u, 0u, 2u))
fn test_marching_tied_sphere_is_closed() -> vec3u {
    fill_tied_sphere();
    let mesh = build_surface();
    return vec3u(
            unpaired_sides(mesh.corners),
            mesh.moved,
            crossed_grid_edges() - mesh.corners / 6u,
        );
}

// Random signs reach the ambiguous faces that a sphere never does, at several
// densities. The surface around a region has twice its Euler characteristic, so
// a closed mesh that joins the wrong parts gives a nonzero third component. The
// last component is 1 when there are triangles.

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_77_has_expected_topology() -> vec4i {
    fill_scrambled(77u, 511.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_2100_has_expected_topology() -> vec4i {
    fill_scrambled(2100u, 511.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_4300_has_expected_topology() -> vec4i {
    fill_scrambled(4300u, 400.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_6500_has_expected_topology() -> vec4i {
    fill_scrambled(6500u, 300.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_8700_has_expected_topology() -> vec4i {
    fill_scrambled(8700u, 650.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4i(0i, 0i, 0i, 1i))
fn test_marching_scrambled_field_10900_has_expected_topology() -> vec4i {
    fill_scrambled(10900u, 750.5);
    let mesh = build_surface();
    let surface = i32(crossed_grid_edges()) - i32(mesh.corners / 6u);
    let excess = surface - 2i * inside_characteristic();
    return vec4i(
            i32(unpaired_sides(mesh.corners)),
            i32(mesh.moved),
            excess,
            i32(mesh.corners > 0u),
        );
}

// The field is a convex distance, so linear crossings lie inside the sphere, by
// at most 1 / (8 * 3.3) = 0.038. A point of a triangle with vertices at radius
// at least r and sides of at most sqrt(3) is at radius at least sqrt(r^2 - 1).
// So the volume is between that of a sphere of radius 4.143, 0.894 of the
// exact volume, and the exact volume. Inward triangles would make it negative.
@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec2<bool>(true))
fn test_marching_sphere_volume() -> vec2<bool> {
    fill_sphere();
    let mesh = build_surface();
    var volume = 0.0;
    for(var i = 0u; i < mesh.corners; i += 3u) {
        let a = position(ids[i]) - vec3f(5.0);
        let b = position(ids[i + 1u]) - vec3f(5.0);
        let c = position(ids[i + 2u]) - vec3f(5.0);
        volume += dot(a, cross(b, c)) / 6.0;
    }
    let exact = 4.0 / 3.0 * 3.14159265 * 4.3 * 4.3 * 4.3;
    return vec2<bool>(volume > 0.89 * exact, volume < exact);
}

// (8, 5, 5) and (7, 7, 6) are on the sphere of radius 3 around (5, 5, 5), so
// every vertex on their crossed edges is exactly there. Reports the number of
// such vertices and how many are elsewhere: (8, 5, 5) has one inside
// neighbour and (7, 7, 6) has three.
@buffer(ids, 20000u, 0u)
@buffer(positions, 11979u, 0xffffffffu)
@buffer(samples, 1331u, 0u)
@expects(vec4u(1u, 0u, 3u, 0u))
fn test_marching_equal_samples_hold_their_vertices() -> vec4u {
    fill_tied_sphere();
    build_surface();
    var result = vec4u(0u);
    for(var i = 0u; i < 2u; i++) {
        let tied = select(vec3u(7u, 7u, 6u), vec3u(8u, 5u, 5u), i == 0u);
        for(var axis = 0u; axis < 3u; axis++) {
            let step = vec3u(vec3u(0u, 1u, 2u) == vec3u(axis));
            for(var end = 0u; end < 2u; end++) {
                let id = 3u * flatten_3d(tied - end * step, vec3u(side)) + axis;
                if positions[3u * id] == 0xffffffffu {
                    continue;
                }
                result[2u * i] += 1u;
                result[2u * i + 1u] += u32(any(position(id) != vec3f(tied)));
            }
        }
    }
    return result;
}

// Contour of a disc: segments that are not followed by exactly one other,
// moved vertices, and whether the enclosed area is as expected. Crossings lie
// at most 0.038 inside the circle and chords of at most sqrt(2) at most 0.06
// further in, so the area is between 0.955 of the exact area and all of it.
// Clockwise contours would make it negative.
@buffer(ids, 1000u, 0u)
@buffer(positions, 1000u, 0xffffffffu)
@buffer(samples, 121u, 0u)
@expects(vec4u(0u, 0u, 1u, 1u))
fn test_marching_disc_contour() -> vec4u {
    let dims = vec2u(side);
    for(var index = 0u; index < side * side; index++) {
        let p = vec2f(vec2u(index % side, index / side));
        samples[index] = bitcast<u32>(length(p - vec2f(5.1, 4.9)) - 4.3);
    }

    var ends = 0u;
    var moved = 0u;
    var area = 0.0;
    for(var index = 0u; index < 100u; index++) {
        let cell = vec2u(index % 10u, index / 10u);
        var corners = vec4f(0.0);
        for(var c = 0u; c < 4u; c++) {
            corners[c] = bitcast<f32>(samples[flatten_2d(cell + marching_corner_2d(c), dims)]);
        }
        let cell_case = marching_case_2d(corners, 0.0);
        for(var i = 0u; i < marching_segment_count(cell_case); i++) {
            let edges = marching_segment_edges(cell_case, i);
            var points = array<vec2f, 2>();
            for(var k = 0u; k < 2u; k++) {
                let edge = marching_edge_2d(edges[k]);
                let id = 2u * flatten_2d(cell + marching_corner_2d(edge.low), dims) + edge.axis;
                points[k] = marching_vertex_2d(cell, edges[k], corners, 0.0);
                moved += u32(place(id, vec3f(points[k], 0.0)));
                ids[ends] = id;
                ends++;
            }
            let a = points[0] - vec2f(5.0);
            let b = points[1] - vec2f(5.0);
            area += 0.5 * (a.x * b.y - a.y * b.x);
        }
    }

    var loose = 0u;
    for(var i = 0u; i < ends; i++) {
        var starts_here = 0u;
        var ends_here = 0u;
        for(var j = 0u; j < ends; j += 2u) {
            starts_here += u32(ids[j] == ids[i]);
            ends_here += u32(ids[j + 1u] == ids[i]);
        }
        loose += u32(starts_here != 1u || ends_here != 1u);
    }
    let exact = 3.14159265 * 4.3 * 4.3;
    return vec4u(loose, moved, u32(area > 0.955 * exact), u32(area < exact));
}
