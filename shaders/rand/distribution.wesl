// Generated from src/shaders/rand/distribution.wesl.j2. Do not edit.
//! Turn random bits into random values with a chosen distribution.
//!
//! Pass well-mixed bits, such as a hash from `nibe_gpu::hash::integer`. To draw
//! from a [`Pcg32`](nibe_gpu::rand::pcg::Pcg32) generator instead, use
//! [`pcg32_next_range`](nibe_gpu::rand::pcg::pcg32_next_range) and
//! [`pcg32_next_normal_pair`](nibe_gpu::rand::pcg::pcg32_next_normal_pair)
//! in `nibe_gpu::rand::pcg`.
//! For a value in [0, 1), use
//! [`nibe_gpu::hash::float::hash_to_unit`](nibe_gpu::hash::float::hash_to_unit).
//!
//! The module also gives the density and cumulative distribution function of
//! the exponential and truncated exponential distributions, for weighting the
//! samples drawn here.

import nibe_gpu::hash::float::{
    hash_to_unit_f32,
    hash_to_unit_vec2f,
    hash_to_unit_vec3f,
    hash_to_unit_vec4f
};
import nibe_gpu::math::consts::below_pi_f32;
import nibe_gpu::math::float::stable::{
    expm1_f32,
    expm1_vec2f,
    expm1_vec3f,
    expm1_vec4f,
    log1p_f32,
    log1p_vec2f,
    log1p_vec3f,
    log1p_vec4f
};

/// Returns a value chosen by `bits`, spread evenly from `low` to `high`.
///
/// Requires `low <= high` in each component.
///
/// Results:
///
/// - The result is never below `low` or above `high`.
/// - Bits whose top 24 bits are zero give exactly `low`.
/// - Rounding can return `high` itself; for example, all-ones bits with `low = 1.0`
///   and `high = 2.0` can give `2.0`. To exclude `high`, use
///   `select(result, low, result == high)` or draw again.
/// - Samples start from 2^24 evenly spaced positions in the range. After rounding to
///   `f32`, the results need not be equally likely or evenly spaced, particularly in
///   narrow ranges, and in wide ranges many `f32` values never occur.
/// - A subnormal endpoint (nonzero, smaller in magnitude than 2^-126) may be treated
///   as zero, and the guarantees above then apply to zero: a subnormal `low` can give
///   `0.0`. A zero result may have either sign.
///
/// @family uniform_range
/// @variant type=f32
@must_use public fn uniform_range_f32(bits: u32, low: f32, high: f32) -> f32 {
    let unit = hash_to_unit_f32(bits);
    // Clamp to the endpoints because rounding in the subtraction, multiplication
    // or addition can put the result slightly outside the requested range.
    return clamp(low + (high - low) * unit, low, high);
}

/// Returns a value chosen by `bits`, spread evenly from `low` to `high`.
///
/// Samples each component using the matching components of `bits`, `low`, and `high`.
///
/// Requires `low <= high` in each component.
///
/// Results:
///
/// - The result is never below `low` or above `high`.
/// - Bits whose top 24 bits are zero give exactly `low`.
/// - Rounding can return `high` itself; for example, all-ones bits with `low = 1.0`
///   and `high = 2.0` can give `2.0`. To exclude `high`, use
///   `select(result, low, result == high)` or draw again.
/// - Samples start from 2^24 evenly spaced positions in the range. After rounding to
///   `f32`, the results need not be equally likely or evenly spaced, particularly in
///   narrow ranges, and in wide ranges many `f32` values never occur.
/// - A subnormal endpoint (nonzero, smaller in magnitude than 2^-126) may be treated
///   as zero, and the guarantees above then apply to zero: a subnormal `low` can give
///   `0.0`. A zero result may have either sign.
///
/// @family uniform_range
/// @variant type=vec2f
@must_use public fn uniform_range_vec2f(bits: vec2u, low: vec2f, high: vec2f) -> vec2f {
    let unit = hash_to_unit_vec2f(bits);
    // Clamp to the endpoints because rounding in the subtraction, multiplication
    // or addition can put the result slightly outside the requested range.
    return clamp(low + (high - low) * unit, low, high);
}

/// Returns a value chosen by `bits`, spread evenly from `low` to `high`.
///
/// Samples each component using the matching components of `bits`, `low`, and `high`.
///
/// Requires `low <= high` in each component.
///
/// Results:
///
/// - The result is never below `low` or above `high`.
/// - Bits whose top 24 bits are zero give exactly `low`.
/// - Rounding can return `high` itself; for example, all-ones bits with `low = 1.0`
///   and `high = 2.0` can give `2.0`. To exclude `high`, use
///   `select(result, low, result == high)` or draw again.
/// - Samples start from 2^24 evenly spaced positions in the range. After rounding to
///   `f32`, the results need not be equally likely or evenly spaced, particularly in
///   narrow ranges, and in wide ranges many `f32` values never occur.
/// - A subnormal endpoint (nonzero, smaller in magnitude than 2^-126) may be treated
///   as zero, and the guarantees above then apply to zero: a subnormal `low` can give
///   `0.0`. A zero result may have either sign.
///
/// @family uniform_range
/// @variant type=vec3f
@must_use public fn uniform_range_vec3f(bits: vec3u, low: vec3f, high: vec3f) -> vec3f {
    let unit = hash_to_unit_vec3f(bits);
    // Clamp to the endpoints because rounding in the subtraction, multiplication
    // or addition can put the result slightly outside the requested range.
    return clamp(low + (high - low) * unit, low, high);
}

/// Returns a value chosen by `bits`, spread evenly from `low` to `high`.
///
/// Samples each component using the matching components of `bits`, `low`, and `high`.
///
/// Requires `low <= high` in each component.
///
/// Results:
///
/// - The result is never below `low` or above `high`.
/// - Bits whose top 24 bits are zero give exactly `low`.
/// - Rounding can return `high` itself; for example, all-ones bits with `low = 1.0`
///   and `high = 2.0` can give `2.0`. To exclude `high`, use
///   `select(result, low, result == high)` or draw again.
/// - Samples start from 2^24 evenly spaced positions in the range. After rounding to
///   `f32`, the results need not be equally likely or evenly spaced, particularly in
///   narrow ranges, and in wide ranges many `f32` values never occur.
/// - A subnormal endpoint (nonzero, smaller in magnitude than 2^-126) may be treated
///   as zero, and the guarantees above then apply to zero: a subnormal `low` can give
///   `0.0`. A zero result may have either sign.
///
/// @family uniform_range
/// @variant type=vec4f
@must_use public fn uniform_range_vec4f(bits: vec4u, low: vec4f, high: vec4f) -> vec4f {
    let unit = hash_to_unit_vec4f(bits);
    // Clamp to the endpoints because rounding in the subtraction, multiplication
    // or addition can put the result slightly outside the requested range.
    return clamp(low + (high - low) * unit, low, high);
}

/// Returns two independent standard normal values (mean `0.0`, standard deviation
/// `1.0`) chosen by the two words of `bits`.
///
/// - The result is always finite.
/// - Each component is within 0.003 of the exact [Box–Muller](https://en.wikipedia.org/wiki/Box%E2%80%93Muller_transform) value for the same bits,
///   when operations are evaluated in source order.
/// - The exact pair's distance from zero is at most `sqrt(48 * ln 2)`, about 5.768,
///   so neither exact component is farther from zero than that; computed components
///   can exceed it only by the error above. A true normal value is farther with
///   probability about 8e-9.
/// - When the top 24 bits of `bits.x` are zero, both components are within about
///   0.001 of zero.
@must_use public fn normal_pair(bits: vec2u) -> vec2f {
    // These transformations are exact: `u` is in [2^-24, 1] and `angle_unit` is
    // in [-1, 1 - 2^-23]. Both are multiples of 2^-24.
    let unit = hash_to_unit_vec2f(bits);
    let u = 1.0 - unit.x;
    let angle_unit = 2.0 * unit.y - 1.0;

    // Clamp the square root's input to zero if rounding makes `log(1.0)` positive.
    let distance = sqrt(max(-2.0 * log(u), 0.0));
    let angle = below_pi_f32 * angle_unit;
    return distance * vec2f(cos(angle), sin(angle));
}

// Returns $`-\ln(1 - p)`$ for $`p = (bits + 0.5) / 2^{32}`$ in each component,
// with a relative error of about 2^-20 at worst under WGSL's accuracy rules,
// including results near zero where `-log(1.0 - p)` would lose all precision.
fn unit_exponential_f32(bits: u32) -> f32 {
    // Below one half, use $`-\ln(1 - p) = 2 \operatorname{atanh}(s)`$ with
    // $`s = p / (2 - p) \le 1/3`$. The odd series of `atanh` through $`s^{13}`$
    // is accurate to about $`2^{-26}`$.
    let p = (f32(bits) + 0.5) * 2.3283064365386963e-10;
    let s = p / (2.0 - p);
    let s2 = s * s;
    // Degree-13 Maclaurin approximation of `atanh(s)`:
    // `s + s^3 / 3 + ... + s^13 / 13`, with the tail in Horner form in `s2`.
    let tail = 1.0 / 3.0
        + s2
        * (1.0 / 5.0 + s2 * (1.0 / 7.0 + s2 * (1.0 / 9.0 + s2 * (1.0 / 11.0 + s2 * (1.0 / 13.0)))));
    let series = 2.0 * s * (1.0 + s2 * tail);

    // From one half up, take $`1 - p`$ from the complemented bits, which avoids
    // cancellation, and `log` keeps its relative accuracy there.
    let complement = (f32(~bits) + 0.5) * 2.3283064365386963e-10;
    let direct = -log(complement);

    return select(series, direct, bits >= u32(0x80000000u));
}

/// Returns an exponentially distributed value chosen by `bits`: the waiting time
/// until an event that happens at `rate` events per unit of time.
///
/// Requires a positive `rate` in each component.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale.
///
/// Results:
///
/// - The result is the exponential distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p) / \mathit{rate}`$. Larger `bits` give larger exact values.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero, when operations are evaluated in source order.
/// - The result is always positive. For `rate = 1.0`, it ranges from about
///   `1.16e-10` (zero bits) to $`33 \ln 2`$, about `22.87` (all-ones bits).
///   A true exponential value exceeds that largest result with probability
///   2^-33.
/// - All 32 bits are used. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=f32
@must_use public fn exponential_f32(bits: u32, rate: f32) -> f32 {
    return unit_exponential_f32(bits) / rate;
}

/// Returns the probability density of the exponential distribution at `x`,
/// which is $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x}`$.
///
/// This is the density of the values [`exponential`] returns for the same
/// `rate`. In a participating medium, `rate` is the extinction coefficient and
/// `x` a distance along the ray.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - Zero `x` gives `rate`, within the error below.
/// - The relative error is at most $`(1 + \mathit{rate} \cdot x) \cdot 2^{-21}`$
///   when operations are evaluated in source order. It grows with
///   `rate * x` because WGSL's `exp` is allowed more error for larger arguments.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// @family exponential_pdf
/// @variant type=f32
@must_use public fn exponential_pdf_f32(x: f32, rate: f32) -> f32 {
    return exp(-(rate * x)) * rate;
}

/// Returns the cumulative distribution function of the exponential
/// distribution at `x`: the probability that a value drawn with [`exponential`]
/// at the same `rate` is at most `x`, which is $`1 - e^{-\mathit{rate} \cdot x}`$.
///
/// In a participating medium, this is the probability that a ray interacts
/// within distance `x`. The probability that it travels farther, the
/// transmittance, is `exp(-rate * x)`.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`, and
///   `rate * x` of 18 or more gives `1.0` or the `f32` just below it.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero where `1.0 - exp(-rate * x)` would lose all
///   precision, when operations are evaluated in source order.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family exponential_cdf
/// @variant type=f32
@must_use public fn exponential_cdf_f32(x: f32, rate: f32) -> f32 {
    return -expm1_f32(-(rate * x));
}

/// Returns an exponentially distributed value chosen by `bits`, limited to
/// the range from `0` to `limit`: the waiting time until an event that happens
/// at `rate` events per unit of time, given that it happens by `limit`.
///
/// This is the truncated exponential distribution, which some renderers call
/// the trimmed exponential. Use it to sample a free-flight distance inside a
/// bounded volume, with `rate` the extinction coefficient and `limit` the
/// distance to the far side, so that no sample is wasted beyond it.
/// [`truncated_exponential_pdf`] gives the density of the result,
/// [`truncated_exponential_cdf`] maps a result back to its probability, and
/// [`exponential_cdf`] gives the probability of interacting by `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
///
/// Results:
///
/// - The result is the truncated distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p (1 - e^{-\mathit{rate} \cdot \mathit{limit}})) / \mathit{rate}`$.
///   Larger `bits` give larger exact values.
/// - The result is positive and never above `limit`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `p * limit`, an
///   even spread over the range. When it is large, the result is close to
///   what [`exponential`] returns for the same `bits` and `rate`.
/// - All 32 bits are used. Nearby bits can still give the same result after
///   rounding.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument paths of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) and
/// [`log1p`](nibe_gpu::math::float::stable::log1p) in
/// `nibe_gpu::math::float::stable`, which this function uses,
/// with the arithmetic around them. Results near zero can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential
/// @variant type=f32
@must_use public fn truncated_exponential_f32(bits: u32, rate: f32, limit: f32) -> f32 {
    // `inside` is the probability $`1 - e^{-\mathit{rate} \cdot \mathit{limit}}`$
    // of an untruncated draw landing in range, and `beyond` its complement.
    let optical_depth = rate * limit;
    let inside = -expm1_f32(-optical_depth);
    let beyond = exp(-optical_depth);

    // The result is $`-\ln(1 - a) / \mathit{rate}`$ with $`a = p \cdot \mathit{inside}`$.
    let p = (f32(bits) + 0.5) * 2.3283064365386963e-10;
    let a = p * inside;

    // For `a` up to one half, `log1p` keeps its relative accuracy. Cap its
    // input so it stays in `log1p`'s domain in components that use the other
    // branch.
    let near = -log1p_f32(-min(a, f32(0.5)));

    // Above one half, form $`1 - a = (1 - p) + p \cdot \mathit{beyond}`$ as a
    // sum of positive terms, taking $`1 - p`$ from the complemented bits, which
    // avoids cancellation. Its logarithm is then at least `ln 2` in magnitude.
    let complement = (f32(~bits) + 0.5) * 2.3283064365386963e-10;
    let far = -log(complement + p * beyond);

    // Rounding can put the result just above `limit`.
    let unit = select(near, far, a > f32(0.5));
    return min(unit / rate, limit);
}

/// Returns the probability density at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`, which is
/// $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x} / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`. The density is zero outside that range, but
///   this function does not return zero there.
///
/// Results:
///
/// - When `rate * limit` is small, the result is close to `1 / limit`, the
///   density of an even spread over the range.
/// - The relative error is at most
///   $`(4 + \mathit{rate} \cdot x) \cdot 2^{-21}`$ when operations are
///   evaluated in source order.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * limit` can then lose most
/// of their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_pdf
/// @variant type=f32
@must_use public fn truncated_exponential_pdf_f32(x: f32, rate: f32, limit: f32) -> f32 {
    let inside = -expm1_f32(-(rate * limit));
    return exp(-(rate * x)) * (rate / inside);
}

/// Returns the cumulative distribution function at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`: the
/// probability that such a value is at most `x`, which is
/// $`(1 - e^{-\mathit{rate} \cdot x}) / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// This inverts `truncated_exponential`: for its result at
/// $`p = (bits + 0.5) / 2^{32}`$, this function returns about `p`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `x / limit`.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_cdf
/// @variant type=f32
@must_use public fn truncated_exponential_cdf_f32(x: f32, rate: f32, limit: f32) -> f32 {
    let below = expm1_f32(-(rate * x));
    let inside = expm1_f32(-(rate * limit));

    // Rounding can put the ratio just above one when `x` is near `limit`.
    return min(below / inside, 1.0);
}

// Returns $`-\ln(1 - p)`$ for $`p = (bits + 0.5) / 2^{32}`$ in each component,
// with a relative error of about 2^-20 at worst under WGSL's accuracy rules,
// including results near zero where `-log(1.0 - p)` would lose all precision.
fn unit_exponential_vec2f(bits: vec2u) -> vec2f {
    // Below one half, use $`-\ln(1 - p) = 2 \operatorname{atanh}(s)`$ with
    // $`s = p / (2 - p) \le 1/3`$. The odd series of `atanh` through $`s^{13}`$
    // is accurate to about $`2^{-26}`$.
    let p = (vec2f(bits) + 0.5) * 2.3283064365386963e-10;
    let s = p / (2.0 - p);
    let s2 = s * s;
    // Degree-13 Maclaurin approximation of `atanh(s)`:
    // `s + s^3 / 3 + ... + s^13 / 13`, with the tail in Horner form in `s2`.
    let tail = 1.0 / 3.0
        + s2
        * (1.0 / 5.0 + s2 * (1.0 / 7.0 + s2 * (1.0 / 9.0 + s2 * (1.0 / 11.0 + s2 * (1.0 / 13.0)))));
    let series = 2.0 * s * (1.0 + s2 * tail);

    // From one half up, take $`1 - p`$ from the complemented bits, which avoids
    // cancellation, and `log` keeps its relative accuracy there.
    let complement = (vec2f(~bits) + 0.5) * 2.3283064365386963e-10;
    let direct = -log(complement);

    return select(series, direct, bits >= vec2u(0x80000000u));
}

/// Returns an exponentially distributed value chosen by `bits`: the waiting time
/// until an event that happens at `rate` events per unit of time.
///
/// Samples each component using the matching components of `bits` and `rate`.
///
/// Requires a positive `rate` in each component.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale.
///
/// Results:
///
/// - The result is the exponential distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p) / \mathit{rate}`$. Larger `bits` give larger exact values.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero, when operations are evaluated in source order.
/// - The result is always positive. For `rate = 1.0`, it ranges from about
///   `1.16e-10` (zero bits) to $`33 \ln 2`$, about `22.87` (all-ones bits).
///   A true exponential value exceeds that largest result with probability
///   2^-33.
/// - All 32 bits are used. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec2f
@must_use public fn exponential_vec2f(bits: vec2u, rate: vec2f) -> vec2f {
    return unit_exponential_vec2f(bits) / rate;
}

/// Returns the probability density of the exponential distribution at `x`,
/// which is $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// This is the density of the values [`exponential`] returns for the same
/// `rate`. In a participating medium, `rate` is the extinction coefficient and
/// `x` a distance along the ray.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - Zero `x` gives `rate`, within the error below.
/// - The relative error is at most $`(1 + \mathit{rate} \cdot x) \cdot 2^{-21}`$
///   when operations are evaluated in source order. It grows with
///   `rate * x` because WGSL's `exp` is allowed more error for larger arguments.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// @family exponential_pdf
/// @variant type=vec2f
@must_use public fn exponential_pdf_vec2f(x: vec2f, rate: vec2f) -> vec2f {
    return exp(-(rate * x)) * rate;
}

/// Returns the cumulative distribution function of the exponential
/// distribution at `x`: the probability that a value drawn with [`exponential`]
/// at the same `rate` is at most `x`, which is $`1 - e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// In a participating medium, this is the probability that a ray interacts
/// within distance `x`. The probability that it travels farther, the
/// transmittance, is `exp(-rate * x)`.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`, and
///   `rate * x` of 18 or more gives `1.0` or the `f32` just below it.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero where `1.0 - exp(-rate * x)` would lose all
///   precision, when operations are evaluated in source order.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family exponential_cdf
/// @variant type=vec2f
@must_use public fn exponential_cdf_vec2f(x: vec2f, rate: vec2f) -> vec2f {
    return -expm1_vec2f(-(rate * x));
}

/// Returns an exponentially distributed value chosen by `bits`, limited to
/// the range from `0` to `limit`: the waiting time until an event that happens
/// at `rate` events per unit of time, given that it happens by `limit`.
///
/// Samples each component using the matching components of `bits`, `rate`,
/// and `limit`.
///
/// This is the truncated exponential distribution, which some renderers call
/// the trimmed exponential. Use it to sample a free-flight distance inside a
/// bounded volume, with `rate` the extinction coefficient and `limit` the
/// distance to the far side, so that no sample is wasted beyond it.
/// [`truncated_exponential_pdf`] gives the density of the result,
/// [`truncated_exponential_cdf`] maps a result back to its probability, and
/// [`exponential_cdf`] gives the probability of interacting by `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
///
/// Results:
///
/// - The result is the truncated distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p (1 - e^{-\mathit{rate} \cdot \mathit{limit}})) / \mathit{rate}`$.
///   Larger `bits` give larger exact values.
/// - The result is positive and never above `limit`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `p * limit`, an
///   even spread over the range. When it is large, the result is close to
///   what [`exponential`] returns for the same `bits` and `rate`.
/// - All 32 bits are used. Nearby bits can still give the same result after
///   rounding.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument paths of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) and
/// [`log1p`](nibe_gpu::math::float::stable::log1p) in
/// `nibe_gpu::math::float::stable`, which this function uses,
/// with the arithmetic around them. Results near zero can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential
/// @variant type=vec2f
@must_use public fn truncated_exponential_vec2f(bits: vec2u, rate: vec2f, limit: vec2f) -> vec2f {
    // `inside` is the probability $`1 - e^{-\mathit{rate} \cdot \mathit{limit}}`$
    // of an untruncated draw landing in range, and `beyond` its complement.
    let optical_depth = rate * limit;
    let inside = -expm1_vec2f(-optical_depth);
    let beyond = exp(-optical_depth);

    // The result is $`-\ln(1 - a) / \mathit{rate}`$ with $`a = p \cdot \mathit{inside}`$.
    let p = (vec2f(bits) + 0.5) * 2.3283064365386963e-10;
    let a = p * inside;

    // For `a` up to one half, `log1p` keeps its relative accuracy. Cap its
    // input so it stays in `log1p`'s domain in components that use the other
    // branch.
    let near = -log1p_vec2f(-min(a, vec2f(0.5)));

    // Above one half, form $`1 - a = (1 - p) + p \cdot \mathit{beyond}`$ as a
    // sum of positive terms, taking $`1 - p`$ from the complemented bits, which
    // avoids cancellation. Its logarithm is then at least `ln 2` in magnitude.
    let complement = (vec2f(~bits) + 0.5) * 2.3283064365386963e-10;
    let far = -log(complement + p * beyond);

    // Rounding can put the result just above `limit`.
    let unit = select(near, far, a > vec2f(0.5));
    return min(unit / rate, limit);
}

/// Returns the probability density at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`, which is
/// $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x} / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`. The density is zero outside that range, but
///   this function does not return zero there.
///
/// Results:
///
/// - When `rate * limit` is small, the result is close to `1 / limit`, the
///   density of an even spread over the range.
/// - The relative error is at most
///   $`(4 + \mathit{rate} \cdot x) \cdot 2^{-21}`$ when operations are
///   evaluated in source order.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * limit` can then lose most
/// of their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_pdf
/// @variant type=vec2f
@must_use public fn truncated_exponential_pdf_vec2f(x: vec2f, rate: vec2f, limit: vec2f) -> vec2f {
    let inside = -expm1_vec2f(-(rate * limit));
    return exp(-(rate * x)) * (rate / inside);
}

/// Returns the cumulative distribution function at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`: the
/// probability that such a value is at most `x`, which is
/// $`(1 - e^{-\mathit{rate} \cdot x}) / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// This inverts `truncated_exponential`: for its result at
/// $`p = (bits + 0.5) / 2^{32}`$, this function returns about `p`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `x / limit`.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_cdf
/// @variant type=vec2f
@must_use public fn truncated_exponential_cdf_vec2f(x: vec2f, rate: vec2f, limit: vec2f) -> vec2f {
    let below = expm1_vec2f(-(rate * x));
    let inside = expm1_vec2f(-(rate * limit));

    // Rounding can put the ratio just above one when `x` is near `limit`.
    return min(below / inside, vec2f(1.0));
}

// Returns $`-\ln(1 - p)`$ for $`p = (bits + 0.5) / 2^{32}`$ in each component,
// with a relative error of about 2^-20 at worst under WGSL's accuracy rules,
// including results near zero where `-log(1.0 - p)` would lose all precision.
fn unit_exponential_vec3f(bits: vec3u) -> vec3f {
    // Below one half, use $`-\ln(1 - p) = 2 \operatorname{atanh}(s)`$ with
    // $`s = p / (2 - p) \le 1/3`$. The odd series of `atanh` through $`s^{13}`$
    // is accurate to about $`2^{-26}`$.
    let p = (vec3f(bits) + 0.5) * 2.3283064365386963e-10;
    let s = p / (2.0 - p);
    let s2 = s * s;
    // Degree-13 Maclaurin approximation of `atanh(s)`:
    // `s + s^3 / 3 + ... + s^13 / 13`, with the tail in Horner form in `s2`.
    let tail = 1.0 / 3.0
        + s2
        * (1.0 / 5.0 + s2 * (1.0 / 7.0 + s2 * (1.0 / 9.0 + s2 * (1.0 / 11.0 + s2 * (1.0 / 13.0)))));
    let series = 2.0 * s * (1.0 + s2 * tail);

    // From one half up, take $`1 - p`$ from the complemented bits, which avoids
    // cancellation, and `log` keeps its relative accuracy there.
    let complement = (vec3f(~bits) + 0.5) * 2.3283064365386963e-10;
    let direct = -log(complement);

    return select(series, direct, bits >= vec3u(0x80000000u));
}

/// Returns an exponentially distributed value chosen by `bits`: the waiting time
/// until an event that happens at `rate` events per unit of time.
///
/// Samples each component using the matching components of `bits` and `rate`.
///
/// Requires a positive `rate` in each component.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale.
///
/// Results:
///
/// - The result is the exponential distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p) / \mathit{rate}`$. Larger `bits` give larger exact values.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero, when operations are evaluated in source order.
/// - The result is always positive. For `rate = 1.0`, it ranges from about
///   `1.16e-10` (zero bits) to $`33 \ln 2`$, about `22.87` (all-ones bits).
///   A true exponential value exceeds that largest result with probability
///   2^-33.
/// - All 32 bits are used. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec3f
@must_use public fn exponential_vec3f(bits: vec3u, rate: vec3f) -> vec3f {
    return unit_exponential_vec3f(bits) / rate;
}

/// Returns the probability density of the exponential distribution at `x`,
/// which is $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// This is the density of the values [`exponential`] returns for the same
/// `rate`. In a participating medium, `rate` is the extinction coefficient and
/// `x` a distance along the ray.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - Zero `x` gives `rate`, within the error below.
/// - The relative error is at most $`(1 + \mathit{rate} \cdot x) \cdot 2^{-21}`$
///   when operations are evaluated in source order. It grows with
///   `rate * x` because WGSL's `exp` is allowed more error for larger arguments.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// @family exponential_pdf
/// @variant type=vec3f
@must_use public fn exponential_pdf_vec3f(x: vec3f, rate: vec3f) -> vec3f {
    return exp(-(rate * x)) * rate;
}

/// Returns the cumulative distribution function of the exponential
/// distribution at `x`: the probability that a value drawn with [`exponential`]
/// at the same `rate` is at most `x`, which is $`1 - e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// In a participating medium, this is the probability that a ray interacts
/// within distance `x`. The probability that it travels farther, the
/// transmittance, is `exp(-rate * x)`.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`, and
///   `rate * x` of 18 or more gives `1.0` or the `f32` just below it.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero where `1.0 - exp(-rate * x)` would lose all
///   precision, when operations are evaluated in source order.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family exponential_cdf
/// @variant type=vec3f
@must_use public fn exponential_cdf_vec3f(x: vec3f, rate: vec3f) -> vec3f {
    return -expm1_vec3f(-(rate * x));
}

/// Returns an exponentially distributed value chosen by `bits`, limited to
/// the range from `0` to `limit`: the waiting time until an event that happens
/// at `rate` events per unit of time, given that it happens by `limit`.
///
/// Samples each component using the matching components of `bits`, `rate`,
/// and `limit`.
///
/// This is the truncated exponential distribution, which some renderers call
/// the trimmed exponential. Use it to sample a free-flight distance inside a
/// bounded volume, with `rate` the extinction coefficient and `limit` the
/// distance to the far side, so that no sample is wasted beyond it.
/// [`truncated_exponential_pdf`] gives the density of the result,
/// [`truncated_exponential_cdf`] maps a result back to its probability, and
/// [`exponential_cdf`] gives the probability of interacting by `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
///
/// Results:
///
/// - The result is the truncated distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p (1 - e^{-\mathit{rate} \cdot \mathit{limit}})) / \mathit{rate}`$.
///   Larger `bits` give larger exact values.
/// - The result is positive and never above `limit`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `p * limit`, an
///   even spread over the range. When it is large, the result is close to
///   what [`exponential`] returns for the same `bits` and `rate`.
/// - All 32 bits are used. Nearby bits can still give the same result after
///   rounding.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument paths of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) and
/// [`log1p`](nibe_gpu::math::float::stable::log1p) in
/// `nibe_gpu::math::float::stable`, which this function uses,
/// with the arithmetic around them. Results near zero can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential
/// @variant type=vec3f
@must_use public fn truncated_exponential_vec3f(bits: vec3u, rate: vec3f, limit: vec3f) -> vec3f {
    // `inside` is the probability $`1 - e^{-\mathit{rate} \cdot \mathit{limit}}`$
    // of an untruncated draw landing in range, and `beyond` its complement.
    let optical_depth = rate * limit;
    let inside = -expm1_vec3f(-optical_depth);
    let beyond = exp(-optical_depth);

    // The result is $`-\ln(1 - a) / \mathit{rate}`$ with $`a = p \cdot \mathit{inside}`$.
    let p = (vec3f(bits) + 0.5) * 2.3283064365386963e-10;
    let a = p * inside;

    // For `a` up to one half, `log1p` keeps its relative accuracy. Cap its
    // input so it stays in `log1p`'s domain in components that use the other
    // branch.
    let near = -log1p_vec3f(-min(a, vec3f(0.5)));

    // Above one half, form $`1 - a = (1 - p) + p \cdot \mathit{beyond}`$ as a
    // sum of positive terms, taking $`1 - p`$ from the complemented bits, which
    // avoids cancellation. Its logarithm is then at least `ln 2` in magnitude.
    let complement = (vec3f(~bits) + 0.5) * 2.3283064365386963e-10;
    let far = -log(complement + p * beyond);

    // Rounding can put the result just above `limit`.
    let unit = select(near, far, a > vec3f(0.5));
    return min(unit / rate, limit);
}

/// Returns the probability density at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`, which is
/// $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x} / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`. The density is zero outside that range, but
///   this function does not return zero there.
///
/// Results:
///
/// - When `rate * limit` is small, the result is close to `1 / limit`, the
///   density of an even spread over the range.
/// - The relative error is at most
///   $`(4 + \mathit{rate} \cdot x) \cdot 2^{-21}`$ when operations are
///   evaluated in source order.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * limit` can then lose most
/// of their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_pdf
/// @variant type=vec3f
@must_use public fn truncated_exponential_pdf_vec3f(x: vec3f, rate: vec3f, limit: vec3f) -> vec3f {
    let inside = -expm1_vec3f(-(rate * limit));
    return exp(-(rate * x)) * (rate / inside);
}

/// Returns the cumulative distribution function at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`: the
/// probability that such a value is at most `x`, which is
/// $`(1 - e^{-\mathit{rate} \cdot x}) / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// This inverts `truncated_exponential`: for its result at
/// $`p = (bits + 0.5) / 2^{32}`$, this function returns about `p`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `x / limit`.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_cdf
/// @variant type=vec3f
@must_use public fn truncated_exponential_cdf_vec3f(x: vec3f, rate: vec3f, limit: vec3f) -> vec3f {
    let below = expm1_vec3f(-(rate * x));
    let inside = expm1_vec3f(-(rate * limit));

    // Rounding can put the ratio just above one when `x` is near `limit`.
    return min(below / inside, vec3f(1.0));
}

// Returns $`-\ln(1 - p)`$ for $`p = (bits + 0.5) / 2^{32}`$ in each component,
// with a relative error of about 2^-20 at worst under WGSL's accuracy rules,
// including results near zero where `-log(1.0 - p)` would lose all precision.
fn unit_exponential_vec4f(bits: vec4u) -> vec4f {
    // Below one half, use $`-\ln(1 - p) = 2 \operatorname{atanh}(s)`$ with
    // $`s = p / (2 - p) \le 1/3`$. The odd series of `atanh` through $`s^{13}`$
    // is accurate to about $`2^{-26}`$.
    let p = (vec4f(bits) + 0.5) * 2.3283064365386963e-10;
    let s = p / (2.0 - p);
    let s2 = s * s;
    // Degree-13 Maclaurin approximation of `atanh(s)`:
    // `s + s^3 / 3 + ... + s^13 / 13`, with the tail in Horner form in `s2`.
    let tail = 1.0 / 3.0
        + s2
        * (1.0 / 5.0 + s2 * (1.0 / 7.0 + s2 * (1.0 / 9.0 + s2 * (1.0 / 11.0 + s2 * (1.0 / 13.0)))));
    let series = 2.0 * s * (1.0 + s2 * tail);

    // From one half up, take $`1 - p`$ from the complemented bits, which avoids
    // cancellation, and `log` keeps its relative accuracy there.
    let complement = (vec4f(~bits) + 0.5) * 2.3283064365386963e-10;
    let direct = -log(complement);

    return select(series, direct, bits >= vec4u(0x80000000u));
}

/// Returns an exponentially distributed value chosen by `bits`: the waiting time
/// until an event that happens at `rate` events per unit of time.
///
/// Samples each component using the matching components of `bits` and `rate`.
///
/// Requires a positive `rate` in each component.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale.
///
/// Results:
///
/// - The result is the exponential distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p) / \mathit{rate}`$. Larger `bits` give larger exact values.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero, when operations are evaluated in source order.
/// - The result is always positive. For `rate = 1.0`, it ranges from about
///   `1.16e-10` (zero bits) to $`33 \ln 2`$, about `22.87` (all-ones bits).
///   A true exponential value exceeds that largest result with probability
///   2^-33.
/// - All 32 bits are used. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec4f
@must_use public fn exponential_vec4f(bits: vec4u, rate: vec4f) -> vec4f {
    return unit_exponential_vec4f(bits) / rate;
}

/// Returns the probability density of the exponential distribution at `x`,
/// which is $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// This is the density of the values [`exponential`] returns for the same
/// `rate`. In a participating medium, `rate` is the extinction coefficient and
/// `x` a distance along the ray.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - Zero `x` gives `rate`, within the error below.
/// - The relative error is at most $`(1 + \mathit{rate} \cdot x) \cdot 2^{-21}`$
///   when operations are evaluated in source order. It grows with
///   `rate * x` because WGSL's `exp` is allowed more error for larger arguments.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// @family exponential_pdf
/// @variant type=vec4f
@must_use public fn exponential_pdf_vec4f(x: vec4f, rate: vec4f) -> vec4f {
    return exp(-(rate * x)) * rate;
}

/// Returns the cumulative distribution function of the exponential
/// distribution at `x`: the probability that a value drawn with [`exponential`]
/// at the same `rate` is at most `x`, which is $`1 - e^{-\mathit{rate} \cdot x}`$.
///
/// Evaluates each component using the matching components of `x` and `rate`.
///
/// In a participating medium, this is the probability that a ray interacts
/// within distance `x`. The probability that it travels farther, the
/// transmittance, is `exp(-rate * x)`.
///
/// Requires `x >= 0` and `rate > 0` in each component.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`, and
///   `rate * x` of 18 or more gives `1.0` or the `f32` just below it.
/// - The relative error is at most 2^-19 (about two parts in a million),
///   including results near zero where `1.0 - exp(-rate * x)` would lose all
///   precision, when operations are evaluated in source order.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family exponential_cdf
/// @variant type=vec4f
@must_use public fn exponential_cdf_vec4f(x: vec4f, rate: vec4f) -> vec4f {
    return -expm1_vec4f(-(rate * x));
}

/// Returns an exponentially distributed value chosen by `bits`, limited to
/// the range from `0` to `limit`: the waiting time until an event that happens
/// at `rate` events per unit of time, given that it happens by `limit`.
///
/// Samples each component using the matching components of `bits`, `rate`,
/// and `limit`.
///
/// This is the truncated exponential distribution, which some renderers call
/// the trimmed exponential. Use it to sample a free-flight distance inside a
/// bounded volume, with `rate` the extinction coefficient and `limit` the
/// distance to the far side, so that no sample is wasted beyond it.
/// [`truncated_exponential_pdf`] gives the density of the result,
/// [`truncated_exponential_cdf`] maps a result back to its probability, and
/// [`exponential_cdf`] gives the probability of interacting by `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
///
/// Results:
///
/// - The result is the truncated distribution's inverse cumulative
///   distribution function at $`p = (bits + 0.5) / 2^{32}`$, which is
///   $`-\ln(1 - p (1 - e^{-\mathit{rate} \cdot \mathit{limit}})) / \mathit{rate}`$.
///   Larger `bits` give larger exact values.
/// - The result is positive and never above `limit`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `p * limit`, an
///   even spread over the range. When it is large, the result is close to
///   what [`exponential`] returns for the same `bits` and `rate`.
/// - All 32 bits are used. Nearby bits can still give the same result after
///   rounding.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument paths of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) and
/// [`log1p`](nibe_gpu::math::float::stable::log1p) in
/// `nibe_gpu::math::float::stable`, which this function uses,
/// with the arithmetic around them. Results near zero can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential
/// @variant type=vec4f
@must_use public fn truncated_exponential_vec4f(bits: vec4u, rate: vec4f, limit: vec4f) -> vec4f {
    // `inside` is the probability $`1 - e^{-\mathit{rate} \cdot \mathit{limit}}`$
    // of an untruncated draw landing in range, and `beyond` its complement.
    let optical_depth = rate * limit;
    let inside = -expm1_vec4f(-optical_depth);
    let beyond = exp(-optical_depth);

    // The result is $`-\ln(1 - a) / \mathit{rate}`$ with $`a = p \cdot \mathit{inside}`$.
    let p = (vec4f(bits) + 0.5) * 2.3283064365386963e-10;
    let a = p * inside;

    // For `a` up to one half, `log1p` keeps its relative accuracy. Cap its
    // input so it stays in `log1p`'s domain in components that use the other
    // branch.
    let near = -log1p_vec4f(-min(a, vec4f(0.5)));

    // Above one half, form $`1 - a = (1 - p) + p \cdot \mathit{beyond}`$ as a
    // sum of positive terms, taking $`1 - p`$ from the complemented bits, which
    // avoids cancellation. Its logarithm is then at least `ln 2` in magnitude.
    let complement = (vec4f(~bits) + 0.5) * 2.3283064365386963e-10;
    let far = -log(complement + p * beyond);

    // Rounding can put the result just above `limit`.
    let unit = select(near, far, a > vec4f(0.5));
    return min(unit / rate, limit);
}

/// Returns the probability density at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`, which is
/// $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x} / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`. The density is zero outside that range, but
///   this function does not return zero there.
///
/// Results:
///
/// - When `rate * limit` is small, the result is close to `1 / limit`, the
///   density of an even spread over the range.
/// - The relative error is at most
///   $`(4 + \mathit{rate} \cdot x) \cdot 2^{-21}`$ when operations are
///   evaluated in source order.
/// - The bound holds while the exact result and $`e^{-\mathit{rate} \cdot x}`$
///   are both at least 2^-126, the smallest normal `f32`. Beyond that, which
///   happens once `rate * x` is above about 87, the result may lose accuracy or
///   be zero.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * limit` can then lose most
/// of their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_pdf
/// @variant type=vec4f
@must_use public fn truncated_exponential_pdf_vec4f(x: vec4f, rate: vec4f, limit: vec4f) -> vec4f {
    let inside = -expm1_vec4f(-(rate * limit));
    return exp(-(rate * x)) * (rate / inside);
}

/// Returns the cumulative distribution function at `x` of the values
/// [`truncated_exponential`] returns for the same `rate` and `limit`: the
/// probability that such a value is at most `x`, which is
/// $`(1 - e^{-\mathit{rate} \cdot x}) / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
///
/// Evaluates each component using the matching components of `x`, `rate`, and
/// `limit`.
///
/// This inverts `truncated_exponential`: for its result at
/// $`p = (bits + 0.5) / 2^{32}`$, this function returns about `p`.
///
/// Requires, per component:
///
/// - `rate > 0` and `limit > 0`.
/// - `rate * limit` at least 2^-60.
/// - `x` from `0` to `limit`.
///
/// Results:
///
/// - The result is from `0.0` to `1.0`. Zero `x` gives exactly `0.0`.
/// - The relative error is at most 2^-18 (about four parts in a million),
///   including results near zero, when operations are evaluated in source
///   order.
/// - When `rate * limit` is small, the result is close to `x / limit`.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, and the compiler may combine the small-argument path of
/// [`expm1`](nibe_gpu::math::float::stable::expm1) in
/// `nibe_gpu::math::float::stable`, which this function uses, with the
/// arithmetic around it. Results for small `rate * x` can then lose most of
/// their digits. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family truncated_exponential_cdf
/// @variant type=vec4f
@must_use public fn truncated_exponential_cdf_vec4f(x: vec4f, rate: vec4f, limit: vec4f) -> vec4f {
    let below = expm1_vec4f(-(rate * x));
    let inside = expm1_vec4f(-(rate * limit));

    // Rounding can put the ratio just above one when `x` is near `limit`.
    return min(below / inside, vec4f(1.0));
}

// At a mean of 2^-33, the chance of at least one event is just below
// 2^-33. Even the largest value of `bits` therefore gives zero events.
const poisson_min_mean: f32 = 1.1641532182693481e-10;

// Capping the mean limits how many counts the search needs to visit.
const poisson_max_mean: f32 = 64.0;

// At a mean of 64, the probability of exactly 141 events falls below 2^-54
// on the way down from the peak. Both upward searches finish by then for
// all supported means. Allow extra steps for rounding and stop even if a
// sum stalls. The downward search can take at most as many steps back.
const poisson_max_steps: u32 = 160u;

/// Returns a random count of independent events from a Poisson distribution.
/// Pass the average number of events you expect in one step as `mean`.
///
/// For example, if a fire produces 90 sparks per second on average, pass
/// `90.0 * dt`, where `dt` is the step length in seconds. At 60 steps per
/// second the mean is 1.5. A single step can produce zero, one or several
/// sparks. For the waiting time until the next spark, use [`exponential`].
///
/// Use fresh, independent, uniformly random `bits` for each step and each
/// object. Reusing the same bits can make objects emit sparks in unison.
/// At a fixed rate, independent Poisson counts over the same total time
/// have the same statistics at any step length, subject to the limits below.
///
/// - A zero or negative `mean` returns exactly `0`.
/// - A mean of 2^-33 or less returns exactly `0`. At such small positive
///   means, even one event is too rare to draw with 32 random bits.
/// - Means above 64 are treated as 64. For a larger mean, split it into
///   parts of at most 64 that add up to the desired mean. Draw each part
///   independently and add the counts.
/// - The largest result from one call is `121`, at a mean of 64.
///
/// For a fixed mean, larger `bits` give an equal or larger exact count.
/// The exact count is the smallest number of events for which the chance
/// of seeing that many or fewer is at least $`(bits + 0.5) / 2^{32}`$.
///
/// Only the exact count is guaranteed never to decrease as `bits` increases.
/// Near a value of `bits` where the exact count changes, the returned count
/// can differ from it. For example, the result can drop by one when `bits`
/// increases from `0x7fffffff` to `0x80000000`.
///
/// For any positive count `k`, the relative error in the probability of at
/// least `k` events is at most 2^-16 for means up to 1 and 2^-13 for means
/// above 1 through 64. The probability then rounds to a multiple of 2^-32
/// because `bits` has 2^32 possible values. The rounding matters only for very
/// rare events: it changes a one-in-a-million chance by about 0.01% at most.
@must_use public fn poisson(bits: u32, mean: f32) -> u32 {
    // Return early to avoid dividing by a zero or extremely small mean.
    if mean <= poisson_min_mean {
        return 0u;
    }
    let capped_mean = min(mean, poisson_max_mean);

    // Start with the chance of zero events. Each step updates the chance
    // of exactly `count` events from the previous count's probability.
    var count = 0u;
    var probability = exp(-capped_mean);

    // For the lower half of the inputs, start at zero and stop when the
    // chance of at most `count` events reaches the chosen probability `p`.
    if bits < 0x80000000u {
        let p = (f32(bits) + 0.5) * 2.3283064365386963e-10;
        var at_most_count = probability;
        while at_most_count < p && count < poisson_max_steps {
            count++;
            probability *= capped_mean / f32(count);
            at_most_count += probability;
        }
        return count;
    }

    // For the upper half, compute `1 - p` from the inverted bits. Subtracting
    // a rounded `p` from one could erase the chance of a rare event.
    // Pass the peak first, then stop at a count with probability at most
    // 2^-54. Counts beyond this point are omitted from the sum. Together they
    // are far less likely than the smallest `1 - p`, 2^-33.
    let complement = (f32(~bits) + 0.5) * 2.3283064365386963e-10;
    while (f32(count) < capped_mean || probability > 5.551115123125783e-17)
        && count < poisson_max_steps {
        count++;
        probability *= capped_mean / f32(count);
    }

    // Add the smallest probabilities in the tail first so they don't round
    // away in a larger sum. Step down until the chance of at least `count`
    // events exceeds `1 - p`.
    var at_least_count = probability;
    while at_least_count <= complement && count > 0u {
        probability *= f32(count) / capped_mean;
        count--;
        at_least_count += probability;
    }
    return count;
}
