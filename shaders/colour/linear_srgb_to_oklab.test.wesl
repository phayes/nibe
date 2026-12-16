// Generated from src/shaders/colour/linear_srgb_to_oklab.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::{encode_ordered_f32, encode_ordered_vec3f};
import nibe_gpu::colour::oklab::{linear_srgb_to_oklab_vec3f, linear_srgb_to_oklab_vec4f};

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
// (2021-01-25 revision) row by row and use `cbrt` for the cube roots.
// This checks the shader's weighted differences independently.
//
// The sRGB primaries provide a separate check on the matrices. Their
// approximate Oklab values are red (0.62796, 0.22486, 0.12585), green
// (0.86644, -0.23389, 0.17950), and blue (0.45201, -0.03246, -0.31153).
//
// `near` compares integers so fast math cannot combine the comparison
// with the conversion.

// Allow 5e-5 plus 1e-7 for rounding the expected values. For nonnegative
// RGB, scale this by the cube root of the largest component.
const lab_tol = 5.01e-5;

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_linear_srgb_to_oklab_primaries_and_secondaries_vec3f() -> array<bool, 6> {
    // Check red, yellow, green, cyan, blue, and magenta. Each primary picks
    // out one column of the RGB matrix, exposing a transposed matrix.
    return array(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(1.0, 0.0, 0.0)),
                vec3f(0.6279553606145516, 0.22486306106597395, 0.12584629853073512),
                lab_tol,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(1.0, 1.0, 0.0)),
                vec3f(0.9679827203267873, -0.07136908036816832, 0.19856975465179516),
                lab_tol,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.0, 1.0, 0.0)),
                vec3f(0.8664396115356694, -0.23388757418790793, 0.1794984798967299),
                lab_tol,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.0, 1.0, 1.0)),
                vec3f(0.9053992300557676, -0.1494439396106608, -0.03939815774426174),
                lab_tol,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.0, 0.0, 1.0)),
                vec3f(0.4520137183853429, -0.032456984168763886, -0.31152814767837517),
                lab_tol,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(1.0, 0.0, 1.0)),
                vec3f(0.7016738558717923, 0.2745662943193286, -0.16915605926294272),
                lab_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_linear_srgb_to_oklab_mixed_colours_vec3f() -> vec3<bool> {
    // Orange, sky blue, and slate blue each have three distinct channels.
    // Scale the tolerances by the cube roots of 0.8, 0.9, and 0.75.
    return vec3(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.8, 0.3, 0.05)),
                vec3f(0.7383322046951369, 0.06267273822506918, 0.12483795594373166),
                lab_tol * 0.9284,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.02, 0.6, 0.9)),
                vec3f(0.7820480468129987, -0.10422860830071227, -0.08689459489585828),
                lab_tol * 0.9655,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(0.25, 0.5, 0.75)),
                vec3f(0.7715468155591588, -0.036802012453200215, -0.06571717659517448),
                lab_tol * 0.9086,
            ),
        );
}

@expects(vec3f(0.0))
fn test_linear_srgb_to_oklab_black_is_zero_vec3f() -> vec3f {
    // Black must give exactly zero, even though all three roots are zero.
    return linear_srgb_to_oklab_vec3f(vec3f(0.0));
}

@expects(vec4<bool>(true))
fn test_linear_srgb_to_oklab_grey_lightness_vec3f() -> vec4<bool> {
    // A grey's lightness is the cube root of its level. White gives 1,
    // 0.125 gives 0.5, and 8 gives 2. For 0.5 the root is 0.7937005259840998.
    return vec4(
            near(linear_srgb_to_oklab_vec3f(vec3f(1.0)).x, 1.0, lab_tol),
            near(linear_srgb_to_oklab_vec3f(vec3f(0.125)).x, 0.5, lab_tol * 0.5),
            near(linear_srgb_to_oklab_vec3f(vec3f(8.0)).x, 2.0, lab_tol * 2.0),
            near(linear_srgb_to_oklab_vec3f(vec3f(0.5)).x, 0.7937005259840998, lab_tol * 0.7938),
        );
}

// Read three zeros separately at run time so the compiler cannot assume
// that the RGB channels are equal and simplify the conversion.
@group(1) @binding(0)
var<storage, read_write> offsets: array<u32>;

@buffer(offsets, 3u, 0u)
@expects(vec4<bool>(true))
fn test_linear_srgb_to_oklab_greys_have_zero_a_and_b(lane: u32) -> vec4<bool> {
    // Check grey levels from 1/64 to 16 (white on lane 63), their dark
    // counterparts scaled by 2^-30, and their negatives. All must give
    // exactly zero for `a` and `b`. The published rows sum to zero only
    // within about 4e-8, so a direct matrix product can leave a tint.
    //
    // Cubing `L` should recover the original level. Cubing roughly triples
    // the relative tolerance of 5.01e-5, so allow 1.6e-4.
    let level = f32(lane + 1u) / 64.0;
    let hidden = vec3f(f32(offsets[0]), f32(offsets[1]), f32(offsets[2]));
    let lab = linear_srgb_to_oklab_vec3f(level + hidden);
    let dark = linear_srgb_to_oklab_vec3f(level * 9.313225746154785e-10 + hidden);
    let negative = linear_srgb_to_oklab_vec3f(hidden - level);
    return vec4(
            lab.y == 0.0 && lab.z == 0.0,
            dark.y == 0.0 && dark.z == 0.0,
            negative.y == 0.0 && negative.z == 0.0,
            near(lab.x * lab.x * lab.x, level, 1.6e-4 * level),
        );
}

@expects(vec2<bool>(true))
fn test_linear_srgb_to_oklab_dark_colours_vec3f() -> vec2<bool> {
    // The largest channels have cube roots of about 1.26e-3 and 1.59e-6.
    // Even an absolute error of 1e-6 would fail either case. The second
    // colour is near the lower limit of supported magnitudes.
    return vec2(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(2e-9, 5e-10, 1e-9)),
                vec3f(0.0009741809415633838, 0.00019149732684524073, -1.9450306141923364e-05),
                lab_tol * 1.26e-3,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(1e-18, 4e-18, 2e-18)),
                vec3f(1.449406250029535e-06, -2.0956121515467718e-07, 8.940438918278921e-08),
                lab_tol * 1.588e-6,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_linear_srgb_to_oklab_bright_colours_vec3f() -> vec2<bool> {
    // Channels above 1 still contribute in full. The largest channels have
    // cube roots of about 3.42 and 1e6.
    return vec2(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(40.0, 3.0, 0.5)),
                vec3f(2.287780139444719, 0.6198684626609238, 0.4321883720141808),
                lab_tol * 3.42,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(3e17, 1e18, 5e16)),
                vec3f(901564.5615457518, -167371.0832837268, 169408.00444048177),
                lab_tol * 1e6,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_linear_srgb_to_oklab_scales_by_cube_root_vec3f() -> vec3<bool> {
    // Multiplying every RGB component by 8 should double `L`, `a`, and `b`
    // because the cube root of 8 is 2.
    //
    // Let `c` be the cube root of the dimmer colour's largest channel.
    // Doubling its Oklab values doubles the error bound of `5e-5 * c`.
    // The brighter colour also allows `5e-5 * 2c` per component, so the two
    // results can differ by up to `2e-4 * c`.
    let orange = vec3f(0.8, 0.3, 0.05);
    let blue = vec3f(0.02, 0.6, 0.9);
    let dark = vec3f(2e-9, 5e-10, 1e-9);
    return vec3(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(8.0 * orange),
                2.0 * linear_srgb_to_oklab_vec3f(orange),
                2e-4 * 0.9284,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(8.0 * blue),
                2.0 * linear_srgb_to_oklab_vec3f(blue),
                2e-4 * 0.9655,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(8.0 * dark),
                2.0 * linear_srgb_to_oklab_vec3f(dark),
                2e-4 * 1.26e-3,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_linear_srgb_to_oklab_negative_components_vec3f() -> vec4<bool> {
    // All four colours have negative RGB components, but none of the cube
    // roots has an input near zero. Start with the nonnegative RGB bound
    // and allow for changing each channel by 3e-6 of the largest magnitude.
    // This covers rounding in the inputs to the cube roots.
    //
    // Negating orange negates all three Oklab components. The next colour
    // has one negative root input (about -0.085) and two positive ones.
    // Losing that sign changes `a` by 1.7. The last two colours are a green
    // and a red outside the sRGB gamut with three positive root inputs.
    return vec4(
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(-0.8, -0.3, -0.05)),
                vec3f(-0.7383322046951369, -0.06267273822506918, -0.12483795594373166),
                4.9e-5,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(-1.0, 0.6, 0.1)),
                vec3f(0.3748898686119871, -2.0718298039899063, 0.028238326270869533),
                5.6e-5,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(-0.4, 1.1, -0.08)),
                vec3f(0.8446200209320849, -0.35341802042805354, 0.20811126521250492),
                5.4e-5,
            ),
            near_vec3f(
                linear_srgb_to_oklab_vec3f(vec3f(1.6, -0.1, -0.02)),
                vec3f(0.688287688187714, 0.3149363427212041, 0.15110928787698027),
                6.4e-5,
            ),
        );
}

@expects(true)
fn test_linear_srgb_to_oklab_cube_root_input_near_zero_vec3f() -> bool {
    // The first cube root takes an input of about -4e-6, so rounding there
    // can change the root appreciably. Allow `0.03 * c`, where `c` is the
    // cube root of 1.3010883.
    let lab = linear_srgb_to_oklab_vec3f(vec3f(-1.3010883, 1.0, 0.0));
    return near_vec3f(
            lab,
            vec3f(0.5815810064775956, -1.5801916609932916, 0.1335537893149839),
            0.03 * 1.0917,
        );
}

@expects(vec4<bool>(true))
fn test_linear_srgb_to_oklab_vec4f() -> vec4<bool> {
    // Check that alpha survives conversion even for black. Values of 2
    // and -0.25 also expose clamping.
    let orange = linear_srgb_to_oklab_vec4f(vec4f(0.8, 0.3, 0.05, 2.0));
    let blue = linear_srgb_to_oklab_vec4f(vec4f(0.0, 0.0, 1.0, -0.25));
    let black = linear_srgb_to_oklab_vec4f(vec4f(0.0, 0.0, 0.0, 0.5));
    return vec4(
            near_vec3f(
                orange.xyz,
                vec3f(0.7383322046951369, 0.06267273822506918, 0.12483795594373166),
                lab_tol * 0.9284,
            ) && orange.w == 2.0,
            near_vec3f(
                blue.xyz,
                vec3f(0.4520137183853429, -0.032456984168763886, -0.31152814767837517),
                lab_tol,
            ) && blue.w == -0.25,
            all(black.xyz == vec3f(0.0)),
            black.w == 0.5,
        );
}
