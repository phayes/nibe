// Generated from src/shaders/stats/workgroup_moments.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

import nibe_gpu::stats::moments::OnlineMoments_f32;
import nibe_gpu::stats::workgroup::reduce_online_moments_f32;
import nibe_gpu::math::float::comparison::approx_eq_f32;

import nibe_gpu::stats::moments::OnlineMoments_vec2f;
import nibe_gpu::stats::workgroup::reduce_online_moments_vec2f;
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

import nibe_gpu::stats::moments::OnlineMoments_vec3f;
import nibe_gpu::stats::workgroup::reduce_online_moments_vec3f;
import nibe_gpu::math::float::comparison::approx_eq_vec3f;

import nibe_gpu::stats::moments::OnlineMoments_vec4f;
import nibe_gpu::stats::workgroup::reduce_online_moments_vec4f;
import nibe_gpu::math::float::comparison::approx_eq_vec4f;

// Each lane holds a closed-form set of samples: `base + center + slope * offset`,
// where the offsets of `count` samples are `0`; `-1, 1`; `-1, -1, 2`; or
// `-1, -1, -1, 3`. Their mean is zero, so the lane's mean is `base + center`. Their
// sums of squares, cubes and fourth powers are `OFFSET_M2[count]`,
// `OFFSET_M3[count]` and `OFFSET_M4[count]`, so a lane's `m2`, `m3` and `m4` are
// those times `slope^2`, `slope^3` and `slope^4`. The expected result comes from a
// two-pass loop over every lane's raw samples, measured from `base`, so neither
// side uses a merge.
//
// Datasets, by pattern, checked with exact rationals:
//
// - `0`, skewed: base zero, slopes `2` to `5`, all positive. The total `m3` is 15%
//   to 67% of the sum of `|sample - mean|^3`.
// - `1`, cancelling: base zero, slopes `0.5` to `2`, with signs alternating by lane,
//   so the lanes' `m3` terms take both signs. From 31 lanes up, the total `m3` is
//   0.5% to 17% of that sum.
// - `2`, small spread around a large base: base about 1.5 * 2^40, whose spacing
//   between `f32` values is 2^17. Centers and slopes are multiples of 2^17 up to
//   2^18, so a mean that is off by one spacing would visibly change every sum.
// - `3`, no spread around a large base: base about 1.5 * 2^59, center and slope
//   zero. A mean that is off by one spacing, 2^36, would overflow `m4`.
//
// For patterns `2` and `3`, the count-weighted sum of the lane means, divided by
// the count, rounds one spacing away from the true mean at most workgroup sizes
// from 7 or 31 lanes up, in an `f32` simulation of the reduction without
// subgroups. These tests therefore fail if the mean is used without correction.
//
// Measured from `base`, every sample is a multiple of 1/2 (patterns `0` and `1`) or
// 2^17 (pattern `2`), and every sum of them stays exact in `f32` in any order. The
// means then differ only by one division. Each central sum is compared within
// 2^-10 of the sum of the magnitudes of its terms, which the loop also computes:
// rounding scales with those magnitudes.

const OFFSET_M2 = array<f32, 5>(0.0, 0.0, 2.0, 6.0, 12.0);
const OFFSET_M3 = array<f32, 5>(0.0, 0.0, 0.0, 6.0, 24.0);
const OFFSET_M4 = array<f32, 5>(0.0, 0.0, 2.0, 18.0, 84.0);

// Lanes whose `lane % 5` is `2` have no samples, starting with lane `2`. The
// others hold one to four.
fn lane_count(lane: u32) -> u32 {
    return select(lane % 4u + 1u, 0u, lane % 5u == 2u);
}

// Returns offset `j` of a lane with `count` samples.
fn offset(j: u32, count: u32) -> f32 {
    if count == 2u {
        return select(1.0, -1.0, j == 0u);
    }
    return select(-1.0, f32(count - 1u), j + 1u == count);
}

// Values that an empty accumulator's other fields carry. Any of them reaching a
// sum makes the result non-finite or far from the expected value.
const GARBAGE_MEAN = 1e30;
const GARBAGE_MOMENT = 3e30;

// Returns the base for `pattern`. Component `k` of a large base is
// `(-1)^k * 12582915 * 2^e`, with `e` `17` for pattern `2` and `36` for `3`.
fn base_f32(pattern: u32) -> f32 {
    switch pattern {
        case 2u { return f32(12582915.0 * 131072.0); }
        case 3u { return f32(12582915.0 * 68719476736.0); }
        default { return 0.0; }
    }
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for patterns `0` and `1`, and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `2`, so components differ and
// a swapped component changes the result.
fn center_f32(pattern: u32, lane: u32) -> f32 {
    switch pattern {
        case 0u, 1u { return f32(f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0); }
        case 2u { return f32((f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0); }
        default { return 0.0; }
    }
}

// Returns `lane`'s slope for `pattern`.
fn slope_f32(pattern: u32, lane: u32) -> f32 {
    switch pattern {
        case 0u { return 2.0; }
        case 1u { return 0.5 * f32(select(-1.0, 1.0, (lane + 0u) % 2u == 0u)); }
        case 2u { return 131072.0; }
        default { return 0.0; }
    }
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_f32(pattern: u32, lane: u32, j: u32) -> f32 {
    return center_f32(pattern, lane) + slope_f32(pattern, lane) * offset(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_moments_f32(pattern: u32, lane: u32) -> OnlineMoments_f32 {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineMoments_f32(
                0u,
                f32(GARBAGE_MEAN),
                f32(GARBAGE_MOMENT),
                f32(-GARBAGE_MOMENT),
                f32(GARBAGE_MOMENT),
            );
    }
    let slope = slope_f32(pattern, lane);
    let slope2 = slope * slope;
    let mean = base_f32(pattern) + center_f32(pattern, lane);
    return OnlineMoments_f32(
            count,
            mean,
            slope2 * OFFSET_M2[count],
            slope2 * slope * OFFSET_M3[count],
            slope2 * slope2 * OFFSET_M4[count],
        );
}

// The expected statistics for a pattern, and the sum of the magnitudes of the terms
// added into `m3`. The terms of `m2` and `m4` are never negative.
struct Expected_f32 {
    moments: OnlineMoments_f32,
    m3_magnitude: f32,
}

// Returns the count, mean and central sums of every lane's samples for `pattern`,
// by two passes over them.
fn expected_f32(pattern: u32) -> Expected_f32 {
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
    var m3 = 0.0;
    var m4 = 0.0;
    var m3_magnitude = 0.0;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let e = sample_f32(pattern, lane, j) - mean;
            let e2 = e * e;
            m2 += e2;
            m3 += e2 * e;
            m4 += e2 * e2;
            m3_magnitude += abs(e2 * e);
        }
    }
    let total = OnlineMoments_f32(count, base_f32(pattern) + mean, m2, m3, m4);
    return Expected_f32(total, m3_magnitude);
}

// Compares the count exactly, the mean within 2^-16 relative with the same
// absolute floor, and each central sum within 2^-10 of its terms' magnitudes.
fn matches_f32(actual: OnlineMoments_f32, expected: Expected_f32) -> vec4<bool> {
    let want = expected.moments;
    return vec4(
            (actual.count == want.count)
            & approx_eq_f32(actual.mean, want.mean, 0.0000153, 0.0000153),
            all(abs(actual.m2 - want.m2) <= want.m2 * 0.000977),
            all(abs(actual.m3 - want.m3) <= expected.m3_magnitude * 0.000977),
            all(abs(actual.m4 - want.m4) <= want.m4 * 0.000977),
        );
}

// The accumulator of the only lane with samples in the one-lane tests.
fn last_lane_moments_f32() -> OnlineMoments_f32 {
    return OnlineMoments_f32(5u, 1.5, 10.0, -3.5, 40.0);
}

// Only the last lane holds samples, with fixed sums.
fn last_lane_only_f32(lane: u32) -> OnlineMoments_f32 {
    if lane + 1u == WORKGROUP_SIZE {
        return last_lane_moments_f32();
    }
    return OnlineMoments_f32(
            0u,
            f32(GARBAGE_MEAN),
            f32(GARBAGE_MOMENT),
            f32(-GARBAGE_MOMENT),
            f32(GARBAGE_MOMENT),
        );
}

// Compares with the last lane's accumulator, each field within 2^-16 relative.
fn matches_last_lane_f32(actual: OnlineMoments_f32) -> vec4<bool> {
    // A function call avoids the Naga defect documented in `process_overrides`
    // issue gfx-rs/wgpu#7793; see docs/known_issues.md.
    let want = last_lane_moments_f32();
    return vec4(
            (actual.count == want.count)
            & approx_eq_f32(actual.mean, want.mean, 0.0000153, 0.0000153),
            approx_eq_f32(actual.m2, want.m2, 0.0000153, 0.0000153),
            approx_eq_f32(actual.m3, want.m3, 0.0000153, 0.0000153),
            approx_eq_f32(actual.m4, want.m4, 0.0000153, 0.0000153),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_skewed_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_f32(lane_moments_f32(0u, ctx.index), ctx);
    return matches_f32(total, expected_f32(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_cancelling_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_f32(lane_moments_f32(1u, ctx.index), ctx);
    return matches_f32(total, expected_f32(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_small_spread_large_base_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_f32(lane_moments_f32(2u, ctx.index), ctx);
    return matches_f32(total, expected_f32(2u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_large_base_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes with different counts all hold samples equal to the base, so the
    // true sums are zero. WGSL division may be off by 2.5 ULP, so the reduction
    // can leave each lane a small spurious difference `d` from the mean.
    //
    // The bound allows |d| <= 2^18: three ULP of a mean error up to 2^40, far
    // more than the summation's rounding can reach. The sums then stay within
    // `count * 2^36`, `count * 2^54` and `count * 2^72`. A mean one spacing off,
    // with |d| = 2^36, adds at least `count * 2^72` to `m2` and overflows `m4`,
    // so it fails. An infinite or NaN sum fails every comparison.
    let total = reduce_online_moments_f32(lane_moments_f32(3u, ctx.index), ctx);
    let expected = expected_f32(3u).moments;
    let n = f32(expected.count);
    return vec4(
            (total.count == expected.count)
            & approx_eq_f32(total.mean, expected.mean, 0.0, 0.0000153),
            all(abs(total.m2) <= f32(n * 68719476736.0)),
            all(abs(total.m3) <= f32(n * 18014398509481984.0)),
            all(abs(total.m4) <= f32(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_rounded_count_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true sums are zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bounds match the test with no spread above. On an Apple M1 Max the
    // rounded mean lands a spacing or more off at every size above 1, so measuring
    // the lanes from it without correcting it first puts `m2` above its bound and
    // overflows `m4`, and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = 12582913.0 * 68719476736.0;
    let total = reduce_online_moments_f32(OnlineMoments_f32(count, mean, 0.0, 0.0, 0.0), ctx);
    let count_total = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    let n = f32(count_total);
    return vec4(
            (total.count == count_total) & approx_eq_f32(total.mean, mean, 0.0, 0.0000153),
            all(abs(total.m2) <= f32(n * 68719476736.0)),
            all(abs(total.m3) <= f32(n * 18014398509481984.0)),
            all(abs(total.m4) <= f32(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_all_empty_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_moments_f32(
            OnlineMoments_f32(
                0u,
                f32(GARBAGE_MEAN),
                f32(GARBAGE_MOMENT),
                f32(-GARBAGE_MOMENT),
                f32(GARBAGE_MOMENT),
            ),
            ctx,
        );
    return vec4(
            (total.count == 0u) & all(total.mean == 0.0),
            all(total.m2 == 0.0),
            all(total.m3 == 0.0),
            all(total.m4 == 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_one_lane_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_f32(last_lane_only_f32(ctx.index), ctx);
    return matches_last_lane_f32(total);
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_repeated_calls_and_uniform_result_f32(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_moments_f32(lane_moments_f32(0u, lane), ctx);
    var inner = OnlineMoments_f32(0u, 0.0, 0.0, 0.0, 0.0);
    if first.count > 0u && all(first.m4 >= 0.0) {
        inner = reduce_online_moments_f32(last_lane_only_f32(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.m3) > f32(1e30)) {
        skipped = reduce_online_moments_f32(lane_moments_f32(0u, lane), ctx).count;
    }
    let again = reduce_online_moments_f32(lane_moments_f32(0u, lane), ctx);
    let expected = expected_f32(0u);
    return vec4(
            all(matches_f32(first, expected)),
            all(matches_last_lane_f32(inner)),
            skipped == 7u,
            all(matches_f32(again, expected)),
        );
}

// Returns the base for `pattern`. Component `k` of a large base is
// `(-1)^k * 12582915 * 2^e`, with `e` `17` for pattern `2` and `36` for `3`.
fn base_vec2f(pattern: u32) -> vec2f {
    switch pattern {
        case 2u { return vec2f(12582915.0 * 131072.0, -12582915.0 * 131072.0); }
        case 3u { return vec2f(12582915.0 * 68719476736.0, -12582915.0 * 68719476736.0); }
        default { return vec2f(0.0); }
    }
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for patterns `0` and `1`, and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `2`, so components differ and
// a swapped component changes the result.
fn center_vec2f(pattern: u32, lane: u32) -> vec2f {
    switch pattern {
        case 0u, 1u {
            return vec2f(
                    f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
                    f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
                );
        }
        case 2u {
            return vec2f(
                    (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                );
        }
        default { return vec2f(0.0); }
    }
}

// Returns `lane`'s slope for `pattern`.
fn slope_vec2f(pattern: u32, lane: u32) -> vec2f {
    switch pattern {
        case 0u { return vec2f(2.0, 3.0); }
        case 1u {
            return vec2f(0.5, 1.0) * vec2f(
                    select(-1.0, 1.0, (lane + 0u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 1u) % 2u == 0u),
                );
        }
        case 2u { return vec2f(131072.0, -131072.0); }
        default { return vec2f(0.0); }
    }
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec2f(pattern: u32, lane: u32, j: u32) -> vec2f {
    return center_vec2f(pattern, lane) + slope_vec2f(pattern, lane) * offset(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_moments_vec2f(pattern: u32, lane: u32) -> OnlineMoments_vec2f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineMoments_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(GARBAGE_MOMENT),
                vec2f(-GARBAGE_MOMENT),
                vec2f(GARBAGE_MOMENT),
            );
    }
    let slope = slope_vec2f(pattern, lane);
    let slope2 = slope * slope;
    let mean = base_vec2f(pattern) + center_vec2f(pattern, lane);
    return OnlineMoments_vec2f(
            count,
            mean,
            slope2 * OFFSET_M2[count],
            slope2 * slope * OFFSET_M3[count],
            slope2 * slope2 * OFFSET_M4[count],
        );
}

// The expected statistics for a pattern, and the sum of the magnitudes of the terms
// added into `m3`. The terms of `m2` and `m4` are never negative.
struct Expected_vec2f {
    moments: OnlineMoments_vec2f,
    m3_magnitude: vec2f,
}

// Returns the count, mean and central sums of every lane's samples for `pattern`,
// by two passes over them.
fn expected_vec2f(pattern: u32) -> Expected_vec2f {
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
    var m3 = vec2f(0.0);
    var m4 = vec2f(0.0);
    var m3_magnitude = vec2f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let e = sample_vec2f(pattern, lane, j) - mean;
            let e2 = e * e;
            m2 += e2;
            m3 += e2 * e;
            m4 += e2 * e2;
            m3_magnitude += abs(e2 * e);
        }
    }
    let total = OnlineMoments_vec2f(count, base_vec2f(pattern) + mean, m2, m3, m4);
    return Expected_vec2f(total, m3_magnitude);
}

// Compares the count exactly, the mean within 2^-16 relative with the same
// absolute floor, and each central sum within 2^-10 of its terms' magnitudes.
fn matches_vec2f(actual: OnlineMoments_vec2f, expected: Expected_vec2f) -> vec4<bool> {
    let want = expected.moments;
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec2f(actual.mean, want.mean, 0.0000153, 0.0000153),
            all(abs(actual.m2 - want.m2) <= want.m2 * 0.000977),
            all(abs(actual.m3 - want.m3) <= expected.m3_magnitude * 0.000977),
            all(abs(actual.m4 - want.m4) <= want.m4 * 0.000977),
        );
}

// The accumulator of the only lane with samples in the one-lane tests.
fn last_lane_moments_vec2f() -> OnlineMoments_vec2f {
    return OnlineMoments_vec2f(
            5u,
            vec2f(1.5, -2.25),
            vec2f(10.0, 20.5),
            vec2f(-3.5, 7.25),
            vec2f(40.0, 90.5),
        );
}

// Only the last lane holds samples, with fixed sums.
fn last_lane_only_vec2f(lane: u32) -> OnlineMoments_vec2f {
    if lane + 1u == WORKGROUP_SIZE {
        return last_lane_moments_vec2f();
    }
    return OnlineMoments_vec2f(
            0u,
            vec2f(GARBAGE_MEAN),
            vec2f(GARBAGE_MOMENT),
            vec2f(-GARBAGE_MOMENT),
            vec2f(GARBAGE_MOMENT),
        );
}

// Compares with the last lane's accumulator, each field within 2^-16 relative.
fn matches_last_lane_vec2f(actual: OnlineMoments_vec2f) -> vec4<bool> {
    // A function call avoids the Naga defect documented in `process_overrides`
    // issue gfx-rs/wgpu#7793; see docs/known_issues.md.
    let want = last_lane_moments_vec2f();
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec2f(actual.mean, want.mean, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.m2, want.m2, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.m3, want.m3, 0.0000153, 0.0000153),
            approx_eq_vec2f(actual.m4, want.m4, 0.0000153, 0.0000153),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_skewed_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec2f(lane_moments_vec2f(0u, ctx.index), ctx);
    return matches_vec2f(total, expected_vec2f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_cancelling_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec2f(lane_moments_vec2f(1u, ctx.index), ctx);
    return matches_vec2f(total, expected_vec2f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_small_spread_large_base_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec2f(lane_moments_vec2f(2u, ctx.index), ctx);
    return matches_vec2f(total, expected_vec2f(2u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_large_base_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes with different counts all hold samples equal to the base, so the
    // true sums are zero. WGSL division may be off by 2.5 ULP, so the reduction
    // can leave each lane a small spurious difference `d` from the mean.
    //
    // The bound allows |d| <= 2^18: three ULP of a mean error up to 2^40, far
    // more than the summation's rounding can reach. The sums then stay within
    // `count * 2^36`, `count * 2^54` and `count * 2^72`. A mean one spacing off,
    // with |d| = 2^36, adds at least `count * 2^72` to `m2` and overflows `m4`,
    // so it fails. An infinite or NaN sum fails every comparison.
    let total = reduce_online_moments_vec2f(lane_moments_vec2f(3u, ctx.index), ctx);
    let expected = expected_vec2f(3u).moments;
    let n = f32(expected.count);
    return vec4(
            (total.count == expected.count)
            & approx_eq_vec2f(total.mean, expected.mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec2f(n * 68719476736.0)),
            all(abs(total.m3) <= vec2f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec2f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_rounded_count_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true sums are zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bounds match the test with no spread above. On an Apple M1 Max the
    // rounded mean lands a spacing or more off at every size above 1, so measuring
    // the lanes from it without correcting it first puts `m2` above its bound and
    // overflows `m4`, and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec2f(12582913.0, 12582915.0) * 68719476736.0;
    let total = reduce_online_moments_vec2f(
            OnlineMoments_vec2f(count, mean, vec2f(0.0), vec2f(0.0), vec2f(0.0)),
            ctx,
        );
    let count_total = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    let n = f32(count_total);
    return vec4(
            (total.count == count_total) & approx_eq_vec2f(total.mean, mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec2f(n * 68719476736.0)),
            all(abs(total.m3) <= vec2f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec2f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_all_empty_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_moments_vec2f(
            OnlineMoments_vec2f(
                0u,
                vec2f(GARBAGE_MEAN),
                vec2f(GARBAGE_MOMENT),
                vec2f(-GARBAGE_MOMENT),
                vec2f(GARBAGE_MOMENT),
            ),
            ctx,
        );
    return vec4(
            (total.count == 0u) & all(total.mean == vec2f(0.0)),
            all(total.m2 == vec2f(0.0)),
            all(total.m3 == vec2f(0.0)),
            all(total.m4 == vec2f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_one_lane_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec2f(last_lane_only_vec2f(ctx.index), ctx);
    return matches_last_lane_vec2f(total);
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_repeated_calls_and_uniform_result_vec2f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_moments_vec2f(lane_moments_vec2f(0u, lane), ctx);
    var inner = OnlineMoments_vec2f(0u, vec2f(0.0), vec2f(0.0), vec2f(0.0), vec2f(0.0));
    if first.count > 0u && all(first.m4 >= vec2f(0.0)) {
        inner = reduce_online_moments_vec2f(last_lane_only_vec2f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.m3) > vec2f(1e30)) {
        skipped = reduce_online_moments_vec2f(lane_moments_vec2f(0u, lane), ctx).count;
    }
    let again = reduce_online_moments_vec2f(lane_moments_vec2f(0u, lane), ctx);
    let expected = expected_vec2f(0u);
    return vec4(
            all(matches_vec2f(first, expected)),
            all(matches_last_lane_vec2f(inner)),
            skipped == 7u,
            all(matches_vec2f(again, expected)),
        );
}

// Returns the base for `pattern`. Component `k` of a large base is
// `(-1)^k * 12582915 * 2^e`, with `e` `17` for pattern `2` and `36` for `3`.
fn base_vec3f(pattern: u32) -> vec3f {
    switch pattern {
        case 2u {
            return vec3f(12582915.0 * 131072.0, -12582915.0 * 131072.0, 12582915.0 * 131072.0);
        }
        case 3u {
            return vec3f(
                    12582915.0 * 68719476736.0,
                    -12582915.0 * 68719476736.0,
                    12582915.0 * 68719476736.0,
                );
        }
        default { return vec3f(0.0); }
    }
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for patterns `0` and `1`, and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `2`, so components differ and
// a swapped component changes the result.
fn center_vec3f(pattern: u32, lane: u32) -> vec3f {
    switch pattern {
        case 0u, 1u {
            return vec3f(
                    f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
                    f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
                    f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
                );
        }
        case 2u {
            return vec3f(
                    (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
                );
        }
        default { return vec3f(0.0); }
    }
}

// Returns `lane`'s slope for `pattern`.
fn slope_vec3f(pattern: u32, lane: u32) -> vec3f {
    switch pattern {
        case 0u { return vec3f(2.0, 3.0, 4.0); }
        case 1u {
            return vec3f(0.5, 1.0, 1.5) * vec3f(
                    select(-1.0, 1.0, (lane + 0u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 1u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 2u) % 2u == 0u),
                );
        }
        case 2u { return vec3f(131072.0, -131072.0, 131072.0); }
        default { return vec3f(0.0); }
    }
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec3f(pattern: u32, lane: u32, j: u32) -> vec3f {
    return center_vec3f(pattern, lane) + slope_vec3f(pattern, lane) * offset(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_moments_vec3f(pattern: u32, lane: u32) -> OnlineMoments_vec3f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineMoments_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(GARBAGE_MOMENT),
                vec3f(-GARBAGE_MOMENT),
                vec3f(GARBAGE_MOMENT),
            );
    }
    let slope = slope_vec3f(pattern, lane);
    let slope2 = slope * slope;
    let mean = base_vec3f(pattern) + center_vec3f(pattern, lane);
    return OnlineMoments_vec3f(
            count,
            mean,
            slope2 * OFFSET_M2[count],
            slope2 * slope * OFFSET_M3[count],
            slope2 * slope2 * OFFSET_M4[count],
        );
}

// The expected statistics for a pattern, and the sum of the magnitudes of the terms
// added into `m3`. The terms of `m2` and `m4` are never negative.
struct Expected_vec3f {
    moments: OnlineMoments_vec3f,
    m3_magnitude: vec3f,
}

// Returns the count, mean and central sums of every lane's samples for `pattern`,
// by two passes over them.
fn expected_vec3f(pattern: u32) -> Expected_vec3f {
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
    var m3 = vec3f(0.0);
    var m4 = vec3f(0.0);
    var m3_magnitude = vec3f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let e = sample_vec3f(pattern, lane, j) - mean;
            let e2 = e * e;
            m2 += e2;
            m3 += e2 * e;
            m4 += e2 * e2;
            m3_magnitude += abs(e2 * e);
        }
    }
    let total = OnlineMoments_vec3f(count, base_vec3f(pattern) + mean, m2, m3, m4);
    return Expected_vec3f(total, m3_magnitude);
}

// Compares the count exactly, the mean within 2^-16 relative with the same
// absolute floor, and each central sum within 2^-10 of its terms' magnitudes.
fn matches_vec3f(actual: OnlineMoments_vec3f, expected: Expected_vec3f) -> vec4<bool> {
    let want = expected.moments;
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec3f(actual.mean, want.mean, 0.0000153, 0.0000153),
            all(abs(actual.m2 - want.m2) <= want.m2 * 0.000977),
            all(abs(actual.m3 - want.m3) <= expected.m3_magnitude * 0.000977),
            all(abs(actual.m4 - want.m4) <= want.m4 * 0.000977),
        );
}

// The accumulator of the only lane with samples in the one-lane tests.
fn last_lane_moments_vec3f() -> OnlineMoments_vec3f {
    return OnlineMoments_vec3f(
            5u,
            vec3f(1.5, -2.25, 3.75),
            vec3f(10.0, 20.5, 30.25),
            vec3f(-3.5, 7.25, 0.5),
            vec3f(40.0, 90.5, 150.25),
        );
}

// Only the last lane holds samples, with fixed sums.
fn last_lane_only_vec3f(lane: u32) -> OnlineMoments_vec3f {
    if lane + 1u == WORKGROUP_SIZE {
        return last_lane_moments_vec3f();
    }
    return OnlineMoments_vec3f(
            0u,
            vec3f(GARBAGE_MEAN),
            vec3f(GARBAGE_MOMENT),
            vec3f(-GARBAGE_MOMENT),
            vec3f(GARBAGE_MOMENT),
        );
}

// Compares with the last lane's accumulator, each field within 2^-16 relative.
fn matches_last_lane_vec3f(actual: OnlineMoments_vec3f) -> vec4<bool> {
    // A function call avoids the Naga defect documented in `process_overrides`
    // issue gfx-rs/wgpu#7793; see docs/known_issues.md.
    let want = last_lane_moments_vec3f();
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec3f(actual.mean, want.mean, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.m2, want.m2, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.m3, want.m3, 0.0000153, 0.0000153),
            approx_eq_vec3f(actual.m4, want.m4, 0.0000153, 0.0000153),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_skewed_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec3f(lane_moments_vec3f(0u, ctx.index), ctx);
    return matches_vec3f(total, expected_vec3f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_cancelling_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec3f(lane_moments_vec3f(1u, ctx.index), ctx);
    return matches_vec3f(total, expected_vec3f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_small_spread_large_base_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec3f(lane_moments_vec3f(2u, ctx.index), ctx);
    return matches_vec3f(total, expected_vec3f(2u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_large_base_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes with different counts all hold samples equal to the base, so the
    // true sums are zero. WGSL division may be off by 2.5 ULP, so the reduction
    // can leave each lane a small spurious difference `d` from the mean.
    //
    // The bound allows |d| <= 2^18: three ULP of a mean error up to 2^40, far
    // more than the summation's rounding can reach. The sums then stay within
    // `count * 2^36`, `count * 2^54` and `count * 2^72`. A mean one spacing off,
    // with |d| = 2^36, adds at least `count * 2^72` to `m2` and overflows `m4`,
    // so it fails. An infinite or NaN sum fails every comparison.
    let total = reduce_online_moments_vec3f(lane_moments_vec3f(3u, ctx.index), ctx);
    let expected = expected_vec3f(3u).moments;
    let n = f32(expected.count);
    return vec4(
            (total.count == expected.count)
            & approx_eq_vec3f(total.mean, expected.mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec3f(n * 68719476736.0)),
            all(abs(total.m3) <= vec3f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec3f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_rounded_count_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true sums are zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bounds match the test with no spread above. On an Apple M1 Max the
    // rounded mean lands a spacing or more off at every size above 1, so measuring
    // the lanes from it without correcting it first puts `m2` above its bound and
    // overflows `m4`, and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec3f(12582913.0, 12582915.0, 12582917.0) * 68719476736.0;
    let total = reduce_online_moments_vec3f(
            OnlineMoments_vec3f(count, mean, vec3f(0.0), vec3f(0.0), vec3f(0.0)),
            ctx,
        );
    let count_total = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    let n = f32(count_total);
    return vec4(
            (total.count == count_total) & approx_eq_vec3f(total.mean, mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec3f(n * 68719476736.0)),
            all(abs(total.m3) <= vec3f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec3f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_all_empty_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_moments_vec3f(
            OnlineMoments_vec3f(
                0u,
                vec3f(GARBAGE_MEAN),
                vec3f(GARBAGE_MOMENT),
                vec3f(-GARBAGE_MOMENT),
                vec3f(GARBAGE_MOMENT),
            ),
            ctx,
        );
    return vec4(
            (total.count == 0u) & all(total.mean == vec3f(0.0)),
            all(total.m2 == vec3f(0.0)),
            all(total.m3 == vec3f(0.0)),
            all(total.m4 == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_one_lane_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec3f(last_lane_only_vec3f(ctx.index), ctx);
    return matches_last_lane_vec3f(total);
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_repeated_calls_and_uniform_result_vec3f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_moments_vec3f(lane_moments_vec3f(0u, lane), ctx);
    var inner = OnlineMoments_vec3f(0u, vec3f(0.0), vec3f(0.0), vec3f(0.0), vec3f(0.0));
    if first.count > 0u && all(first.m4 >= vec3f(0.0)) {
        inner = reduce_online_moments_vec3f(last_lane_only_vec3f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.m3) > vec3f(1e30)) {
        skipped = reduce_online_moments_vec3f(lane_moments_vec3f(0u, lane), ctx).count;
    }
    let again = reduce_online_moments_vec3f(lane_moments_vec3f(0u, lane), ctx);
    let expected = expected_vec3f(0u);
    return vec4(
            all(matches_vec3f(first, expected)),
            all(matches_last_lane_vec3f(inner)),
            skipped == 7u,
            all(matches_vec3f(again, expected)),
        );
}

// Returns the base for `pattern`. Component `k` of a large base is
// `(-1)^k * 12582915 * 2^e`, with `e` `17` for pattern `2` and `36` for `3`.
fn base_vec4f(pattern: u32) -> vec4f {
    switch pattern {
        case 2u {
            return vec4f(
                    12582915.0 * 131072.0,
                    -12582915.0 * 131072.0,
                    12582915.0 * 131072.0,
                    -12582915.0 * 131072.0,
                );
        }
        case 3u {
            return vec4f(
                    12582915.0 * 68719476736.0,
                    -12582915.0 * 68719476736.0,
                    12582915.0 * 68719476736.0,
                    -12582915.0 * 68719476736.0,
                );
        }
        default { return vec4f(0.0); }
    }
}

// Returns `lane`'s center, measured from the base, for `pattern`. Component `k` is
// `((lane * (k + 3) + k) % 11) - 4 + 10 * k` for patterns `0` and `1`, and
// `((lane * (k + 3) + k) % 3 - 1) * 2^18` for pattern `2`, so components differ and
// a swapped component changes the result.
fn center_vec4f(pattern: u32, lane: u32) -> vec4f {
    switch pattern {
        case 0u, 1u {
            return vec4f(
                    f32((lane * 3u + 0u) % 11u) - 4.0 + 0.0,
                    f32((lane * 4u + 1u) % 11u) - 4.0 + 10.0,
                    f32((lane * 5u + 2u) % 11u) - 4.0 + 20.0,
                    f32((lane * 6u + 3u) % 11u) - 4.0 + 30.0,
                );
        }
        case 2u {
            return vec4f(
                    (f32((lane * 3u + 0u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 4u + 1u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 5u + 2u) % 3u) - 1.0) * 262144.0,
                    (f32((lane * 6u + 3u) % 3u) - 1.0) * 262144.0,
                );
        }
        default { return vec4f(0.0); }
    }
}

// Returns `lane`'s slope for `pattern`.
fn slope_vec4f(pattern: u32, lane: u32) -> vec4f {
    switch pattern {
        case 0u { return vec4f(2.0, 3.0, 4.0, 5.0); }
        case 1u {
            return vec4f(0.5, 1.0, 1.5, 2.0) * vec4f(
                    select(-1.0, 1.0, (lane + 0u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 1u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 2u) % 2u == 0u),
                    select(-1.0, 1.0, (lane + 3u) % 2u == 0u),
                );
        }
        case 2u { return vec4f(131072.0, -131072.0, 131072.0, -131072.0); }
        default { return vec4f(0.0); }
    }
}

// Returns sample `j` of `lane` for `pattern`, measured from the base.
fn sample_vec4f(pattern: u32, lane: u32, j: u32) -> vec4f {
    return center_vec4f(pattern, lane) + slope_vec4f(pattern, lane) * offset(j, lane_count(lane));
}

// Returns `lane`'s accumulator for `pattern`, built from closed forms, with garbage
// in the other fields of an empty one.
fn lane_moments_vec4f(pattern: u32, lane: u32) -> OnlineMoments_vec4f {
    let count = lane_count(lane);
    if count == 0u {
        return OnlineMoments_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(GARBAGE_MOMENT),
                vec4f(-GARBAGE_MOMENT),
                vec4f(GARBAGE_MOMENT),
            );
    }
    let slope = slope_vec4f(pattern, lane);
    let slope2 = slope * slope;
    let mean = base_vec4f(pattern) + center_vec4f(pattern, lane);
    return OnlineMoments_vec4f(
            count,
            mean,
            slope2 * OFFSET_M2[count],
            slope2 * slope * OFFSET_M3[count],
            slope2 * slope2 * OFFSET_M4[count],
        );
}

// The expected statistics for a pattern, and the sum of the magnitudes of the terms
// added into `m3`. The terms of `m2` and `m4` are never negative.
struct Expected_vec4f {
    moments: OnlineMoments_vec4f,
    m3_magnitude: vec4f,
}

// Returns the count, mean and central sums of every lane's samples for `pattern`,
// by two passes over them.
fn expected_vec4f(pattern: u32) -> Expected_vec4f {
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
    var m3 = vec4f(0.0);
    var m4 = vec4f(0.0);
    var m3_magnitude = vec4f(0.0);
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        for(var j = 0u; j < lane_count(lane); j++) {
            let e = sample_vec4f(pattern, lane, j) - mean;
            let e2 = e * e;
            m2 += e2;
            m3 += e2 * e;
            m4 += e2 * e2;
            m3_magnitude += abs(e2 * e);
        }
    }
    let total = OnlineMoments_vec4f(count, base_vec4f(pattern) + mean, m2, m3, m4);
    return Expected_vec4f(total, m3_magnitude);
}

// Compares the count exactly, the mean within 2^-16 relative with the same
// absolute floor, and each central sum within 2^-10 of its terms' magnitudes.
fn matches_vec4f(actual: OnlineMoments_vec4f, expected: Expected_vec4f) -> vec4<bool> {
    let want = expected.moments;
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec4f(actual.mean, want.mean, 0.0000153, 0.0000153),
            all(abs(actual.m2 - want.m2) <= want.m2 * 0.000977),
            all(abs(actual.m3 - want.m3) <= expected.m3_magnitude * 0.000977),
            all(abs(actual.m4 - want.m4) <= want.m4 * 0.000977),
        );
}

// The accumulator of the only lane with samples in the one-lane tests.
fn last_lane_moments_vec4f() -> OnlineMoments_vec4f {
    return OnlineMoments_vec4f(
            5u,
            vec4f(1.5, -2.25, 3.75, -4.5),
            vec4f(10.0, 20.5, 30.25, 40.75),
            vec4f(-3.5, 7.25, 0.5, -12.0),
            vec4f(40.0, 90.5, 150.25, 330.75),
        );
}

// Only the last lane holds samples, with fixed sums.
fn last_lane_only_vec4f(lane: u32) -> OnlineMoments_vec4f {
    if lane + 1u == WORKGROUP_SIZE {
        return last_lane_moments_vec4f();
    }
    return OnlineMoments_vec4f(
            0u,
            vec4f(GARBAGE_MEAN),
            vec4f(GARBAGE_MOMENT),
            vec4f(-GARBAGE_MOMENT),
            vec4f(GARBAGE_MOMENT),
        );
}

// Compares with the last lane's accumulator, each field within 2^-16 relative.
fn matches_last_lane_vec4f(actual: OnlineMoments_vec4f) -> vec4<bool> {
    // A function call avoids the Naga defect documented in `process_overrides`
    // issue gfx-rs/wgpu#7793; see docs/known_issues.md.
    let want = last_lane_moments_vec4f();
    return vec4(
            (actual.count == want.count)
            & approx_eq_vec4f(actual.mean, want.mean, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.m2, want.m2, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.m3, want.m3, 0.0000153, 0.0000153),
            approx_eq_vec4f(actual.m4, want.m4, 0.0000153, 0.0000153),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_skewed_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec4f(lane_moments_vec4f(0u, ctx.index), ctx);
    return matches_vec4f(total, expected_vec4f(0u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_cancelling_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec4f(lane_moments_vec4f(1u, ctx.index), ctx);
    return matches_vec4f(total, expected_vec4f(1u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_small_spread_large_base_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec4f(lane_moments_vec4f(2u, ctx.index), ctx);
    return matches_vec4f(total, expected_vec4f(2u));
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_large_base_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes with different counts all hold samples equal to the base, so the
    // true sums are zero. WGSL division may be off by 2.5 ULP, so the reduction
    // can leave each lane a small spurious difference `d` from the mean.
    //
    // The bound allows |d| <= 2^18: three ULP of a mean error up to 2^40, far
    // more than the summation's rounding can reach. The sums then stay within
    // `count * 2^36`, `count * 2^54` and `count * 2^72`. A mean one spacing off,
    // with |d| = 2^36, adds at least `count * 2^72` to `m2` and overflows `m4`,
    // so it fails. An infinite or NaN sum fails every comparison.
    let total = reduce_online_moments_vec4f(lane_moments_vec4f(3u, ctx.index), ctx);
    let expected = expected_vec4f(3u).moments;
    let n = f32(expected.count);
    return vec4(
            (total.count == expected.count)
            & approx_eq_vec4f(total.mean, expected.mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec4f(n * 68719476736.0)),
            all(abs(total.m3) <= vec4f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec4f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_no_spread_rounded_count_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Lanes 0 to 2 hold samples all equal to `mean`, about 1.5 * 2^59, whose
    // spacing between `f32` values is 2^36, so the true sums are zero. Lane 0's
    // count, 2^24 + 1, rounds when converted to `f32`, so the lanes' weights don't
    // add up to the rounded total count.
    //
    // The bounds match the test with no spread above. On an Apple M1 Max the
    // rounded mean lands a spacing or more off at every size above 1, so measuring
    // the lanes from it without correcting it first puts `m2` above its bound and
    // overflows `m4`, and fails. Size 1 is a control.
    let lane = ctx.index;
    let count = select(select(0u, 1u, lane < 3u), 16777217u, lane == 0u);
    let mean = vec4f(12582913.0, 12582915.0, 12582917.0, 12582919.0) * 68719476736.0;
    let total = reduce_online_moments_vec4f(
            OnlineMoments_vec4f(count, mean, vec4f(0.0), vec4f(0.0), vec4f(0.0)),
            ctx,
        );
    let count_total = 16777217u + min(WORKGROUP_SIZE - 1u, 2u);
    let n = f32(count_total);
    return vec4(
            (total.count == count_total) & approx_eq_vec4f(total.mean, mean, 0.0, 0.0000153),
            all(abs(total.m2) <= vec4f(n * 68719476736.0)),
            all(abs(total.m3) <= vec4f(n * 18014398509481984.0)),
            all(abs(total.m4) <= vec4f(n * 4722366482869645213696.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_all_empty_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes an empty accumulator with garbage fields.
    let total = reduce_online_moments_vec4f(
            OnlineMoments_vec4f(
                0u,
                vec4f(GARBAGE_MEAN),
                vec4f(GARBAGE_MOMENT),
                vec4f(-GARBAGE_MOMENT),
                vec4f(GARBAGE_MOMENT),
            ),
            ctx,
        );
    return vec4(
            (total.count == 0u) & all(total.mean == vec4f(0.0)),
            all(total.m2 == vec4f(0.0)),
            all(total.m3 == vec4f(0.0)),
            all(total.m4 == vec4f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_one_lane_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let total = reduce_online_moments_vec4f(last_lane_only_vec4f(ctx.index), ctx);
    return matches_last_lane_vec4f(total);
}

@expects(vec4<bool>(true))
fn test_reduce_online_moments_repeated_calls_and_uniform_result_vec4f(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // The result's fields control branches around more calls; only the first
    // branch's condition holds. The last call repeats the first.
    let lane = ctx.index;
    let first = reduce_online_moments_vec4f(lane_moments_vec4f(0u, lane), ctx);
    var inner = OnlineMoments_vec4f(0u, vec4f(0.0), vec4f(0.0), vec4f(0.0), vec4f(0.0));
    if first.count > 0u && all(first.m4 >= vec4f(0.0)) {
        inner = reduce_online_moments_vec4f(last_lane_only_vec4f(lane), ctx);
    }
    var skipped = 7u;
    if any(abs(first.m3) > vec4f(1e30)) {
        skipped = reduce_online_moments_vec4f(lane_moments_vec4f(0u, lane), ctx).count;
    }
    let again = reduce_online_moments_vec4f(lane_moments_vec4f(0u, lane), ctx);
    let expected = expected_vec4f(0u);
    return vec4(
            all(matches_vec4f(first, expected)),
            all(matches_last_lane_vec4f(inner)),
            skipped == 7u,
            all(matches_vec4f(again, expected)),
        );
}
