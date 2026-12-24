// Generated from src/shaders/filtering/gradient_5x5.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::edge::{
    farid_simoncelli_gradient_2d,
    scharr_5x5_gradient_2d,
    scharr_gradient_2d
};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec2f, approx_eq_each_vec4f};

import nibe_gpu::filtering::edge::{farid_simoncelli_jacobian_vec2f, scharr_5x5_jacobian_vec2f};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x2f;

import nibe_gpu::filtering::edge::{farid_simoncelli_jacobian_vec3f, scharr_5x5_jacobian_vec3f};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x3f;

import nibe_gpu::filtering::edge::{farid_simoncelli_jacobian_vec4f, scharr_5x5_jacobian_vec4f};
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x4f;

// Four polynomial fields, one per channel. At p = (0.5, 1) with spacing
// (0.5, 0.25), the results follow from the weights' moments, worked by hand.
// The 0th smoothing moment and 1st difference moment are 1. The others are:
// - Scharr 5×5: smoothing 2nd 0.6694, 4th 1.2286; difference 3rd 2.00344
// - Farid–Simoncelli: smoothing 2nd 0.799578, 4th 1.703394; difference 3rd
//   2.32612
// The moments fix all five distinct weights of a kernel. With smoothing
// moments m2 and m4 and difference moment d3:
// - xy⁴ gives (1 + 0.375 m2 + m4/256, 2 + d3/8).
// - x⁴y gives (0.5 + d3/2, 0.0625 + 0.375 m2 + m4/16).
// - 3x² - 2xy + 5y + 1 gives its exact gradient (1, 4).
// - 2x - xy gives its exact gradient (1, -0.5).
fn fields(p: vec2f) -> vec4f {
    let x2 = p.x * p.x;
    let y2 = p.y * p.y;
    return vec4f(
            p.x * y2 * y2,
            x2 * x2 * p.y,
            3.0 * x2 - 2.0 * p.x * p.y + 5.0 * p.y + 1.0,
            2.0 * p.x - p.x * p.y,
        );
}

// Samples of `fields` around (0.5, 1), with a large centre sample that must
// not affect any result.
fn field_rows() -> array<array<vec4f, 5>, 5> {
    return array(
            array(
                fields(vec2f(0.5 + 0.5 * -2.0, 1.0 + 0.25 * -2.0)),
                fields(vec2f(0.5 + 0.5 * -1.0, 1.0 + 0.25 * -2.0)),
                fields(vec2f(0.5 + 0.5 * 0.0, 1.0 + 0.25 * -2.0)),
                fields(vec2f(0.5 + 0.5 * 1.0, 1.0 + 0.25 * -2.0)),
                fields(vec2f(0.5 + 0.5 * 2.0, 1.0 + 0.25 * -2.0)),
            ),
            array(
                fields(vec2f(0.5 + 0.5 * -2.0, 1.0 + 0.25 * -1.0)),
                fields(vec2f(0.5 + 0.5 * -1.0, 1.0 + 0.25 * -1.0)),
                fields(vec2f(0.5 + 0.5 * 0.0, 1.0 + 0.25 * -1.0)),
                fields(vec2f(0.5 + 0.5 * 1.0, 1.0 + 0.25 * -1.0)),
                fields(vec2f(0.5 + 0.5 * 2.0, 1.0 + 0.25 * -1.0)),
            ),
            array(
                fields(vec2f(0.5 + 0.5 * -2.0, 1.0 + 0.25 * 0.0)),
                fields(vec2f(0.5 + 0.5 * -1.0, 1.0 + 0.25 * 0.0)),
                vec4f(1000.0, -2000.0, 3000.0, -4000.0),
                fields(vec2f(0.5 + 0.5 * 1.0, 1.0 + 0.25 * 0.0)),
                fields(vec2f(0.5 + 0.5 * 2.0, 1.0 + 0.25 * 0.0)),
            ),
            array(
                fields(vec2f(0.5 + 0.5 * -2.0, 1.0 + 0.25 * 1.0)),
                fields(vec2f(0.5 + 0.5 * -1.0, 1.0 + 0.25 * 1.0)),
                fields(vec2f(0.5 + 0.5 * 0.0, 1.0 + 0.25 * 1.0)),
                fields(vec2f(0.5 + 0.5 * 1.0, 1.0 + 0.25 * 1.0)),
                fields(vec2f(0.5 + 0.5 * 2.0, 1.0 + 0.25 * 1.0)),
            ),
            array(
                fields(vec2f(0.5 + 0.5 * -2.0, 1.0 + 0.25 * 2.0)),
                fields(vec2f(0.5 + 0.5 * -1.0, 1.0 + 0.25 * 2.0)),
                fields(vec2f(0.5 + 0.5 * 0.0, 1.0 + 0.25 * 2.0)),
                fields(vec2f(0.5 + 0.5 * 1.0, 1.0 + 0.25 * 2.0)),
                fields(vec2f(0.5 + 0.5 * 2.0, 1.0 + 0.25 * 2.0)),
            ),
        );
}

// A block whose five rows are all `row`.
fn repeated_rows(row: array<f32, 5>) -> array<array<f32, 5>, 5> {
    return array(row, row, row, row, row);
}

// Samples of the ramp 3x - 2y + 1 for spacing (0.5, 0.25).
fn ramp_rows() -> array<array<f32, 5>, 5> {
    return array(
            array(
                3.0 * 0.5 * -2.0 - 2.0 * 0.25 * -2.0 + 1.0,
                3.0 * 0.5 * -1.0 - 2.0 * 0.25 * -2.0 + 1.0,
                3.0 * 0.5 * 0.0 - 2.0 * 0.25 * -2.0 + 1.0,
                3.0 * 0.5 * 1.0 - 2.0 * 0.25 * -2.0 + 1.0,
                3.0 * 0.5 * 2.0 - 2.0 * 0.25 * -2.0 + 1.0,
            ),
            array(
                3.0 * 0.5 * -2.0 - 2.0 * 0.25 * -1.0 + 1.0,
                3.0 * 0.5 * -1.0 - 2.0 * 0.25 * -1.0 + 1.0,
                3.0 * 0.5 * 0.0 - 2.0 * 0.25 * -1.0 + 1.0,
                3.0 * 0.5 * 1.0 - 2.0 * 0.25 * -1.0 + 1.0,
                3.0 * 0.5 * 2.0 - 2.0 * 0.25 * -1.0 + 1.0,
            ),
            array(
                3.0 * 0.5 * -2.0 - 2.0 * 0.25 * 0.0 + 1.0,
                3.0 * 0.5 * -1.0 - 2.0 * 0.25 * 0.0 + 1.0,
                3.0 * 0.5 * 0.0 - 2.0 * 0.25 * 0.0 + 1.0,
                3.0 * 0.5 * 1.0 - 2.0 * 0.25 * 0.0 + 1.0,
                3.0 * 0.5 * 2.0 - 2.0 * 0.25 * 0.0 + 1.0,
            ),
            array(
                3.0 * 0.5 * -2.0 - 2.0 * 0.25 * 1.0 + 1.0,
                3.0 * 0.5 * -1.0 - 2.0 * 0.25 * 1.0 + 1.0,
                3.0 * 0.5 * 0.0 - 2.0 * 0.25 * 1.0 + 1.0,
                3.0 * 0.5 * 1.0 - 2.0 * 0.25 * 1.0 + 1.0,
                3.0 * 0.5 * 2.0 - 2.0 * 0.25 * 1.0 + 1.0,
            ),
            array(
                3.0 * 0.5 * -2.0 - 2.0 * 0.25 * 2.0 + 1.0,
                3.0 * 0.5 * -1.0 - 2.0 * 0.25 * 2.0 + 1.0,
                3.0 * 0.5 * 0.0 - 2.0 * 0.25 * 2.0 + 1.0,
                3.0 * 0.5 * 1.0 - 2.0 * 0.25 * 2.0 + 1.0,
                3.0 * 0.5 * 2.0 - 2.0 * 0.25 * 2.0 + 1.0,
            ),
        );
}

// A sine wave with about 4.5 samples per wavelength, in the direction where
// the Farid–Simoncelli and 3×3 Scharr errors are close to their largest. The
// gradient at the origin points along `wave_vector`. From the kernels'
// frequency responses, computed separately, Scharr 5×5 is 0.006° off,
// Farid–Simoncelli 0.18° and `scharr_gradient_2d` 0.32°.
const wave_vector = vec2f(1.28, 0.54);

fn wave(x: f32, y: f32) -> f32 {
    return sin(dot(vec2f(x, y), wave_vector));
}

fn wave_rows() -> array<array<f32, 5>, 5> {
    return array(
            array(
                wave(-2.0, -2.0),
                wave(-1.0, -2.0),
                wave(0.0, -2.0),
                wave(1.0, -2.0),
                wave(2.0, -2.0),
            ),
            array(
                wave(-2.0, -1.0),
                wave(-1.0, -1.0),
                wave(0.0, -1.0),
                wave(1.0, -1.0),
                wave(2.0, -1.0),
            ),
            array(wave(-2.0, 0.0), wave(-1.0, 0.0), wave(0.0, 0.0), wave(1.0, 0.0), wave(2.0, 0.0)),
            array(wave(-2.0, 1.0), wave(-1.0, 1.0), wave(0.0, 1.0), wave(1.0, 1.0), wave(2.0, 1.0)),
            array(wave(-2.0, 2.0), wave(-1.0, 2.0), wave(0.0, 2.0), wave(1.0, 2.0), wave(2.0, 2.0)),
        );
}

// Sine of the angle between `gradient` and `wave_vector`.
fn direction_error(gradient: vec2f) -> f32 {
    let a = normalize(gradient);
    let b = normalize(wave_vector);
    return abs(a.x * b.y - a.y * b.x);
}

// Shows that the wave separates the kernels: the 3×3 kernel exceeds the sine
// of 0.3°, above the bounds the 5×5 kernels must meet.
@expects(true)
fn test_scharr_gradient_2d_wave_direction() -> bool {
    let rows = wave_rows();
    let scharr = scharr_gradient_2d(
            vec3f(rows[1][1], rows[1][2], rows[1][3]),
            vec3f(rows[2][1], rows[2][2], rows[2][3]),
            vec3f(rows[3][1], rows[3][2], rows[3][3]),
            vec2f(1.0),
        );
    return direction_error(scharr) > 0.005236;
}

// Channel `x` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_scharr_5x5_gradient_2d_field_x() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].x, fields[0][1].x, fields[0][2].x, fields[0][3].x, fields[0][4].x),
            array(fields[1][0].x, fields[1][1].x, fields[1][2].x, fields[1][3].x, fields[1][4].x),
            array(fields[2][0].x, fields[2][1].x, fields[2][2].x, fields[2][3].x, fields[2][4].x),
            array(fields[3][0].x, fields[3][1].x, fields[3][2].x, fields[3][3].x, fields[3][4].x),
            array(fields[4][0].x, fields[4][1].x, fields[4][2].x, fields[4][3].x, fields[4][4].x),
        );
    return approx_eq_each_vec2f(
            scharr_5x5_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.2558242, 2.25043),
            1e-5,
            0.0,
        );
}

// Channel `y` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_scharr_5x5_gradient_2d_field_y() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].y, fields[0][1].y, fields[0][2].y, fields[0][3].y, fields[0][4].y),
            array(fields[1][0].y, fields[1][1].y, fields[1][2].y, fields[1][3].y, fields[1][4].y),
            array(fields[2][0].y, fields[2][1].y, fields[2][2].y, fields[2][3].y, fields[2][4].y),
            array(fields[3][0].y, fields[3][1].y, fields[3][2].y, fields[3][3].y, fields[3][4].y),
            array(fields[4][0].y, fields[4][1].y, fields[4][2].y, fields[4][3].y, fields[4][4].y),
        );
    return approx_eq_each_vec2f(
            scharr_5x5_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.50172, 0.3903125),
            1e-5,
            0.0,
        );
}

// Channel `z` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_scharr_5x5_gradient_2d_field_z() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].z, fields[0][1].z, fields[0][2].z, fields[0][3].z, fields[0][4].z),
            array(fields[1][0].z, fields[1][1].z, fields[1][2].z, fields[1][3].z, fields[1][4].z),
            array(fields[2][0].z, fields[2][1].z, fields[2][2].z, fields[2][3].z, fields[2][4].z),
            array(fields[3][0].z, fields[3][1].z, fields[3][2].z, fields[3][3].z, fields[3][4].z),
            array(fields[4][0].z, fields[4][1].z, fields[4][2].z, fields[4][3].z, fields[4][4].z),
        );
    return approx_eq_each_vec2f(
            scharr_5x5_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.0, 4.0),
            1e-5,
            0.0,
        );
}

// A constant block has no gradient. Opposite samples cancel exactly.
@expects(vec2<bool>(true))
fn test_scharr_5x5_gradient_2d_constant() -> vec2<bool> {
    let row = array(1000.25, 1000.25, 1000.25, 1000.25, 1000.25);
    return scharr_5x5_gradient_2d(repeated_rows(row), vec2f(0.5, 0.25)) == vec2f(0.0);
}

// The gradient is (3, -2). The relative tolerance is far below the 0.8% and
// 0.02% shortfalls of the published weights.
@expects(vec2<bool>(true))
fn test_scharr_5x5_gradient_2d_ramp() -> vec2<bool> {
    return approx_eq_each_vec2f(
            scharr_5x5_gradient_2d(ramp_rows(), vec2f(0.5, 0.25)),
            vec2f(3.0, -2.0),
            0.0,
            1e-6,
        );
}

// A step from 0 to 1 along x, seen from the centres 2 and 1 samples before it
// and 0 and 1 samples after it. The x derivative is the sum of the difference
// weights that straddle the step.
@expects(vec4<bool>(true))
fn test_scharr_5x5_gradient_2d_step_within_reach() -> vec4<bool> {
    let responses = vec4f(
            scharr_5x5_gradient_2d(repeated_rows(array(0.0, 0.0, 0.0, 0.0, 1.0)), vec2f(1.0)).x,
            scharr_5x5_gradient_2d(repeated_rows(array(0.0, 0.0, 0.0, 1.0, 1.0)), vec2f(1.0)).x,
            scharr_5x5_gradient_2d(repeated_rows(array(0.0, 0.0, 1.0, 1.0, 1.0)), vec2f(1.0)).x,
            scharr_5x5_gradient_2d(repeated_rows(array(0.0, 1.0, 1.0, 1.0, 1.0)), vec2f(1.0)).x,
        );
    let far = 0.08362;
    let near = 0.33276 + 0.08362;
    return approx_eq_each_vec4f(responses, vec4f(far, near, near, far), 0.0, 1e-6);
}

// The same step gives nothing across it, and nothing once the whole block
// lies on one side.
@expects(vec4<bool>(true))
fn test_scharr_5x5_gradient_2d_step_elsewhere() -> vec4<bool> {
    let across = scharr_5x5_gradient_2d(repeated_rows(array(0.0, 0.0, 1.0, 1.0, 1.0)), vec2f(1.0))
            .y;
    let before = scharr_5x5_gradient_2d(repeated_rows(array(0.0, 0.0, 0.0, 0.0, 0.0)), vec2f(1.0));
    let after = scharr_5x5_gradient_2d(repeated_rows(array(1.0, 1.0, 1.0, 1.0, 1.0)), vec2f(1.0));
    return vec4f(across, before.x, after.x, after.y) == vec4f(0.0);
}

// The bound is the sine of 0.02°, the documented limit.
@expects(true)
fn test_scharr_5x5_gradient_2d_wave_direction() -> bool {
    return direction_error(scharr_5x5_gradient_2d(wave_rows(), vec2f(1.0))) < 0.000349;
}

@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_scharr_5x5_jacobian_fields_vec2f() -> mat2x2f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xy,
                fields[0][1].xy,
                fields[0][2].xy,
                fields[0][3].xy,
                fields[0][4].xy,
            ),
            array(
                fields[1][0].xy,
                fields[1][1].xy,
                fields[1][2].xy,
                fields[1][3].xy,
                fields[1][4].xy,
            ),
            array(
                fields[2][0].xy,
                fields[2][1].xy,
                fields[2][2].xy,
                fields[2][3].xy,
                fields[2][4].xy,
            ),
            array(
                fields[3][0].xy,
                fields[3][1].xy,
                fields[3][2].xy,
                fields[3][3].xy,
                fields[3][4].xy,
            ),
            array(
                fields[4][0].xy,
                fields[4][1].xy,
                fields[4][2].xy,
                fields[4][3].xy,
                fields[4][4].xy,
            ),
        );
    let expected = mat2x2f(
            vec2f(1.2558242, 1.50172),
            vec2f(2.25043, 0.3903125),
        );
    return approx_eq_each_mat2x2f(
            scharr_5x5_jacobian_vec2f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}

@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_scharr_5x5_jacobian_fields_vec3f() -> mat2x3f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xyz,
                fields[0][1].xyz,
                fields[0][2].xyz,
                fields[0][3].xyz,
                fields[0][4].xyz,
            ),
            array(
                fields[1][0].xyz,
                fields[1][1].xyz,
                fields[1][2].xyz,
                fields[1][3].xyz,
                fields[1][4].xyz,
            ),
            array(
                fields[2][0].xyz,
                fields[2][1].xyz,
                fields[2][2].xyz,
                fields[2][3].xyz,
                fields[2][4].xyz,
            ),
            array(
                fields[3][0].xyz,
                fields[3][1].xyz,
                fields[3][2].xyz,
                fields[3][3].xyz,
                fields[3][4].xyz,
            ),
            array(
                fields[4][0].xyz,
                fields[4][1].xyz,
                fields[4][2].xyz,
                fields[4][3].xyz,
                fields[4][4].xyz,
            ),
        );
    let expected = mat2x3f(vec3f(1.2558242, 1.50172, 1.0), vec3f(2.25043, 0.3903125, 4.0));
    return approx_eq_each_mat2x3f(
            scharr_5x5_jacobian_vec3f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}

@expects(mat2x4f(vec4f(1.0), vec4f(1.0)))
fn test_scharr_5x5_jacobian_fields_vec4f() -> mat2x4f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xyzw,
                fields[0][1].xyzw,
                fields[0][2].xyzw,
                fields[0][3].xyzw,
                fields[0][4].xyzw,
            ),
            array(
                fields[1][0].xyzw,
                fields[1][1].xyzw,
                fields[1][2].xyzw,
                fields[1][3].xyzw,
                fields[1][4].xyzw,
            ),
            array(
                fields[2][0].xyzw,
                fields[2][1].xyzw,
                fields[2][2].xyzw,
                fields[2][3].xyzw,
                fields[2][4].xyzw,
            ),
            array(
                fields[3][0].xyzw,
                fields[3][1].xyzw,
                fields[3][2].xyzw,
                fields[3][3].xyzw,
                fields[3][4].xyzw,
            ),
            array(
                fields[4][0].xyzw,
                fields[4][1].xyzw,
                fields[4][2].xyzw,
                fields[4][3].xyzw,
                fields[4][4].xyzw,
            ),
        );
    let expected = mat2x4f(
            vec4f(1.2558242, 1.50172, 1.0, 1.0),
            vec4f(2.25043, 0.3903125, 4.0, -0.5),
        );
    return approx_eq_each_mat2x4f(
            scharr_5x5_jacobian_vec4f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}

// Channel `x` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_farid_simoncelli_gradient_2d_field_x() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].x, fields[0][1].x, fields[0][2].x, fields[0][3].x, fields[0][4].x),
            array(fields[1][0].x, fields[1][1].x, fields[1][2].x, fields[1][3].x, fields[1][4].x),
            array(fields[2][0].x, fields[2][1].x, fields[2][2].x, fields[2][3].x, fields[2][4].x),
            array(fields[3][0].x, fields[3][1].x, fields[3][2].x, fields[3][3].x, fields[3][4].x),
            array(fields[4][0].x, fields[4][1].x, fields[4][2].x, fields[4][3].x, fields[4][4].x),
        );
    return approx_eq_each_vec2f(
            farid_simoncelli_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.3064956, 2.290765),
            1e-5,
            0.0,
        );
}

// Channel `y` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_farid_simoncelli_gradient_2d_field_y() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].y, fields[0][1].y, fields[0][2].y, fields[0][3].y, fields[0][4].y),
            array(fields[1][0].y, fields[1][1].y, fields[1][2].y, fields[1][3].y, fields[1][4].y),
            array(fields[2][0].y, fields[2][1].y, fields[2][2].y, fields[2][3].y, fields[2][4].y),
            array(fields[3][0].y, fields[3][1].y, fields[3][2].y, fields[3][3].y, fields[3][4].y),
            array(fields[4][0].y, fields[4][1].y, fields[4][2].y, fields[4][3].y, fields[4][4].y),
        );
    return approx_eq_each_vec2f(
            farid_simoncelli_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.66306, 0.4688039),
            1e-5,
            0.0,
        );
}

// Channel `z` of `fields` alone. The largest samples are near 11, so 1e-5
// allows a few roundings of the largest terms.
@expects(vec2<bool>(true))
fn test_farid_simoncelli_gradient_2d_field_z() -> vec2<bool> {
    let fields = field_rows();
    let rows = array(
            array(fields[0][0].z, fields[0][1].z, fields[0][2].z, fields[0][3].z, fields[0][4].z),
            array(fields[1][0].z, fields[1][1].z, fields[1][2].z, fields[1][3].z, fields[1][4].z),
            array(fields[2][0].z, fields[2][1].z, fields[2][2].z, fields[2][3].z, fields[2][4].z),
            array(fields[3][0].z, fields[3][1].z, fields[3][2].z, fields[3][3].z, fields[3][4].z),
            array(fields[4][0].z, fields[4][1].z, fields[4][2].z, fields[4][3].z, fields[4][4].z),
        );
    return approx_eq_each_vec2f(
            farid_simoncelli_gradient_2d(rows, vec2f(0.5, 0.25)),
            vec2f(1.0, 4.0),
            1e-5,
            0.0,
        );
}

// A constant block has no gradient. Opposite samples cancel exactly.
@expects(vec2<bool>(true))
fn test_farid_simoncelli_gradient_2d_constant() -> vec2<bool> {
    let row = array(1000.25, 1000.25, 1000.25, 1000.25, 1000.25);
    return farid_simoncelli_gradient_2d(repeated_rows(row), vec2f(0.5, 0.25)) == vec2f(0.0);
}

// The gradient is (3, -2). The relative tolerance is far below the 0.8% and
// 0.02% shortfalls of the published weights.
@expects(vec2<bool>(true))
fn test_farid_simoncelli_gradient_2d_ramp() -> vec2<bool> {
    return approx_eq_each_vec2f(
            farid_simoncelli_gradient_2d(ramp_rows(), vec2f(0.5, 0.25)),
            vec2f(3.0, -2.0),
            0.0,
            1e-6,
        );
}

// A step from 0 to 1 along x, seen from the centres 2 and 1 samples before it
// and 0 and 1 samples after it. The x derivative is the sum of the difference
// weights that straddle the step.
@expects(vec4<bool>(true))
fn test_farid_simoncelli_gradient_2d_step_within_reach() -> vec4<bool> {
    let responses = vec4f(
            farid_simoncelli_gradient_2d(repeated_rows(array(0.0, 0.0, 0.0, 0.0, 1.0)), vec2f(1.0))
                .x,
            farid_simoncelli_gradient_2d(repeated_rows(array(0.0, 0.0, 0.0, 1.0, 1.0)), vec2f(1.0))
                .x,
            farid_simoncelli_gradient_2d(repeated_rows(array(0.0, 0.0, 1.0, 1.0, 1.0)), vec2f(1.0))
                .x,
            farid_simoncelli_gradient_2d(repeated_rows(array(0.0, 1.0, 1.0, 1.0, 1.0)), vec2f(1.0))
                .x,
        );
    let far = 0.11051;
    let near = 0.27898 + 0.11051;
    return approx_eq_each_vec4f(responses, vec4f(far, near, near, far), 0.0, 1e-6);
}

// The same step gives nothing across it, and nothing once the whole block
// lies on one side.
@expects(vec4<bool>(true))
fn test_farid_simoncelli_gradient_2d_step_elsewhere() -> vec4<bool> {
    let across = farid_simoncelli_gradient_2d(
            repeated_rows(array(0.0, 0.0, 1.0, 1.0, 1.0)),
            vec2f(1.0),
        ).y;
    let before = farid_simoncelli_gradient_2d(
            repeated_rows(array(0.0, 0.0, 0.0, 0.0, 0.0)),
            vec2f(1.0),
        );
    let after = farid_simoncelli_gradient_2d(
            repeated_rows(array(1.0, 1.0, 1.0, 1.0, 1.0)),
            vec2f(1.0),
        );
    return vec4f(across, before.x, after.x, after.y) == vec4f(0.0);
}

// The bound is the sine of 0.2°, the documented limit.
@expects(true)
fn test_farid_simoncelli_gradient_2d_wave_direction() -> bool {
    return direction_error(farid_simoncelli_gradient_2d(wave_rows(), vec2f(1.0))) < 0.003491;
}

@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_farid_simoncelli_jacobian_fields_vec2f() -> mat2x2f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xy,
                fields[0][1].xy,
                fields[0][2].xy,
                fields[0][3].xy,
                fields[0][4].xy,
            ),
            array(
                fields[1][0].xy,
                fields[1][1].xy,
                fields[1][2].xy,
                fields[1][3].xy,
                fields[1][4].xy,
            ),
            array(
                fields[2][0].xy,
                fields[2][1].xy,
                fields[2][2].xy,
                fields[2][3].xy,
                fields[2][4].xy,
            ),
            array(
                fields[3][0].xy,
                fields[3][1].xy,
                fields[3][2].xy,
                fields[3][3].xy,
                fields[3][4].xy,
            ),
            array(
                fields[4][0].xy,
                fields[4][1].xy,
                fields[4][2].xy,
                fields[4][3].xy,
                fields[4][4].xy,
            ),
        );
    let expected = mat2x2f(
            vec2f(1.3064956, 1.66306),
            vec2f(2.290765, 0.4688039),
        );
    return approx_eq_each_mat2x2f(
            farid_simoncelli_jacobian_vec2f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}

@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_farid_simoncelli_jacobian_fields_vec3f() -> mat2x3f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xyz,
                fields[0][1].xyz,
                fields[0][2].xyz,
                fields[0][3].xyz,
                fields[0][4].xyz,
            ),
            array(
                fields[1][0].xyz,
                fields[1][1].xyz,
                fields[1][2].xyz,
                fields[1][3].xyz,
                fields[1][4].xyz,
            ),
            array(
                fields[2][0].xyz,
                fields[2][1].xyz,
                fields[2][2].xyz,
                fields[2][3].xyz,
                fields[2][4].xyz,
            ),
            array(
                fields[3][0].xyz,
                fields[3][1].xyz,
                fields[3][2].xyz,
                fields[3][3].xyz,
                fields[3][4].xyz,
            ),
            array(
                fields[4][0].xyz,
                fields[4][1].xyz,
                fields[4][2].xyz,
                fields[4][3].xyz,
                fields[4][4].xyz,
            ),
        );
    let expected = mat2x3f(vec3f(1.3064956, 1.66306, 1.0), vec3f(2.290765, 0.4688039, 4.0));
    return approx_eq_each_mat2x3f(
            farid_simoncelli_jacobian_vec3f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}

@expects(mat2x4f(vec4f(1.0), vec4f(1.0)))
fn test_farid_simoncelli_jacobian_fields_vec4f() -> mat2x4f {
    let fields = field_rows();
    let rows = array(
            array(
                fields[0][0].xyzw,
                fields[0][1].xyzw,
                fields[0][2].xyzw,
                fields[0][3].xyzw,
                fields[0][4].xyzw,
            ),
            array(
                fields[1][0].xyzw,
                fields[1][1].xyzw,
                fields[1][2].xyzw,
                fields[1][3].xyzw,
                fields[1][4].xyzw,
            ),
            array(
                fields[2][0].xyzw,
                fields[2][1].xyzw,
                fields[2][2].xyzw,
                fields[2][3].xyzw,
                fields[2][4].xyzw,
            ),
            array(
                fields[3][0].xyzw,
                fields[3][1].xyzw,
                fields[3][2].xyzw,
                fields[3][3].xyzw,
                fields[3][4].xyzw,
            ),
            array(
                fields[4][0].xyzw,
                fields[4][1].xyzw,
                fields[4][2].xyzw,
                fields[4][3].xyzw,
                fields[4][4].xyzw,
            ),
        );
    let expected = mat2x4f(
            vec4f(1.3064956, 1.66306, 1.0, 1.0),
            vec4f(2.290765, 0.4688039, 4.0, -0.5),
        );
    return approx_eq_each_mat2x4f(
            farid_simoncelli_jacobian_vec4f(rows, vec2f(0.5, 0.25)),
            expected,
            1e-5,
            0.0,
        );
}
