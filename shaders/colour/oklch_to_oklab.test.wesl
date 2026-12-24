// Generated from src/shaders/colour/oklch_to_oklab.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::oklab::{oklab_to_oklch_vec3f, oklch_to_oklab_vec3f, oklch_to_oklab_vec4f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

// The reference calculation starts with each input rounded to `f32`.
// NumPy 2.4.4 converts hue from turns to radians in double precision,
// then multiplies the cosine and sine by chroma. The quarter turns
// also give simple checks by hand.
//
// `near` compares integers so fast math cannot combine the comparison
// with the conversion.

// Check lightness exactly. For `a` and `b`, allow 5e-4 times the magnitude
// of `chroma` plus another 1e-7 times that magnitude for literal rounding.
fn lab_near(lab: vec3f, lightness: f32, a: f32, b: f32, chroma: f32) -> bool {
    let tolerance = 5.001e-4 * abs(chroma);
    return lab.x == lightness && near(lab.y, a, tolerance) && near(lab.z, b, tolerance);
}

@expects(vec4<bool>(true))
fn test_oklch_to_oklab_cardinal_hues_vec3f() -> vec4<bool> {
    // Start at hue 0 on positive `a`. Each quarter turn moves the full
    // chroma to the next axis, through positive `b`, negative `a`, and
    // negative `b`.
    return vec4(
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 0.0)), 0.5, 0.2, 0.0, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 0.25)), 0.5, 0.0, 0.2, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 0.5)), 0.5, -0.2, 0.0, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 0.75)), 0.5, 0.0, -0.2, 0.2),
        );
}

@expects(vec4<bool>(true))
fn test_oklch_to_oklab_other_hues_vec3f() -> vec4<bool> {
    // At an eighth of a turn both components equal `0.2 / sqrt(2)`.
    // At a twelfth they are `0.2 * sqrt(3) / 2` and 0.1. For sRGB red,
    // expect about 0.22486 and 0.12585. The last hue makes both negative.
    return vec4(
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.4, 0.2, 0.125)),
                0.4,
                0.14142135834465194,
                0.14142135834465192,
                0.2,
            ),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.4, 0.2, 1.0 / 12.0)),
                0.4,
                0.17320508177739857,
                0.1000000041928878,
                0.2,
            ),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.6279554, 0.2576833, 0.0812052)),
                0.6279554,
                0.2248630919669643,
                0.1258462416709353,
                0.2576833,
            ),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.4, 0.3, 0.7)),
                0.4,
                -0.09270512336689556,
                -0.28531695928227996,
                0.3,
            ),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_oklch_to_oklab_wraps_any_hue_vec3f() -> array<bool, 6> {
    // The first four hues differ from a quarter turn by exact whole turns,
    // so all point along positive `b`. The remaining hues wrap from -0.3
    // to 0.7 and from 123.4 to about 0.4.
    return array(
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, -0.75)), 0.5, 0.0, 0.2, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 7.25)), 0.5, 0.0, 0.2, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, -100.75)), 0.5, 0.0, 0.2, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 4096.25)), 0.5, 0.0, 0.2, 0.2),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, 0.15, -0.3)),
                0.5,
                -0.046352561683447716,
                -0.14265847964113998,
                0.15,
            ),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, 0.25, 123.4)),
                0.5,
                -0.20225565741457574,
                0.14694437397803894,
                0.25,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_oklch_to_oklab_hue_extremes_vec3f() -> vec4<bool> {
    // A tiny negative hue gives hue 0 within tolerance. Both 2^23 + 1 and
    // 2^24 are whole turns, so they give hue 0 too. Converting them to
    // radians before wrapping can lose that precision. Just below half a
    // turn, `a` is negative and `b` is still slightly positive.
    return vec4(
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, -1e-9)), 0.5, 0.2, 0.0, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 8388609.0)), 0.5, 0.2, 0.0, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 16777216.0)), 0.5, 0.2, 0.0, 0.2),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 0.4999)),
                0.5,
                -0.19999996351224358,
                0.00012564710159930294,
                0.2,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_oklch_to_oklab_large_fractional_hues_vec3f() -> vec4<bool> {
    // These hues are exactly representable and end in 1/4, 1/8, 3/4 and 7/8
    // of a turn from the whole turn below. Converting them to radians before
    // wrapping rounds the angle by up to a quarter of a radian.
    return vec4(
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 1048576.25)), 0.5, 0.0, 0.2, 0.2),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, 0.2, 1048579.125)),
                0.5,
                0.14142135834465194,
                0.14142135834465192,
                0.2,
            ),
            lab_near(oklch_to_oklab_vec3f(vec3f(0.5, 0.2, -1048577.25)), 0.5, 0.0, -0.2, 0.2),
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, 0.2, -65537.125)),
                0.5,
                0.14142135834465194,
                -0.14142135834465192,
                0.2,
            ),
        );
}

@expects(vec3f(0.6, 0.0, 0.0))
fn test_oklch_to_oklab_zero_chroma_is_grey_vec3f() -> vec3f {
    // With zero chroma, even a nonzero hue must give exactly zero for
    // both `a` and `b`.
    return oklch_to_oklab_vec3f(vec3f(0.6, 0.0, 0.3));
}

@expects(vec3<bool>(true))
fn test_oklch_to_oklab_other_inputs_vec3f() -> vec3<bool> {
    // Chroma -0.2 at a tenth of a turn gives the same colour as 0.2 at
    // six tenths. The other cases check that lightness stays unchanged
    // outside [0, 1].
    return vec3(
            lab_near(
                oklch_to_oklab_vec3f(vec3f(0.5, -0.2, 0.1)),
                0.5,
                -0.16180340018539946,
                -0.11755705372514395,
                0.2,
            ),
            lab_near(oklch_to_oklab_vec3f(vec3f(-3.5, 0.2, 0.25)), -3.5, 0.0, 0.2, 0.2),
            lab_near(oklch_to_oklab_vec3f(vec3f(7.25, 0.2, 0.5)), 7.25, -0.2, 0.0, 0.2),
        );
}

@expects(vec2<bool>(true))
fn test_oklch_round_trip_vec3f() -> vec2<bool> {
    // Red and blue must keep their lightness exactly. Allow 7.6e-4 times
    // the chroma for each of `a` and `b` across both conversions.
    //
    // The hue error of 4e-5 turns is under 2.6e-4 radians, so it can move
    // either component by at most that fraction of the chroma. The chroma
    // itself has relative error up to 1e-6. Converting back allows another
    // 5e-4 times the chroma.
    let red = vec3f(0.6279554, 0.2248631, 0.1258463);
    let blue = vec3f(0.4520137, -0.032457, -0.3115281);
    let red_again = oklch_to_oklab_vec3f(oklab_to_oklch_vec3f(red));
    let blue_again = oklch_to_oklab_vec3f(oklab_to_oklch_vec3f(blue));
    return vec2(
            red_again.x == red.x && near(red_again.y, red.y, 7.6e-4 * 0.2577)
            && near(red_again.z, red.z, 7.6e-4 * 0.2577),
            blue_again.x == blue.x && near(blue_again.y, blue.y, 7.6e-4 * 0.3133)
            && near(blue_again.z, blue.z, 7.6e-4 * 0.3133),
        );
}

@expects(vec4<bool>(true))
fn test_oklch_to_oklab_vec4f() -> vec4<bool> {
    // Check that both hues keep their alpha. Values of 2 and -0.25
    // expose clamping.
    let quarter = oklch_to_oklab_vec4f(vec4f(0.5, 0.2, 0.25, 2.0));
    let lower = oklch_to_oklab_vec4f(vec4f(0.4, 0.3, 0.7, -0.25));
    return vec4(
            lab_near(quarter.xyz, 0.5, 0.0, 0.2, 0.2),
            quarter.w == 2.0,
            lab_near(lower.xyz, 0.4, -0.09270512336689556, -0.28531695928227996, 0.3),
            lower.w == -0.25,
        );
}
