// Generated from src/shaders/rand/pcg.wesl.j2. Do not edit.
//! [PCG32](https://en.wikipedia.org/wiki/Permuted_congruential_generator) produces a repeatable sequence of values, matching the reference C and C++
//! `pcg32` generator, with a period of 2^64 draws. Keep a [`Pcg32`] in a function-scope
//! `var` and pass `&rng` to draw or skip values.
//!
//! The same seed and stream always give the same sequence. For one or a few values
//! derived from an index, use [`pcg`](nibe_gpu::hash::integer::pcg) in
//! `nibe_gpu::hash::integer`. Neither is
//! cryptographic. To transform existing random bits into these distributions, use
//! `nibe_gpu::rand::distribution`.
//!
//! This example gives each invocation its own generator, seeded from a hash of its
//! index and a caller-chosen seed, then draws a `u32`, a value in a range and a pair
//! of normal values:
//!
//! ```wesl
//! import nibe_gpu::hash::integer::hash_combine;
//! import nibe_gpu::math::integer::wide::u64_from_u32;
//! import nibe_gpu::rand::pcg::{
//!     pcg32_from_seed,
//!     pcg32_next_normal_pair,
//!     pcg32_next_range,
//!     pcg32_next_u32,
//! };
//!
//! fn sample(index: u32, user_seed: u32) -> vec4f {
//!     var rng = pcg32_from_seed(u64_from_u32(hash_combine(user_seed, index)));
//!     let id = pcg32_next_u32(&rng);
//!     let height = pcg32_next_range(&rng, -1.0, 1.0);
//!     let offset = pcg32_next_normal_pair(&rng);
//!     return vec4f(f32(id & 0xffu), height, offset);
//! }
//! ```

// Provenance:
//
// The seeding, output and skip-ahead functions are ported from pcg-cpp's `pcg32`
// (`setseq_xsh_rr_64_32`) in `include/pcg_random.hpp`:
// https://github.com/imneme/pcg-cpp.
// It updates a 64-bit state with `default_multiplier` and applies the XSH-RR
// output permutation before each step. Seeding follows `engine(state, stream)`;
// skipping follows `advance`, after Brown, "Random Number Generation with
// Arbitrary Stride", 1994.
//
//   PCG Random Number Generation for C++
//   Copyright 2014-2022 Melissa O'Neill <oneill@pcg-random.org>,
//                       and the PCG Project contributors.
//   SPDX-License-Identifier: (Apache-2.0 OR MIT)
//
// `pcg32_next_bounded` implements Daniel Lemire's multiply-shift method,
// rejecting draws that would bias the result. It is written from the description
// in "Fast Random Integer Generation in an Interval", ACM Transactions on
// Modeling and Computer Simulation 29(1), 2019, https://arxiv.org/abs/1805.10941.

import nibe_gpu::bits::mask::rotate_right_u32;
import nibe_gpu::hash::float::hash_to_unit_f32;
import nibe_gpu::math::integer::wide::{U64, add_u64, mul_u64, mul_wide_u32};
import nibe_gpu::rand::distribution::{normal_pair, uniform_range_f32};

/// A PCG32 generator. Create it with [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`], keep it in a function-scope `var`, and pass `&rng`
/// to the `pcg32_*` functions. Change it only through those functions; editing
/// its members by hand can break the sequence.
public struct Pcg32 {
    /// Position in the sequence. Every draw moves it forward.
    state: U64,
    /// State increment that selects the generator's stream. Set by the
    /// constructor and unchanged by draws. Choose a stream through
    /// [`pcg32_from_seed_stream`]; do not edit this field directly, because the
    /// increment must remain odd.
    increment: U64,
}

// PCG's 64-bit state multiplier, `6364136223846793005`.
const pcg32_multiplier = U64(vec2u(0x4c957f2du, 0x5851f42du));

// Returns the next 64-bit `state`, multiplying then adding `increment` modulo 2^64.
fn pcg32_step(state: U64, increment: U64) -> U64 {
    return add_u64(mul_u64(state, pcg32_multiplier), increment);
}

/// Returns a generator for `seed` on stream `stream`.
///
/// - `seed` picks the starting point and `stream` picks one of 2^63 independent
///   sequences. For a 32-bit value, pass
///   [`u64_from_u32(value)`](nibe_gpu::math::integer::wide::u64_from_u32) from
///   `math::integer::wide`.
/// - For independent generators per invocation, give each its own `stream`, such as
///   its global index.
/// - The top bit of `stream` is ignored.
///
/// Seed `42` on stream `54` first draws `0xa15c02b7`, as the reference `pcg32`
/// demonstration program does.
///
@must_use public fn pcg32_from_seed_stream(seed: U64, stream: U64) -> Pcg32 {
    // Shift `stream` left one bit and set bit `0` to make `increment` odd.
    let words = stream.words;
    let increment = U64(vec2u((words.x << 1u) | 1u, (words.y << 1u) | (words.x >> 31u)));
    let state = pcg32_step(add_u64(increment, seed), increment);
    return Pcg32(state, increment);
}

/// Returns a generator for `seed` on the default stream, matching the reference C++
/// `pcg32(seed)`.
///
/// For a 32-bit seed, pass
/// [`u64_from_u32(value)`](nibe_gpu::math::integer::wide::u64_from_u32) from
/// `math::integer::wide`. Equivalent to
/// [`pcg32_from_seed_stream(seed, U64(vec2u(0x7bb3c0a7u, 0x0a02bdbfu)))`](nibe_gpu::rand::pcg::pcg32_from_seed_stream).
/// Generators with different seeds share one sequence and only start at different
/// points in it. For independent generators, use [`pcg32_from_seed_stream`].
///
@must_use public fn pcg32_from_seed(seed: U64) -> Pcg32 {
    return pcg32_from_seed_stream(seed, U64(vec2u(0x7bb3c0a7u, 0x0a02bdbfu)));
}

/// Returns the next `u32` from `rng`, using one step. Over the generator's full period,
/// every `u32` occurs equally often.
///
/// `rng` must point to a generator created by [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`].
///
/// @family pcg32_next
/// @variant type=u32
@must_use public fn pcg32_next_u32(rng: ptr<function, Pcg32>) -> u32 {
    let old = (*rng).state.words;
    (*rng).state = pcg32_step((*rng).state, (*rng).increment);

    // The XSH-RR permutation mixes high bits into lower bits with an exclusive OR,
    // takes bits `27` to `58`, then rotates right by the original top five bits.
    let shifted = vec2u((old.x >> 18u) | (old.y << 14u), old.y >> 18u) ^ old;
    let xorshifted = (shifted.x >> 27u) | (shifted.y << 5u);
    return rotate_right_u32(xorshifted, old.y >> 27u);
}

/// Returns a value in [0, 1) from `rng`, using one step.
///
/// `rng` must point to a generator created by [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`].
///
/// The result is a multiple of 2^-24, and each of the 2^24 possible values is equally
/// likely. The largest is `0.99999994`.
///
/// @family pcg32_next
/// @variant type=f32
@must_use public fn pcg32_next_f32(rng: ptr<function, Pcg32>) -> f32 {
    return hash_to_unit_f32(pcg32_next_u32(rng));
}

/// Returns a value between `low` and `high`, drawing one step from `rng`.
///
/// `rng` must point to a generator created by [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`].
///
/// Same as
/// [`uniform_range_f32(pcg32_next_u32(rng), low, high)`](nibe_gpu::rand::distribution::uniform_range_f32),
/// with the same preconditions and guarantees, including when it can return `high` and how it
/// treats subnormal endpoints.
///
@must_use public fn pcg32_next_range(rng: ptr<function, Pcg32>, low: f32, high: f32) -> f32 {
    return uniform_range_f32(pcg32_next_u32(rng), low, high);
}

/// Returns two independent standard normal values (mean `0.0`, standard deviation
/// `1.0`) from `rng`, using two steps.
///
/// `rng` must point to a generator created by [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`].
///
/// Uses [`normal_pair`](nibe_gpu::rand::distribution::normal_pair):
/// first draw as `x`, second as `y`, with the same guarantees and error bound.
///
@must_use public fn pcg32_next_normal_pair(rng: ptr<function, Pcg32>) -> vec2f {
    let first = pcg32_next_u32(rng);
    let second = pcg32_next_u32(rng);
    return normal_pair(vec2u(first, second));
}

/// Returns a value from `0` to `bound - 1` from `rng`, each value equally likely.
///
/// Preconditions:
///
/// - `rng` points to a generator created by [`pcg32_from_seed`] or
///   [`pcg32_from_seed_stream`].
/// - `bound` is nonzero.
///
/// Each value has equal probability. Most calls
/// use one step, but a call can use more: each extra step happens with probability
/// below `bound / 2^32`, and below one half for any `bound`. Invocations can
/// therefore end up at different points in their sequences.
///
@must_use public fn pcg32_next_bounded(rng: ptr<function, Pcg32>, bound: u32) -> u32 {
    // The high word of the 64-bit product selects a value from `0` to `bound - 1`.
    // The low word determines whether that draw needs to be rejected.
    var product = mul_wide_u32(pcg32_next_u32(rng), bound).words;

    // Reject `2^32 mod bound` positions to give each output the same number of
    // possible inputs. Only compute this threshold when the low word is below
    // `bound`; all other draws are accepted.
    if product.x < bound {
        let threshold = (0u - bound) % bound;
        while product.x < threshold {
            product = mul_wide_u32(pcg32_next_u32(rng), bound).words;
        }
    }
    return product.y;
}

/// Moves `rng` forward by `steps` steps, as if [`pcg32_next_u32`] had been called
/// that many times, without computing the skipped values.
///
/// `rng` must point to a generator created by [`pcg32_from_seed`] or
/// [`pcg32_from_seed_stream`]. A `steps` of `0` leaves `rng` unchanged.
///
/// The cost grows with the number of bits in `steps`, at most 32 loop
/// iterations. To give each
/// invocation its own block of `count` values from one sequence, create the same
/// generator in each and advance it by `index * count`, keeping that product below
/// 2^32.
///
public fn pcg32_advance(rng: ptr<function, Pcg32>, steps: u32) {
    // Repeated squaring combines updates of the form `state * m + c`. After bit
    // `k` of `steps`, `cur_mult` and `cur_plus` describe `2^(k + 1)` steps.
    // The selected steps accumulate into `state * acc_mult + acc_plus`.
    var acc_mult = U64(vec2u(1u, 0u));
    var acc_plus = U64(vec2u(0u, 0u));
    var cur_mult = pcg32_multiplier;
    var cur_plus = (*rng).increment;
    var remaining = steps;
    while remaining != 0u {
        if (remaining & 1u) != 0u {
            acc_mult = mul_u64(acc_mult, cur_mult);
            acc_plus = add_u64(mul_u64(acc_plus, cur_mult), cur_plus);
        }
        cur_plus = mul_u64(add_u64(cur_mult, U64(vec2u(1u, 0u))), cur_plus);
        cur_mult = mul_u64(cur_mult, cur_mult);
        remaining >>= 1u;
    }
    (*rng).state = add_u64(mul_u64((*rng).state, acc_mult), acc_plus);
}
