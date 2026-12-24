// Generated from src/shaders/signal/fir.wesl.j2. Do not edit.
//! Finite impulse response (FIR) filter design: the weights of
//! [windowed-sinc](https://en.wikipedia.org/wiki/Sinc_filter) low-, high- and band-pass filters.
//!
//! An FIR filter replaces each sample with a weighted sum of its neighbours.
//! The functions here give the weight of one neighbour from its `offset`,
//! its distance in samples from the centre of the kernel. Multiply each
//! weight by a [window](nibe_gpu::signal::window::kaiser_window) to end the kernel smoothly.
//!
//! Frequencies are in cycles per sample. Divide a frequency in hertz by the
//! sample rate. The highest a sampled signal can hold is `0.5`.
//!
//! ### Designing a filter
//!
//! 1. Choose how strongly to suppress unwanted frequencies, in decibels, and
//!    how wide a band the filter may take to go from passing to suppressing.
//! 2. Pass both to [`kaiser_tap_count`] for the kernel's length and the first
//!    to [`kaiser_beta`] for its window's shape.
//! 3. Compute the weights and divide them by the gain at a frequency the filter
//!    should pass unchanged. Without this step the gain there is off by up to
//!    the filter's ripple. Sum over the weights, each times:
//!    - 1 for a low-pass filter, which normalizes at frequency 0.
//!    - 1 and -1 in turn, with 1 at the centre, for a high-pass filter, which
//!      normalizes at 0.5.
//!    - `cos(2π * middle * offset)` for a band-pass filter, which normalizes at the
//!      `middle` of its band.
//!
//! This example designs a filter with a cutoff of `0.1` cycles per sample that
//! suppresses frequencies above `0.125` by about 60 dB. The first entry point
//! stores the weights. The second applies them, in a later dispatch.
//!
//! ```wesl
//! import nibe_gpu::signal::convolution::{SampleRange, convolve_f32};
//! import nibe_gpu::signal::fir::{kaiser_beta, kaiser_tap_count, sinc_low_pass};
//! import nibe_gpu::signal::window::kaiser_window_f32;
//!
//! @group(0) @binding(0) var<storage, read_write> designed: array<f32>;
//!
//! // `designed` needs room for `kaiser_tap_count(60.0, 0.05) | 1u` weights, which is 75.
//! @compute @workgroup_size(1)
//! fn design() {
//!     let taps = kaiser_tap_count(60.0, 0.05) | 1u;
//!     let beta = kaiser_beta(60.0);
//!     var total = 0.0;
//!     for (var i = 0u; i < taps; i++) {
//!         let offset = f32(i) - 0.5 * f32(taps - 1u);
//!         let position = f32(i) / f32(taps - 1u);
//!         designed[i] = sinc_low_pass(offset, 0.1) * kaiser_window_f32(position, beta);
//!         total += designed[i];
//!     }
//!     for (var i = 0u; i < taps; i++) { designed[i] /= total; }
//! }
//!
//! @group(0) @binding(1) var<storage, read> weights: array<f32>;
//! @group(0) @binding(2) var<storage, read> samples: array<f32>;
//! @group(0) @binding(3) var<storage, read_write> output: array<f32>;
//!
//! @compute @workgroup_size(64)
//! fn apply(@builtin(global_invocation_id) id: vec3u) {
//!     let signal = SampleRange(0u, arrayLength(&samples));
//!     let kernel = SampleRange(0u, kaiser_tap_count(60.0, 0.05) | 1u);
//!     if id.x < signal.length {
//!         output[id.x] = convolve_f32(&samples, signal, i32(id.x), &weights, kernel, kernel.length / 2u);
//!     }
//! }
//! ```
//!
//! Bind the same buffer as `designed` and later as `weights`. See
//! [`signal::convolution`](signal.md#module-signalconvolution) for signals that share a buffer and for
//! filters that use only past samples.
//!
//! ### Odd and even lengths
//!
//! A kernel with an odd number of weights is centred on a sample. With an even
//! number, every offset ends in `.5` and the result falls halfway between two
//! samples. High-pass filters, and band-pass filters that reach up to `0.5`,
//! need an odd length.
//!
//! For fixed blur kernels, see [`filtering::binomial`](filtering.md#module-filteringbinomial). For recursive filters,
//! which need far fewer operations for a low cutoff, see [`signal::biquad`](signal.md#module-signalbiquad).

import nibe_gpu::math::consts::pi;

// Provenance: original Nibe code. The Kaiser design formulas are from
// J. F. Kaiser, "Nonrecursive digital filter design using the I0-sinh window
// function" (1974).

// Maclaurin coefficients of `sin(πr) / (πr)` in powers of `r²`. For |r| up to
// 0.5 the first omitted term is below 5e-10.
const pi_squared = pi * pi;

const sinc_c1 = -pi_squared / 6.0;

const sinc_c2 = pi_squared * pi_squared / 120.0;

const sinc_c3 = -pi_squared * pi_squared * pi_squared / 5040.0;

const sinc_c4 = pi_squared * pi_squared * pi_squared * pi_squared / 362880.0;

const sinc_c5 = -pi_squared * pi_squared * pi_squared * pi_squared * pi_squared / 39916800.0;

const sinc_c6 = pi_squared * pi_squared * pi_squared * pi_squared * pi_squared * pi_squared
    / 6227020800.0;

/// Returns the normalized [sinc function](https://en.wikipedia.org/wiki/Sinc_function) of `x`:
/// $`\sin(\pi x) / (\pi x)`$, and `1` at zero.
///
/// It is exactly zero at every whole number except zero. Elsewhere the
/// relative error is about 2^-21 or less, including next to those zeros and
/// for large `x`, where WGSL's `sin` has no such guarantee.
///
/// @family sinc
/// @variant type=f32
@must_use public fn sinc_f32(x: f32) -> f32 {
    // Measure `r` from the nearest whole number. This subtraction is exact.
    let whole = round(x);
    let r = x - whole;

    // `sin(πr) / (πr)` for |r| up to 0.5.
    let r2 = r * r;
    let near = 1.0
        + r2
        * (sinc_c1
            + r2 * (sinc_c2 + r2 * (sinc_c3 + r2 * (sinc_c4 + r2 * (sinc_c5 + r2 * sinc_c6)))));

    // `sin(πx)` is `sin(πr)`, negated for an odd whole number.
    let odd = whole != 2.0 * floor(0.5 * whole);
    let is_near = whole == 0.0;
    let ratio = r / select(x, 1.0, is_near);
    return select(select(ratio, -ratio, odd) * near, near, is_near);
}

/// Returns the normalized [sinc function](https://en.wikipedia.org/wiki/Sinc_function) of `x`:
/// $`\sin(\pi x) / (\pi x)`$, and `1` at zero.
///
/// Works on each component separately.
///
/// It is exactly zero at every whole number except zero. Elsewhere the
/// relative error is about 2^-21 or less, including next to those zeros and
/// for large `x`, where WGSL's `sin` has no such guarantee.
///
/// @family sinc
/// @variant type=vec2f
@must_use public fn sinc_vec2f(x: vec2f) -> vec2f {
    // Measure `r` from the nearest whole number. This subtraction is exact.
    let whole = round(x);
    let r = x - whole;

    // `sin(πr) / (πr)` for |r| up to 0.5.
    let r2 = r * r;
    let near = 1.0
        + r2
        * (sinc_c1
            + r2 * (sinc_c2 + r2 * (sinc_c3 + r2 * (sinc_c4 + r2 * (sinc_c5 + r2 * sinc_c6)))));

    // `sin(πx)` is `sin(πr)`, negated for an odd whole number.
    let odd = whole != 2.0 * floor(0.5 * whole);
    let is_near = whole == vec2f(0.0);
    let ratio = r / select(x, vec2f(1.0), is_near);
    return select(select(ratio, -ratio, odd) * near, near, is_near);
}

/// Returns the normalized [sinc function](https://en.wikipedia.org/wiki/Sinc_function) of `x`:
/// $`\sin(\pi x) / (\pi x)`$, and `1` at zero.
///
/// Works on each component separately.
///
/// It is exactly zero at every whole number except zero. Elsewhere the
/// relative error is about 2^-21 or less, including next to those zeros and
/// for large `x`, where WGSL's `sin` has no such guarantee.
///
/// @family sinc
/// @variant type=vec3f
@must_use public fn sinc_vec3f(x: vec3f) -> vec3f {
    // Measure `r` from the nearest whole number. This subtraction is exact.
    let whole = round(x);
    let r = x - whole;

    // `sin(πr) / (πr)` for |r| up to 0.5.
    let r2 = r * r;
    let near = 1.0
        + r2
        * (sinc_c1
            + r2 * (sinc_c2 + r2 * (sinc_c3 + r2 * (sinc_c4 + r2 * (sinc_c5 + r2 * sinc_c6)))));

    // `sin(πx)` is `sin(πr)`, negated for an odd whole number.
    let odd = whole != 2.0 * floor(0.5 * whole);
    let is_near = whole == vec3f(0.0);
    let ratio = r / select(x, vec3f(1.0), is_near);
    return select(select(ratio, -ratio, odd) * near, near, is_near);
}

/// Returns the normalized [sinc function](https://en.wikipedia.org/wiki/Sinc_function) of `x`:
/// $`\sin(\pi x) / (\pi x)`$, and `1` at zero.
///
/// Works on each component separately.
///
/// It is exactly zero at every whole number except zero. Elsewhere the
/// relative error is about 2^-21 or less, including next to those zeros and
/// for large `x`, where WGSL's `sin` has no such guarantee.
///
/// @family sinc
/// @variant type=vec4f
@must_use public fn sinc_vec4f(x: vec4f) -> vec4f {
    // Measure `r` from the nearest whole number. This subtraction is exact.
    let whole = round(x);
    let r = x - whole;

    // `sin(πr) / (πr)` for |r| up to 0.5.
    let r2 = r * r;
    let near = 1.0
        + r2
        * (sinc_c1
            + r2 * (sinc_c2 + r2 * (sinc_c3 + r2 * (sinc_c4 + r2 * (sinc_c5 + r2 * sinc_c6)))));

    // `sin(πx)` is `sin(πr)`, negated for an odd whole number.
    let odd = whole != 2.0 * floor(0.5 * whole);
    let is_near = whole == vec4f(0.0);
    let ratio = r / select(x, vec4f(1.0), is_near);
    return select(select(ratio, -ratio, odd) * near, near, is_near);
}

/// Returns the weight at `offset` samples from the centre of an ideal
/// low-pass filter, which keeps frequencies below `cutoff`:
/// $`2 f \operatorname{sinc}(2 f x)`$ for a cutoff $`f`$ and offset $`x`$.
///
/// `cutoff` is in cycles per sample, from `0` to `0.5`. After windowing, the
/// filter halves the amplitude at `cutoff`.
///
/// The weights of a windowed kernel add up to nearly `1`. Divide by their
/// actual sum to pass a constant signal exactly.
///
/// `offset` can be fractional, so the same function resamples a signal at
/// positions between its samples. The absolute error is at most about 2^-20
/// times `2 * cutoff`. When reducing the sample rate, set `cutoff` to at most
/// half the new rate divided by the old one.
@must_use public fn sinc_low_pass(offset: f32, cutoff: f32) -> f32 {
    return 2.0 * cutoff * sinc_f32(2.0 * cutoff * offset);
}

/// Returns the weight at `offset` samples from the centre of an ideal
/// high-pass filter, which keeps frequencies above `cutoff`.
///
/// `cutoff` is in cycles per sample, from `0` to `0.5`. After windowing, the
/// filter halves the amplitude at `cutoff`.
///
/// Use an odd number of weights, so that each `offset` is a whole number. A
/// kernel of even length always removes the highest frequency, `0.5`. The
/// absolute error is at most about 2^-20.
///
/// The weights of a windowed kernel add up to nearly zero. To remove a
/// constant signal exactly, subtract a [low-pass](nibe_gpu::signal::fir::sinc_low_pass)
/// kernel whose weights add up to `1` from the original sample instead.
@must_use public fn sinc_high_pass(offset: f32, cutoff: f32) -> f32 {
    return sinc_f32(offset) - sinc_low_pass(offset, cutoff);
}

/// Returns the weight at `offset` samples from the centre of an ideal
/// band-pass filter, which keeps frequencies between `low` and `high`.
///
/// `low` and `high` are in cycles per sample, with
/// `0 <= low <= high <= 0.5`. After windowing, the filter halves the amplitude
/// at each of them. For that, the band must be wider than the
/// transition width of [`kaiser_tap_count`].
///
/// For an offset of $`x`$, the absolute error is at most about
/// $`(2 + |x|) \cdot 2^{-21}`$ times twice the width of the band.
///
/// To remove a band instead, add the weights of a low-pass filter at `low`
/// and a high-pass filter at `high`.
@must_use public fn sinc_band_pass(offset: f32, low: f32, high: f32) -> f32 {
    // The difference of two low-pass filters, written as a low-pass filter of
    // half the bandwidth moved to the centre of the band. This keeps a narrow
    // band accurate, where subtracting would cancel.
    let turns = 0.5 * (low + high) * offset;
    let wrapped = abs(turns - round(turns));

    // `cos(2πw) = sin(2π(1/4 - w))`, with an angle from -π/2 to π/2.
    let angle = 0.5 - 2.0 * wrapped;
    let carrier = pi * angle * sinc_f32(angle);
    return 2.0 * (high - low) * sinc_f32((high - low) * offset) * carrier;
}

/// Returns the shape parameter for a [Kaiser window](nibe_gpu::signal::window::kaiser_window) that gives a
/// windowed-sinc filter the requested `attenuation`.
///
/// `attenuation` is how far the filter pushes down unwanted frequencies, in
/// positive decibels. At 60, they keep about a thousandth of their amplitude.
/// Wanted frequencies change by up to the same fraction of their amplitude.
///
/// Returns `0`, a rectangular window, for `attenuation` of 21 or less. That is
/// the least a windowed-sinc filter gives. The relative error in evaluating
/// the formula is at most about 2^-19. Pass the result to
/// `kaiser_window` and the same `attenuation` to [`kaiser_tap_count`].
@must_use public fn kaiser_beta(attenuation: f32) -> f32 {
    // Keep the base positive, since WGSL leaves `pow` of zero open.
    let above = max(attenuation - 21.0, 1e-6);
    let middle = 0.5842 * pow(above, 0.4) + 0.07886 * above;
    let shape = select(middle, 0.1102 * (attenuation - 8.7), attenuation > 50.0);
    return select(shape, 0.0, attenuation <= 21.0);
}

/// Returns the number of weights a Kaiser-windowed sinc filter needs to go from
/// passing to suppressing frequencies within `transition_width`.
///
/// `attenuation` is the suppression in positive decibels, as for
/// [`kaiser_beta`]. `transition_width` is in cycles per sample. The cutoff
/// lies in the middle of it.
///
/// The estimate usually gives the requested attenuation within about 1 dB.
/// It can be an even number. Use `count | 1u` where an odd length is needed.
///
/// Requires a `transition_width` greater than `0` and at most `0.5`, and a
/// result below 2^24.
@must_use public fn kaiser_tap_count(attenuation: f32, transition_width: f32) -> u32 {
    // Below 21 dB the window is rectangular, whose transition is fixed.
    let width = max((attenuation - 7.95) / 14.36, 0.9222);
    return u32(ceil(width / transition_width)) + 1u;
}
