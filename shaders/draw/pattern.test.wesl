// Generated from src/shaders/draw/pattern.test.wesl.j2. Do not edit.
// The footprint is the part of the pattern a pixel spans. For the hand
// calculations below, divide the covered length or area by the full length or
// area of the footprint. `tol` allows for a few rounding steps on values up to
// 1.
//
// The `dense` tests estimate coverage independently by counting point samples
// that fall inside the pattern.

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

// A zero footprint samples a single point. Each stripe includes its start and
// excludes its end, even at negative positions.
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

// Both 0.5 and 1.5 are halfway through a cycle, although rounding to the
// nearest even integer sends one down and the other up. A stripe covering half
// a cycle excludes both points. A slightly wider stripe includes both.
@expects(vec4f(0.0, 0.0, 1.0, 1.0))
fn test_stripe_point_half_cycle() -> vec4f {
    return vec4f(
            stripe_coverage(0.5, 0.5, 0.0),
            stripe_coverage(1.5, 0.5, 0.0),
            stripe_coverage(0.5, 0.5625, 0.0),
            stripe_coverage(1.5, 0.5625, 0.0),
        );
}

// At -2^-30 the point is just short of the next cycle.
@expects(vec3f(0.0, 0.0, 1.0))
fn test_stripe_point_tiny_negative() -> vec3f {
    let position = -9.313225746154785e-10;
    return vec3f(
            stripe_coverage(position, 0.5, 0.0),
            stripe_coverage(position, 0.9375, 0.0),
            stripe_coverage(position, 1.0, 0.0),
        );
}

// A duty of 0 leaves every footprint empty. A duty of 1 fills it.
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
            // The stripe starts at 0 and covers 0.07 of `[-0.03, 0.07]`.
            u32(near(stripe_coverage(0.02, 0.25, 0.1), 0.7, tol)),
            // The stripe ends at 0.25 and covers 0.07 of `[0.18, 0.28]`.
            u32(near(stripe_coverage(0.23, 0.25, 0.1), 0.7, tol)),
            // The stripe covers 0.125 of `[0.125, 0.625]`.
            u32(near(stripe_coverage(0.375, 0.25, 0.5), 0.25, tol)),
            // `[-0.125, 0.375]` contains the entire stripe of width 0.25.
            u32(near(stripe_coverage(0.125, 0.25, 0.5), 0.5, tol)),
            // `[0.5, 1.3]` spans 0.25 of one stripe and 0.3 of the next.
            u32(near(stripe_coverage(0.9, 0.75, 0.8), 0.6875, tol)),
            // `[0.2, 0.9]` covers 0.55 of a stripe and ends in the gap.
            u32(near(stripe_coverage(0.55, 0.75, 0.7), 0.785714286, tol)),
        );
}

@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_many_cycles() -> array<u32, 6> {
    return array<u32, 6>(
            // Coverage equals the duty over any whole number of cycles, odd or
            // even.
            u32(near(stripe_coverage(0.3, 0.3, 1.0), 0.3, tol)),
            u32(near(stripe_coverage(-0.45, 0.3, 2.0), 0.3, tol)),
            u32(near(stripe_coverage(0.1, 0.3, 3.0), 0.3, tol)),
            // One stripe covers 0.25 of the 1.5 cycles in `[-0.65, 0.85]`.
            u32(near(stripe_coverage(0.1, 0.25, 1.5), 0.166666667, tol)),
            // In `[-0.95, 1.55]`, stripes cover `0.2 + 0.25 + 0.25` of 2.5 cycles.
            u32(near(stripe_coverage(0.3, 0.25, 2.5), 0.28, tol)),
            // In `[-499.95, 500.55]`, stripes cover 250 of 1000 full cycles and 0.2
            // of the remaining interval `[0.05, 0.55]`.
            u32(near(stripe_coverage(0.3, 0.25, 1000.5), 0.250074963, tol)),
        );
}

// When the footprint crosses one edge, coverage is
// `0.5 ± distance / footprint`. Add for points inside and subtract for points
// outside. The offsets are 2^-30 at the start and 2^-24 at the end of a stripe.
@expects(vec4<bool>(true))
fn test_stripe_narrow_footprint() -> vec4<bool> {
    return vec4(
            near(stripe_coverage(9.313225746154785e-10, 0.25, 3.725290298461914e-9), 0.75, tol),
            near(stripe_coverage(-9.313225746154785e-10, 0.25, 3.725290298461914e-9), 0.25, tol),
            near(stripe_coverage(0.25000005960464478, 0.25, 2.384185791015625e-7), 0.25, tol),
            near(stripe_coverage(0.24999994039535522, 0.25, 2.384185791015625e-7), 0.75, tol),
        );
}

// Here adjacent `f32` positions are 2^-11 apart. Each point lies 2^-10 from an
// edge, an eighth of the footprint of 2^-7. Coverage should differ from half by
// that same eighth.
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

// The footprint spans 2^-10. Just below 4096, one `f32` step is 2^-12, a
// quarter of the footprint. Above 4096 it doubles to 2^-11, half the footprint.
@expects(array<u32, 6>(1u, 1u, 1u, 1u, 1u, 1u))
fn test_stripe_narrowest_far_from_zero() -> array<u32, 6> {
    let footprint = 0.0009765625;
    return array<u32, 6>(
            // Centring the footprint on either edge gives half coverage.
            u32(near(stripe_coverage(4096.0, 0.25, footprint), 0.5, tol)),
            u32(near(stripe_coverage(4096.25, 0.25, footprint), 0.5, tol)),
            // 2^-12 before and after the start of a stripe, then after its end.
            u32(near(stripe_coverage(4095.999755859375, 0.25, footprint), 0.25, tol)),
            u32(near(stripe_coverage(4095.000244140625, 0.25, footprint), 0.75, tol)),
            u32(near(stripe_coverage(4095.250244140625, 0.25, footprint), 0.25, tol)),
            // Half a footprint past the start, the whole footprint fits inside.
            u32(near(stripe_coverage(4096.00048828125, 0.25, footprint), 1.0, tol)),
        );
}

// Grid lines.

// With a zero footprint, a point on the lower edge belongs to the line and a
// point on the upper edge falls outside. Zero-width lines disappear. Full-width
// lines meet without gaps, even halfway between integers.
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
            // At a crossing, the lines cover 0.1 and 0.2 of 0.4 along each axis.
            // Subtract the overlap once to get `0.25 + 0.5 - 0.125`.
            u32(near(grid_coverage(vec2f(0.0), vec2f(0.1, 0.2), vec2f(0.4)), 0.625, tol)),
            // A single line covers 0.05 of the interval `[0.05, 0.35]` of length
            // 0.3.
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
            // `[0.05, 0.95]` meets two lines on each axis. They cover 0.1 of 0.9
            // along x and 0.3 of 0.9 along y, leaving `8/9 * 2/3` uncovered.
            u32(near(grid_coverage(vec2f(0.5), vec2f(0.2, 0.4), vec2f(0.9)), 0.407407407, tol)),
            // With lines 0.8 wide, both `[-0.7, -0.1]` and `[0.1, 0.7]` include 0.1
            // of one line and 0.3 of the other.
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
            // Over whole cells, subtract the overlap once to get
            // `0.1 + 0.2 - 0.02`.
            u32(
                near(
                    grid_coverage(vec2f(0.37, -0.21), vec2f(0.1, 0.2), vec2f(100.0, 3.0)),
                    0.28,
                    tol,
                ),
            ),
        );
}

// A zero footprint along one axis samples a single coordinate. If it falls on a
// line, coverage is 1. Between lines, the other axis determines coverage.
@expects(vec4<bool>(true))
fn test_grid_one_zero_footprint() -> vec4<bool> {
    return vec4(
            near(grid_coverage(vec2f(0.05, 0.5), vec2f(0.2, 0.1), vec2f(0.0, 0.5)), 1.0, tol),
            near(grid_coverage(vec2f(0.3, 0.0), vec2f(0.2, 0.1), vec2f(0.0, 0.4)), 0.25, tol),
            near(grid_coverage(vec2f(0.5, 0.05), vec2f(0.1, 0.2), vec2f(0.5, 0.0)), 1.0, tol),
            near(grid_coverage(vec2f(0.0, 0.3), vec2f(0.1, 0.2), vec2f(0.4, 0.0)), 0.25, tol),
        );
}

// Lines of width 1 meet without gaps. Lines of width 0 add no coverage.
@expects(vec3<bool>(true))
fn test_grid_extreme_widths() -> vec3<bool> {
    return vec3(
            near(grid_coverage(vec2f(0.5, 0.3), vec2f(1.0, 0.0), vec2f(0.1)), 1.0, tol),
            near(grid_coverage(vec2f(0.2, 0.3), vec2f(1.0, 0.0), vec2f(2.6)), 1.0, tol),
            grid_coverage(vec2f(0.0), vec2f(0.0), vec2f(0.1)) == 0.0,
        );
}

// Far from the origin, sample 2^-10 inside and outside a line of width 0.25.
// Each offset is an eighth of the footprint of 2^-7.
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

// A point on a cell boundary takes the colour of the cell with the higher
// index. At the largest positions here, 8388607 is odd and 8388606 is even.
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
            // Three quarters of the width lies in the even column. Moving the
            // footprint to the next row swaps the colours.
            u32(near(checkerboard_coverage(vec2f(0.25, 0.5), vec2f(1.0, 0.5)), 0.75, tol)),
            u32(near(checkerboard_coverage(vec2f(0.25, 1.5), vec2f(1.0, 0.5)), 0.25, tol)),
            // Two opposite squares at the corner cover `0.75 * 0.75 + 0.25 * 0.25`.
            u32(near(checkerboard_coverage(vec2f(0.25), vec2f(1.0)), 0.625, tol)),
            // In a 3 by 3 block centred on an even cell, 5 of 9 cells are even.
            u32(near(checkerboard_coverage(vec2f(0.5), vec2f(3.0)), 0.555555556, tol)),
            // Two full cell widths give half coverage in every row.
            u32(near(checkerboard_coverage(vec2f(0.3, 0.4), vec2f(2.0, 0.1)), 0.5, tol)),
            // In an even row, `[-499.75, 500.75]` spans 500 pairs of cells and half
            // an even cell. Even cells cover 500.5 of 1000.5.
            u32(near(checkerboard_coverage(vec2f(0.5), vec2f(1000.5, 0.5)), 0.500249875, tol)),
        );
}

// At the boundary between odd cell 4095 and even cell 4096, the sample centres
// lie 2^-10 to either side. That is an eighth of the footprint of 2^-7.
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

// Independent estimates from evenly spaced point samples.

// A stripe covers the first `duty` fraction of each cycle.
fn stripe_at(x: f32, duty: f32) -> bool {
    return x - floor(x) < duty;
}

// A sample counts if its distance to the nearest integer is less than half the
// line width.
fn line_at(x: f32, width: f32) -> bool {
    return abs(x - floor(x + 0.5)) < 0.5 * width;
}

// At each of 24 positions, compare `stripe_coverage` with the fraction of 2048
// samples on a stripe. Return the largest difference for this duty and
// footprint.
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

// Each edge can shift the estimate by half a sample interval. Even the widest
// footprint contains at most 10 edges, so the error is at most `5 / 2048`,
// below 0.0025.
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

// Compare grid and checkerboard coverage with the fraction of points covered in
// a 128 by 128 sample grid.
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

// Each edge can shift the estimate by half a sample row or column. With at most
// 6 edges per axis, the combined error is at most `2 * 3 / 128`, below 0.047.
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
