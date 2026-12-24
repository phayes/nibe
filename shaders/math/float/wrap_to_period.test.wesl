// Generated from src/shaders/math/float/wrap_to_period.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::periodic::wrap_to_period_f32;
import nibe_gpu::bits::float::ordered::encode_ordered_f32;

import nibe_gpu::math::float::periodic::wrap_to_period_vec2f;
import nibe_gpu::bits::float::ordered::encode_ordered_vec2f;

import nibe_gpu::math::float::periodic::wrap_to_period_vec3f;
import nibe_gpu::bits::float::ordered::encode_ordered_vec3f;

import nibe_gpu::math::float::periodic::wrap_to_period_vec4f;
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

// Each row gives one component's value, period and exact expected result.
// The expected results were calculated with rational arithmetic.
//
// These examples wrap positive and negative values by whole and fractional
// periods.

// Exact multiples must wrap to zero even if division rounds the quotient
// slightly below a whole number.

// These values remain exact multiples of their periods after conversion
// to `f32`, even for decimal periods such as `0.1` and `0.7`.

// Adding the period to these negative values can round up to the period
// itself. The expected result is the largest `f32` below it.

// Values near zero, half a period and the upper limit must stay unchanged.
// Near half a period, subtracting and adding back a period can lose a bit.

// Check values at and just inside the accuracy limit of 2^20 periods.

// The next two groups use the `f32` immediately above or below a multiple.
// Just above it, the result should be near zero. Just below it, the result
// should be near `period`. Every evaluation order gives the exact answer.

// Each row lists `value`, `period` and the lowest and highest results we
// accept. We calculated the exact remainder of the `f32` inputs using
// fractions, then allowed `2^-22 * (|value| + 2 * period)` on either side.

// Wrap angles by one turn in radians and fractions by decimal periods.

// Write the `beside_multiple` values and periods in matching order.
fn store_beside_multiple() {
    inputs[0] = bitcast<u32>(f32(10000001.0));
    inputs[4] = bitcast<u32>(f32(1000.0));

    inputs[1] = bitcast<u32>(f32(9999999.0));
    inputs[5] = bitcast<u32>(f32(1000.0));

    inputs[2] = bitcast<u32>(f32(-12285001.0));
    inputs[6] = bitcast<u32>(f32(4095.0));

    inputs[3] = bitcast<u32>(f32(-12284999.0));
    inputs[7] = bitcast<u32>(f32(4095.0));
}

// Write the `beside_multiple_mixed` values and periods in matching order.
fn store_beside_multiple_mixed() {
    inputs[0] = bitcast<u32>(f32(8388721.0));
    inputs[4] = bitcast<u32>(f32(360.0));

    inputs[1] = bitcast<u32>(f32(-8388721.0));
    inputs[5] = bitcast<u32>(f32(360.0));

    inputs[2] = bitcast<u32>(f32(9765.6259765625));
    inputs[6] = bitcast<u32>(f32(0.9765625));

    inputs[3] = bitcast<u32>(f32(9765.6240234375));
    inputs[7] = bitcast<u32>(f32(0.9765625));
}

// Write the `far` values and periods in matching order.
fn store_far() {
    inputs[0] = bitcast<u32>(f32(1048575.5));
    inputs[4] = bitcast<u32>(f32(1.0));

    inputs[1] = bitcast<u32>(f32(-1048575.75));
    inputs[5] = bitcast<u32>(f32(1.0));

    inputs[2] = bitcast<u32>(f32(7340032.0));
    inputs[6] = bitcast<u32>(f32(7.0));

    inputs[3] = bitcast<u32>(f32(-7340031.0));
    inputs[7] = bitcast<u32>(f32(7.0));
}

// Write the `in_range` values and periods in matching order.
fn store_in_range() {
    inputs[0] = bitcast<u32>(f32(1e-10));
    inputs[4] = bitcast<u32>(f32(64.0));

    inputs[1] = bitcast<u32>(f32(0.49999997));
    inputs[5] = bitcast<u32>(f32(1.0));

    inputs[2] = bitcast<u32>(f32(0.35000002));
    inputs[6] = bitcast<u32>(f32(0.7));

    inputs[3] = bitcast<u32>(f32(359.99997));
    inputs[7] = bitcast<u32>(f32(360.0));
}

// Write the `multiples` values and periods in matching order.
fn store_multiples() {
    inputs[0] = bitcast<u32>(f32(0.1));
    inputs[4] = bitcast<u32>(f32(0.1));

    inputs[1] = bitcast<u32>(f32(-0.2));
    inputs[5] = bitcast<u32>(f32(0.1));

    inputs[2] = bitcast<u32>(f32(2.8));
    inputs[6] = bitcast<u32>(f32(0.7));

    inputs[3] = bitcast<u32>(f32(-360.0));
    inputs[7] = bitcast<u32>(f32(360.0));
}

// Write the `ordinary` values and periods in matching order.
fn store_ordinary() {
    inputs[0] = bitcast<u32>(f32(23.0));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(-1.0));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(-0.75));
    inputs[6] = bitcast<u32>(f32(1.0));

    inputs[3] = bitcast<u32>(f32(8.75));
    inputs[7] = bitcast<u32>(f32(2.5));
}

// Write the `tiny_negative` values and periods in matching order.
fn store_tiny_negative() {
    inputs[0] = bitcast<u32>(f32(-1e-10));
    inputs[4] = bitcast<u32>(f32(1.0));

    inputs[1] = bitcast<u32>(f32(-1e-10));
    inputs[5] = bitcast<u32>(f32(64.0));

    inputs[2] = bitcast<u32>(f32(-1e-12));
    inputs[6] = bitcast<u32>(f32(0.1));

    inputs[3] = bitcast<u32>(f32(-1e-9));
    inputs[7] = bitcast<u32>(f32(360.0));
}

// Write the `whole_quotients` values and periods in matching order.
fn store_whole_quotients() {
    inputs[0] = bitcast<u32>(f32(512.0));
    inputs[4] = bitcast<u32>(f32(64.0));

    inputs[1] = bitcast<u32>(f32(-512.0));
    inputs[5] = bitcast<u32>(f32(64.0));

    inputs[2] = bitcast<u32>(f32(21.0));
    inputs[6] = bitcast<u32>(f32(7.0));

    inputs[3] = bitcast<u32>(f32(-1000.0));
    inputs[7] = bitcast<u32>(f32(10.0));
}

// Write the `decimal` values and periods in matching order.
fn store_decimal() {
    inputs[0] = bitcast<u32>(f32(100.0));
    inputs[4] = bitcast<u32>(f32(6.2831855));

    inputs[1] = bitcast<u32>(f32(-100.0));
    inputs[5] = bitcast<u32>(f32(6.2831855));

    inputs[2] = bitcast<u32>(f32(-7.3));
    inputs[6] = bitcast<u32>(f32(2.5));

    inputs[3] = bitcast<u32>(f32(0.75));
    inputs[7] = bitcast<u32>(f32(0.1));
}

// Write the `general` values and periods in matching order.
fn store_general() {
    inputs[0] = bitcast<u32>(f32(12345.678));
    inputs[4] = bitcast<u32>(f32(10.0));

    inputs[1] = bitcast<u32>(f32(-12345.678));
    inputs[5] = bitcast<u32>(f32(10.0));

    inputs[2] = bitcast<u32>(f32(-54321.5));
    inputs[6] = bitcast<u32>(f32(0.7));

    inputs[3] = bitcast<u32>(f32(1000000.1));
    inputs[7] = bitcast<u32>(f32(360.0));
}

@expects(f32(1.0))
fn test_wrap_to_period_beside_multiple_constant_f32_0() -> f32 {
    return wrap_to_period_f32(10000001.0, 1000.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(999.0))
fn test_wrap_to_period_beside_multiple_constant_f32_1() -> f32 {
    return wrap_to_period_f32(9999999.0, 1000.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(999.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(4094.0))
fn test_wrap_to_period_beside_multiple_constant_f32_2() -> f32 {
    return wrap_to_period_f32(-12285001.0, 4095.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(4094.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(1.0))
fn test_wrap_to_period_beside_multiple_constant_f32_3() -> f32 {
    return wrap_to_period_f32(-12284999.0, 4095.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(1.0))
fn test_wrap_to_period_beside_multiple_mixed_constant_f32_0() -> f32 {
    return wrap_to_period_f32(8388721.0, 360.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.0))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(359.0))
fn test_wrap_to_period_beside_multiple_mixed_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-8388721.0, 360.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(359.0))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.0009765625))
fn test_wrap_to_period_beside_multiple_mixed_constant_f32_2() -> f32 {
    return wrap_to_period_f32(9765.6259765625, 0.9765625);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0009765625))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(0.9755859375))
fn test_wrap_to_period_beside_multiple_mixed_constant_f32_3() -> f32 {
    return wrap_to_period_f32(9765.6240234375, 0.9765625);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.9755859375))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(0.5))
fn test_wrap_to_period_far_constant_f32_0() -> f32 {
    return wrap_to_period_f32(1048575.5, 1.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.5))
@setup(store_far)
fn test_wrap_to_period_far_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(0.25))
fn test_wrap_to_period_far_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-1048575.75, 1.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.25))
@setup(store_far)
fn test_wrap_to_period_far_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.0))
fn test_wrap_to_period_far_constant_f32_2() -> f32 {
    return wrap_to_period_f32(7340032.0, 7.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_far)
fn test_wrap_to_period_far_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(1.0))
fn test_wrap_to_period_far_constant_f32_3() -> f32 {
    return wrap_to_period_f32(-7340031.0, 7.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.0))
@setup(store_far)
fn test_wrap_to_period_far_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(1e-10))
fn test_wrap_to_period_in_range_constant_f32_0() -> f32 {
    return wrap_to_period_f32(1e-10, 64.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1e-10))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(0.49999997))
fn test_wrap_to_period_in_range_constant_f32_1() -> f32 {
    return wrap_to_period_f32(0.49999997, 1.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.49999997))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.35000002))
fn test_wrap_to_period_in_range_constant_f32_2() -> f32 {
    return wrap_to_period_f32(0.35000002, 0.7);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.35000002))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(359.99997))
fn test_wrap_to_period_in_range_constant_f32_3() -> f32 {
    return wrap_to_period_f32(359.99997, 360.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(359.99997))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(0.0))
fn test_wrap_to_period_multiples_constant_f32_0() -> f32 {
    return wrap_to_period_f32(0.1, 0.1);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(0.0))
fn test_wrap_to_period_multiples_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-0.2, 0.1);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.0))
fn test_wrap_to_period_multiples_constant_f32_2() -> f32 {
    return wrap_to_period_f32(2.8, 0.7);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(0.0))
fn test_wrap_to_period_multiples_constant_f32_3() -> f32 {
    return wrap_to_period_f32(-360.0, 360.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(3.0))
fn test_wrap_to_period_ordinary_constant_f32_0() -> f32 {
    return wrap_to_period_f32(23.0, 10.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(3.0))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(9.0))
fn test_wrap_to_period_ordinary_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-1.0, 10.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(9.0))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.25))
fn test_wrap_to_period_ordinary_constant_f32_2() -> f32 {
    return wrap_to_period_f32(-0.75, 1.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.25))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(1.25))
fn test_wrap_to_period_ordinary_constant_f32_3() -> f32 {
    return wrap_to_period_f32(8.75, 2.5);
}

@buffer(inputs, 8u, 0u)
@expects(f32(1.25))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(0.99999994))
fn test_wrap_to_period_tiny_negative_constant_f32_0() -> f32 {
    return wrap_to_period_f32(-1e-10, 1.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.99999994))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(63.999996))
fn test_wrap_to_period_tiny_negative_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-1e-10, 64.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(63.999996))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.099999994))
fn test_wrap_to_period_tiny_negative_constant_f32_2() -> f32 {
    return wrap_to_period_f32(-1e-12, 0.1);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.099999994))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(359.99997))
fn test_wrap_to_period_tiny_negative_constant_f32_3() -> f32 {
    return wrap_to_period_f32(-1e-9, 360.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(359.99997))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(f32(0.0))
fn test_wrap_to_period_whole_quotients_constant_f32_0() -> f32 {
    return wrap_to_period_f32(512.0, 64.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_f32_0() -> f32 {
    return wrap_to_period_f32(stored(0u), stored(4u));
}

@expects(f32(0.0))
fn test_wrap_to_period_whole_quotients_constant_f32_1() -> f32 {
    return wrap_to_period_f32(-512.0, 64.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_f32_1() -> f32 {
    return wrap_to_period_f32(stored(1u), stored(5u));
}

@expects(f32(0.0))
fn test_wrap_to_period_whole_quotients_constant_f32_2() -> f32 {
    return wrap_to_period_f32(21.0, 7.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_f32_2() -> f32 {
    return wrap_to_period_f32(stored(2u), stored(6u));
}

@expects(f32(0.0))
fn test_wrap_to_period_whole_quotients_constant_f32_3() -> f32 {
    return wrap_to_period_f32(-1000.0, 10.0);
}

@buffer(inputs, 8u, 0u)
@expects(f32(0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_f32_3() -> f32 {
    return wrap_to_period_f32(stored(3u), stored(7u));
}

@expects(true)
fn test_wrap_to_period_decimal_constant_f32_0() -> bool {
    return within(wrap_to_period_f32(100.0, 6.2831855), f32(5.752190), f32(5.752245));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_f32_0() -> bool {
    return within(wrap_to_period_f32(stored(0u), stored(4u)), f32(5.752190), f32(5.752245));
}

@expects(true)
fn test_wrap_to_period_decimal_constant_f32_1() -> bool {
    return within(wrap_to_period_f32(-100.0, 6.2831855), f32(0.530940), f32(0.530995));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_f32_1() -> bool {
    return within(wrap_to_period_f32(stored(1u), stored(5u)), f32(0.530940), f32(0.530995));
}

@expects(true)
fn test_wrap_to_period_decimal_constant_f32_2() -> bool {
    return within(wrap_to_period_f32(-7.3, 2.5), f32(0.1999968), f32(0.2000028));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_f32_2() -> bool {
    return within(wrap_to_period_f32(stored(2u), stored(6u)), f32(0.1999968), f32(0.2000028));
}

@expects(true)
fn test_wrap_to_period_decimal_constant_f32_3() -> bool {
    return within(wrap_to_period_f32(0.75, 0.1), f32(0.04999976), f32(0.05000022));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_f32_3() -> bool {
    return within(wrap_to_period_f32(stored(3u), stored(7u)), f32(0.04999976), f32(0.05000022));
}

@expects(true)
fn test_wrap_to_period_general_constant_f32_0() -> bool {
    return within(wrap_to_period_f32(12345.678, 10.0), f32(5.67478), f32(5.68069));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_f32_0() -> bool {
    return within(wrap_to_period_f32(stored(0u), stored(4u)), f32(5.67478), f32(5.68069));
}

@expects(true)
fn test_wrap_to_period_general_constant_f32_1() -> bool {
    return within(wrap_to_period_f32(-12345.678, 10.0), f32(4.31931), f32(4.32522));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_f32_1() -> bool {
    return within(wrap_to_period_f32(stored(1u), stored(5u)), f32(4.31931), f32(4.32522));
}

@expects(true)
fn test_wrap_to_period_general_constant_f32_2() -> bool {
    return within(wrap_to_period_f32(-54321.5, 0.7), f32(0.586123), f32(0.612027));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_f32_2() -> bool {
    return within(wrap_to_period_f32(stored(2u), stored(6u)), f32(0.586123), f32(0.612027));
}

@expects(true)
fn test_wrap_to_period_general_constant_f32_3() -> bool {
    return within(wrap_to_period_f32(1000000.1, 360.0), f32(279.8864), f32(280.3636));
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_f32_3() -> bool {
    return within(wrap_to_period_f32(stored(3u), stored(7u)), f32(279.8864), f32(280.3636));
}

@expects(vec2f(1.0, 999.0))
fn test_wrap_to_period_beside_multiple_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(10000001.0, 9999999.0), vec2f(1000.0, 1000.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(1.0, 999.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(1.0, 359.0))
fn test_wrap_to_period_beside_multiple_mixed_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(8388721.0, -8388721.0), vec2f(360.0, 360.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(1.0, 359.0))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(0.5, 0.25))
fn test_wrap_to_period_far_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(1048575.5, -1048575.75), vec2f(1.0, 1.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(0.5, 0.25))
@setup(store_far)
fn test_wrap_to_period_far_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(1e-10, 0.49999997))
fn test_wrap_to_period_in_range_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(1e-10, 0.49999997), vec2f(64.0, 1.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(1e-10, 0.49999997))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(0.0, 0.0))
fn test_wrap_to_period_multiples_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(0.1, -0.2), vec2f(0.1, 0.1));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(3.0, 9.0))
fn test_wrap_to_period_ordinary_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(23.0, -1.0), vec2f(10.0, 10.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(3.0, 9.0))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(0.99999994, 63.999996))
fn test_wrap_to_period_tiny_negative_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(-1e-10, -1e-10), vec2f(1.0, 64.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(0.99999994, 63.999996))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(vec2f(0.0, 0.0))
fn test_wrap_to_period_whole_quotients_constant_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(512.0, -512.0), vec2f(64.0, 64.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec2f(0.0, 0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_vec2f() -> vec2f {
    return wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u)));
}

@expects(true)
fn test_wrap_to_period_decimal_constant_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_vec2f(vec2f(100.0, -100.0), vec2f(6.2831855, 6.2831855)),
            vec2f(5.752190, 0.530940),
            vec2f(5.752245, 0.530995),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u))),
            vec2f(5.752190, 0.530940),
            vec2f(5.752245, 0.530995),
        );
}

@expects(true)
fn test_wrap_to_period_general_constant_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_vec2f(vec2f(12345.678, -12345.678), vec2f(10.0, 10.0)),
            vec2f(5.67478, 4.31931),
            vec2f(5.68069, 4.32522),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_vec2f() -> bool {
    return within_vec2f(
            wrap_to_period_vec2f(vec2f(stored(0u), stored(1u)), vec2f(stored(4u), stored(5u))),
            vec2f(5.67478, 4.31931),
            vec2f(5.68069, 4.32522),
        );
}

@expects(vec3f(1.0, 999.0, 4094.0))
fn test_wrap_to_period_beside_multiple_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(10000001.0, 9999999.0, -12285001.0),
            vec3f(1000.0, 1000.0, 4095.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(1.0, 999.0, 4094.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(1.0, 359.0, 0.0009765625))
fn test_wrap_to_period_beside_multiple_mixed_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(8388721.0, -8388721.0, 9765.6259765625),
            vec3f(360.0, 360.0, 0.9765625),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(1.0, 359.0, 0.0009765625))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(0.5, 0.25, 0.0))
fn test_wrap_to_period_far_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(1048575.5, -1048575.75, 7340032.0), vec3f(1.0, 1.0, 7.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(0.5, 0.25, 0.0))
@setup(store_far)
fn test_wrap_to_period_far_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(1e-10, 0.49999997, 0.35000002))
fn test_wrap_to_period_in_range_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(1e-10, 0.49999997, 0.35000002), vec3f(64.0, 1.0, 0.7));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(1e-10, 0.49999997, 0.35000002))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(0.0, 0.0, 0.0))
fn test_wrap_to_period_multiples_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(0.1, -0.2, 2.8), vec3f(0.1, 0.1, 0.7));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(0.0, 0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(3.0, 9.0, 0.25))
fn test_wrap_to_period_ordinary_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(23.0, -1.0, -0.75), vec3f(10.0, 10.0, 1.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(3.0, 9.0, 0.25))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(0.99999994, 63.999996, 0.099999994))
fn test_wrap_to_period_tiny_negative_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(-1e-10, -1e-10, -1e-12), vec3f(1.0, 64.0, 0.1));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(0.99999994, 63.999996, 0.099999994))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(vec3f(0.0, 0.0, 0.0))
fn test_wrap_to_period_whole_quotients_constant_vec3f() -> vec3f {
    return wrap_to_period_vec3f(vec3f(512.0, -512.0, 21.0), vec3f(64.0, 64.0, 7.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec3f(0.0, 0.0, 0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_vec3f() -> vec3f {
    return wrap_to_period_vec3f(
            vec3f(stored(0u), stored(1u), stored(2u)),
            vec3f(stored(4u), stored(5u), stored(6u)),
        );
}

@expects(true)
fn test_wrap_to_period_decimal_constant_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_vec3f(vec3f(100.0, -100.0, -7.3), vec3f(6.2831855, 6.2831855, 2.5)),
            vec3f(5.752190, 0.530940, 0.1999968),
            vec3f(5.752245, 0.530995, 0.2000028),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_vec3f(
                vec3f(stored(0u), stored(1u), stored(2u)),
                vec3f(stored(4u), stored(5u), stored(6u)),
            ),
            vec3f(5.752190, 0.530940, 0.1999968),
            vec3f(5.752245, 0.530995, 0.2000028),
        );
}

@expects(true)
fn test_wrap_to_period_general_constant_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_vec3f(vec3f(12345.678, -12345.678, -54321.5), vec3f(10.0, 10.0, 0.7)),
            vec3f(5.67478, 4.31931, 0.586123),
            vec3f(5.68069, 4.32522, 0.612027),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_vec3f() -> bool {
    return within_vec3f(
            wrap_to_period_vec3f(
                vec3f(stored(0u), stored(1u), stored(2u)),
                vec3f(stored(4u), stored(5u), stored(6u)),
            ),
            vec3f(5.67478, 4.31931, 0.586123),
            vec3f(5.68069, 4.32522, 0.612027),
        );
}

@expects(vec4f(1.0, 999.0, 4094.0, 1.0))
fn test_wrap_to_period_beside_multiple_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(10000001.0, 9999999.0, -12285001.0, -12284999.0),
            vec4f(1000.0, 1000.0, 4095.0, 4095.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(1.0, 999.0, 4094.0, 1.0))
@setup(store_beside_multiple)
fn test_wrap_to_period_beside_multiple_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(1.0, 359.0, 0.0009765625, 0.9755859375))
fn test_wrap_to_period_beside_multiple_mixed_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(8388721.0, -8388721.0, 9765.6259765625, 9765.6240234375),
            vec4f(360.0, 360.0, 0.9765625, 0.9765625),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(1.0, 359.0, 0.0009765625, 0.9755859375))
@setup(store_beside_multiple_mixed)
fn test_wrap_to_period_beside_multiple_mixed_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(0.5, 0.25, 0.0, 1.0))
fn test_wrap_to_period_far_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(1048575.5, -1048575.75, 7340032.0, -7340031.0),
            vec4f(1.0, 1.0, 7.0, 7.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(0.5, 0.25, 0.0, 1.0))
@setup(store_far)
fn test_wrap_to_period_far_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(1e-10, 0.49999997, 0.35000002, 359.99997))
fn test_wrap_to_period_in_range_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(1e-10, 0.49999997, 0.35000002, 359.99997),
            vec4f(64.0, 1.0, 0.7, 360.0),
        );
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(1e-10, 0.49999997, 0.35000002, 359.99997))
@setup(store_in_range)
fn test_wrap_to_period_in_range_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(0.0, 0.0, 0.0, 0.0))
fn test_wrap_to_period_multiples_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(vec4f(0.1, -0.2, 2.8, -360.0), vec4f(0.1, 0.1, 0.7, 360.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(0.0, 0.0, 0.0, 0.0))
@setup(store_multiples)
fn test_wrap_to_period_multiples_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(3.0, 9.0, 0.25, 1.25))
fn test_wrap_to_period_ordinary_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(vec4f(23.0, -1.0, -0.75, 8.75), vec4f(10.0, 10.0, 1.0, 2.5));
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(3.0, 9.0, 0.25, 1.25))
@setup(store_ordinary)
fn test_wrap_to_period_ordinary_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(0.99999994, 63.999996, 0.099999994, 359.99997))
fn test_wrap_to_period_tiny_negative_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(vec4f(-1e-10, -1e-10, -1e-12, -1e-9), vec4f(1.0, 64.0, 0.1, 360.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(0.99999994, 63.999996, 0.099999994, 359.99997))
@setup(store_tiny_negative)
fn test_wrap_to_period_tiny_negative_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(vec4f(0.0, 0.0, 0.0, 0.0))
fn test_wrap_to_period_whole_quotients_constant_vec4f() -> vec4f {
    return wrap_to_period_vec4f(vec4f(512.0, -512.0, 21.0, -1000.0), vec4f(64.0, 64.0, 7.0, 10.0));
}

@buffer(inputs, 8u, 0u)
@expects(vec4f(0.0, 0.0, 0.0, 0.0))
@setup(store_whole_quotients)
fn test_wrap_to_period_whole_quotients_buffer_vec4f() -> vec4f {
    return wrap_to_period_vec4f(
            vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
            vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
        );
}

@expects(true)
fn test_wrap_to_period_decimal_constant_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_vec4f(
                vec4f(100.0, -100.0, -7.3, 0.75),
                vec4f(6.2831855, 6.2831855, 2.5, 0.1),
            ),
            vec4f(5.752190, 0.530940, 0.1999968, 0.04999976),
            vec4f(5.752245, 0.530995, 0.2000028, 0.05000022),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_decimal)
fn test_wrap_to_period_decimal_buffer_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_vec4f(
                vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
                vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
            ),
            vec4f(5.752190, 0.530940, 0.1999968, 0.04999976),
            vec4f(5.752245, 0.530995, 0.2000028, 0.05000022),
        );
}

@expects(true)
fn test_wrap_to_period_general_constant_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_vec4f(
                vec4f(12345.678, -12345.678, -54321.5, 1000000.1),
                vec4f(10.0, 10.0, 0.7, 360.0),
            ),
            vec4f(5.67478, 4.31931, 0.586123, 279.8864),
            vec4f(5.68069, 4.32522, 0.612027, 280.3636),
        );
}

@buffer(inputs, 8u, 0u)
@expects(true)
@setup(store_general)
fn test_wrap_to_period_general_buffer_vec4f() -> bool {
    return within_vec4f(
            wrap_to_period_vec4f(
                vec4f(stored(0u), stored(1u), stored(2u), stored(3u)),
                vec4f(stored(4u), stored(5u), stored(6u), stored(7u)),
            ),
            vec4f(5.67478, 4.31931, 0.586123, 279.8864),
            vec4f(5.68069, 4.32522, 0.612027, 280.3636),
        );
}

// Mix the bits of consecutive indices to generate varied, repeatable inputs.
fn mixed(n: u32) -> u32 {
    var bits = n * 0x9e3779b9u;
    bits = (bits ^ (bits >> 16u)) * 0x85ebca6bu;
    bits = (bits ^ (bits >> 13u)) * 0xc2b2ae35u;
    return bits ^ (bits >> 16u);
}

// Use integer arithmetic to compute the expected nonnegative remainder.
// Periods from 9 to 1032 and values of magnitude at most 2^23 keep every
// case within both limits for exact integer results.
@expects(0u)
fn test_wrap_to_period_matches_integer_remainder(lane: u32) -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 256u; i++) {
        let bits = mixed(lane * 256u + i);
        let period = i32(bits & 1023u) + 9i;
        let value = i32(mixed(bits) >> 8u) - 8388608i;
        let expected = ((value % period) + period) % period;
        let wrapped = wrap_to_period_f32(f32(value), f32(period));
        failures += u32(!same_value(bitcast<u32>(wrapped), bitcast<u32>(f32(expected))));
    }
    return failures;
}

// Compare `f32` bits exactly, accepting either sign of zero.
fn same_value(a: u32, b: u32) -> bool {
    return a == b || ((a | b) & 0x7fffffffu) == 0u;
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

// Every exact multiple should wrap to zero, even on GPUs where dividing
// a period by itself can give a value just below one.
@buffer(inputs, 8192u, 0u)
@expects(0u)
@setup(store_multiples_sweep)
fn test_wrap_to_period_multiples_sweep() -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let wrapped = wrap_to_period_f32(stored(2u * i), stored(2u * i + 1u));
        failures += u32(!same_value(bitcast<u32>(wrapped), 0u));
    }
    return failures;
}

// Wrap positive and negative inputs, from tiny fractions of a period up to
// about 2^16 periods from zero. Save each result alongside its period for a
// second wrap.
fn store_wrapped() {
    for(var i = 0u; i < 4096u; i++) {
        let bits = mixed(i);
        let more_bits = mixed(bits);
        let period_bits = ((119u + (more_bits >> 23u) % 16u) << 23u) | (more_bits & 0x7fffffu);
        // Scale the period's power of two by 2^-32 up to 2^15.
        let value_exponent = (period_bits >> 23u) + (i % 48u) - 32u;
        let value_bits = (bits & 0x807fffffu) | (value_exponent << 23u);
        let wrapped = wrap_to_period_f32(bitcast<f32>(value_bits), bitcast<f32>(period_bits));
        inputs[2u * i] = bitcast<u32>(wrapped);
        inputs[2u * i + 1u] = period_bits;
    }
}

// A second wrap must leave the first result unchanged. The first wrap
// runs in a separate dispatch so the compiler cannot merge the two.
@buffer(inputs, 8192u, 0u)
@expects(0u)
@setup(store_wrapped)
fn test_wrap_to_period_twice() -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 4096u; i++) {
        let again = wrap_to_period_f32(stored(2u * i), stored(2u * i + 1u));
        failures += u32(!same_value(bitcast<u32>(again), inputs[2u * i]));
    }
    return failures;
}

// Check the range even beyond 2^20 periods. Sample both signs of `value`
// and magnitudes from 2^-60 up to 2^60 for both inputs.
//
// Compare unsigned bit patterns so floating-point optimizations cannot
// affect the comparison. Negative and non-finite values sort above every
// positive finite period. Either sign of zero is valid.
@expects(0u)
fn test_wrap_to_period_always_in_range(lane: u32) -> u32 {
    var failures = 0u;
    for(var i = 0u; i < 256u; i++) {
        let bits = mixed(lane * 256u + i);
        let more_bits = mixed(bits);
        let value_exponent = 67u + (bits >> 23u) % 120u;
        let period_exponent = 67u + (more_bits >> 23u) % 120u;
        let value =
            bitcast<f32>((more_bits & 0x80000000u) | (value_exponent << 23u) | (bits & 0x7fffffu));
        let period_bits = (period_exponent << 23u) | (more_bits & 0x7fffffu);
        let wrapped = bitcast<u32>(wrap_to_period_f32(value, bitcast<f32>(period_bits)));
        let negative_zero = wrapped == 0x80000000u;
        failures += u32(!negative_zero && wrapped >= period_bits);
    }
    return failures;
}

// Check whether the compiler changes the order of operations near 4096.
// This test is deliberately stricter than the documented error bound.
// A failure indicates regrouping. The result can still satisfy the bound.
//
// With a period of 64, `4096 + 2^-10` wraps to `2^-10`. The second result
// adds `2^-13` after wrapping. Adding it before subtracting 4096 can lose
// that small increment. For `4096 - 2^-12`, adding 64 before subtracting
// 4096 can likewise lose the small offset below 4096.
@buffer(inputs, array(0x45800002u, 0x457fffffu, 0x42800000u, 0x39000000u))
@expects(vec3f(0.0009765625, 0.0010986328125, 63.999755859375))
fn test_wrap_to_period_keeps_small_part() -> vec3f {
    let above = wrap_to_period_f32(stored(0u), stored(2u));
    let below = wrap_to_period_f32(stored(1u), stored(2u));
    return vec3f(above, stored(3u) + above, below);
}
