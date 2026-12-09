// Generated from src/shaders/rand/distribution.wesl.j2. Do not edit.
//! Turn random bits into random values with a chosen distribution.
//!
//! Pass well-mixed bits, such as a hash from `nibe_gpu::hash::integer`, not raw counters
//! or coordinates. To draw from a `Pcg32` generator instead, use
//! `pcg32_next_range_f32` and `pcg32_next_normal_pair_vec2f` in `nibe_gpu::rand::pcg`.
//! For a value in [0, 1), use `nibe_gpu::hash::float::hash_to_unit`.

import nibe_gpu::hash::float::{
    hash_to_unit_f32,
    hash_to_unit_vec2f,
    hash_to_unit_vec3f,
    hash_to_unit_vec4f
};
import nibe_gpu::math::consts::below_pi_f32;

/// Returns a value chosen by `bits`, spread evenly from `low` to `high`.
///
/// Requires, per component:
///
/// - `low <= high`.
/// - `low`, `high` and `high - low` are finite.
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
/// Requires, per component:
///
/// - `low <= high`.
/// - `low`, `high` and `high - low` are finite.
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
/// Requires, per component:
///
/// - `low <= high`.
/// - `low`, `high` and `high - low` are finite.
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
/// Requires, per component:
///
/// - `low <= high`.
/// - `low`, `high` and `high - low` are finite.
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
///
/// @family normal_pair
/// @variant type=vec2f
@must_use public fn normal_pair_vec2f(bits: vec2u) -> vec2f {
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
/// Requires `rate` from 2^-122 to 2^92, which keeps every result a normal,
/// finite `f32`.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale, instead of by the rate.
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
///   $`2^{-33}`$.
/// - All 32 bits are used, unlike `uniform_range`, which uses the top 24. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=f32
@must_use public fn exponential_f32(bits: u32, rate: f32) -> f32 {
    return unit_exponential_f32(bits) / rate;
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
/// Requires `rate` from 2^-122 to 2^92, which keeps every result a normal,
/// finite `f32`.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale, instead of by the rate.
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
///   $`2^{-33}`$.
/// - All 32 bits are used, unlike `uniform_range`, which uses the top 24. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec2f
@must_use public fn exponential_vec2f(bits: vec2u, rate: vec2f) -> vec2f {
    return unit_exponential_vec2f(bits) / rate;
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
/// Requires `rate` from 2^-122 to 2^92, which keeps every result a normal,
/// finite `f32`.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale, instead of by the rate.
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
///   $`2^{-33}`$.
/// - All 32 bits are used, unlike `uniform_range`, which uses the top 24. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec3f
@must_use public fn exponential_vec3f(bits: vec3u, rate: vec3f) -> vec3f {
    return unit_exponential_vec3f(bits) / rate;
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
/// Requires `rate` from 2^-122 to 2^92, which keeps every result a normal,
/// finite `f32`.
///
/// The mean of the distribution is `1 / rate`. Some libraries describe the
/// distribution by this mean, calling it the scale, instead of by the rate.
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
///   $`2^{-33}`$.
/// - All 32 bits are used, unlike `uniform_range`, which uses the top 24. Nearby
///   bits can still give the same result after rounding.
///
/// @family exponential
/// @variant type=vec4f
@must_use public fn exponential_vec4f(bits: vec4u, rate: vec4f) -> vec4f {
    return unit_exponential_vec4f(bits) / rate;
}
