// Generated from src/shaders/math/trilinear.test.wesl.j2. Do not edit.
// Corner `cXYZ` holds `2^(X + 2Y + 4Z)`: 1, 2, 4, 8 on the `z = 0` face and
// 16, 32, 64, 128 on the `z = 1` face. Each axis then scales the value by its
// own factor, so the trilinear blend has the closed form
// `(1 + x)(1 + 3y)(1 + 15z)`, evaluated by hand for the expected values. The
// factors differ per axis and `t` has distinct components, so swapping two axes
// or two corners changes the result: at `t = (0.25, 0.75, 0.5)` the correct blend
// is 34.53125, while swapping `x` and `y` gives 26.03125. Every intermediate of
// either `mix` form is exact for these inputs.

import nibe_gpu::math::interpolation::trilinear_f32;

import nibe_gpu::math::interpolation::trilinear_vec2f;

import nibe_gpu::math::interpolation::trilinear_vec3f;

import nibe_gpu::math::interpolation::trilinear_vec4f;

import nibe_gpu::math::interpolation::{bilinear_f32, bilinear_vec4f};
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

// `t = (0.1, 0.3, 0.7)` has no exact binary form, so every `mix` rounds.
// At the decimal `t` the closed form gives `1.1 * 1.9 * 11.5 = 24.035`.
// Error bound:
// - Rounding `t` to `f32` moves each component by at most 2^-24 relative:
//   6.0e-9, 1.8e-8 and 4.2e-8. Times the partial derivatives
//   `1.9 * 11.5`, `3 * 1.1 * 11.5` and `15 * 1.1 * 1.9`, that moves the
//   closed form by at most 1.3e-7 + 6.8e-7 + 1.3e-6 = 2.1e-6.
// - WGSL `f32` `+`, `-` and `*` are correctly rounded, with unit roundoff
//   `u = 2^-24`. For corners `a <= b`, both nonnegative, and `s` in [0, 1],
//   both `a * (1 - s) + b * s` and `a + (b - a) * s` are within `3u` of the
//   exact blend, relative to the result. Corners here grow along every axis,
//   so this holds for every `mix`. A blend of inputs that each carry relative
//   error `e` carries at most `e` too, so three levels of `mix` stay within
//   `(1 + 3u)^3 - 1`, about `9u` = 5.4e-7 relative, or 1.3e-5 at 24.035.
// Total: 1.29e-5 + 2.1e-6 = 1.5e-5, rounded up to 1.6e-5.
const non_binary_tol = 0.000016;

@expects(34.53125)
fn test_trilinear_inside_f32() -> f32 {
    return trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.25, 0.75, 0.5));
}

@expects(vec4f(1.0, 2.0, 4.0, 8.0))
fn test_trilinear_near_corners_f32() -> vec4f {
    return vec4f(
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.0, 0.0, 0.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(1.0, 0.0, 0.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.0, 1.0, 0.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(1.0, 1.0, 0.0)),
        );
}

@expects(vec4f(16.0, 32.0, 64.0, 128.0))
fn test_trilinear_far_corners_f32() -> vec4f {
    return vec4f(
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.0, 0.0, 1.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(1.0, 0.0, 1.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.0, 1.0, 1.0)),
            trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(1.0, 1.0, 1.0)),
        );
}

@expects(true)
fn test_trilinear_non_binary_fraction_f32() -> bool {
    let value = trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(0.1, 0.3, 0.7));
    return approx_eq_abs_f32(value, 24.035, non_binary_tol);
}

// At `t.z = 0` the far face gets weight `0` under either `mix` form, so the
// result is the near face's `bilinear` blend bit for bit, even where that
// blend rounds. The far corners differ from the near ones, so using the wrong
// weight for `z` or blending toward the wrong face would change the result.

@expects(true)
fn test_trilinear_near_face_matches_bilinear_f32() -> bool {
    let t = vec2f(0.1, 0.3);
    let value = trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(t, 0.0));
    return value == bilinear_f32(1.0, 2.0, 4.0, 8.0, t);
}

@expects(vec4<bool>(true))
fn test_trilinear_near_face_matches_bilinear_vec4f() -> vec4<bool> {
    let t = vec2f(0.7, 0.3);
    let c000 = vec4f(1.0, 10.0, -3.0, 0.5);
    let c100 = vec4f(2.0, 20.0, 7.0, 0.25);
    let c010 = vec4f(4.0, 40.0, -11.0, 0.125);
    let c110 = vec4f(8.0, 80.0, 13.0, 0.0625);
    let value = trilinear_vec4f(
            c000,
            c100,
            c010,
            c110,
            vec4f(16.0),
            vec4f(32.0),
            vec4f(64.0),
            vec4f(128.0),
            vec3f(t, 0.0),
        );
    return value == bilinear_vec4f(c000, c100, c010, c110, t);
}

// `t = (2, -1, -0.5)` gives `3 * -2 * -6.5 = 39`.
@expects(39.0)
fn test_trilinear_extrapolates_f32() -> f32 {
    return trilinear_f32(1.0, 2.0, 4.0, 8.0, 16.0, 32.0, 64.0, 128.0, vec3f(2.0, -1.0, -0.5));
}

// Each lane blends its own corners with the shared `t = (0.25, 0.75, 0.5)`: the
// second lane is ten times the first, the third is 1 only at `c111`, giving
// `xyz = 0.09375`, and the fourth is constant.

@expects(vec2f(34.53125, 345.3125))
fn test_trilinear_lanes_vec2f() -> vec2f {
    return trilinear_vec2f(
            vec2f(1.0, 10.0),
            vec2f(2.0, 20.0),
            vec2f(4.0, 40.0),
            vec2f(8.0, 80.0),
            vec2f(16.0, 160.0),
            vec2f(32.0, 320.0),
            vec2f(64.0, 640.0),
            vec2f(128.0, 1280.0),
            vec3f(0.25, 0.75, 0.5),
        );
}

@expects(vec3f(34.53125, 345.3125, 0.09375))
fn test_trilinear_lanes_vec3f() -> vec3f {
    return trilinear_vec3f(
            vec3f(1.0, 10.0, 0.0),
            vec3f(2.0, 20.0, 0.0),
            vec3f(4.0, 40.0, 0.0),
            vec3f(8.0, 80.0, 0.0),
            vec3f(16.0, 160.0, 0.0),
            vec3f(32.0, 320.0, 0.0),
            vec3f(64.0, 640.0, 0.0),
            vec3f(128.0, 1280.0, 1.0),
            vec3f(0.25, 0.75, 0.5),
        );
}

@expects(vec4f(34.53125, 345.3125, 0.09375, -1.0))
fn test_trilinear_lanes_vec4f() -> vec4f {
    return trilinear_vec4f(
            vec4f(1.0, 10.0, 0.0, -1.0),
            vec4f(2.0, 20.0, 0.0, -1.0),
            vec4f(4.0, 40.0, 0.0, -1.0),
            vec4f(8.0, 80.0, 0.0, -1.0),
            vec4f(16.0, 160.0, 0.0, -1.0),
            vec4f(32.0, 320.0, 0.0, -1.0),
            vec4f(64.0, 640.0, 0.0, -1.0),
            vec4f(128.0, 1280.0, 1.0, -1.0),
            vec3f(0.25, 0.75, 0.5),
        );
}
