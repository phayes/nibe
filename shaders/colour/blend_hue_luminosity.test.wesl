// Generated from src/shaders/colour/blend_hue_luminosity.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{blend_colour, blend_hue, blend_luminosity, blend_saturation};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

// The expected values come from the pseudocode in W3C Compositing and Blending
// (`Lum`, `ClipColor`, `SetLum`, `Sat` and `SetSat`), evaluated as written in
// exact arithmetic with Python 3.14.8 (`fractions`). The library uses a
// rearranged form without sorting, so these are an independent check.
//
// `tol` is the documented absolute error of 8e-6 plus 1e-7 for rounding the
// expected values to `f32`.
const tol = 8.1e-6;

// The specification's luminosity, written out separately from the library's.
fn spec_luminosity(colour: vec3f) -> f32 {
    return 0.3 * colour.r + 0.59 * colour.g + 0.11 * colour.b;
}

// One of the 64 colours whose channels are each 0, 1/3, 2/3 or 1.
fn grid_colour(i: u32) -> vec3f {
    return vec3f(vec3u(i, i >> 2u, i >> 4u) & vec3u(3u)) / 3.0;
}

// Returns how many pairs of grid colours give each mode the wrong luminosity,
// in the order hue, saturation, colour, luminosity. The specification moves
// colours back into [0, 1] without changing their luminosity.
@expects(vec4u(0u))
fn test_blend_modes_keep_luminosity() -> vec4u {
    var failures = vec4u(0u);
    for(var i = 0u; i < 64u; i++) {
        let source = grid_colour(i);
        for(var j = 0u; j < 64u; j++) {
            let backdrop = grid_colour(j);
            let results = vec4f(
                    spec_luminosity(blend_hue(source, backdrop)),
                    spec_luminosity(blend_saturation(source, backdrop)),
                    spec_luminosity(blend_colour(source, backdrop)),
                    spec_luminosity(blend_luminosity(source, backdrop)),
                );
            let kept = spec_luminosity(backdrop);
            let expected = vec4f(kept, kept, kept, spec_luminosity(source));
            failures += select(vec4u(1u), vec4u(0u), abs(results - expected) <= vec4f(tol));
        }
    }
    return failures;
}

// In the next two tests, red is 1.5 in one layer. The expected values are those
// for a red of 1. Using 1.5 in the formulas would give different results.

@expects(vec4<bool>(true))
fn test_blend_modes_clamp_source() -> vec4<bool> {
    let over = vec3f(1.5, 0.25, 0.5);
    let backdrop = vec3f(0.25, 0.5, 0.375);
    return vec4(
            approx_eq_abs_vec3f(
                blend_hue(over, backdrop),
                vec3f(0.5770833333, 0.3270833333, 0.4104166667),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(1.5, 0.5, 0.75), vec3f(0.5, 0.625, 0.75)),
                vec3f(0.39875, 0.64875, 0.89875),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_colour(over, backdrop),
                vec3f(0.90875, 0.15875, 0.40875),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_luminosity(over, backdrop),
                vec3f(0.34125, 0.59125, 0.46625),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_blend_modes_clamp_backdrop() -> vec4<bool> {
    let source = vec3f(0.25, 0.5, 0.375);
    let over = vec3f(1.5, 0.25, 0.5);
    return vec4(
            approx_eq_abs_vec3f(blend_hue(source, over), vec3f(0.01875, 0.76875, 0.39375), tol),
            approx_eq_abs_vec3f(
                blend_saturation(source, over),
                vec3f(0.6683333333, 0.4183333333, 0.5016666667),
                tol,
            ),
            approx_eq_abs_vec3f(blend_colour(source, over), vec3f(0.34125, 0.59125, 0.46625), tol),
            approx_eq_abs_vec3f(
                blend_luminosity(source, over),
                vec3f(0.90875, 0.15875, 0.40875),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_blend_hue_rounded_white_and_black_stay_grey() -> vec2<bool> {
    // Rounding can push one channel just outside [0, 1]. Without clamping, the
    // difference would set a hue at the backdrop's full saturation.
    return vec2(
            approx_eq_abs_vec3f(
                blend_hue(vec3f(1.0000001, 1.0, 1.0), vec3f(0.75, 0.25, 0.125)),
                vec3f(0.38625),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.0, -0.0000001, 0.0), vec3f(0.75, 0.25, 0.125)),
                vec3f(0.38625),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_blend_modes_near_yellow() -> vec2<bool> {
    // Fitting a yellow below 1 magnifies rounding of the luminosity most,
    // because the smallest component moves furthest.
    return vec2(
            approx_eq_abs_vec3f(
                blend_hue(vec3f(1.0, 0.96875, 0.0), vec3f(1.0, 1.0, 0.75)),
                vec3f(1.0, 0.9933090024, 0.7858880779),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.0, 1.0, 0.0), vec3f(1.0, 1.0, 0.002785)),
                vec3f(1.0, 1.0, 0.002785),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_blend_colour_near_black_and_white() -> vec2<bool> {
    // The source's soft tint must still be clipped fully at each end.
    return vec2(
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.5, 0.5, 0.5625), vec3f(0.00390625)),
                vec3f(0.0, 0.0, 0.0355113636),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.5625, 0.5625, 0.5), vec3f(0.99609375)),
                vec3f(1.0, 1.0, 0.9644886364),
                tol,
            ),
        );
}

@expects(true)
fn test_blend_colour_result_is_not_negative() -> bool {
    // Red is exactly 0 before rounding, which can leave it slightly below.
    return blend_colour(vec3f(0.0, 1.0, 0.125), vec3f(0.875, 0.25, 0.75)).r >= 0.0;
}

@expects(vec3<bool>(true))
fn test_blend_hue_in_range() -> vec3<bool> {
    // The three sources put the smallest component in different channels.
    return vec3(
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.75, 0.25, 0.5), vec3f(0.25, 0.5, 0.375)),
                vec3f(0.5725, 0.3225, 0.4475),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.125, 0.875, 0.25), vec3f(0.5, 0.625, 0.75)),
                vec3f(0.4491666667, 0.6991666667, 0.4908333333),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_hue(vec3f(1.0, 1.0, 0.0), vec3f(0.5, 1.0, 0.875)),
                vec3f(0.89125, 0.89125, 0.39125),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_hue_clips() -> vec3<bool> {
    return vec3(
            // Red at the luminosity of blue (0.11) has negative green and blue.
            approx_eq_abs_vec3f(
                blend_hue(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, 1.0)),
                vec3f(0.3666666667, 0.0, 0.0),
                tol,
            ),
            // Orange and violet at a high luminosity exceed 1.
            approx_eq_abs_vec3f(
                blend_hue(vec3f(1.0, 0.5, 0.0), vec3f(0.875, 1.0, 0.75)),
                vec3f(1.0, 0.9197530864, 0.8395061728),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.25, 0.0, 0.75), vec3f(1.0, 0.25, 0.5)),
                vec3f(0.5801687764, 0.3702531646, 1.0),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_hue_grey() -> vec3<bool> {
    return vec3(
            // 0.3 * 0.75 + 0.59 * 0.25 + 0.11 * 0.125 = 0.38625.
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.5), vec3f(0.75, 0.25, 0.125)),
                vec3f(0.38625),
                tol,
            ),
            approx_eq_abs_vec3f(blend_hue(vec3f(0.75, 0.25, 0.125), vec3f(0.5)), vec3f(0.5), tol),
            // Blue is the next `f32` above 0.5, yet sets the hue at the backdrop's
            // full saturation of 0.25.
            approx_eq_abs_vec3f(
                blend_hue(vec3f(0.5, 0.5, 0.50000006), vec3f(0.25, 0.5, 0.375)),
                vec3f(0.38375, 0.38375, 0.63375),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_saturation() -> vec3<bool> {
    return vec3(
            // In range.
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.75, 0.25, 0.5), vec3f(0.25, 0.5, 0.375)),
                vec3f(0.08875, 0.58875, 0.33875),
                tol,
            ),
            // Clipped at white, then at black.
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.125, 0.875, 0.25), vec3f(0.5, 0.625, 0.75)),
                vec3f(0.3298319328, 0.6649159664, 1.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.0, 0.25, 1.0), vec3f(0.125, 0.0625, 0.25)),
                vec3f(0.1617063492, 0.0, 0.4851190476),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_blend_saturation_grey() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.5), vec3f(0.75, 0.25, 0.125)),
                vec3f(0.38625),
                tol,
            ),
            // A grey backdrop has no hue to strengthen.
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.75, 0.25, 0.125), vec3f(0.5)),
                vec3f(0.5),
                tol,
            ),
            // Layers of equal saturation leave the backdrop unchanged.
            approx_eq_abs_vec3f(
                blend_saturation(vec3f(0.25, 0.0, 0.75), vec3f(1.0, 0.25, 0.5)),
                vec3f(1.0, 0.25, 0.5),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_blend_colour() -> vec4<bool> {
    return vec4(
            // In range.
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.125, 0.875, 0.25), vec3f(0.5, 0.625, 0.75)),
                vec3f(0.145, 0.895, 0.27),
                tol,
            ),
            // Clipped at black.
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.0, 0.25, 1.0), vec3f(0.125, 0.0625, 0.25)),
                vec3f(0.0, 0.098907767, 0.395631068),
                tol,
            ),
            // Clipped at white.
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.25, 0.0, 0.75), vec3f(1.0, 0.25, 0.5)),
                vec3f(0.5801687764, 0.3702531646, 1.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_colour(vec3f(1.0, 1.0, 0.0), vec3f(0.75, 1.0, 0.875)),
                vec3f(1.0, 1.0, 0.1931818182),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_blend_colour_grey() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.5), vec3f(0.75, 0.25, 0.125)),
                vec3f(0.38625),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_colour(vec3f(0.75, 0.25, 0.125), vec3f(0.5)),
                vec3f(0.86375, 0.36375, 0.23875),
                tol,
            ),
            approx_eq_abs_vec3f(blend_colour(vec3f(0.75, 0.25, 0.5), vec3f(0.0)), vec3f(0.0), tol),
            approx_eq_abs_vec3f(blend_colour(vec3f(0.75, 0.25, 0.5), vec3f(1.0)), vec3f(1.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_blend_luminosity() -> vec4<bool> {
    return vec4(
            // In range.
            approx_eq_abs_vec3f(
                blend_luminosity(vec3f(0.75, 0.25, 0.5), vec3f(0.25, 0.5, 0.375)),
                vec3f(0.26625, 0.51625, 0.39125),
                tol,
            ),
            // Clipped at black, then at white.
            approx_eq_abs_vec3f(
                blend_luminosity(vec3f(0.25, 0.0, 0.75), vec3f(1.0, 0.25, 0.5)),
                vec3f(0.4678217822, 0.0, 0.1559405941),
                tol,
            ),
            approx_eq_abs_vec3f(
                blend_luminosity(vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.0, 1.0)),
                vec3f(0.2134831461, 0.2134831461, 1.0),
                tol,
            ),
            // A grey backdrop takes the source's luminosity.
            approx_eq_abs_vec3f(
                blend_luminosity(vec3f(0.75, 0.25, 0.125), vec3f(0.5)),
                vec3f(0.38625),
                tol,
            ),
        );
}
