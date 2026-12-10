// Generated from src/shaders/filtering/scharr_gradient.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::{
    scharr_gradient_2d,
    scharr_gradient_3d,
    sobel_gradient_2d,
    sobel_gradient_3d
};

// Every sample and result here is a small dyadic value, so each result is
// exact in `f32`. No spacing is 1/32 or 1/512, where `32 * spacing` in 2D or
// `512 * spacing` in 3D would be 1 and hide a missing division.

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
// 11, so (3·3 + 10·5 + 3·11) / (32 · 0.25) = 11.5. Along y the column
// differences are 4, 5 and 12, so (3·4 + 10·5 + 3·12) / (32 · 2) = 1.53125.
// Swapping the axes, the sign or the weights changes the result, and the
// centre of 100 is ignored.
@expects(vec2f(11.5, 1.53125))
fn test_scharr_gradient_2d_weights() -> vec2f {
    return scharr_gradient_2d(
            vec3f(1.0, 2.0, 4.0),
            vec3f(3.0, 100.0, 8.0),
            vec3f(5.0, 7.0, 16.0),
            vec2f(0.25, 2.0),
        );
}

// At (0.5, 3) the gradient is (-3, 4).
@expects(vec2f(-3.0, 4.0))
fn test_scharr_gradient_2d_quadratic() -> vec2f {
    let p = vec2f(0.5, 3.0);
    let h = vec2f(0.25, 2.0);
    return scharr_gradient_2d(
            quadratic_row(p - vec2f(0.0, h.y), h.x),
            quadratic_row(p, h.x),
            quadratic_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
}

// For xy² the smoothing across rows gives y² + 3 h.y²/8 along x: at (0.5, 1)
// with h = (0.25, 0.5) it is 1.09375, where the true
// derivative is 1. Along y the field is quadratic, so the result is exactly
// 2xy = 1.
@expects(vec2f(1.09375, 1.0))
fn test_scharr_gradient_2d_cubic_truncation() -> vec2f {
    let p = vec2f(0.5, 1.0);
    let h = vec2f(0.25, 0.5);
    return scharr_gradient_2d(
            x_y_squared_row(p - vec2f(0.0, h.y), h.x),
            x_y_squared_row(p, h.x),
            x_y_squared_row(p + vec2f(0.0, h.y), h.x),
            h,
        );
}

// f = u³ with u = 2x + y, a ramp at an angle to the grid. At (0.5, 0), where
// u = 1, the true gradient is (6, 3), whose y/x ratio is 0.5. With unit
// spacing the samples are the cubes of 1 + 2i + j for i, j in {-1, 0, 1},
// worked by hand:
// - Sobel gives (17, 10): ratio 0.588, about 3.9 degrees off the true
//   direction.
// - Scharr gives (16.25, 8.5): ratio 0.523, about 1.0 degree off.
// Swapping the kernels swaps the pairs, so the test fails.
fn ramp(p: vec2f) -> f32 {
    let u = 2.0 * p.x + p.y;
    return u * u * u;
}

// Samples of `ramp` at x - 1, x and x + 1.
fn ramp_row(p: vec2f) -> vec3f {
    return vec3f(ramp(p - vec2f(1.0, 0.0)), ramp(p), ramp(p + vec2f(1.0, 0.0)));
}

@expects(vec4f(17.0, 10.0, 16.25, 8.5))
fn test_scharr_gradient_2d_direction_closer_than_sobel() -> vec4f {
    let p = vec2f(0.5, 0.0);
    let row_minus = ramp_row(p - vec2f(0.0, 1.0));
    let row_centre = ramp_row(p);
    let row_plus = ramp_row(p + vec2f(0.0, 1.0));
    let sobel = sobel_gradient_2d(row_minus, row_centre, row_plus, vec2f(1.0));
    let scharr = scharr_gradient_2d(row_minus, row_centre, row_plus, vec2f(1.0));
    return vec4f(sobel, scharr);
}

// The `block_slice_*` block, worked with exact rational arithmetic. Each component's
// differences, weighted by the products of 3, 10 and 3 across the other two
// axes, sum to (2517, 2229, 871). Dividing by 512 · (0.25, 2, 0.5) gives the
// result. Swapping the y and z axes would give (19.6640625, 0.8505859375, 8.70703125), and
// transposing each slice would give an x component of 17.4140625.
@expects(vec3f(19.6640625, 2.1767578125, 3.40234375))
fn test_scharr_gradient_3d_weights() -> vec3f {
    return scharr_gradient_3d(
            block_slice_minus(),
            block_slice_centre(),
            block_slice_plus(),
            vec3f(0.25, 2.0, 0.5),
        );
}

// At (0.5, 3, -1) the gradient is (-7, 3, 7). The field has every cross term,
// so each component also checks the smoothing across both other axes.
@expects(vec3f(-7.0, 3.0, 7.0))
fn test_scharr_gradient_3d_quadratic() -> vec3f {
    let p = vec3f(0.5, 3.0, -1.0);
    let h = vec3f(0.25, 2.0, 0.5);
    return scharr_gradient_3d(
            quadratic_3d_slice(p - vec3f(0.0, 0.0, h.z), h),
            quadratic_3d_slice(p, h),
            quadratic_3d_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
}

// For x(y² + z²) the smoothing across y and z gives y² + z² + 3 (h.y² + h.z²)/8
// along x: at (0.5, 1, 0.5) with h = (0.25, 0.5, 1) it is
// 1.71875, where the true derivative is 1.25. Along y and z the field is
// quadratic, so the result is exactly (2xy, 2xz) = (1, 0.5).
@expects(vec3f(1.71875, 1.0, 0.5))
fn test_scharr_gradient_3d_cubic_truncation() -> vec3f {
    let p = vec3f(0.5, 1.0, 0.5);
    let h = vec3f(0.25, 0.5, 1.0);
    return scharr_gradient_3d(
            x_y_z_squared_slice(p - vec3f(0.0, 0.0, h.z), h),
            x_y_z_squared_slice(p, h),
            x_y_z_squared_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
}

// f = u³ with u = 2x + y + z, a ramp at an angle to all three axes. At
// (0, 0, 1), where u = 1, the true gradient is (6, 3, 3). With unit spacing,
// worked with exact rational arithmetic:
// - Sobel gives (20, 11.5, 11.5), about 3.9 degrees off the true direction.
// - Scharr gives (18.5, 9.625, 9.625), about 1.1 degrees off.
// Swapping the kernels swaps the triples, so the test fails.
fn ramp_3d(p: vec3f) -> f32 {
    let u = 2.0 * p.x + p.y + p.z;
    return u * u * u;
}

// Samples of `ramp_3d` at x - 1, x and x + 1.
fn ramp_3d_row(p: vec3f) -> vec3f {
    return vec3f(ramp_3d(p - vec3f(1.0, 0.0, 0.0)), ramp_3d(p), ramp_3d(p + vec3f(1.0, 0.0, 0.0)));
}

// Rows of `ramp_3d` at y - 1, y and y + 1, level with `p` along z.
fn ramp_3d_slice(p: vec3f) -> array<vec3f, 3> {
    return array(
            ramp_3d_row(p - vec3f(0.0, 1.0, 0.0)),
            ramp_3d_row(p),
            ramp_3d_row(p + vec3f(0.0, 1.0, 0.0)),
        );
}

@expects(array<f32, 6>(20.0, 11.5, 11.5, 18.5, 9.625, 9.625))
fn test_scharr_gradient_3d_direction_closer_than_sobel() -> array<f32, 6> {
    let p = vec3f(0.0, 0.0, 1.0);
    let slice_minus = ramp_3d_slice(p - vec3f(0.0, 0.0, 1.0));
    let slice_centre = ramp_3d_slice(p);
    let slice_plus = ramp_3d_slice(p + vec3f(0.0, 0.0, 1.0));
    let sobel = sobel_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(1.0));
    let scharr = scharr_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(1.0));
    return array<f32, 6>(sobel.x, sobel.y, sobel.z, scharr.x, scharr.y, scharr.z);
}

// The same comparison for f = v³ with v = x + 2y + z, which leans towards y. At
// (0, 0, 1), where v = 1, the true gradient is (3, 6, 3).
// Sobel gives (11.5, 20, 11.5) and Scharr (9.625, 18.5, 9.625), the earlier
// results with x and y swapped, so the smoothing across y is checked too.
fn ramp_y_3d(p: vec3f) -> f32 {
    let v = p.x + 2.0 * p.y + p.z;
    return v * v * v;
}

// Samples of `ramp_y_3d` at x - 1, x and x + 1.
fn ramp_y_3d_row(p: vec3f) -> vec3f {
    return vec3f(
            ramp_y_3d(p - vec3f(1.0, 0.0, 0.0)),
            ramp_y_3d(p),
            ramp_y_3d(p + vec3f(1.0, 0.0, 0.0)),
        );
}

// Rows of `ramp_y_3d` at y - 1, y and y + 1, level with `p` along z.
fn ramp_y_3d_slice(p: vec3f) -> array<vec3f, 3> {
    return array(
            ramp_y_3d_row(p - vec3f(0.0, 1.0, 0.0)),
            ramp_y_3d_row(p),
            ramp_y_3d_row(p + vec3f(0.0, 1.0, 0.0)),
        );
}

@expects(array<f32, 6>(11.5, 20.0, 11.5, 9.625, 18.5, 9.625))
fn test_scharr_gradient_3d_direction_closer_than_sobel_along_y() -> array<f32, 6> {
    let p = vec3f(0.0, 0.0, 1.0);
    let slice_minus = ramp_y_3d_slice(p - vec3f(0.0, 0.0, 1.0));
    let slice_centre = ramp_y_3d_slice(p);
    let slice_plus = ramp_y_3d_slice(p + vec3f(0.0, 0.0, 1.0));
    let sobel = sobel_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(1.0));
    let scharr = scharr_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(1.0));
    return array<f32, 6>(sobel.x, sobel.y, sobel.z, scharr.x, scharr.y, scharr.z);
}

// Slices that are each constant: 2 at z - 0.5, 1000 at z and 7 at z + 0.5,
// worked by hand. Only z varies, so x and y are exactly 0, and z is
// (7 - 2) · 256 / (512 · 0.5) = 5. Reversing the slices flips the sign, and
// incorrectly taking z from the rows gives 0.
@expects(vec3f(0.0, 0.0, 5.0))
fn test_scharr_gradient_3d_varies_only_along_z() -> vec3f {
    let slice_minus = array(vec3f(2.0), vec3f(2.0), vec3f(2.0));
    let slice_centre = array(vec3f(1000.0), vec3f(1000.0), vec3f(1000.0));
    let slice_plus = array(vec3f(7.0), vec3f(7.0), vec3f(7.0));
    return scharr_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(0.25, 2.0, 0.5));
}
