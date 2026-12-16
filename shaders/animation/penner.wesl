// Generated from src/shaders/animation/penner.wesl.j2. Do not edit.
//! Robert Penner's elastic curves, his back coefficients and out-in easing.
//!
//! Out-in curves play an ease-out over the first half of the animation
//! and an ease-in over the second, each at half height. For example,
//! [`ease_out_in_elastic`] joins two continuous curves at the midpoint.
//! [`ease_out_in_penner_elastic`] has a small jump there instead.
//!
//! Pass the back coefficients directly as `overshoot` in
//! `animation::easing`, splatting them for vector arguments.

import nibe_gpu::math::consts::below_pi_f32;
import nibe_gpu::animation::easing::ease_in_f32;
import nibe_gpu::animation::easing::ease_in_vec2f;
import nibe_gpu::animation::easing::ease_in_vec3f;
import nibe_gpu::animation::easing::ease_in_vec4f;
import nibe_gpu::animation::easing::ease_in_quadratic_f32;
import nibe_gpu::animation::easing::ease_in_quadratic_vec2f;
import nibe_gpu::animation::easing::ease_in_quadratic_vec3f;
import nibe_gpu::animation::easing::ease_in_quadratic_vec4f;
import nibe_gpu::animation::easing::ease_in_cubic_f32;
import nibe_gpu::animation::easing::ease_in_cubic_vec2f;
import nibe_gpu::animation::easing::ease_in_cubic_vec3f;
import nibe_gpu::animation::easing::ease_in_cubic_vec4f;
import nibe_gpu::animation::easing::ease_in_quartic_f32;
import nibe_gpu::animation::easing::ease_in_quartic_vec2f;
import nibe_gpu::animation::easing::ease_in_quartic_vec3f;
import nibe_gpu::animation::easing::ease_in_quartic_vec4f;
import nibe_gpu::animation::easing::ease_in_quintic_f32;
import nibe_gpu::animation::easing::ease_in_quintic_vec2f;
import nibe_gpu::animation::easing::ease_in_quintic_vec3f;
import nibe_gpu::animation::easing::ease_in_quintic_vec4f;
import nibe_gpu::animation::easing::ease_out_back_f32;
import nibe_gpu::animation::easing::ease_out_back_vec2f;
import nibe_gpu::animation::easing::ease_out_back_vec3f;
import nibe_gpu::animation::easing::ease_out_back_vec4f;
import nibe_gpu::animation::easing::ease_in_exponential_f32;
import nibe_gpu::animation::easing::ease_in_exponential_vec2f;
import nibe_gpu::animation::easing::ease_in_exponential_vec3f;
import nibe_gpu::animation::easing::ease_in_exponential_vec4f;
import nibe_gpu::animation::easing::ease_in_bounce_f32;
import nibe_gpu::animation::easing::ease_in_bounce_vec2f;
import nibe_gpu::animation::easing::ease_in_bounce_vec3f;
import nibe_gpu::animation::easing::ease_in_bounce_vec4f;
import nibe_gpu::animation::easing::ease_in_elastic_f32;
import nibe_gpu::animation::easing::ease_in_elastic_vec2f;
import nibe_gpu::animation::easing::ease_in_elastic_vec3f;
import nibe_gpu::animation::easing::ease_in_elastic_vec4f;

/// Penner's coefficient for [ease-in back](nibe_gpu::animation::easing::ease_in_back),
/// [ease-out back](nibe_gpu::animation::easing::ease_out_back) and [`ease_out_in_back`].
/// A full swing overshoots by about `10%`, a half swing by about `5%`.
public const back_overshoot: f32 = 1.70158;

/// Penner's coefficient for [ease-in-out back](nibe_gpu::animation::easing::ease_in_out_back).
/// The factor of `1.525` brings each half swing to about `10%` overshoot.
public const back_in_out_overshoot: f32 = 1.70158 * 1.525;

// Distance from the full-amplitude end is x. Shift by half a turn
// to keep the cosine argument in [-π, π], then undo the sign flip.
@must_use fn wave_f32(x: f32, period: f32) -> f32 {
    let phase = 2.0 * fract(x / period) - 1.0;
    return -exp2(-10.0 * x) * cos(below_pi_f32 * phase);
}

/// Returns Penner's elastic ease-in, oscillating around `0` before rising to `1`.
/// At distance `x = 1 - t` from the end the interior value is
/// `2^(-10x) * cos(2πx / 0.3)`. The period is `0.3`. The curve jumps from
/// `0` to a right limit of `-2^-11` at the start and ends continuously.
/// For continuity at both ends use [ease-in elastic](nibe_gpu::animation::easing::ease_in_elastic).
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_penner_elastic
/// @variant type=f32
@must_use public fn ease_in_penner_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);
    let value = wave_f32(1.0 - s, 0.3);
    return select(value, s, (s == 0.0) | (s == 1.0));
}

/// Returns Penner's elastic ease-out, oscillating around `1` with period
/// `0.3` and interior value `1 - 2^(-10t) * cos(2πt / 0.3)`.
/// The curve starts continuously and jumps from a left limit of
/// `1 + 2^-11` to `1` at the end.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_penner_elastic
/// @variant type=f32
@must_use public fn ease_out_penner_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);
    let value = 1.0 - wave_f32(s, 0.3);
    return select(value, s, (s == 0.0) | (s == 1.0));
}

/// Returns Penner's elastic ease-in-out. Each half uses period `0.45` in
/// its own time (`0.225` in `t`) and half the amplitude of [`ease_in_penner_elastic`].
/// The halves meet continuously at exactly `0.5` with equal slopes.
/// Both ends jump. The interior limits are `d = 2^-11 * cos(4π/9)` at
/// the start and `1 - d` at the end.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_out_penner_elastic
/// @variant type=f32
@must_use public fn ease_in_out_penner_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);
    let mid = 0.5;
    let half = 0.5 * wave_f32(abs(2.0 * s - 1.0), 0.45);
    let value = select(half, 1.0 - half, s > mid);
    return select(value, s, (s == 0.0) | (s == mid) | (s == 1.0));
}

/// Returns [`ease_out_penner_elastic`] followed by [`ease_in_penner_elastic`].
/// Each half has period `0.3` in its own time (`0.15` in `t`) and half
/// amplitude. Both ends are continuous. At `t = 0.5` the result is exactly
/// `0.5`, with left limit `0.5 + 2^-12` and right limit `0.5 - 2^-12`.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_in_penner_elastic
/// @variant type=f32
@must_use public fn ease_out_in_penner_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);
    let mid = 0.5;
    let half = 0.5 * ease_out_penner_elastic_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > mid);
}

// Distance from the full-amplitude end is x. Shift by half a turn
// to keep the cosine argument in [-π, π], then undo the sign flip.
@must_use fn wave_vec2f(x: vec2f, period: f32) -> vec2f {
    let phase = 2.0 * fract(x / period) - 1.0;
    return -exp2(-10.0 * x) * cos(below_pi_f32 * phase);
}

/// Returns Penner's elastic ease-in, oscillating around `0` before rising to `1`.
/// At distance `x = 1 - t` from the end the interior value is
/// `2^(-10x) * cos(2πx / 0.3)`. The period is `0.3`. The curve jumps from
/// `0` to a right limit of `-2^-11` at the start and ends continuously.
/// For continuity at both ends use [ease-in elastic](nibe_gpu::animation::easing::ease_in_elastic).
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_penner_elastic
/// @variant type=vec2f
@must_use public fn ease_in_penner_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let value = wave_vec2f(vec2f(1.0) - s, 0.3);
    return select(value, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns Penner's elastic ease-out, oscillating around `1` with period
/// `0.3` and interior value `1 - 2^(-10t) * cos(2πt / 0.3)`.
/// The curve starts continuously and jumps from a left limit of
/// `1 + 2^-11` to `1` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_penner_elastic
/// @variant type=vec2f
@must_use public fn ease_out_penner_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let value = vec2f(1.0) - wave_vec2f(s, 0.3);
    return select(value, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns Penner's elastic ease-in-out. Each half uses period `0.45` in
/// its own time (`0.225` in `t`) and half the amplitude of [`ease_in_penner_elastic`].
/// The halves meet continuously at exactly `0.5` with equal slopes.
/// Both ends jump. The interior limits are `d = 2^-11 * cos(4π/9)` at
/// the start and `1 - d` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_out_penner_elastic
/// @variant type=vec2f
@must_use public fn ease_in_out_penner_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let mid = vec2f(0.5);
    let half = 0.5 * wave_vec2f(abs(2.0 * s - vec2f(1.0)), 0.45);
    let value = select(half, vec2f(1.0) - half, s > mid);
    return select(value, s, (s == vec2f(0.0)) | (s == mid) | (s == vec2f(1.0)));
}

/// Returns [`ease_out_penner_elastic`] followed by [`ease_in_penner_elastic`].
/// Each half has period `0.3` in its own time (`0.15` in `t`) and half
/// amplitude. Both ends are continuous. At `t = 0.5` the result is exactly
/// `0.5`, with left limit `0.5 + 2^-12` and right limit `0.5 - 2^-12`.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_in_penner_elastic
/// @variant type=vec2f
@must_use public fn ease_out_in_penner_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let mid = vec2f(0.5);
    let half = 0.5 * ease_out_penner_elastic_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > mid);
}

// Distance from the full-amplitude end is x. Shift by half a turn
// to keep the cosine argument in [-π, π], then undo the sign flip.
@must_use fn wave_vec3f(x: vec3f, period: f32) -> vec3f {
    let phase = 2.0 * fract(x / period) - 1.0;
    return -exp2(-10.0 * x) * cos(below_pi_f32 * phase);
}

/// Returns Penner's elastic ease-in, oscillating around `0` before rising to `1`.
/// At distance `x = 1 - t` from the end the interior value is
/// `2^(-10x) * cos(2πx / 0.3)`. The period is `0.3`. The curve jumps from
/// `0` to a right limit of `-2^-11` at the start and ends continuously.
/// For continuity at both ends use [ease-in elastic](nibe_gpu::animation::easing::ease_in_elastic).
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_penner_elastic
/// @variant type=vec3f
@must_use public fn ease_in_penner_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let value = wave_vec3f(vec3f(1.0) - s, 0.3);
    return select(value, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns Penner's elastic ease-out, oscillating around `1` with period
/// `0.3` and interior value `1 - 2^(-10t) * cos(2πt / 0.3)`.
/// The curve starts continuously and jumps from a left limit of
/// `1 + 2^-11` to `1` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_penner_elastic
/// @variant type=vec3f
@must_use public fn ease_out_penner_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let value = vec3f(1.0) - wave_vec3f(s, 0.3);
    return select(value, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns Penner's elastic ease-in-out. Each half uses period `0.45` in
/// its own time (`0.225` in `t`) and half the amplitude of [`ease_in_penner_elastic`].
/// The halves meet continuously at exactly `0.5` with equal slopes.
/// Both ends jump. The interior limits are `d = 2^-11 * cos(4π/9)` at
/// the start and `1 - d` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_out_penner_elastic
/// @variant type=vec3f
@must_use public fn ease_in_out_penner_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let mid = vec3f(0.5);
    let half = 0.5 * wave_vec3f(abs(2.0 * s - vec3f(1.0)), 0.45);
    let value = select(half, vec3f(1.0) - half, s > mid);
    return select(value, s, (s == vec3f(0.0)) | (s == mid) | (s == vec3f(1.0)));
}

/// Returns [`ease_out_penner_elastic`] followed by [`ease_in_penner_elastic`].
/// Each half has period `0.3` in its own time (`0.15` in `t`) and half
/// amplitude. Both ends are continuous. At `t = 0.5` the result is exactly
/// `0.5`, with left limit `0.5 + 2^-12` and right limit `0.5 - 2^-12`.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_in_penner_elastic
/// @variant type=vec3f
@must_use public fn ease_out_in_penner_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let mid = vec3f(0.5);
    let half = 0.5 * ease_out_penner_elastic_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > mid);
}

// Distance from the full-amplitude end is x. Shift by half a turn
// to keep the cosine argument in [-π, π], then undo the sign flip.
@must_use fn wave_vec4f(x: vec4f, period: f32) -> vec4f {
    let phase = 2.0 * fract(x / period) - 1.0;
    return -exp2(-10.0 * x) * cos(below_pi_f32 * phase);
}

/// Returns Penner's elastic ease-in, oscillating around `0` before rising to `1`.
/// At distance `x = 1 - t` from the end the interior value is
/// `2^(-10x) * cos(2πx / 0.3)`. The period is `0.3`. The curve jumps from
/// `0` to a right limit of `-2^-11` at the start and ends continuously.
/// For continuity at both ends use [ease-in elastic](nibe_gpu::animation::easing::ease_in_elastic).
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_penner_elastic
/// @variant type=vec4f
@must_use public fn ease_in_penner_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let value = wave_vec4f(vec4f(1.0) - s, 0.3);
    return select(value, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns Penner's elastic ease-out, oscillating around `1` with period
/// `0.3` and interior value `1 - 2^(-10t) * cos(2πt / 0.3)`.
/// The curve starts continuously and jumps from a left limit of
/// `1 + 2^-11` to `1` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_penner_elastic
/// @variant type=vec4f
@must_use public fn ease_out_penner_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let value = vec4f(1.0) - wave_vec4f(s, 0.3);
    return select(value, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns Penner's elastic ease-in-out. Each half uses period `0.45` in
/// its own time (`0.225` in `t`) and half the amplitude of [`ease_in_penner_elastic`].
/// The halves meet continuously at exactly `0.5` with equal slopes.
/// Both ends jump. The interior limits are `d = 2^-11 * cos(4π/9)` at
/// the start and `1 - d` at the end.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_in_out_penner_elastic
/// @variant type=vec4f
@must_use public fn ease_in_out_penner_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let mid = vec4f(0.5);
    let half = 0.5 * wave_vec4f(abs(2.0 * s - vec4f(1.0)), 0.45);
    let value = select(half, vec4f(1.0) - half, s > mid);
    return select(value, s, (s == vec4f(0.0)) | (s == mid) | (s == vec4f(1.0)));
}

/// Returns [`ease_out_penner_elastic`] followed by [`ease_in_penner_elastic`].
/// Each half has period `0.3` in its own time (`0.15` in `t`) and half
/// amplitude. Both ends are continuous. At `t = 0.5` the result is exactly
/// `0.5`, with left limit `0.5 + 2^-12` and right limit `0.5 - 2^-12`.
///
/// Works on matching components independently.
///
/// Clamps progress `t` to [0, 1] and returns exactly `0` and `1` at the ends.
/// The amplitude and period are fixed. Expect absolute error up to about
/// `5e-4` from WGSL's `cos` and `exp2`.
///
/// @family ease_out_in_penner_elastic
/// @variant type=vec4f
@must_use public fn ease_out_in_penner_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let mid = vec4f(0.5);
    let half = 0.5 * ease_out_penner_elastic_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Requires `0 < power <= 64`. At the midpoint
/// the slope is zero above power `1`, one at `1` and infinite below `1`.
/// Expect absolute error under about `3e-5` from WGSL's `pow`.
///
/// @family ease_out_in
/// @variant type=f32
@must_use public fn ease_out_in_f32(t: f32, power: f32) -> f32 {
    let mid = 0.5;
    let s = saturate(t);
    let x = abs(2.0 * s - 1.0);
    // Avoid pow(0, power) even on lanes whose result will be replaced.
    let half = 0.5 * ease_in_f32(select(x, 1.0, x == 0.0), power);
    let value = select(mid - half, mid + half, s > mid);
    return select(value, s, (s == 0.0) | (s == mid) | (s == 1.0));
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Requires `0 < power <= 64`. At the midpoint
/// the slope is zero above power `1`, one at `1` and infinite below `1`.
/// Expect absolute error under about `3e-5` from WGSL's `pow`.
///
/// @family ease_out_in
/// @variant type=vec2f
@must_use public fn ease_out_in_vec2f(t: vec2f, power: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec2f(1.0));
    // Avoid pow(0, power) even on lanes whose result will be replaced.
    let half = 0.5 * ease_in_vec2f(select(x, vec2f(1.0), x == vec2f(0.0)), power);
    let value = select(mid - half, mid + half, s > mid);
    return select(value, s, (s == vec2f(0.0)) | (s == mid) | (s == vec2f(1.0)));
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Requires `0 < power <= 64`. At the midpoint
/// the slope is zero above power `1`, one at `1` and infinite below `1`.
/// Expect absolute error under about `3e-5` from WGSL's `pow`.
///
/// @family ease_out_in
/// @variant type=vec3f
@must_use public fn ease_out_in_vec3f(t: vec3f, power: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec3f(1.0));
    // Avoid pow(0, power) even on lanes whose result will be replaced.
    let half = 0.5 * ease_in_vec3f(select(x, vec3f(1.0), x == vec3f(0.0)), power);
    let value = select(mid - half, mid + half, s > mid);
    return select(value, s, (s == vec3f(0.0)) | (s == mid) | (s == vec3f(1.0)));
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Requires `0 < power <= 64`. At the midpoint
/// the slope is zero above power `1`, one at `1` and infinite below `1`.
/// Expect absolute error under about `3e-5` from WGSL's `pow`.
///
/// @family ease_out_in
/// @variant type=vec4f
@must_use public fn ease_out_in_vec4f(t: vec4f, power: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec4f(1.0));
    // Avoid pow(0, power) even on lanes whose result will be replaced.
    let half = 0.5 * ease_in_vec4f(select(x, vec4f(1.0), x == vec4f(0.0)), power);
    let value = select(mid - half, mid + half, s > mid);
    return select(value, s, (s == vec4f(0.0)) | (s == mid) | (s == vec4f(1.0)));
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quadratic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quadratic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quadratic
/// @variant type=f32
@must_use public fn ease_out_in_quadratic_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = t;
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_quadratic_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quadratic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quadratic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quadratic
/// @variant type=vec2f
@must_use public fn ease_out_in_quadratic_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_quadratic_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quadratic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quadratic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quadratic
/// @variant type=vec3f
@must_use public fn ease_out_in_quadratic_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_quadratic_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quadratic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quadratic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quadratic
/// @variant type=vec4f
@must_use public fn ease_out_in_quadratic_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_quadratic_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_cubic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_cubic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_cubic
/// @variant type=f32
@must_use public fn ease_out_in_cubic_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = t;
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_cubic_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_cubic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_cubic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_cubic
/// @variant type=vec2f
@must_use public fn ease_out_in_cubic_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_cubic_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_cubic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_cubic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_cubic
/// @variant type=vec3f
@must_use public fn ease_out_in_cubic_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_cubic_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_cubic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_cubic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_cubic
/// @variant type=vec4f
@must_use public fn ease_out_in_cubic_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_cubic_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quartic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quartic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quartic
/// @variant type=f32
@must_use public fn ease_out_in_quartic_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = t;
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_quartic_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quartic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quartic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quartic
/// @variant type=vec2f
@must_use public fn ease_out_in_quartic_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_quartic_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quartic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quartic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quartic
/// @variant type=vec3f
@must_use public fn ease_out_in_quartic_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_quartic_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quartic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quartic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quartic
/// @variant type=vec4f
@must_use public fn ease_out_in_quartic_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_quartic_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quintic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quintic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quintic
/// @variant type=f32
@must_use public fn ease_out_in_quintic_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = t;
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_quintic_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quintic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quintic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quintic
/// @variant type=vec2f
@must_use public fn ease_out_in_quintic_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_quintic_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quintic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quintic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quintic
/// @variant type=vec3f
@must_use public fn ease_out_in_quintic_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_quintic_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_quintic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_quintic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Requires `-4194303.5 <= t <= 4194304`. The polynomial continues
/// outside [0, 1].
/// Expect a few ULP relative to the larger of `0.5` and the power term.
///
/// @family ease_out_in_quintic
/// @variant type=vec4f
@must_use public fn ease_out_in_quintic_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = t;
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_quintic_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_back) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_back), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Positive `overshoot` swings past the midpoint in both directions.
/// Use [`back_overshoot`] for Penner's curve or `0` for cubic easing.
/// Requires `|overshoot| <= 2^24` and `|t| <= 2^22`. The cubic continues
/// outside [0, 1]. Expect a few ULP relative to the largest term.
///
/// @family ease_out_in_back
/// @variant type=f32
@must_use public fn ease_out_in_back_f32(t: f32, overshoot: f32) -> f32 {
    let mid = 0.5;
    let s = t;
    // Pass distance from the nearer end directly. Forming 1 - 2t
    // first can round to 1 and lose the entire overshoot term.
    let half = 0.5 * ease_out_back_f32(2.0 * min(s, 1.0 - s), overshoot);
    return select(half, 1.0 - half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_back) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_back), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Positive `overshoot` swings past the midpoint in both directions.
/// Use [`back_overshoot`] for Penner's curve or `0` for cubic easing.
/// Requires `|overshoot| <= 2^24` and `|t| <= 2^22`. The cubic continues
/// outside [0, 1]. Expect a few ULP relative to the largest term.
///
/// @family ease_out_in_back
/// @variant type=vec2f
@must_use public fn ease_out_in_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = t;
    // Pass distance from the nearer end directly. Forming 1 - 2t
    // first can round to 1 and lose the entire overshoot term.
    let half = 0.5 * ease_out_back_vec2f(2.0 * min(s, vec2f(1.0) - s), overshoot);
    return select(half, vec2f(1.0) - half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_back) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_back), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Positive `overshoot` swings past the midpoint in both directions.
/// Use [`back_overshoot`] for Penner's curve or `0` for cubic easing.
/// Requires `|overshoot| <= 2^24` and `|t| <= 2^22`. The cubic continues
/// outside [0, 1]. Expect a few ULP relative to the largest term.
///
/// @family ease_out_in_back
/// @variant type=vec3f
@must_use public fn ease_out_in_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = t;
    // Pass distance from the nearer end directly. Forming 1 - 2t
    // first can round to 1 and lose the entire overshoot term.
    let half = 0.5 * ease_out_back_vec3f(2.0 * min(s, vec3f(1.0) - s), overshoot);
    return select(half, vec3f(1.0) - half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_back) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_back), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Positive `overshoot` swings past the midpoint in both directions.
/// Use [`back_overshoot`] for Penner's curve or `0` for cubic easing.
/// Requires `|overshoot| <= 2^24` and `|t| <= 2^22`. The cubic continues
/// outside [0, 1]. Expect a few ULP relative to the largest term.
///
/// @family ease_out_in_back
/// @variant type=vec4f
@must_use public fn ease_out_in_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = t;
    // Pass distance from the nearer end directly. Forming 1 - 2t
    // first can round to 1 and lose the entire overshoot term.
    let half = 0.5 * ease_out_back_vec4f(2.0 * min(s, vec4f(1.0) - s), overshoot);
    return select(half, vec4f(1.0) - half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_exponential) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_exponential), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1.5e-6`. Rescaling the exponential removes the jump at the midpoint.
///
/// @family ease_out_in_exponential
/// @variant type=f32
@must_use public fn ease_out_in_exponential_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = saturate(t);
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_exponential_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_exponential) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_exponential), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1.5e-6`. Rescaling the exponential removes the jump at the midpoint.
///
/// @family ease_out_in_exponential
/// @variant type=vec2f
@must_use public fn ease_out_in_exponential_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_exponential_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_exponential) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_exponential), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1.5e-6`. Rescaling the exponential removes the jump at the midpoint.
///
/// @family ease_out_in_exponential
/// @variant type=vec3f
@must_use public fn ease_out_in_exponential_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_exponential_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_exponential) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_exponential), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1.5e-6`. Rescaling the exponential removes the jump at the midpoint.
///
/// @family ease_out_in_exponential
/// @variant type=vec4f
@must_use public fn ease_out_in_exponential_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_exponential_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_bounce) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_bounce), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1e-6`. The slope changes abruptly at each rebound.
///
/// @family ease_out_in_bounce
/// @variant type=f32
@must_use public fn ease_out_in_bounce_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = saturate(t);
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_bounce_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_bounce) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_bounce), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1e-6`. The slope changes abruptly at each rebound.
///
/// @family ease_out_in_bounce
/// @variant type=vec2f
@must_use public fn ease_out_in_bounce_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_bounce_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_bounce) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_bounce), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1e-6`. The slope changes abruptly at each rebound.
///
/// @family ease_out_in_bounce
/// @variant type=vec3f
@must_use public fn ease_out_in_bounce_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_bounce_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_bounce) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_bounce), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `1e-6`. The slope changes abruptly at each rebound.
///
/// @family ease_out_in_bounce
/// @variant type=vec4f
@must_use public fn ease_out_in_bounce_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_bounce_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_elastic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_elastic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `2.5e-4`. Each half makes `3.25` oscillations (period `2/13` in `t`).
///
/// @family ease_out_in_elastic
/// @variant type=f32
@must_use public fn ease_out_in_elastic_f32(t: f32) -> f32 {
    let mid = 0.5;
    let s = saturate(t);
    let x = abs(2.0 * s - 1.0);
    let half = 0.5 * ease_in_elastic_f32(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_elastic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_elastic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `2.5e-4`. Each half makes `3.25` oscillations (period `2/13` in `t`).
///
/// @family ease_out_in_elastic
/// @variant type=vec2f
@must_use public fn ease_out_in_elastic_vec2f(t: vec2f) -> vec2f {
    let mid = vec2f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec2f(1.0));
    let half = 0.5 * ease_in_elastic_vec2f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_elastic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_elastic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `2.5e-4`. Each half makes `3.25` oscillations (period `2/13` in `t`).
///
/// @family ease_out_in_elastic
/// @variant type=vec3f
@must_use public fn ease_out_in_elastic_vec3f(t: vec3f) -> vec3f {
    let mid = vec3f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec3f(1.0));
    let half = 0.5 * ease_in_elastic_vec3f(x);
    return select(mid - half, mid + half, s > mid);
}

/// Returns [ease-out](nibe_gpu::animation::easing::ease_out_elastic) followed
/// by [ease-in](nibe_gpu::animation::easing::ease_in_elastic), each at half
/// height over half the duration. The halves meet continuously at `t = 0.5`.
///
/// Works on matching components independently.
///
/// Progress `t` gives exactly `0`, `0.5` and `1` at those three values.
/// Clamps `t` to [0, 1]. Expect absolute error up to about
/// `2.5e-4`. Each half makes `3.25` oscillations (period `2/13` in `t`).
///
/// @family ease_out_in_elastic
/// @variant type=vec4f
@must_use public fn ease_out_in_elastic_vec4f(t: vec4f) -> vec4f {
    let mid = vec4f(0.5);
    let s = saturate(t);
    let x = abs(2.0 * s - vec4f(1.0));
    let half = 0.5 * ease_in_elastic_vec4f(x);
    return select(mid - half, mid + half, s > mid);
}
