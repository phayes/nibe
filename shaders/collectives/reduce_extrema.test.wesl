// Generated from src/shaders/collectives/reduce_extrema.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

import nibe_gpu::collectives::reduce::{reduce_max_f32, reduce_min_f32};

import nibe_gpu::collectives::reduce::{reduce_max_i32, reduce_min_i32};

import nibe_gpu::collectives::reduce::{reduce_max_u32, reduce_min_u32};

@expects(true)
fn test_min_lane_order_and_reuse_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_min_f32(f32(lane), ctx);
    let second = reduce_min_f32(f32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = 0.0;
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_min_extremes_and_padding_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(
            bitcast<f32>(0x7f7fffffu),
            -bitcast<f32>(0x7f7fffffu),
            lane == WORKGROUP_SIZE - 1u,
        );
    let first = reduce_min_f32(value, ctx);
    let empty = reduce_min_f32(bitcast<f32>(0x7f7fffffu), ctx);
    let repeated = reduce_min_f32(value, ctx);
    return (first == -bitcast<f32>(0x7f7fffffu)) & (empty == bitcast<f32>(0x7f7fffffu))
        & (repeated == first);
}

@expects(true)
fn test_min_negative_values_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -f32(lane + 1u);
    let expected = -f32(WORKGROUP_SIZE);
    return reduce_min_f32(value, ctx) == expected;
}

@expects(true)
fn test_min_signed_zero_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    return reduce_min_f32(select(0.0, -0.0, lane % 2u == 1u), ctx) == 0.0;
}

@expects(true)
fn test_min_lane_order_and_reuse_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_min_i32(i32(lane), ctx);
    let second = reduce_min_i32(i32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = 0i;
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_min_extremes_and_padding_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(2147483647i, (-2147483647i - 1i), lane == WORKGROUP_SIZE - 1u);
    let first = reduce_min_i32(value, ctx);
    let empty = reduce_min_i32(2147483647i, ctx);
    let repeated = reduce_min_i32(value, ctx);
    return (first == (-2147483647i - 1i)) & (empty == 2147483647i) & (repeated == first);
}

@expects(true)
fn test_min_negative_values_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -i32(lane + 1u);
    let expected = -i32(WORKGROUP_SIZE);
    return reduce_min_i32(value, ctx) == expected;
}

@expects(true)
fn test_min_lane_order_and_reuse_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_min_u32(u32(lane), ctx);
    let second = reduce_min_u32(u32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = 0u;
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_min_extremes_and_padding_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(4294967295u, 0u, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_min_u32(value, ctx);
    let empty = reduce_min_u32(4294967295u, ctx);
    let repeated = reduce_min_u32(value, ctx);
    return (first == 0u) & (empty == 4294967295u) & (repeated == first);
}

@expects(true)
fn test_max_lane_order_and_reuse_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_max_f32(f32(lane), ctx);
    let second = reduce_max_f32(f32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = f32(WORKGROUP_SIZE - 1u);
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_max_extremes_and_padding_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(
            -bitcast<f32>(0x7f7fffffu),
            bitcast<f32>(0x7f7fffffu),
            lane == WORKGROUP_SIZE - 1u,
        );
    let first = reduce_max_f32(value, ctx);
    let empty = reduce_max_f32(-bitcast<f32>(0x7f7fffffu), ctx);
    let repeated = reduce_max_f32(value, ctx);
    return (first == bitcast<f32>(0x7f7fffffu)) & (empty == -bitcast<f32>(0x7f7fffffu))
        & (repeated == first);
}

@expects(true)
fn test_max_negative_values_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -f32(lane + 1u);
    let expected = -1.0;
    return reduce_max_f32(value, ctx) == expected;
}

@expects(true)
fn test_max_signed_zero_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    return reduce_max_f32(select(0.0, -0.0, lane % 2u == 1u), ctx) == 0.0;
}

@expects(true)
fn test_max_lane_order_and_reuse_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_max_i32(i32(lane), ctx);
    let second = reduce_max_i32(i32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = i32(WORKGROUP_SIZE - 1u);
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_max_extremes_and_padding_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select((-2147483647i - 1i), 2147483647i, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_max_i32(value, ctx);
    let empty = reduce_max_i32((-2147483647i - 1i), ctx);
    let repeated = reduce_max_i32(value, ctx);
    return (first == 2147483647i) & (empty == (-2147483647i - 1i)) & (repeated == first);
}

@expects(true)
fn test_max_negative_values_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = -i32(lane + 1u);
    let expected = -1i;
    return reduce_max_i32(value, ctx) == expected;
}

@expects(true)
fn test_max_lane_order_and_reuse_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let first = reduce_max_u32(u32(lane), ctx);
    let second = reduce_max_u32(u32(WORKGROUP_SIZE - 1u - lane), ctx);
    let expected = u32(WORKGROUP_SIZE - 1u);
    return (first == expected) & (second == expected);
}

@expects(true)
fn test_max_extremes_and_padding_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let value = select(0u, 4294967295u, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_max_u32(value, ctx);
    let empty = reduce_max_u32(0u, ctx);
    let repeated = reduce_max_u32(value, ctx);
    return (first == 4294967295u) & (empty == 0u) & (repeated == first);
}
