// Runs the complex and packed real transforms on the same real samples.
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::fft::{fft, fft_index, inverse_fft, inverse_real_fft, real_fft, real_fft_index};

override POINTS: u32;
// Forward and inverse pairs to run on each block.
override PAIRS: u32;

@group(0) @binding(0) var<storage, read> input: array<f32>;
@group(0) @binding(1) var<storage, read_write> output: array<f32>;

// Each workgroup transforms `4 * WORKGROUP_SIZE` samples with zero imaginary parts.
@compute @workgroup_size(WORKGROUP_SIZE)
fn complex_pairs(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 4u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) { x[k] = vec2f(input[first + fft_index(k, POINTS, ctx)], 0.0); }
    for (var i = 0u; i < PAIRS; i++) { x = inverse_fft(fft(x, POINTS, ctx), POINTS, ctx); }
    for (var k = 0u; k < 4u; k++) { output[first + fft_index(k, POINTS, ctx)] = x[k].x; }
}

// Each workgroup transforms `8 * WORKGROUP_SIZE` samples.
@compute @workgroup_size(WORKGROUP_SIZE)
fn packed_pairs(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 8u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) {
        let i = first + 2u * real_fft_index(k, POINTS, ctx);
        x[k] = vec2f(input[i], input[i + 1u]);
    }
    for (var i = 0u; i < PAIRS; i++) { x = inverse_real_fft(real_fft(x, POINTS, ctx), POINTS, ctx); }
    for (var k = 0u; k < 4u; k++) {
        let i = first + 2u * real_fft_index(k, POINTS, ctx);
        output[i] = x[k].x;
        output[i + 1u] = x[k].y;
    }
}

// One direction each, to measure error. Both buffers hold two values per
// complex number or per pair of real samples.
fn load(i: u32) -> vec2f { return vec2f(input[2u * i], input[2u * i + 1u]); }
fn store(i: u32, value: vec2f) {
    output[2u * i] = value.x;
    output[2u * i + 1u] = value.y;
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn complex_forward(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 4u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) { x[k] = load(first + fft_index(k, POINTS, ctx)); }
    x = fft(x, POINTS, ctx);
    for (var k = 0u; k < 4u; k++) { store(first + fft_index(k, POINTS, ctx), x[k]); }
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn complex_inverse(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 4u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) { x[k] = load(first + fft_index(k, POINTS, ctx)); }
    x = inverse_fft(x, POINTS, ctx);
    for (var k = 0u; k < 4u; k++) { store(first + fft_index(k, POINTS, ctx), x[k]); }
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn packed_forward(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 4u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) { x[k] = load(first + real_fft_index(k, POINTS, ctx)); }
    x = real_fft(x, POINTS, ctx);
    for (var k = 0u; k < 4u; k++) { store(first + real_fft_index(k, POINTS, ctx), x[k]); }
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn packed_inverse(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let first = id.x * 4u * WORKGROUP_SIZE;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) { x[k] = load(first + real_fft_index(k, POINTS, ctx)); }
    x = inverse_real_fft(x, POINTS, ctx);
    for (var k = 0u; k < 4u; k++) { store(first + real_fft_index(k, POINTS, ctx), x[k]); }
}
