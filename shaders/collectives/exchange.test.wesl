// Generated from src/shaders/collectives/exchange.test.wesl.j2. Do not edit.
import nibe_gpu::collectives::raw::exchange::striped_to_blocked_vec2u as raw_exchange;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_max_missing, scratch_release};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec2f,
    load_blocked_vec2f,
    load_striped_vec2f,
    store_blocked_vec2f,
    store_striped_vec2f,
    striped_to_blocked_vec2f
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec2i,
    load_blocked_vec2i,
    load_striped_vec2i,
    store_blocked_vec2i,
    store_striped_vec2i,
    striped_to_blocked_vec2i
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec2u,
    load_blocked_vec2u,
    load_striped_vec2u,
    store_blocked_vec2u,
    store_striped_vec2u,
    striped_to_blocked_vec2u
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec3f,
    load_blocked_vec3f,
    load_striped_vec3f,
    store_blocked_vec3f,
    store_striped_vec3f,
    striped_to_blocked_vec3f
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec3i,
    load_blocked_vec3i,
    load_striped_vec3i,
    store_blocked_vec3i,
    store_striped_vec3i,
    striped_to_blocked_vec3i
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec3u,
    load_blocked_vec3u,
    load_striped_vec3u,
    store_blocked_vec3u,
    store_striped_vec3u,
    striped_to_blocked_vec3u
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec4f,
    load_blocked_vec4f,
    load_striped_vec4f,
    store_blocked_vec4f,
    store_striped_vec4f,
    striped_to_blocked_vec4f
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec4i,
    load_blocked_vec4i,
    load_striped_vec4i,
    store_blocked_vec4i,
    store_striped_vec4i,
    striped_to_blocked_vec4i
};

import nibe_gpu::collectives::exchange::{
    blocked_to_striped_vec4u,
    load_blocked_vec4u,
    load_striped_vec4u,
    store_blocked_vec4u,
    store_striped_vec4u,
    striped_to_blocked_vec4u
};

@group(1) @binding(0)
var<storage, read_write> seed_f32: array<f32>;
@group(1) @binding(1)
var<storage, read> input_f32: array<f32>;
@group(1) @binding(2)
var<storage, read_write> output_f32: array<f32>;

fn fill_f32(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 4098u; i += WORKGROUP_SIZE) {
        seed_f32[i] = -f32(i + 1u);
    }
}

@group(1) @binding(3)
var<storage, read_write> seed_i32: array<i32>;
@group(1) @binding(4)
var<storage, read> input_i32: array<i32>;
@group(1) @binding(5)
var<storage, read_write> output_i32: array<i32>;

fn fill_i32(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 4098u; i += WORKGROUP_SIZE) {
        seed_i32[i] = -i32(i + 1u);
    }
}

@group(1) @binding(6)
var<storage, read_write> seed_u32: array<u32>;
@group(1) @binding(7)
var<storage, read> input_u32: array<u32>;
@group(1) @binding(8)
var<storage, read_write> output_u32: array<u32>;

fn fill_u32(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 4098u; i += WORKGROUP_SIZE) {
        seed_u32[i] = u32(i + 1u);
    }
}

@buffer(seed_f32, 4098u, 0u)
@buffer(output_f32, 8200u, 0u)
@buffer_view(input_f32, seed_f32)
@expects(true)
@setup(fill_f32)
fn test_layout_vec2f(ctx: WorkgroupContext) -> bool {
    let n = 2u * WORKGROUP_SIZE - 1u;
    let pad = f32(55);
    let b = load_blocked_vec2f(&input_f32, 2u, n, pad, ctx);
    let s = load_striped_vec2f(&input_f32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec2f(b, ctx);
    let from_s = striped_to_blocked_vec2f(s, ctx);
    store_blocked_vec2f(&output_f32, 1u, n, b, ctx);
    store_striped_vec2f(&output_f32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 2u; k++) {
        let ib = ctx.index * 2u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-f32(ib + 3u), pad, ib == n);
        let es = select(-f32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, f32(0), ib == n);
        if output_f32[1u + ib] != expected || output_f32[4101u + ib] != expected {
            return false;
        }
    }
    return output_f32[0] == 0 && output_f32[4100] == 0;
}

@buffer(seed_i32, 4098u, 0u)
@buffer(output_i32, 8200u, 0u)
@buffer_view(input_i32, seed_i32)
@expects(true)
@setup(fill_i32)
fn test_layout_vec2i(ctx: WorkgroupContext) -> bool {
    let n = 2u * WORKGROUP_SIZE - 1u;
    let pad = i32(55);
    let b = load_blocked_vec2i(&input_i32, 2u, n, pad, ctx);
    let s = load_striped_vec2i(&input_i32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec2i(b, ctx);
    let from_s = striped_to_blocked_vec2i(s, ctx);
    store_blocked_vec2i(&output_i32, 1u, n, b, ctx);
    store_striped_vec2i(&output_i32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 2u; k++) {
        let ib = ctx.index * 2u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-i32(ib + 3u), pad, ib == n);
        let es = select(-i32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, i32(0), ib == n);
        if output_i32[1u + ib] != expected || output_i32[4101u + ib] != expected {
            return false;
        }
    }
    return output_i32[0] == 0 && output_i32[4100] == 0;
}

@buffer(seed_u32, 4098u, 0u)
@buffer(output_u32, 8200u, 0u)
@buffer_view(input_u32, seed_u32)
@expects(true)
@setup(fill_u32)
fn test_layout_vec2u(ctx: WorkgroupContext) -> bool {
    let n = 2u * WORKGROUP_SIZE - 1u;
    let pad = u32(55);
    let b = load_blocked_vec2u(&input_u32, 2u, n, pad, ctx);
    let s = load_striped_vec2u(&input_u32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec2u(b, ctx);
    let from_s = striped_to_blocked_vec2u(s, ctx);
    store_blocked_vec2u(&output_u32, 1u, n, b, ctx);
    store_striped_vec2u(&output_u32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 2u; k++) {
        let ib = ctx.index * 2u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(u32(ib + 3u), pad, ib == n);
        let es = select(u32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, u32(0), ib == n);
        if output_u32[1u + ib] != expected || output_u32[4101u + ib] != expected {
            return false;
        }
    }
    return output_u32[0] == 0 && output_u32[4100] == 0;
}

@buffer(seed_f32, 4098u, 0u)
@buffer(output_f32, 8200u, 0u)
@buffer_view(input_f32, seed_f32)
@expects(true)
@setup(fill_f32)
fn test_layout_vec3f(ctx: WorkgroupContext) -> bool {
    let n = 3u * WORKGROUP_SIZE - 1u;
    let pad = f32(55);
    let b = load_blocked_vec3f(&input_f32, 2u, n, pad, ctx);
    let s = load_striped_vec3f(&input_f32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec3f(b, ctx);
    let from_s = striped_to_blocked_vec3f(s, ctx);
    store_blocked_vec3f(&output_f32, 1u, n, b, ctx);
    store_striped_vec3f(&output_f32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 3u; k++) {
        let ib = ctx.index * 3u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-f32(ib + 3u), pad, ib == n);
        let es = select(-f32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, f32(0), ib == n);
        if output_f32[1u + ib] != expected || output_f32[4101u + ib] != expected {
            return false;
        }
    }
    return output_f32[0] == 0 && output_f32[4100] == 0;
}

@buffer(seed_i32, 4098u, 0u)
@buffer(output_i32, 8200u, 0u)
@buffer_view(input_i32, seed_i32)
@expects(true)
@setup(fill_i32)
fn test_layout_vec3i(ctx: WorkgroupContext) -> bool {
    let n = 3u * WORKGROUP_SIZE - 1u;
    let pad = i32(55);
    let b = load_blocked_vec3i(&input_i32, 2u, n, pad, ctx);
    let s = load_striped_vec3i(&input_i32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec3i(b, ctx);
    let from_s = striped_to_blocked_vec3i(s, ctx);
    store_blocked_vec3i(&output_i32, 1u, n, b, ctx);
    store_striped_vec3i(&output_i32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 3u; k++) {
        let ib = ctx.index * 3u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-i32(ib + 3u), pad, ib == n);
        let es = select(-i32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, i32(0), ib == n);
        if output_i32[1u + ib] != expected || output_i32[4101u + ib] != expected {
            return false;
        }
    }
    return output_i32[0] == 0 && output_i32[4100] == 0;
}

@buffer(seed_u32, 4098u, 0u)
@buffer(output_u32, 8200u, 0u)
@buffer_view(input_u32, seed_u32)
@expects(true)
@setup(fill_u32)
fn test_layout_vec3u(ctx: WorkgroupContext) -> bool {
    let n = 3u * WORKGROUP_SIZE - 1u;
    let pad = u32(55);
    let b = load_blocked_vec3u(&input_u32, 2u, n, pad, ctx);
    let s = load_striped_vec3u(&input_u32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec3u(b, ctx);
    let from_s = striped_to_blocked_vec3u(s, ctx);
    store_blocked_vec3u(&output_u32, 1u, n, b, ctx);
    store_striped_vec3u(&output_u32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 3u; k++) {
        let ib = ctx.index * 3u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(u32(ib + 3u), pad, ib == n);
        let es = select(u32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, u32(0), ib == n);
        if output_u32[1u + ib] != expected || output_u32[4101u + ib] != expected {
            return false;
        }
    }
    return output_u32[0] == 0 && output_u32[4100] == 0;
}

@buffer(seed_f32, 4098u, 0u)
@buffer(output_f32, 8200u, 0u)
@buffer_view(input_f32, seed_f32)
@expects(true)
@setup(fill_f32)
fn test_layout_vec4f(ctx: WorkgroupContext) -> bool {
    let n = 4u * WORKGROUP_SIZE - 1u;
    let pad = f32(55);
    let b = load_blocked_vec4f(&input_f32, 2u, n, pad, ctx);
    let s = load_striped_vec4f(&input_f32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec4f(b, ctx);
    let from_s = striped_to_blocked_vec4f(s, ctx);
    store_blocked_vec4f(&output_f32, 1u, n, b, ctx);
    store_striped_vec4f(&output_f32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 4u; k++) {
        let ib = ctx.index * 4u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-f32(ib + 3u), pad, ib == n);
        let es = select(-f32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, f32(0), ib == n);
        if output_f32[1u + ib] != expected || output_f32[4101u + ib] != expected {
            return false;
        }
    }
    return output_f32[0] == 0 && output_f32[4100] == 0;
}

@buffer(seed_i32, 4098u, 0u)
@buffer(output_i32, 8200u, 0u)
@buffer_view(input_i32, seed_i32)
@expects(true)
@setup(fill_i32)
fn test_layout_vec4i(ctx: WorkgroupContext) -> bool {
    let n = 4u * WORKGROUP_SIZE - 1u;
    let pad = i32(55);
    let b = load_blocked_vec4i(&input_i32, 2u, n, pad, ctx);
    let s = load_striped_vec4i(&input_i32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec4i(b, ctx);
    let from_s = striped_to_blocked_vec4i(s, ctx);
    store_blocked_vec4i(&output_i32, 1u, n, b, ctx);
    store_striped_vec4i(&output_i32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 4u; k++) {
        let ib = ctx.index * 4u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(-i32(ib + 3u), pad, ib == n);
        let es = select(-i32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, i32(0), ib == n);
        if output_i32[1u + ib] != expected || output_i32[4101u + ib] != expected {
            return false;
        }
    }
    return output_i32[0] == 0 && output_i32[4100] == 0;
}

@buffer(seed_u32, 4098u, 0u)
@buffer(output_u32, 8200u, 0u)
@buffer_view(input_u32, seed_u32)
@expects(true)
@setup(fill_u32)
fn test_layout_vec4u(ctx: WorkgroupContext) -> bool {
    let n = 4u * WORKGROUP_SIZE - 1u;
    let pad = u32(55);
    let b = load_blocked_vec4u(&input_u32, 2u, n, pad, ctx);
    let s = load_striped_vec4u(&input_u32, 2u, n, pad, ctx);
    let from_b = blocked_to_striped_vec4u(b, ctx);
    let from_s = striped_to_blocked_vec4u(s, ctx);
    store_blocked_vec4u(&output_u32, 1u, n, b, ctx);
    store_striped_vec4u(&output_u32, 4101u, n, s, ctx);
    storageBarrier();
    for(var k = 0u; k < 4u; k++) {
        let ib = ctx.index * 4u + k;
        let istrip = ctx.index + k * WORKGROUP_SIZE;
        let eb = select(u32(ib + 3u), pad, ib == n);
        let es = select(u32(istrip + 3u), pad, istrip == n);
        if b[k] != eb || s[k] != es || from_b[k] != es || from_s[k] != eb {
            return false;
        }
        let expected = select(eb, u32(0), ib == n);
        if output_u32[1u + ib] != expected || output_u32[4101u + ib] != expected {
            return false;
        }
    }
    return output_u32[0] == 0 && output_u32[4100] == 0;
}

@buffer(input_u32, array(3u, 7u, 11u))
@buffer(output_u32, 3u, 33u)
@expects(true)
fn test_clamp_exchange(ctx: WorkgroupContext) -> bool {
    let r = load_blocked_vec2u(&input_u32, 2u, 0xffffffffu, 91u, ctx);
    let empty = load_striped_vec2u(&input_u32, 0xffffffffu, 3u, 42u, ctx);
    store_blocked_vec2u(&output_u32, 2u, 0xffffffffu, vec2u(11, 12), ctx);
    store_striped_vec2u(&output_u32, 0xffffffffu, 3u, vec2u(77), ctx);
    storageBarrier();
    return all(r == select(vec2u(91), vec2u(11, 91), ctx.index == 0u)) && all(empty == vec2u(42))
        && output_u32[0] == 33u && output_u32[1] == 33u && output_u32[2] == 11u;
}

@expects(true)
fn test_held_exchange(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + ctx.index] = ctx.index + 100u;
    workgroupBarrier();
    let x = blocked_to_striped_vec3u(vec3u(3u * ctx.index) + vec3u(0, 1, 2), ctx);
    let saved = scratch[parent.first + ctx.index];
    let released = scratch_release(parent, ctx);
    return saved == ctx.index + 100u && released
        && all(x == vec3u(ctx.index) + vec3u(0u, WORKGROUP_SIZE, 2u * WORKGROUP_SIZE));
}

@expects(true)
fn test_exhausted_exchange(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(1u, ctx);
    let x = striped_to_blocked_vec4u(vec4u(11), ctx);
    let missing = scratch_max_missing(ctx);
    let released = scratch_release(parent, ctx);
    return released && all(x == vec4u()) && missing == 1u;
}

@expects(true)
fn test_raw_nonzero(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + ctx.index] = 99u;
    let child = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    let v = raw_exchange(&scratch, child, vec2u(ctx.index, ctx.index + WORKGROUP_SIZE), ctx);
    let saved = scratch[parent.first + ctx.index];
    let freed = scratch_release(child, ctx);
    let released = scratch_release(parent, ctx);
    return freed && released && saved == 99u && all(v == vec2u(2u * ctx.index) + vec2u(0, 1));
}

fn differences(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let width = 4u * WORKGROUP_SIZE;
    let first = id.x * width;
    let s = load_striped_vec4f(&input_f32, first, width, 0.0, ctx);
    let b = striped_to_blocked_vec4f(s, ctx);
    let result = vec4f(b.x, b.y - b.x, b.z, b.w - b.z);
    store_blocked_vec4f(&output_f32, first, width, result, ctx);
}

@buffer(input_f32, array(0x40400000u, 0x41000000u, 0x40c00000u, 0x41200000u, 0x40000000u))
@buffer(output_f32, 5u, 0u)
@expects(true)
@setup(differences, 2, 1, 1)
fn test_differences(lane: u32) -> bool {
    return output_f32[0] == 3.0 && output_f32[1] == 5.0 && output_f32[2] == 6.0
        && output_f32[3] == 4.0 && output_f32[4] == 2.0;
}
