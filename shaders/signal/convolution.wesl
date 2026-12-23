// Generated from src/shaders/signal/convolution.wesl.j2. Do not edit.
//! Apply a kernel of weights to a signal in a storage buffer, one output
//! sample at a time.
//!
//! Each output is a weighted sum of nearby samples. [`convolve`] is the usual way to
//! apply a filter, such as one designed with [`signal::fir`](signal.md#module-signalfir). [`correlate`]
//! measures how well a signal matches a pattern at each position. They differ
//! only in direction: convolution reverses the kernel and correlation doesn't.
//! For a symmetric kernel of odd length, centred, both give the same result.
//!
//! ```wesl
//! import nibe_gpu::signal::convolution::{SampleRange, convolve_f32};
//!
//! @group(0) @binding(0) var<storage, read> samples: array<f32>;
//! @group(0) @binding(1) var<storage, read> weights: array<f32>;
//! @group(0) @binding(2) var<storage, read_write> output: array<f32>;
//!
//! // Filters one signal that fills the buffer, without shifting it in time.
//! @compute @workgroup_size(64)
//! fn filter_signal(@builtin(global_invocation_id) id: vec3u) {
//!     let signal = SampleRange(0u, arrayLength(&samples));
//!     let kernel = SampleRange(0u, arrayLength(&weights));
//!     if id.x < signal.length {
//!         output[id.x] = convolve_f32(&samples, signal, i32(id.x), &weights, kernel, kernel.length / 2u);
//!     }
//! }
//! ```
//!
//! [`signal::fir`](signal.md#module-signalfir) shows how to compute the weights.
//!
//! ### Several signals in one buffer
//!
//! A [`SampleRange`] says where a signal lies in its buffer. Samples outside
//! it count as zero and are never read, so neighbouring signals don't mix. The
//! kernel has its own range, so one buffer can hold several filters.
//!
//! ### Alignment
//!
//! `centre` is the element of the kernel that lines up with the output sample.
//! For [`convolve`]:
//!
//! - `kernel.length / 2u` centres the kernel. A symmetric filter then doesn't
//!   delay the signal. With an even length, the output falls half a sample
//!   later than its index.
//! - `0u` makes the filter causal: it uses only the current and
//!   earlier samples, as a filter for live sound must. A symmetric filter then delays the signal by
//!   half its length.
//!
//! For [`correlate`], `kernel.length / 2u` also centres the kernel, but an even length
//! puts the output half a sample earlier than its index. `0u` lines the start of the pattern up with
//! the output sample.
//!
//! ### Edges
//!
//! Near the ends of a signal, part of the kernel covers zeros, so a
//! filter fades in and out there. A causal convolution has a tail after the
//! last sample. To keep it, compute outputs up to index `signal.length + kernel.length - 2`.
//!
//! Each output reads up to `kernel.length` samples, so long kernels are slow.
//! For `f32` samples, [`signal::fft_convolution`](signal.md#module-signalfft_convolution)
//! gives the same results apart from rounding, and was faster from about 20 weights on
//! an Apple M1 Max. A [recursive filter](signal.md#module-signalbiquad) can need
//! even less work.
//!
//! For images and volumes, see [`filtering::convolution`](filtering.md#module-filteringconvolution).
//!
//! ### Your own buffers
//!
//! [`convolve`] and [`correlate`] need read-only storage buffers of `f32` or
//! `vec2f`, and a compiler with
//! [`unrestricted_pointer_parameters`](../workgroup.md#compiler-support). For any other
//! storage or type, write the loop yourself. [`convolve_overlap`] and
//! [`correlate_overlap`] give the elements to read, and work with every compiler:
//!
//! ```wesl
//! import nibe_gpu::signal::convolution::{SampleRange, convolve_overlap};
//!
//! @group(0) @binding(0) var<storage, read_write> frames: array<vec4f>;
//! @group(0) @binding(1) var<storage, read> weights: array<f32>;
//!
//! fn filtered(signal: SampleRange, index: i32, kernel: SampleRange) -> vec4f {
//!     let overlap = convolve_overlap(signal, index, kernel, 0u);
//!     var sum = vec4f();
//!     for (var k = 0u; k < overlap.count; k++) {
//!         // Samples run backwards. With `correlate_overlap`, add `k` instead.
//!         sum += weights[overlap.first_weight + k] * frames[overlap.first_sample - k];
//!     }
//!     return sum;
//! }
//! ```

// Provenance: original Nibe code.

/// Where a signal or kernel lies in its buffer.
public struct SampleRange {
    /// Index of the first element in the buffer.
    first: u32,

    /// Number of elements. Zero makes an empty range.
    length: u32,
}

/// Returns one sample of a signal convolved with a kernel: the sum of the
/// samples at `index - offset` times the corresponding weights. The offset
/// of weight `j` is `j - centre`. No normalization is applied.
///
/// `signal` and `kernel` are the ranges of `samples` and `weights` to use.
/// Both must lie within their buffers. `index` and `centre` count from the start of
/// their range, not of the buffer. See the module introduction for how to
/// choose `centre`.
///
/// `index` can be negative or past the end of the signal. Samples outside
/// `signal` count as zero and are never read. An empty `signal` or `kernel` gives zero.
///
/// Requires both lengths to be at most 2^30 and `centre` to be below 2^31.
/// Rounding error grows with the number of weights and the sum of absolute
/// products. Cancellation can leave a large relative error.
///
/// @family convolve
/// @variant type=f32
@must_use
public fn convolve_f32(
    samples: ptr<storage, array<f32>, read>,
    signal: SampleRange,
    index: i32,
    weights: ptr<storage, array<f32>, read>,
    kernel: SampleRange,
    centre: u32,
) -> f32 {
    let overlap = convolve_overlap(signal, index, kernel, centre);
    var sum = 0.0;
    for(var k = 0u; k < overlap.count; k++) {
        sum += (*weights)[overlap.first_weight + k] * (*samples)[overlap.first_sample - k];
    }
    return sum;
}

/// Returns one sample of a signal correlated with a kernel: the sum of the
/// samples at `index + offset` times the corresponding weights. The offset
/// of weight `j` is `j - centre`. No normalization is applied.
///
/// `signal` and `kernel` are the ranges of `samples` and `weights` to use.
/// Both must lie within their buffers. `index` and `centre` count from the start of
/// their range, not of the buffer. See the module introduction for how to
/// choose `centre`.
///
/// `index` can be negative or past the end of the signal. Samples outside
/// `signal` count as zero and are never read. An empty `signal` or `kernel` gives zero.
///
/// Requires both lengths to be at most 2^30 and `centre` to be below 2^31.
/// Rounding error grows with the number of weights and the sum of absolute
/// products. Cancellation can leave a large relative error.
///
/// @family correlate
/// @variant type=f32
@must_use
public fn correlate_f32(
    samples: ptr<storage, array<f32>, read>,
    signal: SampleRange,
    index: i32,
    weights: ptr<storage, array<f32>, read>,
    kernel: SampleRange,
    centre: u32,
) -> f32 {
    let overlap = correlate_overlap(signal, index, kernel, centre);
    var sum = 0.0;
    for(var k = 0u; k < overlap.count; k++) {
        sum += (*weights)[overlap.first_weight + k] * (*samples)[overlap.first_sample + k];
    }
    return sum;
}

/// Returns one sample of a signal convolved with a kernel: the sum of the
/// samples at `index - offset` times the corresponding weights. The offset
/// of weight `j` is `j - centre`. No normalization is applied.
///
/// Applies the same weights to each component separately. Use it for stereo
/// samples, or for complex samples with real weights.
///
/// `signal` and `kernel` are the ranges of `samples` and `weights` to use.
/// Both must lie within their buffers. `index` and `centre` count from the start of
/// their range, not of the buffer. See the module introduction for how to
/// choose `centre`.
///
/// `index` can be negative or past the end of the signal. Samples outside
/// `signal` count as zero and are never read. An empty `signal` or `kernel` gives zero.
///
/// Requires both lengths to be at most 2^30 and `centre` to be below 2^31.
/// Rounding error grows with the number of weights and the sum of absolute
/// products. Cancellation can leave a large relative error.
///
/// @family convolve
/// @variant type=vec2f
@must_use
public fn convolve_vec2f(
    samples: ptr<storage, array<vec2f>, read>,
    signal: SampleRange,
    index: i32,
    weights: ptr<storage, array<f32>, read>,
    kernel: SampleRange,
    centre: u32,
) -> vec2f {
    let overlap = convolve_overlap(signal, index, kernel, centre);
    var sum = vec2f(0.0);
    for(var k = 0u; k < overlap.count; k++) {
        sum += (*weights)[overlap.first_weight + k] * (*samples)[overlap.first_sample - k];
    }
    return sum;
}

/// Returns one sample of a signal correlated with a kernel: the sum of the
/// samples at `index + offset` times the corresponding weights. The offset
/// of weight `j` is `j - centre`. No normalization is applied.
///
/// Applies the same weights to each component separately. Use it for stereo
/// samples, or for complex samples with real weights.
///
/// `signal` and `kernel` are the ranges of `samples` and `weights` to use.
/// Both must lie within their buffers. `index` and `centre` count from the start of
/// their range, not of the buffer. See the module introduction for how to
/// choose `centre`.
///
/// `index` can be negative or past the end of the signal. Samples outside
/// `signal` count as zero and are never read. An empty `signal` or `kernel` gives zero.
///
/// Requires both lengths to be at most 2^30 and `centre` to be below 2^31.
/// Rounding error grows with the number of weights and the sum of absolute
/// products. Cancellation can leave a large relative error.
///
/// @family correlate
/// @variant type=vec2f
@must_use
public fn correlate_vec2f(
    samples: ptr<storage, array<vec2f>, read>,
    signal: SampleRange,
    index: i32,
    weights: ptr<storage, array<f32>, read>,
    kernel: SampleRange,
    centre: u32,
) -> vec2f {
    let overlap = correlate_overlap(signal, index, kernel, centre);
    var sum = vec2f(0.0);
    for(var k = 0u; k < overlap.count; k++) {
        sum += (*weights)[overlap.first_weight + k] * (*samples)[overlap.first_sample + k];
    }
    return sum;
}

/// The part of a kernel that lies over a signal, from [`convolve_overlap`] or
/// [`correlate_overlap`].
///
/// Both indices count from the start of their buffer.
public struct KernelOverlap {
    /// Index of the first weight to use. The others follow in order.
    first_weight: u32,

    /// Index of the sample to multiply it by. The next samples come before it
    /// for a convolution and after it for a correlation.
    first_sample: u32,

    /// Number of weights and samples to multiply. If it is zero, the kernel
    /// misses the signal, the output is zero and the indices have no meaning.
    count: u32,
}

/// Returns which weights and samples to multiply for one output of a
/// convolution, for use in your own loop. [`convolve`] runs that loop for you.
///
/// For each `k` below `count`, multiply weight `first_weight + k` by sample
/// `first_sample - k`. Both stay within their ranges.
///
/// `signal`, `index`, `kernel` and `centre` have the same meaning and limits as for
/// [`convolve`]. The ranges must not end past index 2^32 - 1.
@must_use
public fn convolve_overlap(
    signal: SampleRange,
    index: i32,
    kernel: SampleRange,
    centre: u32,
) -> KernelOverlap {
    // Weight `j` lies over sample `index + centre - j`.
    if signal.length == 0u {
        return KernelOverlap();
    }

    // The sample under weight 0. One before the signal wraps around to at
    // least 2^31. With lengths up to 2^30, that skips the whole kernel below.
    let start = centre + bitcast<u32>(index);

    // Skip the weights over samples past the end, then stop at sample 0.
    let skipped = max(start, signal.length - 1u) - (signal.length - 1u);
    if skipped >= kernel.length {
        return KernelOverlap();
    }
    let sample = start - skipped;
    let count = min(kernel.length - skipped, sample + 1u);

    return KernelOverlap(kernel.first + skipped, signal.first + sample, count);
}

/// Returns which weights and samples to multiply for one output of a
/// correlation, for use in your own loop. [`correlate`] runs that loop for you.
///
/// For each `k` below `count`, multiply weight `first_weight + k` by sample
/// `first_sample + k`. Both stay within their ranges.
///
/// `signal`, `index`, `kernel` and `centre` have the same meaning and limits as for
/// [`correlate`]. The ranges must not end past index 2^32 - 1.
@must_use
public fn correlate_overlap(
    signal: SampleRange,
    index: i32,
    kernel: SampleRange,
    centre: u32,
) -> KernelOverlap {
    // Weight `j` lies over sample `index - centre + j`. Find how far weight 0
    // lies before or after sample 0. One is zero.
    let ahead = bitcast<u32>(max(index, 0i));
    let behind = centre + bitcast<u32>(-min(index, 0i));
    let skipped = max(behind, ahead) - ahead;
    let sample = max(ahead, behind) - behind;

    // Stop at the end of the kernel or of the signal.
    if skipped >= kernel.length || sample >= signal.length {
        return KernelOverlap();
    }
    let count = min(kernel.length - skipped, signal.length - sample);

    return KernelOverlap(kernel.first + skipped, signal.first + sample, count);
}
