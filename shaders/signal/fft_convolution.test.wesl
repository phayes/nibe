// Generated from src/shaders/signal/fft_convolution.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import nibe_gpu::collectives::fft::{
    inverse_real_fft,
    real_fft,
    real_fft_index,
    real_fft_mul,
    real_fft_mul_conj
};
import nibe_gpu::math::float::comparison::approx_eq_abs_mat4x2f;
import nibe_gpu::signal::convolution::{SampleRange, convolve_f32, correlate_f32};
import nibe_gpu::signal::fft_convolution::{
    FftKernel,
    fft_convolve,
    fft_convolve_outputs,
    fft_convolve_sample,
    fft_correlate,
    fft_correlate_sample,
    fft_kernel_spectrum
};

// Start with an empty scratch buffer. All lanes must pass the same
// `free_words` value below `SCRATCH_SIZE`. This leaves that many 4-byte words
// free and marks each reserved word with a distinct value to catch overwrites.
fn hold_scratch_except(free_words: u32, ctx: WorkgroupContext) -> Allocation {
    let held = scratch_acquire(SCRATCH_SIZE - free_words, ctx);
    if allocation_ok(held) {
        for(var i = ctx.index; i < held.length; i += WORKGROUP_SIZE) {
            scratch[held.first + i] = 0x5a000000u + i;
        }
    }
    workgroupBarrier();
    return held;
}

// Each lane checks the words marked by the next lane, then all lanes release
// `held` together. A lane returns `true` only if those words are intact and
// both the reservation and release succeeded.
fn release_held_scratch(held: Allocation, ctx: WorkgroupContext) -> bool {
    workgroupBarrier();
    var intact = allocation_ok(held);
    if intact {
        for(var i = (ctx.index + 1u) % WORKGROUP_SIZE; i < held.length; i += WORKGROUP_SIZE) {
            intact = intact && scratch[held.first + i] == 0x5a000000u + i;
        }
    }
    let released = scratch_release(held, ctx);
    return released && intact;
}

@group(1) @binding(0)
var<storage, read_write> samples_out: array<f32>;
@group(1) @binding(1)
var<storage, read> samples: array<f32>;
@group(1) @binding(2)
var<storage, read_write> weights_out: array<f32>;
@group(1) @binding(3)
var<storage, read> weights: array<f32>;
@group(1) @binding(4)
var<storage, read_write> spectra_out: array<vec2f>;
@group(1) @binding(5)
var<storage, read> spectra: array<vec2f>;

// Unwritten words of every buffer hold about 1e30, so any read outside a range
// ruins every output of the block.

// Returns the slots of the first value in each column and which block this
// lane is in, worked out from the documented layout.
fn slots_of(points: u32, ctx: WorkgroupContext) -> vec4u {
    let span = points / 8u;
    return 2u * (ctx.index % span + span * vec4u(0u, 1u, 2u, 3u));
}

fn block_of(points: u32, ctx: WorkgroupContext) -> u32 {
    return ctx.index / (points / 8u);
}

fn in_block(points: u32, ctx: WorkgroupContext) -> bool {
    return (block_of(points, ctx) + 1u) * (points / 8u) <= WORKGROUP_SIZE;
}

// Stores this lane's part of a spectrum, with element 0 of its block at `first`.
fn store_spectrum(first: u32, values: mat4x2f, points: u32, ctx: WorkgroupContext) {
    if !in_block(points, ctx) {
        return;
    }
    let elements = slots_of(points, ctx) / 2u;
    spectra_out[first + elements.x] = values[0];
    spectra_out[first + elements.y] = values[1];
    spectra_out[first + elements.z] = values[2];
    spectra_out[first + elements.w] = values[3];
}

// Compare every output with a sum in integers. Samples and weights are whole
// multiples of 1/64 in [-2, 2), so the sums are exact.

fn sample_at(index: i32) -> i32 {
    if index < 0i || index >= 700i {
        return 0i;
    }
    return i32((u32(index) * 2654435769u) >> 24u) - 128i;
}

fn weight_at(index: u32) -> i32 {
    return i32((index * 1640531527u + 1000000007u) >> 24u) - 128i;
}

const long_signal = SampleRange(5u, 700u);

fn fill_long(@builtin(workgroup_id) id: vec3u) {
    let i = id.x;
    if i < 700u {
        samples_out[long_signal.first + i] = f32(sample_at(i32(i))) / 64.0;
    }
    if i < 8192u {
        weights_out[3u + i] = f32(weight_at(i)) / 64.0;
    }
}

// The spectrum for each size fills elements `points / 2` to `points - 1`.
fn transform_one_weight(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, 1u), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_one_weight)
fn test_convolve_one_weight_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = 1u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_convolve(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index - (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = convolve_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_one_weight)
fn test_correlate_one_weight_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = 1u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_correlate(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index + (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = correlate_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// The spectrum for each size fills elements `points / 2` to `points - 1`.
fn transform_odd(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, 5u), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_odd)
fn test_convolve_odd_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = 5u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_convolve(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index - (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = convolve_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_odd)
fn test_correlate_odd_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = 5u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_correlate(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index + (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = correlate_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// The spectrum for each size fills elements `points / 2` to `points - 1`.
fn transform_half(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, points / 2u), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_half)
fn test_convolve_half_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points / 2u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_convolve(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index - (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = convolve_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_half)
fn test_correlate_half_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points / 2u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_correlate(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index + (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = correlate_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// The spectrum for each size fills elements `points / 2` to `points - 1`.
fn transform_over_half(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, points / 2u + 1u), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_over_half)
fn test_convolve_over_half_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points / 2u + 1u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_convolve(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index - (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = convolve_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_over_half)
fn test_correlate_over_half_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points / 2u + 1u;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_correlate(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index + (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = correlate_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// The spectrum for each size fills elements `points / 2` to `points - 1`.
fn transform_whole_block(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, points), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_whole_block)
fn test_convolve_whole_block_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_convolve(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index - (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = convolve_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Each block continues from the one before it. The first group of blocks
// starts before the signal and the second group passes its end.
@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_whole_block)
fn test_correlate_whole_block_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let length = points;
        let centre = length / 2u;
        let outputs = points - length + 1u;
        let kernel = FftKernel(points / 2u, length, centre);
        for(var end = 0u; end < 2u; end++) {
            let first = select(-10i, 690i, end == 1u) + i32(block_of(points, ctx) * outputs);
            let y = fft_correlate(&samples, long_signal, first, &spectra, kernel, points, ctx);
            if !in_block(points, ctx) {
                ok = ok && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
            }

            // Lanes without a block have nothing more to check.
            let slots = slots_of(points, ctx);
            for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
                let slot = slots[i / 2u] + i % 2u;
                let got = y[i / 2u][i % 2u];
                if slot >= outputs {
                    ok = ok && got == 0.0;
                    continue;
                }

                // Long sums take time, so each lane then checks two of its
                // eight outputs. Neighbouring lanes check different ones.
                if length > 512u && i % 4u != ctx.index % 4u {
                    continue;
                }

                // Allow the documented 2^-20 of the largest sample, 2, times
                // the sum of the weights' magnitudes.
                let index = first + i32(slot);
                var sum = 0i;
                var total = 0i;
                for(var j = 0u; j < length; j++) {
                    sum += weight_at(j) * sample_at(index + (i32(j) - i32(centre)));
                    total += abs(weight_at(j));
                }
                let tolerance = 0.00000095367431640625 * 2.0 * f32(total) / 64.0;
                ok = ok && abs(got - f32(sum) / 4096.0) <= tolerance;
                if length <= 512u {
                    let direct = correlate_f32(
                            &samples,
                            long_signal,
                            index,
                            &weights,
                            SampleRange(3u, length),
                            centre,
                        );
                    ok = ok && abs(got - direct) <= 2.0 * tolerance;
                }
            }
        }
    }
    return ok;
}

// Give each 32-point block a different kernel length, 1 to 32. All of them are
// covered in one call from 128 lanes up.

fn transform_lengths(ctx: WorkgroupContext) {
    let block = block_of(32u, ctx);
    let h = fft_kernel_spectrum(&weights, SampleRange(3u, 1u + block % 32u), 32u, ctx);
    if block < 32u {
        store_spectrum(16u * block, h, 32u, ctx);
    }
}

@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 1024u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_lengths)
fn test_convolve_every_length(ctx: WorkgroupContext) -> bool {
    let block = block_of(32u, ctx) % 32u;
    let length = 1u + block;
    let centre = length / 3u;
    let first = 7i * i32(block);
    let y = fft_convolve(
            &samples,
            long_signal,
            first,
            &spectra,
            FftKernel(16u * block, length, centre),
            32u,
            ctx,
        );
    if !in_block(32u, ctx) || (WORKGROUP_SIZE < 4u) {
        return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
    }

    var ok = true;
    let slots = slots_of(32u, ctx);
    for(var i = 0u; i < 8u; i++) {
        let slot = slots[i / 2u] + i % 2u;
        var sum = 0i;
        var total = 0i;
        for(var j = 0u; j < length; j++) {
            sum += weight_at(j) * sample_at(first + i32(slot) - (i32(j) - i32(centre)));
            total += abs(weight_at(j));
        }
        let expected = select(0.0, f32(sum) / 4096.0, slot + length <= 32u);
        let tolerance = select(
                0.0,
                0.00000095367431640625 * 2.0 * f32(total) / 64.0,
                slot + length <= 32u,
            );
        ok = ok && abs(y[i / 2u][i % 2u] - expected) <= tolerance;
    }
    return ok;
}

@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 8200u, 0x7149f2cau)
@buffer(spectra_out, 1024u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_long, 8192, 1, 1)
@setup(transform_lengths)
fn test_correlate_every_length(ctx: WorkgroupContext) -> bool {
    let block = block_of(32u, ctx) % 32u;
    let length = 1u + block;
    let centre = length / 3u;
    let first = 7i * i32(block);
    let y = fft_correlate(
            &samples,
            long_signal,
            first,
            &spectra,
            FftKernel(16u * block, length, centre),
            32u,
            ctx,
        );
    if !in_block(32u, ctx) || (WORKGROUP_SIZE < 4u) {
        return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
    }

    var ok = true;
    let slots = slots_of(32u, ctx);
    for(var i = 0u; i < 8u; i++) {
        let slot = slots[i / 2u] + i % 2u;
        var sum = 0i;
        var total = 0i;
        for(var j = 0u; j < length; j++) {
            sum += weight_at(j) * sample_at(first + i32(slot) + (i32(j) - i32(centre)));
            total += abs(weight_at(j));
        }
        let expected = select(0.0, f32(sum) / 4096.0, slot + length <= 32u);
        let tolerance = select(
                0.0,
                0.00000095367431640625 * 2.0 * f32(total) / 64.0,
                slot + length <= 32u,
            );
        ok = ok && abs(y[i / 2u][i % 2u] - expected) <= tolerance;
    }
    return ok;
}

// A large average, 256, that the filter removes: one weight of 6/64 among six
// of -1/64. The outputs keep the documented error, 2^-20 times the largest
// sample times the sum of the weights' magnitudes, 12/64.

fn raised_at(index: i32) -> i32 {
    return select(0i, 16384i, index >= 0i && index < 700i) + sample_at(index);
}

fn fill_raised(@builtin(workgroup_id) id: vec3u) {
    let i = id.x;
    samples_out[long_signal.first + i] = f32(raised_at(i32(i))) / 64.0;
    if i < 7u {
        weights_out[3u + i] = select(-1.0, 6.0, i == 3u) / 64.0;
    }
}

fn transform_difference(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(&weights, SampleRange(3u, 7u), points, ctx);
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 16u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_raised, 700, 1, 1)
@setup(transform_difference)
fn test_convolve_removes_average_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let outputs = points - 6u;
        let first = i32(block_of(points, ctx) * outputs) + 3i;
        let y = fft_convolve(
                &samples,
                long_signal,
                first,
                &spectra,
                FftKernel(points / 2u, 7u, 3u),
                points,
                ctx,
            );
        let slots = slots_of(points, ctx);
        for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
            let slot = slots[i / 2u] + i % 2u;
            if slot >= outputs {
                continue;
            }
            var sum = 0i;
            for(var j = 0i; j < 7i; j++) {
                sum += select(-1i, 6i, j == 3i) * raised_at(first + i32(slot) - (j - 3i));
            }
            let tolerance = 0.00000095367431640625 * 258.0 * 12.0 / 64.0;
            ok = ok && abs(y[i / 2u][i % 2u] - f32(sum) / 4096.0) <= tolerance;
        }
    }
    return ok;
}

@buffer(samples_out, 720u, 0x7149f2cau)
@buffer(weights_out, 16u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_raised, 700, 1, 1)
@setup(transform_difference)
fn test_correlate_removes_average_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let outputs = points - 6u;
        let first = i32(block_of(points, ctx) * outputs) + 3i;
        let y = fft_correlate(
                &samples,
                long_signal,
                first,
                &spectra,
                FftKernel(points / 2u, 7u, 3u),
                points,
                ctx,
            );
        let slots = slots_of(points, ctx);
        for(var i = select(8u, 0u, in_block(points, ctx)); i < 8u; i++) {
            let slot = slots[i / 2u] + i % 2u;
            if slot >= outputs {
                continue;
            }
            var sum = 0i;
            for(var j = 0i; j < 7i; j++) {
                sum += select(-1i, 6i, j == 3i) * raised_at(first + i32(slot) + (j - 3i));
            }
            let tolerance = 0.00000095367431640625 * 258.0 * 12.0 / 64.0;
            ok = ok && abs(y[i / 2u][i % 2u] - f32(sum) / 4096.0) <= tolerance;
        }
    }
    return ok;
}

// Every sample is 2^60, and the one weight of each size makes every output
// 2^126 / points, a quarter of the size that can overflow.

fn fill_large(@builtin(workgroup_id) id: vec3u) {
    if id.x < 16u {
        weights_out[id.x] = bitcast<f32>((127u + 66u - id.x) << 23u);
    }
}

fn transform_large(ctx: WorkgroupContext) {
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let h = fft_kernel_spectrum(
                &weights,
                SampleRange(countTrailingZeros(points), 1u),
                points,
                ctx,
            );
        if block_of(points, ctx) == 0u {
            store_spectrum(points / 2u, h, points, ctx);
        }
    }
}

@buffer(samples_out, 8192u, 0x5d800000u)
@buffer(weights_out, 16u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_large, 16, 1, 1)
@setup(transform_large)
fn test_convolve_large_values_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let y = fft_convolve(
                &samples,
                SampleRange(0u, 8192u),
                0i,
                &spectra,
                FftKernel(points / 2u, 1u, 0u),
                points,
                ctx,
            );

        // Scale the outputs back to 1.
        let scale = bitcast<f32>((127u - 126u + countTrailingZeros(points)) << 23u);
        let ones = mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0));
        ok = ok
            && (!in_block(points, ctx)
                || approx_eq_abs_mat4x2f(y * scale, ones, 0.00000095367431640625));
    }
    return ok;
}

@buffer(samples_out, 8192u, 0x5d800000u)
@buffer(weights_out, 16u, 0x7149f2cau)
@buffer(spectra_out, 16384u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_large, 16, 1, 1)
@setup(transform_large)
fn test_correlate_large_values_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let y = fft_correlate(
                &samples,
                SampleRange(0u, 8192u),
                0i,
                &spectra,
                FftKernel(points / 2u, 1u, 0u),
                points,
                ctx,
            );

        // Scale the outputs back to 1.
        let scale = bitcast<f32>((127u - 126u + countTrailingZeros(points)) << 23u);
        let ones = mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0));
        ok = ok
            && (!in_block(points, ctx)
                || approx_eq_abs_mat4x2f(y * scale, ones, 0.00000095367431640625));
    }
    return ok;
}

// Short signals and kernels whose results show which samples were used.
// Signal `a` is 1 to 5 and is followed directly by signal `b`, 7 to 9. The
// kernel is 1, 10, 100. The even kernel adds a 7. Each fills one 8-point block.
const a = SampleRange(1u, 5u);
const b = SampleRange(6u, 3u);

fn fill_digits() {
    for(var i = 0u; i < 5u; i++) {
        samples_out[a.first + i] = f32(i + 1u);
    }
    for(var i = 0u; i < 3u; i++) {
        samples_out[b.first + i] = f32(7u + i);
    }
    weights_out[2] = 1.0;
    weights_out[3] = 10.0;
    weights_out[4] = 100.0;
    weights_out[5] = 7.0;
}

// Spectra for 8 points: `1, 10, 100` at 1, the even kernel at 5, `1, 10` at 9
// and `100, 7` at 13.

fn transform_digits_1(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(2u, 3u), 8u, ctx);
    if ctx.index == 0u {
        store_spectrum(1u, h, 8u, ctx);
    }
}

fn transform_digits_5(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(2u, 4u), 8u, ctx);
    if ctx.index == 0u {
        store_spectrum(5u, h, 8u, ctx);
    }
}

fn transform_digits_9(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(2u, 2u), 8u, ctx);
    if ctx.index == 0u {
        store_spectrum(9u, h, 8u, ctx);
    }
}

fn transform_digits_13(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(4u, 2u), 8u, ctx);
    if ctx.index == 0u {
        store_spectrum(13u, h, 8u, ctx);
    }
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_causal_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, -1i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 1.0, 12.0, 123.0,
                234.0, 345.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_causal_tail_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, 5i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                450.0, 500.0, 0.0, 0.0,
                0.0, 0.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_centred_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, -2i, &spectra, FftKernel(1u, 3u, 1u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 1.0, 12.0, 123.0,
                234.0, 345.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_from_start_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, a, -3i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 100.0, 210.0, 321.0,
                432.0, 543.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_centred_end_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, a, 1i, &spectra, FftKernel(1u, 3u, 1u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                321.0, 432.0, 543.0, 54.0,
                5.0, 0.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_neighbour_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, b, -2i, &spectra, FftKernel(1u, 3u, 1u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 7.0, 78.0, 789.0,
                890.0, 900.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_neighbour_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, b, -2i, &spectra, FftKernel(1u, 3u, 1u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 700.0, 870.0, 987.0,
                98.0, 9.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_even_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, -3i, &spectra, FftKernel(5u, 4u, 2u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                0.0, 1.0, 12.0, 123.0,
                241.0, 0.0, 0.0, 0.0,
            ),
            0.001,
        );
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_even_digits(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, a, 2i, &spectra, FftKernel(5u, 4u, 2u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                349.0, 467.0, 543.0, 54.0,
                5.0, 0.0, 0.0, 0.0,
            ),
            0.001,
        );
}

// Neighbouring blocks use different signals, kernels and positions in one call.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_blocks_are_independent(ctx: WorkgroupContext) -> bool {
    let odd = ctx.index % 2u == 1u;
    var signal = a;
    var kernel = FftKernel(1u, 3u, 0u);
    var expected = mat4x2f(
            0.0, 1.0, 12.0, 123.0,
            234.0, 345.0, 0.0, 0.0,
        );
    if odd {
        signal = b;
        kernel = FftKernel(9u, 2u, 0u);
        expected = mat4x2f(
                7.0, 78.0, 89.0, 90.0,
                0.0, 0.0, 0.0, 0.0,
            );
    }
    let y = fft_convolve(&samples, signal, select(-1i, 0i, odd), &spectra, kernel, 8u, ctx);
    return approx_eq_abs_mat4x2f(y, expected, 0.001);
}

// One call prepares a different kernel in each block. Block 1 covers a
// kernel too long for it, which must give zeros.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_kernel_spectrum_per_block(ctx: WorkgroupContext) -> bool {
    var kernel = SampleRange(2u, 1u);
    var expected = mat4x2f(
            1.0, 1.0, 1.0, 0.0,
            1.0, 0.0, 1.0, 0.0,
        );
    if ctx.index % 3u == 1u {
        kernel = SampleRange(2u, 9u);
        expected = mat4x2f();
    } else if ctx.index % 3u == 2u {
        // `1, 10` at frequencies 0 and 4, then 1 to 3.
        kernel = SampleRange(2u, 2u);
        expected = mat4x2f(
                11.0, -9.0, 8.07106781, -7.07106781,
                1.0, -10.0, -6.07106781, -7.07106781,
            );
    }
    return approx_eq_abs_mat4x2f(fft_kernel_spectrum(&weights, kernel, 8u, ctx), expected, 0.00002);
}

// A kernel in two parts, added, gives the same result as the whole one. Both
// parts keep the centre of the whole kernel, 2.

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_kernel_in_parts(ctx: WorkgroupContext) -> bool {
    let first = -2i;
    let y = fft_convolve(&samples, a, first, &spectra, FftKernel(9u, 2u, 2u), 8u, ctx)
        + fft_convolve(&samples, a, first - 2i, &spectra, FftKernel(13u, 2u, 2u), 8u, ctx);
    let got = array<f32, 5>(y[0].x, y[0].y, y[1].x, y[1].y, y[2].x);
    let expected = array<f32, 5>(1.0, 12.0, 123.0, 241.0, 359.0);
    var ok = true;
    for(var i = 0u; i < 5u; i++) {
        ok = ok && abs(got[i] - expected[i]) < 0.001;
    }
    return ok;
}

// The largest documented positions, far from the signal on either side.

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_far_outside_before(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, -1073741824i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_far_outside_after(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(&samples, a, 1073741824i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_far_outside_shifted(ctx: WorkgroupContext) -> bool {
    let y = fft_convolve(
            &samples,
            a,
            1073741824i,
            &spectra,
            FftKernel(1u, 3u, 1073741824u),
            8u,
            ctx,
        );
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

// A `centre` outside the kernel only shifts the result.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_distant_centre(ctx: WorkgroupContext) -> bool {
    let first = -1073741824i;
    let y = fft_convolve(&samples, a, first, &spectra, FftKernel(1u, 3u, 1073741824u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                1.0, 12.0, 123.0, 234.0,
                345.0, 450.0, 0.0, 0.0,
            ),
            0.001,
        );
}

// Empty signals and kernels, a kernel longer than the block, and invalid
// sizes. With no free scratch, an allocation would record a shortfall.

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_empty_signal(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(
            &samples,
            SampleRange(1u, 0u),
            0i,
            &spectra,
            FftKernel(1u, 3u, 0u),
            8u,
            ctx,
        );
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_empty_kernel(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(&samples, a, 0i, &spectra, FftKernel(1u, 0u, 0u), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_long_kernel(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(&samples, a, 0i, &spectra, FftKernel(1u, 9u, 0u), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_zero_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 0u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_four_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 4u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_twelve_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 12u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_without_outputs_large_block(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_convolve(
            &samples,
            a,
            0i,
            &spectra,
            FftKernel(1u, 3u, 0u),
            16u * WORKGROUP_SIZE,
            ctx,
        );
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_kernel_in_parts(ctx: WorkgroupContext) -> bool {
    let first = 1i;
    let y = fft_correlate(&samples, a, first, &spectra, FftKernel(9u, 2u, 2u), 8u, ctx)
        + fft_correlate(&samples, a, first + 2i, &spectra, FftKernel(13u, 2u, 2u), 8u, ctx);
    let got = array<f32, 5>(y[0].x, y[0].y, y[1].x, y[1].y, y[2].x);
    let expected = array<f32, 5>(231.0, 349.0, 467.0, 543.0, 54.0);
    var ok = true;
    for(var i = 0u; i < 5u; i++) {
        ok = ok && abs(got[i] - expected[i]) < 0.001;
    }
    return ok;
}

// The largest documented positions, far from the signal on either side.

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_far_outside_before(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, a, -1073741824i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_far_outside_after(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(&samples, a, 1073741824i, &spectra, FftKernel(1u, 3u, 0u), 8u, ctx);
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_far_outside_shifted(ctx: WorkgroupContext) -> bool {
    let y = fft_correlate(
            &samples,
            a,
            -1073741824i,
            &spectra,
            FftKernel(1u, 3u, 1073741824u),
            8u,
            ctx,
        );
    return approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
}

// A `centre` outside the kernel only shifts the result.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_distant_centre(ctx: WorkgroupContext) -> bool {
    let first = 1073741824i;
    let y = fft_correlate(&samples, a, first, &spectra, FftKernel(1u, 3u, 1073741824u), 8u, ctx);
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                321.0, 432.0, 543.0, 54.0,
                5.0, 0.0, 0.0, 0.0,
            ),
            0.001,
        );
}

// Empty signals and kernels, a kernel longer than the block, and invalid
// sizes. With no free scratch, an allocation would record a shortfall.

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_empty_signal(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(
            &samples,
            SampleRange(1u, 0u),
            0i,
            &spectra,
            FftKernel(1u, 3u, 0u),
            8u,
            ctx,
        );
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_empty_kernel(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(&samples, a, 0i, &spectra, FftKernel(1u, 0u, 0u), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_long_kernel(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(&samples, a, 0i, &spectra, FftKernel(1u, 9u, 0u), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_zero_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 0u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_four_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 4u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_twelve_points(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(&samples, a, 0i, &spectra, FftKernel(1u, 3u, 0u), 12u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_without_outputs_large_block(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let y = fft_correlate(
            &samples,
            a,
            0i,
            &spectra,
            FftKernel(1u, 3u, 0u),
            16u * WORKGROUP_SIZE,
            ctx,
        );
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0)
        && missing == 0u;
}

// The documented way to filter with a kernel in parts and one inverse
// transform. Both parts keep the centre of the whole kernel.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_parts_with_one_inverse(ctx: WorkgroupContext) -> bool {
    var total: mat4x2f;
    for(var part = 0u; part < 2u; part++) {
        let kernel = FftKernel(9u + 4u * part, 2u, 2u);
        let start = -2i - i32(2u * part);
        var x: mat4x2f;
        var h: mat4x2f;
        for(var i = 0u; i < 8u; i++) {
            let element = real_fft_index(i / 2u, 8u, ctx) % 4u;
            let sample = fft_convolve_sample(2u * element + i % 2u, start, kernel, 8u);
            if sample >= 0i && u32(sample) < a.length {
                x[i / 2u][i % 2u] = samples[a.first + u32(sample)];
            }
            h[i / 2u] = spectra[kernel.first + element];
        }
        total += real_fft_mul(real_fft(x, 8u, ctx), h, 8u, ctx);
    }
    var y = inverse_real_fft(total, 8u, ctx);

    // Slot 7 is not an output.
    y[3].y = 0.0;
    return approx_eq_abs_mat4x2f(
            y,
            mat4x2f(
                1.0, 12.0, 123.0, 241.0,
                359.0, 471.0, 528.0, 0.0,
            ),
            0.001,
        );
}

@expects(array<u32, 10>(8u, 6u, 1u, 0u, 0u, 0u, 0u, 0u, 0u, 0u))
fn test_outputs(ctx: WorkgroupContext) -> array<u32, 10> {
    return array<u32, 10>(
            fft_convolve_outputs(1u, 8u),
            fft_convolve_outputs(3u, 8u),
            fft_convolve_outputs(8u, 8u),
            fft_convolve_outputs(9u, 8u),
            fft_convolve_outputs(0u, 8u),
            fft_convolve_outputs(4294967295u, 8u),
            fft_convolve_outputs(1u, 0u),
            fft_convolve_outputs(1u, 4u),
            fft_convolve_outputs(1u, 12u),
            fft_convolve_outputs(1u, 16u * WORKGROUP_SIZE),
        );
}

// A kernel of 3 weights leaves 6 outputs in 8 slots. The last two slots hold
// the samples before the first output.
@expects(array<i32, 8>(101i, 102i, 103i, 104i, 105i, 106i, 99i, 100i))
fn test_convolve_sample() -> array<i32, 8> {
    var out: array<i32, 8>;
    for(var slot = 0u; slot < 8u; slot++) {
        out[slot] = fft_convolve_sample(slot, 100i, FftKernel(9u, 3u, 1u), 8u);
    }
    return out;
}

@expects(vec4i(-3i, -2i, 3i, 4i))
fn test_correlate_sample() -> vec4i {
    let kernel = FftKernel(9u, 3u, 2u);
    return vec4i(
            fft_correlate_sample(0u, -1i, kernel),
            fft_correlate_sample(1u, -1i, kernel),
            fft_correlate_sample(6u, -1i, kernel),
            fft_correlate_sample(7u, -1i, kernel),
        );
}

// The documented loop, over a `read_write` buffer. A function returns the
// kernel because Naga can reject fields of a constant struct. See "Constant
// struct field passed to a function in Naga" in docs/known_issues.md.
fn digits_kernel() -> FftKernel {
    return FftKernel(1u, 3u, 0u);
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_convolve_own_loads(ctx: WorkgroupContext) -> bool {
    let kernel = digits_kernel();
    var x: mat4x2f;
    var h: mat4x2f;
    for(var k = 0u; k < 4u; k++) {
        let element = real_fft_index(k, 8u, ctx) % 4u;
        for(var part = 0u; part < 2u; part++) {
            let sample = fft_convolve_sample(2u * element + part, 0i, kernel, 8u);
            if sample >= 0i && u32(sample) < a.length {
                x[k][part] = samples_out[a.first + u32(sample)];
            }
        }
        h[k] = spectra[kernel.first + element];
    }
    let y = inverse_real_fft(real_fft_mul(real_fft(x, 8u, ctx), h, 8u, ctx), 8u, ctx);
    let got = array<f32, 6>(y[0].x, y[0].y, y[1].x, y[1].y, y[2].x, y[2].y);
    let expected = array<f32, 6>(1.0, 12.0, 123.0, 234.0, 345.0, 450.0);
    var ok = true;
    for(var i = 0u; i < 6u; i++) {
        ok = ok && abs(got[i] - expected[i]) < 0.001;
    }
    return ok;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@setup(fill_digits)
@setup(transform_digits_1)
@setup(transform_digits_5)
@setup(transform_digits_9)
@setup(transform_digits_13)
fn test_correlate_own_loads(ctx: WorkgroupContext) -> bool {
    let kernel = digits_kernel();
    var x: mat4x2f;
    var h: mat4x2f;
    for(var k = 0u; k < 4u; k++) {
        let element = real_fft_index(k, 8u, ctx) % 4u;
        for(var part = 0u; part < 2u; part++) {
            let sample = fft_correlate_sample(2u * element + part, 0i, kernel);
            if sample >= 0i && u32(sample) < a.length {
                x[k][part] = samples_out[a.first + u32(sample)];
            }
        }
        h[k] = spectra[kernel.first + element];
    }
    let y = inverse_real_fft(real_fft_mul_conj(real_fft(x, 8u, ctx), h, 8u, ctx), 8u, ctx);
    let got = array<f32, 6>(y[0].x, y[0].y, y[1].x, y[1].y, y[2].x, y[2].y);
    let expected = array<f32, 6>(321.0, 432.0, 543.0, 54.0, 5.0, 0.0);
    var ok = true;
    for(var i = 0u; i < 6u; i++) {
        ok = ok && abs(got[i] - expected[i]) < 0.001;
    }
    return ok;
}

// Each pair of lanes needs 8 words for a 16-point block. Leave exactly that
// much space, then one word less. The 2048-word pool also holds the
// surrounding allocations for up to 256 lanes.

fn transform_digits_16(ctx: WorkgroupContext) {
    let h = fft_kernel_spectrum(&weights, SampleRange(2u, 3u), 16u, ctx);
    if ctx.index < 2u {
        store_spectrum(1u, h, 16u, ctx);
    }
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
@setup(fill_digits)
@setup(transform_digits_16)
fn test_convolve_scratch_0_words_short(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(4u * (WORKGROUP_SIZE / 2u * 2u) - 0u, ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let h = fft_kernel_spectrum(&weights, SampleRange(2u, 1u), 16u, ctx);
        let y = fft_convolve(&samples, a, -1i, &spectra, FftKernel(1u, 3u, 0u), 16u, ctx);

        // Lane 0 of each block holds outputs 0, 1, 4, 5, 8, 9, 12 and 13.
        var flat = mat4x2f(
                1.0, 1.0, 1.0, 0.0,
                1.0, 0.0, 1.0, 0.0,
            );
        var expected = mat4x2f(
                0.0, 1.0, 234.0, 345.0,
                0.0, 0.0, 0.0, 0.0,
            );
        if ctx.index % 2u == 1u {
            flat[0] = vec2f(1.0, 0.0);
            expected = mat4x2f(
                    12.0, 123.0, 450.0, 500.0,
                    0.0, 0.0, 0.0, 0.0,
                );
        }
        if ctx.index >= WORKGROUP_SIZE / 2u * 2u {
            flat = mat4x2f();
            expected = mat4x2f();
        }
        ok = ok && approx_eq_abs_mat4x2f(h, flat, 0.00001)
            && approx_eq_abs_mat4x2f(y, expected, 0.001);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
@setup(fill_digits)
@setup(transform_digits_16)
fn test_convolve_scratch_1_words_short(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(4u * (WORKGROUP_SIZE / 2u * 2u) - 1u, ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let h = fft_kernel_spectrum(&weights, SampleRange(2u, 1u), 16u, ctx);
        let y = fft_convolve(&samples, a, -1i, &spectra, FftKernel(1u, 3u, 0u), 16u, ctx);

        ok = ok && approx_eq_abs_mat4x2f(h, mat4x2f(), 0.0)
            && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 1u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
@setup(fill_digits)
@setup(transform_digits_16)
fn test_correlate_scratch_0_words_short(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(4u * (WORKGROUP_SIZE / 2u * 2u) - 0u, ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let h = fft_kernel_spectrum(&weights, SampleRange(2u, 1u), 16u, ctx);
        let y = fft_correlate(&samples, a, -3i, &spectra, FftKernel(1u, 3u, 0u), 16u, ctx);

        // Lane 0 of each block holds outputs 0, 1, 4, 5, 8, 9, 12 and 13.
        var flat = mat4x2f(
                1.0, 1.0, 1.0, 0.0,
                1.0, 0.0, 1.0, 0.0,
            );
        var expected = mat4x2f(
                0.0, 100.0, 432.0, 543.0,
                0.0, 0.0, 0.0, 0.0,
            );
        if ctx.index % 2u == 1u {
            flat[0] = vec2f(1.0, 0.0);
            expected = mat4x2f(
                    210.0, 321.0, 54.0, 5.0,
                    0.0, 0.0, 0.0, 0.0,
                );
        }
        if ctx.index >= WORKGROUP_SIZE / 2u * 2u {
            flat = mat4x2f();
            expected = mat4x2f();
        }
        ok = ok && approx_eq_abs_mat4x2f(h, flat, 0.00001)
            && approx_eq_abs_mat4x2f(y, expected, 0.001);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(spectra_out, 40u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@buffer_view(spectra, spectra_out)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
@setup(fill_digits)
@setup(transform_digits_16)
fn test_correlate_scratch_1_words_short(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(4u * (WORKGROUP_SIZE / 2u * 2u) - 1u, ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let h = fft_kernel_spectrum(&weights, SampleRange(2u, 1u), 16u, ctx);
        let y = fft_correlate(&samples, a, -3i, &spectra, FftKernel(1u, 3u, 0u), 16u, ctx);

        ok = ok && approx_eq_abs_mat4x2f(h, mat4x2f(), 0.0)
            && approx_eq_abs_mat4x2f(y, mat4x2f(), 0.0);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 1u;
}
