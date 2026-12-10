// Generated from src/shaders/math/integer/wide.test.wesl.j2. Do not edit.
// Reference values were computed on the host with Python's arbitrary-precision integers:
// for a product `p = a * b` (with `a` and `b` as signed values for the `i32` functions), the low
// word is `p & 0xFFFFFFFF` and the high word is `(p >> 32) & 0xFFFFFFFF`. Small cases were
// also checked by hand. Carry and borrow references were computed the same way: for
// `t = a + b + c` the result is `(t mod 2^32, floor(t / 2^32))`, and for `t = a - b - c` it is
// `(t mod 2^32, -floor(t / 2^32))`; `add_wide_u32` uses the carry formula with `c = 0`. Tests
// of `U64` and `I64` results return `.words`, because test results cannot be structs. Unsigned
// inputs were chosen so that, between them, omitting any term of the 16x16-bit decomposition
// (`p0 >> 16`, `p1 >> 16`, `p2 >> 16`, or a middle carry of `1` or `2`), confusing `p1` with
// `p2`, or swapping `lo` and `hi` changes some expected value.

import nibe_gpu::math::integer::wide::mul_hi_i32;

import nibe_gpu::math::integer::wide::mul_hi_u32;

import nibe_gpu::math::integer::wide::mul_hi_vec2i;

import nibe_gpu::math::integer::wide::mul_hi_vec2u;

import nibe_gpu::math::integer::wide::mul_hi_vec3i;

import nibe_gpu::math::integer::wide::mul_hi_vec3u;

import nibe_gpu::math::integer::wide::mul_hi_vec4i;

import nibe_gpu::math::integer::wide::mul_hi_vec4u;

import nibe_gpu::math::integer::wide::mul_wide_u32;
import nibe_gpu::math::integer::wide::mul_wide_i32;
import nibe_gpu::math::integer::wide::add_carry_u32;
import nibe_gpu::math::integer::wide::add_wide_u32;
import nibe_gpu::math::integer::wide::sub_borrow_u32;

// `mul_wide_u32`

@expects(vec2u(0u, 0u))
fn test_mul_wide_u32_zero() -> vec2u {
    return mul_wide_u32(0u, 0xFFFFFFFFu).words;
}

@expects(vec2u(0xFFFFFFFFu, 0u))
fn test_mul_wide_u32_one() -> vec2u {
    return mul_wide_u32(1u, 0xFFFFFFFFu).words;
}

// `(2^32 - 1)^2 = 2^64 - 2^33 + 1`.
@expects(vec2u(1u, 0xFFFFFFFEu))
fn test_mul_wide_u32_max_squared() -> vec2u {
    return mul_wide_u32(0xFFFFFFFFu, 0xFFFFFFFFu).words;
}

// `2^16 * 2^16 = 2^32`: only the high-half product is nonzero.
@expects(vec2u(0u, 1u))
fn test_mul_wide_u32_half_word_squared() -> vec2u {
    return mul_wide_u32(0x10000u, 0x10000u).words;
}

// `0xFFFF * 0xFFFF = 0xFFFE0001` fits in the low word.
@expects(vec2u(0xFFFE0001u, 0u))
fn test_mul_wide_u32_low_halves_only() -> vec2u {
    return mul_wide_u32(0xFFFFu, 0xFFFFu).words;
}

// `(2^17 - 1)^2 = 0x3_FFFC_0001`; the middle sum carries `2` into the high word.
@expects(vec2u(0xFFFC0001u, 3u))
fn test_mul_wide_u32_middle_carry_two() -> vec2u {
    return mul_wide_u32(0x0001FFFFu, 0x0001FFFFu).words;
}

// The cross products `a_lo * b_hi` and `a_hi * b_lo` differ.
@expects(vec2u(0x242D2080u, 0x0B00EA4Eu))
fn test_mul_wide_u32_mixed() -> vec2u {
    return mul_wide_u32(0x12345678u, 0x9ABCDEF0u).words;
}

// Only `a_hi * b_lo` is nonzero.
@expects(vec2u(0x00010000u, 0x0000FFFEu))
fn test_mul_wide_u32_one_cross_product() -> vec2u {
    return mul_wide_u32(0xFFFF0000u, 0x0000FFFFu).words;
}

// `a_hi = 0`, so only `a_lo * b_lo` and `a_lo * b_hi` contribute.
@expects(vec2u(0x80017FFFu, 0x0000FFFEu))
fn test_mul_wide_u32_other_cross_product() -> vec2u {
    return mul_wide_u32(0x0000FFFFu, 0xFFFF8001u).words;
}

// `mul_wide_i32`; words are raw two's-complement bits.

@expects(vec2u(0u, 0u))
fn test_mul_wide_i32_zero_min() -> vec2u {
    return mul_wide_i32(0i, -2147483647i - 1i).words;
}

// `-1 * -1 = 1`.
@expects(vec2u(1u, 0u))
fn test_mul_wide_i32_neg_one_squared() -> vec2u {
    return mul_wide_i32(-1i, -1i).words;
}

// `-1 * 1 = -1`, all 64 bits set.
@expects(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_mul_wide_i32_neg_one_times_one() -> vec2u {
    return mul_wide_i32(-1i, 1i).words;
}

// `-2^31 * -1 = 2^31`, which does not fit in `i32` but fits in 64 bits.
@expects(vec2u(0x80000000u, 0u))
fn test_mul_wide_i32_min_times_neg_one() -> vec2u {
    return mul_wide_i32(-2147483647i - 1i, -1i).words;
}

// `-2^31 * 1 = -2^31`, sign-extended into the high word.
@expects(vec2u(0x80000000u, 0xFFFFFFFFu))
fn test_mul_wide_i32_min_times_one() -> vec2u {
    return mul_wide_i32(-2147483647i - 1i, 1i).words;
}

// `(-2^31)^2 = 2^62`.
@expects(vec2u(0u, 0x40000000u))
fn test_mul_wide_i32_min_squared() -> vec2u {
    return mul_wide_i32(-2147483647i - 1i, -2147483647i - 1i).words;
}

// `-2^31 * (2^31 - 1) = -2^62 + 2^31`.
@expects(vec2u(0x80000000u, 0xC0000000u))
fn test_mul_wide_i32_min_times_max() -> vec2u {
    return mul_wide_i32(-2147483647i - 1i, 2147483647i).words;
}

// `(2^31 - 1)^2 = 2^62 - 2^32 + 1`.
@expects(vec2u(1u, 0x3FFFFFFFu))
fn test_mul_wide_i32_max_squared() -> vec2u {
    return mul_wide_i32(2147483647i, 2147483647i).words;
}

// `-3 * 5 = -15`.
@expects(vec2u(0xFFFFFFF1u, 0xFFFFFFFFu))
fn test_mul_wide_i32_neg_times_pos() -> vec2u {
    return mul_wide_i32(-3i, 5i).words;
}

// `7 * -11 = -77`.
@expects(vec2u(0xFFFFFFB3u, 0xFFFFFFFFu))
fn test_mul_wide_i32_pos_times_neg() -> vec2u {
    return mul_wide_i32(7i, -11i).words;
}

// `-123456789 * -987654321 = 121932631112635269 = 0x0_1B13114_FBFF5385`.
@expects(vec2u(0xFBFF5385u, 0x01B13114u))
fn test_mul_wide_i32_neg_times_neg() -> vec2u {
    return mul_wide_i32(-123456789i, -987654321i).words;
}

// `305419896 * -38177486 = -11660163803661456`.
@expects(vec2u(0x8E75BB70u, 0xFFD69324u))
fn test_mul_wide_i32_large_mixed_signs() -> vec2u {
    return mul_wide_i32(0x12345678i, -38177486i).words;
}

// `mul_hi`: each lane gets different inputs, so a lane mix-up fails. Scalars use the first lane.

@expects(4294967294u)
fn test_mul_hi_u32() -> u32 {
    // Lanes: `(2^32 - 1)^2`, `(2^17 - 1)^2`, `0x12345678 * 0x9ABCDEF0`, `0xFFFF0000 * 0xFFFF`.
    let a = 4294967295u;
    let b = 4294967295u;
    return mul_hi_u32(a, b);
}

@expects(0u)
fn test_mul_hi_small_u32() -> u32 {
    // Lanes: `1 * (2^32 - 1)`, `2^16 * 2^16`, `0xFFFF * 0xFFFF`, `0xFFFF * 0xFFFF8001`.
    let a = 1u;
    let b = 4294967295u;
    return mul_hi_u32(a, b);
}

@expects(vec2u(4294967294u, 3u))
fn test_mul_hi_vec2u() -> vec2u {
    // Lanes: `(2^32 - 1)^2`, `(2^17 - 1)^2`, `0x12345678 * 0x9ABCDEF0`, `0xFFFF0000 * 0xFFFF`.
    let a = vec2u(4294967295u, 131071u);
    let b = vec2u(4294967295u, 131071u);
    return mul_hi_vec2u(a, b);
}

@expects(vec2u(0u, 1u))
fn test_mul_hi_small_vec2u() -> vec2u {
    // Lanes: `1 * (2^32 - 1)`, `2^16 * 2^16`, `0xFFFF * 0xFFFF`, `0xFFFF * 0xFFFF8001`.
    let a = vec2u(1u, 65536u);
    let b = vec2u(4294967295u, 65536u);
    return mul_hi_vec2u(a, b);
}

@expects(vec3u(4294967294u, 3u, 184609358u))
fn test_mul_hi_vec3u() -> vec3u {
    // Lanes: `(2^32 - 1)^2`, `(2^17 - 1)^2`, `0x12345678 * 0x9ABCDEF0`, `0xFFFF0000 * 0xFFFF`.
    let a = vec3u(4294967295u, 131071u, 305419896u);
    let b = vec3u(4294967295u, 131071u, 2596069104u);
    return mul_hi_vec3u(a, b);
}

@expects(vec3u(0u, 1u, 0u))
fn test_mul_hi_small_vec3u() -> vec3u {
    // Lanes: `1 * (2^32 - 1)`, `2^16 * 2^16`, `0xFFFF * 0xFFFF`, `0xFFFF * 0xFFFF8001`.
    let a = vec3u(1u, 65536u, 65535u);
    let b = vec3u(4294967295u, 65536u, 65535u);
    return mul_hi_vec3u(a, b);
}

@expects(vec4u(4294967294u, 3u, 184609358u, 65534u))
fn test_mul_hi_vec4u() -> vec4u {
    // Lanes: `(2^32 - 1)^2`, `(2^17 - 1)^2`, `0x12345678 * 0x9ABCDEF0`, `0xFFFF0000 * 0xFFFF`.
    let a = vec4u(4294967295u, 131071u, 305419896u, 4294901760u);
    let b = vec4u(4294967295u, 131071u, 2596069104u, 65535u);
    return mul_hi_vec4u(a, b);
}

@expects(vec4u(0u, 1u, 0u, 65534u))
fn test_mul_hi_small_vec4u() -> vec4u {
    // Lanes: `1 * (2^32 - 1)`, `2^16 * 2^16`, `0xFFFF * 0xFFFF`, `0xFFFF * 0xFFFF8001`.
    let a = vec4u(1u, 65536u, 65535u, 65535u);
    let b = vec4u(4294967295u, 65536u, 65535u, 4294934529u);
    return mul_hi_vec4u(a, b);
}

@expects(0i)
fn test_mul_hi_i32() -> i32 {
    // Lanes: `-2^31 * -1`, `-2^31 * (2^31 - 1)`, `-3 * 5`, `-123456789 * -987654321`.
    let a = (-2147483647i - 1i);
    let b = -1i;
    return mul_hi_i32(a, b);
}

@expects(-1i)
fn test_mul_hi_mixed_i32() -> i32 {
    // Lanes: `-2^31 * 1`, `(-2^31)^2`, `7 * -11`, `305419896 * -38177486`.
    let a = (-2147483647i - 1i);
    let b = 1i;
    return mul_hi_i32(a, b);
}

@expects(vec2i(0i, -1073741824i))
fn test_mul_hi_vec2i() -> vec2i {
    // Lanes: `-2^31 * -1`, `-2^31 * (2^31 - 1)`, `-3 * 5`, `-123456789 * -987654321`.
    let a = vec2i((-2147483647i - 1i), (-2147483647i - 1i));
    let b = vec2i(-1i, 2147483647i);
    return mul_hi_vec2i(a, b);
}

@expects(vec2i(-1i, 1073741824i))
fn test_mul_hi_mixed_vec2i() -> vec2i {
    // Lanes: `-2^31 * 1`, `(-2^31)^2`, `7 * -11`, `305419896 * -38177486`.
    let a = vec2i((-2147483647i - 1i), (-2147483647i - 1i));
    let b = vec2i(1i, (-2147483647i - 1i));
    return mul_hi_vec2i(a, b);
}

@expects(vec3i(0i, -1073741824i, -1i))
fn test_mul_hi_vec3i() -> vec3i {
    // Lanes: `-2^31 * -1`, `-2^31 * (2^31 - 1)`, `-3 * 5`, `-123456789 * -987654321`.
    let a = vec3i((-2147483647i - 1i), (-2147483647i - 1i), -3i);
    let b = vec3i(-1i, 2147483647i, 5i);
    return mul_hi_vec3i(a, b);
}

@expects(vec3i(-1i, 1073741824i, -1i))
fn test_mul_hi_mixed_vec3i() -> vec3i {
    // Lanes: `-2^31 * 1`, `(-2^31)^2`, `7 * -11`, `305419896 * -38177486`.
    let a = vec3i((-2147483647i - 1i), (-2147483647i - 1i), 7i);
    let b = vec3i(1i, (-2147483647i - 1i), -11i);
    return mul_hi_vec3i(a, b);
}

@expects(vec4i(0i, -1073741824i, -1i, 28389652i))
fn test_mul_hi_vec4i() -> vec4i {
    // Lanes: `-2^31 * -1`, `-2^31 * (2^31 - 1)`, `-3 * 5`, `-123456789 * -987654321`.
    let a = vec4i((-2147483647i - 1i), (-2147483647i - 1i), -3i, -123456789i);
    let b = vec4i(-1i, 2147483647i, 5i, -987654321i);
    return mul_hi_vec4i(a, b);
}

@expects(vec4i(-1i, 1073741824i, -1i, -2714844i))
fn test_mul_hi_mixed_vec4i() -> vec4i {
    // Lanes: `-2^31 * 1`, `(-2^31)^2`, `7 * -11`, `305419896 * -38177486`.
    let a = vec4i((-2147483647i - 1i), (-2147483647i - 1i), 7i, 305419896i);
    let b = vec4i(1i, (-2147483647i - 1i), -11i, -38177486i);
    return mul_hi_vec4i(a, b);
}

// `add_carry_u32`

@expects(vec2u(0u, 0u))
fn test_add_carry_zero() -> vec2u {
    return add_carry_u32(0u, 0u, 0u);
}

@expects(vec2u(3u, 0u))
fn test_add_carry_no_carry() -> vec2u {
    return add_carry_u32(1u, 2u, 0u);
}

@expects(vec2u(4u, 0u))
fn test_add_carry_carry_in_no_wrap() -> vec2u {
    return add_carry_u32(1u, 2u, 1u);
}

// Carry produced by `a + b` alone.
@expects(vec2u(0u, 1u))
fn test_add_carry_from_operands() -> vec2u {
    return add_carry_u32(0xFFFFFFFFu, 1u, 0u);
}

// Carry produced by `carry_in` alone.
@expects(vec2u(0u, 1u))
fn test_add_carry_from_carry_in() -> vec2u {
    return add_carry_u32(0xFFFFFFFFu, 0u, 1u);
}

// `2 * (2^32 - 1) + 1 = 2^33 - 1`: `a + b` wraps, and adding `carry_in` doesn't wrap again.
@expects(vec2u(0xFFFFFFFFu, 1u))
fn test_add_carry_both_operands_and_carry_in() -> vec2u {
    return add_carry_u32(0xFFFFFFFFu, 0xFFFFFFFFu, 1u);
}

// `3 * (2^32 - 1) = 0x2_FFFFFFFD`: both additions wrap.
@expects(vec2u(0xFFFFFFFDu, 2u))
fn test_add_carry_large_carry_in() -> vec2u {
    return add_carry_u32(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu);
}

// 64-bit add: `0x1_FFFFFFFF + 0x0_00000001 = 0x2_00000000`.
@expects(vec2u(0u, 2u))
fn test_add_carry_two_word_chain() -> vec2u {
    let low = add_carry_u32(0xFFFFFFFFu, 1u, 0u);
    let high = add_carry_u32(1u, 0u, low.y);
    return vec2u(low.x, high.x);
}

// `add_wide_u32`

// `1 + 2 = 3` and `2^31 + 2^31 = 2^32`: the high word is the carry out, `0` or `1`.
@expects(vec4u(3u, 0u, 0u, 1u))
fn test_add_wide_u32_carry_out() -> vec4u {
    return vec4u(add_wide_u32(1u, 2u).words, add_wide_u32(0x80000000u, 0x80000000u).words);
}

// `(2^32 - 1) + (2^32 - 1) = 2^33 - 2`, the largest sum.
@expects(vec2u(0xFFFFFFFEu, 1u))
fn test_add_wide_u32_max_plus_max() -> vec2u {
    return add_wide_u32(0xFFFFFFFFu, 0xFFFFFFFFu).words;
}

// `sub_borrow_u32`

@expects(vec2u(2u, 0u))
fn test_sub_borrow_no_borrow() -> vec2u {
    return sub_borrow_u32(5u, 3u, 0u);
}

@expects(vec2u(1u, 0u))
fn test_sub_borrow_borrow_in_no_wrap() -> vec2u {
    return sub_borrow_u32(5u, 3u, 1u);
}

// Borrow needed by `a - b` alone.
@expects(vec2u(0xFFFFFFFFu, 1u))
fn test_sub_borrow_from_operands() -> vec2u {
    return sub_borrow_u32(0u, 1u, 0u);
}

// Borrow needed by `borrow_in` alone.
@expects(vec2u(0xFFFFFFFFu, 1u))
fn test_sub_borrow_from_borrow_in() -> vec2u {
    return sub_borrow_u32(5u, 5u, 1u);
}

// `0 - (2^32 - 1) - 1 = -2^32`: `a - b` wraps, and subtracting `borrow_in` doesn't wrap again.
@expects(vec2u(0u, 1u))
fn test_sub_borrow_both_operands_and_borrow_in() -> vec2u {
    return sub_borrow_u32(0u, 0xFFFFFFFFu, 1u);
}

// `0 - (2^32 - 1) - (2^32 - 1) = -2^33 + 2 = 2 - 2 * 2^32`: both subtractions wrap.
@expects(vec2u(2u, 2u))
fn test_sub_borrow_large_borrow_in() -> vec2u {
    return sub_borrow_u32(0u, 0xFFFFFFFFu, 0xFFFFFFFFu);
}

// 64-bit subtract: `0x1_00000000 - 0x0_00000001 = 0x0_FFFFFFFF`.
@expects(vec2u(0xFFFFFFFFu, 0u))
fn test_sub_borrow_two_word_chain() -> vec2u {
    let low = sub_borrow_u32(0u, 1u, 0u);
    let high = sub_borrow_u32(1u, 0u, low.y);
    return vec2u(low.x, high.x);
}
