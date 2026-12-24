// Generated from src/shaders/numerics/time_integration.wesl.j2. Do not edit.
//! Single steps that move a state forward in time from its rate of change.
//!
//! Use this module to simulate motion, such as particles, orbits or debris.
//! You keep the state and compute the accelerations. Each function
//! advances the state by one time step `dt`.
//!
//! ### Choose a method
//!
//! - Semi-implicit Euler, [`semi_implicit_euler`]: one acceleration per step and
//!   nothing extra to store. Start here for games and effects.
//! - Velocity Verlet, [`velocity_verlet_position`] and
//!   [`velocity_verlet_velocity`]: much more accurate for the same number of
//!   accelerations, if you store the last one. Use it for orbits, springs and
//!   anything that must keep its energy for a long time.
//! - Position Verlet, [`position_verlet`]: stores the previous position in place of a
//!   velocity. Use it for ropes and cloth, where constraints move the points
//!   directly.
//! - Fourth-order Runge–Kutta, [`rk4_motion_advance`] and [`rk4_advance`]: four
//!   accelerations per step. Use it for short, accurate paths and for following a
//!   velocity field.
//!
//! To choose between Runge–Kutta and velocity Verlet, count the accelerations you
//! can afford per oscillation. For the same number, Runge–Kutta is the more
//! accurate over a few oscillations if you can afford about 50 or more. With fewer,
//! Verlet is. Over many oscillations, Runge–Kutta steadily loses energy, so orbits
//! shrink and springs come to rest. Velocity Verlet with a constant step doesn't.
//!
//! For a damped spring with a fixed goal, `nibe_gpu::animation::spring` gives the
//! exact motion for any step. To turn a body by its angular velocity, use
//! [`quat_apply_rotation_vector`](nibe_gpu::transforms::quaternion::quat_apply_rotation_vector).
//!
//! ### Accuracy
//!
//! The order says how fast the error at a fixed time shrinks with the step.
//! Halving `dt` divides the error by about 2 for semi-implicit Euler (first order), 4
//! for both Verlet methods (second order) and 16 for Runge–Kutta (fourth order).
//! This holds while the acceleration varies smoothly.
//!
//! Very small steps don't help. Each step rounds the position to `f32`, so a
//! change much smaller than 2^-24 of the position is lost. Keep positions
//! near the origin when steps are small.
//!
//! ### Stability
//!
//! Above a certain step, an oscillation grows without limit. For a spring with
//! angular frequency $`\omega`$ in radians per second
//! ($`x'' = -\omega^2 x`$) and the same `dt` for every step, the motion stays
//! bounded when:
//!
//! - Semi-implicit Euler and both Verlet methods: $`\omega\,dt < 2`$.
//! - Runge–Kutta: $`\omega\,dt < 2\sqrt{2}`$, about 2.83. It needs four
//!   accelerations per step, so for the same work it allows a smaller step.
//!
//! In a system of many springs, the stiffest one sets the limit. Stay well
//! below it: ten or more steps per oscillation ($`\omega\,dt`$ below about 0.6)
//! keep the motion recognizable.
//!
//! Use a constant step where you can, for example by running a whole number of
//! equal steps per frame. When `dt` changes from step to step, semi-implicit Euler
//! and Verlet can gain energy even if every step is below the limit. The growth is
//! fastest for steps near the limit, and semi-implicit Euler is the more sensitive.
//! For example, with $`\omega\,dt`$ varying at random between 0.03 and 0.15 for
//! 20,000 steps, Verlet gained up to 4% energy, but semi-implicit Euler nearly
//! tripled it.
//!
//! Positions, velocities, accelerations and steps must be such that `dt * v` and
//! `dt * dt * a` stay finite.
//!
//! ```wesl
//! import nibe_gpu::numerics::time_integration::{velocity_verlet_position_vec3f, velocity_verlet_velocity_vec3f};
//!
//! struct Particle {
//!     position: vec3f,
//!     velocity: vec3f,
//!     acceleration: vec3f,
//! }
//!
//! // The pull of a unit mass at the origin.
//! fn gravity(position: vec3f) -> vec3f {
//!     return -position / pow(length(position), 3.0);
//! }
//!
//! // `acceleration` must hold `gravity(position)` before the first step.
//! fn advance(p: Particle, dt: f32) -> Particle {
//!     let position = velocity_verlet_position_vec3f(p.position, p.velocity, p.acceleration, dt);
//!     let acceleration = gravity(position);
//!     let velocity = velocity_verlet_velocity_vec3f(p.velocity, p.acceleration, acceleration, dt);
//!     return Particle(position, velocity, acceleration);
//! }
//! ```

/// A position and a velocity at the same time.
/// @family Motion
/// @variant type=f32
public struct Motion_f32 {
    /// Where the body is.
    position: f32,

    /// Change in position per unit of time.
    velocity: f32,
}

/// Returns the position and velocity after one semi-implicit Euler step of
/// length `dt`.
///
/// `acceleration` is the acceleration at the start of the step. The velocity
/// changes first, and the new velocity then moves the position. This order keeps
/// an oscillation from gaining energy, which moving the position by the old
/// velocity would not.
///
/// It is first-order accurate. The velocity is exact for a constant
/// acceleration, but the position is ahead by `0.5 * dt * dt * acceleration` per
/// step.
///
/// For $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`(2+ \omega\,dt) / (2 - \omega\,dt)`$ of its starting value, up to rounding.
/// With drag as well, $`x'' = -\omega^2 x - c x'`$, it is stable when
/// $`\omega^2 dt^2 + 2 c\,dt < 4`$.
///
/// @family semi_implicit_euler
/// @variant type=f32
@must_use
public fn semi_implicit_euler_f32(
    position: f32,
    velocity: f32,
    acceleration: f32,
    dt: f32,
) -> Motion_f32 {
    let new_velocity = velocity + dt * acceleration;
    return Motion_f32(position + dt * new_velocity, new_velocity);
}

/// Returns the position after one velocity Verlet step of length `dt`. This is
/// the first half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step. Next,
/// compute the acceleration at the returned position, and pass both
/// accelerations to [`velocity_verlet_velocity`] with the same `dt`. Keep the new
/// acceleration for the next step, so that each step computes only one.
///
/// It is second-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`1/ (1 - \omega^2 dt^2 / 4)`$ of its starting value, up to rounding. If `dt`
/// changes from step to step, the energy can grow even below the limit.
///
/// When the acceleration does not depend on velocity, a step with `-dt` undoes a
/// step with `dt`, up to rounding.
///
/// If the acceleration depends on velocity, such as drag, compute the new one
/// with the estimate `velocity + dt * acceleration`. The method stays
/// second-order accurate, but the energy bound above no longer applies. For drag
/// alone, $`x'' = -c x'`$, it is stable when $`c\,dt < 2`$.
///
/// For stronger drag, leave the drag out of both accelerations and shrink the
/// velocity before and after the step instead. This is also second-order accurate,
/// and stable for any drag while $`\omega\,dt < 2`$. When $`c\,dt`$ is well above 1
/// it is stable but not accurate: a body pulled through thick drag creeps along
/// too fast.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, velocity_verlet_position_vec3f, velocity_verlet_velocity_vec3f};
///
/// // A spring to the origin, without its drag.
/// fn pull(position: vec3f) -> vec3f {
///     return -position;
/// }
///
/// fn advance_with_drag(m: Motion_vec3f, drag: f32, dt: f32) -> Motion_vec3f {
///     let keep = exp(-0.5 * drag * dt);
///     let velocity = keep * m.velocity;
///     let position = velocity_verlet_position_vec3f(m.position, velocity, pull(m.position), dt);
///     let new_velocity = velocity_verlet_velocity_vec3f(velocity, pull(m.position), pull(position), dt);
///     return Motion_vec3f(position, keep * new_velocity);
/// }
/// ```
///
/// @family velocity_verlet_position
/// @variant type=f32
@must_use
public fn velocity_verlet_position_f32(
    position: f32,
    velocity: f32,
    acceleration: f32,
    dt: f32,
) -> f32 {
    return position + dt * (velocity + 0.5 * dt * acceleration);
}

/// Returns the velocity after one velocity Verlet step of length `dt`. This is
/// the second half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step, and
/// `new_acceleration` is the acceleration at the position that
/// [`velocity_verlet_position`] returned.
///
/// @family velocity_verlet_velocity
/// @variant type=f32
@must_use
public fn velocity_verlet_velocity_f32(
    velocity: f32,
    acceleration: f32,
    new_acceleration: f32,
    dt: f32,
) -> f32 {
    return velocity + 0.5 * dt * (acceleration + new_acceleration);
}

/// Returns the position after one position Verlet step of length `dt`, from the
/// last two positions.
///
/// `previous_position` is the position `previous_dt` before `position`, and
/// `acceleration` is the acceleration at `position`. Pass the real length of the
/// previous step: treating uneven steps as equal changes the speed.
///
/// The velocity is implied by the two positions, so moving `position` to satisfy
/// a constraint also changes the velocity. To start from a known velocity, use
/// `position - dt * velocity + 0.5 * dt * dt * acceleration` as
/// `previous_position` and `dt` as `previous_dt`.
///
/// It is second-order accurate, and exact for a constant acceleration. With equal
/// steps, it gives the same positions as velocity Verlet, up to rounding, and has
/// the same stability limit: $`\omega\,dt < 2`$ for $`x'' = -\omega^2 x`$.
///
/// The step is found from the difference between two positions. It loses
/// accuracy when a body moves slowly far from the origin, where velocity
/// Verlet keeps the velocity itself.
///
/// Requires a nonzero `previous_dt` of the same sign as `dt`.
///
/// @family position_verlet
/// @variant type=f32
@must_use
public fn position_verlet_f32(
    previous_position: f32,
    position: f32,
    acceleration: f32,
    previous_dt: f32,
    dt: f32,
) -> f32 {
    let previous_velocity = (position - previous_position) / previous_dt;
    return position + dt * (previous_velocity + 0.5 * (previous_dt + dt) * acceleration);
}

/// A fourth-order Runge–Kutta step in progress, for a state whose rate of change
/// you can compute.
///
/// Create it with [`rk4_start`] and pass it to [`rk4_advance`] four times. Read
/// `value` and `elapsed`, and leave the other fields alone.
/// @family Rk4Step
/// @variant type=f32
public struct Rk4Step_f32 {
    /// The state at which to compute the next rate of change. After four advances,
    /// the state at the end of the step.
    value: f32,

    /// Time since the start of the step at which to compute the next rate of change.
    elapsed: f32,

    /// The state at the start of the step.
    start_value: f32,

    /// Length of the step.
    dt: f32,

    /// Weighted sum of the rates so far.
    rate_sum: f32,

    /// Number of advances so far.
    stage: u32,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from the state `value`.
///
/// Call [`rk4_advance`] four times to complete it.
///
/// @family rk4_start
/// @variant type=f32
@must_use public fn rk4_start_f32(value: f32, dt: f32) -> Rk4Step_f32 {
    return Rk4Step_f32(value, 0.0, value, dt, 0.0, 0u);
}

/// Returns `step` moved on by one of its four parts, given the rate of change
/// `rate` at `step.value`.
///
/// Call it exactly four times after [`rk4_start`]. Before each call, compute the
/// rate at `step.value`, and at the time `step.elapsed` after the start if it depends
/// on time. After the fourth call, `step.value` is the new state.
///
/// Use it for a first-order equation, such as a particle carried by a velocity
/// field, where the state is the position and the rate is the velocity. For motion
/// from an acceleration, use [`rk4_motion_advance`].
///
/// It is fourth-order accurate. For exponential decay at the rate `k`
/// ($`y' = -k y`$), it is stable when `k * dt` is below about 2.78.
///
/// When less accuracy is enough, the midpoint method needs only two rates per
/// step and is second-order accurate. For a velocity field `u` that does not
/// change with time, write it directly:
/// `p + dt * u(p + 0.5 * dt * u(p))`. Don't use it for oscillations, which slowly
/// gain energy at any step.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{rk4_advance_vec2f, rk4_start_vec2f};
///
/// // A whirlpool whose speed changes with time.
/// fn flow(position: vec2f, time: f32) -> vec2f {
///     return (1.0 + time) * vec2f(-position.y, position.x);
/// }
///
/// fn carry(position: vec2f, time: f32, dt: f32) -> vec2f {
///     var step = rk4_start_vec2f(position, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_advance_vec2f(step, flow(step.value, time + step.elapsed));
///     }
///     return step.value;
/// }
/// ```
///
/// @family rk4_advance
/// @variant type=f32
@must_use public fn rk4_advance_f32(step: Rk4Step_f32, rate: f32) -> Rk4Step_f32 {
    // The first and last rates have weight 1/6 and the middle two 1/3.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let rate_sum = step.rate_sum + weight * rate;

    // The next two rates are taken halfway through the step, and the last at its
    // end. The result uses the weighted mean of all four.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let slope = select(rate, rate_sum / 6.0, is_last);
    return Rk4Step_f32(
            step.start_value + ahead * slope,
            ahead,
            step.start_value,
            step.dt,
            rate_sum,
            step.stage + 1u,
        );
}

/// A fourth-order Runge–Kutta step in progress, for motion from an acceleration.
///
/// Create it with [`rk4_motion_start`] and pass it to [`rk4_motion_advance`] four
/// times. Read `position`, `velocity` and `elapsed`, and leave the other fields
/// alone.
/// @family Rk4Motion
/// @variant type=f32
public struct Rk4Motion_f32 {
    /// The position at which to compute the next acceleration. After four advances,
    /// the position at the end of the step.
    position: f32,

    /// Time since the start of the step at which to compute the next acceleration.
    elapsed: f32,

    /// The velocity at which to compute the next acceleration. After four advances,
    /// the velocity at the end of the step.
    velocity: f32,

    /// Length of the step.
    dt: f32,

    /// The position at the start of the step.
    start_position: f32,

    /// Number of advances so far.
    stage: u32,

    /// The velocity at the start of the step.
    start_velocity: f32,

    /// Weighted sum of the velocities so far.
    velocity_sum: f32,

    /// Weighted sum of the accelerations so far.
    acceleration_sum: f32,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from `position` and
/// `velocity`.
///
/// Call [`rk4_motion_advance`] four times to complete it.
///
/// @family rk4_motion_start
/// @variant type=f32
@must_use public fn rk4_motion_start_f32(position: f32, velocity: f32, dt: f32) -> Rk4Motion_f32 {
    return Rk4Motion_f32(position, 0.0, velocity, dt, position, 0u, velocity, 0.0, 0.0);
}

/// Returns `step` moved on by one of its four parts, given the `acceleration` at
/// `step.position` and `step.velocity`.
///
/// Call it exactly four times after [`rk4_motion_start`]. Before each call, compute
/// the acceleration at `step.position` and `step.velocity`, and at the time
/// `step.elapsed` after the start if it depends on time. After the fourth call,
/// `step.position` and `step.velocity` are the new state. Accelerations that depend
/// on velocity, such as drag, need no special care.
///
/// It is fourth-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ it is stable when $`\omega\,dt < 2\sqrt{2}`$. Each step
/// then loses about $`(\omega\,dt)^6 / 72`$ of the energy when $`\omega\,dt`$ is
/// small. Over many oscillations, [`velocity_verlet_position`] with a constant step
/// keeps the energy better.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, rk4_motion_advance_vec3f, rk4_motion_start_vec3f};
///
/// // Gravity along -y, with drag against a wind that gusts over time.
/// fn acceleration(velocity: vec3f, time: f32) -> vec3f {
///     let wind = vec3f(sin(time), 0.0, 0.0);
///     return vec3f(0.0, -9.81, 0.0) - 0.5 * (velocity - wind);
/// }
///
/// fn fly(position: vec3f, velocity: vec3f, time: f32, dt: f32) -> Motion_vec3f {
///     var step = rk4_motion_start_vec3f(position, velocity, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_motion_advance_vec3f(step, acceleration(step.velocity, time + step.elapsed));
///     }
///     return Motion_vec3f(step.position, step.velocity);
/// }
/// ```
///
/// @family rk4_motion_advance
/// @variant type=f32
@must_use
public fn rk4_motion_advance_f32(step: Rk4Motion_f32, acceleration: f32) -> Rk4Motion_f32 {
    // The same weights as `rk4_advance`, for the position with rate
    // `step.velocity` and the velocity with rate `acceleration`.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let velocity_sum = step.velocity_sum + weight * step.velocity;
    let acceleration_sum = step.acceleration_sum + weight * acceleration;

    // Move from the start of the step to where the next acceleration is needed, or
    // to the end of the step with the weighted means.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let position_slope = select(step.velocity, velocity_sum / 6.0, is_last);
    let velocity_slope = select(acceleration, acceleration_sum / 6.0, is_last);
    return Rk4Motion_f32(
            step.start_position + ahead * position_slope,
            ahead,
            step.start_velocity + ahead * velocity_slope,
            step.dt,
            step.start_position,
            step.stage + 1u,
            step.start_velocity,
            velocity_sum,
            acceleration_sum,
        );
}

/// A position and a velocity at the same time.
/// @family Motion
/// @variant type=vec2f
public struct Motion_vec2f {
    /// Where the body is.
    position: vec2f,

    /// Change in position per unit of time.
    velocity: vec2f,
}

/// Returns the position and velocity after one semi-implicit Euler step of
/// length `dt`.
///
/// `acceleration` is the acceleration at the start of the step. The velocity
/// changes first, and the new velocity then moves the position. This order keeps
/// an oscillation from gaining energy, which moving the position by the old
/// velocity would not.
///
/// It is first-order accurate. The velocity is exact for a constant
/// acceleration, but the position is ahead by `0.5 * dt * dt * acceleration` per
/// step.
///
/// For $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`(2+ \omega\,dt) / (2 - \omega\,dt)`$ of its starting value, up to rounding.
/// With drag as well, $`x'' = -\omega^2 x - c x'`$, it is stable when
/// $`\omega^2 dt^2 + 2 c\,dt < 4`$.
///
/// @family semi_implicit_euler
/// @variant type=vec2f
@must_use
public fn semi_implicit_euler_vec2f(
    position: vec2f,
    velocity: vec2f,
    acceleration: vec2f,
    dt: f32,
) -> Motion_vec2f {
    let new_velocity = velocity + dt * acceleration;
    return Motion_vec2f(position + dt * new_velocity, new_velocity);
}

/// Returns the position after one velocity Verlet step of length `dt`. This is
/// the first half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step. Next,
/// compute the acceleration at the returned position, and pass both
/// accelerations to [`velocity_verlet_velocity`] with the same `dt`. Keep the new
/// acceleration for the next step, so that each step computes only one.
///
/// It is second-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`1/ (1 - \omega^2 dt^2 / 4)`$ of its starting value, up to rounding. If `dt`
/// changes from step to step, the energy can grow even below the limit.
///
/// When the acceleration does not depend on velocity, a step with `-dt` undoes a
/// step with `dt`, up to rounding.
///
/// If the acceleration depends on velocity, such as drag, compute the new one
/// with the estimate `velocity + dt * acceleration`. The method stays
/// second-order accurate, but the energy bound above no longer applies. For drag
/// alone, $`x'' = -c x'`$, it is stable when $`c\,dt < 2`$.
///
/// For stronger drag, leave the drag out of both accelerations and shrink the
/// velocity before and after the step instead. This is also second-order accurate,
/// and stable for any drag while $`\omega\,dt < 2`$. When $`c\,dt`$ is well above 1
/// it is stable but not accurate: a body pulled through thick drag creeps along
/// too fast.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, velocity_verlet_position_vec3f, velocity_verlet_velocity_vec3f};
///
/// // A spring to the origin, without its drag.
/// fn pull(position: vec3f) -> vec3f {
///     return -position;
/// }
///
/// fn advance_with_drag(m: Motion_vec3f, drag: f32, dt: f32) -> Motion_vec3f {
///     let keep = exp(-0.5 * drag * dt);
///     let velocity = keep * m.velocity;
///     let position = velocity_verlet_position_vec3f(m.position, velocity, pull(m.position), dt);
///     let new_velocity = velocity_verlet_velocity_vec3f(velocity, pull(m.position), pull(position), dt);
///     return Motion_vec3f(position, keep * new_velocity);
/// }
/// ```
///
/// @family velocity_verlet_position
/// @variant type=vec2f
@must_use
public fn velocity_verlet_position_vec2f(
    position: vec2f,
    velocity: vec2f,
    acceleration: vec2f,
    dt: f32,
) -> vec2f {
    return position + dt * (velocity + 0.5 * dt * acceleration);
}

/// Returns the velocity after one velocity Verlet step of length `dt`. This is
/// the second half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step, and
/// `new_acceleration` is the acceleration at the position that
/// [`velocity_verlet_position`] returned.
///
/// @family velocity_verlet_velocity
/// @variant type=vec2f
@must_use
public fn velocity_verlet_velocity_vec2f(
    velocity: vec2f,
    acceleration: vec2f,
    new_acceleration: vec2f,
    dt: f32,
) -> vec2f {
    return velocity + 0.5 * dt * (acceleration + new_acceleration);
}

/// Returns the position after one position Verlet step of length `dt`, from the
/// last two positions.
///
/// `previous_position` is the position `previous_dt` before `position`, and
/// `acceleration` is the acceleration at `position`. Pass the real length of the
/// previous step: treating uneven steps as equal changes the speed.
///
/// The velocity is implied by the two positions, so moving `position` to satisfy
/// a constraint also changes the velocity. To start from a known velocity, use
/// `position - dt * velocity + 0.5 * dt * dt * acceleration` as
/// `previous_position` and `dt` as `previous_dt`.
///
/// It is second-order accurate, and exact for a constant acceleration. With equal
/// steps, it gives the same positions as velocity Verlet, up to rounding, and has
/// the same stability limit: $`\omega\,dt < 2`$ for $`x'' = -\omega^2 x`$.
///
/// The step is found from the difference between two positions. It loses
/// accuracy when a body moves slowly far from the origin, where velocity
/// Verlet keeps the velocity itself.
///
/// Requires a nonzero `previous_dt` of the same sign as `dt`.
///
/// @family position_verlet
/// @variant type=vec2f
@must_use
public fn position_verlet_vec2f(
    previous_position: vec2f,
    position: vec2f,
    acceleration: vec2f,
    previous_dt: f32,
    dt: f32,
) -> vec2f {
    let previous_velocity = (position - previous_position) / previous_dt;
    return position + dt * (previous_velocity + 0.5 * (previous_dt + dt) * acceleration);
}

/// A fourth-order Runge–Kutta step in progress, for a state whose rate of change
/// you can compute.
///
/// Create it with [`rk4_start`] and pass it to [`rk4_advance`] four times. Read
/// `value` and `elapsed`, and leave the other fields alone.
/// @family Rk4Step
/// @variant type=vec2f
public struct Rk4Step_vec2f {
    /// The state at which to compute the next rate of change. After four advances,
    /// the state at the end of the step.
    value: vec2f,

    /// Time since the start of the step at which to compute the next rate of change.
    elapsed: f32,

    /// The state at the start of the step.
    start_value: vec2f,

    /// Length of the step.
    dt: f32,

    /// Weighted sum of the rates so far.
    rate_sum: vec2f,

    /// Number of advances so far.
    stage: u32,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from the state `value`.
///
/// Call [`rk4_advance`] four times to complete it.
///
/// @family rk4_start
/// @variant type=vec2f
@must_use public fn rk4_start_vec2f(value: vec2f, dt: f32) -> Rk4Step_vec2f {
    return Rk4Step_vec2f(value, 0.0, value, dt, vec2f(0.0), 0u);
}

/// Returns `step` moved on by one of its four parts, given the rate of change
/// `rate` at `step.value`.
///
/// Call it exactly four times after [`rk4_start`]. Before each call, compute the
/// rate at `step.value`, and at the time `step.elapsed` after the start if it depends
/// on time. After the fourth call, `step.value` is the new state.
///
/// Use it for a first-order equation, such as a particle carried by a velocity
/// field, where the state is the position and the rate is the velocity. For motion
/// from an acceleration, use [`rk4_motion_advance`].
///
/// It is fourth-order accurate. For exponential decay at the rate `k`
/// ($`y' = -k y`$), it is stable when `k * dt` is below about 2.78.
///
/// When less accuracy is enough, the midpoint method needs only two rates per
/// step and is second-order accurate. For a velocity field `u` that does not
/// change with time, write it directly:
/// `p + dt * u(p + 0.5 * dt * u(p))`. Don't use it for oscillations, which slowly
/// gain energy at any step.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{rk4_advance_vec2f, rk4_start_vec2f};
///
/// // A whirlpool whose speed changes with time.
/// fn flow(position: vec2f, time: f32) -> vec2f {
///     return (1.0 + time) * vec2f(-position.y, position.x);
/// }
///
/// fn carry(position: vec2f, time: f32, dt: f32) -> vec2f {
///     var step = rk4_start_vec2f(position, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_advance_vec2f(step, flow(step.value, time + step.elapsed));
///     }
///     return step.value;
/// }
/// ```
///
/// @family rk4_advance
/// @variant type=vec2f
@must_use public fn rk4_advance_vec2f(step: Rk4Step_vec2f, rate: vec2f) -> Rk4Step_vec2f {
    // The first and last rates have weight 1/6 and the middle two 1/3.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let rate_sum = step.rate_sum + weight * rate;

    // The next two rates are taken halfway through the step, and the last at its
    // end. The result uses the weighted mean of all four.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let slope = select(rate, rate_sum / 6.0, is_last);
    return Rk4Step_vec2f(
            step.start_value + ahead * slope,
            ahead,
            step.start_value,
            step.dt,
            rate_sum,
            step.stage + 1u,
        );
}

/// A fourth-order Runge–Kutta step in progress, for motion from an acceleration.
///
/// Create it with [`rk4_motion_start`] and pass it to [`rk4_motion_advance`] four
/// times. Read `position`, `velocity` and `elapsed`, and leave the other fields
/// alone.
/// @family Rk4Motion
/// @variant type=vec2f
public struct Rk4Motion_vec2f {
    /// The position at which to compute the next acceleration. After four advances,
    /// the position at the end of the step.
    position: vec2f,

    /// Time since the start of the step at which to compute the next acceleration.
    elapsed: f32,

    /// The velocity at which to compute the next acceleration. After four advances,
    /// the velocity at the end of the step.
    velocity: vec2f,

    /// Length of the step.
    dt: f32,

    /// The position at the start of the step.
    start_position: vec2f,

    /// Number of advances so far.
    stage: u32,

    /// The velocity at the start of the step.
    start_velocity: vec2f,

    /// Weighted sum of the velocities so far.
    velocity_sum: vec2f,

    /// Weighted sum of the accelerations so far.
    acceleration_sum: vec2f,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from `position` and
/// `velocity`.
///
/// Call [`rk4_motion_advance`] four times to complete it.
///
/// @family rk4_motion_start
/// @variant type=vec2f
@must_use
public fn rk4_motion_start_vec2f(position: vec2f, velocity: vec2f, dt: f32) -> Rk4Motion_vec2f {
    return Rk4Motion_vec2f(
            position,
            0.0,
            velocity,
            dt,
            position,
            0u,
            velocity,
            vec2f(0.0),
            vec2f(0.0),
        );
}

/// Returns `step` moved on by one of its four parts, given the `acceleration` at
/// `step.position` and `step.velocity`.
///
/// Call it exactly four times after [`rk4_motion_start`]. Before each call, compute
/// the acceleration at `step.position` and `step.velocity`, and at the time
/// `step.elapsed` after the start if it depends on time. After the fourth call,
/// `step.position` and `step.velocity` are the new state. Accelerations that depend
/// on velocity, such as drag, need no special care.
///
/// It is fourth-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ it is stable when $`\omega\,dt < 2\sqrt{2}`$. Each step
/// then loses about $`(\omega\,dt)^6 / 72`$ of the energy when $`\omega\,dt`$ is
/// small. Over many oscillations, [`velocity_verlet_position`] with a constant step
/// keeps the energy better.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, rk4_motion_advance_vec3f, rk4_motion_start_vec3f};
///
/// // Gravity along -y, with drag against a wind that gusts over time.
/// fn acceleration(velocity: vec3f, time: f32) -> vec3f {
///     let wind = vec3f(sin(time), 0.0, 0.0);
///     return vec3f(0.0, -9.81, 0.0) - 0.5 * (velocity - wind);
/// }
///
/// fn fly(position: vec3f, velocity: vec3f, time: f32, dt: f32) -> Motion_vec3f {
///     var step = rk4_motion_start_vec3f(position, velocity, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_motion_advance_vec3f(step, acceleration(step.velocity, time + step.elapsed));
///     }
///     return Motion_vec3f(step.position, step.velocity);
/// }
/// ```
///
/// @family rk4_motion_advance
/// @variant type=vec2f
@must_use
public fn rk4_motion_advance_vec2f(step: Rk4Motion_vec2f, acceleration: vec2f) -> Rk4Motion_vec2f {
    // The same weights as `rk4_advance`, for the position with rate
    // `step.velocity` and the velocity with rate `acceleration`.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let velocity_sum = step.velocity_sum + weight * step.velocity;
    let acceleration_sum = step.acceleration_sum + weight * acceleration;

    // Move from the start of the step to where the next acceleration is needed, or
    // to the end of the step with the weighted means.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let position_slope = select(step.velocity, velocity_sum / 6.0, is_last);
    let velocity_slope = select(acceleration, acceleration_sum / 6.0, is_last);
    return Rk4Motion_vec2f(
            step.start_position + ahead * position_slope,
            ahead,
            step.start_velocity + ahead * velocity_slope,
            step.dt,
            step.start_position,
            step.stage + 1u,
            step.start_velocity,
            velocity_sum,
            acceleration_sum,
        );
}

/// A position and a velocity at the same time.
/// @family Motion
/// @variant type=vec3f
public struct Motion_vec3f {
    /// Where the body is.
    position: vec3f,

    /// Change in position per unit of time.
    velocity: vec3f,
}

/// Returns the position and velocity after one semi-implicit Euler step of
/// length `dt`.
///
/// `acceleration` is the acceleration at the start of the step. The velocity
/// changes first, and the new velocity then moves the position. This order keeps
/// an oscillation from gaining energy, which moving the position by the old
/// velocity would not.
///
/// It is first-order accurate. The velocity is exact for a constant
/// acceleration, but the position is ahead by `0.5 * dt * dt * acceleration` per
/// step.
///
/// For $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`(2+ \omega\,dt) / (2 - \omega\,dt)`$ of its starting value, up to rounding.
/// With drag as well, $`x'' = -\omega^2 x - c x'`$, it is stable when
/// $`\omega^2 dt^2 + 2 c\,dt < 4`$.
///
/// @family semi_implicit_euler
/// @variant type=vec3f
@must_use
public fn semi_implicit_euler_vec3f(
    position: vec3f,
    velocity: vec3f,
    acceleration: vec3f,
    dt: f32,
) -> Motion_vec3f {
    let new_velocity = velocity + dt * acceleration;
    return Motion_vec3f(position + dt * new_velocity, new_velocity);
}

/// Returns the position after one velocity Verlet step of length `dt`. This is
/// the first half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step. Next,
/// compute the acceleration at the returned position, and pass both
/// accelerations to [`velocity_verlet_velocity`] with the same `dt`. Keep the new
/// acceleration for the next step, so that each step computes only one.
///
/// It is second-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`1/ (1 - \omega^2 dt^2 / 4)`$ of its starting value, up to rounding. If `dt`
/// changes from step to step, the energy can grow even below the limit.
///
/// When the acceleration does not depend on velocity, a step with `-dt` undoes a
/// step with `dt`, up to rounding.
///
/// If the acceleration depends on velocity, such as drag, compute the new one
/// with the estimate `velocity + dt * acceleration`. The method stays
/// second-order accurate, but the energy bound above no longer applies. For drag
/// alone, $`x'' = -c x'`$, it is stable when $`c\,dt < 2`$.
///
/// For stronger drag, leave the drag out of both accelerations and shrink the
/// velocity before and after the step instead. This is also second-order accurate,
/// and stable for any drag while $`\omega\,dt < 2`$. When $`c\,dt`$ is well above 1
/// it is stable but not accurate: a body pulled through thick drag creeps along
/// too fast.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, velocity_verlet_position_vec3f, velocity_verlet_velocity_vec3f};
///
/// // A spring to the origin, without its drag.
/// fn pull(position: vec3f) -> vec3f {
///     return -position;
/// }
///
/// fn advance_with_drag(m: Motion_vec3f, drag: f32, dt: f32) -> Motion_vec3f {
///     let keep = exp(-0.5 * drag * dt);
///     let velocity = keep * m.velocity;
///     let position = velocity_verlet_position_vec3f(m.position, velocity, pull(m.position), dt);
///     let new_velocity = velocity_verlet_velocity_vec3f(velocity, pull(m.position), pull(position), dt);
///     return Motion_vec3f(position, keep * new_velocity);
/// }
/// ```
///
/// @family velocity_verlet_position
/// @variant type=vec3f
@must_use
public fn velocity_verlet_position_vec3f(
    position: vec3f,
    velocity: vec3f,
    acceleration: vec3f,
    dt: f32,
) -> vec3f {
    return position + dt * (velocity + 0.5 * dt * acceleration);
}

/// Returns the velocity after one velocity Verlet step of length `dt`. This is
/// the second half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step, and
/// `new_acceleration` is the acceleration at the position that
/// [`velocity_verlet_position`] returned.
///
/// @family velocity_verlet_velocity
/// @variant type=vec3f
@must_use
public fn velocity_verlet_velocity_vec3f(
    velocity: vec3f,
    acceleration: vec3f,
    new_acceleration: vec3f,
    dt: f32,
) -> vec3f {
    return velocity + 0.5 * dt * (acceleration + new_acceleration);
}

/// Returns the position after one position Verlet step of length `dt`, from the
/// last two positions.
///
/// `previous_position` is the position `previous_dt` before `position`, and
/// `acceleration` is the acceleration at `position`. Pass the real length of the
/// previous step: treating uneven steps as equal changes the speed.
///
/// The velocity is implied by the two positions, so moving `position` to satisfy
/// a constraint also changes the velocity. To start from a known velocity, use
/// `position - dt * velocity + 0.5 * dt * dt * acceleration` as
/// `previous_position` and `dt` as `previous_dt`.
///
/// It is second-order accurate, and exact for a constant acceleration. With equal
/// steps, it gives the same positions as velocity Verlet, up to rounding, and has
/// the same stability limit: $`\omega\,dt < 2`$ for $`x'' = -\omega^2 x`$.
///
/// The step is found from the difference between two positions. It loses
/// accuracy when a body moves slowly far from the origin, where velocity
/// Verlet keeps the velocity itself.
///
/// Requires a nonzero `previous_dt` of the same sign as `dt`.
///
/// @family position_verlet
/// @variant type=vec3f
@must_use
public fn position_verlet_vec3f(
    previous_position: vec3f,
    position: vec3f,
    acceleration: vec3f,
    previous_dt: f32,
    dt: f32,
) -> vec3f {
    let previous_velocity = (position - previous_position) / previous_dt;
    return position + dt * (previous_velocity + 0.5 * (previous_dt + dt) * acceleration);
}

/// A fourth-order Runge–Kutta step in progress, for a state whose rate of change
/// you can compute.
///
/// Create it with [`rk4_start`] and pass it to [`rk4_advance`] four times. Read
/// `value` and `elapsed`, and leave the other fields alone.
/// @family Rk4Step
/// @variant type=vec3f
public struct Rk4Step_vec3f {
    /// The state at which to compute the next rate of change. After four advances,
    /// the state at the end of the step.
    value: vec3f,

    /// Time since the start of the step at which to compute the next rate of change.
    elapsed: f32,

    /// The state at the start of the step.
    start_value: vec3f,

    /// Length of the step.
    dt: f32,

    /// Weighted sum of the rates so far.
    rate_sum: vec3f,

    /// Number of advances so far.
    stage: u32,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from the state `value`.
///
/// Call [`rk4_advance`] four times to complete it.
///
/// @family rk4_start
/// @variant type=vec3f
@must_use public fn rk4_start_vec3f(value: vec3f, dt: f32) -> Rk4Step_vec3f {
    return Rk4Step_vec3f(value, 0.0, value, dt, vec3f(0.0), 0u);
}

/// Returns `step` moved on by one of its four parts, given the rate of change
/// `rate` at `step.value`.
///
/// Call it exactly four times after [`rk4_start`]. Before each call, compute the
/// rate at `step.value`, and at the time `step.elapsed` after the start if it depends
/// on time. After the fourth call, `step.value` is the new state.
///
/// Use it for a first-order equation, such as a particle carried by a velocity
/// field, where the state is the position and the rate is the velocity. For motion
/// from an acceleration, use [`rk4_motion_advance`].
///
/// It is fourth-order accurate. For exponential decay at the rate `k`
/// ($`y' = -k y`$), it is stable when `k * dt` is below about 2.78.
///
/// When less accuracy is enough, the midpoint method needs only two rates per
/// step and is second-order accurate. For a velocity field `u` that does not
/// change with time, write it directly:
/// `p + dt * u(p + 0.5 * dt * u(p))`. Don't use it for oscillations, which slowly
/// gain energy at any step.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{rk4_advance_vec2f, rk4_start_vec2f};
///
/// // A whirlpool whose speed changes with time.
/// fn flow(position: vec2f, time: f32) -> vec2f {
///     return (1.0 + time) * vec2f(-position.y, position.x);
/// }
///
/// fn carry(position: vec2f, time: f32, dt: f32) -> vec2f {
///     var step = rk4_start_vec2f(position, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_advance_vec2f(step, flow(step.value, time + step.elapsed));
///     }
///     return step.value;
/// }
/// ```
///
/// @family rk4_advance
/// @variant type=vec3f
@must_use public fn rk4_advance_vec3f(step: Rk4Step_vec3f, rate: vec3f) -> Rk4Step_vec3f {
    // The first and last rates have weight 1/6 and the middle two 1/3.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let rate_sum = step.rate_sum + weight * rate;

    // The next two rates are taken halfway through the step, and the last at its
    // end. The result uses the weighted mean of all four.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let slope = select(rate, rate_sum / 6.0, is_last);
    return Rk4Step_vec3f(
            step.start_value + ahead * slope,
            ahead,
            step.start_value,
            step.dt,
            rate_sum,
            step.stage + 1u,
        );
}

/// A fourth-order Runge–Kutta step in progress, for motion from an acceleration.
///
/// Create it with [`rk4_motion_start`] and pass it to [`rk4_motion_advance`] four
/// times. Read `position`, `velocity` and `elapsed`, and leave the other fields
/// alone.
/// @family Rk4Motion
/// @variant type=vec3f
public struct Rk4Motion_vec3f {
    /// The position at which to compute the next acceleration. After four advances,
    /// the position at the end of the step.
    position: vec3f,

    /// Time since the start of the step at which to compute the next acceleration.
    elapsed: f32,

    /// The velocity at which to compute the next acceleration. After four advances,
    /// the velocity at the end of the step.
    velocity: vec3f,

    /// Length of the step.
    dt: f32,

    /// The position at the start of the step.
    start_position: vec3f,

    /// Number of advances so far.
    stage: u32,

    /// The velocity at the start of the step.
    start_velocity: vec3f,

    /// Weighted sum of the velocities so far.
    velocity_sum: vec3f,

    /// Weighted sum of the accelerations so far.
    acceleration_sum: vec3f,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from `position` and
/// `velocity`.
///
/// Call [`rk4_motion_advance`] four times to complete it.
///
/// @family rk4_motion_start
/// @variant type=vec3f
@must_use
public fn rk4_motion_start_vec3f(position: vec3f, velocity: vec3f, dt: f32) -> Rk4Motion_vec3f {
    return Rk4Motion_vec3f(
            position,
            0.0,
            velocity,
            dt,
            position,
            0u,
            velocity,
            vec3f(0.0),
            vec3f(0.0),
        );
}

/// Returns `step` moved on by one of its four parts, given the `acceleration` at
/// `step.position` and `step.velocity`.
///
/// Call it exactly four times after [`rk4_motion_start`]. Before each call, compute
/// the acceleration at `step.position` and `step.velocity`, and at the time
/// `step.elapsed` after the start if it depends on time. After the fourth call,
/// `step.position` and `step.velocity` are the new state. Accelerations that depend
/// on velocity, such as drag, need no special care.
///
/// It is fourth-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ it is stable when $`\omega\,dt < 2\sqrt{2}`$. Each step
/// then loses about $`(\omega\,dt)^6 / 72`$ of the energy when $`\omega\,dt`$ is
/// small. Over many oscillations, [`velocity_verlet_position`] with a constant step
/// keeps the energy better.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, rk4_motion_advance_vec3f, rk4_motion_start_vec3f};
///
/// // Gravity along -y, with drag against a wind that gusts over time.
/// fn acceleration(velocity: vec3f, time: f32) -> vec3f {
///     let wind = vec3f(sin(time), 0.0, 0.0);
///     return vec3f(0.0, -9.81, 0.0) - 0.5 * (velocity - wind);
/// }
///
/// fn fly(position: vec3f, velocity: vec3f, time: f32, dt: f32) -> Motion_vec3f {
///     var step = rk4_motion_start_vec3f(position, velocity, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_motion_advance_vec3f(step, acceleration(step.velocity, time + step.elapsed));
///     }
///     return Motion_vec3f(step.position, step.velocity);
/// }
/// ```
///
/// @family rk4_motion_advance
/// @variant type=vec3f
@must_use
public fn rk4_motion_advance_vec3f(step: Rk4Motion_vec3f, acceleration: vec3f) -> Rk4Motion_vec3f {
    // The same weights as `rk4_advance`, for the position with rate
    // `step.velocity` and the velocity with rate `acceleration`.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let velocity_sum = step.velocity_sum + weight * step.velocity;
    let acceleration_sum = step.acceleration_sum + weight * acceleration;

    // Move from the start of the step to where the next acceleration is needed, or
    // to the end of the step with the weighted means.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let position_slope = select(step.velocity, velocity_sum / 6.0, is_last);
    let velocity_slope = select(acceleration, acceleration_sum / 6.0, is_last);
    return Rk4Motion_vec3f(
            step.start_position + ahead * position_slope,
            ahead,
            step.start_velocity + ahead * velocity_slope,
            step.dt,
            step.start_position,
            step.stage + 1u,
            step.start_velocity,
            velocity_sum,
            acceleration_sum,
        );
}

/// A position and a velocity at the same time.
/// @family Motion
/// @variant type=vec4f
public struct Motion_vec4f {
    /// Where the body is.
    position: vec4f,

    /// Change in position per unit of time.
    velocity: vec4f,
}

/// Returns the position and velocity after one semi-implicit Euler step of
/// length `dt`.
///
/// `acceleration` is the acceleration at the start of the step. The velocity
/// changes first, and the new velocity then moves the position. This order keeps
/// an oscillation from gaining energy, which moving the position by the old
/// velocity would not.
///
/// It is first-order accurate. The velocity is exact for a constant
/// acceleration, but the position is ahead by `0.5 * dt * dt * acceleration` per
/// step.
///
/// For $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`(2+ \omega\,dt) / (2 - \omega\,dt)`$ of its starting value, up to rounding.
/// With drag as well, $`x'' = -\omega^2 x - c x'`$, it is stable when
/// $`\omega^2 dt^2 + 2 c\,dt < 4`$.
///
/// @family semi_implicit_euler
/// @variant type=vec4f
@must_use
public fn semi_implicit_euler_vec4f(
    position: vec4f,
    velocity: vec4f,
    acceleration: vec4f,
    dt: f32,
) -> Motion_vec4f {
    let new_velocity = velocity + dt * acceleration;
    return Motion_vec4f(position + dt * new_velocity, new_velocity);
}

/// Returns the position after one velocity Verlet step of length `dt`. This is
/// the first half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step. Next,
/// compute the acceleration at the returned position, and pass both
/// accelerations to [`velocity_verlet_velocity`] with the same `dt`. Keep the new
/// acceleration for the next step, so that each step computes only one.
///
/// It is second-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ and a constant `dt`, it is stable when
/// $`\omega\,dt < 2`$. The energy then swings but does not drift: it stays
/// within a factor of
/// $`1/ (1 - \omega^2 dt^2 / 4)`$ of its starting value, up to rounding. If `dt`
/// changes from step to step, the energy can grow even below the limit.
///
/// When the acceleration does not depend on velocity, a step with `-dt` undoes a
/// step with `dt`, up to rounding.
///
/// If the acceleration depends on velocity, such as drag, compute the new one
/// with the estimate `velocity + dt * acceleration`. The method stays
/// second-order accurate, but the energy bound above no longer applies. For drag
/// alone, $`x'' = -c x'`$, it is stable when $`c\,dt < 2`$.
///
/// For stronger drag, leave the drag out of both accelerations and shrink the
/// velocity before and after the step instead. This is also second-order accurate,
/// and stable for any drag while $`\omega\,dt < 2`$. When $`c\,dt`$ is well above 1
/// it is stable but not accurate: a body pulled through thick drag creeps along
/// too fast.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, velocity_verlet_position_vec3f, velocity_verlet_velocity_vec3f};
///
/// // A spring to the origin, without its drag.
/// fn pull(position: vec3f) -> vec3f {
///     return -position;
/// }
///
/// fn advance_with_drag(m: Motion_vec3f, drag: f32, dt: f32) -> Motion_vec3f {
///     let keep = exp(-0.5 * drag * dt);
///     let velocity = keep * m.velocity;
///     let position = velocity_verlet_position_vec3f(m.position, velocity, pull(m.position), dt);
///     let new_velocity = velocity_verlet_velocity_vec3f(velocity, pull(m.position), pull(position), dt);
///     return Motion_vec3f(position, keep * new_velocity);
/// }
/// ```
///
/// @family velocity_verlet_position
/// @variant type=vec4f
@must_use
public fn velocity_verlet_position_vec4f(
    position: vec4f,
    velocity: vec4f,
    acceleration: vec4f,
    dt: f32,
) -> vec4f {
    return position + dt * (velocity + 0.5 * dt * acceleration);
}

/// Returns the velocity after one velocity Verlet step of length `dt`. This is
/// the second half of the step.
///
/// `velocity` and `acceleration` are those at the start of the step, and
/// `new_acceleration` is the acceleration at the position that
/// [`velocity_verlet_position`] returned.
///
/// @family velocity_verlet_velocity
/// @variant type=vec4f
@must_use
public fn velocity_verlet_velocity_vec4f(
    velocity: vec4f,
    acceleration: vec4f,
    new_acceleration: vec4f,
    dt: f32,
) -> vec4f {
    return velocity + 0.5 * dt * (acceleration + new_acceleration);
}

/// Returns the position after one position Verlet step of length `dt`, from the
/// last two positions.
///
/// `previous_position` is the position `previous_dt` before `position`, and
/// `acceleration` is the acceleration at `position`. Pass the real length of the
/// previous step: treating uneven steps as equal changes the speed.
///
/// The velocity is implied by the two positions, so moving `position` to satisfy
/// a constraint also changes the velocity. To start from a known velocity, use
/// `position - dt * velocity + 0.5 * dt * dt * acceleration` as
/// `previous_position` and `dt` as `previous_dt`.
///
/// It is second-order accurate, and exact for a constant acceleration. With equal
/// steps, it gives the same positions as velocity Verlet, up to rounding, and has
/// the same stability limit: $`\omega\,dt < 2`$ for $`x'' = -\omega^2 x`$.
///
/// The step is found from the difference between two positions. It loses
/// accuracy when a body moves slowly far from the origin, where velocity
/// Verlet keeps the velocity itself.
///
/// Requires a nonzero `previous_dt` of the same sign as `dt`.
///
/// @family position_verlet
/// @variant type=vec4f
@must_use
public fn position_verlet_vec4f(
    previous_position: vec4f,
    position: vec4f,
    acceleration: vec4f,
    previous_dt: f32,
    dt: f32,
) -> vec4f {
    let previous_velocity = (position - previous_position) / previous_dt;
    return position + dt * (previous_velocity + 0.5 * (previous_dt + dt) * acceleration);
}

/// A fourth-order Runge–Kutta step in progress, for a state whose rate of change
/// you can compute.
///
/// Create it with [`rk4_start`] and pass it to [`rk4_advance`] four times. Read
/// `value` and `elapsed`, and leave the other fields alone.
/// @family Rk4Step
/// @variant type=vec4f
public struct Rk4Step_vec4f {
    /// The state at which to compute the next rate of change. After four advances,
    /// the state at the end of the step.
    value: vec4f,

    /// Time since the start of the step at which to compute the next rate of change.
    elapsed: f32,

    /// The state at the start of the step.
    start_value: vec4f,

    /// Length of the step.
    dt: f32,

    /// Weighted sum of the rates so far.
    rate_sum: vec4f,

    /// Number of advances so far.
    stage: u32,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from the state `value`.
///
/// Call [`rk4_advance`] four times to complete it.
///
/// @family rk4_start
/// @variant type=vec4f
@must_use public fn rk4_start_vec4f(value: vec4f, dt: f32) -> Rk4Step_vec4f {
    return Rk4Step_vec4f(value, 0.0, value, dt, vec4f(0.0), 0u);
}

/// Returns `step` moved on by one of its four parts, given the rate of change
/// `rate` at `step.value`.
///
/// Call it exactly four times after [`rk4_start`]. Before each call, compute the
/// rate at `step.value`, and at the time `step.elapsed` after the start if it depends
/// on time. After the fourth call, `step.value` is the new state.
///
/// Use it for a first-order equation, such as a particle carried by a velocity
/// field, where the state is the position and the rate is the velocity. For motion
/// from an acceleration, use [`rk4_motion_advance`].
///
/// It is fourth-order accurate. For exponential decay at the rate `k`
/// ($`y' = -k y`$), it is stable when `k * dt` is below about 2.78.
///
/// When less accuracy is enough, the midpoint method needs only two rates per
/// step and is second-order accurate. For a velocity field `u` that does not
/// change with time, write it directly:
/// `p + dt * u(p + 0.5 * dt * u(p))`. Don't use it for oscillations, which slowly
/// gain energy at any step.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{rk4_advance_vec2f, rk4_start_vec2f};
///
/// // A whirlpool whose speed changes with time.
/// fn flow(position: vec2f, time: f32) -> vec2f {
///     return (1.0 + time) * vec2f(-position.y, position.x);
/// }
///
/// fn carry(position: vec2f, time: f32, dt: f32) -> vec2f {
///     var step = rk4_start_vec2f(position, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_advance_vec2f(step, flow(step.value, time + step.elapsed));
///     }
///     return step.value;
/// }
/// ```
///
/// @family rk4_advance
/// @variant type=vec4f
@must_use public fn rk4_advance_vec4f(step: Rk4Step_vec4f, rate: vec4f) -> Rk4Step_vec4f {
    // The first and last rates have weight 1/6 and the middle two 1/3.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let rate_sum = step.rate_sum + weight * rate;

    // The next two rates are taken halfway through the step, and the last at its
    // end. The result uses the weighted mean of all four.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let slope = select(rate, rate_sum / 6.0, is_last);
    return Rk4Step_vec4f(
            step.start_value + ahead * slope,
            ahead,
            step.start_value,
            step.dt,
            rate_sum,
            step.stage + 1u,
        );
}

/// A fourth-order Runge–Kutta step in progress, for motion from an acceleration.
///
/// Create it with [`rk4_motion_start`] and pass it to [`rk4_motion_advance`] four
/// times. Read `position`, `velocity` and `elapsed`, and leave the other fields
/// alone.
/// @family Rk4Motion
/// @variant type=vec4f
public struct Rk4Motion_vec4f {
    /// The position at which to compute the next acceleration. After four advances,
    /// the position at the end of the step.
    position: vec4f,

    /// Time since the start of the step at which to compute the next acceleration.
    elapsed: f32,

    /// The velocity at which to compute the next acceleration. After four advances,
    /// the velocity at the end of the step.
    velocity: vec4f,

    /// Length of the step.
    dt: f32,

    /// The position at the start of the step.
    start_position: vec4f,

    /// Number of advances so far.
    stage: u32,

    /// The velocity at the start of the step.
    start_velocity: vec4f,

    /// Weighted sum of the velocities so far.
    velocity_sum: vec4f,

    /// Weighted sum of the accelerations so far.
    acceleration_sum: vec4f,
}

/// Starts a fourth-order Runge–Kutta step of length `dt` from `position` and
/// `velocity`.
///
/// Call [`rk4_motion_advance`] four times to complete it.
///
/// @family rk4_motion_start
/// @variant type=vec4f
@must_use
public fn rk4_motion_start_vec4f(position: vec4f, velocity: vec4f, dt: f32) -> Rk4Motion_vec4f {
    return Rk4Motion_vec4f(
            position,
            0.0,
            velocity,
            dt,
            position,
            0u,
            velocity,
            vec4f(0.0),
            vec4f(0.0),
        );
}

/// Returns `step` moved on by one of its four parts, given the `acceleration` at
/// `step.position` and `step.velocity`.
///
/// Call it exactly four times after [`rk4_motion_start`]. Before each call, compute
/// the acceleration at `step.position` and `step.velocity`, and at the time
/// `step.elapsed` after the start if it depends on time. After the fourth call,
/// `step.position` and `step.velocity` are the new state. Accelerations that depend
/// on velocity, such as drag, need no special care.
///
/// It is fourth-order accurate, and exact for a constant acceleration. For
/// $`x'' = -\omega^2 x`$ it is stable when $`\omega\,dt < 2\sqrt{2}`$. Each step
/// then loses about $`(\omega\,dt)^6 / 72`$ of the energy when $`\omega\,dt`$ is
/// small. Over many oscillations, [`velocity_verlet_position`] with a constant step
/// keeps the energy better.
///
/// ```wesl
/// import nibe_gpu::numerics::time_integration::{Motion_vec3f, rk4_motion_advance_vec3f, rk4_motion_start_vec3f};
///
/// // Gravity along -y, with drag against a wind that gusts over time.
/// fn acceleration(velocity: vec3f, time: f32) -> vec3f {
///     let wind = vec3f(sin(time), 0.0, 0.0);
///     return vec3f(0.0, -9.81, 0.0) - 0.5 * (velocity - wind);
/// }
///
/// fn fly(position: vec3f, velocity: vec3f, time: f32, dt: f32) -> Motion_vec3f {
///     var step = rk4_motion_start_vec3f(position, velocity, dt);
///     for (var i = 0u; i < 4u; i++) {
///         step = rk4_motion_advance_vec3f(step, acceleration(step.velocity, time + step.elapsed));
///     }
///     return Motion_vec3f(step.position, step.velocity);
/// }
/// ```
///
/// @family rk4_motion_advance
/// @variant type=vec4f
@must_use
public fn rk4_motion_advance_vec4f(step: Rk4Motion_vec4f, acceleration: vec4f) -> Rk4Motion_vec4f {
    // The same weights as `rk4_advance`, for the position with rate
    // `step.velocity` and the velocity with rate `acceleration`.
    let is_last = step.stage == 3u;
    let weight = select(2.0, 1.0, is_last || step.stage == 0u);
    let velocity_sum = step.velocity_sum + weight * step.velocity;
    let acceleration_sum = step.acceleration_sum + weight * acceleration;

    // Move from the start of the step to where the next acceleration is needed, or
    // to the end of the step with the weighted means.
    let ahead = select(0.5, 1.0, step.stage >= 2u) * step.dt;
    let position_slope = select(step.velocity, velocity_sum / 6.0, is_last);
    let velocity_slope = select(acceleration, acceleration_sum / 6.0, is_last);
    return Rk4Motion_vec4f(
            step.start_position + ahead * position_slope,
            ahead,
            step.start_velocity + ahead * velocity_slope,
            step.dt,
            step.start_position,
            step.stage + 1u,
            step.start_velocity,
            velocity_sum,
            acceleration_sum,
        );
}
