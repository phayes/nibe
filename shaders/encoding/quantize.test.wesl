// Generated from src/shaders/encoding/quantize.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::quantize::quantize_unorm_f32;

import nibe_gpu::encoding::quantize::quantize_unorm_vec2f;

import nibe_gpu::encoding::quantize::quantize_unorm_vec3f;

import nibe_gpu::encoding::quantize::quantize_unorm_vec4f;

import nibe_gpu::encoding::quantize::quantize_snorm_f32;

import nibe_gpu::encoding::quantize::quantize_snorm_vec2f;

import nibe_gpu::encoding::quantize::quantize_snorm_vec3f;

import nibe_gpu::encoding::quantize::quantize_snorm_vec4f;

import nibe_gpu::encoding::quantize::dequantize_unorm_f32;

import nibe_gpu::encoding::quantize::dequantize_unorm_vec2f;

import nibe_gpu::encoding::quantize::dequantize_unorm_vec3f;

import nibe_gpu::encoding::quantize::dequantize_unorm_vec4f;

import nibe_gpu::encoding::quantize::dequantize_snorm_f32;

import nibe_gpu::encoding::quantize::dequantize_snorm_vec2f;

import nibe_gpu::encoding::quantize::dequantize_snorm_vec3f;

import nibe_gpu::encoding::quantize::dequantize_snorm_vec4f;

import nibe_gpu::encoding::quantize::pack_unorm_vec2f;

import nibe_gpu::encoding::quantize::pack_unorm_vec3f;

import nibe_gpu::encoding::quantize::pack_unorm_vec4f;

import nibe_gpu::encoding::quantize::pack_snorm_vec2f;

import nibe_gpu::encoding::quantize::pack_snorm_vec3f;

import nibe_gpu::encoding::quantize::pack_snorm_vec4f;

import nibe_gpu::encoding::quantize::unpack_unorm_vec2f;

import nibe_gpu::encoding::quantize::unpack_unorm_vec3f;

import nibe_gpu::encoding::quantize::unpack_unorm_vec4f;

import nibe_gpu::encoding::quantize::unpack_snorm_vec2f;

import nibe_gpu::encoding::quantize::unpack_snorm_vec3f;

import nibe_gpu::encoding::quantize::unpack_snorm_vec4f;

// Expected codes are calculated independently with exact rational arithmetic,
// rounding halfway products away from zero. Inputs close to halfway points catch
// rounding errors that a floating-point implementation of
// `floor(value * scale + 0.5)` can introduce.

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

// Unsigned scalar cases list `value`, `bits`, the expected code, and a note about the
// scaled value. Decimal products in the notes may be abbreviated.

// Scaled-value note: above 1023.
@expects(1023u)
fn test_quantize_unorm_above_one_clamps_f32() -> u32 {
    return quantize_unorm_f32(2.0, 10u);
}

// Scaled-value note: 65534.996.
@expects(65535u)
fn test_quantize_unorm_below_one_16_bits_f32() -> u32 {
    return quantize_unorm_f32(0.99999994, 16u);
}

// Scaled-value note: 32767.5.
@expects(32768u)
fn test_quantize_unorm_half_16_bits_tie_f32() -> u32 {
    return quantize_unorm_f32(0.5, 16u);
}

// Scaled-value note: 0.5.
@expects(1u)
fn test_quantize_unorm_half_1_bit_tie_f32() -> u32 {
    return quantize_unorm_f32(0.5, 1u);
}

// Scaled-value note: 127.5.
@expects(128u)
fn test_quantize_unorm_half_8_bits_tie_f32() -> u32 {
    return quantize_unorm_f32(0.5, 8u);
}

// Scaled-value note: 1.5000001177.
@expects(2u)
fn test_quantize_unorm_near_tie_above_10_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x3ac0300du), 10u);
}

// Scaled-value note: 1.5000001189.
@expects(2u)
fn test_quantize_unorm_near_tie_above_16_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x37c000c1u), 16u);
}

// Scaled-value note: 128.50001514.
@expects(129u)
fn test_quantize_unorm_near_tie_above_8_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x3f010102u), 8u);
}

// Scaled-value note: 1.4999999986.
@expects(1u)
fn test_quantize_unorm_near_tie_below_10_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x3ac0300cu), 10u);
}

// Scaled-value note: 1.4999999997.
@expects(1u)
fn test_quantize_unorm_near_tie_below_16_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x37c000c0u), 16u);
}

// Scaled-value note: 128.49999994.
@expects(128u)
fn test_quantize_unorm_near_tie_below_8_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x3f010101u), 8u);
}

// Scaled-value note: below 0.
@expects(0u)
fn test_quantize_unorm_negative_clamps_f32() -> u32 {
    return quantize_unorm_f32(-3.0, 10u);
}

// Scaled-value note: 0.
@expects(0u)
fn test_quantize_unorm_negative_zero_f32() -> u32 {
    return quantize_unorm_f32(-0.0, 10u);
}

// Scaled-value note: 65535.
@expects(65535u)
fn test_quantize_unorm_one_16_bits_f32() -> u32 {
    return quantize_unorm_f32(1.0, 16u);
}

// Scaled-value note: 1.
@expects(1u)
fn test_quantize_unorm_one_1_bit_f32() -> u32 {
    return quantize_unorm_f32(1.0, 1u);
}

// Scaled-value note: 255.
@expects(255u)
fn test_quantize_unorm_one_8_bits_f32() -> u32 {
    return quantize_unorm_f32(1.0, 8u);
}

// Scaled-value note: 0.25.
@expects(0u)
fn test_quantize_unorm_quarter_1_bit_f32() -> u32 {
    return quantize_unorm_f32(0.25, 1u);
}

// Scaled-value note: 7.7e-34.
@expects(0u)
fn test_quantize_unorm_smallest_normal_16_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x00800000u), 16u);
}

// Scaled-value note: 9.2e-41.
@expects(0u)
fn test_quantize_unorm_subnormal_16_bits_f32() -> u32 {
    return quantize_unorm_f32(f32_from_bits(0x00000001u), 16u);
}

// Scaled-value note: 341.0000031.
@expects(341u)
fn test_quantize_unorm_third_10_bits_f32() -> u32 {
    return quantize_unorm_f32(0.33333334, 10u);
}

// Scaled-value note: 0.
@expects(0u)
fn test_quantize_unorm_zero_f32() -> u32 {
    return quantize_unorm_f32(0.0, 8u);
}

// Signed scalar cases list `value`, `bits`, the expected code, and a note about the
// scaled value. Decimal products in the notes may be abbreviated.

// Scaled-value note: above 127.
@expects(127i)
fn test_quantize_snorm_above_one_clamps_f32() -> i32 {
    return quantize_snorm_f32(7.0, 8u);
}

// Scaled-value note: below -127.
@expects(-127i)
fn test_quantize_snorm_below_minus_one_clamps_f32() -> i32 {
    return quantize_snorm_f32(-5.0, 8u);
}

// Scaled-value note: 0.5.
@expects(1i)
fn test_quantize_snorm_half_2_bits_tie_f32() -> i32 {
    return quantize_snorm_f32(0.5, 2u);
}

// Scaled-value note: 63.5.
@expects(64i)
fn test_quantize_snorm_half_8_bits_tie_f32() -> i32 {
    return quantize_snorm_f32(0.5, 8u);
}

// Scaled-value note: -0.5.
@expects(-1i)
fn test_quantize_snorm_minus_half_2_bits_tie_f32() -> i32 {
    return quantize_snorm_f32(-0.5, 2u);
}

// Scaled-value note: -63.5.
@expects(-64i)
fn test_quantize_snorm_minus_half_8_bits_tie_f32() -> i32 {
    return quantize_snorm_f32(-0.5, 8u);
}

// Scaled-value note: -32767.
@expects(-32767i)
fn test_quantize_snorm_minus_one_16_bits_f32() -> i32 {
    return quantize_snorm_f32(-1.0, 16u);
}

// Scaled-value note: -1.
@expects(-1i)
fn test_quantize_snorm_minus_one_2_bits_f32() -> i32 {
    return quantize_snorm_f32(-1.0, 2u);
}

// Scaled-value note: -127.
@expects(-127i)
fn test_quantize_snorm_minus_one_8_bits_f32() -> i32 {
    return quantize_snorm_f32(-1.0, 8u);
}

// Scaled-value note: 100.5000051.
@expects(101i)
fn test_quantize_snorm_near_tie_above_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0x3f4a952bu), 8u);
}

// Scaled-value note: 100.4999975.
@expects(100i)
fn test_quantize_snorm_near_tie_below_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0x3f4a952au), 8u);
}

// Scaled-value note: -100.5000051.
@expects(-101i)
fn test_quantize_snorm_negative_near_tie_above_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0xbf4a952bu), 8u);
}

// Scaled-value note: -100.4999975.
@expects(-100i)
fn test_quantize_snorm_negative_near_tie_below_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0xbf4a952au), 8u);
}

// Scaled-value note: 0.
@expects(0i)
fn test_quantize_snorm_negative_zero_f32() -> i32 {
    return quantize_snorm_f32(-0.0, 8u);
}

// Scaled-value note: 32767.
@expects(32767i)
fn test_quantize_snorm_one_16_bits_f32() -> i32 {
    return quantize_snorm_f32(1.0, 16u);
}

// Scaled-value note: 1.
@expects(1i)
fn test_quantize_snorm_one_2_bits_f32() -> i32 {
    return quantize_snorm_f32(1.0, 2u);
}

// Scaled-value note: 127.
@expects(127i)
fn test_quantize_snorm_one_8_bits_f32() -> i32 {
    return quantize_snorm_f32(1.0, 8u);
}

// Scaled-value note: -0.25.
@expects(0i)
fn test_quantize_snorm_quarter_2_bits_f32() -> i32 {
    return quantize_snorm_f32(-0.25, 2u);
}

// Scaled-value note: 0.4999999981.
@expects(0i)
fn test_quantize_snorm_small_near_tie_below_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0x3b810204u), 8u);
}

// Scaled-value note: -0.5000000573.
@expects(-1i)
fn test_quantize_snorm_small_negative_near_tie_above_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0xbb810205u), 8u);
}

// Scaled-value note: -0.4999999981.
@expects(0i)
fn test_quantize_snorm_small_negative_near_tie_below_8_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0xbb810204u), 8u);
}

// Scaled-value note: -4.6e-41.
@expects(0i)
fn test_quantize_snorm_subnormal_16_bits_f32() -> i32 {
    return quantize_snorm_f32(f32_from_bits(0x80000001u), 16u);
}

// Scaled-value note: 0.
@expects(0i)
fn test_quantize_snorm_zero_f32() -> i32 {
    return quantize_snorm_f32(0.0, 8u);
}

// Check that each vector component uses its own bit count. Unsigned halfway cases
// round up; signed halfway cases round away from zero.
@expects(vec2u(128u, 2u))
fn test_quantize_unorm_per_component_bits_vec2f() -> vec2u {
    return quantize_unorm_vec2f(vec2f(0.5, 0.5), vec2u(8u, 2u));
}

@expects(vec3u(0u, 15u, 1023u))
fn test_quantize_unorm_per_component_bits_vec3f() -> vec3u {
    return quantize_unorm_vec3f(vec3f(-1.0, 1.0, 4.0), vec3u(8u, 4u, 10u));
}

@expects(vec4u(128u, 1u, 32768u, 128u))
fn test_quantize_unorm_per_component_bits_vec4f() -> vec4u {
    let near_tie = f32_from_bits(0x3f010101u);
    return quantize_unorm_vec4f(vec4f(0.5, 0.5, 0.5, near_tie), vec4u(8u, 1u, 16u, 8u));
}

@expects(vec2i(-64i, 1i))
fn test_quantize_snorm_per_component_bits_vec2f() -> vec2i {
    return quantize_snorm_vec2f(vec2f(-0.5, 0.5), vec2u(8u, 2u));
}

@expects(vec3i(-127i, 7i, 0i))
fn test_quantize_snorm_per_component_bits_vec3f() -> vec3i {
    return quantize_snorm_vec3f(vec3f(-2.0, 1.0, 0.0), vec3u(8u, 4u, 10u));
}

@expects(vec4i(-100i, -1i, 16384i, -32767i))
fn test_quantize_snorm_per_component_bits_vec4f() -> vec4i {
    let near_tie = f32_from_bits(0xbf4a952au);
    return quantize_snorm_vec4f(vec4f(near_tie, -0.5, 0.5, -1.0), vec4u(8u, 2u, 16u, 16u));
}

// Check exact dequantization at zero and at or beyond the range endpoints, including
// both snorm codes for `-1.0`. Each case lists `code`, `bits`, and the expected
// value.

@expects(1.0)
fn test_dequantize_unorm_above_largest_8_bits_f32() -> f32 {
    return dequantize_unorm_f32(300u, 8u);
}

@expects(1.0)
fn test_dequantize_unorm_far_above_largest_16_bits_f32() -> f32 {
    return dequantize_unorm_f32(4294967295u, 16u);
}

@expects(1.0)
fn test_dequantize_unorm_largest_16_bits_f32() -> f32 {
    return dequantize_unorm_f32(65535u, 16u);
}

@expects(1.0)
fn test_dequantize_unorm_largest_1_bit_f32() -> f32 {
    return dequantize_unorm_f32(1u, 1u);
}

@expects(1.0)
fn test_dequantize_unorm_largest_8_bits_f32() -> f32 {
    return dequantize_unorm_f32(255u, 8u);
}

@expects(0.0)
fn test_dequantize_unorm_zero_f32() -> f32 {
    return dequantize_unorm_f32(0u, 8u);
}

@expects(1.0)
fn test_dequantize_snorm_above_largest_8_bits_f32() -> f32 {
    return dequantize_snorm_f32(200i, 8u);
}

@expects(-1.0)
fn test_dequantize_snorm_below_most_negative_8_bits_f32() -> f32 {
    return dequantize_snorm_f32(-1000i, 8u);
}

@expects(1.0)
fn test_dequantize_snorm_largest_16_bits_f32() -> f32 {
    return dequantize_snorm_f32(32767i, 16u);
}

@expects(1.0)
fn test_dequantize_snorm_largest_2_bits_f32() -> f32 {
    return dequantize_snorm_f32(1i, 2u);
}

@expects(1.0)
fn test_dequantize_snorm_largest_8_bits_f32() -> f32 {
    return dequantize_snorm_f32(127i, 8u);
}

@expects(-1.0)
fn test_dequantize_snorm_most_negative_16_bits_f32() -> f32 {
    return dequantize_snorm_f32(-32768i, 16u);
}

@expects(-1.0)
fn test_dequantize_snorm_most_negative_2_bits_f32() -> f32 {
    return dequantize_snorm_f32(-2i, 2u);
}

@expects(-1.0)
fn test_dequantize_snorm_most_negative_8_bits_f32() -> f32 {
    return dequantize_snorm_f32(-128i, 8u);
}

@expects(-1.0)
fn test_dequantize_snorm_negated_largest_8_bits_f32() -> f32 {
    return dequantize_snorm_f32(-127i, 8u);
}

@expects(0.0)
fn test_dequantize_snorm_zero_f32() -> f32 {
    return dequantize_snorm_f32(0i, 8u);
}

// For interior codes, check the 2.5 ULP division bound. Each case lists `code`,
// `bits`, the lowest and highest allowed bit patterns, and a quotient note. These
// inclusive ranges contain exactly the allowed `f32` values; decimal quotients in the
// notes are approximate.

// Quotient note: 1 / 65535 = 1.5259022e-5.
@expects(true)
fn test_dequantize_unorm_first_step_16_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(1u, 16u), 0x3780007eu, 0x37800082u);
}

// Quotient note: 1 / 255 = 0.0039215686.
@expects(true)
fn test_dequantize_unorm_first_step_8_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(1u, 8u), 0x3b80807fu, 0x3b808083u);
}

// Quotient note: 32768 / 65535 = 0.50000763.
@expects(true)
fn test_dequantize_unorm_half_step_16_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(32768u, 16u), 0x3f00007eu, 0x3f000082u);
}

// Quotient note: 128 / 255 = 0.50196078.
@expects(true)
fn test_dequantize_unorm_half_step_8_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(128u, 8u), 0x3f00807fu, 0x3f008083u);
}

// Quotient note: 77 / 255 = 0.30196078.
@expects(true)
fn test_dequantize_unorm_interior_8_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(77u, 8u), 0x3e9a9a99u, 0x3e9a9a9du);
}

// Quotient note: 341 / 1023 = 0.33333333.
@expects(true)
fn test_dequantize_unorm_third_10_bits_f32() -> bool {
    return bits_within(dequantize_unorm_f32(341u, 10u), 0x3eaaaaa9u, 0x3eaaaaadu);
}

// Quotient note: 1 / 127 = 0.0078740157.
@expects(true)
fn test_dequantize_snorm_first_step_8_bits_f32() -> bool {
    return bits_within(dequantize_snorm_f32(1i, 8u), 0x3c010202u, 0x3c010206u);
}

// Quotient note: 5 / 7 = 0.71428571.
@expects(true)
fn test_dequantize_snorm_interior_4_bits_f32() -> bool {
    return bits_within(dequantize_snorm_f32(5i, 4u), 0x3f36db6cu, 0x3f36db70u);
}

// Quotient note: -16384 / 32767 = -0.50001526.
@expects(true)
fn test_dequantize_snorm_negative_half_16_bits_f32() -> bool {
    return bits_within(dequantize_snorm_f32(-16384i, 16u), 0xbf0000feu, 0xbf000102u);
}

// Quotient note: -64 / 127 = -0.50393701.
@expects(true)
fn test_dequantize_snorm_negative_half_8_bits_f32() -> bool {
    return bits_within(dequantize_snorm_f32(-64i, 8u), 0xbf010202u, 0xbf010206u);
}

// Check vector conversions with different bit counts per component, using the same
// allowed bit-pattern ranges as the scalar cases.
@expects(vec2<bool>(true))
fn test_dequantize_unorm_per_component_bits_vec2f() -> vec2<bool> {
    let result = dequantize_unorm_vec2f(vec2u(128u, 341u), vec2u(8u, 10u));
    return vec2(
            bits_within(result.x, 0x3f00807fu, 0x3f008083u),
            bits_within(result.y, 0x3eaaaaa9u, 0x3eaaaaadu),
        );
}

@expects(vec3<bool>(true))
fn test_dequantize_unorm_per_component_bits_vec3f() -> vec3<bool> {
    let result = dequantize_unorm_vec3f(vec3u(1u, 15u, 0u), vec3u(16u, 4u, 8u));
    return vec3(bits_within(result.x, 0x3780007eu, 0x37800082u), result.y == 1.0, result.z == 0.0);
}

@expects(vec4<bool>(true))
fn test_dequantize_unorm_per_component_bits_vec4f() -> vec4<bool> {
    let result = dequantize_unorm_vec4f(vec4u(77u, 1u, 32768u, 4u), vec4u(8u, 1u, 16u, 2u));
    return vec4(
            bits_within(result.x, 0x3e9a9a99u, 0x3e9a9a9du),
            result.y == 1.0,
            bits_within(result.z, 0x3f00007eu, 0x3f000082u),
            result.w == 1.0,
        );
}

@expects(vec2<bool>(true))
fn test_dequantize_snorm_per_component_bits_vec2f() -> vec2<bool> {
    let result = dequantize_snorm_vec2f(vec2i(-64i, -2i), vec2u(8u, 2u));
    return vec2(bits_within(result.x, 0xbf010202u, 0xbf010206u), result.y == -1.0);
}

@expects(vec3<bool>(true))
fn test_dequantize_snorm_per_component_bits_vec3f() -> vec3<bool> {
    let result = dequantize_snorm_vec3f(vec3i(5i, -128i, 0i), vec3u(4u, 8u, 16u));
    return vec3(bits_within(result.x, 0x3f36db6cu, 0x3f36db70u), result.y == -1.0, result.z == 0.0);
}

@expects(vec4<bool>(true))
fn test_dequantize_snorm_per_component_bits_vec4f() -> vec4<bool> {
    let result = dequantize_snorm_vec4f(vec4i(1i, -16384i, 32767i, -7i), vec4u(8u, 16u, 16u, 4u));
    return vec4(
            bits_within(result.x, 0x3c010202u, 0x3c010206u),
            bits_within(result.y, 0xbf0000feu, 0xbf000102u),
            result.z == 1.0,
            result.w == -1.0,
        );
}

// Check every code that quantization can produce at each listed bit count.
// Dequantizing and quantizing it again must recover the code. Each test counts codes
// that changed.

@expects(0u)
fn test_unorm_code_round_trip_1_bits_f32() -> u32 {
    let bits = 1u;
    var changed = 0u;
    for(var code = 0u; code <= 1u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_2_bits_f32() -> u32 {
    let bits = 2u;
    var changed = 0u;
    for(var code = 0u; code <= 3u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_3_bits_f32() -> u32 {
    let bits = 3u;
    var changed = 0u;
    for(var code = 0u; code <= 7u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_5_bits_f32() -> u32 {
    let bits = 5u;
    var changed = 0u;
    for(var code = 0u; code <= 31u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_8_bits_f32() -> u32 {
    let bits = 8u;
    var changed = 0u;
    for(var code = 0u; code <= 255u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_10_bits_f32() -> u32 {
    let bits = 10u;
    var changed = 0u;
    for(var code = 0u; code <= 1023u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_12_bits_f32() -> u32 {
    let bits = 12u;
    var changed = 0u;
    for(var code = 0u; code <= 4095u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_unorm_code_round_trip_16_bits_f32() -> u32 {
    let bits = 16u;
    var changed = 0u;
    for(var code = 0u; code <= 65535u; code++) {
        let value = dequantize_unorm_f32(code, bits);
        changed += select(0u, 1u, quantize_unorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_2_bits_f32() -> u32 {
    let bits = 2u;
    var changed = 0u;
    for(var code = -1i; code <= 1i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_3_bits_f32() -> u32 {
    let bits = 3u;
    var changed = 0u;
    for(var code = -3i; code <= 3i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_5_bits_f32() -> u32 {
    let bits = 5u;
    var changed = 0u;
    for(var code = -15i; code <= 15i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_8_bits_f32() -> u32 {
    let bits = 8u;
    var changed = 0u;
    for(var code = -127i; code <= 127i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_10_bits_f32() -> u32 {
    let bits = 10u;
    var changed = 0u;
    for(var code = -511i; code <= 511i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_12_bits_f32() -> u32 {
    let bits = 12u;
    var changed = 0u;
    for(var code = -2047i; code <= 2047i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

@expects(0u)
fn test_snorm_code_round_trip_16_bits_f32() -> u32 {
    let bits = 16u;
    var changed = 0u;
    for(var code = -32767i; code <= 32767i; code++) {
        let value = dequantize_snorm_f32(code, bits);
        changed += select(0u, 1u, quantize_snorm_f32(value, bits) != code);
    }
    return changed;
}

// Check every unsigned code for bit counts 16, 10 through
// vector dequantization and quantization. Components with fewer codes repeat their
// largest code. Count changed codes separately for each component.
@expects(vec2u(0u))
fn test_unorm_code_round_trip_vec2f() -> vec2u {
    let bits = vec2u(16u, 10u);
    var changed = vec2u(0u);
    for(var step = 0u; step <= 65535u; step++) {
        let code = min(vec2u(step), vec2u(65535u, 1023u));
        let value = dequantize_unorm_vec2f(code, bits);
        let differs = quantize_unorm_vec2f(value, bits) != code;
        changed += select(vec2u(0u), vec2u(1u), differs);
    }
    return changed;
}

// Check every signed code for bit counts 16, 10 through vector
// dequantization and quantization, including the extra code for `-1.0`. That extra
// code must become the negation of the largest code. Components with fewer codes
// repeat their endpoints. Count unexpected results per component.
@expects(vec2u(0u))
fn test_snorm_code_round_trip_vec2f() -> vec2u {
    let bits = vec2u(16u, 10u);
    let largest = vec2i(32767i, 511i);
    var changed = vec2u(0u);
    for(var step = -32768i; step <= 32767i; step++) {
        let code = clamp(vec2i(step), -largest - vec2i(1i), largest);
        let value = dequantize_snorm_vec2f(code, bits);
        let expected = max(code, -largest);
        let differs = quantize_snorm_vec2f(value, bits) != expected;
        changed += select(vec2u(0u), vec2u(1u), differs);
    }
    return changed;
}

// Check every unsigned code for bit counts 16, 10, 5 through
// vector dequantization and quantization. Components with fewer codes repeat their
// largest code. Count changed codes separately for each component.
@expects(vec3u(0u))
fn test_unorm_code_round_trip_vec3f() -> vec3u {
    let bits = vec3u(16u, 10u, 5u);
    var changed = vec3u(0u);
    for(var step = 0u; step <= 65535u; step++) {
        let code = min(vec3u(step), vec3u(65535u, 1023u, 31u));
        let value = dequantize_unorm_vec3f(code, bits);
        let differs = quantize_unorm_vec3f(value, bits) != code;
        changed += select(vec3u(0u), vec3u(1u), differs);
    }
    return changed;
}

// Check every signed code for bit counts 16, 10, 5 through vector
// dequantization and quantization, including the extra code for `-1.0`. That extra
// code must become the negation of the largest code. Components with fewer codes
// repeat their endpoints. Count unexpected results per component.
@expects(vec3u(0u))
fn test_snorm_code_round_trip_vec3f() -> vec3u {
    let bits = vec3u(16u, 10u, 5u);
    let largest = vec3i(32767i, 511i, 15i);
    var changed = vec3u(0u);
    for(var step = -32768i; step <= 32767i; step++) {
        let code = clamp(vec3i(step), -largest - vec3i(1i), largest);
        let value = dequantize_snorm_vec3f(code, bits);
        let expected = max(code, -largest);
        let differs = quantize_snorm_vec3f(value, bits) != expected;
        changed += select(vec3u(0u), vec3u(1u), differs);
    }
    return changed;
}

// Check every unsigned code for bit counts 16, 10, 5, 2 through
// vector dequantization and quantization. Components with fewer codes repeat their
// largest code. Count changed codes separately for each component.
@expects(vec4u(0u))
fn test_unorm_code_round_trip_vec4f() -> vec4u {
    let bits = vec4u(16u, 10u, 5u, 2u);
    var changed = vec4u(0u);
    for(var step = 0u; step <= 65535u; step++) {
        let code = min(vec4u(step), vec4u(65535u, 1023u, 31u, 3u));
        let value = dequantize_unorm_vec4f(code, bits);
        let differs = quantize_unorm_vec4f(value, bits) != code;
        changed += select(vec4u(0u), vec4u(1u), differs);
    }
    return changed;
}

// Check every signed code for bit counts 16, 10, 5, 2 through vector
// dequantization and quantization, including the extra code for `-1.0`. That extra
// code must become the negation of the largest code. Components with fewer codes
// repeat their endpoints. Count unexpected results per component.
@expects(vec4u(0u))
fn test_snorm_code_round_trip_vec4f() -> vec4u {
    let bits = vec4u(16u, 10u, 5u, 2u);
    let largest = vec4i(32767i, 511i, 15i, 1i);
    var changed = vec4u(0u);
    for(var step = -32768i; step <= 32767i; step++) {
        let code = clamp(vec4i(step), -largest - vec4i(1i), largest);
        let value = dequantize_snorm_vec4f(code, bits);
        let expected = max(code, -largest);
        let differs = quantize_snorm_vec4f(value, bits) != expected;
        changed += select(vec4u(0u), vec4u(1u), differs);
    }
    return changed;
}

// Quantize exactly representable inputs, then recover their values. Each case
// lists `value`, `bits`, the nearest code calculated with exact arithmetic, and
// a range of bit patterns covering every `f32` within 2.5 ULP of the exact decoded
// value. This allows division error, measured in units of floating-point spacing.
// `restored_check` checks that range, or requires exactly `1.0` or `-1.0` for
// endpoint cases marked `"one"` or `"minus_one"`, respectively.

@expects(vec2<bool>(true))
fn test_unorm_value_round_trip_eleven_sixteenths_8_bits_f32() -> vec2<bool> {
    let code = quantize_unorm_f32(0.6875, 8u);
    let restored = dequantize_unorm_f32(code, 8u);
    return vec2(code == 175u, bits_within(restored, 0x3f2fafaeu, 0x3f2fafb2u));
}

@expects(vec2<bool>(true))
fn test_unorm_value_round_trip_five_sixteenths_8_bits_f32() -> vec2<bool> {
    let code = quantize_unorm_f32(0.3125, 8u);
    let restored = dequantize_unorm_f32(code, 8u);
    return vec2(code == 80u, bits_within(restored, 0x3ea0a09fu, 0x3ea0a0a3u));
}

@expects(vec2<bool>(true))
fn test_unorm_value_round_trip_near_one_4_bits_f32() -> vec2<bool> {
    let code = quantize_unorm_f32(0.9921875, 4u);
    let restored = dequantize_unorm_f32(code, 4u);
    return vec2(code == 15u, restored == 1.0);
}

@expects(vec2<bool>(true))
fn test_unorm_value_round_trip_small_10_bits_f32() -> vec2<bool> {
    let code = quantize_unorm_f32(0.0009765625, 10u);
    let restored = dequantize_unorm_f32(code, 10u);
    return vec2(code == 1u, bits_within(restored, 0x3a802006u, 0x3a80200au));
}

@expects(vec2<bool>(true))
fn test_unorm_value_round_trip_twenty_five_thirty_seconds_16_bits_f32() -> vec2<bool> {
    let code = quantize_unorm_f32(0.78125, 16u);
    let restored = dequantize_unorm_f32(code, 16u);
    return vec2(code == 51199u, bits_within(restored, 0x3f47ffc6u, 0x3f47ffcau));
}

@expects(vec2<bool>(true))
fn test_snorm_value_round_trip_eleven_sixteenths_8_bits_f32() -> vec2<bool> {
    let code = quantize_snorm_f32(0.6875, 8u);
    let restored = dequantize_snorm_f32(code, 8u);
    return vec2(code == 87i, bits_within(restored, 0x3f2f5ebbu, 0x3f2f5ebfu));
}

@expects(vec2<bool>(true))
fn test_snorm_value_round_trip_minus_five_sixteenths_8_bits_f32() -> vec2<bool> {
    let code = quantize_snorm_f32(-0.3125, 8u);
    let restored = dequantize_snorm_f32(code, 8u);
    return vec2(code == -40i, bits_within(restored, 0xbea14283u, 0xbea14287u));
}

@expects(vec2<bool>(true))
fn test_snorm_value_round_trip_minus_twenty_five_thirty_seconds_16_bits_f32() -> vec2<bool> {
    let code = quantize_snorm_f32(-0.78125, 16u);
    let restored = dequantize_snorm_f32(code, 16u);
    return vec2(code == -25599i, bits_within(restored, 0xbf47ff8eu, 0xbf47ff92u));
}

@expects(vec2<bool>(true))
fn test_snorm_value_round_trip_near_minus_one_3_bits_f32() -> vec2<bool> {
    let code = quantize_snorm_f32(-0.875, 3u);
    let restored = dequantize_snorm_f32(code, 3u);
    return vec2(code == -3i, restored == -1.0);
}

@expects(vec2<bool>(true))
fn test_snorm_value_round_trip_small_negative_10_bits_f32() -> vec2<bool> {
    let code = quantize_snorm_f32(-0.001953125, 10u);
    let restored = dequantize_snorm_f32(code, 10u);
    return vec2(code == -1i, bits_within(restored, 0xbb00401eu, 0xbb004022u));
}

// Check the module examples: store and recover `0.3125` using 8 bits and
// `vec4f(1.0, 0.0, 0.5, 1.0)` using 10, 10, 10 and 2 bits for its components.
// Require exact stored codes and exact recovered endpoints. Other recovered
// values allow division error of 2.5 ULP (units of floating-point spacing).
@expects(vec4<bool>(true))
fn test_quantize_module_example() -> vec4<bool> {
    let code = quantize_unorm_f32(0.3125, 8u);
    let roughness = dequantize_unorm_f32(code, 8u);
    let fields = vec4u(10u, 10u, 10u, 2u);
    let packed = pack_unorm_vec4f(vec4f(1.0, 0.0, 0.5, 1.0), fields);
    let colour = unpack_unorm_vec4f(packed, fields);
    return vec4(
            code == 80u,
            bits_within(roughness, 0x3ea0a09fu, 0x3ea0a0a3u),
            packed == 0xE00003FFu,
            colour.x == 1.0 && colour.y == 0.0 && colour.w == 1.0
            && bits_within(colour.z, 0x3f002006u, 0x3f00200au),
        );
}

// Check packed words against fixed bit patterns, with the first component in the
// lowest bits.
@expects(0xE00003FFu)
fn test_pack_unorm_10_10_10_2_vec4f() -> u32 {
    // Expect `1023` in bits `0` to `9`, zero in bits `10` to `19`, `512` in bits `20`
    // to `29`, and `3` in bits `30` and `31`. The halfway product 511.5 rounds up to
    // `512`.
    return pack_unorm_vec4f(vec4f(1.0, 0.0, 0.5, 1.0), vec4u(10u, 10u, 10u, 2u));
}

@expects(0x041Fu)
fn test_pack_unorm_5_6_5_vec3f() -> u32 {
    // Expect `31` in bits `0` to `4` and `32` in bits `5` to `10`. The halfway
    // product 31.5 rounds up to `32`; all higher bits are zero.
    return pack_unorm_vec3f(vec3f(1.0, 0.5, 0.0), vec3u(5u, 6u, 5u));
}

@expects(0xFFFF8000u)
fn test_pack_unorm_16_16_vec2f() -> u32 {
    return pack_unorm_vec2f(vec2f(0.5, 1.0), vec2u(16u, 16u));
}

@expects(0x00000501u)
fn test_pack_unorm_short_layout_vec2f() -> u32 {
    // Expect `1` in bits `0` to `7` and `5` in bits `8` to `11`. All bits above bit
    // `11` must be zero.
    return pack_unorm_vec2f(vec2f(0.003921569, 0.33333334), vec2u(8u, 4u));
}

@expects(0xC007FE01u)
fn test_pack_snorm_10_10_10_2_vec4f() -> u32 {
    // Expect the signed codes `-511`, `511`, `0`, and `-1`. Their two's complement
    // fields are `0x201`, `0x1FF`, `0`, and `0b11`; the last field occupies bits `30`
    // and `31`.
    return pack_snorm_vec4f(vec4f(-1.0, 1.0, 0.0, -1.0), vec4u(10u, 10u, 10u, 2u));
}

@expects(0x800140C0u)
fn test_pack_snorm_8_8_16_vec3f() -> u32 {
    // Expect `-64`, `64`, and `-32767`, stored as `0xC0`, `0x40`, and `0x8001`.
    // Halfway cases round away from zero; the input `-2.0` clamps to `-1.0`.
    return pack_snorm_vec3f(vec3f(-0.5, 0.5, -2.0), vec3u(8u, 8u, 16u));
}

@expects(0x80017FFFu)
fn test_pack_snorm_16_16_vec2f() -> u32 {
    return pack_snorm_vec2f(vec2f(1.0, -1.0), vec2u(16u, 16u));
}

@expects(vec4f(1.0, 0.0, 1.0, 1.0))
fn test_unpack_unorm_10_10_10_2_vec4f() -> vec4f {
    return unpack_unorm_vec4f(0xFFF003FFu, vec4u(10u, 10u, 10u, 2u));
}

@expects(vec3f(1.0, 0.0, 0.0))
fn test_unpack_unorm_ignores_upper_bits_vec3f() -> vec3f {
    return unpack_unorm_vec3f(0xFFFF001Fu, vec3u(5u, 6u, 5u));
}

@expects(vec2f(0.0, 1.0))
fn test_unpack_unorm_16_16_vec2f() -> vec2f {
    return unpack_unorm_vec2f(0xFFFF0000u, vec2u(16u, 16u));
}

@expects(vec4f(-1.0, 1.0, 0.0, -1.0))
fn test_unpack_snorm_most_negative_codes_vec4f() -> vec4f {
    // The first field stores `-512` as `0x200`, and the last stores `-2` as `0b10`.
    // Both are extra snorm codes for `-1.0`. The second field stores `511`.
    return unpack_snorm_vec4f(0x8007FE00u, vec4u(10u, 10u, 10u, 2u));
}

@expects(vec3<bool>(true))
fn test_unpack_snorm_sign_extends_vec3f() -> vec3<bool> {
    let result = unpack_snorm_vec3f(0xFF0140C0u, vec3u(8u, 8u, 8u));
    // Read fields `0xC0`, `0x40`, and `1` as signed codes `-64`, `64`, and `1`.
    // Ignore the set bits above bit `23`.
    return vec3(
            bits_within(result.x, 0xbf010202u, 0xbf010206u),
            bits_within(result.y, 0x3f010202u, 0x3f010206u),
            bits_within(result.z, 0x3c010202u, 0x3c010206u),
        );
}

@expects(vec2f(-1.0, 1.0))
fn test_unpack_snorm_16_16_vec2f() -> vec2f {
    return unpack_snorm_vec2f(0x7FFF8000u, vec2u(16u, 16u));
}

// Pack and unpack exactly representable inputs. Check each recovered component
// against the exact value decoded from its nearest code, listed in each test.
// The bit ranges cover every `f32` within 2.5 ULP of that value, allowing division
// error measured in units of floating-point spacing.
@expects(vec4<bool>(true))
fn test_pack_unorm_value_round_trip_vec4f() -> vec4<bool> {
    // Expected values: `320 / 1023`, `703 / 1023`, `128 / 1023` and `2 / 3`.
    let bits = vec4u(10u, 10u, 10u, 2u);
    let value = vec4f(0.3125, 0.6875, 0.125, 0.625);
    let restored = unpack_unorm_vec4f(pack_unorm_vec4f(value, bits), bits);
    return vec4(
            bits_within(restored.x, 0x3ea02808u, 0x3ea0280cu),
            bits_within(restored.y, 0x3f2febf9u, 0x3f2febfdu),
            bits_within(restored.z, 0x3e002006u, 0x3e00200au),
            bits_within(restored.w, 0x3f2aaaa9u, 0x3f2aaaadu),
        );
}

@expects(vec3<bool>(true))
fn test_pack_snorm_value_round_trip_vec3f() -> vec3<bool> {
    // Expected values: `-320 / 1023`, `703 / 1023` and `-64 / 511`.
    let bits = vec3u(11u, 11u, 10u);
    let value = vec3f(-0.3125, 0.6875, -0.125);
    let restored = unpack_snorm_vec3f(pack_snorm_vec3f(value, bits), bits);
    return vec3(
            bits_within(restored.x, 0xbea02808u, 0xbea0280cu),
            bits_within(restored.y, 0x3f2febf9u, 0x3f2febfdu),
            bits_within(restored.z, 0xbe00401eu, 0xbe004022u),
        );
}

@expects(vec2<bool>(true))
fn test_pack_snorm_value_round_trip_vec2f() -> vec2<bool> {
    // Expected values: `-2015 / 2047` and `8 / 31`.
    let bits = vec2u(12u, 6u);
    let value = vec2f(-0.984375, 0.25);
    let restored = unpack_snorm_vec2f(pack_snorm_vec2f(value, bits), bits);
    return vec2(
            bits_within(restored.x, 0xbf7bff7eu, 0xbf7bff82u),
            bits_within(restored.y, 0x3e842106u, 0x3e84210au),
        );
}
