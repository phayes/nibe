// Generated from src/shaders/stats/workgroup.wesl.j2. Do not edit.
//! Combine one running-statistics accumulator per invocation (lane) into one
//! accumulator for the whole workgroup.
//!
//! Each lane summarizes its own samples with `nibe_gpu::stats::online` or
//! `nibe_gpu::stats::moments`, then every
//! lane calls a reduction here and receives the workgroup's combined
//! accumulator. This example finds the mean and population variance of the
//! samples in a buffer with one workgroup:
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::stats::online::{
//!     online_stats_init_f32,
//!     online_stats_push_f32,
//!     online_stats_population_variance_f32,
//! };
//! import nibe_gpu::stats::workgroup::reduce_online_stats_f32;
//!
//! @group(0) @binding(0) var<storage, read> samples: array<f32>;
//! @group(0) @binding(1) var<storage, read_write> summary: vec2f;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     // Each lane pushes every `WORKGROUP_SIZE`-th sample, starting at its own index.
//!     var stats = online_stats_init_f32();
//!     for (var i = ctx.index; i < arrayLength(&samples); i += WORKGROUP_SIZE) {
//!         stats = online_stats_push_f32(stats, samples[i]);
//!     }
//!     // Every lane must call, including lanes that pushed nothing.
//!     let total = reduce_online_stats_f32(stats, ctx);
//!     if ctx.index == 0u {
//!         summary = vec2f(total.mean, online_stats_population_variance_f32(total));
//!     }
//! }
//! ```
//!
//! Notes:
//!
//! - A lane with no samples passes an empty accumulator, with `count` zero.
//! - Every result is workgroup-uniform, so it can control a branch or loop that
//!   calls more collectives.
//! - [`reduce_online_stats_fast`] and [`reduce_online_covariance_fast`] are
//!   cheaper, but lose accuracy for data whose spread is small next to its distance
//!   from zero. Use them when the samples are centered near zero.
//! - For a plain sum or mean of one value per lane,
//!   [`reduce_sum`](nibe_gpu::collectives::reduce::reduce_sum) in
//!   `nibe_gpu::collectives::reduce` is cheaper.

import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import nibe_gpu::collectives::reduce::reduce_sum_f32;
import nibe_gpu::stats::online::{OnlineCovariance_f32, OnlineStats_f32};
import nibe_gpu::stats::moments::OnlineMoments_f32;

import nibe_gpu::collectives::reduce::reduce_sum_vec2f;
import nibe_gpu::stats::online::{OnlineCovariance_vec2f, OnlineStats_vec2f};
import nibe_gpu::stats::moments::OnlineMoments_vec2f;

import nibe_gpu::collectives::reduce::reduce_sum_vec3f;
import nibe_gpu::stats::online::{OnlineCovariance_vec3f, OnlineStats_vec3f};
import nibe_gpu::stats::moments::OnlineMoments_vec3f;

import nibe_gpu::collectives::reduce::reduce_sum_vec4f;
import nibe_gpu::stats::online::{OnlineCovariance_vec4f, OnlineStats_vec4f};
import nibe_gpu::stats::moments::OnlineMoments_vec4f;

// Returns a center close to the exact count-weighted mean of every lane's
// `lane_mean`. `rough_mean` is that mean after rounded sums and one rounded
// division, and can be several rounding steps off, more than the spread. The
// lanes' differences from it are small and nearly exact, so their weighted mean
// corrects it.
//
// The reductions use two stages, and both are needed:
// - Measure each lane from this center with one subtraction. Don't fold the
//   correction into each lane as `(lane_mean - rough_mean) - correction`:
//   Metal's fast math may regroup it and round the correction away, and the
//   tests can still pass. A helper call or `let` doesn't stop regrouping.
// - After the sums, shift by the remaining offset, since the center itself is
//   rounded. Don't skip the center to save a reduction: in moments, one rounding
//   step of offset raised to the fourth power overflows for equal samples below
//   2^60.
//
// All lanes must call. Empty lanes pass a zero `weight` and a finite `lane_mean`.
// The result is workgroup-uniform when `divisor` is. Borrows ordinary scratch words.
fn mean_center_f32(
    lane_mean: f32,
    weight: f32,
    rough_mean: f32,
    divisor: f32,
    ctx: WorkgroupContext,
) -> f32 {
    let center = rough_mean + reduce_sum_f32(weight * (lane_mean - rough_mean), ctx) / divisor;
    // Every finite center is in this range, so `clamp` leaves it unchanged. It
    // stops DXC from moving the callers' subtraction inside the sum above.
    const largest = 3.4028234663852886e38;
    return clamp(center, f32(-largest), f32(largest));
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_f32(
    stats: OnlineStats_f32,
    ctx: WorkgroupContext,
) -> OnlineStats_f32 {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(0.0, stats.mean, has_samples);
    let lane_m2 = select(0.0, stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_f32(weight * lane_mean, ctx) / divisor;

    // Measure every lane from a center close to the mean; see `mean_center`. An
    // empty lane gets a zero offset, so it adds zero.
    let center = mean_center_f32(lane_mean, weight, rough_mean, divisor, ctx);
    let offset = select(0.0, lane_mean - center, has_samples);
    let offset_sum = reduce_sum_f32(weight * offset, ctx);
    let spread = reduce_sum_f32(lane_m2 + weight * offset * offset, ctx);

    // Move the mean and the spread from `center` to the mean, from the sums.
    // Rounding can leave a spread a little below zero, so clamp it.
    let residual = offset_sum / divisor;
    let m2 = max(spread - offset_sum * residual, 0.0);
    return OnlineStats_f32(count, center + residual, m2);
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane,
/// faster but less accurately than [`reduce_online_stats`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_stats` closely while the mean divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats_fast
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_fast_f32(
    stats: OnlineStats_f32,
    ctx: WorkgroupContext,
) -> OnlineStats_f32 {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(0.0, stats.mean, has_samples);
    let lane_m2 = select(0.0, stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_f32(weight * lane_mean, ctx) / divisor;

    let delta = select(0.0, lane_mean - rough_mean, has_samples);

    // Each lane adds its own `m2` and the spread of its mean around the combined mean.
    let m2 = reduce_sum_f32(lane_m2 + weight * delta * delta, ctx);
    return OnlineStats_f32(count, rough_mean, m2);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_f32(
    cov: OnlineCovariance_f32,
    ctx: WorkgroupContext,
) -> OnlineCovariance_f32 {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(0.0, cov.mean_x, has_samples);
    let lane_mean_y = select(0.0, cov.mean_y, has_samples);
    let lane_comoment = select(0.0, cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_f32(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_f32(weight * lane_mean_y, ctx) / divisor;

    // Measure every lane from centers close to the means; see `mean_center`. An
    // empty lane gets zero offsets, so it adds zero.
    let center_x = mean_center_f32(lane_mean_x, weight, rough_mean_x, divisor, ctx);
    let center_y = mean_center_f32(lane_mean_y, weight, rough_mean_y, divisor, ctx);
    let offset_x = select(0.0, lane_mean_x - center_x, has_samples);
    let offset_y = select(0.0, lane_mean_y - center_y, has_samples);
    let offset_sum_x = reduce_sum_f32(weight * offset_x, ctx);
    let offset_sum_y = reduce_sum_f32(weight * offset_y, ctx);
    let co_spread = reduce_sum_f32(lane_comoment + weight * offset_x * offset_y, ctx);

    // Move the means and the co-spread from the centers to the means, from the sums.
    let residual_x = offset_sum_x / divisor;
    let residual_y = offset_sum_y / divisor;
    let comoment = co_spread - offset_sum_x * residual_y;
    return OnlineCovariance_f32(count, center_x + residual_x, center_y + residual_y, comoment);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane,
/// faster but less accurately than [`reduce_online_covariance`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_covariance` closely while the means divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance_fast
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_fast_f32(
    cov: OnlineCovariance_f32,
    ctx: WorkgroupContext,
) -> OnlineCovariance_f32 {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(0.0, cov.mean_x, has_samples);
    let lane_mean_y = select(0.0, cov.mean_y, has_samples);
    let lane_comoment = select(0.0, cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_f32(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_f32(weight * lane_mean_y, ctx) / divisor;

    let delta_x = select(0.0, lane_mean_x - rough_mean_x, has_samples);
    let delta_y = select(0.0, lane_mean_y - rough_mean_y, has_samples);

    // Each lane adds its own `comoment` and the co-spread of its means around the
    // combined means.
    let comoment = reduce_sum_f32(lane_comoment + weight * delta_x * delta_y, ctx);
    return OnlineCovariance_f32(count, rough_mean_x, rough_mean_y, comoment);
}

/// Returns one accumulator holding the samples of every lane's `moments`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `moments`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Every sample, across all lanes, within `2^20` of the mean of all samples. This keeps
///   every intermediate sum finite for any `count`, as for
///   [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge).
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_moments
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_moments_f32(
    moments: OnlineMoments_f32,
    ctx: WorkgroupContext,
) -> OnlineMoments_f32 {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = moments.count != 0u;
    let lane_mean = select(0.0, moments.mean, has_samples);
    let lane_m2 = select(0.0, moments.m2, has_samples);
    let lane_m3 = select(0.0, moments.m3, has_samples);
    let lane_m4 = select(0.0, moments.m4, has_samples);
    let weight = f32(moments.count);

    // The combined mean is the count-weighted mean of the lane means. Lanes are
    // measured from a center close to it, since an offset of even one rounding
    // step can overflow `d^4` below; see `mean_center`. The divisor is clamped so
    // an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(moments.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_f32(weight * lane_mean, ctx) / divisor;
    let center = mean_center_f32(lane_mean, weight, rough_mean, divisor, ctx);

    // Shift each lane's central sums from its own mean to `center`, by
    // `d = lane_mean - center`, using the binomial expansion of `(x - lane_mean + d)^p`.
    // An empty lane adds zero, since all its sums, its weight and its `d` are zero.
    let d = select(0.0, lane_mean - center, has_samples);
    let d2 = d * d;
    let s1 = reduce_sum_f32(weight * d, ctx);
    let s2 = reduce_sum_f32(lane_m2 + weight * d2, ctx);
    let s3 = reduce_sum_f32(lane_m3 + d * (3.0 * lane_m2 + weight * d2), ctx);
    let s4 = reduce_sum_f32(lane_m4 + d * (4.0 * lane_m3 + d * (6.0 * lane_m2 + weight * d2)), ctx);

    // Shift the sums from `center` to the mean, `center + r`, the same way. In
    // exact arithmetic `s1` is `divisor * r`, so the expansion's last two terms
    // combine. Rounding can leave an even sum a little below zero, so clamp those.
    let r = s1 / divisor;
    let m2 = max(s2 - r * s1, 0.0);
    let m3 = s3 - r * (3.0 * s2 - 2.0 * r * s1);
    let m4 = max(s4 - r * (4.0 * s3 - r * (6.0 * s2 - 3.0 * r * s1)), 0.0);
    return OnlineMoments_f32(count, center + r, m2, m3, m4);
}

// Returns a center close to the exact count-weighted mean of every lane's
// `lane_mean`. `rough_mean` is that mean after rounded sums and one rounded
// division, and can be several rounding steps off, more than the spread. The
// lanes' differences from it are small and nearly exact, so their weighted mean
// corrects it.
//
// The reductions use two stages, and both are needed:
// - Measure each lane from this center with one subtraction. Don't fold the
//   correction into each lane as `(lane_mean - rough_mean) - correction`:
//   Metal's fast math may regroup it and round the correction away, and the
//   tests can still pass. A helper call or `let` doesn't stop regrouping.
// - After the sums, shift by the remaining offset, since the center itself is
//   rounded. Don't skip the center to save a reduction: in moments, one rounding
//   step of offset raised to the fourth power overflows for equal samples below
//   2^60.
//
// All lanes must call. Empty lanes pass a zero `weight` and a finite `lane_mean`.
// The result is workgroup-uniform when `divisor` is. Borrows ordinary scratch words.
fn mean_center_vec2f(
    lane_mean: vec2f,
    weight: f32,
    rough_mean: vec2f,
    divisor: f32,
    ctx: WorkgroupContext,
) -> vec2f {
    let center = rough_mean + reduce_sum_vec2f(weight * (lane_mean - rough_mean), ctx) / divisor;
    // Every finite center is in this range, so `clamp` leaves it unchanged. It
    // stops DXC from moving the callers' subtraction inside the sum above.
    const largest = 3.4028234663852886e38;
    return clamp(center, vec2f(-largest), vec2f(largest));
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_vec2f(
    stats: OnlineStats_vec2f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec2f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec2f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec2f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec2f(weight * lane_mean, ctx) / divisor;

    // Measure every lane from a center close to the mean; see `mean_center`. An
    // empty lane gets a zero offset, so it adds zero.
    let center = mean_center_vec2f(lane_mean, weight, rough_mean, divisor, ctx);
    let offset = select(vec2f(0.0), lane_mean - center, has_samples);
    let offset_sum = reduce_sum_vec2f(weight * offset, ctx);
    let spread = reduce_sum_vec2f(lane_m2 + weight * offset * offset, ctx);

    // Move the mean and the spread from `center` to the mean, from the sums.
    // Rounding can leave a spread a little below zero, so clamp it.
    let residual = offset_sum / divisor;
    let m2 = max(spread - offset_sum * residual, vec2f(0.0));
    return OnlineStats_vec2f(count, center + residual, m2);
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane,
/// faster but less accurately than [`reduce_online_stats`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_stats` closely while the mean divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats_fast
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_fast_vec2f(
    stats: OnlineStats_vec2f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec2f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec2f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec2f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec2f(weight * lane_mean, ctx) / divisor;

    let delta = select(vec2f(0.0), lane_mean - rough_mean, has_samples);

    // Each lane adds its own `m2` and the spread of its mean around the combined mean.
    let m2 = reduce_sum_vec2f(lane_m2 + weight * delta * delta, ctx);
    return OnlineStats_vec2f(count, rough_mean, m2);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_vec2f(
    cov: OnlineCovariance_vec2f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec2f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec2f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec2f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec2f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec2f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec2f(weight * lane_mean_y, ctx) / divisor;

    // Measure every lane from centers close to the means; see `mean_center`. An
    // empty lane gets zero offsets, so it adds zero.
    let center_x = mean_center_vec2f(lane_mean_x, weight, rough_mean_x, divisor, ctx);
    let center_y = mean_center_vec2f(lane_mean_y, weight, rough_mean_y, divisor, ctx);
    let offset_x = select(vec2f(0.0), lane_mean_x - center_x, has_samples);
    let offset_y = select(vec2f(0.0), lane_mean_y - center_y, has_samples);
    let offset_sum_x = reduce_sum_vec2f(weight * offset_x, ctx);
    let offset_sum_y = reduce_sum_vec2f(weight * offset_y, ctx);
    let co_spread = reduce_sum_vec2f(lane_comoment + weight * offset_x * offset_y, ctx);

    // Move the means and the co-spread from the centers to the means, from the sums.
    let residual_x = offset_sum_x / divisor;
    let residual_y = offset_sum_y / divisor;
    let comoment = co_spread - offset_sum_x * residual_y;
    return OnlineCovariance_vec2f(count, center_x + residual_x, center_y + residual_y, comoment);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane,
/// faster but less accurately than [`reduce_online_covariance`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_covariance` closely while the means divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance_fast
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_fast_vec2f(
    cov: OnlineCovariance_vec2f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec2f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec2f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec2f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec2f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec2f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec2f(weight * lane_mean_y, ctx) / divisor;

    let delta_x = select(vec2f(0.0), lane_mean_x - rough_mean_x, has_samples);
    let delta_y = select(vec2f(0.0), lane_mean_y - rough_mean_y, has_samples);

    // Each lane adds its own `comoment` and the co-spread of its means around the
    // combined means.
    let comoment = reduce_sum_vec2f(lane_comoment + weight * delta_x * delta_y, ctx);
    return OnlineCovariance_vec2f(count, rough_mean_x, rough_mean_y, comoment);
}

/// Returns one accumulator holding the samples of every lane's `moments`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `moments`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Every sample, across all lanes, within `2^20` of the mean of all samples. This keeps
///   every intermediate sum finite for any `count`, as for
///   [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge).
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_moments
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_moments_vec2f(
    moments: OnlineMoments_vec2f,
    ctx: WorkgroupContext,
) -> OnlineMoments_vec2f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = moments.count != 0u;
    let lane_mean = select(vec2f(0.0), moments.mean, has_samples);
    let lane_m2 = select(vec2f(0.0), moments.m2, has_samples);
    let lane_m3 = select(vec2f(0.0), moments.m3, has_samples);
    let lane_m4 = select(vec2f(0.0), moments.m4, has_samples);
    let weight = f32(moments.count);

    // The combined mean is the count-weighted mean of the lane means. Lanes are
    // measured from a center close to it, since an offset of even one rounding
    // step can overflow `d^4` below; see `mean_center`. The divisor is clamped so
    // an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(moments.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec2f(weight * lane_mean, ctx) / divisor;
    let center = mean_center_vec2f(lane_mean, weight, rough_mean, divisor, ctx);

    // Shift each lane's central sums from its own mean to `center`, by
    // `d = lane_mean - center`, using the binomial expansion of `(x - lane_mean + d)^p`.
    // An empty lane adds zero, since all its sums, its weight and its `d` are zero.
    let d = select(vec2f(0.0), lane_mean - center, has_samples);
    let d2 = d * d;
    let s1 = reduce_sum_vec2f(weight * d, ctx);
    let s2 = reduce_sum_vec2f(lane_m2 + weight * d2, ctx);
    let s3 = reduce_sum_vec2f(lane_m3 + d * (3.0 * lane_m2 + weight * d2), ctx);
    let s4 = reduce_sum_vec2f(
            lane_m4 + d * (4.0 * lane_m3 + d * (6.0 * lane_m2 + weight * d2)),
            ctx,
        );

    // Shift the sums from `center` to the mean, `center + r`, the same way. In
    // exact arithmetic `s1` is `divisor * r`, so the expansion's last two terms
    // combine. Rounding can leave an even sum a little below zero, so clamp those.
    let r = s1 / divisor;
    let m2 = max(s2 - r * s1, vec2f(0.0));
    let m3 = s3 - r * (3.0 * s2 - 2.0 * r * s1);
    let m4 = max(s4 - r * (4.0 * s3 - r * (6.0 * s2 - 3.0 * r * s1)), vec2f(0.0));
    return OnlineMoments_vec2f(count, center + r, m2, m3, m4);
}

// Returns a center close to the exact count-weighted mean of every lane's
// `lane_mean`. `rough_mean` is that mean after rounded sums and one rounded
// division, and can be several rounding steps off, more than the spread. The
// lanes' differences from it are small and nearly exact, so their weighted mean
// corrects it.
//
// The reductions use two stages, and both are needed:
// - Measure each lane from this center with one subtraction. Don't fold the
//   correction into each lane as `(lane_mean - rough_mean) - correction`:
//   Metal's fast math may regroup it and round the correction away, and the
//   tests can still pass. A helper call or `let` doesn't stop regrouping.
// - After the sums, shift by the remaining offset, since the center itself is
//   rounded. Don't skip the center to save a reduction: in moments, one rounding
//   step of offset raised to the fourth power overflows for equal samples below
//   2^60.
//
// All lanes must call. Empty lanes pass a zero `weight` and a finite `lane_mean`.
// The result is workgroup-uniform when `divisor` is. Borrows ordinary scratch words.
fn mean_center_vec3f(
    lane_mean: vec3f,
    weight: f32,
    rough_mean: vec3f,
    divisor: f32,
    ctx: WorkgroupContext,
) -> vec3f {
    let center = rough_mean + reduce_sum_vec3f(weight * (lane_mean - rough_mean), ctx) / divisor;
    // Every finite center is in this range, so `clamp` leaves it unchanged. It
    // stops DXC from moving the callers' subtraction inside the sum above.
    const largest = 3.4028234663852886e38;
    return clamp(center, vec3f(-largest), vec3f(largest));
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_vec3f(
    stats: OnlineStats_vec3f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec3f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec3f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec3f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec3f(weight * lane_mean, ctx) / divisor;

    // Measure every lane from a center close to the mean; see `mean_center`. An
    // empty lane gets a zero offset, so it adds zero.
    let center = mean_center_vec3f(lane_mean, weight, rough_mean, divisor, ctx);
    let offset = select(vec3f(0.0), lane_mean - center, has_samples);
    let offset_sum = reduce_sum_vec3f(weight * offset, ctx);
    let spread = reduce_sum_vec3f(lane_m2 + weight * offset * offset, ctx);

    // Move the mean and the spread from `center` to the mean, from the sums.
    // Rounding can leave a spread a little below zero, so clamp it.
    let residual = offset_sum / divisor;
    let m2 = max(spread - offset_sum * residual, vec3f(0.0));
    return OnlineStats_vec3f(count, center + residual, m2);
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane,
/// faster but less accurately than [`reduce_online_stats`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_stats` closely while the mean divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats_fast
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_fast_vec3f(
    stats: OnlineStats_vec3f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec3f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec3f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec3f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec3f(weight * lane_mean, ctx) / divisor;

    let delta = select(vec3f(0.0), lane_mean - rough_mean, has_samples);

    // Each lane adds its own `m2` and the spread of its mean around the combined mean.
    let m2 = reduce_sum_vec3f(lane_m2 + weight * delta * delta, ctx);
    return OnlineStats_vec3f(count, rough_mean, m2);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_vec3f(
    cov: OnlineCovariance_vec3f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec3f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec3f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec3f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec3f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec3f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec3f(weight * lane_mean_y, ctx) / divisor;

    // Measure every lane from centers close to the means; see `mean_center`. An
    // empty lane gets zero offsets, so it adds zero.
    let center_x = mean_center_vec3f(lane_mean_x, weight, rough_mean_x, divisor, ctx);
    let center_y = mean_center_vec3f(lane_mean_y, weight, rough_mean_y, divisor, ctx);
    let offset_x = select(vec3f(0.0), lane_mean_x - center_x, has_samples);
    let offset_y = select(vec3f(0.0), lane_mean_y - center_y, has_samples);
    let offset_sum_x = reduce_sum_vec3f(weight * offset_x, ctx);
    let offset_sum_y = reduce_sum_vec3f(weight * offset_y, ctx);
    let co_spread = reduce_sum_vec3f(lane_comoment + weight * offset_x * offset_y, ctx);

    // Move the means and the co-spread from the centers to the means, from the sums.
    let residual_x = offset_sum_x / divisor;
    let residual_y = offset_sum_y / divisor;
    let comoment = co_spread - offset_sum_x * residual_y;
    return OnlineCovariance_vec3f(count, center_x + residual_x, center_y + residual_y, comoment);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane,
/// faster but less accurately than [`reduce_online_covariance`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_covariance` closely while the means divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance_fast
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_fast_vec3f(
    cov: OnlineCovariance_vec3f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec3f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec3f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec3f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec3f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec3f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec3f(weight * lane_mean_y, ctx) / divisor;

    let delta_x = select(vec3f(0.0), lane_mean_x - rough_mean_x, has_samples);
    let delta_y = select(vec3f(0.0), lane_mean_y - rough_mean_y, has_samples);

    // Each lane adds its own `comoment` and the co-spread of its means around the
    // combined means.
    let comoment = reduce_sum_vec3f(lane_comoment + weight * delta_x * delta_y, ctx);
    return OnlineCovariance_vec3f(count, rough_mean_x, rough_mean_y, comoment);
}

/// Returns one accumulator holding the samples of every lane's `moments`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `moments`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Every sample, across all lanes, within `2^20` of the mean of all samples. This keeps
///   every intermediate sum finite for any `count`, as for
///   [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge).
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_moments
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_moments_vec3f(
    moments: OnlineMoments_vec3f,
    ctx: WorkgroupContext,
) -> OnlineMoments_vec3f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = moments.count != 0u;
    let lane_mean = select(vec3f(0.0), moments.mean, has_samples);
    let lane_m2 = select(vec3f(0.0), moments.m2, has_samples);
    let lane_m3 = select(vec3f(0.0), moments.m3, has_samples);
    let lane_m4 = select(vec3f(0.0), moments.m4, has_samples);
    let weight = f32(moments.count);

    // The combined mean is the count-weighted mean of the lane means. Lanes are
    // measured from a center close to it, since an offset of even one rounding
    // step can overflow `d^4` below; see `mean_center`. The divisor is clamped so
    // an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(moments.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec3f(weight * lane_mean, ctx) / divisor;
    let center = mean_center_vec3f(lane_mean, weight, rough_mean, divisor, ctx);

    // Shift each lane's central sums from its own mean to `center`, by
    // `d = lane_mean - center`, using the binomial expansion of `(x - lane_mean + d)^p`.
    // An empty lane adds zero, since all its sums, its weight and its `d` are zero.
    let d = select(vec3f(0.0), lane_mean - center, has_samples);
    let d2 = d * d;
    let s1 = reduce_sum_vec3f(weight * d, ctx);
    let s2 = reduce_sum_vec3f(lane_m2 + weight * d2, ctx);
    let s3 = reduce_sum_vec3f(lane_m3 + d * (3.0 * lane_m2 + weight * d2), ctx);
    let s4 = reduce_sum_vec3f(
            lane_m4 + d * (4.0 * lane_m3 + d * (6.0 * lane_m2 + weight * d2)),
            ctx,
        );

    // Shift the sums from `center` to the mean, `center + r`, the same way. In
    // exact arithmetic `s1` is `divisor * r`, so the expansion's last two terms
    // combine. Rounding can leave an even sum a little below zero, so clamp those.
    let r = s1 / divisor;
    let m2 = max(s2 - r * s1, vec3f(0.0));
    let m3 = s3 - r * (3.0 * s2 - 2.0 * r * s1);
    let m4 = max(s4 - r * (4.0 * s3 - r * (6.0 * s2 - 3.0 * r * s1)), vec3f(0.0));
    return OnlineMoments_vec3f(count, center + r, m2, m3, m4);
}

// Returns a center close to the exact count-weighted mean of every lane's
// `lane_mean`. `rough_mean` is that mean after rounded sums and one rounded
// division, and can be several rounding steps off, more than the spread. The
// lanes' differences from it are small and nearly exact, so their weighted mean
// corrects it.
//
// The reductions use two stages, and both are needed:
// - Measure each lane from this center with one subtraction. Don't fold the
//   correction into each lane as `(lane_mean - rough_mean) - correction`:
//   Metal's fast math may regroup it and round the correction away, and the
//   tests can still pass. A helper call or `let` doesn't stop regrouping.
// - After the sums, shift by the remaining offset, since the center itself is
//   rounded. Don't skip the center to save a reduction: in moments, one rounding
//   step of offset raised to the fourth power overflows for equal samples below
//   2^60.
//
// All lanes must call. Empty lanes pass a zero `weight` and a finite `lane_mean`.
// The result is workgroup-uniform when `divisor` is. Borrows ordinary scratch words.
fn mean_center_vec4f(
    lane_mean: vec4f,
    weight: f32,
    rough_mean: vec4f,
    divisor: f32,
    ctx: WorkgroupContext,
) -> vec4f {
    let center = rough_mean + reduce_sum_vec4f(weight * (lane_mean - rough_mean), ctx) / divisor;
    // Every finite center is in this range, so `clamp` leaves it unchanged. It
    // stops DXC from moving the callers' subtraction inside the sum above.
    const largest = 3.4028234663852886e38;
    return clamp(center, vec4f(-largest), vec4f(largest));
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_vec4f(
    stats: OnlineStats_vec4f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec4f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec4f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec4f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec4f(weight * lane_mean, ctx) / divisor;

    // Measure every lane from a center close to the mean; see `mean_center`. An
    // empty lane gets a zero offset, so it adds zero.
    let center = mean_center_vec4f(lane_mean, weight, rough_mean, divisor, ctx);
    let offset = select(vec4f(0.0), lane_mean - center, has_samples);
    let offset_sum = reduce_sum_vec4f(weight * offset, ctx);
    let spread = reduce_sum_vec4f(lane_m2 + weight * offset * offset, ctx);

    // Move the mean and the spread from `center` to the mean, from the sums.
    // Rounding can leave a spread a little below zero, so clamp it.
    let residual = offset_sum / divisor;
    let m2 = max(spread - offset_sum * residual, vec4f(0.0));
    return OnlineStats_vec4f(count, center + residual, m2);
}

/// Returns one accumulator holding the samples of every lane's `stats`, to every lane,
/// faster but less accurately than [`reduce_online_stats`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_stats` closely while the mean divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `stats`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `m2 + count * (mean - result.mean)^2`, and the sum of any subset
///   of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_stats_merge`](nibe_gpu::stats::online::online_stats_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_stats_fast
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_stats_fast_vec4f(
    stats: OnlineStats_vec4f,
    ctx: WorkgroupContext,
) -> OnlineStats_vec4f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = stats.count != 0u;
    let lane_mean = select(vec4f(0.0), stats.mean, has_samples);
    let lane_m2 = select(vec4f(0.0), stats.m2, has_samples);
    let weight = f32(stats.count);

    // The combined mean is the count-weighted mean of the lane means. The divisor
    // is clamped so an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(stats.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec4f(weight * lane_mean, ctx) / divisor;

    let delta = select(vec4f(0.0), lane_mean - rough_mean, has_samples);

    // Each lane adds its own `m2` and the spread of its mean around the combined mean.
    let m2 = reduce_sum_vec4f(lane_m2 + weight * delta * delta, ctx);
    return OnlineStats_vec4f(count, rough_mean, m2);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_vec4f(
    cov: OnlineCovariance_vec4f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec4f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec4f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec4f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec4f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec4f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec4f(weight * lane_mean_y, ctx) / divisor;

    // Measure every lane from centers close to the means; see `mean_center`. An
    // empty lane gets zero offsets, so it adds zero.
    let center_x = mean_center_vec4f(lane_mean_x, weight, rough_mean_x, divisor, ctx);
    let center_y = mean_center_vec4f(lane_mean_y, weight, rough_mean_y, divisor, ctx);
    let offset_x = select(vec4f(0.0), lane_mean_x - center_x, has_samples);
    let offset_y = select(vec4f(0.0), lane_mean_y - center_y, has_samples);
    let offset_sum_x = reduce_sum_vec4f(weight * offset_x, ctx);
    let offset_sum_y = reduce_sum_vec4f(weight * offset_y, ctx);
    let co_spread = reduce_sum_vec4f(lane_comoment + weight * offset_x * offset_y, ctx);

    // Move the means and the co-spread from the centers to the means, from the sums.
    let residual_x = offset_sum_x / divisor;
    let residual_y = offset_sum_y / divisor;
    let comoment = co_spread - offset_sum_x * residual_y;
    return OnlineCovariance_vec4f(count, center_x + residual_x, center_y + residual_y, comoment);
}

/// Returns one accumulator holding the pairs of every lane's `cov`, to every lane,
/// faster but less accurately than [`reduce_online_covariance`] for data far from zero.
/// Workgroup collective; compute stage only.
///
/// Matches `reduce_online_covariance` closely while the means divided by the spread stays below
/// about 100,000; beyond that it can be several times less accurate. See the accuracy guide in
/// `nibe_gpu::stats::online`; subtracting a rough center from the samples before pushing them
/// helps both.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `cov`, with `count` zero, from lanes with no pairs; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Each lane's `comoment + count * (mean_x - result.mean_x) * (mean_y - result.mean_y)`,
///   and the sum of any subset of them, within the finite `f32` range.
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_covariance_merge`](nibe_gpu::stats::online::online_covariance_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_covariance_fast
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_covariance_fast_vec4f(
    cov: OnlineCovariance_vec4f,
    ctx: WorkgroupContext,
) -> OnlineCovariance_vec4f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = cov.count != 0u;
    let lane_mean_x = select(vec4f(0.0), cov.mean_x, has_samples);
    let lane_mean_y = select(vec4f(0.0), cov.mean_y, has_samples);
    let lane_comoment = select(vec4f(0.0), cov.comoment, has_samples);
    let weight = f32(cov.count);

    // Both combined means are count-weighted means of the lane means. The divisor
    // is clamped so an all-empty workgroup gets zero means.
    let count = reduce_sum_u32(cov.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean_x = reduce_sum_vec4f(weight * lane_mean_x, ctx) / divisor;
    let rough_mean_y = reduce_sum_vec4f(weight * lane_mean_y, ctx) / divisor;

    let delta_x = select(vec4f(0.0), lane_mean_x - rough_mean_x, has_samples);
    let delta_y = select(vec4f(0.0), lane_mean_y - rough_mean_y, has_samples);

    // Each lane adds its own `comoment` and the co-spread of its means around the
    // combined means.
    let comoment = reduce_sum_vec4f(lane_comoment + weight * delta_x * delta_y, ctx);
    return OnlineCovariance_vec4f(count, rough_mean_x, rough_mean_y, comoment);
}

/// Returns one accumulator holding the samples of every lane's `moments`, to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass an empty `moments`, with `count` zero, from lanes with no samples; they
///   must still call. The other fields of an empty accumulator are ignored.
///
/// Requires:
///
/// - Every sample, across all lanes, within `2^20` of the mean of all samples. This keeps
///   every intermediate sum finite for any `count`, as for
///   [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge).
/// - A total `count` of at most `4294967295`. A larger total wraps and corrupts the result.
///
/// Counts above 2^24 may round when converted to `f32`, with relative error
/// below 2^-23.
///
/// Matches merging every lane's accumulator with
/// [`online_moments_merge`](nibe_gpu::stats::moments::online_moments_merge), up to rounding.
/// Workgroup size, subgroup layout, lane order and the `subgroups` feature change
/// only the rounding. When every lane's `count` is zero, returns an empty
/// accumulator with every field zero.
///
/// Vector components are separate statistics that share one `count`.
///
/// Every field of the result is workgroup-uniform, so it can control a branch or
/// loop that calls more collectives.
///
/// With `subgroups`, also uses two 4-byte and one 16-byte workgroup variables per
/// entry point, which count as 16 bytes each toward the device's workgroup storage limit.
/// They are the variables of `nibe_gpu::collectives::reduce`, shared by every type, so an
/// entry point that also calls those reductions pays for them once.
///
/// @family reduce_online_moments
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_online_moments_vec4f(
    moments: OnlineMoments_vec4f,
    ctx: WorkgroupContext,
) -> OnlineMoments_vec4f {
    // Zero the fields of an empty accumulator so its contents can't reach the sums.
    let has_samples = moments.count != 0u;
    let lane_mean = select(vec4f(0.0), moments.mean, has_samples);
    let lane_m2 = select(vec4f(0.0), moments.m2, has_samples);
    let lane_m3 = select(vec4f(0.0), moments.m3, has_samples);
    let lane_m4 = select(vec4f(0.0), moments.m4, has_samples);
    let weight = f32(moments.count);

    // The combined mean is the count-weighted mean of the lane means. Lanes are
    // measured from a center close to it, since an offset of even one rounding
    // step can overflow `d^4` below; see `mean_center`. The divisor is clamped so
    // an all-empty workgroup gets a zero mean.
    let count = reduce_sum_u32(moments.count, ctx);
    let divisor = f32(max(count, 1u));
    let rough_mean = reduce_sum_vec4f(weight * lane_mean, ctx) / divisor;
    let center = mean_center_vec4f(lane_mean, weight, rough_mean, divisor, ctx);

    // Shift each lane's central sums from its own mean to `center`, by
    // `d = lane_mean - center`, using the binomial expansion of `(x - lane_mean + d)^p`.
    // An empty lane adds zero, since all its sums, its weight and its `d` are zero.
    let d = select(vec4f(0.0), lane_mean - center, has_samples);
    let d2 = d * d;
    let s1 = reduce_sum_vec4f(weight * d, ctx);
    let s2 = reduce_sum_vec4f(lane_m2 + weight * d2, ctx);
    let s3 = reduce_sum_vec4f(lane_m3 + d * (3.0 * lane_m2 + weight * d2), ctx);
    let s4 = reduce_sum_vec4f(
            lane_m4 + d * (4.0 * lane_m3 + d * (6.0 * lane_m2 + weight * d2)),
            ctx,
        );

    // Shift the sums from `center` to the mean, `center + r`, the same way. In
    // exact arithmetic `s1` is `divisor * r`, so the expansion's last two terms
    // combine. Rounding can leave an even sum a little below zero, so clamp those.
    let r = s1 / divisor;
    let m2 = max(s2 - r * s1, vec4f(0.0));
    let m3 = s3 - r * (3.0 * s2 - 2.0 * r * s1);
    let m4 = max(s4 - r * (4.0 * s3 - r * (6.0 * s2 - 3.0 * r * s1)), vec4f(0.0));
    return OnlineMoments_vec4f(count, center + r, m2, m3, m4);
}
