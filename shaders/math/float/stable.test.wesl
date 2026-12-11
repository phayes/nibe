// Generated from src/shaders/math/float/stable.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::stable::hypot_f32;

import nibe_gpu::math::float::stable::hypot_vec2f;

import nibe_gpu::math::float::stable::hypot_vec3f;

import nibe_gpu::math::float::stable::hypot_vec4f;

import nibe_gpu::math::float::stable::log1p_f32;

import nibe_gpu::math::float::stable::log1p_vec2f;

import nibe_gpu::math::float::stable::log1p_vec3f;

import nibe_gpu::math::float::stable::log1p_vec4f;

import nibe_gpu::math::float::stable::expm1_f32;

import nibe_gpu::math::float::stable::expm1_vec2f;

import nibe_gpu::math::float::stable::expm1_vec3f;

import nibe_gpu::math::float::stable::expm1_vec4f;

// Compare results with fixed ranges of acceptable `f32` bit patterns.
//
// Each range was computed with 400-digit arithmetic from the documented error
// bound. All values in a range have the same sign, so integer comparisons of
// their bits can check the result without further floating-point arithmetic.
// This keeps the comparison separate from the calculation being tested, even
// when a compiler combines floating-point operations. It also rejects infinity.
//
// Inputs are chosen to fit exactly in `f32`, so rounding them does not change
// the test case. They use binary fractions, `scaled(m, e)`, or `f32_from_bits`.
// Subnormal inputs may still be treated as zero; their tests allow for this.

// Builds `mantissa * 2^exponent` exactly for the normal `f32` inputs used here.
// Parameters make this a runtime `ldexp` call.
fn scaled(mantissa: f32, exponent: i32) -> f32 {
    return ldexp(mantissa, exponent);
}

// Use `f32_from_bits` for test inputs exactly at a threshold or just beside it.
// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Returns whether the bits of `value` are between `lowest` and `highest`,
// including both bounds. The bounds must represent values with the same sign.
// Order them by bit pattern.
fn bits_within(value: f32, lowest: u32, highest: u32) -> bool {
    let bits = bitcast<u32>(value);
    return bits >= lowest && bits <= highest;
}

// Scalar `hypot` cases: (`x`, `y`, lowest bits, highest bits, true value).
// The accepted ranges allow relative error up to 2^-20, but no result below
// the larger of `|x|` and `|y|`. Cases cover ordinary lengths, scaling thresholds,
// and inputs whose squares would be too large or too small for the direct
// formula. The smallest-normal cases reject subnormal and zero results.

// True value: 2.88230376e18.
@expects(true)
fn test_hypot_above_large_scaling_threshold_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, 60), scaled(1.0, 61)), 0x5e1ffff6u, 0x5e20000au);
}

// True value: 1.44115188e18.
@expects(true)
fn test_hypot_at_large_scaling_threshold_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, 59), scaled(1.0, 60)), 0x5d9ffff6u, 0x5da0000au);
}

// True value: 4.54747351e-12.
@expects(true)
fn test_hypot_at_small_scaling_threshold_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, -39), scaled(1.0, -38)), 0x2c9ffff6u, 0x2ca0000au);
}

// True value: 2.27373675e-12.
@expects(true)
fn test_hypot_below_small_scaling_threshold_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, -40), scaled(1.0, -39)), 0x2c1ffff6u, 0x2c20000au);
}

// True value: 5.0.
@expects(true)
fn test_hypot_ignores_signs_f32() -> bool {
    return bits_within(hypot_f32(-3.0, -4.0), 0x409ffff6u, 0x40a0000au);
}

// True value: 1.41421356.
@expects(true)
fn test_hypot_irrational_result_f32() -> bool {
    return bits_within(hypot_f32(1.0, 1.0), 0x3fb504e8u, 0x3fb504feu);
}

// True value: 1.2676506e30.
@expects(true)
fn test_hypot_mixed_magnitudes_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.0, 100), scaled(1.0, -100)), 0x71800000u, 0x71800008u);
}

// True value: 1.17549449e-38.
@expects(true)
fn test_hypot_next_above_smallest_normal_and_zero_f32() -> bool {
    return bits_within(hypot_f32(0.0, f32_from_bits(0x00800001u)), 0x00800001u, 0x00800009u);
}

// True value: 7.88860905e-31.
@expects(true)
fn test_hypot_one_zero_input_f32() -> bool {
    return bits_within(hypot_f32(0.0, -scaled(1.0, -100)), 0x0d800000u, 0x0d800008u);
}

// True value: 2.65845599e38.
@expects(true)
fn test_hypot_result_near_f32_max_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.875, 126), scaled(1.25, 127)), 0x7f47fff4u, 0x7f48000cu);
}

// True value: 1.17549435e-38.
@expects(true)
fn test_hypot_smallest_normal_and_zero_f32() -> bool {
    return bits_within(hypot_f32(f32_from_bits(0x00800000u), 0.0), 0x00800000u, 0x00800008u);
}

// True value: 1.66240005e-38.
@expects(true)
fn test_hypot_smallest_normal_inputs_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.0, -126), scaled(1.0, -126)), 0x00b504e8u, 0x00b504feu);
}

// True value: 5.9029581e21.
@expects(true)
fn test_hypot_squares_overflow_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, 71), scaled(1.0, 72)), 0x639ffff6u, 0x63a0000au);
}

// True value: 4.13590306e-24.
@expects(true)
fn test_hypot_squares_underflow_f32() -> bool {
    return bits_within(hypot_f32(scaled(1.5, -79), scaled(1.0, -78)), 0x189ffff6u, 0x18a0000au);
}

// True value: 5.0.
@expects(true)
fn test_hypot_three_four_five_f32() -> bool {
    return bits_within(hypot_f32(3.0, 4.0), 0x409ffff6u, 0x40a0000au);
}

// True value: 13.0.
@expects(true)
fn test_hypot_unequal_legs_f32() -> bool {
    return bits_within(hypot_f32(5.0, 12.0), 0x414ffff3u, 0x4150000du);
}

@expects(0.0)
fn test_hypot_zero_inputs_f32() -> f32 {
    return hypot_f32(0.0, 0.0);
}

// Pair the smallest normal `f32`, 2^-126, with the largest subnormal,
// just below it. Accept either permitted treatment of the subnormal input:
// keeping it gives a result near 1.66239995e-38; treating it as zero gives
// a result near 2^-126 (1.17549435e-38). Each range allows the stated error.
@expects(true)
fn test_hypot_subnormal_smaller_input_f32() -> bool {
    let result = hypot_f32(f32_from_bits(0x00800000u), f32_from_bits(0x007fffffu));
    let used_as_given = bits_within(result, 0x00b504e8u, 0x00b504fdu);
    let used_as_zero = bits_within(result, 0x00800000u, 0x00800008u);
    return used_as_given || used_as_zero;
}

// Scalar `log1p` cases: (`x`, lowest bits, highest bits, true value).
// The accepted range allows relative error up to 2^-20. Tiny inputs check
// accuracy where adding `1` can discard most or all of the input; other cases
// cover the formula switches, large inputs, and values close to `-1`.

// True value: 16.6355325.
@expects(true)
fn test_log1p_above_large_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x4b800001u)), 0x4185158au, 0x4185159au);
}

// True value: 4.76837101e-7.
@expects(true)
fn test_log1p_above_tiny_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x35000001u)), 0x34ffffefu, 0x35000006u);
}

// True value: 0.916290732.
@expects(true)
fn test_log1p_above_upper_switch_f32() -> bool {
    return bits_within(log1p_f32(1.5), 0x3f6a91f9u, 0x3f6a9216u);
}

// True value: 16.6355324.
@expects(true)
fn test_log1p_at_large_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x4b800000u)), 0x4185158au, 0x4185159au);
}

// True value: -0.693147181.
@expects(true)
fn test_log1p_at_lower_switch_f32() -> bool {
    return bits_within(log1p_f32(-0.5), 0xbf31720du, 0xbf317223u);
}

// True value: 4.76837045e-7.
@expects(true)
fn test_log1p_at_tiny_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x35000000u)), 0x34ffffedu, 0x35000005u);
}

// True value: 0.810930216.
@expects(true)
fn test_log1p_at_upper_switch_f32() -> bool {
    return bits_within(log1p_f32(1.25), 0x3f4f9913u, 0x3f4f992cu);
}

// True value: 16.6355323.
@expects(true)
fn test_log1p_below_large_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x4b7fffffu)), 0x4185158au, 0x4185159au);
}

// True value: -1.38629436.
@expects(true)
fn test_log1p_below_lower_switch_f32() -> bool {
    return bits_within(log1p_f32(-0.75), 0xbfb1720du, 0xbfb17223u);
}

// True value: 4.76837016e-7.
@expects(true)
fn test_log1p_below_tiny_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x34ffffffu)), 0x34ffffecu, 0x35000005u);
}

// True value: 8.94069632e-8.
@expects(true)
fn test_log1p_between_ulps_of_one_f32() -> bool {
    return bits_within(log1p_f32(scaled(1.5, -24)), 0x33bffff4u, 0x33c0000bu);
}

// True value: 9.31322574e-10.
@expects(true)
fn test_log1p_far_below_one_ulp_f32() -> bool {
    return bits_within(log1p_f32(scaled(1.0, -30)), 0x307ffff0u, 0x30800007u);
}

// True value: -0.693147121.
@expects(true)
fn test_log1p_inside_lower_switch_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0xbeffffffu)), 0xbf31720cu, 0xbf317222u);
}

// True value: 0.810930163.
@expects(true)
fn test_log1p_inside_upper_switch_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x3f9fffffu)), 0x3f4f9912u, 0x3f4f992bu);
}

// True value: 20.7944154.
@expects(true)
fn test_log1p_large_f32() -> bool {
    return bits_within(log1p_f32(scaled(1.0, 30)), 0x41a65aedu, 0x41a65b00u);
}

// True value: 88.7228391.
@expects(true)
fn test_log1p_largest_f32_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x7f7fffffu)), 0x42b1720du, 0x42b17223u);
}

// True value: -6.93147181.
@expects(true)
fn test_log1p_near_negative_one_f32() -> bool {
    return bits_within(log1p_f32(-0.9990234375), 0xc0ddce91u, 0xc0ddceabu);
}

// True value: -4.76837329e-7.
@expects(true)
fn test_log1p_negative_above_tiny_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0xb5000001u)), 0xb4fffff6u, 0xb500000bu);
}

// True value: -4.76837272e-7.
@expects(true)
fn test_log1p_negative_at_tiny_threshold_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0xb5000000u)), 0xb4fffff4u, 0xb500000au);
}

// True value: -8.94069712e-8.
@expects(true)
fn test_log1p_negative_between_ulps_of_one_f32() -> bool {
    return bits_within(log1p_f32(-scaled(1.5, -24)), 0xb3bffff5u, 0xb3c0000cu);
}

// True value: -0.287682072.
@expects(true)
fn test_log1p_negative_quarter_f32() -> bool {
    return bits_within(log1p_f32(-0.25), 0xbe934b08u, 0xbe934b19u);
}

// True value: -1.17549435e-38.
@expects(true)
fn test_log1p_negative_smallest_normal_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x80800000u)), 0x807ffff9u, 0x80800008u);
}

// True value: 1.17549449e-38.
@expects(true)
fn test_log1p_next_above_smallest_normal_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x00800001u)), 0x007ffff9u, 0x00800009u);
}

// True value: 0.693147181.
@expects(true)
fn test_log1p_one_f32() -> bool {
    return bits_within(log1p_f32(1.0), 0x3f31720du, 0x3f317223u);
}

// True value: -0.6931473.
@expects(true)
fn test_log1p_outside_lower_switch_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0xbf000001u)), 0xbf31720fu, 0xbf317225u);
}

// True value: 0.810930269.
@expects(true)
fn test_log1p_outside_upper_switch_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x3fa00001u)), 0x3f4f9914u, 0x3f4f992du);
}

// True value: 0.223143551.
@expects(true)
fn test_log1p_quarter_f32() -> bool {
    return bits_within(log1p_f32(0.25), 0x3e647fb0u, 0x3e647fccu);
}

// True value: 0.000976085973.
@expects(true)
fn test_log1p_small_f32() -> bool {
    return bits_within(log1p_f32(scaled(1.0, -10)), 0x3a7fdff6u, 0x3a7fe015u);
}

// True value: 1.17549435e-38.
@expects(true)
fn test_log1p_smallest_normal_f32() -> bool {
    return bits_within(log1p_f32(f32_from_bits(0x00800000u)), 0x007ffff8u, 0x00800007u);
}

// True value: 1.38629436.
@expects(true)
fn test_log1p_three_f32() -> bool {
    return bits_within(log1p_f32(3.0), 0x3fb1720du, 0x3fb17223u);
}

// True value: 7.88860905e-31.
@expects(true)
fn test_log1p_tiny_normal_f32() -> bool {
    return bits_within(log1p_f32(scaled(1.0, -100)), 0x0d7ffff0u, 0x0d800007u);
}

@expects(0.0)
fn test_log1p_zero_f32() -> f32 {
    return log1p_f32(0.0);
}

// Scalar `expm1` cases with `|x| <= 0.5`:
// (`x`, lowest bits, highest bits, true value). The accepted range allows relative
// error up to 2^-20. Tiny inputs check accuracy where subtracting `1` from
// `exp(x)` can lose most or all meaningful digits.

// Scalar `expm1` cases with `|x| > 0.5`, using the same fields as above.
// The accepted range allows the documented absolute error:
// `3 + 2 * |x|` ULP of `exp(x)` plus one ULP of the result.
// The largest-supported case uses the greatest `f32` at most 41.5888; its
// entire accepted result range stays below 2^60.

// True value: 4.76837329e-7.
@expects(true)
fn test_expm1_above_tiny_threshold_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x35000001u)), 0x34fffff6u, 0x3500000bu);
}

// True value: -0.39346934.
@expects(true)
fn test_expm1_at_lower_switch_f32() -> bool {
    return bits_within(expm1_f32(-0.5), 0xbec974c4u, 0xbec974dcu);
}

// True value: 4.76837272e-7.
@expects(true)
fn test_expm1_at_tiny_threshold_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x35000000u)), 0x34fffff4u, 0x3500000au);
}

// True value: 0.648721271.
@expects(true)
fn test_expm1_at_upper_switch_f32() -> bool {
    return bits_within(expm1_f32(0.5), 0x3f26128fu, 0x3f2612a3u);
}

// True value: 4.76837243e-7.
@expects(true)
fn test_expm1_below_tiny_threshold_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x34ffffffu)), 0x34fffff3u, 0x35000009u);
}

// True value: 8.94069712e-8.
@expects(true)
fn test_expm1_between_ulps_of_one_f32() -> bool {
    return bits_within(expm1_f32(scaled(1.5, -24)), 0x33bffff5u, 0x33c0000cu);
}

// True value: 9.31322575e-10.
@expects(true)
fn test_expm1_far_below_one_ulp_f32() -> bool {
    return bits_within(expm1_f32(scaled(1.0, -30)), 0x307ffff1u, 0x30800008u);
}

// True value: -0.393469322.
@expects(true)
fn test_expm1_inside_lower_switch_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0xbeffffffu)), 0xbec974c4u, 0xbec974dcu);
}

// True value: 0.648721222.
@expects(true)
fn test_expm1_inside_upper_switch_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x3effffffu)), 0x3f26128eu, 0x3f2612a2u);
}

// True value: -4.76837101e-7.
@expects(true)
fn test_expm1_negative_above_tiny_threshold_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0xb5000001u)), 0xb4ffffefu, 0xb5000006u);
}

// True value: -4.76837045e-7.
@expects(true)
fn test_expm1_negative_at_tiny_threshold_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0xb5000000u)), 0xb4ffffedu, 0xb5000005u);
}

// True value: -9.31322574e-10.
@expects(true)
fn test_expm1_negative_far_below_one_ulp_f32() -> bool {
    return bits_within(expm1_f32(-scaled(1.0, -30)), 0xb07ffff0u, 0xb0800007u);
}

// True value: -1.17549449e-38.
@expects(true)
fn test_expm1_negative_next_above_smallest_normal_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x80800001u)), 0x807ffff9u, 0x80800009u);
}

// True value: -0.221199217.
@expects(true)
fn test_expm1_negative_quarter_f32() -> bool {
    return bits_within(expm1_f32(-0.25), 0xbe6281ffu, 0xbe62821au);
}

// True value: -1.17549435e-38.
@expects(true)
fn test_expm1_negative_smallest_normal_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x80800000u)), 0x807ffff8u, 0x80800007u);
}

// True value: 0.284025417.
@expects(true)
fn test_expm1_quarter_f32() -> bool {
    return bits_within(expm1_f32(0.25), 0x3e916bbfu, 0x3e916bd0u);
}

// True value: 0.000977039492.
@expects(true)
fn test_expm1_small_f32() -> bool {
    return bits_within(expm1_f32(scaled(1.0, -10)), 0x3a800ffau, 0x3a801009u);
}

// True value: 1.17549435e-38.
@expects(true)
fn test_expm1_smallest_normal_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x00800000u)), 0x007ffff9u, 0x00800008u);
}

// True value: 7.88860905e-31.
@expects(true)
fn test_expm1_tiny_normal_f32() -> bool {
    return bits_within(expm1_f32(scaled(1.0, -100)), 0x0d7ffff1u, 0x0d800008u);
}

// True value: 1.11700002.
@expects(true)
fn test_expm1_above_upper_switch_f32() -> bool {
    return bits_within(expm1_f32(0.75), 0x3f8ef9d2u, 0x3f8ef9e5u);
}

// True value: -0.527633447.
@expects(true)
fn test_expm1_below_lower_switch_f32() -> bool {
    return bits_within(expm1_f32(-0.75), 0xbf0712fau, 0xbf0712ffu);
}

// True value: 2.35385266837e+17.
@expects(true)
fn test_expm1_forty_f32() -> bool {
    return bits_within(expm1_f32(40.0), 0x5c511016u, 0x5c5110bdu);
}

// True value: 1.15288425357e+18.
@expects(true)
fn test_expm1_largest_supported_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x42265aeeu)), 0x5d7ffd8bu, 0x5d7ffe39u);
}

// True value: -0.632120559.
@expects(true)
fn test_expm1_negative_one_f32() -> bool {
    return bits_within(expm1_f32(-1.0), 0xbf21d2a4u, 0xbf21d2aau);
}

// True value: -0.9999546.
@expects(true)
fn test_expm1_negative_ten_f32() -> bool {
    return bits_within(expm1_f32(-10.0), 0xbf7ffd06u, 0xbf7ffd07u);
}

// True value: 1.71828183.
@expects(true)
fn test_expm1_one_f32() -> bool {
    return bits_within(expm1_f32(1.0), 0x3fdbf09eu, 0x3fdbf0b3u);
}

// True value: -0.393469376.
@expects(true)
fn test_expm1_outside_lower_switch_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0xbf000001u)), 0xbec974c9u, 0xbec974dau);
}

// True value: 0.648721369.
@expects(true)
fn test_expm1_outside_upper_switch_f32() -> bool {
    return bits_within(expm1_f32(f32_from_bits(0x3f000001u)), 0x3f261292u, 0x3f2612a3u);
}

// True value: 19.0855369.
@expects(true)
fn test_expm1_three_f32() -> bool {
    return bits_within(expm1_f32(3.0), 0x4198af24u, 0x4198af37u);
}

@expects(0.0)
fn test_expm1_zero_f32() -> f32 {
    return expm1_f32(0.0);
}

// Vector tests combine scalar cases that need different calculation paths.
// Checking each component catches a path incorrectly selected for the whole vector.
//
// `hypot` components cover ordinary inputs, inputs whose squares would overflow
// or underflow, and a result near the largest `f32` value.

// `log1p` components mix a tiny input, direct-formula inputs on both sides of
// the approximation range, and an ordinary input within that range.

// `expm1` components mix a tiny input, direct-formula inputs `1` and `-1`,
// and an ordinary input within the approximation range.

@expects(vec2<bool>(true))
fn test_hypot_mixed_lanes_vec2f() -> vec2<bool> {
    let x = vec2f(3.0, scaled(1.5, 71));
    let y = vec2f(-4.0, scaled(1.0, 72));
    let lowest = vec2u(0x409ffff6u, 0x639ffff6u);
    let highest = vec2u(0x40a0000au, 0x63a0000au);
    let bits = bitcast<vec2u>(hypot_vec2f(x, y));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec2<bool>(true))
fn test_log1p_mixed_lanes_vec2f() -> vec2<bool> {
    let x = vec2f(scaled(1.0, -30), 3.0);
    let lowest = vec2u(0x307ffff0u, 0x3fb1720du);
    let highest = vec2u(0x30800007u, 0x3fb17223u);
    let bits = bitcast<vec2u>(log1p_vec2f(x));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec2<bool>(true))
fn test_expm1_mixed_lanes_vec2f() -> vec2<bool> {
    let x = vec2f(scaled(1.0, -30), 1.0);
    let lowest = vec2u(0x307ffff1u, 0x3fdbf09eu);
    let highest = vec2u(0x30800008u, 0x3fdbf0b3u);
    let bits = bitcast<vec2u>(expm1_vec2f(x));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec3<bool>(true))
fn test_hypot_mixed_lanes_vec3f() -> vec3<bool> {
    let x = vec3f(3.0, scaled(1.5, 71), scaled(1.5, -79));
    let y = vec3f(-4.0, scaled(1.0, 72), scaled(1.0, -78));
    let lowest = vec3u(0x409ffff6u, 0x639ffff6u, 0x189ffff6u);
    let highest = vec3u(0x40a0000au, 0x63a0000au, 0x18a0000au);
    let bits = bitcast<vec3u>(hypot_vec3f(x, y));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec3<bool>(true))
fn test_log1p_mixed_lanes_vec3f() -> vec3<bool> {
    let x = vec3f(scaled(1.0, -30), 3.0, -0.75);
    let lowest = vec3u(0x307ffff0u, 0x3fb1720du, 0xbfb1720du);
    let highest = vec3u(0x30800007u, 0x3fb17223u, 0xbfb17223u);
    let bits = bitcast<vec3u>(log1p_vec3f(x));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec3<bool>(true))
fn test_expm1_mixed_lanes_vec3f() -> vec3<bool> {
    let x = vec3f(scaled(1.0, -30), 1.0, -1.0);
    let lowest = vec3u(0x307ffff1u, 0x3fdbf09eu, 0xbf21d2a4u);
    let highest = vec3u(0x30800008u, 0x3fdbf0b3u, 0xbf21d2aau);
    let bits = bitcast<vec3u>(expm1_vec3f(x));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec4<bool>(true))
fn test_hypot_mixed_lanes_vec4f() -> vec4<bool> {
    let x = vec4f(3.0, scaled(1.5, 71), scaled(1.5, -79), scaled(1.875, 126));
    let y = vec4f(-4.0, scaled(1.0, 72), scaled(1.0, -78), scaled(1.25, 127));
    let lowest = vec4u(0x409ffff6u, 0x639ffff6u, 0x189ffff6u, 0x7f47fff4u);
    let highest = vec4u(0x40a0000au, 0x63a0000au, 0x18a0000au, 0x7f48000cu);
    let bits = bitcast<vec4u>(hypot_vec4f(x, y));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec4<bool>(true))
fn test_log1p_mixed_lanes_vec4f() -> vec4<bool> {
    let x = vec4f(scaled(1.0, -30), 3.0, -0.75, 0.25);
    let lowest = vec4u(0x307ffff0u, 0x3fb1720du, 0xbfb1720du, 0x3e647fb0u);
    let highest = vec4u(0x30800007u, 0x3fb17223u, 0xbfb17223u, 0x3e647fccu);
    let bits = bitcast<vec4u>(log1p_vec4f(x));
    return (bits >= lowest) & (bits <= highest);
}

@expects(vec4<bool>(true))
fn test_expm1_mixed_lanes_vec4f() -> vec4<bool> {
    let x = vec4f(scaled(1.0, -30), 1.0, -1.0, -0.25);
    let lowest = vec4u(0x307ffff1u, 0x3fdbf09eu, 0xbf21d2a4u, 0xbe6281ffu);
    let highest = vec4u(0x30800008u, 0x3fdbf0b3u, 0xbf21d2aau, 0xbe62821au);
    let bits = bitcast<vec4u>(expm1_vec4f(x));
    return (bits >= lowest) & (bits <= highest);
}
