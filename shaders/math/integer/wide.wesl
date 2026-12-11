// Generated from src/shaders/math/integer/wide.wesl.j2. Do not edit.
//! Wide integer arithmetic: results that need more than 32 bits, split into 32-bit words.
//!
//! WGSL keeps only the low 32 bits of a product or sum. These functions also return the
//! bits it drops, which is what you need for 64-bit counters, [fixed-point](https://en.wikipedia.org/wiki/Fixed-point_arithmetic) products,
//! multiply-high random generators such as [Philox](https://en.wikipedia.org/wiki/Counter-based_random_number_generator), exact geometric predicates, and
//! overflow-free test references.
//!
//! ### Word-level helpers
//!
//! - [`mul_hi`] returns only the high 32 bits of a 32-bit product. Vectors are supported here;
//!   combine it with WGSL's own `a * b`, which already gives the low word.
//! - [`add_carry`] and [`sub_borrow`] add or subtract with a [carry or borrow](https://en.wikipedia.org/wiki/Carry_%28arithmetic%29) word, so multi-word
//!   numbers can be processed one 32-bit word at a time, least significant word first. Their
//!   result is `vec2u(word, carry)`, where `y` is the carry or borrow count to pass to the
//!   next word.
//!
//! ### Wide integer types
//!
//! WGSL has no integer type wider than 32 bits, so this module defines its own:
//!
//! - [`U64`] and [`I64`] hold unsigned and signed 64-bit numbers in a `vec2u`.
//! - [`U128`] and [`I128`] hold unsigned and signed 128-bit numbers in a `vec4u`.
//! - [`I192`] holds a signed 192-bit number, the product of an `I128` and an `I64`.
//!
//! Words are stored least significant first: `words.x` holds bits 0 to 31. Signed numbers use
//! [two's complement](https://en.wikipedia.org/wiki/Two%27s_complement), so the sign is the top bit of the last word.
//!
//! The types keep signed and unsigned numbers apart, and keep wide numbers apart from other
//! `vec2u` and `vec4u` values. Build one from its words with a constructor, such as
//! [`U64(vec2u(low, high))`](nibe_gpu::math::integer::wide::U64), and read the words back with
//! `.words`. Building a signed type from an unsigned one's words, such as
//! [`I64(value.words)`](nibe_gpu::math::integer::wide::I64), reinterprets the same bits.
//!
//! WGSL operators, `select`, and `==` don't work on these types. Use the functions below, or
//! apply WGSL operations to `.words`, for example `all(a.words == b.words)` to test equality.
//! To keep numbers in a buffer, store `.words` and wrap each value on load.
//!
//! ### Wide integer arithmetic
//!
//! - [`mul_wide`] returns the full product of two 32-bit or two 64-bit numbers, in a type twice as
//!   wide. [`add_wide_u32`] returns the full sum of two `u32` values.
//! - `add`, `sub`, `neg`, and the 64-bit `mul` wrap around, as WGSL's 32-bit operators do.
//! - `cmp` and `sign` return `-1`, `0`, or `1`.
//! - [`count_leading_zeros_u64`] counts zeros before the first `1` in a 64-bit number's
//!   binary representation, starting at the most significant bit.
//! - [`u64_from_u32`], [`i64_from_i32`], [`u128_from_u64`], and [`i128_from_i64`] widen a number
//!   to the next size, keeping its value.
//!
//! For example, this returns the sign of `a * b - c * d` exactly for every `i32` input. The
//! products lie in [-2^62, 2^62], so their difference cannot wrap:
//!
//! ```wesl
//! import nibe_gpu::math::integer::wide::{mul_wide_i32, sign_i64, sub_i64};
//!
//! fn sign_of_difference(a: i32, b: i32, c: i32, d: i32) -> i32 {
//!     return sign_i64(sub_i64(mul_wide_i32(a, b), mul_wide_i32(c, d)));
//! }
//! ```

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Inputs are two's-complement signed values, so the high word carries the product's sign:
/// for example, `-1 * 1` returns `-1` and `-2147483648 * -1` returns `0`.
///
/// @family mul_hi
/// @variant type=i32
@must_use public fn mul_hi_i32(a: i32, b: i32) -> i32 {
    // Treat the operands as unsigned, then correct the high word. A negative
    // signed value `s` has the unsigned value `s + 2^32`, so the unsigned product
    // exceeds the signed one by `2^32 * b` for negative `a`, and by `2^32 * a` for
    // negative `b`. Subtracting those, modulo 2^32, gives the signed high word.
    let ua = bitcast<u32>(a);
    let ub = bitcast<u32>(b);
    let unsigned_hi = mul_hi_u32(ua, ub);
    let fix_a = select(0u, ub, a < 0i);
    let fix_b = select(0u, ua, b < 0i);
    return bitcast<i32>(unsigned_hi - fix_a - fix_b);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// @family mul_hi
/// @variant type=u32
@must_use public fn mul_hi_u32(a: u32, b: u32) -> u32 {
    // Split each operand into 16-bit halves so every partial product fits in
    // 32 bits: `a * b = p3 * 2^32 + (p1 + p2) * 2^16 + p0`.
    let half_mask = 65535u;
    let half_shift = 16u;
    let a_lo = a & half_mask;
    let a_hi = a >> half_shift;
    let b_lo = b & half_mask;
    let b_hi = b >> half_shift;
    let p0 = a_lo * b_lo;
    let p1 = a_lo * b_hi;
    let p2 = a_hi * b_lo;
    let p3 = a_hi * b_hi;

    // Sum the terms landing in bits `16..31`; at most `3 * 0xFFFF`, so it cannot
    // overflow. Its bits from `16` up carry into the high word.
    let mid = (p0 >> half_shift) + (p1 & half_mask) + (p2 & half_mask);
    return p3 + (p1 >> half_shift) + (p2 >> half_shift) + (mid >> half_shift);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// Inputs are two's-complement signed values, so the high word carries the product's sign:
/// for example, `-1 * 1` returns `-1` and `-2147483648 * -1` returns `0`.
///
/// @family mul_hi
/// @variant type=vec2i
@must_use public fn mul_hi_vec2i(a: vec2i, b: vec2i) -> vec2i {
    // Treat the operands as unsigned, then correct the high word. A negative
    // signed value `s` has the unsigned value `s + 2^32`, so the unsigned product
    // exceeds the signed one by `2^32 * b` for negative `a`, and by `2^32 * a` for
    // negative `b`. Subtracting those, modulo 2^32, gives the signed high word.
    let ua = bitcast<vec2u>(a);
    let ub = bitcast<vec2u>(b);
    let unsigned_hi = mul_hi_vec2u(ua, ub);
    let fix_a = select(vec2u(0u), ub, a < vec2i(0i));
    let fix_b = select(vec2u(0u), ua, b < vec2i(0i));
    return bitcast<vec2i>(unsigned_hi - fix_a - fix_b);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// @family mul_hi
/// @variant type=vec2u
@must_use public fn mul_hi_vec2u(a: vec2u, b: vec2u) -> vec2u {
    // Split each operand into 16-bit halves so every partial product fits in
    // 32 bits: `a * b = p3 * 2^32 + (p1 + p2) * 2^16 + p0`.
    let half_mask = vec2u(65535u);
    let half_shift = vec2u(16u);
    let a_lo = a & half_mask;
    let a_hi = a >> half_shift;
    let b_lo = b & half_mask;
    let b_hi = b >> half_shift;
    let p0 = a_lo * b_lo;
    let p1 = a_lo * b_hi;
    let p2 = a_hi * b_lo;
    let p3 = a_hi * b_hi;

    // Sum the terms landing in bits `16..31`; at most `3 * 0xFFFF`, so it cannot
    // overflow. Its bits from `16` up carry into the high word.
    let mid = (p0 >> half_shift) + (p1 & half_mask) + (p2 & half_mask);
    return p3 + (p1 >> half_shift) + (p2 >> half_shift) + (mid >> half_shift);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// Inputs are two's-complement signed values, so the high word carries the product's sign:
/// for example, `-1 * 1` returns `-1` and `-2147483648 * -1` returns `0`.
///
/// @family mul_hi
/// @variant type=vec3i
@must_use public fn mul_hi_vec3i(a: vec3i, b: vec3i) -> vec3i {
    // Treat the operands as unsigned, then correct the high word. A negative
    // signed value `s` has the unsigned value `s + 2^32`, so the unsigned product
    // exceeds the signed one by `2^32 * b` for negative `a`, and by `2^32 * a` for
    // negative `b`. Subtracting those, modulo 2^32, gives the signed high word.
    let ua = bitcast<vec3u>(a);
    let ub = bitcast<vec3u>(b);
    let unsigned_hi = mul_hi_vec3u(ua, ub);
    let fix_a = select(vec3u(0u), ub, a < vec3i(0i));
    let fix_b = select(vec3u(0u), ua, b < vec3i(0i));
    return bitcast<vec3i>(unsigned_hi - fix_a - fix_b);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// @family mul_hi
/// @variant type=vec3u
@must_use public fn mul_hi_vec3u(a: vec3u, b: vec3u) -> vec3u {
    // Split each operand into 16-bit halves so every partial product fits in
    // 32 bits: `a * b = p3 * 2^32 + (p1 + p2) * 2^16 + p0`.
    let half_mask = vec3u(65535u);
    let half_shift = vec3u(16u);
    let a_lo = a & half_mask;
    let a_hi = a >> half_shift;
    let b_lo = b & half_mask;
    let b_hi = b >> half_shift;
    let p0 = a_lo * b_lo;
    let p1 = a_lo * b_hi;
    let p2 = a_hi * b_lo;
    let p3 = a_hi * b_hi;

    // Sum the terms landing in bits `16..31`; at most `3 * 0xFFFF`, so it cannot
    // overflow. Its bits from `16` up carry into the high word.
    let mid = (p0 >> half_shift) + (p1 & half_mask) + (p2 & half_mask);
    return p3 + (p1 >> half_shift) + (p2 >> half_shift) + (mid >> half_shift);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// Inputs are two's-complement signed values, so the high word carries the product's sign:
/// for example, `-1 * 1` returns `-1` and `-2147483648 * -1` returns `0`.
///
/// @family mul_hi
/// @variant type=vec4i
@must_use public fn mul_hi_vec4i(a: vec4i, b: vec4i) -> vec4i {
    // Treat the operands as unsigned, then correct the high word. A negative
    // signed value `s` has the unsigned value `s + 2^32`, so the unsigned product
    // exceeds the signed one by `2^32 * b` for negative `a`, and by `2^32 * a` for
    // negative `b`. Subtracting those, modulo 2^32, gives the signed high word.
    let ua = bitcast<vec4u>(a);
    let ub = bitcast<vec4u>(b);
    let unsigned_hi = mul_hi_vec4u(ua, ub);
    let fix_a = select(vec4u(0u), ub, a < vec4i(0i));
    let fix_b = select(vec4u(0u), ua, b < vec4i(0i));
    return bitcast<vec4i>(unsigned_hi - fix_a - fix_b);
}

/// Returns the high 32 bits of the full 64-bit product `a * b`, the part that `a * b` discards.
///
/// Works on each component separately.
///
/// @family mul_hi
/// @variant type=vec4u
@must_use public fn mul_hi_vec4u(a: vec4u, b: vec4u) -> vec4u {
    // Split each operand into 16-bit halves so every partial product fits in
    // 32 bits: `a * b = p3 * 2^32 + (p1 + p2) * 2^16 + p0`.
    let half_mask = vec4u(65535u);
    let half_shift = vec4u(16u);
    let a_lo = a & half_mask;
    let a_hi = a >> half_shift;
    let b_lo = b & half_mask;
    let b_hi = b >> half_shift;
    let p0 = a_lo * b_lo;
    let p1 = a_lo * b_hi;
    let p2 = a_hi * b_lo;
    let p3 = a_hi * b_hi;

    // Sum the terms landing in bits `16..31`; at most `3 * 0xFFFF`, so it cannot
    // overflow. Its bits from `16` up carry into the high word.
    let mid = (p0 >> half_shift) + (p1 & half_mask) + (p2 & half_mask);
    return p3 + (p1 >> half_shift) + (p2 >> half_shift) + (mid >> half_shift);
}

/// Returns `a + b + carry_in` as `vec2u(sum, carry_out)`, where `sum` is the low 32 bits of the
/// total and `carry_out` is the number of times it wrapped past 2^32.
///
/// To add multi-word numbers, call this once per word, least significant first, passing
/// each call's `carry_out` as the next call's `carry_in`, and `0` for the first word.
/// Use [`add_wide_u32`] for the full sum of two `u32` values as a [`U64`].
///
/// `carry_out` is `0` or `1` when `carry_in` is `0` or `1`, and at most `2` for larger
/// `carry_in` values.
///
/// @family add_carry
/// @variant type=u32
@must_use public fn add_carry_u32(a: u32, b: u32, carry_in: u32) -> vec2u {
    // Unsigned addition wrapped exactly when the result is smaller than an operand.
    let partial = a + b;
    let sum = partial + carry_in;
    let carry_out = select(0u, 1u, partial < a) + select(0u, 1u, sum < partial);
    return vec2u(sum, carry_out);
}

/// Returns `a - b - borrow_in` as `vec2u(difference, borrow_out)`, where `difference` is the low
/// 32 bits of the result and `borrow_out` is the number of times 2^32 had to be borrowed to
/// keep it nonnegative. That is, `a - b - borrow_in = difference - borrow_out * 2^32`.
///
/// To subtract multi-word numbers, call this once per word, least significant first,
/// passing each call's `borrow_out` as the next call's `borrow_in`, and `0` for the first word.
///
/// `borrow_out` is `0` or `1` when `borrow_in` is `0` or `1`, and at most `2` for larger
/// `borrow_in` values.
///
/// @family sub_borrow
/// @variant type=u32
@must_use public fn sub_borrow_u32(a: u32, b: u32, borrow_in: u32) -> vec2u {
    // Unsigned subtraction wrapped exactly when the subtrahend is larger.
    let partial = a - b;
    let difference = partial - borrow_in;
    let borrow_out = select(0u, 1u, b > a) + select(0u, 1u, borrow_in > partial);
    return vec2u(difference, borrow_out);
}

/// An unsigned 64-bit integer.
public struct U64 {
    /// The number's bits, least significant word first: `x` holds bits 0 to 31 and `y` holds
    /// bits 32 to 63.
    words: vec2u,
}

/// An unsigned 128-bit integer.
public struct U128 {
    /// The number's bits, least significant word first: `x` holds bits 0 to 31 and `w` holds
    /// bits 96 to 127.
    words: vec4u,
}

/// A signed 64-bit integer.
///
/// Negative numbers use two's complement.
public struct I64 {
    /// The number's bits, least significant word first: `x` holds bits 0 to 31 and `y` holds
    /// bits 32 to 63.
    words: vec2u,
}

/// A signed 128-bit integer.
///
/// Negative numbers use two's complement.
public struct I128 {
    /// The number's bits, least significant word first: `x` holds bits 0 to 31 and `w` holds
    /// bits 96 to 127.
    words: vec4u,
}

/// A signed 192-bit integer, wide enough for the product of an [`I128`] and an [`I64`].
///
/// Negative numbers use two's complement.
public struct I192 {
    /// Bits 0 to 127, least significant word first.
    low: vec4u,

    /// Bits 128 to 191, least significant word first. The top bit is the sign.
    high: vec2u,
}

// Adds two 64-bit bit patterns, wrapping modulo 2^64.
fn add_words_64(a: vec2u, b: vec2u) -> vec2u {
    let low = add_carry_u32(a.x, b.x, 0u);
    return vec2u(low.x, a.y + b.y + low.y);
}

// Subtracts two 64-bit bit patterns, wrapping modulo 2^64.
fn sub_words_64(a: vec2u, b: vec2u) -> vec2u {
    let low = sub_borrow_u32(a.x, b.x, 0u);
    return vec2u(low.x, a.y - b.y - low.y);
}

// Multiplies two 64-bit bit patterns, keeping the low 64 bits of the product.
fn mul_words_64(a: vec2u, b: vec2u) -> vec2u {
    // Only the low 32 bits of each cross product reach bits `32` to `63`.
    let low = mul_wide_words_32(a.x, b.x);
    return vec2u(low.x, low.y + a.x * b.y + a.y * b.x);
}

// Returns the full 64-bit product of two `u32` values as `vec2u(low, high)`.
fn mul_wide_words_32(a: u32, b: u32) -> vec2u {
    return vec2u(a * b, mul_hi_u32(a, b));
}

// Returns the full 128-bit product of two unsigned 64-bit bit patterns.
fn mul_wide_words_64(a: vec2u, b: vec2u) -> vec4u {
    // Schoolbook multiplication: four 64-bit partial products, one per pair of
    // words, summed by column with carries.
    let p00 = mul_wide_words_32(a.x, b.x);
    let p01 = mul_wide_words_32(a.x, b.y);
    let p10 = mul_wide_words_32(a.y, b.x);
    let p11 = mul_wide_words_32(a.y, b.y);

    // Word 1 sums three terms and can carry up to 2 into word 2.
    let w1_first = add_carry_u32(p00.y, p01.x, 0u);
    let w1 = add_carry_u32(w1_first.x, p10.x, 0u);
    let carry1 = w1_first.y + w1.y;

    // Word 2 likewise; the product fits in 128 bits, so word 3 takes the last
    // carry without wrapping.
    let w2_first = add_carry_u32(p01.y, p10.y, carry1);
    let w2 = add_carry_u32(w2_first.x, p11.x, 0u);
    let carry2 = w2_first.y + w2.y;
    return vec4u(p00.x, w1.x, w2.x, p11.y + carry2);
}

// Adds two 128-bit bit patterns, wrapping modulo 2^128.
fn add_words_128(a: vec4u, b: vec4u) -> vec4u {
    let w0 = add_carry_u32(a.x, b.x, 0u);
    let w1 = add_carry_u32(a.y, b.y, w0.y);
    let w2 = add_carry_u32(a.z, b.z, w1.y);
    return vec4u(w0.x, w1.x, w2.x, a.w + b.w + w2.y);
}

// Subtracts two 128-bit bit patterns, wrapping modulo 2^128.
fn sub_words_128(a: vec4u, b: vec4u) -> vec4u {
    let w0 = sub_borrow_u32(a.x, b.x, 0u);
    let w1 = sub_borrow_u32(a.y, b.y, w0.y);
    let w2 = sub_borrow_u32(a.z, b.z, w1.y);
    return vec4u(w0.x, w1.x, w2.x, a.w - b.w - w2.y);
}

// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than `b`.
fn cmp_word_u32(a: u32, b: u32) -> i32 {
    return select(0i, 1i, a > b) - select(0i, 1i, a < b);
}

// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than
// `b`, reading both as two's-complement signed values.
fn cmp_word_i32(a: u32, b: u32) -> i32 {
    let sa = bitcast<i32>(a);
    let sb = bitcast<i32>(b);
    return select(0i, 1i, sa > sb) - select(0i, 1i, sa < sb);
}

// Finishes a 64-bit comparison from `high`, the comparison of the high words.
fn cmp_below_64(high: i32, a: vec2u, b: vec2u) -> i32 {
    // The low word decides only when the high words are equal.
    return select(high, cmp_word_u32(a.x, b.x), high == 0i);
}

// Finishes a 128-bit comparison from `top`, the comparison of the top words.
fn cmp_below_128(top: i32, a: vec4u, b: vec4u) -> i32 {
    // Each lower word decides only when every word above it is equal.
    let z = select(top, cmp_word_u32(a.z, b.z), top == 0i);
    let y = select(z, cmp_word_u32(a.y, b.y), z == 0i);
    return select(y, cmp_word_u32(a.x, b.x), y == 0i);
}

/// Returns the full product `a * b` as a [`U64`].
///
/// The low word equals WGSL's `a * b`.
///
/// @family mul_wide
/// @variant type=u32
@must_use public fn mul_wide_u32(a: u32, b: u32) -> U64 {
    return U64(mul_wide_words_32(a, b));
}

/// Returns the full product `a * b` as an [`I64`].
///
/// The words hold raw bits: the low word has the same bits as WGSL's `a * b`, and
/// `bitcast<i32>(result.words.y)` is negative exactly when the product is. Use [`sign_i64`] to
/// read the sign directly. For example, `-1 * 1` returns `I64(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))`,
/// the 64-bit pattern of `-1`.
///
/// @family mul_wide
/// @variant type=i32
@must_use public fn mul_wide_i32(a: i32, b: i32) -> I64 {
    // Unsigned multiplication gives the same low 32 bits as signed multiplication.
    let lo = bitcast<u32>(a) * bitcast<u32>(b);
    return I64(vec2u(lo, bitcast<u32>(mul_hi_i32(a, b))));
}

/// Returns the full sum `a + b` as a [`U64`]. The high word is `0` or `1`.
///
@must_use public fn add_wide_u32(a: u32, b: u32) -> U64 {
    return U64(add_carry_u32(a, b, 0u));
}

/// Returns `value` as a [`U64`].
///
@must_use public fn u64_from_u32(value: u32) -> U64 {
    return U64(vec2u(value, 0u));
}

/// Returns `value` as an [`I64`], [sign-extended](https://en.wikipedia.org/wiki/Sign_extension).
///
@must_use public fn i64_from_i32(value: i32) -> I64 {
    return I64(vec2u(bitcast<u32>(value), select(0u, 0xFFFFFFFFu, value < 0i)));
}

/// Returns `value` as a [`U128`].
///
@must_use public fn u128_from_u64(value: U64) -> U128 {
    return U128(vec4u(value.words, 0u, 0u));
}

/// Returns `value` as an [`I128`], [sign-extended](https://en.wikipedia.org/wiki/Sign_extension).
///
@must_use public fn i128_from_i64(value: I64) -> I128 {
    let extension = select(0u, 0xFFFFFFFFu, bitcast<i32>(value.words.y) < 0i);
    return I128(vec4u(value.words, extension, extension));
}

/// Returns `a + b`, wrapping modulo 2^64.
///
/// A sum of 2^64 or more wraps around to a smaller number.
///
@must_use public fn add_u64(a: U64, b: U64) -> U64 {
    return U64(add_words_64(a.words, b.words));
}

/// Returns `a - b`, wrapping modulo 2^64.
///
/// When `b` is greater than `a`, the difference wraps around to a large number.
///
@must_use public fn sub_u64(a: U64, b: U64) -> U64 {
    return U64(sub_words_64(a.words, b.words));
}

/// Returns the low 64 bits of `a * b`, wrapping modulo 2^64.
///
/// Use [`mul_wide_u64`] for the full 128-bit product.
///
@must_use public fn mul_u64(a: U64, b: U64) -> U64 {
    // Two's-complement multiplication keeps the same low bits as unsigned multiplication.
    return U64(mul_words_64(a.words, b.words));
}

/// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than `b`.
///
@must_use public fn cmp_u64(a: U64, b: U64) -> i32 {
    return cmp_below_64(cmp_word_u32(a.words.y, b.words.y), a.words, b.words);
}

/// Returns `a + b`, wrapping modulo 2^128.
///
/// A sum of 2^128 or more wraps around to a smaller number.
///
@must_use public fn add_u128(a: U128, b: U128) -> U128 {
    return U128(add_words_128(a.words, b.words));
}

/// Returns `a - b`, wrapping modulo 2^128.
///
/// When `b` is greater than `a`, the difference wraps around to a large number.
///
@must_use public fn sub_u128(a: U128, b: U128) -> U128 {
    return U128(sub_words_128(a.words, b.words));
}

/// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than `b`.
///
@must_use public fn cmp_u128(a: U128, b: U128) -> i32 {
    return cmp_below_128(cmp_word_u32(a.words.w, b.words.w), a.words, b.words);
}

/// Returns `a + b`, wrapping modulo 2^64.
///
/// A sum outside [-2^63, 2^63) wraps to the other end of the range.
///
@must_use public fn add_i64(a: I64, b: I64) -> I64 {
    return I64(add_words_64(a.words, b.words));
}

/// Returns `a - b`, wrapping modulo 2^64.
///
/// A difference outside [-2^63, 2^63) wraps to the other end of the range.
///
@must_use public fn sub_i64(a: I64, b: I64) -> I64 {
    return I64(sub_words_64(a.words, b.words));
}

/// Returns the low 64 bits of `a * b`, wrapping modulo 2^64.
///
/// Use [`mul_wide_i64`] for the full 128-bit product.
///
@must_use public fn mul_i64(a: I64, b: I64) -> I64 {
    // Two's-complement multiplication keeps the same low bits as unsigned multiplication.
    return I64(mul_words_64(a.words, b.words));
}

/// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than `b`.
///
@must_use public fn cmp_i64(a: I64, b: I64) -> i32 {
    return cmp_below_64(cmp_word_i32(a.words.y, b.words.y), a.words, b.words);
}

/// Returns `a + b`, wrapping modulo 2^128.
///
/// A sum outside [-2^127, 2^127) wraps to the other end of the range.
///
@must_use public fn add_i128(a: I128, b: I128) -> I128 {
    return I128(add_words_128(a.words, b.words));
}

/// Returns `a - b`, wrapping modulo 2^128.
///
/// A difference outside [-2^127, 2^127) wraps to the other end of the range.
///
@must_use public fn sub_i128(a: I128, b: I128) -> I128 {
    return I128(sub_words_128(a.words, b.words));
}

/// Returns `-1`, `0`, or `1` as `a` is less than, equal to, or greater than `b`.
///
@must_use public fn cmp_i128(a: I128, b: I128) -> i32 {
    return cmp_below_128(cmp_word_i32(a.words.w, b.words.w), a.words, b.words);
}

/// Returns `-value`, wrapping modulo 2^64.
///
/// The minimum, -2^63, has no positive counterpart and is returned unchanged.
///
@must_use public fn neg_i64(value: I64) -> I64 {
    return I64(sub_words_64(vec2u(0u), value.words));
}

/// Returns `-1`, `0`, or `1` as `value` is negative, zero, or positive.
///
@must_use public fn sign_i64(value: I64) -> i32 {
    let nonzero = select(0i, 1i, any(value.words != vec2u(0u)));
    return select(nonzero, -1i, bitcast<i32>(value.words.y) < 0i);
}

/// Returns the number of consecutive zero bits before the first `1`, starting
/// at the most significant bit of `value`.
///
/// The result ranges from `0` to `64`; zero gives `64`.
/// For example, `1` gives `63` and `2^32` gives `31`.
/// Use WGSL's `countLeadingZeros` for a single 32-bit number.
///
@must_use public fn count_leading_zeros_u64(value: U64) -> u32 {
    let words = value.words;
    return select(32u + countLeadingZeros(words.x), countLeadingZeros(words.y), words.y != 0u);
}

/// Returns the full 128-bit product `a * b`.
///
@must_use public fn mul_wide_u64(a: U64, b: U64) -> U128 {
    return U128(mul_wide_words_64(a.words, b.words));
}

/// Returns the full 128-bit product `a * b`.
///
/// The product is exact for every input: it lies in [-2^126 + 2^63, 2^126].
///
@must_use public fn mul_wide_i64(a: I64, b: I64) -> I128 {
    // Multiply the bit patterns as unsigned, then correct the high half: a
    // negative signed value `s` has the unsigned value `s + 2^64`, so the
    // unsigned product exceeds the signed one by `2^64 * b` for negative `a`, and
    // by `2^64 * a` for negative `b`.
    let product = mul_wide_words_64(a.words, b.words);
    let fix_a = select(vec2u(0u), b.words, bitcast<i32>(a.words.y) < 0i);
    let fix_b = select(vec2u(0u), a.words, bitcast<i32>(b.words.y) < 0i);
    let high = sub_words_64(sub_words_64(product.zw, fix_a), fix_b);
    return I128(vec4u(product.xy, high));
}

/// Returns `-value`, wrapping modulo 2^128.
///
/// The minimum, -2^127, has no positive counterpart and is returned unchanged.
///
@must_use public fn neg_i128(value: I128) -> I128 {
    return I128(sub_words_128(vec4u(0u), value.words));
}

/// Returns `-1`, `0`, or `1` as `value` is negative, zero, or positive.
///
@must_use public fn sign_i128(value: I128) -> i32 {
    let nonzero = select(0i, 1i, any(value.words != vec4u(0u)));
    return select(nonzero, -1i, bitcast<i32>(value.words.w) < 0i);
}

/// Returns the full 192-bit product `a * b`.
///
/// The product is exact for every input: it lies within [-2^190, 2^190].
///
@must_use public fn mul_wide_i128_i64(a: I128, b: I64) -> I192 {
    // Multiply the bit patterns as unsigned, in two 64-bit halves of `a`: the
    // high half's product lands 64 bits up.
    let low_half = mul_wide_words_64(a.words.xy, b.words);
    let high_half = mul_wide_words_64(a.words.zw, b.words);
    let upper = add_words_128(vec4u(low_half.zw, 0u, 0u), high_half);

    // Correct for signs, modulo 2^192: a negative `a` has the unsigned value
    // `a + 2^128`, adding `2^128 * b`, and a negative `b` has the unsigned value
    // `b + 2^64`, adding `2^64 * a`.
    let fix_b = select(vec4u(0u), a.words, bitcast<i32>(b.words.y) < 0i);
    let fix_a = select(vec2u(0u), b.words, bitcast<i32>(a.words.w) < 0i);
    let corrected = sub_words_128(sub_words_128(upper, fix_b), vec4u(0u, 0u, fix_a));
    return I192(vec4u(low_half.xy, corrected.xy), corrected.zw);
}

/// Returns `a + b`, wrapping modulo 2^192.
///
/// A sum outside [-2^191, 2^191) wraps to the other end of the range.
///
@must_use public fn add_i192(a: I192, b: I192) -> I192 {
    let w0 = add_carry_u32(a.low.x, b.low.x, 0u);
    let w1 = add_carry_u32(a.low.y, b.low.y, w0.y);
    let w2 = add_carry_u32(a.low.z, b.low.z, w1.y);
    let w3 = add_carry_u32(a.low.w, b.low.w, w2.y);
    let w4 = add_carry_u32(a.high.x, b.high.x, w3.y);
    return I192(vec4u(w0.x, w1.x, w2.x, w3.x), vec2u(w4.x, a.high.y + b.high.y + w4.y));
}

/// Returns `-1`, `0`, or `1` as `value` is negative, zero, or positive.
///
@must_use public fn sign_i192(value: I192) -> i32 {
    let nonzero = any(value.low != vec4u(0u)) || any(value.high != vec2u(0u));
    return select(select(0i, 1i, nonzero), -1i, bitcast<i32>(value.high.y) < 0i);
}
