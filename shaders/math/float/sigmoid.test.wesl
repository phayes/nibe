// Generated from src/shaders/math/float/sigmoid.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::stable::sigmoid_f32;

import nibe_gpu::math::float::stable::sigmoid_vec2f;

import nibe_gpu::math::float::stable::sigmoid_vec3f;

import nibe_gpu::math::float::stable::sigmoid_vec4f;

import nibe_gpu::math::float::stable::sigmoid_derivative_f32;

import nibe_gpu::math::float::stable::sigmoid_derivative_vec2f;

import nibe_gpu::math::float::stable::sigmoid_derivative_vec3f;

import nibe_gpu::math::float::stable::sigmoid_derivative_vec4f;

// Compare results with fixed ranges of acceptable `f32` bit patterns.
//
// Each range was computed with 400-digit arithmetic from the documented bound:
// - `sigmoid` for `x >= 0`: absolute error 2^-20.
// - `sigmoid` for `x < 0`: relative error `(12 + 2 * |x|) * 2^-23`.
// - `sigmoid_derivative`: relative error `(16 + 2 * |x|) * 2^-23`.
// All values in a range have the same sign, so integer comparisons of their
// bits check the result without further floating-point arithmetic. With fast
// math on Metal, the `math::float::comparison` helpers matched wrong results
// here, because the compiler merged the tested expression into the
// comparison. An integer range check can't be merged that way.
//
// Every input is exactly representable in `f32`. At `x = 89` and `x = 100`,
// `exp(x)` overflows, so the direct formulas `exp(x) / (1 + exp(x))` and
// `exp(x) / (1 + exp(x))^2` give NaN or a wrong value there.

// Use `f32_from_bits` for inputs beside the underflow threshold and for the
// largest finite `f32`.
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

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec2f(value: vec2f, lowest: vec2u, highest: vec2u) -> vec2<bool> {
    let bits = bitcast<vec2u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec3f(value: vec3f, lowest: vec3u, highest: vec3u) -> vec3<bool> {
    let bits = bitcast<vec3u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec4f(value: vec4f, lowest: vec4u, highest: vec4u) -> vec4<bool> {
    let bits = bitcast<vec4u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether `value` is in the documented tail range: zero of either
// sign, or positive and at most 2^-125 (bits `0x01000000u`).
fn in_tail_range(value: f32) -> bool {
    return bits_within(value, 0x00000000u, 0x01000000u) || bitcast<u32>(value) == 0x80000000u;
}

// Inputs beyond `|x| = 87`, where both functions promise a result between `0`
// and 2^-125. The first four sit beside 87.33654475, where the true results
// cross the smallest normal `f32`, 2^-126; the next two are above it and the
// next two below it:
// - `0x42aeac4eu` = 87.33653259, true result 1.17550864e-38 (normal)
// - `0x42aeac4fu` = 87.33654022, true result 1.17549967e-38 (normal)
// - `0x42aeac50u` = 87.33654785, true result 1.17549071e-38 (subnormal)
// - `0x42aeac51u` = 87.33655548, true result 1.17548174e-38 (subnormal)
// The rest are far beyond it, up to the largest finite `f32`, where WGSL's
// `exp` error allowance would be huge without the capped argument.

// `sigmoid` cases: (`x`, lowest bits, highest bits, true value).
// Negative tails check relative accuracy where the result is far below `1`.

// True value: 1 - 2.2273635618e-39.
@expects(true)
fn test_sigmoid_exp_overflow_f32() -> bool {
    return bits_within(sigmoid_f32(89.0), 0x3f7ffff0u, 0x3f800007u);
}

// True value: 0.993307149076.
@expects(true)
fn test_sigmoid_five_f32() -> bool {
    return bits_within(sigmoid_f32(5.0), 0x3f7e4951u, 0x3f7e4970u);
}

// True value: 0.622459331202.
@expects(true)
fn test_sigmoid_half_f32() -> bool {
    return bits_within(sigmoid_f32(0.5), 0x3f1f596fu, 0x3f1f598eu);
}

// True value: 1 - 3.72007606885e-44.
@expects(true)
fn test_sigmoid_hundred_f32() -> bool {
    return bits_within(sigmoid_f32(100.0), 0x3f7ffff0u, 0x3f800007u);
}

// True value: 1.80485138785e-35.
@expects(true)
fn test_sigmoid_negative_eighty_f32() -> bool {
    return bits_within(sigmoid_f32(-80.0), 0x05bfebb9u, 0x05bfedbcu);
}

// True value: 1.64581143108e-38.
@expects(true)
fn test_sigmoid_negative_eighty_seven_f32() -> bool {
    return bits_within(sigmoid_f32(-87.0), 0x00b33583u, 0x00b3378bu);
}

// True value: 0.00669285092428.
@expects(true)
fn test_sigmoid_negative_five_f32() -> bool {
    return bits_within(sigmoid_f32(-5.0), 0x3bdb4f8fu, 0x3bdb4fd9u);
}

// True value: 4.24835425529e-18.
@expects(true)
fn test_sigmoid_negative_forty_f32() -> bool {
    return bits_within(sigmoid_f32(-40.0), 0x229cbc22u, 0x229cbd02u);
}

// True value: 0.377540668798.
@expects(true)
fn test_sigmoid_negative_half_f32() -> bool {
    return bits_within(sigmoid_f32(-0.5), 0x3ec14cf0u, 0x3ec14d16u);
}

// True value: 0.26894142137.
@expects(true)
fn test_sigmoid_negative_one_f32() -> bool {
    return bits_within(sigmoid_f32(-1.0), 0x3e89b2a2u, 0x3e89b2bfu);
}

// True value: 2.06115361819e-9.
@expects(true)
fn test_sigmoid_negative_twenty_f32() -> bool {
    return bits_within(sigmoid_f32(-20.0), 0x310da3fau, 0x310da46cu);
}

// True value: 0.73105857863.
@expects(true)
fn test_sigmoid_one_f32() -> bool {
    return bits_within(sigmoid_f32(1.0), 0x3f3b2698u, 0x3f3b26b7u);
}

// True value: 0.999999997939.
@expects(true)
fn test_sigmoid_twenty_f32() -> bool {
    return bits_within(sigmoid_f32(20.0), 0x3f7ffff0u, 0x3f800007u);
}

// True value: 0.5.
@expects(true)
fn test_sigmoid_zero_f32() -> bool {
    return bits_within(sigmoid_f32(0.0), 0x3effffe0u, 0x3f000010u);
}

// For large positive `x`, the true result is just below `1`. The accepted
// bits, `0x3f7ffff0u` to `0x3f800007u`, allow absolute error 2^-20.
@expects(vec2<bool>(true))
fn test_sigmoid_saturates_million_and_largest_f32() -> vec2<bool> {
    return vec2(
            bits_within(sigmoid_f32(1000000.0), 0x3f7ffff0u, 0x3f800007u),
            bits_within(sigmoid_f32(f32_from_bits(0x7f7fffffu)), 0x3f7ffff0u, 0x3f800007u),
        );
}

@expects(true)
fn test_sigmoid_tail_eighty_nine_f32() -> bool {
    return in_tail_range(sigmoid_f32(-89.0));
}

@expects(true)
fn test_sigmoid_tail_hundred_f32() -> bool {
    return in_tail_range(sigmoid_f32(-100.0));
}

@expects(true)
fn test_sigmoid_tail_largest_f32_f32() -> bool {
    return in_tail_range(sigmoid_f32(-f32_from_bits(0x7f7fffffu)));
}

@expects(true)
fn test_sigmoid_tail_million_f32() -> bool {
    return in_tail_range(sigmoid_f32(-1000000.0));
}

@expects(true)
fn test_sigmoid_tail_threshold_normal_far_f32() -> bool {
    return in_tail_range(sigmoid_f32(-f32_from_bits(0x42aeac4eu)));
}

@expects(true)
fn test_sigmoid_tail_threshold_normal_near_f32() -> bool {
    return in_tail_range(sigmoid_f32(-f32_from_bits(0x42aeac4fu)));
}

@expects(true)
fn test_sigmoid_tail_threshold_subnormal_far_f32() -> bool {
    return in_tail_range(sigmoid_f32(-f32_from_bits(0x42aeac51u)));
}

@expects(true)
fn test_sigmoid_tail_threshold_subnormal_near_f32() -> bool {
    return in_tail_range(sigmoid_f32(-f32_from_bits(0x42aeac50u)));
}

// `sigmoid(-x) = 1 - sigmoid(x)`. Each side has absolute error at most 2^-20,
// so their sum is within 2^-19 of `1`: bits `0x3f7fffe0u` to `0x3f800010u`.
// The cases above check each side against its true value.
@expects(vec3<bool>(true))
fn test_sigmoid_symmetry_f32() -> vec3<bool> {
    return vec3(
            bits_within(sigmoid_f32(-0.5) + sigmoid_f32(0.5), 0x3f7fffe0u, 0x3f800010u),
            bits_within(sigmoid_f32(-2.0) + sigmoid_f32(2.0), 0x3f7fffe0u, 0x3f800010u),
            bits_within(sigmoid_f32(-5.0) + sigmoid_f32(5.0), 0x3f7fffe0u, 0x3f800010u),
        );
}

// `sigmoid_derivative` cases: (`x`, lowest bits, highest bits, true value).
// Positive and negative inputs share a true value. The positive tails fail
// for `s * (1 - s)`, which gives zero once `sigmoid(x)` rounds to `1`.

// True value: 1.64581143108e-38.
@expects(true)
fn test_sigmoid_derivative_eighty_seven_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(87.0), 0x00b3357du, 0x00b33790u);
}

// True value: 4.24835425529e-18.
@expects(true)
fn test_sigmoid_derivative_forty_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(40.0), 0x229cbc1du, 0x229cbd07u);
}

// True value: 1.80485138785e-35.
@expects(true)
fn test_sigmoid_derivative_negative_eighty_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(-80.0), 0x05bfebb3u, 0x05bfedc2u);
}

// True value: 1.64581143108e-38.
@expects(true)
fn test_sigmoid_derivative_negative_eighty_seven_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(-87.0), 0x00b3357du, 0x00b33790u);
}

// True value: 0.196611933241.
@expects(true)
fn test_sigmoid_derivative_negative_one_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(-1.0), 0x3e495488u, 0x3e4954bfu);
}

// True value: 0.0451766597309.
@expects(true)
fn test_sigmoid_derivative_negative_three_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(-3.0), 0x3d390b0au, 0x3d390b49u);
}

// True value: 2.06115361394e-9.
@expects(true)
fn test_sigmoid_derivative_negative_twenty_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(-20.0), 0x310da3f5u, 0x310da470u);
}

// True value: 0.196611933241.
@expects(true)
fn test_sigmoid_derivative_one_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(1.0), 0x3e495488u, 0x3e4954bfu);
}

// True value: 0.0451766597309.
@expects(true)
fn test_sigmoid_derivative_three_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(3.0), 0x3d390b0au, 0x3d390b49u);
}

// True value: 2.06115361394e-9.
@expects(true)
fn test_sigmoid_derivative_twenty_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(20.0), 0x310da3f5u, 0x310da470u);
}

// True value: 0.25.
@expects(true)
fn test_sigmoid_derivative_zero_f32() -> bool {
    return bits_within(sigmoid_derivative_f32(0.0), 0x3e7fffe0u, 0x3e800010u);
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_eighty_nine_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(89.0)),
            in_tail_range(sigmoid_derivative_f32(-89.0)),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_hundred_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(100.0)),
            in_tail_range(sigmoid_derivative_f32(-100.0)),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_largest_f32_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(f32_from_bits(0x7f7fffffu))),
            in_tail_range(sigmoid_derivative_f32(-f32_from_bits(0x7f7fffffu))),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_million_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(1000000.0)),
            in_tail_range(sigmoid_derivative_f32(-1000000.0)),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_threshold_normal_far_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(f32_from_bits(0x42aeac4eu))),
            in_tail_range(sigmoid_derivative_f32(-f32_from_bits(0x42aeac4eu))),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_threshold_normal_near_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(f32_from_bits(0x42aeac4fu))),
            in_tail_range(sigmoid_derivative_f32(-f32_from_bits(0x42aeac4fu))),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_threshold_subnormal_far_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(f32_from_bits(0x42aeac51u))),
            in_tail_range(sigmoid_derivative_f32(-f32_from_bits(0x42aeac51u))),
        );
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_tail_threshold_subnormal_near_f32() -> vec2<bool> {
    return vec2(
            in_tail_range(sigmoid_derivative_f32(f32_from_bits(0x42aeac50u))),
            in_tail_range(sigmoid_derivative_f32(-f32_from_bits(0x42aeac50u))),
        );
}

// Vector lanes mix both signs and a tail, so a sign branch or formula chosen
// for the whole vector fails some lane. The `sigmoid` lanes also include an
// input whose `exp(x)` overflows. Each lane is a scalar case above:
// (`x`, lowest bits, highest bits).

@expects(vec2<bool>(true))
fn test_sigmoid_mixed_lanes_vec2f() -> vec2<bool> {
    let x = vec2f(-20.0, 1.0);
    let lowest = vec2u(0x310da3fau, 0x3f3b2698u);
    let highest = vec2u(0x310da46cu, 0x3f3b26b7u);
    return bits_within_vec2f(sigmoid_vec2f(x), lowest, highest);
}

@expects(vec2<bool>(true))
fn test_sigmoid_derivative_mixed_lanes_vec2f() -> vec2<bool> {
    let x = vec2f(20.0, -1.0);
    let lowest = vec2u(0x310da3f5u, 0x3e495488u);
    let highest = vec2u(0x310da470u, 0x3e4954bfu);
    return bits_within_vec2f(sigmoid_derivative_vec2f(x), lowest, highest);
}

@expects(vec3<bool>(true))
fn test_sigmoid_mixed_lanes_vec3f() -> vec3<bool> {
    let x = vec3f(-20.0, 1.0, 89.0);
    let lowest = vec3u(0x310da3fau, 0x3f3b2698u, 0x3f7ffff0u);
    let highest = vec3u(0x310da46cu, 0x3f3b26b7u, 0x3f800007u);
    return bits_within_vec3f(sigmoid_vec3f(x), lowest, highest);
}

@expects(vec3<bool>(true))
fn test_sigmoid_derivative_mixed_lanes_vec3f() -> vec3<bool> {
    let x = vec3f(20.0, -1.0, -87.0);
    let lowest = vec3u(0x310da3f5u, 0x3e495488u, 0x00b3357du);
    let highest = vec3u(0x310da470u, 0x3e4954bfu, 0x00b33790u);
    return bits_within_vec3f(sigmoid_derivative_vec3f(x), lowest, highest);
}

@expects(vec4<bool>(true))
fn test_sigmoid_mixed_lanes_vec4f() -> vec4<bool> {
    let x = vec4f(-20.0, 1.0, 89.0, -5.0);
    let lowest = vec4u(0x310da3fau, 0x3f3b2698u, 0x3f7ffff0u, 0x3bdb4f8fu);
    let highest = vec4u(0x310da46cu, 0x3f3b26b7u, 0x3f800007u, 0x3bdb4fd9u);
    return bits_within_vec4f(sigmoid_vec4f(x), lowest, highest);
}

@expects(vec4<bool>(true))
fn test_sigmoid_derivative_mixed_lanes_vec4f() -> vec4<bool> {
    let x = vec4f(20.0, -1.0, -87.0, 3.0);
    let lowest = vec4u(0x310da3f5u, 0x3e495488u, 0x00b3357du, 0x3d390b0au);
    let highest = vec4u(0x310da470u, 0x3e4954bfu, 0x00b33790u, 0x3d390b49u);
    return bits_within_vec4f(sigmoid_derivative_vec4f(x), lowest, highest);
}
