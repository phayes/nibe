// Generated from src/shaders/sdf/primitives_2d.test.wesl.j2. Do not edit.
// Check the triangle, ring sector and regular polygon against distances worked
// out by hand, and against slower independent measurements of their outlines.
// The gradient tests in `exact.test.wesl.j2` cover these shapes too.
//
// The hand-calculated cases use coordinates up to 15, where a few steps of
// rounding are about 5e-6. The tolerance of 1e-5 allows for that.
import nibe_gpu::geom::segment::segment_distance_2d;
import nibe_gpu::math::consts::{pi, tau};
import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;
import nibe_gpu::rand::sequence::halton_2d;
import nibe_gpu::sdf::primitives::{
    sdf_box_2d,
    sdf_equilateral_triangle,
    sdf_hexagon,
    sdf_regular_polygon,
    sdf_sector,
    sdf_triangle
};

const tolerance = 0.00001;

fn near_each(result: vec4f, expected: vec4f) -> vec4<bool> {
    return approx_eq_each_vec4f(result, expected, tolerance, 0.0);
}

// Triangles.

// Check every corner order of the right triangle with sides 3, 4 and 5. The
// points are, in order: beyond the right angle, beyond a sharp corner, 2 from
// the longest side, below the bottom side, beside the left side level with the
// top corner, and at the centre of the inscribed circle, whose radius is 1.
@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_sdf_triangle_corner_orders() -> array<u32, 6> {
    let points = array(
            vec2f(-3.0, -4.0),
            vec2f(7.0, -4.0),
            vec2f(3.2, 3.1),
            vec2f(2.0, -2.0),
            vec2f(-2.0, 3.0),
            vec2f(1.0),
        );
    let expected = array(5.0, 5.0, 2.0, 2.0, 2.0, -1.0);
    let a = vec2f(0.0, 0.0);
    let b = vec2f(4.0, 0.0);
    let c = vec2f(0.0, 3.0);

    // Count the wrong distances for each order.
    var wrong = array<u32, 6>();
    for(var i = 0u; i < 6u; i++) {
        let p = points[i];
        let results = array(
                sdf_triangle(p, a, b, c),
                sdf_triangle(p, b, c, a),
                sdf_triangle(p, c, a, b),
                sdf_triangle(p, a, c, b),
                sdf_triangle(p, c, b, a),
                sdf_triangle(p, b, a, c),
            );
        for(var order = 0u; order < 6u; order++) {
            wrong[order] += u32(!(abs(results[order] - expected[i]) <= tolerance));
        }
    }
    return wrong;
}

// Check points level with a corner that points toward -x: outside, at the
// corner, and inside, where the sloping sides are 2 / sqrt(5) away. The last
// point is inside, 0.5 from the side at x = 4.
@expects(vec4<bool>(true))
fn test_sdf_triangle_level_with_corner() -> vec4<bool> {
    let a = vec2f(0.0, 0.0);
    let b = vec2f(4.0, 2.0);
    let c = vec2f(4.0, -2.0);
    let result = vec4f(
            sdf_triangle(vec2f(-3.0, 0.0), a, b, c),
            sdf_triangle(vec2f(0.0, 0.0), a, b, c),
            sdf_triangle(vec2f(2.0, 0.0), a, b, c),
            sdf_triangle(vec2f(3.5, 0.0), a, b, c),
        );
    return near_each(result, vec4f(3.0, 0.0, -0.894427191, -0.5));
}

// Check a triangle whose corners coincide, and each pair of coincident corners.
@expects(vec4<bool>(true))
fn test_sdf_triangle_coincident_corners() -> vec4<bool> {
    let a = vec2f(1.0, 1.0);
    let b = vec2f(4.0, 5.0);
    let result = vec4f(
            sdf_triangle(vec2f(4.0, 5.0), a, a, a),
            sdf_triangle(vec2f(-3.0, 4.0), a, a, b),
            sdf_triangle(vec2f(7.0, 9.0), a, b, b),
            sdf_triangle(vec2f(5.0, -2.0), a, b, a),
        );
    return near_each(result, vec4f(5.0, 5.0, 5.0, 5.0));
}

// Check corners on one line, with each corner in turn between the other two.
// The points are beyond an end, beside the segment, beyond the other end and on
// the segment.
@expects(vec4<bool>(true))
fn test_sdf_triangle_collinear_corners() -> vec4<bool> {
    let left = vec2f(0.0, 0.0);
    let middle = vec2f(3.0, 0.0);
    let right = vec2f(6.0, 0.0);
    let result = vec4f(
            sdf_triangle(vec2f(8.0, 0.0), left, right, middle),
            sdf_triangle(vec2f(4.0, 2.0), middle, left, right),
            sdf_triangle(vec2f(-3.0, -4.0), left, middle, right),
            sdf_triangle(vec2f(2.0, 0.0), left, right, middle),
        );
    return near_each(result, vec4f(2.0, 2.0, 5.0, 0.0));
}

// Check points far beyond the end of triangles whose corners are on a line only
// up to rounding. All three edge areas are then rounding errors, whose signs
// say nothing about the side the point is on. Every distance must be positive
// and equal to the distance from the nearest corner. The second count shows
// that the loop ran.
@expects(vec2u(0u, 4096u))
fn test_sdf_triangle_nearly_collinear_far_point() -> vec2u {
    var counts = vec2u(0u);
    for(var i = 1u; i <= 64u; i++) {
        let u = halton_2d(i);
        let start = u.yx * 2.0 - 1.0;
        let direction = vec2f(cos(tau * u.x), sin(tau * u.x));
        let middle = start + 0.37 * direction;
        let end = start + 0.9 * direction;
        for(var j = 1u; j <= 64u; j++) {
            let p = start + (0.9 + 0.1 * f32(j)) * direction;
            counts
                .x += u32(!(abs(sdf_triangle(p, start, middle, end) - 0.1 * f32(j)) <= tolerance));
            counts.y++;
        }
    }
    return counts;
}

// Sectors. With `narrow`, the ends are along (±0.6, 0.8), and with `wide`,
// along (±0.6, -0.8). Offsets of (0.8, -0.6) and (0.6, 0.8) are at right angles,
// so the distances from the ends come from right triangles.
const narrow = vec2f(0.6, 0.8);
const wide = vec2f(0.6, -0.8);

// Check beyond the outer arc, beyond the inner arc, and beside each end.
@expects(vec4<bool>(true))
fn test_sdf_sector_sides() -> vec4<bool> {
    let result = vec4f(
            sdf_sector(vec2f(0.0, 13.0), 5.0, 10.0, narrow),
            sdf_sector(vec2f(0.0, 1.0), 5.0, 10.0, narrow),
            sdf_sector(vec2f(6.6, 3.8), 5.0, 10.0, narrow),
            sdf_sector(vec2f(-6.6, 3.8), 5.0, 10.0, narrow),
        );
    return near_each(result, vec4f(3.0, 4.0, 3.0, 3.0));
}

// Check points nearest an outer corner, then an inner one, then inside near the
// inner arc, and inside near an end.
@expects(vec4<bool>(true))
fn test_sdf_sector_corners_and_inside() -> vec4<bool> {
    let result = vec4f(
            sdf_sector(vec2f(10.8, 9.4), 5.0, 10.0, narrow),
            sdf_sector(vec2f(-4.4, -0.8), 5.0, 10.0, narrow),
            sdf_sector(vec2f(0.0, 7.0), 5.0, 10.0, narrow),
            sdf_sector(vec2f(-3.8, 5.9), 5.0, 10.0, narrow),
        );
    return near_each(result, vec4f(5.0, 5.0, -2.0, -0.5));
}

// Check a sector wider than half a turn, in the gap: between the ends, nearest
// the inner corners, and nearest the outer corners. The last point is inside,
// next to an end.
@expects(vec4<bool>(true))
fn test_sdf_sector_wide_gap() -> vec4<bool> {
    let result = vec4f(
            sdf_sector(vec2f(0.0, -7.0), 5.0, 10.0, wide),
            sdf_sector(vec2f(0.0, -1.0), 5.0, 10.0, wide),
            sdf_sector(vec2f(0.0, -15.0), 5.0, 10.0, wide),
            sdf_sector(vec2f(4.6, -5.3), 5.0, 10.0, wide),
        );
    return near_each(result, vec4f(4.2, 4.242640687, 9.219544457, -0.5));
}

// Check a pie slice beyond its tip, inside near its ends, and beyond its arc.
// Then check a wide one above its tip, which is the nearest boundary point.
@expects(vec4<bool>(true))
fn test_sdf_sector_pie() -> vec4<bool> {
    let result = vec4f(
            sdf_sector(vec2f(0.0, -3.0), 0.0, 10.0, narrow),
            sdf_sector(vec2f(0.0, 5.0), 0.0, 10.0, narrow),
            sdf_sector(vec2f(0.0, 12.0), 0.0, 10.0, narrow),
            sdf_sector(vec2f(0.0, 1.0), 0.0, 10.0, wide),
        );
    return near_each(result, vec4f(3.0, -3.0, 2.0, -1.0));
}

// Check an arc: on it, on either side of it, and beside an end.
@expects(vec4<bool>(true))
fn test_sdf_sector_equal_radii() -> vec4<bool> {
    let result = vec4f(
            sdf_sector(vec2f(0.0, 5.0), 5.0, 5.0, narrow),
            sdf_sector(vec2f(0.0, 7.0), 5.0, 5.0, narrow),
            sdf_sector(vec2f(0.0, 2.0), 5.0, 5.0, narrow),
            sdf_sector(vec2f(4.6, 2.8), 5.0, 5.0, narrow),
        );
    return near_each(result, vec4f(0.0, 2.0, 3.0, 2.0));
}

// Check a zero angle, which leaves the segment from (0, 2) to (0, 6): on it,
// beside it, beyond its top, and on the opposite side of the origin at a
// distance between the two radii.
@expects(vec4<bool>(true))
fn test_sdf_sector_zero_angle() -> vec4<bool> {
    let zero = vec2f(0.0, 1.0);
    let result = vec4f(
            sdf_sector(vec2f(0.0, 4.0), 2.0, 6.0, zero),
            sdf_sector(vec2f(-3.0, 4.0), 2.0, 6.0, zero),
            sdf_sector(vec2f(3.0, 10.0), 2.0, 6.0, zero),
            sdf_sector(vec2f(0.0, -3.0), 2.0, 6.0, zero),
        );
    return near_each(result, vec4f(0.0, 3.0, 5.0, 5.0));
}

// Check a full turn along -y, where the ends would meet: inside the ring with
// no seam, in the hole, and beyond the ring. A zero inner radius leaves no hole,
// so the centre of the disc is as deep as its radius.
@expects(vec4<bool>(true))
fn test_sdf_sector_full_turn() -> vec4<bool> {
    let full = vec2f(0.0, -1.0);
    let result = vec4f(
            sdf_sector(vec2f(0.0, -7.0), 5.0, 10.0, full),
            sdf_sector(vec2f(0.0, -2.0), 5.0, 10.0, full),
            sdf_sector(vec2f(0.0, -12.0), 5.0, 10.0, full),
            sdf_sector(vec2f(0.0, 0.0), 0.0, 10.0, full),
        );
    return near_each(result, vec4f(-2.0, 3.0, 2.0, -10.0));
}

// Check a sector just short of a full turn. The gap between its ends is centred
// on -y, so a point there is outside, 7 * 2^-13 from each end. Treating the
// sector as closed would give -2.
@expects(true)
fn test_sdf_sector_almost_full_turn() -> bool {
    let result = sdf_sector(vec2f(0.0, -7.0), 5.0, 10.0, vec2f(0.0001220703125, -1.0));
    return abs(result - 0.0008544921875) <= 0.000001;
}

// Check sectors against the nearest of many points along their outline, for
// angles from a sliver to almost a full turn. No outline point may be closer
// than the distance, and the nearest must be within half the spacing of it. The
// point's polar angle and radius give the expected sign. The last component
// counts the samples, which shows that the loop ran.
@expects(vec4u(0u, 0u, 0u, 768u))
fn test_sdf_sector_nearest_outline_point() -> vec4u {
    const steps = 256u;
    const inner = 0.4;
    const outer = 1.0;
    var half_angles = array(0.05, 0.7, 0.5 * pi, 2.0, 2.8, 3.1);
    var wrong = vec3u(0u);
    var samples = 0u;
    for(var k = 0u; k < 6u; k++) {
        let half_angle = half_angles[k];
        let sin_cos = vec2f(sin(half_angle), cos(half_angle));
        for(var i = 1u; i <= 128u; i++) {
            let p = (halton_2d(i) * 2.0 - 1.0) * 1.5;
            let result = sdf_sector(p, inner, outer, sin_cos);
            samples++;

            // Walk along both arcs and both ends at once.
            var nearest = 1e30;
            for(var j = 0u; j <= steps; j++) {
                let t = f32(j) / f32(steps);
                let angle = (2.0 * t - 1.0) * half_angle;
                let direction = vec2f(sin(angle), cos(angle));
                let end = mix(inner, outer, t) * sin_cos;
                nearest = min(
                        nearest,
                        min(distance(p, inner * direction), distance(p, outer * direction)),
                    );
                nearest = min(nearest, min(distance(p, end), distance(p, vec2f(-end.x, end.y))));
            }
            let spacing = 2.0 * half_angle * outer / f32(steps);
            wrong.x += u32(!(abs(result) <= nearest + tolerance));
            wrong.y += u32(
                    !(nearest
                        <= abs(result) + 0.5 * max(spacing, (outer - inner) / f32(steps))
                        + tolerance),
                );

            let within = abs(atan2(p.x, p.y)) < half_angle && length(p) > inner
                && length(p) < outer;
            wrong.z += u32(abs(result) > 0.001 && (result < 0.0) != within);
        }
    }
    return vec4u(wrong, samples);
}

// Regular polygons.

// Check a pentagon with apothem 1. Its top corner is at (0, sqrt(5) - 1), and its
// bottom side ends at x = tan(36°). The points are above the top corner, below
// the bottom side, at (3, -4) from the bottom right corner, and at the centre.
@expects(vec4<bool>(true))
fn test_sdf_regular_polygon_pentagon() -> vec4<bool> {
    let result = vec4f(
            sdf_regular_polygon(vec2f(0.0, 3.0), 1.0, 5u),
            sdf_regular_polygon(vec2f(0.0, -3.0), 1.0, 5u),
            sdf_regular_polygon(vec2f(3.726542528, -5.0), 1.0, 5u),
            sdf_regular_polygon(vec2f(0.0, 0.0), 1.0, 5u),
        );
    return near_each(result, vec4f(1.763932023, 2.0, 5.0, -1.0));
}

// Check a square: beyond a corner, inside, beyond the left side, and on the
// diagonal, where two sides are equally near.
@expects(vec4<bool>(true))
fn test_sdf_regular_polygon_square() -> vec4<bool> {
    let result = vec4f(
            sdf_regular_polygon(vec2f(5.0, 6.0), 2.0, 4u),
            sdf_regular_polygon(vec2f(1.0, -1.5), 2.0, 4u),
            sdf_regular_polygon(vec2f(-4.0, 0.0), 2.0, 4u),
            sdf_regular_polygon(vec2f(-1.0, 1.0), 2.0, 4u),
        );
    return near_each(result, vec4f(5.0, -0.5, 2.0, -1.0));
}

// Check that zero apothem gives the distance to the origin.
@expects(vec4<bool>(true))
fn test_sdf_regular_polygon_zero_apothem() -> vec4<bool> {
    let result = vec4f(
            sdf_regular_polygon(vec2f(3.0, 4.0), 0.0, 3u),
            sdf_regular_polygon(vec2f(-3.0, 4.0), 0.0, 7u),
            sdf_regular_polygon(vec2f(-4.0, -3.0), 0.0, 8192u),
            sdf_regular_polygon(vec2f(0.0, 0.0), 0.0, 5u),
        );
    return near_each(result, vec4f(5.0, 5.0, 5.0, 0.0));
}

// The documented error, about 2^-18 times the largest length. Points are within
// 3 * sqrt(2) of the origin and corners are nearer.
const polygon_tolerance = 0.000017;

// Check the orientation shared with the shapes that have their own functions.
// The last component counts the samples.
@expects(vec4u(0u, 0u, 0u, 512u))
fn test_sdf_regular_polygon_matches_named_shapes() -> vec4u {
    var counts = vec4u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let p = (halton_2d(i) * 2.0 - 1.0) * 3.0;
        let result = vec3f(
                sdf_regular_polygon(p, 0.8, 3u),
                sdf_regular_polygon(p, 0.8, 4u),
                sdf_regular_polygon(p, 0.8, 6u),
            );
        let expected = vec3f(
                sdf_equilateral_triangle(p, 0.8),
                sdf_box_2d(p, vec2f(0.8)),
                sdf_hexagon(p, 0.8),
            );
        counts += vec4u(vec3u(!(abs(result - expected) <= vec3f(polygon_tolerance))), 1u);
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_3 =
    array<vec2f, 3>(
        0.8 / cos(pi / 3.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 3.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 3.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 3.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 3.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 3.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 3.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 3.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 3.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_3() -> vec2u {
    var corners = corners_3;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 3u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 3u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 3u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 3u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_5 =
    array<vec2f, 5>(
        0.8 / cos(pi / 5.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 5.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 5.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 5.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 5.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 5.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 5.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 5.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 5.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 5.0) * vec2f(
            cos((2.0 * 3.0 + 1.0) * pi / 5.0 - 0.5 * pi),
            sin((2.0 * 3.0 + 1.0) * pi / 5.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 5.0) * vec2f(
            cos((2.0 * 4.0 + 1.0) * pi / 5.0 - 0.5 * pi),
            sin((2.0 * 4.0 + 1.0) * pi / 5.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_5() -> vec2u {
    var corners = corners_5;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 5u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 5u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 5u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 5u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_7 =
    array<vec2f, 7>(
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 3.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 3.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 4.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 4.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 5.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 5.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 7.0) * vec2f(
            cos((2.0 * 6.0 + 1.0) * pi / 7.0 - 0.5 * pi),
            sin((2.0 * 6.0 + 1.0) * pi / 7.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_7() -> vec2u {
    var corners = corners_7;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 7u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 7u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 7u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 7u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_8 =
    array<vec2f, 8>(
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 3.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 3.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 4.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 4.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 5.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 5.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 6.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 6.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 8.0) * vec2f(
            cos((2.0 * 7.0 + 1.0) * pi / 8.0 - 0.5 * pi),
            sin((2.0 * 7.0 + 1.0) * pi / 8.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_8() -> vec2u {
    var corners = corners_8;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 8u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 8u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 8u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 8u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_13 =
    array<vec2f, 13>(
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 3.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 3.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 4.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 4.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 5.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 5.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 6.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 6.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 7.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 7.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 8.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 8.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 9.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 9.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 10.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 10.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 11.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 11.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 13.0) * vec2f(
            cos((2.0 * 12.0 + 1.0) * pi / 13.0 - 0.5 * pi),
            sin((2.0 * 12.0 + 1.0) * pi / 13.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_13() -> vec2u {
    var corners = corners_13;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 13u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 13u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 13u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 13u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// Corners in counter-clockwise order from the right end of the bottom side.
const corners_64 =
    array<vec2f, 64>(
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 0.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 0.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 1.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 1.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 2.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 2.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 3.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 3.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 4.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 4.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 5.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 5.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 6.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 6.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 7.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 7.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 8.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 8.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 9.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 9.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 10.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 10.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 11.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 11.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 12.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 12.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 13.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 13.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 14.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 14.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 15.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 15.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 16.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 16.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 17.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 17.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 18.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 18.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 19.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 19.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 20.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 20.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 21.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 21.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 22.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 22.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 23.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 23.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 24.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 24.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 25.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 25.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 26.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 26.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 27.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 27.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 28.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 28.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 29.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 29.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 30.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 30.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 31.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 31.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 32.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 32.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 33.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 33.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 34.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 34.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 35.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 35.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 36.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 36.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 37.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 37.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 38.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 38.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 39.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 39.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 40.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 40.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 41.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 41.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 42.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 42.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 43.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 43.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 44.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 44.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 45.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 45.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 46.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 46.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 47.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 47.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 48.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 48.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 49.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 49.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 50.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 50.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 51.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 51.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 52.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 52.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 53.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 53.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 54.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 54.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 55.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 55.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 56.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 56.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 57.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 57.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 58.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 58.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 59.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 59.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 60.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 60.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 61.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 61.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 62.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 62.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
        0.8 / cos(pi / 64.0) * vec2f(
            cos((2.0 * 63.0 + 1.0) * pi / 64.0 - 0.5 * pi),
            sin((2.0 * 63.0 + 1.0) * pi / 64.0 - 0.5 * pi),
        ),
    );

// Measure every side in turn and count the points where the nearest differs.
// Half the points are on lines through the corners, where rounding can pick
// either of two sides. The second component counts the samples.
@expects(vec2u(0u, 512u))
fn test_sdf_regular_polygon_every_side_64() -> vec2u {
    var corners = corners_64;
    var counts = vec2u(0u);
    for(var i = 1u; i <= 512u; i++) {
        let u = halton_2d(i);
        var p = (u * 2.0 - 1.0) * 3.0;
        if i % 2u == 0u {
            p = corners[(i / 2u) % 64u] * u.x * 2.0;
        }

        // Inside, the point is to the left of every side.
        var nearest = 1e30;
        var inside = true;
        for(var k = 0u; k < 64u; k++) {
            let a = corners[k];
            let b = corners[(k + 1u) % 64u];
            nearest = min(nearest, segment_distance_2d(p, a, b));
            inside &= (b.x - a.x) * (p.y - a.y) > (b.y - a.y) * (p.x - a.x);
        }
        let expected = select(nearest, -nearest, inside);
        counts.x += u32(!(abs(sdf_regular_polygon(p, 0.8, 64u) - expected) <= polygon_tolerance));
        counts.y++;
    }
    return counts;
}

// With the most sides, the outline is within 6e-8 of a circle, although a point
// may be assigned to a side next to the nearest one.
@expects(vec2u(0u, 1024u))
fn test_sdf_regular_polygon_most_sides() -> vec2u {
    var counts = vec2u(0u);
    for(var i = 1u; i <= 1024u; i++) {
        let p = (halton_2d(i) * 2.0 - 1.0) * 3.0;
        counts.x += u32(
                !(abs(sdf_regular_polygon(p, 0.8, 8192u) - (length(p) - 0.8)) <= polygon_tolerance),
            );
        counts.y++;
    }
    return counts;
}

// Check very small and very large shapes. Each case repeats distances from the
// tests above with every length multiplied by a power of two, then divides the
// result by it. In order: outside and inside a triangle, outside and inside a
// sector, and outside and inside a pentagon.

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_shapes_small() -> array<u32, 6> {
    var scale = 9.094947017729282e-13;
    let b = scale * vec2f(4.0, 0.0);
    let c = scale * vec2f(0.0, 3.0);
    let results = array(
            sdf_triangle(scale * vec2f(3.2, 3.1), vec2f(0.0), b, c),
            sdf_triangle(scale * vec2f(1.0), vec2f(0.0), b, c),
            sdf_sector(scale * vec2f(10.8, 9.4), scale * 5.0, scale * 10.0, narrow),
            sdf_sector(scale * vec2f(-3.8, 5.9), scale * 5.0, scale * 10.0, narrow),
            sdf_regular_polygon(scale * vec2f(3.726542528, -5.0), scale, 5u),
            sdf_regular_polygon(scale * vec2f(0.0, -0.25), scale, 5u),
        );
    let expected = array(2.0, -1.0, 5.0, -0.5, 5.0, -0.75);
    var wrong = array<u32, 6>();
    for(var i = 0u; i < 6u; i++) {
        wrong[i] = u32(!(abs(results[i] / scale - expected[i]) <= tolerance));
    }
    return wrong;
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_shapes_large() -> array<u32, 6> {
    var scale = 1099511627776.0;
    let b = scale * vec2f(4.0, 0.0);
    let c = scale * vec2f(0.0, 3.0);
    let results = array(
            sdf_triangle(scale * vec2f(3.2, 3.1), vec2f(0.0), b, c),
            sdf_triangle(scale * vec2f(1.0), vec2f(0.0), b, c),
            sdf_sector(scale * vec2f(10.8, 9.4), scale * 5.0, scale * 10.0, narrow),
            sdf_sector(scale * vec2f(-3.8, 5.9), scale * 5.0, scale * 10.0, narrow),
            sdf_regular_polygon(scale * vec2f(3.726542528, -5.0), scale, 5u),
            sdf_regular_polygon(scale * vec2f(0.0, -0.25), scale, 5u),
        );
    let expected = array(2.0, -1.0, 5.0, -0.5, 5.0, -0.75);
    var wrong = array<u32, 6>();
    for(var i = 0u; i < 6u; i++) {
        wrong[i] = u32(!(abs(results[i] / scale - expected[i]) <= tolerance));
    }
    return wrong;
}
