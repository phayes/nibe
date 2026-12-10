// Generated from src/shaders/colour/tone_map_filmic.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::tone_map::{
    tone_map_aces_narkowicz_f32,
    tone_map_aces_narkowicz_vec3f,
    tone_map_aces_narkowicz_vec4f
};
import nibe_gpu::colour::tone_map::{tone_map_hable_f32, tone_map_hable_vec3f, tone_map_hable_vec4f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Reference values were calculated in double precision from the formulas in
// the documentation. Hable's curve uses its original form, with the
// subtraction of `E / F`, as an independent check of the library's
// rearranged one. Each range allows the documented error, with endpoints
// rounded outward to `f32`: relative `2e-6` for ACES and `4e-6` for Hable.
// Integer comparisons in `within` keep fast math from merging the check into
// the calculation under test.
//
// Alphas are values a tone map would change, so the `vec4f` tests fail if
// alpha is mapped too.

@expects(vec4<bool>(true))
fn test_tone_map_aces_narkowicz_f32() -> vec4<bool> {
    return vec4(
            tone_map_aces_narkowicz_f32(0.0) == 0.0,
            within(tone_map_aces_narkowicz_f32(0.25), 0.3741101920604706, 0.37411171197891235),
            within(tone_map_aces_narkowicz_f32(1.0), 0.8037958145141602, 0.8037990927696228),
            within(tone_map_aces_narkowicz_f32(2.0), 0.9148532152175903, 0.9148569107055664),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_aces_narkowicz_clamps_f32() -> vec2<bool> {
    // The curve reaches 1 at about 7.24; larger inputs are clamped to 1.
    return vec2(
            tone_map_aces_narkowicz_f32(8.0) == 1.0,
            tone_map_aces_narkowicz_f32(1152921504606846976.0) == 1.0,
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_aces_narkowicz_vec3f() -> vec3<bool> {
    let mapped = tone_map_aces_narkowicz_vec3f(vec3f(0.5, 1.0, 16.0));
    return vec3(
            within(mapped.r, 0.6163057088851929, 0.6163082122802734),
            within(mapped.g, 0.8037958145141602, 0.8037990927696228),
            mapped.b == 1.0,
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_aces_narkowicz_vec4f() -> vec4<bool> {
    let mapped = tone_map_aces_narkowicz_vec4f(vec4f(0.5, 1.0, 16.0, 2.0));
    return vec4(
            within(mapped.r, 0.6163057088851929, 0.6163082122802734),
            within(mapped.g, 0.8037958145141602, 0.8037990927696228),
            mapped.b == 1.0,
            mapped.a == 2.0,
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_hable_f32() -> vec4<bool> {
    return vec4(
            tone_map_hable_f32(0.0, 11.2) == 0.0,
            within(tone_map_hable_f32(1.0, 11.2), 0.30429932475090027, 0.30430179834365845),
            // The white point maps to 1.
            within(tone_map_hable_f32(11.2, 11.2), 0.9999959468841553, 1.0000040531158447),
            // Above the white point the result exceeds 1.
            within(tone_map_hable_f32(20.0, 11.2), 1.1088634729385376, 1.108872413635254),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_hable_other_white_and_extremes_f32() -> vec4<bool> {
    return vec4(
            // The largest supported input, 2^60, stays finite and approaches
            // the limit (1 - E / F) / f(11.2), about 1.2871.
            within(
                tone_map_hable_f32(1152921504606846976.0, 11.2),
                1.2871214151382446,
                1.2871317863464355,
            ),
            // A white point of 4 rescales the same curve: f(1) / f(4).
            within(tone_map_hable_f32(1.0, 4.0), 0.42664486169815063, 0.4266483187675476),
            within(tone_map_hable_f32(0.25, 4.0), 0.1284867376089096, 0.12848778069019318),
            // A very dark input, 2^-100, keeps its relative accuracy. The
            // original form, which subtracts `E / F`, loses every digit here, so
            // this reference is the input times the curve's slope at zero,
            // B (C F - E) / (D F^2), divided by f(11.2).
            within(
                tone_map_hable_f32(7.888609052210118e-31, 11.2),
                3.021904218266227e-31,
                3.021928433449854e-31,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_hable_vec3f() -> vec3<bool> {
    let mapped = tone_map_hable_vec3f(vec3f(0.0, 1.0, 4.0), 11.2);
    return vec3(
            mapped.r == 0.0,
            within(mapped.g, 0.30429932475090027, 0.30430179834365845),
            within(mapped.b, 0.7132351398468018, 0.713240921497345),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_hable_vec4f() -> vec4<bool> {
    let mapped = tone_map_hable_vec4f(vec4f(0.0, 1.0, 4.0, -0.25), 11.2);
    return vec4(
            mapped.r == 0.0,
            within(mapped.g, 0.30429932475090027, 0.30430179834365845),
            within(mapped.b, 0.7132351398468018, 0.713240921497345),
            mapped.a == -0.25,
        );
}
