// Generated from src/shaders/geom/triangle_segment_intersection.test.wesl.j2. Do not edit.
// Checks segment hits, misses, endpoints, face orientation, degenerate inputs
// and shared boundaries. Simple cases use hand-calculated results that are
// exactly representable; cases sensitive to rounding state their tolerance
// or check hit consistency.
import nibe_gpu::geom::triangle::{
    TriangleRayHit,
    prepare_triangle_segment,
    triangle_segment_intersection,
    triangle_segment_intersection_prepared
};
import nibe_gpu::geom::barycentric::barycentric_interpolate_vec3f;
import nibe_gpu::bits::float::ordered::{encode_ordered_f32, encode_ordered_vec3f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}

// Base triangle at `z = 5`. Its corners appear clockwise from below, so a
// segment travelling upward meets the back face.
const tri_a = vec3f(0.0, 0.0, 5.0);
const tri_b = vec3f(4.0, 0.0, 5.0);
const tri_c = vec3f(0.0, 4.0, 5.0);

// Tests a segment against the base triangle.
fn base(p0: vec3f, p1: vec3f) -> TriangleRayHit {
    return triangle_segment_intersection(tri_a, tri_b, tri_c, p0, p1);
}

// Returns `(t, weight_a, weight_b, weight_c)` for value comparisons.
fn packed(result: TriangleRayHit) -> vec4f {
    return vec4f(result.t, result.weights);
}

// Returns `(hit, front)` for flag comparisons.
fn flags(result: TriangleRayHit) -> vec2<bool> {
    return vec2(result.hit, result.front);
}

// The x-dominant segment crosses z = 5 at (1, 0.5) and z = 6 at
// (3, 1), exactly on the diagonal shared by the two upper triangles.
@expects(vec4<bool>(true))
fn test_prepared_segment_reuse() -> vec4<bool> {
    let segment = prepare_triangle_segment(vec3f(-1.0, 0.0, 4.0), vec3f(7.0, 2.0, 8.0));
    let lower = triangle_segment_intersection_prepared(tri_a, tri_b, tri_c, segment);
    let a = vec3f(0.0, 0.0, 6.0);
    let b = vec3f(4.0, 0.0, 6.0);
    let c = vec3f(0.0, 4.0, 6.0);
    let d = vec3f(4.0, 4.0, 6.0);
    let left = triangle_segment_intersection_prepared(a, b, c, segment);
    let right = triangle_segment_intersection_prepared(d, c, b, segment);
    let outside = triangle_segment_intersection_prepared(
            tri_b,
            tri_c,
            vec3f(4.0, 4.0, 5.0),
            segment,
        );
    return vec4(
            lower.hit && !lower.front && all(packed(lower) == vec4f(0.25, 0.625, 0.25, 0.125)),
            left.hit && !left.front && all(packed(left) == vec4f(0.5, 0.0, 0.75, 0.25)),
            right.hit && !right.front && all(packed(right) == vec4f(0.5, 0.0, 0.25, 0.75)),
            !outside.hit && !outside.front && all(packed(outside) == vec4f(0.0)),
        );
}

@expects(vec3<bool>(true))
fn test_prepared_segment_reversed() -> vec3<bool> {
    let segment = prepare_triangle_segment(vec3f(7.0, 2.0, 8.0), vec3f(-1.0, 0.0, 4.0));
    let result = triangle_segment_intersection_prepared(tri_a, tri_b, tri_c, segment);
    return vec3(result.hit, result.front, all(packed(result) == vec4f(0.75, 0.625, 0.25, 0.125)));
}

// Direction (2, 4, -4) ties y and z. The final point lies one unit
// along the eight-unit ab edge and two along ac, approached from +z.
@expects(vec3<bool>(true))
fn test_prepared_segment_tied_axes_endpoint() -> vec3<bool> {
    let segment = prepare_triangle_segment(
            vec3f(1023.0, -514.0, 260.0),
            vec3f(1025.0, -510.0, 256.0),
        );
    let a = vec3f(1024.0, -512.0, 256.0);
    let b = vec3f(1032.0, -512.0, 256.0);
    let c = vec3f(1024.0, -504.0, 256.0);
    let result = triangle_segment_intersection_prepared(a, b, c, segment);
    return vec3(result.hit, result.front, all(packed(result) == vec4f(1.0, 0.625, 0.125, 0.25)));
}

@expects(vec3<bool>(false, false, true))
fn test_prepared_segment_zero_length() -> vec3<bool> {
    let point = vec3f(1.0, 1.0, 5.0);
    let segment = prepare_triangle_segment(point, point);
    let result = triangle_segment_intersection_prepared(tri_a, tri_b, tri_c, segment);
    return vec3(result.hit, result.front, all(packed(result) == vec4f(0.0)));
}

// Hits through the interior, edges and corners.

// A segment from `(1, 0.5, 0)` to `(1, 0.5, 10)` crosses the triangle at
// its midpoint, `t = 0.5`, with corner weights `(0.625, 0.25, 0.125)`.
@expects(vec4f(0.5, 0.625, 0.25, 0.125))
fn test_triangle_segment_hit_values() -> vec4f {
    return packed(base(vec3f(1.0, 0.5, 0.0), vec3f(1.0, 0.5, 10.0)));
}

// `t` measures the fraction of the way from `p0` to `p1`: starting at
// `z = -15` and ending at `z = 25` places the crossing at `t = 0.5`, while
// starting at `z = 4` and ending at `z = 8` places it at `t = 0.25`.
@expects(vec4f(0.5, 0.25, 0.0, 0.0))
fn test_triangle_segment_parameter() -> vec4f {
    return vec4f(
            base(vec3f(1.0, 0.5, -15.0), vec3f(1.0, 0.5, 25.0)).t,
            base(vec3f(1.0, 0.5, 4.0), vec3f(1.0, 0.5, 8.0)).t,
            0.0,
            0.0,
        );
}

// Checks `(hit, front)` for an upward segment, which meets the back face,
// then for the same segment reversed, which meets the front face.
@expects(vec4<bool>(true, false, true, true))
fn test_triangle_segment_front_and_back() -> vec4<bool> {
    let low = vec3f(1.0, 1.0, 0.0);
    let high = vec3f(1.0, 1.0, 10.0);
    return vec4(flags(base(low, high)), flags(base(high, low)));
}

// Segments through the midpoint of edge `a b` and through corner `c` hit,
// with weights `(0.5, 0.5, 0)` and `(0, 0, 1)`. Each is packed as
// `(t, wa, wb, wc)`, with both parameters 0.5.
@expects(array<f32, 8>(0.5, 0.5, 0.5, 0.0, 0.5, 0.0, 0.0, 1.0))
fn test_triangle_segment_edge_and_corner() -> array<f32, 8> {
    let edge = packed(base(vec3f(2.0, 0.0, 0.0), vec3f(2.0, 0.0, 10.0)));
    let corner = packed(base(vec3f(0.0, 4.0, 0.0), vec3f(0.0, 4.0, 10.0)));
    return array<f32, 8>(edge.x, edge.y, edge.z, edge.w, corner.x, corner.y, corner.z, corner.w);
}

// With irregular coordinates, the weighted corners must locate the same
// point as `p0 + t * (p1 - p0)`. The `4e-6` tolerance allows several
// representable-number spacings at coordinates near 5. The range checks
// reject NaN, which a float comparison may accept under fast math.
@expects(true)
fn test_triangle_segment_weights_match_point() -> bool {
    let a = vec3f(0.31, -0.47, 4.73);
    let b = vec3f(5.17, 0.29, 5.41);
    let c = vec3f(1.13, 6.07, 3.89);
    let p0 = vec3f(-1.3, 0.7, -2.1);
    let p1 = vec3f(3.6, 3.82, 8.06);
    let hit = triangle_segment_intersection(a, b, c, p0, p1);
    let point = p0 + hit.t * (p1 - p0);
    let weighted = barycentric_interpolate_vec3f(hit.weights, a, b, c);
    return hit.hit && within(hit.t, 0.0, 1.0)
        && within_vec3f(weighted, point - vec3f(4e-6), point + vec3f(4e-6));
}

// Endpoints.

// Both endpoints are included. In order: ending exactly on the triangle,
// starting exactly on it, ending one representable step below it, and
// starting one representable step above it.
@expects(vec4<bool>(true, true, false, false))
fn test_triangle_segment_endpoints() -> vec4<bool> {
    return vec4(
            base(vec3f(1.0, 0.5, 0.0), vec3f(1.0, 0.5, 5.0)).hit,
            base(vec3f(1.0, 0.5, 5.0), vec3f(1.0, 0.5, 10.0)).hit,
            base(vec3f(1.0, 0.5, 0.0), vec3f(1.0, 0.5, 4.9999995)).hit,
            base(vec3f(1.0, 0.5, 5.0000005), vec3f(1.0, 0.5, 10.0)).hit,
        );
}

// The parameters of the two endpoint hits above: 1 at `p1` and 0 at `p0`.
@expects(vec2f(1.0, 0.0))
fn test_triangle_segment_endpoint_parameters() -> vec2f {
    return vec2f(
            base(vec3f(1.0, 0.5, 0.0), vec3f(1.0, 0.5, 5.0)).t,
            base(vec3f(1.0, 0.5, 5.0), vec3f(1.0, 0.5, 10.0)).t,
        );
}

// Misses.

// A segment just beyond edge `b c`, where $`x + y = 4`$, misses. Its
// returned parameter and all three weights must be zero.
@expects(vec4f(0.0))
fn test_triangle_segment_miss_values() -> vec4f {
    return packed(base(vec3f(2.0, 2.0625, 0.0), vec3f(2.0, 2.0625, 10.0)));
}

// In order, all must miss: a segment wholly below the triangle; a segment
// in its plane overlapping it; a zero-length segment on the triangle; and
// a zero-length segment off it.
@expects(vec4<bool>(false))
fn test_triangle_segment_plane_and_point_misses() -> vec4<bool> {
    return vec4(
            base(vec3f(1.0, 1.0, 0.0), vec3f(1.0, 1.0, 4.0)).hit,
            base(vec3f(-1.0, 1.0, 5.0), vec3f(5.0, 1.0, 5.0)).hit,
            base(vec3f(1.0, 1.0, 5.0), vec3f(1.0, 1.0, 5.0)).hit,
            base(vec3f(1.0, 1.0, 3.0), vec3f(1.0, 1.0, 3.0)).hit,
        );
}

// A zero-length segment on the triangle returns the miss values: `front`
// false, and `t` and all weights zero, packed as `(front, t, wa, wb, wc)`
// with `front` as 0 or 1.
@expects(array<f32, 5>(0.0, 0.0, 0.0, 0.0, 0.0))
fn test_triangle_segment_zero_length_values() -> array<f32, 5> {
    let result = base(vec3f(1.0, 1.0, 5.0), vec3f(1.0, 1.0, 5.0));
    return array<f32, 5>(
            select(0.0, 1.0, result.front),
            result.t,
            result.weights.x,
            result.weights.y,
            result.weights.z,
        );
}

// Zero-area triangles miss: corners on a straight line, with the segment
// through the middle corner, and all corners at one point, with the segment
// through it.
@expects(vec2<bool>(false))
fn test_triangle_segment_degenerate_triangles() -> vec2<bool> {
    let p0 = vec3f(2.0, 0.0, 0.0);
    let p1 = vec3f(2.0, 0.0, 10.0);
    let collinear = triangle_segment_intersection(
            vec3f(0.0, 0.0, 5.0),
            vec3f(2.0, 0.0, 5.0),
            vec3f(4.0, 0.0, 5.0),
            p0,
            p1,
        );
    let point = triangle_segment_intersection(
            vec3f(2.0, 0.0, 5.0),
            vec3f(2.0, 0.0, 5.0),
            vec3f(2.0, 0.0, 5.0),
            p0,
            p1,
        );
    return vec2(collinear.hit, point.hit);
}

// Shared boundaries.

// Reorients test scenes so each axis serves as the segment's main direction.
// For `k = 0, 1, 2`, the original z axis becomes z, x, y, respectively.
// Multiplication by `s` also exercises both direction signs.
fn place(p: vec3f, k: u32, s: f32) -> vec3f {
    var q = p;
    if k == 1u {
        q = vec3f(p.z, p.x, p.y);
    } else if k == 2u {
        q = vec3f(p.y, p.z, p.x);
    }
    return q * s;
}

// Returns one of the six corner orders. Orders 0–2 cycle the starting
// corner; orders 3–5 also reverse the orientation.
fn ordered(p0: vec3f, p1: vec3f, p2: vec3f, order: u32) -> array<vec3f, 3> {
    var corners = array<vec3f, 3>(p0, p1, p2);
    let r = order % 3u;
    corners = array<vec3f, 3>(corners[r], corners[(r + 1u) % 3u], corners[(r + 2u) % 3u]);
    if order >= 3u {
        corners = array<vec3f, 3>(corners[0], corners[2], corners[1]);
    }
    return corners;
}

// Tests a segment against the selected corner order.
fn hits(p0: vec3f, p1: vec3f, p2: vec3f, order: u32, s0: vec3f, s1: vec3f) -> bool {
    let corners = ordered(p0, p1, p2, order);
    return triangle_segment_intersection(corners[0], corners[1], corners[2], s0, s1).hit;
}

// Counts segments that miss both triangles of a bent quadrilateral split
// along diagonal `q0 q2`. Each segment starts at `start` and ends twice as
// far away as a target on or within about 1e-7 of the diagonal, so it
// crosses the surface near its middle. Repeats for all six corner orders of
// the second triangle and for each main axis and sign.
@expects(0u)
fn test_triangle_segment_shared_edge_watertight() -> u32 {
    var slipped = 0u;
    for(var k = 0u; k < 3u; k++) {
        for(var sign = 0u; sign < 2u; sign++) {
            let s = select(1.0, -1.0, sign == 1u);
            let q0 = place(vec3f(0.1, 0.2, 3.3), k, s);
            let q1 = place(vec3f(5.7, 0.3, 2.9), k, s);
            let q2 = place(vec3f(5.1, 4.9, 3.7), k, s);
            let q3 = place(vec3f(0.3, 5.3, 3.1), k, s);
            let start = place(vec3f(2.3, 2.1, -1.7), k, s);
            let across = place(vec3f(-0.7, 0.7, 0.0) * 1.2e-7, k, s);
            for(var order = 0u; order < 6u; order++) {
                for(var i = 0u; i < 97u; i++) {
                    // Stay at least 5% of the diagonal from its ends.
                    let target_point = mix(q0, q2, 0.05 + 0.9 * (f32(i) + 0.37) / 97.0);
                    for(var j = 0u; j < 5u; j++) {
                        let end = start + 2.0 * (target_point + across * (f32(j) - 2.0) - start);
                        let first = hits(q0, q1, q2, 0u, start, end);
                        let second = hits(q0, q2, q3, order, start, end);
                        if !first && !second {
                            slipped++;
                        }
                    }
                }
            }
        }
    }
    return slipped;
}

// Four triangles cover a square at `z = 5` and meet at `(2, 2, 5)`. Three
// vertical segments cross the diagonal exactly at `(1.25j, 1.25j, 5)` for
// `j = 1, 2, 3`; a fourth crosses the shared centre corner. Each must hit
// at least one triangle. The same segments stopped short at `z = 4` must hit
// none. Returns `(slipped, short hits)` over every corner order.
@expects(vec2u(0u, 0u))
fn test_triangle_segment_exact_shared_edge_and_corner() -> vec2u {
    var slipped = 0u;
    var short_hits = 0u;
    for(var k = 0u; k < 3u; k++) {
        for(var sign = 0u; sign < 2u; sign++) {
            let s = select(1.0, -1.0, sign == 1u);
            let a = place(vec3f(0.0, 0.0, 5.0), k, s);
            let b = place(vec3f(4.0, 0.0, 5.0), k, s);
            let c = place(vec3f(4.0, 4.0, 5.0), k, s);
            let d = place(vec3f(0.0, 4.0, 5.0), k, s);
            let m = place(vec3f(2.0, 2.0, 5.0), k, s);
            for(var cut = 0u; cut < 4u; cut++) {
                var spot = vec2f(1.25 * f32(cut + 1u));
                if cut == 3u {
                    spot = vec2f(2.0);
                }
                let p0 = place(vec3f(spot, 0.0), k, s);
                let full = place(vec3f(spot, 10.0), k, s);
                let before = place(vec3f(spot, 4.0), k, s);
                for(var order = 0u; order < 6u; order++) {
                    let any_full =
                        hits(a, b, m, order, p0, full) || hits(b, c, m, order, p0, full)
                        || hits(c, d, m, order, p0, full) || hits(d, a, m, order, p0, full);
                    let any_before =
                        hits(a, b, m, order, p0, before) || hits(b, c, m, order, p0, before)
                        || hits(c, d, m, order, p0, before) || hits(d, a, m, order, p0, before);
                    if !any_full {
                        slipped++;
                    }
                    if any_before {
                        short_hits++;
                    }
                }
            }
        }
    }
    return vec2u(slipped, short_hits);
}
