// Generated from src/shaders/geom/triangle_segment_crossing.test.wesl.j2. Do not edit.
// Checks the exact segment–triangle classification: crossings, touches at
// edges, corners and endpoints, coplanar segments, degenerate inputs, order
// independence, shared boundaries, and coordinates spanning 2^31 - 1.
// Results are `1` for a crossing, `0` for a touch and `-1` for apart.
import nibe_gpu::geom::triangle::triangle_segment_crossing_grid_i32;

// Base triangle in the plane z = 0, counter-clockwise seen from +z. A point
// `(x, y, 0)` lies inside it when x > 0, y > 0 and x + y < 8.
const tri_a = vec3i(0i, 0i, 0i);
const tri_b = vec3i(8i, 0i, 0i);
const tri_c = vec3i(0i, 8i, 0i);

// Classifies a segment against the base triangle.
fn base(p0: vec3i, p1: vec3i) -> i32 {
    return triangle_segment_crossing_grid_i32(tri_a, tri_b, tri_c, p0, p1);
}

// Cyclically permutes coordinates: `k = 0` keeps them, `k = 1` maps
// `(x, y, z)` to `(z, x, y)`, and `k = 2` to `(y, z, x)`. This keeps
// orientation, and moves the base triangle's plane normal to each axis.
fn rotated(v: vec3i, k: u32) -> vec3i {
    if k == 1u {
        return vec3i(v.z, v.x, v.y);
    }
    if k == 2u {
        return vec3i(v.y, v.z, v.x);
    }
    return v;
}

// Classifies a segment against the base triangle with all five points
// rotated by `k`.
fn base_rotated(p0: vec3i, p1: vec3i, k: u32) -> i32 {
    return triangle_segment_crossing_grid_i32(
            rotated(tri_a, k),
            rotated(tri_b, k),
            rotated(tri_c, k),
            rotated(p0, k),
            rotated(p1, k),
        );
}

// Crossings and misses through the plane.

// In order: a vertical crossing at `(2, 2)`, the same segment reversed, and
// an oblique crossing through `(2, 3, 0)`.
@expects(vec3i(1i, 1i, 1i))
fn test_triangle_segment_crossing_crosses() -> vec3i {
    return vec3i(
            base(vec3i(2i, 2i, -3i), vec3i(2i, 2i, 5i)),
            base(vec3i(2i, 2i, 5i), vec3i(2i, 2i, -3i)),
            base(vec3i(1i, 1i, -1i), vec3i(3i, 5i, 1i)),
        );
}

// In order: through the plane beside the hypotenuse, at `(5, 4)`; wholly
// above the plane; stopping one step short of the plane; and through the
// plane beside edge `a b`, at `(4, -1)`.
@expects(vec4i(-1i, -1i, -1i, -1i))
fn test_triangle_segment_crossing_apart() -> vec4i {
    return vec4i(
            base(vec3i(5i, 4i, -1i), vec3i(5i, 4i, 1i)),
            base(vec3i(2i, 2i, 1i), vec3i(2i, 2i, 5i)),
            base(vec3i(2i, 2i, -3i), vec3i(2i, 2i, -1i)),
            base(vec3i(4i, -1i, -1i), vec3i(4i, -1i, 1i)),
        );
}

// Touches at edges, corners and endpoints.

// In order: through edge `a b` at `(4, 0)`; through the hypotenuse at
// `(4, 4)`; obliquely through edge `c a` at `(0, 3)`; and through corner `b`.
@expects(vec4i(0i, 0i, 0i, 0i))
fn test_triangle_segment_crossing_edges_and_corners() -> vec4i {
    return vec4i(
            base(vec3i(4i, 0i, -1i), vec3i(4i, 0i, 1i)),
            base(vec3i(4i, 4i, -1i), vec3i(4i, 4i, 1i)),
            base(vec3i(-1i, 2i, -1i), vec3i(1i, 4i, 1i)),
            base(vec3i(8i, 0i, -2i), vec3i(8i, 0i, 3i)),
        );
}

// In order: an endpoint inside the triangle; an endpoint on edge `a b`
// with the segment leaning over the triangle; an endpoint at corner `c`;
// and an endpoint in the plane but outside the triangle.
@expects(vec4i(0i, 0i, 0i, -1i))
fn test_triangle_segment_crossing_endpoint_on_plane() -> vec4i {
    return vec4i(
            base(vec3i(2i, 2i, 0i), vec3i(2i, 2i, 5i)),
            base(vec3i(4i, 0i, 0i), vec3i(1i, 1i, 3i)),
            base(vec3i(-3i, 5i, -2i), vec3i(0i, 8i, 0i)),
            base(vec3i(9i, 9i, 0i), vec3i(2i, 2i, 5i)),
        );
}

// Coplanar segments, with the plane normal along each axis in turn.

// The returned array holds three results per segment, one for each rotation
// `k`. The segments are, in order: crossing edge `a b` into the interior;
// wholly inside; passing through the triangle from one side to the other;
// meeting only corner `a` along the line of edge `a b`; on the line of edge
// `a b` beyond `b`; and beside the hypotenuse, from `(9, 0)` to `(0, 9)`.
@expects(
    array<i32, 18>(0i, 0i, 0i, 0i, 0i, 0i, 0i, 0i, 0i, 0i, 0i, 0i, -1i, -1i, -1i, -1i, -1i, -1i),
)
fn test_triangle_segment_crossing_coplanar() -> array<i32, 18> {
    var results: array<i32, 18>;
    for(var k = 0u; k < 3u; k++) {
        results[k] = base_rotated(vec3i(2i, -2i, 0i), vec3i(2i, 2i, 0i), k);
        results[3u + k] = base_rotated(vec3i(1i, 1i, 0i), vec3i(2i, 3i, 0i), k);
        results[6u + k] = base_rotated(vec3i(-2i, 2i, 0i), vec3i(10i, 2i, 0i), k);
        results[9u + k] = base_rotated(vec3i(-3i, 0i, 0i), vec3i(0i, 0i, 0i), k);
        results[12u + k] = base_rotated(vec3i(9i, 0i, 0i), vec3i(12i, 0i, 0i), k);
        results[15u + k] = base_rotated(vec3i(9i, 0i, 0i), vec3i(0i, 9i, 0i), k);
    }
    return results;
}

// A triangle in a tilted plane: `a = 0`, `b = (16, 4, 8)`, `c = (4, 12, 20)`.
// Its points are `s * b + t * c`; `(5, 4, 7)` has `s = t = 1/4`, inside;
// `(10, 8, 14)` has `s = t = 1/2`, on edge `b c`; `(15, 12, 21)` and
// `(20, 16, 28)` lie beyond that edge. In order: coplanar from inside to
// outside; coplanar from outside to the edge; coplanar and wholly outside;
// and a crossing through `(5, 4, 7)` along the y axis.
@expects(vec4i(0i, 0i, -1i, 1i))
fn test_triangle_segment_crossing_tilted_plane() -> vec4i {
    let a = vec3i(0i);
    let b = vec3i(16i, 4i, 8i);
    let c = vec3i(4i, 12i, 20i);
    return vec4i(
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(5i, 4i, 7i), vec3i(15i, 12i, 21i)),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(15i, 12i, 21i), vec3i(10i, 8i, 14i)),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(15i, 12i, 21i), vec3i(20i, 16i, 28i)),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(5i, -6i, 7i), vec3i(5i, 14i, 7i)),
        );
}

// A segment lying exactly in a tilted triangle's plane and passing through
// the triangle. Rounding makes the floating-point segment test hit it, so
// the exact test must report the contact as a touch.
@expects(0i)
fn test_triangle_segment_crossing_coplanar_rounding_case() -> i32 {
    return triangle_segment_crossing_grid_i32(
            vec3i(-10i, 13i, 0i),
            vec3i(-2i, 3i, -4i),
            vec3i(4i, -5i, 4i),
            vec3i(-11i, 14i, 6i),
            vec3i(5i, -6i, -2i),
        );
}

// Degenerate segments and triangles.

// Zero-length segments: inside the triangle, on edge `a b`, above the
// triangle, and in its plane but outside.
@expects(vec4i(0i, 0i, -1i, -1i))
fn test_triangle_segment_crossing_zero_length() -> vec4i {
    return vec4i(
            base(vec3i(2i, 2i, 0i), vec3i(2i, 2i, 0i)),
            base(vec3i(3i, 0i, 0i), vec3i(3i, 0i, 0i)),
            base(vec3i(2i, 2i, 1i), vec3i(2i, 2i, 1i)),
            base(vec3i(6i, 6i, 0i), vec3i(6i, 6i, 0i)),
        );
}

// Triangles with collinear or coincident corners give `-1` even for
// segments through their corners. In order: collinear corners with a segment
// through the middle one, the same with a segment along their line, and all
// corners at one point with a segment through it.
@expects(vec3i(-1i, -1i, -1i))
fn test_triangle_segment_crossing_degenerate_triangles() -> vec3i {
    let a = vec3i(0i, 0i, 0i);
    let b = vec3i(4i, 0i, 0i);
    let c = vec3i(8i, 0i, 0i);
    return vec3i(
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(4i, 0i, -1i), vec3i(4i, 0i, 1i)),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(-1i, 0i, 0i), vec3i(9i, 0i, 0i)),
            triangle_segment_crossing_grid_i32(b, b, b, vec3i(4i, 0i, -1i), vec3i(4i, 0i, 1i)),
        );
}

// Order independence.

// Returns one of the six corner orders. Orders 0–2 cycle the starting
// corner; orders 3–5 also reverse the orientation.
fn ordered(p0: vec3i, p1: vec3i, p2: vec3i, order: u32) -> array<vec3i, 3> {
    var corners = array<vec3i, 3>(p0, p1, p2);
    let r = order % 3u;
    corners = array<vec3i, 3>(corners[r], corners[(r + 1u) % 3u], corners[(r + 2u) % 3u]);
    if order >= 3u {
        corners = array<vec3i, 3>(corners[0], corners[2], corners[1]);
    }
    return corners;
}

// Every corner order and both endpoint orders must give the result of the
// original order, for segments that cross, touch an edge, touch a corner,
// end on the triangle, lie in its plane, and miss. Returns the number of
// disagreements, followed by the six reference results, which must cover
// all three outcomes.
@expects(array<i32, 7>(0i, 1i, 0i, 0i, 0i, 0i, -1i))
fn test_triangle_segment_crossing_order_independent() -> array<i32, 7> {
    let a = vec3i(4i, -4i, 8i);
    let b = vec3i(20i, 4i, -4i);
    let c = vec3i(4i, 16i, 12i);
    // Vertical segments through `(a + b + 2c) / 4 = (8, 8, 7)`, inside;
    // through `(12, 10, 4)`, the midpoint of `b c`; and through corner `a`.
    // Then one ending at `(12, 0, 2)`, the midpoint of `a b`; one in the
    // plane from `a` through the midpoint of `b c` and beyond; and a vertical
    // one beside corner `c`.
    let p0 = array<vec3i, 6>(
            vec3i(8i, 8i, -3i),
            vec3i(12i, 10i, 0i),
            vec3i(4i, -4i, 0i),
            vec3i(12i, 0i, 2i),
            a,
            vec3i(0i, 24i, -20i),
        );
    let p1 = array<vec3i, 6>(
            vec3i(8i, 8i, 17i),
            vec3i(12i, 10i, 9i),
            vec3i(4i, -4i, 20i),
            vec3i(12i, 0i, 12i),
            vec3i(20i, 24i, 0i),
            vec3i(0i, 24i, 30i),
        );
    var results: array<i32, 7>;
    for(var s = 0u; s < 6u; s++) {
        let reference = triangle_segment_crossing_grid_i32(a, b, c, p0[s], p1[s]);
        results[s + 1u] = reference;
        for(var order = 0u; order < 6u; order++) {
            let corners = ordered(a, b, c, order);
            if triangle_segment_crossing_grid_i32(corners[0], corners[1], corners[2], p0[s], p1[s])
                != reference {
                results[0]++;
            }
            if triangle_segment_crossing_grid_i32(corners[0], corners[1], corners[2], p1[s], p0[s])
                != reference {
                results[0]++;
            }
        }
    }
    return results;
}

// Shared boundaries.

// A square at z = 0 split along diagonal `a c` into triangles `a b c` and
// `a c d`. Returns `(abc, acd)` for a segment through the diagonal at
// `(4, 4)`, then for one through `(6, 2)`, inside `a b c` only.
@expects(vec4i(0i, 0i, 1i, -1i))
fn test_triangle_segment_crossing_shared_edge() -> vec4i {
    let a = vec3i(0i, 0i, 0i);
    let b = vec3i(8i, 0i, 0i);
    let c = vec3i(8i, 8i, 0i);
    let d = vec3i(0i, 8i, 0i);
    let on_edge0 = vec3i(4i, 4i, -1i);
    let on_edge1 = vec3i(4i, 4i, 1i);
    let inside0 = vec3i(6i, 2i, -1i);
    let inside1 = vec3i(6i, 2i, 1i);
    return vec4i(
            triangle_segment_crossing_grid_i32(a, b, c, on_edge0, on_edge1),
            triangle_segment_crossing_grid_i32(a, c, d, on_edge0, on_edge1),
            triangle_segment_crossing_grid_i32(a, b, c, inside0, inside1),
            triangle_segment_crossing_grid_i32(a, c, d, inside0, inside1),
        );
}

// Four triangles around the square's centre `m = (4, 4, 0)`. A segment
// through `m` touches all four and crosses none.
@expects(vec4i(0i, 0i, 0i, 0i))
fn test_triangle_segment_crossing_shared_corner() -> vec4i {
    let a = vec3i(0i, 0i, 0i);
    let b = vec3i(8i, 0i, 0i);
    let c = vec3i(8i, 8i, 0i);
    let d = vec3i(0i, 8i, 0i);
    let m = vec3i(4i, 4i, 0i);
    let p0 = vec3i(3i, 5i, -2i);
    let p1 = vec3i(5i, 3i, 2i);
    return vec4i(
            triangle_segment_crossing_grid_i32(a, b, m, p0, p1),
            triangle_segment_crossing_grid_i32(b, c, m, p0, p1),
            triangle_segment_crossing_grid_i32(c, d, m, p0, p1),
            triangle_segment_crossing_grid_i32(d, a, m, p0, p1),
        );
}

// The square split along diagonal `a c` as above. Returns `(abc, acd)`
// for a segment ending exactly on the diagonal at `(4, 4, 0)`, then for a
// segment lying in the plane along the whole diagonal and beyond both ends.
@expects(vec4i(0i, 0i, 0i, 0i))
fn test_triangle_segment_crossing_shared_edge_contacts() -> vec4i {
    let a = vec3i(0i, 0i, 0i);
    let b = vec3i(8i, 0i, 0i);
    let c = vec3i(8i, 8i, 0i);
    let d = vec3i(0i, 8i, 0i);
    let end0 = vec3i(1i, 6i, 3i);
    let end1 = vec3i(4i, 4i, 0i);
    let along0 = vec3i(-2i, -2i, 0i);
    let along1 = vec3i(10i, 10i, 0i);
    return vec4i(
            triangle_segment_crossing_grid_i32(a, b, c, end0, end1),
            triangle_segment_crossing_grid_i32(a, c, d, end0, end1),
            triangle_segment_crossing_grid_i32(a, b, c, along0, along1),
            triangle_segment_crossing_grid_i32(a, c, d, along0, along1),
        );
}

// Six triangles in a tilted plane share the centre `m = (5, -3, 7)`. The
// ring corners are `m + i * (3, 1, 1) + j * (1, 3, -1)` for `(i, j)` in
// counter-clockwise order. A segment from `m - (1, 2, 5)` to
// `m + (1, 2, 5)` passes through `m` across the plane, so it touches every
// triangle and crosses none.
@expects(array<i32, 6>(0i, 0i, 0i, 0i, 0i, 0i))
fn test_triangle_segment_crossing_tilted_fan() -> array<i32, 6> {
    let m = vec3i(5i, -3i, 7i);
    let ring = array<vec3i, 6>(
            vec3i(11i, -1i, 9i),
            vec3i(10i, 4i, 6i),
            vec3i(4i, 2i, 4i),
            vec3i(-1i, -5i, 5i),
            vec3i(0i, -10i, 8i),
            vec3i(6i, -8i, 10i),
        );
    let p0 = m - vec3i(1i, 2i, 5i);
    let p1 = m + vec3i(1i, 2i, 5i);
    var results: array<i32, 6>;
    for(var i = 0u; i < 6u; i++) {
        results[i] = triangle_segment_crossing_grid_i32(m, ring[i], ring[(i + 1u) % 6u], p0, p1);
    }
    return results;
}

// A tetrahedron with corners at the origin and 8 along each axis. A
// segment from inside, at `(1, 1, 1)`, to outside, at `(10, 10, 10)`, crosses
// only the slanted face. Faces in order: slanted, z = 0, y = 0, x = 0.
@expects(vec4i(1i, -1i, -1i, -1i))
fn test_triangle_segment_crossing_closed_surface() -> vec4i {
    let o = vec3i(0i);
    let x = vec3i(8i, 0i, 0i);
    let y = vec3i(0i, 8i, 0i);
    let z = vec3i(0i, 0i, 8i);
    let p0 = vec3i(1i, 1i, 1i);
    let p1 = vec3i(10i, 10i, 10i);
    return vec4i(
            triangle_segment_crossing_grid_i32(x, y, z, p0, p1),
            triangle_segment_crossing_grid_i32(o, y, x, p0, p1),
            triangle_segment_crossing_grid_i32(o, x, z, p0, p1),
            triangle_segment_crossing_grid_i32(o, z, y, p0, p1),
        );
}

// Exactness at the largest coordinate span.

// With `n = 2^31 - 1`, the triangle `0`, `(n, 1, 0)`, `(0, n, 0)` spans the
// full allowed range. Edge `a b` passes between `(n - 1, 1)`, just inside,
// and `(n - 1, 0)`, just outside; `f32` cannot tell these x coordinates from
// 2^31. In order: crossing at `(n - 1, 1)`; missing at `(n - 1, 0)`;
// touching corner `b`; coplanar from `(n - 1, 0)` into the interior; and
// coplanar from `(n - 1, 0)` to `(n, 0)`, outside edge `a b`.
@expects(array<i32, 5>(1i, -1i, 0i, 0i, -1i))
fn test_triangle_segment_crossing_full_span() -> array<i32, 5> {
    let n = 2147483647i;
    let a = vec3i(0i);
    let b = vec3i(n, 1i, 0i);
    let c = vec3i(0i, n, 0i);
    return array<i32, 5>(
            triangle_segment_crossing_grid_i32(
                a,
                b,
                c,
                vec3i(n - 1i, 1i, -1i),
                vec3i(n - 1i, 1i, 1i),
            ),
            triangle_segment_crossing_grid_i32(
                a,
                b,
                c,
                vec3i(n - 1i, 0i, -1i),
                vec3i(n - 1i, 0i, 1i),
            ),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(n, 1i, -1i), vec3i(n, 1i, 1i)),
            triangle_segment_crossing_grid_i32(
                a,
                b,
                c,
                vec3i(n - 1i, 0i, 0i),
                vec3i(n - 1i, 1i, 0i),
            ),
            triangle_segment_crossing_grid_i32(a, b, c, vec3i(n - 1i, 0i, 0i), vec3i(n, 0i, 0i)),
        );
}
