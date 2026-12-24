// Generated from src/shaders/signal/convolution.test.wesl.j2. Do not edit.
import nibe_gpu::math::complex::complex_root_of_unity;
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;
import nibe_gpu::signal::convolution::{
    SampleRange,
    convolve_f32,
    convolve_overlap,
    convolve_vec2f,
    correlate_f32,
    correlate_overlap,
    correlate_vec2f
};
import nibe_gpu::signal::fir::{kaiser_beta, kaiser_tap_count, sinc_low_pass};
import nibe_gpu::signal::window::kaiser_window_f32;

@group(1) @binding(0)
var<storage, read_write> samples_out: array<f32>;
@group(1) @binding(1)
var<storage, read> samples: array<f32>;
@group(1) @binding(2)
var<storage, read_write> weights_out: array<f32>;
@group(1) @binding(3)
var<storage, read> weights: array<f32>;
@group(1) @binding(4)
var<storage, read_write> pairs_out: array<vec2f>;
@group(1) @binding(5)
var<storage, read> pairs: array<vec2f>;

// Unwritten words of every buffer hold about 1e30, so any read outside a range
// shows in the result.

// Signal `a` is 1 to 5 and is followed directly by signal `b`.
const a = SampleRange(1u, 5u);
const b = SampleRange(6u, 3u);

// The kernel 1, 10, 100, so each digit of a result names the sample it used.
// The even kernel adds a 7.
const kernel = SampleRange(2u, 3u);
const even_kernel = SampleRange(2u, 4u);

fn fill() {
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

// Outputs from index -1 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 1.0, 12.0, 123.0, 234.0, 345.0, 450.0, 500.0, 0.0))
@setup(fill)
fn test_convolve_causal() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = convolve_f32(&samples, a, -1i + i, &weights, kernel, 0u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 1.0, 12.0, 123.0, 234.0, 345.0, 450.0, 500.0, 0.0))
@setup(fill)
fn test_convolve_centred() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = convolve_f32(&samples, a, -2i + i, &weights, kernel, 1u);
    }
    return out;
}

// Outputs from index -3 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 100.0, 210.0, 321.0, 432.0, 543.0, 54.0, 5.0, 0.0))
@setup(fill)
fn test_correlate_from_start() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = correlate_f32(&samples, a, -3i + i, &weights, kernel, 0u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 100.0, 210.0, 321.0, 432.0, 543.0, 54.0, 5.0, 0.0))
@setup(fill)
fn test_correlate_centred() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = correlate_f32(&samples, a, -2i + i, &weights, kernel, 1u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 7.0, 78.0, 789.0, 890.0, 900.0, 0.0, 0.0, 0.0))
@setup(fill)
fn test_convolve_neighbour() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = convolve_f32(&samples, b, -2i + i, &weights, kernel, 1u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 700.0, 870.0, 987.0, 98.0, 9.0, 0.0, 0.0, 0.0))
@setup(fill)
fn test_correlate_neighbour() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = correlate_f32(&samples, b, -2i + i, &weights, kernel, 1u);
    }
    return out;
}

// Outputs from index -3 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 1.0, 12.0, 123.0, 241.0, 359.0, 471.0, 528.0, 35.0))
@setup(fill)
fn test_convolve_even() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = convolve_f32(&samples, a, -3i + i, &weights, even_kernel, 2u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 7.0, 114.0, 231.0, 349.0, 467.0, 543.0, 54.0, 5.0))
@setup(fill)
fn test_correlate_even() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = correlate_f32(&samples, a, -2i + i, &weights, even_kernel, 2u);
    }
    return out;
}

// Outputs from index -3 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 1.0, 12.0, 120.0, 207.0, 14.0, 0.0, 0.0, 0.0))
@setup(fill)
fn test_convolve_longer_kernel() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = convolve_f32(&samples, SampleRange(1u, 2u), -3i + i, &weights, even_kernel, 2u);
    }
    return out;
}

// Outputs from index -2 on, before, over and after the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(array<f32, 9>(0.0, 7.0, 114.0, 210.0, 21.0, 2.0, 0.0, 0.0, 0.0))
@setup(fill)
fn test_correlate_longer_kernel() -> array<f32, 9> {
    var out: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        out[i] = correlate_f32(&samples, SampleRange(1u, 2u), -2i + i, &weights, even_kernel, 2u);
    }
    return out;
}

// An impulse at sample 0, a signal of one sample, gives back the
// weights.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec4f(1.0, 10.0, 100.0, 7.0))
@setup(fill)
fn test_convolve_impulse() -> vec4f {
    let impulse = SampleRange(1u, 1u);
    var out: vec4f;
    for(var i = 0i; i < 4i; i++) {
        out[i] = convolve_f32(&samples, impulse, i, &weights, even_kernel, 0u);
    }
    return out;
}
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec3f(0.0))
@setup(fill)
fn test_convolve_empty_ranges() -> vec3f {
    return vec3f(
            convolve_f32(&samples, SampleRange(1u, 0u), 0i, &weights, kernel, 1u),
            convolve_f32(&samples, a, 0i, &weights, SampleRange(2u, 0u), 0u),
            convolve_f32(&samples, SampleRange(1u, 0u), 0i, &weights, SampleRange(2u, 0u), 0u),
        );
}

// Offsets whose sums pass the limits of `i32` or wrap around to an index inside the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec4f(0.0))
@setup(fill)
fn test_convolve_far_outside() -> vec4f {
    return vec4f(
            convolve_f32(&samples, a, -2147483647i - 1i, &weights, kernel, 1u),
            convolve_f32(&samples, a, 2147483647i, &weights, kernel, 1u),
            convolve_f32(&samples, a, 2147483647i, &weights, kernel, 2147483647u),
            convolve_f32(&samples, a, -2147483647i - 1i, &weights, kernel, 0u),
        );
}

// A `centre` outside the kernel only shifts the result.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec2f(123.0, 0.0))
@setup(fill)
fn test_convolve_distant_centre() -> vec2f {
    return vec2f(
            convolve_f32(&samples, a, -1000000i + 2i, &weights, kernel, 1000000u),
            convolve_f32(&samples, a, 2i, &weights, kernel, 1000000u),
        );
}

// An impulse at sample 0, a signal of one sample, gives back the
// weights in reverse.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec4f(7.0, 100.0, 10.0, 1.0))
@setup(fill)
fn test_correlate_impulse() -> vec4f {
    let impulse = SampleRange(1u, 1u);
    var out: vec4f;
    for(var i = 0i; i < 4i; i++) {
        out[i] = correlate_f32(&samples, impulse, i - 3i, &weights, even_kernel, 0u);
    }
    return out;
}
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec3f(0.0))
@setup(fill)
fn test_correlate_empty_ranges() -> vec3f {
    return vec3f(
            correlate_f32(&samples, SampleRange(1u, 0u), 0i, &weights, kernel, 1u),
            correlate_f32(&samples, a, 0i, &weights, SampleRange(2u, 0u), 0u),
            correlate_f32(&samples, SampleRange(1u, 0u), 0i, &weights, SampleRange(2u, 0u), 0u),
        );
}

// Offsets whose sums pass the limits of `i32` or wrap around to an index inside the signal.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec4f(0.0))
@setup(fill)
fn test_correlate_far_outside() -> vec4f {
    return vec4f(
            correlate_f32(&samples, a, -2147483647i - 1i, &weights, kernel, 1u),
            correlate_f32(&samples, a, 2147483647i, &weights, kernel, 1u),
            correlate_f32(&samples, a, 2147483647i, &weights, kernel, 0u),
            correlate_f32(&samples, a, -2147483647i - 1i, &weights, kernel, 2147483647u),
        );
}

// A `centre` outside the kernel only shifts the result.
@buffer(samples_out, 12u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec2f(321.0, 0.0))
@setup(fill)
fn test_correlate_distant_centre() -> vec2f {
    return vec2f(
            correlate_f32(&samples, a, 1000000i, &weights, kernel, 1000000u),
            correlate_f32(&samples, a, 2i, &weights, kernel, 1000000u),
        );
}

fn fill_pairs() {
    for(var i = 0u; i < 4u; i++) {
        pairs_out[2u + i] = vec2f(f32(i + 1u), -f32(2u * i));
    }
}

// Pairs 1 to 4 and 0, -2, -4 and -6: an inner output, then the last one.
@buffer(pairs_out, 16u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(samples_out, 12u, 0u)
@buffer_view(pairs, pairs_out)
@buffer_view(weights, weights_out)
@expects(vec4f(123.0, -24.0, 340.0, -460.0))
@setup(fill)
@setup(fill_pairs)
fn test_convolve_vec2f() -> vec4f {
    let signal = SampleRange(2u, 4u);
    return vec4f(
            convolve_vec2f(&pairs, signal, 1i, &weights, kernel, 1u),
            convolve_vec2f(&pairs, signal, 3i, &weights, kernel, 1u),
        );
}

// Pairs 1 to 4 and 0, -2, -4 and -6: an inner output, then the last one.
@buffer(pairs_out, 16u, 0x7149f2cau)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer(samples_out, 12u, 0u)
@buffer_view(pairs, pairs_out)
@buffer_view(weights, weights_out)
@expects(vec4f(321.0, -420.0, 43.0, -64.0))
@setup(fill)
@setup(fill_pairs)
fn test_correlate_vec2f() -> vec4f {
    let signal = SampleRange(2u, 4u);
    return vec4f(
            correlate_vec2f(&pairs, signal, 1i, &weights, kernel, 1u),
            correlate_vec2f(&pairs, signal, 3i, &weights, kernel, 1u),
        );
}

// Buffer indices and counts, worked out by hand for a signal at 10 to 14 and a
// kernel at 20 to 22: inside, over the start, over the end, and past it.

@expects(vec3u(20u, 13u, 3u))
fn test_convolve_overlap_0() -> vec3u {
    let overlap = convolve_overlap(SampleRange(10u, 5u), 2i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(20u, 10u, 1u))
fn test_convolve_overlap_1() -> vec3u {
    let overlap = convolve_overlap(SampleRange(10u, 5u), -1i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(21u, 14u, 2u))
fn test_convolve_overlap_2() -> vec3u {
    let overlap = convolve_overlap(SampleRange(10u, 5u), 4i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(0u, 0u, 0u))
fn test_convolve_overlap_3() -> vec3u {
    let overlap = convolve_overlap(SampleRange(10u, 5u), 6i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(20u, 11u, 3u))
fn test_correlate_overlap_0() -> vec3u {
    let overlap = correlate_overlap(SampleRange(10u, 5u), 2i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(21u, 10u, 2u))
fn test_correlate_overlap_1() -> vec3u {
    let overlap = correlate_overlap(SampleRange(10u, 5u), 0i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(20u, 13u, 2u))
fn test_correlate_overlap_2() -> vec3u {
    let overlap = correlate_overlap(SampleRange(10u, 5u), 4i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@expects(vec3u(0u, 0u, 0u))
fn test_correlate_overlap_3() -> vec3u {
    let overlap = correlate_overlap(SampleRange(10u, 5u), 6i, SampleRange(20u, 3u), 1u);
    return vec3u(overlap.first_weight, overlap.first_sample, overlap.count);
}

@group(1) @binding(6)
var<storage, read_write> frames: array<vec4u>;

fn fill_frames() {
    for(var i = 0u; i < 5u; i++) {
        frames[1u + i] = bitcast<vec4u>(f32(i + 1u) * vec4f(1.0, 2.0, 4.0, -1.0));
    }
}

// The documented loop, over a `read_write` buffer of four channels.
@buffer(frames, 32u, 0x7149f2cau)
@buffer(samples_out, 12u, 0u)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(weights, weights_out)
@expects(234.0 * vec4f(1.0, 2.0, 4.0, -1.0))
@setup(fill)
@setup(fill_frames)
fn test_convolve_own_loop() -> vec4f {
    let overlap = convolve_overlap(a, 2i, kernel, 1u);
    var sum = vec4f();
    for(var k = 0u; k < overlap.count; k++) {
        sum += weights[overlap.first_weight + k] * bitcast<vec4f>(frames[overlap.first_sample - k]);
    }
    return sum;
}

// The documented loop, over a `read_write` buffer of four channels.
@buffer(frames, 32u, 0x7149f2cau)
@buffer(samples_out, 12u, 0u)
@buffer(weights_out, 8u, 0x7149f2cau)
@buffer_view(weights, weights_out)
@expects(432.0 * vec4f(1.0, 2.0, 4.0, -1.0))
@setup(fill)
@setup(fill_frames)
fn test_correlate_own_loop() -> vec4f {
    let overlap = correlate_overlap(a, 2i, kernel, 1u);
    var sum = vec4f();
    for(var k = 0u; k < overlap.count; k++) {
        sum += weights[overlap.first_weight + k] * bitcast<vec4f>(frames[overlap.first_sample + k]);
    }
    return sum;
}

// A slow cosine, 1/64 cycles per sample, plus a fast one of 1/4, and the
// low-pass filter of the `signal::fir` example.
fn design_low_pass() {
    let taps = kaiser_tap_count(60.0, 0.05) | 1u;
    var total = 0.0;
    for(var i = 0u; i < taps; i++) {
        let offset = f32(i) - 0.5 * f32(taps - 1u);
        weights_out[i] = sinc_low_pass(offset, 0.1)
            * kaiser_window_f32(f32(i) / f32(taps - 1u), kaiser_beta(60.0));
        total += weights_out[i];
    }
    for(var i = 0u; i < taps; i++) {
        weights_out[i] /= total;
    }
    for(var i = 0u; i < 256u; i++) {
        samples_out[i] = complex_root_of_unity(i, 64u).x + complex_root_of_unity(i, 4u).x;
    }
}

// Only the slow cosine remains, within 60 dB for each part and 1 dB for the
// length estimate. Centred, it keeps its position. Causal, it comes 37
// samples later. Near the start, half the kernel covers zeros.
@buffer(samples_out, 256u, 0x7149f2cau)
@buffer(weights_out, 75u, 0x7149f2cau)
@buffer_view(samples, samples_out)
@buffer_view(weights, weights_out)
@expects(vec4<bool>(true))
@setup(design_low_pass)
fn test_apply_fir_design() -> vec4<bool> {
    let signal = SampleRange(0u, 256u);
    let taps = SampleRange(0u, 75u);
    return vec4(
            approx_eq_abs_f32(
                convolve_f32(&samples, signal, 128i, &weights, taps, 37u),
                1.0,
                0.00225,
            ),
            approx_eq_abs_f32(
                convolve_f32(&samples, signal, 136i, &weights, taps, 37u),
                0.70710678,
                0.00225,
            ),
            approx_eq_abs_f32(
                convolve_f32(&samples, signal, 173i, &weights, taps, 0u),
                0.70710678,
                0.00225,
            ),
            convolve_f32(&samples, signal, -38i, &weights, taps, 37u) == 0.0,
        );
}
