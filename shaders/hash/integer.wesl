// Generated from src/shaders/hash/integer.wesl.j2. Do not edit.
//! Integer hashing, repeatable random values, and stable assignment of keys to slots.
//!
//! A [hash](https://en.wikipedia.org/wiki/Hash_function) turns a `u32` into a well-scrambled `u32`: nearby inputs such as `0`, `1`, `2`
//! give results that look unrelated. Use these to derive varied values from an
//! index, for example one [pseudo-random](https://en.wikipedia.org/wiki/Pseudorandom_number_generator) value per invocation without an input
//! buffer. They are deterministic and have no state, so the same input always
//! gives the same result on every device. They are not [cryptographic](https://en.wikipedia.org/wiki/Cryptographic_hash_function): don't use
//! them where an adversary could exploit predictable output.
//!
//! [`pcg`] and [`lowbias32`] each map distinct inputs to distinct results, so they
//! never create [collisions](https://en.wikipedia.org/wiki/Hash_collision) on their own. [`hash_combine`] folds several words into
//! one hash. [`pcg3d`] and [`pcg4d`] hash three or four words at once, returning as
//! many words.
//!
//! - [`hash_combine`] and [`hash_combine_xor`] combine several integers into one
//!   hash by mixing each integer in turn into a running hash. They use different
//!   mixing rules and generally produce different results.
//! - [`counter_stream`] lets you read any position in a repeatable random sequence
//!   without storing or advancing a generator.
//! - [`rendezvous_slot`] spreads keys across numbered slots while keeping
//!   assignments stable when slots are added or removed from the end.
//!   Use [`rendezvous_score`] to choose among your own set of slot numbers,
//!   including sets with gaps.
//! - [`weighted_rendezvous_score`] does the same for slots with different
//!   weights, so each slot receives a share of keys proportional to its
//!   weight. It uses floating point, so its result can differ slightly between devices.
//! - [`jump_slot`] spreads keys across any number of numbered slots with about
//!   three hashes on average, keeping
//!   assignments stable when slots are added or removed from the end.
//!
//! This example chooses from slot numbers stored in your buffer, such as
//! the object variants allowed in a region:
//!
//! ```wesl
//! import nibe_gpu::hash::integer::rendezvous_score_u32;
//!
//! @group(0) @binding(0) var<storage, read> allowed_slots: array<u32>;
//!
//! // Returns the slot chosen for `key` from `count` entries starting at `first`.
//! // `count` must be at least `1`, and all entries must be within `allowed_slots`.
//! // Validate a count read from a buffer: a huge count can take long enough
//! // for the GPU driver to reset the device.
//! fn choose_allowed_slot(key: u32, first: u32, count: u32) -> u32 {
//!     var best_slot = allowed_slots[first];
//!     var best_score = rendezvous_score_u32(key, best_slot);
//!     for (var i = 1u; i < count; i++) {
//!         let slot = allowed_slots[first + i];
//!         let score = rendezvous_score_u32(key, slot);
//!         if (score > best_score) {
//!             best_slot = slot;
//!             best_score = score;
//!         }
//!     }
//!     return best_slot;
//! }
//! ```

// Provenance:
//
// `pcg_u32` is one step of the PCG generator's 32-bit linear congruential state
// followed by its RXS-M-XS output permutation, with the constants of
// pcg-cpp's `default_multiplier`, `default_increment` and `mcg_multiplier` for
// `uint32_t`. Jarzynski and Olano recommend it as a GPU hash in "Hash Functions
// for GPU Rendering", JCGT 9(3), 2020 (https://jcgt.org/published/0009/03/02/).
// Ported from pcg-cpp, https://github.com/imneme/pcg-cpp, `include/pcg_random.hpp`:
//
//   PCG Random Number Generation for C++
//   Copyright 2014-2022 Melissa O'Neill <oneill@pcg-random.org>,
//                       and the PCG Project contributors.
//   SPDX-License-Identifier: (Apache-2.0 OR MIT)
//
// `lowbias32_u32` is Chris Wellons' `lowbias32` from hash-prospector,
// https://github.com/skeeto/hash-prospector, released into the public domain
// under the Unlicense. It uses the README's `lowbias32` constants.
//
// `hash_combine_u32` is Nibe's own composition of `pcg_u32`.
//
// `hash_combine_xor_u32` and `counter_stream_u32` combine Nibe's existing
// hashes to match procgena's CPU `pcg2` and `Rng::next_u32`, respectively.
// `rendezvous_score_u32` supplies the scores used by `rendezvous_slot_u32`,
// which matches procgena's `choose_slot` but also accepts counts above `256`.
// Choosing the slot with the highest score is called rendezvous hashing.
// The method is described by Thaler and Ravishankar in "Using Name-Based
// Mappings to Increase Hit Rates", IEEE/ACM Transactions on Networking 6(1),
// 1998, doi:10.1109/90.663936.
//
// `weighted_rendezvous_score_f32` is Nibe's own. It uses the fact that the
// smallest of independent exponential variables `E_i / w_i` falls on `i` with
// probability `w_i / sum(w)`, so the largest `w_i / E_i` does too.
//
// `jump_slot_u32` is JumpBackHash, Algorithm 5 of Otmar Ertl, "JumpBackHash:
// Say Goodbye to the Modulo Operation to Distribute Keys Uniformly to
// Buckets", arXiv:2403.18682 (v3, 2025), written from the paper's description
// with `M = 32`. Nibe takes the random values `V_0`, `V_1` and each `W_v` in
// order from `hash_combine_u32(key, i)` for `i = 0, 1, 2, ...`. It refines
// the jump consistent hash of John Lamping and Eric Veach, "A Fast, Minimal
// Memory, Consistent Hash Algorithm", arXiv:1406.2294, 2014.
//
// `pcg3d_vec3u` and `pcg4d_vec4u` reproduce the `pcg3d` and `pcg4d` listings in
// section 6.1 of Mark Jarzynski and Marc Olano, "Hash Functions for GPU
// Rendering", Journal of Computer Graphics Techniques 9(3), 20-38, 2020,
// https://jcgt.org/published/0009/03/02/. The code was ported from `wgsl-fns`, 
// which is licensed MIT.

/// Returns the [PCG](https://en.wikipedia.org/wiki/Permuted_congruential_generator) hash of `value`. A good default hash for one `u32`.
///
/// Distinct values always give distinct results.
///
/// @family pcg
/// @variant type=u32
@must_use public fn pcg_u32(value: u32) -> u32 {
    // Advance a 32-bit linear congruential generator from `value`.
    let state = value * 747796405u + 2891336453u;
    // RXS-M-XS output permutation: an xorshift whose distance comes from the top four
    // bits, a multiply, then a fixed xorshift.
    let word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

/// Returns Chris Wellons' `lowbias32` hash of `value`: two multiply-[xorshift](https://en.wikipedia.org/wiki/Xorshift)
/// rounds with low bias, so each input bit flips each output bit with close
/// to even odds.
///
/// Distinct values always give distinct results. `lowbias32` maps `0` to `0`, so
/// add or combine a nonzero constant first if a zero input must not give zero.
///
/// @family lowbias32
/// @variant type=u32
@must_use public fn lowbias32_u32(value: u32) -> u32 {
    var x = value;
    x ^= x >> 16u;
    x *= 0x7feb352du;
    x ^= x >> 15u;
    x *= 0x846ca68bu;
    x ^= x >> 16u;
    return x;
}

/// Mixes `value` into the running hash `seed` and returns the new hash.
///
/// To hash several words, start from any seed, such as `0`, and fold each word
/// in turn: `hash_combine_u32(hash_combine_u32(seed, a), b)`. The result depends
/// on the order of the words. For a fixed seed, distinct values give distinct
/// results, and for a fixed value, distinct seeds do too. The result equals
/// [`pcg_u32(seed + pcg_u32(value))`](nibe_gpu::hash::integer::pcg_u32).
///
/// @family hash_combine
/// @variant type=u32
@must_use public fn hash_combine_u32(seed: u32, value: u32) -> u32 {
    return pcg_u32(seed + pcg_u32(value));
}

/// Returns the `pcg3d` hash of `value`: three words in, three well-mixed words out.
/// Every output word depends on all three input words, so use it to hash 3D
/// coordinates or `(x, y, seed)` triples directly.
///
/// Distinct values always give distinct results.
///
/// @family pcg3d
/// @variant type=vec3u
@must_use public fn pcg3d_vec3u(value: vec3u) -> vec3u {
    var v = value;
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v ^= v >> vec3u(16u);
    v.x += v.y * v.z;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    return v;
}

/// Returns the `pcg4d` hash of `value`: four words in, four well-mixed words out.
/// Every output word depends on all four input words, so use it to hash 4D
/// coordinates or `(x, y, z, seed)` tuples directly.
///
/// Distinct values always give distinct results.
///
/// @family pcg4d
/// @variant type=vec4u
@must_use public fn pcg4d_vec4u(value: vec4u) -> vec4u {
    var v = value;
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.w;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v.w += v.y * v.z;
    v ^= v >> vec4u(16u);
    v.x += v.y * v.w;
    v.y += v.z * v.x;
    v.z += v.x * v.y;
    v.w += v.y * v.z;
    return v;
}

/// Returns a new hash by mixing `value` into the running hash `seed` using
/// bitwise exclusive OR (XOR).
///
/// To hash several integers, start with a seed such as `0`, then pass each
/// result as the seed for the next integer. The order of the integers matters.
/// With a fixed seed, different values produce different results. With a
/// fixed value, different seeds also produce different results.
/// The result equals
/// [`pcg_u32(seed ^ pcg_u32(value))`](nibe_gpu::hash::integer::pcg_u32).
///
/// [`hash_combine_u32`] uses addition. The two return the same
/// result when `seed` and `pcg_u32(value)` have no bit positions where both
/// are `1`, including when `seed` is `0`. Do not use them as independent
/// hashes of the same inputs.
///
/// @family hash_combine_xor
/// @variant type=u32
@must_use public fn hash_combine_xor_u32(seed: u32, value: u32) -> u32 {
    return pcg_u32(seed ^ pcg_u32(value));
}

/// Returns a repeatable pseudorandom integer at position `counter` in the
/// sequence selected by `seed` and `stream`.
///
/// - `counter` selects the position: `0` for the first value, `1` for the next,
///   and so on. Read positions in any order without storing generator state.
/// - `seed` selects a sequence, for example one per world or frame.
/// - `stream` selects a sequence for a particular purpose within that seed.
///   Use different stream numbers for different purposes.
///
/// The same arguments always return the same value, so shader invocations
/// can read the sequence without coordinating. Changing an argument scrambles
/// the result, but different inputs can still return the same value.
/// The result equals
/// [`pcg3d_vec3u(vec3u(counter, seed, stream)).x`](nibe_gpu::hash::integer::pcg3d_vec3u).
/// Convert it to a value in $`[0, 1)`$ with
/// [`hash_to_unit_f32`](nibe_gpu::hash::float::hash_to_unit_f32) from
/// `nibe_gpu::hash::float`.
///
/// To get three values at each position, call
/// `pcg3d_vec3u(vec3u(counter, seed, stream))` and use all three components.
///
/// For a generator that stores its position and draws values in order, use
/// [`Pcg32`](nibe_gpu::rand::pcg::Pcg32) from `nibe_gpu::rand::pcg`. It produces a different sequence.
///
/// @family counter_stream
/// @variant type=u32
@must_use public fn counter_stream_u32(counter: u32, seed: u32, stream: u32) -> u32 {
    return pcg3d_vec3u(vec3u(counter, seed, stream)).x;
}

/// Returns a repeatable score for assigning `key` to `slot`. To choose among
/// your own slot numbers, score each slot and choose the one with the highest
/// score. A key can be an object ID; a slot can identify an object variant.
///
/// - Distinct slot numbers never tie for the same key, so visiting order
///   does not affect the choice. Repeating a slot number has no effect either.
/// - Choices stay consistent across nested subsets: if the chosen slot is
///   still in a smaller set, it remains the choice. Adding slots can move a
///   key only to one of the new slots.
/// - Across many keys, each slot is chosen about equally often.
///
/// To place `k` copies of a key on distinct slots, take the `k` slots with
/// the highest scores.
///
/// See the module example for choosing from slot numbers in a buffer.
/// For consecutive slots numbered `0` to `n - 1`, use [`rendezvous_slot_u32`].
/// The score equals
/// [`hash_combine_xor_u32(key, slot)`](nibe_gpu::hash::integer::hash_combine_xor_u32).
///
/// @family rendezvous_score
/// @variant type=u32
@must_use public fn rendezvous_score_u32(key: u32, slot: u32) -> u32 {
    return hash_combine_xor_u32(key, slot);
}

/// Returns the slot chosen for `key` from `0` through `slot_count - 1`.
/// A `slot_count` of `0` returns `0`.
///
/// Use this to spread keys, such as object IDs, roughly evenly among slots,
/// such as available object variants. Changing the number of slots preserves
/// assignments wherever possible:
///
/// - Adding slots at the end moves keys only to the new slots.
/// - Removing slots from the end moves only keys assigned to those slots.
///   All other keys keep their assignments.
///
/// The chosen slot has the highest
/// [`rendezvous_score_u32(key, slot)`](nibe_gpu::hash::integer::rendezvous_score_u32).
/// Use [`rendezvous_score_u32`] directly to choose among your own slot numbers,
/// including sets with gaps.
///
/// Selection costs one hash per slot and suits counts up to a few thousand.
/// Validate `slot_count` before calling if it comes from a buffer: a huge
/// count can run long enough for the GPU driver to reset the device.
/// For large sets of consecutive slots, a jump consistent hash is a better
/// fit because it needs far fewer steps.
///
/// @family rendezvous_slot
/// @variant type=u32
@must_use public fn rendezvous_slot_u32(key: u32, slot_count: u32) -> u32 {
    var best_slot = 0u;
    var best_score = rendezvous_score_u32(key, 0u);
    for(var slot = 1u; slot < slot_count; slot++) {
        let score = rendezvous_score_u32(key, slot);
        if score > best_score {
            best_slot = slot;
            best_score = score;
        }
    }
    return best_slot;
}

// Returns $`-\ln u`$ for $`u = (bits + 0.5) / 2^{32}`$, which lies strictly
// inside $`(0, 1)`$, so the result is positive. The relative error is a few
// units in the last place across the whole range, including results near `0`,
// where `-log(u)` alone would lose all precision.
fn neg_log_unit(bits: u32) -> f32 {
    // Below one half, `log` keeps its relative accuracy.
    if bits < 0x80000000u {
        return -log((f32(bits) + 0.5) * 2.3283064365386963e-10);
    }

    // From one half up, use $`v = 1 - u`$, which is exact from the complemented
    // bits, and $`-\ln(1 - v) = 2 \operatorname{atanh}(s)`$ with
    // $`s = v / (2 - v) \le 1/3`$. The odd series of `atanh` through $`s^{13}`$
    // is accurate to about $`2^{-26}`$.
    let v = (f32(~bits) + 0.5) * 2.3283064365386963e-10;
    let s = v / (2.0 - v);
    let s2 = s * s;
    // Degree-13 Maclaurin approximation of `atanh(s)`:
    // `s + s^3 / 3 + ... + s^13 / 13`, with the tail in Horner form in `s2`.
    let tail = 1.0 / 3.0
        + s2
        * (1.0 / 5.0 + s2 * (1.0 / 7.0 + s2 * (1.0 / 9.0 + s2 * (1.0 / 11.0 + s2 * (1.0 / 13.0)))));
    return 2.0 * s * (1.0 + s2 * tail);
}

/// Returns a repeatable score for assigning `key` to `slot` when slots have
/// different weights. Score each slot and choose the one with the highest
/// score. Across many keys, each slot is chosen with probability
/// `weight / total_weight`.
///
/// `weight` must be at least `0`. A slot of weight `0` scores `0`, so it is
/// never chosen over a slot of positive weight.
///
/// Like [`rendezvous_score_u32`], choices stay consistent as the set changes:
///
/// - Removing a slot moves only the keys that chose it. Adding a slot moves
///   keys only to the new slot.
/// - Raising a slot's weight moves keys only to that slot. Lowering it moves
///   keys only away from it.
///
/// The score is computed in floating point, so these differences from
/// `rendezvous_score_u32` apply:
///
/// - Its last bits can differ between devices. Two devices can choose
///   differently for a key whose two best scores are nearly equal, and the
///   rules above can fail there too. On one device, the same arguments always
///   give the same score.
/// - Two slots can occasionally tie. Break ties by preferring the slot with
///   the higher `rendezvous_score_u32(key, slot)`, which never ties for
///   distinct slots, so the order in which you visit slots doesn't matter.
///
/// To place `k` copies of a key on distinct slots, take the `k` slots with
/// the highest scores.
///
/// The score is $`w / (-\ln u)`$, where $`w`$ is `weight` and $`u`$ maps
/// `rendezvous_score_u32(key, slot)` into $`(0, 1)`$ by adding `0.5` and
/// dividing by $`2^{32}`$. Choose with a loop like the one in the module
/// example, comparing these scores and breaking ties as above. Use
/// `rendezvous_score_u32` instead when all weights are equal.
///
/// @family weighted_rendezvous_score
/// @variant type=f32
@must_use public fn weighted_rendezvous_score_f32(key: u32, slot: u32, weight: f32) -> f32 {
    return weight / neg_log_unit(rendezvous_score_u32(key, slot));
}

/// Returns the slot chosen for `key` from `0` through `slot_count - 1`, using
/// a jump consistent hash. A `slot_count` of `0` or `1` returns `0`. Every
/// `u32` value of `slot_count` is supported.
///
/// Use this, like [`rendezvous_slot_u32`], to spread keys evenly among slots
/// while changing the number of slots preserves assignments wherever
/// possible:
///
/// - Adding slots at the end moves keys only to the new slots. A slot added
///   at the end takes an equal share of keys from every existing slot.
/// - Removing slots from the end moves only keys assigned to those slots.
///   All other keys keep their assignments.
///
/// It computes about three hashes on average, whatever the slot count. The
/// number of hashes varies by key without a
/// fixed limit, but each hash after the first two has an even or better chance
/// of being the last. It uses only integer arithmetic, so every device returns
/// the same slot. It chooses differently from `rendezvous_slot_u32`, and it
/// cannot choose from slot numbers with gaps.
///
/// A `u32` key gives at most $`2^{32}`$ distinct inputs, so with a very
/// large `slot_count` each slot receives only a few keys and the split is
/// uneven by chance. Hash wider keys into a `u32` first.
///
/// The algorithm is JumpBackHash, Algorithm 5 of Otmar Ertl,
/// [arXiv:2403.18682](https://arxiv.org/abs/2403.18682), with 32-bit random
/// values. It takes those values in order from
/// [`hash_combine_u32(key, i)`](nibe_gpu::hash::integer::hash_combine_u32),
/// for `i = 0, 1, 2, ...`, so a CPU port that follows the paper with these
/// values returns the same slots.
///
/// @family jump_slot
/// @variant type=u32
@must_use public fn jump_slot_u32(key: u32, slot_count: u32) -> u32 {
    if slot_count <= 1u {
        return 0u;
    }

    // Each set bit `m` of `intervals` marks a range `[2^m, 2^(m + 1))` that
    // holds at least one candidate slot. Only ranges starting below
    // `slot_count` matter, so mask off the rest.
    let first = hash_combine_u32(key, 0u);
    let second = hash_combine_u32(key, 1u);
    var intervals = (first ^ second) & (0xffffffffu >> countLeadingZeros(slot_count - 1u));
    var draw = 2u;

    // Visit the marked ranges from the highest down. At most two are visited:
    // the second lies wholly below `slot_count` and always returns.
    while intervals != 0u {
        let low = 1u << (31u - countLeadingZeros(intervals));

        // The largest candidate in the range comes from whichever of the two
        // first values the parity of the remaining marks selects.
        let base = select(first, second, (countOneBits(intervals) & 1u) == 1u);
        var slot = low | (base & (low - 1u));

        // Walk down through smaller candidates in the same range until one is
        // below `slot_count`. A draw below the range leaves it. `low << 1u`
        // wraps to `0` for the top range, making the mask all ones.
        loop {
            if slot < slot_count {
                return slot;
            }
            slot = hash_combine_u32(key, draw) & ((low << 1u) - 1u);
            draw++;
            if slot < low {
                break;
            }
        }
        intervals ^= low;
    }
    return 0u;
}
