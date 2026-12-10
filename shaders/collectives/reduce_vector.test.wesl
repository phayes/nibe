// Generated from src/shaders/collectives/reduce_vector.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import nibe_gpu::collectives::reduce::{reduce_max_vec2f, reduce_min_vec2f, reduce_sum_vec2f};

import nibe_gpu::collectives::reduce::{reduce_max_vec2i, reduce_min_vec2i, reduce_sum_vec2i};

import nibe_gpu::collectives::reduce::{reduce_max_vec2u, reduce_min_vec2u, reduce_sum_vec2u};

import nibe_gpu::collectives::reduce::{reduce_max_vec3f, reduce_min_vec3f, reduce_sum_vec3f};

import nibe_gpu::collectives::reduce::{reduce_max_vec3i, reduce_min_vec3i, reduce_sum_vec3i};

import nibe_gpu::collectives::reduce::{reduce_max_vec3u, reduce_min_vec3u, reduce_sum_vec3u};

import nibe_gpu::collectives::reduce::{reduce_max_vec4f, reduce_min_vec4f, reduce_sum_vec4f};

import nibe_gpu::collectives::reduce::{reduce_max_vec4i, reduce_min_vec4i, reduce_sum_vec4i};

import nibe_gpu::collectives::reduce::{reduce_max_vec4u, reduce_min_vec4u, reduce_sum_vec4u};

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

@expects(true)
fn test_reduce_sum_components_vec2f(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec2f(vec2f(f32(1u * lane + 0u), -f32(2u * lane + 1u)), ctx);
    return all(
            sum == vec2f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec2f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(vec2f(0.0), vec2f(f32(1u * lane + 0u), -f32(2u * lane + 1u)), lane < live);
    let sum = reduce_sum_vec2f(value, ctx);
    return all(sum == vec2f(f32(1u * lane_total + 0u * live), -f32(2u * lane_total + 1u * live)));
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec2f(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec2f(vec2f(f32(1u * lane + 0u), -f32(2u * lane + 1u)), ctx);
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec2f(
            vec2f(f32(1u * (lane + 1u) + 0u), -f32(2u * (lane + 1u) + 1u)),
            ctx,
        );
    return all(
            first == vec2f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec2f(
                f32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -f32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_min_max_components_vec2f(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 10u));
    let minimum = reduce_min_vec2f(value, ctx);
    let maximum = reduce_max_vec2f(value, ctx);
    let minimum_again = reduce_min_vec2f(value, ctx);
    let maximum_again = reduce_max_vec2f(value, ctx);
    let expected_min = vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 10u));
    let expected_max = vec2f(f32(WORKGROUP_SIZE - 1u + 0u), -f32(10u));
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec2f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2f(f32(lane + 0u), -f32(live - 1u - lane + 10u));
    let minimum = reduce_min_vec2f(
            select(vec2f(bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let maximum = reduce_max_vec2f(
            select(vec2f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let empty_min = reduce_min_vec2f(vec2f(bitcast<f32>(0x7f7fffffu)), ctx);
    let empty_max = reduce_max_vec2f(vec2f(-bitcast<f32>(0x7f7fffffu)), ctx);
    let expected_min = vec2f(f32(0u), -f32(live - 1u + 10u));
    let expected_max = vec2f(f32(live - 1u + 0u), -f32(10u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec2f(bitcast<f32>(0x7f7fffffu)))
        & all(empty_max == vec2f(-bitcast<f32>(0x7f7fffffu)));
}

@expects(true)
fn test_reduce_sum_components_vec2i(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec2i(vec2i(i32(1u * lane + 0u), -i32(2u * lane + 1u)), ctx);
    return all(
            sum == vec2i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec2i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(vec2i(0i), vec2i(i32(1u * lane + 0u), -i32(2u * lane + 1u)), lane < live);
    let sum = reduce_sum_vec2i(value, ctx);
    return all(sum == vec2i(i32(1u * lane_total + 0u * live), -i32(2u * lane_total + 1u * live)));
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec2i(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec2i(vec2i(i32(1u * lane + 0u), -i32(2u * lane + 1u)), ctx);
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec2i(
            vec2i(i32(1u * (lane + 1u) + 0u), -i32(2u * (lane + 1u) + 1u)),
            ctx,
        );
    return all(
            first == vec2i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec2i(
                i32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -i32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec2i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec2i(2147483647i) - vec2i(0i, 1i);

    let high = (WORKGROUP_SIZE % 2u) * 2147483648u;

    let expected = bitcast<vec2i>(vec2u(high) - WORKGROUP_SIZE * vec2u(1u, 2u));
    return all(reduce_sum_vec2i(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec2i(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 10u));
    let minimum = reduce_min_vec2i(value, ctx);
    let maximum = reduce_max_vec2i(value, ctx);
    let minimum_again = reduce_min_vec2i(value, ctx);
    let maximum_again = reduce_max_vec2i(value, ctx);
    let expected_min = vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 10u));
    let expected_max = vec2i(i32(WORKGROUP_SIZE - 1u + 0u), -i32(10u));
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec2i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2i(i32(lane + 0u), -i32(live - 1u - lane + 10u));
    let minimum = reduce_min_vec2i(select(vec2i(2147483647i), value, contributes), ctx);
    let maximum = reduce_max_vec2i(select(vec2i((-2147483647i - 1i)), value, contributes), ctx);
    let empty_min = reduce_min_vec2i(vec2i(2147483647i), ctx);
    let empty_max = reduce_max_vec2i(vec2i((-2147483647i - 1i)), ctx);
    let expected_min = vec2i(i32(0u), -i32(live - 1u + 10u));
    let expected_max = vec2i(i32(live - 1u + 0u), -i32(10u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec2i(2147483647i)) & all(empty_max == vec2i((-2147483647i - 1i)));
}

@expects(true)
fn test_reduce_sum_components_vec2u(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec2u(vec2u(u32(1u * lane + 0u), u32(2u * lane + 1u)), ctx);
    return all(
            sum == vec2u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec2u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(vec2u(0u), vec2u(u32(1u * lane + 0u), u32(2u * lane + 1u)), lane < live);
    let sum = reduce_sum_vec2u(value, ctx);
    return all(sum == vec2u(u32(1u * lane_total + 0u * live), u32(2u * lane_total + 1u * live)));
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec2u(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec2u(vec2u(u32(1u * lane + 0u), u32(2u * lane + 1u)), ctx);
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec2u(
            vec2u(u32(1u * (lane + 1u) + 0u), u32(2u * (lane + 1u) + 1u)),
            ctx,
        );
    return all(
            first == vec2u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec2u(
                u32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                u32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec2u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec2u(4294967295u) - vec2u(0u, 1u);

    let high = 0u;

    let expected = bitcast<vec2u>(vec2u(high) - WORKGROUP_SIZE * vec2u(1u, 2u));
    return all(reduce_sum_vec2u(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec2u(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u));
    let minimum = reduce_min_vec2u(value, ctx);
    let maximum = reduce_max_vec2u(value, ctx);
    let minimum_again = reduce_min_vec2u(value, ctx);
    let maximum_again = reduce_max_vec2u(value, ctx);
    let expected_min = vec2u(u32(0u), u32(10u));
    let expected_max = vec2u(u32(WORKGROUP_SIZE - 1u + 0u), u32(WORKGROUP_SIZE - 1u + 10u));
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec2u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec2u(u32(lane + 0u), u32(live - 1u - lane + 10u));
    let minimum = reduce_min_vec2u(select(vec2u(4294967295u), value, contributes), ctx);
    let maximum = reduce_max_vec2u(select(vec2u(0u), value, contributes), ctx);
    let empty_min = reduce_min_vec2u(vec2u(4294967295u), ctx);
    let empty_max = reduce_max_vec2u(vec2u(0u), ctx);
    let expected_min = vec2u(u32(0u), u32(10u));
    let expected_max = vec2u(u32(live - 1u + 0u), u32(live - 1u + 10u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec2u(4294967295u)) & all(empty_max == vec2u(0u));
}

@expects(true)
fn test_reduce_sum_components_vec3f(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec3f(
            vec3f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u)),
            ctx,
        );
    return all(
            sum == vec3f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
                f32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec3f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec3f(0.0),
            vec3f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u)),
            lane < live,
        );
    let sum = reduce_sum_vec3f(value, ctx);
    return all(
            sum == vec3f(
                f32(1u * lane_total + 0u * live),
                -f32(2u * lane_total + 1u * live),
                f32(3u * lane_total + 2u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec3f(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec3f(
            vec3f(f32(1u * lane + 0u), -f32(2u * lane + 1u), f32(3u * lane + 2u)),
            ctx,
        );
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec3f(
            vec3f(
                f32(1u * (lane + 1u) + 0u),
                -f32(2u * (lane + 1u) + 1u),
                f32(3u * (lane + 1u) + 2u),
            ),
            ctx,
        );
    return all(
            first == vec3f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
                f32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec3f(
                f32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -f32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                f32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_min_max_components_vec3f(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 20u));
    let minimum = reduce_min_vec3f(value, ctx);
    let maximum = reduce_max_vec3f(value, ctx);
    let minimum_again = reduce_min_vec3f(value, ctx);
    let maximum_again = reduce_max_vec3f(value, ctx);
    let expected_min = vec3f(f32(0u), f32(10u), -f32(WORKGROUP_SIZE - 1u + 20u));
    let expected_max = vec3f(
            f32(WORKGROUP_SIZE - 1u + 0u),
            f32(WORKGROUP_SIZE - 1u + 10u),
            -f32(20u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec3f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3f(f32(lane + 0u), f32(live - 1u - lane + 10u), -f32(lane + 20u));
    let minimum = reduce_min_vec3f(
            select(vec3f(bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let maximum = reduce_max_vec3f(
            select(vec3f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let empty_min = reduce_min_vec3f(vec3f(bitcast<f32>(0x7f7fffffu)), ctx);
    let empty_max = reduce_max_vec3f(vec3f(-bitcast<f32>(0x7f7fffffu)), ctx);
    let expected_min = vec3f(f32(0u), f32(10u), -f32(live - 1u + 20u));
    let expected_max = vec3f(f32(live - 1u + 0u), f32(live - 1u + 10u), -f32(20u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec3f(bitcast<f32>(0x7f7fffffu)))
        & all(empty_max == vec3f(-bitcast<f32>(0x7f7fffffu)));
}

@expects(true)
fn test_reduce_sum_components_vec3i(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec3i(
            vec3i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u)),
            ctx,
        );
    return all(
            sum == vec3i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
                i32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec3i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec3i(0i),
            vec3i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u)),
            lane < live,
        );
    let sum = reduce_sum_vec3i(value, ctx);
    return all(
            sum == vec3i(
                i32(1u * lane_total + 0u * live),
                -i32(2u * lane_total + 1u * live),
                i32(3u * lane_total + 2u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec3i(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec3i(
            vec3i(i32(1u * lane + 0u), -i32(2u * lane + 1u), i32(3u * lane + 2u)),
            ctx,
        );
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec3i(
            vec3i(
                i32(1u * (lane + 1u) + 0u),
                -i32(2u * (lane + 1u) + 1u),
                i32(3u * (lane + 1u) + 2u),
            ),
            ctx,
        );
    return all(
            first == vec3i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
                i32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec3i(
                i32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -i32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                i32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec3i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec3i(2147483647i) - vec3i(0i, 1i, 2i);

    let high = (WORKGROUP_SIZE % 2u) * 2147483648u;

    let expected = bitcast<vec3i>(vec3u(high) - WORKGROUP_SIZE * vec3u(1u, 2u, 3u));
    return all(reduce_sum_vec3i(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec3i(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 20u));
    let minimum = reduce_min_vec3i(value, ctx);
    let maximum = reduce_max_vec3i(value, ctx);
    let minimum_again = reduce_min_vec3i(value, ctx);
    let maximum_again = reduce_max_vec3i(value, ctx);
    let expected_min = vec3i(i32(0u), i32(10u), -i32(WORKGROUP_SIZE - 1u + 20u));
    let expected_max = vec3i(
            i32(WORKGROUP_SIZE - 1u + 0u),
            i32(WORKGROUP_SIZE - 1u + 10u),
            -i32(20u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec3i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3i(i32(lane + 0u), i32(live - 1u - lane + 10u), -i32(lane + 20u));
    let minimum = reduce_min_vec3i(select(vec3i(2147483647i), value, contributes), ctx);
    let maximum = reduce_max_vec3i(select(vec3i((-2147483647i - 1i)), value, contributes), ctx);
    let empty_min = reduce_min_vec3i(vec3i(2147483647i), ctx);
    let empty_max = reduce_max_vec3i(vec3i((-2147483647i - 1i)), ctx);
    let expected_min = vec3i(i32(0u), i32(10u), -i32(live - 1u + 20u));
    let expected_max = vec3i(i32(live - 1u + 0u), i32(live - 1u + 10u), -i32(20u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec3i(2147483647i)) & all(empty_max == vec3i((-2147483647i - 1i)));
}

@expects(true)
fn test_reduce_sum_components_vec3u(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec3u(
            vec3u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u)),
            ctx,
        );
    return all(
            sum == vec3u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
                u32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec3u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec3u(0u),
            vec3u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u)),
            lane < live,
        );
    let sum = reduce_sum_vec3u(value, ctx);
    return all(
            sum == vec3u(
                u32(1u * lane_total + 0u * live),
                u32(2u * lane_total + 1u * live),
                u32(3u * lane_total + 2u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec3u(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first =
        reduce_sum_vec3u(vec3u(u32(1u * lane + 0u), u32(2u * lane + 1u), u32(3u * lane + 2u)), ctx);
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec3u(
            vec3u(
                u32(1u * (lane + 1u) + 0u),
                u32(2u * (lane + 1u) + 1u),
                u32(3u * (lane + 1u) + 2u),
            ),
            ctx,
        );
    return all(
            first == vec3u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
                u32(3u * lane_total + 2u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec3u(
                u32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                u32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                u32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec3u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec3u(4294967295u) - vec3u(0u, 1u, 2u);

    let high = 0u;

    let expected = bitcast<vec3u>(vec3u(high) - WORKGROUP_SIZE * vec3u(1u, 2u, 3u));
    return all(reduce_sum_vec3u(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec3u(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u));
    let minimum = reduce_min_vec3u(value, ctx);
    let maximum = reduce_max_vec3u(value, ctx);
    let minimum_again = reduce_min_vec3u(value, ctx);
    let maximum_again = reduce_max_vec3u(value, ctx);
    let expected_min = vec3u(u32(0u), u32(10u), u32(20u));
    let expected_max = vec3u(
            u32(WORKGROUP_SIZE - 1u + 0u),
            u32(WORKGROUP_SIZE - 1u + 10u),
            u32(WORKGROUP_SIZE - 1u + 20u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec3u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec3u(u32(lane + 0u), u32(live - 1u - lane + 10u), u32(lane + 20u));
    let minimum = reduce_min_vec3u(select(vec3u(4294967295u), value, contributes), ctx);
    let maximum = reduce_max_vec3u(select(vec3u(0u), value, contributes), ctx);
    let empty_min = reduce_min_vec3u(vec3u(4294967295u), ctx);
    let empty_max = reduce_max_vec3u(vec3u(0u), ctx);
    let expected_min = vec3u(u32(0u), u32(10u), u32(20u));
    let expected_max = vec3u(u32(live - 1u + 0u), u32(live - 1u + 10u), u32(live - 1u + 20u));
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec3u(4294967295u)) & all(empty_max == vec3u(0u));
}

@expects(true)
fn test_reduce_sum_components_vec4f(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec4f(
            vec4f(
                f32(1u * lane + 0u),
                -f32(2u * lane + 1u),
                f32(3u * lane + 2u),
                -f32(4u * lane + 3u),
            ),
            ctx,
        );
    return all(
            sum == vec4f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
                f32(3u * lane_total + 2u * WORKGROUP_SIZE),
                -f32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec4f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec4f(0.0),
            vec4f(
                f32(1u * lane + 0u),
                -f32(2u * lane + 1u),
                f32(3u * lane + 2u),
                -f32(4u * lane + 3u),
            ),
            lane < live,
        );
    let sum = reduce_sum_vec4f(value, ctx);
    return all(
            sum == vec4f(
                f32(1u * lane_total + 0u * live),
                -f32(2u * lane_total + 1u * live),
                f32(3u * lane_total + 2u * live),
                -f32(4u * lane_total + 3u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec4f(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec4f(
            vec4f(
                f32(1u * lane + 0u),
                -f32(2u * lane + 1u),
                f32(3u * lane + 2u),
                -f32(4u * lane + 3u),
            ),
            ctx,
        );
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec4f(
            vec4f(
                f32(1u * (lane + 1u) + 0u),
                -f32(2u * (lane + 1u) + 1u),
                f32(3u * (lane + 1u) + 2u),
                -f32(4u * (lane + 1u) + 3u),
            ),
            ctx,
        );
    return all(
            first == vec4f(
                f32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -f32(2u * lane_total + 1u * WORKGROUP_SIZE),
                f32(3u * lane_total + 2u * WORKGROUP_SIZE),
                -f32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec4f(
                f32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -f32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                f32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
                -f32(4u * (lane_total + WORKGROUP_SIZE) + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_min_max_components_vec4f(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec4f(
            f32(lane + 0u),
            f32(WORKGROUP_SIZE - 1u - lane + 10u),
            f32(lane + 20u),
            -f32(WORKGROUP_SIZE - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4f(value, ctx);
    let maximum = reduce_max_vec4f(value, ctx);
    let minimum_again = reduce_min_vec4f(value, ctx);
    let maximum_again = reduce_max_vec4f(value, ctx);
    let expected_min = vec4f(f32(0u), f32(10u), f32(20u), -f32(WORKGROUP_SIZE - 1u + 30u));
    let expected_max = vec4f(
            f32(WORKGROUP_SIZE - 1u + 0u),
            f32(WORKGROUP_SIZE - 1u + 10u),
            f32(WORKGROUP_SIZE - 1u + 20u),
            -f32(30u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec4f(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4f(
            f32(lane + 0u),
            f32(live - 1u - lane + 10u),
            f32(lane + 20u),
            -f32(live - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4f(
            select(vec4f(bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let maximum = reduce_max_vec4f(
            select(vec4f(-bitcast<f32>(0x7f7fffffu)), value, contributes),
            ctx,
        );
    let empty_min = reduce_min_vec4f(vec4f(bitcast<f32>(0x7f7fffffu)), ctx);
    let empty_max = reduce_max_vec4f(vec4f(-bitcast<f32>(0x7f7fffffu)), ctx);
    let expected_min = vec4f(f32(0u), f32(10u), f32(20u), -f32(live - 1u + 30u));
    let expected_max = vec4f(
            f32(live - 1u + 0u),
            f32(live - 1u + 10u),
            f32(live - 1u + 20u),
            -f32(30u),
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec4f(bitcast<f32>(0x7f7fffffu)))
        & all(empty_max == vec4f(-bitcast<f32>(0x7f7fffffu)));
}

@expects(true)
fn test_reduce_sum_components_vec4i(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec4i(
            vec4i(
                i32(1u * lane + 0u),
                -i32(2u * lane + 1u),
                i32(3u * lane + 2u),
                -i32(4u * lane + 3u),
            ),
            ctx,
        );
    return all(
            sum == vec4i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
                i32(3u * lane_total + 2u * WORKGROUP_SIZE),
                -i32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec4i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec4i(0i),
            vec4i(
                i32(1u * lane + 0u),
                -i32(2u * lane + 1u),
                i32(3u * lane + 2u),
                -i32(4u * lane + 3u),
            ),
            lane < live,
        );
    let sum = reduce_sum_vec4i(value, ctx);
    return all(
            sum == vec4i(
                i32(1u * lane_total + 0u * live),
                -i32(2u * lane_total + 1u * live),
                i32(3u * lane_total + 2u * live),
                -i32(4u * lane_total + 3u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec4i(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec4i(
            vec4i(
                i32(1u * lane + 0u),
                -i32(2u * lane + 1u),
                i32(3u * lane + 2u),
                -i32(4u * lane + 3u),
            ),
            ctx,
        );
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec4i(
            vec4i(
                i32(1u * (lane + 1u) + 0u),
                -i32(2u * (lane + 1u) + 1u),
                i32(3u * (lane + 1u) + 2u),
                -i32(4u * (lane + 1u) + 3u),
            ),
            ctx,
        );
    return all(
            first == vec4i(
                i32(1u * lane_total + 0u * WORKGROUP_SIZE),
                -i32(2u * lane_total + 1u * WORKGROUP_SIZE),
                i32(3u * lane_total + 2u * WORKGROUP_SIZE),
                -i32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec4i(
                i32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                -i32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                i32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
                -i32(4u * (lane_total + WORKGROUP_SIZE) + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec4i(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec4i(2147483647i) - vec4i(0i, 1i, 2i, 3i);

    let high = (WORKGROUP_SIZE % 2u) * 2147483648u;

    let expected = bitcast<vec4i>(vec4u(high) - WORKGROUP_SIZE * vec4u(1u, 2u, 3u, 4u));
    return all(reduce_sum_vec4i(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec4i(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec4i(
            i32(lane + 0u),
            i32(WORKGROUP_SIZE - 1u - lane + 10u),
            i32(lane + 20u),
            -i32(WORKGROUP_SIZE - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4i(value, ctx);
    let maximum = reduce_max_vec4i(value, ctx);
    let minimum_again = reduce_min_vec4i(value, ctx);
    let maximum_again = reduce_max_vec4i(value, ctx);
    let expected_min = vec4i(i32(0u), i32(10u), i32(20u), -i32(WORKGROUP_SIZE - 1u + 30u));
    let expected_max = vec4i(
            i32(WORKGROUP_SIZE - 1u + 0u),
            i32(WORKGROUP_SIZE - 1u + 10u),
            i32(WORKGROUP_SIZE - 1u + 20u),
            -i32(30u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec4i(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4i(
            i32(lane + 0u),
            i32(live - 1u - lane + 10u),
            i32(lane + 20u),
            -i32(live - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4i(select(vec4i(2147483647i), value, contributes), ctx);
    let maximum = reduce_max_vec4i(select(vec4i((-2147483647i - 1i)), value, contributes), ctx);
    let empty_min = reduce_min_vec4i(vec4i(2147483647i), ctx);
    let empty_max = reduce_max_vec4i(vec4i((-2147483647i - 1i)), ctx);
    let expected_min = vec4i(i32(0u), i32(10u), i32(20u), -i32(live - 1u + 30u));
    let expected_max = vec4i(
            i32(live - 1u + 0u),
            i32(live - 1u + 10u),
            i32(live - 1u + 20u),
            -i32(30u),
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec4i(2147483647i)) & all(empty_max == vec4i((-2147483647i - 1i)));
}

@expects(true)
fn test_reduce_sum_components_vec4u(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let sum = reduce_sum_vec4u(
            vec4u(
                u32(1u * lane + 0u),
                u32(2u * lane + 1u),
                u32(3u * lane + 2u),
                u32(4u * lane + 3u),
            ),
            ctx,
        );
    return all(
            sum == vec4u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
                u32(3u * lane_total + 2u * WORKGROUP_SIZE),
                u32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_vec4u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let lane_total = live * (live - min(live, 1u)) / 2u;
    let value = select(
            vec4u(0u),
            vec4u(
                u32(1u * lane + 0u),
                u32(2u * lane + 1u),
                u32(3u * lane + 2u),
                u32(4u * lane + 3u),
            ),
            lane < live,
        );
    let sum = reduce_sum_vec4u(value, ctx);
    return all(
            sum == vec4u(
                u32(1u * lane_total + 0u * live),
                u32(2u * lane_total + 1u * live),
                u32(3u * lane_total + 2u * live),
                u32(4u * lane_total + 3u * live),
            ),
        );
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_vec4u(ctx: WorkgroupContext) -> bool {
    // Repeated vector sums, with a scalar sum between them, reuse scratch.
    let lane = ctx.index;
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let first = reduce_sum_vec4u(
            vec4u(
                u32(1u * lane + 0u),
                u32(2u * lane + 1u),
                u32(3u * lane + 2u),
                u32(4u * lane + 3u),
            ),
            ctx,
        );
    let count = reduce_sum_u32(1u, ctx);
    // The second call's inputs use `lane + 1`, so its total differs and a stale
    // result from the first call fails.
    let second = reduce_sum_vec4u(
            vec4u(
                u32(1u * (lane + 1u) + 0u),
                u32(2u * (lane + 1u) + 1u),
                u32(3u * (lane + 1u) + 2u),
                u32(4u * (lane + 1u) + 3u),
            ),
            ctx,
        );
    return all(
            first == vec4u(
                u32(1u * lane_total + 0u * WORKGROUP_SIZE),
                u32(2u * lane_total + 1u * WORKGROUP_SIZE),
                u32(3u * lane_total + 2u * WORKGROUP_SIZE),
                u32(4u * lane_total + 3u * WORKGROUP_SIZE),
            ),
        ) & (count == WORKGROUP_SIZE) & all(
            second == vec4u(
                u32(1u * (lane_total + WORKGROUP_SIZE) + 0u * WORKGROUP_SIZE),
                u32(2u * (lane_total + WORKGROUP_SIZE) + 1u * WORKGROUP_SIZE),
                u32(3u * (lane_total + WORKGROUP_SIZE) + 2u * WORKGROUP_SIZE),
                u32(4u * (lane_total + WORKGROUP_SIZE) + 3u * WORKGROUP_SIZE),
            ),
        );
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_vec4u(ctx: WorkgroupContext) -> bool {
    // Component `k` adds `max - k` on every lane. Modulo 2^32, `n * (max - k)`
    // is `-n * (k + 1)` for `u32`, and `n * 2^31 - n * (k + 1)` for `i32`.
    let value = vec4u(4294967295u) - vec4u(0u, 1u, 2u, 3u);

    let high = 0u;

    let expected = bitcast<vec4u>(vec4u(high) - WORKGROUP_SIZE * vec4u(1u, 2u, 3u, 4u));
    return all(reduce_sum_vec4u(value, ctx) == expected);
}

@expects(true)
fn test_reduce_min_max_components_vec4u(ctx: WorkgroupContext) -> bool {
    // Repeat each extremum to check scratch reuse.
    let lane = ctx.index;
    let value = vec4u(
            u32(lane + 0u),
            u32(WORKGROUP_SIZE - 1u - lane + 10u),
            u32(lane + 20u),
            u32(WORKGROUP_SIZE - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4u(value, ctx);
    let maximum = reduce_max_vec4u(value, ctx);
    let minimum_again = reduce_min_vec4u(value, ctx);
    let maximum_again = reduce_max_vec4u(value, ctx);
    let expected_min = vec4u(u32(0u), u32(10u), u32(20u), u32(30u));
    let expected_max = vec4u(
            u32(WORKGROUP_SIZE - 1u + 0u),
            u32(WORKGROUP_SIZE - 1u + 10u),
            u32(WORKGROUP_SIZE - 1u + 20u),
            u32(WORKGROUP_SIZE - 1u + 30u),
        );
    return all(minimum == expected_min) & all(maximum == expected_max)
        & all(minimum_again == expected_min) & all(maximum_again == expected_max);
}

@expects(true)
fn test_reduce_min_max_identity_padding_vec4u(ctx: WorkgroupContext) -> bool {
    // The last three lanes pass the identity, which must not win any component.
    // When every lane passes it, the result is the identity.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    // Inputs are `extrema_input` with `live` in place of `WORKGROUP_SIZE`.
    let value = vec4u(
            u32(lane + 0u),
            u32(live - 1u - lane + 10u),
            u32(lane + 20u),
            u32(live - 1u - lane + 30u),
        );
    let minimum = reduce_min_vec4u(select(vec4u(4294967295u), value, contributes), ctx);
    let maximum = reduce_max_vec4u(select(vec4u(0u), value, contributes), ctx);
    let empty_min = reduce_min_vec4u(vec4u(4294967295u), ctx);
    let empty_max = reduce_max_vec4u(vec4u(0u), ctx);
    let expected_min = vec4u(u32(0u), u32(10u), u32(20u), u32(30u));
    let expected_max = vec4u(
            u32(live - 1u + 0u),
            u32(live - 1u + 10u),
            u32(live - 1u + 20u),
            u32(live - 1u + 30u),
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return (all(minimum == expected_min) | none) & (all(maximum == expected_max) | none)
        & all(empty_min == vec4u(4294967295u)) & all(empty_max == vec4u(0u));
}

@expects(vec2<bool>(true))
fn test_reduce_vector_result_controls_branch_around_collective(
    ctx: WorkgroupContext,
) -> vec2<bool> {
    // Only the first branch's condition holds on every lane.
    let lane = ctx.index;
    let bounds = reduce_max_vec2u(vec2u(lane, 7u), ctx);
    var taken = 0u;
    if bounds.y == 7u {
        taken = reduce_sum_vec3u(vec3u(1u, 2u, 3u), ctx).z;
    }
    var skipped = 5u;
    if bounds.x == WORKGROUP_SIZE {
        skipped = reduce_sum_vec3u(vec3u(1u, 2u, 3u), ctx).z;
    }
    return vec2(taken == 3u * WORKGROUP_SIZE, skipped == 5u);
}

@expects(true)
fn test_reduce_vector_ignores_poisoned_scratch(ctx: WorkgroupContext) -> bool {
    // Poison all four words of every slot, including the words that two- and
    // three-component values leave unused.
    let lane = ctx.index;
    var correct = true;
    for(var repetition = 0u; repetition < 3u; repetition++) {
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(reduce_sum_vec2u(vec2u(1u, 2u), ctx) == vec2u(1u, 2u) * WORKGROUP_SIZE);
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(
                reduce_sum_vec3u(vec3u(1u, 2u, 3u), ctx) == vec3u(1u, 2u, 3u) * WORKGROUP_SIZE,
            );
        store4(lane, vec4u(0xffffffffu));
        workgroupBarrier();
        correct &= all(
                reduce_min_vec4u(vec4u(lane + 1u, 2u, 3u, 4u), ctx) == vec4u(1u, 2u, 3u, 4u),
            );
    }
    return correct;
}
