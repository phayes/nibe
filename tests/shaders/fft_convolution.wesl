// The examples of `signal::fft_convolution`: transform a kernel once, then
// filter a signal one block per workgroup.
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
import nibe_gpu::collectives::fft::{inverse_real_fft, real_fft, real_fft_index, real_fft_mul};
import nibe_gpu::signal::convolution::SampleRange;
import nibe_gpu::signal::fft_convolution::{
    FftKernel, fft_convolve, fft_convolve_outputs, fft_convolve_sample, fft_kernel_spectrum,
};

@group(0) @binding(0) var<storage, read> weights: array<f32>;
@group(0) @binding(1) var<storage, read_write> spectrum_out: array<vec2f>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn prepare(ctx: WorkgroupContext) {
    require_power_of_two_workgroup();
    let points = 8u * WORKGROUP_SIZE;
    let h = fft_kernel_spectrum(&weights, SampleRange(0u, arrayLength(&weights)), points, ctx);
    for (var k = 0u; k < 4u; k++) {
        spectrum_out[real_fft_index(k, points, ctx)] = h[k];
    }
}

@group(0) @binding(2) var<storage, read> spectrum: array<vec2f>;
@group(0) @binding(3) var<storage, read> samples: array<f32>;
@group(0) @binding(4) var<storage, read_write> output: array<f32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn apply(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    require_power_of_two_workgroup();
    let points = 8u * WORKGROUP_SIZE;
    let taps = arrayLength(&weights);
    let kernel = FftKernel(0u, taps, taps / 2u);
    let signal = SampleRange(0u, arrayLength(&samples));

    let outputs = fft_convolve_outputs(taps, points);
    let first = id.x * outputs;
    let y = fft_convolve(&samples, signal, i32(first), &spectrum, kernel, points, ctx);
    for (var k = 0u; k < 4u; k++) {
        for (var part = 0u; part < 2u; part++) {
            let slot = 2u * real_fft_index(k, points, ctx) + part;
            if slot < outputs && first + slot < signal.length {
                output[first + slot] = y[k][part];
            }
        }
    }
}

// Loads samples from a `read_write` buffer without a storage pointer.
fn filtered(first: i32, kernel: FftKernel, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    var x: mat4x2f;
    var h: mat4x2f;
    for (var k = 0u; k < 4u; k++) {
        let element = real_fft_index(k, points, ctx);
        for (var part = 0u; part < 2u; part++) {
            let sample = fft_convolve_sample(2u * element + part, first, kernel, points);
            if sample >= 0i && u32(sample) < arrayLength(&output) { x[k][part] = output[sample]; }
        }
        h[k] = spectrum[kernel.first + element];
    }
    let product = real_fft_mul(real_fft(x, points, ctx), h, points, ctx);
    return inverse_real_fft(product, points, ctx);
}

const PARTS = 4u;

// Filters with a kernel longer than a block, in parts, with one inverse transform.
fn filtered_in_parts(first: i32, part_length: u32, centre: u32, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    var total: mat4x2f;
    for (var part = 0u; part < PARTS; part++) {
        let kernel = FftKernel(part * (points / 2u), part_length, centre);
        let start = first - i32(part * part_length);
        var x: mat4x2f;
        var h: mat4x2f;
        for (var i = 0u; i < 8u; i++) {
            let element = real_fft_index(i / 2u, points, ctx);
            let sample = fft_convolve_sample(2u * element + i % 2u, start, kernel, points);
            if sample >= 0i && u32(sample) < arrayLength(&samples) { x[i / 2u][i % 2u] = samples[sample]; }
            h[i / 2u] = spectrum[kernel.first + element];
        }
        total += real_fft_mul(real_fft(x, points, ctx), h, points, ctx);
    }
    return inverse_real_fft(total, points, ctx);
}

// Each part has as many weights as half a block.
@compute @workgroup_size(WORKGROUP_SIZE)
fn apply_in_parts(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    require_power_of_two_workgroup();
    let points = 8u * WORKGROUP_SIZE;
    let part_length = points / 2u;
    let outputs = fft_convolve_outputs(part_length, points);
    let first = id.x * outputs;
    let y = filtered_in_parts(i32(first), part_length, PARTS * part_length / 2u, points, ctx);
    for (var i = 0u; i < 8u; i++) {
        let slot = 2u * real_fft_index(i / 2u, points, ctx) + i % 2u;
        if slot < outputs && first + slot < arrayLength(&output) { output[first + slot] = y[i / 2u][i % 2u]; }
    }
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn filter_in_place(ctx: WorkgroupContext) {
    require_power_of_two_workgroup();
    let points = 8u * WORKGROUP_SIZE;
    let y = filtered(0i, FftKernel(0u, 9u, 4u), points, ctx);

    // Finish every lane's loads before the first store.
    storageBarrier();
    for (var k = 0u; k < 4u; k++) {
        let element = real_fft_index(k, points, ctx);
        if 2u * element + 1u < fft_convolve_outputs(9u, points) {
            output[2u * element] = y[k].x;
            output[2u * element + 1u] = y[k].y;
        }
    }
}
