// Generated from src/shaders/rand/philox.wesl.j2. Do not edit.
//! Philox4x32 counter-based random number generators, which turn a 128-bit counter and a
//! 64-bit key into four random `u32` values.
//!
//! A [counter-based generator](https://en.wikipedia.org/wiki/Counter-based_random_number_generator)
//! keeps no state: the same counter and key always give the same four values, so any
//! invocation can compute any position directly, in any order. Philox4x32 comes from
//! Salmon et al., "Parallel Random Numbers: As Easy as 1, 2, 3" (SC 2011), and matches
//! the `philox4x32` generator of the Random123 library.
//!
//! - `counter` selects the position. Use its words for whatever identifies a draw, such
//!   as a pixel, frame and sample index. To get more values at the same place, change
//!   any counter word.
//! - `key` selects the sequence, for example from a seed chosen by the caller. Different
//!   keys give unrelated sequences for the same counters.
//! - For a fixed key, distinct counters always give distinct results.
//!
//! There are two common ways to fill the inputs:
//!
//! - Reserve one key word for a seed shared by every invocation, and put a stable
//!   identifier, such as an object or pixel, together with a frame or time step in the
//!   counter.
//! - Use the identifier as the key and the frame or time step as the counter, giving
//!   each object its own sequence.
//!
//! To step the counter as one 128-bit number, with `counter.x` least significant, use
//! [`add_u128(U128(counter), step).words`](nibe_gpu::math::integer::wide::add_u128) from
//! `nibe_gpu::math::integer::wide`.
//!
//! Choose a generator by cost and quality:
//!
//! - [`philox4x32_10_vec4u`] uses the standard ten rounds.
//! - [`philox4x32_7_vec4u`] runs seven rounds, for less work and no safety margin. See
//!   its documentation before choosing it.
//! - For a cheaper hash of up to four words, use
//!   [`pcg4d_vec4u`](nibe_gpu::hash::integer::pcg4d_vec4u) or
//!   [`counter_stream_u32`](nibe_gpu::hash::integer::counter_stream_u32)
//!   from `nibe_gpu::hash::integer`.
//! - To draw values one after another from stored state, use
//!   [`Pcg32`](nibe_gpu::rand::pcg::Pcg32) from `nibe_gpu::rand::pcg`.
//!
//! None of these is cryptographic. To turn the results into floats, use
//! [`hash_to_unit_vec4f`](nibe_gpu::hash::float::hash_to_unit_vec4f) from
//! `nibe_gpu::hash::float`, or the functions in
//! `nibe_gpu::rand::distribution`.
//!
//! This example draws four values in [0, 1) for one sample of one pixel, keyed by a
//! caller-chosen seed:
//!
//! ```wesl
//! import nibe_gpu::hash::float::hash_to_unit_vec4f;
//! import nibe_gpu::rand::philox::philox4x32_10_vec4u;
//!
//! fn pixel_sample(pixel: vec2u, frame: u32, sample: u32, seed: u32) -> vec4f {
//!     let bits = philox4x32_10_vec4u(vec4u(pixel, frame, sample), vec2u(seed, 0u));
//!     return hash_to_unit_vec4f(bits);
//! }
//! ```

// Provenance:
//
// Written from the description of Philox4x32 in Salmon, Moraes, Dror and Shaw,
// "Parallel Random Numbers: As Easy as 1, 2, 3", SC 2011, without consulting
// other implementations. The multipliers are the paper's. The 32-bit key
// increments are the top halves of its 64-bit Weyl constants (golden ratio and
// sqrt(3) - 1). The paper does not say which counter word each multiplier
// takes; the Random123 known-answer vectors in the tests confirm that
// assignment and the increments.

import nibe_gpu::math::integer::wide::mul_hi_vec2u;

// Multipliers for counter words `x` and `z`.
const philox_multipliers = vec2u(0xd2511f53u, 0xcd9e8d57u);

// Amounts added to the key words between rounds: the fractional parts of the
// golden ratio and of sqrt(3), scaled to 32 bits.
const philox_key_increments = vec2u(0x9e3779b9u, 0xbb67ae85u);

// Applies one Philox4x32 round to `counter` with round key `key`.
fn philox4x32_round(counter: vec4u, key: vec2u) -> vec4u {
    // Multiply words `x` and `z` by their constants, keeping both halves of
    // each 64-bit product.
    let factors = vec2u(counter.x, counter.z);
    let high = mul_hi_vec2u(factors, philox_multipliers);
    let low = factors * philox_multipliers;

    // Mix each high half into the other pair's words and the key; the low
    // halves move across unchanged.
    return vec4u(high.y ^ counter.y ^ key.x, low.y, high.x ^ counter.w ^ key.y, low.x);
}

// Applies `rounds` Philox4x32 rounds, the first with `key` itself and each
// later one with the key advanced by `philox_key_increments`.
fn philox4x32_rounds(counter: vec4u, key: vec2u, rounds: u32) -> vec4u {
    var state = philox4x32_round(counter, key);
    var round_key = key;
    for(var round = 1u; round < rounds; round++) {
        round_key += philox_key_increments;
        state = philox4x32_round(state, round_key);
    }
    return state;
}

/// Returns four random `u32` values for `counter` under `key`, using the standard
/// ten-round Philox4x32.
///
/// - `counter` is the 128-bit position to evaluate. As one number, `counter.x` holds
///   its least significant word.
/// - `key` is the 64-bit sequence key, `key.x` first.
///
/// For a fixed `key`, distinct counters give distinct results. The words are in
/// Random123's order: `counter.x`, `key.x` and `result.x` are the first words of its
/// `philox4x32_10` counter, key and output. For example, a zero counter and key give
/// `vec4u(0x6627e8d5u, 0xe169c58du, 0xbc57ac4cu, 0x9b00dbd8u)`.
///
@must_use public fn philox4x32_10_vec4u(counter: vec4u, key: vec2u) -> vec4u {
    return philox4x32_rounds(counter, key, 10u);
}

/// Returns four random `u32` values for `counter` under `key`, using seven-round
/// Philox4x32, which costs less than the standard ten rounds.
///
/// Takes the same `counter` and `key` as [`philox4x32_10_vec4u`] but gives different
/// results. Prefer `philox4x32_10_vec4u` unless the saving matters:
///
/// - Seven is the fewest rounds that Salmon et al. verified to pass the TestU01
///   SmallCrush, Crush and BigCrush statistical tests, so it leaves no safety margin.
/// - Ten rounds add three rounds of margin, and the authors recommend ten.
/// - Random123's documentation reports suspicious results for seven rounds in
///   extended SimpPoker tests, and no known statistical flaws from eight rounds up.
///
/// For a fixed `key`, distinct counters give distinct results. The words are in
/// Random123's order: `counter.x`, `key.x` and `result.x` are the first words of its
/// `philox4x32_7` counter, key and output.
///
@must_use public fn philox4x32_7_vec4u(counter: vec4u, key: vec2u) -> vec4u {
    return philox4x32_rounds(counter, key, 7u);
}
