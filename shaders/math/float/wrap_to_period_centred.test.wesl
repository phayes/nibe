// Generated from src/shaders/math/float/wrap_to_period_centred.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::periodic::wrap_to_period_f32;

import nibe_gpu::math::float::periodic::wrap_to_period_centred_f32;
import nibe_gpu::bits::float::ordered::encode_ordered_f32;

import nibe_gpu::math::float::periodic::wrap_to_period_centred_vec2f;
import nibe_gpu::bits::float::ordered::encode_ordered_vec2f;

import nibe_gpu::math::float::periodic::wrap_to_period_centred_vec3f;
import nibe_gpu::bits::float::ordered::encode_ordered_vec3f;

import nibe_gpu::math::float::periodic::wrap_to_period_centred_vec4f;
import nibe_gpu::bits::float::ordered::encode_ordered_vec4f;

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec4f(value: vec4f, low: vec4f, high: vec4f) -> bool {
    let key = encode_ordered_vec4f(value);
    return all(key >= encode_ordered_vec4f(low)) && all(key <= encode_ordered_vec4f(high));
}

// Setup writes four values followed by their four periods as `f32` bit
// patterns. Reading them in a separate dispatch makes the shader compute
// the results at run time.
@group(1) @binding(0)
var<storage, read_write> inputs: array<u32>;

fn stored(i: u32) -> f32 {
    return bitcast<f32>(inputs[i]);
}

// Each row gives the input, its period and the exact result calculated
// with fractions. Even the largest allowed division error leaves the same
// multiple closest to each input in these two groups.
//
// The third example turns from 350 degrees to 10 degrees in just 20 degrees.

// Whole cycles leave a step of zero. The first two rows cover -2 cycles
// (-0.2 with a period of 0.1) and 4 cycles (2.8 with a period of 0.7).
//
// When a decimal literal falls between two `f32` values, WGSL may round it
// up or down. The bit patterns here and below fix the stored values so
// these two steps remain exact multiples of their periods.

// Steps up to 0.4999 periods in either direction must stay unchanged.
// Even a tiny rounding error can add up over many steps. For example,
// adding a period of 64 to the first step can lose the 2^-20 part of
// `-(2^-10 + 2^-20)`.
//
// The second step is -2^-33 with a period of 0.1. Every step here is exact
// in `f32`, so its decimal literal can't round.

// After about 2^18 cycles, check that the remaining step has the
// correct size and direction.

// Check the small offsets on both sides of a large multiple.

// The centred remainder is the step left after subtracting the nearest
// multiple of the period. For both groups below, calculate it exactly
// from the stored `f32` inputs. Allow for rounding by accepting results
// up to `2^-23 * (|value| + 3 * period)` away on either side.
//
// Each row gives the value, period and inclusive limits for the result.
// In approximate decimals, the `general` cases are
//
// - 12345.678 with period 10 gives -4.323740 to -4.320791.
// - -12345.678 with period 10 gives 4.320791 to 4.323740.
// - -54321.5 with period 0.7 gives -0.1074009 to -0.0944493.
// - 1000000.1 with period 360 gives -79.99432 to -79.75568.

// The first two cases wrap angles in radians. One full turn is about
// 6.2831855 radians. The same error allowance applies to all four cases.
//
// Approximate inputs and accepted ranges
//
// - 100 with period 6.2831855 gives -0.5309818 to -0.5309536.
// - -100 with period 6.2831855 gives 0.5309536 to 0.5309818.
// - -7.3 with period 2.5 gives 0.1999981 to 0.2000015.
// - 0.77 with period 0.1 gives -0.03000015 to -0.02999991.

// Each row gives the input, its period and the expected distance from
// zero. At exactly half a cycle, both directions are equally short.

// Store the `beside_multiple` inputs first, then their periods in the same order.
fn store_beside_multiple() {
    inputs[0] = bitcast<u32>(f32(10000001.0));
    inputs[4] = bitcast<u32>(f32(1000.0));

    inputs[1] = bitcast<u32>(f32(9999999.0));
    inputs[5] = bitcast<u32>(f32(1000.0));

    inputs[2] = bitcast<u32>(f32(-8388721.0));
    inputs[6] = bitcast<u32>(f32(360.0));

    inputs[3] = bitcast<u32>(f32(9765.6240234375));
    inputs[7] = bitcast<u32>(f32(0.9765625));
}

// Store the `far` inputs first, then their periods in the same order.
fn store_far() {
    inputs[0] = bitcast<u32>(f32(262143.75));
    inputs[4] = bitcast<u32>(f32(1.0));

    inputs[1] = bitcast<u32>(f32(-262143.75));
    inputs[5] = bitcast<u32>(f32(1.0));

    inputs[2] = bitcast<u32>(f32(1835007.0));
    inputs[6] = bitcast<u32>(f32(7.0));

    inputs[3] = bitcast<u32>(f32(-1835006.0));
    inputs[7] = bitcast<u32>(f32(7.0));
}

// Store the `multiples` inputs first, then their periods in the same order.
fn store_multiples() {
    inputs[0] = bitcast<u32>(f32(bitcast<f32>(0xbe4ccccdu)));
    inputs[4] = bitcast<u32>(f32(bitcast<f32>(0x3dcccccdu)));

    inputs[1] = bitcast<u32>(f32(bitcast<f32>(0x40333333u)));
    inputs[5] = bitcast<u32>(f32(bitcast<f32>(0x3f333333u)));

    inputs[2] = bitcast<u32>(f32(21.0));
    inputs[6] = bitcast<u32>(f32(7.0));

    inputs[3] = bitcast<u32>(f32(-7340032.0));
    inputs[7] = bitcast<u32>(f32(7.0));
}

// Store the `negated` inputs first, then their periods in the same order.
fn store_negated() {
    inputs[0] = bitcast<u32>(f32(-23.0));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(-27.0));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(340.0));
    inputs[6] = bitcast<u32>(f32(360.0));

    inputs[3] = bitcast<u32>(f32(8.25));
    inputs[7] = bitcast<u32>(f32(2.5));
}

// Store the `ordinary` inputs first, then their periods in the same order.
fn store_ordinary() {
    inputs[0] = bitcast<u32>(f32(23.0));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(27.0));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(-340.0));
    inputs[6] = bitcast<u32>(f32(360.0));

    inputs[3] = bitcast<u32>(f32(-8.25));
    inputs[7] = bitcast<u32>(f32(2.5));
}

// Store the `unchanged` inputs first, then their periods in the same order.
fn store_unchanged() {
    inputs[0] = bitcast<u32>(f32(-0.00097751617431640625));
    inputs[4] = bitcast<u32>(f32(64.0));

    inputs[1] = bitcast<u32>(f32(-1.16415321826934814453125e-10));
    inputs[5] = bitcast<u32>(f32(bitcast<f32>(0x3dcccccdu)));

    inputs[2] = bitcast<u32>(f32(0.499755859375));
    inputs[6] = bitcast<u32>(f32(1.0));

    inputs[3] = bitcast<u32>(f32(-179.953125));
    inputs[7] = bitcast<u32>(f32(360.0));
}

// Store the `decimal` inputs first, then their periods in the same order.
fn store_decimal() {
    inputs[0] = bitcast<u32>(f32(100.0));
    inputs[4] = bitcast<u32>(f32(bitcast<f32>(0x40c90fdbu)));

    inputs[1] = bitcast<u32>(f32(-100.0));
    inputs[5] = bitcast<u32>(f32(bitcast<f32>(0x40c90fdbu)));

    inputs[2] = bitcast<u32>(f32(bitcast<f32>(0xc0e9999au)));
    inputs[6] = bitcast<u32>(f32(2.5));

    inputs[3] = bitcast<u32>(f32(bitcast<f32>(0x3f451eb8u)));
    inputs[7] = bitcast<u32>(f32(bitcast<f32>(0x3dcccccdu)));
}

// Store the `general` inputs first, then their periods in the same order.
fn store_general() {
    inputs[0] = bitcast<u32>(f32(bitcast<f32>(0x4640e6b6u)));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(bitcast<f32>(0xc640e6b6u)));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(-54321.5));
    inputs[6] = bitcast<u32>(f32(bitcast<f32>(0x3f333333u)));

    inputs[3] = bitcast<u32>(f32(bitcast<f32>(0x49742402u)));
    inputs[7] = bitcast<u32>(f32(360.0));
}

// Store the `halfway` inputs first, then their periods in the same order.
fn store_halfway() {
    inputs[0] = bitcast<u32>(f32(5.0));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(-15.0));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(1.25));
    inputs[6] = bitcast<u32>(f32(2.5));

    inputs[3] = bitcast<u32>(f32(-540.0));
    inputs[7] = bitcast<u32>(f32(360.0));
}

@expects(f32(1.0))
fn test_wrap_to_period_centred_beside_multiple_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(10000001.0), f32(1000.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@expects(f32(-0.25))
fn test_wrap_to_period_centred_far_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(262143.75), f32(1.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-0.25))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@expects(f32(0.0))
fn test_wrap_to_period_centred_multiples_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(
            f32(bitcast<f32>(0xbe4ccccdu)),
            f32(bitcast<f32>(0x3dcccccdu)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@expects(f32(-3.0))
fn test_wrap_to_period_centred_negated_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(-23.0), f32(10.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-3.0))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@expects(f32(3.0))
fn test_wrap_to_period_centred_ordinary_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(23.0), f32(10.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(3.0))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@expects(f32(-0.00097751617431640625))
fn test_wrap_to_period_centred_unchanged_constant_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(-0.00097751617431640625), f32(64.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-0.00097751617431640625))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_f32_0() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u)));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_f32_0() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u))),
            f32(bitcast<f32>(0xbf07ee6cu)),
            f32(bitcast<f32>(0xbf07ec94u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_f32_0() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u))),
            f32(bitcast<f32>(0xc08a5c13u)),
            f32(bitcast<f32>(0xc08a43ecu)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(f32(5.0))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_f32_0() -> f32 {
    let bits = bitcast<u32>(wrap_to_period_centred_f32(f32(stored(0u)), f32(stored(4u))));
    return bitcast<f32>(bits & u32(0x7fffffffu));
}

@expects(f32(-1.0))
fn test_wrap_to_period_centred_beside_multiple_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(9999999.0), f32(1000.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@expects(f32(0.25))
fn test_wrap_to_period_centred_far_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(-262143.75), f32(1.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.25))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@expects(f32(0.0))
fn test_wrap_to_period_centred_multiples_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(
            f32(bitcast<f32>(0x40333333u)),
            f32(bitcast<f32>(0x3f333333u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@expects(f32(3.0))
fn test_wrap_to_period_centred_negated_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(-27.0), f32(10.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(3.0))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@expects(f32(-3.0))
fn test_wrap_to_period_centred_ordinary_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(27.0), f32(10.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-3.0))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@expects(f32(-1.16415321826934814453125e-10))
fn test_wrap_to_period_centred_unchanged_constant_f32_1() -> f32 {
    return wrap_to_period_centred_f32(
            f32(-1.16415321826934814453125e-10),
            f32(bitcast<f32>(0x3dcccccdu)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(f32(-1.16415321826934814453125e-10))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_f32_1() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u)));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_f32_1() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u))),
            f32(bitcast<f32>(0x3f07ec94u)),
            f32(bitcast<f32>(0x3f07ee6cu)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_f32_1() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u))),
            f32(bitcast<f32>(0x408a43ecu)),
            f32(bitcast<f32>(0x408a5c13u)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(f32(5.0))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_f32_1() -> f32 {
    let bits = bitcast<u32>(wrap_to_period_centred_f32(f32(stored(1u)), f32(stored(5u))));
    return bitcast<f32>(bits & u32(0x7fffffffu));
}

@expects(f32(-1.0))
fn test_wrap_to_period_centred_beside_multiple_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(-8388721.0), f32(360.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@expects(f32(-1.0))
fn test_wrap_to_period_centred_far_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(1835007.0), f32(7.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-1.0))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@expects(f32(0.0))
fn test_wrap_to_period_centred_multiples_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(21.0), f32(7.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@expects(f32(-20.0))
fn test_wrap_to_period_centred_negated_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(340.0), f32(360.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-20.0))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@expects(f32(20.0))
fn test_wrap_to_period_centred_ordinary_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(-340.0), f32(360.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(20.0))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@expects(f32(0.499755859375))
fn test_wrap_to_period_centred_unchanged_constant_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(0.499755859375), f32(1.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.499755859375))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_f32_2() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u)));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_f32_2() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u))),
            f32(bitcast<f32>(0x3e4ccc4eu)),
            f32(bitcast<f32>(0x3e4ccd31u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_f32_2() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u))),
            f32(bitcast<f32>(0xbddbf500u)),
            f32(bitcast<f32>(0xbdc16ea3u)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(f32(1.25))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_f32_2() -> f32 {
    let bits = bitcast<u32>(wrap_to_period_centred_f32(f32(stored(2u)), f32(stored(6u))));
    return bitcast<f32>(bits & u32(0x7fffffffu));
}

@expects(f32(-0.0009765625))
fn test_wrap_to_period_centred_beside_multiple_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(9765.6240234375), f32(0.9765625));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-0.0009765625))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@expects(f32(2.0))
fn test_wrap_to_period_centred_far_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(-1835006.0), f32(7.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(2.0))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@expects(f32(0.0))
fn test_wrap_to_period_centred_multiples_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(-7340032.0), f32(7.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@expects(f32(0.75))
fn test_wrap_to_period_centred_negated_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(8.25), f32(2.5));
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.75))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@expects(f32(-0.75))
fn test_wrap_to_period_centred_ordinary_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(-8.25), f32(2.5));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-0.75))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@expects(f32(-179.953125))
fn test_wrap_to_period_centred_unchanged_constant_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(-179.953125), f32(360.0));
}

@buffer(inputs, 8u, 0u)
@expects(f32(-179.953125))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_f32_3() -> f32 {
    return wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u)));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_f32_3() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u))),
            f32(bitcast<f32>(0xbcf5c2dfu)),
            f32(bitcast<f32>(0xbcf5c260u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_f32_3() -> bool {
    return within(
            wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u))),
            f32(bitcast<f32>(0xc29ffd18u)),
            f32(bitcast<f32>(0xc29f82e8u)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(f32(180.0))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_f32_3() -> f32 {
    let bits = bitcast<u32>(wrap_to_period_centred_f32(f32(stored(3u)), f32(stored(7u))));
    return bitcast<f32>(bits & u32(0x7fffffffu));
}

@expects(vec2f(1.0, -1.0))
fn test_wrap_to_period_centred_beside_multiple_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(vec2f(10000001.0, 9999999.0), vec2f(1000.0, 1000.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(1.0, -1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@expects(vec2f(-0.25, 0.25))
fn test_wrap_to_period_centred_far_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(vec2f(262143.75, -262143.75), vec2f(1.0, 1.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(-0.25, 0.25))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@expects(vec2f(0.0, 0.0))
fn test_wrap_to_period_centred_multiples_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(bitcast<f32>(0xbe4ccccdu), bitcast<f32>(0x40333333u)),
            vec2f(bitcast<f32>(0x3dcccccdu), bitcast<f32>(0x3f333333u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@expects(vec2f(-3.0, 3.0))
fn test_wrap_to_period_centred_negated_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(vec2f(-23.0, -27.0), vec2f(10.0, 10.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(-3.0, 3.0))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@expects(vec2f(3.0, -3.0))
fn test_wrap_to_period_centred_ordinary_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(vec2f(23.0, 27.0), vec2f(10.0, 10.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(3.0, -3.0))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@expects(vec2f(-0.00097751617431640625, -1.16415321826934814453125e-10))
fn test_wrap_to_period_centred_unchanged_constant_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(-0.00097751617431640625, -1.16415321826934814453125e-10),
            vec2f(64.0, bitcast<f32>(0x3dcccccdu)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(-0.00097751617431640625, -1.16415321826934814453125e-10))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_vec2f() -> vec2f {
    return wrap_to_period_centred_vec2f(
            vec2f(stored(0u), stored(1u)),
            vec2f(stored(4u), stored(5u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_centred_vec2f(
                vec2f(stored(0u), stored(1u)),
                vec2f(stored(4u), stored(5u)),
            ),
            vec2f(bitcast<f32>(0xbf07ee6cu), bitcast<f32>(0x3f07ec94u)),
            vec2f(bitcast<f32>(0xbf07ec94u), bitcast<f32>(0x3f07ee6cu)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_centred_vec2f(
                vec2f(stored(0u), stored(1u)),
                vec2f(stored(4u), stored(5u)),
            ),
            vec2f(bitcast<f32>(0xc08a5c13u), bitcast<f32>(0x408a43ecu)),
            vec2f(bitcast<f32>(0xc08a43ecu), bitcast<f32>(0x408a5c13u)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(vec2f(5.0, 5.0))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_vec2f() -> vec2f {
    let bits = bitcast<vec2u>(
            wrap_to_period_centred_vec2f(
                vec2f(stored(0u), stored(1u)),
                vec2f(stored(4u), stored(5u)),
            ),
        );
    return bitcast<vec2f>(bits & vec2u(0x7fffffffu));
}

@expects(vec3f(1.0, -1.0, -1.0))
fn test_wrap_to_period_centred_beside_multiple_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(10000001.0, 9999999.0, -8388721.0),
            vec3f(1000.0, 1000.0, 360.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(1.0, -1.0, -1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(-0.25, 0.25, -1.0))
fn test_wrap_to_period_centred_far_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(262143.75, -262143.75, 1835007.0),
            vec3f(1.0, 1.0, 7.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(-0.25, 0.25, -1.0))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(0.0, 0.0, 0.0))
fn test_wrap_to_period_centred_multiples_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(bitcast<f32>(0xbe4ccccdu), bitcast<f32>(0x40333333u), 21.0),
            vec3f(bitcast<f32>(0x3dcccccdu), bitcast<f32>(0x3f333333u), 7.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(0.0, 0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(-3.0, 3.0, -20.0))
fn test_wrap_to_period_centred_negated_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(vec3f(-23.0, -27.0, 340.0), vec3f(10.0, 10.0, 360.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(-3.0, 3.0, -20.0))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(3.0, -3.0, 20.0))
fn test_wrap_to_period_centred_ordinary_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(vec3f(23.0, 27.0, -340.0), vec3f(10.0, 10.0, 360.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(3.0, -3.0, 20.0))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(-0.00097751617431640625, -1.16415321826934814453125e-10, 0.499755859375))
fn test_wrap_to_period_centred_unchanged_constant_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(-0.00097751617431640625, -1.16415321826934814453125e-10, 0.499755859375),
            vec3f(64.0, bitcast<f32>(0x3dcccccdu), 1.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(-0.00097751617431640625, -1.16415321826934814453125e-10, 0.499755859375))
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_vec3f() -> vec3f {
    return wrap_to_period_centred_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_centred_vec3f(
                vec3f(stored(0u), stored(1u), stored(2u)),
                vec3f(stored(4u), stored(5u), stored(6u)),
            ),
            vec3f(bitcast<f32>(0xbf07ee6cu), bitcast<f32>(0x3f07ec94u), bitcast<f32>(0x3e4ccc4eu)),
            vec3f(bitcast<f32>(0xbf07ec94u), bitcast<f32>(0x3f07ee6cu), bitcast<f32>(0x3e4ccd31u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_centred_vec3f(
                vec3f(stored(0u), stored(1u), stored(2u)),
                vec3f(stored(4u), stored(5u), stored(6u)),
            ),
            vec3f(bitcast<f32>(0xc08a5c13u), bitcast<f32>(0x408a43ecu), bitcast<f32>(0xbddbf500u)),
            vec3f(bitcast<f32>(0xc08a43ecu), bitcast<f32>(0x408a5c13u), bitcast<f32>(0xbdc16ea3u)),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(vec3f(5.0, 5.0, 1.25))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_vec3f() -> vec3f {
    let bits = bitcast<vec3u>(
            wrap_to_period_centred_vec3f(
                vec3f(stored(0u), stored(1u), stored(2u)),
                vec3f(stored(4u), stored(5u), stored(6u)),
            ),
        );
    return bitcast<vec3f>(bits & vec3u(0x7fffffffu));
}

@expects(vec4f(1.0, -1.0, -1.0, -0.0009765625))
fn test_wrap_to_period_centred_beside_multiple_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(10000001.0, 9999999.0, -8388721.0, 9765.6240234375),
            vec4f(1000.0, 1000.0, 360.0, 0.9765625),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(1.0, -1.0, -1.0, -0.0009765625))
@setup(store_beside_multiple)
fn test_wrap_to_period_centred_beside_multiple_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(-0.25, 0.25, -1.0, 2.0))
fn test_wrap_to_period_centred_far_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(262143.75, -262143.75, 1835007.0, -1835006.0),
            vec4f(1.0, 1.0, 7.0, 7.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(-0.25, 0.25, -1.0, 2.0))
@setup(store_far)
fn test_wrap_to_period_centred_far_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(0.0, 0.0, 0.0, 0.0))
fn test_wrap_to_period_centred_multiples_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(bitcast<f32>(0xbe4ccccdu), bitcast<f32>(0x40333333u), 21.0, -7340032.0),
            vec4f(bitcast<f32>(0x3dcccccdu), bitcast<f32>(0x3f333333u), 7.0, 7.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(0.0, 0.0, 0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_centred_multiples_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(-3.0, 3.0, -20.0, 0.75))
fn test_wrap_to_period_centred_negated_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(-23.0, -27.0, 340.0, 8.25),
            vec4f(10.0, 10.0, 360.0, 2.5),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(-3.0, 3.0, -20.0, 0.75))
@setup(store_negated)
fn test_wrap_to_period_centred_negated_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(3.0, -3.0, 20.0, -0.75))
fn test_wrap_to_period_centred_ordinary_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(23.0, 27.0, -340.0, -8.25),
            vec4f(10.0, 10.0, 360.0, 2.5),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(3.0, -3.0, 20.0, -0.75))
@setup(store_ordinary)
fn test_wrap_to_period_centred_ordinary_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(
    vec4f(-0.00097751617431640625, -1.16415321826934814453125e-10, 0.499755859375, -179.953125),
)
fn test_wrap_to_period_centred_unchanged_constant_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(
                -0.00097751617431640625,
                -1.16415321826934814453125e-10,
                0.499755859375,
                -179.953125,
            ),
            vec4f(64.0, bitcast<f32>(0x3dcccccdu), 1.0, 360.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(
    vec4f(-0.00097751617431640625, -1.16415321826934814453125e-10, 0.499755859375, -179.953125),
)
@setup(store_unchanged)
fn test_wrap_to_period_centred_unchanged_buffer_vec4f() -> vec4f {
    return wrap_to_period_centred_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_centred_decimal_buffer_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_centred_vec4f(
                vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
                vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
            ),
            vec4f(
                bitcast<f32>(0xbf07ee6cu),
                bitcast<f32>(0x3f07ec94u),
                bitcast<f32>(0x3e4ccc4eu),
                bitcast<f32>(0xbcf5c2dfu),
            ),
            vec4f(
                bitcast<f32>(0xbf07ec94u),
                bitcast<f32>(0x3f07ee6cu),
                bitcast<f32>(0x3e4ccd31u),
                bitcast<f32>(0xbcf5c260u),
            ),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_centred_general_buffer_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_centred_vec4f(
                vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
                vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
            ),
            vec4f(
                bitcast<f32>(0xc08a5c13u),
                bitcast<f32>(0x408a43ecu),
                bitcast<f32>(0xbddbf500u),
                bitcast<f32>(0xc29ffd18u),
            ),
            vec4f(
                bitcast<f32>(0xc08a43ecu),
                bitcast<f32>(0x408a5c13u),
                bitcast<f32>(0xbdc16ea3u),
                bitcast<f32>(0xc29f82e8u),
            ),
        );
}

// Ignore only the sign. The distance must be exactly half a period.
@buffer(inputs, 8u, 0u)
@expects(vec4f(5.0, 5.0, 1.25, 180.0))
@setup(store_halfway)
fn test_wrap_to_period_centred_halfway_buffer_vec4f() -> vec4f {
    let bits = bitcast<vec4u>(
            wrap_to_period_centred_vec4f(
                vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
                vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
            ),
        );
    return bitcast<vec4f>(bits & vec4u(0x7fffffffu));
}

// Mix the bits of consecutive indices to generate varied, repeatable inputs.
fn mixed(n: u32) -> u32 {
    var bits = n * 0x9e3779b9u;
    bits = (bits ^ (bits >> 16u)) * 0x85ebca6bu;
    bits = (bits ^ (bits >> 13u)) * 0xc2b2ae35u;
    return bits ^ (bits >> 16u);
}

// For these integer inputs, wrapping must remove a whole number of
// periods and leave an integer. The result may exceed half a period
// in either direction by at most `5 * 2^-23 * (|value| + period)`.
//
// First reject results more than one period from zero so integer
// overflow cannot hide a wrong result. Comparing the bits also rejects
// NaN (not a number) and infinity. Doubling both the excess and the
// allowance lets us check odd periods without rounding half a period.
@expects(0u)
fn test_wrap_to_period_centred_integers(lane: u32) -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 256u; i++) {
        let bits = mixed(lane * 256u + i);
        let period = i32(bits & 1023u) + 9i;
        let value = (i32(mixed(bits) >> 8u) - 8388608i) >> (i % 12u);

        let wrapped = wrap_to_period_centred_f32(f32(value), f32(period));
        let size_bits = bitcast<u32>(wrapped) & 0x7fffffffu;
        if size_bits > bitcast<u32>(f32(period)) {
            failures++;
            continue;
        }

        let result = i32(wrapped);
        let whole = f32(result) == wrapped;
        let whole_periods = (value - result) % period == 0i;
        let excess = 2i * abs(result) - period;
        let allowed = (10i * (abs(value) + period)) >> 23u;
        failures += u32(!(whole && whole_periods && excess <= allowed));
    }
    return failures;
}

// Try both signs with steps ranging from about 2^-41 to 2^-2 periods.
// Even the smallest step must keep every bit.
@expects(0u)
fn test_wrap_to_period_centred_small_values_unchanged(lane: u32) -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 256u; i++) {
        let bits = mixed(lane * 256u + i);
        let more_bits = mixed(bits);
        let period_bits = ((119u + (more_bits >> 23u) % 16u) << 23u) | (more_bits & 0x7fffffu);
        let value_exponent = (period_bits >> 23u) - 3u - i % 38u;
        let value_bits = (bits & 0x807fffffu) | (value_exponent << 23u);
        let wrapped = wrap_to_period_centred_f32(
                bitcast<f32>(value_bits),
                bitcast<f32>(period_bits),
            );
        failures += u32(bitcast<u32>(wrapped) != value_bits);
    }
    return failures;
}

// Pair each period with an exact multiple of either sign. For periods
// 1 through 2048, use integer multipliers from 1 through 4096. For the
// other 2048 periods, use powers of two so scaling introduces no rounding.
fn store_multiples_sweep() {
    for(var i = 0u; i < 2048u; i++) {
        let bits = mixed(i);
        let sign = bits & 0x80000000u;
        let count = (bits & 4095u) + 1u;
        inputs[2u * i] = sign | bitcast<u32>(f32((i + 1u) * count));
        inputs[2u * i + 1u] = bitcast<u32>(f32(i + 1u));

        // Raise the exponent by `i % 16` to scale by 1, 2, 4, …, 32768.
        let period_bits = ((119u + (bits >> 23u) % 16u) << 23u) | (bits & 0x7fffffu);
        inputs[2u * i + 4096u] = sign | (period_bits + ((i % 16u) << 23u));
        inputs[2u * i + 4097u] = period_bits;
    }
}

// Accept positive or negative zero for every exact multiple.
@buffer(inputs, 8192u, 0u)
@expects(0u)
@setup(store_multiples_sweep)
fn test_wrap_to_period_centred_multiples_sweep() -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let wrapped = wrap_to_period_centred_f32(stored(2u * i), stored(2u * i + 1u));
        failures += u32((bitcast<u32>(wrapped) & 0x7fffffffu) != 0u);
    }
    return failures;
}

// Follow the module example by shortening the step before adding it.
fn move_position(position: f32, movement: f32, period: f32) -> f32 {
    let step = wrap_to_period_centred_f32(movement, period);
    return wrap_to_period_f32(position + step, period);
}

// The shortest step from `start` must land exactly on `end` after wrapping.
// Whole numbers and periods up to 2^19 keep every sum exact.
//
// For odd periods, halfway falls midway between two whole numbers.
// At this limit, division error is too small to make the longer way look
// shorter. WGSL allows 2.5 ULP of error in division, and the compiler
// may multiply by a rounded reciprocal instead.
//
// Compare bits to keep the compiler from simplifying away the round trip.
@expects(0u)
fn test_wrap_to_period_centred_round_trip(lane: u32) -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 256u; i++) {
        let bits = mixed(lane * 256u + i);
        let period = (bits & 0x7ffffu) + 1u;
        let start = mixed(bits) % period;
        let end = mixed(bits + 1u) % period;

        // At exactly half a period, either direction is shortest.
        let step = wrap_to_period_centred_f32(f32(end) - f32(start), f32(period));
        let size_bits = bitcast<u32>(step) & 0x7fffffffu;
        let shortest = size_bits <= bitcast<u32>(0.5 * f32(period));

        // Accept either sign of zero when `end` is zero.
        let reached = bitcast<u32>(wrap_to_period_f32(f32(start) + step, f32(period)));
        let negative_zero = end == 0u && reached == 0x80000000u;
        let arrived = reached == bitcast<u32>(f32(end)) || negative_zero;
        failures += u32(!(shortest && arrived));
    }
    return failures;
}

// Start at 1 and take 512 steps of `-(2^-10 + 2^-20)` on a cycle of 64.
// Every position fits exactly in an `f32`. Losing the smaller term on each
// step would leave the position at 0.5 instead of 0.49951171875.
@buffer(inputs, array(0x3f800000u, 0xba802000u, 0x42800000u))
@expects(0.49951171875)
fn test_wrap_to_period_centred_small_negative_steps() -> f32 {
    var position = stored(0u);
    for(var i = 0u; i < 512u; i++) {
        position = move_position(position, stored(1u), stored(2u));
    }
    return position;
}

// Moving backwards by `640 + 2^-10` skips ten full cycles of 64 and
// leaves a backward step of 2^-10 from the starting position of 1.
@buffer(inputs, array(0x3f800000u, 0xc4200010u, 0x42800000u))
@expects(0.9990234375)
fn test_wrap_to_period_centred_long_movement() -> f32 {
    return move_position(stored(0u), stored(1u), stored(2u));
}
