// Generated from src/shaders/signal/fft_convolution.wesl.j2. Do not edit.
//! Apply a long kernel of weights to a signal with Fourier transforms.
//!
//! [`fft_convolve`] and [`fft_correlate`] give the same results as
//! [`convolve`](nibe_gpu::signal::convolution::convolve_f32) and
//! [`correlate`](nibe_gpu::signal::convolution::correlate_f32), apart from rounding.
//! Those read every weight for every output, so their cost grows with the
//! length of the kernel. Here a workgroup computes a whole block of outputs
//! together, and the cost grows slowly with the length.
//!
//! ### When to use it
//!
//! Use the direct functions for short kernels, and these from about 20 weights.
//! On an Apple M1 Max with Metal, for a signal of 2,097,152 samples:
//!
//! | Weights | Faster version |
//! | --- | --- |
//! | 17 | Direct, by 1.1 times |
//! | 21 | Fourier, by 1.1 times |
//! | 33 | Fourier, by 1.6 times |
//! | 129 | Fourier, by 5 times |
//! | 1025 | Fourier, by about 22 times |
//!
//! These times leave out the kernel's transform, which you do once. Each uses
//! the fastest of the sizes tried: 64 to 256 lanes, and blocks of 256 samples
//! and up. Up to 129 weights, that was 64 lanes with blocks of 512 samples. With
//! 256 lanes, the direct version still won at 21 weights and lost at 25. NVIDIA
//! GPUs have not been measured, and the point where the versions tie can differ
//! on other GPUs.
//!
//! ### Two steps
//!
//! 1. Transform the kernel once with [`fft_kernel_spectrum`] and store the result.
//! 2. Filter the signal block by block. Reuse the stored spectrum for every
//!    block and every signal.
//!
//! This example runs one block per workgroup. Use the same workgroup size for
//! both entry points.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
//! import nibe_gpu::collectives::fft::real_fft_index;
//! import nibe_gpu::signal::convolution::SampleRange;
//! import nibe_gpu::signal::fft_convolution::{FftKernel, fft_convolve, fft_convolve_outputs, fft_kernel_spectrum};
//!
//! @group(0) @binding(0) var<storage, read> weights: array<f32>;
//! @group(0) @binding(1) var<storage, read_write> spectrum_out: array<vec2f>;
//!
//! // Dispatch one workgroup. `spectrum_out` needs `4 * WORKGROUP_SIZE` elements.
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn prepare(ctx: WorkgroupContext) {
//!     require_power_of_two_workgroup();
//!     let points = 8u * WORKGROUP_SIZE;
//!     let h = fft_kernel_spectrum(&weights, SampleRange(0u, arrayLength(&weights)), points, ctx);
//!     for (var k = 0u; k < 4u; k++) {
//!         spectrum_out[real_fft_index(k, points, ctx)] = h[k];
//!     }
//! }
//!
//! @group(0) @binding(2) var<storage, read> spectrum: array<vec2f>;
//! @group(0) @binding(3) var<storage, read> samples: array<f32>;
//! @group(0) @binding(4) var<storage, read_write> output: array<f32>;
//!
//! // Dispatch enough workgroups to cover the signal, each with
//! // `8 * WORKGROUP_SIZE - arrayLength(&weights) + 1` outputs.
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn apply(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
//!     require_power_of_two_workgroup();
//!     let points = 8u * WORKGROUP_SIZE;
//!     let taps = arrayLength(&weights);
//!     let kernel = FftKernel(0u, taps, taps / 2u);
//!     let signal = SampleRange(0u, arrayLength(&samples));
//!
//!     let outputs = fft_convolve_outputs(taps, points);
//!     let first = id.x * outputs;
//!     let y = fft_convolve(&samples, signal, i32(first), &spectrum, kernel, points, ctx);
//!     for (var k = 0u; k < 4u; k++) {
//!         for (var part = 0u; part < 2u; part++) {
//!             let slot = 2u * real_fft_index(k, points, ctx) + part;
//!             if slot < outputs && first + slot < signal.length {
//!                 output[first + slot] = y[k][part];
//!             }
//!         }
//!     }
//! }
//! ```
//!
//! ### Slots in a block
//!
//! A block has `points` slots, numbered from 0. Each lane holds eight of them,
//! two in each column of a `mat4x2f`. The first slot in column `k` is
//! `2 * (real_fft_index(k, points, ctx) % (points / 2))`, and the second follows it.
//! With one block per workgroup you can leave out the remainder, as the example does.
//!
//! After [`fft_convolve`] or [`fft_correlate`], slot `s` holds output `first + s`
//! of the signal. Only the first [`fft_convolve_outputs`] slots are outputs.
//! The others are zero. Don't store them, because the next block computes those outputs.
//!
//! ### Choosing a block size
//!
//! `points` is the number of samples in a block, a power of two from 8 to
//! `8 * WORKGROUP_SIZE`. The kernel must fit in one block. A block of `points` samples gives
//! `points - length + 1` outputs, because the first outputs of the next block
//! need its last samples again.
//!
//! Choose the largest block that fits, `8 * WORKGROUP_SIZE`. On an M1 Max, for
//! every kernel length tried, it was within about 10% of the fastest block size
//! with the same number of lanes. A block only twice as long as the kernel took
//! up to 1.6 times as long as the fastest, again with the same number of lanes.
//!
//! | Lanes | Largest block | Longest kernel that leaves half a block of outputs |
//! | --- | --- | --- |
//! | 64 | 512 | 257 |
//! | 128 | 1024 | 513 |
//! | 256 | 2048 | 1025 |
//!
//! Use the same `points` for the kernel's spectrum and for the signal. With
//! smaller blocks, each group of `points / 8` consecutive lanes filters its
//! own block. Give each group its own `first`. If the workgroup size is not a
//! multiple of `points / 8`, the last lanes have no block. For them
//! [`real_fft_index`](nibe_gpu::collectives::fft::real_fft_index) returns
//! [`FFT_NO_INDEX`](nibe_gpu::collectives::fft::FFT_NO_INDEX). Check for it before storing.
//!
//! ### Kernels longer than a block
//!
//! Split the weights into parts, transform each part, and add the results. For
//! a part that starts at weight `p`, pass `first - p` to [`fft_convolve`] or
//! `first + p` to [`fft_correlate`]. Give every part the `centre` of the whole
//! kernel, not half of its own length. Otherwise the result is shifted.
//!
//! It takes less work to add the products of the spectra and transform back
//! once. This function does so for `PARTS` parts of `part_length` weights. The
//! spectrum of each part follows the one before it in the buffer.
//!
//! ```wesl
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::fft::{inverse_real_fft, real_fft, real_fft_index, real_fft_mul};
//! import nibe_gpu::signal::fft_convolution::{FftKernel, fft_convolve_sample};
//!
//! @group(0) @binding(0) var<storage, read> samples: array<f32>;
//! @group(0) @binding(1) var<storage, read> spectra: array<vec2f>;
//!
//! const PARTS = 4u;
//!
//! // Call with a power of two lanes and `points` equal to `8 * WORKGROUP_SIZE`.
//! fn filtered_in_parts(first: i32, part_length: u32, centre: u32, points: u32, ctx: WorkgroupContext) -> mat4x2f {
//!     var total: mat4x2f;
//!     for (var part = 0u; part < PARTS; part++) {
//!         let kernel = FftKernel(part * (points / 2u), part_length, centre);
//!         let start = first - i32(part * part_length);
//!         var x: mat4x2f;
//!         var h: mat4x2f;
//!         for (var i = 0u; i < 8u; i++) {
//!             let element = real_fft_index(i / 2u, points, ctx);
//!             let sample = fft_convolve_sample(2u * element + i % 2u, start, kernel, points);
//!             if sample >= 0i && u32(sample) < arrayLength(&samples) { x[i / 2u][i % 2u] = samples[sample]; }
//!             h[i / 2u] = spectra[kernel.first + element];
//!         }
//!         total += real_fft_mul(real_fft(x, points, ctx), h, points, ctx);
//!     }
//!     return inverse_real_fft(total, points, ctx);
//! }
//! ```
//!
//! Each block has `points - part_length + 1` outputs. Ignore the slots after them.
//!
//! ### Large values
//!
//! The transforms add up a whole block before the final division by `points`.
//! A block can therefore overflow once its results reach about 2^128 divided by
//! `points`, although the results themselves would fit in an `f32`. The direct functions
//! don't have this limit. Scale very large samples or weights down first.
//!
//! ### Accuracy
//!
//! A strong sound anywhere in a block adds rounding error to every output of that
//! block, even where the filter removes the sound. In the direct functions it
//! affects only the outputs whose kernel covers it. If a signal has a large
//! average that you don't need, subtract it first.
//!
//! In the same way, one NaN or infinity among the samples of a block can spoil all of its outputs.
//!
//! ### Your own buffers
//!
//! [`fft_convolve`] and [`fft_correlate`] need read-only storage buffers and a compiler with
//! [`unrestricted_pointer_parameters`](../workgroup.md#compiler-support). For
//! any other storage, load the samples yourself. [`fft_convolve_sample`] and
//! [`fft_correlate_sample`] say which sample belongs in each slot of a block,
//! and work with every compiler:
//!
//! ```wesl
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::fft::{inverse_real_fft, real_fft, real_fft_index, real_fft_mul};
//! import nibe_gpu::signal::fft_convolution::{FftKernel, fft_convolve_sample};
//!
//! @group(0) @binding(0) var<storage, read_write> samples: array<f32>;
//! @group(0) @binding(1) var<storage, read> spectrum: array<vec2f>;
//!
//! // Call with a power of two lanes and `points` equal to `8 * WORKGROUP_SIZE`.
//! fn filtered(first: i32, kernel: FftKernel, points: u32, ctx: WorkgroupContext) -> mat4x2f {
//!     var x: mat4x2f;
//!     var h: mat4x2f;
//!     for (var k = 0u; k < 4u; k++) {
//!         let element = real_fft_index(k, points, ctx);
//!         for (var part = 0u; part < 2u; part++) {
//!             let sample = fft_convolve_sample(2u * element + part, first, kernel, points);
//!             if sample >= 0i && u32(sample) < arrayLength(&samples) { x[k][part] = samples[sample]; }
//!         }
//!         h[k] = spectrum[kernel.first + element];
//!     }
//!     // To correlate, use `real_fft_mul_conj` here and `fft_correlate_sample`
//!     // above, which takes no `points`.
//!     let product = real_fft_mul(real_fft(x, points, ctx), h, points, ctx);
//!     return inverse_real_fft(product, points, ctx);
//! }
//! ```
//!
//! Here the slots after the last output hold leftover values instead of
//! zeros. Ignore them.
//!
//! Store the outputs in a different buffer from the samples. Neighbouring blocks read
//! samples from each other's output range, so storing in place would change
//! their inputs. In place is safe only when a dispatch filters a single block and
//! calls `storageBarrier()` between the loads and the first store.

// Provenance: original Nibe code. The block scheme is overlap-save: blocks
// overlap in the samples they read, so each output is written by one block.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::bits::power_of_two::is_power_of_two_u32;
import nibe_gpu::collectives::fft::{
    FFT_NO_INDEX,
    inverse_real_fft,
    real_fft,
    real_fft_index,
    real_fft_mul,
    real_fft_mul_conj
};
import nibe_gpu::signal::convolution::SampleRange;

/// Where a kernel's spectrum lies in its buffer, and how the kernel lines up
/// with the signal.
public struct FftKernel {
    /// Index of the spectrum's first element in the buffer. The spectrum fills
    /// `points / 2` elements.
    first: u32,

    /// Number of weights in the kernel, not the size of its spectrum.
    length: u32,

    /// The weight that lines up with the output sample, counted from the start
    /// of the kernel. Use `length / 2u` to centre the kernel, or `0u` for a
    /// [`fft_convolve`] that uses only the current and earlier samples.
    centre: u32,
}

/// Returns how many outputs each block gives: `points - length + 1`. Place
/// consecutive blocks this many samples apart.
///
/// `length` is the number of weights and `points` the size of a block.
///
/// Returns zero if the kernel is empty or longer than a block, or if `points`
/// is not a power of two from 8 to `8 * WORKGROUP_SIZE`.
@must_use public fn fft_convolve_outputs(length: u32, points: u32) -> u32 {
    let fits =
        is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE && length > 0u
        && length <= points;
    return select(0u, points - length + 1u, fits);
}

/// Returns the index of the signal sample to load into `slot` of a block
/// before a convolution, for use with your own loads. [`fft_convolve`] does this for you.
///
/// `slot` counts from 0 to `points - 1`. The module introduction shows which
/// slots each lane holds. `first`, `kernel` and `points` have the same meaning
/// and limits as for [`fft_convolve`].
///
/// The index counts from the start of the signal. It can be negative or past
/// the end. Load zero there.
@must_use
public fn fft_convolve_sample(slot: u32, first: i32, kernel: FftKernel, points: u32) -> i32 {
    // The block is circular, so the samples before the first output go at its end.
    let earlier = slot + kernel.length > points;
    return first + bitcast<i32>(kernel.centre + slot - select(0u, points, earlier));
}

/// Returns the index of the signal sample to load into `slot` of a block
/// before a correlation, for use with your own loads. [`fft_correlate`] does this for you.
///
/// `slot` counts from 0 to one less than the block's `points`. The module
/// introduction shows which slots each lane holds. `first` and `kernel` have
/// the same meaning and limits as for [`fft_correlate`].
///
/// The index counts from the start of the signal. It can be negative or past
/// the end. Load zero there.
@must_use public fn fft_correlate_sample(slot: u32, first: i32, kernel: FftKernel) -> i32 {
    return first + bitcast<i32>(slot - kernel.centre);
}

/// Returns this lane's part of the spectrum of a kernel, for
/// [`fft_convolve`] and [`fft_correlate`]. Store it in a buffer and reuse it for every block.
///
/// `kernel` is the range of `weights` to use. It must lie within the buffer.
/// `points` is the size of a block and must be the same as in the later calls.
///
/// The spectrum has `points / 2` elements. Store column `k` at the element
/// that [`real_fft_index`](nibe_gpu::collectives::fft::real_fft_index) gives
/// for `k` and `points`. It is the packed spectrum of the weights followed by zeros,
/// as [`real_fft`](nibe_gpu::collectives::fft::real_fft) describes.
///
/// Each group of `points / 8` consecutive lanes transforms the `kernel` its
/// lanes pass, so one call can prepare several kernels. Lanes without a
/// block return zeros. So do all lanes of a kernel that is empty or
/// longer than `points`, and every lane if `points` is not a power of two from 8 to
/// `8 * WORKGROUP_SIZE`.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// Needs up to `4 * WORKGROUP_SIZE` free ordinary scratch words and releases
/// them before returning. Eight-sample blocks need none. If space runs out,
/// it records the shortfall and returns zeros. Discard the result if
/// `scratch_max_missing(ctx)` is nonzero.
public fn fft_kernel_spectrum(
    weights: ptr<storage, array<f32>, read>,
    kernel: SampleRange,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    // A kernel that doesn't fit is treated as empty.
    let length = select(0u, kernel.length, fft_convolve_outputs(kernel.length, points) > 0u);
    let slots = first_slots(points, ctx);

    // Leave zeros after the last weight.
    var values = mat4x2f();
    for(var k = 0u; k < 4u; k++) {
        for(var part = 0u; part < 2u; part++) {
            let slot = slots[k] + part;
            if slot < length {
                values[k][part] = (*weights)[kernel.first + slot];
            }
        }
    }
    return real_fft(values, points, ctx);
}

/// Returns this lane's part of a block of a signal convolved with a
/// long kernel. For short kernels, use
/// [`convolve`](nibe_gpu::signal::convolution::convolve_f32).
///
/// Output `slot` of the block is the sum of the samples at `first + slot - offset`
/// times the corresponding weights. The offset of weight `j` is
/// `j - kernel.centre`. No normalization is applied.
///
/// Pass the following:
///
/// - `signal` is the range of `samples` to use. It must lie within the buffer.
///   Samples outside it count as zero and are never read.
/// - `first` is the index of the block's first output, counted from the start
///   of the signal. It can be negative.
/// - `spectra` holds the result of [`fft_kernel_spectrum`] for the same `points`, and
///   `kernel` says where.
/// - `points` is the size of a block, a power of two from 8 to `8 * WORKGROUP_SIZE`.
///
/// The module introduction shows which slots each lane holds. A block has
/// [`fft_convolve_outputs`] outputs. The slots after them are zero, so don't
/// store them.
///
/// Each group of `points / 8` consecutive lanes computes one block. Lanes of
/// one group must agree on every argument. Different groups can use different signals,
/// kernels and `first`. Lanes without a block return zeros. So do all
/// lanes of a block if the kernel is empty or longer than `points`, and every
/// lane if `points` is invalid.
///
/// Requires `signal.length` and `kernel.centre` to be at most 2^30, and
/// `first` to be between -2^30 and 2^30.
///
/// The rounding error of each output can reach about 2^-20 times the largest
/// sample in the block times the sum of the weights' magnitudes. A strong
/// sound that the filter removes still adds this error to weak outputs.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// Needs up to `4 * WORKGROUP_SIZE` free ordinary scratch words and releases
/// them before returning. Eight-sample blocks need none. If space runs out,
/// it records the shortfall and returns zeros. Discard the result if
/// `scratch_max_missing(ctx)` is nonzero.
public fn fft_convolve(
    samples: ptr<storage, array<f32>, read>,
    signal: SampleRange,
    first: i32,
    spectra: ptr<storage, array<vec2f>, read>,
    kernel: FftKernel,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    let outputs = fft_convolve_outputs(kernel.length, points);
    let slots = first_slots(points, ctx);

    // Load this lane's samples and its part of the kernel's spectrum.
    var x = mat4x2f();
    var h = mat4x2f();
    if outputs > 0u && slots.x != no_slot {
        for(var k = 0u; k < 4u; k++) {
            for(var part = 0u; part < 2u; part++) {
                // A negative index becomes a large one, outside the signal.
                let sample =
                    bitcast<u32>(fft_convolve_sample(slots[k] + part, first, kernel, points));
                if sample < signal.length {
                    x[k][part] = (*samples)[signal.first + sample];
                }
            }
            h[k] = (*spectra)[kernel.first + slots[k] / 2u];
        }
    }

    // Multiplying the spectra filters the block as if it were circular.
    let product = real_fft_mul(real_fft(x, points, ctx), h, points, ctx);
    var y = inverse_real_fft(product, points, ctx);

    // Clear the values that mix both ends of the block.
    for(var k = 0u; k < 4u; k++) {
        y[k] = select(vec2f(), y[k], slots[k] + vec2u(0u, 1u) < vec2u(outputs));
    }
    return y;
}

/// Returns this lane's part of a block of a signal correlated with a
/// long kernel. For short kernels, use
/// [`correlate`](nibe_gpu::signal::convolution::correlate_f32).
///
/// Output `slot` of the block is the sum of the samples at `first + slot + offset`
/// times the corresponding weights. The offset of weight `j` is
/// `j - kernel.centre`. No normalization is applied.
///
/// Pass the following:
///
/// - `signal` is the range of `samples` to use. It must lie within the buffer.
///   Samples outside it count as zero and are never read.
/// - `first` is the index of the block's first output, counted from the start
///   of the signal. It can be negative.
/// - `spectra` holds the result of [`fft_kernel_spectrum`] for the same `points`, and
///   `kernel` says where.
/// - `points` is the size of a block, a power of two from 8 to `8 * WORKGROUP_SIZE`.
///
/// The module introduction shows which slots each lane holds. A block has
/// [`fft_convolve_outputs`] outputs. The slots after them are zero, so don't
/// store them.
///
/// Each group of `points / 8` consecutive lanes computes one block. Lanes of
/// one group must agree on every argument. Different groups can use different signals,
/// kernels and `first`. Lanes without a block return zeros. So do all
/// lanes of a block if the kernel is empty or longer than `points`, and every
/// lane if `points` is invalid.
///
/// Requires `signal.length` and `kernel.centre` to be at most 2^30, and
/// `first` to be between -2^30 and 2^30.
///
/// The rounding error of each output can reach about 2^-20 times the largest
/// sample in the block times the sum of the weights' magnitudes. A strong
/// sound that the filter removes still adds this error to weak outputs.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// Needs up to `4 * WORKGROUP_SIZE` free ordinary scratch words and releases
/// them before returning. Eight-sample blocks need none. If space runs out,
/// it records the shortfall and returns zeros. Discard the result if
/// `scratch_max_missing(ctx)` is nonzero.
public fn fft_correlate(
    samples: ptr<storage, array<f32>, read>,
    signal: SampleRange,
    first: i32,
    spectra: ptr<storage, array<vec2f>, read>,
    kernel: FftKernel,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    let outputs = fft_convolve_outputs(kernel.length, points);
    let slots = first_slots(points, ctx);

    // Load this lane's samples and its part of the kernel's spectrum.
    var x = mat4x2f();
    var h = mat4x2f();
    if outputs > 0u && slots.x != no_slot {
        for(var k = 0u; k < 4u; k++) {
            for(var part = 0u; part < 2u; part++) {
                // A negative index becomes a large one, outside the signal.
                let sample = bitcast<u32>(fft_correlate_sample(slots[k] + part, first, kernel));
                if sample < signal.length {
                    x[k][part] = (*samples)[signal.first + sample];
                }
            }
            h[k] = (*spectra)[kernel.first + slots[k] / 2u];
        }
    }

    // Multiplying the spectra filters the block as if it were circular.
    let product = real_fft_mul_conj(real_fft(x, points, ctx), h, points, ctx);
    var y = inverse_real_fft(product, points, ctx);

    // Clear the values that mix both ends of the block.
    for(var k = 0u; k < 4u; k++) {
        y[k] = select(vec2f(), y[k], slots[k] + vec2u(0u, 1u) < vec2u(outputs));
    }
    return y;
}

// Marks the columns of a lane without a block. It is above every slot, and
// adding 1 doesn't wrap it around to zero.
const no_slot: u32 = 0x80000000u;

// Returns the slot within this lane's block of the first value in each
// column, or `no_slot`.
fn first_slots(points: u32, ctx: WorkgroupContext) -> vec4u {
    let index = real_fft_index(0u, points, ctx);
    let elements = (index & ((points >> 1u) - 1u)) + (points >> 3u) * vec4u(0u, 1u, 2u, 3u);
    return select(2u * elements, vec4u(no_slot), index == FFT_NO_INDEX);
}
