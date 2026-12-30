// Generated from src/shaders/sdf/primitives_2d.test.wesl.j2. Do not edit.
// A signed distance is negative inside a shape, zero on its outline and
// positive outside. These tests compare distances with hand calculations and
// independent measurements of the outlines. `exact.test.wesl.j2` also checks
// the gradients.
//
// The hand calculations use coordinates up to 15. A few rounding steps there
// amount to about 5e-6, so the checks allow 1e-5.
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

// All six orders of the corners should give the same distances for this 3–4–5
// triangle. The first two points lie 5 units beyond the right angle and a sharp
// corner respectively. The next three lie 2 units from the longest, bottom and
// left sides, the last level with the top corner. The final point is the centre
// of the inscribed circle, 1 unit inside each side.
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

    // Keep a separate error count for each ordering of the corners.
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

// Moving right along `y = 0` takes the points from outside to the leftmost
// corner and then inside. At `x = 2`, both sloping sides are `2 / sqrt(5)`
// away. At `x = 3.5`, the nearest side is the vertical one at `x = 4`.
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

// Three coincident corners leave a point. Any two coincident corners leave a
// segment. In each case the nearest point is 5 units away.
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

// Three corners on a line form a segment. Vary which argument holds the middle
// corner and measure beyond the right end, beside the segment, beyond the left
// end and on the segment.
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

// Rounding can move the three corners slightly off a common line. For points
// along its extension, rounding alone can determine the signs of all three edge
// tests. Each point is outside and should have a positive distance to the
// nearest corner. The second count records all 4096 samples.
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

// A ring sector has two circular arcs and two straight ends. The ends follow
// `(±0.6, 0.8)` for `narrow` and `(±0.6, -0.8)` for `wide`. The directions
// `(0.8, -0.6)` and `(0.6, 0.8)` are perpendicular, so right triangles give the
// expected distances to the ends.
const narrow = vec2f(0.6, 0.8);
const wide = vec2f(0.6, -0.8);

// All four points lie outside the sector, beyond the outer arc, in the hole and
// beside the two straight ends.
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

// The two outside points are closest to an outer and an inner corner
// respectively. The two inside points are closest to the inner arc and a
// straight end.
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

// A sector wider than half a turn leaves a gap below the origin. The first
// three points in the gap are closest to the straight ends, the inner corners
// and the outer corners respectively. The last point lies just inside an end.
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

// With no inner hole, the sector becomes a pie slice. Check beyond its tip,
// inside near both straight sides and beyond the arc. In the wide slice, the
// point just above the tip is closest to the tip itself.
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

// Equal radii leave only an arc. The distance is zero on the arc and positive
// on both sides and beyond its end.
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

// A zero angle leaves a segment from `(0, 2)` to `(0, 6)`. Check a point on it,
// one beside it and one beyond its top. The last point lies between the two
// radii but across the origin, 5 units from the lower end.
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

// A full turn closes the ring without a seam along -y. Check that direction
// inside the ring, in the hole and beyond the outer arc. With zero inner radius
// the ring becomes a disc, so the centre's signed distance is minus the radius.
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

// Just short of a full turn, the gap still leaves `(0, -7)` outside, about
// `7 * 2^-13` from either end. Closing the gap would give -2.
@expects(true)
fn test_sdf_sector_almost_full_turn() -> bool {
    let result = sdf_sector(vec2f(0.0, -7.0), 5.0, 10.0, vec2f(0.0001220703125, -1.0));
    return abs(result - 0.0008544921875) <= 0.000001;
}

// For sectors ranging from a sliver to nearly a full turn, compare the distance
// with samples along the outline. The nearest sample can be farther away by at
// most half the largest sample spacing, allowing for rounding.
//
// More than 0.001 from the outline, the point's angle and radius determine the
// expected sign. The last component checks that all 768 points were tested.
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

            // Sample both arcs and both straight ends at the same fraction of
            // their length.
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

// The apothem, the distance from the centre to each side, is 1. The top corner
// is at `(0, sqrt(5) - 1)` and the bottom right corner at `(tan(36°), -1)`.
// Check above the top corner, below the bottom side, at an offset of `(3, -4)`
// from the bottom right corner and at the centre.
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

// The first three points lie beyond a corner, inside near the bottom and beyond
// the left side. The last lies on a diagonal, equally close to two sides.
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

// With zero apothem, every polygon shrinks to the origin.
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

// The documented error is about 2^-18 times the largest length. All samples lie
// within `3 * sqrt(2)` of the origin and the corners lie closer, so 0.000017
// covers that bound.
const polygon_tolerance = 0.000017;

// The triangle, square and hexagon should have the same orientation and signed
// distances as their dedicated functions. The last component counts the
// samples.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// Start at the right end of the bottom side and list the corners
// counter-clockwise.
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

// Compare the signed distance with the shortest distance measured across all
// sides, using the point's position to choose the sign. Half the points lie on
// rays through corners, where rounding can favour either adjacent side. The
// second component counts the samples.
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

        // With corners in counter-clockwise order, an interior point lies to
        // the left of every directed side.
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

// At the maximum of 8192 sides, the outline stays within 6e-8 of a circle of
// radius 0.8. The circle gives a close reference even when rounding selects a
// neighbouring side.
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

// Scale every length by 2^-40 or 2^40, then divide the result by the same
// factor to recover the original distance. Each pair checks an outside point
// followed by an inside point, first for a triangle, then a sector and finally
// a pentagon.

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
