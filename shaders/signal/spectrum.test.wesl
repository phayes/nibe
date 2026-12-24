// Generated from src/shaders/signal/spectrum.test.wesl.j2. Do not edit.
import nibe_gpu::signal::window::hann_peak_exponent;

import nibe_gpu::signal::window::hamming_peak_exponent;

import nibe_gpu::signal::window::blackman_peak_exponent;

import nibe_gpu::signal::window::blackman_harris_peak_exponent;

import nibe_gpu::signal::window::nuttall_peak_exponent;

import nibe_gpu::signal::window::blackman_nuttall_peak_exponent;

import nibe_gpu::math::complex::{complex_conj_vec2f, complex_root_of_unity};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_rel_f32
};
import nibe_gpu::signal::spectrum::{
    fft_frequency_1d,
    fft_frequency_2d,
    fft_frequency_3d,
    fft_frequency_per_unit_1d,
    fft_frequency_per_unit_2d,
    fft_frequency_per_unit_3d,
    spectral_peak_amplitude,
    spectral_peak_db,
    spectrum_amplitude,
    spectrum_density,
    spectrum_power
};

import nibe_gpu::signal::spectrum::{amplitude_to_db_f32, db_to_amplitude_f32};

import nibe_gpu::signal::spectrum::{amplitude_to_db_vec2f, db_to_amplitude_vec2f};

import nibe_gpu::signal::spectrum::{amplitude_to_db_vec3f, db_to_amplitude_vec3f};

import nibe_gpu::signal::spectrum::{amplitude_to_db_vec4f, db_to_amplitude_vec4f};

import nibe_gpu::signal::spectrum::{db_to_power_f32, power_to_db_f32};

import nibe_gpu::signal::spectrum::{db_to_power_vec2f, power_to_db_vec2f};

import nibe_gpu::signal::spectrum::{db_to_power_vec3f, power_to_db_vec3f};

import nibe_gpu::signal::spectrum::{db_to_power_vec4f, power_to_db_vec4f};

@expects(array<i32, 5>(0i, 1i, 2i, 3i, -2i))
fn test_fft_frequency_even() -> array<i32, 5> {
    return array(
            fft_frequency_1d(0u, 6u),
            fft_frequency_1d(1u, 6u),
            fft_frequency_1d(2u, 6u),
            fft_frequency_1d(3u, 6u),
            fft_frequency_1d(4u, 6u),
        );
}

@expects(array<i32, 5>(0i, 1i, 2i, -2i, -1i))
fn test_fft_frequency_odd() -> array<i32, 5> {
    return array(
            fft_frequency_1d(0u, 5u),
            fft_frequency_1d(1u, 5u),
            fft_frequency_1d(2u, 5u),
            fft_frequency_1d(3u, 5u),
            fft_frequency_1d(4u, 5u),
        );
}

// One element, and the largest size.
@expects(vec3i(0i, 2147483647i, -1i))
fn test_fft_frequency_extremes() -> vec3i {
    return vec3i(
            fft_frequency_1d(0u, 1u),
            fft_frequency_1d(2147483647u, 4294967295u),
            fft_frequency_1d(4294967294u, 4294967295u),
        );
}

// Different sizes on each axis, so swapped axes fail.
@expects(vec2i(-3i, 4i))
fn test_fft_frequency_2d() -> vec2i {
    return fft_frequency_2d(vec2u(5u, 4u), vec2u(8u, 16u));
}

@expects(vec3i(3i, -1i, 5i))
fn test_fft_frequency_3d() -> vec3i {
    return fft_frequency_3d(vec3u(3u, 3u, 5u), vec3u(7u, 4u, 32u));
}

@expects(vec3f(3000.0, 24000.0, -3000.0))
fn test_fft_frequency_per_unit_1d() -> vec3f {
    return vec3f(
            fft_frequency_per_unit_1d(1u, 16u, 48000.0),
            fft_frequency_per_unit_1d(8u, 16u, 48000.0),
            fft_frequency_per_unit_1d(15u, 16u, 48000.0),
        );
}

@expects(vec2f(-0.375, 2.5))
fn test_fft_frequency_per_unit_2d() -> vec2f {
    return fft_frequency_per_unit_2d(vec2u(5u, 4u), vec2u(8u, 16u), vec2f(1.0, 10.0));
}

@expects(vec3f(1.5, -0.25, 20.0))
fn test_fft_frequency_per_unit_3d() -> vec3f {
    return fft_frequency_per_unit_3d(vec3u(3u, 3u, 5u), vec3u(8u, 4u, 32u), vec3f(4.0, 1.0, 128.0));
}

// Element `f` of the transform of 16 samples of
// `3 + 2 cos(2π 2 s / 16) + sin(2π 5 s / 16) + 0.5 cos(π s)`, times a Hann
// window if `windowed`.
fn transform(f: u32, windowed: bool) -> vec2f {
    var sum = vec2f();
    for(var s = 0u; s < 16u; s++) {
        let sample =
            3.0 + 2.0 * complex_root_of_unity(2u * s, 16u).x + complex_root_of_unity(5u * s, 16u).y
            + 0.5 * complex_root_of_unity(8u * s, 16u).x;
        let weight = select(1.0, 0.5 - 0.5 * complex_root_of_unity(s, 16u).x, windowed);
        sum += sample * weight * complex_conj_vec2f(complex_root_of_unity(f * s, 16u));
    }
    return sum;
}

// Samples reach 6.5 and pass through three roots of unity, each within 2^-21.
// An amplitude is up to twice their mean, so its error is up to 6 * 6.5 * 2^-21.
const amplitude_tolerance = 39.0 / 2097152.0;

// Each test below calls `transform` from one place, because Apple GPUs can give
// wrong results when one shader calls a looping function several times. See
// "Repeated calls to a looping function on Apple Silicon" in
// `docs/known_issues.md`.

// Elements 0, 2, 5 and 8 hold the parts of the signal and element 3 is empty.

@expects(true)
fn test_spectrum_amplitude_element_0() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(0u, false), 0u, 16u, 1.0),
            3.0,
            amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_amplitude_element_2() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(2u, false), 2u, 16u, 1.0),
            2.0,
            amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_amplitude_element_3() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(3u, false), 3u, 16u, 1.0),
            0.0,
            amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_amplitude_element_5() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(5u, false), 5u, 16u, 1.0),
            1.0,
            amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_amplitude_element_8() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(8u, false), 8u, 16u, 1.0),
            0.5,
            amplitude_tolerance,
        );
}

// Elements 11 and 14 mirror 5 and 2.

@expects(true)
fn test_spectrum_amplitude_mirrored_element_11() -> bool {
    return spectrum_amplitude(transform(11u, false), 11u, 16u, 1.0) == 0.0;
}

@expects(true)
fn test_spectrum_amplitude_mirrored_element_14() -> bool {
    return spectrum_amplitude(transform(14u, false), 14u, 16u, 1.0) == 0.0;
}

// A Hann window has a coherent gain of 1/2.

@expects(true)
fn test_spectrum_amplitude_windowed_element_5() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(5u, true), 5u, 16u, 0.5),
            1.0,
            amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_amplitude_windowed_element_8() -> bool {
    return approx_eq_abs_f32(
            spectrum_amplitude(transform(8u, true), 8u, 16u, 0.5),
            0.5,
            amplitude_tolerance,
        );
}

// With an odd size no element is alone at the top. Element 2 of 5 is doubled.
@expects(vec3f(2.0, 4.0, 0.0))
fn test_spectrum_amplitude_odd_size() -> vec3f {
    let value = vec2f(6.0, 8.0);
    return vec3f(
            spectrum_amplitude(value, 0u, 5u, 1.0),
            spectrum_amplitude(value, 2u, 5u, 1.0),
            spectrum_amplitude(value, 3u, 5u, 1.0),
        );
}

// 9 for the constant, 2²/2 and 1²/2 for the sinusoids and 0.5² for the
// alternating part. Together they are the mean square of the samples. Squaring
// `a` multiplies its error by `2 a`, which is 6 for the largest and 13 in all.

@expects(true)
fn test_spectrum_power_element_0() -> bool {
    return approx_eq_abs_f32(
            spectrum_power(transform(0u, false), 0u, 16u, 1.0),
            9.0,
            6.0 * amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_power_element_2() -> bool {
    return approx_eq_abs_f32(
            spectrum_power(transform(2u, false), 2u, 16u, 1.0),
            2.0,
            6.0 * amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_power_element_5() -> bool {
    return approx_eq_abs_f32(
            spectrum_power(transform(5u, true), 5u, 16u, 0.5),
            0.5,
            6.0 * amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_power_element_8() -> bool {
    return approx_eq_abs_f32(
            spectrum_power(transform(8u, false), 8u, 16u, 1.0),
            0.25,
            6.0 * amplitude_tolerance,
        );
}

@expects(true)
fn test_spectrum_power_total() -> bool {
    var total = 0.0;
    for(var f = 0u; f < 16u; f++) {
        total += spectrum_power(transform(f, false), f, 16u, 1.0);
    }
    return approx_eq_abs_f32(total, 11.75, 13.0 * amplitude_tolerance);
}

// The power is `2 (4 / (16 / 2))² = 0.5` for element 3 and half that for element
// 8. Each covers 1.5 times 48000 / 16 Hz. The tolerance allows the few
// operations 2^-19 in all.
@expects(vec3<bool>(true))
fn test_spectrum_density() -> vec3<bool> {
    let value = vec2f(0.0, 4.0);
    return vec3(
            approx_eq_rel_f32(
                spectrum_density(value, 3u, 16u, 48000.0, 0.5, 1.5),
                0.00011111111,
                1.0 / 524288.0,
            ),
            approx_eq_rel_f32(
                spectrum_density(value, 8u, 16u, 48000.0, 0.5, 1.5),
                0.000055555556,
                1.0 / 524288.0,
            ),
            spectrum_density(value, 9u, 16u, 48000.0, 0.5, 1.5) == 0.0,
        );
}

// The documented relative error, 2^-20.
@expects(bool(true))
fn test_amplitude_to_db_f32() -> bool {
    let tolerance = 1.0 / 1048576.0;
    let actual = amplitude_to_db_f32(0.5, -120.0);
    let expected = -6.0206;
    return approx_eq_rel_f32(actual, expected, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(-90.0)
fn test_amplitude_to_db_floor_f32() -> f32 {
    return amplitude_to_db_f32(0.0, -90.0);
}

// The documented relative error at the largest level tested, 6 dB.
@expects(bool(true))
fn test_db_to_amplitude_f32() -> bool {
    let tolerance = (4.0 + 6.0 / 2.0) / 8388608.0;
    let actual = db_to_amplitude_f32(6.0);
    let expected = 1.9952623;
    return approx_eq_rel_f32(actual, expected, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec2<bool>(true))
fn test_amplitude_to_db_vec2f() -> vec2<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = amplitude_to_db_vec2f(vec2f(0.5, 2.0), vec2f(-120.0));
    let expected = vec2f(-6.0206, 6.0206);
    return approx_eq_each_vec2f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec2f(-90.0, -80.0))
fn test_amplitude_to_db_floor_vec2f() -> vec2f {
    return amplitude_to_db_vec2f(vec2f(0.0, -2.0), vec2f(-90.0, -80.0));
}

// The documented relative error at the largest level tested, 6 dB.
@expects(vec2<bool>(true))
fn test_db_to_amplitude_vec2f() -> vec2<bool> {
    let tolerance = (4.0 + 6.0 / 2.0) / 8388608.0;
    let actual = db_to_amplitude_vec2f(vec2f(6.0, -3.0));
    let expected = vec2f(1.9952623, 0.70794576);
    return approx_eq_each_vec2f(actual, expected, 0.0, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec3<bool>(true))
fn test_amplitude_to_db_vec3f() -> vec3<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = amplitude_to_db_vec3f(vec3f(0.5, 2.0, 1000.0), vec3f(-120.0));
    let expected = vec3f(-6.0206, 6.0206, 60.0);
    return approx_eq_each_vec3f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec3f(-90.0, -80.0, -30.0))
fn test_amplitude_to_db_floor_vec3f() -> vec3f {
    return amplitude_to_db_vec3f(vec3f(0.0, -2.0, 0.0001), vec3f(-90.0, -80.0, -30.0));
}

// The documented relative error at the largest level tested, 6 dB.
@expects(vec3<bool>(true))
fn test_db_to_amplitude_vec3f() -> vec3<bool> {
    let tolerance = (4.0 + 6.0 / 2.0) / 8388608.0;
    let actual = db_to_amplitude_vec3f(vec3f(6.0, -3.0, 0.0));
    let expected = vec3f(1.9952623, 0.70794576, 1.0);
    return approx_eq_each_vec3f(actual, expected, 0.0, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec4<bool>(true))
fn test_amplitude_to_db_vec4f() -> vec4<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = amplitude_to_db_vec4f(vec4f(0.5, 2.0, 1000.0, 0.00001), vec4f(-120.0));
    let expected = vec4f(-6.0206, 6.0206, 60.0, -100.0);
    return approx_eq_each_vec4f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec4f(-90.0, -80.0, -30.0, 0.0))
fn test_amplitude_to_db_floor_vec4f() -> vec4f {
    return amplitude_to_db_vec4f(vec4f(0.0, -2.0, 0.0001, 1.0), vec4f(-90.0, -80.0, -30.0, -20.0));
}

// The documented relative error at the largest level tested, 60 dB.
@expects(vec4<bool>(true))
fn test_db_to_amplitude_vec4f() -> vec4<bool> {
    let tolerance = (4.0 + 60.0 / 2.0) / 8388608.0;
    let actual = db_to_amplitude_vec4f(vec4f(6.0, -3.0, 0.0, -60.0));
    let expected = vec4f(1.9952623, 0.70794576, 1.0, 0.001);
    return approx_eq_each_vec4f(actual, expected, 0.0, tolerance);
}

// The documented relative error, 2^-20.
@expects(bool(true))
fn test_power_to_db_f32() -> bool {
    let tolerance = 1.0 / 1048576.0;
    let actual = power_to_db_f32(0.5, -120.0);
    let expected = -3.0103;
    return approx_eq_rel_f32(actual, expected, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(-90.0)
fn test_power_to_db_floor_f32() -> f32 {
    return power_to_db_f32(0.0, -90.0);
}

// The documented relative error at the largest level tested, 6 dB.
@expects(bool(true))
fn test_db_to_power_f32() -> bool {
    let tolerance = (4.0 + 6.0) / 8388608.0;
    let actual = db_to_power_f32(6.0);
    let expected = 3.9810717;
    return approx_eq_rel_f32(actual, expected, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec2<bool>(true))
fn test_power_to_db_vec2f() -> vec2<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = power_to_db_vec2f(vec2f(0.5, 2.0), vec2f(-120.0));
    let expected = vec2f(-3.0103, 3.0103);
    return approx_eq_each_vec2f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec2f(-90.0, -80.0))
fn test_power_to_db_floor_vec2f() -> vec2f {
    return power_to_db_vec2f(vec2f(0.0, -2.0), vec2f(-90.0, -80.0));
}

// The documented relative error at the largest level tested, 6 dB.
@expects(vec2<bool>(true))
fn test_db_to_power_vec2f() -> vec2<bool> {
    let tolerance = (4.0 + 6.0) / 8388608.0;
    let actual = db_to_power_vec2f(vec2f(6.0, -3.0));
    let expected = vec2f(3.9810717, 0.5011872);
    return approx_eq_each_vec2f(actual, expected, 0.0, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec3<bool>(true))
fn test_power_to_db_vec3f() -> vec3<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = power_to_db_vec3f(vec3f(0.5, 2.0, 1000.0), vec3f(-120.0));
    let expected = vec3f(-3.0103, 3.0103, 30.0);
    return approx_eq_each_vec3f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec3f(-90.0, -80.0, -30.0))
fn test_power_to_db_floor_vec3f() -> vec3f {
    return power_to_db_vec3f(vec3f(0.0, -2.0, 0.0001), vec3f(-90.0, -80.0, -30.0));
}

// The documented relative error at the largest level tested, 6 dB.
@expects(vec3<bool>(true))
fn test_db_to_power_vec3f() -> vec3<bool> {
    let tolerance = (4.0 + 6.0) / 8388608.0;
    let actual = db_to_power_vec3f(vec3f(6.0, -3.0, 0.0));
    let expected = vec3f(3.9810717, 0.5011872, 1.0);
    return approx_eq_each_vec3f(actual, expected, 0.0, tolerance);
}

// The documented relative error, 2^-20.
@expects(vec4<bool>(true))
fn test_power_to_db_vec4f() -> vec4<bool> {
    let tolerance = 1.0 / 1048576.0;
    let actual = power_to_db_vec4f(vec4f(0.5, 2.0, 1000.0, 0.00001), vec4f(-120.0));
    let expected = vec4f(-3.0103, 3.0103, 30.0, -50.0);
    return approx_eq_each_vec4f(actual, expected, 0.0, tolerance);
}

// Zero, a negative value and one below the floor give each lane's floor. The
// last lane is above its floor.
@expects(vec4f(-90.0, -80.0, -30.0, 0.0))
fn test_power_to_db_floor_vec4f() -> vec4f {
    return power_to_db_vec4f(vec4f(0.0, -2.0, 0.0001, 1.0), vec4f(-90.0, -80.0, -30.0, -20.0));
}

// The documented relative error at the largest level tested, 60 dB.
@expects(vec4<bool>(true))
fn test_db_to_power_vec4f() -> vec4<bool> {
    let tolerance = (4.0 + 60.0) / 8388608.0;
    let actual = db_to_power_vec4f(vec4f(6.0, -3.0, 0.0, -60.0));
    let expected = vec4f(3.9810717, 0.5011872, 1.0, 0.000001);
    return approx_eq_each_vec4f(actual, expected, 0.0, tolerance);
}

// Zero gives the floor even when that is below the level of the smallest
// normal number.
@expects(vec2f(-1000.0, -1000.0))
fn test_to_db_zero_with_a_low_floor() -> vec2f {
    return vec2f(amplitude_to_db_f32(0.0, -1000.0), power_to_db_f32(0.0, -1000.0));
}

fn peak(left: f32, centre: f32, right: f32) -> vec2f {
    let top = spectral_peak_db(left, centre, right);
    return vec2f(top.offset, top.height);
}

// The parabola `5 - 2 (x - 0.25)²` at -1, 0 and 1, then its mirror image.
@expects(vec4f(0.25, 5.0, -0.25, 5.0))
fn test_spectral_peak_db_parabola() -> vec4f {
    return vec4f(peak(1.875, 4.875, 3.875), peak(3.875, 4.875, 1.875));
}

// Two equal highest values put the peak halfway, an eighth of the drop higher.
@expects(vec4f(0.5, 1.0, -0.5, 1.0))
fn test_spectral_peak_db_halfway() -> vec4f {
    return vec4f(peak(-8.0, 0.0, 0.0), peak(0.0, 0.0, -8.0));
}

// Three equal values, then a centre below one or both neighbours.
@expects(array<f32, 6>(0.0, -7.0, 0.5, 1.0, 0.0, 1.0))
fn test_spectral_peak_db_without_a_peak() -> array<f32, 6> {
    let level = peak(-7.0, -7.0, -7.0);
    let right_larger = peak(-8.0, 0.0, 3.0);
    let valley = peak(2.0, 1.0, 3.0);
    return array(level.x, level.y, right_larger.x, right_larger.y, valley.x, valley.y);
}

fn amplitude_peak(values: vec3f, exponent: f32) -> vec2f {
    let top = spectral_peak_amplitude(values.x, values.y, values.z, exponent);
    return vec2f(top.offset, top.height);
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_hann() -> vec2<bool> {
    let top = amplitude_peak(vec3f(0.2870882, 0.94328976, 0.7213392), hann_peak_exponent);
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(3e-4, 1.2e-3) + 1e-5;
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_hamming() -> vec2<bool> {
    let top = amplitude_peak(vec3f(0.21520983, 0.9307126, 0.66897535), hamming_peak_exponent);
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(3e-4, 1.2e-3) + 1e-5;
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_blackman() -> vec2<bool> {
    let top = amplitude_peak(vec3f(0.40710774, 0.95569694, 0.77888197), blackman_peak_exponent);
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(4e-5, 6e-5) + 1e-5;
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_blackman_harris() -> vec2<bool> {
    let top = amplitude_peak(
            vec3f(0.5178617, 0.96644586, 0.8294324),
            blackman_harris_peak_exponent,
        );
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(3e-5, 2.4e-5) + 1e-5;
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_nuttall() -> vec2<bool> {
    let top = amplitude_peak(vec3f(0.5237271, 0.9669968, 0.83204174), nuttall_peak_exponent);
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(3e-5, 2.4e-5) + 1e-5;
}

// A sinusoid of amplitude 1 lies 0.3 past the centre element. From
// `misc/tools/references/signal/signal.py`. The tolerances are the
// documented errors, plus 1e-5 for rounding.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_blackman_nuttall() -> vec2<bool> {
    let top = amplitude_peak(
            vec3f(0.5077964, 0.96544665, 0.8247619),
            blackman_nuttall_peak_exponent,
        );
    return abs(top - vec2f(0.3, 1.0)) <= vec2f(3e-5, 2.4e-5) + 1e-5;
}

// Swapping the neighbours mirrors the offset, and scaling scales the height.
@expects(vec4<bool>(true))
fn test_spectral_peak_amplitude_scale() -> vec4<bool> {
    let small = amplitude_peak(1e-12 * vec3f(0.7213392, 0.94328976, 0.2870882), hann_peak_exponent);
    let large = amplitude_peak(1e12 * vec3f(0.2870882, 0.94328976, 0.7213392), hann_peak_exponent);
    return abs(vec4f(small.x + 0.3, small.y * 1e12 - 1.0, large.x - 0.3, large.y * 1e-12 - 1.0))
        <= vec4f(1.3e-3);
}

// With an exponent of 1 the parabola goes through the amplitudes themselves:
// `5 - 2 (x - 0.25)²` as above. Each step allows a few ULP.
@expects(vec2<bool>(true))
fn test_spectral_peak_amplitude_plain() -> vec2<bool> {
    return abs(amplitude_peak(vec3f(1.875, 4.875, 3.875), 1.0) - vec2f(0.25, 5.0))
        <= vec2f(1e-5, 1e-5);
}

// Three equal values, all zero, a centre between two zeros, then a valley.
@expects(array<f32, 8>(0.0, 7.0, 0.0, 0.0, 0.0, 2.0, 0.0, 1.0))
fn test_spectral_peak_amplitude_edges() -> array<f32, 8> {
    let level = amplitude_peak(vec3f(7.0), 0.231);
    let silent = amplitude_peak(vec3f(0.0), 0.231);
    let alone = amplitude_peak(vec3f(0.0, 2.0, 0.0), 0.231);
    let valley = amplitude_peak(vec3f(2.0, 1.0, 3.0), 0.231);
    return array(level.x, level.y, silent.x, silent.y, alone.x, alone.y, valley.x, valley.y);
}
