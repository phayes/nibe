// Generated from src/shaders/draw/pattern.test.wesl.j2. Do not edit.
// Expected averages are worked out by hand: the covered length inside the
// footprint divided by the footprint. Comments give the interval and the parts
// of it that are covered.
//
// `tol` allows for a few roundings of values up to 1. The `dense` tests compare
// with a plain sum of point samples from their own pattern definitions.

import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::draw::pattern::{checkerboard_coverage, grid_coverage, stripe_coverage};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

const tol = 0.000001;

// Stripes.

// A footprint of zero samples a point. The start of a stripe is covered and
// its end is not, in negative cycles too.
@expects(array<f32, 8>(1.0, 1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0))
fn test_stripe_point_samples() -> array<f32, 8> {
    return array<f32, 8>(
            stripe_coverage(0.0, 0.25, 0.0),
            stripe_coverage(0.2, 0.25, 0.0),
            stripe_coverage(0.25, 0.25, 0.0),
            stripe_coverage(0.9, 0.25, 0.0),
            stripe_coverage(-1.0, 0.25, 0.0),
            stripe_coverage(-0.75, 0.25, 0.0),
            stripe_coverage(-0.5, 0.75, 0.0),
            stripe_coverage(-0.25, 0.75, 0.0),
        );
}

// Halfway through a cycle, with a duty of exactly a half and just more. The
// positions 0.5 and 1.5 round to the nearest even integer from opposite sides.
@expects(vec4f(0.0, 0.0, 1.0, 1.0))
fn test_stripe_point_half_cycle() -> vec4f {
    return vec4f(
            stripe_coverage(0.5, 0.5, 0.0),
            stripe_coverage(1.5, 0.5, 0.0),
            stripe_coverage(0.5, 0.5625, 0.0),
            stripe_coverage(1.5, 0.5625, 0.0),
        );
}

// A tiny negative position, -2^-30, is at the end of its cycle.
@expects(vec3f(0.0, 0.0, 1.0))
fn test_stripe_point_tiny_negative() -> vec3f {
    let position = -9.313225746154785e-10;
    return vec3f(
            stripe_coverage(position, 0.5, 0.0),
            stripe_coverage(position, 0.9375, 0.0),
            stripe_coverage(position, 1.0, 0.0),
        );
}

// Duties of 0 and 1 are uniform for every footprint.
@expects(vec4<bool>(true))
fn test_stripe_extreme_duties() -> vec4<bool> {
    return vec4(
            stripe_coverage(0.0, 0.0, 0.0) == 0.0 && stripe_coverage(0.0, 0.0, 0.3) == 0.0,
            stripe_coverage(-0.5, 0.0, 1.0) == 0.0 && stripe_coverage(0.4, 0.0, 7.3) == 0.0,
            near(stripe_coverage(0.0, 1.0, 0.3), 1.0, tol) && stripe_coverage(0.5, 1.0, 0.0) == 1.0,
            near(stripe_coverage(0.4, 1.0, 7.3), 1.0, tol),
        );
}

@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_partial_cycle() -> array<u32, 6> {
    return array<u32, 6>(
            // [-0.03, 0.07]: 0.07 covered at a rising edge.
            u32(near(stripe_coverage(0.02, 0.25, 0.1), 0.7, tol)),
            // [0.18, 0.28]: 0.07 covered at a falling edge.
            u32(near(stripe_coverage(0.23, 0.25, 0.1), 0.7, tol)),
            // [0.125, 0.625]: 0.125 covered.
            u32(near(stripe_coverage(0.375, 0.25, 0.5), 0.25, tol)),
            // [-0.125, 0.375]: the whole stripe, 0.25, lies inside.
            u32(near(stripe_coverage(0.125, 0.25, 0.5), 0.5, tol)),
            // [0.5, 1.3]: 0.25 of one stripe and 0.3 of the next.
            u32(near(stripe_coverage(0.9, 0.75, 0.8), 0.6875, tol)),
            // [0.2, 0.9]: 0.55 covered, ending in the gap.
            u32(near(stripe_coverage(0.55, 0.75, 0.7), 0.785714286, tol)),
        );
}

@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_many_cycles() -> array<u32, 6> {
    return array<u32, 6>(
            // Whole numbers of cycles, odd and even.
            u32(near(stripe_coverage(0.3, 0.3, 1.0), 0.3, tol)),
            u32(near(stripe_coverage(-0.45, 0.3, 2.0), 0.3, tol)),
            u32(near(stripe_coverage(0.1, 0.3, 3.0), 0.3, tol)),
            // [-0.65, 0.85]: one stripe, 0.25 of 1.5.
            u32(near(stripe_coverage(0.1, 0.25, 1.5), 0.166666667, tol)),
            // [-0.95, 1.55]: 0.2 + 0.25 + 0.25 of 2.5.
            u32(near(stripe_coverage(0.3, 0.25, 2.5), 0.28, tol)),
            // [-499.95, 500.55]: 1000 whole cycles hold 250, and the remaining
            // [0.05, 0.55] holds 0.2.
            u32(near(stripe_coverage(0.3, 0.25, 1000.5), 0.250074963, tol)),
        );
}

// Near an edge, coverage is `0.5 ± distance / footprint` however narrow the
// footprint is. Positions here are 2^-30 from the start and 2^-24 from the end.
@expects(vec4<bool>(true))
fn test_stripe_narrow_footprint() -> vec4<bool> {
    return vec4(
            near(stripe_coverage(9.313225746154785e-10, 0.25, 3.725290298461914e-9), 0.75, tol),
            near(stripe_coverage(-9.313225746154785e-10, 0.25, 3.725290298461914e-9), 0.25, tol),
            near(stripe_coverage(0.25000005960464478, 0.25, 2.384185791015625e-7), 0.25, tol),
            near(stripe_coverage(0.24999994039535522, 0.25, 2.384185791015625e-7), 0.75, tol),
        );
}

// The same far from zero, where adjacent positions are 2^-11 apart. Each
// position is 2^-10 from an edge, an eighth of the footprint of 2^-7.
@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_narrow_far_from_zero() -> array<u32, 6> {
    let footprint = 0.0078125;
    return array<u32, 6>(
            u32(near(stripe_coverage(4097.0009765625, 0.25, footprint), 0.625, tol)),
            u32(near(stripe_coverage(4096.9990234375, 0.25, footprint), 0.375, tol)),
            u32(near(stripe_coverage(4097.2509765625, 0.25, footprint), 0.375, tol)),
            u32(near(stripe_coverage(-4096.9990234375, 0.25, footprint), 0.625, tol)),
            u32(near(stripe_coverage(-4096.2490234375, 0.75, footprint), 0.375, tol)),
            u32(near(stripe_coverage(-4096.2509765625, 0.75, footprint), 0.625, tol)),
        );
}

// A footprint of 2^-10 around position 4096. Positions are 2^-12 apart just
// below 4096 and 2^-11 apart above it, a quarter and half of the footprint.
@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_narrowest_far_from_zero() -> array<u32, 6> {
    let footprint = 0.0009765625;
    return array<u32, 6>(
            // On an edge.
            u32(near(stripe_coverage(4096.0, 0.25, footprint), 0.5, tol)),
            u32(near(stripe_coverage(4096.25, 0.25, footprint), 0.5, tol)),
            // 2^-12 before and after the start of a stripe, then after its end.
            u32(near(stripe_coverage(4095.999755859375, 0.25, footprint), 0.25, tol)),
            u32(near(stripe_coverage(4095.000244140625, 0.25, footprint), 0.75, tol)),
            u32(near(stripe_coverage(4095.250244140625, 0.25, footprint), 0.25, tol)),
            // 2^-11 after the start of a stripe, so just inside it.
            u32(near(stripe_coverage(4096.00048828125, 0.25, footprint), 1.0, tol)),
        );
}

// Grid lines.

// A footprint of zero samples a point. Lines include their lower edge and not
// their upper one, so a zero-width line vanishes and full-width lines leave no
// gap, even halfway between integers.
@expects(array<f32, 8>(1.0, 0.0, 1.0, 1.0, 0.0, 0.0, 1.0, 1.0))
fn test_grid_point_samples() -> array<f32, 8> {
    let point = vec2f(0.0);
    return array<f32, 8>(
            grid_coverage(vec2f(-0.125, 0.5), vec2f(0.25), point),
            grid_coverage(vec2f(0.125, 0.5), vec2f(0.25), point),
            grid_coverage(vec2f(0.5, 3.0), vec2f(0.25), point),
            grid_coverage(vec2f(-2.0, 7.0), vec2f(0.25), point),
            grid_coverage(vec2f(0.4, 0.6), vec2f(0.25), point),
            grid_coverage(vec2f(1.0, 2.0), vec2f(0.0), point),
            grid_coverage(vec2f(0.5, 0.25), vec2f(1.0, 0.0), point),
            grid_coverage(vec2f(1.5, 0.25), vec2f(1.0, 0.0), point),
        );
}

@expects(array<u32, 7>(1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_grid_averages() -> array<u32, 7> {
    return array<u32, 7>(
            // Centred on a crossing: 0.1 and 0.2 of 0.4. Counting the crossing
            // once gives 0.25 + 0.5 - 0.125.
            u32(near(grid_coverage(vec2f(0.0), vec2f(0.1, 0.2), vec2f(0.4)), 0.625, tol)),
            // Only the lines of one axis: [0.05, 0.35] holds 0.05 of 0.3.
            u32(
                near(
                    grid_coverage(vec2f(0.2, 0.0), vec2f(0.2, 0.0), vec2f(0.3, 0.7)),
                    0.166666667,
                    tol,
                ),
            ),
            u32(
                near(
                    grid_coverage(vec2f(0.0, 0.2), vec2f(0.0, 0.2), vec2f(0.7, 0.3)),
                    0.166666667,
                    tol,
                ),
            ),
            // [0.05, 0.95] meets two lines per axis: 0.1 and 0.3 of 0.9.
            // The uncovered part is 8/9 * 2/3.
            u32(near(grid_coverage(vec2f(0.5), vec2f(0.2, 0.4), vec2f(0.9)), 0.407407407, tol)),
            // [-0.7, -0.1] and [0.1, 0.7], with lines 0.8 wide: 0.1 of one line
            // and 0.3 of the other in each.
            u32(
                near(
                    grid_coverage(vec2f(-0.4, 0.5), vec2f(0.8, 0.0), vec2f(0.6, 0.2)),
                    0.666666667,
                    tol,
                ),
            ),
            u32(
                near(
                    grid_coverage(vec2f(0.4, 0.5), vec2f(0.8, 0.0), vec2f(0.6, 0.2)),
                    0.666666667,
                    tol,
                ),
            ),
            // Whole numbers of cells: 0.1 + 0.2 - 0.02.
            u32(
                near(
                    grid_coverage(vec2f(0.37, -0.21), vec2f(0.1, 0.2), vec2f(100.0, 3.0)),
                    0.28,
                    tol,
                ),
            ),
        );
}

// Only one axis has a footprint. On a line of the sampled axis, everything is
// covered; between them, the other axis sets the result.
@expects(vec4<bool>(true))
fn test_grid_one_zero_footprint() -> vec4<bool> {
    return vec4(
            near(grid_coverage(vec2f(0.05, 0.5), vec2f(0.2, 0.1), vec2f(0.0, 0.5)), 1.0, tol),
            near(grid_coverage(vec2f(0.3, 0.0), vec2f(0.2, 0.1), vec2f(0.0, 0.4)), 0.25, tol),
            near(grid_coverage(vec2f(0.5, 0.05), vec2f(0.1, 0.2), vec2f(0.5, 0.0)), 1.0, tol),
            near(grid_coverage(vec2f(0.0, 0.3), vec2f(0.1, 0.2), vec2f(0.4, 0.0)), 0.25, tol),
        );
}

// Lines of width 1 leave no seam where they meet, and lines of width 0 add
// nothing where they lie.
@expects(vec3<bool>(true))
fn test_grid_extreme_widths() -> vec3<bool> {
    return vec3(
            near(grid_coverage(vec2f(0.5, 0.3), vec2f(1.0, 0.0), vec2f(0.1)), 1.0, tol),
            near(grid_coverage(vec2f(0.2, 0.3), vec2f(1.0, 0.0), vec2f(2.6)), 1.0, tol),
            grid_coverage(vec2f(0.0), vec2f(0.0), vec2f(0.1)) == 0.0,
        );
}

// Far from the origin, 2^-10 inside or outside an edge of a line 0.25 wide,
// with a footprint of 2^-7.
@expects(vec4<bool>(true))
fn test_grid_narrow_far_from_origin() -> vec4<bool> {
    let line = vec2f(0.25, 0.0);
    let footprint = vec2f(0.0078125);
    return vec4(
            near(grid_coverage(vec2f(4097.1240234375, 0.5), line, footprint), 0.625, tol),
            near(grid_coverage(vec2f(4097.1259765625, 0.5), line, footprint), 0.375, tol),
            near(grid_coverage(vec2f(-4097.1240234375, 0.5), line, footprint), 0.625, tol),
            near(grid_coverage(vec2f(-4097.1259765625, 0.5), line, footprint), 0.375, tol),
        );
}

// Checkerboards.

// A point takes the colour of its cell; boundaries belong to the higher cell.
// 8388607 is odd and 8388606 is even.
@expects(array<f32, 9>(1.0, 0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 1.0))
fn test_checkerboard_point_samples() -> array<f32, 9> {
    let point = vec2f(0.0);
    return array<f32, 9>(
            checkerboard_coverage(vec2f(0.0, 0.0), point),
            checkerboard_coverage(vec2f(1.0, 0.0), point),
            checkerboard_coverage(vec2f(0.5, 1.5), point),
            checkerboard_coverage(vec2f(1.5, 1.5), point),
            checkerboard_coverage(vec2f(-0.5, 0.5), point),
            checkerboard_coverage(vec2f(-0.5, -0.5), point),
            checkerboard_coverage(vec2f(-1.5, -0.5), point),
            checkerboard_coverage(vec2f(8388607.0, 0.5), point),
            checkerboard_coverage(vec2f(8388606.0, 0.5), point),
        );
}

@expects(array<u32, 8>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_checkerboard_averages() -> array<u32, 8> {
    return array<u32, 8>(
            // Inside a single cell.
            u32(near(checkerboard_coverage(vec2f(0.5), vec2f(0.8)), 1.0, tol)),
            u32(near(checkerboard_coverage(vec2f(1.5, 0.5), vec2f(0.8)), 0.0, tol)),
            // 0.75 of the width is in the even column, in an even and an odd row.
            u32(near(checkerboard_coverage(vec2f(0.25, 0.5), vec2f(1.0, 0.5)), 0.75, tol)),
            u32(near(checkerboard_coverage(vec2f(0.25, 1.5), vec2f(1.0, 0.5)), 0.25, tol)),
            // Around a corner: 0.75 * 0.75 + 0.25 * 0.25.
            u32(near(checkerboard_coverage(vec2f(0.25), vec2f(1.0)), 0.625, tol)),
            // 3 by 3 cells centred on an even cell: 5 of 9.
            u32(near(checkerboard_coverage(vec2f(0.5), vec2f(3.0)), 0.555555556, tol)),
            // Two cells along one axis balance out whatever the other axis does.
            u32(near(checkerboard_coverage(vec2f(0.3, 0.4), vec2f(2.0, 0.1)), 0.5, tol)),
            // [-499.75, 500.75] in x: 250 pairs of cells, then 0.5 more of even
            // cells. That is 500.5 of 1000.5, in an even row.
            u32(near(checkerboard_coverage(vec2f(0.5), vec2f(1000.5, 0.5)), 0.500249875, tol)),
        );
}

// Far from the origin, 2^-10 to each side of a cell boundary, with a footprint
// of 2^-7. Cell 4096 is even and cell 4095 is odd.
@expects(vec4<bool>(true))
fn test_checkerboard_narrow_far_from_origin() -> vec4<bool> {
    let footprint = vec2f(0.0078125);
    return vec4(
            near(checkerboard_coverage(vec2f(4096.0009765625, 0.5), footprint), 0.625, tol),
            near(checkerboard_coverage(vec2f(4095.9990234375, 0.5), footprint), 0.375, tol),
            near(checkerboard_coverage(vec2f(0.5, -4095.9990234375), footprint), 0.625, tol),
            near(checkerboard_coverage(vec2f(1.5, -4096.0009765625), footprint), 0.625, tol),
        );
}

// Dense sums of point samples.

// Returns whether `x` is on a stripe, from the definition.
fn stripe_at(x: f32, duty: f32) -> bool {
    return x - floor(x) < duty;
}

// Returns whether `x` is within half of `width` of an integer.
fn line_at(x: f32, width: f32) -> bool {
    return abs(x - floor(x + 0.5)) < 0.5 * width;
}

// Returns the largest difference between `stripe_coverage` and the average of
// 2048 samples, over a spread of positions for one `duty` and `footprint`.
fn stripe_worst_difference(duty: f32, footprint: f32) -> f32 {
    var worst = 0.0;
    for(var i = 0u; i < 24u; i++) {
        let position = -1.37 + 0.1171875 * f32(i);
        var hits = 0u;
        for(var k = 0u; k < 2048u; k++) {
            let step = (f32(k) + 0.5) / 2048.0 - 0.5;
            hits += u32(stripe_at(position + footprint * step, duty));
        }
        worst = max(worst, abs(stripe_coverage(position, duty, footprint) - f32(hits) / 2048.0));
    }
    return worst;
}

// Each stripe edge inside the footprint can misplace half a sample, and the
// widest footprint here holds at most 10 edges: 5 / 2048 is below 0.0025.
@expects(array<u32, 9>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_dense_sum() -> array<u32, 9> {
    return array<u32, 9>(
            u32(stripe_worst_difference(0.15, 0.3) < 0.0025),
            u32(stripe_worst_difference(0.5, 0.3) < 0.0025),
            u32(stripe_worst_difference(0.85, 0.3) < 0.0025),
            u32(stripe_worst_difference(0.15, 0.95) < 0.0025),
            u32(stripe_worst_difference(0.6, 0.95) < 0.0025),
            u32(stripe_worst_difference(0.85, 1.45) < 0.0025),
            u32(stripe_worst_difference(0.35, 1.7) < 0.0025),
            u32(stripe_worst_difference(0.35, 2.6) < 0.0025),
            u32(stripe_worst_difference(0.7, 4.3) < 0.0025),
        );
}

// Returns the differences of `grid_coverage` and `checkerboard_coverage` from
// the averages of 128 by 128 samples.
fn plane_differences(position: vec2f, line_width: vec2f, footprint: vec2f) -> vec2f {
    var hits = vec2u(0u);
    for(var j = 0u; j < 128u; j++) {
        for(var i = 0u; i < 128u; i++) {
            let step = (vec2f(vec2u(i, j)) + 0.5) / 128.0 - 0.5;
            let p = position + footprint * step;
            let on_line = line_at(p.x, line_width.x) || line_at(p.y, line_width.y);
            let cell = vec2i(floor(p));
            hits += vec2u(u32(on_line), u32(((cell.x + cell.y) & 1i) == 0i));
        }
    }
    let covered = vec2f(
            grid_coverage(position, line_width, footprint),
            checkerboard_coverage(position, footprint),
        );
    return abs(covered - vec2f(hits) / 16384.0);
}

// Each edge can misplace half a sample row. No footprint here holds more than
// 6 edges per axis, so the sums are within 2 * 3 / 128, or 0.047.
@expects(array<u32, 5>(1u, 1u, 1u, 1u, 1u))
fn test_plane_dense_sum() -> array<u32, 5> {
    return array<u32, 5>(
            u32(
                all(
                    plane_differences(vec2f(0.13, 0.92), vec2f(0.3, 0.2), vec2f(0.7, 0.4))
                    < vec2f(0.047),
                ),
            ),
            u32(
                all(
                    plane_differences(vec2f(-0.61, 0.44), vec2f(0.15, 0.7), vec2f(0.9, 1.3))
                    < vec2f(0.047),
                ),
            ),
            u32(
                all(
                    plane_differences(vec2f(2.55, -1.08), vec2f(0.6, 0.25), vec2f(1.6, 0.35))
                    < vec2f(0.047),
                ),
            ),
            u32(
                all(
                    plane_differences(vec2f(1.27, -2.71), vec2f(0.4, 0.1), vec2f(2.3, 1.8))
                    < vec2f(0.047),
                ),
            ),
            u32(
                all(
                    plane_differences(vec2f(-3.4, 1.1), vec2f(0.85, 0.05), vec2f(0.25, 2.7))
                    < vec2f(0.047),
                ),
            ),
        );
}
