// Generated from src/shaders/colour/tone_map_exponential.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::tone_map::{
    tone_map_exponential_f32,
    tone_map_exponential_vec3f,
    tone_map_exponential_vec4f
};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Reference values of 1 - e^-x were calculated in double precision. Each
// range allows the documented absolute error of `1e-6`, with endpoints
// rounded outward to `f32`. Integer comparisons in `within` keep fast math
// from merging the check into the calculation under test.
//
// The alpha, `0.25`, would change if it were mapped too.

@expects(vec4<bool>(true))
fn test_tone_map_exponential_f32() -> vec4<bool> {
    return vec4(
            within(tone_map_exponential_f32(0.0), -0.000001, 0.000001),
            within(tone_map_exponential_f32(0.5), 0.39346832036972046, 0.3934703469276428),
            within(tone_map_exponential_f32(1.0), 0.6321195363998413, 0.6321215629577637),
            within(tone_map_exponential_f32(1152921504606846976.0), 0.999999, 1.000001),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_exponential_vec3f() -> vec3<bool> {
    let mapped = tone_map_exponential_vec3f(vec3f(0.5, 1.0, 2.0));
    return vec3(
            within(mapped.r, 0.39346832036972046, 0.3934703469276428),
            within(mapped.g, 0.6321195363998413, 0.6321215629577637),
            within(mapped.b, 0.8646636605262756, 0.8646657466888428),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_exponential_vec4f() -> vec4<bool> {
    let mapped = tone_map_exponential_vec4f(vec4f(0.5, 1.0, 2.0, 0.25));
    return vec4(
            within(mapped.r, 0.39346832036972046, 0.3934703469276428),
            within(mapped.g, 0.6321195363998413, 0.6321215629577637),
            within(mapped.b, 0.8646636605262756, 0.8646657466888428),
            mapped.a == 0.25,
        );
}
