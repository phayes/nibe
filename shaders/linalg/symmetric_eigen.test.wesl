// Generated from src/shaders/linalg/symmetric_eigen.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::matrix::symmetric_eigen_2x2;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

@expects(true)
fn test_isotropic_basis() -> bool {
    let e = symmetric_eigen_2x2(vec3f(-3, 0, -3));
    return all(e.values == vec2f(-3)) && all(e.vectors[0] == vec2f(1, 0))
        && all(e.vectors[1] == vec2f(0, 1));
}

@expects(true)
fn test_sorted_diagonal_basis() -> bool {
    let e = symmetric_eigen_2x2(vec3f(5, 0, -2));
    return all(e.values == vec2f(-2, 5)) && all(e.vectors[0] == vec2f(0, 1))
        && all(e.vectors[1] == vec2f(-1, 0));
}

// Outer products of (-4,3) and (3,4) with themselves. Each has
// eigenvalues 0 and 25, with the given vector along the larger axis.
@expects(true)
fn test_rotated_axes() -> bool {
    let a = symmetric_eigen_2x2(vec3f(16, -12, 9));
    let b = symmetric_eigen_2x2(vec3f(9, 12, 16));
    return approx_eq_abs_vec2f(a.values, vec2f(0, 25), 0.000005)
        && approx_eq_abs_vec2f(a.vectors[0], vec2f(0.6, 0.8), 0.000001)
        && approx_eq_abs_vec2f(a.vectors[1], vec2f(-0.8, 0.6), 0.000001)
        && approx_eq_abs_vec2f(b.values, vec2f(0, 25), 0.000005)
        && approx_eq_abs_vec2f(b.vectors[0], vec2f(0.8, -0.6), 0.000001)
        && approx_eq_abs_vec2f(b.vectors[1], vec2f(0.6, 0.8), 0.000001);
}

// Both roots round to 2^26. The off-diagonal still fixes the axes.
@expects(true)
fn test_common_offset() -> bool {
    let e = symmetric_eigen_2x2(vec3f(67108864, 1, 67108864));
    return approx_eq_abs_vec2f(e.vectors[0], vec2f(0.70710678, -0.70710678), 0.000001)
        && approx_eq_abs_vec2f(e.vectors[1], vec2f(0.70710678), 0.000001);
}
