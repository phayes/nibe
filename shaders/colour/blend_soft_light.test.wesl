// Generated from src/shaders/colour/blend_soft_light.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{blend_soft_light_f32, blend_soft_light_vec3f};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec3f, approx_eq_rel_f32};

// The expected values come from hand calculations using the documented
// curve, checked in double precision with Python 3.14.8 (`fractions` and `math`).
// Check exact guarantees with equality. For expected values that `f32` can
// represent exactly, `tol` allows the documented relative error of 1e-6.
// The two values just above the thresholds pick up less than 6e-8 relative
// error as `f32` literals, so `rounded_tol` adds 1e-7 for that rounding.
const tol = 1e-6;
const rounded_tol = 1.1e-6;

@expects(vec2<bool>(true))
fn test_blend_soft_light_dark_source_f32() -> vec2<bool> {
    return vec2(
            // A source of 0.25 gives equal weight to the backdrop and its square.
            // 0.5 * 0.5 + 0.5 * 0.5^2 = 0.25 + 0.125 = 0.375.
            // Swapping source and backdrop would give 0.25.
            approx_eq_rel_f32(blend_soft_light_f32(0.25, 0.5), 0.375, tol),
            // A source of 0.125 gives the square three quarters of the weight.
            // 0.25 * 0.25 + 0.75 * 0.25^2 = 0.0625 + 0.046875 = 0.109375.
            approx_eq_rel_f32(blend_soft_light_f32(0.125, 0.25), 0.109375, tol),
        );
}

@expects(vec2<bool>(true))
fn test_blend_soft_light_black_source_squares_backdrop_f32() -> vec2<bool> {
    // With a black source, both squares are exact in `f32`.
    // 0.75^2 = 0.5625 and (2^-30)^2 = 2^-60.
    // The smaller case catches a loss of precision near black. Computing
    // 1 - 2^-30 in `f32` would round to 1 and lose the small difference.
    return vec2(
            blend_soft_light_f32(0.0, 0.75) == 0.5625,
            blend_soft_light_f32(0.0, 9.31322574615478515625e-10)
            == 8.67361737988403547205962240695953369140625e-19,
        );
}

@expects(vec3<bool>(true))
fn test_blend_soft_light_light_source_f32() -> vec3<bool> {
    return vec3(
            // At 0.125 the curve uses the polynomial.
            // d = ((2 - 12) * 0.125 + 4) * 0.125 = 0.34375.
            // A source of 0.75 gives (0.34375 + 0.125) / 2 = 0.234375.
            approx_eq_rel_f32(blend_soft_light_f32(0.75, 0.125), 0.234375, tol),
            // At 0.5625 the curve uses the square root, so d = 0.75.
            // The same source gives (0.75 + 0.5625) / 2 = 0.65625.
            approx_eq_rel_f32(blend_soft_light_f32(0.75, 0.5625), 0.65625, tol),
            // White gives the full curve value, sqrt(0.5625) = 0.75.
            approx_eq_rel_f32(blend_soft_light_f32(1.0, 0.5625), 0.75, tol),
        );
}

@expects(vec2<bool>(true))
fn test_blend_soft_light_white_source_returns_curve_f32() -> vec2<bool> {
    // White gives d directly. Both polynomial calculations are exact in `f32`.
    // At 0.0625, ((1 - 12) * 0.0625 + 4) * 0.0625 = 0.20703125.
    // Using the square root here would give 0.25.
    // At the join, ((4 - 12) * 0.25 + 4) * 0.25 = 0.5.
    return vec2(
            blend_soft_light_f32(1.0, 0.0625) == 0.20703125,
            blend_soft_light_f32(1.0, 0.25) == 0.5,
        );
}

@expects(vec4<bool>(true))
fn test_blend_soft_light_at_half_source_f32() -> vec4<bool> {
    return vec4(
            // Mid-grey must preserve the backdrop exactly both below and
            // above the point where the curve changes at 0.25.
            blend_soft_light_f32(0.5, 0.1) == 0.1,
            blend_soft_light_f32(0.5, 0.3) == 0.3,
            blend_soft_light_f32(0.5, 0.9) == 0.9,
            // The first `f32` source above mid-grey is 0.5 + 2^-24.
            // The curve gets a weight of 2^-23, so the result stays close
            // to the backdrop at 0.5625 + (0.75 - 0.5625) * 2^-23.
            approx_eq_rel_f32(
                blend_soft_light_f32(0.5000000596046448, 0.5625),
                0.5625000223517418,
                rounded_tol,
            ),
        );
}

@expects(true)
fn test_blend_soft_light_above_backdrop_threshold_f32() -> bool {
    // The square root first applies at 0.25 + 2^-25, the next `f32`
    // above 0.25. With a white source, sqrt(0.25 + 2^-25) is about
    // 0.5000000298023215, just above the value of 0.5 at the join.
    return approx_eq_rel_f32(
            blend_soft_light_f32(1.0, 0.2500000298023224),
            0.5000000298023215,
            rounded_tol,
        );
}

@expects(vec4<bool>(true))
fn test_blend_soft_light_black_and_white_backdrop_f32() -> vec4<bool> {
    // For both a dark and a light source, check black exactly and allow
    // the documented relative error for white.
    return vec4(
            blend_soft_light_f32(0.25, 0.0) == 0.0,
            blend_soft_light_f32(1.0, 0.0) == 0.0,
            approx_eq_rel_f32(blend_soft_light_f32(0.25, 1.0), 1.0, tol),
            approx_eq_rel_f32(blend_soft_light_f32(1.0, 1.0), 1.0, tol),
        );
}

@expects(vec3<bool>(true))
fn test_blend_soft_light_vec3f() -> vec3<bool> {
    // Exercise all three cases in one pixel. Red uses the dark source
    // formula (0.375). Green uses the polynomial (0.234375) and blue
    // uses the square root (0.65625).
    let result = blend_soft_light_vec3f(vec3f(0.25, 0.75, 0.75), vec3f(0.5, 0.125, 0.5625));
    return approx_eq_each_vec3f(result, vec3f(0.375, 0.234375, 0.65625), 0.0, tol);
}
