// Generated from src/shaders/math/integer/wide_i128.test.wesl.j2. Do not edit.
// Tests for 64x64-bit products and 128-bit numbers (`U128` and `I128`, whose words are stored
// least significant first). Expected words and comparison results were computed on the host with
// Python's arbitrary-precision integers, reducing each result modulo 2^128 and reading `I128`
// words as two's complement; small cases were also checked by hand. Tests return `.words`
// because test results cannot be structs.
import nibe_gpu::math::integer::wide::{
    I128,
    I64,
    U128,
    U64,
    add_i128,
    add_u128,
    cmp_i128,
    cmp_u128,
    i128_from_i64,
    mul_wide_i64,
    mul_wide_u64,
    neg_i128,
    sign_i128,
    sub_i128,
    sub_u128,
    u128_from_u64
};

const i64_min = I64(vec2u(0u, 0x80000000u));
const i64_max = I64(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu));
const i128_min = I128(vec4u(0u, 0u, 0u, 0x80000000u));
const i128_max = I128(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0x7FFFFFFFu));
const minus_one = I128(vec4u(0xFFFFFFFFu));
const one = I128(vec4u(1u, 0u, 0u, 0u));

// `X = 0x01234567_89ABCDEF_FEDCBA98_76543210` and `Y = 0x7FFFFFFF_00000001_80000000_FFFFFFFF`,
// shared by the add and sub tests.
const x_words = vec4u(0x76543210u, 0xFEDCBA98u, 0x89ABCDEFu, 0x01234567u);
const y_words = vec4u(0xFFFFFFFFu, 0x80000000u, 0x00000001u, 0x7FFFFFFFu);

// `u128_from_u64`

// Both words have their top bit set; the new upper words must stay zero.
@expects(vec4u(0x80000000u, 0xFFFFFFFFu, 0u, 0u))
fn test_u128_from_u64_high_bit_set() -> vec4u {
    return u128_from_u64(U64(vec2u(0x80000000u, 0xFFFFFFFFu))).words;
}

// `i128_from_i64`

// A low word with its top bit set must not affect the extension.
@expects(vec4u(0x80000000u, 0x7FFFFFFFu, 0u, 0u))
fn test_i128_from_i64_positive() -> vec4u {
    return i128_from_i64(I64(vec2u(0x80000000u, 0x7FFFFFFFu))).words;
}

@expects(vec4u(1u, 0x80000000u, 0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_i128_from_i64_negative() -> vec4u {
    return i128_from_i64(I64(vec2u(1u, 0x80000000u))).words;
}

// `mul_wide_u64`

// `(2^64 - 1)^2 = 2^128 - 2^65 + 1`: both middle columns carry 2.
@expects(vec4u(1u, 0u, 0xFFFFFFFEu, 0xFFFFFFFFu))
fn test_mul_wide_u64_max_squared() -> vec4u {
    return mul_wide_u64(U64(vec2u(0xFFFFFFFFu)), U64(vec2u(0xFFFFFFFFu))).words;
}

// `(2^33 - 1)^2`: word 1 sums three large terms and carries 2.
@expects(vec4u(1u, 0xFFFFFFFCu, 3u, 0u))
fn test_mul_wide_u64_word_one_carries_two() -> vec4u {
    return mul_wide_u64(U64(vec2u(0xFFFFFFFFu, 1u)), U64(vec2u(0xFFFFFFFFu, 1u))).words;
}

// Each test makes one partial product the only nonzero one, so it lands in its own words:
// `0xDEADBEEF * 0xCAFEBABE = 0xB092AB7B_88CF5B62`.
@expects(vec4u(0x88CF5B62u, 0xB092AB7Bu, 0u, 0u))
fn test_mul_wide_u64_low_words_only() -> vec4u {
    return mul_wide_u64(U64(vec2u(0xDEADBEEFu, 0u)), U64(vec2u(0xCAFEBABEu, 0u))).words;
}

@expects(vec4u(0u, 0x88CF5B62u, 0xB092AB7Bu, 0u))
fn test_mul_wide_u64_low_times_high() -> vec4u {
    return mul_wide_u64(U64(vec2u(0xDEADBEEFu, 0u)), U64(vec2u(0u, 0xCAFEBABEu))).words;
}

@expects(vec4u(0u, 0x88CF5B62u, 0xB092AB7Bu, 0u))
fn test_mul_wide_u64_high_times_low() -> vec4u {
    return mul_wide_u64(U64(vec2u(0u, 0xDEADBEEFu)), U64(vec2u(0xCAFEBABEu, 0u))).words;
}

@expects(vec4u(0u, 0u, 0x88CF5B62u, 0xB092AB7Bu))
fn test_mul_wide_u64_high_words_only() -> vec4u {
    return mul_wide_u64(U64(vec2u(0u, 0xDEADBEEFu)), U64(vec2u(0u, 0xCAFEBABEu))).words;
}

// `0x9ABCDEF0_12345678 * 0x87654321_0FEDCBA9`: all four partial products differ.
@expects(vec4u(0x9A363D38u, 0xD18203E8u, 0xF8A326F9u, 0x51D6CEA7u))
fn test_mul_wide_u64_mixed() -> vec4u {
    return mul_wide_u64(U64(vec2u(0x12345678u, 0x9ABCDEF0u)), U64(vec2u(0x0FEDCBA9u, 0x87654321u)))
            .words;
}

// `mul_wide_i64`

// `(-2^63)^2 = 2^126`.
@expects(vec4u(0u, 0u, 0u, 0x40000000u))
fn test_mul_wide_i64_min_squared() -> vec4u {
    return mul_wide_i64(i64_min, i64_min).words;
}

// `-2^63 * -1 = 2^63`, which does not fit in 64 bits.
@expects(vec4u(0u, 0x80000000u, 0u, 0u))
fn test_mul_wide_i64_min_times_minus_one() -> vec4u {
    return mul_wide_i64(i64_min, I64(vec2u(0xFFFFFFFFu))).words;
}

// `-2^63 * (2^63 - 1) = -2^126 + 2^63`, the most negative product.
@expects(vec4u(0u, 0x80000000u, 0u, 0xC0000000u))
fn test_mul_wide_i64_min_times_max() -> vec4u {
    return mul_wide_i64(i64_min, i64_max).words;
}

// `(2^63 - 1)^2 = 2^126 - 2^64 + 1`.
@expects(vec4u(1u, 0u, 0xFFFFFFFFu, 0x3FFFFFFFu))
fn test_mul_wide_i64_max_squared() -> vec4u {
    return mul_wide_i64(i64_max, i64_max).words;
}

// `-1 * 1 = -1` and `-1 * -1 = 1`.
@expects(vec2<bool>(true))
fn test_mul_wide_i64_minus_one() -> vec2<bool> {
    let negative = mul_wide_i64(I64(vec2u(0xFFFFFFFFu)), I64(vec2u(1u, 0u)));
    let positive = mul_wide_i64(I64(vec2u(0xFFFFFFFFu)), I64(vec2u(0xFFFFFFFFu)));
    return vec2(all(negative.words == minus_one.words), all(positive.words == one.words));
}

// Sign combinations of `A = 0x12345678_9ABCDEF0` and `B = 0x0FEDCBA9_87654321`.
// `A * B = 0x0121FA00_AD77D742_2236D88F_E5618CF0`.

@expects(vec4u(0xE5618CF0u, 0x2236D88Fu, 0xAD77D742u, 0x0121FA00u))
fn test_mul_wide_i64_positive_positive() -> vec4u {
    return mul_wide_i64(I64(vec2u(0x9ABCDEF0u, 0x12345678u)), I64(vec2u(0x87654321u, 0x0FEDCBA9u)))
            .words;
}

@expects(vec4u(0x1A9E7310u, 0xDDC92770u, 0x528828BDu, 0xFEDE05FFu))
fn test_mul_wide_i64_positive_negative() -> vec4u {
    return mul_wide_i64(I64(vec2u(0x9ABCDEF0u, 0x12345678u)), I64(vec2u(0x789ABCDFu, 0xF0123456u)))
            .words;
}

@expects(vec4u(0x1A9E7310u, 0xDDC92770u, 0x528828BDu, 0xFEDE05FFu))
fn test_mul_wide_i64_negative_positive() -> vec4u {
    return mul_wide_i64(I64(vec2u(0x65432110u, 0xEDCBA987u)), I64(vec2u(0x87654321u, 0x0FEDCBA9u)))
            .words;
}

@expects(vec4u(0xE5618CF0u, 0x2236D88Fu, 0xAD77D742u, 0x0121FA00u))
fn test_mul_wide_i64_negative_negative() -> vec4u {
    return mul_wide_i64(I64(vec2u(0x65432110u, 0xEDCBA987u)), I64(vec2u(0x789ABCDFu, 0xF0123456u)))
            .words;
}

// `add_i128`

// A carry ripples from word 0 into word 3.
@expects(vec4u(0u, 0u, 0u, 1u))
fn test_add_i128_carry_ripples() -> vec4u {
    return add_i128(I128(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0u)), one).words;
}

@expects(vec4u(0u))
fn test_add_i128_minus_one_plus_one() -> vec4u {
    return add_i128(minus_one, one).words;
}

@expects(vec4u(0u, 0u, 0u, 0x80000000u))
fn test_add_i128_wraps_at_max() -> vec4u {
    return add_i128(i128_max, one).words;
}

// `X + Y`: words 0 and 1 carry, word 2 doesn't.
@expects(vec4u(0x7654320Fu, 0x7EDCBA99u, 0x89ABCDF1u, 0x81234566u))
fn test_add_i128_mixed() -> vec4u {
    return add_i128(I128(x_words), I128(y_words)).words;
}

// `add_u128`

// `(2^128 - 1) + 1` wraps to zero, rippling a carry through every word.
@expects(vec4u(0u))
fn test_add_u128_wraps_to_zero() -> vec4u {
    return add_u128(U128(vec4u(0xFFFFFFFFu)), U128(vec4u(1u, 0u, 0u, 0u))).words;
}

// `(2^128 - 1) + (2^128 - 1) = 2^129 - 2`, which wraps to `2^128 - 2`.
@expects(vec4u(0xFFFFFFFEu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_add_u128_max_plus_max() -> vec4u {
    return add_u128(U128(vec4u(0xFFFFFFFFu)), U128(vec4u(0xFFFFFFFFu))).words;
}

// `2^127 + 2^127 = 2^128`: only the top word overflows.
@expects(vec4u(0u))
fn test_add_u128_top_word_overflows() -> vec4u {
    let half = U128(vec4u(0u, 0u, 0u, 0x80000000u));
    return add_u128(half, half).words;
}

// `X + Y`: words 0 and 1 carry, word 2 doesn't.
@expects(vec4u(0x7654320Fu, 0x7EDCBA99u, 0x89ABCDF1u, 0x81234566u))
fn test_add_u128_mixed() -> vec4u {
    return add_u128(U128(x_words), U128(y_words)).words;
}

// `sub_i128`

// A borrow ripples from word 0 into word 3.
@expects(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0u))
fn test_sub_i128_borrow_ripples() -> vec4u {
    return sub_i128(I128(vec4u(0u, 0u, 0u, 1u)), one).words;
}

@expects(vec4u(0xFFFFFFFFu))
fn test_sub_i128_zero_minus_one() -> vec4u {
    return sub_i128(I128(vec4u(0u)), one).words;
}

@expects(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0x7FFFFFFFu))
fn test_sub_i128_wraps_at_min() -> vec4u {
    return sub_i128(i128_min, one).words;
}

// `X - Y` for the values in `test_add_i128_mixed`.
@expects(vec4u(0x76543211u, 0x7EDCBA97u, 0x89ABCDEEu, 0x81234568u))
fn test_sub_i128_mixed() -> vec4u {
    return sub_i128(I128(x_words), I128(y_words)).words;
}

// `sub_u128`

// `0 - 1` wraps to `2^128 - 1`.
@expects(vec4u(0xFFFFFFFFu))
fn test_sub_u128_zero_minus_one() -> vec4u {
    return sub_u128(U128(vec4u(0u)), U128(vec4u(1u, 0u, 0u, 0u))).words;
}

// `2^96 - 1`: a borrow ripples from word 0 into word 3.
@expects(vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 0u))
fn test_sub_u128_borrow_ripples() -> vec4u {
    return sub_u128(U128(vec4u(0u, 0u, 0u, 1u)), U128(vec4u(1u, 0u, 0u, 0u))).words;
}

// `1 - (2^128 - 1)` wraps to `2`.
@expects(vec4u(2u, 0u, 0u, 0u))
fn test_sub_u128_one_minus_max() -> vec4u {
    return sub_u128(U128(vec4u(1u, 0u, 0u, 0u)), U128(vec4u(0xFFFFFFFFu))).words;
}

// Operand order matters: `Y - X`, where words 1 and 2 borrow.
@expects(vec4u(0x89ABCDEFu, 0x81234568u, 0x76543211u, 0x7EDCBA97u))
fn test_sub_u128_mixed() -> vec4u {
    return sub_u128(U128(y_words), U128(x_words)).words;
}

// `neg_i128`

@expects(vec4u(0xFFFFFFFFu))
fn test_neg_i128_one() -> vec4u {
    return neg_i128(one).words;
}

// `-2^96`: zero low words must not borrow from word 3.
@expects(vec4u(0u, 0u, 0u, 0xFFFFFFFFu))
fn test_neg_i128_zero_low_words() -> vec4u {
    return neg_i128(I128(vec4u(0u, 0u, 0u, 1u))).words;
}

// `-(7 * 2^64 + 5)`.
@expects(vec4u(0xFFFFFFFBu, 0xFFFFFFFFu, 0xFFFFFFF8u, 0xFFFFFFFFu))
fn test_neg_i128_two_words() -> vec4u {
    return neg_i128(I128(vec4u(5u, 0u, 7u, 0u))).words;
}

// The minimum has no positive counterpart and is returned unchanged.
@expects(vec4u(0u, 0u, 0u, 0x80000000u))
fn test_neg_i128_min() -> vec4u {
    return neg_i128(i128_min).words;
}

// `sign_i128`

// Each lane has exactly one nonzero word, none with the sign bit.
@expects(vec4i(1i))
fn test_sign_i128_each_word() -> vec4i {
    return vec4i(
            sign_i128(I128(vec4u(1u, 0u, 0u, 0u))),
            sign_i128(I128(vec4u(0u, 0x80000000u, 0u, 0u))),
            sign_i128(I128(vec4u(0u, 0u, 1u, 0u))),
            sign_i128(I128(vec4u(0u, 0u, 0u, 0x7FFFFFFFu))),
        );
}

@expects(vec4i(0i, -1i, -1i, -1i))
fn test_sign_i128_zero_and_negative() -> vec4i {
    return vec4i(
            sign_i128(I128(vec4u(0u))),
            sign_i128(minus_one),
            sign_i128(i128_min),
            sign_i128(I128(vec4u(0u, 0u, 0u, 0xFFFFFFFFu))),
        );
}

// `cmp_u128` and `cmp_i128`

// Word pairs where the first differing word, from the top, is `w`, `z`, `y`, or `x`, and every
// word below it orders the other way. Lanes alternate operand order.
const decides_w = array(vec4u(0u, 0u, 0u, 2u), vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu, 1u));
const decides_z = array(vec4u(0u, 0u, 2u, 5u), vec4u(0xFFFFFFFFu, 0xFFFFFFFFu, 1u, 5u));
const decides_y = array(vec4u(0u, 2u, 9u, 5u), vec4u(0xFFFFFFFFu, 1u, 9u, 5u));
const decides_x = array(vec4u(2u, 9u, 9u, 5u), vec4u(1u, 9u, 9u, 5u));

@expects(vec4i(1i, -1i, 1i, -1i))
fn test_cmp_u128_each_word_decides() -> vec4i {
    return vec4i(
            cmp_u128(U128(decides_w[0]), U128(decides_w[1])),
            cmp_u128(U128(decides_z[1]), U128(decides_z[0])),
            cmp_u128(U128(decides_y[0]), U128(decides_y[1])),
            cmp_u128(U128(decides_x[1]), U128(decides_x[0])),
        );
}

@expects(vec4i(1i, -1i, 1i, -1i))
fn test_cmp_i128_each_word_decides() -> vec4i {
    return vec4i(
            cmp_i128(I128(decides_w[0]), I128(decides_w[1])),
            cmp_i128(I128(decides_z[1]), I128(decides_z[0])),
            cmp_i128(I128(decides_y[0]), I128(decides_y[1])),
            cmp_i128(I128(decides_x[1]), I128(decides_x[0])),
        );
}

// Equal values compare equal, including all-ones and a value with only the top bit set.
@expects(vec3i(0i))
fn test_cmp_u128_equal() -> vec3i {
    return vec3i(
            cmp_u128(U128(x_words), U128(x_words)),
            cmp_u128(U128(vec4u(0xFFFFFFFFu)), U128(vec4u(0xFFFFFFFFu))),
            cmp_u128(U128(i128_min.words), U128(i128_min.words)),
        );
}

@expects(vec3i(0i))
fn test_cmp_i128_equal() -> vec3i {
    return vec3i(
            cmp_i128(I128(x_words), I128(x_words)),
            cmp_i128(minus_one, minus_one),
            cmp_i128(i128_min, i128_min),
        );
}

// The same bits order differently as signed and unsigned: `2^127` vs `1` and `2^128 - 1` vs `0`
// as unsigned, which are `-2^127` vs `1` and `-1` vs `0` as signed.
@expects(vec4i(1i, -1i, 1i, -1i))
fn test_cmp_u128_top_bit_is_large() -> vec4i {
    let top_bit = U128(i128_min.words);
    let all_ones = U128(minus_one.words);
    let zero = U128(vec4u(0u));
    return vec4i(
            cmp_u128(top_bit, U128(one.words)),
            cmp_u128(U128(one.words), top_bit),
            cmp_u128(all_ones, zero),
            cmp_u128(zero, all_ones),
        );
}

@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_i128_top_bit_is_negative() -> vec4i {
    let zero = I128(vec4u(0u));
    return vec4i(
            cmp_i128(i128_min, one),
            cmp_i128(one, i128_min),
            cmp_i128(minus_one, zero),
            cmp_i128(zero, minus_one),
        );
}

// Equal top words, so a lower word decides; that word has its top bit set in one operand and
// must be compared as unsigned. Top words alternate between negative and positive when signed.
const lower_top_bit =
    array(
        array(vec4u(0x80000000u, 0u, 0u, 0xFFFFFFFFu), vec4u(0x7FFFFFFFu, 0u, 0u, 0xFFFFFFFFu)),
        array(vec4u(0u, 0x80000000u, 0u, 7u), vec4u(0u, 0x7FFFFFFFu, 0u, 7u)),
        array(vec4u(0u, 0u, 0x80000000u, 0x80000000u), vec4u(0u, 0u, 0x7FFFFFFFu, 0x80000000u)),
        array(vec4u(0u, 0u, 0x7FFFFFFFu, 7u), vec4u(0u, 0u, 0x80000000u, 7u)),
    );

@expects(vec4i(1i, 1i, 1i, -1i))
fn test_cmp_u128_lower_word_top_bit() -> vec4i {
    return vec4i(
            cmp_u128(U128(lower_top_bit[0][0]), U128(lower_top_bit[0][1])),
            cmp_u128(U128(lower_top_bit[1][0]), U128(lower_top_bit[1][1])),
            cmp_u128(U128(lower_top_bit[2][0]), U128(lower_top_bit[2][1])),
            cmp_u128(U128(lower_top_bit[3][0]), U128(lower_top_bit[3][1])),
        );
}

@expects(vec4i(1i, 1i, 1i, -1i))
fn test_cmp_i128_lower_word_top_bit() -> vec4i {
    return vec4i(
            cmp_i128(I128(lower_top_bit[0][0]), I128(lower_top_bit[0][1])),
            cmp_i128(I128(lower_top_bit[1][0]), I128(lower_top_bit[1][1])),
            cmp_i128(I128(lower_top_bit[2][0]), I128(lower_top_bit[2][1])),
            cmp_i128(I128(lower_top_bit[3][0]), I128(lower_top_bit[3][1])),
        );
}
