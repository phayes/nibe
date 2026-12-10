// Generated from src/shaders/colour/hsl.test.wesl.j2. Do not edit.
import nibe_gpu::colour::hsl_hsv::{
    hsl_to_rgb_vec3f,
    hsl_to_rgb_vec4f,
    rgb_to_hsl_vec3f,
    rgb_to_hsl_vec4f
};
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec3f,
    approx_eq_rel_f32,
    approx_eq_vec2f,
    approx_eq_vec3f
};

// Expected values were worked out by hand and checked in double precision
// from the decimal inputs. Tolerances are the documented bound plus 1e-7,
// which covers rounding the inputs and expected literals to `f32`.

// Documented bound for `hsl_to_rgb`, plus margin.
const rgb_tol = 2.1e-6;
// Documented bound for `rgb_to_hsl`, plus margin.
const hsl_tol = 1.1e-6;

@expects(vec3<bool>(true))
fn test_hsl_to_rgb_orange_vec3f() -> vec3<bool> {
    // Hue 1/12 lies between red and yellow, so each channel takes a different
    // part of its trapezoid: full, rising halfway, and off. Chroma is
    // (1 - |2 * 0.25 - 1|) * 0.5 = 0.25, centred on lightness 0.25.
    let result = hsl_to_rgb_vec3f(vec3f(1.0 / 12.0, 0.5, 0.25));
    return approx_eq_each_vec3f(result, vec3f(0.375, 0.25, 0.125), rgb_tol, 0.0);
}

@expects(vec3<bool>(true))
fn test_hsl_to_rgb_dark_red_vec3f() -> vec3<bool> {
    // Below lightness 0.5 the chroma is twice the lightness, so pure red at
    // lightness 0.25 is (0.5, 0, 0). This catches a mix-up between the
    // formulas for lightness below and above 0.5.
    let result = hsl_to_rgb_vec3f(vec3f(0.0, 1.0, 0.25));
    return approx_eq_each_vec3f(result, vec3f(0.5, 0.0, 0.0), rgb_tol, 0.0);
}

@expects(vec4<bool>(true))
fn test_hsl_to_rgb_near_black_vec3f() -> vec4<bool> {
    // At lightness 2e-8 and full saturation, red is (4e-8, 0, 0) and orange
    // (4e-8, 2e-8, 0). The components must also be nonnegative: computing
    // the chroma as `1 - |2 l - 1|` cancels here and overestimates it, which
    // pushes the smallest components below zero. The tolerance is the
    // documented `4e-6 * l` plus `1e-7 * l`, which covers rounding 2e-8 to
    // `f32`, so a result of the wrong magnitude fails.
    let l = 2e-8;
    let tol = 4.1e-6 * l;
    let red = hsl_to_rgb_vec3f(vec3f(0.0, 1.0, l));
    let orange = hsl_to_rgb_vec3f(vec3f(1.0 / 12.0, 1.0, l));
    return vec4(
            approx_eq_vec3f(red, vec3f(4e-8, 0.0, 0.0), tol, 0.0),
            all(red >= vec3f(0.0)),
            approx_eq_vec3f(orange, vec3f(4e-8, 2e-8, 0.0), tol, 0.0),
            all(orange >= vec3f(0.0)),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_hsl_to_rgb_primaries_and_secondaries_vec3f() -> array<bool, 6> {
    // At full saturation and lightness 0.5, each sixth of a turn is a
    // primary or secondary colour, in wheel order.
    return array(
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(0.0, 1.0, 0.5)),
                vec3f(1.0, 0.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(1.0 / 6.0, 1.0, 0.5)),
                vec3f(1.0, 1.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(1.0 / 3.0, 1.0, 0.5)),
                vec3f(0.0, 1.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(0.5, 1.0, 0.5)),
                vec3f(0.0, 1.0, 1.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(2.0 / 3.0, 1.0, 0.5)),
                vec3f(0.0, 0.0, 1.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(5.0 / 6.0, 1.0, 0.5)),
                vec3f(1.0, 0.0, 1.0),
                rgb_tol,
                0.0,
            ),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_hsl_to_rgb_wraps_any_hue_vec3f() -> array<bool, 6> {
    // Every hue is a quarter turn plus whole turns, all exactly representable,
    // so each gives chartreuse (0.5, 1, 0). Most lie well outside [-1, 2].
    let expected = vec3f(0.5, 1.0, 0.0);
    return array(
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(0.25, 1.0, 0.5)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(-0.75, 1.0, 0.5)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(7.25, 1.0, 0.5)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(-6.75, 1.0, 0.5)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(-100.75, 1.0, 0.5)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(4096.25, 1.0, 0.5)), expected, rgb_tol, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_hsl_to_rgb_hue_extremes_vec3f() -> vec3<bool> {
    // A tiny negative hue, which `fract` may round up to a whole turn, is
    // still red. Whole-number hues of 2^23 and 2^24 are red too: adding the
    // green and blue offsets to them unreduced would round to other colours.
    let red = vec3f(1.0, 0.0, 0.0);
    return vec3(
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(-1e-9, 1.0, 0.5)), red, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(8388609.0, 1.0, 0.5)), red, rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(16777216.0, 1.0, 0.5)), red, rgb_tol, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_hsl_to_rgb_lightness_and_saturation_vec3f() -> vec4<bool> {
    // Lightness 0 and 1 give black and white at any hue and saturation, and
    // saturation 0 gives a grey of the lightness. Lightness 0.75 halves the
    // chroma: blue (0, 0, 1) becomes (0.5, 0.5, 1).
    return vec4(
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(0.3, 0.8, 0.0)), vec3f(0.0), rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(0.3, 0.8, 1.0)), vec3f(1.0), rgb_tol, 0.0),
            approx_eq_vec3f(hsl_to_rgb_vec3f(vec3f(0.3, 0.0, 0.4)), vec3f(0.4), rgb_tol, 0.0),
            approx_eq_vec3f(
                hsl_to_rgb_vec3f(vec3f(2.0 / 3.0, 1.0, 0.75)),
                vec3f(0.5, 0.5, 1.0),
                rgb_tol,
                0.0,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsl_orange_vec3f() -> vec3<bool> {
    // The inverse of `test_hsl_to_rgb_orange_vec3f`.
    let result = rgb_to_hsl_vec3f(vec3f(0.375, 0.25, 0.125));
    return approx_eq_each_vec3f(result, vec3f(1.0 / 12.0, 0.5, 0.25), hsl_tol, 0.0);
}

@expects(array<bool, 4>(true, true, true, true))
fn test_rgb_to_hsl_each_sector_vec3f() -> array<bool, 4> {
    // Each colour has chroma 0.6 and lightness 0.5, so saturation 0.6. The
    // largest channel is green, then blue, then red with blue above green,
    // whose hue is negative until it wraps. Hues are 2.5, 3 + 2/3 and
    // 6 - 1/3 sixths of a turn.
    return array(
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.2, 0.8, 0.5)),
                vec3f(0.4166666666666667, 0.6, 0.5),
                hsl_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.2, 0.4, 0.8)),
                vec3f(0.6111111111111112, 0.6, 0.5),
                hsl_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.8, 0.2, 0.4)),
                vec3f(0.9444444444444444, 0.6, 0.5),
                hsl_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.6, 0.1, 0.1)),
                vec3f(0.0, 5.0 / 7.0, 0.35),
                hsl_tol,
                0.0,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_rgb_to_hsl_tied_channels_vec3f() -> vec2<bool> {
    // Two equal largest channels give the secondary between them: yellow at
    // a sixth of a turn and cyan at half a turn.
    return vec2(
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.8, 0.8, 0.2)),
                vec3f(1.0 / 6.0, 0.6, 0.5),
                hsl_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsl_vec3f(vec3f(0.2, 0.8, 0.8)),
                vec3f(0.5, 0.6, 0.5),
                hsl_tol,
                0.0,
            ),
        );
}

@expects(array<f32, 9>(0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.5))
fn test_rgb_to_hsl_greys_vec3f() -> array<f32, 9> {
    // Black, white, and mid-grey have hue and saturation 0 exactly. White
    // checks that no division by its zero headroom happens.
    let black = rgb_to_hsl_vec3f(vec3f(0.0));
    let white = rgb_to_hsl_vec3f(vec3f(1.0));
    let grey = rgb_to_hsl_vec3f(vec3f(0.5));
    return array(black.x, black.y, black.z, white.x, white.y, white.z, grey.x, grey.y, grey.z);
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsl_near_white_vec3f() -> vec3<bool> {
    // Green and blue are 3 * 2^-24 below 1, so the colour is a fully
    // saturated pale red. Its lightness is 1 - 1.5 * 2^-24, which rounds in
    // `f32`, so a divisor built from the rounded lightness, `1 - |2 l - 1|`,
    // would be off by a third.
    let near_one = 0.99999982118606567;
    let result = rgb_to_hsl_vec3f(vec3f(1.0, near_one, near_one));
    return approx_eq_each_vec3f(result, vec3f(0.0, 1.0, 0.99999991059303284), hsl_tol, 0.0);
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsl_near_white_two_at_max_vec3f() -> vec3<bool> {
    // Red and green are 1 and blue is 2^-24 below, a fully saturated pale
    // yellow; red wins the tie for largest, giving hue 1/6. The divisor
    // `2 - hi - lo` would cancel here, as its sum rounds to 2 in `f32`.
    let result = rgb_to_hsl_vec3f(vec3f(1.0, 1.0, 0.99999994039535522));
    return approx_eq_each_vec3f(result, vec3f(1.0 / 6.0, 1.0, 0.99999997019767761), hsl_tol, 0.0);
}

@expects(vec4<bool>(true))
fn test_rgb_to_hsl_near_black_vec3f() -> vec4<bool> {
    // Near black the divisor `1 - |2 l - 1|` is twice the lightness. Red
    // 2^-20 alone is fully saturated with lightness 2^-21. Red 3 * 2^-20
    // over grey 2^-20 has chroma 2^-19 and lightness 2^-19, so saturation
    // 0.5. Hue is 0 for both. Lightness is checked against its documented
    // relative bound, so a result of the wrong magnitude fails.
    let red = rgb_to_hsl_vec3f(vec3f(9.5367431640625e-7, 0.0, 0.0));
    let dull = rgb_to_hsl_vec3f(vec3f(2.86102294921875e-6, 9.5367431640625e-7, 9.5367431640625e-7));
    return vec4(
            approx_eq_vec2f(red.xy, vec2f(0.0, 1.0), hsl_tol, 0.0),
            approx_eq_rel_f32(red.z, 4.76837158203125e-7, 1e-7),
            approx_eq_vec2f(dull.xy, vec2f(0.0, 0.5), hsl_tol, 0.0),
            approx_eq_rel_f32(dull.z, 1.9073486328125e-6, 1e-7),
        );
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsl_near_white_partly_saturated_vec3f() -> vec3<bool> {
    // Red is 2^-23 and green and blue 5 * 2^-24 below 1, so the chroma is
    // 3 * 2^-24 and `1 - |2 l - 1|` is 7 * 2^-24: saturation 3/7. Both the
    // distance to white and the chroma contribute to that divisor here.
    let hi = 0.99999988079071045;
    let lo = 0.99999970197677612;
    let result = rgb_to_hsl_vec3f(vec3f(hi, lo, lo));
    return approx_eq_each_vec3f(
            result,
            vec3f(0.0, 0.42857142857142855, 0.99999979138374329),
            hsl_tol,
            0.0,
        );
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsl_hue_below_one_turn_vec3f() -> vec3<bool> {
    // Blue just above green puts the hue just below a whole turn, where the
    // division can round it up to 1. The hue must stay below 1 and within
    // the bound of red, measured around the wheel.
    let result = rgb_to_hsl_vec3f(vec3f(1.0, 0.0, 1e-7));
    return vec3(
            result.x < 1.0 && (result.x <= hsl_tol || result.x >= 1.0 - hsl_tol),
            abs(result.y - 1.0) <= hsl_tol,
            abs(result.z - 0.5) <= hsl_tol,
        );
}

@expects(vec2<bool>(true))
fn test_hsl_round_trip_vec3f() -> vec2<bool> {
    // Converting to RGB and back recovers a chromatic colour. Saturation 0.3
    // and lightness 0.8 make a pale colour with chroma 0.12 and divisor
    // `1 - |2 l - 1|` of 0.4. Dividing by them magnifies the documented 2e-6
    // RGB error to at most about 1.3e-5 in saturation and 1.1e-5 in hue, so
    // the tolerance is 2e-5 for both colours.
    let pale = vec3f(0.55, 0.3, 0.8);
    let dark = vec3f(0.9, 0.7, 0.15);
    return vec2(
            approx_eq_vec3f(rgb_to_hsl_vec3f(hsl_to_rgb_vec3f(pale)), pale, 2e-5, 0.0),
            approx_eq_vec3f(rgb_to_hsl_vec3f(hsl_to_rgb_vec3f(dark)), dark, 2e-5, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_hsl_to_rgb_keeps_alpha_vec4f() -> vec4<bool> {
    // Hue, saturation, and lightness convert as in
    // `test_hsl_to_rgb_orange_vec3f`; alpha comes back exactly, even outside
    // [0, 1].
    let result = hsl_to_rgb_vec4f(vec4f(1.0 / 12.0, 0.5, 0.25, 2.0));
    let negative_alpha = hsl_to_rgb_vec4f(vec4f(0.0, 1.0, 0.25, -0.75));
    return vec4(
            approx_eq_vec3f(result.rgb, vec3f(0.375, 0.25, 0.125), rgb_tol, 0.0),
            result.a == 2.0,
            approx_eq_vec3f(negative_alpha.rgb, vec3f(0.5, 0.0, 0.0), rgb_tol, 0.0),
            negative_alpha.a == -0.75,
        );
}

@expects(vec4<bool>(true))
fn test_rgb_to_hsl_keeps_alpha_vec4f() -> vec4<bool> {
    // The inverse of `test_hsl_to_rgb_keeps_alpha_vec4f`, with other alphas.
    let result = rgb_to_hsl_vec4f(vec4f(0.375, 0.25, 0.125, 0.6));
    let negative_alpha = rgb_to_hsl_vec4f(vec4f(0.5, 0.0, 0.0, -3.5));
    return vec4(
            approx_eq_vec3f(result.xyz, vec3f(1.0 / 12.0, 0.5, 0.25), hsl_tol, 0.0),
            result.w == 0.6,
            approx_eq_vec3f(negative_alpha.xyz, vec3f(0.0, 1.0, 0.25), hsl_tol, 0.0),
            negative_alpha.w == -3.5,
        );
}
