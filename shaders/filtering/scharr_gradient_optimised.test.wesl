// Generated from src/shaders/filtering/scharr_gradient_optimised.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::{scharr_gradient_3d, scharr_gradient_optimised_3d};
import nibe_gpu::math::float::comparison::approx_eq_each_vec3f;

// The kernel divides by 4802, so results are rounded. A relative tolerance of
// 1e-6 allows a few roundings.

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

// The `block_slice_*` block, worked by hand. Each component's differences,
// weighted by the products of 9, 31 and 9 across the other two axes, sum to
// (23571, 20751, 7813). The divisors are 4802 · (0.25, 2, 0.5).
@expects(vec3<bool>(true))
fn test_scharr_gradient_optimised_3d_weights() -> vec3<bool> {
    let actual = scharr_gradient_optimised_3d(
            block_slice_minus(),
            block_slice_centre(),
            block_slice_plus(),
            vec3f(0.25, 2.0, 0.5),
        );
    return approx_eq_each_vec3f(
            actual,
            vec3f(23571.0, 20751.0, 7813.0) / vec3f(1200.5, 9604.0, 2401.0),
            0.0,
            1e-6,
        );
}

// At (0.5, 3, -1) the gradient is (-7, 3, 7). The samples reach about 60, so
// rounding can exceed a few ULP of the result.
@expects(vec3<bool>(true))
fn test_scharr_gradient_optimised_3d_quadratic() -> vec3<bool> {
    let p = vec3f(0.5, 3.0, -1.0);
    let h = vec3f(0.25, 2.0, 0.5);
    let actual = scharr_gradient_optimised_3d(
            quadratic_3d_slice(p - vec3f(0.0, 0.0, h.z), h),
            quadratic_3d_slice(p, h),
            quadratic_3d_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
    return approx_eq_each_vec3f(actual, vec3f(-7.0, 3.0, 7.0), 1e-5, 0.0);
}

// For x(y² + z²) the smoothing across y and z gives
// y² + z² + 18 (h.y² + h.z²)/49 along x: at (0.5, 1, 0.5) with
// h = (0.25, 0.5, 1) it is 1.25 + 22.5/49 = 1.7091837, where the true
// derivative is 1.25. Along y and z the result is exact.
@expects(vec3<bool>(true))
fn test_scharr_gradient_optimised_3d_cubic_truncation() -> vec3<bool> {
    let p = vec3f(0.5, 1.0, 0.5);
    let h = vec3f(0.25, 0.5, 1.0);
    let actual = scharr_gradient_optimised_3d(
            x_y_z_squared_slice(p - vec3f(0.0, 0.0, h.z), h),
            x_y_z_squared_slice(p, h),
            x_y_z_squared_slice(p + vec3f(0.0, 0.0, h.z), h),
            h,
        );
    return approx_eq_each_vec3f(actual, vec3f(1.7091837, 1.0, 0.5), 0.0, 1e-6);
}

// A slice whose nine samples are all `value`.
fn flat_slice(value: f32) -> array<vec3f, 3> {
    return array(vec3f(value), vec3f(value), vec3f(value));
}

// A constant block has no gradient. Opposite samples cancel exactly.
@expects(vec3<bool>(true))
fn test_scharr_gradient_optimised_3d_constant() -> vec3<bool> {
    let slice = flat_slice(1000.25);
    return scharr_gradient_optimised_3d(slice, slice, slice, vec3f(0.25, 2.0, 0.5)) == vec3f(0.0);
}

// Rows of the ramp 3x - 2y + 5z + 1 at height `z`, for spacing (0.25, 2) in
// x and y.
fn ramp_slice(z: f32) -> array<vec3f, 3> {
    let row = vec3f(-0.75, 0.0, 0.75) + vec3f(5.0 * z + 1.0);
    return array(row + vec3f(4.0), row, row - vec3f(4.0));
}

@expects(vec3<bool>(true))
fn test_scharr_gradient_optimised_3d_ramp() -> vec3<bool> {
    let actual = scharr_gradient_optimised_3d(
            ramp_slice(-0.5),
            ramp_slice(0.0),
            ramp_slice(0.5),
            vec3f(0.25, 2.0, 0.5),
        );
    return approx_eq_each_vec3f(actual, vec3f(3.0, -2.0, 5.0), 0.0, 1e-6);
}

// A step from 0 to 1 along z. The z derivative is a half in the two centres
// beside it, and the other components are zero.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_scharr_gradient_optimised_3d_step() -> array<bool, 6> {
    let before = scharr_gradient_optimised_3d(
            flat_slice(0.0),
            flat_slice(0.0),
            flat_slice(1.0),
            vec3f(1.0),
        );
    let after = scharr_gradient_optimised_3d(
            flat_slice(0.0),
            flat_slice(1.0),
            flat_slice(1.0),
            vec3f(1.0),
        );
    let near = approx_eq_each_vec3f(before, vec3f(0.0, 0.0, 0.5), 0.0, 1e-6);
    let far = approx_eq_each_vec3f(after, vec3f(0.0, 0.0, 0.5), 0.0, 1e-6);
    return array<bool, 6>(near.x, near.y, near.z, far.x, far.y, far.z);
}

// A sine wave with about 4.2 samples per wavelength, in a direction where the
// kernel's error is close to its largest. The gradient at the origin points
// along `wave_vector`. From the kernels' frequency responses, computed
// separately, this kernel is 0.24° off and `scharr_gradient_3d` 0.40° off.
const wave_vector = vec3f(1.3, 0.5, 0.5);

fn wave_row(p: vec3f) -> vec3f {
    return sin(vec3f(dot(p, wave_vector)) + vec3f(-wave_vector.x, 0.0, wave_vector.x));
}

fn wave_slice(z: f32) -> array<vec3f, 3> {
    return array(
            wave_row(vec3f(0.0, -1.0, z)),
            wave_row(vec3f(0.0, 0.0, z)),
            wave_row(vec3f(0.0, 1.0, z)),
        );
}

// Sine of the angle between `gradient` and `wave_vector`.
fn direction_error(gradient: vec3f) -> f32 {
    return length(cross(normalize(gradient), normalize(wave_vector)));
}

// The bounds are the sines of 0.3° and 0.35°.
@expects(vec2<bool>(true))
fn test_scharr_gradient_optimised_3d_direction_closer_than_scharr() -> vec2<bool> {
    let optimised = scharr_gradient_optimised_3d(
            wave_slice(-1.0),
            wave_slice(0.0),
            wave_slice(1.0),
            vec3f(1.0),
        );
    let scharr = scharr_gradient_3d(wave_slice(-1.0), wave_slice(0.0), wave_slice(1.0), vec3f(1.0));
    return vec2(direction_error(optimised) < 0.005236, direction_error(scharr) > 0.006109);
}
