// Generated from src/shaders/filtering/colour_edge_strength.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::sobel_jacobian_vec3f;
import nibe_gpu::linalg::matrix::symmetric_eigenvalues_2x2;
import nibe_gpu::math::float::comparison::approx_eq_rel_f32;

// The example from the module introduction of `filtering::edge`. Keep the two
// the same.
fn colour_edge_strength(jacobian: mat2x3f) -> f32 {
    let xx = dot(jacobian[0], jacobian[0]);
    let xy = dot(jacobian[0], jacobian[1]);
    let yy = dot(jacobian[1], jacobian[1]);
    return sqrt(max(symmetric_eigenvalues_2x2(vec3f(xx, xy, yy)).y, 0.0));
}

// A colour that changes by (2, 2, 0) per step along x and (0, 1, 2) along y.
fn colour(x: f32, y: f32) -> vec3f {
    return vec3f(2.0, 2.0, 0.0) * x + vec3f(0.0, 1.0, 2.0) * y;
}

fn colour_row(y: f32) -> array<vec3f, 3> {
    return array(colour(-1.0, y), colour(0.0, y), colour(1.0, y));
}

// Worked by hand: xx = 8, xy = 2 and yy = 5, whose eigenvalues are 4 and 9.
// The strength is the square root of the larger, 3. The smaller would give 2,
// and combining the channels by total squared change would give √13.
@expects(true)
fn test_colour_edge_strength_example() -> bool {
    let jacobian = sobel_jacobian_vec3f(
            colour_row(-1.0),
            colour_row(0.0),
            colour_row(1.0),
            vec2f(1.0),
        );
    return approx_eq_rel_f32(colour_edge_strength(jacobian), 3.0, 1e-6);
}
