// Generated from src/shaders/signal/spectrum.wesl.j2. Do not edit.
//! Read the result of a Fourier transform: which frequency each element
//! stands for, how strong it is, and where a peak lies between two elements.
//!
//! These functions work on one element at a time, such as a column of
//! [`fft`](nibe_gpu::collectives::fft::fft). They expect an unscaled forward transform, where frequency 0 is
//! the sum of the samples.
//!
//! ### Strength of a real signal
//!
//! A real signal splits each frequency between two elements, `f` and
//! `points - f`. The functions here report the total in the first of them:
//!
//! | Element | Factor |
//! | --- | --- |
//! | 0, the constant part | 1 |
//! | 1 up to just below `points / 2` | 2 |
//! | `points / 2` for even `points` | 1 |
//! | Above `points / 2`, already counted | 0 |
//!
//! Adding up all elements therefore counts everything once.
//!
//! Choose by what you want to measure:
//!
//! - [`spectrum_amplitude`] gives the height of a sinusoid, in the units of the samples.
//! - [`spectrum_power`] gives the mean square of a sinusoid.
//! - [`spectrum_density`] gives the power per hertz of noise and other broad
//!   signals. It doesn't depend on the block length.
//!
//! Each takes the correction factors of the
//! [window](signal.md#module-signalwindow) the samples were multiplied by. Pass
//! `1.0` for them if you used none.
//!
//! ```wesl
//! import nibe_gpu::signal::spectrum::{amplitude_to_db_f32, spectrum_amplitude};
//! import nibe_gpu::signal::window::hann_coherent_gain;
//!
//! // The level to draw for element `index` of a Hann-windowed spectrum. A
//! // sinusoid of amplitude 1 is at 0 dB.
//! fn level(value: vec2f, index: u32, points: u32) -> f32 {
//!     let amplitude = spectrum_amplitude(value, index, points, hann_coherent_gain);
//!     return amplitude_to_db_f32(amplitude, -120.0);
//! }
//! ```
//!
//! ### Decibels
//!
//! Decibels measure ratios on a logarithmic scale. Ten times the power is
//! 10 dB more, and ten times the amplitude is 20 dB more, because power grows
//! with the square of the amplitude. Use the function that matches your value.

import nibe_gpu::math::complex::complex_abs_vec2f;
import nibe_gpu::math::consts::{log10_2, log2_10};

// Provenance: original Nibe code.

// The smallest normal `f32`, 2^-126.
const min_normal = 1.1754943508222875e-38;

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per block.
///
/// Elements up to `points / 2` hold frequencies from zero upwards. Those above
/// hold the negative frequencies, ending with `-1`. For even
/// `points`, element `points / 2` could be either sign. This returns it as
/// positive.
///
/// To go back, add `points` to a negative frequency.
///
/// Requires `index < points`.
///
/// @family fft_frequency
/// @variant dim=1d
@must_use public fn fft_frequency_1d(index: u32, points: u32) -> i32 {
    // Wrapping below zero gives the bits of the negative `i32`.
    let half = points >> 1u;
    return bitcast<i32>(select(index, index - points, index > half));
}

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per unit of time or length.
///
/// `sample_rate` is the number of samples per unit. For audio at 48000 samples
/// per second the result is in hertz. For an image at 10 pixels per
/// millimetre, it is in cycles per millimetre. Pass `1.0` for
/// cycles per sample.
///
/// The highest frequency, at element `points / 2`, is positive as in [`fft_frequency`].
///
/// Requires `index < points`.
///
/// @family fft_frequency_per_unit
/// @variant dim=1d
@must_use public fn fft_frequency_per_unit_1d(index: u32, points: u32, sample_rate: f32) -> f32 {
    return f32(fft_frequency_1d(index, points)) * sample_rate / f32(points);
}

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per block.
///
/// Each axis has its own index, size and result.
///
/// Elements up to `points / 2` hold frequencies from zero upwards. Those above
/// hold the negative frequencies, ending with `-1`. For even
/// `points`, element `points / 2` could be either sign. This returns it as
/// positive.
///
/// To go back, add `points` to a negative frequency.
///
/// Requires `index < points` on every axis.
///
/// @family fft_frequency
/// @variant dim=2d
@must_use public fn fft_frequency_2d(index: vec2u, points: vec2u) -> vec2i {
    // Wrapping below zero gives the bits of the negative `i32`.
    let half = points >> vec2u(1u);
    return bitcast<vec2i>(select(index, index - points, index > half));
}

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per unit of time or length.
///
/// Each axis has its own index, size, sample rate and result.
///
/// `sample_rate` is the number of samples per unit. For audio at 48000 samples
/// per second the result is in hertz. For an image at 10 pixels per
/// millimetre, it is in cycles per millimetre. Pass `1.0` for
/// cycles per sample.
///
/// The highest frequency, at element `points / 2`, is positive as in [`fft_frequency`].
///
/// Requires `index < points` on every axis.
///
/// @family fft_frequency_per_unit
/// @variant dim=2d
@must_use
public fn fft_frequency_per_unit_2d(index: vec2u, points: vec2u, sample_rate: vec2f) -> vec2f {
    return vec2f(fft_frequency_2d(index, points)) * sample_rate / vec2f(points);
}

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per block.
///
/// Each axis has its own index, size and result.
///
/// Elements up to `points / 2` hold frequencies from zero upwards. Those above
/// hold the negative frequencies, ending with `-1`. For even
/// `points`, element `points / 2` could be either sign. This returns it as
/// positive.
///
/// To go back, add `points` to a negative frequency.
///
/// Requires `index < points` on every axis.
///
/// @family fft_frequency
/// @variant dim=3d
@must_use public fn fft_frequency_3d(index: vec3u, points: vec3u) -> vec3i {
    // Wrapping below zero gives the bits of the negative `i32`.
    let half = points >> vec3u(1u);
    return bitcast<vec3i>(select(index, index - points, index > half));
}

/// Returns the signed frequency of element `index` of a Fourier transform with
/// `points` elements, in cycles per unit of time or length.
///
/// Each axis has its own index, size, sample rate and result.
///
/// `sample_rate` is the number of samples per unit. For audio at 48000 samples
/// per second the result is in hertz. For an image at 10 pixels per
/// millimetre, it is in cycles per millimetre. Pass `1.0` for
/// cycles per sample.
///
/// The highest frequency, at element `points / 2`, is positive as in [`fft_frequency`].
///
/// Requires `index < points` on every axis.
///
/// @family fft_frequency_per_unit
/// @variant dim=3d
@must_use
public fn fft_frequency_per_unit_3d(index: vec3u, points: vec3u, sample_rate: vec3f) -> vec3f {
    return vec3f(fft_frequency_3d(index, points)) * sample_rate / vec3f(points);
}

// How many elements of a real signal's spectrum element `index` stands for:
// itself and its mirror image, itself alone, or none above the middle.
fn one_sided_factor(index: u32, points: u32) -> f32 {
    let half = points >> 1u;
    let unpaired = index == 0u || 2u * index == points;
    return select(select(2.0, 1.0, unpaired), 0.0, index > half);
}

/// Returns the amplitude of the sinusoid at one element of a real signal's
/// spectrum, in the units of the samples.
///
/// `value` is element `index` of an unscaled forward transform of `points`
/// real samples. Returns `0` for an `index` above `points / 2`, whose share
/// is already counted in its mirror image.
/// At element 0 the result is the magnitude of the mean.
///
/// `coherent_gain` is the mean weight of the window, such as
/// [`hann_coherent_gain`](nibe_gpu::signal::window::hann_coherent_gain). Pass `1.0` without a window.
///
/// The amplitude is right for a sinusoid that completes a whole number of
/// cycles in the block. In between, it reads low, by up to 1.4 dB with a Hann
/// window. [`spectral_peak_amplitude`] or a [flat top window](nibe_gpu::signal::window::flat_top_window) reduces this.
///
/// A window spreads the constant part of a signal into the first few elements.
/// With a Hann window, a constant of 3 reads as 3 in element 0 and as another 3
/// in element 1. Subtract the mean from the samples first to measure low
/// frequencies.
///
/// Requires nonzero `points` and `coherent_gain`.
@must_use
public fn spectrum_amplitude(value: vec2f, index: u32, points: u32, coherent_gain: f32) -> f32 {
    let scale = one_sided_factor(index, points) / (f32(points) * coherent_gain);
    return complex_abs_vec2f(value) * scale;
}

/// Returns the power of the sinusoid at one element of a real signal's
/// spectrum: its mean square, in squared units of the samples.
///
/// `value` is element `index` of an unscaled forward transform of `points`
/// real samples. Returns `0` for an `index` above `points / 2`, whose share
/// is already counted in its mirror image.
/// A sinusoid of amplitude `a` gives `a * a / 2`. A constant `c` gives `c * c`.
///
/// `coherent_gain` is the mean weight of the window, such as
/// [`hann_coherent_gain`](nibe_gpu::signal::window::hann_coherent_gain). Pass `1.0` without a window.
///
/// Without a window, the powers of all elements add up to the mean square of the
/// samples. With one, they add up to about the window's noise bandwidth times as much.
///
/// Requires nonzero `points` and `coherent_gain`.
@must_use
public fn spectrum_power(value: vec2f, index: u32, points: u32, coherent_gain: f32) -> f32 {
    let scaled = value / (f32(points) * coherent_gain);
    return one_sided_factor(index, points) * dot(scaled, scaled);
}

/// Returns the power spectral density at one element of a real signal's
/// spectrum: the power per unit of frequency, in squared units of the samples
/// per hertz for a `sample_rate` in samples per second.
///
/// Use it for noise. Its level stays the same for any block length and window.
/// Average the results of several blocks for a steady estimate.
/// For a sinusoid, use [`spectrum_power`].
///
/// `value` is element `index` of an unscaled forward transform of `points`
/// real samples. Returns `0` for an `index` above `points / 2`, whose share
/// is already counted in its mirror image.
///
/// `coherent_gain` and `noise_bandwidth` describe the window, such as
/// [`hann_coherent_gain`](nibe_gpu::signal::window::hann_coherent_gain) and
/// [`hann_noise_bandwidth`](nibe_gpu::signal::window::hann_noise_bandwidth). Pass `1.0` for both without a window.
///
/// Requires `points`, `sample_rate`, `coherent_gain` and `noise_bandwidth` to
/// be nonzero.
@must_use
public fn spectrum_density(
    value: vec2f,
    index: u32,
    points: u32,
    sample_rate: f32,
    coherent_gain: f32,
    noise_bandwidth: f32,
) -> f32 {
    let width = noise_bandwidth * (sample_rate / f32(points));
    return spectrum_power(value, index, points, coherent_gain) / width;
}

/// Returns an `amplitude` in decibels relative to `1`:
/// $`20\log_{10}(a)`$, but no lower than `floor`.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another amplitude, divide by it first.
/// For a power, use [`power_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 3e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family amplitude_to_db
/// @variant type=f32
@must_use public fn amplitude_to_db_f32(amplitude: f32, floor: f32) -> f32 {
    const scale = 20.0 * log10_2;
    let level = scale * log2(max(amplitude, f32(min_normal)));
    return select(floor, max(level, floor), amplitude > 0.0);
}

/// Returns the amplitude at a level of `db` decibels relative to `1`:
/// $`10^{d / 20}`$ for a level $`d`$.
///
/// Undoes [`amplitude_to_db`], except that a level at its `floor` gives a small
/// amplitude and not zero.
///
/// Requires `db` from -750 to 750. The relative error is at most about
/// $`(4 + |d| / 2) \cdot 2^{-23}`$.
///
/// @family db_to_amplitude
/// @variant type=f32
@must_use public fn db_to_amplitude_f32(db: f32) -> f32 {
    const scale = log2_10 / 20.0;
    return exp2(scale * db);
}

/// Returns an `amplitude` in decibels relative to `1`:
/// $`20\log_{10}(a)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another amplitude, divide by it first.
/// For a power, use [`power_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 3e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family amplitude_to_db
/// @variant type=vec2f
@must_use public fn amplitude_to_db_vec2f(amplitude: vec2f, floor: vec2f) -> vec2f {
    const scale = 20.0 * log10_2;
    let level = scale * log2(max(amplitude, vec2f(min_normal)));
    return select(floor, max(level, floor), amplitude > vec2f(0.0));
}

/// Returns the amplitude at a level of `db` decibels relative to `1`:
/// $`10^{d / 20}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`amplitude_to_db`], except that a level at its `floor` gives a small
/// amplitude and not zero.
///
/// Requires `db` from -750 to 750. The relative error is at most about
/// $`(4 + |d| / 2) \cdot 2^{-23}`$.
///
/// @family db_to_amplitude
/// @variant type=vec2f
@must_use public fn db_to_amplitude_vec2f(db: vec2f) -> vec2f {
    const scale = log2_10 / 20.0;
    return exp2(scale * db);
}

/// Returns an `amplitude` in decibels relative to `1`:
/// $`20\log_{10}(a)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another amplitude, divide by it first.
/// For a power, use [`power_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 3e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family amplitude_to_db
/// @variant type=vec3f
@must_use public fn amplitude_to_db_vec3f(amplitude: vec3f, floor: vec3f) -> vec3f {
    const scale = 20.0 * log10_2;
    let level = scale * log2(max(amplitude, vec3f(min_normal)));
    return select(floor, max(level, floor), amplitude > vec3f(0.0));
}

/// Returns the amplitude at a level of `db` decibels relative to `1`:
/// $`10^{d / 20}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`amplitude_to_db`], except that a level at its `floor` gives a small
/// amplitude and not zero.
///
/// Requires `db` from -750 to 750. The relative error is at most about
/// $`(4 + |d| / 2) \cdot 2^{-23}`$.
///
/// @family db_to_amplitude
/// @variant type=vec3f
@must_use public fn db_to_amplitude_vec3f(db: vec3f) -> vec3f {
    const scale = log2_10 / 20.0;
    return exp2(scale * db);
}

/// Returns an `amplitude` in decibels relative to `1`:
/// $`20\log_{10}(a)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another amplitude, divide by it first.
/// For a power, use [`power_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 3e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family amplitude_to_db
/// @variant type=vec4f
@must_use public fn amplitude_to_db_vec4f(amplitude: vec4f, floor: vec4f) -> vec4f {
    const scale = 20.0 * log10_2;
    let level = scale * log2(max(amplitude, vec4f(min_normal)));
    return select(floor, max(level, floor), amplitude > vec4f(0.0));
}

/// Returns the amplitude at a level of `db` decibels relative to `1`:
/// $`10^{d / 20}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`amplitude_to_db`], except that a level at its `floor` gives a small
/// amplitude and not zero.
///
/// Requires `db` from -750 to 750. The relative error is at most about
/// $`(4 + |d| / 2) \cdot 2^{-23}`$.
///
/// @family db_to_amplitude
/// @variant type=vec4f
@must_use public fn db_to_amplitude_vec4f(db: vec4f) -> vec4f {
    const scale = log2_10 / 20.0;
    return exp2(scale * db);
}

/// Returns a `power` in decibels relative to `1`:
/// $`10\log_{10}(p)`$, but no lower than `floor`.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another power, divide by it first.
/// For an amplitude, use [`amplitude_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 1.5e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family power_to_db
/// @variant type=f32
@must_use public fn power_to_db_f32(power: f32, floor: f32) -> f32 {
    const scale = 10.0 * log10_2;
    let level = scale * log2(max(power, f32(min_normal)));
    return select(floor, max(level, floor), power > 0.0);
}

/// Returns the power at a level of `db` decibels relative to `1`:
/// $`10^{d / 10}`$ for a level $`d`$.
///
/// Undoes [`power_to_db`], except that a level at its `floor` gives a small
/// power and not zero.
///
/// Requires `db` from -375 to 375. The relative error is at most about
/// $`(4 + |d|) \cdot 2^{-23}`$.
///
/// @family db_to_power
/// @variant type=f32
@must_use public fn db_to_power_f32(db: f32) -> f32 {
    const scale = log2_10 / 10.0;
    return exp2(scale * db);
}

/// Returns a `power` in decibels relative to `1`:
/// $`10\log_{10}(p)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another power, divide by it first.
/// For an amplitude, use [`amplitude_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 1.5e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family power_to_db
/// @variant type=vec2f
@must_use public fn power_to_db_vec2f(power: vec2f, floor: vec2f) -> vec2f {
    const scale = 10.0 * log10_2;
    let level = scale * log2(max(power, vec2f(min_normal)));
    return select(floor, max(level, floor), power > vec2f(0.0));
}

/// Returns the power at a level of `db` decibels relative to `1`:
/// $`10^{d / 10}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`power_to_db`], except that a level at its `floor` gives a small
/// power and not zero.
///
/// Requires `db` from -375 to 375. The relative error is at most about
/// $`(4 + |d|) \cdot 2^{-23}`$.
///
/// @family db_to_power
/// @variant type=vec2f
@must_use public fn db_to_power_vec2f(db: vec2f) -> vec2f {
    const scale = log2_10 / 10.0;
    return exp2(scale * db);
}

/// Returns a `power` in decibels relative to `1`:
/// $`10\log_{10}(p)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another power, divide by it first.
/// For an amplitude, use [`amplitude_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 1.5e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family power_to_db
/// @variant type=vec3f
@must_use public fn power_to_db_vec3f(power: vec3f, floor: vec3f) -> vec3f {
    const scale = 10.0 * log10_2;
    let level = scale * log2(max(power, vec3f(min_normal)));
    return select(floor, max(level, floor), power > vec3f(0.0));
}

/// Returns the power at a level of `db` decibels relative to `1`:
/// $`10^{d / 10}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`power_to_db`], except that a level at its `floor` gives a small
/// power and not zero.
///
/// Requires `db` from -375 to 375. The relative error is at most about
/// $`(4 + |d|) \cdot 2^{-23}`$.
///
/// @family db_to_power
/// @variant type=vec3f
@must_use public fn db_to_power_vec3f(db: vec3f) -> vec3f {
    const scale = log2_10 / 10.0;
    return exp2(scale * db);
}

/// Returns a `power` in decibels relative to `1`:
/// $`10\log_{10}(p)`$, but no lower than `floor`.
///
/// Works on each component separately.
///
/// Zero has no finite level in decibels, so it gives `floor`, as does any
/// negative input. A `floor` of `-120.0` suits most plots.
///
/// For a level relative to another power, divide by it first.
/// For an amplitude, use [`amplitude_to_db`].
///
/// For an input from 0.5 to 2, the error is at most about 1.5e-6 dB. Elsewhere the
/// relative error is at most about 2^-20.
///
/// @family power_to_db
/// @variant type=vec4f
@must_use public fn power_to_db_vec4f(power: vec4f, floor: vec4f) -> vec4f {
    const scale = 10.0 * log10_2;
    let level = scale * log2(max(power, vec4f(min_normal)));
    return select(floor, max(level, floor), power > vec4f(0.0));
}

/// Returns the power at a level of `db` decibels relative to `1`:
/// $`10^{d / 10}`$ for a level $`d`$.
///
/// Works on each component separately.
///
/// Undoes [`power_to_db`], except that a level at its `floor` gives a small
/// power and not zero.
///
/// Requires `db` from -375 to 375. The relative error is at most about
/// $`(4 + |d|) \cdot 2^{-23}`$.
///
/// @family db_to_power
/// @variant type=vec4f
@must_use public fn db_to_power_vec4f(db: vec4f) -> vec4f {
    const scale = log2_10 / 10.0;
    return exp2(scale * db);
}

/// The top of a peak that lies between elements of a spectrum, from
/// [`spectral_peak_amplitude`] or [`spectral_peak_db`].
public struct SpectralPeak {
    /// Position relative to the centre element, from -0.5 to 0.5. Add it to
    /// the element's index or frequency.
    offset: f32,

    /// Estimated height at that position, in the units of the inputs.
    height: f32,
}

/// Estimates where a peak lies between elements, and its height, from the
/// amplitudes of three neighbouring elements.
///
/// `centre` is the largest element of the peak, `left` the element before it
/// and `right` the one after. If a neighbour is larger, `centre` is not the
/// peak and the result stays within half an element of it. Three equal inputs
/// give an offset of `0`.
///
/// `exponent` depends on the window. Use the constant for yours, such as
/// [`hann_peak_exponent`](nibe_gpu::signal::window::hann_peak_exponent). This is the most accurate choice for those
/// windows. For any other, use [`spectral_peak_db`].
///
/// The largest errors for a single sinusoid:
///
/// | Window | Position, in elements | Height |
/// | --- | --- | --- |
/// | Hann, Hamming | 0.0003 | 0.01 dB |
/// | Blackman | 0.00004 | 0.0005 dB |
/// | Blackman–Harris, Nuttall, Blackman–Nuttall | 0.00003 | 0.0002 dB |
///
/// Noise and other sinusoids within a few elements add to these. So does the
/// mirror image of a real signal, within a few elements of either end of the
/// spectrum.
///
/// The amplitudes can have any scale and must not be negative. The result is
/// zero if `centre` is. Requires an `exponent` from `0.05` to `1`.
@must_use
public fn spectral_peak_amplitude(
    left: f32,
    centre: f32,
    right: f32,
    exponent: f32,
) -> SpectralPeak {
    if centre <= 0.0 {
        return SpectralPeak();
    }

    // Raising the amplitudes to a small power bends the window's main lobe into
    // nearly a parabola. Work relative to the centre, whose power is then 1.
    // Zero is handled apart, since WGSL leaves `pow` of zero open.
    let ratio = vec2f(left, right) / centre;
    let level = select(
            vec2f(0.0),
            pow(max(ratio, vec2f(min_normal)), vec2f(exponent)),
            ratio > vec2f(0.0),
        );
    let drop = select(1.0 - level, vec2f(0.0), ratio >= vec2f(1.0));
    let top = parabola_top(max(drop, vec2f(0.0)));
    return SpectralPeak(
            top.x,
            centre * select(pow(1.0 + top.y, 1.0 / exponent), 1.0, top.y == 0.0),
        );
}

/// Estimates where a peak lies between elements, and its height, from the
/// levels of three neighbouring elements in decibels.
///
/// `centre` is the largest element of the peak, `left` the element before it
/// and `right` the one after. If a neighbour is larger, `centre` is not the
/// peak and the result stays within half an element of it. Three equal inputs
/// give an offset of `0`.
///
/// Use it for windows without a peak exponent, or when only levels are at hand. For
/// a Hann or Blackman window, [`spectral_peak_amplitude`] is about 60 or 200 times
/// more accurate. Pass levels from [`amplitude_to_db`] or [`power_to_db`]. Plain
/// amplitudes give a poor result here.
///
/// The largest errors for a single sinusoid:
///
/// | Window | Position, in elements | Height |
/// | --- | --- | --- |
/// | None | 0.17 | 2.7 dB |
/// | Hann | 0.016 | 0.33 dB |
/// | Kaiser, `beta` of 9 | 0.006 | 0.08 dB |
/// | Gaussian, `sigma` of 1/8 | 0.0002 | 0.001 dB |
///
/// Noise and other sinusoids within a few elements add to these.
@must_use public fn spectral_peak_db(left: f32, centre: f32, right: f32) -> SpectralPeak {
    let top = parabola_top(max(vec2f(centre - left, centre - right), vec2f(0.0)));
    return SpectralPeak(top.x, centre + top.y);
}

// Fits a parabola through three equally spaced points and returns the position
// of its top relative to the middle one, and its height above it. `drop` is how
// far the left and right points lie below the middle, and is not negative. The
// sum then can't cancel, and the position stays within half a step.
fn parabola_top(drop: vec2f) -> vec2f {
    let curvature = drop.x + drop.y;
    if curvature == 0.0 {
        return vec2f(0.0);
    }
    let difference = drop.x - drop.y;
    let offset = 0.5 * difference / curvature;
    return vec2f(offset, 0.25 * difference * offset);
}
