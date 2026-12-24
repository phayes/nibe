// Generated from src/shaders/noise/value.test.wesl.j2. Do not edit.
// Expected values come from a host Python reference evaluated in f64:
// - `pcg3d` and `pcg4d` transcribed from Jarzynski and Olano (2020), as in
//   `hash/hash_cell.test.wesl.j2`;
// - lattice values: the top 24 bits of the first hash word, read as a signed
//   integer, times 2^-23;
// - the noise and its gradient summed corner by corner, with weights from the
//   quintic fade and its derivative.
// Lattice values are multiples of 2^-23 and are compared exactly; at a lattice
// point every other term is multiplied by a zero fade.
//
// Literal tolerances: each result is a short sum of `f32` products. Values sum
// terms below 2 in magnitude and gradients terms below 16, so a few dozen
// roundings of 2^-24 relative stay below 4e-6 and 2e-5. A wrong corner value or
// weight is off by more than 0.01.

import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::noise::split::{Split_2d, Split_3d};
import nibe_gpu::noise::value::{
    value_noise_1d,
    value_noise_2d,
    value_noise_3d,
    value_noise_grad_1d,
    value_noise_grad_2d,
    value_noise_grad_3d,
    value_noise_second_derivative,
    value_noise_split_2d,
    value_noise_split_3d,
    value_noise_split_grad_2d,
    value_noise_split_grad_3d
};

const value_tol = 0.000004;
const grad_tol = 0.00002;

fn point_a() -> Split_2d {
    return Split_2d(vec2i(3i, 5i), vec2f(0.3125, 0.6875));
}

fn point_b() -> Split_2d {
    return Split_2d(vec2i(-4i, -1i), vec2f(0.75, 0.125));
}

fn point_far() -> Split_2d {
    return Split_2d(vec2i(2000000000i, -2000000000i), vec2f(0.5, 0.25));
}

fn point_3a() -> Split_3d {
    return Split_3d(vec3i(2i, -3i, 5i), vec3f(0.25, 0.625, 0.875));
}

fn point_3far() -> Split_3d {
    return Split_3d(vec3i(-7i, 0i, 2000000000i), vec3f(0.5, 0.125, 0.375));
}

// At lattice points the noise is the lattice value and the gradient is zero.

@expects(vec3f(0.60381782054901123046875, -0.34662544727325439453125, 0.0))
fn test_value_noise_split_lattice_points_vec2f() -> vec3f {
    let far = value_noise_split_grad_2d(Split_2d(vec2i(-2000000000i, 7i), vec2f(0.0)), 1u);
    return vec3f(
            value_noise_split_2d(Split_2d(vec2i(3i, 5i), vec2f(0.0)), 7u),
            far.x,
            length(far.yz),
        );
}

@expects(vec3f(-0.97250449657440185546875, -0.34295427799224853515625, 0.0))
fn test_value_noise_split_lattice_points_vec3f() -> vec3f {
    let far = value_noise_split_grad_3d(Split_3d(vec3i(-7i, 0i, 2000000000i), vec3f(0.0)), 42u);
    return vec3f(
            value_noise_split_3d(Split_3d(vec3i(2i, -3i, 5i), vec3f(0.0)), 9u),
            far.x,
            length(far.yzw),
        );
}

// Values and gradients inside cells.

@expects(vec3<bool>(true))
fn test_value_noise_split_value_vec2f() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(value_noise_split_2d(point_a(), 7u), -0.322130298, value_tol),
            approx_eq_abs_f32(value_noise_split_2d(point_b(), 1234u), -0.172481413, value_tol),
            approx_eq_abs_f32(
                value_noise_split_2d(point_far(), 0xdeadbeefu),
                -0.768439261,
                value_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_value_noise_split_grad_2d() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(
                value_noise_split_grad_2d(point_a(), 7u),
                vec3f(-0.322130298, -0.882483903, -1.28383773),
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_split_grad_2d(point_b(), 1234u),
                vec3f(-0.172481413, 0.543926892, -0.134992966),
                grad_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_split_grad_2d(point_far(), 0xdeadbeefu),
                vec3f(-0.768439261, -0.00138339732, 1.07861151),
                grad_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_value_noise_split_value_vec3f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(value_noise_split_3d(point_3a(), 9u), 0.29685864, value_tol),
            approx_eq_abs_f32(value_noise_split_3d(point_3far(), 42u), -0.343794322, value_tol),
        );
}

@expects(vec2<bool>(true))
fn test_value_noise_split_grad_3d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec4f(
                value_noise_split_grad_3d(point_3a(), 9u),
                vec4f(0.29685864, 0.250607739, 2.3134558, 0.101040263),
                grad_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_split_grad_3d(point_3far(), 42u),
                vec4f(-0.343794322, -0.0757287614, 0.0874177621, 0.737524),
                grad_tol,
            ),
        );
}

// The `f32` position versions at the same points: -3.25 and -0.875 lie in cell
// (-4, -1), and 2.25, -2.375 and 5.875 in cell (2, -3, 5), with exact fractions.

@expects(vec2<bool>(true))
fn test_value_noise_position_vec2f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(value_noise_2d(vec2f(-3.25, -0.875), 1234u), -0.172481413, value_tol),
            approx_eq_abs_vec3f(
                value_noise_grad_2d(vec2f(-3.25, -0.875), 1234u),
                vec3f(-0.172481413, 0.543926892, -0.134992966),
                grad_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_value_noise_position_vec3f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(
                value_noise_3d(vec3f(2.25, -2.375, 5.875), 9u),
                0.29685864,
                value_tol,
            ),
            approx_eq_abs_vec4f(
                value_noise_grad_3d(vec3f(2.25, -2.375, 5.875), 9u),
                vec4f(0.29685864, 0.250607739, 2.3134558, 0.101040263),
                grad_tol,
            ),
        );
}

// Analytic gradients against central differences of the shader's own values,
// stepping the fraction by `h = 2^-7` within one cell so each step is exact.
// The truncation error is at most `|f'''| h^2 / 6`, and sampling the reference
// found `|f'''|` below 96, so below 9.8e-4. Rounding adds at most
// `2 * value_tol / (2h)`, 5.1e-4. Tolerance 3e-3.

const fd_h = 0.0078125;
const fd_tol = 0.003;

fn central_grad_vec2f(p: Split_2d, seed: u32) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = fd_h;
        g[k] = value_noise_split_2d(Split_2d(p.cell, p.fraction + e), seed)
            - value_noise_split_2d(Split_2d(p.cell, p.fraction + -e), seed);
    }
    return g / (2.0 * fd_h);
}

fn central_grad_vec3f(p: Split_3d, seed: u32) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = fd_h;
        g[k] = value_noise_split_3d(Split_3d(p.cell, p.fraction + e), seed)
            - value_noise_split_3d(Split_3d(p.cell, p.fraction + -e), seed);
    }
    return g / (2.0 * fd_h);
}

@expects(vec2<bool>(true))
fn test_value_noise_split_grad_matches_differences_vec2f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                value_noise_split_grad_2d(point_a(), 7u).yz,
                central_grad_vec2f(point_a(), 7u),
                fd_tol,
            ),
            approx_eq_abs_vec2f(
                value_noise_split_grad_2d(point_b(), 1234u).yz,
                central_grad_vec2f(point_b(), 1234u),
                fd_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_value_noise_split_grad_matches_differences_vec3f() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                value_noise_split_grad_3d(point_3a(), 9u).yzw,
                central_grad_vec3f(point_3a(), 9u),
                fd_tol,
            ),
            approx_eq_abs_vec3f(
                value_noise_split_grad_3d(point_3far(), 42u).yzw,
                central_grad_vec3f(point_3far(), 42u),
                fd_tol,
            ),
        );
}

// Cross-edge continuity: the same cell boundary seen from fraction 0 of cell 0
// and fraction `1 - 2^-24` of cell -1, 2^-24 apart. The value moves by at most
// `|gradient| * 2^-24`, below 1e-6, and the gradient by at most
// `|second derivative| * 2^-24`, below 3e-6. With the rounding of both sides,
// the tolerances are 1e-5 and 5e-5. Swapping two corners changes the result on
// one side by more than 0.01.

const just_below_one = 0.99999994;
const edge_value_tol = 0.00001;
const edge_grad_tol = 0.00005;

fn edges_match_vec2f(inside: Split_2d, outside: Split_2d, seed: u32) -> bool {
    let a = value_noise_split_grad_2d(inside, seed);
    let b = value_noise_split_grad_2d(outside, seed);
    return approx_eq_abs_f32(a.x, b.x, edge_value_tol)
        && approx_eq_abs_vec2f(a.yz, b.yz, edge_grad_tol);
}

fn edges_match_vec3f(inside: Split_3d, outside: Split_3d, seed: u32) -> bool {
    let a = value_noise_split_grad_3d(inside, seed);
    let b = value_noise_split_grad_3d(outside, seed);
    return approx_eq_abs_f32(a.x, b.x, edge_value_tol)
        && approx_eq_abs_vec3f(a.yzw, b.yzw, edge_grad_tol);
}

@expects(vec2<bool>(true))
fn test_value_noise_split_continuous_across_edges_vec2f() -> vec2<bool> {
    return vec2(
            edges_match_vec2f(
                Split_2d(vec2i(0i, 3i), vec2f(0.0, 0.375)),
                Split_2d(vec2i(-1i, 3i), vec2f(just_below_one, 0.375)),
                7u,
            ),
            edges_match_vec2f(
                Split_2d(vec2i(2i, 0i), vec2f(0.625, 0.0)),
                Split_2d(vec2i(2i, -1i), vec2f(0.625, just_below_one)),
                7u,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_value_noise_split_continuous_across_faces_vec3f() -> vec3<bool> {
    return vec3(
            edges_match_vec3f(
                Split_3d(vec3i(0i, -2i, 5i), vec3f(0.0, 0.25, 0.5)),
                Split_3d(vec3i(-1i, -2i, 5i), vec3f(just_below_one, 0.25, 0.5)),
                9u,
            ),
            edges_match_vec3f(
                Split_3d(vec3i(4i, 0i, 1i), vec3f(0.125, 0.0, 0.75)),
                Split_3d(vec3i(4i, -1i, 1i), vec3f(0.125, just_below_one, 0.75)),
                9u,
            ),
            edges_match_vec3f(
                Split_3d(vec3i(3i, 1i, 0i), vec3f(0.375, 0.625, 0.0)),
                Split_3d(vec3i(3i, 1i, -1i), vec3f(0.375, 0.625, just_below_one)),
                9u,
            ),
        );
}

// 1D value noise. Expected values come from the same host Python reference,
// with lattice values from the top 24 bits of `pcg2d((cell, seed)).x`. That
// `pcg2d` transcription reproduces the literal vectors in
// `hash/vector.test.wesl.j2`.
//
// Literal tolerances: the value is `a + (b - a) u`, with `|b - a| < 2` exact and
// `u` the fade, a few roundings of 2^-24 each, so below 2e-6. The derivative is
// `(b - a)` times the fade derivative, whose error is a few roundings of its
// largest term, 30, so below 2e-5. A wrong lattice value, cell or weight is off
// by more than 0.01.

const value_tol_1d = 0.000002;
const grad_tol_1d = 0.00002;

// At lattice points the noise is the lattice value, exactly, and the
// derivative is zero. Just below a lattice point, the fraction rounds to 1 and
// the result is the next lattice value: -1e-10 lies in cell -1, and gives the
// value at 0.

@expects(array<f32, 6>(0.563073992729187, 0.0, 0.5486118793487549, 0.0, -0.6433823108673096, 0.0))
fn test_value_noise_lattice_points_1d() -> array<f32, 6> {
    let far = value_noise_grad_1d(-2000000000.0, 1u);
    let below_zero = value_noise_grad_1d(-1e-10, 5u);
    return array<f32, 6>(
            value_noise_1d(3.0, 7u),
            abs(value_noise_grad_1d(3.0, 7u).y),
            far.x,
            abs(far.y),
            below_zero.x,
            abs(below_zero.y),
        );
}

// Values and derivatives inside cells, at exact positions: 5.3125 is cell 5,
// -3.25 is cell -4 with fraction 0.75, and -2.3125 is cell -3 with fraction
// 0.6875.

@expects(vec3<bool>(true))
fn test_value_noise_value_1d() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(value_noise_1d(5.3125, 7u), 0.217740644, value_tol_1d),
            approx_eq_abs_f32(value_noise_1d(-3.25, 1234u), 0.91962455, value_tol_1d),
            approx_eq_abs_f32(value_noise_1d(-2.3125, 42u), -0.0298602371, value_tol_1d),
        );
}

@expects(vec3<bool>(true))
fn test_value_noise_grad_1d() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec2f(
                value_noise_grad_1d(5.3125, 7u),
                vec2f(0.217740644, -0.368327698),
                grad_tol_1d,
            ),
            approx_eq_abs_vec2f(
                value_noise_grad_1d(-3.25, 1234u),
                vec2f(0.91962455, 0.210640831),
                grad_tol_1d,
            ),
            approx_eq_abs_vec2f(
                value_noise_grad_1d(-2.3125, 42u),
                vec2f(-0.0298602371, 0.893507045),
                grad_tol_1d,
            ),
        );
}

// The derivative against central differences of the shader's own values, with
// `h = 2^-7` so each step is exact and stays in one cell. The third derivative
// is `(b - a)` times that of the fade, at most 60, so below 120, and the
// truncation error `|f'''| h^2 / 6` is below 1.3e-3. Rounding adds at most
// `2 * value_tol_1d / (2h)`, 2.6e-4. Tolerance 2e-3.

const fd_tol_1d = 0.002;

fn central_derivative_f32(position: f32, seed: u32) -> f32 {
    return (value_noise_1d(position + fd_h, seed) - value_noise_1d(position - fd_h, seed))
        / (2.0 * fd_h);
}

@expects(vec2<bool>(true))
fn test_value_noise_grad_matches_differences_1d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(
                value_noise_grad_1d(-2.3125, 42u).y,
                central_derivative_f32(-2.3125, 42u),
                fd_tol_1d,
            ),
            approx_eq_abs_f32(
                value_noise_grad_1d(5.3125, 7u).y,
                central_derivative_f32(5.3125, 7u),
                fd_tol_1d,
            ),
        );
}

// Cross-edge continuity: the far end of a cell against the lattice value that
// starts the next, `1 - 2^-24` against 1 and `-3 - 2^-22` against -3. The value
// moves by at most `|derivative|` times the step and the derivative by at most
// `|second derivative|` times the step, both below 1e-5. Using the wrong
// neighbour gives -0.69 or -0.59; the expected values are 0.77 and -0.08.

@expects(vec2<bool>(true))
fn test_value_noise_continuous_across_edges_1d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                value_noise_grad_1d(just_below_one, 11u),
                vec2f(0.7734867334365845, 0.0),
                edge_value_tol,
            ),
            approx_eq_abs_vec2f(
                value_noise_grad_1d(-3.000000238418579, 11u),
                vec2f(-0.08401799201965332, 0.0),
                edge_value_tol,
            ),
        );
}

// Use the same points as the first derivative test. For endpoint values
// `a` and `b` and fraction `t` across the cell, the host reference gives
// `(b - a) * 60 * t * (t - 1) * (2t - 1)`. Central differences of the
// reference's first derivative agree to 9 digits.
//
// Each term of the expanded polynomial has magnitude below 180 before
// multiplication by `|b - a| < 2`. A few rounding steps with relative error
// `2^-24` each keep the absolute error below `1e-4`.

const second_tol_1d = 0.0001;

@expects(vec3<bool>(true))
fn test_value_noise_second_derivative() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(
                value_noise_second_derivative(5.3125, 7u),
                -1.28579851,
                second_tol_1d,
            ),
            approx_eq_abs_f32(
                value_noise_second_derivative(-3.25, 1234u),
                -1.12341776,
                second_tol_1d,
            ),
            approx_eq_abs_f32(
                value_noise_second_derivative(-2.3125, 42u),
                -3.11915186,
                second_tol_1d,
            ),
        );
}

// The second derivative approaches zero from both sides of each lattice
// point and is zero there. Its magnitude is at most `60 * |b - a|` times
// the distance to the nearest lattice point. That puts it below `8e-6` at
// `1 - 2^-24` and below `3e-5` at `-3 - 2^-22`. A cubic fade would approach
// `6 * |b - a|` in magnitude, about `8.8` and `3.1` here.
@expects(vec4<bool>(true))
fn test_value_noise_second_derivative_continuous_at_lattice_points() -> vec4<bool> {
    return vec4(
            approx_eq_abs_f32(value_noise_second_derivative(3.0, 7u), 0.0, second_tol_1d),
            approx_eq_abs_f32(value_noise_second_derivative(-2000000000.0, 1u), 0.0, second_tol_1d),
            approx_eq_abs_f32(
                value_noise_second_derivative(just_below_one, 11u),
                0.0,
                second_tol_1d,
            ),
            approx_eq_abs_f32(
                value_noise_second_derivative(-3.000000238418579, 11u),
                0.0,
                second_tol_1d,
            ),
        );
}

// A sweep of 4096 samples: 16 seeds, 256 cells spread from -4000 to 5435, and
// fractions `(i % 16) / 16 + 1/32`, all exact. With `a` and `b` the lattice
// values at both ends of the cell, read back exactly at whole positions, each
// sample must:
// - lie in [-1, 1), as the contract promises;
// - lie between `a` and `b`, up to `value_tol_1d`, since the fade stays in
//   [0, 1]: a fade that overshoots breaks this;
// - have `|d/dx| <= 1.875 |b - a|`, up to `grad_tol_1d`, since the fade
//   derivative peaks at 1.875: a fade derivative scaled up breaks this.
// The largest `|value|` must also exceed 0.9: of 4096 uniform lattice values,
// at least one is that large unless the lattice scale is wrong.

@expects(vec4<bool>(true))
fn test_value_noise_sweep_range_and_bounds_1d() -> vec4<bool> {
    var in_range = true;
    var between = true;
    var derivative_bounded = true;
    var largest = 0.0;
    for(var seed = 0u; seed < 16u; seed++) {
        for(var i = 0u; i < 256u; i++) {
            // One sample, and the lattice values that bound its cell.
            let cell = f32(i32(i) * 37i - 4000i);
            let sample = value_noise_grad_1d(cell + f32(i % 16u) / 16.0 + 0.03125, seed);
            let a = value_noise_1d(cell, seed);
            let b = value_noise_1d(cell + 1.0, seed);

            // The checks above, accumulated over the sweep.
            in_range = in_range && sample.x >= -1.0 && sample.x < 1.0;
            between = between && sample.x >= min(a, b) - value_tol_1d
                && sample.x <= max(a, b) + value_tol_1d;
            derivative_bounded = derivative_bounded
                && abs(sample.y) <= 1.875 * abs(b - a) + grad_tol_1d;
            largest = max(largest, abs(sample.x));
        }
    }
    return vec4(in_range, between, derivative_bounded, largest > 0.9);
}
