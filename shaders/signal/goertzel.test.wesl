// Generated from src/shaders/signal/goertzel.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_each_vec2f;
import nibe_gpu::math::complex::complex_root_of_unity_pow2;
import nibe_gpu::math::integer::division::div_floor_u32;
import nibe_gpu::signal::goertzel::{goertzel_step, goertzel_tone};

// Expected values are from `misc/tools/references/signal/signal.py`, by direct
// summation.

fn short_block(frequency: f32) -> vec2f {
    var samples = array(1.0, -2.0, 3.0, 0.5, -1.5, 4.0, 0.25, -0.75);
    let tone = goertzel_tone(frequency);
    var sum = vec2f();
    for(var i = 0u; i < 8u; i++) {
        sum = goertzel_step(tone, sum, samples[i]);
    }
    return goertzel_step(tone, sum, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_0() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.0), vec2f(4.5, 0.0), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_1() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.125), vec2f(-2.6265242, 0.6087572), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_2() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.25), vec2f(-3.75, -2.25), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_3() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.375), vec2f(7.626524, 6.108757), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_4() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.5), vec2f(1.0, 0.0), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_5() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.1), vec2f(-2.552051, 1.907174), 6e-6, 0.0);
}

@expects(vec2<bool>(true))
fn test_goertzel_short_block_6() -> vec2<bool> {
    return approx_eq_each_vec2f(short_block(0.45), vec2f(-4.8107595, -0.27504298), 6e-6, 0.0);
}

// The tolerance of the short blocks above allows each step 2^-22 of the 13 that
// the sizes of the samples add up to, plus 8 steps of phase drift.

// Pseudorandom samples from 0 to 1. The intermediate products fit in a `u32`.
fn long_block(k: u32) -> vec2f {
    let tone = goertzel_tone(f32(k) / 4096.0);
    var sum = vec2f();
    for(var i = 0u; i < 4096u; i++) {
        let word = (37u * i + 123u) * i;
        let residue = word - div_floor_u32(word, 1009u) * 1009u;
        sum = goertzel_step(tone, sum, f32(residue) / 1009.0);
    }
    return goertzel_step(tone, sum, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_0u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(0u), vec2f(2020.3667, 0.0), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_1u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(1u), vec2f(-1.1898725, -0.5761064), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_5u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(5u), vec2f(-3.295401, 3.810375), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_511u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(511u), vec2f(-9.606435, -15.958664), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_1025u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(1025u), vec2f(-2.440804, -1.3468605), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_2047u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(2047u), vec2f(-0.75825316, 0.8551787), 0.0045, 0.0);
}

// The square root of the block's energy is 36. The documented error is 2^-15 of
// it for 1024 samples and 2^-11 for 16384. This allows 2^-13.
@expects(vec2<bool>(true))
fn test_goertzel_long_block_2048u() -> vec2<bool> {
    return approx_eq_each_vec2f(long_block(2048u), vec2f(-0.5629336, 0.0), 0.0045, 0.0);
}

// A cosine at the measured frequency, `k` cycles in 16384 samples. Returns the
// relative error of the magnitude, and the phase in radians, which should be 0.
fn on_tone(k: u32) -> vec2f {
    let tone = goertzel_tone(f32(k) / 16384.0);
    var sum = vec2f();
    for(var i = 0u; i < 16384u; i++) {
        sum = goertzel_step(tone, sum, complex_root_of_unity_pow2(k * i, 14u).x);
    }
    let result = goertzel_step(tone, sum, 0.0) / 8192.0;
    return vec2f(length(result) - 1.0, atan(result.y / result.x));
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_1() -> vec2<bool> {
    return abs(on_tone(1u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_2047() -> vec2<bool> {
    return abs(on_tone(2047u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_2049() -> vec2<bool> {
    return abs(on_tone(2049u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_4095() -> vec2<bool> {
    return abs(on_tone(4095u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_6000() -> vec2<bool> {
    return abs(on_tone(6000u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_6145() -> vec2<bool> {
    return abs(on_tone(6145u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}

// Within the documented 5e-5 in magnitude and 2e-7 radians per sample in phase.
// Frequencies 2047, 2049 and 6145 are next to odd eighths of a turn per
// sample, where the rotation that is left after quarter turns is largest.
@expects(vec2<bool>(true))
fn test_goertzel_on_tone_8191() -> vec2<bool> {
    return abs(on_tone(8191u)) <= vec2f(5e-5, 2e-7 * 16384.0);
}
