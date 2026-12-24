// Generated from src/shaders/sdf/gradient_extend.test.wesl.j2. Do not edit.
// Choose sampled distances and offsets whose squared lengths sum to a perfect
// square. Its root gives the distance. For the gradient, add the sampled
// distance times each unclamped slope to the offset, then divide by that root.
// Results reach 25, where an `f32` step is 1.9e-6. An absolute tolerance of
// 8e-6 allows four steps.
//
// Central differences use a step of 1/64. The truncation error is about step^2
// / 6 times the third derivative, at most about 10 here, giving error below
// 5e-4. Rounding adds less than 1e-4. Allow 1e-3 for both. Every point is more
// than one step from a change in clamped axes.
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};
import nibe_gpu::math::interpolation::trilinear_grad;
import nibe_gpu::sdf::gradient::{
    sdf_circle_grad,
    sdf_extend_grad_2d,
    sdf_extend_grad_3d,
    sdf_sphere_grad
};

const tolerance = 0.000008;
const difference_tolerance = 0.001;

// Test points beyond one, two and three faces. Distinct slopes expose any
// clamped axis kept or free axis dropped.
@expects(vec3<bool>(true))
fn test_sdf_extend_grad_regions_3d() -> vec3<bool> {
    let gradient = vec3f(0.5, 0.25, -0.75);
    return vec3(
            approx_eq_abs_vec4f(
                sdf_extend_grad_3d(vec4f(4.0, gradient), vec3f(3.0, 0.0, 0.0)),
                vec4f(5.0, 0.6, 0.2, -0.6),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_extend_grad_3d(vec4f(6.0, gradient), vec3f(2.0, 0.0, -3.0)),
                vec4f(7.0, 2.0 / 7.0, 1.5 / 7.0, -3.0 / 7.0),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_extend_grad_3d(vec4f(24.0, gradient), vec3f(-2.0, 3.0, 6.0)),
                vec4f(25.0, -0.08, 0.12, 0.24),
                tolerance,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_sdf_extend_grad_regions_2d() -> vec2<bool> {
    let gradient = vec2f(0.5, 0.25);
    return vec2(
            approx_eq_abs_vec3f(
                sdf_extend_grad_2d(vec3f(4.0, gradient), vec2f(0.0, -3.0)),
                vec3f(5.0, 0.4, -0.6),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_extend_grad_2d(vec3f(12.0, gradient), vec2f(-3.0, 4.0)),
                vec3f(13.0, -3.0 / 13.0, 4.0 / 13.0),
                tolerance,
            ),
        );
}

// Expect the exact input inside the box, including zero and negative distances.

@expects(vec4f(-0.7, 0.1, 0.2, 0.3))
fn test_sdf_extend_grad_inside_shape_3d() -> vec4f {
    return sdf_extend_grad_3d(vec4f(-0.7, 0.1, 0.2, 0.3), vec3f(0.0));
}

@expects(vec4f(0.0, 0.1, 0.2, 0.3))
fn test_sdf_extend_grad_inside_surface_3d() -> vec4f {
    return sdf_extend_grad_3d(vec4f(0.0, 0.1, 0.2, 0.3), vec3f(0.0));
}

@expects(vec3f(-0.7, 0.1, 0.2))
fn test_sdf_extend_grad_inside_shape_2d() -> vec3f {
    return sdf_extend_grad_2d(vec3f(-0.7, 0.1, 0.2), vec2f(0.0));
}

// When the shape reaches the box boundary, only the offset matters. All sampled
// slopes should drop out.
@expects(vec3<bool>(true))
fn test_sdf_extend_grad_shape_at_face() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(
                sdf_extend_grad_3d(vec4f(-2.0, 0.5, 0.25, -0.75), vec3f(3.0, 0.0, 4.0)),
                vec4f(5.0, 0.6, 0.0, 0.8),
                tolerance,
            ),
            approx_eq_abs_vec4f(
                sdf_extend_grad_3d(vec4f(0.0, 0.5, 0.25, -0.75), vec3f(0.0, -3.0, 0.0)),
                vec4f(3.0, 0.0, -1.0, 0.0),
                tolerance,
            ),
            approx_eq_abs_vec3f(
                sdf_extend_grad_2d(vec3f(-2.0, 0.5, 0.25), vec2f(3.0, 0.0)),
                vec3f(3.0, 1.0, 0.0),
                tolerance,
            ),
        );
}

// Squaring the nonzero offset 1e-30 underflows. Expect no direction.

@expects(true)
fn test_sdf_extend_grad_underflow_3d() -> bool {
    let actual = sdf_extend_grad_3d(vec4f(-1.0, 0.5, 0.25, -0.75), vec3f(1e-30, 0.0, 0.0));
    return all(actual.yzw == vec3f(0.0)) && abs(actual.x) <= 1e-29;
}

@expects(true)
fn test_sdf_extend_grad_underflow_2d() -> bool {
    let actual = sdf_extend_grad_2d(vec3f(0.0, 0.5, 0.25), vec2f(0.0, 1e-30));
    return all(actual.yz == vec2f(0.0)) && abs(actual.x) <= 1e-29;
}

// Move 1/1024 beyond a face with sampled distance 0.5. Distance grows by less
// than 1e-6. The slope along the face stays unchanged while the slope across it
// drops from 0.8 to 1/512.
@expects(true)
fn test_sdf_extend_grad_just_outside_face() -> bool {
    let actual = sdf_extend_grad_3d(vec4f(0.5, 0.8, 0.6, 0.0), vec3f(0.0009765625, 0.0, 0.0));
    return approx_eq_abs_vec4f(actual, vec4f(0.5, 0.001953125, 0.6, 0.0), 0.000003);
}

// Use exact distances to a ball inside a box with unequal side lengths.

const box_low = vec3f(-1.0, -2.0, -0.75);
const box_high = vec3f(1.5, 1.0, 0.5);
const ball_centre = vec3f(0.5, -0.5, -0.125);
const ball_radius = 0.375;

fn ball(point: vec3f) -> vec4f {
    let clamped = clamp(point, box_low, box_high);
    return sdf_extend_grad_3d(sdf_sphere_grad(clamped - ball_centre, ball_radius), point - clamped);
}

fn disc(point: vec2f) -> vec3f {
    let clamped = clamp(point, box_low.xy, box_high.xy);
    return sdf_extend_grad_2d(
            sdf_circle_grad(clamped - ball_centre.xy, ball_radius),
            point - clamped,
        );
}

fn ball_differences(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = 0.015625;
        g[k] = ball(p + e).x - ball(p + -e).x;
    }
    return g / (2.0 * 0.015625);
}

fn disc_differences(p: vec2f) -> vec2f {
    var g = vec2f(0.0);
    for(var k = 0u; k < 2u; k++) {
        var e = vec2f(0.0);
        e[k] = 0.015625;
        g[k] = disc(p + e).x - disc(p + -e).x;
    }
    return g / (2.0 * 0.015625);
}

@expects(vec4<bool>(true))
fn test_sdf_extend_grad_matches_differences_3d() -> vec4<bool> {
    let low_x = vec3f(-1.75, 0.25, 0.125);
    let high_z = vec3f(1.0, -1.25, 1.0);
    let edge = vec3f(2.25, 0.5, -1.5);
    let corner = vec3f(-1.5, 2.0, 0.875);
    return vec4(
            approx_eq_abs_vec3f(ball(low_x).yzw, ball_differences(low_x), difference_tolerance),
            approx_eq_abs_vec3f(ball(high_z).yzw, ball_differences(high_z), difference_tolerance),
            approx_eq_abs_vec3f(ball(edge).yzw, ball_differences(edge), difference_tolerance),
            approx_eq_abs_vec3f(ball(corner).yzw, ball_differences(corner), difference_tolerance),
        );
}

@expects(vec2<bool>(true))
fn test_sdf_extend_grad_matches_differences_2d() -> vec2<bool> {
    let edge = vec2f(0.25, 1.75);
    let corner = vec2f(2.0, -2.5);
    return vec2(
            approx_eq_abs_vec2f(disc(edge).yz, disc_differences(edge), difference_tolerance),
            approx_eq_abs_vec2f(disc(corner).yz, disc_differences(corner), difference_tolerance),
        );
}

// Exact samples bound the estimate between 1 / sqrt(2) times the true distance
// and the true distance. Sweep 9 points per axis beyond both sides of the box.
// Of 729 points, 3 * 5 * 3 = 45 lie inside, leaving 684 outside.
@expects(684u)
fn test_sdf_extend_grad_bounds_true_distance() -> u32 {
    var bounded = 0u;
    for(var i = 0u; i < 729u; i++) {
        let step = vec3f(vec3u(i % 9u, i / 9u % 9u, i / 81u));
        let point = box_low - 1.5 + step / 8.0 * (box_high - box_low + 3.0);
        if all(point >= box_low) && all(point <= box_high) {
            continue;
        }
        let truth = sdf_sphere_grad(point - ball_centre, ball_radius).x;
        let distance = ball(point).x;
        let is_bound = distance <= truth + 0.000002 && distance >= 0.7071 * truth;
        bounded += u32(is_bound);
    }
    return bounded;
}

// Expect exact distance when the nearest point lies on the box surface level
// with the clamped point. Use the single point (1.5, -1, 0) on the high x face,
// displaced by 1.5 along x and 2 along y.
@expects(true)
fn test_sdf_extend_grad_reaches_true_distance() -> bool {
    let shape = vec3f(1.5, -1.0, 0.0);
    let point = vec3f(3.0, 1.0, 0.0);
    let clamped = clamp(point, box_low, box_high);
    let actual = sdf_extend_grad_3d(sdf_sphere_grad(clamped - shape, 0.0), point - clamped);
    return approx_eq_abs_vec4f(actual, vec4f(2.5, 0.6, 0.8, 0.0), tolerance);
}

// Give each axis different spacing and align the cell's far x face with the box
// boundary.
fn cell(point: vec3f) -> vec4f {
    let spacing = vec3f(0.5, 2.0, 0.25);
    let clamped = clamp(point, vec3f(0.0), spacing);
    let sample = trilinear_grad(
            2.0,
            2.1,
            3.2,
            3.55,
            2.125,
            2.225,
            3.325,
            3.675,
            clamped / spacing,
            spacing,
        );
    return sdf_extend_grad_3d(sample, point - clamped);
}

fn cell_differences(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = 0.015625;
        g[k] = cell(p + e).x - cell(p + -e).x;
    }
    return g / (2.0 * 0.015625);
}

// At the face centre expect distance 2.8875 and slopes 0.725 along y and 0.5
// along z.
@expects(vec2<bool>(true))
fn test_sdf_extend_grad_unequal_spacing() -> vec2<bool> {
    let point = vec3f(2.0, 1.0, 0.125);
    let actual = cell(point);
    // Divide (1.5, 2.8875 * 0.725, 2.8875 * 0.5) by the distance sqrt(2.8875^2
    // + 1.5^2) = 3.2538679.
    return vec2(
            approx_eq_abs_vec4f(
                actual,
                vec4f(3.2538679, 0.4609898, 0.6433689, 0.4437027),
                tolerance,
            ),
            approx_eq_abs_vec3f(actual.yzw, cell_differences(point), difference_tolerance),
        );
}

// Centre a ball of radius 0.5 one unit behind `x = 0` with samples 1 apart. The
// four face samples opposite the centre equal `sqrt(1.5) - 0.5`. Interpolation
// gives 0.7247449 where the true distance is 0.5. Starting there, the extension
// exceeds the true 0.75 a quarter unit out but falls below the true 1.5 one
// unit out.
@expects(vec3<bool>(true))
fn test_sdf_extend_grad_interpolated_ball() -> vec3<bool> {
    let face = sqrt(1.5) - 0.5;
    let behind = sqrt(0.5) - 0.5;
    let sample = trilinear_grad(
            behind,
            face,
            behind,
            face,
            behind,
            face,
            behind,
            face,
            vec3f(1.0, 0.5, 0.5),
            vec3f(1.0),
        );
    let distances = vec3f(
            sdf_extend_grad_3d(sample, vec3f(0.0)).x,
            sdf_extend_grad_3d(sample, vec3f(0.25, 0.0, 0.0)).x,
            sdf_extend_grad_3d(sample, vec3f(1.0, 0.0, 0.0)).x,
        );
    return abs(distances - vec3f(0.7247449, 0.7666519, 1.2350122)) <= vec3f(0.000001);
}
