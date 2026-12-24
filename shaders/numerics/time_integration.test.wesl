// Generated from src/shaders/numerics/time_integration.test.wesl.j2. Do not edit.
import nibe_gpu::numerics::time_integration::{
    Motion_f32,
    Motion_vec2f,
    Motion_vec3f,
    position_verlet_f32,
    position_verlet_vec2f,
    position_verlet_vec3f,
    position_verlet_vec4f,
    rk4_advance_f32,
    rk4_advance_vec2f,
    rk4_advance_vec3f,
    rk4_advance_vec4f,
    rk4_motion_advance_f32,
    rk4_motion_advance_vec2f,
    rk4_motion_advance_vec3f,
    rk4_motion_advance_vec4f,
    rk4_motion_start_f32,
    rk4_motion_start_vec2f,
    rk4_motion_start_vec3f,
    rk4_motion_start_vec4f,
    rk4_start_f32,
    rk4_start_vec2f,
    rk4_start_vec3f,
    rk4_start_vec4f,
    semi_implicit_euler_f32,
    semi_implicit_euler_vec2f,
    semi_implicit_euler_vec3f,
    semi_implicit_euler_vec4f,
    velocity_verlet_position_f32,
    velocity_verlet_position_vec2f,
    velocity_verlet_position_vec3f,
    velocity_verlet_position_vec4f,
    velocity_verlet_velocity_f32,
    velocity_verlet_velocity_vec2f,
    velocity_verlet_velocity_vec3f,
    velocity_verlet_velocity_vec4f
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};

// A few ULP of the largest value checked with it, which is below 12.
const tol = 0.000004;

// One step for every type. The components of the motion are scaled by 1, 2, -1
// and 4, so a mixed-up component fails.

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_step_f32() -> vec2<bool> {
    // The velocity becomes 2 + 0.5 * 3 = 3.5 before it moves the position:
    // 1 + 0.5 * 3.5 = 2.75. Moving by the old velocity would give 2.
    let scale = 1.0;
    let next = semi_implicit_euler_f32(scale, 2.0 * scale, 3.0 * scale, 0.5);
    return vec2(
            approx_eq_abs_f32(next.position, 2.75 * scale, tol),
            approx_eq_abs_f32(next.velocity, 3.5 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_step_f32() -> vec2<bool> {
    // 1 + 0.5 * 2 + 0.125 * 3 = 2.375, and 2 + 0.25 * (3 + 5) = 4.
    let scale = 1.0;
    return vec2(
            approx_eq_abs_f32(
                velocity_verlet_position_f32(scale, 2.0 * scale, 3.0 * scale, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_f32(
                velocity_verlet_velocity_f32(2.0 * scale, 3.0 * scale, 5.0 * scale, 0.5),
                4.0 * scale,
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_position_verlet_step_f32() -> vec2<bool> {
    // The motion 1 + 2t + 1.5t^2 is 0.59375 at -0.25, 0.375 at -0.5 and 2.375 at
    // 0.5. Both previous steps, uneven and even, must give the exact position.
    let scale = 1.0;
    return vec2(
            approx_eq_abs_f32(
                position_verlet_f32(0.59375 * scale, scale, 3.0 * scale, 0.25, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_f32(
                position_verlet_f32(0.375 * scale, scale, 3.0 * scale, 0.5, 0.5),
                2.375 * scale,
                tol,
            ),
        );
}

@expects(true)
fn test_rk4_growth_step_f32() -> bool {
    // One step of 1 for y' = y gives 1 + 1 + 1/2 + 1/6 + 1/24.
    var step = rk4_start_f32(1.0, 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_advance_f32(step, step.value);
    }
    return approx_eq_abs_f32(step.value, 2.7083333333333335 * 1.0, tol);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_oscillator_step_f32() -> vec2<bool> {
    // One step of 1 for x'' = -x from x = 1, v = 2. The exact solution's series,
    // cut off after the fourth power, turns (x, v) by the matrix with
    // cosine 1 - 1/2 + 1/24 = 13/24 and sine 1 - 1/6 = 5/6.
    let scale = 1.0;
    var step = rk4_motion_start_f32(scale, 2.0 * scale, 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_f32(step, -step.position);
    }
    return vec2(
            approx_eq_abs_f32(step.position, 2.2083333333333335 * scale, tol),
            approx_eq_abs_f32(step.velocity, 0.25 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_step_vec2f() -> vec2<bool> {
    // The velocity becomes 2 + 0.5 * 3 = 3.5 before it moves the position:
    // 1 + 0.5 * 3.5 = 2.75. Moving by the old velocity would give 2.
    let scale = vec2f(1.0, 2.0);
    let next = semi_implicit_euler_vec2f(scale, 2.0 * scale, 3.0 * scale, 0.5);
    return vec2(
            approx_eq_abs_vec2f(next.position, 2.75 * scale, tol),
            approx_eq_abs_vec2f(next.velocity, 3.5 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_step_vec2f() -> vec2<bool> {
    // 1 + 0.5 * 2 + 0.125 * 3 = 2.375, and 2 + 0.25 * (3 + 5) = 4.
    let scale = vec2f(1.0, 2.0);
    return vec2(
            approx_eq_abs_vec2f(
                velocity_verlet_position_vec2f(scale, 2.0 * scale, 3.0 * scale, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec2f(
                velocity_verlet_velocity_vec2f(2.0 * scale, 3.0 * scale, 5.0 * scale, 0.5),
                4.0 * scale,
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_position_verlet_step_vec2f() -> vec2<bool> {
    // The motion 1 + 2t + 1.5t^2 is 0.59375 at -0.25, 0.375 at -0.5 and 2.375 at
    // 0.5. Both previous steps, uneven and even, must give the exact position.
    let scale = vec2f(1.0, 2.0);
    return vec2(
            approx_eq_abs_vec2f(
                position_verlet_vec2f(0.59375 * scale, scale, 3.0 * scale, 0.25, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec2f(
                position_verlet_vec2f(0.375 * scale, scale, 3.0 * scale, 0.5, 0.5),
                2.375 * scale,
                tol,
            ),
        );
}

@expects(true)
fn test_rk4_growth_step_vec2f() -> bool {
    // One step of 1 for y' = y gives 1 + 1 + 1/2 + 1/6 + 1/24.
    var step = rk4_start_vec2f(vec2f(1.0, 2.0), 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_advance_vec2f(step, step.value);
    }
    return approx_eq_abs_vec2f(step.value, 2.7083333333333335 * vec2f(1.0, 2.0), tol);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_oscillator_step_vec2f() -> vec2<bool> {
    // One step of 1 for x'' = -x from x = 1, v = 2. The exact solution's series,
    // cut off after the fourth power, turns (x, v) by the matrix with
    // cosine 1 - 1/2 + 1/24 = 13/24 and sine 1 - 1/6 = 5/6.
    let scale = vec2f(1.0, 2.0);
    var step = rk4_motion_start_vec2f(scale, 2.0 * scale, 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_vec2f(step, -step.position);
    }
    return vec2(
            approx_eq_abs_vec2f(step.position, 2.2083333333333335 * scale, tol),
            approx_eq_abs_vec2f(step.velocity, 0.25 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_step_vec3f() -> vec2<bool> {
    // The velocity becomes 2 + 0.5 * 3 = 3.5 before it moves the position:
    // 1 + 0.5 * 3.5 = 2.75. Moving by the old velocity would give 2.
    let scale = vec3f(1.0, 2.0, -1.0);
    let next = semi_implicit_euler_vec3f(scale, 2.0 * scale, 3.0 * scale, 0.5);
    return vec2(
            approx_eq_abs_vec3f(next.position, 2.75 * scale, tol),
            approx_eq_abs_vec3f(next.velocity, 3.5 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_step_vec3f() -> vec2<bool> {
    // 1 + 0.5 * 2 + 0.125 * 3 = 2.375, and 2 + 0.25 * (3 + 5) = 4.
    let scale = vec3f(1.0, 2.0, -1.0);
    return vec2(
            approx_eq_abs_vec3f(
                velocity_verlet_position_vec3f(scale, 2.0 * scale, 3.0 * scale, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec3f(
                velocity_verlet_velocity_vec3f(2.0 * scale, 3.0 * scale, 5.0 * scale, 0.5),
                4.0 * scale,
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_position_verlet_step_vec3f() -> vec2<bool> {
    // The motion 1 + 2t + 1.5t^2 is 0.59375 at -0.25, 0.375 at -0.5 and 2.375 at
    // 0.5. Both previous steps, uneven and even, must give the exact position.
    let scale = vec3f(1.0, 2.0, -1.0);
    return vec2(
            approx_eq_abs_vec3f(
                position_verlet_vec3f(0.59375 * scale, scale, 3.0 * scale, 0.25, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec3f(
                position_verlet_vec3f(0.375 * scale, scale, 3.0 * scale, 0.5, 0.5),
                2.375 * scale,
                tol,
            ),
        );
}

@expects(true)
fn test_rk4_growth_step_vec3f() -> bool {
    // One step of 1 for y' = y gives 1 + 1 + 1/2 + 1/6 + 1/24.
    var step = rk4_start_vec3f(vec3f(1.0, 2.0, -1.0), 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_advance_vec3f(step, step.value);
    }
    return approx_eq_abs_vec3f(step.value, 2.7083333333333335 * vec3f(1.0, 2.0, -1.0), tol);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_oscillator_step_vec3f() -> vec2<bool> {
    // One step of 1 for x'' = -x from x = 1, v = 2. The exact solution's series,
    // cut off after the fourth power, turns (x, v) by the matrix with
    // cosine 1 - 1/2 + 1/24 = 13/24 and sine 1 - 1/6 = 5/6.
    let scale = vec3f(1.0, 2.0, -1.0);
    var step = rk4_motion_start_vec3f(scale, 2.0 * scale, 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_vec3f(step, -step.position);
    }
    return vec2(
            approx_eq_abs_vec3f(step.position, 2.2083333333333335 * scale, tol),
            approx_eq_abs_vec3f(step.velocity, 0.25 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_step_vec4f() -> vec2<bool> {
    // The velocity becomes 2 + 0.5 * 3 = 3.5 before it moves the position:
    // 1 + 0.5 * 3.5 = 2.75. Moving by the old velocity would give 2.
    let scale = vec4f(1.0, 2.0, -1.0, 4.0);
    let next = semi_implicit_euler_vec4f(scale, 2.0 * scale, 3.0 * scale, 0.5);
    return vec2(
            approx_eq_abs_vec4f(next.position, 2.75 * scale, tol),
            approx_eq_abs_vec4f(next.velocity, 3.5 * scale, tol),
        );
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_step_vec4f() -> vec2<bool> {
    // 1 + 0.5 * 2 + 0.125 * 3 = 2.375, and 2 + 0.25 * (3 + 5) = 4.
    let scale = vec4f(1.0, 2.0, -1.0, 4.0);
    return vec2(
            approx_eq_abs_vec4f(
                velocity_verlet_position_vec4f(scale, 2.0 * scale, 3.0 * scale, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec4f(
                velocity_verlet_velocity_vec4f(2.0 * scale, 3.0 * scale, 5.0 * scale, 0.5),
                4.0 * scale,
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_position_verlet_step_vec4f() -> vec2<bool> {
    // The motion 1 + 2t + 1.5t^2 is 0.59375 at -0.25, 0.375 at -0.5 and 2.375 at
    // 0.5. Both previous steps, uneven and even, must give the exact position.
    let scale = vec4f(1.0, 2.0, -1.0, 4.0);
    return vec2(
            approx_eq_abs_vec4f(
                position_verlet_vec4f(0.59375 * scale, scale, 3.0 * scale, 0.25, 0.5),
                2.375 * scale,
                tol,
            ),
            approx_eq_abs_vec4f(
                position_verlet_vec4f(0.375 * scale, scale, 3.0 * scale, 0.5, 0.5),
                2.375 * scale,
                tol,
            ),
        );
}

@expects(true)
fn test_rk4_growth_step_vec4f() -> bool {
    // One step of 1 for y' = y gives 1 + 1 + 1/2 + 1/6 + 1/24.
    var step = rk4_start_vec4f(vec4f(1.0, 2.0, -1.0, 4.0), 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_advance_vec4f(step, step.value);
    }
    return approx_eq_abs_vec4f(step.value, 2.7083333333333335 * vec4f(1.0, 2.0, -1.0, 4.0), tol);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_oscillator_step_vec4f() -> vec2<bool> {
    // One step of 1 for x'' = -x from x = 1, v = 2. The exact solution's series,
    // cut off after the fourth power, turns (x, v) by the matrix with
    // cosine 1 - 1/2 + 1/24 = 13/24 and sine 1 - 1/6 = 5/6.
    let scale = vec4f(1.0, 2.0, -1.0, 4.0);
    var step = rk4_motion_start_vec4f(scale, 2.0 * scale, 1.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_vec4f(step, -step.position);
    }
    return vec2(
            approx_eq_abs_vec4f(step.position, 2.2083333333333335 * scale, tol),
            approx_eq_abs_vec4f(step.velocity, 0.25 * scale, tol),
        );
}

// Time inside a Runge-Kutta step.

@expects(vec4<bool>(true))
fn test_rk4_elapsed_times() -> vec4<bool> {
    // The rates are needed at the start, twice at the middle, and at the end of
    // a step of 0.5.
    let first = rk4_start_f32(1.0, 0.5);
    let second = rk4_advance_f32(first, 1.0);
    let third = rk4_advance_f32(second, 1.0);
    let fourth = rk4_advance_f32(third, 1.0);
    return vec4(
            first.elapsed == 0.0,
            second.elapsed == 0.25,
            third.elapsed == 0.25,
            fourth.elapsed == 0.5,
        );
}

@expects(true)
fn test_rk4_time_dependent_rate() -> bool {
    // y' = 4t^3 from t = 0 to 2. Runge-Kutta is exact for a cubic in time: 16.
    var step = rk4_start_f32(0.0, 2.0);
    for(var i = 0u; i < 4u; i++) {
        let time = step.elapsed;
        step = rk4_advance_f32(step, 4.0 * time * time * time);
    }
    return approx_eq_abs_f32(step.value, 16.0, tol);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_time_dependent_acceleration() -> vec2<bool> {
    // x'' = 6t from rest gives x = t^3 and v = 3t^2, exact for Runge-Kutta: 8 and
    // 12 at t = 2.
    var step = rk4_motion_start_f32(0.0, 0.0, 2.0);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_f32(step, 6.0 * step.elapsed);
    }
    return vec2(
            approx_eq_abs_f32(step.position, 8.0, tol),
            approx_eq_abs_f32(step.velocity, 12.0, tol),
        );
}

// Oscillators with known discrete motion.

@expects(vec2<bool>(true))
fn test_velocity_verlet_oscillator_period() -> vec2<bool> {
    // For x'' = -x, Verlet turns the phase by θ per step, with cos θ = 1 - dt^2 / 2.
    // A step of 1 gives 60°, so 600 steps make 100 whole cycles. Every value is
    // a small multiple of 1/4, so the arithmetic is exact.
    var position = 1.0;
    var velocity = 0.0;
    for(var i = 0u; i < 600u; i++) {
        let next = velocity_verlet_position_f32(position, velocity, -position, 1.0);
        velocity = velocity_verlet_velocity_f32(velocity, -position, -next, 1.0);
        position = next;
    }
    return vec2(approx_eq_abs_f32(position, 1.0, tol), approx_eq_abs_f32(velocity, 0.0, tol));
}

@expects(true)
fn test_velocity_verlet_reverses() -> bool {
    // 32 steps around a circular orbit, then 32 steps of the opposite sign,
    // return to the start.
    var position = vec2f(1.0, 0.0);
    var velocity = vec2f(0.0, 1.0);
    var pull = -position;
    for(var i = 0u; i < 64u; i++) {
        let dt = select(0.125, -0.125, i >= 32u);
        let next = velocity_verlet_position_vec2f(position, velocity, pull, dt);
        let next_pull = kepler(next);
        velocity = velocity_verlet_velocity_vec2f(velocity, pull, next_pull, dt);
        position = next;
        pull = next_pull;
    }
    return approx_eq_abs_vec2f(position, vec2f(1.0, 0.0), 0.00002)
        && approx_eq_abs_vec2f(velocity, vec2f(0.0, 1.0), 0.00002);
}

// Order of convergence, on the circular orbit x'' = -x / |x|^3 from (1, 0) with
// velocity (0, 1). At time 2 the exact position is (cos 2, sin 2).

const orbit_end = vec2f(-0.4161468365471424, 0.9092974268256817);

fn kepler(position: vec2f) -> vec2f {
    let distance_squared = dot(position, position);
    return -position / (distance_squared * sqrt(distance_squared));
}

fn semi_implicit_euler_orbit(m: Motion_vec2f, dt: f32) -> Motion_vec2f {
    return semi_implicit_euler_vec2f(m.position, m.velocity, kepler(m.position), dt);
}

fn velocity_verlet_orbit(m: Motion_vec2f, dt: f32) -> Motion_vec2f {
    let pull = kepler(m.position);
    let position = velocity_verlet_position_vec2f(m.position, m.velocity, pull, dt);
    return Motion_vec2f(
            position,
            velocity_verlet_velocity_vec2f(m.velocity, pull, kepler(position), dt),
        );
}

fn rk4_orbit(m: Motion_vec2f, dt: f32) -> Motion_vec2f {
    var step = rk4_motion_start_vec2f(m.position, m.velocity, dt);
    step = rk4_motion_advance_vec2f(step, kepler(step.position));
    step = rk4_motion_advance_vec2f(step, kepler(step.position));
    step = rk4_motion_advance_vec2f(step, kepler(step.position));
    step = rk4_motion_advance_vec2f(step, kepler(step.position));
    return Motion_vec2f(step.position, step.velocity);
}

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_order() -> vec2<bool> {
    // 16 steps against 32 half steps, in one loop. In double precision the
    // errors are 0.178 and 0.0912. The ratio must fit the method's order and rule out
    // the orders on either side.
    let dt = 2.0 / 16.0;
    var coarse = Motion_vec2f(vec2f(1.0, 0.0), vec2f(0.0, 1.0));
    var fine = coarse;
    for(var i = 0u; i < 16u; i++) {
        coarse = semi_implicit_euler_orbit(coarse, dt);
        fine = semi_implicit_euler_orbit(fine, 0.5 * dt);
        fine = semi_implicit_euler_orbit(fine, 0.5 * dt);
    }
    let ratio = distance(coarse.position, orbit_end) / distance(fine.position, orbit_end);
    return vec2(ratio > 1.8, ratio < 2.2);
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_order() -> vec2<bool> {
    // 16 steps against 32 half steps, in one loop. In double precision the
    // errors are 0.00643 and 0.00161. The ratio must fit the method's order and rule out
    // the orders on either side.
    let dt = 2.0 / 16.0;
    var coarse = Motion_vec2f(vec2f(1.0, 0.0), vec2f(0.0, 1.0));
    var fine = coarse;
    for(var i = 0u; i < 16u; i++) {
        coarse = velocity_verlet_orbit(coarse, dt);
        fine = velocity_verlet_orbit(fine, 0.5 * dt);
        fine = velocity_verlet_orbit(fine, 0.5 * dt);
    }
    let ratio = distance(coarse.position, orbit_end) / distance(fine.position, orbit_end);
    return vec2(ratio > 3.8, ratio < 4.2);
}

@expects(vec2<bool>(true))
fn test_rk4_order() -> vec2<bool> {
    // 4 steps against 8 half steps, in one loop. In double precision the
    // errors are 0.00276 and 0.000147. The ratio must fit the method's order and rule out
    // the orders on either side.
    let dt = 2.0 / 4.0;
    var coarse = Motion_vec2f(vec2f(1.0, 0.0), vec2f(0.0, 1.0));
    var fine = coarse;
    for(var i = 0u; i < 4u; i++) {
        coarse = rk4_orbit(coarse, dt);
        fine = rk4_orbit(fine, 0.5 * dt);
        fine = rk4_orbit(fine, 0.5 * dt);
    }
    let ratio = distance(coarse.position, orbit_end) / distance(fine.position, orbit_end);
    return vec2(ratio > 14.0, ratio < 20.0);
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_order_with_drag() -> vec2<bool> {
    // x'' = -x - x' / 2 from x = 1 at rest, to time 4, with steps of 1/8 and 1/16.
    // The new acceleration uses the estimated velocity. The exact position is
    // -0.3372345973335527. In double precision the errors are 0.00142 and 0.000342.
    let exact = -0.3372345973335527;
    var coarse = Motion_f32(1.0, 0.0);
    var fine = coarse;
    for(var i = 0u; i < 32u; i++) {
        coarse = drag_step(coarse, 0.125);
        fine = drag_step(fine, 0.0625);
        fine = drag_step(fine, 0.0625);
    }
    let ratio = abs(coarse.position - exact) / abs(fine.position - exact);
    return vec2(ratio > 3.7, ratio < 4.6);
}

fn drag_step(m: Motion_f32, dt: f32) -> Motion_f32 {
    let acceleration = -m.position - 0.5 * m.velocity;
    let position = velocity_verlet_position_f32(m.position, m.velocity, acceleration, dt);
    let new_acceleration = -position - 0.5 * (m.velocity + dt * acceleration);
    return Motion_f32(
            position,
            velocity_verlet_velocity_f32(m.velocity, acceleration, new_acceleration, dt),
        );
}

@expects(true)
fn test_position_verlet_uneven_steps() -> bool {
    // x'' = -x from x = 1 at rest, to time 4, in 128 steps that alternate between
    // 1/64 and 3/64. The exact position is cos 4. In double precision the error is
    // 0.00022. Treating the steps as equal gives an error of 0.42.
    var previous = 0.9998779321710066;
    var position = 1.0;
    var previous_dt = 0.015625;
    for(var i = 0u; i < 128u; i++) {
        let dt = select(0.046875, 0.015625, i % 2u == 0u);
        let next = position_verlet_f32(previous, position, -position, previous_dt, dt);
        previous = position;
        position = next;
        previous_dt = dt;
    }
    return approx_eq_abs_f32(position, -0.6536436208636119, 0.0003);
}

@expects(true)
fn test_position_verlet_start_from_velocity() -> bool {
    // Starting as the documentation says gives velocity Verlet's first position:
    // 1 + 0.5 * 2 + 0.125 * 3.
    let dt = 0.5;
    let previous = 1.0 - dt * 2.0 + 0.5 * dt * dt * 3.0;
    return approx_eq_abs_f32(position_verlet_f32(previous, 1.0, 3.0, dt, dt), 2.375, tol);
}

// Energy, x^2 + v^2, over many steps of x'' = -x from x = 1 at rest.

@expects(vec2<bool>(true))
fn test_semi_implicit_euler_energy_bounded() -> vec2<bool> {
    // With steps of 0.25 the energy swings between 8/9 and 8/7 for ever. It
    // reaches both ends within the 4096 steps. Rounding adds under 0.001.
    var m = Motion_f32(1.0, 0.0);
    var range = vec2f(1.0);
    for(var i = 0u; i < 4096u; i++) {
        m = semi_implicit_euler_f32(m.position, m.velocity, -m.position, 0.25);
        let energy = m.position * m.position + m.velocity * m.velocity;
        range = vec2f(min(range.x, energy), max(range.y, energy));
    }
    return vec2(
            approx_eq_abs_f32(range.x, 0.8888888888888888, 0.001),
            approx_eq_abs_f32(range.y, 1.1428571428571428, 0.001),
        );
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_energy_bounded() -> vec2<bool> {
    // With steps of 0.25 the energy swings between 1 - 0.25^2 / 4 and 1.
    var m = Motion_f32(1.0, 0.0);
    var range = vec2f(1.0);
    for(var i = 0u; i < 4096u; i++) {
        let position = velocity_verlet_position_f32(m.position, m.velocity, -m.position, 0.25);
        m = Motion_f32(
                position,
                velocity_verlet_velocity_f32(m.velocity, -m.position, -position, 0.25),
            );
        let energy = m.position * m.position + m.velocity * m.velocity;
        range = vec2f(min(range.x, energy), max(range.y, energy));
    }
    return vec2(
            approx_eq_abs_f32(range.x, 0.984375, 0.001),
            approx_eq_abs_f32(range.y, 1.0, 0.001),
        );
}

fn rk4_oscillator_energy(dt: f32, steps: u32) -> f32 {
    var m = Motion_f32(1.0, 0.0);
    for(var i = 0u; i < steps; i++) {
        var step = rk4_motion_start_f32(m.position, m.velocity, dt);
        step = rk4_motion_advance_f32(step, -step.position);
        step = rk4_motion_advance_f32(step, -step.position);
        step = rk4_motion_advance_f32(step, -step.position);
        step = rk4_motion_advance_f32(step, -step.position);
        m = Motion_f32(step.position, step.velocity);
    }
    return m.position * m.position + m.velocity * m.velocity;
}

@expects(true)
fn test_rk4_energy_decays() -> bool {
    // Each step multiplies the energy by 1 - dt^6 / 72 + dt^8 / 576. With steps of
    // 1, that leaves (569 / 576)^64 after 64 steps.
    return approx_eq_abs_f32(rk4_oscillator_energy(1.0, 64u), 0.45724199419840456, 0.00002);
}

// Stability limits: a step just below and just above each.

@expects(true)
fn test_rk4_stable_below_limit() -> bool {
    // At 2.8, just below 2√2, each step multiplies the energy by 0.866.
    return rk4_oscillator_energy(2.8, 64u) < 0.001;
}

@expects(true)
fn test_rk4_unstable_above_limit() -> bool {
    // At 2.9 each step multiplies the energy by 1.423.
    return rk4_oscillator_energy(2.9, 64u) > 1000000.0;
}

fn semi_implicit_euler_largest(dt: f32, drag: f32, steps: u32) -> f32 {
    var m = Motion_f32(1.0, 0.0);
    var largest = 0.0;
    for(var i = 0u; i < steps; i++) {
        m = semi_implicit_euler_f32(m.position, m.velocity, -m.position - drag * m.velocity, dt);
        largest = max(largest, abs(m.position));
    }
    return largest;
}

@expects(true)
fn test_semi_implicit_euler_stable_below_limit() -> bool {
    // At 1.9 the position never exceeds 3.21 times its start.
    return semi_implicit_euler_largest(1.9, 0.0, 1024u) < 3.3;
}

@expects(true)
fn test_semi_implicit_euler_unstable_above_limit() -> bool {
    return semi_implicit_euler_largest(2.1, 0.0, 64u) > 1000000.0;
}

@expects(true)
fn test_semi_implicit_euler_drag_stable_below_limit() -> bool {
    // With drag 1, dt^2 + 2 dt < 4 allows steps up to 1.236.
    return semi_implicit_euler_largest(1.2, 1.0, 1024u) < 3.0;
}

@expects(true)
fn test_semi_implicit_euler_drag_unstable_above_limit() -> bool {
    // Without drag this step would be well within the limit.
    return semi_implicit_euler_largest(1.35, 1.0, 64u) > 1000000.0;
}

fn velocity_verlet_largest(dt: f32, steps: u32) -> f32 {
    var m = Motion_f32(1.0, 0.0);
    var largest = 0.0;
    for(var i = 0u; i < steps; i++) {
        let position = velocity_verlet_position_f32(m.position, m.velocity, -m.position, dt);
        m = Motion_f32(
                position,
                velocity_verlet_velocity_f32(m.velocity, -m.position, -position, dt),
            );
        largest = max(largest, abs(m.position));
    }
    return largest;
}

@expects(true)
fn test_velocity_verlet_stable_below_limit() -> bool {
    // The position is the cosine of a steadily growing phase, so it never exceeds
    // its start.
    let largest = velocity_verlet_largest(1.9, 1024u);
    return largest > 0.9 && largest < 1.01;
}

@expects(true)
fn test_velocity_verlet_unstable_above_limit() -> bool {
    return velocity_verlet_largest(2.1, 64u) > 1000000.0;
}

@expects(true)
fn test_velocity_verlet_alternating_steps_grow() -> bool {
    // Steps of 1.40 and 1.42 are both well below the limit for a constant step.
    // Each pair can multiply the motion by 1.0076, so it grows about 40,000 times
    // in 1400 pairs.
    var m = Motion_f32(1.0, 0.0);
    var largest = 0.0;
    for(var i = 0u; i < 2800u; i++) {
        let dt = select(1.42, 1.4, i % 2u == 0u);
        let position = velocity_verlet_position_f32(m.position, m.velocity, -m.position, dt);
        m = Motion_f32(
                position,
                velocity_verlet_velocity_f32(m.velocity, -m.position, -position, dt),
            );
        largest = max(largest, abs(m.position));
    }
    return largest > 1000.0;
}

@expects(true)
fn test_velocity_verlet_constant_step_does_not_grow() -> bool {
    // The control for the alternating steps: the longer of the two, held constant.
    return velocity_verlet_largest(1.42, 2800u) < 1.01;
}

// Returns the speed left from 1 after `steps` steps of x'' = -x', with the new
// acceleration taken from the estimated velocity.
fn velocity_verlet_drag_speed(dt: f32, steps: u32) -> f32 {
    var velocity = 1.0;
    for(var i = 0u; i < steps; i++) {
        let estimate = velocity + dt * -velocity;
        velocity = velocity_verlet_velocity_f32(velocity, -velocity, -estimate, dt);
    }
    return abs(velocity);
}

@expects(true)
fn test_velocity_verlet_drag_stable_below_limit() -> bool {
    // At 1.9 each step multiplies the speed by 1 - 1.9 + 1.9^2 / 2 = 0.905.
    return velocity_verlet_drag_speed(1.9, 160u) < 0.00001;
}

@expects(true)
fn test_velocity_verlet_drag_unstable_above_limit() -> bool {
    // At 2.1 each step multiplies the speed by 1.105.
    return velocity_verlet_drag_speed(2.1, 160u) > 1000000.0;
}

// Returns what is left of 1 after `steps` steps of y' = -y.
fn rk4_decay(dt: f32, steps: u32) -> f32 {
    var value = 1.0;
    for(var i = 0u; i < steps; i++) {
        var step = rk4_start_f32(value, dt);
        step = rk4_advance_f32(step, -step.value);
        step = rk4_advance_f32(step, -step.value);
        step = rk4_advance_f32(step, -step.value);
        step = rk4_advance_f32(step, -step.value);
        value = step.value;
    }
    return abs(value);
}

@expects(true)
fn test_rk4_decay_stable_below_limit() -> bool {
    // At 2.7 each step multiplies the value by 0.879.
    return rk4_decay(2.7, 64u) < 0.001;
}

@expects(true)
fn test_rk4_decay_unstable_above_limit() -> bool {
    // At 2.9 each step multiplies the value by 1.187.
    return rk4_decay(2.9, 64u) > 10000.0;
}

fn position_verlet_largest(previous: f32, dt: f32, steps: u32) -> f32 {
    var positions = vec2f(previous, 1.0);
    var largest = 0.0;
    for(var i = 0u; i < steps; i++) {
        positions = vec2f(
                positions.y,
                position_verlet_f32(positions.x, positions.y, -positions.y, dt, dt),
            );
        largest = max(largest, abs(positions.y));
    }
    return largest;
}

@expects(true)
fn test_position_verlet_stable_below_limit() -> bool {
    // Starting at rest, the previous position is 1 - 1.9^2 / 2, and the positions
    // are those of velocity Verlet.
    let largest = position_verlet_largest(-0.805, 1.9, 1024u);
    return largest > 0.9 && largest < 1.01;
}

@expects(true)
fn test_position_verlet_unstable_above_limit() -> bool {
    // The previous position is 1 - 2.1^2 / 2.
    return position_verlet_largest(-1.205, 2.1, 64u) > 1000000.0;
}

// The documentation examples.

struct Particle {
    position: vec3f,
    velocity: vec3f,
    acceleration: vec3f,
}

fn gravity(position: vec3f) -> vec3f {
    return -position / pow(length(position), 3.0);
}

fn advance(p: Particle, dt: f32) -> Particle {
    let position = velocity_verlet_position_vec3f(p.position, p.velocity, p.acceleration, dt);
    let acceleration = gravity(position);
    let velocity = velocity_verlet_velocity_vec3f(p.velocity, p.acceleration, acceleration, dt);
    return Particle(position, velocity, acceleration);
}

@expects(true)
fn test_velocity_verlet_example_orbit() -> bool {
    // A circular orbit in the xz plane, to time 2 in 64 steps. Verlet's error in
    // double precision is 0.0004.
    var p = Particle(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, 1.0), vec3f(-1.0, 0.0, 0.0));
    for(var i = 0u; i < 64u; i++) {
        p = advance(p, 0.03125);
    }
    return approx_eq_abs_vec3f(p.position, vec3f(orbit_end.x, 0.0, orbit_end.y), 0.0006);
}

fn pull(position: vec3f) -> vec3f {
    return -position;
}

fn advance_with_drag(m: Motion_vec3f, drag: f32, dt: f32) -> Motion_vec3f {
    let keep = exp(-0.5 * drag * dt);
    let velocity = keep * m.velocity;
    let position = velocity_verlet_position_vec3f(m.position, velocity, pull(m.position), dt);
    let new_velocity = velocity_verlet_velocity_vec3f(
            velocity,
            pull(m.position),
            pull(position),
            dt,
        );
    return Motion_vec3f(position, keep * new_velocity);
}

@expects(vec2<bool>(true))
fn test_velocity_verlet_example_drag_order() -> vec2<bool> {
    // The same motion as in the test of drag above, to time 4, with steps of 1/8 and
    // 1/16. In double precision the errors are 0.00098 and 0.00024.
    let exact = -0.3372345973335527;
    var coarse = Motion_vec3f(vec3f(1.0, 0.0, 0.0), vec3f(0.0));
    var fine = coarse;
    for(var i = 0u; i < 32u; i++) {
        coarse = advance_with_drag(coarse, 0.5, 0.125);
        fine = advance_with_drag(fine, 0.5, 0.0625);
        fine = advance_with_drag(fine, 0.5, 0.0625);
    }
    let ratio = abs(coarse.position.x - exact) / abs(fine.position.x - exact);
    return vec2(ratio > 3.7, ratio < 4.3);
}

@expects(true)
fn test_velocity_verlet_example_strong_drag_stable() -> bool {
    // The product of drag and step is 10, five times the limit of the estimate,
    // where the estimate would multiply the speed by 41 per step. Here the body
    // only creeps toward the origin.
    var m = Motion_vec3f(vec3f(1.0, -2.0, 0.5), vec3f(3.0, 0.0, 0.0));
    var largest = 0.0;
    for(var i = 0u; i < 256u; i++) {
        m = advance_with_drag(m, 40.0, 0.25);
        largest = max(largest, length(m.position));
    }
    return largest < 2.4 && length(m.position) < 0.01;
}

fn steady_flow(position: vec2f) -> vec2f {
    return vec2f(-position.y, position.x);
}

@expects(true)
fn test_midpoint_example() -> bool {
    // One step of 0.5 around a circle: 2 * (1 - 0.5^2 / 2, 0.5). The exact position,
    // (1.755, 0.959), differs by the method's own error.
    let p = vec2f(2.0, 0.0);
    let dt = 0.5;
    let next = p + dt * steady_flow(p + 0.5 * dt * steady_flow(p));
    return approx_eq_abs_vec2f(next, vec2f(1.75, 1.0), tol);
}

fn flow(position: vec2f, time: f32) -> vec2f {
    return (1.0 + time) * vec2f(-position.y, position.x);
}

fn carry(position: vec2f, time: f32, dt: f32) -> vec2f {
    var step = rk4_start_vec2f(position, dt);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_advance_vec2f(step, flow(step.value, time + step.elapsed));
    }
    return step.value;
}

@expects(true)
fn test_rk4_example_flow() -> bool {
    // The expected value is one Runge-Kutta step written out in double precision.
    // Ignoring `step.elapsed` changes it by more than 0.1.
    return approx_eq_abs_vec2f(
            carry(vec2f(2.0, 0.0), 0.5, 0.5),
            vec2f(1.28222656, 1.52669271),
            tol,
        );
}

fn acceleration(velocity: vec3f, time: f32) -> vec3f {
    let wind = vec3f(sin(time), 0.0, 0.0);
    return vec3f(0.0, -9.81, 0.0) - 0.5 * (velocity - wind);
}

fn fly(position: vec3f, velocity: vec3f, time: f32, dt: f32) -> Motion_vec3f {
    var step = rk4_motion_start_vec3f(position, velocity, dt);
    for(var i = 0u; i < 4u; i++) {
        step = rk4_motion_advance_vec3f(step, acceleration(step.velocity, time + step.elapsed));
    }
    return Motion_vec3f(step.position, step.velocity);
}

@expects(vec2<bool>(true))
fn test_rk4_motion_example_flight() -> vec2<bool> {
    // One Runge-Kutta step written out in double precision. WGSL allows `sin` an
    // error of 2^-11, which the quarter-second step and the drag reduce to 6e-5.
    let next = fly(vec3f(1.0, 2.0, 3.0), vec3f(4.0, 5.0, -2.0), 1.0, 0.25);
    return vec2(
            approx_eq_abs_vec3f(
                next.position,
                vec3f(1.953253565145098, 2.8808402506510413, 2.5299886067708335),
                0.0001,
            ),
            approx_eq_abs_vec3f(
                next.velocity,
                vec3f(3.635863342022448, 2.107079874674479, -1.7649943033854167),
                0.0001,
            ),
        );
}
