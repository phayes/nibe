// Generated from src/shaders/signal/goertzel.wesl.j2. Do not edit.
//! Measure one frequency in a stream of samples, as the
//! [Goertzel algorithm](https://en.wikipedia.org/wiki/Goertzel_algorithm) does.
//!
//! Use it to detect a few known tones, such as a dialled digit or mains hum. It
//! needs only two numbers of state, works on blocks of any length, and can
//! measure frequencies that fall between those of a Fourier transform. To
//! measure many frequencies at once, use [`fft`](nibe_gpu::collectives::fft::fft).
//!
//! Start from zero, add each sample in order, then take one more step with a
//! sample of zero:
//!
//! ```wesl
//! import nibe_gpu::signal::goertzel::{goertzel_step, goertzel_tone};
//!
//! @group(0) @binding(0) var<storage, read> samples: array<f32>;
//!
//! // The amplitude of a sinusoid at `frequency` cycles per sample.
//! fn tone_amplitude(frequency: f32) -> f32 {
//!     let n = arrayLength(&samples);
//!     let tone = goertzel_tone(frequency);
//!     var sum = vec2f();
//!     for (var i = 0u; i < n; i++) {
//!         sum = goertzel_step(tone, sum, samples[i]);
//!     }
//!     return 2.0 * length(goertzel_step(tone, sum, 0.0)) / f32(n);
//! }
//! ```
//!
//! Multiply the samples by a [window](signal.md#module-signalwindow) first to
//! keep strong tones at other frequencies out of the result. Then also divide
//! by the window's coherent gain.
//!
//! Each step needs the previous one, so one lane processes a block. To share a
//! single tone's block between lanes, multiply each sample by
//! [`complex_root_of_unity`](nibe_gpu::math::complex::complex_root_of_unity)
//! and add the products with a reduction.

import nibe_gpu::math::consts::pi;
import nibe_gpu::signal::fir::sinc_f32;

// Provenance: original Nibe code.
//
// The usual Goertzel recurrence `s = x + 2 cos(ω) s1 - s2` loses its accuracy
// near zero and half the sample rate. In `f32` at 16384 samples, its lowest
// frequencies are wrong by tens of percent. This version keeps the partial
// transform itself, `y = y e^{iω} + x`. Three shears apply the rotation, so
// each step adds a small correction to `y`. Turning by the nearest quarter
// first keeps the shears within an eighth of a turn.

/// A frequency prepared for [`goertzel_step`]. Create it with [`goertzel_tone`].
public struct GoertzelTone {
    /// Sine of the rotation left after `quarter` quarter turns.
    sine: f32,

    /// Tangent of half that rotation.
    half_tangent: f32,

    /// Whole quarter turns per sample: 0, 1 or 2.
    quarter: u32,
}

/// Prepares to measure `frequency`, in cycles per sample.
///
/// `frequency` is from `0` to `0.5`, the highest a sampled signal can hold. For
/// a frequency in hertz, divide by the sample rate. For frequency `k` of an
/// `n`-point Fourier transform, pass `f32(k) / f32(n)`.
///
/// An `f32` rounds most frequencies slightly, by up to 2^-26. Over a million
/// samples that is less than a tenth of a turn.
@must_use public fn goertzel_tone(frequency: f32) -> GoertzelTone {
    // Split off quarter turns. The rest, within an eighth of a turn, is exact.
    let quarters = round(4.0 * frequency);
    let rest = frequency - 0.25 * quarters;

    // `tan(πr) = sin(πr) / (1 - 2 sin²(πr / 2))`.
    let quarter_angle = 0.5 * pi * rest * sinc_f32(0.5 * rest);
    let half_tangent = pi * rest * sinc_f32(rest) / (1.0 - 2.0 * quarter_angle * quarter_angle);
    let sine = 2.0 * pi * rest * sinc_f32(2.0 * rest);
    return GoertzelTone(sine, half_tangent, u32(quarters));
}

/// Returns `sum` after adding the next `sample`.
///
/// Start with a `sum` of zero and pass the samples in order. After the last,
/// call once more with a `sample` of zero. For a `tone` that completes a whole
/// number of cycles in the block, the result is then the
/// complex number that [`fft`](nibe_gpu::collectives::fft::fft) gives for that frequency. For any other tone
/// the magnitude is right, but the phase is measured from the end of the block.
///
/// For `n` samples of a sinusoid at a frequency above 0 and below 0.5, the
/// amplitude is `2 / n` times the magnitude of the result.
/// [`spectrum_amplitude`](nibe_gpu::signal::spectrum::spectrum_amplitude) also handles the two end frequencies.
///
/// Rounding affects the two parts of the result differently. For a sinusoid at
/// the measured frequency:
///
/// - The magnitude is accurate. In tests its relative error was at most 1e-5 for
///   1024 samples and 5e-5 for 16384.
/// - The phase drifts by up to about 2e-7 radians per sample, so by up to
///   0.003 radians for 16384 samples. Tests showed about a quarter of that.
///
/// For a weak or missing tone, the rest of the signal also leaves an error. In
/// tests it was below 2^-15 times the square root of the sum of the squared
/// samples for 1024 samples, and 2^-11 times that for 16384.
@must_use public fn goertzel_step(tone: GoertzelTone, sum: vec2f, sample: f32) -> vec2f {
    // Rotate by the small remainder with three shears.
    var y = sum;
    y.x -= tone.half_tangent * y.y;
    y.y += tone.sine * y.x;
    y.x -= tone.half_tangent * y.y;

    // Rotate by whole quarter turns, which is exact.
    y = select(y, vec2f(-y.y, y.x), tone.quarter == 1u);
    y = select(y, -y, tone.quarter == 2u);
    return vec2f(y.x + sample, y.y);
}
