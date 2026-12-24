// Generated from src/shaders/signal/window.wesl.j2. Do not edit.
//! Window functions: weights that taper a block of samples smoothly towards
//! its ends, evaluated one sample at a time.
//!
//! Multiply a block of samples by a window before a Fourier transform to
//! reduce spectral leakage, the spreading of a frequency into its
//! neighbours that comes from cutting the signal off abruptly at the
//! block's ends. Windows also taper filter kernels, weigh overlapping blocks,
//! and fade images and volumes towards their edges.
//!
//! ### Positions
//!
//! Every window takes a `position` from `0` to `1` across the window, with
//! its peak at `0.5`. Each window is symmetric: it has the same value at
//! `position` and `1 - position`. To weigh sample `i` of a block of `n`
//! samples, choose one of two common conventions:
//!
//! - Symmetric: `f32(i) / f32(n - 1)`. The first and last samples sit on the
//!   window's ends. Use it to taper a filter kernel. Needs `n` of at least `2`.
//! - Periodic: `f32(i) / f32(n)`. The last sample stops one step short of the
//!   end, as if the block repeated. Use it before a Fourier transform and to
//!   overlap blocks.
//!
//! ### Images, volumes and kernels
//!
//! [`hann_separable`] multiplies the per-axis weights. Use global indices
//! to taper a whole image. Use indices within a block to taper each block.
//! For a circular or spherical footprint use [`hann_radial`] with the
//! displacement from the centre expressed in radii.
//! A window scales each texel independently. To mix neighbouring texels,
//! see [Blur an image or volume](../tutorial/texture_filtering.md).
//!
//! The [`symmetric_window_position`] and [`periodic_window_position`]
//! helpers put a singleton axis at the peak. With two samples, a
//! symmetric Hann puts both at zero. To preserve that axis, set its
//! position to `0.5`.
//!
//! ```wesl
//! import nibe_gpu::signal::window::{symmetric_window_position_2d, hann_separable_2d};
//!
//! fn taper(image: texture_2d<f32>, p: vec2u) -> vec4f {
//!     let pos = symmetric_window_position_2d(p, textureDimensions(image));
//!     return textureLoad(image, p, 0u) * hann_separable_2d(pos);
//! }
//! ```
//!
//! When tapering a filter, use the tap position within the kernel. For
//! example, a nine-tap low-pass kernel with cutoff 0.25 cycles per sample
//! has coefficients `0.5 * sinc(0.5 * (i - 4)) * hann_window_f32(i / 8)`
//! for floating-point indices from zero to eight. Here `sinc(x)` means
//! `sin(πx) / (πx)` with value one at zero. Divide each coefficient by
//! their sum to preserve a constant signal.
//!
//! ### Choosing a window
//!
//! - [`hann_window`] is a good default: it reaches zero at both ends.
//! - [`hamming_window`] stops at `0.08` at its ends, which lowers its nearest
//!   side lobes, at the cost of slower falling distant ones.
//! - [`blackman_window`], [`blackman_harris_window`], [`nuttall_window`] and
//!   [`blackman_nuttall_window`] suppress leakage further, roughly in that
//!   order, at the cost of a wider peak in the spectrum. Each window's
//!   documentation gives its peak side lobe.
//! - [`flat_top_window`] measures the amplitude of a sinusoid accurately
//!   wherever it falls between frequency bins, but blurs nearby frequencies
//!   together. It dips below zero near its ends.
//! - [`tukey_window`] keeps the middle flat and tapers only the ends, so it
//!   changes less of the signal.
//! - [`kaiser_window`] has a parameter that trades a narrower peak against
//!   lower side lobes. [`kaiser_beta`](nibe_gpu::signal::fir::kaiser_beta) picks it for a filter.
//! - [`sine_window`], [`triangular_window`], [`welch_window`],
//!   [`gaussian_window`] and [`lanczos_window`] are other common shapes.
//!
//! This example applies a periodic Hann window to a block of samples in a
//! storage buffer before a transform:
//!
//! ```wesl
//! import nibe_gpu::signal::window::hann_window_f32;
//!
//! @group(0) @binding(0) var<storage, read_write> samples: array<f32>;
//!
//! fn apply_window(i: u32) {
//!     let n = arrayLength(&samples);
//!     samples[i] *= hann_window_f32(f32(i) / f32(n));
//! }
//! ```
//!
//! ### Correcting a spectrum for its window
//!
//! A window lowers every value of the spectrum. Two numbers undo this:
//!
//! - The coherent gain is the mean of the weights. Divide by it to get the
//!   amplitude of a sinusoid.
//! - The noise bandwidth is how many frequencies' worth of noise each value of
//!   the spectrum collects. Divide a power by it to measure noise.
//!
//! [`signal::spectrum`](signal.md#module-signalspectrum) takes both. For
//! periodic cosine windows they are constants, such as
//! [`hann_coherent_gain`] and [`hann_noise_bandwidth`]. They hold at any block length above the
//! minimum given with each constant.
//!
//! For any other window, and for symmetric positions, add up the weights and
//! their squares over the block. The coherent gain is `sum / f32(points)`, and
//! [`window_noise_bandwidth`] gives the other. Both depend only on the window
//! and the block length, so compute them once. Without a window, both are `1`.

import nibe_gpu::math::consts::pi;

// Provenance: original Nibe code.
//
// The cosine-sum windows are written as
// `a_0 - a_1 cos(2πp) + a_2 cos(4πp) - ...`. Each is evaluated as a polynomial
// in `u = sin²(πq)`, where `q = min(p, 1 - p)`, using
// `cos(2πkp) = T_k(1 - 2u)` with Chebyshev polynomials `T_k`:
//
// - The `sin` argument stays within [0, π/2], where WGSL bounds its error.
// - Folding `p` onto `q` makes the result exactly symmetric.
// - Near the ends, `u` is small and keeps its relative accuracy, so windows
//   that end at zero don't dip below it.

// `hamming`: cosine-sum coefficients (54, 46) / 100.
const hamming_u0 = (54.0 - 46.0) / 100.0;

const hamming_u1 = (2.0 * 46.0) / 100.0;

// `blackman`: cosine-sum coefficients (42, 50, 8) / 100.
const blackman_u0 = (42.0 - 50.0 + 8.0) / 100.0;

const blackman_u1 = (2.0 * 50.0 - 8.0 * 8.0) / 100.0;

const blackman_u2 = (8.0 * 8.0) / 100.0;

// `blackman_harris`: cosine-sum coefficients (35875, 48829, 14128, 1168) / 100000.
const blackman_harris_u0 = (35875.0 - 48829.0 + 14128.0 - 1168.0) / 100000.0;

const blackman_harris_u1 = (2.0 * 48829.0 - 8.0 * 14128.0 + 18.0 * 1168.0) / 100000.0;

const blackman_harris_u2 = (8.0 * 14128.0 - 48.0 * 1168.0) / 100000.0;

const blackman_harris_u3 = (32.0 * 1168.0) / 100000.0;

// `nuttall`: cosine-sum coefficients (355768, 487396, 144232, 12604) / 1000000.
const nuttall_u0 = (355768.0 - 487396.0 + 144232.0 - 12604.0) / 1000000.0;

const nuttall_u1 = (2.0 * 487396.0 - 8.0 * 144232.0 + 18.0 * 12604.0) / 1000000.0;

const nuttall_u2 = (8.0 * 144232.0 - 48.0 * 12604.0) / 1000000.0;

const nuttall_u3 = (32.0 * 12604.0) / 1000000.0;

// `blackman_nuttall`: cosine-sum coefficients (3635819, 4891775, 1365995, 106411) / 10000000.
const blackman_nuttall_u0 = (3635819.0 - 4891775.0 + 1365995.0 - 106411.0) / 10000000.0;

const blackman_nuttall_u1 = (2.0 * 4891775.0 - 8.0 * 1365995.0 + 18.0 * 106411.0) / 10000000.0;

const blackman_nuttall_u2 = (8.0 * 1365995.0 - 48.0 * 106411.0) / 10000000.0;

const blackman_nuttall_u3 = (32.0 * 106411.0) / 10000000.0;

// `flat_top`: cosine-sum coefficients (215578950, 416631580, 277263158, 83578947, 6947368) / 1000000000.
const flat_top_u0 = (215578950.0 - 416631580.0 + 277263158.0 - 83578947.0 + 6947368.0)
    / 1000000000.0;

const flat_top_u1 = (2.0 * 416631580.0 - 8.0 * 277263158.0 + 18.0 * 83578947.0 - 32.0 * 6947368.0)
    / 1000000000.0;

const flat_top_u2 = (8.0 * 277263158.0 - 48.0 * 83578947.0 + 160.0 * 6947368.0) / 1000000000.0;

const flat_top_u3 = (32.0 * 83578947.0 - 256.0 * 6947368.0) / 1000000000.0;

const flat_top_u4 = (128.0 * 6947368.0) / 1000000000.0;

// Over a periodic block longer than twice the highest harmonic, the cosines
// sum to zero and their squares to half the block length. That leaves
// `a_0` for the mean and `1 + (a_1² + a_2² + ...) / (2 a_0²)` for the noise bandwidth.

/// The mean weight of a periodic Hann window, 0.5.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 3 samples or more, positioned at
/// `i / n`. See [`hann_window`].
public const hann_coherent_gain = 1.0 / 2.0;

/// The noise bandwidth of a periodic Hann window, 1.5
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 3 samples or more, positioned at `i / n`. See
/// [`hann_window`].
public const hann_noise_bandwidth = 1.0 + 0.5 * (1.0 * 1.0) / (1.0 * 1.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`hann_window`].
public const hann_peak_exponent = 0.231;

/// The mean weight of a periodic Hamming window, 0.54.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 3 samples or more, positioned at
/// `i / n`. See [`hamming_window`].
public const hamming_coherent_gain = 54.0 / 100.0;

/// The noise bandwidth of a periodic Hamming window, about 1.3628
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 3 samples or more, positioned at `i / n`. See
/// [`hamming_window`].
public const hamming_noise_bandwidth = 1.0 + 0.5 * (46.0 * 46.0) / (54.0 * 54.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`hamming_window`].
public const hamming_peak_exponent = 0.188;

/// The mean weight of a periodic Blackman window, 0.42.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 5 samples or more, positioned at
/// `i / n`. See [`blackman_window`].
public const blackman_coherent_gain = 42.0 / 100.0;

/// The noise bandwidth of a periodic Blackman window, about 1.7268
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 5 samples or more, positioned at `i / n`. See
/// [`blackman_window`].
public const blackman_noise_bandwidth = 1.0 + 0.5 * (50.0 * 50.0 + 8.0 * 8.0) / (42.0 * 42.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`blackman_window`].
public const blackman_peak_exponent = 0.131;

/// The mean weight of a periodic Blackman–Harris window, 0.35875.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 7 samples or more, positioned at
/// `i / n`. See [`blackman_harris_window`].
public const blackman_harris_coherent_gain = 35875.0 / 100000.0;

/// The noise bandwidth of a periodic Blackman–Harris window, about 2.0044
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 7 samples or more, positioned at `i / n`. See
/// [`blackman_harris_window`].
public const blackman_harris_noise_bandwidth = 1.0
    + 0.5 * (48829.0 * 48829.0 + 14128.0 * 14128.0 + 1168.0 * 1168.0) / (35875.0 * 35875.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`blackman_harris_window`].
public const blackman_harris_peak_exponent = 0.086;

/// The mean weight of a periodic Nuttall window, 0.355768.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 7 samples or more, positioned at
/// `i / n`. See [`nuttall_window`].
public const nuttall_coherent_gain = 355768.0 / 1000000.0;

/// The noise bandwidth of a periodic Nuttall window, about 2.0212
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 7 samples or more, positioned at `i / n`. See
/// [`nuttall_window`].
public const nuttall_noise_bandwidth = 1.0
    + 0.5 * (487396.0 * 487396.0 + 144232.0 * 144232.0 + 12604.0 * 12604.0) / (355768.0 * 355768.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`nuttall_window`].
public const nuttall_peak_exponent = 0.086;

/// The mean weight of a periodic Blackman–Nuttall window, 0.3635819.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 7 samples or more, positioned at
/// `i / n`. See [`blackman_nuttall_window`].
public const blackman_nuttall_coherent_gain = 3635819.0 / 10000000.0;

/// The noise bandwidth of a periodic Blackman–Nuttall window, about 1.9761
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 7 samples or more, positioned at `i / n`. See
/// [`blackman_nuttall_window`].
public const blackman_nuttall_noise_bandwidth = 1.0
    + 0.5 * (4891775.0 * 4891775.0 + 1365995.0 * 1365995.0 + 106411.0 * 106411.0)
    / (3635819.0 * 3635819.0);

/// The `exponent` to pass to
/// [`spectral_peak_amplitude`](nibe_gpu::signal::spectrum::spectral_peak_amplitude) for a spectrum
/// windowed with a periodic [`blackman_nuttall_window`].
public const blackman_nuttall_peak_exponent = 0.082;

/// The mean weight of a periodic flat top window, 0.21557895.
///
/// Divide the magnitude of a windowed spectrum by it to correct amplitudes.
/// Exact for blocks of 9 samples or more, positioned at
/// `i / n`. See [`flat_top_window`].
public const flat_top_coherent_gain = 215578950.0 / 1000000000.0;

/// The noise bandwidth of a periodic flat top window, about 3.7702
/// times the spacing between frequencies.
///
/// Divide the power of a windowed spectrum by it to measure noise. Exact
/// for blocks of 9 samples or more, positioned at `i / n`. See
/// [`flat_top_window`].
public const flat_top_noise_bandwidth = 1.0
    + 0.5
    * (416631580.0 * 416631580.0 + 277263158.0 * 277263158.0 + 83578947.0 * 83578947.0
        + 6947368.0 * 6947368.0) / (215578950.0 * 215578950.0);

// The Lanczos window is `sinc(x) = sin(πx) / (πx)` with `x = 2p - 1`. It is
// evaluated as `(1 - x²) P(x²)`, which is exactly zero at the ends. `P` has
// the coefficients `b_n`, the partial sums of the Maclaurin series of `sinc`,
// whose terms are `(-1)^j π^(2j) / (2j + 1)!`. Truncating after `b_7`
// changes the result by less than 1e-9.
const pi_squared = pi * pi;

const lanczos_b0 = 1.0;

const lanczos_b1 = lanczos_b0 - pi_squared / 6.0;

const lanczos_b2 = lanczos_b1 + pi_squared * pi_squared / 120.0;

const lanczos_b3 = lanczos_b2 - pi_squared * pi_squared * pi_squared / 5040.0;

const lanczos_b4 = lanczos_b3 + pi_squared * pi_squared * pi_squared * pi_squared / 362880.0;

const lanczos_b5 = lanczos_b4
    - pi_squared * pi_squared * pi_squared * pi_squared * pi_squared / 39916800.0;

const lanczos_b6 = lanczos_b5
    + pi_squared * pi_squared * pi_squared * pi_squared * pi_squared * pi_squared / 6227020800.0;

const lanczos_b7 = lanczos_b6
    - pi_squared * pi_squared * pi_squared * pi_squared * pi_squared * pi_squared * pi_squared
    / 1307674368000.0;

// The Kaiser window needs the modified Bessel function `I0`. Scaling it by
// `exp(-x)` keeps it finite for every `x`.
//
// - Up to 4, a degree-6 polynomial in `x² / 16` gives `I0` within a relative
//   error of 2.7e-8.
// - From 4, a degree-7 polynomial in `4 / x` gives `sqrt(x) exp(-x) I0(x)`
//   within 1.3e-7.
//
// The coefficients are fitted by `misc/tools/references/signal/signal.py`.

// Returns `exp(-x) I0(x)` for `x` of zero or more.
fn scaled_bessel_f32(x: f32) -> f32 {
    let small = min(x, 4.0);
    let near_t = small * small * 0.0625;
    let large = max(x, 4.0);
    let far_t = 4.0 / large;

    var near = f32(0.0102480364056);
    near = 0.0680878119277 + near_t * near;
    near = 0.446292635777 + near_t * near;
    near = 1.77722062455 + near_t * near;
    near = 4.00007617896 + near_t * near;
    near = 3.99999634361 + near_t * near;
    near = 1.00000002608 + near_t * near;

    var far = f32(-0.000759036888883);
    far = 0.00133495046134 + far_t * far;
    far = -0.0000596322669169 + far_t * far;
    far = -0.000406290162509 + far_t * far;
    far = 0.000795144973093 + far_t * far;
    far = 0.00168481615382 + far_t * far;
    far = 0.0124716075451 + far_t * far;
    far = 0.398942230015 + far_t * far;

    return select(near * exp(-small), far * inverseSqrt(large), x > 4.0);
}

// Returns `exp(-x) I0(x)` for `x` of zero or more.
fn scaled_bessel_vec2f(x: vec2f) -> vec2f {
    let small = min(x, vec2f(4.0));
    let near_t = small * small * 0.0625;
    let large = max(x, vec2f(4.0));
    let far_t = 4.0 / large;

    var near = vec2f(0.0102480364056);
    near = 0.0680878119277 + near_t * near;
    near = 0.446292635777 + near_t * near;
    near = 1.77722062455 + near_t * near;
    near = 4.00007617896 + near_t * near;
    near = 3.99999634361 + near_t * near;
    near = 1.00000002608 + near_t * near;

    var far = vec2f(-0.000759036888883);
    far = 0.00133495046134 + far_t * far;
    far = -0.0000596322669169 + far_t * far;
    far = -0.000406290162509 + far_t * far;
    far = 0.000795144973093 + far_t * far;
    far = 0.00168481615382 + far_t * far;
    far = 0.0124716075451 + far_t * far;
    far = 0.398942230015 + far_t * far;

    return select(near * exp(-small), far * inverseSqrt(large), x > vec2f(4.0));
}

// Returns `exp(-x) I0(x)` for `x` of zero or more.
fn scaled_bessel_vec3f(x: vec3f) -> vec3f {
    let small = min(x, vec3f(4.0));
    let near_t = small * small * 0.0625;
    let large = max(x, vec3f(4.0));
    let far_t = 4.0 / large;

    var near = vec3f(0.0102480364056);
    near = 0.0680878119277 + near_t * near;
    near = 0.446292635777 + near_t * near;
    near = 1.77722062455 + near_t * near;
    near = 4.00007617896 + near_t * near;
    near = 3.99999634361 + near_t * near;
    near = 1.00000002608 + near_t * near;

    var far = vec3f(-0.000759036888883);
    far = 0.00133495046134 + far_t * far;
    far = -0.0000596322669169 + far_t * far;
    far = -0.000406290162509 + far_t * far;
    far = 0.000795144973093 + far_t * far;
    far = 0.00168481615382 + far_t * far;
    far = 0.0124716075451 + far_t * far;
    far = 0.398942230015 + far_t * far;

    return select(near * exp(-small), far * inverseSqrt(large), x > vec3f(4.0));
}

// Returns `exp(-x) I0(x)` for `x` of zero or more.
fn scaled_bessel_vec4f(x: vec4f) -> vec4f {
    let small = min(x, vec4f(4.0));
    let near_t = small * small * 0.0625;
    let large = max(x, vec4f(4.0));
    let far_t = 4.0 / large;

    var near = vec4f(0.0102480364056);
    near = 0.0680878119277 + near_t * near;
    near = 0.446292635777 + near_t * near;
    near = 1.77722062455 + near_t * near;
    near = 4.00007617896 + near_t * near;
    near = 3.99999634361 + near_t * near;
    near = 1.00000002608 + near_t * near;

    var far = vec4f(-0.000759036888883);
    far = 0.00133495046134 + far_t * far;
    far = -0.0000596322669169 + far_t * far;
    far = -0.000406290162509 + far_t * far;
    far = 0.000795144973093 + far_t * far;
    far = 0.00168481615382 + far_t * far;
    far = 0.0124716075451 + far_t * far;
    far = 0.398942230015 + far_t * far;

    return select(near * exp(-small), far * inverseSqrt(large), x > vec4f(4.0));
}

/// Returns the sine window at `position`: $`\sin(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Also called the cosine window. Its square is [`hann_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`1 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family sine_window
/// @variant type=f32
@must_use public fn sine_window_f32(position: f32) -> f32 {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    return sin(pi * q);
}

/// Returns the Hann window at `position`:
/// $`\frac{1}{2} - \frac{1}{2}\cos(2\pi p) = \sin^2(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// The result is never negative. Periodic Hann windows that overlap by half
/// their length add up to `1`.
///
/// Its highest side lobe is at -31.5 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hann_window
/// @variant type=f32
@must_use public fn hann_window_f32(position: f32) -> f32 {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    return s * s;
}

/// Returns the Hamming window at `position`: $`0.54 - 0.46\cos(2\pi p)`$ for
/// a `position` of $`p`$. It is `0.08` at both ends and `1` at the centre.
///
/// Periodic Hamming windows that overlap by half their length add up to
/// `1.08`.
///
/// Its highest side lobe is at about -42.7 dB (Harris 1978 rounds it to -43).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hamming_window
/// @variant type=f32
@must_use public fn hamming_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return hamming_u0 + u * hamming_u1;
}

/// Returns the Blackman window at `position`:
/// $`0.42 - 0.5\cos(2\pi p) + 0.08\cos(4\pi p)`$ for a `position` of
/// $`p`$. It is `0` at both ends and `1` at the centre.
///
/// The result is never negative. Periodic Blackman windows that overlap by
/// two thirds of their length add up to `1.26`.
///
/// Its highest side lobe is at -58.1 dB (Nuttall 1981). This is the usual
/// rounded Blackman window, not the "exact" Blackman window.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`4 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_window
/// @variant type=f32
@must_use public fn blackman_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_u0 + u * (blackman_u1 + u * blackman_u2);
}

/// Returns the four-term Blackman–Harris window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.35875 - 0.48829\cos(2\pi p) + 0.14128\cos(4\pi p) - 0.01168\cos(6\pi p)
/// ```
///
/// It is `0.00006` at both ends and `1` at the centre.
///
/// Periodic Blackman–Harris windows that overlap by three quarters of their
/// length add up to `1.435`.
///
/// This is the minimum four-term Blackman–Harris window of Harris (1978).
/// Its highest side lobe is at -92.0 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_harris_window
/// @variant type=f32
@must_use public fn blackman_harris_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_harris_u0
        + u * (blackman_harris_u1 + u * (blackman_harris_u2 + u * blackman_harris_u3));
}

/// Returns the four-term Nuttall window at `position`, for a `position` of
/// $`p`$:
///
/// ```math
/// 0.355768 - 0.487396\cos(2\pi p) + 0.144232\cos(4\pi p) - 0.012604\cos(6\pi p)
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// The result is never negative. Periodic Nuttall windows that overlap by
/// three quarters of their length add up to `1.423072`.
///
/// This is the four-term window with a continuous first derivative of
/// Nuttall (1981), equation 34. Its highest side lobe is at -93.3 dB, and
/// its side lobes fall off faster than those of [`blackman_harris_window`]
/// and [`blackman_nuttall_window`]. SciPy's `nuttall` and MATLAB's `nuttallwin` are
/// a different window, `blackman_nuttall_window`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family nuttall_window
/// @variant type=f32
@must_use public fn nuttall_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return nuttall_u0 + u * (nuttall_u1 + u * (nuttall_u2 + u * nuttall_u3));
}

/// Returns the four-term Blackman–Nuttall window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.3635819 - 0.4891775\cos(2\pi p) + 0.1365995\cos(4\pi p) - 0.0106411\cos(6\pi p)
/// ```
///
/// It is about `0.0003628` at both ends and `1` at the centre.
///
/// Periodic Blackman–Nuttall windows that overlap by three quarters of their
/// length add up to `1.4543276`.
///
/// This is the minimum four-term window of Nuttall (1981), equation 37, as in
/// SciPy's `nuttall` and MATLAB's `nuttallwin`. Its highest side lobe is at
/// -98.2 dB, the lowest of the four-term windows here, but its distant side
/// lobes fall off more slowly than those of [`nuttall_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_nuttall_window
/// @variant type=f32
@must_use public fn blackman_nuttall_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_nuttall_u0
        + u * (blackman_nuttall_u1 + u * (blackman_nuttall_u2 + u * blackman_nuttall_u3));
}

/// Returns the five-term flat top window of D'Antona and Ferrero (2006), as in
/// MATLAB's `flattopwin` and SciPy's `flattop`, at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.21557895 - 0.41663158\cos(2\pi p) + 0.277263158\cos(4\pi p)
/// - 0.083578947\cos(6\pi p) + 0.006947368\cos(8\pi p)
/// ```
///
/// It is `1` at the centre, within `3e-9`: its published coefficients sum to
/// `1.000000003`. It dips below zero, to about `-0.0706`, on either side, and
/// is about `-0.000421` at both ends.
///
/// Other flat top windows, with different coefficients, also exist.
///
/// Periodic flat top windows that overlap by four fifths of their length add
/// up to `1.07789475`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`10 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family flat_top_window
/// @variant type=f32
@must_use public fn flat_top_window_f32(position: f32) -> f32 {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return flat_top_u0
        + u * (flat_top_u1 + u * (flat_top_u2 + u * (flat_top_u3 + u * flat_top_u4)));
}

/// Returns the Tukey window at `position`: `1` across the middle, with a
/// Hann taper on each end.
///
/// `taper` is the fraction of the window that tapers, from just above `0` to
/// `1`: each end tapers over half of it. A `taper` of `1` gives the Hann
/// window. As `taper` falls towards `0`, the window approaches a rectangle.
///
/// The result is `0` at both ends and exactly `1` for a `position` from
/// `taper / 2` to `1 - taper / 2`. It is never negative.
///
/// Requires `position` from `0` to `1`, and `taper` greater than `0` and at
/// most `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family tukey_window
/// @variant type=f32
@must_use public fn tukey_window_f32(position: f32, taper: f32) -> f32 {
    // Distance from the nearer end, in units of the full taper, so a Hann
    // window over the taper reaches its peak at `0.5`.
    let q = min(position, 1.0 - position);
    let r = q / taper;
    let s = sin(pi * min(r, 0.5));
    return select(s * s, 1.0, r >= 0.5);
}

/// Returns the triangular window at `position`: $`1 - |2p - 1|`$ for a
/// `position` of $`p`$. It rises in a straight line from `0` at both ends to
/// `1` at the centre.
///
/// Also called the Bartlett window. The result is exact. Periodic triangular
/// windows that overlap by half their length add up to `1`.
///
/// Requires `position` from `0` to `1`.
///
/// @family triangular_window
/// @variant type=f32
@must_use public fn triangular_window_f32(position: f32) -> f32 {
    return 2.0 * min(position, 1.0 - position);
}

/// Returns the Welch window at `position`: $`1 - (2p - 1)^2 = 4p(1 - p)`$
/// for a `position` of $`p`$. It is a parabola, `0` at both ends and `1` at
/// the centre.
///
/// The result is never negative.
///
/// Requires `position` from `0` to `1`.
///
/// @family welch_window
/// @variant type=f32
@must_use public fn welch_window_f32(position: f32) -> f32 {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);
    return 4.0 * q * (1.0 - q);
}

/// Returns the Gaussian window at `position`, for a `position` of $`p`$ and
/// a width `sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{1}{2}\left(\frac{p - 0.5}{\sigma}\right)^2\right)
/// ```
///
/// It is `1` at the centre and falls towards `0` away from it.
///
/// `sigma` is the standard deviation of the bell, as a fraction of the
/// window's length. Smaller values taper more steeply: at `0.5 / 3`, the ends
/// are three standard deviations from the centre and the window is about
/// `0.011` there. Larger values leave higher steps at the ends.
///
/// Far from the centre, more than about 13 standard deviations, the result
/// can round to exactly `0`.
///
/// Requires `position` from `0` to `1`, and `sigma` greater than `0`.
///
/// @family gaussian_window
/// @variant type=f32
@must_use public fn gaussian_window_f32(position: f32, sigma: f32) -> f32 {
    let d = (position - 0.5) / sigma;
    return exp(-0.5 * d * d);
}

/// Returns the Kaiser window at `position`, for a `position` of $`p`$, a
/// shape `beta` of $`\beta`$ and the modified Bessel function $`I_0`$:
///
/// ```math
/// \frac{I_0\left(\beta\sqrt{1 - (2p - 1)^2}\right)}{I_0(\beta)}
/// ```
///
/// It is `1` at the centre and falls evenly towards both ends, where it is
/// $`1 / I_0(\beta)`$.
///
/// Larger values of `beta` suppress leakage further, at the cost of a wider
/// peak in the spectrum:
///
/// - `0` is a rectangle, `1` everywhere.
/// - `5` is similar to a Hamming window.
/// - `6` is similar to a Hann window.
/// - `8.6` is similar to a Blackman window.
///
/// To choose `beta` for a filter, use
/// [`kaiser_beta`](nibe_gpu::signal::fir::kaiser_beta). Some references write
/// $`\pi\alpha`$ for `beta`.
///
/// Requires `position` from `0` to `1`, and `beta` of `0` or more. The
/// relative error is at most about $`(8 + \beta) \cdot 2^{-22}`$. Results below
/// 2^-126 may be flushed to zero, which happens near the ends for a `beta`
/// above about 87.
///
/// @family kaiser_window
/// @variant type=f32
@must_use public fn kaiser_window_f32(position: f32, beta: f32) -> f32 {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `s = sqrt(1 - x²)` for `x = 2q - 1`, without cancellation near the ends.
    let x = 2.0 * q - 1.0;
    let s = sqrt(4.0 * q * (1.0 - q));

    // Divide the scaled Bessel functions, then restore the ratio of their
    // scales, `exp(βs - β)`. `1 - s` is `x² / (1 + s)`, which doesn't cancel.
    let ratio = scaled_bessel_f32(beta * s) / scaled_bessel_f32(beta);
    return ratio * exp(-beta * (x * x / (1.0 + s)));
}

/// Returns the Lanczos window at `position`, the central lobe of the
/// normalized sinc function, for a `position` of $`p`$:
///
/// ```math
/// \operatorname{sinc}(2p - 1) = \frac{\sin(\pi (2p - 1))}{\pi (2p - 1)}
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Also called the sinc window, or the Riemann window (Harris 1978). The
/// result is never negative, and is within
/// 2^-22 of the exact window.
///
/// For a windowed sinc kernel that spans `a` lobes on each side, such as the
/// Lanczos resampling kernel, multiply `sinc(x)` by this window at a
/// `position` of `0.5 + x / (2a)`.
///
/// Requires `position` from `0` to `1`.
///
/// @family lanczos_window
/// @variant type=f32
@must_use public fn lanczos_window_f32(position: f32) -> f32 {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `x² = (2q - 1)²`, and `1 - x² = 4q(1 - q)` without cancellation.
    let x = 2.0 * q - 1.0;
    let x2 = x * x;

    // Evaluate the degree-7 `P(x²)` from the factored `sinc` Maclaurin
    // series using Horner's method in `x2`.
    var p = f32(lanczos_b7);
    p = lanczos_b6 + x2 * p;
    p = lanczos_b5 + x2 * p;
    p = lanczos_b4 + x2 * p;
    p = lanczos_b3 + x2 * p;
    p = lanczos_b2 + x2 * p;
    p = lanczos_b1 + x2 * p;
    p = lanczos_b0 + x2 * p;
    return 4.0 * q * (1.0 - q) * p;
}

/// Returns the sine window at `position`: $`\sin(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the cosine window. Its square is [`hann_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`1 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family sine_window
/// @variant type=vec2f
@must_use public fn sine_window_vec2f(position: vec2f) -> vec2f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    return sin(pi * q);
}

/// Returns the Hann window at `position`:
/// $`\frac{1}{2} - \frac{1}{2}\cos(2\pi p) = \sin^2(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Hann windows that overlap by half
/// their length add up to `1`.
///
/// Its highest side lobe is at -31.5 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hann_window
/// @variant type=vec2f
@must_use public fn hann_window_vec2f(position: vec2f) -> vec2f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    return s * s;
}

/// Returns the Hamming window at `position`: $`0.54 - 0.46\cos(2\pi p)`$ for
/// a `position` of $`p`$. It is `0.08` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Hamming windows that overlap by half their length add up to
/// `1.08`.
///
/// Its highest side lobe is at about -42.7 dB (Harris 1978 rounds it to -43).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hamming_window
/// @variant type=vec2f
@must_use public fn hamming_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return hamming_u0 + u * hamming_u1;
}

/// Returns the Blackman window at `position`:
/// $`0.42 - 0.5\cos(2\pi p) + 0.08\cos(4\pi p)`$ for a `position` of
/// $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Blackman windows that overlap by
/// two thirds of their length add up to `1.26`.
///
/// Its highest side lobe is at -58.1 dB (Nuttall 1981). This is the usual
/// rounded Blackman window, not the "exact" Blackman window.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`4 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_window
/// @variant type=vec2f
@must_use public fn blackman_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_u0 + u * (blackman_u1 + u * blackman_u2);
}

/// Returns the four-term Blackman–Harris window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.35875 - 0.48829\cos(2\pi p) + 0.14128\cos(4\pi p) - 0.01168\cos(6\pi p)
/// ```
///
/// It is `0.00006` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Harris windows that overlap by three quarters of their
/// length add up to `1.435`.
///
/// This is the minimum four-term Blackman–Harris window of Harris (1978).
/// Its highest side lobe is at -92.0 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_harris_window
/// @variant type=vec2f
@must_use public fn blackman_harris_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_harris_u0
        + u * (blackman_harris_u1 + u * (blackman_harris_u2 + u * blackman_harris_u3));
}

/// Returns the four-term Nuttall window at `position`, for a `position` of
/// $`p`$:
///
/// ```math
/// 0.355768 - 0.487396\cos(2\pi p) + 0.144232\cos(4\pi p) - 0.012604\cos(6\pi p)
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Nuttall windows that overlap by
/// three quarters of their length add up to `1.423072`.
///
/// This is the four-term window with a continuous first derivative of
/// Nuttall (1981), equation 34. Its highest side lobe is at -93.3 dB, and
/// its side lobes fall off faster than those of [`blackman_harris_window`]
/// and [`blackman_nuttall_window`]. SciPy's `nuttall` and MATLAB's `nuttallwin` are
/// a different window, `blackman_nuttall_window`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family nuttall_window
/// @variant type=vec2f
@must_use public fn nuttall_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return nuttall_u0 + u * (nuttall_u1 + u * (nuttall_u2 + u * nuttall_u3));
}

/// Returns the four-term Blackman–Nuttall window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.3635819 - 0.4891775\cos(2\pi p) + 0.1365995\cos(4\pi p) - 0.0106411\cos(6\pi p)
/// ```
///
/// It is about `0.0003628` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Nuttall windows that overlap by three quarters of their
/// length add up to `1.4543276`.
///
/// This is the minimum four-term window of Nuttall (1981), equation 37, as in
/// SciPy's `nuttall` and MATLAB's `nuttallwin`. Its highest side lobe is at
/// -98.2 dB, the lowest of the four-term windows here, but its distant side
/// lobes fall off more slowly than those of [`nuttall_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_nuttall_window
/// @variant type=vec2f
@must_use public fn blackman_nuttall_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_nuttall_u0
        + u * (blackman_nuttall_u1 + u * (blackman_nuttall_u2 + u * blackman_nuttall_u3));
}

/// Returns the five-term flat top window of D'Antona and Ferrero (2006), as in
/// MATLAB's `flattopwin` and SciPy's `flattop`, at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.21557895 - 0.41663158\cos(2\pi p) + 0.277263158\cos(4\pi p)
/// - 0.083578947\cos(6\pi p) + 0.006947368\cos(8\pi p)
/// ```
///
/// It is `1` at the centre, within `3e-9`: its published coefficients sum to
/// `1.000000003`. It dips below zero, to about `-0.0706`, on either side, and
/// is about `-0.000421` at both ends.
///
/// Other flat top windows, with different coefficients, also exist.
///
/// Works on each component separately.
///
/// Periodic flat top windows that overlap by four fifths of their length add
/// up to `1.07789475`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`10 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family flat_top_window
/// @variant type=vec2f
@must_use public fn flat_top_window_vec2f(position: vec2f) -> vec2f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return flat_top_u0
        + u * (flat_top_u1 + u * (flat_top_u2 + u * (flat_top_u3 + u * flat_top_u4)));
}

/// Returns the Tukey window at `position`: `1` across the middle, with a
/// Hann taper on each end.
///
/// Works on each component separately, with the matching component of
/// `taper`.
///
/// `taper` is the fraction of the window that tapers, from just above `0` to
/// `1`: each end tapers over half of it. A `taper` of `1` gives the Hann
/// window. As `taper` falls towards `0`, the window approaches a rectangle.
///
/// The result is `0` at both ends and exactly `1` for a `position` from
/// `taper / 2` to `1 - taper / 2`. It is never negative.
///
/// Requires `position` from `0` to `1`, and `taper` greater than `0` and at
/// most `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family tukey_window
/// @variant type=vec2f
@must_use public fn tukey_window_vec2f(position: vec2f, taper: vec2f) -> vec2f {
    // Distance from the nearer end, in units of the full taper, so a Hann
    // window over the taper reaches its peak at `0.5`.
    let q = min(position, 1.0 - position);
    let r = q / taper;
    let s = sin(pi * min(r, vec2f(0.5)));
    return select(s * s, vec2f(1.0), r >= vec2f(0.5));
}

/// Returns the triangular window at `position`: $`1 - |2p - 1|`$ for a
/// `position` of $`p`$. It rises in a straight line from `0` at both ends to
/// `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the Bartlett window. The result is exact. Periodic triangular
/// windows that overlap by half their length add up to `1`.
///
/// Requires `position` from `0` to `1`.
///
/// @family triangular_window
/// @variant type=vec2f
@must_use public fn triangular_window_vec2f(position: vec2f) -> vec2f {
    return 2.0 * min(position, 1.0 - position);
}

/// Returns the Welch window at `position`: $`1 - (2p - 1)^2 = 4p(1 - p)`$
/// for a `position` of $`p`$. It is a parabola, `0` at both ends and `1` at
/// the centre.
///
/// Works on each component separately.
///
/// The result is never negative.
///
/// Requires `position` from `0` to `1`.
///
/// @family welch_window
/// @variant type=vec2f
@must_use public fn welch_window_vec2f(position: vec2f) -> vec2f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);
    return 4.0 * q * (1.0 - q);
}

/// Returns the Gaussian window at `position`, for a `position` of $`p`$ and
/// a width `sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{1}{2}\left(\frac{p - 0.5}{\sigma}\right)^2\right)
/// ```
///
/// It is `1` at the centre and falls towards `0` away from it.
///
/// Works on each component separately, with the matching component of
/// `sigma`.
///
/// `sigma` is the standard deviation of the bell, as a fraction of the
/// window's length. Smaller values taper more steeply: at `0.5 / 3`, the ends
/// are three standard deviations from the centre and the window is about
/// `0.011` there. Larger values leave higher steps at the ends.
///
/// Far from the centre, more than about 13 standard deviations, the result
/// can round to exactly `0`.
///
/// Requires `position` from `0` to `1`, and `sigma` greater than `0`.
///
/// @family gaussian_window
/// @variant type=vec2f
@must_use public fn gaussian_window_vec2f(position: vec2f, sigma: vec2f) -> vec2f {
    let d = (position - 0.5) / sigma;
    return exp(-0.5 * d * d);
}

/// Returns the Kaiser window at `position`, for a `position` of $`p`$, a
/// shape `beta` of $`\beta`$ and the modified Bessel function $`I_0`$:
///
/// ```math
/// \frac{I_0\left(\beta\sqrt{1 - (2p - 1)^2}\right)}{I_0(\beta)}
/// ```
///
/// It is `1` at the centre and falls evenly towards both ends, where it is
/// $`1 / I_0(\beta)`$.
///
/// Works on each component separately, with the matching component of
/// `beta`.
///
/// Larger values of `beta` suppress leakage further, at the cost of a wider
/// peak in the spectrum:
///
/// - `0` is a rectangle, `1` everywhere.
/// - `5` is similar to a Hamming window.
/// - `6` is similar to a Hann window.
/// - `8.6` is similar to a Blackman window.
///
/// To choose `beta` for a filter, use
/// [`kaiser_beta`](nibe_gpu::signal::fir::kaiser_beta). Some references write
/// $`\pi\alpha`$ for `beta`.
///
/// Requires `position` from `0` to `1`, and `beta` of `0` or more. The
/// relative error is at most about $`(8 + \beta) \cdot 2^{-22}`$. Results below
/// 2^-126 may be flushed to zero, which happens near the ends for a `beta`
/// above about 87.
///
/// @family kaiser_window
/// @variant type=vec2f
@must_use public fn kaiser_window_vec2f(position: vec2f, beta: vec2f) -> vec2f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `s = sqrt(1 - x²)` for `x = 2q - 1`, without cancellation near the ends.
    let x = 2.0 * q - 1.0;
    let s = sqrt(4.0 * q * (1.0 - q));

    // Divide the scaled Bessel functions, then restore the ratio of their
    // scales, `exp(βs - β)`. `1 - s` is `x² / (1 + s)`, which doesn't cancel.
    let ratio = scaled_bessel_vec2f(beta * s) / scaled_bessel_vec2f(beta);
    return ratio * exp(-beta * (x * x / (1.0 + s)));
}

/// Returns the Lanczos window at `position`, the central lobe of the
/// normalized sinc function, for a `position` of $`p`$:
///
/// ```math
/// \operatorname{sinc}(2p - 1) = \frac{\sin(\pi (2p - 1))}{\pi (2p - 1)}
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the sinc window, or the Riemann window (Harris 1978). The
/// result is never negative, and is within
/// 2^-22 of the exact window.
///
/// For a windowed sinc kernel that spans `a` lobes on each side, such as the
/// Lanczos resampling kernel, multiply `sinc(x)` by this window at a
/// `position` of `0.5 + x / (2a)`.
///
/// Requires `position` from `0` to `1`.
///
/// @family lanczos_window
/// @variant type=vec2f
@must_use public fn lanczos_window_vec2f(position: vec2f) -> vec2f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `x² = (2q - 1)²`, and `1 - x² = 4q(1 - q)` without cancellation.
    let x = 2.0 * q - 1.0;
    let x2 = x * x;

    // Evaluate the degree-7 `P(x²)` from the factored `sinc` Maclaurin
    // series using Horner's method in `x2`.
    var p = vec2f(lanczos_b7);
    p = lanczos_b6 + x2 * p;
    p = lanczos_b5 + x2 * p;
    p = lanczos_b4 + x2 * p;
    p = lanczos_b3 + x2 * p;
    p = lanczos_b2 + x2 * p;
    p = lanczos_b1 + x2 * p;
    p = lanczos_b0 + x2 * p;
    return 4.0 * q * (1.0 - q) * p;
}

/// Returns the sine window at `position`: $`\sin(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the cosine window. Its square is [`hann_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`1 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family sine_window
/// @variant type=vec3f
@must_use public fn sine_window_vec3f(position: vec3f) -> vec3f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    return sin(pi * q);
}

/// Returns the Hann window at `position`:
/// $`\frac{1}{2} - \frac{1}{2}\cos(2\pi p) = \sin^2(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Hann windows that overlap by half
/// their length add up to `1`.
///
/// Its highest side lobe is at -31.5 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hann_window
/// @variant type=vec3f
@must_use public fn hann_window_vec3f(position: vec3f) -> vec3f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    return s * s;
}

/// Returns the Hamming window at `position`: $`0.54 - 0.46\cos(2\pi p)`$ for
/// a `position` of $`p`$. It is `0.08` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Hamming windows that overlap by half their length add up to
/// `1.08`.
///
/// Its highest side lobe is at about -42.7 dB (Harris 1978 rounds it to -43).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hamming_window
/// @variant type=vec3f
@must_use public fn hamming_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return hamming_u0 + u * hamming_u1;
}

/// Returns the Blackman window at `position`:
/// $`0.42 - 0.5\cos(2\pi p) + 0.08\cos(4\pi p)`$ for a `position` of
/// $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Blackman windows that overlap by
/// two thirds of their length add up to `1.26`.
///
/// Its highest side lobe is at -58.1 dB (Nuttall 1981). This is the usual
/// rounded Blackman window, not the "exact" Blackman window.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`4 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_window
/// @variant type=vec3f
@must_use public fn blackman_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_u0 + u * (blackman_u1 + u * blackman_u2);
}

/// Returns the four-term Blackman–Harris window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.35875 - 0.48829\cos(2\pi p) + 0.14128\cos(4\pi p) - 0.01168\cos(6\pi p)
/// ```
///
/// It is `0.00006` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Harris windows that overlap by three quarters of their
/// length add up to `1.435`.
///
/// This is the minimum four-term Blackman–Harris window of Harris (1978).
/// Its highest side lobe is at -92.0 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_harris_window
/// @variant type=vec3f
@must_use public fn blackman_harris_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_harris_u0
        + u * (blackman_harris_u1 + u * (blackman_harris_u2 + u * blackman_harris_u3));
}

/// Returns the four-term Nuttall window at `position`, for a `position` of
/// $`p`$:
///
/// ```math
/// 0.355768 - 0.487396\cos(2\pi p) + 0.144232\cos(4\pi p) - 0.012604\cos(6\pi p)
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Nuttall windows that overlap by
/// three quarters of their length add up to `1.423072`.
///
/// This is the four-term window with a continuous first derivative of
/// Nuttall (1981), equation 34. Its highest side lobe is at -93.3 dB, and
/// its side lobes fall off faster than those of [`blackman_harris_window`]
/// and [`blackman_nuttall_window`]. SciPy's `nuttall` and MATLAB's `nuttallwin` are
/// a different window, `blackman_nuttall_window`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family nuttall_window
/// @variant type=vec3f
@must_use public fn nuttall_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return nuttall_u0 + u * (nuttall_u1 + u * (nuttall_u2 + u * nuttall_u3));
}

/// Returns the four-term Blackman–Nuttall window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.3635819 - 0.4891775\cos(2\pi p) + 0.1365995\cos(4\pi p) - 0.0106411\cos(6\pi p)
/// ```
///
/// It is about `0.0003628` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Nuttall windows that overlap by three quarters of their
/// length add up to `1.4543276`.
///
/// This is the minimum four-term window of Nuttall (1981), equation 37, as in
/// SciPy's `nuttall` and MATLAB's `nuttallwin`. Its highest side lobe is at
/// -98.2 dB, the lowest of the four-term windows here, but its distant side
/// lobes fall off more slowly than those of [`nuttall_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_nuttall_window
/// @variant type=vec3f
@must_use public fn blackman_nuttall_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_nuttall_u0
        + u * (blackman_nuttall_u1 + u * (blackman_nuttall_u2 + u * blackman_nuttall_u3));
}

/// Returns the five-term flat top window of D'Antona and Ferrero (2006), as in
/// MATLAB's `flattopwin` and SciPy's `flattop`, at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.21557895 - 0.41663158\cos(2\pi p) + 0.277263158\cos(4\pi p)
/// - 0.083578947\cos(6\pi p) + 0.006947368\cos(8\pi p)
/// ```
///
/// It is `1` at the centre, within `3e-9`: its published coefficients sum to
/// `1.000000003`. It dips below zero, to about `-0.0706`, on either side, and
/// is about `-0.000421` at both ends.
///
/// Other flat top windows, with different coefficients, also exist.
///
/// Works on each component separately.
///
/// Periodic flat top windows that overlap by four fifths of their length add
/// up to `1.07789475`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`10 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family flat_top_window
/// @variant type=vec3f
@must_use public fn flat_top_window_vec3f(position: vec3f) -> vec3f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return flat_top_u0
        + u * (flat_top_u1 + u * (flat_top_u2 + u * (flat_top_u3 + u * flat_top_u4)));
}

/// Returns the Tukey window at `position`: `1` across the middle, with a
/// Hann taper on each end.
///
/// Works on each component separately, with the matching component of
/// `taper`.
///
/// `taper` is the fraction of the window that tapers, from just above `0` to
/// `1`: each end tapers over half of it. A `taper` of `1` gives the Hann
/// window. As `taper` falls towards `0`, the window approaches a rectangle.
///
/// The result is `0` at both ends and exactly `1` for a `position` from
/// `taper / 2` to `1 - taper / 2`. It is never negative.
///
/// Requires `position` from `0` to `1`, and `taper` greater than `0` and at
/// most `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family tukey_window
/// @variant type=vec3f
@must_use public fn tukey_window_vec3f(position: vec3f, taper: vec3f) -> vec3f {
    // Distance from the nearer end, in units of the full taper, so a Hann
    // window over the taper reaches its peak at `0.5`.
    let q = min(position, 1.0 - position);
    let r = q / taper;
    let s = sin(pi * min(r, vec3f(0.5)));
    return select(s * s, vec3f(1.0), r >= vec3f(0.5));
}

/// Returns the triangular window at `position`: $`1 - |2p - 1|`$ for a
/// `position` of $`p`$. It rises in a straight line from `0` at both ends to
/// `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the Bartlett window. The result is exact. Periodic triangular
/// windows that overlap by half their length add up to `1`.
///
/// Requires `position` from `0` to `1`.
///
/// @family triangular_window
/// @variant type=vec3f
@must_use public fn triangular_window_vec3f(position: vec3f) -> vec3f {
    return 2.0 * min(position, 1.0 - position);
}

/// Returns the Welch window at `position`: $`1 - (2p - 1)^2 = 4p(1 - p)`$
/// for a `position` of $`p`$. It is a parabola, `0` at both ends and `1` at
/// the centre.
///
/// Works on each component separately.
///
/// The result is never negative.
///
/// Requires `position` from `0` to `1`.
///
/// @family welch_window
/// @variant type=vec3f
@must_use public fn welch_window_vec3f(position: vec3f) -> vec3f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);
    return 4.0 * q * (1.0 - q);
}

/// Returns the Gaussian window at `position`, for a `position` of $`p`$ and
/// a width `sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{1}{2}\left(\frac{p - 0.5}{\sigma}\right)^2\right)
/// ```
///
/// It is `1` at the centre and falls towards `0` away from it.
///
/// Works on each component separately, with the matching component of
/// `sigma`.
///
/// `sigma` is the standard deviation of the bell, as a fraction of the
/// window's length. Smaller values taper more steeply: at `0.5 / 3`, the ends
/// are three standard deviations from the centre and the window is about
/// `0.011` there. Larger values leave higher steps at the ends.
///
/// Far from the centre, more than about 13 standard deviations, the result
/// can round to exactly `0`.
///
/// Requires `position` from `0` to `1`, and `sigma` greater than `0`.
///
/// @family gaussian_window
/// @variant type=vec3f
@must_use public fn gaussian_window_vec3f(position: vec3f, sigma: vec3f) -> vec3f {
    let d = (position - 0.5) / sigma;
    return exp(-0.5 * d * d);
}

/// Returns the Kaiser window at `position`, for a `position` of $`p`$, a
/// shape `beta` of $`\beta`$ and the modified Bessel function $`I_0`$:
///
/// ```math
/// \frac{I_0\left(\beta\sqrt{1 - (2p - 1)^2}\right)}{I_0(\beta)}
/// ```
///
/// It is `1` at the centre and falls evenly towards both ends, where it is
/// $`1 / I_0(\beta)`$.
///
/// Works on each component separately, with the matching component of
/// `beta`.
///
/// Larger values of `beta` suppress leakage further, at the cost of a wider
/// peak in the spectrum:
///
/// - `0` is a rectangle, `1` everywhere.
/// - `5` is similar to a Hamming window.
/// - `6` is similar to a Hann window.
/// - `8.6` is similar to a Blackman window.
///
/// To choose `beta` for a filter, use
/// [`kaiser_beta`](nibe_gpu::signal::fir::kaiser_beta). Some references write
/// $`\pi\alpha`$ for `beta`.
///
/// Requires `position` from `0` to `1`, and `beta` of `0` or more. The
/// relative error is at most about $`(8 + \beta) \cdot 2^{-22}`$. Results below
/// 2^-126 may be flushed to zero, which happens near the ends for a `beta`
/// above about 87.
///
/// @family kaiser_window
/// @variant type=vec3f
@must_use public fn kaiser_window_vec3f(position: vec3f, beta: vec3f) -> vec3f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `s = sqrt(1 - x²)` for `x = 2q - 1`, without cancellation near the ends.
    let x = 2.0 * q - 1.0;
    let s = sqrt(4.0 * q * (1.0 - q));

    // Divide the scaled Bessel functions, then restore the ratio of their
    // scales, `exp(βs - β)`. `1 - s` is `x² / (1 + s)`, which doesn't cancel.
    let ratio = scaled_bessel_vec3f(beta * s) / scaled_bessel_vec3f(beta);
    return ratio * exp(-beta * (x * x / (1.0 + s)));
}

/// Returns the Lanczos window at `position`, the central lobe of the
/// normalized sinc function, for a `position` of $`p`$:
///
/// ```math
/// \operatorname{sinc}(2p - 1) = \frac{\sin(\pi (2p - 1))}{\pi (2p - 1)}
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the sinc window, or the Riemann window (Harris 1978). The
/// result is never negative, and is within
/// 2^-22 of the exact window.
///
/// For a windowed sinc kernel that spans `a` lobes on each side, such as the
/// Lanczos resampling kernel, multiply `sinc(x)` by this window at a
/// `position` of `0.5 + x / (2a)`.
///
/// Requires `position` from `0` to `1`.
///
/// @family lanczos_window
/// @variant type=vec3f
@must_use public fn lanczos_window_vec3f(position: vec3f) -> vec3f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `x² = (2q - 1)²`, and `1 - x² = 4q(1 - q)` without cancellation.
    let x = 2.0 * q - 1.0;
    let x2 = x * x;

    // Evaluate the degree-7 `P(x²)` from the factored `sinc` Maclaurin
    // series using Horner's method in `x2`.
    var p = vec3f(lanczos_b7);
    p = lanczos_b6 + x2 * p;
    p = lanczos_b5 + x2 * p;
    p = lanczos_b4 + x2 * p;
    p = lanczos_b3 + x2 * p;
    p = lanczos_b2 + x2 * p;
    p = lanczos_b1 + x2 * p;
    p = lanczos_b0 + x2 * p;
    return 4.0 * q * (1.0 - q) * p;
}

/// Returns the sine window at `position`: $`\sin(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the cosine window. Its square is [`hann_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`1 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family sine_window
/// @variant type=vec4f
@must_use public fn sine_window_vec4f(position: vec4f) -> vec4f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    return sin(pi * q);
}

/// Returns the Hann window at `position`:
/// $`\frac{1}{2} - \frac{1}{2}\cos(2\pi p) = \sin^2(\pi p)`$ for a `position`
/// of $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Hann windows that overlap by half
/// their length add up to `1`.
///
/// Its highest side lobe is at -31.5 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hann_window
/// @variant type=vec4f
@must_use public fn hann_window_vec4f(position: vec4f) -> vec4f {
    // Fold onto the nearer half, so the result is exactly symmetric and the
    // `sin` argument stays within [0, π/2].
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    return s * s;
}

/// Returns the Hamming window at `position`: $`0.54 - 0.46\cos(2\pi p)`$ for
/// a `position` of $`p`$. It is `0.08` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Hamming windows that overlap by half their length add up to
/// `1.08`.
///
/// Its highest side lobe is at about -42.7 dB (Harris 1978 rounds it to -43).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family hamming_window
/// @variant type=vec4f
@must_use public fn hamming_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return hamming_u0 + u * hamming_u1;
}

/// Returns the Blackman window at `position`:
/// $`0.42 - 0.5\cos(2\pi p) + 0.08\cos(4\pi p)`$ for a `position` of
/// $`p`$. It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Blackman windows that overlap by
/// two thirds of their length add up to `1.26`.
///
/// Its highest side lobe is at -58.1 dB (Nuttall 1981). This is the usual
/// rounded Blackman window, not the "exact" Blackman window.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`4 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_window
/// @variant type=vec4f
@must_use public fn blackman_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_u0 + u * (blackman_u1 + u * blackman_u2);
}

/// Returns the four-term Blackman–Harris window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.35875 - 0.48829\cos(2\pi p) + 0.14128\cos(4\pi p) - 0.01168\cos(6\pi p)
/// ```
///
/// It is `0.00006` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Harris windows that overlap by three quarters of their
/// length add up to `1.435`.
///
/// This is the minimum four-term Blackman–Harris window of Harris (1978).
/// Its highest side lobe is at -92.0 dB (Nuttall 1981).
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_harris_window
/// @variant type=vec4f
@must_use public fn blackman_harris_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_harris_u0
        + u * (blackman_harris_u1 + u * (blackman_harris_u2 + u * blackman_harris_u3));
}

/// Returns the four-term Nuttall window at `position`, for a `position` of
/// $`p`$:
///
/// ```math
/// 0.355768 - 0.487396\cos(2\pi p) + 0.144232\cos(4\pi p) - 0.012604\cos(6\pi p)
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// The result is never negative. Periodic Nuttall windows that overlap by
/// three quarters of their length add up to `1.423072`.
///
/// This is the four-term window with a continuous first derivative of
/// Nuttall (1981), equation 34. Its highest side lobe is at -93.3 dB, and
/// its side lobes fall off faster than those of [`blackman_harris_window`]
/// and [`blackman_nuttall_window`]. SciPy's `nuttall` and MATLAB's `nuttallwin` are
/// a different window, `blackman_nuttall_window`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family nuttall_window
/// @variant type=vec4f
@must_use public fn nuttall_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return nuttall_u0 + u * (nuttall_u1 + u * (nuttall_u2 + u * nuttall_u3));
}

/// Returns the four-term Blackman–Nuttall window at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.3635819 - 0.4891775\cos(2\pi p) + 0.1365995\cos(4\pi p) - 0.0106411\cos(6\pi p)
/// ```
///
/// It is about `0.0003628` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Periodic Blackman–Nuttall windows that overlap by three quarters of their
/// length add up to `1.4543276`.
///
/// This is the minimum four-term window of Nuttall (1981), equation 37, as in
/// SciPy's `nuttall` and MATLAB's `nuttallwin`. Its highest side lobe is at
/// -98.2 dB, the lowest of the four-term windows here, but its distant side
/// lobes fall off more slowly than those of [`nuttall_window`].
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`5 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family blackman_nuttall_window
/// @variant type=vec4f
@must_use public fn blackman_nuttall_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return blackman_nuttall_u0
        + u * (blackman_nuttall_u1 + u * (blackman_nuttall_u2 + u * blackman_nuttall_u3));
}

/// Returns the five-term flat top window of D'Antona and Ferrero (2006), as in
/// MATLAB's `flattopwin` and SciPy's `flattop`, at `position`, for a
/// `position` of $`p`$:
///
/// ```math
/// 0.21557895 - 0.41663158\cos(2\pi p) + 0.277263158\cos(4\pi p)
/// - 0.083578947\cos(6\pi p) + 0.006947368\cos(8\pi p)
/// ```
///
/// It is `1` at the centre, within `3e-9`: its published coefficients sum to
/// `1.000000003`. It dips below zero, to about `-0.0706`, on either side, and
/// is about `-0.000421` at both ends.
///
/// Other flat top windows, with different coefficients, also exist.
///
/// Works on each component separately.
///
/// Periodic flat top windows that overlap by four fifths of their length add
/// up to `1.07789475`.
///
/// Requires `position` from `0` to `1`.
///
/// The result is within about $`10 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family flat_top_window
/// @variant type=vec4f
@must_use public fn flat_top_window_vec4f(position: vec4f) -> vec4f {
    // `u = sin²(πq)` on the nearer half of the window; see the module notes.
    let q = min(position, 1.0 - position);
    let s = sin(pi * q);
    let u = s * s;
    return flat_top_u0
        + u * (flat_top_u1 + u * (flat_top_u2 + u * (flat_top_u3 + u * flat_top_u4)));
}

/// Returns the Tukey window at `position`: `1` across the middle, with a
/// Hann taper on each end.
///
/// Works on each component separately, with the matching component of
/// `taper`.
///
/// `taper` is the fraction of the window that tapers, from just above `0` to
/// `1`: each end tapers over half of it. A `taper` of `1` gives the Hann
/// window. As `taper` falls towards `0`, the window approaches a rectangle.
///
/// The result is `0` at both ends and exactly `1` for a `position` from
/// `taper / 2` to `1 - taper / 2`. It is never negative.
///
/// Requires `position` from `0` to `1`, and `taper` greater than `0` and at
/// most `1`.
///
/// The result is within about $`2 \cdot 2^{-11}`$ of the exact
/// window, plus rounding error. This bound accounts for the error WGSL permits in
/// `sin`.
///
/// @family tukey_window
/// @variant type=vec4f
@must_use public fn tukey_window_vec4f(position: vec4f, taper: vec4f) -> vec4f {
    // Distance from the nearer end, in units of the full taper, so a Hann
    // window over the taper reaches its peak at `0.5`.
    let q = min(position, 1.0 - position);
    let r = q / taper;
    let s = sin(pi * min(r, vec4f(0.5)));
    return select(s * s, vec4f(1.0), r >= vec4f(0.5));
}

/// Returns the triangular window at `position`: $`1 - |2p - 1|`$ for a
/// `position` of $`p`$. It rises in a straight line from `0` at both ends to
/// `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the Bartlett window. The result is exact. Periodic triangular
/// windows that overlap by half their length add up to `1`.
///
/// Requires `position` from `0` to `1`.
///
/// @family triangular_window
/// @variant type=vec4f
@must_use public fn triangular_window_vec4f(position: vec4f) -> vec4f {
    return 2.0 * min(position, 1.0 - position);
}

/// Returns the Welch window at `position`: $`1 - (2p - 1)^2 = 4p(1 - p)`$
/// for a `position` of $`p`$. It is a parabola, `0` at both ends and `1` at
/// the centre.
///
/// Works on each component separately.
///
/// The result is never negative.
///
/// Requires `position` from `0` to `1`.
///
/// @family welch_window
/// @variant type=vec4f
@must_use public fn welch_window_vec4f(position: vec4f) -> vec4f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);
    return 4.0 * q * (1.0 - q);
}

/// Returns the Gaussian window at `position`, for a `position` of $`p`$ and
/// a width `sigma` of $`\sigma`$:
///
/// ```math
/// \exp\left(-\frac{1}{2}\left(\frac{p - 0.5}{\sigma}\right)^2\right)
/// ```
///
/// It is `1` at the centre and falls towards `0` away from it.
///
/// Works on each component separately, with the matching component of
/// `sigma`.
///
/// `sigma` is the standard deviation of the bell, as a fraction of the
/// window's length. Smaller values taper more steeply: at `0.5 / 3`, the ends
/// are three standard deviations from the centre and the window is about
/// `0.011` there. Larger values leave higher steps at the ends.
///
/// Far from the centre, more than about 13 standard deviations, the result
/// can round to exactly `0`.
///
/// Requires `position` from `0` to `1`, and `sigma` greater than `0`.
///
/// @family gaussian_window
/// @variant type=vec4f
@must_use public fn gaussian_window_vec4f(position: vec4f, sigma: vec4f) -> vec4f {
    let d = (position - 0.5) / sigma;
    return exp(-0.5 * d * d);
}

/// Returns the Kaiser window at `position`, for a `position` of $`p`$, a
/// shape `beta` of $`\beta`$ and the modified Bessel function $`I_0`$:
///
/// ```math
/// \frac{I_0\left(\beta\sqrt{1 - (2p - 1)^2}\right)}{I_0(\beta)}
/// ```
///
/// It is `1` at the centre and falls evenly towards both ends, where it is
/// $`1 / I_0(\beta)`$.
///
/// Works on each component separately, with the matching component of
/// `beta`.
///
/// Larger values of `beta` suppress leakage further, at the cost of a wider
/// peak in the spectrum:
///
/// - `0` is a rectangle, `1` everywhere.
/// - `5` is similar to a Hamming window.
/// - `6` is similar to a Hann window.
/// - `8.6` is similar to a Blackman window.
///
/// To choose `beta` for a filter, use
/// [`kaiser_beta`](nibe_gpu::signal::fir::kaiser_beta). Some references write
/// $`\pi\alpha`$ for `beta`.
///
/// Requires `position` from `0` to `1`, and `beta` of `0` or more. The
/// relative error is at most about $`(8 + \beta) \cdot 2^{-22}`$. Results below
/// 2^-126 may be flushed to zero, which happens near the ends for a `beta`
/// above about 87.
///
/// @family kaiser_window
/// @variant type=vec4f
@must_use public fn kaiser_window_vec4f(position: vec4f, beta: vec4f) -> vec4f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `s = sqrt(1 - x²)` for `x = 2q - 1`, without cancellation near the ends.
    let x = 2.0 * q - 1.0;
    let s = sqrt(4.0 * q * (1.0 - q));

    // Divide the scaled Bessel functions, then restore the ratio of their
    // scales, `exp(βs - β)`. `1 - s` is `x² / (1 + s)`, which doesn't cancel.
    let ratio = scaled_bessel_vec4f(beta * s) / scaled_bessel_vec4f(beta);
    return ratio * exp(-beta * (x * x / (1.0 + s)));
}

/// Returns the Lanczos window at `position`, the central lobe of the
/// normalized sinc function, for a `position` of $`p`$:
///
/// ```math
/// \operatorname{sinc}(2p - 1) = \frac{\sin(\pi (2p - 1))}{\pi (2p - 1)}
/// ```
///
/// It is `0` at both ends and `1` at the centre.
///
/// Works on each component separately.
///
/// Also called the sinc window, or the Riemann window (Harris 1978). The
/// result is never negative, and is within
/// 2^-22 of the exact window.
///
/// For a windowed sinc kernel that spans `a` lobes on each side, such as the
/// Lanczos resampling kernel, multiply `sinc(x)` by this window at a
/// `position` of `0.5 + x / (2a)`.
///
/// Requires `position` from `0` to `1`.
///
/// @family lanczos_window
/// @variant type=vec4f
@must_use public fn lanczos_window_vec4f(position: vec4f) -> vec4f {
    // Fold onto the nearer half, so the result is exactly symmetric.
    let q = min(position, 1.0 - position);

    // `x² = (2q - 1)²`, and `1 - x² = 4q(1 - q)` without cancellation.
    let x = 2.0 * q - 1.0;
    let x2 = x * x;

    // Evaluate the degree-7 `P(x²)` from the factored `sinc` Maclaurin
    // series using Horner's method in `x2`.
    var p = vec4f(lanczos_b7);
    p = lanczos_b6 + x2 * p;
    p = lanczos_b5 + x2 * p;
    p = lanczos_b4 + x2 * p;
    p = lanczos_b3 + x2 * p;
    p = lanczos_b2 + x2 * p;
    p = lanczos_b1 + x2 * p;
    p = lanczos_b0 + x2 * p;
    return 4.0 * q * (1.0 - q) * p;
}

/// Returns the symmetric window position of sample `i` on a grid of size
/// `dims`. Requires positive extents and `i < dims` on every axis.
///
/// On an axis of length `n` greater than one, use `i / (n - 1)` in
/// floating point. A singleton axis gives `0.5` so it samples the peak.
/// Large indices can round to the same position above 2^24.
/// Both samples of a length-two axis land at the ends, where Hann is zero.
///
/// @family symmetric_window_position
/// @variant dim=2d
@must_use public fn symmetric_window_position_2d(i: vec2u, dims: vec2u) -> vec2f {
    let denominator = max(dims - vec2u(1u), vec2u(1u));
    return select(vec2f(i) / vec2f(denominator), vec2f(0.5), dims == vec2u(1u));
}

/// Returns the periodic window position of sample `i` on a grid of size
/// `dims`. Requires positive extents and `i < dims` on every axis.
///
/// On an axis of length `n` greater than one, use `i / n` in
/// floating point. A singleton axis gives `0.5` so it samples the peak.
/// Large indices can round to the same position above 2^24.
///
/// @family periodic_window_position
/// @variant dim=2d
@must_use public fn periodic_window_position_2d(i: vec2u, dims: vec2u) -> vec2f {
    let denominator = dims;
    return select(vec2f(i) / vec2f(denominator), vec2f(0.5), dims == vec2u(1u));
}

/// Returns the product of the Hann weights on all axes at `position`.
/// Each position must be between zero and one. The absolute error is
/// about 2^-10 per axis or less, plus rounding.
/// @family hann_separable
/// @variant dim=2d
@must_use public fn hann_separable_2d(position: vec2f) -> f32 {
    let w = hann_window_vec2f(position);
    return w.x * w.y;
}

/// Returns a Hann weight at `displacement` from the centre in units
/// of the radius. The weight falls from one at the centre to zero at
/// radius one and remains zero beyond it. Scale each axis by its sample
/// spacing before dividing by the radius for a grid with unequal spacing.
///
/// The absolute error is about 2^-10 or less, plus rounding in the distance.
/// @family hann_radial
/// @variant dim=2d
@must_use public fn hann_radial_2d(displacement: vec2f) -> f32 {
    let r = length(displacement);
    if r >= 1.0 {
        return 0.0;
    }
    return hann_window_f32(0.5 * (1.0 - r));
}

/// Returns the symmetric window position of sample `i` on a grid of size
/// `dims`. Requires positive extents and `i < dims` on every axis.
///
/// On an axis of length `n` greater than one, use `i / (n - 1)` in
/// floating point. A singleton axis gives `0.5` so it samples the peak.
/// Large indices can round to the same position above 2^24.
/// Both samples of a length-two axis land at the ends, where Hann is zero.
///
/// @family symmetric_window_position
/// @variant dim=3d
@must_use public fn symmetric_window_position_3d(i: vec3u, dims: vec3u) -> vec3f {
    let denominator = max(dims - vec3u(1u), vec3u(1u));
    return select(vec3f(i) / vec3f(denominator), vec3f(0.5), dims == vec3u(1u));
}

/// Returns the periodic window position of sample `i` on a grid of size
/// `dims`. Requires positive extents and `i < dims` on every axis.
///
/// On an axis of length `n` greater than one, use `i / n` in
/// floating point. A singleton axis gives `0.5` so it samples the peak.
/// Large indices can round to the same position above 2^24.
///
/// @family periodic_window_position
/// @variant dim=3d
@must_use public fn periodic_window_position_3d(i: vec3u, dims: vec3u) -> vec3f {
    let denominator = dims;
    return select(vec3f(i) / vec3f(denominator), vec3f(0.5), dims == vec3u(1u));
}

/// Returns the product of the Hann weights on all axes at `position`.
/// Each position must be between zero and one. The absolute error is
/// about 2^-10 per axis or less, plus rounding.
/// @family hann_separable
/// @variant dim=3d
@must_use public fn hann_separable_3d(position: vec3f) -> f32 {
    let w = hann_window_vec3f(position);
    return w.x * w.y * w.z;
}

/// Returns a Hann weight at `displacement` from the centre in units
/// of the radius. The weight falls from one at the centre to zero at
/// radius one and remains zero beyond it. Scale each axis by its sample
/// spacing before dividing by the radius for a grid with unequal spacing.
///
/// The absolute error is about 2^-10 or less, plus rounding in the distance.
/// @family hann_radial
/// @variant dim=3d
@must_use public fn hann_radial_3d(displacement: vec3f) -> f32 {
    let r = length(displacement);
    if r >= 1.0 {
        return 0.0;
    }
    return hann_window_f32(0.5 * (1.0 - r));
}

/// Returns the equivalent noise bandwidth of a window, in multiples of the
/// spacing between frequencies.
///
/// Pass the `sum` of the window's weights over a block of `points` samples and
/// the `sum_of_squares` of those weights. The result is `1` for a rectangular
/// window and larger for any other.
///
/// It is the factor by which the window overstates the power of noise once
/// amplitudes are corrected. Pass it to
/// [`spectrum_density`](nibe_gpu::signal::spectrum::spectrum_density). For periodic cosine windows,
/// constants such as [`hann_noise_bandwidth`] save the sums.
///
/// Requires at least one point and a nonzero `sum`. The result is as accurate
/// as the sums.
@must_use public fn window_noise_bandwidth(sum: f32, sum_of_squares: f32, points: u32) -> f32 {
    return (f32(points) * sum_of_squares) / (sum * sum);
}
