// Generated from src/shaders/math/integer/wide_i64.test.wesl.j2. Do not edit.
// Tests for 64-bit numbers (`U64` and `I64`, whose words are stored as `vec2u(lo, hi)`). Expected
// words were computed on the host with Python's arbitrary-precision integers, reducing each result
// modulo 2^64; small cases were also checked by hand. For the `mul_u64` tests, Python also
// checked that dropping the low product's carry, dropping or doubling a cross product, or adding
// the high product changes at least one expected value. Tests return `.words` because test
// results cannot be structs.
import nibe_gpu::math::integer::wide::{
    I64,
    U64,
    add_i64,
    add_u64,
    cmp_i64,
    cmp_u64,
    count_leading_zeros_u64,
    i64_from_i32,
    mul_i64,
    mul_u64,
    neg_i64,
    sign_i64,
    sub_i64,
    sub_u64,
    u64_from_u32
};

// Values used by several tests. Unsigned tests reuse their bits through `U64(value.words)`.
const i64_min = I64(vec2u(0u, 0x80000000u));
const i64_max = I64(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu));
const minus_one = I64(vec2u(0xFFFFFFFFu));
const one = I64(vec2u(1u, 0u));

// `u64_from_u32`

// The high word is zero, even when the input's top bit is set.
@expects(vec4u(0x80000000u, 0u, 0xFFFFFFFFu, 0u))
fn test_u64_from_u32() -> vec4u {
    return vec4u(u64_from_u32(0x80000000u).words, u64_from_u32(0xFFFFFFFFu).words);
}

// `i64_from_i32`

@expects(vec4u(0u, 0u, 0x7FFFFFFFu, 0u))
fn test_i64_from_i32_nonnegative() -> vec4u {
    return vec4u(i64_from_i32(0i).words, i64_from_i32(2147483647i).words);
}

@expects(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0x80000000u, 0xFFFFFFFFu))
fn test_i64_from_i32_negative() -> vec4u {
    return vec4u(i64_from_i32(-1i).words, i64_from_i32(-2147483647i - 1i).words);
}

// `add_i64`

// `0xFFFFFFFF + 1` carries into the high word.
@expects(vec2u(0u, 1u))
fn test_add_i64_carries_into_high_word() -> vec2u {
    return add_i64(I64(vec2u(0xFFFFFFFFu, 0u)), one).words;
}

// `-1 + 1 = 0`: both words wrap.
@expects(vec2u(0u, 0u))
fn test_add_i64_minus_one_plus_one() -> vec2u {
    return add_i64(minus_one, one).words;
}

// `2^63 - 1 + 1` wraps to `-2^63`.
@expects(vec2u(0u, 0x80000000u))
fn test_add_i64_wraps_at_max() -> vec2u {
    return add_i64(i64_max, one).words;
}

// `(2^32 + 7) + (3 * 2^32 + 0xFFFFFFF0) = 4 * 2^32 + 0xFFFFFFF7`; no carry.
@expects(vec2u(0xFFFFFFF7u, 4u))
fn test_add_i64_no_carry() -> vec2u {
    return add_i64(I64(vec2u(7u, 1u)), I64(vec2u(0xFFFFFFF0u, 3u))).words;
}

// `add_u64`

// `(2^64 - 1) + 1` wraps to zero.
@expects(vec2u(0u, 0u))
fn test_add_u64_wraps_to_zero() -> vec2u {
    return add_u64(U64(minus_one.words), U64(one.words)).words;
}

// `(2^64 - 1) + (2^64 - 1) = 2^65 - 2`, which wraps to `2^64 - 2`.
@expects(vec2u(0xFFFFFFFEu, 0xFFFFFFFFu))
fn test_add_u64_max_plus_max() -> vec2u {
    return add_u64(U64(minus_one.words), U64(minus_one.words)).words;
}

// `(5 * 2^32 + 0xFFFFFFFF) + (2 * 2^32 + 1) = 8 * 2^32`: the low word carries.
@expects(vec2u(0u, 8u))
fn test_add_u64_carries_into_high_word() -> vec2u {
    return add_u64(U64(vec2u(0xFFFFFFFFu, 5u)), U64(vec2u(1u, 2u))).words;
}

// `0x9ABCDEF0_80000001 + 0x76543210_80000002`: both words carry, and the high carry is dropped.
@expects(vec2u(3u, 0x11111101u))
fn test_add_u64_both_words_carry() -> vec2u {
    return add_u64(U64(vec2u(0x80000001u, 0x9ABCDEF0u)), U64(vec2u(0x80000002u, 0x76543210u)))
            .words;
}

// `sub_i64`

// `2^32 - 1` borrows from the high word.
@expects(vec2u(0xFFFFFFFFu, 0u))
fn test_sub_i64_borrows_from_high_word() -> vec2u {
    return sub_i64(I64(vec2u(0u, 1u)), one).words;
}

// `0 - 1 = -1`: both words wrap.
@expects(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_sub_i64_zero_minus_one() -> vec2u {
    return sub_i64(I64(vec2u(0u)), one).words;
}

// `-2^63 - 1` wraps to `2^63 - 1`.
@expects(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu))
fn test_sub_i64_wraps_at_min() -> vec2u {
    return sub_i64(i64_min, one).words;
}

// Operand order matters: `(5 * 2^32 + 9) - (2 * 2^32 + 4) = 3 * 2^32 + 5`.
@expects(vec2u(5u, 3u))
fn test_sub_i64_no_borrow() -> vec2u {
    return sub_i64(I64(vec2u(9u, 5u)), I64(vec2u(4u, 2u))).words;
}

// `sub_u64`

// `0 - 1` wraps to `2^64 - 1`.
@expects(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_sub_u64_zero_minus_one() -> vec2u {
    return sub_u64(U64(vec2u(0u)), U64(one.words)).words;
}

// `(5 * 2^32) - (2 * 2^32 + 1) = 2 * 2^32 + 0xFFFFFFFF`: the low word borrows.
@expects(vec2u(0xFFFFFFFFu, 2u))
fn test_sub_u64_borrows_from_high_word() -> vec2u {
    return sub_u64(U64(vec2u(0u, 5u)), U64(vec2u(1u, 2u))).words;
}

// `1 - (2^64 - 1)` wraps to `2`.
@expects(vec2u(2u, 0u))
fn test_sub_u64_one_minus_max() -> vec2u {
    return sub_u64(U64(one.words), U64(minus_one.words)).words;
}

// `0x9ABCDEF0_12345678 - 0x12345678_9ABCDEF0`: the low word borrows.
@expects(vec2u(0x77777788u, 0x88888877u))
fn test_sub_u64_mixed() -> vec2u {
    return sub_u64(U64(vec2u(0x12345678u, 0x9ABCDEF0u)), U64(vec2u(0x9ABCDEF0u, 0x12345678u)))
            .words;
}

// `mul_u64`

// `0x9ABCDEF0_12345678 * 0x87654321_0FEDCBA9`: the low 64 bits of the product in
// `test_mul_wide_u64_mixed`.
@expects(vec2u(0x9A363D38u, 0xD18203E8u))
fn test_mul_u64_mixed() -> vec2u {
    return mul_u64(U64(vec2u(0x12345678u, 0x9ABCDEF0u)), U64(vec2u(0x0FEDCBA9u, 0x87654321u)))
            .words;
}

// `0x3_DEADBEEF * 0x5_CAFEBABE`: the cross products `0xDEADBEEF * 5` and `3 * 0xCAFEBABE` differ,
// both exceed 32 bits, and the low product carries into the high word.
@expects(vec2u(0x88CF5B62u, 0x6AF39660u))
fn test_mul_u64_cross_products() -> vec2u {
    return mul_u64(U64(vec2u(0xDEADBEEFu, 3u)), U64(vec2u(0xCAFEBABEu, 5u))).words;
}

// Products of 2^64 or more wrap: `(2^64 - 1)^2` leaves `1`, and `2^32 * 2^32` leaves `0`.
@expects(vec4u(1u, 0u, 0u, 0u))
fn test_mul_u64_wraps() -> vec4u {
    let max = U64(minus_one.words);
    let two_to_32 = U64(vec2u(0u, 1u));
    return vec4u(mul_u64(max, max).words, mul_u64(two_to_32, two_to_32).words);
}

// `mul_i64`

// `-3 * 5 = -15` and `-1 * -1 = 1`.
@expects(vec4u(0xFFFFFFF1u, 0xFFFFFFFFu, 1u, 0u))
fn test_mul_i64_small() -> vec4u {
    return vec4u(
            mul_i64(I64(vec2u(0xFFFFFFFDu, 0xFFFFFFFFu)), I64(vec2u(5u, 0u))).words,
            mul_i64(minus_one, minus_one).words,
        );
}

// `-2^63 * -1 = 2^63` wraps back to `-2^63`.
@expects(vec2u(0u, 0x80000000u))
fn test_mul_i64_min_times_minus_one() -> vec2u {
    return mul_i64(i64_min, minus_one).words;
}

// `A = 0x12345678_9ABCDEF0` and `B = 0x0FEDCBA9_87654321`: `A * -B` and `-A * -B`, keeping the low
// 64 bits of the products in the `mul_wide_i64` tests.
@expects(vec4u(0x1A9E7310u, 0xDDC92770u, 0xE5618CF0u, 0x2236D88Fu))
fn test_mul_i64_large_signs() -> vec4u {
    let minus_b = I64(vec2u(0x789ABCDFu, 0xF0123456u));
    let positive_a = I64(vec2u(0x9ABCDEF0u, 0x12345678u));
    let minus_a = I64(vec2u(0x65432110u, 0xEDCBA987u));
    return vec4u(mul_i64(positive_a, minus_b).words, mul_i64(minus_a, minus_b).words);
}

// `neg_i64`

@expects(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 1u, 0u))
fn test_neg_i64_one_and_minus_one() -> vec4u {
    return vec4u(neg_i64(one).words, neg_i64(minus_one).words);
}

// `-2^32`: the zero low word must not borrow from the high word.
@expects(vec2u(0u, 0xFFFFFFFFu))
fn test_neg_i64_zero_low_word() -> vec2u {
    return neg_i64(I64(vec2u(0u, 1u))).words;
}

// `-(3 * 2^32 + 5) = 2^64 - 3 * 2^32 - 5`.
@expects(vec2u(0xFFFFFFFBu, 0xFFFFFFFCu))
fn test_neg_i64_both_words() -> vec2u {
    return neg_i64(I64(vec2u(5u, 3u))).words;
}

// The minimum has no positive counterpart and is returned unchanged.
@expects(vec4u(0u, 0x80000000u, 0u, 0u))
fn test_neg_i64_min_and_zero() -> vec4u {
    return vec4u(neg_i64(i64_min).words, neg_i64(I64(vec2u(0u))).words);
}

// `cmp_i64`

// Lanes: `-2^63` vs `1` and `2^63 - 1` vs `-1` have differences that overflow, and
// `-1` vs `0` has a high word that is large when read as unsigned.
@expects(vec3i(-1i, 1i, -1i))
fn test_cmp_i64_signs() -> vec3i {
    return vec3i(
            cmp_i64(i64_min, one),
            cmp_i64(i64_max, minus_one),
            cmp_i64(minus_one, I64(vec2u(0u))),
        );
}

// Equal high words compare the low words as unsigned, even when the high word is negative.
@expects(vec4i(1i, -1i, 1i, -1i))
fn test_cmp_i64_low_words() -> vec4i {
    return vec4i(
            cmp_i64(I64(vec2u(0x80000000u, 7u)), I64(vec2u(0x7FFFFFFFu, 7u))),
            cmp_i64(I64(vec2u(0x7FFFFFFFu, 7u)), I64(vec2u(0x80000000u, 7u))),
            cmp_i64(I64(vec2u(0xFFFFFFFFu, 0xFFFFFFF0u)), I64(vec2u(1u, 0xFFFFFFF0u))),
            cmp_i64(I64(vec2u(1u, 0xFFFFFFF0u)), I64(vec2u(0xFFFFFFFFu, 0xFFFFFFF0u))),
        );
}

// The high word decides when it differs, whatever the low words.
@expects(vec4i(0i, 0i, 1i, -1i))
fn test_cmp_i64_equal_and_high_words() -> vec4i {
    return vec4i(
            cmp_i64(I64(vec2u(5u, 9u)), I64(vec2u(5u, 9u))),
            cmp_i64(i64_min, i64_min),
            cmp_i64(I64(vec2u(0u, 3u)), I64(vec2u(0xFFFFFFFFu, 2u))),
            cmp_i64(I64(vec2u(0xFFFFFFFFu, 0xFFFFFFFEu)), I64(vec2u(0u, 0xFFFFFFFFu))),
        );
}

// `cmp_u64`

// The same pairs as `test_cmp_i64_signs`, read as unsigned: `2^63` vs `1`,
// `2^63 - 1` vs `2^64 - 1`, and `2^64 - 1` vs `0`.
@expects(vec3i(1i, -1i, 1i))
fn test_cmp_u64_large_values() -> vec3i {
    return vec3i(
            cmp_u64(U64(i64_min.words), U64(one.words)),
            cmp_u64(U64(i64_max.words), U64(minus_one.words)),
            cmp_u64(U64(minus_one.words), U64(vec2u(0u))),
        );
}

@expects(vec4i(1i, -1i, 0i, -1i))
fn test_cmp_u64_low_words() -> vec4i {
    return vec4i(
            cmp_u64(U64(vec2u(0x80000000u, 7u)), U64(vec2u(0x7FFFFFFFu, 7u))),
            cmp_u64(U64(vec2u(0x7FFFFFFFu, 7u)), U64(vec2u(0x80000000u, 7u))),
            cmp_u64(U64(vec2u(5u, 9u)), U64(vec2u(5u, 9u))),
            cmp_u64(U64(vec2u(0xFFFFFFFFu, 2u)), U64(vec2u(0u, 3u))),
        );
}

// `count_leading_zeros_u64`

// Checks zero, a number with its most significant bit set, and numbers whose
// first `1` falls on either side of the split between the two 32-bit halves.
@expects(vec4u(64u, 0u, 31u, 32u))
fn test_count_leading_zeros_u64_boundaries() -> vec4u {
    return vec4u(
            count_leading_zeros_u64(U64(vec2u(0u))),
            count_leading_zeros_u64(U64(vec2u(0u, 0x80000000u))),
            count_leading_zeros_u64(U64(vec2u(0xFFFFFFFFu, 1u))),
            count_leading_zeros_u64(U64(vec2u(0x80000000u, 0u))),
        );
}

// Checks counts with the first `1` in either half, including the value one
// and a number with all 64 bits set. Bits after the first `1` do not affect the count.
@expects(vec4u(63u, 47u, 15u, 0u))
fn test_count_leading_zeros_u64_mixed() -> vec4u {
    return vec4u(
            count_leading_zeros_u64(U64(one.words)),
            count_leading_zeros_u64(U64(vec2u(0x00010000u, 0u))),
            count_leading_zeros_u64(U64(vec2u(0xFFFFFFFFu, 0x00010000u))),
            count_leading_zeros_u64(U64(minus_one.words)),
        );
}

// `sign_i64`

// Lanes: zero, a low word with its top bit set, a high word alone, and the maximum.
@expects(vec4i(0i, 1i, 1i, 1i))
fn test_sign_i64_nonnegative() -> vec4i {
    return vec4i(
            sign_i64(I64(vec2u(0u))),
            sign_i64(I64(vec2u(0x80000000u, 0u))),
            sign_i64(I64(vec2u(0u, 1u))),
            sign_i64(i64_max),
        );
}

@expects(vec3i(-1i))
fn test_sign_i64_negative() -> vec3i {
    return vec3i(sign_i64(minus_one), sign_i64(i64_min), sign_i64(I64(vec2u(0u, 0xFFFFFFFFu))));
}
