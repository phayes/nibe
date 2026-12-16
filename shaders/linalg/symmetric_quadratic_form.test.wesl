// Generated from src/shaders/linalg/symmetric_quadratic_form.test.wesl.j2. Do not edit.
import nibe_gpu::linalg::matrix::symmetric_quadratic_form_2x2;

// 2x² - 6xy - 4y² at (3,-2) gives 18 + 36 - 16.
@expects(38.0)
fn test_non_unit_direction() -> f32 {
    return symmetric_quadratic_form_2x2(vec3f(2, -3, -4), vec2f(3, -2));
}

@expects(-7.0)
fn test_negative_axis() -> f32 {
    return symmetric_quadratic_form_2x2(vec3f(3, 4, -7), vec2f(0, -1));
}

@expects(0.0)
fn test_zero_vector() -> f32 {
    return symmetric_quadratic_form_2x2(vec3f(5, 7, 9), vec2f());
}
