// Generated from src/shaders/colour/oklab_to_oklch.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::oklab::{oklab_to_oklch_vec3f, oklab_to_oklch_vec4f};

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

// NumPy 2.4.4 computes the expected values in double precision from
// the same `f32` inputs as the shader.
// Chroma is `hypot(a, b)`. Dividing `atan2(b, a)` by the radians in a
// whole turn gives hue in turns, wrapped into [0, 1). The axes and
// diagonals also give simple checks by hand.
//
// `near` compares integers so fast math cannot combine the comparison
// with the conversion.

// Check lightness exactly. For chroma's relative error and hue's error in
// turns, allow an extra 1e-7 beyond each bound for rounding the literals.
fn lch_near(lch: vec3f, lightness: f32, chroma: f32, hue: f32) -> bool {
    return lch.x == lightness && near(lch.y, chroma, 1.1e-6 * chroma) && near(lch.z, hue, 4.01e-5);
}

@expects(vec4<bool>(true))
fn test_oklab_to_oklch_axes_vec3f() -> vec4<bool> {
    // Each point lies 0.1 from grey. Starting at hue 0 on positive `a`,
    // quarter turns take us to positive `b`, negative `a`, then negative `b`.
    return vec4(
            lch_near(oklab_to_oklch_vec3f(vec3f(0.5, 0.1, 0.0)), 0.5, 0.1, 0.0),
            lch_near(oklab_to_oklch_vec3f(vec3f(0.5, 0.0, 0.1)), 0.5, 0.1, 0.25),
            lch_near(oklab_to_oklch_vec3f(vec3f(0.5, -0.1, 0.0)), 0.5, 0.1, 0.5),
            lch_near(oklab_to_oklch_vec3f(vec3f(0.5, 0.0, -0.1)), 0.5, 0.1, 0.75),
        );
}

@expects(vec4<bool>(true))
fn test_oklab_to_oklch_quadrants_vec3f() -> vec4<bool> {
    // The 3-4-5 triangle gives chroma 0.05 and angle `atan(4 / 3)`, about
    // 0.1475836 turns. Negating both components adds half a turn. The
    // diagonals at 7/8 and 3/8 of a turn have chroma `0.1 * sqrt(2)`.
    return vec4(
            lch_near(
                oklab_to_oklch_vec3f(vec3f(0.4, 0.03, 0.04)),
                0.4,
                0.04999999888241291,
                0.14758361765043326,
            ),
            lch_near(
                oklab_to_oklch_vec3f(vec3f(0.4, -0.03, -0.04)),
                0.4,
                0.04999999888241291,
                0.6475836176504333,
            ),
            lch_near(oklab_to_oklch_vec3f(vec3f(0.4, 0.1, -0.1)), 0.4, 0.14142135834465194, 0.875),
            lch_near(oklab_to_oklch_vec3f(vec3f(0.4, -0.1, 0.1)), 0.4, 0.14142135834465194, 0.375),
        );
}

@expects(vec2<bool>(true))
fn test_oklab_to_oklch_srgb_red_and_blue_vec3f() -> vec2<bool> {
    // Check sRGB red and blue. In CSS, red is about
    // `oklch(0.628 0.2577 29.23)`. Its 29.23 degrees give 0.0812 turns.
    return vec2(
            lch_near(
                oklab_to_oklch_vec3f(vec3f(0.6279554, 0.2248631, 0.1258463)),
                0.6279554,
                0.2576833381880029,
                0.08120522471648657,
            ),
            lch_near(
                oklab_to_oklch_vec3f(vec3f(0.4520137, -0.032457, -0.3115281)),
                0.4520137,
                0.31321431277371814,
                0.7334778231300016,
            ),
        );
}

@expects(vec3f(0.7, 0.0, 0.0))
fn test_oklab_to_oklch_grey_has_zero_chroma_and_hue_vec3f() -> vec3f {
    // A grey has no direction. Both chroma and hue must be exactly zero.
    return oklab_to_oklch_vec3f(vec3f(0.7, 0.0, 0.0));
}

@expects(vec3<bool>(true))
fn test_oklab_to_oklch_hue_stays_below_one_vec3f() -> vec3<bool> {
    // The hue is about `1 - 6.4e-10` turns, which rounds to 1 in `f32`.
    // Accept either side of the wrap within tolerance, but exclude 1 itself.
    let lch = oklab_to_oklch_vec3f(vec3f(0.5, 0.25, -1e-9));
    let wrapped = within(lch.z, 0.0, 4.01e-5) || within(lch.z, 1.0 - 4.01e-5, 1.0);
    return vec3(near(lch.y, 0.25, 1.1e-6 * 0.25), lch.z < 1.0, wrapped);
}

@expects(vec2<bool>(true))
fn test_oklab_to_oklch_magnitudes_vec3f() -> vec2<bool> {
    // Equal components of 2^-50 give chroma 2^-49.5 at an eighth of a turn.
    // The large 3-4-5 triangle gives chroma 5e15. Squaring 2^-50 and 4e15
    // gives 2^-100 and 1.6e31, both within the `f32` range.
    return vec2(
            lch_near(
                oklab_to_oklch_vec3f(vec3f(1e-15, 8.881784197001252e-16, 8.881784197001252e-16)),
                1e-15,
                1.2560739669470201e-15,
                0.125,
            ),
            lch_near(
                oklab_to_oklch_vec3f(vec3f(1e15, 3e15, 4e15)),
                1e15,
                4999999975220839.0,
                0.14758361594152009,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_oklab_to_oklch_any_lightness_vec3f() -> vec2<bool> {
    // Lightness must stay exact even below 0 and above 1.
    return vec2(
            lch_near(oklab_to_oklch_vec3f(vec3f(-3.5, 0.0, 0.1)), -3.5, 0.1, 0.25),
            lch_near(oklab_to_oklch_vec3f(vec3f(7.25, -0.1, 0.0)), 7.25, 0.1, 0.5),
        );
}

@expects(vec4<bool>(true))
fn test_oklab_to_oklch_vec4f() -> vec4<bool> {
    // Check that the colour and the grey keep their alpha. Values of 2
    // and -0.25 expose clamping.
    let diagonal = oklab_to_oklch_vec4f(vec4f(0.4, -0.03, -0.04, 2.0));
    let grey = oklab_to_oklch_vec4f(vec4f(0.7, 0.0, 0.0, -0.25));
    return vec4(
            lch_near(diagonal.xyz, 0.4, 0.04999999888241291, 0.6475836176504333),
            diagonal.w == 2.0,
            all(grey.xyz == vec3f(0.7, 0.0, 0.0)),
            grey.w == -0.25,
        );
}
