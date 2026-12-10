// Generated from src/shaders/collectives/reduce_bitwise.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import nibe_gpu::collectives::reduce::{reduce_and_i32, reduce_or_i32, reduce_xor_i32};

import nibe_gpu::collectives::reduce::{reduce_and_u32, reduce_or_u32, reduce_xor_u32};

// Returns the bits lane `lane` contributes in the marker tests: bit 0 for lane
// `0`, bit 8 for the middle lane, and bit 31 for the last lane. Lanes that hold
// several of these positions in small workgroups contribute each bit.
fn marker_bits(lane: u32) -> u32 {
    let first = select(0u, 0x00000001u, lane == 0u);
    let middle = select(0u, 0x00000100u, lane == WORKGROUP_SIZE / 2u);
    let last = select(0u, 0x80000000u, lane == WORKGROUP_SIZE - 1u);
    return first | middle | last;
}

@expects(vec3<bool>(true))
fn test_reduce_bitwise_lane_numbers_i32(ctx: WorkgroupContext) -> vec3<bool> {
    // Lane `i` contributes `i + 1`; AND receives its complement. The three
    // operations give different results, and any dropped or repeated lane
    // changes the XOR.
    let value = ctx.index + 1u;
    let xor_bits = bitcast<u32>(reduce_xor_i32(bitcast<i32>(value), ctx));
    let or_bits = bitcast<u32>(reduce_or_i32(bitcast<i32>(value), ctx));
    let and_bits = bitcast<u32>(reduce_and_i32(bitcast<i32>(~value), ctx));

    // Closed forms for `1 ^ 2 ^ ... ^ n` and `1 | 2 | ... | n`.
    let n = WORKGROUP_SIZE;
    let xor_by_remainder = array(n, 1u, n + 1u, 0u);
    let expected_xor = xor_by_remainder[n % 4u];
    let expected_or = (1u << (32u - countLeadingZeros(n))) - 1u;
    return vec3(xor_bits == expected_xor, or_bits == expected_or, and_bits == ~expected_or);
}

@expects(vec3<bool>(true))
fn test_reduce_bitwise_first_middle_last_lanes_i32(ctx: WorkgroupContext) -> vec3<bool> {
    // Only the first, middle and last lanes contribute bits; every other lane
    // passes the identity. Losing any of those lanes, including the last lane of
    // a partial subgroup, clears its bit.
    let bits = marker_bits(ctx.index);
    let or_bits = bitcast<u32>(reduce_or_i32(bitcast<i32>(bits), ctx));
    let xor_bits = bitcast<u32>(reduce_xor_i32(bitcast<i32>(bits), ctx));
    let and_bits = bitcast<u32>(reduce_and_i32(bitcast<i32>(~bits), ctx));
    return vec3(or_bits == 0x80000101u, xor_bits == 0x80000101u, and_bits == 0x7ffffefeu);
}

@expects(vec4<bool>(true))
fn test_reduce_bitwise_identity_and_scratch_reuse_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Interleave the bitwise reductions with a sum that shares their scratch,
    // and check that lanes passing only the identity leave it unchanged.
    let bits = marker_bits(ctx.index);
    let empty_and = reduce_and_i32(-1i, ctx);
    let sum = reduce_sum_u32(ctx.index, ctx);
    let empty_or = reduce_or_i32(0i, ctx);
    let empty_xor = reduce_xor_i32(0i, ctx);
    let and_bits = bitcast<u32>(reduce_and_i32(bitcast<i32>(~bits), ctx));
    return vec4(
            empty_and == -1i,
            sum == WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u,
            (empty_or == 0i) & (empty_xor == 0i),
            and_bits == 0x7ffffefeu,
        );
}

@expects(vec3<bool>(true))
fn test_reduce_bitwise_lane_numbers_u32(ctx: WorkgroupContext) -> vec3<bool> {
    // Lane `i` contributes `i + 1`; AND receives its complement. The three
    // operations give different results, and any dropped or repeated lane
    // changes the XOR.
    let value = ctx.index + 1u;
    let xor_bits = bitcast<u32>(reduce_xor_u32(bitcast<u32>(value), ctx));
    let or_bits = bitcast<u32>(reduce_or_u32(bitcast<u32>(value), ctx));
    let and_bits = bitcast<u32>(reduce_and_u32(bitcast<u32>(~value), ctx));

    // Closed forms for `1 ^ 2 ^ ... ^ n` and `1 | 2 | ... | n`.
    let n = WORKGROUP_SIZE;
    let xor_by_remainder = array(n, 1u, n + 1u, 0u);
    let expected_xor = xor_by_remainder[n % 4u];
    let expected_or = (1u << (32u - countLeadingZeros(n))) - 1u;
    return vec3(xor_bits == expected_xor, or_bits == expected_or, and_bits == ~expected_or);
}

@expects(vec3<bool>(true))
fn test_reduce_bitwise_first_middle_last_lanes_u32(ctx: WorkgroupContext) -> vec3<bool> {
    // Only the first, middle and last lanes contribute bits; every other lane
    // passes the identity. Losing any of those lanes, including the last lane of
    // a partial subgroup, clears its bit.
    let bits = marker_bits(ctx.index);
    let or_bits = bitcast<u32>(reduce_or_u32(bitcast<u32>(bits), ctx));
    let xor_bits = bitcast<u32>(reduce_xor_u32(bitcast<u32>(bits), ctx));
    let and_bits = bitcast<u32>(reduce_and_u32(bitcast<u32>(~bits), ctx));
    return vec3(or_bits == 0x80000101u, xor_bits == 0x80000101u, and_bits == 0x7ffffefeu);
}

@expects(vec4<bool>(true))
fn test_reduce_bitwise_identity_and_scratch_reuse_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Interleave the bitwise reductions with a sum that shares their scratch,
    // and check that lanes passing only the identity leave it unchanged.
    let bits = marker_bits(ctx.index);
    let empty_and = reduce_and_u32(0xffffffffu, ctx);
    let sum = reduce_sum_u32(ctx.index, ctx);
    let empty_or = reduce_or_u32(0u, ctx);
    let empty_xor = reduce_xor_u32(0u, ctx);
    let and_bits = bitcast<u32>(reduce_and_u32(bitcast<u32>(~bits), ctx));
    return vec4(
            empty_and == 0xffffffffu,
            sum == WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u,
            (empty_or == 0u) & (empty_xor == 0u),
            and_bits == 0x7ffffefeu,
        );
}
