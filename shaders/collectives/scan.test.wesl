// Generated from src/shaders/collectives/scan.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_f32,
    exclusive_scan_min_f32,
    exclusive_scan_sum_f32,
    inclusive_scan_max_f32,
    inclusive_scan_min_f32,
    inclusive_scan_sum_f32
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_i32,
    exclusive_scan_min_i32,
    exclusive_scan_sum_i32,
    inclusive_scan_max_i32,
    inclusive_scan_min_i32,
    inclusive_scan_sum_i32
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_u32,
    exclusive_scan_min_u32,
    exclusive_scan_sum_u32,
    inclusive_scan_max_u32,
    inclusive_scan_min_u32,
    inclusive_scan_sum_u32
};

import nibe_gpu::collectives::scan::inclusive_scan_sum_total_u32;

// Expected values are closed forms in `u32`. Every total stays below 2^24 at
// the largest tested size of 1024 lanes, so the same values are exact in `f32`.

// Returns `n * (n - 1) / 2` modulo 2^32, the sum of `0` up to `n - 1`, without
// losing the high bit of the product. Returns `0` for `n` of `0` or `1`.
fn triangle(n: u32) -> u32 {
    if n % 2u == 0u {
        return (n / 2u) * (n - 1u);
    }
    return n * ((n - 1u) / 2u);
}

// Returns the expected sum for the first `n` lanes when lane `j` contributes
// `j + 1`, except that lanes with `j % 3 == 1` contribute zero.
// Subtract the skipped contributions from the sum for all lanes.
fn active_weight_prefix(n: u32) -> u32 {
    let skipped = (n + 1u) / 3u;
    return triangle(n + 1u) - (3u * triangle(skipped) + 2u * skipped);
}

// Selects lanes that contribute input: skip every third lane starting at lane
// `1`, and skip the last three lanes. This tests both gaps and trailing padding.
// Workgroups of three or fewer lanes have no active inputs.
fn is_active(lane: u32) -> bool {
    return (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
}

// Caps a prefix length at the start of the trailing padding used by `is_active`.
// This excludes the padded lanes when calculating expected results.
fn active_range(n: u32) -> u32 {
    return min(n, WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE));
}

@expects(true)
fn test_scan_sum_ascending_values_f32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs give a different expected sum at each lane, checking
    // that prefixes follow local invocation order.
    let lane = ctx.index;
    let value = f32(lane + 1u);
    let inclusive = inclusive_scan_sum_f32(value, ctx);
    let exclusive = exclusive_scan_sum_f32(value, ctx);
    return (inclusive == f32(triangle(lane + 2u))) & (exclusive == f32(triangle(lane + 1u)));
}

@expects(true)
fn test_scan_sum_inactive_lanes_pass_zero_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(0.0, f32(lane + 1u), is_active(lane));
    let inclusive = inclusive_scan_sum_f32(value, ctx);
    let exclusive = exclusive_scan_sum_f32(value, ctx);
    return (inclusive == f32(active_weight_prefix(active_range(lane + 1u))))
        & (exclusive == f32(active_weight_prefix(active_range(lane))));
}

@expects(true)
fn test_scan_sum_sequential_calls_reuse_scratch_f32(ctx: WorkgroupContext) -> bool {
    // Check repeated scans and a reduction that share `ordinary scratch`.
    // The exclusive scan uses the first scan's result as its input.
    let lane = ctx.index;
    let counted = inclusive_scan_sum_f32(1.0, ctx);
    let total = reduce_sum_u32(1u, ctx);
    let before = exclusive_scan_sum_f32(counted, ctx);
    let again = inclusive_scan_sum_f32(1.0, ctx);
    return (counted == f32(lane + 1u)) & (total == WORKGROUP_SIZE)
        & (before == f32(triangle(lane + 1u))) & (again == f32(lane + 1u));
}

@expects(true)
fn test_scan_sum_alternating_signs_f32(ctx: WorkgroupContext) -> bool {
    // Inputs alternate in sign with increasing magnitude. Pairing adjacent
    // inputs gives the expected prefix without calling another scan.
    let lane = ctx.index;
    let odd = (lane & 1u) == 1u;
    let magnitude = f32(lane + 1u);
    let value = select(magnitude, -magnitude, odd);
    let through = select(f32((lane + 2u) / 2u), -f32((lane + 1u) / 2u), odd);
    // The exclusive result stops one lane earlier and is zero at lane `0`.
    let before = select(-f32(lane / 2u), f32((lane + 1u) / 2u), odd);
    let inclusive = inclusive_scan_sum_f32(value, ctx);
    let exclusive = exclusive_scan_sum_f32(value, ctx);
    return (inclusive == through) & (exclusive == before);
}

@expects(true)
fn test_scan_sum_negative_values_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -f32(lane + 1u);
    let inclusive = inclusive_scan_sum_f32(value, ctx);
    let exclusive = exclusive_scan_sum_f32(value, ctx);
    return (inclusive == -f32(triangle(lane + 2u))) & (exclusive == -f32(triangle(lane + 1u)));
}

@expects(true)
fn test_scan_min_max_ascending_and_descending_f32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs make each inclusive maximum equal the current input;
    // decreasing inputs do the same for the minimum. Exclusive results lag by
    // one lane, with the identity at lane `0`.
    let lane = ctx.index;
    let ascending = f32(lane + 1u);
    let descending = f32(WORKGROUP_SIZE - lane);
    let max_through = inclusive_scan_max_f32(ascending, ctx);
    let max_before = exclusive_scan_max_f32(ascending, ctx);
    let min_through = inclusive_scan_min_f32(descending, ctx);
    let min_before = exclusive_scan_min_f32(descending, ctx);
    let first_lane = lane == 0u;

    let max_identity = -bitcast<f32>(0x7f7fffffu);
    let min_identity = bitcast<f32>(0x7f7fffffu);

    return (max_through == f32(lane + 1u))
        & (max_before == select(f32(lane), max_identity, first_lane))
        & (min_through == f32(WORKGROUP_SIZE - lane))
        & (min_before == select(f32(WORKGROUP_SIZE + 1u - lane), min_identity, first_lane));
}

@expects(true)
fn test_scan_min_max_inactive_lanes_pass_identity_f32(ctx: WorkgroupContext) -> bool {
    // Active lanes contribute increasing values; skipped lanes contribute the
    // identity. A nonempty prefix has minimum `1` and maximum equal to the
    // contribution of its last active lane.
    let lane = ctx.index;
    let participating = is_active(lane);

    let max_identity = -bitcast<f32>(0x7f7fffffu);
    let min_identity = bitcast<f32>(0x7f7fffffu);

    let value = f32(lane + 1u);
    let max_through = inclusive_scan_max_f32(select(max_identity, value, participating), ctx);
    let min_through = inclusive_scan_min_f32(select(min_identity, value, participating), ctx);
    // Remove trailing padding, then step back if the final lane is a gap.
    // `highest` is the last active lane's contribution.
    // An empty prefix keeps the identity for both operations.
    let last = active_range(lane + 1u);
    let highest = select(last, last - 1u, (last - min(last, 1u)) % 3u == 1u);
    let any_active = last > 0u;
    return (max_through == select(max_identity, f32(highest), any_active))
        & (min_through == select(min_identity, 1.0, any_active));
}

@expects(true)
fn test_scan_min_max_negative_values_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -f32(lane);
    let min_through = inclusive_scan_min_f32(value, ctx);
    let max_before = exclusive_scan_max_f32(value, ctx);

    let max_identity = -bitcast<f32>(0x7f7fffffu);

    return (min_through == -f32(lane)) & (max_before == select(0.0, max_identity, lane == 0u));
}

@expects(true)
fn test_scan_sum_ascending_values_i32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs give a different expected sum at each lane, checking
    // that prefixes follow local invocation order.
    let lane = ctx.index;
    let value = i32(lane + 1u);
    let inclusive = inclusive_scan_sum_i32(value, ctx);
    let exclusive = exclusive_scan_sum_i32(value, ctx);
    return (inclusive == i32(triangle(lane + 2u))) & (exclusive == i32(triangle(lane + 1u)));
}

@expects(true)
fn test_scan_sum_inactive_lanes_pass_zero_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(0i, i32(lane + 1u), is_active(lane));
    let inclusive = inclusive_scan_sum_i32(value, ctx);
    let exclusive = exclusive_scan_sum_i32(value, ctx);
    return (inclusive == i32(active_weight_prefix(active_range(lane + 1u))))
        & (exclusive == i32(active_weight_prefix(active_range(lane))));
}

@expects(true)
fn test_scan_sum_sequential_calls_reuse_scratch_i32(ctx: WorkgroupContext) -> bool {
    // Check repeated scans and a reduction that share `ordinary scratch`.
    // The exclusive scan uses the first scan's result as its input.
    let lane = ctx.index;
    let counted = inclusive_scan_sum_i32(1i, ctx);
    let total = reduce_sum_u32(1u, ctx);
    let before = exclusive_scan_sum_i32(counted, ctx);
    let again = inclusive_scan_sum_i32(1i, ctx);
    return (counted == i32(lane + 1u)) & (total == WORKGROUP_SIZE)
        & (before == i32(triangle(lane + 1u))) & (again == i32(lane + 1u));
}

@expects(true)
fn test_scan_sum_alternating_signs_i32(ctx: WorkgroupContext) -> bool {
    // Inputs alternate in sign with increasing magnitude. Pairing adjacent
    // inputs gives the expected prefix without calling another scan.
    let lane = ctx.index;
    let odd = (lane & 1u) == 1u;
    let magnitude = i32(lane + 1u);
    let value = select(magnitude, -magnitude, odd);
    let through = select(i32((lane + 2u) / 2u), -i32((lane + 1u) / 2u), odd);
    // The exclusive result stops one lane earlier and is zero at lane `0`.
    let before = select(-i32(lane / 2u), i32((lane + 1u) / 2u), odd);
    let inclusive = inclusive_scan_sum_i32(value, ctx);
    let exclusive = exclusive_scan_sum_i32(value, ctx);
    return (inclusive == through) & (exclusive == before);
}

@expects(true)
fn test_scan_sum_negative_values_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -i32(lane + 1u);
    let inclusive = inclusive_scan_sum_i32(value, ctx);
    let exclusive = exclusive_scan_sum_i32(value, ctx);
    return (inclusive == -i32(triangle(lane + 2u))) & (exclusive == -i32(triangle(lane + 1u)));
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_i32(ctx: WorkgroupContext) -> bool {
    // Repeated maximum values force overflow as soon as a prefix has two lanes.
    // Calculate the expected wrapped sums independently of the scan.
    let lane = ctx.index;

    // For a prefix of `n` lanes, `n * (2^31 - 1)` equals `n * 2^31 - n`.
    // Modulo 2^32, the first term is 2^31 for odd `n` and zero for even `n`.
    let inclusive_bits = ((lane + 1u) % 2u) * 2147483648u - (lane + 1u);
    let exclusive_bits = (lane % 2u) * 2147483648u - lane;
    let expected_inclusive = bitcast<i32>(inclusive_bits);
    let expected_exclusive = bitcast<i32>(exclusive_bits);

    let inclusive = inclusive_scan_sum_i32(2147483647i, ctx);
    let exclusive = exclusive_scan_sum_i32(2147483647i, ctx);
    return (inclusive == expected_inclusive) & (exclusive == expected_exclusive);
}

@expects(true)
fn test_scan_min_max_ascending_and_descending_i32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs make each inclusive maximum equal the current input;
    // decreasing inputs do the same for the minimum. Exclusive results lag by
    // one lane, with the identity at lane `0`.
    let lane = ctx.index;
    let ascending = i32(lane + 1u);
    let descending = i32(WORKGROUP_SIZE - lane);
    let max_through = inclusive_scan_max_i32(ascending, ctx);
    let max_before = exclusive_scan_max_i32(ascending, ctx);
    let min_through = inclusive_scan_min_i32(descending, ctx);
    let min_before = exclusive_scan_min_i32(descending, ctx);
    let first_lane = lane == 0u;

    let max_identity = (-2147483647i - 1i);
    let min_identity = 2147483647i;

    return (max_through == i32(lane + 1u))
        & (max_before == select(i32(lane), max_identity, first_lane))
        & (min_through == i32(WORKGROUP_SIZE - lane))
        & (min_before == select(i32(WORKGROUP_SIZE + 1u - lane), min_identity, first_lane));
}

@expects(true)
fn test_scan_min_max_inactive_lanes_pass_identity_i32(ctx: WorkgroupContext) -> bool {
    // Active lanes contribute increasing values; skipped lanes contribute the
    // identity. A nonempty prefix has minimum `1` and maximum equal to the
    // contribution of its last active lane.
    let lane = ctx.index;
    let participating = is_active(lane);

    let max_identity = (-2147483647i - 1i);
    let min_identity = 2147483647i;

    let value = i32(lane + 1u);
    let max_through = inclusive_scan_max_i32(select(max_identity, value, participating), ctx);
    let min_through = inclusive_scan_min_i32(select(min_identity, value, participating), ctx);
    // Remove trailing padding, then step back if the final lane is a gap.
    // `highest` is the last active lane's contribution.
    // An empty prefix keeps the identity for both operations.
    let last = active_range(lane + 1u);
    let highest = select(last, last - 1u, (last - min(last, 1u)) % 3u == 1u);
    let any_active = last > 0u;
    return (max_through == select(max_identity, i32(highest), any_active))
        & (min_through == select(min_identity, 1i, any_active));
}

@expects(true)
fn test_scan_min_max_negative_values_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -i32(lane);
    let min_through = inclusive_scan_min_i32(value, ctx);
    let max_before = exclusive_scan_max_i32(value, ctx);

    let max_identity = (-2147483647i - 1i);

    return (min_through == -i32(lane)) & (max_before == select(0i, max_identity, lane == 0u));
}

@expects(true)
fn test_scan_sum_ascending_values_u32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs give a different expected sum at each lane, checking
    // that prefixes follow local invocation order.
    let lane = ctx.index;
    let value = u32(lane + 1u);
    let inclusive = inclusive_scan_sum_u32(value, ctx);
    let exclusive = exclusive_scan_sum_u32(value, ctx);
    return (inclusive == u32(triangle(lane + 2u))) & (exclusive == u32(triangle(lane + 1u)));
}

@expects(true)
fn test_scan_sum_inactive_lanes_pass_zero_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(0u, u32(lane + 1u), is_active(lane));
    let inclusive = inclusive_scan_sum_u32(value, ctx);
    let exclusive = exclusive_scan_sum_u32(value, ctx);
    return (inclusive == u32(active_weight_prefix(active_range(lane + 1u))))
        & (exclusive == u32(active_weight_prefix(active_range(lane))));
}

@expects(true)
fn test_scan_sum_sequential_calls_reuse_scratch_u32(ctx: WorkgroupContext) -> bool {
    // Check repeated scans and a reduction that share `ordinary scratch`.
    // The exclusive scan uses the first scan's result as its input.
    let lane = ctx.index;
    let counted = inclusive_scan_sum_u32(1u, ctx);
    let total = reduce_sum_u32(1u, ctx);
    let before = exclusive_scan_sum_u32(counted, ctx);
    let again = inclusive_scan_sum_u32(1u, ctx);
    return (counted == u32(lane + 1u)) & (total == WORKGROUP_SIZE)
        & (before == u32(triangle(lane + 1u))) & (again == u32(lane + 1u));
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_u32(ctx: WorkgroupContext) -> bool {
    // Repeated maximum values force overflow as soon as a prefix has two lanes.
    // Calculate the expected wrapped sums independently of the scan.
    let lane = ctx.index;

    // Adding the unsigned maximum `n` times gives `-n` modulo 2^32.
    let expected_inclusive = 0u - (lane + 1u);
    let expected_exclusive = 0u - lane;

    let inclusive = inclusive_scan_sum_u32(4294967295u, ctx);
    let exclusive = exclusive_scan_sum_u32(4294967295u, ctx);
    return (inclusive == expected_inclusive) & (exclusive == expected_exclusive);
}

@expects(true)
fn test_scan_min_max_ascending_and_descending_u32(ctx: WorkgroupContext) -> bool {
    // Increasing inputs make each inclusive maximum equal the current input;
    // decreasing inputs do the same for the minimum. Exclusive results lag by
    // one lane, with the identity at lane `0`.
    let lane = ctx.index;
    let ascending = u32(lane + 1u);
    let descending = u32(WORKGROUP_SIZE - lane);
    let max_through = inclusive_scan_max_u32(ascending, ctx);
    let max_before = exclusive_scan_max_u32(ascending, ctx);
    let min_through = inclusive_scan_min_u32(descending, ctx);
    let min_before = exclusive_scan_min_u32(descending, ctx);
    let first_lane = lane == 0u;

    let max_identity = 0u;
    let min_identity = 4294967295u;

    return (max_through == u32(lane + 1u))
        & (max_before == select(u32(lane), max_identity, first_lane))
        & (min_through == u32(WORKGROUP_SIZE - lane))
        & (min_before == select(u32(WORKGROUP_SIZE + 1u - lane), min_identity, first_lane));
}

@expects(true)
fn test_scan_min_max_inactive_lanes_pass_identity_u32(ctx: WorkgroupContext) -> bool {
    // Active lanes contribute increasing values; skipped lanes contribute the
    // identity. A nonempty prefix has minimum `1` and maximum equal to the
    // contribution of its last active lane.
    let lane = ctx.index;
    let participating = is_active(lane);

    let max_identity = 0u;
    let min_identity = 4294967295u;

    let value = u32(lane + 1u);
    let max_through = inclusive_scan_max_u32(select(max_identity, value, participating), ctx);
    let min_through = inclusive_scan_min_u32(select(min_identity, value, participating), ctx);
    // Remove trailing padding, then step back if the final lane is a gap.
    // `highest` is the last active lane's contribution.
    // An empty prefix keeps the identity for both operations.
    let last = active_range(lane + 1u);
    let highest = select(last, last - 1u, (last - min(last, 1u)) % 3u == 1u);
    let any_active = last > 0u;
    return (max_through == select(max_identity, u32(highest), any_active))
        & (min_through == select(min_identity, 1u, any_active));
}

// Runs every scan of `f32` with `scan_ctx` and checks each lane against
// closed forms. Lane `0` holds the largest `max` input and the smallest `min`
// input, so those results must carry lane `0`'s value to every later lane.
// `shift` is added to every input; pass at most `7` so `f32` sums stay exact.
fn every_scan_matches_f32(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let offset = f32(shift);
    let ascending = f32(lane + 1u) + offset;
    let descending = f32(WORKGROUP_SIZE - lane) + offset;

    let max_identity = -bitcast<f32>(0x7f7fffffu);
    let min_identity = bitcast<f32>(0x7f7fffffu);

    let first_lane = lane == 0u;
    let sum_through = inclusive_scan_sum_f32(ascending, scan_ctx);
    let sum_before = exclusive_scan_sum_f32(ascending, scan_ctx);
    let max_through = inclusive_scan_max_f32(descending, scan_ctx);
    let max_before = exclusive_scan_max_f32(descending, scan_ctx);
    let min_through = inclusive_scan_min_f32(ascending, scan_ctx);
    let min_before = exclusive_scan_min_f32(ascending, scan_ctx);
    return (sum_through == f32(triangle(lane + 2u) + shift * (lane + 1u)))
        & (sum_before == f32(triangle(lane + 1u) + shift * lane))
        & (max_through == f32(WORKGROUP_SIZE + shift))
        & (max_before == select(f32(WORKGROUP_SIZE + shift), max_identity, first_lane))
        & (min_through == f32(1u + shift))
        & (min_before == select(f32(1u + shift), min_identity, first_lane));
}

@expects(true)
fn test_scan_carries_first_lane_across_workgroup_f32(ctx: WorkgroupContext) -> bool {
    // Every lane's sum depends on all earlier lanes, and its `min` and `max` on
    // lane `0`, which lies in another subgroup for most lanes of a large
    // workgroup. The second call checks scratch reuse; its inputs differ, so a
    // stale result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_f32(lane, ctx, 0u) & every_scan_matches_f32(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_f32(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is.
    // Wrapping keeps the shifted IDs distinct and below `WORKGROUP_SIZE`. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_f32(lane, shifted, 0u) & every_scan_matches_f32(lane, ctx, 5u);
}

// Runs every scan of `i32` with `scan_ctx` and checks each lane against
// closed forms. Lane `0` holds the largest `max` input and the smallest `min`
// input, so those results must carry lane `0`'s value to every later lane.
// `shift` is added to every input; pass at most `7` so `f32` sums stay exact.
fn every_scan_matches_i32(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let offset = i32(shift);
    let ascending = i32(lane + 1u) + offset;
    let descending = i32(WORKGROUP_SIZE - lane) + offset;

    let max_identity = (-2147483647i - 1i);
    let min_identity = 2147483647i;

    let first_lane = lane == 0u;
    let sum_through = inclusive_scan_sum_i32(ascending, scan_ctx);
    let sum_before = exclusive_scan_sum_i32(ascending, scan_ctx);
    let max_through = inclusive_scan_max_i32(descending, scan_ctx);
    let max_before = exclusive_scan_max_i32(descending, scan_ctx);
    let min_through = inclusive_scan_min_i32(ascending, scan_ctx);
    let min_before = exclusive_scan_min_i32(ascending, scan_ctx);
    return (sum_through == i32(triangle(lane + 2u) + shift * (lane + 1u)))
        & (sum_before == i32(triangle(lane + 1u) + shift * lane))
        & (max_through == i32(WORKGROUP_SIZE + shift))
        & (max_before == select(i32(WORKGROUP_SIZE + shift), max_identity, first_lane))
        & (min_through == i32(1u + shift))
        & (min_before == select(i32(1u + shift), min_identity, first_lane));
}

@expects(true)
fn test_scan_carries_first_lane_across_workgroup_i32(ctx: WorkgroupContext) -> bool {
    // Every lane's sum depends on all earlier lanes, and its `min` and `max` on
    // lane `0`, which lies in another subgroup for most lanes of a large
    // workgroup. The second call checks scratch reuse; its inputs differ, so a
    // stale result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_i32(lane, ctx, 0u) & every_scan_matches_i32(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_i32(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is.
    // Wrapping keeps the shifted IDs distinct and below `WORKGROUP_SIZE`. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_i32(lane, shifted, 0u) & every_scan_matches_i32(lane, ctx, 5u);
}

// Runs every scan of `u32` with `scan_ctx` and checks each lane against
// closed forms. Lane `0` holds the largest `max` input and the smallest `min`
// input, so those results must carry lane `0`'s value to every later lane.
// `shift` is added to every input; pass at most `7` so `f32` sums stay exact.
fn every_scan_matches_u32(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let offset = u32(shift);
    let ascending = u32(lane + 1u) + offset;
    let descending = u32(WORKGROUP_SIZE - lane) + offset;

    let max_identity = 0u;
    let min_identity = 4294967295u;

    let first_lane = lane == 0u;
    let sum_through = inclusive_scan_sum_u32(ascending, scan_ctx);
    let sum_before = exclusive_scan_sum_u32(ascending, scan_ctx);
    let max_through = inclusive_scan_max_u32(descending, scan_ctx);
    let max_before = exclusive_scan_max_u32(descending, scan_ctx);
    let min_through = inclusive_scan_min_u32(ascending, scan_ctx);
    let min_before = exclusive_scan_min_u32(ascending, scan_ctx);
    return (sum_through == u32(triangle(lane + 2u) + shift * (lane + 1u)))
        & (sum_before == u32(triangle(lane + 1u) + shift * lane))
        & (max_through == u32(WORKGROUP_SIZE + shift))
        & (max_before == select(u32(WORKGROUP_SIZE + shift), max_identity, first_lane))
        & (min_through == u32(1u + shift))
        & (min_before == select(u32(1u + shift), min_identity, first_lane));
}

@expects(true)
fn test_scan_carries_first_lane_across_workgroup_u32(ctx: WorkgroupContext) -> bool {
    // Every lane's sum depends on all earlier lanes, and its `min` and `max` on
    // lane `0`, which lies in another subgroup for most lanes of a large
    // workgroup. The second call checks scratch reuse; its inputs differ, so a
    // stale result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_u32(lane, ctx, 0u) & every_scan_matches_u32(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_u32(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is.
    // Wrapping keeps the shifted IDs distinct and below `WORKGROUP_SIZE`. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_u32(lane, shifted, 0u) & every_scan_matches_u32(lane, ctx, 5u);
}

// Returns `ctx` with every lane reported one subgroup later than it is, when
// `subgroups` is enabled; otherwise returns `ctx` unchanged. Wrapping keeps
// the shifted IDs distinct and below `WORKGROUP_SIZE`.
fn shift_subgroups(ctx: WorkgroupContext) -> WorkgroupContext {
    var shifted = ctx;
    @if(subgroups) {
        shifted.subgroup_id = (ctx.subgroup_id + 1u) % WORKGROUP_SIZE;
    }
    return shifted;
}

@expects(true)
fn test_scan_sum_out_of_order_subgroups_use_workgroup_path(ctx: WorkgroupContext) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = scan_rewrites_probe(lane, shifted, PROBE_SUM) | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_u32(lane, shifted, 3u);
}

@expects(true)
fn test_scan_min_out_of_order_subgroups_use_workgroup_path(ctx: WorkgroupContext) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = scan_rewrites_probe(lane, shifted, PROBE_MIN) | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_u32(lane, shifted, 3u);
}

@expects(true)
fn test_scan_max_exclusive_out_of_order_subgroups_use_workgroup_path(
    ctx: WorkgroupContext,
) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = scan_rewrites_probe(lane, shifted, PROBE_MAX_EXCLUSIVE)
        | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_u32(lane, shifted, 3u);
}

// Scans that `scan_rewrites_probe` can run:
const PROBE_SUM = 0u;
const PROBE_SUM_TOTAL = 1u;
const PROBE_MIN = 2u;
const PROBE_MAX_EXCLUSIVE = 3u;

// Fills `ordinary scratch` with a marker, runs one `u32` scan with `scan_ctx`, and
// returns whether a probed slot changed. `scan` picks the scan:
// `inclusive_scan_sum_u32`, `inclusive_scan_sum_total_u32`,
// `inclusive_scan_min_u32` or `exclusive_scan_max_u32`. The probe is slot
// `WORKGROUP_SIZE - 2` for the total and the last slot otherwise. Pass the same
// `scan` on every lane. The scans' results are checked elsewhere.
//
// The workgroup path writes every slot. The subgroup path writes one slot per
// subgroup, from slot `0`, and the total function also writes the last slot.
// Lanes in `ctx.index` order fill every subgroup but the last, and a subgroup
// has at least 4 lanes, so the probe keeps its marker on the subgroup path in a
// workgroup of 2 or more lanes, or of 3 or more for the total.
fn scan_rewrites_probe(lane: u32, scan_ctx: WorkgroupContext, scan: u32) -> bool {
    let marker = 0xa5a5a5a5u;
    scratch[lane] = marker;
    workgroupBarrier();
    var probe = WORKGROUP_SIZE - 1u;
    switch scan {
        case PROBE_SUM_TOTAL {
            _ = inclusive_scan_sum_total_u32(1u, scan_ctx);
            probe = WORKGROUP_SIZE - min(2u, WORKGROUP_SIZE);
        }
        case PROBE_MIN { _ = inclusive_scan_min_u32(lane, scan_ctx); }
        case PROBE_MAX_EXCLUSIVE { _ = exclusive_scan_max_u32(lane, scan_ctx); }
        default { _ = inclusive_scan_sum_u32(1u, scan_ctx); }
    }
    let rewritten = scratch[probe] != marker;
    workgroupBarrier();
    return rewritten;
}

// Checks `inclusive_scan_sum_total_u32` with `scan_ctx` against closed forms:
// increasing inputs, then inputs with gaps and trailing padding.
fn scan_total_matches(lane: u32, scan_ctx: WorkgroupContext) -> bool {
    let ascending = inclusive_scan_sum_total_u32(lane + 1u, scan_ctx);
    let gapped = inclusive_scan_sum_total_u32(select(0u, lane + 1u, is_active(lane)), scan_ctx);
    return (ascending.through == triangle(lane + 2u))
        & (ascending.total == triangle(WORKGROUP_SIZE + 1u))
        & (gapped.through == active_weight_prefix(active_range(lane + 1u)))
        & (gapped.total == active_weight_prefix(active_range(WORKGROUP_SIZE)));
}

@expects(true)
fn test_scan_sum_total_matches_closed_forms(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse.
    return scan_total_matches(ctx.index, ctx) & scan_total_matches(ctx.index, ctx);
}

@expects(true)
fn test_scan_sum_total_wraps(ctx: WorkgroupContext) -> bool {
    // Adding the unsigned maximum `n` times gives `-n` modulo 2^32.
    let lane = ctx.index;
    let sums = inclusive_scan_sum_total_u32(4294967295u, ctx);
    return (sums.through == 0u - (lane + 1u)) & (sums.total == 0u - WORKGROUP_SIZE);
}

@expects(true)
fn test_scan_sum_total_preserves_parent_region(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    // Read the next lane's slot to check shared storage.
    let lane = ctx.index;
    scratch[parent.first + lane] = 0xa5000000u + lane;
    workgroupBarrier();
    let sums = inclusive_scan_sum_total_u32(lane + 1u, ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 0xa5000000u + neighbour;
    workgroupBarrier();
    let result = (sums.through == triangle(lane + 2u)) & kept;
    scratch_release(parent, ctx);
    return result;
}

@expects(true)
fn test_scan_sum_total_out_of_order_subgroups_use_workgroup_path(ctx: WorkgroupContext) -> bool {
    // As for the other sums: shifted subgroup IDs must force the workgroup path,
    // and later calls with the true context stay on it.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    let workgroup_path = scan_rewrites_probe(lane, shifted, PROBE_SUM_TOTAL)
        | (WORKGROUP_SIZE == 1u);
    return workgroup_path & scan_total_matches(lane, shifted) & scan_total_matches(lane, ctx);
}

// The builtins of `WorkgroupContext`, plus each lane's ID within its subgroup,
// which the scans don't read.
struct LayoutContext {
    @builtin(local_invocation_index) index: u32,
    @if(subgroups)
    @builtin(subgroup_id) subgroup_id: u32,
    @if(subgroups)
    @builtin(num_subgroups) num_subgroups: u32,
    @if(subgroups)
    @builtin(subgroup_size) subgroup_size: u32,
    @if(subgroups)
    @builtin(subgroup_invocation_id) subgroup_invocation_id: u32,
}

@expects(true)
fn test_scan_uses_subgroups_when_lanes_are_in_order(ids: LayoutContext) -> bool {
    // The scans must take the subgroup path exactly when every lane's
    // `subgroup_invocation_id` places it at its `ctx.index`, as on Apple M1 Max.
    let lane = ids.index;
    @if(!subgroups)
    let ctx = WorkgroupContext(ids.index);
    @if(subgroups)
    let ctx = WorkgroupContext(ids.index, ids.subgroup_id, ids.num_subgroups, ids.subgroup_size);
    var out_of_order = 0u;
    @if(subgroups) {
        let position = ids.subgroup_id * ids.subgroup_size + ids.subgroup_invocation_id;
        out_of_order = select(0u, 1u, position != lane);
    }
    var expect_workgroup_path = WORKGROUP_SIZE > 1u;
    @if(subgroups) {
        expect_workgroup_path = (WORKGROUP_SIZE > 1u) & (reduce_sum_u32(out_of_order, ctx) > 0u);
    }
    let workgroup_path = scan_rewrites_probe(lane, ctx, PROBE_SUM);
    let total_workgroup_path = scan_rewrites_probe(lane, ctx, PROBE_SUM_TOTAL);
    let min_workgroup_path = scan_rewrites_probe(lane, ctx, PROBE_MIN);
    let max_workgroup_path = scan_rewrites_probe(lane, ctx, PROBE_MAX_EXCLUSIVE);
    let correct = every_scan_matches_u32(lane, ctx, 0u) & scan_total_matches(lane, ctx);
    // With two lanes, the total function's probe can't tell the paths apart.
    return (workgroup_path == expect_workgroup_path)
        & ((total_workgroup_path == expect_workgroup_path) | (WORKGROUP_SIZE == 2u))
        & (min_workgroup_path == expect_workgroup_path)
        & (max_workgroup_path == expect_workgroup_path) & correct;
}

@expects(true)
fn test_scan_sum_mixed_types_reuse_shared_scratch(ctx: WorkgroupContext) -> bool {
    // Check that switching between `f32`, `u32`, and `i32` scans safely reuses
    // their shared `ordinary scratch` storage.
    let lane = ctx.index;
    let float_sum = inclusive_scan_sum_f32(f32(lane + 1u), ctx);
    let unsigned_sum = exclusive_scan_sum_u32(2u * lane + 1u, ctx);
    let signed_sum = inclusive_scan_sum_i32(-i32(lane + 1u), ctx);
    // The exclusive sum of these odd inputs is the square of `lane`.
    return (float_sum == f32(triangle(lane + 2u))) & (unsigned_sum == lane * lane)
        & (signed_sum == -i32(triangle(lane + 2u)));
}

@expects(true)
fn test_scan_sum_preserves_parent_region(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    // A scan must preserve a parent collective's state in `parent_region`.
    // Read the next lane's slot to check shared storage.
    let lane = ctx.index;
    scratch[parent.first + lane] = 0xa5000000u + lane;
    workgroupBarrier();
    let sum = inclusive_scan_sum_u32(lane + 1u, ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 0xa5000000u + neighbour;
    workgroupBarrier();
    let result = (sum == triangle(lane + 2u)) & kept;
    scratch_release(parent, ctx);
    return result;
}

@expects(true)
fn test_scan_sum_ignores_poisoned_scratch(ctx: WorkgroupContext) -> bool {
    // Fill scratch with values that would change the result if the scan read
    // them before writing its own inputs.
    let lane = ctx.index;
    var correct = true;
    for(var repetition = 0u; repetition < 3u; repetition++) {
        scratch[lane] = 0xffffffffu;
        workgroupBarrier();
        correct &= exclusive_scan_sum_u32(1u, ctx) == lane;
        scratch[lane] = 0xffffffffu;
        workgroupBarrier();
        correct &= inclusive_scan_sum_u32(1u, ctx) == lane + 1u;
    }
    return correct;
}

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

@expects(true)
fn test_scan_single_lane_preserves_f32_bits(ctx: WorkgroupContext) -> bool {
    // With one lane, the inclusive scan returns its input unchanged. Normal
    // values must keep their exact bits. WGSL lets any `f32` flush a subnormal
    // to zero and lose the sign of a zero, so those inputs also accept either
    // zero. Larger sizes are not checked by this test.
    let patterns = array(0x3fc00000u, 0xc0300000u, 0x80000000u, 0x00000001u, 0x807fffffu);
    let normal = array(true, true, false, false, false);
    var exact = true;
    for(var i = 0u; i < 5u; i++) {
        let bits = bitcast<u32>(inclusive_scan_sum_f32(f32_from_bits(patterns[i]), ctx));
        let flushed = (bits == 0x00000000u) | (bits == 0x80000000u);
        let permitted = (bits == patterns[i]) | (!normal[i] & flushed);
        exact &= (WORKGROUP_SIZE != 1u) | permitted;
    }
    return exact;
}
