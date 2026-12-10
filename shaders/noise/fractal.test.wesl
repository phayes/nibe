// Generated from src/shaders/noise/fractal.test.wesl.j2. Do not edit.
// Expected values come from a host Python reference evaluated in f64:
// - octave seeds: the first word of `pcg3d(seed, octave, 0x7e44a1d5)`, with
//   `pcg3d` transcribed from Jarzynski and Olano (2020);
// - octave offsets: the top 24 bits of the first two words of
//   `pcg3d(seed, octave, 0x000ff5e7)`, times 2^-24;
// - each octave's 2D gradient noise and gradient from the reference described
//   in `gradient.test.wesl.j2`, at the doubled (split) or rotated and scaled
//   (`f32`) position plus the octave's offset, summed with amplitudes `gain^i`
//   and divided by their total. The gradient of octave `i` is scaled by `2^i`
//   (split) or multiplied by the transpose of `(lacunarity * rotation)^i`.
//
// Literal tolerances: the result averages the octaves' values, each within
// 4e-6 of the reference, so 5e-6 covers the split values. Octave gradients
// carry up to 2e-5 times their frequency, so 2e-4 covers the split gradients
// for up to 8 octaves at gain 0.5 or 6 at gain 0.6. The `f32` positions reach
// about 50, where rounding moves each octave by a few ULP of 64; that adds up
// to 3e-5 to values and 4e-4 to gradients, so those tolerances are 5e-5 and
// 5e-4. Dropping an octave, the `2^i` factor or the transpose is off by more
// than 0.01.

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::fractal::{
    eroded_gradient_split_grad_vec2f,
    eroded_gradient_split_vec2f,
    fbm_gradient_grad_vec2f,
    fbm_gradient_grad_vec3f,
    fbm_gradient_split_grad_vec2f,
    fbm_gradient_split_grad_vec3f,
    fbm_gradient_split_vec2f,
    fbm_gradient_split_vec3f,
    fbm_gradient_vec2f,
    fbm_gradient_vec3f,
    fractal_octave_offset_vec2f,
    fractal_octave_offset_vec3f,
    fractal_octave_seed_u32,
    ridged_gradient_split_grad_vec2f,
    ridged_gradient_split_grad_vec3f,
    ridged_gradient_split_vec2f,
    ridged_gradient_split_vec3f,
    turbulence_gradient_split_grad_vec2f,
    turbulence_gradient_split_grad_vec3f,
    turbulence_gradient_split_vec2f,
    turbulence_gradient_split_vec3f,
    warp_gradient_split_grad_vec2f,
    warp_gradient_split_grad_vec3f,
    warp_gradient_split_vec2f,
    warp_gradient_split_vec3f
};
import nibe_gpu::noise::split::{Split_vec2f, Split_vec3f};

// A rotation by atan(3/4), about 36.87 degrees: columns (0.8, 0.6) and
// (-0.6, 0.8). It isn't symmetric, so using its transpose gives other results.
fn rotation() -> mat2x2f {
    return mat2x2f(
            vec2f(0.8, 0.6),
            vec2f(-0.6, 0.8),
        );
}

// Octave seeds and offsets.

@expects(vec3u(583209145u, 524973157u, 1058544723u))
fn test_fractal_octave_seed_u32() -> vec3u {
    return vec3u(
            fractal_octave_seed_u32(7u, 0u),
            fractal_octave_seed_u32(7u, 3u),
            fractal_octave_seed_u32(0xdeadbeefu, 11u),
        );
}

// Offsets are multiples of 2^-24, compared within one step of the reference's
// printed digits.
@expects(vec2<bool>(true))
fn test_fractal_octave_offset() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                fractal_octave_offset_vec2f(7u, 0u),
                vec2f(0.378363609, 0.285508931),
                0.0000001,
            ),
            approx_eq_abs_vec3f(
                fractal_octave_offset_vec3f(7u, 3u),
                vec3f(0.396532893, 0.961609185, 0.0181578994),
                0.0000001,
            ),
        );
}

// Split fBm.

const split_value_tol = 0.000005;
const split_grad_tol = 0.0002;

@expects(vec3<bool>(true))
fn test_fbm_gradient_split_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                fbm_gradient_split_vec2f(
                    Split_vec2f(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                    7u,
                    4u,
                    0.5,
                ),
                -0.028337452,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                fbm_gradient_split_vec2f(
                    Split_vec2f(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                    1234u,
                    6u,
                    0.6,
                ),
                -0.0567520438,
                split_value_tol,
            ),
            // The cell limits for 8 octaves, -2^23 and 2^23 - 1.
            approx_eq_abs_f32(
                fbm_gradient_split_vec2f(
                    Split_vec2f(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                    99u,
                    8u,
                    0.5,
                ),
                0.0499887736,
                split_value_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_fbm_gradient_split_grad_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                fbm_gradient_split_grad_vec2f(
                    Split_vec2f(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                    7u,
                    4u,
                    0.5,
                ),
                vec3f(-0.028337452, 0.433811944, 0.793423979),
                split_grad_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_split_grad_vec2f(
                    Split_vec2f(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                    1234u,
                    6u,
                    0.6,
                ),
                vec3f(-0.0567520438, -1.93637876, -1.40312076),
                split_grad_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_split_grad_vec2f(
                    Split_vec2f(vec2i(8388607i, -8388608i), vec2f(0.5, 0.25)),
                    99u,
                    8u,
                    0.5,
                ),
                vec3f(0.0499887736, -1.60356023, 1.3150587),
                split_grad_tol,
            ),
        );
}

// Zero octaves give zero, and more than 24 count as 24.
@expects(vec4<bool>(true))
fn test_fbm_gradient_octave_count_limits() -> vec4<bool> {
    let p = Split_vec2f(vec2i(3i, 5i), vec2f(0.3125, 0.6875));
    return vec4(
            fbm_gradient_split_vec2f(p, 7u, 0u, 0.5) == 0.0,
            all(fbm_gradient_split_grad_vec2f(p, 7u, 0u, 0.5) == vec3f(0.0)),
            fbm_gradient_vec2f(vec2f(1.5, 2.5), 7u, 0u, 2.0, 0.5, rotation()) == 0.0,
            fbm_gradient_split_vec2f(Split_vec2f(vec2i(0i), vec2f(0.25)), 3u, 1000u, 0.9)
            == fbm_gradient_split_vec2f(Split_vec2f(vec2i(0i), vec2f(0.25)), 3u, 24u, 0.9),
        );
}

// `f32` fBm, with lacunarity 2.03 or 1.87 and the rotation above.

const f32_value_tol = 0.00005;
const f32_grad_tol = 0.0005;

@expects(vec2<bool>(true))
fn test_fbm_gradient_vec2f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(
                fbm_gradient_vec2f(vec2f(3.3125, 5.6875), 7u, 4u, 2.03, 0.5, rotation()),
                -0.101583923,
                f32_value_tol,
            ),
            approx_eq_abs_f32(
                fbm_gradient_vec2f(vec2f(-3.25, -0.875), 1234u, 5u, 1.87, 0.55, rotation()),
                -0.176756357,
                f32_value_tol,
            ),
        );
}

// With the transposed rotation the first point gives (-0.0834, 0.614, -0.871).
@expects(vec2<bool>(true))
fn test_fbm_gradient_grad_vec2f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                fbm_gradient_grad_vec2f(vec2f(3.3125, 5.6875), 7u, 4u, 2.03, 0.5, rotation()),
                vec3f(-0.101583923, 0.204753043, -0.0340438946),
                f32_grad_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_grad_vec2f(vec2f(-3.25, -0.875), 1234u, 5u, 1.87, 0.55, rotation()),
                vec3f(-0.176756357, -0.289430427, 0.328065824),
                f32_grad_tol,
            ),
        );
}

// Gradients against central differences of the value with `h = 2^-8`, for 4
// octaves. Sampling the reference found third derivatives below 2600 at gain
// 0.5, so truncation is below `2600 h^2 / 6`, 6.7e-3, and rounding adds at most
// `2 * 1e-5 / (2h)`, 2.6e-3. With the `f32` version's highest frequency,
// 2.03^3, about 8.4, the bound grows by about 16%. Tolerance
// 2e-2.

const h = 0.00390625;
const fd_tol = 0.02;

fn split_central_grad(p: Split_vec2f, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = h;
        g[k] = fbm_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + e), seed, 4u, 0.5)
            - fbm_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + -e), seed, 4u, 0.5);
    }
    return g / (2.0 * h);
}

fn f32_central_grad(p: vec2f, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = h;
        g[k] = fbm_gradient_vec2f(p + e, seed, 4u, 2.03, 0.5, rotation())
            - fbm_gradient_vec2f(p + -e, seed, 4u, 2.03, 0.5, rotation());
    }
    return g / (2.0 * h);
}

@expects(vec4<bool>(true))
fn test_fbm_gradient_grad_matches_differences() -> vec4<bool> {
    let a = Split_vec2f(vec2i(3i, 5i), vec2f(0.3125, 0.6875));
    let b = Split_vec2f(vec2i(-4i, -1i), vec2f(0.75, 0.125));
    return vec4(
            approx_eq_abs_vec2f(
                fbm_gradient_split_grad_vec2f(a, 7u, 4u, 0.5).yz,
                split_central_grad(a, 7u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                fbm_gradient_split_grad_vec2f(b, 1234u, 4u, 0.5).yz,
                split_central_grad(b, 1234u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                fbm_gradient_grad_vec2f(vec2f(3.3125, 5.6875), 7u, 4u, 2.03, 0.5, rotation()).yz,
                f32_central_grad(vec2f(3.3125, 5.6875), 7u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                fbm_gradient_grad_vec2f(vec2f(-3.25, -0.875), 1234u, 4u, 2.03, 0.5, rotation()).yz,
                f32_central_grad(vec2f(-3.25, -0.875), 1234u),
                fd_tol,
            ),
        );
}

// Ridged noise and turbulence, from the same Python reference: each octave's
// value `n` and gradient as for split fBm, then crest `max(1 - sqrt(2) |n|, 0)^2`
// weighted by `(1 - feedback) + feedback * r_previous` (ridged), or `|n|`
// (turbulence). 4 octaves, gain 0.5, feedback 0.45.
//
// Literal tolerances: a crest's slope by `n` is at most `2 sqrt(2)`, so values
// carry up to 2.9 times the octave error, 1.2e-5; tolerance 2e-5. Ridged
// gradients scale octave gradients by up to `2 sqrt(2)` and add `n`'s error
// times the octave gradient; tolerance 1e-3. Turbulence matches fBm's: 5e-6
// and 2e-4. Dropping the weight's slope, or omitting the absolute value of `n`, is off
// by more than 0.05.

// The reference points. At `point_c` and `point_d` every octave's `|n|` is
// above 0.14, away from the crests where the gradient jumps.
fn point_a() -> Split_vec2f {
    return Split_vec2f(vec2i(3i, 5i), vec2f(0.3125, 0.6875));
}

fn point_b() -> Split_vec2f {
    return Split_vec2f(vec2i(100i, -7i), vec2f(0.5625, 0.4375));
}

fn point_c() -> Split_vec2f {
    return Split_vec2f(vec2i(-4i, -1i), vec2f(0.75, 0.125));
}

fn point_d() -> Split_vec2f {
    return Split_vec2f(vec2i(-5i, 8i), vec2f(0.1875, 0.5625));
}

@expects(vec3<bool>(true))
fn test_ridged_gradient_split_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                ridged_gradient_split_vec2f(point_a(), 7u, 4u, 0.5, 0.45),
                0.480000256,
                0.00002,
            ),
            approx_eq_abs_f32(
                ridged_gradient_split_vec2f(point_b(), 21u, 4u, 0.5, 0.45),
                0.360662346,
                0.00002,
            ),
            approx_eq_abs_f32(
                ridged_gradient_split_vec2f(point_c(), 1234u, 4u, 0.5, 0.45),
                0.225284681,
                0.00002,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_ridged_gradient_split_grad_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                ridged_gradient_split_grad_vec2f(point_a(), 7u, 4u, 0.5, 0.45),
                vec3f(0.480000256, -0.657749667, 2.0233868),
                0.001,
            ),
            approx_eq_abs_vec3f(
                ridged_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5, 0.45),
                vec3f(0.225284681, -0.285675112, -0.923359744),
                0.001,
            ),
            approx_eq_abs_vec3f(
                ridged_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5, 0.45),
                vec3f(0.475008314, 1.66552397, 0.364291661),
                0.001,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_turbulence_gradient_split_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                turbulence_gradient_split_vec2f(point_a(), 7u, 4u, 0.5),
                0.197725894,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                turbulence_gradient_split_vec2f(point_b(), 21u, 4u, 0.5),
                0.258515803,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                turbulence_gradient_split_vec2f(point_c(), 1234u, 4u, 0.5),
                0.341062873,
                split_value_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_turbulence_gradient_split_grad_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                turbulence_gradient_split_grad_vec2f(point_a(), 7u, 4u, 0.5),
                vec3f(0.197725894, 0.421828841, -0.77089022),
                split_grad_tol,
            ),
            approx_eq_abs_vec3f(
                turbulence_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5),
                vec3f(0.341062873, 0.087311378, 0.561694907),
                split_grad_tol,
            ),
            approx_eq_abs_vec3f(
                turbulence_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5),
                vec3f(0.192958651, -0.896747406, -0.188788439),
                split_grad_tol,
            ),
        );
}

// Zero octaves give zero.
@expects(vec4<bool>(true))
fn test_ridged_and_turbulence_zero_octaves() -> vec4<bool> {
    return vec4(
            ridged_gradient_split_vec2f(point_a(), 7u, 0u, 0.5, 0.45) == 0.0,
            all(ridged_gradient_split_grad_vec2f(point_a(), 7u, 0u, 0.5, 0.45) == vec3f(0.0)),
            turbulence_gradient_split_vec2f(point_a(), 7u, 0u, 0.5) == 0.0,
            all(turbulence_gradient_split_grad_vec2f(point_a(), 7u, 0u, 0.5) == vec3f(0.0)),
        );
}

// Gradients against central differences with `h = 2^-8`, at points away from
// every octave's zero crossing: a step moves the top octave by below 0.05,
// less than its `|n|`. Sampling the reference away from crossings found third
// derivatives below 4000 for ridged noise and 2600 for turbulence, so
// truncation is below `4000 h^2 / 6`, 1.1e-2. Rounding adds at most
// `2 * 2e-5 / (2h)`, 5.1e-3. Tolerance 2e-2.

fn ridged_central_grad(p: Split_vec2f, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = h;
        g[k] = ridged_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + e), seed, 4u, 0.5, 0.45)
            - ridged_gradient_split_vec2f(
                Split_vec2f(p.cell, p.fraction + -e),
                seed,
                4u,
                0.5,
                0.45,
            );
    }
    return g / (2.0 * h);
}

fn turbulence_central_grad(p: Split_vec2f, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = h;
        g[k] = turbulence_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + e), seed, 4u, 0.5)
            - turbulence_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + -e), seed, 4u, 0.5);
    }
    return g / (2.0 * h);
}

@expects(vec4<bool>(true))
fn test_ridged_and_turbulence_grad_match_differences() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec2f(
                ridged_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5, 0.45).yz,
                ridged_central_grad(point_c(), 1234u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                ridged_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5, 0.45).yz,
                ridged_central_grad(point_d(), 17u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                turbulence_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5).yz,
                turbulence_central_grad(point_c(), 1234u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                turbulence_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5).yz,
                turbulence_central_grad(point_d(), 17u),
                fd_tol,
            ),
        );
}

// Eroded noise, from the same Python reference: each octave's value, own
// gradient `g` and Hessian `H` as for split fBm; `S` sums `gain^k g_k`, `B`
// sums `gain^k 2^k H_k`, octave `i` adds `gain^i n / (1 + erosion |S|^2)`, and
// its gradient adds `gain^i (2^i g / D - 2 erosion n B S / D^2)`. The
// reference's gradient agrees with its own central differences to 3e-9.
// 4 octaves, gain 0.5.
//
// Literal tolerances: values average octave values damped by at most 1, so
// 2e-5. The gradient's damping term multiplies Hessian errors, up to 2e-4
// times the frequency, by at most 1; tolerance 2e-3. The damping term changes
// these gradients by 0.05 to 0.8, so leaving it out fails.

@expects(vec3<bool>(true))
fn test_eroded_gradient_split_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                eroded_gradient_split_vec2f(point_a(), 7u, 4u, 0.5, 2.0),
                -0.0485256127,
                0.00002,
            ),
            approx_eq_abs_f32(
                eroded_gradient_split_vec2f(point_c(), 1234u, 4u, 0.5, 0.5),
                -0.0800036989,
                0.00002,
            ),
            approx_eq_abs_f32(
                eroded_gradient_split_vec2f(point_d(), 17u, 4u, 0.5, 4.0),
                -0.165511876,
                0.00002,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_eroded_gradient_split_grad_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                eroded_gradient_split_grad_vec2f(point_a(), 7u, 4u, 0.5, 2.0),
                vec3f(-0.0485256127, 0.351118055, 0.215908371),
                0.002,
            ),
            approx_eq_abs_vec3f(
                eroded_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5, 0.5),
                vec3f(-0.0800036989, -0.679615834, -1.16862655),
                0.002,
            ),
            approx_eq_abs_vec3f(
                eroded_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5, 4.0),
                vec3f(-0.165511876, 1.3767836, 0.0889811589),
                0.002,
            ),
        );
}

// Zero octaves give zero; huge erosion stays finite and damps toward zero.
@expects(vec3<bool>(true))
fn test_eroded_gradient_split_limits() -> vec3<bool> {
    let huge = 1.2379400392853803e27; // 2^90, the documented limit
    let g = eroded_gradient_split_grad_vec2f(point_a(), 7u, 4u, 0.5, huge);
    return vec3(
            eroded_gradient_split_vec2f(point_a(), 7u, 0u, 0.5, 2.0) == 0.0,
            all(eroded_gradient_split_grad_vec2f(point_a(), 7u, 0u, 0.5, 2.0) == vec3f(0.0)),
            approx_eq_abs_vec3f(g, vec3f(0.0), 0.001),
        );
}

// The gradient against central differences with `h = 2^-10`. Sampling the
// reference at erosion 4 found third derivatives below 30000, so truncation is
// below `30000 h^2 / 6`, 4.8e-3. Rounding adds at most `2 * 2e-5 / (2h)`,
// 2.0e-2. Tolerance 3e-2; the damping term changes these gradients by 0.12 or
// more in some component.

fn eroded_central_grad(p: Split_vec2f, seed: u32, erosion: f32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = 0.0009765625;
        g[k] =
            eroded_gradient_split_vec2f(Split_vec2f(p.cell, p.fraction + e), seed, 4u, 0.5, erosion)
            - eroded_gradient_split_vec2f(
                Split_vec2f(p.cell, p.fraction + -e),
                seed,
                4u,
                0.5,
                erosion,
            );
    }
    return g / (2.0 * 0.0009765625);
}

@expects(vec2<bool>(true))
fn test_eroded_gradient_split_grad_matches_differences() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                eroded_gradient_split_grad_vec2f(point_c(), 1234u, 4u, 0.5, 0.5).yz,
                eroded_central_grad(point_c(), 1234u, 0.5),
                0.03,
            ),
            approx_eq_abs_vec2f(
                eroded_gradient_split_grad_vec2f(point_d(), 17u, 4u, 0.5, 4.0).yz,
                eroded_central_grad(point_d(), 17u, 4.0),
                0.03,
            ),
        );
}

// Domain warp, from the same Python reference: split fBm at `p` shifted by
// (5.2, 1.3) and by (-17.7, 9.2) gives the displacement, times `strength`, and
// split fBm at the moved position gives the result. Its gradient is the
// chain rule `grad F + strength * (F_x grad f_x + F_y grad f_y)`; the
// reference's agrees with its own central differences to 4e-9.
//
// Literal tolerances: the displacement carries up to `strength * 5e-6`, which
// moves the result by that times its slope, below 2; with the final fBm's own
// error, values are within 1e-4 for strengths up to 4. Gradients add the
// fBm gradients' errors, 2e-4 each, scaled by up to `1 + 2 strength`, and the
// displacement error times second derivatives below 70; tolerance 2e-2. The
// chain-rule term changes these gradients by 0.16 to 6.9.

fn warp_offset_x() -> vec2f {
    return vec2f(5.2, 1.3);
}

fn warp_offset_y() -> vec2f {
    return vec2f(-17.7, 9.2);
}

@expects(vec3<bool>(true))
fn test_warp_gradient_split_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                warp_gradient_split_vec2f(
                    point_a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                -0.165322334,
                0.0001,
            ),
            approx_eq_abs_f32(
                warp_gradient_split_vec2f(
                    point_c(),
                    1234u,
                    4u,
                    0.5,
                    4.0,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                -0.165495142,
                0.0001,
            ),
            approx_eq_abs_f32(
                warp_gradient_split_vec2f(
                    Split_vec2f(vec2i(1000i, -77i), vec2f(0.5, 0.25)),
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                0.279799845,
                0.0001,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_warp_gradient_split_grad_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                warp_gradient_split_grad_vec2f(
                    point_a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                vec3f(-0.165322334, 0.275707109, 0.344731168),
                0.02,
            ),
            approx_eq_abs_vec3f(
                warp_gradient_split_grad_vec2f(
                    point_c(),
                    1234u,
                    4u,
                    0.5,
                    4.0,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                vec3f(-0.165495142, 7.49892945, 5.38318086),
                0.02,
            ),
            approx_eq_abs_vec3f(
                warp_gradient_split_grad_vec2f(
                    Split_vec2f(vec2i(1000i, -77i), vec2f(0.5, 0.25)),
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_x(),
                    warp_offset_y(),
                ),
                vec3f(0.279799845, 0.459259006, 0.747548534),
                0.02,
            ),
        );
}

// With zero strength the warp leaves the position alone, so the result is
// the fBm literal at `point_a` from above.
@expects(true)
fn test_warp_gradient_split_zero_strength() -> bool {
    return approx_eq_abs_f32(
            warp_gradient_split_vec2f(
                point_a(),
                7u,
                4u,
                0.5,
                0.0,
                warp_offset_x(),
                warp_offset_y(),
            ),
            -0.028337452,
            split_value_tol,
        );
}

// The gradient against central differences with `h = 2^-9`. Sampling the
// reference at 3 octaves and strength 1.5 found third derivatives below 11200,
// so truncation is below `11200 h^2 / 6`, 7.1e-3; rounding adds at most
// `2 * 2e-5 / (2h)`, 1.0e-2. Tolerance 3e-2; the chain-rule term is 0.16 or
// more at these points.

fn warp_central_grad(p: Split_vec2f, seed: u32, octaves: u32, gain: f32, strength: f32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = 0.001953125;
        g[k] = warp_gradient_split_vec2f(
                Split_vec2f(p.cell, p.fraction + e),
                seed,
                octaves,
                gain,
                strength,
                warp_offset_x(),
                warp_offset_y(),
            ) - warp_gradient_split_vec2f(
                Split_vec2f(p.cell, p.fraction + -e),
                seed,
                octaves,
                gain,
                strength,
                warp_offset_x(),
                warp_offset_y(),
            );
    }
    return g / (2.0 * 0.001953125);
}

@expects(vec2<bool>(true))
fn test_warp_gradient_split_grad_matches_differences() -> vec2<bool> {
    let far = Split_vec2f(vec2i(1000i, -77i), vec2f(0.5, 0.25));
    return vec2(
            approx_eq_abs_vec2f(
                warp_gradient_split_grad_vec2f(
                    point_a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_x(),
                    warp_offset_y(),
                ).yz,
                warp_central_grad(point_a(), 7u, 3u, 0.5, 1.5),
                0.03,
            ),
            approx_eq_abs_vec2f(
                warp_gradient_split_grad_vec2f(
                    far,
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_x(),
                    warp_offset_y(),
                ).yz,
                warp_central_grad(far, 99u, 2u, 0.6, 0.75),
                0.03,
            ),
        );
}

// 3D sums, from a host Python reference evaluated in f64: the same octave
// seeds and offsets (all three words), and each octave's 3D gradient noise and
// gradient from the reference described in `gradient.test.wesl.j2`, which this
// reference reproduces at that file's 3D points. The reference's analytic
// gradients agree with its own central differences to 3e-9.
//
// Literal tolerances: `gradient.test.wesl.j2` holds 3D octave values to 4e-6
// and gradients to 2e-5, as in 2D, so the 2D fBm, ridged, turbulence and warp
// tolerances carry over. The ridged crest's slope by `n` is `4 / sqrt(3)`,
// below the 2D `2 sqrt(2)`. The `f32` fBm points reach about 60, as in 2D;
// the rotation's entries are rounded to `f32` in the reference too.

// The 3D reference points. At `point_3c` and `point_3d` every octave's `|n|`
// is above 0.24, away from the crests where the gradient jumps.
fn point_3a() -> Split_vec3f {
    return Split_vec3f(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875));
}

fn point_3b() -> Split_vec3f {
    return Split_vec3f(vec3i(-4i, -1i, 6i), vec3f(0.75, 0.125, 0.4375));
}

fn point_3c() -> Split_vec3f {
    return Split_vec3f(vec3i(-3i, 10i, 8i), vec3f(0.75, 0.875, 0.8125));
}

fn point_3d() -> Split_vec3f {
    return Split_vec3f(vec3i(-11i, 10i, 0i), vec3f(0.25, 0.0625, 0.6875));
}

fn point_3e() -> Split_vec3f {
    return Split_vec3f(vec3i(100i, -7i, 3i), vec3f(0.5625, 0.4375, 0.3125));
}

// The cell limits for 8 octaves, 2^23 - 1 and -2^23.
fn point_3far() -> Split_vec3f {
    return Split_vec3f(vec3i(8388607i, -8388608i, 12345i), vec3f(0.5, 0.25, 0.75));
}

// A rotation with rows (2, -1, 2) / 3, (2, 2, -1) / 3 and (-1, 2, 2) / 3,
// given by columns. It isn't symmetric, so using its transpose gives other
// results.
fn rotation_3d() -> mat3x3f {
    return mat3x3f(
            vec3f(0.6666667, 0.6666667, -0.33333334),
            vec3f(-0.33333334, 0.6666667, 0.6666667),
            vec3f(0.6666667, -0.33333334, 0.6666667),
        );
}

// 3D split fBm.

@expects(vec3<bool>(true))
fn test_fbm_gradient_split_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                fbm_gradient_split_vec3f(point_3a(), 7u, 4u, 0.5),
                0.0573956837,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                fbm_gradient_split_vec3f(point_3b(), 1234u, 6u, 0.6),
                -0.123520476,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                fbm_gradient_split_vec3f(point_3far(), 99u, 8u, 0.5),
                0.0275646965,
                split_value_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_fbm_gradient_split_grad_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                fbm_gradient_split_grad_vec3f(point_3a(), 7u, 4u, 0.5),
                vec4f(0.0573956837, -0.280078875, 0.699570674, -0.0970184313),
                split_grad_tol,
            ),
            approx_eq_abs_vec4f(
                fbm_gradient_split_grad_vec3f(point_3b(), 1234u, 6u, 0.6),
                vec4f(-0.123520476, 0.172927221, -0.43509678, -1.00890134),
                split_grad_tol,
            ),
            approx_eq_abs_vec4f(
                fbm_gradient_split_grad_vec3f(point_3far(), 99u, 8u, 0.5),
                vec4f(0.0275646965, 0.0520950761, -0.429941717, 0.118317605),
                split_grad_tol,
            ),
        );
}

// Zero octaves give zero, and more than 24 count as 24.
@expects(vec4<bool>(true))
fn test_fbm_gradient_3d_octave_count_limits() -> vec4<bool> {
    let p = Split_vec3f(vec3i(0i), vec3f(0.25));
    return vec4(
            fbm_gradient_split_vec3f(point_3a(), 7u, 0u, 0.5) == 0.0,
            all(fbm_gradient_split_grad_vec3f(point_3a(), 7u, 0u, 0.5) == vec4f(0.0)),
            all(
                fbm_gradient_grad_vec3f(vec3f(1.5, 2.5, -0.5), 7u, 0u, 2.0, 0.5, rotation_3d())
                == vec4f(0.0),
            ),
            fbm_gradient_split_vec3f(p, 3u, 1000u, 0.9)
            == fbm_gradient_split_vec3f(p, 3u, 24u, 0.9),
        );
}

// 3D `f32` fBm, with lacunarity 2.03 or 1.87 and the rotation above.

@expects(vec3<bool>(true))
fn test_fbm_gradient_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                fbm_gradient_vec3f(
                    vec3f(3.3125, 5.6875, -2.4375),
                    7u,
                    4u,
                    2.03,
                    0.5,
                    rotation_3d(),
                ),
                -0.187044248,
                f32_value_tol,
            ),
            approx_eq_abs_f32(
                fbm_gradient_vec3f(
                    vec3f(-3.25, -0.875, 1.625),
                    1234u,
                    5u,
                    1.87,
                    0.55,
                    rotation_3d(),
                ),
                -0.117830857,
                f32_value_tol,
            ),
            fbm_gradient_vec3f(vec3f(1.5, 2.5, -0.5), 7u, 0u, 2.0, 0.5, rotation_3d()) == 0.0,
        );
}

// With the transposed rotation the first point gives
// (0.00504, -0.0872, -0.312, -0.626).
@expects(vec2<bool>(true))
fn test_fbm_gradient_grad_vec3f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                fbm_gradient_grad_vec3f(
                    vec3f(3.3125, 5.6875, -2.4375),
                    7u,
                    4u,
                    2.03,
                    0.5,
                    rotation_3d(),
                ),
                vec4f(-0.187044248, 0.553797248, -0.15341412, -0.131085828),
                f32_grad_tol,
            ),
            approx_eq_abs_vec4f(
                fbm_gradient_grad_vec3f(
                    vec3f(-3.25, -0.875, 1.625),
                    1234u,
                    5u,
                    1.87,
                    0.55,
                    rotation_3d(),
                ),
                vec4f(-0.117830857, 0.159536028, -0.242274628, -0.395892047),
                f32_grad_tol,
            ),
        );
}

// 3D fBm gradients against central differences with `h = 2^-8`, for 4
// octaves. Sampling the reference found third derivatives below 2400 for the
// split sum and 1600 for the `f32` one, so truncation is below
// `2400 h^2 / 6`, 6.1e-3; rounding adds at most `2 * 1e-5 / (2h)`, 2.6e-3.
// Tolerance 2e-2, as in 2D.

fn split_central_grad_3d(p: Split_vec3f, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = h;
        g[k] = fbm_gradient_split_vec3f(Split_vec3f(p.cell, p.fraction + e), seed, 4u, 0.5)
            - fbm_gradient_split_vec3f(Split_vec3f(p.cell, p.fraction + -e), seed, 4u, 0.5);
    }
    return g / (2.0 * h);
}

fn f32_central_grad_3d(p: vec3f, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = h;
        g[k] = fbm_gradient_vec3f(p + e, seed, 4u, 2.03, 0.5, rotation_3d())
            - fbm_gradient_vec3f(p + -e, seed, 4u, 2.03, 0.5, rotation_3d());
    }
    return g / (2.0 * h);
}

@expects(vec4<bool>(true))
fn test_fbm_gradient_grad_3d_matches_differences() -> vec4<bool> {
    let a = vec3f(3.3125, 5.6875, -2.4375);
    let b = vec3f(-3.25, -0.875, 1.625);
    return vec4(
            approx_eq_abs_vec3f(
                fbm_gradient_split_grad_vec3f(point_3a(), 7u, 4u, 0.5).yzw,
                split_central_grad_3d(point_3a(), 7u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_split_grad_vec3f(point_3b(), 1234u, 4u, 0.5).yzw,
                split_central_grad_3d(point_3b(), 1234u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_grad_vec3f(a, 7u, 4u, 2.03, 0.5, rotation_3d()).yzw,
                f32_central_grad_3d(a, 7u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                fbm_gradient_grad_vec3f(b, 1234u, 4u, 2.03, 0.5, rotation_3d()).yzw,
                f32_central_grad_3d(b, 1234u),
                fd_tol,
            ),
        );
}

// 3D ridged noise and turbulence, as in 2D, with the same crest
// `max(1 - sqrt(2) |n|, 0)^2`. 4 octaves, gain 0.5, feedback 0.45, and the 2D
// tolerances. A crest scale of `2 / sqrt(3)` moves these values by 0.076 or
// more; dropping the weight's slope moves each of these ridged gradients by
// 0.02 to 0.15 in some component, and omitting the absolute value of `n` moves every
// turbulence result by more than 0.05.

@expects(vec3<bool>(true))
fn test_ridged_gradient_split_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                ridged_gradient_split_vec3f(point_3a(), 7u, 4u, 0.5, 0.45),
                0.443992382,
                0.00002,
            ),
            approx_eq_abs_f32(
                ridged_gradient_split_vec3f(point_3e(), 21u, 4u, 0.5, 0.45),
                0.479404207,
                0.00002,
            ),
            approx_eq_abs_f32(
                ridged_gradient_split_vec3f(point_3c(), 6u, 4u, 0.5, 0.45),
                0.221616297,
                0.00002,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_ridged_gradient_split_grad_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                ridged_gradient_split_grad_vec3f(point_3a(), 7u, 4u, 0.5, 0.45),
                vec4f(0.443992382, 1.02636245, -0.33651018, -0.176046241),
                0.001,
            ),
            approx_eq_abs_vec4f(
                ridged_gradient_split_grad_vec3f(point_3c(), 6u, 4u, 0.5, 0.45),
                vec4f(0.221616297, -0.216905843, -0.235887892, -0.377133042),
                0.001,
            ),
            approx_eq_abs_vec4f(
                ridged_gradient_split_grad_vec3f(point_3d(), 36u, 4u, 0.5, 0.45),
                vec4f(0.340269412, -0.434133524, -1.20265215, 0.00403278204),
                0.001,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_turbulence_gradient_split_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                turbulence_gradient_split_vec3f(point_3a(), 7u, 4u, 0.5),
                0.206452232,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                turbulence_gradient_split_vec3f(point_3e(), 21u, 4u, 0.5),
                0.192209889,
                split_value_tol,
            ),
            approx_eq_abs_f32(
                turbulence_gradient_split_vec3f(point_3c(), 6u, 4u, 0.5),
                0.341133588,
                split_value_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_turbulence_gradient_split_grad_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                turbulence_gradient_split_grad_vec3f(point_3a(), 7u, 4u, 0.5),
                vec4f(0.206452232, -0.396820293, 0.0964524145, 0.120384742),
                split_grad_tol,
            ),
            approx_eq_abs_vec4f(
                turbulence_gradient_split_grad_vec3f(point_3c(), 6u, 4u, 0.5),
                vec4f(0.341133588, 0.173560371, 0.202939991, 0.279654688),
                split_grad_tol,
            ),
            approx_eq_abs_vec4f(
                turbulence_gradient_split_grad_vec3f(point_3d(), 36u, 4u, 0.5),
                vec4f(0.269472145, 0.398457495, 0.833561259, -0.0646088783),
                split_grad_tol,
            ),
        );
}

// Zero octaves give zero.
@expects(vec4<bool>(true))
fn test_ridged_and_turbulence_3d_zero_octaves() -> vec4<bool> {
    return vec4(
            ridged_gradient_split_vec3f(point_3a(), 7u, 0u, 0.5, 0.45) == 0.0,
            all(ridged_gradient_split_grad_vec3f(point_3a(), 7u, 0u, 0.5, 0.45) == vec4f(0.0)),
            turbulence_gradient_split_vec3f(point_3a(), 7u, 0u, 0.5) == 0.0,
            all(turbulence_gradient_split_grad_vec3f(point_3a(), 7u, 0u, 0.5) == vec4f(0.0)),
        );
}

// Gradients against central differences with `h = 2^-8`, at points away from
// every octave's zero crossing: at every sample of the differences, each
// octave's `|n|` stays above 0.24, and below 0.45, short of where the crest
// reaches 0. Sampling the reference away from crossings found third
// derivatives below 3600 for ridged noise and 2500 for turbulence, so
// truncation is below `3600 h^2 / 6`, 9.2e-3. Rounding adds at most
// `2 * 2e-5 / (2h)`, 5.1e-3. Tolerance 2e-2, as in 2D.

fn ridged_central_grad_3d(p: Split_vec3f, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = h;
        g[k] = ridged_gradient_split_vec3f(Split_vec3f(p.cell, p.fraction + e), seed, 4u, 0.5, 0.45)
            - ridged_gradient_split_vec3f(
                Split_vec3f(p.cell, p.fraction + -e),
                seed,
                4u,
                0.5,
                0.45,
            );
    }
    return g / (2.0 * h);
}

fn turbulence_central_grad_3d(p: Split_vec3f, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = h;
        g[k] = turbulence_gradient_split_vec3f(Split_vec3f(p.cell, p.fraction + e), seed, 4u, 0.5)
            - turbulence_gradient_split_vec3f(Split_vec3f(p.cell, p.fraction + -e), seed, 4u, 0.5);
    }
    return g / (2.0 * h);
}

@expects(vec4<bool>(true))
fn test_ridged_and_turbulence_3d_grad_match_differences() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec3f(
                ridged_gradient_split_grad_vec3f(point_3c(), 6u, 4u, 0.5, 0.45).yzw,
                ridged_central_grad_3d(point_3c(), 6u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                ridged_gradient_split_grad_vec3f(point_3d(), 36u, 4u, 0.5, 0.45).yzw,
                ridged_central_grad_3d(point_3d(), 36u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                turbulence_gradient_split_grad_vec3f(point_3c(), 6u, 4u, 0.5).yzw,
                turbulence_central_grad_3d(point_3c(), 6u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                turbulence_gradient_split_grad_vec3f(point_3d(), 36u, 4u, 0.5).yzw,
                turbulence_central_grad_3d(point_3d(), 36u),
                fd_tol,
            ),
        );
}

// 3D domain warp, as in 2D with a third displacement from split fBm at `p`
// shifted by (8.3, -2.8, -11.4); the other offsets gain z components 2.8 and
// 4.1. The reference rounds the offsets to `f32`. The 2D tolerances carry
// over. Leaving out the chain-rule term moves each of these gradients by 0.069
// or more in some component, and up to 1.8.

fn warp_offset_3x() -> vec3f {
    return vec3f(5.2, 1.3, 2.8);
}

fn warp_offset_3y() -> vec3f {
    return vec3f(-17.7, 9.2, 4.1);
}

fn warp_offset_3z() -> vec3f {
    return vec3f(8.3, -2.8, -11.4);
}

fn point_3warp_far() -> Split_vec3f {
    return Split_vec3f(vec3i(1000i, -77i, 250i), vec3f(0.5, 0.25, 0.625));
}

@expects(vec3<bool>(true))
fn test_warp_gradient_split_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                warp_gradient_split_vec3f(
                    point_3a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                0.0116995932,
                0.0001,
            ),
            approx_eq_abs_f32(
                warp_gradient_split_vec3f(
                    point_3b(),
                    1234u,
                    4u,
                    0.5,
                    4.0,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                -0.161845045,
                0.0001,
            ),
            approx_eq_abs_f32(
                warp_gradient_split_vec3f(
                    point_3warp_far(),
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                0.135287467,
                0.0001,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_warp_gradient_split_grad_vec3f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                warp_gradient_split_grad_vec3f(
                    point_3a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                vec4f(0.0116995932, 0.0120943429, 0.0431254927, -0.00731923152),
                0.02,
            ),
            approx_eq_abs_vec4f(
                warp_gradient_split_grad_vec3f(
                    point_3b(),
                    1234u,
                    4u,
                    0.5,
                    4.0,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                vec4f(-0.161845045, 1.45531233, 1.79138062, -1.01620206),
                0.02,
            ),
            approx_eq_abs_vec4f(
                warp_gradient_split_grad_vec3f(
                    point_3warp_far(),
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ),
                vec4f(0.135287467, 0.0816021569, -0.189946173, 0.240709002),
                0.02,
            ),
        );
}

// With zero strength the warp leaves the position alone, so the result is
// the 3D fBm literal at `point_3a` from above.
@expects(true)
fn test_warp_gradient_split_3d_zero_strength() -> bool {
    return approx_eq_abs_f32(
            warp_gradient_split_vec3f(
                point_3a(),
                7u,
                4u,
                0.5,
                0.0,
                warp_offset_3x(),
                warp_offset_3y(),
                warp_offset_3z(),
            ),
            0.0573956837,
            split_value_tol,
        );
}

// The gradient against central differences with `h = 2^-9`. Sampling the
// reference at 3 octaves and strength 1.5 found third derivatives below 9400,
// so truncation is below `9400 h^2 / 6`, 6.0e-3; rounding adds at most
// `2 * 2e-5 / (2h)`, 1.0e-2. Tolerance 3e-2, as in 2D.

fn warp_central_grad_3d(
    p: Split_vec3f,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = 0.001953125;
        g[k] = warp_gradient_split_vec3f(
                Split_vec3f(p.cell, p.fraction + e),
                seed,
                octaves,
                gain,
                strength,
                warp_offset_3x(),
                warp_offset_3y(),
                warp_offset_3z(),
            ) - warp_gradient_split_vec3f(
                Split_vec3f(p.cell, p.fraction + -e),
                seed,
                octaves,
                gain,
                strength,
                warp_offset_3x(),
                warp_offset_3y(),
                warp_offset_3z(),
            );
    }
    return g / (2.0 * 0.001953125);
}

@expects(vec2<bool>(true))
fn test_warp_gradient_split_grad_3d_matches_differences() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                warp_gradient_split_grad_vec3f(
                    point_3a(),
                    7u,
                    3u,
                    0.5,
                    1.5,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ).yzw,
                warp_central_grad_3d(point_3a(), 7u, 3u, 0.5, 1.5),
                0.03,
            ),
            approx_eq_abs_vec3f(
                warp_gradient_split_grad_vec3f(
                    point_3warp_far(),
                    99u,
                    2u,
                    0.6,
                    0.75,
                    warp_offset_3x(),
                    warp_offset_3y(),
                    warp_offset_3z(),
                ).yzw,
                warp_central_grad_3d(point_3warp_far(), 99u, 2u, 0.6, 0.75),
                0.03,
            ),
        );
}
