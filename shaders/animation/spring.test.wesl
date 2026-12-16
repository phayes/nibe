// Generated from src/shaders/animation/spring.test.wesl.j2. Do not edit.
import nibe_gpu::animation::spring::damped_spring_f32;
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::animation::spring::damped_spring_vec2f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::animation::spring::damped_spring_vec3f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::animation::spring::damped_spring_vec4f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_rel_vec2f;

// For position 3, velocity -1 and goal 1, critical displacement
// is (2 + 3t) exp(-2t). Scale all three inputs together per lane.
// Allow several ULP for exp and the subsequent arithmetic.

@expects(vec2(true))
fn test_critical_f32() -> vec2<bool> {
    let scale = 1.0f;

    let state = damped_spring_f32(3.0 * scale, -scale, scale, 2.0, 1.0, 0.75);
    return vec2(
            approx_eq_abs_f32(state.position, 1.94830318 * scale, 4e-6),
            approx_eq_abs_f32(state.velocity, -1.22721588 * scale, 4e-6),
        );
}

@expects(vec2(true))
fn test_critical_vec2f() -> vec2<bool> {
    let scale = vec2f(1.0, -1.0);

    let state = damped_spring_vec2f(3.0 * scale, -scale, scale, 2.0, 1.0, 0.75);
    return vec2(
            approx_eq_abs_vec2f(state.position, 1.94830318 * scale, 4e-6),
            approx_eq_abs_vec2f(state.velocity, -1.22721588 * scale, 4e-6),
        );
}

@expects(vec2(true))
fn test_critical_vec3f() -> vec2<bool> {
    let scale = vec3f(1.0, -1.0, 0.5);

    let state = damped_spring_vec3f(3.0 * scale, -scale, scale, 2.0, 1.0, 0.75);
    return vec2(
            approx_eq_abs_vec3f(state.position, 1.94830318 * scale, 4e-6),
            approx_eq_abs_vec3f(state.velocity, -1.22721588 * scale, 4e-6),
        );
}

@expects(vec2(true))
fn test_critical_vec4f() -> vec2<bool> {
    let scale = vec4f(1.0, -1.0, 0.5, -2.0);

    let state = damped_spring_vec4f(3.0 * scale, -scale, scale, 2.0, 1.0, 0.75);
    return vec2(
            approx_eq_abs_vec4f(state.position, 1.94830318 * scale, 4e-6),
            approx_eq_abs_vec4f(state.velocity, -1.22721588 * scale, 4e-6),
        );
}

@expects(vec2f(3.0, -1.0))
fn test_zero_time() -> vec2f {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 1.5, 0.0);
    return vec2f(state.position, state.velocity);
}

// Double precision matrix exponential applied to (2, -0.5) in units
// of displacement and velocity / omega, summed through degree 80.
// Allow 2^-11 per trig call scaled by the initial state and frequency,
// or a few parts per million for the series and exponential branches.

@expects(true)
fn test_undamped() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 0.0, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.64272691, -4.06071715),
            0.003,
        );
}

@expects(true)
fn test_under() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 0.6, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(1.6262188, -1.75781363),
            0.002,
        );
}

@expects(true)
fn test_below() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 0.999755859375, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(1.94814995, -1.22744063),
            0.000005,
        );
}

@expects(true)
fn test_previous() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 0.9999999403953552, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(1.94830314, -1.22721594),
            0.000005,
        );
}

@expects(true)
fn test_next() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 1.0000001192092896, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(1.94830326, -1.22721577),
            0.000005,
        );
}

@expects(true)
fn test_above() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 1.000244140625, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(1.94845637, -1.22699121),
            0.000005,
        );
}

@expects(true)
fn test_over() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 1.25, 0.75);
    return approx_eq_abs_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(2.08559293, -1.03580587),
            0.000005,
        );
}

// Unit step from rest by the same matrix exponential on (-1, 0).
// Relative comparisons resolve movement far below one ULP at the goal.
// The last pair straddles damping_ratio * dt = 0.5. Allow rounding
// in the series or exponential and the final arithmetic.

@expects(true)
fn test_small_under() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 0.5, 0.0001);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.00000000499983333, 0.000099995),
            2e-6,
        );
}

@expects(true)
fn test_small_critical() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 1.0, 0.0001);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.00000000499966668, 0.0000999900005),
            2e-6,
        );
}

@expects(true)
fn test_small_over() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 2.0, 0.0001);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.00000000499933339, 0.0000999800025),
            2e-6,
        );
}

@expects(true)
fn test_small_boundary() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 1.0, 0.5);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.0902040104, 0.30326533),
            2e-6,
        );
}

@expects(true)
fn test_small_below_half_decay() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 4096.0, 0.00012183189392089844);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.00000000546344418, 0.00007707535896),
            2e-6,
        );
}

@expects(true)
fn test_small_above_half_decay() -> bool {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 4096.0, 0.00012230873107910156);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(0.00000000550023842, 0.00007725077766),
            2e-6,
        );
}

// The fast mode has vanished. The slow mode has initial amplitude
// 1.999975005 and decay rate 0.00010000000025 per second.
// Check its small velocity to a few parts per million too.
@expects(true)
fn test_heavy_damping() -> bool {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 10000.0, 0.75);
    return approx_eq_rel_vec2f(
            vec2f(state.position, state.velocity),
            vec2f(2.99982501, -0.00019998250),
            3e-6,
        );
}

// At 2^-60 the first nonzero terms t²/2 and t round exactly.
@expects(vec2f(3.76158192263132e-37, 8.673617379884035e-19))
fn test_shortest_step() -> vec2f {
    let state = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 1.0, 8.673617379884035e-19);
    return vec2f(state.position, state.velocity);
}

@expects(vec2f(1.0, 0.0))
fn test_settled() -> vec2f {
    let state = damped_spring_f32(3.0, -1.0, 1.0, 2.0, 1.0, 32768.0);
    return vec2f(state.position, state.velocity);
}

// Same unit step across phase 0.5. Below it allow series rounding.
// Above it the two trig errors contribute at most (1 + 0.75) * 2^-11
// to position and 1.25 * 2^-11 to velocity before decay.
@expects(vec2(true))
fn test_half_radian() -> vec2<bool> {
    let lo = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 0.6, 0.6240234375);
    let hi = damped_spring_f32(0.0, 0.0, 1.0, 1.0, 0.6, 0.6259765625);
    return vec2(
            approx_eq_abs_vec2f(
                vec2f(lo.position, lo.velocity),
                vec2f(0.149316833, 0.41153196),
                2e-6,
            ),
            approx_eq_abs_vec2f(
                vec2f(hi.position, hi.velocity),
                vec2f(0.150121286, 0.41222732),
                9e-4,
            ),
        );
}

// Starting at the goal gives x = v0 t exp(-omega t) at critical damping.
// At t = 0.5 both outputs equal exp(-0.5) up to series rounding.
@expects(true)
fn test_small_initial_velocity() -> bool {
    let state = damped_spring_f32(0.0, 2.0, 0.0, 1.0, 1.0, 0.5);
    return approx_eq_rel_vec2f(vec2f(state.position, state.velocity), vec2f(0.60653066), 2e-6);
}

// With v0 = omega = 2^60, x = 68 exp(-68). Dividing the decayed
// coefficient by omega first would round it to zero. Scale x by 2^60
// for comparison. Allow 139 ULP for exp(-68) plus arithmetic rounding.
@expects(true)
fn test_decayed_velocity_contribution() -> bool {
    let omega = 1152921504606846976.0f;
    let state = damped_spring_f32(0.0, omega, 0.0, omega, 1.0, 68.0 / omega);
    return approx_eq_rel_vec2f(
            vec2f(state.position * omega, state.velocity),
            vec2f(1.997487836e-28 * omega, -2.269079818e-10),
            2e-5,
        );
}
