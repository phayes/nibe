// Generated from src/shaders/geom/segment.test.wesl.j2. Do not edit.
// Expected values are worked out by hand. Every `f32` case uses small integer coordinates and
// parameters that are multiples of 1/16, so the results are exact.
import nibe_gpu::geom::segment::{
    SegmentIntersection,
    segment_closest_parameter_2d,
    segment_closest_parameter_3d,
    segment_closest_parameters_2d,
    segment_closest_parameters_3d,
    segment_closest_point_2d,
    segment_closest_point_3d,
    segment_distance_2d,
    segment_distance_3d,
    segment_distance_squared_2d,
    segment_distance_squared_3d,
    segment_intersection,
    segment_offset_2d,
    segment_offset_3d,
    segments_intersect_grid
};

// A horizontal 2D segment of length 4 and a vertical 3D segment of length 4.
const seg2_a = vec2f(1.0, 1.0);
const seg2_b = vec2f(5.0, 1.0);
const seg3_a = vec3f(1.0, 2.0, 3.0);
const seg3_b = vec3f(1.0, 2.0, 7.0);

// Point to segment.

// Lanes: projects inside, before `a`, beyond `b`, and onto a zero-length segment.
@expects(vec4f(0.25, 0.0, 1.0, 0.0))
fn test_segment_closest_parameter_2d() -> vec4f {
    return vec4f(
            segment_closest_parameter_2d(vec2f(2.0, 7.0), seg2_a, seg2_b),
            segment_closest_parameter_2d(vec2f(-3.0, 0.0), seg2_a, seg2_b),
            segment_closest_parameter_2d(vec2f(9.0, 4.0), seg2_a, seg2_b),
            segment_closest_parameter_2d(vec2f(9.0, 4.0), seg2_a, seg2_a),
        );
}

// Lanes: projects inside, before `a`, beyond `b`, and onto a zero-length segment.
@expects(vec4f(0.25, 0.0, 1.0, 0.0))
fn test_segment_closest_parameter_3d() -> vec4f {
    return vec4f(
            segment_closest_parameter_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_b),
            segment_closest_parameter_3d(vec3f(4.0, 6.0, -1.0), seg3_a, seg3_b),
            segment_closest_parameter_3d(vec3f(4.0, 6.0, 9.0), seg3_a, seg3_b),
            segment_closest_parameter_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_a),
        );
}

@expects(vec4f(2.0, 1.0, 1.0, 1.0))
fn test_segment_closest_point_2d() -> vec4f {
    return vec4f(
            segment_closest_point_2d(vec2f(2.0, 7.0), seg2_a, seg2_b),
            segment_closest_point_2d(vec2f(2.0, 7.0), seg2_a, seg2_a),
        );
}

@expects(vec3f(1.0, 2.0, 4.0))
fn test_segment_closest_point_3d() -> vec3f {
    return segment_closest_point_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_b);
}

// Lanes: perpendicular offset 6, and offsets (-4, -1) from `a` and (4, 3) from `b`.
@expects(vec3f(36.0, 17.0, 25.0))
fn test_segment_distance_squared_2d() -> vec3f {
    return vec3f(
            segment_distance_squared_2d(vec2f(2.0, 7.0), seg2_a, seg2_b),
            segment_distance_squared_2d(vec2f(-3.0, 0.0), seg2_a, seg2_b),
            segment_distance_squared_2d(vec2f(9.0, 4.0), seg2_a, seg2_b),
        );
}

@expects(vec2f(25.0, 36.0))
fn test_segment_distance_squared_3d() -> vec2f {
    // Offsets (3, 4, 0) from the interior and (0, 0, 6) beyond `b`.
    return vec2f(
            segment_distance_squared_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_b),
            segment_distance_squared_3d(vec3f(1.0, 2.0, 13.0), seg3_a, seg3_b),
        );
}

// Far from the origin, where the closest point `(16777216.5, 16777216.5)` isn't representable:
// `p - a = (1, -2)`, `b - a = (3, -3)`, `t = 0.5`, and the residual `(-0.5, -0.5)` is exact.
// The last two lanes swap `a` and `b`.
@expects(vec4f(0.5))
fn test_segment_distance_squared_far_from_origin() -> vec4f {
    let p2 = vec2f(16777216.0, 16777216.0);
    let a2 = vec2f(16777215.0, 16777218.0);
    let b2 = vec2f(16777218.0, 16777215.0);
    let p3 = vec3f(p2, -16777216.0);
    let a3 = vec3f(a2, -16777216.0);
    let b3 = vec3f(b2, -16777216.0);
    return vec4f(
            segment_distance_squared_2d(p2, a2, b2),
            segment_distance_squared_3d(p3, a3, b3),
            segment_distance_squared_2d(p2, b2, a2),
            segment_distance_squared_3d(p3, b3, a3),
        );
}

// Subtract the closest point (2, 1), then `a` and `b` in the two cases past the ends.
// The offsets are (0, 6), (-4, -1) and (4, 3), respectively.
@expects(array<f32, 6>(0.0, 6.0, -4.0, -1.0, 4.0, 3.0))
fn test_segment_offset_2d() -> array<f32, 6> {
    let beside = segment_offset_2d(vec2f(2.0, 7.0), seg2_a, seg2_b);
    let before = segment_offset_2d(vec2f(-3.0, 0.0), seg2_a, seg2_b);
    let beyond = segment_offset_2d(vec2f(9.0, 4.0), seg2_a, seg2_b);
    return array<f32, 6>(beside.x, beside.y, before.x, before.y, beyond.x, beyond.y);
}

// Beside the segment, subtract (1, 2, 4) to get (3, 4, 0). Past `b`, subtract (1, 2, 7)
// to get (0, 0, 6).
@expects(array<f32, 6>(3.0, 4.0, 0.0, 0.0, 0.0, 6.0))
fn test_segment_offset_3d() -> array<f32, 6> {
    let beside = segment_offset_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_b);
    let beyond = segment_offset_3d(vec3f(1.0, 2.0, 13.0), seg3_a, seg3_b);
    return array<f32, 6>(beside.x, beside.y, beside.z, beyond.x, beyond.y, beyond.z);
}

// In units of 2^-64, `p` is 4 units from `a` and 3 from `b`. The segment is only one such
// unit long, so it counts as a point at `a` even though `b` is closer.
@expects(vec2f(4.0))
fn test_segment_offset_zero_length_uses_start() -> vec2f {
    let unit = 5.421010862427522e-20;
    return vec2f(
            segment_offset_2d(vec2f(4.0 * unit, 0.0), vec2f(0.0), vec2f(unit, 0.0)).x / unit,
            segment_offset_3d(vec3f(0.0, 0.0, 4.0 * unit), vec3f(0.0), vec3f(0.0, 0.0, unit)).z
            / unit,
        );
}

// The point lies one unit past the origin. Measured from the far end, 2^25 + 1 rounds
// to 2^25 because the next `f32` is 4 units away. That would erase the offset of 1.
// The last two components check the same points with the endpoints reversed.
@expects(vec4f(1.0))
fn test_segment_offset_past_end_of_long_segment() -> vec4f {
    let far = -33554432.0;
    return vec4f(
            segment_offset_2d(vec2f(1.0, 0.0), vec2f(far, 0.0), vec2f(0.0)).x,
            segment_offset_3d(vec3f(1.0, 0.0, 0.0), vec3f(far, 0.0, 0.0), vec3f(0.0)).x,
            segment_offset_2d(vec2f(1.0, 0.0), vec2f(0.0), vec2f(far, 0.0)).x,
            segment_offset_3d(vec3f(1.0, 0.0, 0.0), vec3f(0.0), vec3f(far, 0.0, 0.0)).x,
        );
}

// One unit back from the origin, the point lies on the segment, so the offset is zero.
// Measured from the far end, 2^25 - 1 rounds to 2^25, just like the origin.
@expects(vec4f(0.0))
fn test_segment_offset_inside_end_of_long_segment() -> vec4f {
    let far = -33554432.0;
    return vec4f(
            segment_offset_2d(vec2f(-1.0, 0.0), vec2f(far, 0.0), vec2f(0.0)).x,
            segment_offset_3d(vec3f(-1.0, 0.0, 0.0), vec3f(far, 0.0, 0.0), vec3f(0.0)).x,
            segment_offset_2d(vec2f(-1.0, 0.0), vec2f(0.0), vec2f(far, 0.0)).x,
            segment_offset_3d(vec3f(-1.0, 0.0, 0.0), vec3f(0.0), vec3f(far, 0.0, 0.0)).x,
        );
}

@expects(vec2f(6.0, 5.0))
fn test_segment_distance_2d() -> vec2f {
    return vec2f(
            segment_distance_2d(vec2f(2.0, 7.0), seg2_a, seg2_b),
            segment_distance_2d(vec2f(9.0, 4.0), seg2_a, seg2_b),
        );
}

@expects(vec2f(5.0, 6.0))
fn test_segment_distance_3d() -> vec2f {
    return vec2f(
            segment_distance_3d(vec3f(4.0, 6.0, 4.0), seg3_a, seg3_b),
            segment_distance_3d(vec3f(1.0, 2.0, 13.0), seg3_a, seg3_b),
        );
}

// Closest points between two segments. The first segment runs from the origin to (4, 0, 0).
const p0 = vec3f(0.0);
const p1 = vec3f(4.0, 0.0, 0.0);

// Skew perpendicular segments 3 apart: interior closest points.
@expects(vec2f(0.25, 0.5))
fn test_segment_closest_parameters_3d_interior() -> vec2f {
    return segment_closest_parameters_3d(p0, p1, vec3f(1.0, -2.0, 3.0), vec3f(1.0, 2.0, 3.0));
}

// The lines' closest point on the first segment lies beyond `p1`, so `s` clamps to 1.
@expects(vec2f(1.0, 0.5))
fn test_segment_closest_parameters_3d_clamp_first() -> vec2f {
    return segment_closest_parameters_3d(p0, p1, vec3f(6.0, -2.0, 3.0), vec3f(6.0, 2.0, 3.0));
}

// The lines' closest point on the second segment has `t = -0.25` or `t = 1.25`: `t` clamps, and
// `s` is recomputed for the clamped endpoint.
@expects(vec4f(0.25, 0.0, 0.25, 1.0))
fn test_segment_closest_parameters_3d_clamp_second() -> vec4f {
    return vec4f(
            segment_closest_parameters_3d(p0, p1, vec3f(1.0, 1.0, 3.0), vec3f(1.0, 5.0, 3.0)),
            segment_closest_parameters_3d(p0, p1, vec3f(1.0, -5.0, 3.0), vec3f(1.0, -1.0, 3.0)),
        );
}

// Parallel segments 1 apart, overlapping from x = 1 to x = 3: one closest pair is
// (1, 0, 0) and (1, 1, 0).
@expects(vec2f(0.25, 0.0))
fn test_segment_closest_parameters_3d_parallel() -> vec2f {
    return segment_closest_parameters_3d(p0, p1, vec3f(1.0, 1.0, 0.0), vec3f(3.0, 1.0, 0.0));
}

// Lanes: the first segment is a point, the second is a point, both are points.
@expects(vec3<bool>(true))
fn test_segment_closest_parameters_3d_zero_length() -> vec3<bool> {
    let point = vec3f(2.0, 3.0, 0.0);
    return vec3(
            all(segment_closest_parameters_3d(point, point, p0, p1) == vec2f(0.0, 0.5)),
            all(segment_closest_parameters_3d(p0, p1, point, point) == vec2f(0.5, 0.0)),
            all(segment_closest_parameters_3d(point, point, p0, p0) == vec2f(0.0)),
        );
}

@expects(vec4f(0.5, 0.5, 1.0, 0.0))
fn test_segment_closest_parameters_2d() -> vec4f {
    // Crossing diagonals, then a perpendicular segment beyond `(4, 4)` whose closest points are
    // `(4, 4)` and its own start `(5, 3)`.
    return vec4f(
            segment_closest_parameters_2d(vec2f(0.0), vec2f(4.0), vec2f(0.0, 4.0), vec2f(4.0, 0.0)),
            segment_closest_parameters_2d(
                vec2f(0.0),
                vec2f(4.0),
                vec2f(5.0, 3.0),
                vec2f(9.0, -1.0),
            ),
        );
}

// `segment_intersection`. Results are packed as `(hit, t, u)` with `hit` as 0 or 1.

fn packed(result: SegmentIntersection) -> vec3f {
    return vec3f(select(0.0, 1.0, result.hit), result.t, result.u);
}

const h0 = vec2f(0.0);
const h1 = vec2f(4.0, 0.0);

@expects(vec3f(1.0, 0.5, 0.5))
fn test_segment_intersection_crossing() -> vec3f {
    return packed(segment_intersection(h0, vec2f(4.0), vec2f(0.0, 4.0), vec2f(4.0, 0.0)));
}

// The second segment starts on the first.
@expects(vec3f(1.0, 0.5, 0.0))
fn test_segment_intersection_touching() -> vec3f {
    return packed(segment_intersection(h0, h1, vec2f(2.0, 0.0), vec2f(2.0, 4.0)));
}

// The segments share an endpoint.
@expects(vec3f(1.0, 1.0, 0.0))
fn test_segment_intersection_shared_endpoint() -> vec3f {
    return packed(segment_intersection(h0, h1, h1, vec2f(8.0, 2.0)));
}

// The lines cross at x = 6, beyond the first segment: a miss reports zero parameters.
@expects(vec3f(0.0))
fn test_segment_intersection_lines_cross_outside() -> vec3f {
    return packed(segment_intersection(h0, h1, vec2f(6.0, -2.0), vec2f(6.0, 2.0)));
}

// Crossing segments of length 2^-32 cross at their midpoints.
@expects(vec3f(1.0, 0.5, 0.5))
fn test_segment_intersection_short_crossing() -> vec3f {
    let k = 2.3283064365386963e-10;
    return packed(
            segment_intersection(
                vec2f(0.0),
                vec2f(k, 0.0),
                vec2f(0.5 * k, -0.5 * k),
                vec2f(0.5 * k),
            ),
        );
}

@expects(vec3f(0.0))
fn test_segment_intersection_parallel() -> vec3f {
    return packed(segment_intersection(h0, h1, vec2f(0.0, 1.0), vec2f(4.0, 1.0)));
}

// Collinear: overlapping from x = 2 with the second segment reversed; containing `p0`;
// separate; touching at x = 4.
@expects(mat4x3f(vec3f(1.0, 0.5, 1.0), vec3f(1.0, 0.0, 0.5), vec3f(0.0), vec3f(1.0, 1.0, 0.0)))
fn test_segment_intersection_collinear() -> mat4x3f {
    return mat4x3f(
            packed(segment_intersection(h0, h1, vec2f(6.0, 0.0), vec2f(2.0, 0.0))),
            packed(segment_intersection(h0, h1, vec2f(-2.0, 0.0), vec2f(2.0, 0.0))),
            packed(segment_intersection(h0, h1, vec2f(5.0, 0.0), vec2f(8.0, 0.0))),
            packed(segment_intersection(h0, h1, h1, vec2f(8.0, 0.0))),
        );
}

// Zero-length segments: a point on the second segment, a point off it, a point on the first
// segment, and two equal points.
@expects(mat4x3f(vec3f(1.0, 0.0, 0.5), vec3f(0.0), vec3f(1.0, 0.25, 0.0), vec3f(1.0, 0.0, 0.0)))
fn test_segment_intersection_zero_length() -> mat4x3f {
    let on = vec2f(2.0, 1.0);
    let off = vec2f(2.0, 2.0);
    let q1 = vec2f(4.0, 2.0);
    let point = vec2f(1.0, 0.0);
    return mat4x3f(
            packed(segment_intersection(on, on, h0, q1)),
            packed(segment_intersection(off, off, h0, q1)),
            packed(segment_intersection(h0, h1, point, point)),
            packed(segment_intersection(point, point, point, point)),
        );
}

// `segments_intersect_grid`

// Lanes: crossing, touching, sharing an endpoint, and missing.
@expects(vec4<bool>(true, true, true, false))
fn test_segments_intersect_grid() -> vec4<bool> {
    let a = vec2i(0i);
    let b = vec2i(4i, 0i);
    return vec4(
            segments_intersect_grid(a, vec2i(4i), vec2i(0i, 4i), b),
            segments_intersect_grid(a, b, vec2i(2i, 0i), vec2i(2i, 4i)),
            segments_intersect_grid(a, b, b, vec2i(8i, 2i)),
            segments_intersect_grid(a, b, vec2i(6i, -2i), vec2i(6i, 2i)),
        );
}

// Lanes: collinear overlapping, collinear separate, collinear touching, parallel.
@expects(vec4<bool>(true, false, true, false))
fn test_segments_intersect_grid_collinear() -> vec4<bool> {
    let a = vec2i(0i);
    let b = vec2i(4i, 0i);
    return vec4(
            segments_intersect_grid(a, b, vec2i(6i, 0i), vec2i(2i, 0i)),
            segments_intersect_grid(a, b, vec2i(5i, 0i), vec2i(8i, 0i)),
            segments_intersect_grid(a, b, b, vec2i(8i, 0i)),
            segments_intersect_grid(a, b, vec2i(0i, 1i), vec2i(4i, 1i)),
        );
}

// Lanes: a point on a segment, a point off it, a point beyond its end on its line, equal points.
@expects(vec4<bool>(true, false, false, true))
fn test_segments_intersect_grid_zero_length() -> vec4<bool> {
    let a = vec2i(0i);
    let b = vec2i(4i, 2i);
    return vec4(
            segments_intersect_grid(vec2i(2i, 1i), vec2i(2i, 1i), a, b),
            segments_intersect_grid(vec2i(2i, 2i), vec2i(2i, 2i), a, b),
            segments_intersect_grid(a, b, vec2i(6i, 3i), vec2i(6i, 3i)),
            segments_intersect_grid(b, b, b, b),
        );
}

// At the full span of 2^31 - 1 steps, with `b - a = (L, L - 1)`. The point
// `a + (L - 1, L - 2)` is just right of the segment, `a + (L - 1, L - 1)` just left, and
// `a + (L - 1, L - 3)` further right. Lanes: a segment between the first two crosses; one
// between the first and third misses; one starting at `b` touches.
@expects(vec3<bool>(true, false, true))
fn test_segments_intersect_grid_large() -> vec3<bool> {
    let span = 2147483647i;
    let a = vec2i(-1073741824i);
    let b = a + vec2i(span, span - 1i);
    let right = a + vec2i(span - 1i, span - 2i);
    return vec3(
            segments_intersect_grid(a, b, right, a + vec2i(span - 1i)),
            segments_intersect_grid(a, b, right, a + vec2i(span - 1i, span - 3i)),
            segments_intersect_grid(a, b, b, a + vec2i(0i, span)),
        );
}
