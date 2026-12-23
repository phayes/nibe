// Generated from src/shaders/signal/fir.test.wesl.j2. Do not edit.
import nibe_gpu::math::complex::complex_from_angle;
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_rel_f32
};
import nibe_gpu::signal::fir::{
    kaiser_beta,
    kaiser_tap_count,
    sinc_band_pass,
    sinc_high_pass,
    sinc_low_pass
};
import nibe_gpu::signal::window::kaiser_window_f32;

import nibe_gpu::signal::fir::sinc_f32;

import nibe_gpu::signal::fir::sinc_vec2f;

import nibe_gpu::signal::fir::sinc_vec3f;

import nibe_gpu::signal::fir::sinc_vec4f;

// Expected values are from `misc/tools/references/signal/signal.py`.

// The documented relative error of `sinc`, 2^-21.
const sinc_tolerance = 1.0 / 2097152.0;

@expects(array<bool, 10>(true, true, true, true, true, true, true, true, true, true))
fn test_sinc_values() -> array<bool, 10> {
    return array(
            approx_eq_rel_f32(sinc_f32(0.000001), 1.0, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(0.25), 0.9003163, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(-0.5), 0.63661975, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(0.75), 0.30010545, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(1.0009765625), -0.00097560824, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(1.5), -0.21220659, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(-2.25), 0.100035146, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(3.75), -0.060021088, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(1000.25), 0.00022502283, sinc_tolerance),
            approx_eq_rel_f32(sinc_f32(65535.5), -0.0000048570605, sinc_tolerance),
        );
}

// Exactly one at zero, and exactly zero at other whole numbers.
@expects(array<f32, 6>(1.0, 0.0, 0.0, 0.0, 0.0, 0.0))
fn test_sinc_whole_numbers() -> array<f32, 6> {
    return array(
            sinc_f32(0.0),
            sinc_f32(1.0),
            sinc_f32(-2.0),
            sinc_f32(3.0),
            sinc_f32(1001.0),
            sinc_f32(16777216.0),
        );
}

@expects(vec2<bool>(true))
fn test_sinc_vec2f() -> vec2<bool> {
    let x = vec2f(0.25, 1.5);
    let expected = vec2f(0.9003163, -0.21220659);
    return approx_eq_each_vec2f(sinc_vec2f(x), expected, 0.0, sinc_tolerance);
}

@expects(vec3<bool>(true))
fn test_sinc_vec3f() -> vec3<bool> {
    let x = vec3f(0.25, 1.5, -2.25);
    let expected = vec3f(0.9003163, -0.21220659, 0.100035146);
    return approx_eq_each_vec3f(sinc_vec3f(x), expected, 0.0, sinc_tolerance);
}

@expects(vec4<bool>(true))
fn test_sinc_vec4f() -> vec4<bool> {
    let x = vec4f(0.25, 1.5, -2.25, 3.75);
    let expected = vec4f(0.9003163, -0.21220659, 0.100035146, -0.060021088);
    return approx_eq_each_vec4f(sinc_vec4f(x), expected, 0.0, sinc_tolerance);
}

// The documented error of the kernels, 2^-20, before their scale.
const kernel_tolerance = 1.0 / 1048576.0;

// Offsets 0, 1, 4.5 and -7, then half a sample for the high pass, whose value
// there doesn't come from the low pass alone.
@expects(vec4<bool>(true))
fn test_sinc_low_pass() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(sinc_low_pass(0.0, 0.1), 0.2, 0.2 * kernel_tolerance),
            approx_eq_abs_f32(sinc_low_pass(1.0, 0.1), 0.18709786, 0.2 * kernel_tolerance),
            approx_eq_abs_f32(sinc_low_pass(4.5, 0.1), 0.021858482, 0.2 * kernel_tolerance),
            approx_eq_abs_f32(sinc_low_pass(-7.0, 0.1), -0.04324724, 0.2 * kernel_tolerance),
        );
}

@expects(vec4<bool>(true))
fn test_sinc_high_pass() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(sinc_high_pass(0.0, 0.1), 0.8, kernel_tolerance),
            approx_eq_abs_f32(sinc_high_pass(1.0, 0.1), -0.18709786, kernel_tolerance),
            approx_eq_abs_f32(sinc_high_pass(0.5, 0.1), 0.43989345, kernel_tolerance),
            approx_eq_abs_f32(sinc_high_pass(-7.0, 0.1), 0.04324724, kernel_tolerance),
        );
}

@expects(vec4<bool>(true))
fn test_sinc_band_pass() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(sinc_band_pass(0.0, 0.1, 0.3), 0.4, 0.4 * (2.0 + 0.0) / 2097152.0),
            approx_eq_abs_f32(
                sinc_band_pass(1.0, 0.1, 0.3),
                0.11563283,
                0.4 * (2.0 + 1.0) / 2097152.0,
            ),
            approx_eq_abs_f32(
                sinc_band_pass(4.5, 0.1, 0.3),
                0.035367765,
                0.4 * (2.0 + 4.5) / 2097152.0,
            ),
            approx_eq_abs_f32(
                sinc_band_pass(-7.0, 0.1, 0.3),
                0.06997551,
                0.4 * (2.0 + 7.0) / 2097152.0,
            ),
        );
}

// Subtracting two low passes would leave only three digits of a band this
// narrow. The tolerances are the documented `(2 + offset) * 2^-21`, times twice the width.
@expects(vec3<bool>(true))
fn test_sinc_narrow_band_pass() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                sinc_band_pass(0.0, 0.2, 0.2001),
                0.00020000339,
                0.0002 * (2.0 + 0.0) / 2097152.0,
            ),
            approx_eq_abs_f32(
                sinc_band_pass(3.0, 0.2, 0.2001),
                -0.00016169524,
                0.0002 * (2.0 + 3.0) / 2097152.0,
            ),
            approx_eq_abs_f32(
                sinc_band_pass(1000.0, 0.2, 0.2001),
                0.00018709946,
                0.0002 * (2.0 + 1000.0) / 2097152.0,
            ),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_beta() -> array<bool, 6> {
    return array(
            kaiser_beta(10.0) == 0.0,
            kaiser_beta(21.0) == 0.0,
            approx_eq_rel_f32(kaiser_beta(30.0), 2.1166248, 1.0 / 524288.0),
            approx_eq_rel_f32(kaiser_beta(50.0), 4.533514, 1.0 / 524288.0),
            approx_eq_rel_f32(kaiser_beta(60.0), 5.65326, 1.0 / 524288.0),
            approx_eq_rel_f32(kaiser_beta(100.0), 10.06126, 1.0 / 524288.0),
        );
}

@expects(vec4u(11u, 17u, 74u, 322u))
fn test_kaiser_tap_count() -> vec4u {
    return vec4u(
            kaiser_tap_count(10.0, 0.1),
            kaiser_tap_count(30.0, 0.1),
            kaiser_tap_count(60.0, 0.05),
            kaiser_tap_count(100.0, 0.02),
        );
}

// A whole 60 dB design. The gain in the band is one and outside it zero,
// within 60 dB and the 1 dB the length estimate can miss by. At the cutoff it
// is one half, give or take the errors on both sides. Checked at 0, 0.17, 0.2, 0.25 and 0.5 cycles per sample.
fn low_gain(frequency: f32) -> f32 {
    let taps = kaiser_tap_count(60.0, 0.05) | 1u;
    let beta = kaiser_beta(60.0);
    var sum = vec2f();
    for(var i = 0u; i < taps; i++) {
        let offset = f32(i) - 0.5 * f32(taps - 1u);
        let turns = frequency * offset;
        let phase = complex_from_angle(tau * (turns - round(turns)));
        sum += sinc_low_pass(offset, 0.2) * kaiser_window_f32(f32(i) / f32(taps - 1u), beta)
            * phase;
    }
    return sum.x;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_low_filter_response() -> array<bool, 5> {
    return array(
            approx_eq_abs_f32(low_gain(0.0), 1.0, 0.00113),
            approx_eq_abs_f32(low_gain(0.17), 1.0, 0.00113),
            approx_eq_abs_f32(low_gain(0.2), 0.5, 0.00226),
            approx_eq_abs_f32(low_gain(0.25), 0.0, 0.00113),
            approx_eq_abs_f32(low_gain(0.5), 0.0, 0.00113),
        );
}

// A whole 60 dB design. The gain in the band is one and outside it zero,
// within 60 dB and the 1 dB the length estimate can miss by. At the cutoff it
// is one half, give or take the errors on both sides. Checked at 0, 0.17, 0.2, 0.25 and 0.5 cycles per sample.
fn high_gain(frequency: f32) -> f32 {
    let taps = kaiser_tap_count(60.0, 0.05) | 1u;
    let beta = kaiser_beta(60.0);
    var sum = vec2f();
    for(var i = 0u; i < taps; i++) {
        let offset = f32(i) - 0.5 * f32(taps - 1u);
        let turns = frequency * offset;
        let phase = complex_from_angle(tau * (turns - round(turns)));
        sum += sinc_high_pass(offset, 0.2) * kaiser_window_f32(f32(i) / f32(taps - 1u), beta)
            * phase;
    }
    return sum.x;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_high_filter_response() -> array<bool, 5> {
    return array(
            approx_eq_abs_f32(high_gain(0.0), 0.0, 0.00113),
            approx_eq_abs_f32(high_gain(0.17), 0.0, 0.00113),
            approx_eq_abs_f32(high_gain(0.2), 0.5, 0.00226),
            approx_eq_abs_f32(high_gain(0.25), 1.0, 0.00113),
            approx_eq_abs_f32(high_gain(0.5), 1.0, 0.00113),
        );
}

// A whole 60 dB design. The gain in the band is one and outside it zero,
// within 60 dB and the 1 dB the length estimate can miss by. At the cutoff it
// is one half, give or take the errors on both sides. Checked at 0, 0.17, 0.2, 0.25 and 0.5 cycles per sample.
fn band_gain(frequency: f32) -> f32 {
    let taps = kaiser_tap_count(60.0, 0.05) | 1u;
    let beta = kaiser_beta(60.0);
    var sum = vec2f();
    for(var i = 0u; i < taps; i++) {
        let offset = f32(i) - 0.5 * f32(taps - 1u);
        let turns = frequency * offset;
        let phase = complex_from_angle(tau * (turns - round(turns)));
        sum += sinc_band_pass(offset, 0.2, 0.35) * kaiser_window_f32(f32(i) / f32(taps - 1u), beta)
            * phase;
    }
    return sum.x;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_band_filter_response() -> array<bool, 5> {
    return array(
            approx_eq_abs_f32(band_gain(0.0), 0.0, 0.00113),
            approx_eq_abs_f32(band_gain(0.17), 0.0, 0.00113),
            approx_eq_abs_f32(band_gain(0.2), 0.5, 0.00226),
            approx_eq_abs_f32(band_gain(0.25), 1.0, 0.00113),
            approx_eq_abs_f32(band_gain(0.5), 0.0, 0.00113),
        );
}
