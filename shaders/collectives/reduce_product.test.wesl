// Generated from src/shaders/collectives/reduce_product.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

import nibe_gpu::collectives::reduce::reduce_product_f32;

import nibe_gpu::collectives::reduce::reduce_product_i32;

import nibe_gpu::collectives::reduce::reduce_product_u32;

@expects(true)
fn test_product_factors_and_padding_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // At most eight twos; all remaining lanes supply the multiplicative identity.
    let count = min(WORKGROUP_SIZE, 8u);
    let value = select(1.0, 2.0, lane < count);
    let result = reduce_product_f32(value, ctx);
    let all_padding = reduce_product_f32(1.0, ctx);
    return (result == f32(1u << count)) & (all_padding == 1.0);
}

@expects(true)
fn test_product_last_lane_and_reuse_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // The final lane exercises the unpaired branch for odd workgroup sizes.
    let value = select(1.0, 3.0, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_product_f32(value, ctx);
    let second = reduce_product_f32(select(1.0, 0.0, lane == WORKGROUP_SIZE - 1u), ctx);
    let third = reduce_product_f32(value, ctx);
    return (first == 3.0) & (second == 0.0) & (third == first);
}

@expects(true)
fn test_product_negative_factors_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let expected = select(1.0, -1.0, WORKGROUP_SIZE % 2u == 1u);
    return reduce_product_f32(-1.0, ctx) == expected;
}

@expects(true)
fn test_product_binary_fractions_f32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // Exactly representable fractions and intermediate products at every size.
    let count = min(WORKGROUP_SIZE, 8u);
    let result = reduce_product_f32(select(1.0, 0.5, lane < count), ctx);
    return result == 1.0 / f32(1u << count);
}

@expects(true)
fn test_product_factors_and_padding_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // At most eight twos; all remaining lanes supply the multiplicative identity.
    let count = min(WORKGROUP_SIZE, 8u);
    let value = select(1i, 2i, lane < count);
    let result = reduce_product_i32(value, ctx);
    let all_padding = reduce_product_i32(1i, ctx);
    return (result == i32(1u << count)) & (all_padding == 1i);
}

@expects(true)
fn test_product_last_lane_and_reuse_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // The final lane exercises the unpaired branch for odd workgroup sizes.
    let value = select(1i, 3i, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_product_i32(value, ctx);
    let second = reduce_product_i32(select(1i, 0i, lane == WORKGROUP_SIZE - 1u), ctx);
    let third = reduce_product_i32(value, ctx);
    return (first == 3i) & (second == 0i) & (third == first);
}

@expects(true)
fn test_product_negative_factors_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let expected = select(1i, -1i, WORKGROUP_SIZE % 2u == 1u);
    return reduce_product_i32(-1i, ctx) == expected;
}

@expects(true)
fn test_product_overflow_wraps_i32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // (2^32 - 1)^n is 1 for even n and 2^32 - 1 for odd n, modulo 2^32.
    let value = bitcast<i32>(4294967295u);
    let expected = select(1i, value, WORKGROUP_SIZE % 2u == 1u);
    let first = reduce_product_i32(value, ctx);
    // Repeated high-bit factors also exercise signed overflow beyond `-1 * -1`.
    let high = bitcast<i32>(2147483648u);
    let second = reduce_product_i32(high, ctx);
    return (first == expected) & (second == select(0i, high, WORKGROUP_SIZE == 1u));
}

@expects(true)
fn test_product_factors_and_padding_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // At most eight twos; all remaining lanes supply the multiplicative identity.
    let count = min(WORKGROUP_SIZE, 8u);
    let value = select(1u, 2u, lane < count);
    let result = reduce_product_u32(value, ctx);
    let all_padding = reduce_product_u32(1u, ctx);
    return (result == u32(1u << count)) & (all_padding == 1u);
}

@expects(true)
fn test_product_last_lane_and_reuse_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // The final lane exercises the unpaired branch for odd workgroup sizes.
    let value = select(1u, 3u, lane == WORKGROUP_SIZE - 1u);
    let first = reduce_product_u32(value, ctx);
    let second = reduce_product_u32(select(1u, 0u, lane == WORKGROUP_SIZE - 1u), ctx);
    let third = reduce_product_u32(value, ctx);
    return (first == 3u) & (second == 0u) & (third == first);
}

@expects(true)
fn test_product_overflow_wraps_u32(ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    // (2^32 - 1)^n is 1 for even n and 2^32 - 1 for odd n, modulo 2^32.
    let value = bitcast<u32>(4294967295u);
    let expected = select(1u, value, WORKGROUP_SIZE % 2u == 1u);
    let first = reduce_product_u32(value, ctx);
    // Repeated high-bit factors also exercise signed overflow beyond `-1 * -1`.
    let high = bitcast<u32>(2147483648u);
    let second = reduce_product_u32(high, ctx);
    return (first == expected) & (second == select(0u, high, WORKGROUP_SIZE == 1u));
}
