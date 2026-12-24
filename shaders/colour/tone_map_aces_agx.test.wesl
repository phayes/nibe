// Generated from src/shaders/colour/tone_map_aces_agx.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_vec3f;
import nibe_gpu::colour::tone_map::{tone_map_aces_hill_vec3f, tone_map_aces_hill_vec4f};
import nibe_gpu::colour::tone_map::{tone_map_agx_vec3f, tone_map_agx_vec4f};
import nibe_gpu::colour::tone_map::{tone_map_agx_look_vec3f, tone_map_agx_look_vec4f};

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec3f(value: vec3f, expected: vec3f, tolerance: f32) -> bool {
    return within_vec3f(value, expected - vec3f(tolerance), expected + vec3f(tolerance));
}

// Reference values come from `misc/tools/references/colour/tone_map.py`, which
// evaluates the published formulas in double precision. It also checks the
// published ACES matrices against ones derived from chromaticities.
//
// Tolerances are the documented error bounds: `2e-6` for ACES, `5e-5` for AgX
// and `5e-4` for AgX with a look. Some colours have three different channels,
// so a transposed matrix or swapped channel fails.
//
// Alphas are values a tone map would change, so the `vec4f` tests fail if
// alpha is mapped too.

@expects(vec4<bool>(true))
fn test_tone_map_aces_hill_vec3f() -> vec4<bool> {
    return vec4(
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(0.18)),
                vec3f(0.105591247, 0.105591247, 0.105590191),
                2e-6,
            ),
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(1.0)),
                vec3f(0.619115427, 0.619115427, 0.619109236),
                2e-6,
            ),
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(4.0, 1.0, 0.25)),
                vec3f(0.994891084, 0.66338062, 0.316684548),
                2e-6,
            ),
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(0.02, 0.1, 0.5)),
                vec3f(0.0, 0.0427095482, 0.346028203),
                2e-6,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_aces_hill_clamps_vec3f() -> vec4<bool> {
    return vec4(
            // The unclamped fit is slightly negative at black and in deep shadows.
            all(tone_map_aces_hill_vec3f(vec3f(0.0)) == vec3f(0.0)),
            all(tone_map_aces_hill_vec3f(vec3f(0.002)) == vec3f(0.0)),
            // It exceeds 1 for bright greys, up to the largest supported, 2^60.
            all(tone_map_aces_hill_vec3f(vec3f(64.0)) == vec3f(1.0)),
            all(tone_map_aces_hill_vec3f(vec3f(1152921504606846976.0)) == vec3f(1.0)),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_aces_hill_saturated_vec3f() -> vec2<bool> {
    // A bright pure red gains green and blue as it fades toward white.
    return vec2(
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(64.0, 0.0, 0.0)),
                vec3f(1.0, 0.921182345, 0.771948356),
                2e-6,
            ),
            near_vec3f(
                tone_map_aces_hill_vec3f(vec3f(0.0, 0.0, 1.0)),
                vec3f(0.0, 0.0, 0.601758846),
                2e-6,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_aces_hill_vec4f() -> vec2<bool> {
    let mapped = tone_map_aces_hill_vec4f(vec4f(4.0, 1.0, 0.25, 2.0));
    return vec2(
            near_vec3f(mapped.rgb, vec3f(0.994891084, 0.66338062, 0.316684548), 2e-6),
            mapped.a == 2.0,
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_agx_vec3f() -> vec4<bool> {
    return vec4(
            near_vec3f(
                tone_map_agx_vec3f(vec3f(0.18)),
                vec3f(0.214467431, 0.214532669, 0.214536728),
                5e-5,
            ),
            near_vec3f(
                tone_map_agx_vec3f(vec3f(1.0)),
                vec3f(0.589976981, 0.590207155, 0.590221479),
                5e-5,
            ),
            near_vec3f(
                tone_map_agx_vec3f(vec3f(4.0, 1.0, 0.25)),
                vec3f(0.917926931, 0.615796632, 0.374931123),
                5e-5,
            ),
            near_vec3f(
                tone_map_agx_vec3f(vec3f(0.02, 0.1, 0.5)),
                vec3f(0.0584186599, 0.148644203, 0.45500683),
                5e-5,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_agx_extremes_vec3f() -> vec4<bool> {
    let white = vec3f(0.996502314, 0.996977577, 0.997007155);
    return vec4(
            // The polynomial is negative at black, and is clamped to 0.
            all(tone_map_agx_vec3f(vec3f(0.0)) == vec3f(0.0)),
            // Greys above the exposure range share one value, just below 1.
            near_vec3f(tone_map_agx_vec3f(vec3f(64.0)), white, 5e-5),
            near_vec3f(tone_map_agx_vec3f(vec3f(1152921504606846976.0)), white, 5e-5),
            // The encoded red of this colour is about 1.017 before the clamp.
            near_vec3f(
                tone_map_agx_vec3f(vec3f(64.0, 0.0, 0.0)),
                vec3f(1.0, 0.790408776, 0.7906605),
                5e-5,
            ) && tone_map_agx_vec3f(vec3f(64.0, 0.0, 0.0)).r <= 1.0,
        );
}

@expects(true)
fn test_tone_map_agx_negative_vec3f() -> bool {
    // Without the clamp on the input, the red would be 0.
    let mapped = tone_map_agx_vec3f(vec3f(-0.1, 0.5, 0.5));
    return near_vec3f(mapped, vec3f(0.0658547054, 0.438338545, 0.438366407), 5e-5);
}

@expects(vec2<bool>(true))
fn test_tone_map_agx_vec4f() -> vec2<bool> {
    let mapped = tone_map_agx_vec4f(vec4f(4.0, 1.0, 0.25, -0.25));
    return vec2(
            near_vec3f(mapped.rgb, vec3f(0.917926931, 0.615796632, 0.374931123), 5e-5),
            mapped.a == -0.25,
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_agx_look_punchy_vec3f() -> vec4<bool> {
    let slope = vec3f(1.0);
    let power = vec3f(1.35);
    return vec4(
            // Luma is measured after the power. Measuring it before would give a
            // darker grey of about 0.097.
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.18), slope, power, 1.4),
                vec3f(0.12514902, 0.125167852, 0.125169023),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(4.0, 1.0, 0.25), slope, power, 1.4),
                vec3f(1.0, 0.508398588, 0.182013425),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.02, 0.1, 0.5), slope, power, 1.4),
                vec3f(0.0074836869, 0.0725253491, 0.499491484),
                5e-4,
            ),
            all(tone_map_agx_look_vec3f(vec3f(0.0), slope, power, 1.4) == vec3f(0.0)),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_agx_look_golden_vec3f() -> vec3<bool> {
    // A different slope for each channel.
    let slope = vec3f(1.0, 0.9, 0.5);
    let power = vec3f(0.8);
    return vec3(
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.18), slope, power, 1.3),
                vec3f(0.353889534, 0.266977119, 0.0388717816),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.02, 0.1, 0.5), slope, power, 1.3),
                vec3f(0.116256662, 0.210251244, 0.12719149),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.0, 0.0, 1.0), slope, power, 1.3),
                vec3f(0.166872314, 0.12306016, 0.209228705),
                5e-4,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_agx_look_mixed_power_vec3f() -> vec2<bool> {
    // A different power for each channel, with reduced saturation.
    let power = vec3f(0.7, 1.0, 1.6);
    return vec2(
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.18), vec3f(1.0), power, 0.5),
                vec3f(0.302485666, 0.225657222, 0.134570417),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(4.0, 1.0, 0.25), vec3f(1.0), power, 0.5),
                vec3f(0.803573223, 0.632090907, 0.375667286),
                5e-4,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_agx_look_zero_saturation_vec3f() -> vec2<bool> {
    // Colours become greys.
    let power = vec3f(1.35);
    return vec2(
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(4.0, 1.0, 0.25), vec3f(1.0), power, 0.0),
                vec3f(0.544228651, 0.54448821, 0.544504364),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.02, 0.1, 0.5), vec3f(1.0), power, 0.0),
                vec3f(0.0816412129, 0.0816801501, 0.0816825734),
                5e-4,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_tone_map_agx_look_zero_slope_vec3f() -> vec2<bool> {
    return vec2(
            // Only green is removed.
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.18), vec3f(1.0, 0.0, 1.0), vec3f(1.0), 1.0),
                vec3f(0.263458893, 0.0, 0.263548336),
                5e-4,
            ),
            all(tone_map_agx_look_vec3f(vec3f(1.0), vec3f(0.0), vec3f(0.5), 1.0) == vec3f(0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_tone_map_agx_look_range_ends_vec3f() -> vec4<bool> {
    // The largest slope, power and saturation that the error bound covers, then
    // the smallest power.
    let two = vec3f(2.0);
    let half = vec3f(0.5);
    return vec4(
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.18), two, two, 2.0),
                vec3f(0.971713093, 0.971505306, 0.971492375),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.02, 0.1, 0.5), two, two, 2.0),
                vec3f(0.0, 0.336694767, 1.0),
                5e-4,
            ),
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.02, 0.1, 0.5), two, half, 2.0),
                vec3f(0.305860718, 0.830548469, 1.0),
                5e-4,
            ),
            // Green and blue are barely above the point where the curve reaches
            // zero, where a power below 1 magnifies errors most.
            near_vec3f(
                tone_map_agx_look_vec3f(vec3f(0.005135632, 0.0, 0.0), two, half, 2.0),
                vec3f(0.428456693, 0.0, 0.0),
                5e-4,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_tone_map_agx_look_extremes_vec3f() -> vec3<bool> {
    return vec3(
            // The largest supported slope^power, 2^60, doesn't overflow.
            all(tone_map_agx_look_vec3f(vec3f(64.0), vec3f(2.0), vec3f(60.0), 1.0) == vec3f(1.0)),
            // Black stays exactly 0 with a power below 1.
            all(tone_map_agx_look_vec3f(vec3f(0.0), vec3f(2.0), vec3f(0.5), 2.0) == vec3f(0.0)),
            // Without the clamp on the input, the red would be 0.
            near_vec3f(
                tone_map_agx_look_vec3f(
                    vec3f(-0.1, 0.5, 0.5),
                    vec3f(1.0, 0.9, 0.5),
                    vec3f(0.8),
                    1.3,
                ),
                vec3f(0.104166004, 0.509739472, 0.0867743829),
                5e-4,
            ),
        );
}

@expects(true)
fn test_tone_map_agx_look_neutral_vec3f() -> bool {
    // With no slope, power or saturation change, this is the base transform's
    // reference value.
    let mapped = tone_map_agx_look_vec3f(vec3f(4.0, 1.0, 0.25), vec3f(1.0), vec3f(1.0), 1.0);
    return near_vec3f(mapped, vec3f(0.917926931, 0.615796632, 0.374931123), 5e-4);
}

@expects(vec2<bool>(true))
fn test_tone_map_agx_look_vec4f() -> vec2<bool> {
    let mapped = tone_map_agx_look_vec4f(
            vec4f(0.02, 0.1, 0.5, 2.0),
            vec3f(1.0, 0.9, 0.5),
            vec3f(0.8),
            1.3,
        );
    return vec2(
            near_vec3f(mapped.rgb, vec3f(0.116256662, 0.210251244, 0.12719149), 5e-4),
            mapped.a == 2.0,
        );
}
