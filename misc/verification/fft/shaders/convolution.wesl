// Filters one signal with the direct and the Fourier convolution.
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::fft::real_fft_index;
import nibe_gpu::signal::convolution::{SampleRange, convolve_f32};
import nibe_gpu::signal::fft_convolution::{FftKernel, fft_convolve, fft_convolve_outputs, fft_kernel_spectrum};

// Samples per block.
override POINTS: u32;
// Weights in the kernel. `centre` is half of it.
override TAPS: u32;

@group(0) @binding(0) var<storage, read> samples: array<f32>;
@group(0) @binding(1) var<storage, read> weights: array<f32>;
@group(0) @binding(2) var<storage, read> spectrum: array<vec2f>;
@group(0) @binding(3) var<storage, read_write> output: array<f32>;
@group(0) @binding(4) var<storage, read_write> spectrum_out: array<vec2f>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn direct(@builtin(global_invocation_id) id: vec3u) {
    let signal = SampleRange(0u, arrayLength(&samples));
    if id.x < signal.length {
        output[id.x] = convolve_f32(&samples, signal, i32(id.x), &weights, SampleRange(0u, TAPS), TAPS / 2u);
    }
}

@compute @workgroup_size(WORKGROUP_SIZE)
fn prepare(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(0u, TAPS), POINTS, ctx);
    for (var k = 0u; k < 4u; k++) {
        let i = real_fft_index(k, POINTS, ctx);
        if i < POINTS / 2u { spectrum_out[i] = h[k]; }
    }
}

// Each workgroup filters `8 * WORKGROUP_SIZE / POINTS` blocks.
@compute @workgroup_size(WORKGROUP_SIZE)
fn fourier(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let signal = SampleRange(0u, arrayLength(&samples));
    let outputs = fft_convolve_outputs(TAPS, POINTS);
    let block = id.x * (8u * WORKGROUP_SIZE / POINTS) + ctx.index / (POINTS / 8u);
    let first = block * outputs;
    let y = fft_convolve(&samples, signal, i32(first), &spectrum, FftKernel(0u, TAPS, TAPS / 2u), POINTS, ctx);
    for (var k = 0u; k < 4u; k++) {
        let slot = 2u * (real_fft_index(k, POINTS, ctx) % (POINTS / 2u));
        for (var part = 0u; part < 2u; part++) {
            let i = first + slot + part;
            if slot + part < outputs && i < signal.length { output[i] = y[k][part]; }
        }
    }
}
