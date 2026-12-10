// Generated from src/shaders/collectives/reduce_sum_count.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import workgroup::arena::allocation_ok;
import nibe_gpu::collectives::reduce::reduce_max_u32;

import nibe_gpu::collectives::reduce::reduce_sum_count_f32;

import nibe_gpu::collectives::reduce::reduce_sum_count_i32;

import nibe_gpu::collectives::reduce::reduce_sum_count_u32;

// Expected values are closed forms in `u32`. Every total stays below 2^24 at
// the largest tested size of 1024 lanes, so the same values are exact in `f32`.

// A lane's `count`: two on odd lanes and one on even lanes, so that it differs
// between lanes and its total never equals a `value` total.
fn count_input(lane: u32) -> u32 {
    return (lane & 1u) + 1u;
}

// The sum of `count_input` over lanes `0` to `count - 1`.
fn count_expected(count: u32) -> u32 {
    return count + count / 2u;
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_totals_and_reuse_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_sum_count_f32(-f32(3u * lane + 5u), count_input(lane), ctx);
    // The second call's values are 4 higher and its counts are swapped between
    // odd and even lanes, so a stale result from the first fails.
    let second = reduce_sum_count_f32(-f32(3u * lane + 9u), 3u - count_input(lane), ctx);
    return vec4(
            first.sum == -f32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            first.count == count_expected(WORKGROUP_SIZE),
            second.sum == -f32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 9u * WORKGROUP_SIZE,
            ),
            second.count == 3u * WORKGROUP_SIZE - count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_identity_lanes_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass a zero value and count.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let partial = reduce_sum_count_f32(
            select(0.0, -f32(3u * lane + 5u), contributes),
            select(0u, count_input(lane), contributes),
            ctx,
        );
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let last = WORKGROUP_SIZE - 1u;
    let single = reduce_sum_count_f32(
            select(0.0, -f32(3u * lane + 5u), lane == last),
            select(0u, 9u, lane == last),
            ctx,
        );
    return vec4(
            partial.sum == -f32(3u * (live * (live - min(live, 1u)) / 2u) + 5u * live),
            partial.count == count_expected(live),
            single.sum == -f32(3u * last + 5u),
            single.count == 9u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_keeps_parent_scratch_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let total = reduce_sum_count_f32(-f32(3u * lane + 5u), count_input(lane), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            total.sum == -f32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            total.count == count_expected(WORKGROUP_SIZE),
            kept,
            allocation_ok(parent) & (scratch_max_missing(ctx) == 0u),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_exhaustion_under_a_parent_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.
    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_sum_count_f32(-f32(3u * lane + 5u), count_input(lane), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_sum_count_f32(-f32(3u * lane + 5u), count_input(lane), ctx);
    return vec4(
            kept,
            missing == 1u,
            after.sum == -f32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            after.count == count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_totals_and_reuse_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_sum_count_i32(-i32(3u * lane + 5u), count_input(lane), ctx);
    // The second call's values are 4 higher and its counts are swapped between
    // odd and even lanes, so a stale result from the first fails.
    let second = reduce_sum_count_i32(-i32(3u * lane + 9u), 3u - count_input(lane), ctx);
    return vec4(
            first.sum == -i32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            first.count == count_expected(WORKGROUP_SIZE),
            second.sum == -i32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 9u * WORKGROUP_SIZE,
            ),
            second.count == 3u * WORKGROUP_SIZE - count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_identity_lanes_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass a zero value and count.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let partial = reduce_sum_count_i32(
            select(0i, -i32(3u * lane + 5u), contributes),
            select(0u, count_input(lane), contributes),
            ctx,
        );
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let last = WORKGROUP_SIZE - 1u;
    let single = reduce_sum_count_i32(
            select(0i, -i32(3u * lane + 5u), lane == last),
            select(0u, 9u, lane == last),
            ctx,
        );
    return vec4(
            partial.sum == -i32(3u * (live * (live - min(live, 1u)) / 2u) + 5u * live),
            partial.count == count_expected(live),
            single.sum == -i32(3u * last + 5u),
            single.count == 9u,
        );
}

@expects(vec2<bool>(true))
fn test_reduce_sum_count_overflow_wraps_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // Both sums wrap modulo 2^32. Every lane adds the type's maximum, so odd
    // signed sizes retain the high bit, and every lane counts `2^32 - 2`.

    let expected = bitcast<i32>((WORKGROUP_SIZE % 2u) * 2147483648u - WORKGROUP_SIZE);

    let total = reduce_sum_count_i32(2147483647i, 0xfffffffeu, ctx);
    return vec2(total.sum == expected, total.count == 0u - 2u * WORKGROUP_SIZE);
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_keeps_parent_scratch_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let total = reduce_sum_count_i32(-i32(3u * lane + 5u), count_input(lane), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            total.sum == -i32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            total.count == count_expected(WORKGROUP_SIZE),
            kept,
            allocation_ok(parent) & (scratch_max_missing(ctx) == 0u),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_exhaustion_under_a_parent_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.
    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_sum_count_i32(-i32(3u * lane + 5u), count_input(lane), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_sum_count_i32(-i32(3u * lane + 5u), count_input(lane), ctx);
    return vec4(
            kept,
            missing == 1u,
            after.sum == -i32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            after.count == count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_totals_and_reuse_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_sum_count_u32(u32(3u * lane + 5u), count_input(lane), ctx);
    // The second call's values are 4 higher and its counts are swapped between
    // odd and even lanes, so a stale result from the first fails.
    let second = reduce_sum_count_u32(u32(3u * lane + 9u), 3u - count_input(lane), ctx);
    return vec4(
            first.sum == u32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            first.count == count_expected(WORKGROUP_SIZE),
            second.sum == u32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 9u * WORKGROUP_SIZE,
            ),
            second.count == 3u * WORKGROUP_SIZE - count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_identity_lanes_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass a zero value and count.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let partial = reduce_sum_count_u32(
            select(0u, u32(3u * lane + 5u), contributes),
            select(0u, count_input(lane), contributes),
            ctx,
        );
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let last = WORKGROUP_SIZE - 1u;
    let single = reduce_sum_count_u32(
            select(0u, u32(3u * lane + 5u), lane == last),
            select(0u, 9u, lane == last),
            ctx,
        );
    return vec4(
            partial.sum == u32(3u * (live * (live - min(live, 1u)) / 2u) + 5u * live),
            partial.count == count_expected(live),
            single.sum == u32(3u * last + 5u),
            single.count == 9u,
        );
}

@expects(vec2<bool>(true))
fn test_reduce_sum_count_overflow_wraps_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Both sums wrap modulo 2^32. Every lane adds the type's maximum, so odd
    // signed sizes retain the high bit, and every lane counts `2^32 - 2`.

    let expected = 0u - WORKGROUP_SIZE;

    let total = reduce_sum_count_u32(4294967295u, 0xfffffffeu, ctx);
    return vec2(total.sum == expected, total.count == 0u - 2u * WORKGROUP_SIZE);
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_keeps_parent_scratch_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let total = reduce_sum_count_u32(u32(3u * lane + 5u), count_input(lane), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            total.sum == u32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            total.count == count_expected(WORKGROUP_SIZE),
            kept,
            allocation_ok(parent) & (scratch_max_missing(ctx) == 0u),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_exhaustion_under_a_parent_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.
    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_sum_count_u32(u32(3u * lane + 5u), count_input(lane), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_sum_count_u32(u32(3u * lane + 5u), count_input(lane), ctx);
    return vec4(
            kept,
            missing == 1u,
            after.sum == u32(
                3u * (WORKGROUP_SIZE * (WORKGROUP_SIZE - min(WORKGROUP_SIZE, 1u)) / 2u)
                + 5u * WORKGROUP_SIZE,
            ),
            after.count == count_expected(WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_sum_count_result_controls_branch_around_collective(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // Every lane adds `2.0` and counts itself. Every lane must take the first
    // branch of each pair and skip the second.
    let lane = ctx.index;
    let total = reduce_sum_count_f32(2.0, 1u, ctx);
    var taken = 0u;
    if total.count == WORKGROUP_SIZE {
        taken = reduce_max_u32(lane, ctx);
    }
    var skipped = 7u;
    if total.count == 0u {
        skipped = reduce_max_u32(lane, ctx);
    }
    var sum_taken = 0u;
    if total.sum > 1.0 {
        sum_taken = reduce_max_u32(lane + 1u, ctx);
    }
    var sum_skipped = 7u;
    if total.sum < 1.0 {
        sum_skipped = reduce_max_u32(lane + 1u, ctx);
    }
    return vec4(
            taken == WORKGROUP_SIZE - 1u,
            skipped == 7u,
            sum_taken == WORKGROUP_SIZE,
            sum_skipped == 7u,
        );
}

// A lane's value for the pairing test: an integer below 2^24, so it converts
// to `f32` exactly. The values differ widely between lanes, so the sum of
// many of them is too large to be exact and the order of addition shows in
// its rounding.
fn mixed_value(lane: u32) -> f32 {
    return f32((lane * 2654435761u + 40503u) >> 8u);
}

@expects(vec2<bool>(true))
@if(!subgroups)
fn test_reduce_sum_count_f32_follows_reduce_sum_pairing(ctx: WorkgroupContext) -> vec2<bool> {
    // Without `subgroups`, `reduce_sum` adds slot `i` to slot `i + remaining`
    // in each round, where `remaining` is the number of slots the round
    // leaves. Each lane replays those rounds alone over every lane's value.
    // `f32` addition is correctly rounded, so the fused sum must match the
    // replay bit for bit; adding the same values in another order rounds
    // differently at the larger sizes.
    var slots: array<f32, 1024>;
    for(var i = 0u; i < WORKGROUP_SIZE; i++) {
        slots[i] = mixed_value(i);
    }
    var remaining_count = WORKGROUP_SIZE;
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        for(var i = 0u; i < pairs; i++) {
            slots[i] = slots[i] + slots[i + remaining];
        }
        remaining_count = remaining;
    }
    let total = reduce_sum_count_f32(mixed_value(ctx.index), 1u, ctx);
    return vec2(bitcast<u32>(total.sum) == bitcast<u32>(slots[0]), total.count == WORKGROUP_SIZE);
}
