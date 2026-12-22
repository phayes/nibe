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
//!
//! ### Choosing a period
//!
//! Every function in this module uses the period stored in an `f32`.
//! An `f32` rounds 2π radians slightly. Over 1,000 turns, that error
//! adds up to about 0.00017 radians. To avoid this drift, use a period
//! that an `f32` stores exactly, such as 360 degrees or 1 turn.
//!
//! ### Differences and movements
//!
//! To find the shortest way to turn, subtract the starting angle from the
//! target angle and pass the difference to [`wrap_to_period_centred`]. For
//! example, going from 350 degrees to 10 degrees gives a difference of -340
//! degrees. With a period of 360 degrees, that becomes a turn of +20 degrees.
//!
//! Keep both angles or positions wrapped with [`wrap_to_period`].
//! Subtracting large values can lose precision because the difference
//! is rounded before it reaches [`wrap_to_period_centred`].
//!
//! For a repeating position, remove whole cycles from the movement before
//! adding it to the position. Use [`wrap_to_period_centred`] for the movement
//! so small negative steps keep their precision. Using [`wrap_to_period`]
//! on a small negative step would turn it into almost a full cycle, where
//! an `f32` can lose the last digits of the step.
//!
//! ```wesl
//! import nibe_gpu::math::float::periodic::{
//!     wrap_to_period_centred_f32,
//!     wrap_to_period_f32,
//! };
//!
//! // Shorten the step, then wrap the new position.
//! fn move_position(position: f32, movement: f32, period: f32) -> f32 {
//!     let step = wrap_to_period_centred_f32(movement, period);
//!     return wrap_to_period_f32(position + step, period);
//! }
//! ```

// Provenance: original Nibe code.

// Accuracy of `wrap_to_period` within 2^20 periods of zero.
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
/// below `period` instead of zero. Use [`wrap_to_period_centred`] to shorten a
/// movement while preserving small steps in either direction.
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
/// below `period` instead of zero. Use [`wrap_to_period_centred`] to shorten a
/// movement while preserving small steps in either direction.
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
/// below `period` instead of zero. Use [`wrap_to_period_centred`] to shorten a
/// movement while preserving small steps in either direction.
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
/// below `period` instead of zero. Use [`wrap_to_period_centred`] to shorten a
/// movement while preserving small steps in either direction.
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

// Accuracy of `wrap_to_period_centred` within 2^20 periods of zero.
//
// Let `v = |value|`, `p = period` and `u = 2^-23`. Separate the choice of
// how many periods to subtract from the error in subtracting them.
//
// Choosing the count. Direct division can miss by 2.5 ULPs (steps between
// adjacent floats), at most `2.5u * v / p`. If the compiler divides 1 by
// `p` first, allow another rounding step for the multiplication. In either
// case the quotient error is at most `((1 + 2.5u)(1 + u) - 1) * v / p`.
// This is at most `3.6u * v / p <= 0.45`, so an exact multiple always
// gives the correct integer count. For `v <= 0.4999p`, even the largest
// possible quotient magnitude is below 0.5. Subtracting zero leaves
// `value` unchanged.
//
// Rounding the quotient to an integer adds at most 0.5 to the error.
// For the chosen count, the exact remainder `r = value - count * p`
// therefore satisfies `|r| <= p / 2 + 3.6u * v <= 0.95p`.
//
// Subtracting the periods. If `fma` rounds the product separately, its
// error is at most `E = u * (v + |r|)` because `count * p = value - r`.
// The subtraction then rounds a number of magnitude at most `|r| + E`.
// With either one or two roundings, in either direction, the total error
// relative to `r` is at most
//
//     E + u * (|r| + E) = u * (v + 2|r| + E) < u * (v + 2.1p).
//
// Here `u * v <= p / 8`, so `E <= p / 8 + 0.95u * p < 0.2p`. Adding the
// bound on `|r|` gives a result of magnitude at most
// `p / 2 + u * (4.6v + 2.1p)`. Both bounds fit the public guarantees.
//
// For exact multiples the product equals `value`, so subtraction gives
// zero exactly. For integer inputs with `v + p <= 2^24`, both the product
// and `r` are integers of magnitude at most 2^24. Both fit in an `f32`
// without rounding, even if either neighbouring count can be chosen.

/// Returns the signed distance from the nearest multiple of `period` to
/// `value`, subject to rounding near halfway. With a period of 10, 23 is
/// 3 past 20 and 27 is 3 short of 30, so the results are 3 and -3.
///
/// To find the shortest signed step between two positions on a cycle,
/// pass the target minus the starting position as `value`. To wrap a
/// position into the range from zero up to but excluding `period`, use
/// [`wrap_to_period`].
///
/// `period` must be positive. Keep `value` within 2^20 periods of zero.
/// Beyond that limit the result can be many periods from zero.
///
/// The following guarantees hold in every evaluation order.
///
/// The result is at most half a period from zero in either direction,
/// apart from a possible overshoot of up to
/// $`5 \cdot 2^{-23} (|\mathrm{value}| + \mathrm{period})`$. At 1,000 periods
/// from zero, this allowance is about 0.0006 periods. If `value` is halfway
/// between two multiples of `period` or within that allowance of halfway,
/// either direction is possible. The result can be near either end of the
/// range.
///
/// - Steps up to 0.4999 periods from zero stay unchanged in both directions.
/// - Exact multiples of `period` return zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result differs
///   from `value` by exactly a whole number of periods.
/// - Otherwise, the result is within
///   $`2^{-23} (|\mathrm{value}| + 3 \cdot \mathrm{period})`$ of `value`
///   shifted by a whole number of periods.
///
/// @family wrap_to_period_centred
/// @variant type=f32
@must_use public fn wrap_to_period_centred_f32(value: f32, period: f32) -> f32 {
    // Subtract whole periods in one `fma` to discourage regrouping with the
    // caller's arithmetic. Clamping at half a period could lose the small
    // offset that tells the caller how far the step went past halfway.
    return fma(-period, round(value / period), value);
}

/// Returns the signed distance from the nearest multiple of `period` to
/// `value`, subject to rounding near halfway. With a period of 10, 23 is
/// 3 past 20 and 27 is 3 short of 30, so the results are 3 and -3.
///
/// Each component of `value` uses the corresponding component of `period`.
///
/// To find the shortest signed step between two positions on a cycle,
/// pass the target minus the starting position as `value`. To wrap a
/// position into the range from zero up to but excluding `period`, use
/// [`wrap_to_period`].
///
/// `period` must be positive. Keep `value` within 2^20 periods of zero.
/// Beyond that limit the result can be many periods from zero.
///
/// The following guarantees hold in every evaluation order.
///
/// The result is at most half a period from zero in either direction,
/// apart from a possible overshoot of up to
/// $`5 \cdot 2^{-23} (|\mathrm{value}| + \mathrm{period})`$. At 1,000 periods
/// from zero, this allowance is about 0.0006 periods. If `value` is halfway
/// between two multiples of `period` or within that allowance of halfway,
/// either direction is possible. The result can be near either end of the
/// range.
///
/// - Steps up to 0.4999 periods from zero stay unchanged in both directions.
/// - Exact multiples of `period` return zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result differs
///   from `value` by exactly a whole number of periods.
/// - Otherwise, the result is within
///   $`2^{-23} (|\mathrm{value}| + 3 \cdot \mathrm{period})`$ of `value`
///   shifted by a whole number of periods.
///
/// @family wrap_to_period_centred
/// @variant type=vec2f
@must_use public fn wrap_to_period_centred_vec2f(value: vec2f, period: vec2f) -> vec2f {
    // Subtract whole periods in one `fma` to discourage regrouping with the
    // caller's arithmetic. Clamping at half a period could lose the small
    // offset that tells the caller how far the step went past halfway.
    return fma(-period, round(value / period), value);
}

/// Returns the signed distance from the nearest multiple of `period` to
/// `value`, subject to rounding near halfway. With a period of 10, 23 is
/// 3 past 20 and 27 is 3 short of 30, so the results are 3 and -3.
///
/// Each component of `value` uses the corresponding component of `period`.
///
/// To find the shortest signed step between two positions on a cycle,
/// pass the target minus the starting position as `value`. To wrap a
/// position into the range from zero up to but excluding `period`, use
/// [`wrap_to_period`].
///
/// `period` must be positive. Keep `value` within 2^20 periods of zero.
/// Beyond that limit the result can be many periods from zero.
///
/// The following guarantees hold in every evaluation order.
///
/// The result is at most half a period from zero in either direction,
/// apart from a possible overshoot of up to
/// $`5 \cdot 2^{-23} (|\mathrm{value}| + \mathrm{period})`$. At 1,000 periods
/// from zero, this allowance is about 0.0006 periods. If `value` is halfway
/// between two multiples of `period` or within that allowance of halfway,
/// either direction is possible. The result can be near either end of the
/// range.
///
/// - Steps up to 0.4999 periods from zero stay unchanged in both directions.
/// - Exact multiples of `period` return zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result differs
///   from `value` by exactly a whole number of periods.
/// - Otherwise, the result is within
///   $`2^{-23} (|\mathrm{value}| + 3 \cdot \mathrm{period})`$ of `value`
///   shifted by a whole number of periods.
///
/// @family wrap_to_period_centred
/// @variant type=vec3f
@must_use public fn wrap_to_period_centred_vec3f(value: vec3f, period: vec3f) -> vec3f {
    // Subtract whole periods in one `fma` to discourage regrouping with the
    // caller's arithmetic. Clamping at half a period could lose the small
    // offset that tells the caller how far the step went past halfway.
    return fma(-period, round(value / period), value);
}

/// Returns the signed distance from the nearest multiple of `period` to
/// `value`, subject to rounding near halfway. With a period of 10, 23 is
/// 3 past 20 and 27 is 3 short of 30, so the results are 3 and -3.
///
/// Each component of `value` uses the corresponding component of `period`.
///
/// To find the shortest signed step between two positions on a cycle,
/// pass the target minus the starting position as `value`. To wrap a
/// position into the range from zero up to but excluding `period`, use
/// [`wrap_to_period`].
///
/// `period` must be positive. Keep `value` within 2^20 periods of zero.
/// Beyond that limit the result can be many periods from zero.
///
/// The following guarantees hold in every evaluation order.
///
/// The result is at most half a period from zero in either direction,
/// apart from a possible overshoot of up to
/// $`5 \cdot 2^{-23} (|\mathrm{value}| + \mathrm{period})`$. At 1,000 periods
/// from zero, this allowance is about 0.0006 periods. If `value` is halfway
/// between two multiples of `period` or within that allowance of halfway,
/// either direction is possible. The result can be near either end of the
/// range.
///
/// - Steps up to 0.4999 periods from zero stay unchanged in both directions.
/// - Exact multiples of `period` return zero.
/// - If both inputs are integers and
///   $`|\mathrm{value}| + \mathrm{period} \le 2^{24}`$, the result differs
///   from `value` by exactly a whole number of periods.
/// - Otherwise, the result is within
///   $`2^{-23} (|\mathrm{value}| + 3 \cdot \mathrm{period})`$ of `value`
///   shifted by a whole number of periods.
///
/// @family wrap_to_period_centred
/// @variant type=vec4f
@must_use public fn wrap_to_period_centred_vec4f(value: vec4f, period: vec4f) -> vec4f {
    // Subtract whole periods in one `fma` to discourage regrouping with the
    // caller's arithmetic. Clamping at half a period could lose the small
    // offset that tells the caller how far the step went past halfway.
    return fma(-period, round(value / period), value);
}
