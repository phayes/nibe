// Generated from src/shaders/signal/biquad.wesl.j2. Do not edit.
//! Second-order recursive filters, often called [biquads](https://en.wikipedia.org/wiki/Digital_biquad_filter): low, high and
//! band pass, notch, all pass, peaking and shelving.
//!
//! A recursive filter computes each output from the current sample and a small
//! state that it carries along. It needs only a few operations per sample, even for
//! a very low cutoff where an [FIR filter](signal.md#module-signalfir) would need
//! thousands of weights. In return, samples must be processed in order, and
//! different frequencies are delayed by different amounts.
//!
//! Design a filter once, then step it through the samples. Keep one state per
//! signal:
//!
//! ```wesl
//! import nibe_gpu::signal::biquad::{BiquadState_f32, biquad_low_pass, biquad_step_f32};
//!
//! @group(0) @binding(0) var<storage, read_write> samples: array<f32>;
//!
//! // Removes frequencies above 200 Hz from audio at 48000 samples per second.
//! fn remove_treble() {
//!     let low_pass = biquad_low_pass(200.0 / 48000.0, 0.70710678);
//!     var state = BiquadState_f32();
//!     for (var i = 0u; i < arrayLength(&samples); i++) {
//!         samples[i] = biquad_step_f32(low_pass, &state, samples[i]);
//!     }
//! }
//! ```
//!
//! To filter a stream in blocks, store the state at the end of each block and
//! load it at the start of the next.
//!
//! ### Choosing `frequency` and `q`
//!
//! `frequency` is in cycles per sample: divide a frequency in hertz by the
//! sample rate. The highest frequency a sampled signal can hold is `0.5`.
//! Choose one from `1e-7` to `0.4999999`.
//!
//! `q` sets how sharp the filter is. Choose one from `0.001` to `1000`:
//!
//! - For low- and high-pass filters, `0.70710678` ([`frac_1_sqrt_2`](nibe_gpu::math::consts::frac_1_sqrt_2)) is
//!   the sharpest without a bump. Larger values add a bump
//!   near `frequency`, of about `q` times the amplitude.
//! - For band-pass, notch and peaking filters, `q` is `frequency` divided by
//!   the width of the affected band. Larger values affect a narrower band.
//!
//! For a steeper low- or high-pass filter, run several in a row, each with its
//! own state. [`butterworth_q`] gives their `q` values.
//!
//! ### Accuracy and stability
//!
//! The usual way to run a biquad, from five coefficients called `b0` to `a2`,
//! fails in `f32` for low frequencies. These filters have the same response but
//! keep their accuracy at both ends of the range.
//!
//! This table gives the largest errors of a low-pass filter in tests, for
//! samples up to 1 in size. The first two columns are for noise and a `q` of
//! `0.70710678`. The last is this module's error for a constant signal of 1, for the
//! worst `q` from 0.5 to 2:
//!
//! | `frequency` | Noise | Noise, five coefficients | Constant |
//! | --- | --- | --- | --- |
//! | 0.00001 | 2e-4 | unstable | 1e-3 |
//! | 0.0001 | 4e-6 | 0.04 | 1e-4 |
//! | 0.001 | 2e-6 | 7e-4 | 1e-5 |
//! | 0.01 | 6e-7 | 1e-5 | 2e-6 |
//! | 0.1 to 0.4 | 4e-7 | 4e-7 | 2e-7 |
//! | 0.499 | 2e-7 | 2e-4 | 2e-7 |
//! | 0.49999 | 2e-7 | unstable | 2e-7 |
//!
//! At a low `frequency`, the output stops slightly short of a constant level,
//! because the last steps towards it are too small for an `f32` to add. Near
//! `0.5` the same happens to a signal that alternates between two values: the
//! error is about 1e-5 at `0.499` and 5e-4 at `0.49999`.
//!
//! For a large `q`, errors near `frequency` grow in proportion to `q`, as the
//! output does.
//!
//! The filters stayed stable in tests of up to 400,000 samples across the whole
//! range of `frequency` and `q`, and when switching filters between samples.
//!
//! ### Differences from an analog filter
//!
//! Responses match their analog counterparts exactly at `frequency`, but are
//! squeezed towards the top, so that what an analog filter does at infinite
//! frequency happens at `0.5`. A band near `0.5` is therefore narrower than `q` suggests.

import nibe_gpu::math::complex::complex_div_vec2f;
import nibe_gpu::math::consts::pi;
import nibe_gpu::signal::fir::sinc_f32;
import nibe_gpu::signal::spectrum::db_to_amplitude_f32;

// Provenance: original Nibe code. The filter is the analog state-variable
// filter with trapezoidal integrators, the same discretization as the bilinear
// transform.
//
// With `s` in units of the filter's frequency, every response here is
//
//   H(s) = (high s² + band s + low) / (s² + damping s + 1).
//
// Two integrators in a row produce `s²`, `s` and `1` over that denominator, so
// the outputs only need weighing. An integrator adds `g` times its input at
// both ends of each step, where `g = tan(π frequency)`.
//
// What decides stability in `f32` is how much each step adds to the state.
//
// - For `g <= 1`, `s1' = s1 + 2 g high` and `s2' = s2 + 2 g band`. Both
//   additions are small when `g` is, and exact to a relative rounding error.
//   The damping is part of them, so rounding can't cancel it.
// - For `g > 1`, the state of a slow part flips its sign every sample:
//   `s1' = 2 band - s1` and `s2' = 2 low - s2`. With no input, `band` and `low`
//   are small when `g` is large. Computing them directly from terms with
//   `r = 1 / g` keeps their relative accuracy. Reaching them through
//   `s1 + g high` would subtract nearly equal values, and the rounding error
//   can exceed the damping and make the filter grow without limit.
//
// Substituting `g = 1 / r` in the first form gives the second. The normalization
// `1 / (1 + r (r + damping))` is the same expression in both.

/// A designed filter. Create it with a function such as [`biquad_low_pass`],
/// and run it with [`biquad_step`].
///
/// One filter can serve any number of signals. It holds six `f32` values and a
/// `u32`, and can be stored in a buffer.
public struct Biquad {
    /// How far the state moves per sample, from 0 to 1. It is
    /// $`\tan(\pi f)`$ for a filter's frequency $`f`$, or the reciprocal of
    /// that where `inverted` is 1. Shelving filters scale it by their gain.
    step: f32,

    /// 1 if `step` holds a reciprocal, which it does for frequencies above
    /// about 0.25, otherwise 0.
    inverted: u32,

    /// How quickly the filter settles. It is the reciprocal of `q` for most designs.
    damping: f32,

    /// Reciprocal of $`1 + s(s + d)`$ for a `step` of $`s`$ and a `damping` of $`d`$.
    normalization: f32,

    /// Amount of the low-pass output in the result.
    low: f32,

    /// Amount of the band-pass output in the result.
    band: f32,

    /// Amount of the high-pass output in the result.
    high: f32,
}

// Returns `sin(πx)` for `x` from 0 to 0.5.
fn sin_half_turns(x: f32) -> f32 {
    return pi * x * sinc_f32(x);
}

// Returns `tan(π frequency)`.
fn integrator_gain(frequency: f32) -> f32 {
    return sin_half_turns(frequency) / sin_half_turns(0.5 - frequency);
}

// Builds a filter from its integrator gain, damping and output weights.
fn build(gain: f32, damping: f32, low: f32, band: f32, high: f32) -> Biquad {
    let inverted = gain > 1.0;
    let step = select(gain, 1.0 / gain, inverted);
    return Biquad(
            step,
            u32(inverted),
            damping,
            1.0 / (1.0 + step * (step + damping)),
            low,
            band,
            high,
        );
}

/// Returns a filter that keeps frequencies below `frequency` and removes those
/// above it, falling by 12 dB per octave.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// The amplitude there is `q` times the original.
/// `q` is from `0.001` to `1000`. See the module introduction for how to choose it.
@must_use public fn biquad_low_pass(frequency: f32, q: f32) -> Biquad {
    return build(integrator_gain(frequency), 1.0 / q, 1.0, 0.0, 0.0);
}

/// Returns a filter that keeps frequencies above `frequency` and removes those
/// below it, falling by 12 dB per octave. A constant signal becomes zero.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// The amplitude there is `q` times the original.
/// `q` is from `0.001` to `1000`. See the module introduction for how to choose it.
@must_use public fn biquad_high_pass(frequency: f32, q: f32) -> Biquad {
    return build(integrator_gain(frequency), 1.0 / q, 0.0, 0.0, 1.0);
}

/// Returns a filter that keeps frequencies near `frequency` and removes those
/// further away. The amplitude at `frequency` is unchanged.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `q` is `frequency` divided by the width of the band, measured between the
/// points where the amplitude has fallen by 3 dB. It is from `0.001` to `1000`.
@must_use public fn biquad_band_pass(frequency: f32, q: f32) -> Biquad {
    return build(integrator_gain(frequency), 1.0 / q, 0.0, 1.0 / q, 0.0);
}

/// Returns a filter that removes `frequency` and leaves frequencies further
/// away unchanged. Use it to remove a hum.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `q` is `frequency` divided by the width of the notch, measured between the
/// points where the amplitude has fallen by 3 dB. It is from `0.001` to `1000`.
@must_use public fn biquad_notch(frequency: f32, q: f32) -> Biquad {
    return build(integrator_gain(frequency), 1.0 / q, 1.0, 0.0, 1.0);
}

/// Returns a filter that keeps every amplitude but shifts the phase, by half a turn at
/// `frequency` and by a full turn well above it. Mix its output with the
/// original for a phaser effect.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `q` is from `0.001` to `1000`. Larger values make the change around `frequency`
/// more sudden.
@must_use public fn biquad_all_pass(frequency: f32, q: f32) -> Biquad {
    return build(integrator_gain(frequency), 1.0 / q, 1.0, -1.0 / q, 1.0);
}

/// Returns a filter that raises or lowers the frequencies near `frequency` by
/// `gain_db` decibels and leaves those further away unchanged.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `q` is from `0.001` to `1000`. It is `frequency` divided by the width of the band,
/// measured between the points with half of `gain_db`.
/// `gain_db` can be negative, and is from `-60` to `60`. Two filters
/// with opposite gains cancel.
@must_use public fn biquad_peaking(frequency: f32, q: f32, gain_db: f32) -> Biquad {
    let a = db_to_amplitude_f32(0.5 * gain_db);
    return build(integrator_gain(frequency), 1.0 / (a * q), 1.0, a / q, 1.0);
}

/// Returns a filter that raises or lowers the frequencies below `frequency` by
/// `gain_db` decibels and leaves those above it unchanged. At `frequency`
/// the change is half of `gain_db`.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `gain_db` can be negative, and is from `-60` to `60`. Two filters
/// with opposite gains cancel.
///
/// `q` is from `0.001` to `1000`. At `0.70710678` the change is as steep as it can
/// be without a bump on either side.
@must_use public fn biquad_low_shelf(frequency: f32, q: f32, gain_db: f32) -> Biquad {
    let root = db_to_amplitude_f32(0.25 * gain_db);
    let a = root * root;
    let gain = integrator_gain(frequency) / root;
    return build(gain, 1.0 / q, a * a, a / q, 1.0);
}

/// Returns a filter that raises or lowers the frequencies above `frequency` by
/// `gain_db` decibels and leaves those below it unchanged. At `frequency`
/// the change is half of `gain_db`.
///
/// `frequency` is in cycles per sample, from `1e-7` to `0.4999999`.
/// `gain_db` can be negative, and is from `-60` to `60`. Two filters
/// with opposite gains cancel.
///
/// `q` is from `0.001` to `1000`. At `0.70710678` the change is as steep as it can
/// be without a bump on either side.
@must_use public fn biquad_high_shelf(frequency: f32, q: f32, gain_db: f32) -> Biquad {
    let root = db_to_amplitude_f32(0.25 * gain_db);
    let a = root * root;
    let gain = integrator_gain(frequency) * root;
    return build(gain, 1.0 / q, 1.0, a / q, a * a);
}

/// Returns the `q` of one filter in a chain that forms a
/// [Butterworth filter](https://en.wikipedia.org/wiki/Butterworth_filter), the steepest without a bump for its order.
///
/// `order` is even and at least 2. Use `order / 2` low-pass or high-pass
/// filters in a row, all with the same frequency, and pass `section` from `0`
/// to `order / 2 - 1` for their `q`. The chain falls by `6 * order` dB per
/// octave and lowers the amplitude at that frequency by 3 dB.
///
/// Values of `q` increase with `section`. Running them in this order keeps
/// intermediate results small. The relative error is at most about 2^-19.
@must_use public fn butterworth_q(section: u32, order: u32) -> f32 {
    // `1 / (2 cos θ)` with `θ = π (2 section + 1) / (2 order)`, as a sine.
    let turns = f32(order - 2u * section - 1u) / f32(2u * order);
    return 0.5 / sin_half_turns(turns);
}

/// Returns the response of a filter at `frequency`, as a complex number with
/// the real part first.
///
/// The [magnitude](nibe_gpu::math::complex::complex_abs_vec2f) is the factor by which the filter scales
/// the amplitude of a sinusoid. The
/// [angle](nibe_gpu::math::complex::complex_arg) is how far it moves the phase forward, in radians.
/// Multiply the responses of filters that run in a row.
///
/// `frequency` is in cycles per sample, from `0` to `0.5`.
///
/// The absolute error is about 1e-6 times the largest magnitude of the
/// response. For a `q` above 1, it can be up to `q` times that close to the filter's frequency.
@must_use public fn biquad_response(biquad: Biquad, frequency: f32) -> vec2f {
    // On the unit circle, `s = i tan(π frequency) / g`. Write it as a ratio
    // `i a / b` so that the top frequency, where the tangent is infinite,
    // needs no special case. Only the ratio matters, so scale both to add up to 1.
    let inverted = biquad.inverted != 0u;
    let sine = sin_half_turns(frequency) * select(1.0, biquad.step, inverted);
    let cosine = sin_half_turns(0.5 - frequency) * select(biquad.step, 1.0, inverted);
    let total = sine + cosine;
    let a = sine / total;
    let b = cosine / total;

    // Evaluate both quadratics in `s`, multiplied through by `b²`.
    let numerator = vec2f(biquad.low * b * b - biquad.high * a * a, biquad.band * a * b);
    let denominator = vec2f((b - a) * (b + a), biquad.damping * a * b);
    return complex_div_vec2f(numerator, denominator);
}

/// The memory of a running filter for one signal, updated by
/// [`biquad_step`].
///
/// Start with zeros for a signal that begins from silence. To start as
/// if the signal had always been `x`, set `low` to `x` and `band` to zero.
///
/// @family BiquadState
/// @variant type=f32
public struct BiquadState_f32 {
    /// State of the first integrator.
    band: f32,

    /// State of the second integrator.
    low: f32,
}

/// The memory of a running filter for one 2-channel signal, updated by
/// [`biquad_step`].
///
/// Start with zeros for a signal that begins from silence. To start as
/// if the signal had always been `x`, set `low` to `x` and `band` to zero.
///
/// @family BiquadState
/// @variant type=vec2f
public struct BiquadState_vec2f {
    /// State of the first integrator.
    band: vec2f,

    /// State of the second integrator.
    low: vec2f,
}

/// The memory of a running filter for one 3-channel signal, updated by
/// [`biquad_step`].
///
/// Start with zeros for a signal that begins from silence. To start as
/// if the signal had always been `x`, set `low` to `x` and `band` to zero.
///
/// @family BiquadState
/// @variant type=vec3f
public struct BiquadState_vec3f {
    /// State of the first integrator.
    band: vec3f,

    /// State of the second integrator.
    low: vec3f,
}

/// The memory of a running filter for one 4-channel signal, updated by
/// [`biquad_step`].
///
/// Start with zeros for a signal that begins from silence. To start as
/// if the signal had always been `x`, set `low` to `x` and `band` to zero.
///
/// @family BiquadState
/// @variant type=vec4f
public struct BiquadState_vec4f {
    /// State of the first integrator.
    band: vec4f,

    /// State of the second integrator.
    low: vec4f,
}

/// Returns the filtered value of `sample` and updates `state` for the next one.
///
/// Pass the samples of a signal in order, each with the state left by the
/// one before. Use a separate state for each filter and each signal.
///
/// You can switch to another filter between samples and keep the state. The
/// output then settles to the new filter's. A filter near `0.5` can store large
/// values for a signal that alternates between two values. Switching from it to
/// a much lower frequency then releases them as a loud burst.
///
/// The module introduction gives the accuracy at different frequencies.
///
/// @family biquad_step
/// @variant type=f32
public fn biquad_step_f32(
    biquad: Biquad,
    state: ptr<function, BiquadState_f32>,
    sample: f32,
) -> f32 {
    let r = biquad.step;
    let k = biquad.damping;
    let start = *state;
    let rest = sample - start.low;
    var low: f32;
    var band: f32;
    var high: f32;
    if biquad.inverted == 0u {
        // Solve for the high-pass output, which depends on this step's other
        // outputs. Each integrator moves by the same amount before and after its output.
        high = biquad.normalization * (rest - (r + k) * start.band);
        let band_change = r * high;
        band = start.band + band_change;
        let low_change = r * band;
        low = start.low + low_change;
        *state = BiquadState_f32(band + band_change, low + low_change);
    } else {
        // The same equations for `g = 1 / r`, with each output computed on its
        // own. See the module notes for why no output may use another here.
        low = biquad.normalization * (sample + r * (start.band + (r + k) * start.low));
        band = biquad.normalization * r * (rest + r * start.band);
        high = biquad.normalization * r * (r * rest - (1.0 + r * k) * start.band);
        *state = BiquadState_f32(2.0 * band - start.band, 2.0 * low - start.low);
    }
    return biquad.high * high + biquad.band * band + biquad.low * low;
}

/// Returns the filtered value of `sample` and updates `state` for the next one.
///
/// Filters each component separately with the same filter. Use it for stereo
/// or for several signals at once.
///
/// Pass the samples of a signal in order, each with the state left by the
/// one before. Use a separate state for each filter and each signal.
///
/// You can switch to another filter between samples and keep the state. The
/// output then settles to the new filter's. A filter near `0.5` can store large
/// values for a signal that alternates between two values. Switching from it to
/// a much lower frequency then releases them as a loud burst.
///
/// The module introduction gives the accuracy at different frequencies.
///
/// @family biquad_step
/// @variant type=vec2f
public fn biquad_step_vec2f(
    biquad: Biquad,
    state: ptr<function, BiquadState_vec2f>,
    sample: vec2f,
) -> vec2f {
    let r = biquad.step;
    let k = biquad.damping;
    let start = *state;
    let rest = sample - start.low;
    var low: vec2f;
    var band: vec2f;
    var high: vec2f;
    if biquad.inverted == 0u {
        // Solve for the high-pass output, which depends on this step's other
        // outputs. Each integrator moves by the same amount before and after its output.
        high = biquad.normalization * (rest - (r + k) * start.band);
        let band_change = r * high;
        band = start.band + band_change;
        let low_change = r * band;
        low = start.low + low_change;
        *state = BiquadState_vec2f(band + band_change, low + low_change);
    } else {
        // The same equations for `g = 1 / r`, with each output computed on its
        // own. See the module notes for why no output may use another here.
        low = biquad.normalization * (sample + r * (start.band + (r + k) * start.low));
        band = biquad.normalization * r * (rest + r * start.band);
        high = biquad.normalization * r * (r * rest - (1.0 + r * k) * start.band);
        *state = BiquadState_vec2f(2.0 * band - start.band, 2.0 * low - start.low);
    }
    return biquad.high * high + biquad.band * band + biquad.low * low;
}

/// Returns the filtered value of `sample` and updates `state` for the next one.
///
/// Filters each component separately with the same filter. Use it for stereo
/// or for several signals at once.
///
/// Pass the samples of a signal in order, each with the state left by the
/// one before. Use a separate state for each filter and each signal.
///
/// You can switch to another filter between samples and keep the state. The
/// output then settles to the new filter's. A filter near `0.5` can store large
/// values for a signal that alternates between two values. Switching from it to
/// a much lower frequency then releases them as a loud burst.
///
/// The module introduction gives the accuracy at different frequencies.
///
/// @family biquad_step
/// @variant type=vec3f
public fn biquad_step_vec3f(
    biquad: Biquad,
    state: ptr<function, BiquadState_vec3f>,
    sample: vec3f,
) -> vec3f {
    let r = biquad.step;
    let k = biquad.damping;
    let start = *state;
    let rest = sample - start.low;
    var low: vec3f;
    var band: vec3f;
    var high: vec3f;
    if biquad.inverted == 0u {
        // Solve for the high-pass output, which depends on this step's other
        // outputs. Each integrator moves by the same amount before and after its output.
        high = biquad.normalization * (rest - (r + k) * start.band);
        let band_change = r * high;
        band = start.band + band_change;
        let low_change = r * band;
        low = start.low + low_change;
        *state = BiquadState_vec3f(band + band_change, low + low_change);
    } else {
        // The same equations for `g = 1 / r`, with each output computed on its
        // own. See the module notes for why no output may use another here.
        low = biquad.normalization * (sample + r * (start.band + (r + k) * start.low));
        band = biquad.normalization * r * (rest + r * start.band);
        high = biquad.normalization * r * (r * rest - (1.0 + r * k) * start.band);
        *state = BiquadState_vec3f(2.0 * band - start.band, 2.0 * low - start.low);
    }
    return biquad.high * high + biquad.band * band + biquad.low * low;
}

/// Returns the filtered value of `sample` and updates `state` for the next one.
///
/// Filters each component separately with the same filter. Use it for stereo
/// or for several signals at once.
///
/// Pass the samples of a signal in order, each with the state left by the
/// one before. Use a separate state for each filter and each signal.
///
/// You can switch to another filter between samples and keep the state. The
/// output then settles to the new filter's. A filter near `0.5` can store large
/// values for a signal that alternates between two values. Switching from it to
/// a much lower frequency then releases them as a loud burst.
///
/// The module introduction gives the accuracy at different frequencies.
///
/// @family biquad_step
/// @variant type=vec4f
public fn biquad_step_vec4f(
    biquad: Biquad,
    state: ptr<function, BiquadState_vec4f>,
    sample: vec4f,
) -> vec4f {
    let r = biquad.step;
    let k = biquad.damping;
    let start = *state;
    let rest = sample - start.low;
    var low: vec4f;
    var band: vec4f;
    var high: vec4f;
    if biquad.inverted == 0u {
        // Solve for the high-pass output, which depends on this step's other
        // outputs. Each integrator moves by the same amount before and after its output.
        high = biquad.normalization * (rest - (r + k) * start.band);
        let band_change = r * high;
        band = start.band + band_change;
        let low_change = r * band;
        low = start.low + low_change;
        *state = BiquadState_vec4f(band + band_change, low + low_change);
    } else {
        // The same equations for `g = 1 / r`, with each output computed on its
        // own. See the module notes for why no output may use another here.
        low = biquad.normalization * (sample + r * (start.band + (r + k) * start.low));
        band = biquad.normalization * r * (rest + r * start.band);
        high = biquad.normalization * r * (r * rest - (1.0 + r * k) * start.band);
        *state = BiquadState_vec4f(2.0 * band - start.band, 2.0 * low - start.low);
    }
    return biquad.high * high + biquad.band * band + biquad.low * low;
}
