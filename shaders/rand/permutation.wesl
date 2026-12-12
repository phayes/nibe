// Generated from src/shaders/rand/permutation.wesl.j2. Do not edit.
//! Permute sample indices without storing a shuffle table.

/// Returns `(index * multiplier + offset) mod count` in [0, `count`).
///
/// `count` must be a power of two from 1 through 2^31. `multiplier` must be
/// odd, so it is coprime to `count`. For fixed parameters, the first `count`
/// indices visit every output exactly once, starting at `offset` modulo `count`.
/// The sequence then repeats. A count of 1 always gives 0.
/// The stride is constant modulo `count`, so this does not produce a random shuffle.
///
/// Multiplication and addition wrap modulo 2^32, preserving the exact result
/// modulo `count`.
@must_use public fn permute_pow2(index: u32, count: u32, multiplier: u32, offset: u32) -> u32 {
    return (index * multiplier + offset) & (count - 1u);
}
