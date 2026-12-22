// Generated from src/shaders/geom/marching_cubes.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::geom::marching::{
    marching_case_3d,
    marching_corner_3d,
    marching_edge_3d,
    marching_segment_count,
    marching_segment_edges,
    marching_triangle_count,
    marching_triangle_edges,
    marching_vertex_3d
};

fn is_inside(cell_case: u32, corner: u32) -> bool {
    return ((cell_case >> corner) & 1u) == 1u;
}

fn is_crossed(cell_case: u32, edge: u32) -> bool {
    let along = marching_edge_3d(edge);
    return is_inside(cell_case, along.low) != is_inside(cell_case, along.high);
}

// The inside corner of a crossed edge.
fn inside_corner(cell_case: u32, edge: u32) -> u32 {
    let along = marching_edge_3d(edge);
    return select(along.high, along.low, is_inside(cell_case, along.low));
}

fn midpoint(edge: u32) -> vec3f {
    let along = marching_edge_3d(edge);
    return 0.5 * vec3f(marching_corner_3d(along.low) + marching_corner_3d(along.high));
}

// True if the edge lies in the face at `side` (0 or 1) of `axis`.
fn on_face(edge: u32, axis: u32, side: u32) -> bool {
    let along = marching_edge_3d(edge);
    return ((along.low >> axis) & 1u) == side && ((along.high >> axis) & 1u) == side;
}

fn share_a_face(a: u32, b: u32) -> bool {
    for(var face = 0u; face < 6u; face++) {
        if on_face(a, face >> 1u, face & 1u) && on_face(b, face >> 1u, face & 1u) {
            return true;
        }
    }
    return false;
}

// Position of the edge among the four edges of a face, the same for both cells
// that share the face.
fn face_slot(edge: u32, axis: u32, side: u32) -> u32 {
    var slot = 0u;
    for(var other = 0u; other < edge; other++) {
        slot += u32(on_face(other, axis, side));
    }
    return slot;
}

// Bit `4 * from + to` is set for each triangle side in the face that runs from
// slot `from` to slot `to`. Bit 31 is set if a side is repeated.
fn face_sides(cell_case: u32, axis: u32, side: u32) -> u32 {
    var sides = 0u;
    for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
        let edges = marching_triangle_edges(cell_case, i);
        for(var k = 0u; k < 3u; k++) {
            let a = edges[k];
            let b = edges[(k + 1u) % 3u];
            if on_face(a, axis, side) && on_face(b, axis, side) {
                let bit = 1u << (4u * face_slot(a, axis, side) + face_slot(b, axis, side));
                sides |= bit | select(0u, 0x80000000u, (sides & bit) != 0u);
            }
        }
    }
    return sides;
}

fn reverse_sides(sides: u32) -> u32 {
    var reversed = sides & 0x80000000u;
    for(var from_slot = 0u; from_slot < 4u; from_slot++) {
        for(var to_slot = 0u; to_slot < 4u; to_slot++) {
            let bit = (sides >> (4u * from_slot + to_slot)) & 1u;
            reversed |= bit << (4u * to_slot + from_slot);
        }
    }
    return reversed;
}

// Times that a triangle of the case has a side from `a` to `b`.
fn count_side(cell_case: u32, a: u32, b: u32) -> u32 {
    var count = 0u;
    for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
        let edges = marching_triangle_edges(cell_case, i);
        count += u32(edges.x == a && edges.y == b);
        count += u32(edges.y == a && edges.z == b);
        count += u32(edges.z == a && edges.x == b);
    }
    return count;
}

@expects(array<u32, 8>(1u, 2u, 4u, 8u, 16u, 32u, 64u, 128u))
fn test_marching_case_3d_corner_bits() -> array<u32, 8> {
    var cases = array<u32, 8>();
    for(var corner = 0u; corner < 8u; corner++) {
        let lower = select(vec4f(1.0), vec4f(-1.0), vec4u(0u, 1u, 2u, 3u) == vec4u(corner));
        let upper = select(vec4f(1.0), vec4f(-1.0), vec4u(4u, 5u, 6u, 7u) == vec4u(corner));
        cases[corner] = marching_case_3d(lower, upper, 0.0);
    }
    return cases;
}

@expects(vec2u(0x42u, 0u))
fn test_marching_case_3d_equal_is_outside() -> vec2u {
    return vec2u(
            marching_case_3d(vec4f(3.0, 2.0, 4.0, 3.0), vec4f(3.0, 5.0, 1.0, 3.0), 3.0),
            marching_case_3d(vec4f(3.0), vec4f(3.0), 3.0),
        );
}

// Each corner as decimal digits: x, y, z.
@expects(array<u32, 8>(0u, 100u, 10u, 110u, 1u, 101u, 11u, 111u))
fn test_marching_corner_3d() -> array<u32, 8> {
    var digits = array<u32, 8>();
    for(var corner = 0u; corner < 8u; corner++) {
        digits[corner] = dot(marching_corner_3d(corner), vec3u(100u, 10u, 1u));
    }
    return digits;
}

// Each edge as decimal digits: axis, low corner, high corner.
@expects(array<u32, 12>(1u, 23u, 45u, 67u, 102u, 113u, 146u, 157u, 204u, 215u, 226u, 237u))
fn test_marching_edge_3d() -> array<u32, 12> {
    var digits = array<u32, 12>();
    for(var edge = 0u; edge < 12u; edge++) {
        let along = marching_edge_3d(edge);
        digits[edge] = 100u * along.axis + 10u * along.low + along.high;
    }
    return digits;
}

@expects(vec4u(0u, 1u, 1u, 0u))
fn test_marching_triangle_count_simple_cases() -> vec4u {
    return vec4u(
            marching_triangle_count(0u),
            marching_triangle_count(0x01u),
            marching_triangle_count(0x7fu),
            marching_triangle_count(255u),
        );
}

// Only corner 0 is inside, so the triangle faces (1, 1, 1).
@expects(vec3f(0.25))
fn test_marching_single_corner_faces_outward() -> vec3f {
    let edges = marching_triangle_edges(1u, 0u);
    let a = midpoint(edges.x);
    return cross(midpoint(edges.y) - a, midpoint(edges.z) - a);
}

// Bit `e` of a mask is set for each edge used or crossed. Reports the first
// case where they differ, or 256.
@expects(256u)
fn test_marching_triangles_use_crossed_edges() -> u32 {
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        var used = 0u;
        for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
            let edges = marching_triangle_edges(cell_case, i);
            used |= (1u << edges.x) | (1u << edges.y) | (1u << edges.z);
        }
        var crossed = 0u;
        for(var edge = 0u; edge < 12u; edge++) {
            crossed |= u32(is_crossed(cell_case, edge)) << edge;
        }
        if used != crossed {
            return cell_case;
        }
    }
    return 256u;
}

// With vertices at the edge midpoints, no triangle faces against the direction
// from inside to outside along any edge it touches, and it faces along at
// least one. Reports the triangles that break this and the cases without any.
@expects(vec2u(0u, 256u))
fn test_marching_triangles_face_outward() -> vec2u {
    var total = 0u;
    var good_cases = 0u;
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        var bad = 0u;
        for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
            let edges = marching_triangle_edges(cell_case, i);
            let a = midpoint(edges.x);
            let normal = cross(midpoint(edges.y) - a, midpoint(edges.z) - a);
            var facing = vec3f(0.0);
            for(var k = 0u; k < 3u; k++) {
                let along = marching_edge_3d(edges[k]);
                let direction = vec3f(marching_corner_3d(along.high))
                    - vec3f(marching_corner_3d(along.low));
                facing[k] = dot(normal, direction)
                    * select(-1.0, 1.0, is_inside(cell_case, along.low));
            }
            bad += u32(any(facing < vec3f(0.0)) || all(facing <= vec3f(0.0)));
        }
        total += bad;
        good_cases += u32(bad == 0u);
    }
    return vec2u(total, good_cases);
}

// Inside the cell, each side meets one triangle that uses it the other way.
// A side in a face of the cell is left for the neighbour. This also rejects
// diagonals and whole triangles that lie in a face. Reports the sides that
// break this and the cases without any.
@expects(vec2u(0u, 256u))
fn test_marching_triangle_sides_pair_within_cell() -> vec2u {
    var total = 0u;
    var good_cases = 0u;
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        var bad = 0u;
        for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
            let edges = marching_triangle_edges(cell_case, i);
            for(var k = 0u; k < 3u; k++) {
                let a = edges[k];
                let b = edges[(k + 1u) % 3u];
                bad += u32(count_side(cell_case, a, b) != 1u);
                bad += u32(count_side(cell_case, b, a) != select(1u, 0u, share_a_face(a, b)));
            }
        }
        total += bad;
        good_cases += u32(bad == 0u);
    }
    return vec2u(total, good_cases);
}

// Every pair of cases that agree on the four corners between them, along each
// axis. Their sides on that face match with opposite direction, and there is
// one for every two crossed edges. Reports the cases with a different number of
// sides, then the pairs that differ and that match: 16 for each of 256 cases.

@expects(vec3u(0u, 0u, 4096u))
fn test_marching_neighbours_match_across_x() -> vec3u {
    var result = vec3u(0u);
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        let sides = face_sides(cell_case, 0u, 1u);
        var crossed = 0u;
        for(var edge = 0u; edge < 12u; edge++) {
            crossed += u32(on_face(edge, 0u, 1u) && is_crossed(cell_case, edge));
        }
        result.x += u32(2u * countOneBits(sides) != crossed);

        // The shared corners are high along the axis here and low in the neighbour.
        let low_corners = 0x55u;
        let shared_corners = (cell_case >> 1u) & low_corners;
        for(var neighbour = 0u; neighbour < 256u; neighbour++) {
            if (neighbour & low_corners) == shared_corners {
                let matches = face_sides(neighbour, 0u, 0u) == reverse_sides(sides);
                result[select(1u, 2u, matches)] += 1u;
            }
        }
    }
    return result;
}

@expects(vec3u(0u, 0u, 4096u))
fn test_marching_neighbours_match_across_y() -> vec3u {
    var result = vec3u(0u);
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        let sides = face_sides(cell_case, 1u, 1u);
        var crossed = 0u;
        for(var edge = 0u; edge < 12u; edge++) {
            crossed += u32(on_face(edge, 1u, 1u) && is_crossed(cell_case, edge));
        }
        result.x += u32(2u * countOneBits(sides) != crossed);

        // The shared corners are high along the axis here and low in the neighbour.
        let low_corners = 0x33u;
        let shared_corners = (cell_case >> 2u) & low_corners;
        for(var neighbour = 0u; neighbour < 256u; neighbour++) {
            if (neighbour & low_corners) == shared_corners {
                let matches = face_sides(neighbour, 1u, 0u) == reverse_sides(sides);
                result[select(1u, 2u, matches)] += 1u;
            }
        }
    }
    return result;
}

@expects(vec3u(0u, 0u, 4096u))
fn test_marching_neighbours_match_across_z() -> vec3u {
    var result = vec3u(0u);
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        let sides = face_sides(cell_case, 2u, 1u);
        var crossed = 0u;
        for(var edge = 0u; edge < 12u; edge++) {
            crossed += u32(on_face(edge, 2u, 1u) && is_crossed(cell_case, edge));
        }
        result.x += u32(2u * countOneBits(sides) != crossed);

        // The shared corners are high along the axis here and low in the neighbour.
        let low_corners = 0x0fu;
        let shared_corners = (cell_case >> 4u) & low_corners;
        for(var neighbour = 0u; neighbour < 256u; neighbour++) {
            if (neighbour & low_corners) == shared_corners {
                let matches = face_sides(neighbour, 2u, 0u) == reverse_sides(sides);
                result[select(1u, 2u, matches)] += 1u;
            }
        }
    }
    return result;
}

// On a face whose inside corners are diagonal, each triangle side cuts off one
// of them: both of its edges end there. For each axis, counts the sides that
// do and, together, the ones that do not. Two faces per axis, two diagonals,
// 16 choices of the other corners and two sides each make 128.
@expects(vec4u(128u, 128u, 128u, 0u))
fn test_marching_saddle_faces_separate_inside_corners() -> vec4u {
    var sides = vec4u(0u);
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        for(var face = 0u; face < 6u; face++) {
            let axis = face >> 1u;
            let side = face & 1u;

            // All four edges are crossed only when the corners alternate.
            var crossed = 0u;
            for(var edge = 0u; edge < 12u; edge++) {
                crossed += u32(on_face(edge, axis, side) && is_crossed(cell_case, edge));
            }
            if crossed != 4u {
                continue;
            }

            for(var i = 0u; i < marching_triangle_count(cell_case); i++) {
                let edges = marching_triangle_edges(cell_case, i);
                for(var k = 0u; k < 3u; k++) {
                    let a = edges[k];
                    let b = edges[(k + 1u) % 3u];
                    if on_face(a, axis, side) && on_face(b, axis, side) {
                        let separate = inside_corner(cell_case, a) == inside_corner(cell_case, b);
                        sides[select(3u, axis, separate)] += 1u;
                    }
                }
            }
        }
    }
    return sides;
}

// The low z face of a cube holds the same segments as the square with its four
// corners, saddles included. Square edges 0 to 3 are the face's slots 0 to 3.
// Reports the cases that differ and that match.
@expects(vec2u(0u, 256u))
fn test_marching_cube_face_matches_square() -> vec2u {
    var cases = vec2u(0u);
    for(var cell_case = 0u; cell_case < 256u; cell_case++) {
        let square = cell_case & 15u;
        var expected = 0u;
        for(var i = 0u; i < marching_segment_count(square); i++) {
            let ends = marching_segment_edges(square, i);
            expected |= 1u << (4u * ends.x + ends.y);
        }
        cases[u32(face_sides(cell_case, 2u, 0u) == expected)] += 1u;
    }
    return cases;
}

// One edge along each axis, with crossings 1/4, 1/8 and 3/4 of the way. The
// first is in the lower samples, the second in the upper samples, and the last
// runs between them. One ULP is 1.9e-6 at these coordinates, and adding the
// crossing may be off by that much. The crossing itself adds at most 1.5e-7.
@expects(vec3<bool>(true))
fn test_marching_vertex_3d() -> vec3<bool> {
    let cell = vec3u(10u, 20u, 30u);
    let x = marching_vertex_3d(cell, 1u, vec4f(9.0, 9.0, -1.0, 3.0), vec4f(9.0), 0.0);
    let y = marching_vertex_3d(cell, 7u, vec4f(9.0), vec4f(9.0, 1.0, 9.0, 9.0), 2.0);
    let z = marching_vertex_3d(
            cell,
            9u,
            vec4f(9.0, 3.0, 9.0, 9.0),
            vec4f(9.0, -1.0, 9.0, 9.0),
            0.0,
        );
    return vec3<bool>(
            approx_eq_abs_vec3f(x, vec3f(10.25, 21.0, 30.0), 2.1e-6),
            approx_eq_abs_vec3f(y, vec3f(11.0, 20.125, 31.0), 2.1e-6),
            approx_eq_abs_vec3f(z, vec3f(11.0, 20.0, 30.75), 2.1e-6),
        );
}

// The last cell for which tied vertices are promised to coincide. Corner 1 is
// at x = 2^24 and equals the level. Its x, y and z edges start or end there.
@expects(
    array<f32, 9>(
        16777216.0,
        0.0,
        16777215.0,
        16777216.0,
        0.0,
        16777215.0,
        16777216.0,
        0.0,
        16777215.0,
    ),
)
fn test_marching_tied_vertices_coincide_at_coordinate_limit() -> array<f32, 9> {
    let cell = vec3u(16777215u, 0u, 16777215u);
    let lower = vec4f(-0.3, 0.7, -0.3, -0.3);
    let upper = vec4f(-0.3);
    let x = marching_vertex_3d(cell, 0u, lower, upper, 0.7);
    let y = marching_vertex_3d(cell, 5u, lower, upper, 0.7);
    let z = marching_vertex_3d(cell, 9u, lower, upper, 0.7);
    return array<f32, 9>(x.x, x.y, x.z, y.x, y.y, y.z, z.x, z.y, z.z);
}
