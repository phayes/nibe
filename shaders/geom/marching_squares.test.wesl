// Generated from src/shaders/geom/marching_squares.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};
import nibe_gpu::geom::marching::{
    marching_case_2d,
    marching_corner_2d,
    marching_crossing,
    marching_edge_2d,
    marching_segment_count,
    marching_segment_edges,
    marching_vertex_2d
};

fn is_inside(cell_case: u32, corner: u32) -> bool {
    return ((cell_case >> corner) & 1u) == 1u;
}

// Average the two corner positions to locate the edge midpoint.
fn midpoint(edge: u32) -> vec2f {
    let along = marching_edge_2d(edge);
    return 0.5 * vec2f(marching_corner_2d(along.low) + marching_corner_2d(along.high));
}

// A positive sign puts `p` to the left when travelling from `a` to `b`.
fn left_of(a: vec2f, b: vec2f, p: vec2f) -> f32 {
    let along = b - a;
    let to = p - a;
    return along.x * to.y - along.y * to.x;
}

@expects(vec4u(1u, 2u, 4u, 8u))
fn test_marching_case_2d_corner_bits() -> vec4u {
    return vec4u(
            marching_case_2d(vec4f(-1.0, 1.0, 1.0, 1.0), 0.0),
            marching_case_2d(vec4f(1.0, -1.0, 1.0, 1.0), 0.0),
            marching_case_2d(vec4f(1.0, 1.0, -1.0, 1.0), 0.0),
            marching_case_2d(vec4f(1.0, 1.0, 1.0, -1.0), 0.0),
        );
}

// Values 2 and 1 are inside. The value 3 equals the level and stays outside.
@expects(vec2u(10u, 0u))
fn test_marching_case_2d_equal_is_outside() -> vec2u {
    return vec2u(
            marching_case_2d(vec4f(3.0, 2.0, 4.0, 1.0), 3.0),
            marching_case_2d(vec4f(3.0), 3.0),
        );
}

@expects(array<u32, 8>(0u, 0u, 1u, 0u, 0u, 1u, 1u, 1u))
fn test_marching_corner_2d() -> array<u32, 8> {
    let a = marching_corner_2d(0u);
    let b = marching_corner_2d(1u);
    let c = marching_corner_2d(2u);
    let d = marching_corner_2d(3u);
    return array<u32, 8>(a.x, a.y, b.x, b.y, c.x, c.y, d.x, d.y);
}

// Read the decimal digits as axis, low corner and high corner.
@expects(vec4u(1u, 23u, 102u, 113u))
fn test_marching_edge_2d() -> vec4u {
    var digits = vec4u(0u);
    for(var edge = 0u; edge < 4u; edge++) {
        let along = marching_edge_2d(edge);
        digits[edge] = 100u * along.axis + 10u * along.low + along.high;
    }
    return digits;
}

@expects(array<u32, 16>(0u, 1u, 1u, 1u, 1u, 1u, 2u, 1u, 1u, 2u, 1u, 1u, 1u, 1u, 1u, 0u))
fn test_marching_segment_count_all_cases() -> array<u32, 16> {
    var counts = array<u32, 16>();
    for(var cell_case = 0u; cell_case < 16u; cell_case++) {
        counts[cell_case] = marching_segment_count(cell_case);
    }
    return counts;
}

// Expect one use per crossed edge and none otherwise. Count violations and
// total uses. Each of the 4 edges crosses in 8 cases.
@expects(vec2u(0u, 32u))
fn test_marching_segments_use_crossed_edges() -> vec2u {
    var bad = 0u;
    var total = 0u;
    for(var cell_case = 0u; cell_case < 16u; cell_case++) {
        var uses = vec4u(0u);
        for(var i = 0u; i < marching_segment_count(cell_case); i++) {
            let ends = marching_segment_edges(cell_case, i);
            uses[ends.x] += 1u;
            uses[ends.y] += 1u;
        }
        for(var edge = 0u; edge < 4u; edge++) {
            let along = marching_edge_2d(edge);
            let crossed = is_inside(cell_case, along.low) != is_inside(cell_case, along.high);
            bad += u32(uses[edge] != u32(crossed));
            total += uses[edge];
        }
    }
    return vec2u(bad, total);
}

// At both ends of each segment the inside corner must lie to the left and the
// outside corner to the right. Count misplaced and correctly placed corners,
// two for each of 32 crossed edges.
@expects(vec2u(0u, 64u))
fn test_marching_segments_keep_inside_on_left() -> vec2u {
    var sides = vec2u(0u);
    for(var cell_case = 0u; cell_case < 16u; cell_case++) {
        for(var i = 0u; i < marching_segment_count(cell_case); i++) {
            let ends = marching_segment_edges(cell_case, i);
            let a = midpoint(ends.x);
            let b = midpoint(ends.y);
            for(var k = 0u; k < 2u; k++) {
                let along = marching_edge_2d(ends[k]);
                let low = left_of(a, b, vec2f(marching_corner_2d(along.low)));
                let high = left_of(a, b, vec2f(marching_corner_2d(along.high)));
                sides[u32((low > 0.0) == is_inside(cell_case, along.low))] += 1u;
                sides[u32((high > 0.0) == is_inside(cell_case, along.high))] += 1u;
            }
        }
    }
    return sides;
}

// In a saddle, both edges of a segment must meet at the same inside corner.
// Report that corner number plus one for each segment.
@expects(vec4u(2u, 3u, 1u, 4u))
fn test_marching_saddles_separate_inside_corners() -> vec4u {
    var corners = vec4u(0u);
    for(var i = 0u; i < 4u; i++) {
        let cell_case = select(9u, 6u, i < 2u);
        let ends = marching_segment_edges(cell_case, i & 1u);
        let a = marching_edge_2d(ends.x);
        let b = marching_edge_2d(ends.y);
        let a_inside = select(a.high, a.low, is_inside(cell_case, a.low));
        let b_inside = select(b.high, b.low, is_inside(cell_case, b.low));
        if a_inside == b_inside {
            corners[i] = a_inside + 1u;
        }
    }

    // Accept either ordering of the two segments.
    let first = vec2u(min(corners.x, corners.y), max(corners.x, corners.y));
    let second = vec2u(min(corners.z, corners.w), max(corners.z, corners.w));
    return vec4u(first, second);
}

// Only division rounds here. Its 2.5 ULP error is at most 1.5e-7 below 1.
@expects(vec4<bool>(true))
fn test_marching_crossing_fractions() -> vec4<bool> {
    let t = vec4f(
            marching_crossing(-1.0, 3.0, 0.0),
            marching_crossing(3.0, -1.0, 0.0),
            marching_crossing(2.0, 4.0, 3.0),
            marching_crossing(8.0, 0.0, 7.0),
        );
    return approx_eq_each_vec4f(t, vec4f(0.25, 0.75, 0.5, 0.125), 1.5e-7, 0.0);
}

// Try distances of 2^-60 and 2^58 from the level, then 2^-20 from level 1. A
// fixed tolerance for ties would shift the first and third crossings.
@expects(vec3<bool>(true))
fn test_marching_crossing_scales() -> vec3<bool> {
    let small = 8.673617379884035e-19;
    let large = 288230376151711744.0;
    let near = 9.5367431640625e-7;
    let t = vec3f(
            marching_crossing(-small, 3.0 * small, 0.0),
            marching_crossing(-large, 3.0 * large, 0.0),
            marching_crossing(1.0 - near, 1.0 + 3.0 * near, 1.0),
        );
    return approx_eq_each_vec3f(t, vec3f(0.25), 1.5e-7, 0.0);
}

// Require exact endpoints as promised by the contract.
@expects(vec2f(0.0, 1.0))
fn test_marching_crossing_exact_at_equal_sample(lane: u32) -> vec2f {
    let level = 0.7 + 0.013 * f32(lane);
    let below = level - (0.1 + 0.37 * f32(lane));
    return vec2f(marching_crossing(level, below, level), marching_crossing(below, level, level));
}

// Expect fractions 1/4, 1/2, 1/8 and 3/4 along the bottom, top, left and right
// edges. Adding a crossing can cost one ULP (1.9e-6 here), plus at most 1.5e-7
// for the fraction itself.
@expects(vec4<bool>(true))
fn test_marching_vertex_2d() -> vec4<bool> {
    let cell = vec2u(10u, 20u);
    let bottom = marching_vertex_2d(cell, 0u, vec4f(-1.0, 3.0, 9.0, 9.0), 0.0);
    let top = marching_vertex_2d(cell, 1u, vec4f(9.0, 9.0, 5.0, 3.0), 4.0);
    let left = marching_vertex_2d(cell, 2u, vec4f(-1.0, 9.0, 7.0, 9.0), 0.0);
    let right = marching_vertex_2d(cell, 3u, vec4f(9.0, 3.0, 9.0, -1.0), 0.0);
    return vec4<bool>(
            approx_eq_abs_vec2f(bottom, vec2f(10.25, 20.0), 2.1e-6),
            approx_eq_abs_vec2f(top, vec2f(10.5, 21.0), 2.1e-6),
            approx_eq_abs_vec2f(left, vec2f(10.0, 20.125), 2.1e-6),
            approx_eq_abs_vec2f(right, vec2f(11.0, 20.75), 2.1e-6),
        );
}
