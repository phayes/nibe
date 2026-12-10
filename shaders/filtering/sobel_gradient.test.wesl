// Generated from src/shaders/filtering/sobel_gradient.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::{sobel_gradient_2d, sobel_gradient_3d};

// Every sample and result here is a small dyadic value, so each result is
// exact in `f32`. No spacing is 0.125 or 1/32, where `8 * spacing` in 2D or
// `32 * spacing` in 3D would be 1 and hide a missing division.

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
// f = 3x² - 2xy + yz + 4xz - z² + 5y + 1, with gradient
// (6x - 2y + 4z, -2x + z + 5, y + 4x - 2z).
fn quadratic_3d(p: vec3f) -> f32 {
    return 3.0 * p.x * p.x - 2.0 * p.x * p.y + p.y * p.z + 4.0 * p.x * p.z - p.z * p.z + 5.0 * p.y
        + 1.0;
}

// f = x(y² + z²), with gradient (y² + z², 2xy, 2xz).
fn x_y_z_squared(p: vec3f) -> f32 {
    return p.x * (p.y * p.y + p.z * p.z);
}

// Samples of `quadratic_3d` at x - h.x, x and x + h.x.
fn quadratic_3d_row(p: vec3f, h: f32) -> vec3f {
    return vec3f(
            quadratic_3d(p - vec3f(h, 0.0, 0.0)),
            quadratic_3d(p),
            quadratic_3d(p + vec3f(h, 0.0, 0.0)),
        );
}

// Rows of `quadratic_3d` at y - h.y, y and y + h.y, level with `p` along z.
fn quadratic_3d_slice(p: vec3f, h: vec3f) -> array<vec3f, 3> {
    return array(
            quadratic_3d_row(p - vec3f(0.0, h.y, 0.0), h.x),
            quadratic_3d_row(p, h.x),
            quadratic_3d_row(p + vec3f(0.0, h.y, 0.0), h.x),
        );
}

// Samples of `x_y_z_squared` at x - h.x, x and x + h.x.
fn x_y_z_squared_row(p: vec3f, h: f32) -> vec3f {
    return vec3f(
            x_y_z_squared(p - vec3f(h, 0.0, 0.0)),
            x_y_z_squared(p),
            x_y_z_squared(p + vec3f(h, 0.0, 0.0)),
        );
}

// Rows of `x_y_z_squared` at y - h.y, y and y + h.y, level with `p` along z.
fn x_y_z_squared_slice(p: vec3f, h: vec3f) -> array<vec3f, 3> {
    return array(
            x_y_z_squared_row(p - vec3f(0.0, h.y, 0.0), h.x),
            x_y_z_squared_row(p, h.x),
            x_y_z_squared_row(p + vec3f(0.0, h.y, 0.0), h.x),
        );
}

// A 3×3×3 block of distinct samples, with 1000 at the centre. Slice `k` and
// row `j` hold the samples at z offset k - 1 and y offset j - 1.
fn block_slice_minus() -> array<vec3f, 3> {
    return array(vec3f(1.0, 2.0, 4.0), vec3f(3.0, 19.0, 8.0), vec3f(5.0, 7.0, 16.0));
}

fn block_slice_centre() -> array<vec3f, 3> {
    return array(vec3f(6.0, 9.0, 13.0), vec3f(2.0, 1000.0, 11.0), vec3f(10.0, 15.0, 27.0));
}

fn block_slice_plus() -> array<vec3f, 3> {
    return array(vec3f(3.0, 4.0, 12.0), vec3f(9.0, 14.0, 21.0), vec3f(20.0, 17.0, 40.0));
}

// Distinct samples, worked by hand. Along x the row differences are 3, 5 and
// 11, so (3 + 2·5 + 11) / (8 · 0.25) = 12. Along y the column differences are
// 4, 5 and 12, so (4 + 2·5 + 12) / (8 · 2) = 1.625. Swapping the axes, the
// sign or the weights changes the result, and the centre of 100 is ignored.
@expects(vec2f(12.0, 1.625))
fn test_sobel_gradient_2d_weights() -> vec2f {
    return sobel_gradient_2d(
            vec3f(1.0, 2.0, 4.0),
            vec3f(3.0, 100.0, 8.0),
            vec3f(5.0, 7.0, 16.0),
            vec2f(0.25, 2.0),
        );
}

// At (0.5, 3) the gradient is (-3, 4).
@expects(vec2f(-3.0, 4.0))
fn test_sobel_gradient_2d_quadratic() -> vec2f {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 2.0);
    return sobel_gradient_2d(
            quadratic_row(p - vec2f(0.0, h.y), h.x),
            quadratic_row(p, h.x),
            quadratic_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
}

// For xy² the smoothing across rows gives y² + h.y²/2 along x:
// at (0.5, 1) with h = (0.25, 0.5) it is 1.125, where the true derivative is
// 1. Along y the field is quadratic, so the result is exactly 2xy = 1.
@expects(vec2f(1.125, 1.0))
fn test_sobel_gradient_2d_cubic_truncation() -> vec2f {
    let p = vec2f(0.5, 1.0);
    let h = vec2f(0.25, 0.5);
    return sobel_gradient_2d(
            x_y_squared_row(p - vec2f(0.0, h.y), h.x),
            x_y_squared_row(p, h.x),
            x_y_squared_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
}

// The `block_slice_*` block, worked with exact rational arithmetic. Each component's
// differences, weighted by the products of 1, 2 and 1 across the other two
// axes, sum to (161, 157, 91). Dividing by 32 · (0.25, 2, 0.5) gives the
// result. Swapping the y and z axes would give (20.125, 1.421875, 9.8125), and
// transposing each slice would give an x component of 19.625.
@expects(vec3f(20.125, 2.453125, 5.6875))
fn test_sobel_gradient_3d_weights() -> vec3f {
    return sobel_gradient_3d(
            block_slice_minus(),
            block_slice_centre(),
            block_slice_plus(),
            vec3f(0.25, 2.0, 0.5),
        );
}

// At (0.5, 3, -1) the gradient is (-7, 3, 7). The field has every cross term,
// so each component also checks the smoothing across both other axes.
@expects(vec3f(-7.0, 3.0, 7.0))
fn test_sobel_gradient_3d_quadratic() -> vec3f {
    let p = vec3f(0.5, 3.0, -1.0);
    let h = vec3f(0.25, 2.0, 0.5);
    return sobel_gradient_3d(
            quadratic_3d_slice(p - vec3f(0.0, 0.0, h.z), h),
            quadratic_3d_slice(p, h),
            quadratic_3d_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
}

// For x(y² + z²) the smoothing across y and z gives y² + z² + (h.y² + h.z²)/2
// along x: at (0.5, 1, 0.5) with h = (0.25, 0.5, 1) it is
// 1.875, where the true derivative is 1.25. Along y and z the field is
// quadratic, so the result is exactly (2xy, 2xz) = (1, 0.5).
@expects(vec3f(1.875, 1.0, 0.5))
fn test_sobel_gradient_3d_cubic_truncation() -> vec3f {
    let p = vec3f(0.5, 1.0, 0.5);
    let h = vec3f(0.25, 0.5, 1.0);
    return sobel_gradient_3d(
            x_y_z_squared_slice(p - vec3f(0.0, 0.0, h.z), h),
            x_y_z_squared_slice(p, h),
            x_y_z_squared_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
}

// Slices that are each constant: 2 at z - 0.5, 1000 at z and 7 at z + 0.5,
// worked by hand. Only z varies, so x and y are exactly 0, and z is
// (7 - 2) · 16 / (32 · 0.5) = 5. Reversing the slices flips the sign, and
// incorrectly taking z from the rows gives 0.
@expects(vec3f(0.0, 0.0, 5.0))
fn test_sobel_gradient_3d_varies_only_along_z() -> vec3f {
    let slice_minus = array(vec3f(2.0), vec3f(2.0), vec3f(2.0));
    let slice_centre = array(vec3f(1000.0), vec3f(1000.0), vec3f(1000.0));
    let slice_plus = array(vec3f(7.0), vec3f(7.0), vec3f(7.0));
    return sobel_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(0.25, 2.0, 0.5));
}
