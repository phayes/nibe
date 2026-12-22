// Generated from src/shaders/math/float/periodic.wesl.j2. Do not edit.
//! Keep an angle, animation time or other repeating value within one cycle.
//!
//! Use [`wrap_to_period`] with the length of one cycle as the period. For
//! example, a turn is 360 degrees, so 370 degrees wraps to 10 degrees.
//!
//! For texture coordinates that repeat every unit, see
//! [`repeat_uv`](nibe_gpu::sampling::texel::repeat_uv). For integer inputs,
//! see [`rem_euclid`](nibe_gpu::math::integer::division::rem_euclid).
//!
//! As a running total grows, an `f32` can lose track of small changes.
//! For a looping animation, wrap the time after each step and save the
//! result for the next frame.
//!
//! ```wesl
//! import nibe_gpu::math::float::periodic::wrap_to_period_f32;
//!
//! // Advance by the time elapsed since the last frame, scaled by the rate.
//! fn advance(phase: f32, rate: f32, dt: f32, period: f32) -> f32 {
//!     return wrap_to_period_f32(phase + rate * dt, period);
//! }
//! ```

// Provenance: original Nibe code.

// Accuracy within 2^20 periods of zero.
//
// Let `v = |value|`, `p = period` and `u = 2^-23`. Rounding up or down
// changes a number by at most `u` times its magnitude.
//
// First, count whole periods. At most 2^20 periods from zero, adjacent
// `f32` quotients are at most 1/8 apart. WGSL allows division to miss by
// 2.5 such steps, or 0.3125. Multiplying by a rounded reciprocal also
// gives an error below 0.5, since `2^20 * ((1 + 2.5u)(1 + u) - 1) < 0.5`.
//
// Rounding the quotient to an integer adds at most 0.5. The count is
// therefore off by less than one and is exact for whole multiples.
// Write `product = count * p`. The exact remainder `value - product` lies
// strictly between `-p` and `p`, so one addition of `p` covers a negative
// remainder.
//
// Next, bound the rounding error. The product has magnitude at most
// `v + p`. Allow for rounding it separately even when `fma` could round
// just once. If we add `p`, the compiler can combine any two terms first.
// Before rounding, the three possible first sums have these magnitudes.
//
// - `value - product` is smaller than `p` in magnitude.
// - `value + p` has magnitude at most `v + p`.
// - `p - product` also has magnitude at most `v + p`. For positive `value`,
//   the count is at least one when we add `p`, so one period cancels.
//   For negative `value` with a negative remainder, the product has
//   magnitude at most `v`.
//
// The final sum has magnitude at most `p`. On exact operands, rounding the
// product and both sums would cost at most `u * (2v + 3p)` in total.
//
// Each later operation can also round the errors it inherits. The product
// error passes through at most two sums and the first sum's error through
// one. This adds at most `u * (v + p) * ((1 + u)^2 - 1 + u)`, less than
// `u * p / 2` since `v <= 2^20 * p`. Together these errors stay below
// `2^-22 * (v + 2p)`.
//
// Rounding never reverses the order of two numbers, and `value` is itself an
// `f32`. Rounding the product can therefore turn a small remainder into zero,
// but can't change its sign. If a negative remainder becomes zero, the result
// is zero, and the product's error bound covers the difference.
//
// Finally, clamp to the range. In every other case the exact sum is in range,
// so clamping moves the result closer to that sum or leaves it within `u * p`
// of it, the maximum gap from `p` to the preceding `f32`.
//
// Two cases are exact in every order. For an exact multiple, the count
// is correct, the product equals `value` and the remainder is zero.
// No period is added. For integer inputs with `v + p <= 2^24`, the
// product and every sum above are integers of magnitude at most 2^24.
// All fit exactly in an `f32`.

/// Returns the position of `value` within a repeating cycle of length `period`.
/// For a period of 10, 23 wraps to 3 and -1 wraps to 9.
///
/// `period` must be positive. The result is always at least zero and less
/// than `period`. A value already in this range stays unchanged.
///
/// Zero and `period` mark the same point on the cycle. Near that point, even
/// a small rounding error can put the result at the other end of the range.
///
/// A tiny negative `value` stays at the end of the cycle. If adding
/// `period` would round up to `period`, the result is the largest `f32`
/// below `period` instead of zero.
///
/// Within 2^20 periods of zero, these guarantees hold in every evaluation
/// order.
///
/// - Exact multiples of `period` wrap to zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result is exact.
/// - Otherwise, the shortest distance around the cycle from the result to
///   the exact answer is at most
///   $`2^{-22} (|\mathrm{value}| + 2 \cdot \mathrm{period})`$.
///
/// The error can reach about 0.00024 periods at 1,000 periods from zero
/// and a quarter of a period at 2^20 periods from zero. Farther out, the
/// result may be anywhere in the range.
///
/// @family wrap_to_period
/// @variant type=f32
@must_use public fn wrap_to_period_f32(value: f32, period: f32) -> f32 {
    // Subtract the nearest multiple of `period` and add one period if the
    // remainder is negative. Using `fma` is a precaution against regrouping
    // the subtraction with the caller's arithmetic. WGSL allows the compiler
    // to regroup it anyway and allows `fma` to round once or twice.
    let remainder = fma(-period, round(value / period), value);
    let shifted = select(remainder, remainder + period, remainder < 0.0);

    // Adding a period to a tiny negative remainder can round up to `period`.
    // For a positive `f32`, decrementing its bit pattern gives the next
    // smaller value. Use it as the upper limit even for very distant inputs.
    let below_period = bitcast<f32>(bitcast<u32>(period) - 1u);
    let wrapped = clamp(shifted, 0.0, below_period);

    // Keep the original value in range to avoid losing its last bit when
    // subtracting and adding back a period.
    let in_range = (value >= 0.0) & (value < period);
    return select(wrapped, value, in_range);
}

/// Returns the position of `value` within a repeating cycle of length `period`.
/// For a period of 10, 23 wraps to 3 and -1 wraps to 9.
///
/// Wraps each component using the matching component of `period`.
///
/// `period` must be positive. The result is always at least zero and less
/// than `period`. A value already in this range stays unchanged.
///
/// Zero and `period` mark the same point on the cycle. Near that point, even
/// a small rounding error can put the result at the other end of the range.
///
/// A tiny negative `value` stays at the end of the cycle. If adding
/// `period` would round up to `period`, the result is the largest `f32`
/// below `period` instead of zero.
///
/// Within 2^20 periods of zero, these guarantees hold in every evaluation
/// order.
///
/// - Exact multiples of `period` wrap to zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result is exact.
/// - Otherwise, the shortest distance around the cycle from the result to
///   the exact answer is at most
///   $`2^{-22} (|\mathrm{value}| + 2 \cdot \mathrm{period})`$.
///
/// The error can reach about 0.00024 periods at 1,000 periods from zero
/// and a quarter of a period at 2^20 periods from zero. Farther out, the
/// result may be anywhere in the range.
///
/// @family wrap_to_period
/// @variant type=vec2f
@must_use public fn wrap_to_period_vec2f(value: vec2f, period: vec2f) -> vec2f {
    // Subtract the nearest multiple of `period` and add one period if the
    // remainder is negative. Using `fma` is a precaution against regrouping
    // the subtraction with the caller's arithmetic. WGSL allows the compiler
    // to regroup it anyway and allows `fma` to round once or twice.
    let remainder = fma(-period, round(value / period), value);
    let shifted = select(remainder, remainder + period, remainder < vec2f(0.0));

    // Adding a period to a tiny negative remainder can round up to `period`.
    // For a positive `f32`, decrementing its bit pattern gives the next
    // smaller value. Use it as the upper limit even for very distant inputs.
    let below_period = bitcast<vec2f>(bitcast<vec2u>(period) - 1u);
    let wrapped = clamp(shifted, vec2f(0.0), below_period);

    // Keep the original value in range to avoid losing its last bit when
    // subtracting and adding back a period.
    let in_range = (value >= vec2f(0.0)) & (value < period);
    return select(wrapped, value, in_range);
}

/// Returns the position of `value` within a repeating cycle of length `period`.
/// For a period of 10, 23 wraps to 3 and -1 wraps to 9.
///
/// Wraps each component using the matching component of `period`.
///
/// `period` must be positive. The result is always at least zero and less
/// than `period`. A value already in this range stays unchanged.
///
/// Zero and `period` mark the same point on the cycle. Near that point, even
/// a small rounding error can put the result at the other end of the range.
///
/// A tiny negative `value` stays at the end of the cycle. If adding
/// `period` would round up to `period`, the result is the largest `f32`
/// below `period` instead of zero.
///
/// Within 2^20 periods of zero, these guarantees hold in every evaluation
/// order.
///
/// - Exact multiples of `period` wrap to zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result is exact.
/// - Otherwise, the shortest distance around the cycle from the result to
///   the exact answer is at most
///   $`2^{-22} (|\mathrm{value}| + 2 \cdot \mathrm{period})`$.
///
/// The error can reach about 0.00024 periods at 1,000 periods from zero
/// and a quarter of a period at 2^20 periods from zero. Farther out, the
/// result may be anywhere in the range.
///
/// @family wrap_to_period
/// @variant type=vec3f
@must_use public fn wrap_to_period_vec3f(value: vec3f, period: vec3f) -> vec3f {
    // Subtract the nearest multiple of `period` and add one period if the
    // remainder is negative. Using `fma` is a precaution against regrouping
    // the subtraction with the caller's arithmetic. WGSL allows the compiler
    // to regroup it anyway and allows `fma` to round once or twice.
    let remainder = fma(-period, round(value / period), value);
    let shifted = select(remainder, remainder + period, remainder < vec3f(0.0));

    // Adding a period to a tiny negative remainder can round up to `period`.
    // For a positive `f32`, decrementing its bit pattern gives the next
    // smaller value. Use it as the upper limit even for very distant inputs.
    let below_period = bitcast<vec3f>(bitcast<vec3u>(period) - 1u);
    let wrapped = clamp(shifted, vec3f(0.0), below_period);

    // Keep the original value in range to avoid losing its last bit when
    // subtracting and adding back a period.
    let in_range = (value >= vec3f(0.0)) & (value < period);
    return select(wrapped, value, in_range);
}

/// Returns the position of `value` within a repeating cycle of length `period`.
/// For a period of 10, 23 wraps to 3 and -1 wraps to 9.
///
/// Wraps each component using the matching component of `period`.
///
/// `period` must be positive. The result is always at least zero and less
/// than `period`. A value already in this range stays unchanged.
///
/// Zero and `period` mark the same point on the cycle. Near that point, even
/// a small rounding error can put the result at the other end of the range.
///
/// A tiny negative `value` stays at the end of the cycle. If adding
/// `period` would round up to `period`, the result is the largest `f32`
/// below `period` instead of zero.
///
/// Within 2^20 periods of zero, these guarantees hold in every evaluation
/// order.
///
/// - Exact multiples of `period` wrap to zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result is exact.
/// - Otherwise, the shortest distance around the cycle from the result to
///   the exact answer is at most
///   $`2^{-22} (|\mathrm{value}| + 2 \cdot \mathrm{period})`$.
///
/// The error can reach about 0.00024 periods at 1,000 periods from zero
/// and a quarter of a period at 2^20 periods from zero. Farther out, the
/// result may be anywhere in the range.
///
/// @family wrap_to_period
/// @variant type=vec4f
@must_use public fn wrap_to_period_vec4f(value: vec4f, period: vec4f) -> vec4f {
    // Subtract the nearest multiple of `period` and add one period if the
    // remainder is negative. Using `fma` is a precaution against regrouping
    // the subtraction with the caller's arithmetic. WGSL allows the compiler
    // to regroup it anyway and allows `fma` to round once or twice.
    let remainder = fma(-period, round(value / period), value);
    let shifted = select(remainder, remainder + period, remainder < vec4f(0.0));

    // Adding a period to a tiny negative remainder can round up to `period`.
    // For a positive `f32`, decrementing its bit pattern gives the next
    // smaller value. Use it as the upper limit even for very distant inputs.
    let below_period = bitcast<vec4f>(bitcast<vec4u>(period) - 1u);
    let wrapped = clamp(shifted, vec4f(0.0), below_period);

    // Keep the original value in range to avoid losing its last bit when
    // subtracting and adding back a period.
    let in_range = (value >= vec4f(0.0)) & (value < period);
    return select(wrapped, value, in_range);
}
