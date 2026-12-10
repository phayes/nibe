// Generated from src/shaders/colour/mix_hue.test.wesl.j2. Do not edit.
import nibe_gpu::colour::hsl_hsv::{mix_hsl_vec3f, mix_hsv_vec3f, mix_hue_f32};
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

// Expected values were worked out by hand from the decimal inputs. The hue
// tolerance is the documented `5e-7` plus 1e-7, which covers rounding the
// inputs and expected literals to `f32`. Saturation, lightness, and value
// follow the WGSL `mix` builtin, whose result for these inputs is within a
// few ULP; `3e-7` absolute or relative allows for that.
const hue_tol = 6e-7;
const mix_tol = 3e-7;

// Returns whether `hue` is in [0, 1) and within `tol` of `expected`, measured
// around the colour wheel.
fn hue_near(hue: f32, expected: f32, tol: f32) -> bool {
    let difference = hue - expected;
    return hue >= 0.0 && hue < 1.0 && abs(difference - round(difference)) <= tol;
}

// Returns whether the HSL or HSV colour `result` matches `expected`.
fn colour_near(result: vec3f, expected: vec3f) -> bool {
    return hue_near(result.x, expected.x, hue_tol)
        && approx_eq_vec2f(result.yz, expected.yz, mix_tol, mix_tol);
}

@expects(vec4<bool>(true))
fn test_mix_hue_shorter_arc_f32() -> vec4<bool> {
    // Hues 0.1 apart blend directly. From 0.9 to 0.2 the shorter way crosses
    // red, upward through 1; from 0.1 to 0.8 it crosses red downward.
    return vec4(
            hue_near(mix_hue_f32(0.1, 0.3, 0.5), 0.2, hue_tol),
            hue_near(mix_hue_f32(0.9, 0.2, 0.25), 0.975, hue_tol),
            hue_near(mix_hue_f32(0.9, 0.2, 0.75), 0.125, hue_tol),
            hue_near(mix_hue_f32(0.1, 0.8, 0.5), 0.95, hue_tol),
        );
}

@expects(vec4<bool>(true))
fn test_mix_hue_half_turn_goes_directly_f32() -> vec4<bool> {
    // Hues exactly half a turn apart blend directly between them, as CSS
    // does: upward from 0.125 to 0.625 and downward from 0.625 to 0.125. Both
    // pass 0.375 halfway, and a quarter of the way along shows the direction.
    return vec4(
            hue_near(mix_hue_f32(0.125, 0.625, 0.5), 0.375, hue_tol),
            hue_near(mix_hue_f32(0.625, 0.125, 0.5), 0.375, hue_tol),
            hue_near(mix_hue_f32(0.125, 0.625, 0.25), 0.25, hue_tol),
            hue_near(mix_hue_f32(0.625, 0.125, 0.25), 0.5, hue_tol),
        );
}

@expects(vec4<bool>(true))
fn test_mix_hue_either_side_of_half_turn_f32() -> vec4<bool> {
    // The hues one `f32` step either side of 0.5, 0.5 - 2^-25 and
    // 0.5 + 2^-24, blended halfway with 0 in both orders. Just below half a
    // turn the shorter arc is direct, giving half the hue; just above it
    // crosses red, giving 0.75 + 2^-25. Rounding `difference + 0.5` to 1
    // just below half a turn would wrongly give about 0.75 there.
    let below = 0.4999999701976776;
    let above = 0.5000000596046448;
    return vec4(
            hue_near(mix_hue_f32(0.0, below, 0.5), 0.2499999850988388, hue_tol),
            hue_near(mix_hue_f32(0.0, above, 0.5), 0.7500000298023224, hue_tol),
            hue_near(mix_hue_f32(below, 0.0, 0.5), 0.2499999850988388, hue_tol),
            hue_near(mix_hue_f32(above, 0.0, 0.5), 0.7500000298023224, hue_tol),
        );
}

@expects(vec3<bool>(true))
fn test_mix_hue_reduces_hues_f32() -> vec3<bool> {
    // Hues outside [0, 1) are reduced to one turn: `t = 0` gives `a` and
    // `t = 1` gives `b`, both reduced. -0.1 and 2.3 are 0.9 and 0.3, whose
    // shorter arc crosses red.
    return vec3(
            hue_near(mix_hue_f32(1.25, 0.5, 0.0), 0.25, hue_tol),
            hue_near(mix_hue_f32(0.25, -1.5, 1.0), 0.5, hue_tol),
            hue_near(mix_hue_f32(-0.1, 2.3, 0.5), 0.1, hue_tol),
        );
}

@expects(vec2<bool>(true))
fn test_mix_hue_extrapolates_f32() -> vec2<bool> {
    // `t` outside [0, 1] continues along the same arc. The documented bound
    // covers only [0, 1]; these cases allow twice the usual tolerance.
    return vec2(
            hue_near(mix_hue_f32(0.1, 0.3, 2.0), 0.5, 2.0 * hue_tol),
            hue_near(mix_hue_f32(0.1, 0.3, -1.0), 0.9, 2.0 * hue_tol),
        );
}

@expects(true)
fn test_mix_hue_stays_below_one_turn_f32() -> bool {
    // From red at 0 toward the hue one `f32` step below a whole turn, the
    // shorter arc goes down by about 6e-8, so a hundredth of the way along is
    // about -6e-10. Reducing that to one turn rounds to exactly 1, which must
    // come back as 0, red.
    return hue_near(mix_hue_f32(0.0, 0.99999994039535522, 0.01), 0.0, hue_tol);
}

@expects(true)
fn test_mix_hsl_blends_components_vec3f() -> bool {
    // Hue takes the shorter arc from 0.9 to 0.1, through red; saturation and
    // lightness blend linearly.
    return colour_near(
            mix_hsl_vec3f(vec3f(0.9, 0.4, 0.2), vec3f(0.1, 0.8, 0.6), 0.25),
            vec3f(0.95, 0.5, 0.3),
        );
}

@expects(vec4<bool>(true))
fn test_mix_hsl_black_and_white_take_other_colour_vec3f() -> vec4<bool> {
    // White, and colours of lightness 1 or 0 whatever their saturation, take
    // both the hue 0.6 and the saturation 1 of the other colour, so only
    // lightness blends. Blending their own hue 0 with 0.6 would give 0.8, and
    // their own saturation would give 0.5 or 0.85. The last case blends from
    // the other side, at a quarter of the way.
    let blue = vec3f(0.6, 1.0, 0.5);
    return vec4(
            colour_near(mix_hsl_vec3f(vec3f(0.0, 0.0, 1.0), blue, 0.5), vec3f(0.6, 1.0, 0.75)),
            colour_near(mix_hsl_vec3f(vec3f(0.0, 0.7, 1.0), blue, 0.5), vec3f(0.6, 1.0, 0.75)),
            colour_near(mix_hsl_vec3f(vec3f(0.0, 0.7, 0.0), blue, 0.5), vec3f(0.6, 1.0, 0.25)),
            colour_near(mix_hsl_vec3f(blue, vec3f(0.3, 0.2, 0.0), 0.25), vec3f(0.6, 1.0, 0.375)),
        );
}

@expects(vec4<bool>(true))
fn test_mix_hsl_grey_takes_other_hue_vec3f() -> vec4<bool> {
    // A mid-grey takes the hue 0.6 of the other colour, but its saturation 0
    // still blends. Two greys blend their hues as given: a quarter of the way
    // from 0.1 to 0.3 is 0.15. Black and white together blend their hues and
    // saturations as given: a quarter of the way from 0.4 to 0.8 is 0.5,
    // which a swap of the two would make 0.7. A colour of tiny saturation is
    // not grey, so its hue 0 blends with 0.6 the shorter way, giving 0.8.
    return vec4(
            colour_near(
                mix_hsl_vec3f(vec3f(0.6, 1.0, 0.5), vec3f(0.0, 0.0, 0.5), 0.5),
                vec3f(0.6, 0.5, 0.5),
            ),
            colour_near(
                mix_hsl_vec3f(vec3f(0.1, 0.0, 0.2), vec3f(0.3, 0.0, 0.8), 0.25),
                vec3f(0.15, 0.0, 0.35),
            ),
            colour_near(
                mix_hsl_vec3f(vec3f(0.1, 0.4, 0.0), vec3f(0.3, 0.8, 1.0), 0.25),
                vec3f(0.15, 0.5, 0.25),
            ),
            colour_near(
                mix_hsl_vec3f(vec3f(0.0, 1e-6, 0.5), vec3f(0.6, 1.0, 0.5), 0.5),
                vec3f(0.8, 0.5000005, 0.5),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_mix_hsv_grey_takes_other_hue_vec3f() -> vec4<bool> {
    // Black, and a colour of value 0 whatever its saturation, take both the
    // hue 0.6 and the saturation 1 of the other colour, so only value blends.
    // A mid-grey takes only the hue, and its saturation 0 still blends. Two
    // blacks blend their hues and saturations as given.
    let blue = vec3f(0.6, 1.0, 1.0);
    return vec4(
            colour_near(mix_hsv_vec3f(vec3f(0.0), blue, 0.5), vec3f(0.6, 1.0, 0.5)),
            colour_near(mix_hsv_vec3f(vec3f(0.0, 0.8, 0.0), blue, 0.5), vec3f(0.6, 1.0, 0.5)),
            colour_near(mix_hsv_vec3f(blue, vec3f(0.0, 0.0, 0.5), 0.25), vec3f(0.6, 0.75, 0.875)),
            colour_near(
                mix_hsv_vec3f(vec3f(0.1, 0.4, 0.0), vec3f(0.3, 0.8, 0.0), 0.25),
                vec3f(0.15, 0.5, 0.0),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_mix_hsv_bright_colours_vec3f() -> vec2<bool> {
    // In HSV, value 1 with saturation 0.7 is a vivid colour, not white, so
    // its hue 0 blends with 0.6 to 0.8. HDR values above 1 blend linearly,
    // and the hue crosses red from 0.9 to 0.2.
    return vec2(
            colour_near(
                mix_hsv_vec3f(vec3f(0.0, 0.7, 1.0), vec3f(0.6, 1.0, 0.5), 0.5),
                vec3f(0.8, 0.85, 0.75),
            ),
            colour_near(
                mix_hsv_vec3f(vec3f(0.9, 0.5, 4.0), vec3f(0.2, 0.5, 2.0), 0.5),
                vec3f(0.05, 0.5, 3.0),
            ),
        );
}
