// Generated from src/shaders/collectives/broadcast.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{SCRATCH_SIZE, scratch, scratch_acquire, scratch_release};

import nibe_gpu::collectives::broadcast::broadcast_f32;

import nibe_gpu::collectives::broadcast::broadcast_i32;

import nibe_gpu::collectives::broadcast::broadcast_u32;

import nibe_gpu::collectives::broadcast::broadcast_vec2f;

import nibe_gpu::collectives::broadcast::broadcast_vec2i;

import nibe_gpu::collectives::broadcast::broadcast_vec2u;

import nibe_gpu::collectives::broadcast::broadcast_vec3f;

import nibe_gpu::collectives::broadcast::broadcast_vec3i;

import nibe_gpu::collectives::broadcast::broadcast_vec3u;

import nibe_gpu::collectives::broadcast::broadcast_vec4f;

import nibe_gpu::collectives::broadcast::broadcast_vec4i;

import nibe_gpu::collectives::broadcast::broadcast_vec4u;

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

fn lane_value_f32(lane: u32) -> f32 {
    return f32(-f32(4u * lane + 1u) * 0.25);
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_f32(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_f32(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_f32(mine, 0u, ctx);
    let from_middle = broadcast_f32(mine, middle, ctx);
    let from_last = broadcast_f32(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_f32(0u)),
            all(from_middle == lane_value_f32(middle)),
            all(from_last == lane_value_f32(last)),
        );
}

fn lane_value_i32(lane: u32) -> i32 {
    return i32(-i32(4u * lane + 1u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_i32(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_i32(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_i32(mine, 0u, ctx);
    let from_middle = broadcast_i32(mine, middle, ctx);
    let from_last = broadcast_i32(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_i32(0u)),
            all(from_middle == lane_value_i32(middle)),
            all(from_last == lane_value_i32(last)),
        );
}

fn lane_value_u32(lane: u32) -> u32 {
    return u32((4u * lane + 1u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_u32(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_u32(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_u32(mine, 0u, ctx);
    let from_middle = broadcast_u32(mine, middle, ctx);
    let from_last = broadcast_u32(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_u32(0u)),
            all(from_middle == lane_value_u32(middle)),
            all(from_last == lane_value_u32(last)),
        );
}

fn lane_value_vec2f(lane: u32) -> vec2f {
    return vec2f(-f32(4u * lane + 1u) * 0.25, f32(4u * lane + 2u) * 0.25);
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec2f(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec2f(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec2f(mine, 0u, ctx);
    let from_middle = broadcast_vec2f(mine, middle, ctx);
    let from_last = broadcast_vec2f(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec2f(0u)),
            all(from_middle == lane_value_vec2f(middle)),
            all(from_last == lane_value_vec2f(last)),
        );
}

fn lane_value_vec2i(lane: u32) -> vec2i {
    return vec2i(-i32(4u * lane + 1u), i32(4u * lane + 2u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec2i(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec2i(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec2i(mine, 0u, ctx);
    let from_middle = broadcast_vec2i(mine, middle, ctx);
    let from_last = broadcast_vec2i(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec2i(0u)),
            all(from_middle == lane_value_vec2i(middle)),
            all(from_last == lane_value_vec2i(last)),
        );
}

fn lane_value_vec2u(lane: u32) -> vec2u {
    return vec2u((4u * lane + 1u), (4u * lane + 2u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec2u(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec2u(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec2u(mine, 0u, ctx);
    let from_middle = broadcast_vec2u(mine, middle, ctx);
    let from_last = broadcast_vec2u(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec2u(0u)),
            all(from_middle == lane_value_vec2u(middle)),
            all(from_last == lane_value_vec2u(last)),
        );
}

fn lane_value_vec3f(lane: u32) -> vec3f {
    return vec3f(
            -f32(4u * lane + 1u) * 0.25,
            f32(4u * lane + 2u) * 0.25,
            -f32(4u * lane + 3u) * 0.25,
        );
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec3f(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec3f(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec3f(mine, 0u, ctx);
    let from_middle = broadcast_vec3f(mine, middle, ctx);
    let from_last = broadcast_vec3f(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec3f(0u)),
            all(from_middle == lane_value_vec3f(middle)),
            all(from_last == lane_value_vec3f(last)),
        );
}

fn lane_value_vec3i(lane: u32) -> vec3i {
    return vec3i(-i32(4u * lane + 1u), i32(4u * lane + 2u), -i32(4u * lane + 3u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec3i(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec3i(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec3i(mine, 0u, ctx);
    let from_middle = broadcast_vec3i(mine, middle, ctx);
    let from_last = broadcast_vec3i(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec3i(0u)),
            all(from_middle == lane_value_vec3i(middle)),
            all(from_last == lane_value_vec3i(last)),
        );
}

fn lane_value_vec3u(lane: u32) -> vec3u {
    return vec3u((4u * lane + 1u), (4u * lane + 2u), (4u * lane + 3u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec3u(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec3u(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec3u(mine, 0u, ctx);
    let from_middle = broadcast_vec3u(mine, middle, ctx);
    let from_last = broadcast_vec3u(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec3u(0u)),
            all(from_middle == lane_value_vec3u(middle)),
            all(from_last == lane_value_vec3u(last)),
        );
}

fn lane_value_vec4f(lane: u32) -> vec4f {
    return vec4f(
            -f32(4u * lane + 1u) * 0.25,
            f32(4u * lane + 2u) * 0.25,
            -f32(4u * lane + 3u) * 0.25,
            f32(4u * lane + 4u) * 0.25,
        );
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec4f(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec4f(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec4f(mine, 0u, ctx);
    let from_middle = broadcast_vec4f(mine, middle, ctx);
    let from_last = broadcast_vec4f(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec4f(0u)),
            all(from_middle == lane_value_vec4f(middle)),
            all(from_last == lane_value_vec4f(last)),
        );
}

fn lane_value_vec4i(lane: u32) -> vec4i {
    return vec4i(
            -i32(4u * lane + 1u),
            i32(4u * lane + 2u),
            -i32(4u * lane + 3u),
            i32(4u * lane + 4u),
        );
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec4i(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec4i(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec4i(mine, 0u, ctx);
    let from_middle = broadcast_vec4i(mine, middle, ctx);
    let from_last = broadcast_vec4i(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec4i(0u)),
            all(from_middle == lane_value_vec4i(middle)),
            all(from_last == lane_value_vec4i(last)),
        );
}

fn lane_value_vec4u(lane: u32) -> vec4u {
    return vec4u((4u * lane + 1u), (4u * lane + 2u), (4u * lane + 3u), (4u * lane + 4u));
}

@expects(vec3<bool>(true))
fn test_broadcast_from_first_middle_and_last_lane_vec4u(ctx: WorkgroupContext) -> vec3<bool> {
    // Distinct lane values reveal whether the result came from the requested source.
    let mine = lane_value_vec4u(ctx.index);
    let middle = WORKGROUP_SIZE / 2u;
    let last = WORKGROUP_SIZE - 1u;
    let from_first = broadcast_vec4u(mine, 0u, ctx);
    let from_middle = broadcast_vec4u(mine, middle, ctx);
    let from_last = broadcast_vec4u(mine, last, ctx);
    return vec3(
            all(from_first == lane_value_vec4u(0u)),
            all(from_middle == lane_value_vec4u(middle)),
            all(from_last == lane_value_vec4u(last)),
        );
}

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

@expects(vec4<bool>(true))
fn test_broadcast_f32_copies_normal_bits(ctx: WorkgroupContext) -> vec4<bool> {
    // Check exact bits for signs, fractional values, and the largest finite and
    // smallest normal values. Lanes other than the source supply `1.0`.
    let patterns = array(0xc0490fdbu, 0x7f7fffffu, 0x00800000u, 0x80800001u);
    let source = WORKGROUP_SIZE - 1u;
    var exact = vec4<bool>(false);
    for(var i = 0u; i < 4u; i++) {
        let offered = select(1.0, f32_from_bits(patterns[i]), ctx.index == source);
        exact[i] = bitcast<u32>(broadcast_f32(offered, source, ctx)) == patterns[i];
    }
    return exact;
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_broadcast_preserves_shared_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // Scalar and vector broadcasts must preserve a live region. Read a
    // neighbouring lane's stored values to check that they survive the calls.
    let parent = scratch_acquire(5u * WORKGROUP_SIZE, ctx);
    let lane = ctx.index;
    scratch[4u * WORKGROUP_SIZE + lane] = 7u * lane + 3u;
    store4(lane, vec4u(lane, lane + 11u, lane + 22u, lane + 33u));
    workgroupBarrier();
    let last = WORKGROUP_SIZE - 1u;
    let scalar = broadcast_u32(lane + 7u, last, ctx);
    let vector = broadcast_vec4f(vec4f(f32(lane), 1.0, 2.0, 3.0), last, ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept_1a = scratch[4u * WORKGROUP_SIZE + neighbour];
    let kept_4a = load4(neighbour);
    workgroupBarrier();
    let result = vec4(
            scalar == last + 7u,
            all(vector == vec4f(f32(last), 1.0, 2.0, 3.0)),
            kept_1a == 7u * neighbour + 3u,
            all(kept_4a == vec4u(neighbour, neighbour + 11u, neighbour + 22u, neighbour + 33u)),
        );
    scratch_release(parent, ctx);
    return result;
}
