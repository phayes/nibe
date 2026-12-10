// Generated from src/shaders/collectives/scan_vector.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collectives::scan::{exclusive_scan_sum_i32, inclusive_scan_sum_u32};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec2f,
    exclusive_scan_min_vec2f,
    exclusive_scan_sum_vec2f,
    inclusive_scan_max_vec2f,
    inclusive_scan_min_vec2f,
    inclusive_scan_sum_vec2f
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec2i,
    exclusive_scan_min_vec2i,
    exclusive_scan_sum_vec2i,
    inclusive_scan_max_vec2i,
    inclusive_scan_min_vec2i,
    inclusive_scan_sum_vec2i
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec2u,
    exclusive_scan_min_vec2u,
    exclusive_scan_sum_vec2u,
    inclusive_scan_max_vec2u,
    inclusive_scan_min_vec2u,
    inclusive_scan_sum_vec2u
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec3f,
    exclusive_scan_min_vec3f,
    exclusive_scan_sum_vec3f,
    inclusive_scan_max_vec3f,
    inclusive_scan_min_vec3f,
    inclusive_scan_sum_vec3f
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec3i,
    exclusive_scan_min_vec3i,
    exclusive_scan_sum_vec3i,
    inclusive_scan_max_vec3i,
    inclusive_scan_min_vec3i,
    inclusive_scan_sum_vec3i
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec3u,
    exclusive_scan_min_vec3u,
    exclusive_scan_sum_vec3u,
    inclusive_scan_max_vec3u,
    inclusive_scan_min_vec3u,
    inclusive_scan_sum_vec3u
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec4f,
    exclusive_scan_min_vec4f,
    exclusive_scan_sum_vec4f,
    inclusive_scan_max_vec4f,
    inclusive_scan_min_vec4f,
    inclusive_scan_sum_vec4f
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec4i,
    exclusive_scan_min_vec4i,
    exclusive_scan_sum_vec4i,
    inclusive_scan_max_vec4i,
    inclusive_scan_min_vec4i,
    inclusive_scan_sum_vec4i
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_vec4u,
    exclusive_scan_min_vec4u,
    exclusive_scan_sum_vec4u,
    inclusive_scan_max_vec4u,
    inclusive_scan_min_vec4u,
    inclusive_scan_sum_vec4u
};

fn store4(slot: u32, value: vec4u) {
    scratch[4u * slot] = value.x;
    scratch[4u * slot + 1u] = value.y;
    scratch[4u * slot + 2u] = value.z;
    scratch[4u * slot + 3u] = value.w;
}
fn load4(slot: u32) -> vec4u {
    return vec4u(
            scratch[4u * slot],
            scratch[4u * slot + 1u],
            scratch[4u * slot + 2u],
            scratch[4u * slot + 3u],
        );
}

// Expected values are closed forms in `u32`. Every component total stays below
// 2^24 at the largest tested size of 1024 lanes, so the same values are exact
// in `f32`.

// Returns `n * (n - 1) / 2` modulo 2^32, the sum of `0` up to `n - 1`, without
// losing the high bit of the product. Returns `0` for `n` of `0` or `1`.
fn triangle(n: u32) -> u32 {
    if n % 2u == 0u {
        return (n / 2u) * (n - 1u);
    }
    return n * ((n - 1u) / 2u);
}

// Runs every scan of `vec2f` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec2f(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec2f(f32(shift));
    let summand = vec2f(f32(1u * lane + 0u), -f32(2u * lane + 1u)) + offset;
    let sum_through = inclusive_scan_sum_vec2f(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec2f(summand, scan_ctx);
    let value = vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset;
    let min_through = inclusive_scan_min_vec2f(value, scan_ctx);
    let min_before = exclusive_scan_min_vec2f(value, scan_ctx);
    let max_through = inclusive_scan_max_vec2f(value, scan_ctx);
    let max_before = exclusive_scan_max_vec2f(value, scan_ctx);
    return all(
            sum_through == vec2f(
                f32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -f32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
            ) + offset * f32(lane + 1u),
        ) & all(
            sum_before
            == vec2f(f32(1u * triangle(lane) + 0u * lane), -f32(2u * triangle(lane) + 1u * lane))
            + offset * f32(lane),
        ) & all(min_through == vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 10u)) + offset) & all(
            min_before == select(
                vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 10u)) + offset,
                vec2f(bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        )
        & all(max_through == vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset)
        & all(
            max_before == select(
                vec2f(f32(previous + 0u), -f32(WORKGROUP_SIZE - 1u - previous + 10u)) + offset,
                vec2f(-bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec2f(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec2f(lane, ctx, 0u) & every_scan_matches_vec2f(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec2f(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec2f(lane, shifted, 0u) & every_scan_matches_vec2f(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec2f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec2f(
            select(vec2f(0.0), vec2f(f32(1u * lane + 0u), -f32(2u * lane + 1u)), contributes),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2f(f32(lane + 0u), -f32(live - 1u - lane + 10u));
    let minimum =
        inclusive_scan_min_vec2f(select(vec2f(bitcast<f32>(0x7f7fffffu)), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec2f(
            select(vec2f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec2f(
                f32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -f32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec2f(f32(0u), -f32(live - 1u + 10u))) | none)
        & (all(maximum == vec2f(f32(last + 0u), -f32(live - 1u - last + 10u))) | none)
        & (all(minimum == vec2f(bitcast<f32>(0x7f7fffffu))) | !none)
        & (all(maximum == vec2f(-bitcast<f32>(0x7f7fffffu))) | !none);
}

// Runs every scan of `vec2i` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec2i(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec2i(i32(shift));
    let summand = vec2i(i32(1u * lane + 0u), -i32(2u * lane + 1u)) + offset;
    let sum_through = inclusive_scan_sum_vec2i(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec2i(summand, scan_ctx);
    let value = vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset;
    let min_through = inclusive_scan_min_vec2i(value, scan_ctx);
    let min_before = exclusive_scan_min_vec2i(value, scan_ctx);
    let max_through = inclusive_scan_max_vec2i(value, scan_ctx);
    let max_before = exclusive_scan_max_vec2i(value, scan_ctx);
    return all(
            sum_through == vec2i(
                i32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -i32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
            ) + offset * i32(lane + 1u),
        ) & all(
            sum_before
            == vec2i(i32(1u * triangle(lane) + 0u * lane), -i32(2u * triangle(lane) + 1u * lane))
            + offset * i32(lane),
        ) & all(min_through == vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 10u)) + offset) & all(
            min_before == select(
                vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 10u)) + offset,
                vec2i(2147483647i),
                first_lane,
            ),
        )
        & all(max_through == vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset)
        & all(
            max_before == select(
                vec2i(i32(previous + 0u), -i32(WORKGROUP_SIZE - 1u - previous + 10u)) + offset,
                vec2i((-2147483647i - 1i)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec2i(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec2i(lane, ctx, 0u) & every_scan_matches_vec2i(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec2i(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec2i(lane, shifted, 0u) & every_scan_matches_vec2i(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec2i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec2i(
            select(vec2i(0i), vec2i(i32(1u * lane + 0u), -i32(2u * lane + 1u)), contributes),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2i(i32(lane + 0u), -i32(live - 1u - lane + 10u));
    let minimum = inclusive_scan_min_vec2i(select(vec2i(2147483647i), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec2i(
            select(vec2i((-2147483647i - 1i)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec2i(
                i32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -i32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec2i(i32(0u), -i32(live - 1u + 10u))) | none)
        & (all(maximum == vec2i(i32(last + 0u), -i32(live - 1u - last + 10u))) | none)
        & (all(minimum == vec2i(2147483647i)) | !none)
        & (all(maximum == vec2i((-2147483647i - 1i))) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec2i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec2i(2147483647i) - vec2i(0i, 1i);
    let steps = vec2u(1u, 2u);

    let high_through = ((lane + 1u) % 2u) * 2147483648u;
    let high_before = (lane % 2u) * 2147483648u;

    let through = bitcast<vec2i>(vec2u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec2i>(vec2u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec2i(value, ctx);
    let exclusive = exclusive_scan_sum_vec2i(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Runs every scan of `vec2u` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec2u(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec2u(u32(shift));
    let summand = vec2u(u32(1u * lane + 0u), u32(2u * lane + 1u)) + offset;
    let sum_through = inclusive_scan_sum_vec2u(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec2u(summand, scan_ctx);
    let value = vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset;
    let min_through = inclusive_scan_min_vec2u(value, scan_ctx);
    let min_before = exclusive_scan_min_vec2u(value, scan_ctx);
    let max_through = inclusive_scan_max_vec2u(value, scan_ctx);
    let max_before = exclusive_scan_max_vec2u(value, scan_ctx);
    return all(
            sum_through == vec2u(
                u32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                u32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
            ) + offset * u32(lane + 1u),
        ) & all(
            sum_before
            == vec2u(u32(1u * triangle(lane) + 0u * lane), u32(2u * triangle(lane) + 1u * lane))
            + offset * u32(lane),
        ) & all(min_through == vec2u(u32(0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)) + offset)
        & all(
            min_before == select(
                vec2u(u32(0u), u32(WORKGROUP_SIZE - 1u - previous + 10u)) + offset,
                vec2u(4294967295u),
                first_lane,
            ),
        ) & all(max_through == vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u + 10u)) + offset)
        & all(
            max_before == select(
                vec2u(u32(previous + 0u), u32(WORKGROUP_SIZE - 1u + 10u)) + offset,
                vec2u(0u),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec2u(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec2u(lane, ctx, 0u) & every_scan_matches_vec2u(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec2u(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec2u(lane, shifted, 0u) & every_scan_matches_vec2u(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec2u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec2u(
            select(vec2u(0u), vec2u(u32(1u * lane + 0u), u32(2u * lane + 1u)), contributes),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2u(u32(lane + 0u), u32(live - 1u - lane + 10u));
    let minimum = inclusive_scan_min_vec2u(select(vec2u(4294967295u), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec2u(select(vec2u(0u), value, contributes), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec2u(
                u32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                u32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec2u(u32(0u), u32(live - 1u - last + 10u))) | none)
        & (all(maximum == vec2u(u32(last + 0u), u32(live - 1u + 10u))) | none)
        & (all(minimum == vec2u(4294967295u)) | !none) & (all(maximum == vec2u(0u)) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec2u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec2u(4294967295u) - vec2u(0u, 1u);
    let steps = vec2u(1u, 2u);

    let high_through = 0u;
    let high_before = 0u;

    let through = bitcast<vec2u>(vec2u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec2u>(vec2u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec2u(value, ctx);
    let exclusive = exclusive_scan_sum_vec2u(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Runs every scan of `vec3f` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec3f(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec3f(f32(shift));
    let summand = vec3f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u)) + offset;
    let sum_through = inclusive_scan_sum_vec3f(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec3f(summand, scan_ctx);
    let value = vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 20u))
        + offset;
    let min_through = inclusive_scan_min_vec3f(value, scan_ctx);
    let min_before = exclusive_scan_min_vec3f(value, scan_ctx);
    let max_through = inclusive_scan_max_vec3f(value, scan_ctx);
    let max_before = exclusive_scan_max_vec3f(value, scan_ctx);
    return all(
            sum_through == vec3f(
                f32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -f32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                f32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
            ) + offset * f32(lane + 1u),
        ) & all(
            sum_before == vec3f(
                f32(1u * triangle(lane) + 0u * lane),
                -f32(2u * triangle(lane) + 1u * lane),
                f32(3u * triangle(lane) + 2u * lane),
            ) + offset * f32(lane),
        ) & all(
            min_through
            == vec3f(f32(0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 20u)) + offset,
        ) & all(
            min_before == select(
                vec3f(f32(0u), f32(WORKGROUP_SIZE - 1u - previous + 10u), -f32(previous + 20u))
                + offset,
                vec3f(bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        ) & all(
            max_through
            == vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u + 10u), -f32(20u)) + offset,
        ) & all(
            max_before == select(
                vec3f(f32(previous + 0u), f32(WORKGROUP_SIZE - 1u + 10u), -f32(20u)) + offset,
                vec3f(-bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec3f(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec3f(lane, ctx, 0u) & every_scan_matches_vec3f(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec3f(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec3f(lane, shifted, 0u) & every_scan_matches_vec3f(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec3f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec3f(
            select(
                vec3f(0.0),
                vec3f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u)),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3f(f32(lane + 0u), f32(live - 1u - lane + 10u), -f32(lane + 20u));
    let minimum =
        inclusive_scan_min_vec3f(select(vec3f(bitcast<f32>(0x7f7fffffu)), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec3f(
            select(vec3f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec3f(
                f32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -f32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                f32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec3f(f32(0u), f32(live - 1u - last + 10u), -f32(last + 20u))) | none)
        & (all(maximum == vec3f(f32(last + 0u), f32(live - 1u + 10u), -f32(20u))) | none)
        & (all(minimum == vec3f(bitcast<f32>(0x7f7fffffu))) | !none)
        & (all(maximum == vec3f(-bitcast<f32>(0x7f7fffffu))) | !none);
}

// Runs every scan of `vec3i` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec3i(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec3i(i32(shift));
    let summand = vec3i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u)) + offset;
    let sum_through = inclusive_scan_sum_vec3i(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec3i(summand, scan_ctx);
    let value = vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 20u))
        + offset;
    let min_through = inclusive_scan_min_vec3i(value, scan_ctx);
    let min_before = exclusive_scan_min_vec3i(value, scan_ctx);
    let max_through = inclusive_scan_max_vec3i(value, scan_ctx);
    let max_before = exclusive_scan_max_vec3i(value, scan_ctx);
    return all(
            sum_through == vec3i(
                i32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -i32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                i32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
            ) + offset * i32(lane + 1u),
        ) & all(
            sum_before == vec3i(
                i32(1u * triangle(lane) + 0u * lane),
                -i32(2u * triangle(lane) + 1u * lane),
                i32(3u * triangle(lane) + 2u * lane),
            ) + offset * i32(lane),
        ) & all(
            min_through
            == vec3i(i32(0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 20u)) + offset,
        ) & all(
            min_before == select(
                vec3i(i32(0u), i32(WORKGROUP_SIZE - 1u - previous + 10u), -i32(previous + 20u))
                + offset,
                vec3i(2147483647i),
                first_lane,
            ),
        ) & all(
            max_through
            == vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u + 10u), -i32(20u)) + offset,
        ) & all(
            max_before == select(
                vec3i(i32(previous + 0u), i32(WORKGROUP_SIZE - 1u + 10u), -i32(20u)) + offset,
                vec3i((-2147483647i - 1i)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec3i(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec3i(lane, ctx, 0u) & every_scan_matches_vec3i(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec3i(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec3i(lane, shifted, 0u) & every_scan_matches_vec3i(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec3i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec3i(
            select(
                vec3i(0i),
                vec3i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u)),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3i(i32(lane + 0u), i32(live - 1u - lane + 10u), -i32(lane + 20u));
    let minimum = inclusive_scan_min_vec3i(select(vec3i(2147483647i), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec3i(
            select(vec3i((-2147483647i - 1i)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec3i(
                i32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -i32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                i32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec3i(i32(0u), i32(live - 1u - last + 10u), -i32(last + 20u))) | none)
        & (all(maximum == vec3i(i32(last + 0u), i32(live - 1u + 10u), -i32(20u))) | none)
        & (all(minimum == vec3i(2147483647i)) | !none)
        & (all(maximum == vec3i((-2147483647i - 1i))) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec3i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec3i(2147483647i) - vec3i(0i, 1i, 2i);
    let steps = vec3u(1u, 2u, 3u);

    let high_through = ((lane + 1u) % 2u) * 2147483648u;
    let high_before = (lane % 2u) * 2147483648u;

    let through = bitcast<vec3i>(vec3u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec3i>(vec3u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec3i(value, ctx);
    let exclusive = exclusive_scan_sum_vec3i(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Runs every scan of `vec3u` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec3u(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec3u(u32(shift));
    let summand = vec3u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u)) + offset;
    let sum_through = inclusive_scan_sum_vec3u(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec3u(summand, scan_ctx);
    let value = vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u))
        + offset;
    let min_through = inclusive_scan_min_vec3u(value, scan_ctx);
    let min_before = exclusive_scan_min_vec3u(value, scan_ctx);
    let max_through = inclusive_scan_max_vec3u(value, scan_ctx);
    let max_before = exclusive_scan_max_vec3u(value, scan_ctx);
    return all(
            sum_through == vec3u(
                u32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                u32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                u32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
            ) + offset * u32(lane + 1u),
        ) & all(
            sum_before == vec3u(
                u32(1u * triangle(lane) + 0u * lane),
                u32(2u * triangle(lane) + 1u * lane),
                u32(3u * triangle(lane) + 2u * lane),
            ) + offset * u32(lane),
        ) & all(
            min_through == vec3u(u32(0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(20u)) + offset,
        ) & all(
            min_before == select(
                vec3u(u32(0u), u32(WORKGROUP_SIZE - 1u - previous + 10u), u32(20u)) + offset,
                vec3u(4294967295u),
                first_lane,
            ),
        ) & all(
            max_through
            == vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u + 10u), u32(lane + 20u)) + offset,
        ) & all(
            max_before == select(
                vec3u(u32(previous + 0u), u32(WORKGROUP_SIZE - 1u + 10u), u32(previous + 20u))
                + offset,
                vec3u(0u),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec3u(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec3u(lane, ctx, 0u) & every_scan_matches_vec3u(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec3u(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec3u(lane, shifted, 0u) & every_scan_matches_vec3u(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec3u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec3u(
            select(
                vec3u(0u),
                vec3u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u)),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3u(u32(lane + 0u), u32(live - 1u - lane + 10u), u32(lane + 20u));
    let minimum = inclusive_scan_min_vec3u(select(vec3u(4294967295u), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec3u(select(vec3u(0u), value, contributes), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec3u(
                u32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                u32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                u32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
            ),
        ) & (all(minimum == vec3u(u32(0u), u32(live - 1u - last + 10u), u32(20u))) | none)
        & (all(maximum == vec3u(u32(last + 0u), u32(live - 1u + 10u), u32(last + 20u))) | none)
        & (all(minimum == vec3u(4294967295u)) | !none) & (all(maximum == vec3u(0u)) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec3u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec3u(4294967295u) - vec3u(0u, 1u, 2u);
    let steps = vec3u(1u, 2u, 3u);

    let high_through = 0u;
    let high_before = 0u;

    let through = bitcast<vec3u>(vec3u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec3u>(vec3u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec3u(value, ctx);
    let exclusive = exclusive_scan_sum_vec3u(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Runs every scan of `vec4f` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec4f(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec4f(f32(shift));
    let summand =
        vec4f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u), -f32(4u * lane + 3u))
        + offset;
    let sum_through = inclusive_scan_sum_vec4f(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec4f(summand, scan_ctx);
    let value = vec4f(
            f32(lane + 0u),
            f32(WORKGROUP_SIZE - 1u - lane + 10u),
            f32(lane + 20u),
            -f32(WORKGROUP_SIZE - 1u - lane + 30u),
        ) + offset;
    let min_through = inclusive_scan_min_vec4f(value, scan_ctx);
    let min_before = exclusive_scan_min_vec4f(value, scan_ctx);
    let max_through = inclusive_scan_max_vec4f(value, scan_ctx);
    let max_before = exclusive_scan_max_vec4f(value, scan_ctx);
    return all(
            sum_through == vec4f(
                f32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -f32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                f32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
                -f32(4u * triangle((lane + 1u)) + 3u * (lane + 1u)),
            ) + offset * f32(lane + 1u),
        ) & all(
            sum_before == vec4f(
                f32(1u * triangle(lane) + 0u * lane),
                -f32(2u * triangle(lane) + 1u * lane),
                f32(3u * triangle(lane) + 2u * lane),
                -f32(4u * triangle(lane) + 3u * lane),
            ) + offset * f32(lane),
        ) & all(
            min_through == vec4f(
                f32(0u),
                f32(WORKGROUP_SIZE - 1u - lane + 10u),
                f32(20u),
                -f32(WORKGROUP_SIZE - 1u + 30u),
            ) + offset,
        ) & all(
            min_before == select(
                vec4f(
                    f32(0u),
                    f32(WORKGROUP_SIZE - 1u - previous + 10u),
                    f32(20u),
                    -f32(WORKGROUP_SIZE - 1u + 30u),
                ) + offset,
                vec4f(bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        ) & all(
            max_through == vec4f(
                f32(lane + 0u),
                f32(WORKGROUP_SIZE - 1u + 10u),
                f32(lane + 20u),
                -f32(WORKGROUP_SIZE - 1u - lane + 30u),
            ) + offset,
        ) & all(
            max_before == select(
                vec4f(
                    f32(previous + 0u),
                    f32(WORKGROUP_SIZE - 1u + 10u),
                    f32(previous + 20u),
                    -f32(WORKGROUP_SIZE - 1u - previous + 30u),
                ) + offset,
                vec4f(-bitcast<f32>(0x7f7fffffu)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec4f(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec4f(lane, ctx, 0u) & every_scan_matches_vec4f(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec4f(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec4f(lane, shifted, 0u) & every_scan_matches_vec4f(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec4f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec4f(
            select(
                vec4f(0.0),
                vec4f(
                    f32(1u * lane + 0u),
                    -f32(2u * lane + 1u),
                    f32(3u * lane + 2u),
                    -f32(4u * lane + 3u),
                ),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4f(
            f32(lane + 0u),
            f32(live - 1u - lane + 10u),
            f32(lane + 20u),
            -f32(live - 1u - lane + 30u),
        );
    let minimum =
        inclusive_scan_min_vec4f(select(vec4f(bitcast<f32>(0x7f7fffffu)), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec4f(
            select(vec4f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec4f(
                f32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -f32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                f32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
                -f32(4u * triangle(min(lane + 1u, live)) + 3u * min(lane + 1u, live)),
            ),
        ) & (all(
                minimum
                == vec4f(f32(0u), f32(live - 1u - last + 10u), f32(20u), -f32(live - 1u + 30u)),
            ) | none) & (all(
                maximum == vec4f(
                    f32(last + 0u),
                    f32(live - 1u + 10u),
                    f32(last + 20u),
                    -f32(live - 1u - last + 30u),
                ),
            ) | none) & (all(minimum == vec4f(bitcast<f32>(0x7f7fffffu))) | !none)
        & (all(maximum == vec4f(-bitcast<f32>(0x7f7fffffu))) | !none);
}

// Runs every scan of `vec4i` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec4i(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec4i(i32(shift));
    let summand =
        vec4i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u), -i32(4u * lane + 3u))
        + offset;
    let sum_through = inclusive_scan_sum_vec4i(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec4i(summand, scan_ctx);
    let value = vec4i(
            i32(lane + 0u),
            i32(WORKGROUP_SIZE - 1u - lane + 10u),
            i32(lane + 20u),
            -i32(WORKGROUP_SIZE - 1u - lane + 30u),
        ) + offset;
    let min_through = inclusive_scan_min_vec4i(value, scan_ctx);
    let min_before = exclusive_scan_min_vec4i(value, scan_ctx);
    let max_through = inclusive_scan_max_vec4i(value, scan_ctx);
    let max_before = exclusive_scan_max_vec4i(value, scan_ctx);
    return all(
            sum_through == vec4i(
                i32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                -i32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                i32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
                -i32(4u * triangle((lane + 1u)) + 3u * (lane + 1u)),
            ) + offset * i32(lane + 1u),
        ) & all(
            sum_before == vec4i(
                i32(1u * triangle(lane) + 0u * lane),
                -i32(2u * triangle(lane) + 1u * lane),
                i32(3u * triangle(lane) + 2u * lane),
                -i32(4u * triangle(lane) + 3u * lane),
            ) + offset * i32(lane),
        ) & all(
            min_through == vec4i(
                i32(0u),
                i32(WORKGROUP_SIZE - 1u - lane + 10u),
                i32(20u),
                -i32(WORKGROUP_SIZE - 1u + 30u),
            ) + offset,
        ) & all(
            min_before == select(
                vec4i(
                    i32(0u),
                    i32(WORKGROUP_SIZE - 1u - previous + 10u),
                    i32(20u),
                    -i32(WORKGROUP_SIZE - 1u + 30u),
                ) + offset,
                vec4i(2147483647i),
                first_lane,
            ),
        ) & all(
            max_through == vec4i(
                i32(lane + 0u),
                i32(WORKGROUP_SIZE - 1u + 10u),
                i32(lane + 20u),
                -i32(WORKGROUP_SIZE - 1u - lane + 30u),
            ) + offset,
        ) & all(
            max_before == select(
                vec4i(
                    i32(previous + 0u),
                    i32(WORKGROUP_SIZE - 1u + 10u),
                    i32(previous + 20u),
                    -i32(WORKGROUP_SIZE - 1u - previous + 30u),
                ) + offset,
                vec4i((-2147483647i - 1i)),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec4i(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec4i(lane, ctx, 0u) & every_scan_matches_vec4i(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec4i(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec4i(lane, shifted, 0u) & every_scan_matches_vec4i(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec4i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec4i(
            select(
                vec4i(0i),
                vec4i(
                    i32(1u * lane + 0u),
                    -i32(2u * lane + 1u),
                    i32(3u * lane + 2u),
                    -i32(4u * lane + 3u),
                ),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4i(
            i32(lane + 0u),
            i32(live - 1u - lane + 10u),
            i32(lane + 20u),
            -i32(live - 1u - lane + 30u),
        );
    let minimum = inclusive_scan_min_vec4i(select(vec4i(2147483647i), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec4i(
            select(vec4i((-2147483647i - 1i)), value, contributes),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec4i(
                i32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                -i32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                i32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
                -i32(4u * triangle(min(lane + 1u, live)) + 3u * min(lane + 1u, live)),
            ),
        ) & (all(
                minimum
                == vec4i(i32(0u), i32(live - 1u - last + 10u), i32(20u), -i32(live - 1u + 30u)),
            ) | none) & (all(
                maximum == vec4i(
                    i32(last + 0u),
                    i32(live - 1u + 10u),
                    i32(last + 20u),
                    -i32(live - 1u - last + 30u),
                ),
            ) | none) & (all(minimum == vec4i(2147483647i)) | !none)
        & (all(maximum == vec4i((-2147483647i - 1i))) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec4i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec4i(2147483647i) - vec4i(0i, 1i, 2i, 3i);
    let steps = vec4u(1u, 2u, 3u, 4u);

    let high_through = ((lane + 1u) % 2u) * 2147483648u;
    let high_before = (lane % 2u) * 2147483648u;

    let through = bitcast<vec4i>(vec4u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec4i>(vec4u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec4i(value, ctx);
    let exclusive = exclusive_scan_sum_vec4i(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Runs every scan of `vec4u` with `scan_ctx` and checks each lane
// against closed forms. Every input component is raised by `shift`, so calls
// with different shifts have different results. Results at most lanes depend
// on lane `0`, which lies in another subgroup for most lanes of a large
// workgroup.
fn every_scan_matches_vec4u(lane: u32, scan_ctx: WorkgroupContext, shift: u32) -> bool {
    let first_lane = lane == 0u;
    let previous = lane - min(lane, 1u);
    let offset = vec4u(u32(shift));
    let summand =
        vec4u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u), u32(4u * lane + 3u))
        + offset;
    let sum_through = inclusive_scan_sum_vec4u(summand, scan_ctx);
    let sum_before = exclusive_scan_sum_vec4u(summand, scan_ctx);
    let value = vec4u(
            u32(lane + 0u),
            u32(WORKGROUP_SIZE - 1u - lane + 10u),
            u32(lane + 20u),
            u32(WORKGROUP_SIZE - 1u - lane + 30u),
        ) + offset;
    let min_through = inclusive_scan_min_vec4u(value, scan_ctx);
    let min_before = exclusive_scan_min_vec4u(value, scan_ctx);
    let max_through = inclusive_scan_max_vec4u(value, scan_ctx);
    let max_before = exclusive_scan_max_vec4u(value, scan_ctx);
    return all(
            sum_through == vec4u(
                u32(1u * triangle((lane + 1u)) + 0u * (lane + 1u)),
                u32(2u * triangle((lane + 1u)) + 1u * (lane + 1u)),
                u32(3u * triangle((lane + 1u)) + 2u * (lane + 1u)),
                u32(4u * triangle((lane + 1u)) + 3u * (lane + 1u)),
            ) + offset * u32(lane + 1u),
        ) & all(
            sum_before == vec4u(
                u32(1u * triangle(lane) + 0u * lane),
                u32(2u * triangle(lane) + 1u * lane),
                u32(3u * triangle(lane) + 2u * lane),
                u32(4u * triangle(lane) + 3u * lane),
            ) + offset * u32(lane),
        ) & all(
            min_through == vec4u(
                u32(0u),
                u32(WORKGROUP_SIZE - 1u - lane + 10u),
                u32(20u),
                u32(WORKGROUP_SIZE - 1u - lane + 30u),
            ) + offset,
        ) & all(
            min_before == select(
                vec4u(
                    u32(0u),
                    u32(WORKGROUP_SIZE - 1u - previous + 10u),
                    u32(20u),
                    u32(WORKGROUP_SIZE - 1u - previous + 30u),
                ) + offset,
                vec4u(4294967295u),
                first_lane,
            ),
        ) & all(
            max_through == vec4u(
                u32(lane + 0u),
                u32(WORKGROUP_SIZE - 1u + 10u),
                u32(lane + 20u),
                u32(WORKGROUP_SIZE - 1u + 30u),
            ) + offset,
        ) & all(
            max_before == select(
                vec4u(
                    u32(previous + 0u),
                    u32(WORKGROUP_SIZE - 1u + 10u),
                    u32(previous + 20u),
                    u32(WORKGROUP_SIZE - 1u + 30u),
                ) + offset,
                vec4u(0u),
                first_lane,
            ),
        );
}

@expects(true)
fn test_scan_components_vec4u(ctx: WorkgroupContext) -> bool {
    // The second call checks scratch reuse; its inputs differ, so a stale
    // result from the first call fails it.
    let lane = ctx.index;
    return every_scan_matches_vec4u(lane, ctx, 0u) & every_scan_matches_vec4u(lane, ctx, 7u);
}

@expects(true)
fn test_scan_out_of_order_subgroups_give_correct_results_vec4u(ctx: WorkgroupContext) -> bool {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // scans must still be correct, and so must later calls with the true
    // context.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    return every_scan_matches_vec4u(lane, shifted, 0u) & every_scan_matches_vec4u(lane, ctx, 5u);
}

@expects(true)
fn test_scan_inactive_lanes_pass_identity_vec4u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, so their results repeat the
    // result of the last contributing lane.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let last = min(lane, live - min(live, 1u));
    let sum = inclusive_scan_sum_vec4u(
            select(
                vec4u(0u),
                vec4u(
                    u32(1u * lane + 0u),
                    u32(2u * lane + 1u),
                    u32(3u * lane + 2u),
                    u32(4u * lane + 3u),
                ),
                contributes,
            ),
            ctx,
        );
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4u(
            u32(lane + 0u),
            u32(live - 1u - lane + 10u),
            u32(lane + 20u),
            u32(live - 1u - lane + 30u),
        );
    let minimum = inclusive_scan_min_vec4u(select(vec4u(4294967295u), value, contributes), ctx);
    let maximum = inclusive_scan_max_vec4u(select(vec4u(0u), value, contributes), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return all(
            sum == vec4u(
                u32(1u * triangle(min(lane + 1u, live)) + 0u * min(lane + 1u, live)),
                u32(2u * triangle(min(lane + 1u, live)) + 1u * min(lane + 1u, live)),
                u32(3u * triangle(min(lane + 1u, live)) + 2u * min(lane + 1u, live)),
                u32(4u * triangle(min(lane + 1u, live)) + 3u * min(lane + 1u, live)),
            ),
        ) & (all(
                minimum == vec4u(
                    u32(0u),
                    u32(live - 1u - last + 10u),
                    u32(20u),
                    u32(live - 1u - last + 30u),
                ),
            ) | none) & (all(
                maximum == vec4u(
                    u32(last + 0u),
                    u32(live - 1u + 10u),
                    u32(last + 20u),
                    u32(live - 1u + 30u),
                ),
            ) | none) & (all(minimum == vec4u(4294967295u)) | !none)
        & (all(maximum == vec4u(0u)) | !none);
}

@expects(true)
fn test_scan_sum_integer_overflow_wraps_vec4u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let lane = ctx.index;
    let value = vec4u(4294967295u) - vec4u(0u, 1u, 2u, 3u);
    let steps = vec4u(1u, 2u, 3u, 4u);

    let high_through = 0u;
    let high_before = 0u;

    let through = bitcast<vec4u>(vec4u(high_through) - (lane + 1u) * steps);
    let before = bitcast<vec4u>(vec4u(high_before) - lane * steps);
    let inclusive = inclusive_scan_sum_vec4u(value, ctx);
    let exclusive = exclusive_scan_sum_vec4u(value, ctx);
    return all(inclusive == through) & all(exclusive == before);
}

// Fills `vector scratch` with a marker, runs one vector scan with `scan_ctx`, and
// returns whether its last slot changed. `scan` picks the scan:
// `0` for `inclusive_scan_sum_vec2u`, `1` for `inclusive_scan_max_vec3i` and
// `2` for `exclusive_scan_min_vec4f`. Pass the same `scan` on every lane.
//
// The workgroup path writes every slot. The subgroup path writes one slot per
// subgroup, from slot `0`. A subgroup has at least 4 lanes, so the last slot
// keeps its marker on the subgroup path in a workgroup of 2 or more lanes.
fn vector_scan_rewrites_probe(lane: u32, scan_ctx: WorkgroupContext, scan: u32) -> bool {
    let marker = vec4u(0xa5a5a5a5u);
    store4(lane, marker);
    workgroupBarrier();
    switch scan {
        case 1u { _ = inclusive_scan_max_vec3i(vec3i(i32(lane)), scan_ctx); }
        case 2u { _ = exclusive_scan_min_vec4f(vec4f(f32(lane)), scan_ctx); }
        default { _ = inclusive_scan_sum_vec2u(vec2u(1u, 2u), scan_ctx); }
    }
    let rewritten = any(load4(WORKGROUP_SIZE - 1u) != marker);
    workgroupBarrier();
    return rewritten;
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
fn test_scan_vector_sum_out_of_order_subgroups_use_workgroup_path(ctx: WorkgroupContext) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path. Vector minimums and
    // maximums only reach their subgroup path above 128 lanes.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = vector_scan_rewrites_probe(lane, shifted, 0u) | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_vec2u(lane, shifted, 3u);
}

@expects(true)
fn test_scan_vector_max_out_of_order_subgroups_use_workgroup_path(ctx: WorkgroupContext) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path. Vector minimums and
    // maximums only reach their subgroup path above 128 lanes.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = vector_scan_rewrites_probe(lane, shifted, 1u) | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_vec2u(lane, shifted, 3u);
}

@expects(true)
fn test_scan_vector_min_exclusive_out_of_order_subgroups_use_workgroup_path(
    ctx: WorkgroupContext,
) -> bool {
    // This scan is the first collective call, so it must detect the shifted
    // subgroup IDs itself and take the workgroup path. Vector minimums and
    // maximums only reach their subgroup path above 128 lanes.
    let lane = ctx.index;
    let shifted = shift_subgroups(ctx);
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = vector_scan_rewrites_probe(lane, shifted, 2u) | (WORKGROUP_SIZE == 1u);
    return workgroup_path & every_scan_matches_vec2u(lane, shifted, 3u);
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
fn test_scan_vector_uses_subgroups_when_lanes_are_in_order(ids: LayoutContext) -> bool {
    // Vector scans must take the subgroup path exactly when every lane's
    // `subgroup_invocation_id` places it at its `ctx.index`.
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
    let workgroup_path = vector_scan_rewrites_probe(lane, ctx, 0u);
    let max_workgroup_path = vector_scan_rewrites_probe(lane, ctx, 1u);
    let min_workgroup_path = vector_scan_rewrites_probe(lane, ctx, 2u);
    let correct = every_scan_matches_vec2u(lane, ctx, 0u) & every_scan_matches_vec4f(lane, ctx, 3u);
    // Vector minimums and maximums use subgroups only above 128 lanes.
    let expect_extrema_workgroup_path = expect_workgroup_path
        | ((WORKGROUP_SIZE > 1u) & (WORKGROUP_SIZE <= 128u));
    return (workgroup_path == expect_workgroup_path)
        & (max_workgroup_path == expect_extrema_workgroup_path)
        & (min_workgroup_path == expect_extrema_workgroup_path) & correct;
}

@expects(true)
fn test_scan_vector_and_scalar_reuse_scratch(ctx: WorkgroupContext) -> bool {
    // Alternate scalar and vector scans, which use different banks.
    let lane = ctx.index;
    let first = inclusive_scan_sum_vec3i(vec3i(1i, -2i, 3i), ctx);
    let count = inclusive_scan_sum_u32(1u, ctx);
    let second = exclusive_scan_sum_vec4u(vec4u(1u, 2u, 3u, 4u), ctx);
    let signed = exclusive_scan_sum_i32(-1i, ctx);
    let third = exclusive_scan_max_vec2f(vec2f(f32(lane), -f32(lane)), ctx);
    let n = i32(lane + 1u);
    return all(first == vec3i(n, -2i * n, 3i * n)) & (count == lane + 1u)
        & all(second == vec4u(1u, 2u, 3u, 4u) * lane) & (signed == -i32(lane)) & all(
            third == select(
                vec2f(f32(lane - min(lane, 1u)), 0.0),
                vec2f(-bitcast<f32>(0x7f7fffffu)),
                lane == 0u,
            ),
        );
}

@expects(true)
fn test_scan_vector_ignores_poisoned_scratch(ctx: WorkgroupContext) -> bool {
    // Poison all four words of every slot, including the words that two- and
    // three-component values leave unused.
    let lane = ctx.index;
    var correct = true;
    for(var repetition = 0u; repetition < 3u; repetition++) {
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(exclusive_scan_sum_vec2u(vec2u(1u, 2u), ctx) == vec2u(1u, 2u) * lane);
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(
                inclusive_scan_sum_vec3u(vec3u(1u, 2u, 3u), ctx) == vec3u(1u, 2u, 3u) * (lane + 1u),
            );
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(
                exclusive_scan_max_vec3u(vec3u(lane, 1u, 2u), ctx)
                == select(vec3u(lane - min(lane, 1u), 1u, 2u), vec3u(0u), lane == 0u),
            );
    }
    return correct;
}
