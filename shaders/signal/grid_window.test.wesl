// Generated from src/shaders/signal/grid_window.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;
import nibe_gpu::signal::window::{
    hann_radial_2d,
    hann_radial_3d,
    hann_separable_2d,
    hann_separable_3d,
    periodic_window_position_2d,
    periodic_window_position_3d,
    symmetric_window_position_2d,
    symmetric_window_position_3d
};

@expects(vec2f(0.75, 0.5))
fn test_symmetric_singleton() -> vec2f {
    return symmetric_window_position_2d(vec2u(3, 0), vec2u(5, 1));
}

@expects(vec3f(0.5, 1.0, 0.125))
fn test_symmetric_last_and_interior() -> vec3f {
    return symmetric_window_position_3d(vec3u(0, 1, 1), vec3u(1, 2, 9));
}

@expects(vec2f(0.75, 0.5))
fn test_periodic_singleton() -> vec2f {
    return periodic_window_position_2d(vec2u(3, 0), vec2u(4, 1));
}

@expects(vec3f(0.5, 0.125, 0.75))
fn test_periodic_interior() -> vec3f {
    return periodic_window_position_3d(vec3u(1, 1, 3), vec3u(2, 8, 4));
}

// Allow 2^-10 per sine-squared factor plus rounding. At a quarter
// the Hann weight is 1/2, and at 3/8 it is (2 + sqrt(2)) / 4.
@expects(true)
fn test_hann_grid() -> bool {
    return approx_eq_abs_f32(hann_separable_2d(vec2f(0.25, 0.375)), 0.4267767, 0.002)
        && approx_eq_abs_f32(hann_separable_3d(vec3f(0.25, 0.375, 0.125)), 0.0625, 0.003)
        && hann_separable_3d(vec3f(0.5, 0.5, 1.0)) == 0.0
        && approx_eq_abs_f32(hann_separable_2d(vec2f(0.875)), 0.02144661, 0.002);
}

// Radii 1/2, 3/4, zero and outside the support.
@expects(true)
fn test_hann_radius() -> bool {
    return approx_eq_abs_f32(hann_radial_2d(vec2f(-0.3, 0.4)), 0.5, 0.001)
        && approx_eq_abs_f32(hann_radial_3d(vec3f(0.25, 0.5, -0.5)), 0.14644661, 0.001)
        && approx_eq_abs_f32(hann_radial_3d(vec3f(0.0)), 1.0, 0.001)
        && hann_radial_2d(vec2f(0.75)) == 0.0 && hann_radial_3d(vec3f(0.0, 0.0, -1.0)) == 0.0;
}
