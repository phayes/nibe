// Generated from src/shaders/linalg/solve_positive_definite.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::solve::{positive_definite_solve_2x2, positive_definite_solve_4x4};
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec2f, approx_eq_abs_vec4f};

// Each exact case builds the matrix as L D Lᵀ from small integers, with powers
// of two in D, so every step is exact in `f32`.

// L has rows (1, 0), (2, 1), and D = (2, 1).
@expects(vec2f(1.0, -2.0))
fn test_positive_definite_solve_2x2_exact() -> vec2f {
    return positive_definite_solve_2x2(vec3f(2.0, 4.0, 9.0), vec2f(-6.0, -14.0));
}

// L has rows (1, 0, 0, 0), (2, 1, 0, 0), (-1, 3, 1, 0), (1, -2, 1, 1), and
// D = (2, 1, 4, 8). Unrelated entries above the diagonal catch reads of the
// wrong triangle.
@expects(vec4f(1.0, -2.0, 3.0, 2.0))
fn test_positive_definite_solve_4x4_exact() -> vec4f {
    let m = mat4x4f(
            vec4f(2.0, 4.0, -2.0, 2.0),
            vec4f(70.0, 9.0, -1.0, 2.0),
            vec4f(80.0, 90.0, 15.0, -4.0),
            vec4f(50.0, 60.0, 40.0, 18.0),
        );
    return positive_definite_solve_4x4(m, vec4f(-8.0, -13.0, 37.0, 22.0));
}

// Adding the same large number to every entry of the identity gives a ratio of
// 2^20 + 1, near the largest supported. The right side is perpendicular to the
// stretched direction, so the solution equals it. Tolerances are 1e-7
// times the ratio times the length of x, a third of the documented bound.

@expects(true)
fn test_positive_definite_solve_2x2_largest_ratio() -> bool {
    let x = positive_definite_solve_2x2(vec3f(524289.0, 524288.0, 524289.0), vec2f(1.0, -1.0));
    return approx_eq_abs_vec2f(x, vec2f(1.0, -1.0), 0.15);
}

@expects(true)
fn test_positive_definite_solve_4x4_largest_ratio() -> bool {
    let m = mat4x4f(
            vec4f(262145.0, 262144.0, 262144.0, 262144.0),
            vec4f(262144.0, 262145.0, 262144.0, 262144.0),
            vec4f(262144.0, 262144.0, 262145.0, 262144.0),
            vec4f(262144.0, 262144.0, 262144.0, 262145.0),
        );
    let x = positive_definite_solve_4x4(m, vec4f(1.0, -1.0, 1.0, -1.0));
    return approx_eq_abs_vec4f(x, vec4f(1.0, -1.0, 1.0, -1.0), 0.2);
}

// Scaling the matrix by 2^-24 and the right side by 2^24 multiplies the
// solution by 2^48.

@expects(vec2f(281474976710656.0, -562949953421312.0))
fn test_positive_definite_solve_2x2_magnitudes() -> vec2f {
    let small = 5.9604644775390625e-8;
    let large = 16777216.0;
    return positive_definite_solve_2x2(vec3f(2.0, 4.0, 9.0) * small, vec2f(-6.0, -14.0) * large);
}

@expects(vec4f(281474976710656.0, -562949953421312.0, 844424930131968.0, 562949953421312.0))
fn test_positive_definite_solve_4x4_magnitudes() -> vec4f {
    let small = 5.9604644775390625e-8;
    let large = 16777216.0;
    let m = mat4x4f(
            vec4f(2.0, 4.0, -2.0, 2.0),
            vec4f(4.0, 9.0, -1.0, 2.0),
            vec4f(-2.0, -1.0, 15.0, -4.0),
            vec4f(2.0, 2.0, -4.0, 18.0),
        );
    return positive_definite_solve_4x4(m * small, vec4f(-8.0, -13.0, 37.0, 22.0) * large);
}

// The all-ones matrices fall outside the positive definite contract and produce
// zero pivots. A minimum pivot of 2^-23 keeps these particular results below
// about 2^25.
@expects(vec2(true))
fn test_positive_definite_solve_zero_pivot() -> vec2<bool> {
    let two = positive_definite_solve_2x2(vec3f(1.0), vec2f(1.0, 2.0));
    let four = positive_definite_solve_4x4(
            mat4x4f(
                vec4f(1.0),
                vec4f(1.0),
                vec4f(1.0),
                vec4f(1.0),
            ),
            vec4f(1.0, 2.0, 3.0, 4.0),
        );
    return vec2(all(abs(two) < vec2f(1e9)), all(abs(four) < vec4f(1e9)));
}
