// Generated from src/shaders/noise/fractal_ping_pong.test.wesl.j2. Do not edit.
// The expected values come from a Python reference using `f64`. It uses the
// octave seeds, offsets and noise described in `fractal.test.wesl.j2` and
// reproduces the 2D and 3D split fBm values there.
//
// In `N` dimensions the noise bound is `b = sqrt(N) / 2`. The reference
// scales each sample `n` and shifts it by `phase` to get
// `x = strength * n / b + phase`. It then folds `x` using
// `(2 / pi) * asin(sin(pi * x / 2))`. Away from folds, the slope has the
// sign of `cos(pi * x / 2)` and magnitude `1`. The reference gradients
// agree with central differences to `3e-5`.
//
// Each octave's value error is at most `4e-6` and its gradient error is at
// most `2e-5` times its frequency. Scaling and folding amplify these errors
// by at most `strength / b`, below `10` here. We allow `5e-5` for values and
// `1e-3` for gradients. In the table below, every octave's `x` stays at
// least `0.09` from a fold, so rounding cannot reverse the slope.
//
// Each test calls the function only once to avoid the Apple Silicon issue
// described in `docs/known_issues.md` under "Repeated calls to a looping
// function on Apple Silicon".

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::fractal::{
    ping_pong_gradient_split_2d,
    ping_pong_gradient_split_3d,
    ping_pong_gradient_split_grad_2d,
    ping_pong_gradient_split_grad_3d
};
import nibe_gpu::noise::split::{Split_2d, Split_3d};

const value_tol = 0.00005;
const grad_tol = 0.001;

@expects(true)
fn test_ping_pong_gradient_split_one_fold_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                3.0,
                0.0,
            ),
            -0.305546588,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_one_fold_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                3.0,
                0.0,
            ),
            vec3f(-0.305546588, -1.78966821, 3.27061021),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_phase_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                3.0,
                -2.5,
            ),
            0.229668136,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_phase_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                3.0,
                -2.5,
            ),
            vec3f(0.229668136, -1.51196188, -4.11353547),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_many_folds_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(
                Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                1234u,
                4u,
                0.5,
                6.5,
                0.0,
            ),
            0.0971885575,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_many_folds_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                1234u,
                4u,
                0.5,
                6.5,
                0.0,
            ),
            vec3f(0.0971885575, 0.36581336, -2.69843471),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_cell_limits_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(
                Split_2d(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                99u,
                8u,
                0.5,
                4.0,
                0.0,
            ),
            0.284447414,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_cell_limits_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                99u,
                8u,
                0.5,
                4.0,
                0.0,
            ),
            vec3f(0.284447414, -0.238575718, 6.60889486),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_one_fold_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                3.0,
                0.0,
            ),
            0.224476131,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_one_fold_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                3.0,
                0.0,
            ),
            vec4f(0.224476131, 0.30844123, 2.22837824, -1.3510596),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_phase_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                3.0,
                0.75,
            ),
            0.301495156,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_phase_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                3.0,
                0.75,
            ),
            vec4f(0.301495156, 1.37462582, -0.334120965, -0.417024979),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_many_folds_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(
                Split_3d(vec3i(-3i, 10i, 8i), vec3f(0.75, 0.875, 0.8125)),
                6u,
                4u,
                0.5,
                6.5,
                0.0,
            ),
            0.515295074,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_many_folds_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(-3i, 10i, 8i), vec3f(0.75, 0.875, 0.8125)),
                6u,
                4u,
                0.5,
                6.5,
                0.0,
            ),
            vec4f(0.515295074, -4.5359696, 5.17713389, 1.37748753),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_strong_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(
                Split_3d(vec3i(100i, -7i, 3i), vec3f(0.5625, 0.4375, 0.3125)),
                21u,
                4u,
                0.5,
                8.0,
                0.0,
            ),
            0.0928516966,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_grad_strong_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(100i, -7i, 3i), vec3f(0.5625, 0.4375, 0.3125)),
                21u,
                4u,
                0.5,
                8.0,
                0.0,
            ),
            vec4f(0.0928516966, -0.3098416, -7.91255692, 2.54078915),
            grad_tol,
        );
}

// At the maximum `strength` of `1024`, an octave can fold about `500` times.
// Each tested `x` stays at least `0.24` from a fold, so rounding cannot
// reverse the slope. Rounding error grows in proportion to `strength`.
//
// The scale `strength / b` is at most `1448.2`. This raises the value error
// per octave from `4e-6` to about `5.8e-3`. The tolerance of `6e-3` is small
// compared with the full range from `-1` to `1`.
//
// The same scale raises the gradient error per octave from `2e-5` times
// its frequency to about `0.029` times its frequency. With `4` octaves and
// a gain of `0.5`, each doubling of frequency cancels the halving of amplitude.
// The weighted average error is about `4 * 0.029 / (1 + 0.5 + 0.25 + 0.125)`,
// or `0.062`.
// We allow `0.07` for gradients with magnitudes of about `230` or more.

const strongest_value_tol = 0.006;
const strongest_grad_tol = 0.07;

@expects(true)
fn test_ping_pong_gradient_split_strongest_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(
                Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                1234u,
                4u,
                0.5,
                1024.0,
                0.0,
            ),
            0.00953487603,
            strongest_value_tol,
        );
}

@expects(vec2<bool>(true))
fn test_ping_pong_gradient_split_grad_strongest_2d() -> vec2<bool> {
    let r = ping_pong_gradient_split_grad_2d(
            Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
            1234u,
            4u,
            0.5,
            1024.0,
            0.0,
        );
    return vec2(
            approx_eq_abs_f32(r.x, 0.00953487603, strongest_value_tol),
            approx_eq_abs_vec2f(r.yz, vec2f(1068.86024, 1520.64913), strongest_grad_tol),
        );
}

@expects(true)
fn test_ping_pong_gradient_split_strongest_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(
                Split_3d(vec3i(100i, -7i, 3i), vec3f(0.5625, 0.4375, 0.3125)),
                21u,
                4u,
                0.5,
                1024.0,
                0.0,
            ),
            -0.227205324,
            strongest_value_tol,
        );
}

@expects(vec2<bool>(true))
fn test_ping_pong_gradient_split_grad_strongest_3d() -> vec2<bool> {
    let r = ping_pong_gradient_split_grad_3d(
            Split_3d(vec3i(100i, -7i, 3i), vec3f(0.5625, 0.4375, 0.3125)),
            21u,
            4u,
            0.5,
            1024.0,
            0.0,
        );
    return vec2(
            approx_eq_abs_f32(r.x, -0.227205324, strongest_value_tol),
            approx_eq_abs_vec3f(
                r.yzw,
                vec3f(229.54628, 770.621592, -135.513515),
                strongest_grad_tol,
            ),
        );
}

// At `strength = 1`, no octave folds. Divide the split fBm values and
// gradients from `fractal.test.wesl.j2` by the noise bound. This multiplies
// them by `sqrt(2)` in 2D and `2 / sqrt(3)` in 3D.

@expects(true)
fn test_ping_pong_gradient_split_without_folds_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                1.0,
                0.0,
            ),
            vec3f(-0.0400752089, 0.613502736, 1.12207095),
            grad_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_without_folds_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                1.0,
                0.0,
            ),
            vec4f(0.0662748269, -0.323407228, 0.807794634, -0.112027235),
            grad_tol,
        );
}

// For a single octave, `strength = b / |n|` puts the sample on a fold,
// up to rounding. The value should be `-1` in 2D and `1` in 3D. The two
// sides have opposite gradients. Accept either the gradient of `x` or its
// negative. Reject zero and any mix of components from opposite sides.

@expects(vec2<bool>(true))
fn test_ping_pong_gradient_split_grad_on_fold_2d() -> vec2<bool> {
    let slope = vec3f(0.0, -0.867311811, -2.38305752);
    let r = ping_pong_gradient_split_grad_2d(
            Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
            1234u,
            1u,
            0.5,
            1.83477359,
            0.0,
        );
    let g = vec3f(0.0, r.yz);
    return vec2(
            approx_eq_abs_f32(r.x, -1.0, value_tol),
            approx_eq_abs_vec3f(g, slope, grad_tol) || approx_eq_abs_vec3f(g, -slope, grad_tol),
        );
}

@expects(vec2<bool>(true))
fn test_ping_pong_gradient_split_grad_on_fold_3d() -> vec2<bool> {
    let slope = vec3f(-2.56548992, 3.01697698, 0.0885597693);
    let r = ping_pong_gradient_split_grad_3d(
            Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
            7u,
            1u,
            0.5,
            3.50110945,
            0.0,
        );
    return vec2(
            approx_eq_abs_f32(r.x, 1.0, value_tol),
            approx_eq_abs_vec3f(r.yzw, slope, grad_tol)
            || approx_eq_abs_vec3f(r.yzw, -slope, grad_tol),
        );
}

// Requesting more than 24 octaves should give the reference sum for 24.
// Stopping at 23 would change the result by `1.8e-3` in 2D and `5.4e-3` in 3D.

@expects(true)
fn test_ping_pong_gradient_split_octave_limit_2d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_2d(Split_2d(vec2i(0i), vec2f(0.25)), 3u, 1000u, 0.9, 2.0, 0.0),
            0.164831773,
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_octave_limit_3d() -> bool {
    return approx_eq_abs_f32(
            ping_pong_gradient_split_3d(Split_3d(vec3i(0i), vec3f(0.25)), 3u, 1000u, 0.9, 2.0, 0.0),
            0.00878970036,
            value_tol,
        );
}

// With zero octaves, both the value and the gradient are zero for any `phase`.
// With zero `strength`, only `phase` enters the fold. Here `-0.5` stays
// unchanged, so the value is `-0.5` everywhere and the gradient is zero.

@expects(true)
fn test_ping_pong_gradient_split_zero_octaves_2d() -> bool {
    return ping_pong_gradient_split_2d(
            Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
            7u,
            0u,
            0.5,
            3.0,
            0.75,
        ) == 0.0;
}

@expects(true)
fn test_ping_pong_gradient_split_grad_zero_octaves_2d() -> bool {
    return all(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                0u,
                0.5,
                3.0,
                0.75,
            ) == vec3f(0.0),
        );
}

@expects(true)
fn test_ping_pong_gradient_split_zero_strength_2d() -> bool {
    return approx_eq_abs_vec3f(
            ping_pong_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                0.0,
                -0.5,
            ),
            vec3f(-0.5, 0.0, 0.0),
            value_tol,
        );
}

@expects(true)
fn test_ping_pong_gradient_split_zero_octaves_3d() -> bool {
    return ping_pong_gradient_split_3d(
            Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
            7u,
            0u,
            0.5,
            3.0,
            0.75,
        ) == 0.0;
}

@expects(true)
fn test_ping_pong_gradient_split_grad_zero_octaves_3d() -> bool {
    return all(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                0u,
                0.5,
                3.0,
                0.75,
            ) == vec4f(0.0),
        );
}

@expects(true)
fn test_ping_pong_gradient_split_zero_strength_3d() -> bool {
    return approx_eq_abs_vec4f(
            ping_pong_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                0.0,
                -0.5,
            ),
            vec4f(-0.5, 0.0, 0.0, 0.0),
            value_tol,
        );
}
