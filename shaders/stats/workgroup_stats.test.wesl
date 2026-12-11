// Generated from src/shaders/stats/workgroup_stats.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::stats::online::{
    online_stats_init_f32,
    online_stats_population_variance_f32,
    online_stats_push_f32
};

import nibe_gpu::stats::online::OnlineStats_f32;
import nibe_gpu::stats::workgroup::{reduce_online_stats_f32, reduce_online_stats_fast_f32};
import nibe_gpu::math::float::comparison::approx_eq_f32;

import nibe_gpu::stats::online::OnlineStats_vec2f;
import nibe_gpu::stats::workgroup::{reduce_online_stats_fast_vec2f, reduce_online_stats_vec2f};
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

import nibe_gpu::stats::online::OnlineStats_vec3f;
import nibe_gpu::stats::workgroup::{reduce_online_stats_fast_vec3f, reduce_online_stats_vec3f};
import nibe_gpu::math::float::comparison::approx_eq_vec3f;

import nibe_gpu::stats::online::OnlineStats_vec4f;
import nibe_gpu::stats::workgroup::{reduce_online_stats_fast_vec4f, reduce_online_stats_vec4f};
import nibe_gpu::math::float::comparison::approx_eq_vec4f;

// Each lane holds a closed-form set of samples: `lane_count` samples evenly spaced
// around `base + center` with spacing `step`. A lane builds its accumulator from
// closed forms, and the expected result comes from a two-pass loop over every
// lane's raw samples, measured from `base`, so neither side uses a merge.
//
// Datasets, by pattern:
//
// - `0`: base zero. Every sample is a multiple of 1/4 and every sum stays below
//   2^22 at 1024 lanes.
// - `1`, small spread around a large base: base 12582915 * 2^17, about 1.5 * 2^40,
//   whose spacing between `f32` values is 2^17. Centers are multiples of 2^18 up to
//   2^18 and steps 2^17 to 2^19, so a mean off by one spacing visibly changes `m2`.
//   In an `f32` simulation of the reduction without subgroups, the count-weighted
//   mean rounds one spacing away at most workgroup sizes from 7 or 31 lanes up, so
//   only functions that correct the mean for rounding pass. The fast variants get
//   no test with this pattern.
//
// Measured from `base`, every sum of samples is exact in `f32` in any order. The
// means then differ only by one division; `m2` adds rounded squared differences in
// different orders, so it allows a relative 2^-10.

// Lanes whose `lane % 5` is `2` have no samples, starting with lane `2`.
fn lane_count(lane: u32) -> u32 {
    return select(lane % 3u + 1u, 0u, lane % 5u == 2u);
}

// Returns the offset of sample `j` of `count` evenly spaced samples from their mean:
// `-0.5`, `0.5` for two samples and `-1`, `0`, `1` for three.
fn spacing(j: u32, count: u32) -> f32 {
    return f32(j) - 0.5 * f32(count - 1u);
}

// Returns the sum of `spacing(j, count)^2` over the samples, `count * (count^2 - 1) / 12`.
fn spacing_m2(count: u32) -> f32 {
    return f32(count * (count * count - 1u)) / 12.0;
}

// Values that an empty accumulator's mean and spread fields carry. Any of them
// reaching a sum makes the result non-finite or far from the expected value.
const GARBAGE_MEAN = 1e30;
const GARBAGE_M2 = 3e30;

// Returns the base for `pattern`.
fn base_f32(pattern: u32) -> f32 {
    return select(0.0, f32(12582915.0 * 131072.0), pattern == 1u);
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for pattern `0` and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `1`, so components differ and
// a swapped component changes the result.
fn center_f32(pattern: u32, lane: u32) -> f32 {
    if pattern == 1u {
        return f32((f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0);
    }
    return f32(f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0);
}

// Returns the spacing between a lane's samples for `pattern`.
fn step_f32(pattern: u32) -> f32 {
    return select(0.5, 131072.0, pattern == 1u);
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_f32(pattern: u32, lane: u32, j: u32) -> f32 {
    return center_f32(pattern, lane) + step_f32(pattern) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_stats_f32(pattern: u32, lane: u32) -> OnlineStats_f32 {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineStats_f32(0u, f32(GARBAGE_MEAN), f32(GARBAGE_M2));
    }
    let step = step_f32(pattern);
    let mean = base_f32(pattern) + center_f32(pattern, lane);
    return OnlineStats_f32(count, mean, step * step * spacing_m2(count));
}

// Returns the count, mean and `m2` of every lane's samples for `pattern`, by two
// passes over them.
fn expected_stats_f32(pattern: u32) -> OnlineStats_f32 {
    var count = 0u;
    var sum = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum += sample_f32(pattern, lane, j);
            count += 1u;
        }
    }
    // `mean` is measured from the base, like the samples.
    let mean = sum / f32(max(count, 1u));
    var m2 = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let delta = sample_f32(pattern, lane, j) - mean;
            m2 += delta * delta;
        }
    }
    return OnlineStats_f32(count, base_f32(pattern) + mean, m2);
}

// Compares the count exactly, the mean within 2^-16 and `m2` within 2^-10, each
// relative with the same absolute floor.
fn matches_f32(actual: OnlineStats_f32, expected: OnlineStats_f32) -> vec3<bool> {
    return vec3(
            actual.count == expected.count,
            approx_eq_f32(actual.mean, expected.mean, 0.0000153, 0.0000153),
            approx_eq_f32(actual.m2, expected.m2, 0.000977, 0.000977),
        );
}

// Only the last lane holds samples: five, with these mean and `m2` values.
fn last_lane_only_f32(lane: u32) -> OnlineStats_f32 {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineStats_f32(5u, 1.5, 10.0);
    }
    return OnlineStats_f32(0u, f32(GARBAGE_MEAN), f32(GARBAGE_M2));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_mixed_counts_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_f32(lane_stats_f32(0u, ctx.index), ctx);
    return matches_f32(total, expected_stats_f32(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_all_empty_f32(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_f32(0u, f32(GARBAGE_MEAN), f32(GARBAGE_M2));
    let total = reduce_online_stats_f32(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == 0.0), all(total.m2 == 0.0));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_one_lane_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_f32(last_lane_only_f32(ctx.index), ctx);
    return matches_f32(total, OnlineStats_f32(5u, 1.5, 10.0));
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_repeated_calls_and_uniform_result_f32(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_f32(lane_stats_f32(0u, lane), ctx);
    var inner = OnlineStats_f32(0u, 0.0, 0.0);
    if first.count > 0u && all(first.m2 >= 0.0) {
        inner = reduce_online_stats_f32(last_lane_only_f32(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > f32(1000000.0)) {
        skipped = reduce_online_stats_f32(lane_stats_f32(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_f32(lane_stats_f32(0u, lane), ctx);
    let expected = expected_stats_f32(0u);
    return vec4(
            all(matches_f32(first, expected)),
            all(matches_f32(inner, OnlineStats_f32(5u, 1.5, 10.0))),
            skipped == 7u,
            all(matches_f32(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_mixed_counts_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_f32(lane_stats_f32(0u, ctx.index), ctx);
    return matches_f32(total, expected_stats_f32(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_all_empty_f32(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_f32(0u, f32(GARBAGE_MEAN), f32(GARBAGE_M2));
    let total = reduce_online_stats_fast_f32(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == 0.0), all(total.m2 == 0.0));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_one_lane_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_f32(last_lane_only_f32(ctx.index), ctx);
    return matches_f32(total, OnlineStats_f32(5u, 1.5, 10.0));
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_fast_repeated_calls_and_uniform_result_f32(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_fast_f32(lane_stats_f32(0u, lane), ctx);
    var inner = OnlineStats_f32(0u, 0.0, 0.0);
    if first.count > 0u && all(first.m2 >= 0.0) {
        inner = reduce_online_stats_fast_f32(last_lane_only_f32(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > f32(1000000.0)) {
        skipped = reduce_online_stats_fast_f32(lane_stats_f32(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_fast_f32(lane_stats_f32(0u, lane), ctx);
    let expected = expected_stats_f32(0u);
    return vec4(
            all(matches_f32(first, expected)),
            all(matches_f32(inner, OnlineStats_f32(5u, 1.5, 10.0))),
            skipped == 7u,
            all(matches_f32(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_small_spread_large_base_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_f32(lane_stats_f32(1u, ctx.index), ctx);
    return matches_f32(total, expected_stats_f32(1u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_no_spread_rounded_count_f32(ctx: WorkgroupContext) -> vec3<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true `m2` is zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bound, `n * 2^20`, is far below one spacing squared. On an Apple M1 Max
    // the rounded mean lands a spacing or more off at every size above 1, so
    // measuring the lanes from it without correcting it first, as the fast variant
    // does, puts `m2` above the bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = 12582913.0 * 68719476736.0;
    let total = reduce_online_stats_f32(OnlineStats_f32(count, mean, 0.0), ctx);
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec3(
            total.count == n,
            approx_eq_f32(total.mean, mean, 0.0, 0.0000153),
            all(total.m2 <= f32(f32(n) * 1048576.0)),
        );
}

// Returns the base for `pattern`.
fn base_vec2f(pattern: u32) -> vec2f {
    return select(vec2f(0.0), vec2f(12582915.0 * 131072.0), pattern == 1u);
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for pattern `0` and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `1`, so components differ and
// a swapped component changes the result.
fn center_vec2f(pattern: u32, lane: u32) -> vec2f {
    if pattern == 1u {
        return vec2f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
            );
    }
    return vec2f(f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0, f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0);
}

// Returns the spacing between a lane's samples for `pattern`.
fn step_vec2f(pattern: u32) -> vec2f {
    return select(vec2f(0.5, 1.0), vec2f(131072.0, 262144.0), pattern == 1u);
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec2f(pattern: u32, lane: u32, j: u32) -> vec2f {
    return center_vec2f(pattern, lane) + step_vec2f(pattern) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_stats_vec2f(pattern: u32, lane: u32) -> OnlineStats_vec2f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineStats_vec2f(0u, vec2f(GARBAGE_MEAN), vec2f(GARBAGE_M2));
    }
    let step = step_vec2f(pattern);
    let mean = base_vec2f(pattern) + center_vec2f(pattern, lane);
    return OnlineStats_vec2f(count, mean, step * step * spacing_m2(count));
}

// Returns the count, mean and `m2` of every lane's samples for `pattern`, by two
// passes over them.
fn expected_stats_vec2f(pattern: u32) -> OnlineStats_vec2f {
    var count = 0u;
    var sum = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum += sample_vec2f(pattern, lane, j);
            count += 1u;
        }
    }
    // `mean` is measured from the base, like the samples.
    let mean = sum / f32(max(count, 1u));
    var m2 = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let delta = sample_vec2f(pattern, lane, j) - mean;
            m2 += delta * delta;
        }
    }
    return OnlineStats_vec2f(count, base_vec2f(pattern) + mean, m2);
}

// Compares the count exactly, the mean within 2^-16 and `m2` within 2^-10, each
// relative with the same absolute floor.
fn matches_vec2f(actual: OnlineStats_vec2f, expected: OnlineStats_vec2f) -> vec3<bool> {
    return vec3(
            actual.count == expected.count,
            approx_eq_vec2f(actual.mean, expected.mean, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.m2, expected.m2, 0.000977, 0.000977),
        );
}

// Only the last lane holds samples: five, with these mean and `m2` values.
fn last_lane_only_vec2f(lane: u32) -> OnlineStats_vec2f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineStats_vec2f(5u, vec2f(1.5, -2.25), vec2f(10.0, 20.5));
    }
    return OnlineStats_vec2f(0u, vec2f(GARBAGE_MEAN), vec2f(GARBAGE_M2));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_mixed_counts_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec2f(lane_stats_vec2f(0u, ctx.index), ctx);
    return matches_vec2f(total, expected_stats_vec2f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_all_empty_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec2f(0u, vec2f(GARBAGE_MEAN), vec2f(GARBAGE_M2));
    let total = reduce_online_stats_vec2f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec2f(0.0)), all(total.m2 == vec2f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_one_lane_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec2f(last_lane_only_vec2f(ctx.index), ctx);
    return matches_vec2f(total, OnlineStats_vec2f(5u, vec2f(1.5, -2.25), vec2f(10.0, 20.5)));
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_repeated_calls_and_uniform_result_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_vec2f(lane_stats_vec2f(0u, lane), ctx);
    var inner = OnlineStats_vec2f(0u, vec2f(0.0), vec2f(0.0));
    if first.count > 0u && all(first.m2 >= vec2f(0.0)) {
        inner = reduce_online_stats_vec2f(last_lane_only_vec2f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec2f(1000000.0)) {
        skipped = reduce_online_stats_vec2f(lane_stats_vec2f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_vec2f(lane_stats_vec2f(0u, lane), ctx);
    let expected = expected_stats_vec2f(0u);
    return vec4(
            all(matches_vec2f(first, expected)),
            all(matches_vec2f(inner, OnlineStats_vec2f(5u, vec2f(1.5, -2.25), vec2f(10.0, 20.5)))),
            skipped == 7u,
            all(matches_vec2f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_mixed_counts_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec2f(lane_stats_vec2f(0u, ctx.index), ctx);
    return matches_vec2f(total, expected_stats_vec2f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_all_empty_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec2f(0u, vec2f(GARBAGE_MEAN), vec2f(GARBAGE_M2));
    let total = reduce_online_stats_fast_vec2f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec2f(0.0)), all(total.m2 == vec2f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_one_lane_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec2f(last_lane_only_vec2f(ctx.index), ctx);
    return matches_vec2f(total, OnlineStats_vec2f(5u, vec2f(1.5, -2.25), vec2f(10.0, 20.5)));
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_fast_repeated_calls_and_uniform_result_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_fast_vec2f(lane_stats_vec2f(0u, lane), ctx);
    var inner = OnlineStats_vec2f(0u, vec2f(0.0), vec2f(0.0));
    if first.count > 0u && all(first.m2 >= vec2f(0.0)) {
        inner = reduce_online_stats_fast_vec2f(last_lane_only_vec2f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec2f(1000000.0)) {
        skipped = reduce_online_stats_fast_vec2f(lane_stats_vec2f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_fast_vec2f(lane_stats_vec2f(0u, lane), ctx);
    let expected = expected_stats_vec2f(0u);
    return vec4(
            all(matches_vec2f(first, expected)),
            all(matches_vec2f(inner, OnlineStats_vec2f(5u, vec2f(1.5, -2.25), vec2f(10.0, 20.5)))),
            skipped == 7u,
            all(matches_vec2f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_small_spread_large_base_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec2f(lane_stats_vec2f(1u, ctx.index), ctx);
    return matches_vec2f(total, expected_stats_vec2f(1u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_no_spread_rounded_count_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true `m2` is zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bound, `n * 2^20`, is far below one spacing squared. On an Apple M1 Max
    // the rounded mean lands a spacing or more off at every size above 1, so
    // measuring the lanes from it without correcting it first, as the fast variant
    // does, puts `m2` above the bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec2f(12582913.0, 12582915.0) * 68719476736.0;
    let total = reduce_online_stats_vec2f(OnlineStats_vec2f(count, mean, vec2f(0.0)), ctx);
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec3(
            total.count == n,
            approx_eq_vec2f(total.mean, mean, 0.0, 0.0000153),
            all(total.m2 <= vec2f(f32(n) * 1048576.0)),
        );
}

// Returns the base for `pattern`.
fn base_vec3f(pattern: u32) -> vec3f {
    return select(vec3f(0.0), vec3f(12582915.0 * 131072.0), pattern == 1u);
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for pattern `0` and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `1`, so components differ and
// a swapped component changes the result.
fn center_vec3f(pattern: u32, lane: u32) -> vec3f {
    if pattern == 1u {
        return vec3f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
            );
    }
    return vec3f(
            f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
            f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
            f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
        );
}

// Returns the spacing between a lane's samples for `pattern`.
fn step_vec3f(pattern: u32) -> vec3f {
    return select(vec3f(0.5, 1.0, 1.5), vec3f(131072.0, 262144.0, 393216.0), pattern == 1u);
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec3f(pattern: u32, lane: u32, j: u32) -> vec3f {
    return center_vec3f(pattern, lane) + step_vec3f(pattern) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_stats_vec3f(pattern: u32, lane: u32) -> OnlineStats_vec3f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineStats_vec3f(0u, vec3f(GARBAGE_MEAN), vec3f(GARBAGE_M2));
    }
    let step = step_vec3f(pattern);
    let mean = base_vec3f(pattern) + center_vec3f(pattern, lane);
    return OnlineStats_vec3f(count, mean, step * step * spacing_m2(count));
}

// Returns the count, mean and `m2` of every lane's samples for `pattern`, by two
// passes over them.
fn expected_stats_vec3f(pattern: u32) -> OnlineStats_vec3f {
    var count = 0u;
    var sum = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum += sample_vec3f(pattern, lane, j);
            count += 1u;
        }
    }
    // `mean` is measured from the base, like the samples.
    let mean = sum / f32(max(count, 1u));
    var m2 = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let delta = sample_vec3f(pattern, lane, j) - mean;
            m2 += delta * delta;
        }
    }
    return OnlineStats_vec3f(count, base_vec3f(pattern) + mean, m2);
}

// Compares the count exactly, the mean within 2^-16 and `m2` within 2^-10, each
// relative with the same absolute floor.
fn matches_vec3f(actual: OnlineStats_vec3f, expected: OnlineStats_vec3f) -> vec3<bool> {
    return vec3(
            actual.count == expected.count,
            approx_eq_vec3f(actual.mean, expected.mean, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.m2, expected.m2, 0.000977, 0.000977),
        );
}

// Only the last lane holds samples: five, with these mean and `m2` values.
fn last_lane_only_vec3f(lane: u32) -> OnlineStats_vec3f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineStats_vec3f(5u, vec3f(1.5, -2.25, 3.75), vec3f(10.0, 20.5, 30.25));
    }
    return OnlineStats_vec3f(0u, vec3f(GARBAGE_MEAN), vec3f(GARBAGE_M2));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_mixed_counts_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec3f(lane_stats_vec3f(0u, ctx.index), ctx);
    return matches_vec3f(total, expected_stats_vec3f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_all_empty_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec3f(0u, vec3f(GARBAGE_MEAN), vec3f(GARBAGE_M2));
    let total = reduce_online_stats_vec3f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec3f(0.0)), all(total.m2 == vec3f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_one_lane_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec3f(last_lane_only_vec3f(ctx.index), ctx);
    return matches_vec3f(
            total,
            OnlineStats_vec3f(5u, vec3f(1.5, -2.25, 3.75), vec3f(10.0, 20.5, 30.25)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_repeated_calls_and_uniform_result_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_vec3f(lane_stats_vec3f(0u, lane), ctx);
    var inner = OnlineStats_vec3f(0u, vec3f(0.0), vec3f(0.0));
    if first.count > 0u && all(first.m2 >= vec3f(0.0)) {
        inner = reduce_online_stats_vec3f(last_lane_only_vec3f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec3f(1000000.0)) {
        skipped = reduce_online_stats_vec3f(lane_stats_vec3f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_vec3f(lane_stats_vec3f(0u, lane), ctx);
    let expected = expected_stats_vec3f(0u);
    return vec4(
            all(matches_vec3f(first, expected)),
            all(
                matches_vec3f(
                    inner,
                    OnlineStats_vec3f(5u, vec3f(1.5, -2.25, 3.75), vec3f(10.0, 20.5, 30.25)),
                ),
            ),
            skipped == 7u,
            all(matches_vec3f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_mixed_counts_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec3f(lane_stats_vec3f(0u, ctx.index), ctx);
    return matches_vec3f(total, expected_stats_vec3f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_all_empty_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec3f(0u, vec3f(GARBAGE_MEAN), vec3f(GARBAGE_M2));
    let total = reduce_online_stats_fast_vec3f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec3f(0.0)), all(total.m2 == vec3f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_one_lane_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec3f(last_lane_only_vec3f(ctx.index), ctx);
    return matches_vec3f(
            total,
            OnlineStats_vec3f(5u, vec3f(1.5, -2.25, 3.75), vec3f(10.0, 20.5, 30.25)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_fast_repeated_calls_and_uniform_result_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_fast_vec3f(lane_stats_vec3f(0u, lane), ctx);
    var inner = OnlineStats_vec3f(0u, vec3f(0.0), vec3f(0.0));
    if first.count > 0u && all(first.m2 >= vec3f(0.0)) {
        inner = reduce_online_stats_fast_vec3f(last_lane_only_vec3f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec3f(1000000.0)) {
        skipped = reduce_online_stats_fast_vec3f(lane_stats_vec3f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_fast_vec3f(lane_stats_vec3f(0u, lane), ctx);
    let expected = expected_stats_vec3f(0u);
    return vec4(
            all(matches_vec3f(first, expected)),
            all(
                matches_vec3f(
                    inner,
                    OnlineStats_vec3f(5u, vec3f(1.5, -2.25, 3.75), vec3f(10.0, 20.5, 30.25)),
                ),
            ),
            skipped == 7u,
            all(matches_vec3f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_small_spread_large_base_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec3f(lane_stats_vec3f(1u, ctx.index), ctx);
    return matches_vec3f(total, expected_stats_vec3f(1u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_no_spread_rounded_count_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true `m2` is zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bound, `n * 2^20`, is far below one spacing squared. On an Apple M1 Max
    // the rounded mean lands a spacing or more off at every size above 1, so
    // measuring the lanes from it without correcting it first, as the fast variant
    // does, puts `m2` above the bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec3f(12582913.0, 12582915.0, 12582917.0) * 68719476736.0;
    let total = reduce_online_stats_vec3f(OnlineStats_vec3f(count, mean, vec3f(0.0)), ctx);
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec3(
            total.count == n,
            approx_eq_vec3f(total.mean, mean, 0.0, 0.0000153),
            all(total.m2 <= vec3f(f32(n) * 1048576.0)),
        );
}

// Returns the base for `pattern`.
fn base_vec4f(pattern: u32) -> vec4f {
    return select(vec4f(0.0), vec4f(12582915.0 * 131072.0), pattern == 1u);
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for pattern `0` and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `1`, so components differ and
// a swapped component changes the result.
fn center_vec4f(pattern: u32, lane: u32) -> vec4f {
    if pattern == 1u {
        return vec4f(
                (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
                (f32((lane * 6u + 3u) % 3u) - 1.0) * 262144.0,
            );
    }
    return vec4f(
            f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
            f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
            f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
            f32((lane * 6u + 3u) % 11u) - 4.0 + 30.0,
        );
}

// Returns the spacing between a lane's samples for `pattern`.
fn step_vec4f(pattern: u32) -> vec4f {
    return select(
            vec4f(0.5, 1.0, 1.5, 2.0),
            vec4f(131072.0, 262144.0, 393216.0, 524288.0),
            pattern == 1u,
        );
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec4f(pattern: u32, lane: u32, j: u32) -> vec4f {
    return center_vec4f(pattern, lane) + step_vec4f(pattern) * spacing(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_stats_vec4f(pattern: u32, lane: u32) -> OnlineStats_vec4f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineStats_vec4f(0u, vec4f(GARBAGE_MEAN), vec4f(GARBAGE_M2));
    }
    let step = step_vec4f(pattern);
    let mean = base_vec4f(pattern) + center_vec4f(pattern, lane);
    return OnlineStats_vec4f(count, mean, step * step * spacing_m2(count));
}

// Returns the count, mean and `m2` of every lane's samples for `pattern`, by two
// passes over them.
fn expected_stats_vec4f(pattern: u32) -> OnlineStats_vec4f {
    var count = 0u;
    var sum = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            sum += sample_vec4f(pattern, lane, j);
            count += 1u;
        }
    }
    // `mean` is measured from the base, like the samples.
    let mean = sum / f32(max(count, 1u));
    var m2 = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let delta = sample_vec4f(pattern, lane, j) - mean;
            m2 += delta * delta;
        }
    }
    return OnlineStats_vec4f(count, base_vec4f(pattern) + mean, m2);
}

// Compares the count exactly, the mean within 2^-16 and `m2` within 2^-10, each
// relative with the same absolute floor.
fn matches_vec4f(actual: OnlineStats_vec4f, expected: OnlineStats_vec4f) -> vec3<bool> {
    return vec3(
            actual.count == expected.count,
            approx_eq_vec4f(actual.mean, expected.mean, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.m2, expected.m2, 0.000977, 0.000977),
        );
}

// Only the last lane holds samples: five, with these mean and `m2` values.
fn last_lane_only_vec4f(lane: u32) -> OnlineStats_vec4f {
    if lane + 1u == WORKGROUP_SIZE {
        return OnlineStats_vec4f(
                5u,
                vec4f(1.5, -2.25, 3.75, -4.5),
                vec4f(10.0, 20.5, 30.25, 40.75),
            );
    }
    return OnlineStats_vec4f(0u, vec4f(GARBAGE_MEAN), vec4f(GARBAGE_M2));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_mixed_counts_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec4f(lane_stats_vec4f(0u, ctx.index), ctx);
    return matches_vec4f(total, expected_stats_vec4f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_all_empty_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec4f(0u, vec4f(GARBAGE_MEAN), vec4f(GARBAGE_M2));
    let total = reduce_online_stats_vec4f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec4f(0.0)), all(total.m2 == vec4f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_one_lane_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec4f(last_lane_only_vec4f(ctx.index), ctx);
    return matches_vec4f(
            total,
            OnlineStats_vec4f(5u, vec4f(1.5, -2.25, 3.75, -4.5), vec4f(10.0, 20.5, 30.25, 40.75)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_repeated_calls_and_uniform_result_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_vec4f(lane_stats_vec4f(0u, lane), ctx);
    var inner = OnlineStats_vec4f(0u, vec4f(0.0), vec4f(0.0));
    if first.count > 0u && all(first.m2 >= vec4f(0.0)) {
        inner = reduce_online_stats_vec4f(last_lane_only_vec4f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec4f(1000000.0)) {
        skipped = reduce_online_stats_vec4f(lane_stats_vec4f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_vec4f(lane_stats_vec4f(0u, lane), ctx);
    let expected = expected_stats_vec4f(0u);
    return vec4(
            all(matches_vec4f(first, expected)),
            all(
                matches_vec4f(
                    inner,
                    OnlineStats_vec4f(
                        5u,
                        vec4f(1.5, -2.25, 3.75, -4.5),
                        vec4f(10.0, 20.5, 30.25, 40.75),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec4f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_mixed_counts_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec4f(lane_stats_vec4f(0u, ctx.index), ctx);
    return matches_vec4f(total, expected_stats_vec4f(0u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_all_empty_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let empty = OnlineStats_vec4f(0u, vec4f(GARBAGE_MEAN), vec4f(GARBAGE_M2));
    let total = reduce_online_stats_fast_vec4f(empty, ctx);
    return vec3(total.count == 0u, all(total.mean == vec4f(0.0)), all(total.m2 == vec4f(0.0)));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_fast_one_lane_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_fast_vec4f(last_lane_only_vec4f(ctx.index), ctx);
    return matches_vec4f(
            total,
            OnlineStats_vec4f(5u, vec4f(1.5, -2.25, 3.75, -4.5), vec4f(10.0, 20.5, 30.25, 40.75)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_stats_fast_repeated_calls_and_uniform_result_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_stats_fast_vec4f(lane_stats_vec4f(0u, lane), ctx);
    var inner = OnlineStats_vec4f(0u, vec4f(0.0), vec4f(0.0));
    if first.count > 0u && all(first.m2 >= vec4f(0.0)) {
        inner = reduce_online_stats_fast_vec4f(last_lane_only_vec4f(lane), ctx);
    }
    var skipped = 7u;
    if any(first.mean > vec4f(1000000.0)) {
        skipped = reduce_online_stats_fast_vec4f(lane_stats_vec4f(0u, lane), ctx).count;
    }
    let again = reduce_online_stats_fast_vec4f(lane_stats_vec4f(0u, lane), ctx);
    let expected = expected_stats_vec4f(0u);
    return vec4(
            all(matches_vec4f(first, expected)),
            all(
                matches_vec4f(
                    inner,
                    OnlineStats_vec4f(
                        5u,
                        vec4f(1.5, -2.25, 3.75, -4.5),
                        vec4f(10.0, 20.5, 30.25, 40.75),
                    ),
                ),
            ),
            skipped == 7u,
            all(matches_vec4f(again, expected)),
        );
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_small_spread_large_base_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let total = reduce_online_stats_vec4f(lane_stats_vec4f(1u, ctx.index), ctx);
    return matches_vec4f(total, expected_stats_vec4f(1u));
}

@expects(vec3<bool>(true))
fn test_reduce_online_stats_no_spread_rounded_count_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true `m2` is zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bound, `n * 2^20`, is far below one spacing squared. On an Apple M1 Max
    // the rounded mean lands a spacing or more off at every size above 1, so
    // measuring the lanes from it without correcting it first, as the fast variant
    // does, puts `m2` above the bound and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec4f(12582913.0, 12582915.0, 12582917.0, 12582919.0) * 68719476736.0;
    let total = reduce_online_stats_vec4f(OnlineStats_vec4f(count, mean, vec4f(0.0)), ctx);
    let n = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    return vec3(
            total.count == n,
            approx_eq_vec4f(total.mean, mean, 0.0, 0.0000153),
            all(total.m2 <= vec4f(f32(n) * 1048576.0)),
        );
}

// The module example's samples: mean `5` and population variance `4`.
const EXAMPLE_SAMPLES = array<f32, 10>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0, 3.0, 7.0);

@expects(vec3<bool>(true))
fn test_reduce_online_stats_module_example(ctx: WorkgroupContext) -> vec3<bool> {
    // Each lane pushes every `WORKGROUP_SIZE`-th sample, starting at its own index,
    // so some lanes push several samples and others none.
    var stats = online_stats_init_f32();
    for(var i = ctx.index; i < 10u; i += WORKGROUP_SIZE) {
        stats = online_stats_push_f32(stats, EXAMPLE_SAMPLES[i]);
    }
    let total = reduce_online_stats_f32(stats, ctx);
    return vec3(
            total.count == 10u,
            approx_eq_f32(total.mean, 5.0, 0.0000153, 0.0000153),
            approx_eq_f32(online_stats_population_variance_f32(total), 4.0, 0.0000153, 0.0000153),
        );
}
