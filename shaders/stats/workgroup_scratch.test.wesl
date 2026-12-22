// Generated from src/shaders/stats/workgroup_scratch.test.wesl.j2. Do not edit.
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};

import nibe_gpu::math::float::comparison::approx_eq_f32;
import nibe_gpu::stats::moments::OnlineMoments_f32;
import nibe_gpu::stats::online::{OnlineCovariance_f32, OnlineStats_f32};
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_f32,
    reduce_online_covariance_fast_f32,
    reduce_online_moments_f32,
    reduce_online_stats_f32,
    reduce_online_stats_fast_f32
};

import nibe_gpu::math::float::comparison::approx_eq_vec2f;
import nibe_gpu::stats::moments::OnlineMoments_vec2f;
import nibe_gpu::stats::online::{OnlineCovariance_vec2f, OnlineStats_vec2f};
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec2f,
    reduce_online_covariance_vec2f,
    reduce_online_moments_vec2f,
    reduce_online_stats_fast_vec2f,
    reduce_online_stats_vec2f
};

import nibe_gpu::math::float::comparison::approx_eq_vec3f;
import nibe_gpu::stats::moments::OnlineMoments_vec3f;
import nibe_gpu::stats::online::{OnlineCovariance_vec3f, OnlineStats_vec3f};
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec3f,
    reduce_online_covariance_vec3f,
    reduce_online_moments_vec3f,
    reduce_online_stats_fast_vec3f,
    reduce_online_stats_vec3f
};

import nibe_gpu::math::float::comparison::approx_eq_vec4f;
import nibe_gpu::stats::moments::OnlineMoments_vec4f;
import nibe_gpu::stats::online::{OnlineCovariance_vec4f, OnlineStats_vec4f};
import nibe_gpu::stats::workgroup::{
    reduce_online_covariance_fast_vec4f,
    reduce_online_covariance_vec4f,
    reduce_online_moments_vec4f,
    reduce_online_stats_fast_vec4f,
    reduce_online_stats_vec4f
};

// Start with an empty scratch buffer. All lanes must pass the same
// `free_words` value below `SCRATCH_SIZE`. This leaves that many 4-byte words
// free and marks each reserved word with a distinct value to catch overwrites.
fn hold_scratch_except(free_words: u32, ctx: WorkgroupContext) -> Allocation {
    let held = scratch_acquire(SCRATCH_SIZE - free_words, ctx);
    if allocation_ok(held) {
        for(var i = ctx.index; i < held.length; i += WORKGROUP_SIZE) {
            scratch[held.first + i] = 0x5a000000u + i;
        }
    }
    workgroupBarrier();
    return held;
}

// Each lane checks the words marked by the next lane, then all lanes release
// `held` together. A lane returns `true` only if those words are intact and
// both the reservation and release succeeded.
fn release_held_scratch(held: Allocation, ctx: WorkgroupContext) -> bool {
    workgroupBarrier();
    var intact = allocation_ok(held);
    if intact {
        for(var i = (ctx.index + 1u) % WORKGROUP_SIZE; i < held.length; i += WORKGROUP_SIZE) {
            intact = intact && scratch[held.first + i] == 0x5a000000u + i;
        }
    }
    let released = scratch_release(held, ctx);
    return released && intact;
}

// Combining statistics needs one 4-byte word of ordinary scratch per lane
// for scalars and four per lane for vectors. At that limit, check the result
// and expect no shortfall. With one word less, ignore the result and expect
// one missing word. Both tests check that the caller's scratch stays intact.
//
// Every lane supplies the same summary of eight samples. Combining them leaves the means
// unchanged and multiplies every other field by the number of lanes. The
// comparisons allow an absolute error of `0.001` for floating-point rounding.
//
// At 1024 lanes, a vector reduction needs 4096 of the 5120 words. That
// leaves 1024 words for the caller even at the largest size tested.

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_exact_scratch_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_f32(8u, 3.0, 2.0);
    let combined = reduce_online_stats_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE && approx_eq_f32(combined.mean, 3.0, 0.001, 0.0)
        && approx_eq_f32(combined.m2, 2.0 * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_one_word_short_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_f32(8u, 3.0, 2.0);
    let combined = reduce_online_stats_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_exact_scratch_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_f32(8u, 3.0, 2.0);
    let combined = reduce_online_stats_fast_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE && approx_eq_f32(combined.mean, 3.0, 0.001, 0.0)
        && approx_eq_f32(combined.m2, 2.0 * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_one_word_short_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_f32(8u, 3.0, 2.0);
    let combined = reduce_online_stats_fast_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_exact_scratch_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_f32(8u, 3.0, 2.0, 1.5);
    let combined = reduce_online_covariance_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE && approx_eq_f32(combined.mean_x, 3.0, 0.001, 0.0)
        && approx_eq_f32(combined.mean_y, 2.0, 0.001, 0.0)
        && approx_eq_f32(combined.comoment, 1.5 * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_one_word_short_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_f32(8u, 3.0, 2.0, 1.5);
    let combined = reduce_online_covariance_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_exact_scratch_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_f32(8u, 3.0, 2.0, 1.5);
    let combined = reduce_online_covariance_fast_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE && approx_eq_f32(combined.mean_x, 3.0, 0.001, 0.0)
        && approx_eq_f32(combined.mean_y, 2.0, 0.001, 0.0)
        && approx_eq_f32(combined.comoment, 1.5 * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_one_word_short_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_f32(8u, 3.0, 2.0, 1.5);
    let combined = reduce_online_covariance_fast_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_exact_scratch_f32(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE, ctx);
    let lane = OnlineMoments_f32(8u, 3.0, 2.0, 1.5, 5.5);
    let combined = reduce_online_moments_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE && approx_eq_f32(combined.mean, 3.0, 0.001, 0.0)
        && approx_eq_f32(combined.m2, 2.0 * lanes, 0.001, 0.0)
        && approx_eq_f32(combined.m3, 1.5 * lanes, 0.001, 0.0)
        && approx_eq_f32(combined.m4, 5.5 * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_one_word_short_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineMoments_f32(8u, 3.0, 2.0, 1.5, 5.5);
    let combined = reduce_online_moments_f32(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_exact_scratch_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0));
    let combined = reduce_online_stats_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec2f(combined.mean, vec2f(3.0, 5.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.m2, vec2f(2.0, 4.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_one_word_short_vec2f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0));
    let combined = reduce_online_stats_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_exact_scratch_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0));
    let combined = reduce_online_stats_fast_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec2f(combined.mean, vec2f(3.0, 5.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.m2, vec2f(2.0, 4.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_one_word_short_vec2f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0));
    let combined = reduce_online_stats_fast_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_exact_scratch_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0), vec2f(1.5, 2.5));
    let combined = reduce_online_covariance_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec2f(combined.mean_x, vec2f(3.0, 5.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.mean_y, vec2f(2.0, 4.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.comoment, vec2f(1.5, 2.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_one_word_short_vec2f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0), vec2f(1.5, 2.5));
    let combined = reduce_online_covariance_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_exact_scratch_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0), vec2f(1.5, 2.5));
    let combined = reduce_online_covariance_fast_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec2f(combined.mean_x, vec2f(3.0, 5.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.mean_y, vec2f(2.0, 4.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.comoment, vec2f(1.5, 2.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_one_word_short_vec2f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec2f(8u, vec2f(3.0, 5.0), vec2f(2.0, 4.0), vec2f(1.5, 2.5));
    let combined = reduce_online_covariance_fast_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_exact_scratch_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineMoments_vec2f(
            8u,
            vec2f(3.0, 5.0),
            vec2f(2.0, 4.0),
            vec2f(1.5, 2.5),
            vec2f(5.5, 6.5),
        );
    let combined = reduce_online_moments_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec2f(combined.mean, vec2f(3.0, 5.0), 0.001, 0.0)
        && approx_eq_vec2f(combined.m2, vec2f(2.0, 4.0) * lanes, 0.001, 0.0)
        && approx_eq_vec2f(combined.m3, vec2f(1.5, 2.5) * lanes, 0.001, 0.0)
        && approx_eq_vec2f(combined.m4, vec2f(5.5, 6.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_one_word_short_vec2f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineMoments_vec2f(
            8u,
            vec2f(3.0, 5.0),
            vec2f(2.0, 4.0),
            vec2f(1.5, 2.5),
            vec2f(5.5, 6.5),
        );
    let combined = reduce_online_moments_vec2f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_exact_scratch_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec3f(8u, vec3f(3.0, 5.0, 7.0), vec3f(2.0, 4.0, 6.0));
    let combined = reduce_online_stats_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec3f(combined.mean, vec3f(3.0, 5.0, 7.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.m2, vec3f(2.0, 4.0, 6.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_one_word_short_vec3f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec3f(8u, vec3f(3.0, 5.0, 7.0), vec3f(2.0, 4.0, 6.0));
    let combined = reduce_online_stats_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_exact_scratch_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec3f(8u, vec3f(3.0, 5.0, 7.0), vec3f(2.0, 4.0, 6.0));
    let combined = reduce_online_stats_fast_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec3f(combined.mean, vec3f(3.0, 5.0, 7.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.m2, vec3f(2.0, 4.0, 6.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_one_word_short_vec3f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec3f(8u, vec3f(3.0, 5.0, 7.0), vec3f(2.0, 4.0, 6.0));
    let combined = reduce_online_stats_fast_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_exact_scratch_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
        );
    let combined = reduce_online_covariance_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec3f(combined.mean_x, vec3f(3.0, 5.0, 7.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.mean_y, vec3f(2.0, 4.0, 6.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.comoment, vec3f(1.5, 2.5, 3.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_one_word_short_vec3f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
        );
    let combined = reduce_online_covariance_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_exact_scratch_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
        );
    let combined = reduce_online_covariance_fast_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec3f(combined.mean_x, vec3f(3.0, 5.0, 7.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.mean_y, vec3f(2.0, 4.0, 6.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.comoment, vec3f(1.5, 2.5, 3.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_one_word_short_vec3f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
        );
    let combined = reduce_online_covariance_fast_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_exact_scratch_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineMoments_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
            vec3f(5.5, 6.5, 7.5),
        );
    let combined = reduce_online_moments_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec3f(combined.mean, vec3f(3.0, 5.0, 7.0), 0.001, 0.0)
        && approx_eq_vec3f(combined.m2, vec3f(2.0, 4.0, 6.0) * lanes, 0.001, 0.0)
        && approx_eq_vec3f(combined.m3, vec3f(1.5, 2.5, 3.5) * lanes, 0.001, 0.0)
        && approx_eq_vec3f(combined.m4, vec3f(5.5, 6.5, 7.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_one_word_short_vec3f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineMoments_vec3f(
            8u,
            vec3f(3.0, 5.0, 7.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(1.5, 2.5, 3.5),
            vec3f(5.5, 6.5, 7.5),
        );
    let combined = reduce_online_moments_vec3f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_exact_scratch_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec4f(8u, vec4f(3.0, 5.0, 7.0, 9.0), vec4f(2.0, 4.0, 6.0, 8.0));
    let combined = reduce_online_stats_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec4f(combined.mean, vec4f(3.0, 5.0, 7.0, 9.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.m2, vec4f(2.0, 4.0, 6.0, 8.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_one_word_short_vec4f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec4f(8u, vec4f(3.0, 5.0, 7.0, 9.0), vec4f(2.0, 4.0, 6.0, 8.0));
    let combined = reduce_online_stats_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_exact_scratch_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineStats_vec4f(8u, vec4f(3.0, 5.0, 7.0, 9.0), vec4f(2.0, 4.0, 6.0, 8.0));
    let combined = reduce_online_stats_fast_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec4f(combined.mean, vec4f(3.0, 5.0, 7.0, 9.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.m2, vec4f(2.0, 4.0, 6.0, 8.0) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_stats_fast_one_word_short_vec4f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineStats_vec4f(8u, vec4f(3.0, 5.0, 7.0, 9.0), vec4f(2.0, 4.0, 6.0, 8.0));
    let combined = reduce_online_stats_fast_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_exact_scratch_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
        );
    let combined = reduce_online_covariance_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec4f(combined.mean_x, vec4f(3.0, 5.0, 7.0, 9.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.mean_y, vec4f(2.0, 4.0, 6.0, 8.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.comoment, vec4f(1.5, 2.5, 3.5, 4.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_one_word_short_vec4f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
        );
    let combined = reduce_online_covariance_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_exact_scratch_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineCovariance_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
        );
    let combined = reduce_online_covariance_fast_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec4f(combined.mean_x, vec4f(3.0, 5.0, 7.0, 9.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.mean_y, vec4f(2.0, 4.0, 6.0, 8.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.comoment, vec4f(1.5, 2.5, 3.5, 4.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_covariance_fast_one_word_short_vec4f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineCovariance_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
        );
    let combined = reduce_online_covariance_fast_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_exact_scratch_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE, ctx);
    let lane = OnlineMoments_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
            vec4f(5.5, 6.5, 7.5, 8.5),
        );
    let combined = reduce_online_moments_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let lanes = f32(WORKGROUP_SIZE);
    let correct =
        combined.count == 8u * WORKGROUP_SIZE
        && approx_eq_vec4f(combined.mean, vec4f(3.0, 5.0, 7.0, 9.0), 0.001, 0.0)
        && approx_eq_vec4f(combined.m2, vec4f(2.0, 4.0, 6.0, 8.0) * lanes, 0.001, 0.0)
        && approx_eq_vec4f(combined.m3, vec4f(1.5, 2.5, 3.5, 4.5) * lanes, 0.001, 0.0)
        && approx_eq_vec4f(combined.m4, vec4f(5.5, 6.5, 7.5, 8.5) * lanes, 0.001, 0.0);

    return vec3<bool>(missing == 0u, kept, correct);
}

@expects(vec2<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_online_moments_one_word_short_vec4f(ctx: WorkgroupContext) -> vec2<bool> {
    let held = hold_scratch_except(4u * WORKGROUP_SIZE - 1u, ctx);
    let lane = OnlineMoments_vec4f(
            8u,
            vec4f(3.0, 5.0, 7.0, 9.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(1.5, 2.5, 3.5, 4.5),
            vec4f(5.5, 6.5, 7.5, 8.5),
        );
    let combined = reduce_online_moments_vec4f(lane, ctx);
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec2<bool>(missing == 1u, kept);
}
