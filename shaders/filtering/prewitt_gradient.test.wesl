// Generated from src/shaders/filtering/prewitt_gradient.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::prewitt_gradient_2d;
import nibe_gpu::math::float::comparison::approx_eq_each_vec2f;

// Prewitt divides by `6 * spacing`, so even with small dyadic samples the
// division can round, and WGSL allows 2.5 ULP for `f32` division. Every
// result is checked to a relative 2^-20, about 8 ULP. Any change of weight,
// axis or sign moves a result here by far more than that.
const tolerance = 9.5367431640625e-7;

// f = 3x² - 2xy + 5y + 1, with gradient (6x - 2y, -2x + 5).
fn quadratic(p: vec2f) -> f32 {
    return 3.0 * p.x * p.x - 2.0 * p.x * p.y + 5.0 * p.y + 1.0;
}

// f = xy², with gradient (y², 2xy).
fn x_y_squared(p: vec2f) -> f32 {
    return p.x * p.y * p.y;
}

// Samples of `quadratic` at x - h, x and x + h.
fn quadratic_row(p: vec2f, h: f32) -> vec3f {
    return vec3f(quadratic(p - vec2f(h, 0.0)), quadratic(p), quadratic(p + vec2f(h, 0.0)));
}

// Samples of `x_y_squared` at x - h, x and x + h.
fn x_y_squared_row(p: vec2f, h: f32) -> vec3f {
    return vec3f(x_y_squared(p - vec2f(h, 0.0)), x_y_squared(p), x_y_squared(p + vec2f(h, 0.0)));
}

// Distinct samples, worked by hand. Along x the row differences are 3, 5 and
// 11, so (3 + 5 + 11) / (6 · 0.25) = 38/3. Along y the column differences are
// 4, 5 and 12, so (4 + 5 + 12) / (6 · 2) = 1.75. Sobel's weights would give
// 12 along x, and the centre of 100 is ignored.
@expects(vec2<bool>(true))
fn test_prewitt_gradient_2d_weights() -> vec2<bool> {
    let gradient = prewitt_gradient_2d(
            vec3f(1.0, 2.0, 4.0),
            vec3f(3.0, 100.0, 8.0),
            vec3f(5.0, 7.0, 16.0),
            vec2f(0.25, 2.0),
        );
    return approx_eq_each_vec2f(gradient, vec2f(38.0 / 3.0, 1.75), 0.0, tolerance);
}

// At (0.5, 3) the gradient is (-3, 4).
@expects(vec2<bool>(true))
fn test_prewitt_gradient_2d_quadratic() -> vec2<bool> {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 2.0);
    let gradient = prewitt_gradient_2d(
            quadratic_row(p - vec2f(0.0, h.y), h.x),
            quadratic_row(p, h.x),
            quadratic_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
    return approx_eq_each_vec2f(gradient, vec2f(-3.0, 4.0), 0.0, tolerance);
}

// For xy² the equal smoothing across rows gives y² + 2 h.y²/3 along x: at (0.5,
// 1) with h = (0.25, 0.5) it is 7/6, where Sobel gives 1.125
// and the true derivative is 1. Along y the field is quadratic, so the result
// is 2xy = 1.
@expects(vec2<bool>(true))
fn test_prewitt_gradient_2d_cubic_truncation() -> vec2<bool> {
    let p = vec2f(0.5, 1.0);
    let h = vec2f(0.25, 0.5);
    let gradient = prewitt_gradient_2d(
            x_y_squared_row(p - vec2f(0.0, h.y), h.x),
            x_y_squared_row(p, h.x),
            x_y_squared_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
    return approx_eq_each_vec2f(gradient, vec2f(7.0 / 6.0, 1.0), 0.0, tolerance);
}
