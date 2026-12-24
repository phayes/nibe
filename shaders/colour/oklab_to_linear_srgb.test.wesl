// Generated from src/shaders/colour/oklab_to_linear_srgb.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::{encode_ordered_f32, encode_ordered_vec3f};
import nibe_gpu::colour::oklab::{
    linear_srgb_to_oklab_vec3f,
    oklab_to_linear_srgb_vec3f,
    oklab_to_linear_srgb_vec4f
};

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

// To reproduce the expected values, round each input to `f32`, then use
// NumPy 2.4.4 in double precision. Apply Björn Ottosson's Oklab matrices
// (2021-01-25 revision) row by row.
// This checks the shader's weighted differences independently.
//
// `near` compares integers so fast math cannot combine the comparison
// with the conversion.

// Allow 1e-5 plus 1e-7 for rounding the expected values. Scale this by
// the largest absolute component of the exact RGB colour.
const rgb_tol = 1.01e-5;

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_oklab_to_linear_srgb_primaries_and_secondaries_vec3f() -> array<bool, 6> {
    // The Oklab inputs for red, yellow, green, cyan, blue, and magenta
    // are rounded to seven decimal places. Converting those rounded inputs
    // can shift the expected RGB values in the seventh decimal place.
    return array(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.6279554, 0.2248631, 0.1258463)),
                vec3f(1.0000001628465893, -3.6449896251225425e-08, -2.4212821428178013e-08),
                rgb_tol,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.9679827, -0.0713691, 0.1985698)),
                vec3f(1.0000000912699876, 0.9999999358169284, -3.007624929241344e-07),
                rgb_tol,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.8664396, -0.2338876, 0.1794985)),
                vec3f(-1.7559184600061146e-08, 0.999999908615617, -1.5429508720303395e-07),
                rgb_tol,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.9053992, -0.1494439, -0.0393982)),
                vec3f(1.665910261007797e-07, 0.999999819977689, 0.9999999454241452),
                rgb_tol,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.4520137, -0.032457, -0.3115281)),
                vec3f(-2.163804783612535e-08, 5.023797153658707e-08, 0.9999995741523106),
                rgb_tol,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.7016739, 0.2745663, -0.1691561)),
                vec3f(1.000000161523796, 3.3026935903803244e-08, 1.0000003140213267),
                rgb_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_oklab_to_linear_srgb_mixed_colours_vec3f() -> vec2<bool> {
    // Violet and dark green each give three distinct channels. Scale each
    // tolerance by the largest expected channel.
    return vec2(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.55, 0.1, -0.12)),
                vec3f(0.26657327079276727, 0.08504162269185213, 0.45985685407285515),
                rgb_tol * 0.4599,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.3, -0.05, 0.04)),
                vec3f(0.010183196168012042, 0.0363266645097694, 0.007977464395252251),
                rgb_tol * 0.03633,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_oklab_to_linear_srgb_greys_vec3f() -> vec4<bool> {
    // For a grey, every channel equals `L` cubed. Lightnesses of 0.5, 2,
    // 1, and -0.5 give 0.125, 8, 1, and -0.125, preserving the sign.
    return vec4(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.5, 0.0, 0.0)),
                vec3f(0.125),
                rgb_tol * 0.125,
            ),
            near_vec3f(oklab_to_linear_srgb_vec3f(vec3f(2.0, 0.0, 0.0)), vec3f(8.0), rgb_tol * 8.0),
            near_vec3f(oklab_to_linear_srgb_vec3f(vec3f(1.0, 0.0, 0.0)), vec3f(1.0), rgb_tol),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(-0.5, 0.0, 0.0)),
                vec3f(-0.125),
                rgb_tol * 0.125,
            ),
        );
}

@expects(vec3f(0.0))
fn test_oklab_to_linear_srgb_zero_is_black_vec3f() -> vec3f {
    // Zero lightness with no chroma must give black exactly.
    return oklab_to_linear_srgb_vec3f(vec3f(0.0));
}

// Read two zeros at run time for `a` and `b` so the compiler cannot
// recognise a grey in advance and simplify the conversion.
@group(1) @binding(0)
var<storage, read_write> zeros: array<u32>;

@buffer(zeros, 2u, 0u)
@expects(vec3<bool>(true))
fn test_oklab_to_linear_srgb_greys_have_equal_components(lane: u32) -> vec3<bool> {
    // For lightnesses from 1/64 to 16, the channels must agree exactly.
    // The RGB matrix mixes signs with coefficients up to 4.08 in magnitude.
    // Rounding in a direct product or a fused subtraction of cubes can
    // leave the channels a few bits apart.
    //
    // Allow an extra 1e-6 beyond the documented bound for the two rounding
    // steps in the expected cube.
    let lightness = f32(lane + 1u) / 64.0;
    let rgb = oklab_to_linear_srgb_vec3f(vec3f(lightness, f32(zeros[0]), f32(zeros[1])));
    let cube = lightness * lightness * lightness;
    return vec3(rgb.r == rgb.g, rgb.g == rgb.b, near(rgb.g, cube, 1.1e-5 * cube));
}

@expects(vec3<bool>(true))
fn test_oklab_to_linear_srgb_outside_gamut_vec3f() -> vec3<bool> {
    // These vivid colours need channels below 0 or above 1. Clamping to
    // the sRGB gamut would change each result.
    return vec3(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.7, 0.3, 0.1)),
                vec3f(1.4982543030685476, -0.051101339823678364, 0.06840125644299853),
                rgb_tol * 1.499,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.9, -0.3, 0.0)),
                vec3f(-0.5482152973536945, 1.2342493458318438, 0.7887513097805695),
                rgb_tol * 1.235,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(0.5, -0.2, -0.3)),
                vec3f(-0.16630840726490054, 0.1010516564094402, 1.156034031036153),
                rgb_tol * 1.157,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_oklab_to_linear_srgb_magnitudes_vec3f() -> vec3<bool> {
    // RGB scales with the cube of the input. The largest channel magnitudes
    // are about 5.4e-9, 3.7e18, and 7.9e35. An absolute error of 1e-12
    // fails the dark case. The last case puts `L` near 2^39 (about 5.5e11).
    return vec3(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(1.2e-3, 2e-4, -3e-4)),
                vec3f(2.5087893429348297e-09, 8.954851993953998e-10, 5.3855009968567e-09),
                rgb_tol * 5.386e-9,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(1e6, 2e5, -3e5)),
                vec3f(1.5619753781580099e+18, 3.931647952807707e+17, 3.6828629685253734e+18),
                rgb_tol * 3.683e18,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(vec3f(5e11, 2.5e11, -2.5e11)),
                vec3f(3.907680632984467e+35, -7.433380298784785e+34, 7.927199803026123e+35),
                rgb_tol * 7.928e35,
            ),
        );
}

@expects(true)
fn test_oklab_to_linear_srgb_tiny_lightness_vec3f() -> bool {
    // The exact channels are about 1.6e-39, 3.9e-40, and 3.7e-39. Accept
    // subnormal results or zeros. All must be smaller in magnitude than
    // 2^-126, the smallest positive normal `f32`.
    let rgb = oklab_to_linear_srgb_vec3f(vec3f(1e-13, 2e-14, -3e-14));
    return all(abs(rgb) < vec3f(1.1754943508222875e-38));
}

@expects(true)
fn test_oklab_to_linear_srgb_tiny_tint_vec3f() -> bool {
    // At `L` = 2^-41 and `a` = 2^-46, all three exact RGB values are in the
    // normal `f32` range. The smaller terms that give the grey its tint
    // can become zero, leaving red near 9.31e-38 instead of 1.113e-37.
    //
    // Even with the full error allowance of `1e-5 * m + 2^-123`, red must
    // be at least 1.7e-38, so returning black fails this test.
    let rgb = oklab_to_linear_srgb_vec3f(vec3f(4.547473508864641e-13, 1.4210854715202004e-14, 0.0));
    return near_vec3f(
            rgb,
            vec3f(1.1134811786051832e-37, 8.740000427082133e-38, 9.333379116746109e-38),
            rgb_tol * 1.114e-37 + 9.4039548065783e-38,
        );
}

@expects(vec3<bool>(true))
fn test_oklab_round_trip_vec3f() -> vec3<bool> {
    // Check that orange, a dark colour, and a colour brighter than white
    // survive the round trip. Allow `2.8e-3 * m` for the largest input
    // channel `m`.
    //
    // The forward error is at most 5e-5 times the cube root of `m`. The
    // inverse can amplify it by up to 2.4 in the roots and give errors of
    // up to `3.6e-4 * m` in their cubes. The RGB rows have absolute sums
    // up to 7.7, giving about `2.75e-3 * m` before the inverse conversion's
    // own `1e-5 * m` allowance.
    let orange = vec3f(0.8, 0.3, 0.05);
    let dark = vec3f(2e-9, 5e-10, 1e-9);
    let bright = vec3f(40.0, 3.0, 0.5);
    return vec3(
            near_vec3f(
                oklab_to_linear_srgb_vec3f(linear_srgb_to_oklab_vec3f(orange)),
                orange,
                2.8e-3 * 0.8,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(linear_srgb_to_oklab_vec3f(dark)),
                dark,
                2.8e-3 * 2e-9,
            ),
            near_vec3f(
                oklab_to_linear_srgb_vec3f(linear_srgb_to_oklab_vec3f(bright)),
                bright,
                2.8e-3 * 40.0,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_oklab_to_linear_srgb_vec4f() -> vec4<bool> {
    // Check that both colours keep their alpha. Values of 2 and -0.25
    // expose clamping.
    let violet = oklab_to_linear_srgb_vec4f(vec4f(0.55, 0.1, -0.12, 2.0));
    let vivid = oklab_to_linear_srgb_vec4f(vec4f(0.7, 0.3, 0.1, -0.25));
    return vec4(
            near_vec3f(
                violet.rgb,
                vec3f(0.26657327079276727, 0.08504162269185213, 0.45985685407285515),
                rgb_tol * 0.4599,
            ),
            violet.a == 2.0,
            near_vec3f(
                vivid.rgb,
                vec3f(1.4982543030685476, -0.051101339823678364, 0.06840125644299853),
                rgb_tol * 1.499,
            ),
            vivid.a == -0.25,
        );
}
