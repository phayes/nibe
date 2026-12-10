// Generated from src/shaders/colour/hsv.test.wesl.j2. Do not edit.
import nibe_gpu::colour::hsl_hsv::{
    hsv_to_rgb_vec3f,
    hsv_to_rgb_vec4f,
    rgb_to_hsv_vec3f,
    rgb_to_hsv_vec4f
};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec3f, approx_eq_vec3f};

// Expected values were worked out by hand and checked in double precision
// from the decimal inputs. Tolerances are the documented bound plus 1e-7,
// which covers rounding the inputs and expected literals to `f32`.

// Documented bound for `hsv_to_rgb` at value 1, plus margin.
const rgb_tol = 2.1e-6;
// Documented bound for hue and saturation from `rgb_to_hsv`, plus margin.
const hsv_tol = 1.1e-6;

@expects(vec2<bool>(true))
fn test_hsv_to_rgb_orange_vec3f() -> vec2<bool> {
    // Hue 1/12 lies between red and yellow, so each channel takes a different
    // part of its trapezoid: full, rising halfway, and off. Saturation 0.5
    // fades that pure hue halfway to white, and value 0.8 scales the result.
    return vec2(
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(1.0 / 12.0, 1.0, 1.0)),
                vec3f(1.0, 0.5, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(1.0 / 12.0, 0.5, 0.8)),
                vec3f(0.8, 0.6, 0.4),
                rgb_tol,
                0.0,
            ),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_hsv_to_rgb_primaries_and_secondaries_vec3f() -> array<bool, 6> {
    // At full saturation and value, each sixth of a turn is a primary or
    // secondary colour, in wheel order.
    return array(
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(0.0, 1.0, 1.0)),
                vec3f(1.0, 0.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(1.0 / 6.0, 1.0, 1.0)),
                vec3f(1.0, 1.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(1.0 / 3.0, 1.0, 1.0)),
                vec3f(0.0, 1.0, 0.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(0.5, 1.0, 1.0)),
                vec3f(0.0, 1.0, 1.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(2.0 / 3.0, 1.0, 1.0)),
                vec3f(0.0, 0.0, 1.0),
                rgb_tol,
                0.0,
            ),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(5.0 / 6.0, 1.0, 1.0)),
                vec3f(1.0, 0.0, 1.0),
                rgb_tol,
                0.0,
            ),
        );
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_hsv_to_rgb_wraps_any_hue_vec3f() -> array<bool, 6> {
    // Every hue is a quarter turn plus whole turns, all exactly representable,
    // so each gives chartreuse (0.5, 1, 0). Most lie well outside [-1, 2].
    let expected = vec3f(0.5, 1.0, 0.0);
    return array(
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(0.25, 1.0, 1.0)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(-0.75, 1.0, 1.0)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(7.25, 1.0, 1.0)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(-6.75, 1.0, 1.0)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(-100.75, 1.0, 1.0)), expected, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(4096.25, 1.0, 1.0)), expected, rgb_tol, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_hsv_to_rgb_hue_extremes_vec3f() -> vec3<bool> {
    // A tiny negative hue, which `fract` may round up to a whole turn, is
    // still red. Whole-number hues of 2^23 and 2^24 are red too: adding the
    // green and blue offsets to them unreduced would round to other colours.
    let red = vec3f(1.0, 0.0, 0.0);
    return vec3(
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(-1e-9, 1.0, 1.0)), red, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(8388609.0, 1.0, 1.0)), red, rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(16777216.0, 1.0, 1.0)), red, rgb_tol, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_hsv_to_rgb_value_and_saturation_vec3f() -> vec3<bool> {
    // Value 0 is black, and saturation 0 is a grey of the value. Value 4
    // scales violet (0.5, 0, 1), faded halfway to white, to components above
    // 1; the tolerance scales with the value as documented.
    return vec3(
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(0.3, 0.8, 0.0)), vec3f(0.0), rgb_tol, 0.0),
            approx_eq_vec3f(hsv_to_rgb_vec3f(vec3f(0.3, 0.0, 0.4)), vec3f(0.4), rgb_tol, 0.0),
            approx_eq_vec3f(
                hsv_to_rgb_vec3f(vec3f(0.75, 0.5, 4.0)),
                vec3f(3.0, 2.0, 4.0),
                4.0 * rgb_tol,
                0.0,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsv_orange_vec3f() -> vec3<bool> {
    // Chroma 0.25 out of value 0.375 is saturation 2/3.
    let result = rgb_to_hsv_vec3f(vec3f(0.375, 0.25, 0.125));
    return approx_eq_each_vec3f(result, vec3f(1.0 / 12.0, 0.6666666666666666, 0.375), hsv_tol, 0.0);
}

@expects(array<bool, 4>(true, true, true, true))
fn test_rgb_to_hsv_each_sector_vec3f() -> array<bool, 4> {
    // The first three colours have chroma 0.6 and value 0.8, so saturation
    // 0.75. The largest channel is green, then blue, then red with blue above
    // green, whose hue is negative until it wraps. Hues are 2.5, 3 + 2/3 and
    // 6 - 1/3 sixths of a turn. The last is HDR: value 4 and saturation 0.5.
    return array(
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(0.2, 0.8, 0.5)),
                vec3f(0.4166666666666667, 0.75, 0.8),
                hsv_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(0.2, 0.4, 0.8)),
                vec3f(0.6111111111111112, 0.75, 0.8),
                hsv_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(0.8, 0.2, 0.4)),
                vec3f(0.9444444444444444, 0.75, 0.8),
                hsv_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(3.0, 2.0, 4.0)),
                vec3f(0.75, 0.5, 4.0),
                hsv_tol,
                0.0,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_rgb_to_hsv_tied_channels_vec3f() -> vec2<bool> {
    // Two equal largest channels give the secondary between them: yellow at
    // a sixth of a turn and cyan at half a turn.
    return vec2(
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(0.8, 0.8, 0.2)),
                vec3f(1.0 / 6.0, 0.75, 0.8),
                hsv_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rgb_to_hsv_vec3f(vec3f(0.2, 0.8, 0.8)),
                vec3f(0.5, 0.75, 0.8),
                hsv_tol,
                0.0,
            ),
        );
}

@expects(array<f32, 6>(0.0, 0.0, 0.0, 0.0, 0.0, 0.5))
fn test_rgb_to_hsv_greys_vec3f() -> array<f32, 6> {
    // Black and mid-grey have hue and saturation 0 exactly. Black checks that
    // no division by its zero value happens.
    let black = rgb_to_hsv_vec3f(vec3f(0.0));
    let grey = rgb_to_hsv_vec3f(vec3f(0.5));
    return array(black.x, black.y, black.z, grey.x, grey.y, grey.z);
}

@expects(vec3<bool>(true))
fn test_rgb_to_hsv_hue_below_one_turn_vec3f() -> vec3<bool> {
    // Blue just above green puts the hue just below a whole turn, where the
    // division can round it up to 1. The hue must stay below 1 and within
    // the bound of red, measured around the wheel.
    let result = rgb_to_hsv_vec3f(vec3f(1.0, 0.0, 1e-7));
    return vec3(
            result.x < 1.0 && (result.x <= hsv_tol || result.x >= 1.0 - hsv_tol),
            abs(result.y - 1.0) <= hsv_tol,
            result.z == 1.0,
        );
}

@expects(vec2<bool>(true))
fn test_hsv_round_trip_vec3f() -> vec2<bool> {
    // Converting to RGB and back recovers a chromatic colour. The pale colour
    // has chroma 0.24, so dividing by it magnifies the documented 2e-6 RGB
    // error to at most about 6e-6 in hue and saturation; the tolerance is
    // 1e-5 for both colours.
    let pale = vec3f(0.55, 0.3, 0.8);
    let bright = vec3f(0.9, 0.7, 2.5);
    return vec2(
            approx_eq_vec3f(rgb_to_hsv_vec3f(hsv_to_rgb_vec3f(pale)), pale, 1e-5, 0.0),
            approx_eq_vec3f(rgb_to_hsv_vec3f(hsv_to_rgb_vec3f(bright)), bright, 1e-5, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_hsv_to_rgb_keeps_alpha_vec4f() -> vec4<bool> {
    // Hue, saturation, and value convert as in `test_hsv_to_rgb_orange_vec3f`;
    // alpha comes back exactly, even outside [0, 1].
    let result = hsv_to_rgb_vec4f(vec4f(1.0 / 12.0, 0.5, 0.8, 0.25));
    let bright_alpha = hsv_to_rgb_vec4f(vec4f(1.0 / 12.0, 1.0, 1.0, 4.0));
    return vec4(
            approx_eq_vec3f(result.rgb, vec3f(0.8, 0.6, 0.4), rgb_tol, 0.0),
            result.a == 0.25,
            approx_eq_vec3f(bright_alpha.rgb, vec3f(1.0, 0.5, 0.0), rgb_tol, 0.0),
            bright_alpha.a == 4.0,
        );
}

@expects(vec4<bool>(true))
fn test_rgb_to_hsv_keeps_alpha_vec4f() -> vec4<bool> {
    // Hue, saturation, and value convert as in `test_rgb_to_hsv_orange_vec3f`
    // and the HDR case of `test_rgb_to_hsv_each_sector_vec3f`; alpha comes
    // back exactly, even outside [0, 1].
    let result = rgb_to_hsv_vec4f(vec4f(0.375, 0.25, 0.125, -0.5));
    let bright = rgb_to_hsv_vec4f(vec4f(3.0, 2.0, 4.0, 0.7));
    return vec4(
            approx_eq_vec3f(result.xyz, vec3f(1.0 / 12.0, 0.6666666666666666, 0.375), hsv_tol, 0.0),
            result.w == -0.5,
            approx_eq_vec3f(bright.xyz, vec3f(0.75, 0.5, 4.0), hsv_tol, 0.0),
            bright.w == 0.7,
        );
}
