// Generated from src/shaders/colour/tone_map_reinhard.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::tone_map::{
    tone_map_reinhard_f32,
    tone_map_reinhard_vec3f,
    tone_map_reinhard_vec4f
};
import nibe_gpu::colour::tone_map::{
    tone_map_reinhard_extended_f32,
    tone_map_reinhard_extended_vec3f,
    tone_map_reinhard_extended_vec4f
};
import nibe_gpu::colour::tone_map::{
    tone_map_reinhard_luminance_vec3f,
    tone_map_reinhard_luminance_vec4f
};
import nibe_gpu::colour::tone_map::{
    tone_map_reinhard_extended_luminance_vec3f,
    tone_map_reinhard_extended_luminance_vec4f
};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Reference values were calculated in double precision from the formulas in
// the documentation, with the ITU-R BT.709 luminance weights written exactly.
// Each range allows the documented relative error (`1e-6` for the plain
// forms, `2e-6` for the extended forms), with endpoints rounded outward to
// `f32`. Integer comparisons in `within` keep fast math from merging the
// check into the calculation under test.
//
// Alphas are values a tone map would change (`2`, `-0.25`, `0.25`, `-1.5`),
// so the `vec4f` tests fail if alpha is mapped too.

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_f32() -> vec4<bool> {
    return vec4(
            tone_map_reinhard_f32(0.0) == 0.0,
            // 1 / (1 + 1) = 0.5.
            within(tone_map_reinhard_f32(1.0), 0.4999994933605194, 0.500000536441803),
            // 3 / (1 + 3) = 0.75.
            within(tone_map_reinhard_f32(3.0), 0.7499992251396179, 0.7500007748603821),
            // 2^60 approaches 1 and must not exceed it by more than the error bound.
            within(
                tone_map_reinhard_f32(1152921504606846976.0),
                0.9999989867210388,
                1.000001072883606,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_reinhard_vec3f() -> vec3<bool> {
    // Each channel maps separately: 0.25 -> 0.2, 1 -> 0.5, 4 -> 0.8.
    let mapped = tone_map_reinhard_vec3f(vec3f(0.25, 1.0, 4.0));
    return vec3(
            within(mapped.r, 0.19999979436397552, 0.20000021159648895),
            within(mapped.g, 0.4999994933605194, 0.500000536441803),
            within(mapped.b, 0.7999991774559021, 0.8000008463859558),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_vec4f() -> vec4<bool> {
    let mapped = tone_map_reinhard_vec4f(vec4f(0.25, 1.0, 4.0, 2.0));
    return vec4(
            within(mapped.r, 0.19999979436397552, 0.20000021159648895),
            within(mapped.g, 0.4999994933605194, 0.500000536441803),
            within(mapped.b, 0.7999991774559021, 0.8000008463859558),
            mapped.a == 2.0,
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_extended_f32() -> vec4<bool> {
    return vec4(
            // The white point maps to 1.
            within(
                tone_map_reinhard_extended_f32(4.0, 4.0),
                0.9999979734420776,
                1.0000020265579224,
            ),
            // 1 * (1 + 1 / 16) / 2 = 0.53125.
            within(tone_map_reinhard_extended_f32(1.0, 4.0), 0.531248927116394, 0.531251072883606),
            // Above the white point the result exceeds 1: 8 * 1.5 / 9 = 4 / 3.
            within(
                tone_map_reinhard_extended_f32(8.0, 4.0),
                1.3333306312561035,
                1.3333361148834229,
            ),
            tone_map_reinhard_extended_f32(0.0, 4.0) == 0.0,
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_reinhard_extended_white_limits_f32() -> vec2<bool> {
    return vec2(
            // A very large white point approaches plain Reinhard: 3 -> 0.75.
            within(
                tone_map_reinhard_extended_f32(3.0, 1073741824.0),
                0.7499984502792358,
                0.7500015497207642,
            ),
            // The smallest documented white point, 2^-30, with the largest
            // supported input, 2^60, stays finite: about 2^120.
            within(
                tone_map_reinhard_extended_f32(1152921504606846976.0, 9.313225746154785e-10),
                1.3292253020273904e+36,
                1.3292306895424414e+36,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_reinhard_extended_vec3f() -> vec3<bool> {
    let mapped = tone_map_reinhard_extended_vec3f(vec3f(0.0, 1.0, 4.0), 4.0);
    return vec3(
            mapped.r == 0.0,
            within(mapped.g, 0.531248927116394, 0.531251072883606),
            within(mapped.b, 0.9999979734420776, 1.0000020265579224),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_extended_vec4f() -> vec4<bool> {
    let mapped = tone_map_reinhard_extended_vec4f(vec4f(0.0, 1.0, 4.0, -0.25), 4.0);
    return vec4(
            mapped.r == 0.0,
            within(mapped.g, 0.531248927116394, 0.531251072883606),
            within(mapped.b, 0.9999979734420776, 1.0000020265579224),
            mapped.a == -0.25,
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_reinhard_luminance_colour_vec3f() -> vec3<bool> {
    // The luminance of (0.5, 2, 8) is 2.1143, so every channel is divided by
    // 3.1143. Per-channel Reinhard would give (0.333, 0.667, 0.889) instead.
    let mapped = tone_map_reinhard_luminance_vec3f(vec3f(0.5, 2.0, 8.0));
    return vec3(
            within(mapped.r, 0.16054955124855042, 0.16054989397525787),
            within(mapped.g, 0.6421982049942017, 0.6421995759010315),
            within(mapped.b, 2.5687928199768066, 2.568798303604126),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_luminance_grey_blue_black_vec3f() -> vec4<bool> {
    // A grey maps like plain Reinhard: 3 -> 0.75 in every channel.
    let grey = tone_map_reinhard_luminance_vec3f(vec3f(3.0));
    // Pure blue of 10 has luminance 0.722: 10 / 1.722 = 5.8072.
    let blue = tone_map_reinhard_luminance_vec3f(vec3f(0.0, 0.0, 10.0));
    return vec4(
            within(grey.r, 0.7499992251396179, 0.7500007748603821)
            && within(grey.g, 0.7499992251396179, 0.7500007748603821)
            && within(grey.b, 0.7499992251396179, 0.7500007748603821),
            within(blue.b, 5.807194709777832, 5.807207107543945),
            blue.r == 0.0 && blue.g == 0.0,
            all(tone_map_reinhard_luminance_vec3f(vec3f(0.0)) == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_luminance_vec4f() -> vec4<bool> {
    let mapped = tone_map_reinhard_luminance_vec4f(vec4f(0.5, 2.0, 8.0, 0.25));
    return vec4(
            within(mapped.r, 0.16054955124855042, 0.16054989397525787),
            within(mapped.g, 0.6421982049942017, 0.6421995759010315),
            within(mapped.b, 2.5687928199768066, 2.568798303604126),
            mapped.a == 0.25,
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_reinhard_extended_luminance_colour_vec3f() -> vec3<bool> {
    // The luminance of (0.5, 2, 8) is 2.1143. With white 4, every channel is
    // multiplied by (1 + 2.1143 / 16) / 3.1143.
    let mapped = tone_map_reinhard_extended_luminance_vec3f(vec3f(0.5, 2.0, 8.0), 4.0);
    return vec3(
            within(mapped.r, 0.18176499009132385, 0.18176573514938354),
            within(mapped.g, 0.7270599603652954, 0.7270629405975342),
            within(mapped.b, 2.9082398414611816, 2.9082517623901367),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_extended_luminance_grey_vec3f() -> vec4<bool> {
    // A grey of the white point maps to 1; a grey of 1 maps to 0.53125.
    let white = tone_map_reinhard_extended_luminance_vec3f(vec3f(4.0), 4.0);
    let one = tone_map_reinhard_extended_luminance_vec3f(vec3f(1.0), 4.0);
    // The smallest documented white point, 2^-30, with a grey of 2^40 stays
    // finite: about 2^100.
    let large = tone_map_reinhard_extended_luminance_vec3f(
            vec3f(1099511627776.0),
            9.313225746154785e-10,
        );
    return vec4(
            within(white.r, 0.9999979734420776, 1.0000020265579224)
            && within(white.g, 0.9999979734420776, 1.0000020265579224)
            && within(white.b, 0.9999979734420776, 1.0000020265579224),
            within(one.r, 0.531248927116394, 0.531251072883606)
            && within(one.g, 0.531248927116394, 0.531251072883606)
            && within(one.b, 0.531248927116394, 0.531251072883606),
            within(large.r, 1.2676480312608627e+30, 1.267653169195596e+30)
            && within(large.g, 1.2676480312608627e+30, 1.267653169195596e+30)
            && within(large.b, 1.2676480312608627e+30, 1.267653169195596e+30),
            all(tone_map_reinhard_extended_luminance_vec3f(vec3f(0.0), 4.0) == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_reinhard_extended_luminance_vec4f() -> vec4<bool> {
    let mapped = tone_map_reinhard_extended_luminance_vec4f(vec4f(0.5, 2.0, 8.0, -1.5), 4.0);
    return vec4(
            within(mapped.r, 0.18176499009132385, 0.18176573514938354),
            within(mapped.g, 0.7270599603652954, 0.7270629405975342),
            within(mapped.b, 2.9082398414611816, 2.9082517623901367),
            mapped.a == -1.5,
        );
}
