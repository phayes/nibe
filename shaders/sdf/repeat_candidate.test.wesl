// Generated from src/shaders/sdf/repeat_candidate.test.wesl.j2. Do not edit.
// Check the candidate functions, which repeat shapes without mirror symmetry.
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};
import nibe_gpu::rand::sequence::{halton_3d, r2};
import nibe_gpu::sdf::operators::{
    sdf_repeat_candidate_2d,
    sdf_repeat_candidate_3d,
    sdf_repeat_limited_candidate_2d,
    sdf_repeat_limited_candidate_3d,
    sdf_repeat_polar_candidate
};
import nibe_gpu::sdf::primitives::{sdf_circle, sdf_sphere};

// Allow for rounding at the coordinate sizes used here, all below 32.
const tolerance = 0.00001;

// A disk and a smaller one, far from the centre of a cell 4 by 3 units.
fn pair_2d(p: vec2f) -> f32 {
    return min(sdf_circle(p - vec2f(1.6, 1.1), 0.3), sdf_circle(p - vec2f(-0.4, -1.2), 0.2));
}

// A ball and a smaller one, far from the centre of a cell 4 by 3 by 2 units.
fn pair_3d(p: vec3f) -> f32 {
    return min(
            sdf_sphere(p - vec3f(1.6, 1.1, -0.6), 0.3),
            sdf_sphere(p - vec3f(-0.4, -1.2, 0.7), 0.2),
        );
}

fn repeated_2d(p: vec2f, cell: vec2f) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 4u; i++) {
        best = min(best, pair_2d(sdf_repeat_candidate_2d(p, cell, i).local));
    }
    return best;
}

fn repeated_limited_2d(p: vec2f, cell: vec2f, count: vec2u) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 4u; i++) {
        best = min(best, pair_2d(sdf_repeat_limited_candidate_2d(p, cell, count, i).local));
    }
    return best;
}

fn repeated_3d(p: vec3f, cell: vec3f) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 8u; i++) {
        best = min(best, pair_3d(sdf_repeat_candidate_3d(p, cell, i).local));
    }
    return best;
}

fn repeated_limited_3d(p: vec3f, cell: vec3f, count: vec3u) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 8u; i++) {
        best = min(best, pair_3d(sdf_repeat_limited_candidate_3d(p, cell, count, i).local));
    }
    return best;
}

// One disk at (1.5, 0) in each cell, 4 units apart, has copies at x = -2.5, 1.5
// and 5.5. From (-1.9, 0), in cell 0, the nearest copy is 0.6 away in cell -1.
// From (3.5, 0), in cell 1, both nearest copies are 2 away.
@expects(vec2<bool>(true))
fn test_candidate_2d_copy_in_next_cell() -> vec2<bool> {
    var best = vec2f(1e30);
    for(var i = 0u; i < 4u; i++) {
        let a = sdf_repeat_candidate_2d(vec2f(-1.9, 0.0), vec2f(4.0), i).local;
        let b = sdf_repeat_candidate_2d(vec2f(3.5, 0.0), vec2f(4.0), i).local;
        best = min(best, vec2f(length(a - vec2f(1.5, 0.0)), length(b - vec2f(1.5, 0.0))) - 0.25);
    }
    return approx_eq_each_vec2f(best, vec2f(0.35, 1.75), tolerance, 0.0);
}

// The candidates for (5, -1) with cells 4 by 3 are the cells centred at x = 4
// and 8, and at y = -3 and 0. Their order is not documented, so add up the
// indices, 1 and 2 along x and -1 and 0 along y, each twice. Do the same for the
// local coordinates, 1 and -3 along x and 2 and -1 along y. `seen` has one bit
// for each of the four cells.
@expects(vec4<bool>(true))
fn test_candidate_2d_cells() -> vec4<bool> {
    var index_sum = vec2i(0);
    var local_sum = vec2f(0.0);
    var seen = 0u;
    var consistent = true;
    for(var i = 0u; i < 4u; i++) {
        let c = sdf_repeat_candidate_2d(vec2f(5.0, -1.0), vec2f(4.0, 3.0), i);
        index_sum += c.index;
        local_sum += c.local;
        seen |= 1u << u32((c.index.x - 1) + 2 * (c.index.y + 1));
        consistent &= all(c.local + vec2f(c.index) * vec2f(4.0, 3.0) == vec2f(5.0, -1.0));
    }
    return vec4(
            all(index_sum == vec2i(6, -2)),
            all(local_sum == vec2f(-4.0, 2.0)),
            seen == 15u,
            consistent,
        );
}

// Negative spacing reverses the numbering but keeps the same cells: along x,
// the centres 4 and 8 become cells -1 and -2.
@expects(vec3<bool>(true))
fn test_candidate_2d_negative_cell() -> vec3<bool> {
    var seen = 0u;
    var consistent = true;
    for(var i = 0u; i < 4u; i++) {
        let c = sdf_repeat_candidate_2d(vec2f(5.0, -1.0), vec2f(-4.0, 3.0), i);
        seen |= 1u << u32((c.index.x + 2) + 2 * (c.index.y + 1));
        consistent &= all(c.local + vec2f(c.index) * vec2f(-4.0, 3.0) == vec2f(5.0, -1.0));
    }
    let same = abs(
            repeated_2d(vec2f(5.0, -1.0), vec2f(-4.0, 3.0))
            - repeated_2d(vec2f(5.0, -1.0), vec2f(4.0, 3.0)),
        );
    return vec3(seen == 15u, consistent, same <= tolerance);
}

// Eight distinct cells: the corners of the block of centres around the point.
@expects(vec2<bool>(true))
fn test_candidate_3d_cells() -> vec2<bool> {
    let p = vec3f(5.0, -1.0, 0.5);
    let cell = vec3f(4.0, 3.0, 2.0);
    var seen = 0u;
    var consistent = true;
    for(var i = 0u; i < 8u; i++) {
        let c = sdf_repeat_candidate_3d(p, cell, i);
        seen |= 1u << u32((c.index.x - 1) + 2 * (c.index.y + 1) + 4 * c.index.z);
        consistent &= all(c.local + vec3f(c.index) * cell == p);
    }
    return vec2(seen == 255u, consistent);
}

// Compare with every copy within three cells, placed by hand. Counts the points
// where the two disagree, and then all the points, which shows that the loop ran
// to the end. The other tests against all copies count the same way.
@expects(vec2u(0u, 200u))
fn test_candidate_2d_matches_all_copies() -> vec2u {
    let cell = vec2f(4.0, 3.0);
    var wrong = 0u;
    var points = 0u;
    for(var k = 0u; k < 200u; k++) {
        let p = (r2(k) - 0.5) * vec2f(9.0, 7.0);
        var expected = 1e30;
        for(var j = 0u; j < 49u; j++) {
            let copy = vec2f(f32(j % 7u), f32(j / 7u)) - 3.0;
            expected = min(expected, pair_2d(p - copy * cell));
        }
        wrong += u32(abs(repeated_2d(p, cell) - expected) > tolerance);
        points++;
    }
    return vec2u(wrong, points);
}

@expects(vec2u(0u, 200u))
fn test_candidate_3d_matches_all_copies() -> vec2u {
    let cell = vec3f(4.0, 3.0, 2.0);
    var wrong = 0u;
    var points = 0u;
    for(var k = 0u; k < 200u; k++) {
        let p = (halton_3d(k) - 0.5) * vec3f(9.0, 7.0, 5.0);
        var expected = 1e30;
        for(var j = 0u; j < 343u; j++) {
            let copy = vec3f(f32(j % 7u), f32((j / 7u) % 7u), f32(j / 49u)) - 3.0;
            expected = min(expected, pair_3d(p - copy * cell));
        }
        wrong += u32(abs(repeated_3d(p, cell) - expected) > tolerance);
        points++;
    }
    return vec2u(wrong, points);
}

// A grid of 3 by 2 cells has centres at x = -4, 0, 4 and y = -1.5, 1.5. The
// points reach well beyond it on every side. The third component counts
// disagreements when `cell` is negative along x, which places the same cells.
@expects(vec3u(0u, 300u, 0u))
fn test_limited_candidate_2d_matches_all_copies() -> vec3u {
    let cell = vec2f(4.0, 3.0);
    var wrong = 0u;
    var wrong_negative = 0u;
    var points = 0u;
    for(var k = 0u; k < 300u; k++) {
        let p = (r2(k) - 0.5) * vec2f(30.0, 20.0);
        var expected = 1e30;
        for(var j = 0u; j < 6u; j++) {
            let centre = vec2f(f32(j % 3u) * 4.0 - 4.0, f32(j / 3u) * 3.0 - 1.5);
            expected = min(expected, pair_2d(p - centre));
        }
        wrong += u32(abs(repeated_limited_2d(p, cell, vec2u(3u, 2u)) - expected) > tolerance);
        let negative = repeated_limited_2d(p, vec2f(-4.0, 3.0), vec2u(3u, 2u));
        wrong_negative += u32(abs(negative - expected) > tolerance);
        points++;
    }
    return vec3u(wrong, points, wrong_negative);
}

// 2 by 1 by 3 cells have centres at x = -2, 2, at y = 0 and at z = -2, 0, 2.
@expects(vec2u(0u, 300u))
fn test_limited_candidate_3d_matches_all_copies() -> vec2u {
    let cell = vec3f(4.0, 3.0, 2.0);
    var wrong = 0u;
    var points = 0u;
    for(var k = 0u; k < 300u; k++) {
        let p = (halton_3d(k) - 0.5) * vec3f(24.0, 16.0, 16.0);
        var expected = 1e30;
        for(var j = 0u; j < 6u; j++) {
            let centre = vec3f(f32(j % 2u) * 4.0 - 2.0, 0.0, f32(j / 2u) * 2.0 - 2.0);
            expected = min(expected, pair_3d(p - centre));
        }
        wrong += u32(abs(repeated_limited_3d(p, cell, vec3u(2u, 1u, 3u)) - expected) > tolerance);
        points++;
    }
    return vec2u(wrong, points);
}

// A grid of 4 by 3 by 2 cells, 2 units apart, has centres at x = -3, -1, 1, 3, at
// y = -2, 0, 2 and at z = -1, 1. The point is between x cells 2 and 3 and
// between y cells 0 and 1, and beyond the last z cell, which is then the only
// candidate along z. `seen` has one bit for each of the 24 cells: 2, 3, 6 and 7
// of the 12 with z index 1.
@expects(vec2<bool>(true))
fn test_limited_candidate_3d_cells() -> vec2<bool> {
    let p = vec3f(1.5, -0.5, 4.0);
    var seen = 0u;
    var consistent = true;
    for(var i = 0u; i < 8u; i++) {
        let c = sdf_repeat_limited_candidate_3d(p, vec3f(2.0), vec3u(4u, 3u, 2u), i);
        seen |= 1u << (u32(c.index.x) + 4u * u32(c.index.y) + 12u * u32(c.index.z));
        consistent &= all(c.local + (vec3f(c.index) * 2.0 - vec3f(3.0, 2.0, 1.0)) == p);
    }
    return vec2(seen == 0xcc000u, consistent);
}

// Negative spacing along x puts cell 0 at the most positive end: cells 0 to 3 are
// centred at x = 3, 1, -1 and -3. The point 2.5 lies between cells 0 and 1, and
// 9 is beyond cell 0.
@expects(vec3<bool>(true))
fn test_limited_candidate_2d_negative_cell() -> vec3<bool> {
    let cell = vec2f(-2.0, 2.0);
    let count = vec2u(4u, 1u);
    var seen = 0u;
    var local = array<f32, 4>();
    for(var i = 0u; i < 2u; i++) {
        let c = sdf_repeat_limited_candidate_2d(vec2f(2.5, 0.0), cell, count, i);
        seen |= 1u << u32(c.index.x);
        local[c.index.x] = c.local.x;
    }
    let beyond = vec2i(
            sdf_repeat_limited_candidate_2d(vec2f(9.0, 0.0), cell, count, 0u).index.x,
            sdf_repeat_limited_candidate_2d(vec2f(9.0, 0.0), cell, count, 1u).index.x,
        );
    return vec3(
            seen == 3u,
            all(vec2f(local[0], local[1]) == vec2f(-0.5, 1.5)),
            all(beyond == vec2i(0)),
        );
}

// In a grid 4 cells wide with centres at -3, -1, 1 and 3, the point 0.5 lies
// between cells 1 and 2. Beyond either end, both candidates are the edge cell.
@expects(vec4<bool>(true))
fn test_limited_candidate_2d_cells() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(4u, 1u);
    let below = sdf_repeat_limited_candidate_2d(vec2f(0.5, 0.0), cell, count, 0u);
    let above = sdf_repeat_limited_candidate_2d(vec2f(0.5, 0.0), cell, count, 1u);
    let left = vec2i(
            sdf_repeat_limited_candidate_2d(vec2f(-9.0, 0.0), cell, count, 0u).index.x,
            sdf_repeat_limited_candidate_2d(vec2f(-9.0, 0.0), cell, count, 1u).index.x,
        );
    let right = vec2i(
            sdf_repeat_limited_candidate_2d(vec2f(9.0, 0.0), cell, count, 0u).index.x,
            sdf_repeat_limited_candidate_2d(vec2f(9.0, 0.0), cell, count, 1u).index.x,
        );
    return vec4(
            all(vec2i(below.index.x, above.index.x) == vec2i(1, 2)),
            all(vec2f(below.local.x, above.local.x) == vec2f(1.5, -0.5)),
            all(left == vec2i(0)),
            all(right == vec2i(3)),
        );
}

// The largest even and odd counts, with cells 1 unit wide. Near the origin,
// the even axis has centres at -0.5 and 0.5 in cells 8388607 and 8388608,
// and the odd axis has centres at 0 and 1 in cells 8388607 and 8388608. In
// 3D, the two cells along z have centres at -0.5 and 0.5.
@expects(vec4<bool>(true))
fn test_limited_candidate_2d_largest_counts() -> vec4<bool> {
    let p = vec2f(0.25, 0.3);
    let cell = vec2f(1.0);
    let count = vec2u(16777216u, 16777215u);
    let first = sdf_repeat_limited_candidate_2d(p, cell, count, 0u);
    let last = sdf_repeat_limited_candidate_2d(p, cell, count, 3u);
    return vec4(
            all(approx_eq_each_vec2f(first.local, vec2f(0.75, 0.3), tolerance, 0.0)),
            all(first.index == vec2i(8388607, 8388607)),
            all(approx_eq_each_vec2f(last.local, vec2f(-0.25, -0.7), tolerance, 0.0)),
            all(last.index == vec2i(8388608, 8388608)),
        );
}

@expects(vec4<bool>(true))
fn test_limited_candidate_3d_largest_counts() -> vec4<bool> {
    let p = vec3f(0.25, 0.3, 0.3);
    let cell = vec3f(1.0);
    let count = vec3u(16777216u, 16777215u, 2u);
    let first = sdf_repeat_limited_candidate_3d(p, cell, count, 0u);
    let last = sdf_repeat_limited_candidate_3d(p, cell, count, 7u);
    return vec4(
            all(approx_eq_each_vec3f(first.local, vec3f(0.75, 0.3, 0.8), tolerance, 0.0)),
            all(first.index == vec3i(8388607, 8388607, 0)),
            all(approx_eq_each_vec3f(last.local, vec3f(-0.25, -0.7, -0.2), tolerance, 0.0)),
            all(last.index == vec3i(8388608, 8388608, 1)),
        );
}

// Copies that differ from cell to cell. Only cells with x index -1 hold a
// disk, of radius 0.05 at (1.9, 0). From (0.1, 0), the candidates along x are 0 and
// 1, so they miss the copy 2.15 away. Half a cell, 2, is still a bound.
@expects(vec2<bool>(true))
fn test_candidate_2d_varying_copies_bound() -> vec2<bool> {
    var best = 1e30;
    for(var i = 0u; i < 4u; i++) {
        let c = sdf_repeat_candidate_2d(vec2f(0.1, 0.0), vec2f(4.0), i);
        if c.index.x == -1 {
            best = min(best, sdf_circle(c.local - vec2f(1.9, 0.0), 0.05));
        }
    }
    let nearest = length(vec2f(0.1, 0.0) - vec2f(-4.0 + 1.9, 0.0)) - 0.05;
    return vec2(best > nearest, min(best, 2.0) <= nearest);
}

// Values of `i` past the last candidate start again from the first.
@expects(vec3<bool>(true))
fn test_candidates_start_again() -> vec3<bool> {
    let p = vec3f(5.0, -1.0, 0.5);
    let cell = vec3f(4.0, 3.0, 2.0);
    return vec3(
            all(sdf_repeat_candidate_2d(p.xy, cell.xy, 5u).index == vec2i(2, -1)),
            all(sdf_repeat_candidate_3d(p, cell, 13u).index == vec3i(2, -1, 1)),
            sdf_repeat_polar_candidate(vec2f(2.0, 0.1), 6u, 2u).index == 0u
            && sdf_repeat_polar_candidate(vec2f(2.0, 0.1), 6u, 3u).index == 1u,
        );
}

// A disk of radius 0.1 near the edge of sector 0.
fn polar_disk(p: vec2f, count: u32, centre: vec2f) -> f32 {
    return min(
            sdf_circle(sdf_repeat_polar_candidate(p, count, 0u).local - centre, 0.1),
            sdf_circle(sdf_repeat_polar_candidate(p, count, 1u).local - centre, 0.1),
        );
}

// Four sectors, with a disk centred at (1, 0.75) in sector 0. Quarter turns take
// it to (-0.75, 1), (-1, -0.75) and (0.75, -1). The point (1, -0.5) is in sector 0,
// but the copy in sector 3 is nearest, at (0.25, 0.5) from it. The other
// points are quarter turns of that one.
@expects(vec4<bool>(true))
fn test_polar_candidate_copy_in_next_sector() -> vec4<bool> {
    let centre = vec2f(1.0, 0.75);
    let result = vec4f(
            polar_disk(vec2f(1.0, -0.5), 4u, centre),
            polar_disk(vec2f(0.5, 1.0), 4u, centre),
            polar_disk(vec2f(-1.0, 0.5), 4u, centre),
            polar_disk(vec2f(-0.5, -1.0), 4u, centre),
        );
    return approx_eq_each_vec4f(result, vec4f(sqrt(0.3125) - 0.1), tolerance, 0.0);
}

// The second candidate wraps around: from just below the positive x axis it is
// the last sector, and from above it is sector 1. With one sector, both are 0.
@expects(vec4<bool>(true))
fn test_polar_candidate_indices() -> vec4<bool> {
    let above = vec2f(2.0, 0.1);
    let below = vec2f(2.0, -0.1);
    return vec4(
            sdf_repeat_polar_candidate(above, 6u, 0u).index == 0u
            && sdf_repeat_polar_candidate(above, 6u, 1u).index == 1u,
            sdf_repeat_polar_candidate(below, 6u, 0u).index == 0u
            && sdf_repeat_polar_candidate(below, 6u, 1u).index == 5u,
            sdf_repeat_polar_candidate(below, 1u, 0u).index == 0u
            && sdf_repeat_polar_candidate(below, 1u, 1u).index == 0u,
            all(sdf_repeat_polar_candidate(below, 1u, 1u).local == below),
        );
}

// Compare with every copy, for 1 to 9 sectors. The disk sits 0.8 of the way to
// the edge of its sector. Its centre is placed with `sin` and `cos`,
// whose permitted error of 2^-11 sets the tolerance.
@expects(vec2u(0u, 900u))
fn test_polar_candidate_matches_all_copies() -> vec2u {
    var wrong = 0u;
    var points = 0u;
    for(var count = 1u; count <= 9u; count++) {
        let sector = tau / f32(count);
        let offset = min(0.4 * sector, 2.5);
        for(var k = 0u; k < 100u; k++) {
            let p = (r2(k) - 0.5) * 5.0;
            var expected = 1e30;
            for(var j = 0u; j < count; j++) {
                let turn = f32(j) * sector + offset;
                let angle = select(turn, turn - tau, turn > 0.5 * tau);
                expected = min(expected, length(p - 1.5 * vec2f(cos(angle), sin(angle))) - 0.1);
            }
            let actual = polar_disk(p, count, 1.5 * vec2f(cos(offset), sin(offset)));
            wrong += u32(abs(actual - expected) > 0.003);
            points++;
        }
    }
    return vec2u(wrong, points);
}

// With 8192 sectors, the documented limit, a point 1000 from the origin just
// below the middle of a sector still finds the copies on both sides of it.
// Sectors are 0.767 wide there. A dot at the upper edge of each sector lies
// half a sector, 0.3835, above its middle, so the dot one sector down is 0.3335
// below a point that is 0.05 below the middle.
@expects(vec2<bool>(true))
fn test_polar_candidate_narrow_sectors() -> vec2<bool> {
    let dot = vec2f(1000.0, 0.3834951);
    let p = vec2f(1000.0, -0.05);
    let first = sdf_repeat_polar_candidate(p, 8192u, 0u);
    let second = sdf_repeat_polar_candidate(p, 8192u, 1u);
    let nearest = min(length(first.local - dot), length(second.local - dot));
    return vec2(abs(nearest - 0.3335) <= 0.004, first.index + second.index == 8191u);
}

// 3D spacing along a single axis: the ball near the top of its cell at z = 0.9 is
// 0.3 from the point just above the boundary to the next cell.
@expects(vec3<bool>(true))
fn test_candidate_3d_copy_in_next_cell() -> vec3<bool> {
    var best = vec3f(1e30);
    for(var i = 0u; i < 8u; i++) {
        let cell = vec3f(2.0);
        best = min(
                best,
                vec3f(
                    length(
                        sdf_repeat_candidate_3d(vec3f(0.0, 0.0, 1.2), cell, i).local
                        - vec3f(0.0, 0.0, 0.9),
                    ),
                    length(
                        sdf_repeat_candidate_3d(vec3f(0.0, 1.2, 0.0), cell, i).local
                        - vec3f(0.0, 0.9, 0.0),
                    ),
                    length(
                        sdf_repeat_candidate_3d(vec3f(1.2, 0.0, 0.0), cell, i).local
                        - vec3f(0.9, 0.0, 0.0),
                    ),
                ),
            );
    }
    return approx_eq_each_vec3f(best, vec3f(0.3), tolerance, 0.0);
}
