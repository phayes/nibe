// Generated from src/shaders/noise/periodic.test.wesl.j2. Do not edit.
// Periodic gradient noise. Expected values come from the Python reference
// described in `gradient.test.wesl.j2`, with each corner's cell taken modulo
// the period (Euclidean, so always from 0 to `period - 1`) before hashing. The
// tolerances are those of `gradient.test.wesl.j2`: 4e-6 for values and 2e-5
// for gradients.

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::gradient::{
    gradient_noise_periodic_2d,
    gradient_noise_periodic_3d,
    gradient_noise_periodic_grad_2d,
    gradient_noise_periodic_grad_3d,
    gradient_noise_periodic_split_2d,
    gradient_noise_periodic_split_3d,
    gradient_noise_periodic_split_grad_2d,
    gradient_noise_periodic_split_grad_3d
};
import nibe_gpu::noise::split::{Split_2d, Split_3d};

const value_tol = 0.000004;
const grad_tol = 0.00002;

// Literal values: a negative cell, a cell whose far corners wrap to 0 in both
// axes, and in 3D a cell far from the origin with a period of 1 on one axis.

@expects(vec2<bool>(true))
fn test_gradient_noise_periodic_split_grad_2d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                gradient_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125)),
                    vec2i(5i, 3i),
                    1234u,
                ),
                vec3f(0.0579649835, 0.502473097, 0.519073572),
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                gradient_noise_periodic_split_grad_2d(
                    Split_2d(vec2i(4i, 2i), vec2f(0.3125, 0.6875)),
                    vec2i(5i, 3i),
                    7u,
                ),
                vec3f(0.134880861, -1.25425278, 0.0755364714),
                grad_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_gradient_noise_periodic_split_grad_3d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                gradient_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875)),
                    vec3i(3i, 4i, 6i),
                    9u,
                ),
                vec4f(-0.217610944, 0.26281794, -0.0925497911, 0.198853396),
                grad_tol,
            ),
            approx_eq_abs_vec4f(
                gradient_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(-7i, 0i, 2000000000i), vec3f(0.5, 0.125, 0.375)),
                    vec3i(7i, 1i, 9i),
                    42u,
                ),
                vec4f(-0.309879617, -0.222415259, 0.328574197, -0.102483413),
                grad_tol,
            ),
        );
}

// Inside the first period the noise is plain gradient noise: cell (3, 5) with
// period (16, 9) gives the plain noise's literal from `gradient.test.wesl.j2`.
@expects(true)
fn test_gradient_noise_periodic_split_inside_first_period_vec2f() -> bool {
    return approx_eq_abs_f32(
            gradient_noise_periodic_split_2d(
                Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875)),
                vec2i(16i, 9i),
                7u,
            ),
            0.383971576,
            value_tol,
        );
}

// Tiling: moving by whole periods, to negative cells and to the `i32` extremes,
// gives the same value and gradient. Each pair evaluates the same arithmetic on
// the same fraction, so the results agree to rounding.

@expects(vec3<bool>(true))
fn test_gradient_noise_periodic_split_tiles_vec2f() -> vec3<bool> {
    let period = vec2i(5i, 3i);
    let f = vec2f(0.3125, 0.6875);
    let here = gradient_noise_periodic_split_grad_2d(Split_2d(vec2i(4i, 2i), f), period, 7u);
    return vec3(
            approx_eq_abs_vec3f(
                gradient_noise_periodic_split_grad_2d(Split_2d(vec2i(-1i, -1i), f), period, 7u),
                here,
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                gradient_noise_periodic_split_grad_2d(Split_2d(vec2i(-996i, 302i), f), period, 7u),
                here,
                grad_tol,
            ),
            // -2^31 is 2 modulo 5 and 1 modulo 3, so (-2^31 + 2, -2^31 + 1) is cell (4, 2).
            approx_eq_abs_vec3f(
                gradient_noise_periodic_split_grad_2d(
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
fn test_gradient_noise_periodic_split_tiles_vec3f() -> vec2<bool> {
    let period = vec3i(3i, 4i, 6i);
    let f = vec3f(0.25, 0.625, 0.875);
    let here = gradient_noise_periodic_split_grad_3d(Split_3d(vec3i(2i, 1i, 5i), f), period, 9u);
    return vec2(
            approx_eq_abs_vec4f(
                gradient_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(-1i, -3i, -7i), f),
                    period,
                    9u,
                ),
                here,
                grad_tol,
            ),
            // 2^31 - 1 is 1 modulo 3 and modulo 6, and 2^31 - 2 is 2 modulo 4. At the
            // `i32` maximum the far corner wraps without forming `cell + 1`.
            approx_eq_abs_vec4f(
                gradient_noise_periodic_split_grad_3d(
                    Split_3d(vec3i(2147483647i, 2147483646i, 2147483647i), f),
                    period,
                    9u,
                ),
                gradient_noise_periodic_split_grad_3d(Split_3d(vec3i(1i, 2i, 1i), f), period, 9u),
                grad_tol,
            ),
        );
}

// The private helper that wraps cells must give the exact remainder. Each case
// lists a cell, a period and the remainder, worked out in Python's exact
// integers. The cases cover the `i32` extremes, a period of 1, cells next to a
// whole number of periods, and cells beyond 2^24, which `f32` rounds.

// Wraps `cell` into `[0, period)` in each component. Accepts every `i32` cell
// and every `period` of at least 1. Unlike `rem_euclid`, it avoids whole-number
// division, which is slow on many GPUs.
fn wrap_cell_vec2i(cell: vec2i, period: vec2i) -> vec2i {
    // Shrink the reciprocal by more than the worst rounding error of the
    // products below. The quotients then never overshoot, so `rest` never
    // overflows.
    let per_period = 0.99999905 / vec2f(period);

    // The first round leaves at most one period plus a few thousand. The second
    // leaves less than two periods, on the same side of zero as `cell`.
    var rest = cell;
    rest -= vec2i(vec2f(rest) * per_period) * period;
    rest -= vec2i(vec2f(rest) * per_period) * period;
    rest += select(vec2i(0), period, rest < vec2i(0));

    // The answer is `rest` or one period to either side. As unsigned numbers,
    // the one inside `[0, period)` is the smallest, even if the others wrap.
    let below = bitcast<vec2u>(rest - period);
    let above = bitcast<vec2u>(rest + period);
    return bitcast<vec2i>(min(bitcast<vec2u>(rest), min(below, above)));
}

// Wraps `cell` into `[0, period)` in each component. Accepts every `i32` cell
// and every `period` of at least 1. Unlike `rem_euclid`, it avoids whole-number
// division, which is slow on many GPUs.
fn wrap_cell_vec3i(cell: vec3i, period: vec3i) -> vec3i {
    // Shrink the reciprocal by more than the worst rounding error of the
    // products below. The quotients then never overshoot, so `rest` never
    // overflows.
    let per_period = 0.99999905 / vec3f(period);

    // The first round leaves at most one period plus a few thousand. The second
    // leaves less than two periods, on the same side of zero as `cell`.
    var rest = cell;
    rest -= vec3i(vec3f(rest) * per_period) * period;
    rest -= vec3i(vec3f(rest) * per_period) * period;
    rest += select(vec3i(0), period, rest < vec3i(0));

    // The answer is `rest` or one period to either side. As unsigned numbers,
    // the one inside `[0, period)` is the smallest, even if the others wrap.
    let below = bitcast<vec3u>(rest - period);
    let above = bitcast<vec3u>(rest + period);
    return bitcast<vec3i>(min(bitcast<vec3u>(rest), min(below, above)));
}

const wrapped_cells =
    array<array<vec3i, 3>, 10>(
        array(vec3i(-2147483647i - 1i), vec3i(3i, 7i, 2147483646i), vec3i(1i, 5i, 2147483644i)),
        array(vec3i(2147483647i), vec3i(5i, 1000003i, 2147483647i), vec3i(2i, 477206i, 0i)),
        array(
            vec3i(-2147483647i, 2147483646i, -2147483641i),
            vec3i(2147483647i, 2147483000i, 64i),
            vec3i(0i, 646i, 7i),
        ),
        array(
            vec3i(2000000003i, -1999999997i, 1999999999i),
            vec3i(7i, 9i, 1000i),
            vec3i(1i, 1i, 999i),
        ),
        array(
            vec3i(-2147483646i, -2147480000i, 2147483645i),
            vec3i(2147483647i, 2147483645i, 2147483647i),
            vec3i(1i, 3645i, 2147483645i),
        ),
        array(vec3i(16777217i, -16777217i, 33554435i), vec3i(3i, 5i, 11i), vec3i(2i, 3i, 2i)),
        array(vec3i(-1i, -2i, -7i), vec3i(4096i, 2147483647i, 8i), vec3i(4095i, 2147483645i, 1i)),
        array(
            vec3i(1073741824i, -1073741825i, 1073741823i),
            vec3i(1073741823i, 536870912i, 46341i),
            vec3i(1i, 536870911i, 20853i),
        ),
        array(vec3i(-2147483647i - 1i, 2147483647i, -1i), vec3i(1i), vec3i(0i)),
        array(vec3i(0i, 6i, -6i), vec3i(2147483647i, 3i, 2i), vec3i(0i)),
    );

// Returns one bit for each case with a wrong 2D remainder in `x` and a wrong 3D
// remainder in `y`.
@expects(vec2u(0u))
fn test_wrap_cell_is_exact() -> vec2u {
    let cases = wrapped_cells;
    var wrong = vec2u(0u);
    for(var i = 0u; i < 10u; i++) {
        let is_right = vec2(
                all(wrap_cell_vec2i(cases[i][0].xy, cases[i][1].xy) == cases[i][2].xy),
                all(wrap_cell_vec3i(cases[i][0], cases[i][1]) == cases[i][2]),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), is_right);
    }
    return wrong;
}

// Continuity across the seam: fraction 0 of cell `period` (cell 0 after
// wrapping) against fraction `1 - 2^-24` of cell `period - 1`, whose far corner
// wraps to 0. As in the gradient noise tests, the tolerances are 1e-5 and 5e-5.
@expects(vec2<bool>(true))
fn test_gradient_noise_periodic_split_continuous_across_seam() -> vec2<bool> {
    let a = gradient_noise_periodic_split_grad_2d(
            Split_2d(vec2i(5i, 1i), vec2f(0.0, 0.375)),
            vec2i(5i, 3i),
            7u,
        );
    let b = gradient_noise_periodic_split_grad_2d(
            Split_2d(vec2i(4i, 1i), vec2f(0.99999994, 0.375)),
            vec2i(5i, 3i),
            7u,
        );
    let c = gradient_noise_periodic_split_grad_3d(
            Split_3d(vec3i(0i, 2i, 6i), vec3f(0.25, 0.625, 0.0)),
            vec3i(3i, 4i, 6i),
            9u,
        );
    let d = gradient_noise_periodic_split_grad_3d(
            Split_3d(vec3i(0i, 2i, 5i), vec3f(0.25, 0.625, 0.99999994)),
            vec3i(3i, 4i, 6i),
            9u,
        );
    return vec2(approx_eq_abs_vec3f(a, b, 0.00005), approx_eq_abs_vec4f(c, d, 0.00005));
}

// The `f32` versions: `position` and `position + period` give the same noise.
// The positions are short dyadic values, so adding the period is exact.
@expects(vec4<bool>(true))
fn test_gradient_noise_periodic_position_tiles() -> vec4<bool> {
    let p2 = vec2f(-3.25, 1.875);
    let p3 = vec3f(2.25, -2.375, 5.875);
    return vec4(
            approx_eq_abs_f32(
                gradient_noise_periodic_2d(p2, vec2i(5i, 3i), 7u),
                gradient_noise_periodic_2d(p2 + vec2f(10.0, -3.0), vec2i(5i, 3i), 7u),
                value_tol,
            ),
            approx_eq_abs_vec3f(
                gradient_noise_periodic_grad_2d(p2, vec2i(5i, 3i), 7u),
                gradient_noise_periodic_grad_2d(p2 + vec2f(-5.0, 6.0), vec2i(5i, 3i), 7u),
                grad_tol,
            ),
            approx_eq_abs_f32(
                gradient_noise_periodic_3d(p3, vec3i(3i, 4i, 6i), 9u),
                gradient_noise_periodic_3d(p3 + vec3f(-3.0, 8.0, -12.0), vec3i(3i, 4i, 6i), 9u),
                value_tol,
            ),
            approx_eq_abs_vec4f(
                gradient_noise_periodic_grad_3d(p3, vec3i(3i, 4i, 6i), 9u),
                gradient_noise_periodic_grad_3d(p3 + vec3f(6.0, -4.0, 6.0), vec3i(3i, 4i, 6i), 9u),
                grad_tol,
            ),
        );
}
