// Generated from src/shaders/diff/central_hessian.test.wesl.j2. Do not edit.
import nibe_gpu::diff::stencil::{central_hessian_2d, central_hessian_3d};

// 2x² - 3xy - y² + 5x + 7y + 32 at x = -2, 0, 2 and y = -1, 0, 1.
@expects(vec3f(4.0, -3.0, -2.0))
fn test_unequal_steps_and_mixed_term() -> vec3f {
    return central_hessian_2d(vec3f(16, 24, 48), vec3f(30, 32, 50), vec3f(42, 38, 50), vec2f(2, 1));
}

// A tilted plane with a large constant offset.
@expects(vec3f(0.0))
fn test_slope_has_no_second_derivative() -> vec3f {
    return central_hessian_2d(
            vec3f(65535, 65538, 65541),
            vec3f(65533, 65536, 65539),
            vec3f(65531, 65534, 65537),
            vec2f(1, 4),
        );
}

// (x + y)², sampled a quarter unit apart.
@expects(vec3f(2.0))
fn test_positive_diagonal_bend() -> vec3f {
    return central_hessian_2d(
            vec3f(0.25, 0.0625, 0),
            vec3f(0.0625, 0, 0.0625),
            vec3f(0, 0.0625, 0.25),
            vec2f(0.25),
        );
}

// x² - 2y² + 3z² + 4xy - 5xz + 6yz + 7x - 8y + 9z + 100
// sampled at the origin with steps 1, 2 and 3.
@expects(true)
fn test_volume_unequal_steps() -> bool {
    let h = central_hessian_3d(
            100,
            vec3f(94, 108, 100),
            vec3f(108, 76, 154),
            vec4f(110, 108, 62, 92),
            vec4f(79, 123, 163, 147),
            vec4f(144, 40, 126, 166),
            vec3f(1, 2, 3),
        );
    return all(h[0] == vec3f(2, 4, -5)) && all(h[1] == vec3f(4, -4, 6))
        && all(h[2] == vec3f(-5, 6, 6));
}

// The odd terms of x³ + 2y³ + 3z³ cancel across the origin.
@expects(true)
fn test_volume_cubic() -> bool {
    let h = central_hessian_3d(
            0,
            vec3f(-1, -2, -3),
            vec3f(1, 2, 3),
            vec4f(-3, -1, 1, 3),
            vec4f(-4, -2, 2, 4),
            vec4f(-5, -1, 1, 5),
            vec3f(1),
        );
    return all(h[0] == vec3f()) && all(h[1] == vec3f()) && all(h[2] == vec3f());
}
