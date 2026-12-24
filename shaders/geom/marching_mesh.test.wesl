// Generated from src/shaders/geom/marching_mesh.test.wesl.j2. Do not edit.
// Check whole contours and surfaces. Integer vertex IDs from the module guide
// let us check connections exactly, while positions allow for rounding. A
// single invocation visits cells in order, so a running count gives the offsets
// a device scan would produce.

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

// Grid width and total 3D sample count.
const side = 11u;
const cube = 1331u;

// Allow for two independent evaluations of a shared vertex. Below 16, adding
// the crossing costs at most one ULP (9.5e-7). The crossing itself can cost
// another 3.5 ULP below 1 (2.1e-7) per evaluation.
const same_point = 2.4e-6;

// Store one vertex ID per segment or triangle corner in output order.
@group(1) @binding(0)
var<storage, read_write> ids: array<u32>;

// Reserve three words per ID for position bits. All ones mark unused entries.
@group(1) @binding(1)
var<storage, read_write> positions: array<u32>;

// Evaluate the field once per grid point and store its bits.
@group(1) @binding(2)
var<storage, read_write> samples: array<u32>;

struct Mesh {
    // Count all emitted corners, including repeated IDs.
    corners: u32,
    // Count positions that disagree with an earlier use of the same ID.
    moved: u32,
}

fn grid_point(index: u32) -> vec3u {
    return vec3u(index % side, (index / side) % side, index / (side * side));
}

fn sample_at(p: vec3u) -> f32 {
    return bitcast<f32>(samples[flatten_3d(p, vec3u(side))]);
}

// Keep the outer layer outside so every surface closes within the grid.
fn fill_sphere() {
    for(var index = 0u; index < cube; index++) {
        let distance = length(vec3f(grid_point(index)) - vec3f(5.1, 4.9, 5.05)) - 4.3;
        samples[index] = bitcast<u32>(distance);
    }
}

// Integer arithmetic gives exact zeros on the sphere of radius 3.
fn fill_tied_sphere() {
    for(var index = 0u; index < cube; index++) {
        let d = vec3f(grid_point(index)) - vec3f(5.0);
        samples[index] = bitcast<u32>(dot(d, d) - 9.0);
    }
}

// Vary the field independently across 5 by 5 by 5 samples. Raising `offset`
// puts more samples inside.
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

// Record each ID's first position and flag later positions that stray too far.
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

// Count sides missing exactly one use in each direction.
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

// Derive expected connections independently from sample signs.

// Treat all points beyond the grid as outside.
fn inside(p: vec3u) -> bool {
    let nearest = sample_at(min(p, vec3u(side - 1u)));
    return all(p < vec3u(side)) && nearest < 0.0;
}

// Count one vertex per grid edge whose endpoints have opposite inside flags.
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

// Count connected groups of inside corners using only cell edges.
fn corner_groups(corners: u32) -> i32 {
    var groups = 0i;
    var left = corners;
    for(var i = 0u; i < 4u && left != 0u; i++) {
        var group = left & (~left + 1u);

        // Seven edge steps suffice to reach any connected corner among eight.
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

// Compute the Euler characteristic of the region connected along grid edges.
// Count inside samples, subtract inside edges and add fully inside squares.
// Then correct each cell's boundary count so each connected group of inside
// corners contributes 1 for its solid piece.
fn inside_characteristic() -> i32 {
    var total = 0i;
    for(var index = 0u; index < cube; index++) {
        let p = grid_point(index);
        var corners = 0u;
        for(var c = 0u; c < 8u; c++) {
            corners |= u32(inside(p + vec3u(c & 1u, (c >> 1u) & 1u, c >> 2u))) << c;
        }

        // Count only samples, edges and squares starting at `p`.
        total += i32(corners & 1u);
        total -= i32((corners & 3u) == 3u) + i32((corners & 5u) == 5u)
            + i32((corners & 17u) == 17u);
        total += i32((corners & 15u) == 15u) + i32((corners & 51u) == 51u)
            + i32((corners & 85u) == 85u);

        // Include every edge and square on this cell's boundary.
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

// Report unpaired sides, inconsistent positions and the closed mesh's Euler
// characteristic. For triangles this is V - F / 2, equal to 2 for one sphere.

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

// Random signs at several densities create diagonal ambiguities absent on a
// sphere. A closed boundary has twice the Euler characteristic of its interior.
// A discrepancy in the third component detects incorrect connections. The last
// component is 1 for a nonempty mesh.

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

// Convexity puts linear crossings at most 1 / (8 * 3.3) = 0.038 inside the
// sphere. Vertex radii of at least r and sides no longer than sqrt(3) keep the
// entire triangle at radius sqrt(r^2 - 1) or greater. Thus volume ranges from
// that of a sphere of radius 4.143 (0.894 of the exact volume) to the exact
// volume. Inward winding gives negative volume.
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

// On the sphere of radius 3 centred at (5, 5, 5), (8, 5, 5) has one inside
// neighbour and (7, 7, 6) has three. Count crossings on those edges and how
// many miss the exact sample position.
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

// For a disc, count segments without exactly one successor and vertices with
// inconsistent positions. Check signed area too. Crossings fall at most 0.038
// inside the circle. Chords of length at most sqrt(2) reach at most 0.06
// farther in. Expect 0.955 to 1 times the exact area. Clockwise winding gives
// negative area.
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
