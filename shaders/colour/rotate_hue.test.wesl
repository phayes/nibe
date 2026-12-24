// Generated from src/shaders/colour/rotate_hue.test.wesl.j2. Do not edit.
import nibe_gpu::colour::hsl_hsv::{rotate_hue_vec3f, rotate_hue_vec4f};
import nibe_gpu::math::float::comparison::approx_eq_vec3f;

// Expected values were worked out by hand and checked in double precision
// from the decimal inputs. Each tolerance is the documented bound,
// `1e-5 * c + 3e-7 * m` for chroma `c` and largest magnitude `m`, plus 1e-7
// scaled by `m`, which covers rounding the inputs and expected literals to
// `f32`.

// Bound for colours with chroma 0.6 and largest component 0.9 or less.
const unit_tol = 6.4e-6;

@expects(vec2<bool>(true))
fn test_rotate_hue_third_turn_permutes_channels_vec3f() -> vec2<bool> {
    // A third of a turn moves each primary to the next, so red takes the old
    // blue, green the old red, and blue the old green. A negative third goes
    // the other way.
    let rgb = vec3f(0.2, 0.8, 0.5);
    return vec2(
            approx_eq_vec3f(rotate_hue_vec3f(rgb, 1.0 / 3.0), vec3f(0.5, 0.2, 0.8), unit_tol, 0.0),
            approx_eq_vec3f(rotate_hue_vec3f(rgb, -1.0 / 3.0), vec3f(0.8, 0.5, 0.2), unit_tol, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_rotate_hue_between_primaries_vec3f() -> vec3<bool> {
    // These turns land the hue between primaries, so one channel lies on the
    // sloped part of its trapezoid. Hue 11/12 plus 0.1 crosses red, and hue
    // 7/12 plus 3/8 lands at 23/24. Half a turn gives the complement, with the
    // largest and smallest channels swapped and the middle one unchanged.
    return vec3(
            approx_eq_vec3f(
                rotate_hue_vec3f(vec3f(0.9, 0.3, 0.6), 0.1),
                vec3f(0.9, 0.36, 0.3),
                unit_tol,
                0.0,
            ),
            approx_eq_vec3f(
                rotate_hue_vec3f(vec3f(0.25, 0.5, 0.75), 0.375),
                vec3f(0.75, 0.25, 0.375),
                5.3e-6,
                0.0,
            ),
            approx_eq_vec3f(
                rotate_hue_vec3f(vec3f(0.8, 0.6, 0.4), 0.5),
                vec3f(0.4, 0.6, 0.8),
                4.4e-6,
                0.0,
            ),
        );
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_rotate_hue_wraps_any_turns_vec3f() -> array<bool, 5> {
    // Orange at hue 1/12 turned by a quarter turn plus whole turns is green
    // (0.4, 0.8, 0.4). The turns are exactly representable.
    let rgb = vec3f(0.8, 0.6, 0.4);
    let expected = vec3f(0.4, 0.8, 0.4);
    return array(
            approx_eq_vec3f(rotate_hue_vec3f(rgb, 0.25), expected, 4.4e-6, 0.0),
            approx_eq_vec3f(rotate_hue_vec3f(rgb, 1.25), expected, 4.4e-6, 0.0),
            approx_eq_vec3f(rotate_hue_vec3f(rgb, -0.75), expected, 4.4e-6, 0.0),
            approx_eq_vec3f(rotate_hue_vec3f(rgb, -512.75), expected, 4.4e-6, 0.0),
            approx_eq_vec3f(rotate_hue_vec3f(rgb, -4096.75), expected, 4.4e-6, 0.0),
        );
}

@expects(array<f32, 9>(0.3, 0.3, 0.3, 0.0, 0.0, 0.0, 5.0, 5.0, 5.0))
fn test_rotate_hue_greys_unchanged_vec3f() -> array<f32, 9> {
    // Greys have no hue to turn, so they come back exactly, including black
    // and an HDR grey.
    let grey = rotate_hue_vec3f(vec3f(0.3), 0.37);
    let black = rotate_hue_vec3f(vec3f(0.0), -0.6);
    let bright = rotate_hue_vec3f(vec3f(5.0), 0.2);
    return array(grey.x, grey.y, grey.z, black.x, black.y, black.z, bright.x, bright.y, bright.z);
}

@expects(vec2<bool>(true))
fn test_rotate_hue_outside_unit_range_vec3f() -> vec2<bool> {
    // A negative component and HDR components above 1 keep their largest and
    // smallest values. Chroma 0.6 and magnitude 0.4 give a bound of 6.2e-6;
    // chroma 2 and magnitude 4 give 2.16e-5.
    return vec2(
            approx_eq_vec3f(
                rotate_hue_vec3f(vec3f(-0.2, 0.4, 0.1), 1.0 / 3.0),
                vec3f(0.1, -0.2, 0.4),
                6.2e-6,
                0.0,
            ),
            approx_eq_vec3f(
                rotate_hue_vec3f(vec3f(3.0, 2.0, 4.0), 1.0 / 3.0),
                vec3f(4.0, 3.0, 2.0),
                2.16e-5,
                0.0,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_rotate_hue_keeps_alpha_vec4f() -> vec4<bool> {
    // Red, green, and blue turn as for `vec3f`; alpha comes back exactly, even
    // outside [0, 1].
    let turned = rotate_hue_vec4f(vec4f(0.2, 0.8, 0.5, 0.25), 1.0 / 3.0);
    let bright_alpha = rotate_hue_vec4f(vec4f(0.8, 0.6, 0.4, 2.5), 0.25);
    let negative_alpha = rotate_hue_vec4f(vec4f(0.3, 0.3, 0.3, -1.5), 0.4);
    return vec4(
            approx_eq_vec3f(turned.rgb, vec3f(0.5, 0.2, 0.8), unit_tol, 0.0) && turned.a == 0.25,
            approx_eq_vec3f(bright_alpha.rgb, vec3f(0.4, 0.8, 0.4), 4.4e-6, 0.0),
            bright_alpha.a == 2.5,
            all(negative_alpha == vec4f(0.3, 0.3, 0.3, -1.5)),
        );
}

@expects(vec2<bool>(true))
fn test_rotate_hue_premultiplied_vec4f() -> vec2<bool> {
    // (0.2, 0.8, 0.5) premultiplied by alpha 0.5 turns to half of
    // (0.5, 0.2, 0.8), as in `test_rotate_hue_third_turn_permutes_channels_vec3f`.
    // Chroma 0.3 and magnitude 0.4 give a bound of 3.2e-6.
    let result = rotate_hue_vec4f(vec4f(0.1, 0.4, 0.25, 0.5), 1.0 / 3.0);
    return vec2(approx_eq_vec3f(result.rgb, vec3f(0.25, 0.1, 0.4), 3.2e-6, 0.0), result.a == 0.5);
}
