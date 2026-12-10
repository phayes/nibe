// Generated from src/shaders/math/float/to_multiple.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::rounding::floor_to_multiple_f32;

import nibe_gpu::math::float::rounding::floor_to_multiple_vec2f;

import nibe_gpu::math::float::rounding::floor_to_multiple_vec3f;

import nibe_gpu::math::float::rounding::floor_to_multiple_vec4f;

import nibe_gpu::math::float::rounding::ceil_to_multiple_f32;

import nibe_gpu::math::float::rounding::ceil_to_multiple_vec2f;

import nibe_gpu::math::float::rounding::ceil_to_multiple_vec3f;

import nibe_gpu::math::float::rounding::ceil_to_multiple_vec4f;

import nibe_gpu::math::float::rounding::round_to_multiple_f32;

import nibe_gpu::math::float::rounding::round_to_multiple_vec2f;

import nibe_gpu::math::float::rounding::round_to_multiple_vec3f;

import nibe_gpu::math::float::rounding::round_to_multiple_vec4f;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Exact cases. Each row gives (`value`, `step`, expected floor, expected ceil,
// expected nearest) for one component. The surrounding multiples can be stored
// exactly, so each operation has one exact expected result. These literals
// were computed independently with exact rational arithmetic. Zero matches
// either sign.
//
// Integer steps round positive and negative inputs and preserve exact multiples.

// Exact multiples must stay unchanged even if division by `step` produces
// a value slightly above or below the exact integer step count.

// The nearest `f32` values on either side of `6` and `-6`, using a step of `3`.
// Each input lies between multiples, so floor and ceil must differ by one step.

// Exact halfway inputs round away from zero, including ties where rounding
// to an even step count would choose the other multiple.

// Halfway inputs also round away from zero with steps of `3` and `0.1`.
// The stored `0.05` is exactly half the stored `0.1`. Its neighbouring multiples
// are zero and the stored step, both exact, despite the decimal approximation.

// These inputs are close to halfway, but one multiple is strictly nearer.
// Dividing by `step` and rounding the quotient can lose that distinction:
// even a correctly rounded quotient lands exactly halfway between integers.

// With `step = 1677721`, the multiples at 9 and 10 steps fit exactly in `f32`,
// but the multiple at 11 steps must be rounded. These cases check that nearby
// multiples are calculated with one multiplication each: adding `step` to an
// already rounded product can put the result one unit away from the exact value.

// Inputs at the supported distance limit of `2^21 * step`, plus an input
// just inside it, check that rounding still works at the boundary.

// Inputs just inside the distance limit include positive and negative
// halfway values, which must still round away from zero.

// Rounding with very large and very small power-of-two steps: `2.5` steps of
// 2^100, `-2.5` and `2.25` steps of 2^-100, and `3.5` steps of 2^125.

// Zero and one full step stay unchanged. Positive and negative quarter-step
// inputs check which multiple each operation chooses near zero.

// Floor and ceil use their smallest and largest supported steps, 2^-126
// and 2^126. Inputs between multiples must round in the requested direction.

// Nearest rounding uses its smallest and largest supported steps, 2^-102
// and 2^126. Halfway inputs round away from zero; a negative quarter-step
// rounds to zero. The expected result is in the last column.

@expects(vec4f(14081787.0, 10833336.0, -14326611.0, -9590022.0))
fn test_floor_to_multiple_beside_half_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(14081791.0, 9.0),
            floor_to_multiple_f32(10833340.0, 9.0),
            floor_to_multiple_f32(-14326604.0, 13.0),
            floor_to_multiple_f32(-9590017.0, 9.0),
        );
}

@expects(vec2f(14081787.0, 10833336.0))
fn test_floor_to_multiple_beside_half_vec2f() -> vec2f {
    let value = vec2f(14081791.0, 10833340.0);
    let step = vec2f(9.0, 9.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(14081787.0, 10833336.0, -14326611.0))
fn test_floor_to_multiple_beside_half_vec3f() -> vec3f {
    let value = vec3f(14081791.0, 10833340.0, -14326604.0);
    let step = vec3f(9.0, 9.0, 13.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(14081787.0, 10833336.0, -14326611.0, -9590022.0))
fn test_floor_to_multiple_beside_half_vec4f() -> vec4f {
    let value = vec4f(14081791.0, 10833340.0, -14326604.0, -9590017.0);
    let step = vec4f(9.0, 9.0, 13.0, 9.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(3.0, 6.0, -6.0, -9.0))
fn test_floor_to_multiple_beside_multiple_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(5.9999995, 3.0),
            floor_to_multiple_f32(6.0000005, 3.0),
            floor_to_multiple_f32(-5.9999995, 3.0),
            floor_to_multiple_f32(-6.0000005, 3.0),
        );
}

@expects(vec2f(3.0, 6.0))
fn test_floor_to_multiple_beside_multiple_vec2f() -> vec2f {
    let value = vec2f(5.9999995, 6.0000005);
    let step = vec2f(3.0, 3.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(3.0, 6.0, -6.0))
fn test_floor_to_multiple_beside_multiple_vec3f() -> vec3f {
    let value = vec3f(5.9999995, 6.0000005, -5.9999995);
    let step = vec3f(3.0, 3.0, 3.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(3.0, 6.0, -6.0, -9.0))
fn test_floor_to_multiple_beside_multiple_vec4f() -> vec4f {
    let value = vec4f(5.9999995, 6.0000005, -5.9999995, -6.0000005);
    let step = vec4f(3.0, 3.0, 3.0, 3.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_floor_to_multiple_exact_quotients_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(6.0, 3.0),
            floor_to_multiple_f32(-6.0, 3.0),
            floor_to_multiple_f32(21.0, 7.0),
            floor_to_multiple_f32(-1000.0, 10.0),
        );
}

@expects(vec2f(6.0, -6.0))
fn test_floor_to_multiple_exact_quotients_vec2f() -> vec2f {
    let value = vec2f(6.0, -6.0);
    let step = vec2f(3.0, 3.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -6.0, 21.0))
fn test_floor_to_multiple_exact_quotients_vec3f() -> vec3f {
    let value = vec3f(6.0, -6.0, 21.0);
    let step = vec3f(3.0, 3.0, 7.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_floor_to_multiple_exact_quotients_vec4f() -> vec4f {
    let value = vec4f(6.0, -6.0, 21.0, -1000.0);
    let step = vec4f(3.0, 3.0, 7.0, 10.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -8.0, 9.0, -9.0))
fn test_floor_to_multiple_integers_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(7.0, 2.0),
            floor_to_multiple_f32(-7.0, 2.0),
            floor_to_multiple_f32(9.0, 3.0),
            floor_to_multiple_f32(-9.0, 3.0),
        );
}

@expects(vec2f(6.0, -8.0))
fn test_floor_to_multiple_integers_vec2f() -> vec2f {
    let value = vec2f(7.0, -7.0);
    let step = vec2f(2.0, 2.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -8.0, 9.0))
fn test_floor_to_multiple_integers_vec3f() -> vec3f {
    let value = vec3f(7.0, -7.0, 9.0);
    let step = vec3f(2.0, 2.0, 3.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -8.0, 9.0, -9.0))
fn test_floor_to_multiple_integers_vec4f() -> vec4f {
    let value = vec4f(7.0, -7.0, 9.0, -9.0);
    let step = vec4f(2.0, 2.0, 3.0, 3.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(2.5353012e30, -2.3665827e-30, 1.5777218e-30, 1.2760589e38))
fn test_floor_to_multiple_magnitudes_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(3.1691265e30, 1.2676506e30),
            floor_to_multiple_f32(-1.9721523e-30, 7.888609e-31),
            floor_to_multiple_f32(1.774937e-30, 7.888609e-31),
            floor_to_multiple_f32(1.4887354e38, 4.2535296e37),
        );
}

@expects(vec2f(2.5353012e30, -2.3665827e-30))
fn test_floor_to_multiple_magnitudes_vec2f() -> vec2f {
    let value = vec2f(3.1691265e30, -1.9721523e-30);
    let step = vec2f(1.2676506e30, 7.888609e-31);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(2.5353012e30, -2.3665827e-30, 1.5777218e-30))
fn test_floor_to_multiple_magnitudes_vec3f() -> vec3f {
    let value = vec3f(3.1691265e30, -1.9721523e-30, 1.774937e-30);
    let step = vec3f(1.2676506e30, 7.888609e-31, 7.888609e-31);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(2.5353012e30, -2.3665827e-30, 1.5777218e-30, 1.2760589e38))
fn test_floor_to_multiple_magnitudes_vec4f() -> vec4f {
    let value = vec4f(3.1691265e30, -1.9721523e-30, 1.774937e-30, 1.4887354e38);
    let step = vec4f(1.2676506e30, 7.888609e-31, 7.888609e-31, 4.2535296e37);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(0.0, 0.0, -1.0, 1.0))
fn test_floor_to_multiple_near_zero_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(0.0, 3.0),
            floor_to_multiple_f32(0.25, 1.0),
            floor_to_multiple_f32(-0.25, 1.0),
            floor_to_multiple_f32(1.0, 1.0),
        );
}

@expects(vec2f(0.0, 0.0))
fn test_floor_to_multiple_near_zero_vec2f() -> vec2f {
    let value = vec2f(0.0, 0.25);
    let step = vec2f(3.0, 1.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(0.0, 0.0, -1.0))
fn test_floor_to_multiple_near_zero_vec3f() -> vec3f {
    let value = vec3f(0.0, 0.25, -0.25);
    let step = vec3f(3.0, 1.0, 1.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(0.0, 0.0, -1.0, 1.0))
fn test_floor_to_multiple_near_zero_vec4f() -> vec4f {
    let value = vec4f(0.0, 0.25, -0.25, 1.0);
    let step = vec4f(3.0, 1.0, 1.0, 1.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(3.0, -6.0, 0.0, -0.1))
fn test_floor_to_multiple_other_step_ties_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(4.5, 3.0),
            floor_to_multiple_f32(-4.5, 3.0),
            floor_to_multiple_f32(0.05, 0.1),
            floor_to_multiple_f32(-0.05, 0.1),
        );
}

@expects(vec2f(3.0, -6.0))
fn test_floor_to_multiple_other_step_ties_vec2f() -> vec2f {
    let value = vec2f(4.5, -4.5);
    let step = vec2f(3.0, 3.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(3.0, -6.0, 0.0))
fn test_floor_to_multiple_other_step_ties_vec3f() -> vec3f {
    let value = vec3f(4.5, -4.5, 0.05);
    let step = vec3f(3.0, 3.0, 0.1);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(3.0, -6.0, 0.0, -0.1))
fn test_floor_to_multiple_other_step_ties_vec4f() -> vec4f {
    let value = vec4f(4.5, -4.5, 0.05, -0.05);
    let step = vec4f(3.0, 3.0, 0.1, 0.1);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291453.0, 1048576.0))
fn test_floor_to_multiple_quotient_limit_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(6291456.0, 3.0),
            floor_to_multiple_f32(-6291456.0, 3.0),
            floor_to_multiple_f32(6291455.0, 3.0),
            floor_to_multiple_f32(1048576.0, 0.5),
        );
}

@expects(vec2f(6291456.0, -6291456.0))
fn test_floor_to_multiple_quotient_limit_vec2f() -> vec2f {
    let value = vec2f(6291456.0, -6291456.0);
    let step = vec2f(3.0, 3.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(6291456.0, -6291456.0, 6291453.0))
fn test_floor_to_multiple_quotient_limit_vec3f() -> vec3f {
    let value = vec3f(6291456.0, -6291456.0, 6291455.0);
    let step = vec3f(3.0, 3.0, 3.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291453.0, 1048576.0))
fn test_floor_to_multiple_quotient_limit_vec4f() -> vec4f {
    let value = vec4f(6291456.0, -6291456.0, 6291455.0, 1048576.0);
    let step = vec4f(3.0, 3.0, 3.0, 0.5);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(-1048576.0, -6291456.0, 2097151.0, -2097152.0))
fn test_floor_to_multiple_quotient_limit_inside_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(-1048575.75, 0.5),
            floor_to_multiple_f32(-6291454.5, 3.0),
            floor_to_multiple_f32(2097151.5, 1.0),
            floor_to_multiple_f32(-2097151.5, 1.0),
        );
}

@expects(vec2f(-1048576.0, -6291456.0))
fn test_floor_to_multiple_quotient_limit_inside_vec2f() -> vec2f {
    let value = vec2f(-1048575.75, -6291454.5);
    let step = vec2f(0.5, 3.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(-1048576.0, -6291456.0, 2097151.0))
fn test_floor_to_multiple_quotient_limit_inside_vec3f() -> vec3f {
    let value = vec3f(-1048575.75, -6291454.5, 2097151.5);
    let step = vec3f(0.5, 3.0, 1.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(-1048576.0, -6291456.0, 2097151.0, -2097152.0))
fn test_floor_to_multiple_quotient_limit_inside_vec4f() -> vec4f {
    let value = vec4f(-1048575.75, -6291454.5, 2097151.5, -2097151.5);
    let step = vec4f(0.5, 3.0, 1.0, 1.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(0.0, -10.0, 20.0, -30.0))
fn test_floor_to_multiple_ties_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(5.0, 10.0),
            floor_to_multiple_f32(-5.0, 10.0),
            floor_to_multiple_f32(25.0, 10.0),
            floor_to_multiple_f32(-25.0, 10.0),
        );
}

@expects(vec2f(0.0, -10.0))
fn test_floor_to_multiple_ties_vec2f() -> vec2f {
    let value = vec2f(5.0, -5.0);
    let step = vec2f(10.0, 10.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(0.0, -10.0, 20.0))
fn test_floor_to_multiple_ties_vec3f() -> vec3f {
    let value = vec3f(5.0, -5.0, 25.0);
    let step = vec3f(10.0, 10.0, 10.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(0.0, -10.0, 20.0, -30.0))
fn test_floor_to_multiple_ties_vec4f() -> vec4f {
    let value = vec4f(5.0, -5.0, 25.0, -25.0);
    let step = vec4f(10.0, 10.0, 10.0, 10.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(-16777210.0, 15099489.0, -16777210.0, 15099489.0))
fn test_floor_to_multiple_wide_step_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(-16777209.0, 1677721.0),
            floor_to_multiple_f32(16777209.0, 1677721.0),
            floor_to_multiple_f32(-15099490.0, 1677721.0),
            floor_to_multiple_f32(15099490.0, 1677721.0),
        );
}

@expects(vec2f(-16777210.0, 15099489.0))
fn test_floor_to_multiple_wide_step_vec2f() -> vec2f {
    let value = vec2f(-16777209.0, 16777209.0);
    let step = vec2f(1677721.0, 1677721.0);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(-16777210.0, 15099489.0, -16777210.0))
fn test_floor_to_multiple_wide_step_vec3f() -> vec3f {
    let value = vec3f(-16777209.0, 16777209.0, -15099490.0);
    let step = vec3f(1677721.0, 1677721.0, 1677721.0);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(-16777210.0, 15099489.0, -16777210.0, 15099489.0))
fn test_floor_to_multiple_wide_step_vec4f() -> vec4f {
    let value = vec4f(-16777209.0, 16777209.0, -15099490.0, 15099490.0);
    let step = vec4f(1677721.0, 1677721.0, 1677721.0, 1677721.0);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(14081796.0, 10833345.0, -14326598.0, -9590013.0))
fn test_ceil_to_multiple_beside_half_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(14081791.0, 9.0),
            ceil_to_multiple_f32(10833340.0, 9.0),
            ceil_to_multiple_f32(-14326604.0, 13.0),
            ceil_to_multiple_f32(-9590017.0, 9.0),
        );
}

@expects(vec2f(14081796.0, 10833345.0))
fn test_ceil_to_multiple_beside_half_vec2f() -> vec2f {
    let value = vec2f(14081791.0, 10833340.0);
    let step = vec2f(9.0, 9.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(14081796.0, 10833345.0, -14326598.0))
fn test_ceil_to_multiple_beside_half_vec3f() -> vec3f {
    let value = vec3f(14081791.0, 10833340.0, -14326604.0);
    let step = vec3f(9.0, 9.0, 13.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(14081796.0, 10833345.0, -14326598.0, -9590013.0))
fn test_ceil_to_multiple_beside_half_vec4f() -> vec4f {
    let value = vec4f(14081791.0, 10833340.0, -14326604.0, -9590017.0);
    let step = vec4f(9.0, 9.0, 13.0, 9.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, 9.0, -3.0, -6.0))
fn test_ceil_to_multiple_beside_multiple_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(5.9999995, 3.0),
            ceil_to_multiple_f32(6.0000005, 3.0),
            ceil_to_multiple_f32(-5.9999995, 3.0),
            ceil_to_multiple_f32(-6.0000005, 3.0),
        );
}

@expects(vec2f(6.0, 9.0))
fn test_ceil_to_multiple_beside_multiple_vec2f() -> vec2f {
    let value = vec2f(5.9999995, 6.0000005);
    let step = vec2f(3.0, 3.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, 9.0, -3.0))
fn test_ceil_to_multiple_beside_multiple_vec3f() -> vec3f {
    let value = vec3f(5.9999995, 6.0000005, -5.9999995);
    let step = vec3f(3.0, 3.0, 3.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, 9.0, -3.0, -6.0))
fn test_ceil_to_multiple_beside_multiple_vec4f() -> vec4f {
    let value = vec4f(5.9999995, 6.0000005, -5.9999995, -6.0000005);
    let step = vec4f(3.0, 3.0, 3.0, 3.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_ceil_to_multiple_exact_quotients_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(6.0, 3.0),
            ceil_to_multiple_f32(-6.0, 3.0),
            ceil_to_multiple_f32(21.0, 7.0),
            ceil_to_multiple_f32(-1000.0, 10.0),
        );
}

@expects(vec2f(6.0, -6.0))
fn test_ceil_to_multiple_exact_quotients_vec2f() -> vec2f {
    let value = vec2f(6.0, -6.0);
    let step = vec2f(3.0, 3.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -6.0, 21.0))
fn test_ceil_to_multiple_exact_quotients_vec3f() -> vec3f {
    let value = vec3f(6.0, -6.0, 21.0);
    let step = vec3f(3.0, 3.0, 7.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_ceil_to_multiple_exact_quotients_vec4f() -> vec4f {
    let value = vec4f(6.0, -6.0, 21.0, -1000.0);
    let step = vec4f(3.0, 3.0, 7.0, 10.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(8.0, -6.0, 9.0, -9.0))
fn test_ceil_to_multiple_integers_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(7.0, 2.0),
            ceil_to_multiple_f32(-7.0, 2.0),
            ceil_to_multiple_f32(9.0, 3.0),
            ceil_to_multiple_f32(-9.0, 3.0),
        );
}

@expects(vec2f(8.0, -6.0))
fn test_ceil_to_multiple_integers_vec2f() -> vec2f {
    let value = vec2f(7.0, -7.0);
    let step = vec2f(2.0, 2.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(8.0, -6.0, 9.0))
fn test_ceil_to_multiple_integers_vec3f() -> vec3f {
    let value = vec3f(7.0, -7.0, 9.0);
    let step = vec3f(2.0, 2.0, 3.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(8.0, -6.0, 9.0, -9.0))
fn test_ceil_to_multiple_integers_vec4f() -> vec4f {
    let value = vec4f(7.0, -7.0, 9.0, -9.0);
    let step = vec4f(2.0, 2.0, 3.0, 3.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(3.8029518e30, -1.5777218e-30, 2.3665827e-30, 1.7014118e38))
fn test_ceil_to_multiple_magnitudes_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(3.1691265e30, 1.2676506e30),
            ceil_to_multiple_f32(-1.9721523e-30, 7.888609e-31),
            ceil_to_multiple_f32(1.774937e-30, 7.888609e-31),
            ceil_to_multiple_f32(1.4887354e38, 4.2535296e37),
        );
}

@expects(vec2f(3.8029518e30, -1.5777218e-30))
fn test_ceil_to_multiple_magnitudes_vec2f() -> vec2f {
    let value = vec2f(3.1691265e30, -1.9721523e-30);
    let step = vec2f(1.2676506e30, 7.888609e-31);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(3.8029518e30, -1.5777218e-30, 2.3665827e-30))
fn test_ceil_to_multiple_magnitudes_vec3f() -> vec3f {
    let value = vec3f(3.1691265e30, -1.9721523e-30, 1.774937e-30);
    let step = vec3f(1.2676506e30, 7.888609e-31, 7.888609e-31);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(3.8029518e30, -1.5777218e-30, 2.3665827e-30, 1.7014118e38))
fn test_ceil_to_multiple_magnitudes_vec4f() -> vec4f {
    let value = vec4f(3.1691265e30, -1.9721523e-30, 1.774937e-30, 1.4887354e38);
    let step = vec4f(1.2676506e30, 7.888609e-31, 7.888609e-31, 4.2535296e37);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(0.0, 1.0, 0.0, 1.0))
fn test_ceil_to_multiple_near_zero_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(0.0, 3.0),
            ceil_to_multiple_f32(0.25, 1.0),
            ceil_to_multiple_f32(-0.25, 1.0),
            ceil_to_multiple_f32(1.0, 1.0),
        );
}

@expects(vec2f(0.0, 1.0))
fn test_ceil_to_multiple_near_zero_vec2f() -> vec2f {
    let value = vec2f(0.0, 0.25);
    let step = vec2f(3.0, 1.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(0.0, 1.0, 0.0))
fn test_ceil_to_multiple_near_zero_vec3f() -> vec3f {
    let value = vec3f(0.0, 0.25, -0.25);
    let step = vec3f(3.0, 1.0, 1.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(0.0, 1.0, 0.0, 1.0))
fn test_ceil_to_multiple_near_zero_vec4f() -> vec4f {
    let value = vec4f(0.0, 0.25, -0.25, 1.0);
    let step = vec4f(3.0, 1.0, 1.0, 1.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -3.0, 0.1, 0.0))
fn test_ceil_to_multiple_other_step_ties_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(4.5, 3.0),
            ceil_to_multiple_f32(-4.5, 3.0),
            ceil_to_multiple_f32(0.05, 0.1),
            ceil_to_multiple_f32(-0.05, 0.1),
        );
}

@expects(vec2f(6.0, -3.0))
fn test_ceil_to_multiple_other_step_ties_vec2f() -> vec2f {
    let value = vec2f(4.5, -4.5);
    let step = vec2f(3.0, 3.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -3.0, 0.1))
fn test_ceil_to_multiple_other_step_ties_vec3f() -> vec3f {
    let value = vec3f(4.5, -4.5, 0.05);
    let step = vec3f(3.0, 3.0, 0.1);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -3.0, 0.1, 0.0))
fn test_ceil_to_multiple_other_step_ties_vec4f() -> vec4f {
    let value = vec4f(4.5, -4.5, 0.05, -0.05);
    let step = vec4f(3.0, 3.0, 0.1, 0.1);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291456.0, 1048576.0))
fn test_ceil_to_multiple_quotient_limit_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(6291456.0, 3.0),
            ceil_to_multiple_f32(-6291456.0, 3.0),
            ceil_to_multiple_f32(6291455.0, 3.0),
            ceil_to_multiple_f32(1048576.0, 0.5),
        );
}

@expects(vec2f(6291456.0, -6291456.0))
fn test_ceil_to_multiple_quotient_limit_vec2f() -> vec2f {
    let value = vec2f(6291456.0, -6291456.0);
    let step = vec2f(3.0, 3.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(6291456.0, -6291456.0, 6291456.0))
fn test_ceil_to_multiple_quotient_limit_vec3f() -> vec3f {
    let value = vec3f(6291456.0, -6291456.0, 6291455.0);
    let step = vec3f(3.0, 3.0, 3.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291456.0, 1048576.0))
fn test_ceil_to_multiple_quotient_limit_vec4f() -> vec4f {
    let value = vec4f(6291456.0, -6291456.0, 6291455.0, 1048576.0);
    let step = vec4f(3.0, 3.0, 3.0, 0.5);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(-1048575.5, -6291453.0, 2097152.0, -2097151.0))
fn test_ceil_to_multiple_quotient_limit_inside_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(-1048575.75, 0.5),
            ceil_to_multiple_f32(-6291454.5, 3.0),
            ceil_to_multiple_f32(2097151.5, 1.0),
            ceil_to_multiple_f32(-2097151.5, 1.0),
        );
}

@expects(vec2f(-1048575.5, -6291453.0))
fn test_ceil_to_multiple_quotient_limit_inside_vec2f() -> vec2f {
    let value = vec2f(-1048575.75, -6291454.5);
    let step = vec2f(0.5, 3.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(-1048575.5, -6291453.0, 2097152.0))
fn test_ceil_to_multiple_quotient_limit_inside_vec3f() -> vec3f {
    let value = vec3f(-1048575.75, -6291454.5, 2097151.5);
    let step = vec3f(0.5, 3.0, 1.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(-1048575.5, -6291453.0, 2097152.0, -2097151.0))
fn test_ceil_to_multiple_quotient_limit_inside_vec4f() -> vec4f {
    let value = vec4f(-1048575.75, -6291454.5, 2097151.5, -2097151.5);
    let step = vec4f(0.5, 3.0, 1.0, 1.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(10.0, 0.0, 30.0, -20.0))
fn test_ceil_to_multiple_ties_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(5.0, 10.0),
            ceil_to_multiple_f32(-5.0, 10.0),
            ceil_to_multiple_f32(25.0, 10.0),
            ceil_to_multiple_f32(-25.0, 10.0),
        );
}

@expects(vec2f(10.0, 0.0))
fn test_ceil_to_multiple_ties_vec2f() -> vec2f {
    let value = vec2f(5.0, -5.0);
    let step = vec2f(10.0, 10.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(10.0, 0.0, 30.0))
fn test_ceil_to_multiple_ties_vec3f() -> vec3f {
    let value = vec3f(5.0, -5.0, 25.0);
    let step = vec3f(10.0, 10.0, 10.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(10.0, 0.0, 30.0, -20.0))
fn test_ceil_to_multiple_ties_vec4f() -> vec4f {
    let value = vec4f(5.0, -5.0, 25.0, -25.0);
    let step = vec4f(10.0, 10.0, 10.0, 10.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(-15099489.0, 16777210.0, -15099489.0, 16777210.0))
fn test_ceil_to_multiple_wide_step_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(-16777209.0, 1677721.0),
            ceil_to_multiple_f32(16777209.0, 1677721.0),
            ceil_to_multiple_f32(-15099490.0, 1677721.0),
            ceil_to_multiple_f32(15099490.0, 1677721.0),
        );
}

@expects(vec2f(-15099489.0, 16777210.0))
fn test_ceil_to_multiple_wide_step_vec2f() -> vec2f {
    let value = vec2f(-16777209.0, 16777209.0);
    let step = vec2f(1677721.0, 1677721.0);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(-15099489.0, 16777210.0, -15099489.0))
fn test_ceil_to_multiple_wide_step_vec3f() -> vec3f {
    let value = vec3f(-16777209.0, 16777209.0, -15099490.0);
    let step = vec3f(1677721.0, 1677721.0, 1677721.0);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(-15099489.0, 16777210.0, -15099489.0, 16777210.0))
fn test_ceil_to_multiple_wide_step_vec4f() -> vec4f {
    let value = vec4f(-16777209.0, 16777209.0, -15099490.0, 15099490.0);
    let step = vec4f(1677721.0, 1677721.0, 1677721.0, 1677721.0);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(14081787.0, 10833336.0, -14326598.0, -9590013.0))
fn test_round_to_multiple_beside_half_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(14081791.0, 9.0),
            round_to_multiple_f32(10833340.0, 9.0),
            round_to_multiple_f32(-14326604.0, 13.0),
            round_to_multiple_f32(-9590017.0, 9.0),
        );
}

@expects(vec2f(14081787.0, 10833336.0))
fn test_round_to_multiple_beside_half_vec2f() -> vec2f {
    let value = vec2f(14081791.0, 10833340.0);
    let step = vec2f(9.0, 9.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(14081787.0, 10833336.0, -14326598.0))
fn test_round_to_multiple_beside_half_vec3f() -> vec3f {
    let value = vec3f(14081791.0, 10833340.0, -14326604.0);
    let step = vec3f(9.0, 9.0, 13.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(14081787.0, 10833336.0, -14326598.0, -9590013.0))
fn test_round_to_multiple_beside_half_vec4f() -> vec4f {
    let value = vec4f(14081791.0, 10833340.0, -14326604.0, -9590017.0);
    let step = vec4f(9.0, 9.0, 13.0, 9.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, 6.0, -6.0, -6.0))
fn test_round_to_multiple_beside_multiple_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(5.9999995, 3.0),
            round_to_multiple_f32(6.0000005, 3.0),
            round_to_multiple_f32(-5.9999995, 3.0),
            round_to_multiple_f32(-6.0000005, 3.0),
        );
}

@expects(vec2f(6.0, 6.0))
fn test_round_to_multiple_beside_multiple_vec2f() -> vec2f {
    let value = vec2f(5.9999995, 6.0000005);
    let step = vec2f(3.0, 3.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, 6.0, -6.0))
fn test_round_to_multiple_beside_multiple_vec3f() -> vec3f {
    let value = vec3f(5.9999995, 6.0000005, -5.9999995);
    let step = vec3f(3.0, 3.0, 3.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, 6.0, -6.0, -6.0))
fn test_round_to_multiple_beside_multiple_vec4f() -> vec4f {
    let value = vec4f(5.9999995, 6.0000005, -5.9999995, -6.0000005);
    let step = vec4f(3.0, 3.0, 3.0, 3.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_round_to_multiple_exact_quotients_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(6.0, 3.0),
            round_to_multiple_f32(-6.0, 3.0),
            round_to_multiple_f32(21.0, 7.0),
            round_to_multiple_f32(-1000.0, 10.0),
        );
}

@expects(vec2f(6.0, -6.0))
fn test_round_to_multiple_exact_quotients_vec2f() -> vec2f {
    let value = vec2f(6.0, -6.0);
    let step = vec2f(3.0, 3.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -6.0, 21.0))
fn test_round_to_multiple_exact_quotients_vec3f() -> vec3f {
    let value = vec3f(6.0, -6.0, 21.0);
    let step = vec3f(3.0, 3.0, 7.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -6.0, 21.0, -1000.0))
fn test_round_to_multiple_exact_quotients_vec4f() -> vec4f {
    let value = vec4f(6.0, -6.0, 21.0, -1000.0);
    let step = vec4f(3.0, 3.0, 7.0, 10.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(8.0, -8.0, 9.0, -9.0))
fn test_round_to_multiple_integers_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(7.0, 2.0),
            round_to_multiple_f32(-7.0, 2.0),
            round_to_multiple_f32(9.0, 3.0),
            round_to_multiple_f32(-9.0, 3.0),
        );
}

@expects(vec2f(8.0, -8.0))
fn test_round_to_multiple_integers_vec2f() -> vec2f {
    let value = vec2f(7.0, -7.0);
    let step = vec2f(2.0, 2.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(8.0, -8.0, 9.0))
fn test_round_to_multiple_integers_vec3f() -> vec3f {
    let value = vec3f(7.0, -7.0, 9.0);
    let step = vec3f(2.0, 2.0, 3.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(8.0, -8.0, 9.0, -9.0))
fn test_round_to_multiple_integers_vec4f() -> vec4f {
    let value = vec4f(7.0, -7.0, 9.0, -9.0);
    let step = vec4f(2.0, 2.0, 3.0, 3.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(3.8029518e30, -2.3665827e-30, 1.5777218e-30, 1.7014118e38))
fn test_round_to_multiple_magnitudes_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(3.1691265e30, 1.2676506e30),
            round_to_multiple_f32(-1.9721523e-30, 7.888609e-31),
            round_to_multiple_f32(1.774937e-30, 7.888609e-31),
            round_to_multiple_f32(1.4887354e38, 4.2535296e37),
        );
}

@expects(vec2f(3.8029518e30, -2.3665827e-30))
fn test_round_to_multiple_magnitudes_vec2f() -> vec2f {
    let value = vec2f(3.1691265e30, -1.9721523e-30);
    let step = vec2f(1.2676506e30, 7.888609e-31);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(3.8029518e30, -2.3665827e-30, 1.5777218e-30))
fn test_round_to_multiple_magnitudes_vec3f() -> vec3f {
    let value = vec3f(3.1691265e30, -1.9721523e-30, 1.774937e-30);
    let step = vec3f(1.2676506e30, 7.888609e-31, 7.888609e-31);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(3.8029518e30, -2.3665827e-30, 1.5777218e-30, 1.7014118e38))
fn test_round_to_multiple_magnitudes_vec4f() -> vec4f {
    let value = vec4f(3.1691265e30, -1.9721523e-30, 1.774937e-30, 1.4887354e38);
    let step = vec4f(1.2676506e30, 7.888609e-31, 7.888609e-31, 4.2535296e37);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(0.0, 0.0, 0.0, 1.0))
fn test_round_to_multiple_near_zero_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(0.0, 3.0),
            round_to_multiple_f32(0.25, 1.0),
            round_to_multiple_f32(-0.25, 1.0),
            round_to_multiple_f32(1.0, 1.0),
        );
}

@expects(vec2f(0.0, 0.0))
fn test_round_to_multiple_near_zero_vec2f() -> vec2f {
    let value = vec2f(0.0, 0.25);
    let step = vec2f(3.0, 1.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(0.0, 0.0, 0.0))
fn test_round_to_multiple_near_zero_vec3f() -> vec3f {
    let value = vec3f(0.0, 0.25, -0.25);
    let step = vec3f(3.0, 1.0, 1.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(0.0, 0.0, 0.0, 1.0))
fn test_round_to_multiple_near_zero_vec4f() -> vec4f {
    let value = vec4f(0.0, 0.25, -0.25, 1.0);
    let step = vec4f(3.0, 1.0, 1.0, 1.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(6.0, -6.0, 0.1, -0.1))
fn test_round_to_multiple_other_step_ties_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(4.5, 3.0),
            round_to_multiple_f32(-4.5, 3.0),
            round_to_multiple_f32(0.05, 0.1),
            round_to_multiple_f32(-0.05, 0.1),
        );
}

@expects(vec2f(6.0, -6.0))
fn test_round_to_multiple_other_step_ties_vec2f() -> vec2f {
    let value = vec2f(4.5, -4.5);
    let step = vec2f(3.0, 3.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(6.0, -6.0, 0.1))
fn test_round_to_multiple_other_step_ties_vec3f() -> vec3f {
    let value = vec3f(4.5, -4.5, 0.05);
    let step = vec3f(3.0, 3.0, 0.1);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(6.0, -6.0, 0.1, -0.1))
fn test_round_to_multiple_other_step_ties_vec4f() -> vec4f {
    let value = vec4f(4.5, -4.5, 0.05, -0.05);
    let step = vec4f(3.0, 3.0, 0.1, 0.1);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291456.0, 1048576.0))
fn test_round_to_multiple_quotient_limit_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(6291456.0, 3.0),
            round_to_multiple_f32(-6291456.0, 3.0),
            round_to_multiple_f32(6291455.0, 3.0),
            round_to_multiple_f32(1048576.0, 0.5),
        );
}

@expects(vec2f(6291456.0, -6291456.0))
fn test_round_to_multiple_quotient_limit_vec2f() -> vec2f {
    let value = vec2f(6291456.0, -6291456.0);
    let step = vec2f(3.0, 3.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(6291456.0, -6291456.0, 6291456.0))
fn test_round_to_multiple_quotient_limit_vec3f() -> vec3f {
    let value = vec3f(6291456.0, -6291456.0, 6291455.0);
    let step = vec3f(3.0, 3.0, 3.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(6291456.0, -6291456.0, 6291456.0, 1048576.0))
fn test_round_to_multiple_quotient_limit_vec4f() -> vec4f {
    let value = vec4f(6291456.0, -6291456.0, 6291455.0, 1048576.0);
    let step = vec4f(3.0, 3.0, 3.0, 0.5);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(-1048576.0, -6291456.0, 2097152.0, -2097152.0))
fn test_round_to_multiple_quotient_limit_inside_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(-1048575.75, 0.5),
            round_to_multiple_f32(-6291454.5, 3.0),
            round_to_multiple_f32(2097151.5, 1.0),
            round_to_multiple_f32(-2097151.5, 1.0),
        );
}

@expects(vec2f(-1048576.0, -6291456.0))
fn test_round_to_multiple_quotient_limit_inside_vec2f() -> vec2f {
    let value = vec2f(-1048575.75, -6291454.5);
    let step = vec2f(0.5, 3.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(-1048576.0, -6291456.0, 2097152.0))
fn test_round_to_multiple_quotient_limit_inside_vec3f() -> vec3f {
    let value = vec3f(-1048575.75, -6291454.5, 2097151.5);
    let step = vec3f(0.5, 3.0, 1.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(-1048576.0, -6291456.0, 2097152.0, -2097152.0))
fn test_round_to_multiple_quotient_limit_inside_vec4f() -> vec4f {
    let value = vec4f(-1048575.75, -6291454.5, 2097151.5, -2097151.5);
    let step = vec4f(0.5, 3.0, 1.0, 1.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(10.0, -10.0, 30.0, -30.0))
fn test_round_to_multiple_ties_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(5.0, 10.0),
            round_to_multiple_f32(-5.0, 10.0),
            round_to_multiple_f32(25.0, 10.0),
            round_to_multiple_f32(-25.0, 10.0),
        );
}

@expects(vec2f(10.0, -10.0))
fn test_round_to_multiple_ties_vec2f() -> vec2f {
    let value = vec2f(5.0, -5.0);
    let step = vec2f(10.0, 10.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(10.0, -10.0, 30.0))
fn test_round_to_multiple_ties_vec3f() -> vec3f {
    let value = vec3f(5.0, -5.0, 25.0);
    let step = vec3f(10.0, 10.0, 10.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(10.0, -10.0, 30.0, -30.0))
fn test_round_to_multiple_ties_vec4f() -> vec4f {
    let value = vec4f(5.0, -5.0, 25.0, -25.0);
    let step = vec4f(10.0, 10.0, 10.0, 10.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(-16777210.0, 16777210.0, -15099489.0, 15099489.0))
fn test_round_to_multiple_wide_step_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(-16777209.0, 1677721.0),
            round_to_multiple_f32(16777209.0, 1677721.0),
            round_to_multiple_f32(-15099490.0, 1677721.0),
            round_to_multiple_f32(15099490.0, 1677721.0),
        );
}

@expects(vec2f(-16777210.0, 16777210.0))
fn test_round_to_multiple_wide_step_vec2f() -> vec2f {
    let value = vec2f(-16777209.0, 16777209.0);
    let step = vec2f(1677721.0, 1677721.0);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(-16777210.0, 16777210.0, -15099489.0))
fn test_round_to_multiple_wide_step_vec3f() -> vec3f {
    let value = vec3f(-16777209.0, 16777209.0, -15099490.0);
    let step = vec3f(1677721.0, 1677721.0, 1677721.0);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(-16777210.0, 16777210.0, -15099489.0, 15099489.0))
fn test_round_to_multiple_wide_step_vec4f() -> vec4f {
    let value = vec4f(-16777209.0, 16777209.0, -15099490.0, 15099490.0);
    let step = vec4f(1677721.0, 1677721.0, 1677721.0, 1677721.0);
    return round_to_multiple_vec4f(value, step);
}

@expects(vec4f(5.877472e-38, -7.052966e-38, 0.0, -8.507059e37))
fn test_floor_to_multiple_step_limits_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(6.465219e-38, 1.1754944e-38),
            floor_to_multiple_f32(-6.465219e-38, 1.1754944e-38),
            floor_to_multiple_f32(4.2535296e37, 8.507059e37),
            floor_to_multiple_f32(-2.1267648e37, 8.507059e37),
        );
}

@expects(vec2f(5.877472e-38, -7.052966e-38))
fn test_floor_to_multiple_step_limits_vec2f() -> vec2f {
    let value = vec2f(6.465219e-38, -6.465219e-38);
    let step = vec2f(1.1754944e-38, 1.1754944e-38);
    return floor_to_multiple_vec2f(value, step);
}

@expects(vec3f(5.877472e-38, -7.052966e-38, 0.0))
fn test_floor_to_multiple_step_limits_vec3f() -> vec3f {
    let value = vec3f(6.465219e-38, -6.465219e-38, 4.2535296e37);
    let step = vec3f(1.1754944e-38, 1.1754944e-38, 8.507059e37);
    return floor_to_multiple_vec3f(value, step);
}

@expects(vec4f(5.877472e-38, -7.052966e-38, 0.0, -8.507059e37))
fn test_floor_to_multiple_step_limits_vec4f() -> vec4f {
    let value = vec4f(6.465219e-38, -6.465219e-38, 4.2535296e37, -2.1267648e37);
    let step = vec4f(1.1754944e-38, 1.1754944e-38, 8.507059e37, 8.507059e37);
    return floor_to_multiple_vec4f(value, step);
}

@expects(vec4f(7.052966e-38, -5.877472e-38, 8.507059e37, 0.0))
fn test_ceil_to_multiple_step_limits_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(6.465219e-38, 1.1754944e-38),
            ceil_to_multiple_f32(-6.465219e-38, 1.1754944e-38),
            ceil_to_multiple_f32(4.2535296e37, 8.507059e37),
            ceil_to_multiple_f32(-2.1267648e37, 8.507059e37),
        );
}

@expects(vec2f(7.052966e-38, -5.877472e-38))
fn test_ceil_to_multiple_step_limits_vec2f() -> vec2f {
    let value = vec2f(6.465219e-38, -6.465219e-38);
    let step = vec2f(1.1754944e-38, 1.1754944e-38);
    return ceil_to_multiple_vec2f(value, step);
}

@expects(vec3f(7.052966e-38, -5.877472e-38, 8.507059e37))
fn test_ceil_to_multiple_step_limits_vec3f() -> vec3f {
    let value = vec3f(6.465219e-38, -6.465219e-38, 4.2535296e37);
    let step = vec3f(1.1754944e-38, 1.1754944e-38, 8.507059e37);
    return ceil_to_multiple_vec3f(value, step);
}

@expects(vec4f(7.052966e-38, -5.877472e-38, 8.507059e37, 0.0))
fn test_ceil_to_multiple_step_limits_vec4f() -> vec4f {
    let value = vec4f(6.465219e-38, -6.465219e-38, 4.2535296e37, -2.1267648e37);
    let step = vec4f(1.1754944e-38, 1.1754944e-38, 8.507059e37, 8.507059e37);
    return ceil_to_multiple_vec4f(value, step);
}

@expects(vec4f(1.1832914e-30, -1.1832914e-30, 8.507059e37, 0.0))
fn test_round_to_multiple_step_limits_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(1.0846837e-30, 1.9721523e-31),
            round_to_multiple_f32(-1.0846837e-30, 1.9721523e-31),
            round_to_multiple_f32(4.2535296e37, 8.507059e37),
            round_to_multiple_f32(-2.1267648e37, 8.507059e37),
        );
}

@expects(vec2f(1.1832914e-30, -1.1832914e-30))
fn test_round_to_multiple_step_limits_vec2f() -> vec2f {
    let value = vec2f(1.0846837e-30, -1.0846837e-30);
    let step = vec2f(1.9721523e-31, 1.9721523e-31);
    return round_to_multiple_vec2f(value, step);
}

@expects(vec3f(1.1832914e-30, -1.1832914e-30, 8.507059e37))
fn test_round_to_multiple_step_limits_vec3f() -> vec3f {
    let value = vec3f(1.0846837e-30, -1.0846837e-30, 4.2535296e37);
    let step = vec3f(1.9721523e-31, 1.9721523e-31, 8.507059e37);
    return round_to_multiple_vec3f(value, step);
}

@expects(vec4f(1.1832914e-30, -1.1832914e-30, 8.507059e37, 0.0))
fn test_round_to_multiple_step_limits_vec4f() -> vec4f {
    let value = vec4f(1.0846837e-30, -1.0846837e-30, 4.2535296e37, -2.1267648e37);
    let step = vec4f(1.9721523e-31, 1.9721523e-31, 8.507059e37, 8.507059e37);
    return round_to_multiple_vec4f(value, step);
}

// Inexact cases. Some multiples of these steps cannot be stored exactly.
// Each row gives (`value`, `step`, floor pair, ceil pair, nearest pair).
// Each pair contains the `f32` values immediately below and above the real
// multiple of the stored `step`; either is accepted. The pair contains the
// same value twice when that multiple can be stored exactly.
//
// Inputs within `E = 2^-23 * (|value| + 2 * step)` of a multiple, or within
// `4 * E` of a halfway point, can round to either neighbour under the contract.
// These inputs are outside those regions, so the chosen multiple is fixed;
// only the rounding needed to store it can vary.
//
// Decimal steps of `0.1`, `0.001`, and `0.3` cover inputs of both signs.

// Very large and very small decimal steps, plus inputs far from zero:
// about `12345` steps of `0.1` and `141093` steps of `0.7`.

@expects(vec4<bool>(true))
fn test_floor_to_multiple_decimal_steps_f32() -> vec4<bool> {
    let result_0 = floor_to_multiple_f32(0.73, 0.1);

    let result_1 = floor_to_multiple_f32(-0.33, 0.1);

    let result_2 = floor_to_multiple_f32(0.0437, 0.001);

    let result_3 = floor_to_multiple_f32(-123.36, 0.3);

    return vec4(
            result_0 == 0.7 || result_0 == 0.70000005,
            result_1 == -0.4 || result_1 == -0.4,
            result_2 == 0.043 || result_2 == 0.043000005,
            result_3 == -123.600006 || result_3 == -123.6,
        );
}

@expects(vec2<bool>(true))
fn test_floor_to_multiple_decimal_steps_vec2f() -> vec2<bool> {
    let value = vec2f(0.73, -0.33);
    let step = vec2f(0.1, 0.1);
    let result = floor_to_multiple_vec2f(value, step);
    let below = vec2f(0.7, -0.4);
    let above = vec2f(0.70000005, -0.4);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_floor_to_multiple_decimal_steps_vec3f() -> vec3<bool> {
    let value = vec3f(0.73, -0.33, 0.0437);
    let step = vec3f(0.1, 0.1, 0.001);
    let result = floor_to_multiple_vec3f(value, step);
    let below = vec3f(0.7, -0.4, 0.043);
    let above = vec3f(0.70000005, -0.4, 0.043000005);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_floor_to_multiple_decimal_steps_vec4f() -> vec4<bool> {
    let value = vec4f(0.73, -0.33, 0.0437, -123.36);
    let step = vec4f(0.1, 0.1, 0.001, 0.3);
    let result = floor_to_multiple_vec4f(value, step);
    let below = vec4f(0.7, -0.4, 0.043, -123.600006);
    let above = vec4f(0.70000005, -0.4, 0.043000005, -123.6);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_floor_to_multiple_inexact_magnitudes_f32() -> vec4<bool> {
    let result_0 = floor_to_multiple_f32(2.3e30, 1.0e30);

    let result_1 = floor_to_multiple_f32(-7.7e-30, 1.0e-30);

    let result_2 = floor_to_multiple_f32(1234.52, 0.1);

    let result_3 = floor_to_multiple_f32(-98765.4, 0.7);

    return vec4(
            result_0 == 2.0e30 || result_0 == 2.0e30,
            result_1 == -8.0e-30 || result_1 == -8.0e-30,
            result_2 == 1234.5 || result_2 == 1234.5001,
            result_3 == -98765.805 || result_3 == -98765.8,
        );
}

@expects(vec2<bool>(true))
fn test_floor_to_multiple_inexact_magnitudes_vec2f() -> vec2<bool> {
    let value = vec2f(2.3e30, -7.7e-30);
    let step = vec2f(1.0e30, 1.0e-30);
    let result = floor_to_multiple_vec2f(value, step);
    let below = vec2f(2.0e30, -8.0e-30);
    let above = vec2f(2.0e30, -8.0e-30);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_floor_to_multiple_inexact_magnitudes_vec3f() -> vec3<bool> {
    let value = vec3f(2.3e30, -7.7e-30, 1234.52);
    let step = vec3f(1.0e30, 1.0e-30, 0.1);
    let result = floor_to_multiple_vec3f(value, step);
    let below = vec3f(2.0e30, -8.0e-30, 1234.5);
    let above = vec3f(2.0e30, -8.0e-30, 1234.5001);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_floor_to_multiple_inexact_magnitudes_vec4f() -> vec4<bool> {
    let value = vec4f(2.3e30, -7.7e-30, 1234.52, -98765.4);
    let step = vec4f(1.0e30, 1.0e-30, 0.1, 0.7);
    let result = floor_to_multiple_vec4f(value, step);
    let below = vec4f(2.0e30, -8.0e-30, 1234.5, -98765.805);
    let above = vec4f(2.0e30, -8.0e-30, 1234.5001, -98765.8);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_ceil_to_multiple_decimal_steps_f32() -> vec4<bool> {
    let result_0 = ceil_to_multiple_f32(0.73, 0.1);

    let result_1 = ceil_to_multiple_f32(-0.33, 0.1);

    let result_2 = ceil_to_multiple_f32(0.0437, 0.001);

    let result_3 = ceil_to_multiple_f32(-123.36, 0.3);

    return vec4(
            result_0 == 0.8 || result_0 == 0.8,
            result_1 == -0.3 || result_1 == -0.29999998,
            result_2 == 0.044 || result_2 == 0.044000003,
            result_3 == -123.30001 || result_3 == -123.3,
        );
}

@expects(vec2<bool>(true))
fn test_ceil_to_multiple_decimal_steps_vec2f() -> vec2<bool> {
    let value = vec2f(0.73, -0.33);
    let step = vec2f(0.1, 0.1);
    let result = ceil_to_multiple_vec2f(value, step);
    let below = vec2f(0.8, -0.3);
    let above = vec2f(0.8, -0.29999998);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_ceil_to_multiple_decimal_steps_vec3f() -> vec3<bool> {
    let value = vec3f(0.73, -0.33, 0.0437);
    let step = vec3f(0.1, 0.1, 0.001);
    let result = ceil_to_multiple_vec3f(value, step);
    let below = vec3f(0.8, -0.3, 0.044);
    let above = vec3f(0.8, -0.29999998, 0.044000003);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_ceil_to_multiple_decimal_steps_vec4f() -> vec4<bool> {
    let value = vec4f(0.73, -0.33, 0.0437, -123.36);
    let step = vec4f(0.1, 0.1, 0.001, 0.3);
    let result = ceil_to_multiple_vec4f(value, step);
    let below = vec4f(0.8, -0.3, 0.044, -123.30001);
    let above = vec4f(0.8, -0.29999998, 0.044000003, -123.3);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_ceil_to_multiple_inexact_magnitudes_f32() -> vec4<bool> {
    let result_0 = ceil_to_multiple_f32(2.3e30, 1.0e30);

    let result_1 = ceil_to_multiple_f32(-7.7e-30, 1.0e-30);

    let result_2 = ceil_to_multiple_f32(1234.52, 0.1);

    let result_3 = ceil_to_multiple_f32(-98765.4, 0.7);

    return vec4(
            result_0 == 3.0e30 || result_0 == 3.0000002e30,
            result_1 == -7.0e-30 || result_1 == -7.0e-30,
            result_2 == 1234.6 || result_2 == 1234.6001,
            result_3 == -98765.1 || result_3 == -98765.09,
        );
}

@expects(vec2<bool>(true))
fn test_ceil_to_multiple_inexact_magnitudes_vec2f() -> vec2<bool> {
    let value = vec2f(2.3e30, -7.7e-30);
    let step = vec2f(1.0e30, 1.0e-30);
    let result = ceil_to_multiple_vec2f(value, step);
    let below = vec2f(3.0e30, -7.0e-30);
    let above = vec2f(3.0000002e30, -7.0e-30);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_ceil_to_multiple_inexact_magnitudes_vec3f() -> vec3<bool> {
    let value = vec3f(2.3e30, -7.7e-30, 1234.52);
    let step = vec3f(1.0e30, 1.0e-30, 0.1);
    let result = ceil_to_multiple_vec3f(value, step);
    let below = vec3f(3.0e30, -7.0e-30, 1234.6);
    let above = vec3f(3.0000002e30, -7.0e-30, 1234.6001);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_ceil_to_multiple_inexact_magnitudes_vec4f() -> vec4<bool> {
    let value = vec4f(2.3e30, -7.7e-30, 1234.52, -98765.4);
    let step = vec4f(1.0e30, 1.0e-30, 0.1, 0.7);
    let result = ceil_to_multiple_vec4f(value, step);
    let below = vec4f(3.0e30, -7.0e-30, 1234.6, -98765.1);
    let above = vec4f(3.0000002e30, -7.0e-30, 1234.6001, -98765.09);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_round_to_multiple_decimal_steps_f32() -> vec4<bool> {
    let result_0 = round_to_multiple_f32(0.73, 0.1);

    let result_1 = round_to_multiple_f32(-0.33, 0.1);

    let result_2 = round_to_multiple_f32(0.0437, 0.001);

    let result_3 = round_to_multiple_f32(-123.36, 0.3);

    return vec4(
            result_0 == 0.7 || result_0 == 0.70000005,
            result_1 == -0.3 || result_1 == -0.29999998,
            result_2 == 0.044 || result_2 == 0.044000003,
            result_3 == -123.30001 || result_3 == -123.3,
        );
}

@expects(vec2<bool>(true))
fn test_round_to_multiple_decimal_steps_vec2f() -> vec2<bool> {
    let value = vec2f(0.73, -0.33);
    let step = vec2f(0.1, 0.1);
    let result = round_to_multiple_vec2f(value, step);
    let below = vec2f(0.7, -0.3);
    let above = vec2f(0.70000005, -0.29999998);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_round_to_multiple_decimal_steps_vec3f() -> vec3<bool> {
    let value = vec3f(0.73, -0.33, 0.0437);
    let step = vec3f(0.1, 0.1, 0.001);
    let result = round_to_multiple_vec3f(value, step);
    let below = vec3f(0.7, -0.3, 0.044);
    let above = vec3f(0.70000005, -0.29999998, 0.044000003);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_round_to_multiple_decimal_steps_vec4f() -> vec4<bool> {
    let value = vec4f(0.73, -0.33, 0.0437, -123.36);
    let step = vec4f(0.1, 0.1, 0.001, 0.3);
    let result = round_to_multiple_vec4f(value, step);
    let below = vec4f(0.7, -0.3, 0.044, -123.30001);
    let above = vec4f(0.70000005, -0.29999998, 0.044000003, -123.3);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_round_to_multiple_inexact_magnitudes_f32() -> vec4<bool> {
    let result_0 = round_to_multiple_f32(2.3e30, 1.0e30);

    let result_1 = round_to_multiple_f32(-7.7e-30, 1.0e-30);

    let result_2 = round_to_multiple_f32(1234.52, 0.1);

    let result_3 = round_to_multiple_f32(-98765.4, 0.7);

    return vec4(
            result_0 == 2.0e30 || result_0 == 2.0e30,
            result_1 == -8.0e-30 || result_1 == -8.0e-30,
            result_2 == 1234.5 || result_2 == 1234.5001,
            result_3 == -98765.1 || result_3 == -98765.09,
        );
}

@expects(vec2<bool>(true))
fn test_round_to_multiple_inexact_magnitudes_vec2f() -> vec2<bool> {
    let value = vec2f(2.3e30, -7.7e-30);
    let step = vec2f(1.0e30, 1.0e-30);
    let result = round_to_multiple_vec2f(value, step);
    let below = vec2f(2.0e30, -8.0e-30);
    let above = vec2f(2.0e30, -8.0e-30);
    return (result == below) | (result == above);
}

@expects(vec3<bool>(true))
fn test_round_to_multiple_inexact_magnitudes_vec3f() -> vec3<bool> {
    let value = vec3f(2.3e30, -7.7e-30, 1234.52);
    let step = vec3f(1.0e30, 1.0e-30, 0.1);
    let result = round_to_multiple_vec3f(value, step);
    let below = vec3f(2.0e30, -8.0e-30, 1234.5);
    let above = vec3f(2.0e30, -8.0e-30, 1234.5001);
    return (result == below) | (result == above);
}

@expects(vec4<bool>(true))
fn test_round_to_multiple_inexact_magnitudes_vec4f() -> vec4<bool> {
    let value = vec4f(2.3e30, -7.7e-30, 1234.52, -98765.4);
    let step = vec4f(1.0e30, 1.0e-30, 0.1, 0.7);
    let result = round_to_multiple_vec4f(value, step);
    let below = vec4f(2.0e30, -8.0e-30, 1234.5, -98765.1);
    let above = vec4f(2.0e30, -8.0e-30, 1234.5001, -98765.09);
    return (result == below) | (result == above);
}

// Subnormal inputs are nonzero values with magnitude below 2^-126.
// These functions treat them as zero, whether the implementation preserves
// them or clears them before the call. Every expected result is therefore zero.
// The bit patterns encode -2^-127, 2^-127, the smallest negative subnormal
// in magnitude, and the largest positive subnormal. Each function is tested
// with its smallest supported step.

@expects(vec4f(0.0))
fn test_ceil_to_multiple_subnormal_value_f32() -> vec4f {
    return vec4f(
            ceil_to_multiple_f32(f32_from_bits(0x80400000u), 1.1754944e-38),
            ceil_to_multiple_f32(f32_from_bits(0x00400000u), 1.1754944e-38),
            ceil_to_multiple_f32(f32_from_bits(0x80000001u), 1.1754944e-38),
            ceil_to_multiple_f32(f32_from_bits(0x007fffffu), 1.1754944e-38),
        );
}

@expects(vec2f(0.0))
fn test_ceil_to_multiple_subnormal_value_vec2f() -> vec2f {
    let value = vec2f(f32_from_bits(0x80400000u), f32_from_bits(0x00400000u));
    return ceil_to_multiple_vec2f(value, vec2f(1.1754944e-38));
}

@expects(vec3f(0.0))
fn test_ceil_to_multiple_subnormal_value_vec3f() -> vec3f {
    let value = vec3f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
        );
    return ceil_to_multiple_vec3f(value, vec3f(1.1754944e-38));
}

@expects(vec4f(0.0))
fn test_ceil_to_multiple_subnormal_value_vec4f() -> vec4f {
    let value = vec4f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
            f32_from_bits(0x007fffffu),
        );
    return ceil_to_multiple_vec4f(value, vec4f(1.1754944e-38));
}

@expects(vec4f(0.0))
fn test_floor_to_multiple_subnormal_value_f32() -> vec4f {
    return vec4f(
            floor_to_multiple_f32(f32_from_bits(0x80400000u), 1.1754944e-38),
            floor_to_multiple_f32(f32_from_bits(0x00400000u), 1.1754944e-38),
            floor_to_multiple_f32(f32_from_bits(0x80000001u), 1.1754944e-38),
            floor_to_multiple_f32(f32_from_bits(0x007fffffu), 1.1754944e-38),
        );
}

@expects(vec2f(0.0))
fn test_floor_to_multiple_subnormal_value_vec2f() -> vec2f {
    let value = vec2f(f32_from_bits(0x80400000u), f32_from_bits(0x00400000u));
    return floor_to_multiple_vec2f(value, vec2f(1.1754944e-38));
}

@expects(vec3f(0.0))
fn test_floor_to_multiple_subnormal_value_vec3f() -> vec3f {
    let value = vec3f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
        );
    return floor_to_multiple_vec3f(value, vec3f(1.1754944e-38));
}

@expects(vec4f(0.0))
fn test_floor_to_multiple_subnormal_value_vec4f() -> vec4f {
    let value = vec4f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
            f32_from_bits(0x007fffffu),
        );
    return floor_to_multiple_vec4f(value, vec4f(1.1754944e-38));
}

@expects(vec4f(0.0))
fn test_round_to_multiple_subnormal_value_f32() -> vec4f {
    return vec4f(
            round_to_multiple_f32(f32_from_bits(0x80400000u), 1.9721523e-31),
            round_to_multiple_f32(f32_from_bits(0x00400000u), 1.9721523e-31),
            round_to_multiple_f32(f32_from_bits(0x80000001u), 1.9721523e-31),
            round_to_multiple_f32(f32_from_bits(0x007fffffu), 1.9721523e-31),
        );
}

@expects(vec2f(0.0))
fn test_round_to_multiple_subnormal_value_vec2f() -> vec2f {
    let value = vec2f(f32_from_bits(0x80400000u), f32_from_bits(0x00400000u));
    return round_to_multiple_vec2f(value, vec2f(1.9721523e-31));
}

@expects(vec3f(0.0))
fn test_round_to_multiple_subnormal_value_vec3f() -> vec3f {
    let value = vec3f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
        );
    return round_to_multiple_vec3f(value, vec3f(1.9721523e-31));
}

@expects(vec4f(0.0))
fn test_round_to_multiple_subnormal_value_vec4f() -> vec4f {
    let value = vec4f(
            f32_from_bits(0x80400000u),
            f32_from_bits(0x00400000u),
            f32_from_bits(0x80000001u),
            f32_from_bits(0x007fffffu),
        );
    return round_to_multiple_vec4f(value, vec4f(1.9721523e-31));
}
