// Generated from src/shaders/linalg/symmetric_eigenvalues.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::matrix::symmetric_eigenvalues_2x2;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

@expects(vec2f(-4.0))
fn test_repeated_eigenvalue() -> vec2f {
    return symmetric_eigenvalues_2x2(vec3f(-4, 0, -4));
}

@expects(vec2f(-3.0, 9.0))
fn test_descending_diagonal() -> vec2f {
    return symmetric_eigenvalues_2x2(vec3f(9, 0, -3));
}

// The characteristic polynomial is t² - 4t - 21. Allow a few ulps
// for the square root, division and final shift.
@expects(true)
fn test_rotated_saddle() -> bool {
    return approx_eq_abs_vec2f(symmetric_eigenvalues_2x2(vec3f(-1, -4, 5)), vec2f(-3, 7), 0.000002);
}

// Outer product of (2, 1) with itself, rank one with trace 5.
@expects(true)
fn test_rank_one() -> bool {
    return approx_eq_abs_vec2f(symmetric_eigenvalues_2x2(vec3f(4, 2, 1)), vec2f(0, 5), 0.000002);
}

// The smaller root of t² - 2^30 t - 1 rounds to -2^-30. Subtracting
// the radius from half the trace loses this root entirely.
@expects(true)
fn test_small_negative_root() -> bool {
    let roots = symmetric_eigenvalues_2x2(vec3f(0, 1, 1073741824));
    return abs(roots.x * 1073741824.0 + 1.0) < 0.000001 && roots.y == 1073741824.0;
}
