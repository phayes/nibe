// Generated from src/shaders/noise/fractal_weighted.test.wesl.j2. Do not edit.
// The expected values come from a Python reference using `f64`. It uses the
// octave seeds, offsets and noise described in `fractal.test.wesl.j2` and
// reproduces the 2D and 3D split fBm values there.
//
// Octave `i` starts with its noise sample `n_i` times `gain^i`. The reference
// scales this contribution by one factor for each earlier octave `j`.
// The factor is `1 - weighting + weighting * (n_j + b) / (2 * b)`, where
// `b = sqrt(N) / 2` bounds the sample magnitude in `N` dimensions.
// Differentiating each factor in turn gives a gradient that agrees with
// central differences to `2e-6`.
//
// Each octave's value error is at most `4e-6` and its gradient error is at
// most `2e-5` times its frequency. Earlier errors also affect later weights.
// For these octave counts, we allow `1e-5` for values and `3e-4` for gradients.
// Omitting the weights changes each value by at least `0.004`. Ignoring how
// the weights vary changes at least one component of each gradient by
// `0.007` or more.
//
// Each test calls the function only once to avoid the Apple Silicon issue
// described in `docs/known_issues.md` under "Repeated calls to a looping
// function on Apple Silicon".

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::fractal::{
    weighted_gradient_split_2d,
    weighted_gradient_split_3d,
    weighted_gradient_split_grad_2d,
    weighted_gradient_split_grad_3d
};
import nibe_gpu::noise::split::{Split_2d, Split_3d};

const value_tol = 0.00001;
const grad_tol = 0.0003;

@expects(true)
fn test_weighted_gradient_split_positive_cell_2d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                0.6,
            ),
            -0.0586988003,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_positive_cell_2d() -> bool {
    return approx_eq_abs_vec3f(
            weighted_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                0.6,
            ),
            vec3f(-0.0586988003, 0.283615283, 0.283883434),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_full_weighting_2d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_2d(
                Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                1234u,
                6u,
                0.6,
                1.0,
            ),
            -0.137708978,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_full_weighting_2d() -> bool {
    return approx_eq_abs_vec3f(
            weighted_gradient_split_grad_2d(
                Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                1234u,
                6u,
                0.6,
                1.0,
            ),
            vec3f(-0.137708978, -0.342194961, -0.599138625),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_cell_limits_2d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_2d(
                Split_2d(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                99u,
                8u,
                0.5,
                0.3,
            ),
            0.0541012189,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_cell_limits_2d() -> bool {
    return approx_eq_abs_vec3f(
            weighted_gradient_split_grad_2d(
                Split_2d(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                99u,
                8u,
                0.5,
                0.3,
            ),
            vec3f(0.0541012189, -0.755363195, 1.17871323),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_positive_cell_3d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                0.6,
            ),
            0.0890804192,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_positive_cell_3d() -> bool {
    return approx_eq_abs_vec4f(
            weighted_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                0.6,
            ),
            vec4f(0.0890804192, -0.152441938, 0.535908801, 0.00768953333),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_full_weighting_3d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_3d(
                Split_3d(vec3i(-4i, -1i, 6i), vec3f(0.75, 0.125, 0.4375)),
                1234u,
                6u,
                0.6,
                1.0,
            ),
            -0.102679742,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_full_weighting_3d() -> bool {
    return approx_eq_abs_vec4f(
            weighted_gradient_split_grad_3d(
                Split_3d(vec3i(-4i, -1i, 6i), vec3f(0.75, 0.125, 0.4375)),
                1234u,
                6u,
                0.6,
                1.0,
            ),
            vec4f(-0.102679742, 0.256718824, -0.258362389, -0.130602526),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_cell_limits_3d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_3d(
                Split_3d(vec3i(8388607i, -8388608i, 12345i), vec3f(0.5, 0.25, 0.75)),
                99u,
                8u,
                0.5,
                0.3,
            ),
            0.016031194,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_grad_cell_limits_3d() -> bool {
    return approx_eq_abs_vec4f(
            weighted_gradient_split_grad_3d(
                Split_3d(vec3i(8388607i, -8388608i, 12345i), vec3f(0.5, 0.25, 0.75)),
                99u,
                8u,
                0.5,
                0.3,
            ),
            vec4f(0.016031194, 0.0782810563, -0.22913659, -0.184528638),
            grad_tol,
        );
}

// When `weighting` is `0`, every weight stays at `1`, so both the value and
// gradient should match the split fBm results in `fractal.test.wesl.j2`.

@expects(true)
fn test_weighted_gradient_split_without_weighting_2d() -> bool {
    return approx_eq_abs_vec3f(
            weighted_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                4u,
                0.5,
                0.0,
            ),
            vec3f(-0.028337452, 0.433811944, 0.793423979),
            grad_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_without_weighting_3d() -> bool {
    return approx_eq_abs_vec4f(
            weighted_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                4u,
                0.5,
                0.0,
            ),
            vec4f(0.0573956837, -0.280078875, 0.699570674, -0.0970184313),
            grad_tol,
        );
}

// Requesting more than 24 octaves should give the reference sum for 24.
// Stopping at 23 would change the result by `4e-4` in 2D and `6e-5` in 3D.

@expects(true)
fn test_weighted_gradient_split_octave_limit_2d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_2d(Split_2d(vec2i(0i), vec2f(0.25)), 3u, 1000u, 0.9, 0.4),
            0.0407328377,
            value_tol,
        );
}

@expects(true)
fn test_weighted_gradient_split_octave_limit_3d() -> bool {
    return approx_eq_abs_f32(
            weighted_gradient_split_3d(Split_3d(vec3i(0i), vec3f(0.25)), 3u, 1000u, 0.9, 0.4),
            0.00502266521,
            value_tol,
        );
}

// With no octaves, return zero for both value and gradient to avoid `0 / 0`.

@expects(true)
fn test_weighted_gradient_split_zero_octaves_2d() -> bool {
    return weighted_gradient_split_2d(
            Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
            7u,
            0u,
            0.5,
            0.6,
        ) == 0.0;
}

@expects(true)
fn test_weighted_gradient_split_grad_zero_octaves_2d() -> bool {
    return all(
            weighted_gradient_split_grad_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                7u,
                0u,
                0.5,
                0.6,
            ) == vec3f(0.0),
        );
}

@expects(true)
fn test_weighted_gradient_split_zero_octaves_3d() -> bool {
    return weighted_gradient_split_3d(
            Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
            7u,
            0u,
            0.5,
            0.6,
        ) == 0.0;
}

@expects(true)
fn test_weighted_gradient_split_grad_zero_octaves_3d() -> bool {
    return all(
            weighted_gradient_split_grad_3d(
                Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                7u,
                0u,
                0.5,
                0.6,
            ) == vec4f(0.0),
        );
}
