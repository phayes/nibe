// Generated from src/shaders/signal/kaiser.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_rel_f32
};
import nibe_gpu::signal::window::window_noise_bandwidth;

import nibe_gpu::signal::window::kaiser_window_f32;

import nibe_gpu::signal::window::kaiser_window_vec2f;

import nibe_gpu::signal::window::kaiser_window_vec3f;

import nibe_gpu::signal::window::kaiser_window_vec4f;

import nibe_gpu::signal::window::{hann_coherent_gain, hann_noise_bandwidth, hann_window_f32};

import nibe_gpu::signal::window::{
    hamming_coherent_gain,
    hamming_noise_bandwidth,
    hamming_window_f32
};

import nibe_gpu::signal::window::{
    blackman_coherent_gain,
    blackman_noise_bandwidth,
    blackman_window_f32
};

import nibe_gpu::signal::window::{
    blackman_harris_coherent_gain,
    blackman_harris_noise_bandwidth,
    blackman_harris_window_f32
};

import nibe_gpu::signal::window::{
    nuttall_coherent_gain,
    nuttall_noise_bandwidth,
    nuttall_window_f32
};

import nibe_gpu::signal::window::{
    blackman_nuttall_coherent_gain,
    blackman_nuttall_noise_bandwidth,
    blackman_nuttall_window_f32
};

import nibe_gpu::signal::window::{
    flat_top_coherent_gain,
    flat_top_noise_bandwidth,
    flat_top_window_f32
};

// Expected values are from `misc/tools/references/signal/signal.py`.

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_0() -> array<bool, 6> {
    let tolerance = (8.0 + 0.0) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 0.0), 1.0, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 0.0), 1.0, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 0.0), 1.0, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 0.0), 1.0, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 0.0), 1.0, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 0.0), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_1() -> array<bool, 6> {
    let tolerance = (8.0 + 0.5) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 0.5), 0.9403062, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 0.5), 0.9541307, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 0.5), 0.966194, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 0.5), 0.98490226, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 0.5), 0.9962146, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 0.5), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_2() -> array<bool, 6> {
    let tolerance = (8.0 + 3.0) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 3.0), 0.20488475, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 3.0), 0.32803634, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 3.0), 0.46197733, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 3.0), 0.72692555, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 3.0), 0.9260586, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 3.0), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_3() -> array<bool, 6> {
    let tolerance = (8.0 + 4.5) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 4.5), 0.057204403, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 4.5), 0.14807323, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 4.5), 0.27393758, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 4.5), 0.5916807, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 4.5), 0.88206774, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 4.5), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_4() -> array<bool, 6> {
    let tolerance = (8.0 + 8.6) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 8.6), 0.001332514, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 8.6), 0.017351642, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 8.6), 0.06747208, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 8.6), 0.34039363, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 8.6), 0.7738294, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 8.6), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_5() -> array<bool, 6> {
    let tolerance = (8.0 + 20.0) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 20.0), 2.2957746e-8, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 20.0), 0.000047843027, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 20.0), 0.0014142576, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 20.0), 0.07378886, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 20.0), 0.5386268, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 20.0), 1.0, tolerance),
        );
}

// The tolerance is the documented relative error, `(8 + beta) * 2^-22`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_kaiser_window_shape_6() -> array<bool, 6> {
    let tolerance = (8.0 + 60.0) / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.0, 60.0), 1.6966184e-25, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.0625, 60.0), 5.199455e-14, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.125, 60.0), 1.8539057e-9, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.25, 60.0), 0.0003469857, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.375, 60.0), 0.15121605, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.5, 60.0), 1.0, tolerance),
        );
}

// Each lane has its own position and shape, on both sides of the switch
// between the two approximations. Several are in the second half. The
// tolerance is the documented error at the largest shape, 20.
@expects(vec2<bool>(true))
fn test_kaiser_window_vec2f() -> vec2<bool> {
    let position = vec2f(0.875, 0.25);
    let beta = vec2f(3.0, 8.6);
    let expected = vec2f(0.46197733, 0.34039363);
    return approx_eq_each_vec2f(
            kaiser_window_vec2f(position, beta),
            expected,
            0.0,
            28.0 / 4194304.0,
        );
}

// Each lane has its own position and shape, on both sides of the switch
// between the two approximations. Several are in the second half. The
// tolerance is the documented error at the largest shape, 20.
@expects(vec3<bool>(true))
fn test_kaiser_window_vec3f() -> vec3<bool> {
    let position = vec3f(0.875, 0.25, 0.625);
    let beta = vec3f(3.0, 8.6, 20.0);
    let expected = vec3f(0.46197733, 0.34039363, 0.5386268);
    return approx_eq_each_vec3f(
            kaiser_window_vec3f(position, beta),
            expected,
            0.0,
            28.0 / 4194304.0,
        );
}

// Each lane has its own position and shape, on both sides of the switch
// between the two approximations. Several are in the second half. The
// tolerance is the documented error at the largest shape, 20.
@expects(vec4<bool>(true))
fn test_kaiser_window_vec4f() -> vec4<bool> {
    let position = vec4f(0.875, 0.25, 0.625, 0.9375);
    let beta = vec4f(3.0, 8.6, 20.0, 4.5);
    let expected = vec4f(0.46197733, 0.34039363, 0.5386268, 0.14807323);
    return approx_eq_each_vec4f(
            kaiser_window_vec4f(position, beta),
            expected,
            0.0,
            28.0 / 4194304.0,
        );
}

// The second half mirrors the first. `1 - position` is exact here.
@expects(array<bool, 4>(true, true, true, true))
fn test_kaiser_window_second_half() -> array<bool, 4> {
    let tolerance = 16.6 / 4194304.0;
    return array(
            approx_eq_rel_f32(kaiser_window_f32(0.625, 8.6), 0.7738294, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.75, 8.6), 0.34039363, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(0.9375, 8.6), 0.017351642, tolerance),
            approx_eq_rel_f32(kaiser_window_f32(1.0, 8.6), 0.001332514, tolerance),
        );
}

// Eight periodic Hann weights sum to 4 and their squares to 3. Five symmetric
// ones, 0, 1/2, 1, 1/2 and 0, sum to 2 and their squares to 3/2.
@expects(vec3f(1.5, 1.875, 1.0))
fn test_window_noise_bandwidth() -> vec3f {
    return vec3f(
            window_noise_bandwidth(4.0, 3.0, 8u),
            window_noise_bandwidth(2.0, 1.5, 5u),
            window_noise_bandwidth(7.0, 7.0, 7u),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 2 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_hann_window_constants() -> vec4<bool> {
    let error = 2.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let weight = hann_window_f32(f32(i) / 3.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(hann_coherent_gain, 0.5, 1.2e-7),
            approx_eq_rel_f32(hann_noise_bandwidth, 1.5, 1.2e-7),
            approx_eq_abs_f32(sum / 3.0, 0.5, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 3u),
                1.5,
                1.5 * 4.0 * error / 0.5,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 2 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_hamming_window_constants() -> vec4<bool> {
    let error = 2.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let weight = hamming_window_f32(f32(i) / 3.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(hamming_coherent_gain, 0.54, 1.2e-7),
            approx_eq_rel_f32(hamming_noise_bandwidth, 1.3628258, 1.2e-7),
            approx_eq_abs_f32(sum / 3.0, 0.54, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 3u),
                1.3628258,
                1.3628258 * 4.0 * error / 0.54,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 4 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_blackman_window_constants() -> vec4<bool> {
    let error = 4.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let weight = blackman_window_f32(f32(i) / 5.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(blackman_coherent_gain, 0.42, 1.2e-7),
            approx_eq_rel_f32(blackman_noise_bandwidth, 1.7267574, 1.2e-7),
            approx_eq_abs_f32(sum / 5.0, 0.42, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 5u),
                1.7267574,
                1.7267574 * 4.0 * error / 0.42,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 5 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_blackman_harris_window_constants() -> vec4<bool> {
    let error = 5.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 7u; i++) {
        let weight = blackman_harris_window_f32(f32(i) / 7.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(blackman_harris_coherent_gain, 0.35875, 1.2e-7),
            approx_eq_rel_f32(blackman_harris_noise_bandwidth, 2.004353, 1.2e-7),
            approx_eq_abs_f32(sum / 7.0, 0.35875, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 7u),
                2.004353,
                2.004353 * 4.0 * error / 0.35875,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 5 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_nuttall_window_constants() -> vec4<bool> {
    let error = 5.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 7u; i++) {
        let weight = nuttall_window_f32(f32(i) / 7.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(nuttall_coherent_gain, 0.355768, 1.2e-7),
            approx_eq_rel_f32(nuttall_noise_bandwidth, 2.0212326, 1.2e-7),
            approx_eq_abs_f32(sum / 7.0, 0.355768, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 7u),
                2.0212326,
                2.0212326 * 4.0 * error / 0.355768,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 5 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_blackman_nuttall_window_constants() -> vec4<bool> {
    let error = 5.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 7u; i++) {
        let weight = blackman_nuttall_window_f32(f32(i) / 7.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(blackman_nuttall_coherent_gain, 0.3635819, 1.2e-7),
            approx_eq_rel_f32(blackman_nuttall_noise_bandwidth, 1.9761093, 1.2e-7),
            approx_eq_abs_f32(sum / 7.0, 0.3635819, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 7u),
                1.9761093,
                1.9761093 * 4.0 * error / 0.3635819,
            ),
        );
}

// The constants match reference sums over whole blocks, to an ULP. The window
// functions agree from the shortest block documented. Their documented error is
// 10 * 2^-11 per weight, so the mean is off by up to `error`, and the
// bandwidth by a relative `2 error / gain` from each of its two sums.
@expects(vec4<bool>(true))
fn test_flat_top_window_constants() -> vec4<bool> {
    let error = 10.0 / 2048.0;
    var sum = 0.0;
    var squares = 0.0;
    for(var i = 0u; i < 9u; i++) {
        let weight = flat_top_window_f32(f32(i) / 9.0);
        sum += weight;
        squares += weight * weight;
    }
    return vec4(
            approx_eq_rel_f32(flat_top_coherent_gain, 0.21557894, 1.2e-7),
            approx_eq_rel_f32(flat_top_noise_bandwidth, 3.7702465, 1.2e-7),
            approx_eq_abs_f32(sum / 9.0, 0.21557894, error),
            approx_eq_abs_f32(
                window_noise_bandwidth(sum, squares, 9u),
                3.7702465,
                3.7702465 * 4.0 * error / 0.21557894,
            ),
        );
}
