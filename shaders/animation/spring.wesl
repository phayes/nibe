// Generated from src/shaders/animation/spring.wesl.j2. Do not edit.
//! Analytic motion of a damped spring with a fixed goal.

import nibe_gpu::math::float::stable::expm1_f32;

// With h = omega * dt and a = damping_ratio * h, the transition
// for (position - goal, velocity / omega) is [P, S; -S, V].
// Keep the goal weight separately when P is close to one.
struct SpringWeights {
    p: f32,
    goal_weight: f32,
    s: f32,
    v: f32,
}

fn spring_weights(h: f32, ratio: f32) -> SpringWeights {
    let a = ratio * h;
    if max(h, a) <= 0.5 {
        // Expand the unit step response T in fractions of the time step.
        // T'' + 2a T' + h² T = h², T(0) = T'(0) = 0.
        // Factor out h² so the leading term survives even for tiny steps.
        // S = T'(1) / h. Both characteristic roots have magnitude <= 1
        // here, so terms past degree 13 contribute less than 1e-8.
        var previous = 0.0f;
        var term = 0.5f;
        var weight = term;
        var slope = 1.0f;
        for(var n = 3.0f; n <= 13.0; n += 1.0) {
            let next = -(2.0 * a * term + h * h * previous / (n - 1.0)) / n;
            previous = term;
            term = next;
            weight += term;
            slope += n * term;
        }
        let t = h * h * weight;
        return SpringWeights(1.0 - t, t, h * slope, 1.0 - (t + 2.0 * a * slope));
    }

    let gap = sqrt(abs(ratio - 1.0) * (ratio + 1.0));
    let phase = h * gap;
    if ratio > 1.0 {
        // Rationalize the slow rate. Factor out its decay before taking
        // the difference of exponentials as the two roots coalesce.
        let rate = 1.0 / (ratio + gap);
        let slow = exp(-h * rate);
        let fast = exp(-h * (ratio + gap));
        // At 18 the exponential is less than half a rounding step below 1.
        let split = -expm1_f32(-min(2.0 * phase, 18.0));
        let s = slow * (split / (2.0 * gap));
        let correction = rate * s;
        // The slow exponent can fall below the input range of expm1.
        // Below 2^-24 its linear term alone suffices to f32 precision.
        let x = h * rate;
        let tiny = 5.960464477539063e-8;
        let loss = select(-expm1_f32(-max(x, tiny)), x, x < tiny);
        return SpringWeights(slow + correction, loss - correction, s, fast - correction);
    }

    let decay = exp(-a);
    var c: f32;
    var s: f32;
    if phase <= 0.5 {
        // Even series for cos and sin(x)/x include the critical limit.
        let q = phase * phase;
        c = 1.0 + q * (-0.5 + q * (1.0 / 24.0 + q * (-1.0 / 720.0 + q / 40320.0)));
        s = h * (1.0 + q * (-1.0 / 6.0 + q * (1.0 / 120.0 + q * (-1.0 / 5040.0 + q / 362880.0))));
    } else {
        c = cos(phase);
        s = sin(phase) / gap;
    }
    let p = decay * (c + ratio * s);
    return SpringWeights(p, 1.0 - p, decay * s, decay * (c - ratio * s));
}

/// Position and velocity at the same instant.
/// @family SpringState
/// @variant type=f32
public struct SpringState_f32 {
    /// Position in the same coordinates as the goal.
    position: f32,
    /// Change in position per second.
    velocity: f32,
}

/// Returns the position and velocity after `dt` seconds with a constant `goal`.
/// Solves $`x'' + 2\zeta\omega x' + \omega^2(x - \mathrm{goal}) = 0`$
/// from the supplied initial `position` and `velocity`.
///
/// `omega` is the positive undamped angular frequency in radians per second.
/// The nonnegative `damping_ratio` ($`\zeta`$) gives undamped motion at 0,
/// underdamping between 0 and 1, critical damping at 1 and overdamping above 1.
/// `dt` must be nonnegative. Zero returns the initial state.
///
/// For positive steps, `omega * dt` must lie between 2^-60 and 2^16 inclusive.
/// Near critical damping, expect `f32` rounding and the error of `exp`.
/// Cancellation near zero crossings can cost relative accuracy. Decays
/// below the normal range can vanish before scaling.
///
/// For oscillatory phase $`\omega\,dt\sqrt{1-\zeta^2}`$ above 0.5 radians,
/// WGSL bounds the absolute error of `sin` and `cos` by 2^-11 through π
/// and gives no bound beyond π. Phase error grows with elapsed time.
///
/// On Metal, fast math can reduce the accuracy of small overdamped
/// increments. See [`nibe_gpu::math::float::stable::expm1`].
/// @family damped_spring
/// @variant type=f32
@must_use
public fn damped_spring_f32(
    position: f32,
    velocity: f32,
    goal: f32,
    omega: f32,
    damping_ratio: f32,
    dt: f32,
) -> SpringState_f32 {
    if dt == 0.0 {
        return SpringState_f32(position, velocity);
    }
    let w = spring_weights(omega * dt, damping_ratio);
    let delta = goal - position;
    // Anchor at the nearer endpoint in weight space to retain small changes.
    let base = select(goal - w.p * delta, position + w.goal_weight * delta, w.p > 0.5);
    return SpringState_f32(base + w.s * (velocity / omega), w.v * velocity + w.s * (omega * delta));
}

/// Position and velocity at the same instant.
/// @family SpringState
/// @variant type=vec2f
public struct SpringState_vec2f {
    /// Position in the same coordinates as the goal.
    position: vec2f,
    /// Change in position per second.
    velocity: vec2f,
}

/// Returns the position and velocity after `dt` seconds with a constant `goal`.
/// Solves $`x'' + 2\zeta\omega x' + \omega^2(x - \mathrm{goal}) = 0`$
/// from the supplied initial `position` and `velocity`.
///
/// Vector components evolve independently with the same frequency and damping.
///
/// `omega` is the positive undamped angular frequency in radians per second.
/// The nonnegative `damping_ratio` ($`\zeta`$) gives undamped motion at 0,
/// underdamping between 0 and 1, critical damping at 1 and overdamping above 1.
/// `dt` must be nonnegative. Zero returns the initial state.
///
/// For positive steps, `omega * dt` must lie between 2^-60 and 2^16 inclusive.
/// Near critical damping, expect `f32` rounding and the error of `exp`.
/// Cancellation near zero crossings can cost relative accuracy. Decays
/// below the normal range can vanish before scaling.
///
/// For oscillatory phase $`\omega\,dt\sqrt{1-\zeta^2}`$ above 0.5 radians,
/// WGSL bounds the absolute error of `sin` and `cos` by 2^-11 through π
/// and gives no bound beyond π. Phase error grows with elapsed time.
///
/// On Metal, fast math can reduce the accuracy of small overdamped
/// increments. See [`nibe_gpu::math::float::stable::expm1`].
/// @family damped_spring
/// @variant type=vec2f
@must_use
public fn damped_spring_vec2f(
    position: vec2f,
    velocity: vec2f,
    goal: vec2f,
    omega: f32,
    damping_ratio: f32,
    dt: f32,
) -> SpringState_vec2f {
    if dt == 0.0 {
        return SpringState_vec2f(position, velocity);
    }
    let w = spring_weights(omega * dt, damping_ratio);
    let delta = goal - position;
    // Anchor at the nearer endpoint in weight space to retain small changes.
    let base = select(goal - w.p * delta, position + w.goal_weight * delta, w.p > 0.5);
    return SpringState_vec2f(
            base + w.s * (velocity / omega),
            w.v * velocity + w.s * (omega * delta),
        );
}

/// Position and velocity at the same instant.
/// @family SpringState
/// @variant type=vec3f
public struct SpringState_vec3f {
    /// Position in the same coordinates as the goal.
    position: vec3f,
    /// Change in position per second.
    velocity: vec3f,
}

/// Returns the position and velocity after `dt` seconds with a constant `goal`.
/// Solves $`x'' + 2\zeta\omega x' + \omega^2(x - \mathrm{goal}) = 0`$
/// from the supplied initial `position` and `velocity`.
///
/// Vector components evolve independently with the same frequency and damping.
///
/// `omega` is the positive undamped angular frequency in radians per second.
/// The nonnegative `damping_ratio` ($`\zeta`$) gives undamped motion at 0,
/// underdamping between 0 and 1, critical damping at 1 and overdamping above 1.
/// `dt` must be nonnegative. Zero returns the initial state.
///
/// For positive steps, `omega * dt` must lie between 2^-60 and 2^16 inclusive.
/// Near critical damping, expect `f32` rounding and the error of `exp`.
/// Cancellation near zero crossings can cost relative accuracy. Decays
/// below the normal range can vanish before scaling.
///
/// For oscillatory phase $`\omega\,dt\sqrt{1-\zeta^2}`$ above 0.5 radians,
/// WGSL bounds the absolute error of `sin` and `cos` by 2^-11 through π
/// and gives no bound beyond π. Phase error grows with elapsed time.
///
/// On Metal, fast math can reduce the accuracy of small overdamped
/// increments. See [`nibe_gpu::math::float::stable::expm1`].
/// @family damped_spring
/// @variant type=vec3f
@must_use
public fn damped_spring_vec3f(
    position: vec3f,
    velocity: vec3f,
    goal: vec3f,
    omega: f32,
    damping_ratio: f32,
    dt: f32,
) -> SpringState_vec3f {
    if dt == 0.0 {
        return SpringState_vec3f(position, velocity);
    }
    let w = spring_weights(omega * dt, damping_ratio);
    let delta = goal - position;
    // Anchor at the nearer endpoint in weight space to retain small changes.
    let base = select(goal - w.p * delta, position + w.goal_weight * delta, w.p > 0.5);
    return SpringState_vec3f(
            base + w.s * (velocity / omega),
            w.v * velocity + w.s * (omega * delta),
        );
}

/// Position and velocity at the same instant.
/// @family SpringState
/// @variant type=vec4f
public struct SpringState_vec4f {
    /// Position in the same coordinates as the goal.
    position: vec4f,
    /// Change in position per second.
    velocity: vec4f,
}

/// Returns the position and velocity after `dt` seconds with a constant `goal`.
/// Solves $`x'' + 2\zeta\omega x' + \omega^2(x - \mathrm{goal}) = 0`$
/// from the supplied initial `position` and `velocity`.
///
/// Vector components evolve independently with the same frequency and damping.
///
/// `omega` is the positive undamped angular frequency in radians per second.
/// The nonnegative `damping_ratio` ($`\zeta`$) gives undamped motion at 0,
/// underdamping between 0 and 1, critical damping at 1 and overdamping above 1.
/// `dt` must be nonnegative. Zero returns the initial state.
///
/// For positive steps, `omega * dt` must lie between 2^-60 and 2^16 inclusive.
/// Near critical damping, expect `f32` rounding and the error of `exp`.
/// Cancellation near zero crossings can cost relative accuracy. Decays
/// below the normal range can vanish before scaling.
///
/// For oscillatory phase $`\omega\,dt\sqrt{1-\zeta^2}`$ above 0.5 radians,
/// WGSL bounds the absolute error of `sin` and `cos` by 2^-11 through π
/// and gives no bound beyond π. Phase error grows with elapsed time.
///
/// On Metal, fast math can reduce the accuracy of small overdamped
/// increments. See [`nibe_gpu::math::float::stable::expm1`].
/// @family damped_spring
/// @variant type=vec4f
@must_use
public fn damped_spring_vec4f(
    position: vec4f,
    velocity: vec4f,
    goal: vec4f,
    omega: f32,
    damping_ratio: f32,
    dt: f32,
) -> SpringState_vec4f {
    if dt == 0.0 {
        return SpringState_vec4f(position, velocity);
    }
    let w = spring_weights(omega * dt, damping_ratio);
    let delta = goal - position;
    // Anchor at the nearer endpoint in weight space to retain small changes.
    let base = select(goal - w.p * delta, position + w.goal_weight * delta, w.p > 0.5);
    return SpringState_vec4f(
            base + w.s * (velocity / omega),
            w.v * velocity + w.s * (omega * delta),
        );
}
