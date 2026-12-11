// Generated from src/shaders/stats/workgroup_covariance.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

import nibe_gpu::stats::online::OnlineCovariance_f32;
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_f32,
    reduce_online_covariance_fast_f32
};
import nibe_gpu::math::float::comparison::approx_eq_f32;

import nibe_gpu::stats::online::OnlineCovariance_vec2f;
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec2f,
    reduce_online_covariance_vec2f
};
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

import nibe_gpu::stats::online::OnlineCovariance_vec3f;
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec3f,
    reduce_online_covariance_vec3f
};
import nibe_gpu::math::float::comparison::approx_eq_vec3f;

import nibe_gpu::stats::online::OnlineCovariance_vec4f;
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec4f,
    reduce_online_covariance_vec4f
};
import nibe_gpu::math::float::comparison::approx_eq_vec4f;

// Each lane holds a closed-form set of pairs: `lane_count` pairs whose `x` values
// are evenly spaced around a center with spacing `step_x`, and whose `y` values
// follow `2 * x` with a different spacing and an offset. A lane builds its
// accumulator from closed forms, and the expected result comes from a two-pass loop
// over every lane's raw pairs, so neither side uses a merge.
//
// Every `x` is a multiple of 1/4 and every `y` of 1/8, and every sum stays below
// 2^21 at 1024 lanes, so the sums of samples are exact in `f32` in any order. The
// means then differ only by one division; `comoment` adds rounded products in
// different orders, so it allows a relative 2^-10. Odd components negate `y`, so
// their `comoment` is negative; within a component every term has the same sign,
// so the total doesn't cancel.

// Lanes whose `lane % 5` is `2` have no pairs, starting with lane `2`.
fn lane_count(lane: u32) -> u32 {
    return select(lane % 3u + 1u, 0u, lane % 5u == 2u);
}

// Returns the offset of pair `j` of `count` evenly spaced pairs from their mean:
// `-0.5`, `0.5` for two pairs and `-1`, `0`, `1` for three.
fn spacing(j: u32, count: u32) -> f32 {
    return f32(j) - 0.5 * f32(count - 1u);
}

// Returns the sum of `spacing(j, count)^2` over the pairs, `count * (count^2 - 1) / 12`.
fn spacing_m2(count: u32) -> f32 {
    return f32(count * (count * count - 1u)) / 12.0;
}

// Values that an empty accumulator's mean and `comoment` fields carry. Any of
// them reaching a sum makes the result non-finite or far from the expected value.
const GARBAGE_MEAN = 1e30;
const GARBAGE_COMOMENT = 3e30;

// Component `k` of a lane's `x` center is `((lane * (k + 3) + k) % 11) - 4 + 10 * k`,
// so components differ and a swapped component changes the result.
fn center_x_f32(lane: u32) -> f32 {
    return f32(f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0);
}

// Returns pair `j` of `lane`, `x` then `y`.
fn sample_x_f32(lane: u32, j: u32) -> f32 {
    return center_x_f32(lane) + 0.5 * spacing(j, lane_count(lane));
}

fn sample_y_f32(lane: u32, j: u32) -> f32 {
    let u = spacing(j, lane_count(lane));
    return 1.0 * (2.0 * center_x_f32(lane) + 0.75 * u) + 3.0;
}

// Returns `lane`'s accumulator, built from closed forms, with garbage in the
// other fields of an empty one.
fn lane_cov_f32(lane: u32) -> OnlineCovariance_f32 {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_f32(
                0u,
                f32(GARBAGE_MEAN),
                f32(-GARBAGE_MEAN),
                f32(GARBAGE_COMOMENT),
            );
    }
    let center = center_x_f32(lane);
    let mean_y = 1.0 * 2.0 * center + 3.0;
    let comoment = 1.0 * 0.5 * 0.75 * spacing_m2(count);
    return OnlineCovariance_f32(count, center, mean_y, comoment);
}

// Returns the count, means and `comoment` of every lane's pairs, by two passes over them.
fn expected_cov_f32() -> OnlineCovariance_f32 {
    var count = 0u;
    var sum_x = 0.0;
    var sum_y = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += sample_x_f32(lane, j);
            sum_y += sample_y_f32(lane, j);
            count += 1u;
        }
    }
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            comoment += (sample_x_f32(lane, j) - mean_x) * (sample_y_f32(lane, j) - mean_y);
        }
    }
    return OnlineCovariance_f32(count, mean_x, mean_y, comoment);
}

// Compares the count exactly, the means within 2^-16 and `comoment` within 2^-10,
// each relative with the same absolute floor.
fn matches_f32(actual: OnlineCovariance_f32, expected: OnlineCovariance_f32) -> vec4<bool> {
    return vec4(
            actual.count == expected.count,
            approx_eq_f32(actual.mean_x, expected.mean_x, 0.0000153, 0.0000153),
            approx_eq_f32(actual.mean_y, expected.mean_y, 0.0000153, 0.0000153),
            approx_eq_f32(actual.comoment, expected.comoment, 0.000977, 0.000977),
        );
}

// Only the last lane holds pairs: five, with fixed means and `comoment`.
fn last_lane_only_f32(lane: u32) -> OnlineCovariance_f32 {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineCovariance_f32(5u, 1.5, -6.5, 10.0);
    }
    return OnlineCovariance_f32(0u, f32(GARBAGE_MEAN), f32(-GARBAGE_MEAN), f32(GARBAGE_COMOMENT));
}

// Two more datasets whose `comoment` terms take both signs, by pattern. Their `x`
// and `y` values are `base + center + slope * spacing`, measured from `base`.
//
// - `0`, cancelling lanes: `x` as above, with base zero. A lane's `y` values have
//   slope `(-1)^(lane + k) * 4^((lane + k) % 4) / 4`, from `0.25` to `16` with
//   alternating signs, around a `y` center that doesn't follow the `x` center. So
//   the lanes' own `comoment` values and the spreads of their means around the
//   combined means are positive and negative, of different sizes. From 31 lanes
//   up, the total is 3% to 31% of the summed magnitudes of the terms, depending on
//   the component and workgroup size (checked with exact rationals). Every `y` is
//   a multiple of 1/8 and stays below 32 in magnitude.
// - `1`, small spread around large bases: bases `12582915 * 2^17` for `x` and its
//   negation for `y`, about 1.5 * 2^40, whose spacing between `f32` values is 2^17.
//   Centers are multiples of 2^18 up to 2^18, and slopes 2^17 to 2^19 for `x` and
//   2^18 to 5 * 2^17 with alternating signs for `y`. In an `f32` simulation of the
//   reduction without subgroups, the count-weighted means round one spacing away
//   at most workgroup sizes from 7 or 31 lanes up, so only functions that correct
//   the means for rounding pass. The fast variants get no test with this pattern.
//
// Measured from the bases, every sum of values is exact in `f32` in any order.
// Rounding errors scale with the magnitudes of the terms, so `comoment` allows
// 2^-10 of their summed magnitude.

// Returns the bases of `x` and of `y` for `pattern`.
fn base_x_f32(pattern: u32) -> f32 {
    return select(0.0, f32(12582915.0 * 131072.0), pattern == 1u);
}

fn base_y_f32(pattern: u32) -> f32 {
    return -base_x_f32(pattern);
}

// Returns `lane`'s `x` and `y` centers, measured from the bases, for `pattern`.
fn signed_center_x_f32(pattern: u32, lane: u32) -> f32 {
    if pattern == 1u {
        return f32((f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0);
    }
    return center_x_f32(lane);
}

fn signed_center_y_f32(pattern: u32, lane: u32) -> f32 {
    if pattern == 1u {
        return f32((f32((lane * 5u + 0u) % 3u) - 1.0) * 262144.0);
    }
    return f32(f32((lane * 5u + 0u) % 9u) - 4.0);
}

// Returns `lane`'s `x` and `y` slopes for `pattern`.
fn signed_slope_x_f32(pattern: u32) -> f32 {
    return select(0.5, 131072.0, pattern == 1u);
}

fn signed_slope_y_f32(pattern: u32, lane: u32) -> f32 {
    if pattern == 1u {
        return 262144.0;
    }
    return f32(select(-0.25, 0.25, (lane + 0u) % 2u == 0u) * f32(1u << (2u * ((lane + 0u) % 4u))));
}

// Returns pair `j` of `lane` for `pattern`, measured from the bases: `x` then `y`.
fn signed_sample_x_f32(pattern: u32, lane: u32, j: u32) -> f32 {
    return signed_center_x_f32(pattern, lane)
        + signed_slope_x_f32(pattern) * spacing(j, lane_count(lane));
}

fn signed_sample_y_f32(pattern: u32, lane: u32, j: u32) -> f32 {
    return signed_center_y_f32(pattern, lane)
        + signed_slope_y_f32(pattern, lane) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms.
fn signed_lane_cov_f32(pattern: u32, lane: u32) -> OnlineCovariance_f32 {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_f32(
                0u,
                f32(GARBAGE_MEAN),
                f32(-GARBAGE_MEAN),
                f32(GARBAGE_COMOMENT),
            );
    }
    let comoment = signed_slope_x_f32(pattern) * signed_slope_y_f32(pattern, lane)
        * spacing_m2(count);
    let mean_x = base_x_f32(pattern) + signed_center_x_f32(pattern, lane);
    let mean_y = base_y_f32(pattern) + signed_center_y_f32(pattern, lane);
    return OnlineCovariance_f32(count, mean_x, mean_y, comoment);
}

// The statistics of a pattern, by two passes over its pairs, and the sum of the
// magnitudes of the terms added into `comoment`.
struct SignedExpected_f32 {
    cov: OnlineCovariance_f32,
    magnitude: f32,
}

fn signed_expected_f32(pattern: u32) -> SignedExpected_f32 {
    var count = 0u;
    var sum_x = 0.0;
    var sum_y = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += signed_sample_x_f32(pattern, lane, j);
            sum_y += signed_sample_y_f32(pattern, lane, j);
            count += 1u;
        }
    }
    // The means are measured from the bases, like the pairs.
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = 0.0;
    var magnitude = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let term = (signed_sample_x_f32(pattern, lane, j) - mean_x)
                * (signed_sample_y_f32(pattern, lane, j) - mean_y);
            comoment += term;
            magnitude += abs(term);
        }
    }
    let cov = OnlineCovariance_f32(
            count,
            base_x_f32(pattern) + mean_x,
            base_y_f32(pattern) + mean_y,
            comoment,
        );
    return SignedExpected_f32(cov, magnitude);
}

// Compares with a pattern's expected statistics: the count exactly, the means within
// 2^-16 relative with the same absolute floor, and `comoment` within 2^-10 of the
// summed magnitude of its terms.
fn matches_signed_f32(actual: OnlineCovariance_f32, expected: SignedExpected_f32) -> vec4<bool> {
    return vec4(
            actual.count == expected.cov.count,
            approx_eq_f32(actual.mean_x, expected.cov.mean_x, 0.0000153, 0.0000153),
            approx_eq_f32(actual.mean_y, expected.cov.mean_y, 0.0000153, 0.0000153),
            all(abs(actual.comoment - expected.cov.comoment) <= expected.magnitude * 0.000977),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_mixed_counts_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_f32(lane_cov_f32(ctx.index), ctx);
    return matches_f32(total, expected_cov_f32());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_all_empty_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_f32(
            OnlineCovariance_f32(0u, f32(GARBAGE_MEAN), f32(-GARBAGE_MEAN), f32(GARBAGE_COMOMENT)),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == 0.0),
            all(total.mean_y == 0.0),
            all(total.comoment == 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_one_lane_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_f32(last_lane_only_f32(ctx.index), ctx);
    return matches_f32(total, OnlineCovariance_f32(5u, 1.5, -6.5, 10.0));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_repeated_calls_and_uniform_result_f32(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_f32(lane_cov_f32(lane), ctx);
    var inner = OnlineCovariance_f32(0u, 0.0, 0.0, 0.0);
    if first.count > 0u && all(first.mean_x < f32(1000.0)) {
        inner = reduce_online_covariance_f32(last_lane_only_f32(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > f32(1e20)) {
        skipped = reduce_online_covariance_f32(lane_cov_f32(lane), ctx).count;
    }
    let again = reduce_online_covariance_f32(lane_cov_f32(lane), ctx);
    let expected = expected_cov_f32();
    return vec4(
            all(matches_f32(first, expected)),
            all(matches_f32(inner, OnlineCovariance_f32(5u, 1.5, -6.5, 10.0))),
            skipped == 7u,
            all(matches_f32(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_cancelling_lanes_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_f32(signed_lane_cov_f32(0u, ctx.index), ctx);
    return matches_signed_f32(total, signed_expected_f32(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_mixed_counts_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_f32(lane_cov_f32(ctx.index), ctx);
    return matches_f32(total, expected_cov_f32());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_all_empty_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_fast_f32(
            OnlineCovariance_f32(0u, f32(GARBAGE_MEAN), f32(-GARBAGE_MEAN), f32(GARBAGE_COMOMENT)),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == 0.0),
            all(total.mean_y == 0.0),
            all(total.comoment == 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_one_lane_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_f32(last_lane_only_f32(ctx.index), ctx);
    return matches_f32(total, OnlineCovariance_f32(5u, 1.5, -6.5, 10.0));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_repeated_calls_and_uniform_result_f32(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_fast_f32(lane_cov_f32(lane), ctx);
    var inner = OnlineCovariance_f32(0u, 0.0, 0.0, 0.0);
    if first.count > 0u && all(first.mean_x < f32(1000.0)) {
        inner = reduce_online_covariance_fast_f32(last_lane_only_f32(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > f32(1e20)) {
        skipped = reduce_online_covariance_fast_f32(lane_cov_f32(lane), ctx).count;
    }
    let again = reduce_online_covariance_fast_f32(lane_cov_f32(lane), ctx);
    let expected = expected_cov_f32();
    return vec4(
            all(matches_f32(first, expected)),
            all(matches_f32(inner, OnlineCovariance_f32(5u, 1.5, -6.5, 10.0))),
            skipped == 7u,
            all(matches_f32(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_cancelling_lanes_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_f32(signed_lane_cov_f32(0u, ctx.index), ctx);
    return matches_signed_f32(total, signed_expected_f32(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_small_spread_large_base_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_f32(signed_lane_cov_f32(1u, ctx.index), ctx);
    return matches_signed_f32(total, signed_expected_f32(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_no_spread_rounded_count_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes 0 to 2 hold pairs all equal to (`mean_x`, `mean_y`), about 1.5 * 2^59
    // and -1.5 * 2^58, whose spacings between `f32` values are 2^36 and 2^35, so
    // the true `comoment` is zero. Lane 0's count, 2^24 + 1, rounds when converted
    // to `f32`, so the lanes' weights don't add up to the rounded total count.
    //
    // The bound on the size of `comoment`, `n * 2^20`, is far below the product of
    // the two spacings. On an Apple M1 Max the rounded means land a spacing or more
    // off at every size above 1, so measuring the lanes from them without
    // correcting them first, as the fast variant does, puts `comoment` beyond the
    // bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean_x = 12582913.0 * 68719476736.0;
    let mean_y = -12582917.0 * 34359738368.0;
    let total = reduce_online_covariance_f32(OnlineCovariance_f32(count, mean_x, mean_y, 0.0), ctx);
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec4(
            total.count == n,
            approx_eq_f32(total.mean_x, mean_x, 0.0, 0.0000153),
            approx_eq_f32(total.mean_y, mean_y, 0.0, 0.0000153),
            all(abs(total.comoment) <= f32(f32(n) * 1048576.0)),
        );
}

// Component `k` of a lane's `x` center is `((lane * (k + 3) + k) % 11) - 4 + 10 * k`,
// so components differ and a swapped component changes the result.
fn center_x_vec2f(lane: u32) -> vec2f {
    return vec2f(f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0, f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0);
}

// Returns pair `j` of `lane`, `x` then `y`.
fn sample_x_vec2f(lane: u32, j: u32) -> vec2f {
    return center_x_vec2f(lane) + vec2f(0.5, 1.0) * spacing(j, lane_count(lane));
}

fn sample_y_vec2f(lane: u32, j: u32) -> vec2f {
    let u = spacing(j, lane_count(lane));
    return vec2f(1.0, -1.0) * (2.0 * center_x_vec2f(lane) + vec2f(0.75, 1.0) * u) + vec2f(3.0, 4.0);
}

// Returns `lane`'s accumulator, built from closed forms, with garbage in the
// other fields of an empty one.
fn lane_cov_vec2f(lane: u32) -> OnlineCovariance_vec2f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(-GARBAGE_MEAN),
                vec2f(GARBAGE_COMOMENT),
            );
    }
    let center = center_x_vec2f(lane);
    let mean_y = vec2f(1.0, -1.0) * 2.0 * center + vec2f(3.0, 4.0);
    let comoment = vec2f(1.0, -1.0) * vec2f(0.5, 1.0) * vec2f(0.75, 1.0) * spacing_m2(count);
    return OnlineCovariance_vec2f(count, center, mean_y, comoment);
}

// Returns the count, means and `comoment` of every lane's pairs, by two passes over them.
fn expected_cov_vec2f() -> OnlineCovariance_vec2f {
    var count = 0u;
    var sum_x = vec2f(0.0);
    var sum_y = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += sample_x_vec2f(lane, j);
            sum_y += sample_y_vec2f(lane, j);
            count += 1u;
        }
    }
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            comoment += (sample_x_vec2f(lane, j) - mean_x) * (sample_y_vec2f(lane, j) - mean_y);
        }
    }
    return OnlineCovariance_vec2f(count, mean_x, mean_y, comoment);
}

// Compares the count exactly, the means within 2^-16 and `comoment` within 2^-10,
// each relative with the same absolute floor.
fn matches_vec2f(actual: OnlineCovariance_vec2f, expected: OnlineCovariance_vec2f) -> vec4<bool> {
    return vec4(
            actual.count == expected.count,
            approx_eq_vec2f(actual.mean_x, expected.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.mean_y, expected.mean_y, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.comoment, expected.comoment, 0.000977, 0.000977),
        );
}

// Only the last lane holds pairs: five, with fixed means and `comoment`.
fn last_lane_only_vec2f(lane: u32) -> OnlineCovariance_vec2f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineCovariance_vec2f(5u, vec2f(1.5, -2.25), vec2f(-6.5, 7.25), vec2f(10.0, -20.5));
    }
    return OnlineCovariance_vec2f(
            0u,
            vec2f(GARBAGE_MEAN),
            vec2f(-GARBAGE_MEAN),
            vec2f(GARBAGE_COMOMENT),
        );
}

// Two more datasets whose `comoment` terms take both signs, by pattern. Their `x`
// and `y` values are `base + center + slope * spacing`, measured from `base`.
//
// - `0`, cancelling lanes: `x` as above, with base zero. A lane's `y` values have
//   slope `(-1)^(lane + k) * 4^((lane + k) % 4) / 4`, from `0.25` to `16` with
//   alternating signs, around a `y` center that doesn't follow the `x` center. So
//   the lanes' own `comoment` values and the spreads of their means around the
//   combined means are positive and negative, of different sizes. From 31 lanes
//   up, the total is 3% to 31% of the summed magnitudes of the terms, depending on
//   the component and workgroup size (checked with exact rationals). Every `y` is
//   a multiple of 1/8 and stays below 32 in magnitude.
// - `1`, small spread around large bases: bases `12582915 * 2^17` for `x` and its
//   negation for `y`, about 1.5 * 2^40, whose spacing between `f32` values is 2^17.
//   Centers are multiples of 2^18 up to 2^18, and slopes 2^17 to 2^19 for `x` and
//   2^18 to 5 * 2^17 with alternating signs for `y`. In an `f32` simulation of the
//   reduction without subgroups, the count-weighted means round one spacing away
//   at most workgroup sizes from 7 or 31 lanes up, so only functions that correct
//   the means for rounding pass. The fast variants get no test with this pattern.
//
// Measured from the bases, every sum of values is exact in `f32` in any order.
// Rounding errors scale with the magnitudes of the terms, so `comoment` allows
// 2^-10 of their summed magnitude.

// Returns the bases of `x` and of `y` for `pattern`.
fn base_x_vec2f(pattern: u32) -> vec2f {
    return select(vec2f(0.0), vec2f(12582915.0 * 131072.0), pattern == 1u);
}

fn base_y_vec2f(pattern: u32) -> vec2f {
    return -base_x_vec2f(pattern);
}

// Returns `lane`'s `x` and `y` centers, measured from the bases, for `pattern`.
fn signed_center_x_vec2f(pattern: u32, lane: u32) -> vec2f {
    if pattern == 1u {
        return vec2f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
            );
    }
    return center_x_vec2f(lane);
}

fn signed_center_y_vec2f(pattern: u32, lane: u32) -> vec2f {
    if pattern == 1u {
        return vec2f(
                (f32((lane * 5u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 6u + 2u) % 3u) - 1.0) * -262144.0,
            );
    }
    return vec2f(f32((lane * 5u + 0u) % 9u) - 4.0, f32((lane * 6u + 2u) % 9u) - 4.0);
}

// Returns `lane`'s `x` and `y` slopes for `pattern`.
fn signed_slope_x_vec2f(pattern: u32) -> vec2f {
    return select(vec2f(0.5, 1.0), vec2f(131072.0, 262144.0), pattern == 1u);
}

fn signed_slope_y_vec2f(pattern: u32, lane: u32) -> vec2f {
    if pattern == 1u {
        return vec2f(262144.0, -393216.0);
    }
    return vec2f(
            select(-0.25, 0.25, (lane + 0u) % 2u == 0u) * f32(1u << (2u * ((lane + 0u) % 4u))),
            select(-0.25, 0.25, (lane + 1u) % 2u == 0u) * f32(1u << (2u * ((lane + 1u) % 4u))),
        );
}

// Returns pair `j` of `lane` for `pattern`, measured from the bases: `x` then `y`.
fn signed_sample_x_vec2f(pattern: u32, lane: u32, j: u32) -> vec2f {
    return signed_center_x_vec2f(pattern, lane)
        + signed_slope_x_vec2f(pattern) * spacing(j, lane_count(lane));
}

fn signed_sample_y_vec2f(pattern: u32, lane: u32, j: u32) -> vec2f {
    return signed_center_y_vec2f(pattern, lane)
        + signed_slope_y_vec2f(pattern, lane) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms.
fn signed_lane_cov_vec2f(pattern: u32, lane: u32) -> OnlineCovariance_vec2f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(-GARBAGE_MEAN),
                vec2f(GARBAGE_COMOMENT),
            );
    }
    let comoment = signed_slope_x_vec2f(pattern) * signed_slope_y_vec2f(pattern, lane)
        * spacing_m2(count);
    let mean_x = base_x_vec2f(pattern) + signed_center_x_vec2f(pattern, lane);
    let mean_y = base_y_vec2f(pattern) + signed_center_y_vec2f(pattern, lane);
    return OnlineCovariance_vec2f(count, mean_x, mean_y, comoment);
}

// The statistics of a pattern, by two passes over its pairs, and the sum of the
// magnitudes of the terms added into `comoment`.
struct SignedExpected_vec2f {
    cov: OnlineCovariance_vec2f,
    magnitude: vec2f,
}

fn signed_expected_vec2f(pattern: u32) -> SignedExpected_vec2f {
    var count = 0u;
    var sum_x = vec2f(0.0);
    var sum_y = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += signed_sample_x_vec2f(pattern, lane, j);
            sum_y += signed_sample_y_vec2f(pattern, lane, j);
            count += 1u;
        }
    }
    // The means are measured from the bases, like the pairs.
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec2f(0.0);
    var magnitude = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let term = (signed_sample_x_vec2f(pattern, lane, j) - mean_x)
                * (signed_sample_y_vec2f(pattern, lane, j) - mean_y);
            comoment += term;
            magnitude += abs(term);
        }
    }
    let cov = OnlineCovariance_vec2f(
            count,
            base_x_vec2f(pattern) + mean_x,
            base_y_vec2f(pattern) + mean_y,
            comoment,
        );
    return SignedExpected_vec2f(cov, magnitude);
}

// Compares with a pattern's expected statistics: the count exactly, the means within
// 2^-16 relative with the same absolute floor, and `comoment` within 2^-10 of the
// summed magnitude of its terms.
fn matches_signed_vec2f(
    actual: OnlineCovariance_vec2f,
    expected: SignedExpected_vec2f,
) -> vec4<bool> {
    return vec4(
            actual.count == expected.cov.count,
            approx_eq_vec2f(actual.mean_x, expected.cov.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.mean_y, expected.cov.mean_y, 0.0000153, 0.0000153),
            all(abs(actual.comoment - expected.cov.comoment) <= expected.magnitude * 0.000977),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_mixed_counts_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec2f(lane_cov_vec2f(ctx.index), ctx);
    return matches_vec2f(total, expected_cov_vec2f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_all_empty_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_vec2f(
            OnlineCovariance_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(-GARBAGE_MEAN),
                vec2f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec2f(0.0)),
            all(total.mean_y == vec2f(0.0)),
            all(total.comoment == vec2f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_one_lane_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec2f(last_lane_only_vec2f(ctx.index), ctx);
    return matches_vec2f(
            total,
            OnlineCovariance_vec2f(5u, vec2f(1.5, -2.25), vec2f(-6.5, 7.25), vec2f(10.0, -20.5)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_repeated_calls_and_uniform_result_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_vec2f(lane_cov_vec2f(lane), ctx);
    var inner = OnlineCovariance_vec2f(0u, vec2f(0.0), vec2f(0.0), vec2f(0.0));
    if first.count > 0u && all(first.mean_x < vec2f(1000.0)) {
        inner = reduce_online_covariance_vec2f(last_lane_only_vec2f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec2f(1e20)) {
        skipped = reduce_online_covariance_vec2f(lane_cov_vec2f(lane), ctx).count;
    }
    let again = reduce_online_covariance_vec2f(lane_cov_vec2f(lane), ctx);
    let expected = expected_cov_vec2f();
    return vec4(
            all(matches_vec2f(first, expected)),
            all(
                matches_vec2f(
                    inner,
                    OnlineCovariance_vec2f(
                        5u,
                        vec2f(1.5, -2.25),
                        vec2f(-6.5, 7.25),
                        vec2f(10.0, -20.5),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec2f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_cancelling_lanes_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec2f(signed_lane_cov_vec2f(0u, ctx.index), ctx);
    return matches_signed_vec2f(total, signed_expected_vec2f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_mixed_counts_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec2f(lane_cov_vec2f(ctx.index), ctx);
    return matches_vec2f(total, expected_cov_vec2f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_all_empty_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_fast_vec2f(
            OnlineCovariance_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(-GARBAGE_MEAN),
                vec2f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec2f(0.0)),
            all(total.mean_y == vec2f(0.0)),
            all(total.comoment == vec2f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_one_lane_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec2f(last_lane_only_vec2f(ctx.index), ctx);
    return matches_vec2f(
            total,
            OnlineCovariance_vec2f(5u, vec2f(1.5, -2.25), vec2f(-6.5, 7.25), vec2f(10.0, -20.5)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_repeated_calls_and_uniform_result_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_fast_vec2f(lane_cov_vec2f(lane), ctx);
    var inner = OnlineCovariance_vec2f(0u, vec2f(0.0), vec2f(0.0), vec2f(0.0));
    if first.count > 0u && all(first.mean_x < vec2f(1000.0)) {
        inner = reduce_online_covariance_fast_vec2f(last_lane_only_vec2f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec2f(1e20)) {
        skipped = reduce_online_covariance_fast_vec2f(lane_cov_vec2f(lane), ctx).count;
    }
    let again = reduce_online_covariance_fast_vec2f(lane_cov_vec2f(lane), ctx);
    let expected = expected_cov_vec2f();
    return vec4(
            all(matches_vec2f(first, expected)),
            all(
                matches_vec2f(
                    inner,
                    OnlineCovariance_vec2f(
                        5u,
                        vec2f(1.5, -2.25),
                        vec2f(-6.5, 7.25),
                        vec2f(10.0, -20.5),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec2f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_cancelling_lanes_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec2f(signed_lane_cov_vec2f(0u, ctx.index), ctx);
    return matches_signed_vec2f(total, signed_expected_vec2f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_small_spread_large_base_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let total = reduce_online_covariance_vec2f(signed_lane_cov_vec2f(1u, ctx.index), ctx);
    return matches_signed_vec2f(total, signed_expected_vec2f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_no_spread_rounded_count_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // Lanes 0 to 2 hold pairs all equal to (`mean_x`, `mean_y`), about 1.5 * 2^59
    // and -1.5 * 2^58, whose spacings between `f32` values are 2^36 and 2^35, so
    // the true `comoment` is zero. Lane 0's count, 2^24 + 1, rounds when converted
    // to `f32`, so the lanes' weights don't add up to the rounded total count.
    //
    // The bound on the size of `comoment`, `n * 2^20`, is far below the product of
    // the two spacings. On an Apple M1 Max the rounded means land a spacing or more
    // off at every size above 1, so measuring the lanes from them without
    // correcting them first, as the fast variant does, puts `comoment` beyond the
    // bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean_x = vec2f(12582913.0, 12582915.0) * 68719476736.0;
    let mean_y = vec2f(-12582917.0, -12582913.0) * 34359738368.0;
    let total = reduce_online_covariance_vec2f(
            OnlineCovariance_vec2f(count, mean_x, mean_y, vec2f(0.0)),
            ctx,
        );
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec4(
            total.count == n,
            approx_eq_vec2f(total.mean_x, mean_x, 0.0, 0.0000153),
            approx_eq_vec2f(total.mean_y, mean_y, 0.0, 0.0000153),
            all(abs(total.comoment) <= vec2f(f32(n) * 1048576.0)),
        );
}

// Component `k` of a lane's `x` center is `((lane * (k + 3) + k) % 11) - 4 + 10 * k`,
// so components differ and a swapped component changes the result.
fn center_x_vec3f(lane: u32) -> vec3f {
    return vec3f(
            f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
            f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
            f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
        );
}

// Returns pair `j` of `lane`, `x` then `y`.
fn sample_x_vec3f(lane: u32, j: u32) -> vec3f {
    return center_x_vec3f(lane) + vec3f(0.5, 1.0, 1.5) * spacing(j, lane_count(lane));
}

fn sample_y_vec3f(lane: u32, j: u32) -> vec3f {
    let u = spacing(j, lane_count(lane));
    return vec3f(1.0, -1.0, 1.0) * (2.0 * center_x_vec3f(lane) + vec3f(0.75, 1.0, 1.25) * u)
        + vec3f(3.0, 4.0, 5.0);
}

// Returns `lane`'s accumulator, built from closed forms, with garbage in the
// other fields of an empty one.
fn lane_cov_vec3f(lane: u32) -> OnlineCovariance_vec3f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(-GARBAGE_MEAN),
                vec3f(GARBAGE_COMOMENT),
            );
    }
    let center = center_x_vec3f(lane);
    let mean_y = vec3f(1.0, -1.0, 1.0) * 2.0 * center + vec3f(3.0, 4.0, 5.0);
    let comoment = vec3f(1.0, -1.0, 1.0) * vec3f(0.5, 1.0, 1.5) * vec3f(0.75, 1.0, 1.25)
        * spacing_m2(count);
    return OnlineCovariance_vec3f(count, center, mean_y, comoment);
}

// Returns the count, means and `comoment` of every lane's pairs, by two passes over them.
fn expected_cov_vec3f() -> OnlineCovariance_vec3f {
    var count = 0u;
    var sum_x = vec3f(0.0);
    var sum_y = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += sample_x_vec3f(lane, j);
            sum_y += sample_y_vec3f(lane, j);
            count += 1u;
        }
    }
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            comoment += (sample_x_vec3f(lane, j) - mean_x) * (sample_y_vec3f(lane, j) - mean_y);
        }
    }
    return OnlineCovariance_vec3f(count, mean_x, mean_y, comoment);
}

// Compares the count exactly, the means within 2^-16 and `comoment` within 2^-10,
// each relative with the same absolute floor.
fn matches_vec3f(actual: OnlineCovariance_vec3f, expected: OnlineCovariance_vec3f) -> vec4<bool> {
    return vec4(
            actual.count == expected.count,
            approx_eq_vec3f(actual.mean_x, expected.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.mean_y, expected.mean_y, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.comoment, expected.comoment, 0.000977, 0.000977),
        );
}

// Only the last lane holds pairs: five, with fixed means and `comoment`.
fn last_lane_only_vec3f(lane: u32) -> OnlineCovariance_vec3f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineCovariance_vec3f(
                5u,
                vec3f(1.5, -2.25, 3.75),
                vec3f(-6.5, 7.25, 0.5),
                vec3f(10.0, -20.5, 30.25),
            );
    }
    return OnlineCovariance_vec3f(
            0u,
            vec3f(GARBAGE_MEAN),
            vec3f(-GARBAGE_MEAN),
            vec3f(GARBAGE_COMOMENT),
        );
}

// Two more datasets whose `comoment` terms take both signs, by pattern. Their `x`
// and `y` values are `base + center + slope * spacing`, measured from `base`.
//
// - `0`, cancelling lanes: `x` as above, with base zero. A lane's `y` values have
//   slope `(-1)^(lane + k) * 4^((lane + k) % 4) / 4`, from `0.25` to `16` with
//   alternating signs, around a `y` center that doesn't follow the `x` center. So
//   the lanes' own `comoment` values and the spreads of their means around the
//   combined means are positive and negative, of different sizes. From 31 lanes
//   up, the total is 3% to 31% of the summed magnitudes of the terms, depending on
//   the component and workgroup size (checked with exact rationals). Every `y` is
//   a multiple of 1/8 and stays below 32 in magnitude.
// - `1`, small spread around large bases: bases `12582915 * 2^17` for `x` and its
//   negation for `y`, about 1.5 * 2^40, whose spacing between `f32` values is 2^17.
//   Centers are multiples of 2^18 up to 2^18, and slopes 2^17 to 2^19 for `x` and
//   2^18 to 5 * 2^17 with alternating signs for `y`. In an `f32` simulation of the
//   reduction without subgroups, the count-weighted means round one spacing away
//   at most workgroup sizes from 7 or 31 lanes up, so only functions that correct
//   the means for rounding pass. The fast variants get no test with this pattern.
//
// Measured from the bases, every sum of values is exact in `f32` in any order.
// Rounding errors scale with the magnitudes of the terms, so `comoment` allows
// 2^-10 of their summed magnitude.

// Returns the bases of `x` and of `y` for `pattern`.
fn base_x_vec3f(pattern: u32) -> vec3f {
    return select(vec3f(0.0), vec3f(12582915.0 * 131072.0), pattern == 1u);
}

fn base_y_vec3f(pattern: u32) -> vec3f {
    return -base_x_vec3f(pattern);
}

// Returns `lane`'s `x` and `y` centers, measured from the bases, for `pattern`.
fn signed_center_x_vec3f(pattern: u32, lane: u32) -> vec3f {
    if pattern == 1u {
        return vec3f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
            );
    }
    return center_x_vec3f(lane);
}

fn signed_center_y_vec3f(pattern: u32, lane: u32) -> vec3f {
    if pattern == 1u {
        return vec3f(
                (f32((lane * 5u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 6u + 2u) % 3u) - 1.0) * -262144.0,
                (f32((lane * 7u + 4u) % 3u) - 1.0) * 262144.0,
            );
    }
    return vec3f(
            f32((lane * 5u + 0u) % 9u) - 4.0,
            f32((lane * 6u + 2u) % 9u) - 4.0,
            f32((lane * 7u + 4u) % 9u) - 4.0,
        );
}

// Returns `lane`'s `x` and `y` slopes for `pattern`.
fn signed_slope_x_vec3f(pattern: u32) -> vec3f {
    return select(vec3f(0.5, 1.0, 1.5), vec3f(131072.0, 262144.0, 393216.0), pattern == 1u);
}

fn signed_slope_y_vec3f(pattern: u32, lane: u32) -> vec3f {
    if pattern == 1u {
        return vec3f(262144.0, -393216.0, 524288.0);
    }
    return vec3f(
            select(-0.25, 0.25, (lane + 0u) % 2u == 0u) * f32(1u << (2u * ((lane + 0u) % 4u))),
            select(-0.25, 0.25, (lane + 1u) % 2u == 0u) * f32(1u << (2u * ((lane + 1u) % 4u))),
            select(-0.25, 0.25, (lane + 2u) % 2u == 0u) * f32(1u << (2u * ((lane + 2u) % 4u))),
        );
}

// Returns pair `j` of `lane` for `pattern`, measured from the bases: `x` then `y`.
fn signed_sample_x_vec3f(pattern: u32, lane: u32, j: u32) -> vec3f {
    return signed_center_x_vec3f(pattern, lane)
        + signed_slope_x_vec3f(pattern) * spacing(j, lane_count(lane));
}

fn signed_sample_y_vec3f(pattern: u32, lane: u32, j: u32) -> vec3f {
    return signed_center_y_vec3f(pattern, lane)
        + signed_slope_y_vec3f(pattern, lane) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms.
fn signed_lane_cov_vec3f(pattern: u32, lane: u32) -> OnlineCovariance_vec3f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(-GARBAGE_MEAN),
                vec3f(GARBAGE_COMOMENT),
            );
    }
    let comoment = signed_slope_x_vec3f(pattern) * signed_slope_y_vec3f(pattern, lane)
        * spacing_m2(count);
    let mean_x = base_x_vec3f(pattern) + signed_center_x_vec3f(pattern, lane);
    let mean_y = base_y_vec3f(pattern) + signed_center_y_vec3f(pattern, lane);
    return OnlineCovariance_vec3f(count, mean_x, mean_y, comoment);
}

// The statistics of a pattern, by two passes over its pairs, and the sum of the
// magnitudes of the terms added into `comoment`.
struct SignedExpected_vec3f {
    cov: OnlineCovariance_vec3f,
    magnitude: vec3f,
}

fn signed_expected_vec3f(pattern: u32) -> SignedExpected_vec3f {
    var count = 0u;
    var sum_x = vec3f(0.0);
    var sum_y = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += signed_sample_x_vec3f(pattern, lane, j);
            sum_y += signed_sample_y_vec3f(pattern, lane, j);
            count += 1u;
        }
    }
    // The means are measured from the bases, like the pairs.
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec3f(0.0);
    var magnitude = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let term = (signed_sample_x_vec3f(pattern, lane, j) - mean_x)
                * (signed_sample_y_vec3f(pattern, lane, j) - mean_y);
            comoment += term;
            magnitude += abs(term);
        }
    }
    let cov = OnlineCovariance_vec3f(
            count,
            base_x_vec3f(pattern) + mean_x,
            base_y_vec3f(pattern) + mean_y,
            comoment,
        );
    return SignedExpected_vec3f(cov, magnitude);
}

// Compares with a pattern's expected statistics: the count exactly, the means within
// 2^-16 relative with the same absolute floor, and `comoment` within 2^-10 of the
// summed magnitude of its terms.
fn matches_signed_vec3f(
    actual: OnlineCovariance_vec3f,
    expected: SignedExpected_vec3f,
) -> vec4<bool> {
    return vec4(
            actual.count == expected.cov.count,
            approx_eq_vec3f(actual.mean_x, expected.cov.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.mean_y, expected.cov.mean_y, 0.0000153, 0.0000153),
            all(abs(actual.comoment - expected.cov.comoment) <= expected.magnitude * 0.000977),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_mixed_counts_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec3f(lane_cov_vec3f(ctx.index), ctx);
    return matches_vec3f(total, expected_cov_vec3f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_all_empty_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_vec3f(
            OnlineCovariance_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(-GARBAGE_MEAN),
                vec3f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec3f(0.0)),
            all(total.mean_y == vec3f(0.0)),
            all(total.comoment == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_one_lane_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec3f(last_lane_only_vec3f(ctx.index), ctx);
    return matches_vec3f(
            total,
            OnlineCovariance_vec3f(
                5u,
                vec3f(1.5, -2.25, 3.75),
                vec3f(-6.5, 7.25, 0.5),
                vec3f(10.0, -20.5, 30.25),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_repeated_calls_and_uniform_result_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_vec3f(lane_cov_vec3f(lane), ctx);
    var inner = OnlineCovariance_vec3f(0u, vec3f(0.0), vec3f(0.0), vec3f(0.0));
    if first.count > 0u && all(first.mean_x < vec3f(1000.0)) {
        inner = reduce_online_covariance_vec3f(last_lane_only_vec3f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec3f(1e20)) {
        skipped = reduce_online_covariance_vec3f(lane_cov_vec3f(lane), ctx).count;
    }
    let again = reduce_online_covariance_vec3f(lane_cov_vec3f(lane), ctx);
    let expected = expected_cov_vec3f();
    return vec4(
            all(matches_vec3f(first, expected)),
            all(
                matches_vec3f(
                    inner,
                    OnlineCovariance_vec3f(
                        5u,
                        vec3f(1.5, -2.25, 3.75),
                        vec3f(-6.5, 7.25, 0.5),
                        vec3f(10.0, -20.5, 30.25),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec3f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_cancelling_lanes_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec3f(signed_lane_cov_vec3f(0u, ctx.index), ctx);
    return matches_signed_vec3f(total, signed_expected_vec3f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_mixed_counts_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec3f(lane_cov_vec3f(ctx.index), ctx);
    return matches_vec3f(total, expected_cov_vec3f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_all_empty_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_fast_vec3f(
            OnlineCovariance_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(-GARBAGE_MEAN),
                vec3f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec3f(0.0)),
            all(total.mean_y == vec3f(0.0)),
            all(total.comoment == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_one_lane_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec3f(last_lane_only_vec3f(ctx.index), ctx);
    return matches_vec3f(
            total,
            OnlineCovariance_vec3f(
                5u,
                vec3f(1.5, -2.25, 3.75),
                vec3f(-6.5, 7.25, 0.5),
                vec3f(10.0, -20.5, 30.25),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_repeated_calls_and_uniform_result_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_fast_vec3f(lane_cov_vec3f(lane), ctx);
    var inner = OnlineCovariance_vec3f(0u, vec3f(0.0), vec3f(0.0), vec3f(0.0));
    if first.count > 0u && all(first.mean_x < vec3f(1000.0)) {
        inner = reduce_online_covariance_fast_vec3f(last_lane_only_vec3f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec3f(1e20)) {
        skipped = reduce_online_covariance_fast_vec3f(lane_cov_vec3f(lane), ctx).count;
    }
    let again = reduce_online_covariance_fast_vec3f(lane_cov_vec3f(lane), ctx);
    let expected = expected_cov_vec3f();
    return vec4(
            all(matches_vec3f(first, expected)),
            all(
                matches_vec3f(
                    inner,
                    OnlineCovariance_vec3f(
                        5u,
                        vec3f(1.5, -2.25, 3.75),
                        vec3f(-6.5, 7.25, 0.5),
                        vec3f(10.0, -20.5, 30.25),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec3f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_cancelling_lanes_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec3f(signed_lane_cov_vec3f(0u, ctx.index), ctx);
    return matches_signed_vec3f(total, signed_expected_vec3f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_small_spread_large_base_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let total = reduce_online_covariance_vec3f(signed_lane_cov_vec3f(1u, ctx.index), ctx);
    return matches_signed_vec3f(total, signed_expected_vec3f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_no_spread_rounded_count_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // Lanes 0 to 2 hold pairs all equal to (`mean_x`, `mean_y`), about 1.5 * 2^59
    // and -1.5 * 2^58, whose spacings between `f32` values are 2^36 and 2^35, so
    // the true `comoment` is zero. Lane 0's count, 2^24 + 1, rounds when converted
    // to `f32`, so the lanes' weights don't add up to the rounded total count.
    //
    // The bound on the size of `comoment`, `n * 2^20`, is far below the product of
    // the two spacings. On an Apple M1 Max the rounded means land a spacing or more
    // off at every size above 1, so measuring the lanes from them without
    // correcting them first, as the fast variant does, puts `comoment` beyond the
    // bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean_x = vec3f(12582913.0, 12582915.0, 12582917.0) * 68719476736.0;
    let mean_y = vec3f(-12582917.0, -12582913.0, -12582919.0) * 34359738368.0;
    let total = reduce_online_covariance_vec3f(
            OnlineCovariance_vec3f(count, mean_x, mean_y, vec3f(0.0)),
            ctx,
        );
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec4(
            total.count == n,
            approx_eq_vec3f(total.mean_x, mean_x, 0.0, 0.0000153),
            approx_eq_vec3f(total.mean_y, mean_y, 0.0, 0.0000153),
            all(abs(total.comoment) <= vec3f(f32(n) * 1048576.0)),
        );
}

// Component `k` of a lane's `x` center is `((lane * (k + 3) + k) % 11) - 4 + 10 * k`,
// so components differ and a swapped component changes the result.
fn center_x_vec4f(lane: u32) -> vec4f {
    return vec4f(
            f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
            f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
            f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
            f32((lane * 6u + 3u) % 11u) - 4.0 + 30.0,
        );
}

// Returns pair `j` of `lane`, `x` then `y`.
fn sample_x_vec4f(lane: u32, j: u32) -> vec4f {
    return center_x_vec4f(lane) + vec4f(0.5, 1.0, 1.5, 2.0) * spacing(j, lane_count(lane));
}

fn sample_y_vec4f(lane: u32, j: u32) -> vec4f {
    let u = spacing(j, lane_count(lane));
    return vec4f(1.0, -1.0, 1.0, -1.0)
        * (2.0 * center_x_vec4f(lane) + vec4f(0.75, 1.0, 1.25, 1.5) * u)
        + vec4f(3.0, 4.0, 5.0, 6.0);
}

// Returns `lane`'s accumulator, built from closed forms, with garbage in the
// other fields of an empty one.
fn lane_cov_vec4f(lane: u32) -> OnlineCovariance_vec4f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(-GARBAGE_MEAN),
                vec4f(GARBAGE_COMOMENT),
            );
    }
    let center = center_x_vec4f(lane);
    let mean_y = vec4f(1.0, -1.0, 1.0, -1.0) * 2.0 * center + vec4f(3.0, 4.0, 5.0, 6.0);
    let comoment =
        vec4f(1.0, -1.0, 1.0, -1.0) * vec4f(0.5, 1.0, 1.5, 2.0) * vec4f(0.75, 1.0, 1.25, 1.5)
        * spacing_m2(count);
    return OnlineCovariance_vec4f(count, center, mean_y, comoment);
}

// Returns the count, means and `comoment` of every lane's pairs, by two passes over them.
fn expected_cov_vec4f() -> OnlineCovariance_vec4f {
    var count = 0u;
    var sum_x = vec4f(0.0);
    var sum_y = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += sample_x_vec4f(lane, j);
            sum_y += sample_y_vec4f(lane, j);
            count += 1u;
        }
    }
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            comoment += (sample_x_vec4f(lane, j) - mean_x) * (sample_y_vec4f(lane, j) - mean_y);
        }
    }
    return OnlineCovariance_vec4f(count, mean_x, mean_y, comoment);
}

// Compares the count exactly, the means within 2^-16 and `comoment` within 2^-10,
// each relative with the same absolute floor.
fn matches_vec4f(actual: OnlineCovariance_vec4f, expected: OnlineCovariance_vec4f) -> vec4<bool> {
    return vec4(
            actual.count == expected.count,
            approx_eq_vec4f(actual.mean_x, expected.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.mean_y, expected.mean_y, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.comoment, expected.comoment, 0.000977, 0.000977),
        );
}

// Only the last lane holds pairs: five, with fixed means and `comoment`.
fn last_lane_only_vec4f(lane: u32) -> OnlineCovariance_vec4f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineCovariance_vec4f(
                5u,
                vec4f(1.5, -2.25, 3.75, -4.5),
                vec4f(-6.5, 7.25, 0.5, 8.0),
                vec4f(10.0, -20.5, 30.25, -40.75),
            );
    }
    return OnlineCovariance_vec4f(
            0u,
            vec4f(GARBAGE_MEAN),
            vec4f(-GARBAGE_MEAN),
            vec4f(GARBAGE_COMOMENT),
        );
}

// Two more datasets whose `comoment` terms take both signs, by pattern. Their `x`
// and `y` values are `base + center + slope * spacing`, measured from `base`.
//
// - `0`, cancelling lanes: `x` as above, with base zero. A lane's `y` values have
//   slope `(-1)^(lane + k) * 4^((lane + k) % 4) / 4`, from `0.25` to `16` with
//   alternating signs, around a `y` center that doesn't follow the `x` center. So
//   the lanes' own `comoment` values and the spreads of their means around the
//   combined means are positive and negative, of different sizes. From 31 lanes
//   up, the total is 3% to 31% of the summed magnitudes of the terms, depending on
//   the component and workgroup size (checked with exact rationals). Every `y` is
//   a multiple of 1/8 and stays below 32 in magnitude.
// - `1`, small spread around large bases: bases `12582915 * 2^17` for `x` and its
//   negation for `y`, about 1.5 * 2^40, whose spacing between `f32` values is 2^17.
//   Centers are multiples of 2^18 up to 2^18, and slopes 2^17 to 2^19 for `x` and
//   2^18 to 5 * 2^17 with alternating signs for `y`. In an `f32` simulation of the
//   reduction without subgroups, the count-weighted means round one spacing away
//   at most workgroup sizes from 7 or 31 lanes up, so only functions that correct
//   the means for rounding pass. The fast variants get no test with this pattern.
//
// Measured from the bases, every sum of values is exact in `f32` in any order.
// Rounding errors scale with the magnitudes of the terms, so `comoment` allows
// 2^-10 of their summed magnitude.

// Returns the bases of `x` and of `y` for `pattern`.
fn base_x_vec4f(pattern: u32) -> vec4f {
    return select(vec4f(0.0), vec4f(12582915.0 * 131072.0), pattern == 1u);
}

fn base_y_vec4f(pattern: u32) -> vec4f {
    return -base_x_vec4f(pattern);
}

// Returns `lane`'s `x` and `y` centers, measured from the bases, for `pattern`.
fn signed_center_x_vec4f(pattern: u32, lane: u32) -> vec4f {
    if pattern == 1u {
        return vec4f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 6u + 3u) % 3u) - 1.0) * 262144.0,
            );
    }
    return center_x_vec4f(lane);
}

fn signed_center_y_vec4f(pattern: u32, lane: u32) -> vec4f {
    if pattern == 1u {
        return vec4f(
                (f32((lane * 5u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 6u + 2u) % 3u) - 1.0) * -262144.0,
                (f32((lane * 7u + 4u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 8u + 6u) % 3u) - 1.0) * -262144.0,
            );
    }
    return vec4f(
            f32((lane * 5u + 0u) % 9u) - 4.0,
            f32((lane * 6u + 2u) % 9u) - 4.0,
            f32((lane * 7u + 4u) % 9u) - 4.0,
            f32((lane * 8u + 6u) % 9u) - 4.0,
        );
}

// Returns `lane`'s `x` and `y` slopes for `pattern`.
fn signed_slope_x_vec4f(pattern: u32) -> vec4f {
    return select(
            vec4f(0.5, 1.0, 1.5, 2.0),
            vec4f(131072.0, 262144.0, 393216.0, 524288.0),
            pattern == 1u,
        );
}

fn signed_slope_y_vec4f(pattern: u32, lane: u32) -> vec4f {
    if pattern == 1u {
        return vec4f(262144.0, -393216.0, 524288.0, -655360.0);
    }
    return vec4f(
            select(-0.25, 0.25, (lane + 0u) % 2u == 0u) * f32(1u << (2u * ((lane + 0u) % 4u))),
            select(-0.25, 0.25, (lane + 1u) % 2u == 0u) * f32(1u << (2u * ((lane + 1u) % 4u))),
            select(-0.25, 0.25, (lane + 2u) % 2u == 0u) * f32(1u << (2u * ((lane + 2u) % 4u))),
            select(-0.25, 0.25, (lane + 3u) % 2u == 0u) * f32(1u << (2u * ((lane + 3u) % 4u))),
        );
}

// Returns pair `j` of `lane` for `pattern`, measured from the bases: `x` then `y`.
fn signed_sample_x_vec4f(pattern: u32, lane: u32, j: u32) -> vec4f {
    return signed_center_x_vec4f(pattern, lane)
        + signed_slope_x_vec4f(pattern) * spacing(j, lane_count(lane));
}

fn signed_sample_y_vec4f(pattern: u32, lane: u32, j: u32) -> vec4f {
    return signed_center_y_vec4f(pattern, lane)
        + signed_slope_y_vec4f(pattern, lane) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms.
fn signed_lane_cov_vec4f(pattern: u32, lane: u32) -> OnlineCovariance_vec4f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineCovariance_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(-GARBAGE_MEAN),
                vec4f(GARBAGE_COMOMENT),
            );
    }
    let comoment = signed_slope_x_vec4f(pattern) * signed_slope_y_vec4f(pattern, lane)
        * spacing_m2(count);
    let mean_x = base_x_vec4f(pattern) + signed_center_x_vec4f(pattern, lane);
    let mean_y = base_y_vec4f(pattern) + signed_center_y_vec4f(pattern, lane);
    return OnlineCovariance_vec4f(count, mean_x, mean_y, comoment);
}

// The statistics of a pattern, by two passes over its pairs, and the sum of the
// magnitudes of the terms added into `comoment`.
struct SignedExpected_vec4f {
    cov: OnlineCovariance_vec4f,
    magnitude: vec4f,
}

fn signed_expected_vec4f(pattern: u32) -> SignedExpected_vec4f {
    var count = 0u;
    var sum_x = vec4f(0.0);
    var sum_y = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum_x += signed_sample_x_vec4f(pattern, lane, j);
            sum_y += signed_sample_y_vec4f(pattern, lane, j);
            count += 1u;
        }
    }
    // The means are measured from the bases, like the pairs.
    let mean_x = sum_x / f32(max(count, 1u));
    let mean_y = sum_y / f32(max(count, 1u));
    var comoment = vec4f(0.0);
    var magnitude = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let term = (signed_sample_x_vec4f(pattern, lane, j) - mean_x)
                * (signed_sample_y_vec4f(pattern, lane, j) - mean_y);
            comoment += term;
            magnitude += abs(term);
        }
    }
    let cov = OnlineCovariance_vec4f(
            count,
            base_x_vec4f(pattern) + mean_x,
            base_y_vec4f(pattern) + mean_y,
            comoment,
        );
    return SignedExpected_vec4f(cov, magnitude);
}

// Compares with a pattern's expected statistics: the count exactly, the means within
// 2^-16 relative with the same absolute floor, and `comoment` within 2^-10 of the
// summed magnitude of its terms.
fn matches_signed_vec4f(
    actual: OnlineCovariance_vec4f,
    expected: SignedExpected_vec4f,
) -> vec4<bool> {
    return vec4(
            actual.count == expected.cov.count,
            approx_eq_vec4f(actual.mean_x, expected.cov.mean_x, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.mean_y, expected.cov.mean_y, 0.0000153, 0.0000153),
            all(abs(actual.comoment - expected.cov.comoment) <= expected.magnitude * 0.000977),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_mixed_counts_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec4f(lane_cov_vec4f(ctx.index), ctx);
    return matches_vec4f(total, expected_cov_vec4f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_all_empty_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_vec4f(
            OnlineCovariance_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(-GARBAGE_MEAN),
                vec4f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec4f(0.0)),
            all(total.mean_y == vec4f(0.0)),
            all(total.comoment == vec4f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_one_lane_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec4f(last_lane_only_vec4f(ctx.index), ctx);
    return matches_vec4f(
            total,
            OnlineCovariance_vec4f(
                5u,
                vec4f(1.5, -2.25, 3.75, -4.5),
                vec4f(-6.5, 7.25, 0.5, 8.0),
                vec4f(10.0, -20.5, 30.25, -40.75),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_repeated_calls_and_uniform_result_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_vec4f(lane_cov_vec4f(lane), ctx);
    var inner = OnlineCovariance_vec4f(0u, vec4f(0.0), vec4f(0.0), vec4f(0.0));
    if first.count > 0u && all(first.mean_x < vec4f(1000.0)) {
        inner = reduce_online_covariance_vec4f(last_lane_only_vec4f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec4f(1e20)) {
        skipped = reduce_online_covariance_vec4f(lane_cov_vec4f(lane), ctx).count;
    }
    let again = reduce_online_covariance_vec4f(lane_cov_vec4f(lane), ctx);
    let expected = expected_cov_vec4f();
    return vec4(
            all(matches_vec4f(first, expected)),
            all(
                matches_vec4f(
                    inner,
                    OnlineCovariance_vec4f(
                        5u,
                        vec4f(1.5, -2.25, 3.75, -4.5),
                        vec4f(-6.5, 7.25, 0.5, 8.0),
                        vec4f(10.0, -20.5, 30.25, -40.75),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec4f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_cancelling_lanes_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_vec4f(signed_lane_cov_vec4f(0u, ctx.index), ctx);
    return matches_signed_vec4f(total, signed_expected_vec4f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_mixed_counts_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec4f(lane_cov_vec4f(ctx.index), ctx);
    return matches_vec4f(total, expected_cov_vec4f());
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_all_empty_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_covariance_fast_vec4f(
            OnlineCovariance_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(-GARBAGE_MEAN),
                vec4f(GARBAGE_COMOMENT),
            ),
            ctx,
        );
    return vec4(
            total.count == 0u,
            all(total.mean_x == vec4f(0.0)),
            all(total.mean_y == vec4f(0.0)),
            all(total.comoment == vec4f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_one_lane_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec4f(last_lane_only_vec4f(ctx.index), ctx);
    return matches_vec4f(
            total,
            OnlineCovariance_vec4f(
                5u,
                vec4f(1.5, -2.25, 3.75, -4.5),
                vec4f(-6.5, 7.25, 0.5, 8.0),
                vec4f(10.0, -20.5, 30.25, -40.75),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_repeated_calls_and_uniform_result_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_covariance_fast_vec4f(lane_cov_vec4f(lane), ctx);
    var inner = OnlineCovariance_vec4f(0u, vec4f(0.0), vec4f(0.0), vec4f(0.0));
    if first.count > 0u && all(first.mean_x < vec4f(1000.0)) {
        inner = reduce_online_covariance_fast_vec4f(last_lane_only_vec4f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.comoment) > vec4f(1e20)) {
        skipped = reduce_online_covariance_fast_vec4f(lane_cov_vec4f(lane), ctx).count;
    }
    let again = reduce_online_covariance_fast_vec4f(lane_cov_vec4f(lane), ctx);
    let expected = expected_cov_vec4f();
    return vec4(
            all(matches_vec4f(first, expected)),
            all(
                matches_vec4f(
                    inner,
                    OnlineCovariance_vec4f(
                        5u,
                        vec4f(1.5, -2.25, 3.75, -4.5),
                        vec4f(-6.5, 7.25, 0.5, 8.0),
                        vec4f(10.0, -20.5, 30.25, -40.75),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec4f(again, expected)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_fast_cancelling_lanes_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_covariance_fast_vec4f(signed_lane_cov_vec4f(0u, ctx.index), ctx);
    return matches_signed_vec4f(total, signed_expected_vec4f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_small_spread_large_base_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let total = reduce_online_covariance_vec4f(signed_lane_cov_vec4f(1u, ctx.index), ctx);
    return matches_signed_vec4f(total, signed_expected_vec4f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_covariance_no_spread_rounded_count_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // Lanes 0 to 2 hold pairs all equal to (`mean_x`, `mean_y`), about 1.5 * 2^59
    // and -1.5 * 2^58, whose spacings between `f32` values are 2^36 and 2^35, so
    // the true `comoment` is zero. Lane 0's count, 2^24 + 1, rounds when converted
    // to `f32`, so the lanes' weights don't add up to the rounded total count.
    //
    // The bound on the size of `comoment`, `n * 2^20`, is far below the product of
    // the two spacings. On an Apple M1 Max the rounded means land a spacing or more
    // off at every size above 1, so measuring the lanes from them without
    // correcting them first, as the fast variant does, puts `comoment` beyond the
    // bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean_x = vec4f(12582913.0, 12582915.0, 12582917.0, 12582919.0) * 68719476736.0;
    let mean_y = vec4f(-12582917.0, -12582913.0, -12582919.0, -12582915.0) * 34359738368.0;
    let total = reduce_online_covariance_vec4f(
            OnlineCovariance_vec4f(count, mean_x, mean_y, vec4f(0.0)),
            ctx,
        );
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec4(
            total.count == n,
            approx_eq_vec4f(total.mean_x, mean_x, 0.0, 0.0000153),
            approx_eq_vec4f(total.mean_y, mean_y, 0.0, 0.0000153),
            all(abs(total.comoment) <= vec4f(f32(n) * 1048576.0)),
        );
}
