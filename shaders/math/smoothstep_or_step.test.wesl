// Generated from src/shaders/math/smoothstep_or_step.test.wesl.j2. Do not edit.
// Expected values are `3t^2 - 2t^3` evaluated by hand at
// `t = (x - edge0) / (edge1 - edge0)`, clamped to [0, 1]. Inside the edges the
// division may carry up to 2.5 ULP of error, which the curve scales by at most
// its largest slope, 1.5. That is under 3e-7 for these results, so an absolute
// tolerance of 1e-6 covers it. Clamped results and hard steps are exact.

import nibe_gpu::math::interpolation::smoothstep_or_step_f32;

import nibe_gpu::math::interpolation::smoothstep_or_step_vec2f;

import nibe_gpu::math::interpolation::smoothstep_or_step_vec3f;

import nibe_gpu::math::interpolation::smoothstep_or_step_vec4f;

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};

const tol = 0.000001;

@expects(vec2f(0.0, 1.0))
fn test_smoothstep_or_step_clamps_f32() -> vec2f {
    return vec2f(smoothstep_or_step_f32(2.0, 6.0, -10.0), smoothstep_or_step_f32(2.0, 6.0, 7.0));
}

@expects(vec3<bool>(true))
fn test_smoothstep_or_step_inside_f32() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(smoothstep_or_step_f32(2.0, 6.0, 3.0), 0.15625, tol),
            approx_eq_abs_f32(smoothstep_or_step_f32(2.0, 6.0, 4.0), 0.5, tol),
            approx_eq_abs_f32(smoothstep_or_step_f32(2.0, 6.0, 5.0), 0.84375, tol),
        );
}

// Equal edges step at the edge, with `1` at the edge itself.
@expects(vec3f(0.0, 1.0, 1.0))
fn test_smoothstep_or_step_equal_edges_f32() -> vec3f {
    return vec3f(
            smoothstep_or_step_f32(3.0, 3.0, 2.0),
            smoothstep_or_step_f32(3.0, 3.0, 3.0),
            smoothstep_or_step_f32(3.0, 3.0, 4.0),
        );
}

// Reversed edges give a falling ramp, still `0` at `edge0` and `1` at `edge1`.
// Between the edges it is strictly between 0 and 1, so a hard step would fail.
@expects(vec4<bool>(true))
fn test_smoothstep_or_step_reversed_edges_f32() -> vec4<bool> {
    return vec4(
            smoothstep_or_step_f32(6.0, 2.0, 7.0) == 0.0,
            approx_eq_abs_f32(smoothstep_or_step_f32(6.0, 2.0, 5.0), 0.15625, tol),
            approx_eq_abs_f32(smoothstep_or_step_f32(6.0, 2.0, 3.0), 0.84375, tol),
            smoothstep_or_step_f32(6.0, 2.0, 1.0) == 1.0,
        );
}

// Each lane uses its own edges: an equal-edge lane sits beside rising and
// falling lanes.

@expects(true)
fn test_smoothstep_or_step_lanes_vec2f() -> bool {
    let r = smoothstep_or_step_vec2f(vec2f(2.0, 3.0), vec2f(6.0, 3.0), vec2f(3.0, 2.0));
    return approx_eq_abs_vec2f(r, vec2f(0.15625, 0.0), tol);
}

@expects(true)
fn test_smoothstep_or_step_lanes_vec3f() -> bool {
    let r = smoothstep_or_step_vec3f(
            vec3f(2.0, 3.0, 6.0),
            vec3f(6.0, 3.0, 2.0),
            vec3f(5.0, 3.0, 5.0),
        );
    return approx_eq_abs_vec3f(r, vec3f(0.84375, 1.0, 0.15625), tol);
}

@expects(true)
fn test_smoothstep_or_step_lanes_vec4f() -> bool {
    let r = smoothstep_or_step_vec4f(
            vec4f(2.0, 3.0, 6.0, -4.0),
            vec4f(6.0, 3.0, 2.0, 4.0),
            vec4f(3.0, 2.0, 3.0, 0.0),
        );
    return approx_eq_abs_vec4f(r, vec4f(0.15625, 0.0, 0.84375, 0.5), tol);
}
