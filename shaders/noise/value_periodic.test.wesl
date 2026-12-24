// Generated from src/shaders/noise/value_periodic.test.wesl.j2. Do not edit.
// Periodic value noise. Expected values come from the host Python reference
// described in `value.test.wesl.j2`, with each corner's cell taken modulo the
// period (Euclidean, so always from 0 to `period - 1`) before hashing. That
// reference reproduces the plain value noise literals there. The tolerances
// are those of `value.test.wesl.j2`: 4e-6 for values and 2e-5 for gradients,
// and 2e-6 for 1D values.

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::split::{Split_2d, Split_3d};
import nibe_gpu::noise::value::{
    value_noise_periodic_1d,
    value_noise_periodic_2d,
    value_noise_periodic_3d,
    value_noise_periodic_grad_1d,
    value_noise_periodic_grad_2d,
    value_noise_periodic_grad_3d,
    value_noise_periodic_second_derivative,
    value_noise_periodic_split_2d,
    value_noise_periodic_split_3d,
    value_noise_periodic_split_grad_2d,
    value_noise_periodic_split_grad_3d
};

const value_tol = 0.000004;
const grad_tol = 0.00002;
const value_tol_1d = 0.000002;

// Literal values: a cell whose far corners wrap to 0 in both axes and a
// negative cell; in 3D a cell whose far corner wraps in x and z, and a cell far
// from the origin with a period of 1 in y, where the y derivative is zero.

@expects(vec4<bool>(true))
fn test_value_noise_periodic_split_2d() -> vec4<bool> {
    let wrap = Split_2d(vec2i(4i, 2i), vec2f(0.3125, 0.6875));
    let negative = Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125));
    return vec4(
            approx_eq_abs_f32(
                value_noise_periodic_split_2d(wrap, vec2i(5i, 3i), 7u),
                -0.040532397,
                value_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(wrap, vec2i(5i, 3i), 7u),
                vec3f(-0.040532397, 0.37864296, -1.30795209),
                grad_tol,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_split_2d(negative, vec2i(5i, 3i), 1234u),
                0.416791224,
                value_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(negative, vec2i(5i, 3i), 1234u),
                vec3f(0.416791224, 1.08280578, -0.0759278265),
                grad_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_value_noise_periodic_split_3d() -> vec4<bool> {
    let wrap = Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875));
    let far = Split_3d(vec3i(-7i, 0i, 2000000000i), vec3f(0.5, 0.125, 0.375));
    return vec4(
            approx_eq_abs_f32(
                value_noise_periodic_split_3d(wrap, vec3i(3i, 4i, 6i), 9u),
                -0.25663103,
                value_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(wrap, vec3i(3i, 4i, 6i), 9u),
                vec4f(-0.25663103, 0.695301012, -1.16697206, 0.119358723),
                grad_tol,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_split_3d(far, vec3i(7i, 1i, 9i), 42u),
                0.128168811,
                value_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(far, vec3i(7i, 1i, 9i), 42u),
                vec4f(0.128168811, -1.47050855, 0.0, 1.07013352),
                grad_tol,
            ),
        );
}

// Inside the first period the noise is plain value noise. In 2D, cell (3, 5)
// with period (16, 9) gives the plain noise's literal from `value.test.wesl.j2`;
// in 3D, cell (1, 2, 3) with period (3, 4, 6) has its far corner at (2, 3, 4).
@expects(vec2<bool>(true))
fn test_value_noise_periodic_split_inside_first_period() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                    vec2i(16i, 9i),
                    7u,
                ),
                vec3f(-0.322130298, -0.882483903, -1.28383773),
                grad_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(1i, 2i, 3i), vec3f(0.25, 0.625, 0.875)),
                    vec3i(3i, 4i, 6i),
                    9u,
                ),
                vec4f(-0.101300837, 0.680414866, 1.42369576, 0.0448046789),
                grad_tol,
            ),
        );
}

// Tiling: moving by whole periods, to negative cells and to the `i32` extremes,
// gives the same value and gradient. The base cells lie at `period - 1`, so
// their far corners wrap too. Each pair evaluates the same arithmetic on the
// same fraction, so the results agree to rounding.

@expects(vec3<bool>(true))
fn test_value_noise_periodic_split_tiles_vec2f() -> vec3<bool> {
    let period = vec2i(5i, 3i);
    let f = vec2f(0.3125, 0.6875);
    let here = value_noise_periodic_split_grad_2d(Split_2d(vec2i(4i, 2i), f), period, 7u);
    return vec3(
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(Split_2d(vec2i(-1i, -1i), f), period, 7u),
                here,
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(Split_2d(vec2i(-996i, 302i), f), period, 7u),
                here,
                grad_tol,
            ),
            // -2^31 is 2 modulo 5 and 1 modulo 3, so (-2^31 + 2, -2^31 + 1) is cell (4, 2).
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(-2147483646i, -2147483647i), f),
                    period,
                    7u,
                ),
                here,
                grad_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_value_noise_periodic_split_tiles_vec3f() -> vec2<bool> {
    let period = vec3i(2i, 4i, 8i);
    let f = vec3f(0.25, 0.625, 0.875);
    let here = value_noise_periodic_split_grad_3d(Split_3d(vec3i(1i, 3i, 7i), f), period, 9u);
    return vec2(
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(Split_3d(vec3i(-1i, -5i, -9i), f), period, 9u),
                here,
                grad_tol,
            ),
            // 2^31 - 1 is 1 modulo 2, 3 modulo 4 and 7 modulo 8. At the `i32`
            // maximum the far corner wraps without forming `cell + 1`.
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(Split_3d(vec3i(2147483647i), f), period, 9u),
                here,
                grad_tol,
            ),
        );
}

// Continuity across the seam: fraction 0 of cell `period` (cell 0 after
// wrapping) against fraction `1 - 2^-24` of cell `period - 1`, whose far corner
// wraps to 0. As in the plain value noise tests, the tolerances are 1e-5 and
// 5e-5. A far corner that doesn't wrap reads an unrelated lattice value.
@expects(vec2<bool>(true))
fn test_value_noise_periodic_split_continuous_across_seam() -> vec2<bool> {
    let a = value_noise_periodic_split_grad_2d(
            Split_2d(vec2i(5i, 1i), vec2f(0.0, 0.375)),
            vec2i(5i, 3i),
            7u,
        );
    let b = value_noise_periodic_split_grad_2d(
            Split_2d(vec2i(4i, 1i), vec2f(0.99999994, 0.375)),
            vec2i(5i, 3i),
            7u,
        );
    let c = value_noise_periodic_split_grad_3d(
            Split_3d(vec3i(0i, 2i, 6i), vec3f(0.25, 0.625, 0.0)),
            vec3i(3i, 4i, 6i),
            9u,
        );
    let d = value_noise_periodic_split_grad_3d(
            Split_3d(vec3i(0i, 2i, 5i), vec3f(0.25, 0.625, 0.99999994)),
            vec3i(3i, 4i, 6i),
            9u,
        );
    return vec2(
            approx_eq_abs_f32(a.x, b.x, 0.00001) && approx_eq_abs_vec2f(a.yz, b.yz, 0.00005),
            approx_eq_abs_f32(c.x, d.x, 0.00001) && approx_eq_abs_vec3f(c.yzw, d.yzw, 0.00005),
        );
}

// The smallest period with both cases, 2: in 2D cell (1, 0) with period (2, 2)
// wraps its far corner in x but not in y, and in 3D cell (1, 0, 1) wraps in x
// and z. In 1D, cell 1 wraps and cell 0 doesn't, matching the plain noise.
@expects(vec4<bool>(true))
fn test_value_noise_periodic_period_two() -> vec4<bool> {
    return vec4(
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(1i, 0i), vec2f(0.3125, 0.6875)),
                    vec2i(2i),
                    7u,
                ),
                vec3f(-0.451584398, 1.30987868, -1.65203038),
                grad_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(1i, 0i, 1i), vec3f(0.25, 0.625, 0.875)),
                    vec3i(2i),
                    9u,
                ),
                vec4f(0.273127274, -0.734676896, 2.01597424, -0.168315152),
                grad_tol,
            ),
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(1.3125, 2i, 7u),
                vec2f(-0.809502834, 1.40810783),
                grad_tol,
            ),
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(0.3125, 2i, 7u),
                vec2f(-0.158712632, -1.40810783),
                grad_tol,
            ),
        );
}

// The largest period, the `i32` maximum: cell -1 wraps to `period - 1`, whose
// far corner wraps to 0 without overflowing.
@expects(vec2<bool>(true))
fn test_value_noise_periodic_largest_period() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(-0.5, 2147483647i, 3u),
                vec2f(-0.145376623, 1.64125152),
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(-1i), vec2f(0.25, 0.75)),
                    vec2i(2147483647i),
                    5u,
                ),
                vec3f(0.118669859, 0.46341066, -0.857058193),
                grad_tol,
            ),
        );
}

// Analytic gradients against central differences of the shader's own values,
// in cells whose far corners wrap. The steps, `h = 2^-7`, stay within the cell,
// and the tolerances are those of `value.test.wesl.j2`: 3e-3, and 2e-3 in 1D.

const fd_h = 0.0078125;

fn central_grad_vec2f(p: Split_2d, period: vec2i, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = fd_h;
        g[k] = value_noise_periodic_split_2d(Split_2d(p.cell, p.fraction + e), period, seed)
            - value_noise_periodic_split_2d(Split_2d(p.cell, p.fraction + -e), period, seed);
    }
    return g / (2.0 * fd_h);
}

fn central_grad_vec3f(p: Split_3d, period: vec3i, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = fd_h;
        g[k] = value_noise_periodic_split_3d(Split_3d(p.cell, p.fraction + e), period, seed)
            - value_noise_periodic_split_3d(Split_3d(p.cell, p.fraction + -e), period, seed);
    }
    return g / (2.0 * fd_h);
}

@expects(vec3<bool>(true))
fn test_value_noise_periodic_grad_matches_differences() -> vec3<bool> {
    let p2 = Split_2d(vec2i(4i, 2i), vec2f(0.3125, 0.6875));
    let p3 = Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875));
    let central_1d =
        (value_noise_periodic_1d(4.3125 + fd_h, 5i, 7u)
            - value_noise_periodic_1d(4.3125 - fd_h, 5i, 7u)) / (2.0 * fd_h);
    return vec3(
            approx_eq_abs_vec2f(
                value_noise_periodic_split_grad_2d(p2, vec2i(5i, 3i), 7u).yz,
                central_grad_vec2f(p2, vec2i(5i, 3i), 7u),
                0.003,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_split_grad_3d(p3, vec3i(3i, 4i, 6i), 9u).yzw,
                central_grad_vec3f(p3, vec3i(3i, 4i, 6i), 9u),
                0.003,
            ),
            approx_eq_abs_f32(value_noise_periodic_grad_1d(4.3125, 5i, 7u).y, central_1d, 0.002),
        );
}

// The `f32` versions at the literal points above: (4.3125, 2.6875) lies in cell
// (4, 2), and (2.25, -2.375, 5.875) in cell (2, -3, 5), with exact fractions.
@expects(vec4<bool>(true))
fn test_value_noise_periodic_position() -> vec4<bool> {
    let p2 = vec2f(4.3125, 2.6875);
    let p3 = vec3f(2.25, -2.375, 5.875);
    return vec4(
            approx_eq_abs_f32(
                value_noise_periodic_2d(p2, vec2i(5i, 3i), 7u),
                -0.040532397,
                value_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_grad_2d(p2, vec2i(5i, 3i), 7u),
                vec3f(-0.040532397, 0.37864296, -1.30795209),
                grad_tol,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_3d(p3, vec3i(3i, 4i, 6i), 9u),
                -0.25663103,
                value_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_grad_3d(p3, vec3i(3i, 4i, 6i), 9u),
                vec4f(-0.25663103, 0.695301012, -1.16697206, 0.119358723),
                grad_tol,
            ),
        );
}

// The `f32` versions: `position` and `position + period` give the same noise.
// The positions are short dyadic values, so adding the period is exact.
@expects(vec4<bool>(true))
fn test_value_noise_periodic_position_tiles() -> vec4<bool> {
    let p2 = vec2f(-3.25, 1.875);
    let p3 = vec3f(2.25, -2.375, 5.875);
    return vec4(
            approx_eq_abs_f32(
                value_noise_periodic_2d(p2, vec2i(5i, 3i), 7u),
                value_noise_periodic_2d(p2 + vec2f(10.0, -3.0), vec2i(5i, 3i), 7u),
                value_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_periodic_grad_2d(p2, vec2i(5i, 3i), 7u),
                value_noise_periodic_grad_2d(p2 + vec2f(-5.0, 6.0), vec2i(5i, 3i), 7u),
                grad_tol,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_3d(p3, vec3i(3i, 4i, 6i), 9u),
                value_noise_periodic_3d(p3 + vec3f(-3.0, 8.0, -12.0), vec3i(3i, 4i, 6i), 9u),
                value_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_periodic_grad_3d(p3, vec3i(3i, 4i, 6i), 9u),
                value_noise_periodic_grad_3d(p3 + vec3f(6.0, -4.0, 6.0), vec3i(3i, 4i, 6i), 9u),
                grad_tol,
            ),
        );
}

// 1D literals: 4.3125 with period 5 is in cell 4, whose far end wraps to 0;
// -3.25 with period 6 is cell -4, which is cell 2. Within the first period,
// 5.3125 with period 8 gives the plain noise's literal from
// `value.test.wesl.j2`.
@expects(vec3<bool>(true))
fn test_value_noise_periodic_1d() -> vec3<bool> {
    let wrap = value_noise_periodic_grad_1d(4.3125, 5i, 7u);
    let negative = value_noise_periodic_grad_1d(-3.25, 6i, 1234u);
    return vec3(
            approx_eq_abs_f32(value_noise_periodic_1d(4.3125, 5i, 7u), -0.0970891992, value_tol_1d)
            && approx_eq_abs_vec2f(wrap, vec2f(-0.0970891992, 0.205045125), grad_tol),
            approx_eq_abs_f32(value_noise_periodic_1d(-3.25, 6i, 1234u), -0.213544125, value_tol_1d)
            && approx_eq_abs_vec2f(negative, vec2f(-0.213544125, -1.24144946), grad_tol),
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(5.3125, 8i, 7u),
                vec2f(0.217740644, -0.368327698),
                grad_tol,
            ),
        );
}

// Use the same host reference and the `1e-4` tolerance from `value.test.wesl.j2`.
// Check a cell that wraps at its far end, a negative cell and the largest
// period. The last cell lies entirely inside the first period, so its
// second derivative matches the nonperiodic reference value.
@expects(vec4<bool>(true))
fn test_value_noise_periodic_second_derivative() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(
                value_noise_periodic_second_derivative(4.3125, 5i, 7u),
                0.71579389,
                0.0001,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_second_derivative(-3.25, 6i, 1234u),
                6.6210638,
                0.0001,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_second_derivative(-0.25, 2147483647i, 3u),
                -4.92375456,
                0.0001,
            ),
            approx_eq_abs_f32(
                value_noise_periodic_second_derivative(5.3125, 8i, 7u),
                -1.28579851,
                0.0001,
            ),
        );
}

// The second derivative approaches zero just before the seam and is zero
// at the seam. A period of `1` makes the noise constant, so its second
// derivative is zero even at `5.3125`, where the nonperiodic result is `-1.29`.
@expects(vec3<bool>(true))
fn test_value_noise_periodic_second_derivative_zeros() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(value_noise_periodic_second_derivative(5.0, 5i, 11u), 0.0, 0.0001),
            approx_eq_abs_f32(
                value_noise_periodic_second_derivative(4.99999952, 5i, 11u),
                0.0,
                0.0001,
            ),
            value_noise_periodic_second_derivative(5.3125, 1i, 7u) == 0.0,
        );
}

// 1D lattice points give the lattice value of the wrapped cell exactly, with a
// zero derivative: with period 5, positions 3 and 8 both give the value of
// cell 3, and -2^31 + 128, which is 0 modulo 5, gives that of cell 0 at
// position 5. With period 1 the noise is the value of cell 0 everywhere: the
// value at 0 for seed 5 is the plain noise's literal from `value.test.wesl.j2`.
@expects(
    array<f32, 6>(
        0.563073992729187,
        0.563073992729187,
        0.0,
        0.0,
        -0.6433823108673096,
        -0.6433823108673096,
    ),
)
fn test_value_noise_periodic_lattice_points_1d() -> array<f32, 6> {
    let below_min = value_noise_periodic_grad_1d(-2147483520.0, 5i, 7u);
    let at_period = value_noise_periodic_grad_1d(5.0, 5i, 7u);
    let constant = value_noise_periodic_grad_1d(1234.6875, 1i, 5u);
    return array<f32, 6>(
            value_noise_periodic_1d(3.0, 5i, 7u),
            value_noise_periodic_1d(8.0, 5i, 7u),
            below_min.x - at_period.x,
            abs(below_min.y) + abs(at_period.y) + abs(constant.y),
            value_noise_periodic_1d(-2.6875, 1i, 5u),
            constant.x,
        );
}

// 1D continuity across the seam: `5 - 2^-21` with period 5 lies at the far end
// of cell 4, which wraps to cell 0, and `-2^-22` lies at the far end of cell -1,
// which is also cell 4. Both must match the value at 0, within the edge
// tolerances of `value.test.wesl.j2`. Without the wrap the far end reads the
// value of cell 5.
@expects(vec2<bool>(true))
fn test_value_noise_periodic_continuous_across_seam_1d() -> vec2<bool> {
    let at_zero = value_noise_periodic_grad_1d(0.0, 5i, 11u);
    return vec2(
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(4.99999952, 5i, 11u),
                at_zero,
                0.00001,
            ),
            approx_eq_abs_vec2f(
                value_noise_periodic_grad_1d(-0.00000023841858, 5i, 11u),
                at_zero,
                0.00001,
            ),
        );
}
