// Generated from src/shaders/linalg/positive_definite_solve.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::matrix::positive_definite_solve_3x3;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

// L = (1, 0, 0; 2, 1, 0; -1, 3, 1) and D = (2, 1, 4) give a matrix with rows
// (2, 4, -2), (4, 9, -1) and (-2, -1, 15). Its product with (1, -2, 3) is
// (-12, -17, 45). Every step is exact in f32. The entries above the diagonal hold
// unrelated values, which must be ignored.
@expects(vec3f(1.0, -2.0, 3.0))
fn test_positive_definite_solve_3x3_exact() -> vec3f {
    let m = mat3x3f(
            vec3f(2.0, 4.0, -2.0),
            vec3f(70.0, 9.0, -1.0),
            vec3f(80.0, 90.0, 15.0),
        );
    return positive_definite_solve_3x3(m, vec3f(-12.0, -17.0, 45.0));
}

// The identity plus 9216 n nᵀ for the unit vector n = (1, 2, 2) / 3 is 9217 times
// stiffer along n than across it. The solution is b - (9216 / 9217) dot(b, n) n. For
// b = (1, 1, 0), dot(b, n) = 1. Inverting this matrix from its cofactors in f32 gives
// errors of about 10%, far above this tolerance.
@expects(true)
fn test_positive_definite_solve_3x3_stiff_direction() -> bool {
    let m = mat3x3f(
            vec3f(1025.0, 2048.0, 2048.0),
            vec3f(2048.0, 4097.0, 4096.0),
            vec3f(2048.0, 4096.0, 4097.0),
        );
    let x = positive_definite_solve_3x3(m, vec3f(1.0, 1.0, 0.0));
    return approx_eq_abs_vec3f(x, vec3f(0.6667028, 0.3334057, -0.6665943), 1e-3);
}

// The exact system above, with the matrix scaled by 2^-24 and the right side by 2^24. The
// smallest eigenvalue is then about 2^-28 and the solution grows by 2^48.
@expects(vec3f(281474976710656.0, -562949953421312.0, 844424930131968.0))
fn test_positive_definite_solve_3x3_magnitudes() -> vec3f {
    let small = 5.9604644775390625e-8;
    let large = 16777216.0;
    let m = mat3x3f(
            vec3f(2.0, 4.0, -2.0),
            vec3f(4.0, 9.0, -1.0),
            vec3f(-2.0, -1.0, 15.0),
        ) * small;
    return positive_definite_solve_3x3(m, vec3f(-12.0, -17.0, 45.0) * large);
}

// The opposite extreme: the matrix scaled by 2^24 and the right side by 2^-24. The solution
// shrinks by 2^48.
@expects(vec3f(3.552713678800501e-15, -7.105427357601002e-15, 1.0658141036401503e-14))
fn test_positive_definite_solve_3x3_small_solution() -> vec3f {
    let small = 5.9604644775390625e-8;
    let large = 16777216.0;
    let m = mat3x3f(
            vec3f(2.0, 4.0, -2.0),
            vec3f(4.0, 9.0, -1.0),
            vec3f(-2.0, -1.0, 15.0),
        ) * large;
    return positive_definite_solve_3x3(m, vec3f(-12.0, -17.0, 45.0) * small);
}

// The identity plus 2^18 in every entry has eigenvalues 1, 1 and 786433, near the largest
// supported ratio. The right side is perpendicular to (1, 1, 1), so it is also the
// solution. The documented error allows about 0.08 times its length. A pivot limit of 1e-4
// instead of 2^-23 would give errors of about 0.9.
@expects(true)
fn test_positive_definite_solve_3x3_largest_ratio() -> bool {
    let m = mat3x3f(
            vec3f(262145.0, 262144.0, 262144.0),
            vec3f(262144.0, 262145.0, 262144.0),
            vec3f(262144.0, 262144.0, 262145.0),
        );
    let x = positive_definite_solve_3x3(m, vec3f(1.0, -1.0, 0.0));
    return approx_eq_abs_vec3f(x, vec3f(1.0, -1.0, 0.0), 0.1);
}

@expects(vec3f(0.0))
fn test_positive_definite_solve_3x3_zero_right_side() -> vec3f {
    let m = mat3x3f(
            vec3f(2.0, 4.0, -2.0),
            vec3f(4.0, 9.0, -1.0),
            vec3f(-2.0, -1.0, 15.0),
        );
    return positive_definite_solve_3x3(m, vec3f(0.0));
}

// Rounding can leave a pivot at exactly zero, as in a matrix of ones and in one with rows
// (1, 1, 0), (1, 1, 1) and (0, 1, 1). Raising each pivot to at least 2^-23 keeps these two
// results below about 2^25 and 2^70.
@expects(vec2(true))
fn test_positive_definite_solve_3x3_zero_pivot() -> vec2<bool> {
    let b = vec3f(1.0, 2.0, 3.0);
    let ones = positive_definite_solve_3x3(
            mat3x3f(
                vec3f(1.0),
                vec3f(1.0),
                vec3f(1.0),
            ),
            b,
        );
    let indefinite = positive_definite_solve_3x3(
            mat3x3f(
                vec3f(1.0, 1.0, 0.0),
                vec3f(1.0, 1.0, 1.0),
                vec3f(0.0, 1.0, 1.0),
            ),
            b,
        );
    return vec2(all(abs(ones) < vec3f(1e9)), all(abs(indefinite) < vec3f(1e22)));
}
