// Generated from src/shaders/animation/easing.wesl.j2. Do not edit.
//! Easing curves that control animation progress.
//!
//! - [`ease_in`], [`ease_out`] and [`ease_in_out`] are easing curves that raise
//!   the animation progress to a power: the higher the power, the slower the
//!   start, the end, or both.
//! - [`ease_in_quadratic`], [`ease_in_cubic`], [`ease_in_quartic`] and
//!   [`ease_in_quintic`], with their `ease_out_` and `ease_in_out_` forms, are
//!   the same curves for a fixed power, computed by multiplication and exact at
//!   the ends.
//! - [`ease_in_back`], [`ease_out_back`] and [`ease_in_out_back`] are easing
//!   curves that overshoot: they pull back below `0` before starting, run past
//!   `1` before settling, or both.
//! - [`ease_in_exponential`], [`ease_out_exponential`] and
//!   [`ease_in_out_exponential`] are exponential easing curves, which change
//!   speed more sharply than the power curves.
//! - [`ease_in_elastic`], [`ease_out_elastic`] and [`ease_in_out_elastic`] are
//!   easing curves that swing back and forth like a spring, around `0` before
//!   starting or around `1` before settling.
//! - [`ease_in_bounce`], [`ease_out_bounce`] and [`ease_in_out_bounce`] are
//!   easing curves that bounce like a dropped ball, off `0` before starting or
//!   off `1` before settling.
//!
//! The easing curves map progress `t` from 0 to 1 onto a value that also runs
//! from 0 to 1, apart from the overshoot of the back and elastic curves.

import nibe_gpu::math::consts::below_pi_f32;

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=f32
@must_use public fn ease_in_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is [`ease_in`] turned upside down and reversed in
/// time.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=f32
@must_use public fn ease_out_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return 1.0 - pow(1.0 - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in`] over the first half, compressed to end at
/// `0.5`, and [`ease_out`] over the second half.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=f32
@must_use public fn ease_in_out_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, 1.0 - s), power);
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec2f
@must_use public fn ease_in_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is [`ease_in`] turned upside down and reversed in
/// time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec2f
@must_use public fn ease_out_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec2f(1.0) - pow(vec2f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in`] over the first half, compressed to end at
/// `0.5`, and [`ease_out`] over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec2f
@must_use public fn ease_in_out_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec2f(1.0) - s), power);
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec3f
@must_use public fn ease_in_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is [`ease_in`] turned upside down and reversed in
/// time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec3f
@must_use public fn ease_out_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec3f(1.0) - pow(vec3f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in`] over the first half, compressed to end at
/// `0.5`, and [`ease_out`] over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec3f
@must_use public fn ease_in_out_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec3f(1.0) - s), power);
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec4f
@must_use public fn ease_in_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is [`ease_in`] turned upside down and reversed in
/// time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec4f
@must_use public fn ease_out_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec4f(1.0) - pow(vec4f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in`] over the first half, compressed to end at
/// `0.5`, and [`ease_out`] over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` approximate `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec4f
@must_use public fn ease_in_out_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec4f(1.0) - s), power);
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as [`ease_in`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=f32
@must_use public fn ease_in_quadratic_f32(t: f32) -> f32 {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quadratic`] turned upside down and
/// reversed in time.
///
/// Follows the same curve as [`ease_out`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=f32
@must_use public fn ease_out_quadratic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quadratic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quadratic`] over the second half.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `2`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=f32
@must_use public fn ease_in_out_quadratic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * (x * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec2f
@must_use public fn ease_in_quadratic_vec2f(t: vec2f) -> vec2f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quadratic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec2f
@must_use public fn ease_out_quadratic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quadratic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quadratic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `2`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec2f
@must_use public fn ease_in_out_quadratic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec3f
@must_use public fn ease_in_quadratic_vec3f(t: vec3f) -> vec3f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quadratic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec3f
@must_use public fn ease_out_quadratic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quadratic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quadratic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `2`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec3f
@must_use public fn ease_in_out_quadratic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec4f
@must_use public fn ease_in_quadratic_vec4f(t: vec4f) -> vec4f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quadratic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `2`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec4f
@must_use public fn ease_out_quadratic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quadratic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quadratic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `2`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec4f
@must_use public fn ease_in_out_quadratic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as [`ease_in`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=f32
@must_use public fn ease_in_cubic_f32(t: f32) -> f32 {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_cubic`] turned upside down and
/// reversed in time.
///
/// Follows the same curve as [`ease_out`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=f32
@must_use public fn ease_out_cubic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_cubic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_cubic`] over the second half.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `3`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=f32
@must_use public fn ease_in_out_cubic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * (x * x * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec2f
@must_use public fn ease_in_cubic_vec2f(t: vec2f) -> vec2f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_cubic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec2f
@must_use public fn ease_out_cubic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_cubic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_cubic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `3`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec2f
@must_use public fn ease_in_out_cubic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec3f
@must_use public fn ease_in_cubic_vec3f(t: vec3f) -> vec3f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_cubic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec3f
@must_use public fn ease_out_cubic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_cubic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_cubic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `3`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec3f
@must_use public fn ease_in_out_cubic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec4f
@must_use public fn ease_in_cubic_vec4f(t: vec4f) -> vec4f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_cubic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `3`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec4f
@must_use public fn ease_out_cubic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_cubic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_cubic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `3`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec4f
@must_use public fn ease_in_out_cubic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as [`ease_in`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=f32
@must_use public fn ease_in_quartic_f32(t: f32) -> f32 {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quartic`] turned upside down and
/// reversed in time.
///
/// Follows the same curve as [`ease_out`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=f32
@must_use public fn ease_out_quartic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quartic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quartic`] over the second half.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `4`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=f32
@must_use public fn ease_in_out_quartic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec2f
@must_use public fn ease_in_quartic_vec2f(t: vec2f) -> vec2f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quartic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec2f
@must_use public fn ease_out_quartic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quartic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quartic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `4`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec2f
@must_use public fn ease_in_out_quartic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec3f
@must_use public fn ease_in_quartic_vec3f(t: vec3f) -> vec3f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quartic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec3f
@must_use public fn ease_out_quartic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quartic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quartic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `4`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec3f
@must_use public fn ease_in_out_quartic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec4f
@must_use public fn ease_in_quartic_vec4f(t: vec4f) -> vec4f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quartic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `4`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec4f
@must_use public fn ease_out_quartic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quartic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quartic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `4`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec4f
@must_use public fn ease_in_out_quartic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as [`ease_in`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=f32
@must_use public fn ease_in_quintic_f32(t: f32) -> f32 {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quintic`] turned upside down and
/// reversed in time.
///
/// Follows the same curve as [`ease_out`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=f32
@must_use public fn ease_out_quintic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quintic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quintic`] over the second half.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `5`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=f32
@must_use public fn ease_in_out_quintic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec2f
@must_use public fn ease_in_quintic_vec2f(t: vec2f) -> vec2f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quintic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec2f
@must_use public fn ease_out_quintic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quintic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quintic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `5`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec2f
@must_use public fn ease_in_out_quintic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec3f
@must_use public fn ease_in_quintic_vec3f(t: vec3f) -> vec3f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quintic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec3f
@must_use public fn ease_out_quintic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quintic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quintic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `5`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec3f
@must_use public fn ease_in_out_quintic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_in`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec4f
@must_use public fn ease_in_quintic_vec4f(t: vec4f) -> vec4f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is [`ease_in_quintic`] turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as [`ease_out`] with power `5`, computed by
/// multiplication.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec4f
@must_use public fn ease_out_quintic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: [`ease_in_quintic`] over the first half, compressed
/// to end at `0.5`, and [`ease_out_quintic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// [`ease_in_out`] with power `5`, computed by multiplication.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec4f
@must_use public fn ease_in_out_quintic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=f32
@must_use public fn ease_in_back_f32(t: f32, overshoot: f32) -> f32 {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - 1.0));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// [`ease_in_back`] turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=f32
@must_use public fn ease_out_back_f32(t: f32, overshoot: f32) -> f32 {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - 1.0;
    return 1.0 + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: [`ease_in_back`] over the
/// first half, compressed to end at `0.5`, and [`ease_out_back`] over the
/// second half.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=f32
@must_use public fn ease_in_out_back_f32(t: f32, overshoot: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_f32(2.0 * min(t, 1.0 - t), overshoot);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec2f
@must_use public fn ease_in_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec2f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// [`ease_in_back`] turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec2f
@must_use public fn ease_out_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec2f(1.0);
    return vec2f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: [`ease_in_back`] over the
/// first half, compressed to end at `0.5`, and [`ease_out_back`] over the
/// second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec2f
@must_use public fn ease_in_out_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec2f(2.0 * min(t, vec2f(1.0) - t), overshoot);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec3f
@must_use public fn ease_in_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec3f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// [`ease_in_back`] turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec3f
@must_use public fn ease_out_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec3f(1.0);
    return vec3f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: [`ease_in_back`] over the
/// first half, compressed to end at `0.5`, and [`ease_out_back`] over the
/// second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec3f
@must_use public fn ease_in_out_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec3f(2.0 * min(t, vec3f(1.0) - t), overshoot);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec4f
@must_use public fn ease_in_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec4f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// [`ease_in_back`] turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec4f
@must_use public fn ease_out_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec4f(1.0);
    return vec4f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: [`ease_in_back`] over the
/// first half, compressed to end at `0.5`, and [`ease_out_back`] over the
/// second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec4f
@must_use public fn ease_in_out_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec4f(2.0 * min(t, vec4f(1.0) - t), overshoot);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=f32
@must_use public fn ease_in_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: [`ease_in_elastic`] turned upside down
/// and reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=f32
@must_use public fn ease_out_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: [`ease_in_elastic`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_elastic`] over the second half.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=f32
@must_use public fn ease_in_out_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec2f
@must_use public fn ease_in_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: [`ease_in_elastic`] turned upside down
/// and reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec2f
@must_use public fn ease_out_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: [`ease_in_elastic`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_elastic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec2f
@must_use public fn ease_in_out_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec3f
@must_use public fn ease_in_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: [`ease_in_elastic`] turned upside down
/// and reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec3f
@must_use public fn ease_out_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: [`ease_in_elastic`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_elastic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec3f
@must_use public fn ease_in_out_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec4f
@must_use public fn ease_in_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: [`ease_in_elastic`] turned upside down
/// and reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec4f
@must_use public fn ease_out_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: [`ease_in_elastic`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_elastic`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec4f
@must_use public fn ease_in_out_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=f32
@must_use public fn ease_out_bounce_f32(t: f32) -> f32 {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(select(select(2.625, 2.25, x < 2.5), 1.5, x < 2.0), 0.0, x < 1.0);
    let low = select(select(select(0.984375, 0.9375, x < 2.5), 0.75, x < 2.0), 0.0, x < 1.0);
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: [`ease_out_bounce`] turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=f32
@must_use public fn ease_in_bounce_f32(t: f32) -> f32 {
    return 1.0 - ease_out_bounce_f32(1.0 - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: [`ease_in_bounce`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_bounce`] over the second half.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=f32
@must_use public fn ease_in_out_bounce_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec2f
@must_use public fn ease_out_bounce_vec2f(t: vec2f) -> vec2f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec2f(2.625), vec2f(2.25), x < vec2f(2.5)), vec2f(1.5), x < vec2f(2.0)),
            vec2f(0.0),
            x < vec2f(1.0),
        );
    let low = select(
            select(
                select(vec2f(0.984375), vec2f(0.9375), x < vec2f(2.5)),
                vec2f(0.75),
                x < vec2f(2.0),
            ),
            vec2f(0.0),
            x < vec2f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: [`ease_out_bounce`] turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec2f
@must_use public fn ease_in_bounce_vec2f(t: vec2f) -> vec2f {
    return vec2f(1.0) - ease_out_bounce_vec2f(vec2f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: [`ease_in_bounce`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_bounce`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec2f
@must_use public fn ease_in_out_bounce_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec3f
@must_use public fn ease_out_bounce_vec3f(t: vec3f) -> vec3f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec3f(2.625), vec3f(2.25), x < vec3f(2.5)), vec3f(1.5), x < vec3f(2.0)),
            vec3f(0.0),
            x < vec3f(1.0),
        );
    let low = select(
            select(
                select(vec3f(0.984375), vec3f(0.9375), x < vec3f(2.5)),
                vec3f(0.75),
                x < vec3f(2.0),
            ),
            vec3f(0.0),
            x < vec3f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: [`ease_out_bounce`] turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec3f
@must_use public fn ease_in_bounce_vec3f(t: vec3f) -> vec3f {
    return vec3f(1.0) - ease_out_bounce_vec3f(vec3f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: [`ease_in_bounce`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_bounce`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec3f
@must_use public fn ease_in_out_bounce_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec4f
@must_use public fn ease_out_bounce_vec4f(t: vec4f) -> vec4f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec4f(2.625), vec4f(2.25), x < vec4f(2.5)), vec4f(1.5), x < vec4f(2.0)),
            vec4f(0.0),
            x < vec4f(1.0),
        );
    let low = select(
            select(
                select(vec4f(0.984375), vec4f(0.9375), x < vec4f(2.5)),
                vec4f(0.75),
                x < vec4f(2.0),
            ),
            vec4f(0.0),
            x < vec4f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: [`ease_out_bounce`] turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec4f
@must_use public fn ease_in_bounce_vec4f(t: vec4f) -> vec4f {
    return vec4f(1.0) - ease_out_bounce_vec4f(vec4f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: [`ease_in_bounce`] over the first half,
/// compressed to end at `0.5`, and [`ease_out_bounce`] over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec4f
@must_use public fn ease_in_out_bounce_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=f32
@must_use public fn ease_in_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: [`ease_in_exponential`] turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=f32
@must_use public fn ease_out_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: [`ease_in_exponential`] over the first
/// half, compressed to end at `0.5`, and [`ease_out_exponential`] over the
/// second half.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=f32
@must_use public fn ease_in_out_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec2f
@must_use public fn ease_in_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: [`ease_in_exponential`] turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec2f
@must_use public fn ease_out_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: [`ease_in_exponential`] over the first
/// half, compressed to end at `0.5`, and [`ease_out_exponential`] over the
/// second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec2f
@must_use public fn ease_in_out_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec3f
@must_use public fn ease_in_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: [`ease_in_exponential`] turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec3f
@must_use public fn ease_out_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: [`ease_in_exponential`] over the first
/// half, compressed to end at `0.5`, and [`ease_out_exponential`] over the
/// second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec3f
@must_use public fn ease_in_out_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec4f
@must_use public fn ease_in_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: [`ease_in_exponential`] turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec4f
@must_use public fn ease_out_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: [`ease_in_exponential`] over the first
/// half, compressed to end at `0.5`, and [`ease_out_exponential`] over the
/// second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec4f
@must_use public fn ease_in_out_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}
