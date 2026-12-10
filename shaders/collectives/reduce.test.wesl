// Generated from src/shaders/collectives/reduce.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};

import nibe_gpu::collectives::reduce::{
    reduce_max_f32,
    reduce_min_f32,
    reduce_product_f32,
    reduce_sum_f32
};

import nibe_gpu::collectives::reduce::{
    reduce_max_i32,
    reduce_min_i32,
    reduce_product_i32,
    reduce_sum_i32
};

import nibe_gpu::collectives::reduce::{
    reduce_max_u32,
    reduce_min_u32,
    reduce_product_u32,
    reduce_sum_u32
};

@expects(true)
fn test_reduce_sum_lane_indices_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // Closed-form reference, independent of the reduction tree.
    let expected = f32(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u);
    return reduce_sum_f32(f32(lane), ctx) == expected;
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let value = select(0.0, 1.0, lane < live);
    return reduce_sum_f32(value, ctx) == f32(live);
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let first = reduce_sum_f32(select(0.0, 1.0, lane < live), ctx);
    let second = reduce_sum_f32(first, ctx);
    return (first == f32(live)) & (second == f32(live * WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_sum_negative_values_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let expected = -f32(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u);
    return reduce_sum_f32(-f32(lane), ctx) == expected;
}

@expects(true)
fn test_reduce_sum_lane_indices_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // Closed-form reference, independent of the reduction tree.
    let expected = i32(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u);
    return reduce_sum_i32(i32(lane), ctx) == expected;
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let value = select(0i, 1i, lane < live);
    return reduce_sum_i32(value, ctx) == i32(live);
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let first = reduce_sum_i32(select(0i, 1i, lane < live), ctx);
    let second = reduce_sum_i32(first, ctx);
    return (first == i32(live)) & (second == i32(live * WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_sum_negative_values_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let expected = -i32(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u);
    return reduce_sum_i32(-i32(lane), ctx) == expected;
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_i32(ctx: WorkgroupContext) -> bool {
    // Sum in modular arithmetic; odd signed sizes retain the high bit.

    let expected_bits = (WORKGROUP_SIZE % 2u) * 2147483648u - WORKGROUP_SIZE;
    let expected = bitcast<i32>(expected_bits);

    return reduce_sum_i32(2147483647i, ctx) == expected;
}

@expects(true)
fn test_reduce_sum_lane_indices_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // Closed-form reference, independent of the reduction tree.
    let expected = u32(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u);
    return reduce_sum_u32(u32(lane), ctx) == expected;
}

@expects(true)
fn test_reduce_sum_inactive_lanes_add_zero_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let value = select(0u, 1u, lane < live);
    return reduce_sum_u32(value, ctx) == u32(live);
}

@expects(true)
fn test_reduce_sum_sequential_calls_reuse_scratch_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let first = reduce_sum_u32(select(0u, 1u, lane < live), ctx);
    let second = reduce_sum_u32(first, ctx);
    return (first == u32(live)) & (second == u32(live * WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_sum_integer_overflow_wraps_u32(ctx: WorkgroupContext) -> bool {
    // Sum in modular arithmetic; odd signed sizes retain the high bit.

    let expected = 0u - WORKGROUP_SIZE;

    return reduce_sum_u32(4294967295u, ctx) == expected;
}

@expects(true)
fn test_reduce_sum_mixed_types_reuse_shared_scratch(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // All three types share `ordinary scratch`; each call must leave it ready for the next.
    // Every total stays below 2^24, so the `f32` sum is exact.
    let lane_total = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    let float_sum = reduce_sum_f32(f32(lane), ctx);
    let unsigned_sum = reduce_sum_u32(2u * lane + 1u, ctx);
    let signed_sum = reduce_sum_i32(-i32(lane), ctx);
    return (float_sum == f32(lane_total)) & (unsigned_sum == 2u * lane_total + WORKGROUP_SIZE)
        & (signed_sum == -i32(lane_total));
}

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

@expects(true)
fn test_reduce_sum_single_lane_preserves_f32_bits(ctx: WorkgroupContext) -> bool {
    // For one lane, the sum must preserve a normal input's exact bits.
    // For subnormals, accept the original bits or either sign of zero;
    // for zero, accept either sign, as WGSL permits. This test calls the
    // reduction at larger workgroup sizes but checks its result only at size one.
    let patterns = array(0x3fc00000u, 0xc0300000u, 0x80000000u, 0x00000001u, 0x807fffffu);
    let normal = array(true, true, false, false, false);
    var exact = true;
    for(var i = 0u; i < 5u; i++) {
        let bits = bitcast<u32>(reduce_sum_f32(f32_from_bits(patterns[i]), ctx));
        let flushed = (bits == 0x00000000u) | (bits == 0x80000000u);
        let permitted = (bits == patterns[i]) | (!normal[i] & flushed);
        exact &= (WORKGROUP_SIZE != 1u) | permitted;
    }
    return exact;
}

@expects(vec2<bool>(true))
fn test_reduce_result_controls_loop_of_collectives(ctx: WorkgroupContext) -> vec2<bool> {
    // Each lane counts down from `min(ctx.index, 4) + 1`. The workgroup maximum
    // keeps all lanes in the loop until every countdown finishes, giving
    // `min(WORKGROUP_SIZE, 5)` rounds. The sum counts unfinished lanes each
    // round: `WORKGROUP_SIZE` in the first round, then one fewer per round.
    var remaining = min(ctx.index, 4u) + 1u;
    var rounds = 0u;
    var counted = 0u;
    loop {
        if reduce_max_u32(remaining, ctx) == 0u {
            break;
        }
        counted += reduce_sum_u32(select(0u, 1u, remaining > 0u), ctx);
        remaining -= min(remaining, 1u);
        rounds += 1u;
    }
    let expected_rounds = min(WORKGROUP_SIZE, 5u);
    return vec2(
            rounds == expected_rounds,
            counted
            == expected_rounds * WORKGROUP_SIZE - expected_rounds * (expected_rounds - 1u) / 2u,
        );
}

@expects(vec3<bool>(true))
fn test_reduce_result_controls_branch_around_collective(ctx: WorkgroupContext) -> vec3<bool> {
    // Lane indices have minimum `0` and maximum `WORKGROUP_SIZE - 1`.
    // Every lane must take the first branch and skip the second, so only
    // the first branch runs its reduction.
    var taken = 0u;
    if reduce_min_u32(ctx.index, ctx) == 0u {
        taken = reduce_sum_u32(2u, ctx);
    }
    var skipped = 7u;
    if reduce_max_u32(ctx.index, ctx) == WORKGROUP_SIZE {
        skipped = reduce_sum_u32(2u, ctx);
    }
    // Check that a later reduction can safely reuse scratch after these branches.
    let after = reduce_sum_u32(ctx.index, ctx);
    return vec3(
            taken == 2u * WORKGROUP_SIZE,
            skipped == 7u,
            after == WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u,
        );
}

@expects(true)
fn test_reduce_product_and_extrema_f32(ctx: WorkgroupContext) -> bool {
    // Include a logical tail of identities, and put the extrema in the last
    // invocation so partial final subgroups cannot silently lose them.
    let live_count = min(WORKGROUP_SIZE, 8u);
    let product = reduce_product_f32(select(1.0, 2.0, ctx.index < live_count), ctx);
    let value = f32(ctx.index + 1u);
    let minimum = reduce_min_f32(value, ctx);
    let maximum = reduce_max_f32(value, ctx);
    let repeated = reduce_sum_f32(minimum, ctx);
    return (product == f32(1u << live_count)) & (minimum == 1.0) & (maximum == f32(WORKGROUP_SIZE))
        & (repeated == f32(WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_product_and_extrema_i32(ctx: WorkgroupContext) -> bool {
    // Include a logical tail of identities, and put the extrema in the last
    // invocation so partial final subgroups cannot silently lose them.
    let live_count = min(WORKGROUP_SIZE, 8u);
    let product = reduce_product_i32(select(1i, 2i, ctx.index < live_count), ctx);
    let value = i32(ctx.index + 1u);
    let minimum = reduce_min_i32(value, ctx);
    let maximum = reduce_max_i32(value, ctx);
    let repeated = reduce_sum_i32(minimum, ctx);
    return (product == i32(1u << live_count)) & (minimum == 1i) & (maximum == i32(WORKGROUP_SIZE))
        & (repeated == i32(WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_product_and_extrema_u32(ctx: WorkgroupContext) -> bool {
    // Include a logical tail of identities, and put the extrema in the last
    // invocation so partial final subgroups cannot silently lose them.
    let live_count = min(WORKGROUP_SIZE, 8u);
    let product = reduce_product_u32(select(1u, 2u, ctx.index < live_count), ctx);
    let value = u32(ctx.index + 1u);
    let minimum = reduce_min_u32(value, ctx);
    let maximum = reduce_max_u32(value, ctx);
    let repeated = reduce_sum_u32(minimum, ctx);
    return (product == u32(1u << live_count)) & (minimum == 1u) & (maximum == u32(WORKGROUP_SIZE))
        & (repeated == u32(WORKGROUP_SIZE));
}

@expects(true)
fn test_reduce_sum_ignores_poisoned_scratch(ctx: WorkgroupContext) -> bool {
    // Poison every slot: stale or unused scratch must never enter the reduction.
    var correct = true;
    for(var repetition = 0u; repetition < 3u; repetition++) {
        scratch[ctx.index] = 0xffffffffu;
        workgroupBarrier();
        let sum = reduce_sum_u32(1u, ctx);
        correct &= sum == WORKGROUP_SIZE;
    }
    return correct;
}
