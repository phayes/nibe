// Generated from src/shaders/sdf/gradient_extend.test.wesl.j2. Do not edit.
// Hand calculations use a sampled distance and offset whose squares sum to a
// perfect square: the root is the distance, and the gradient is the offset, plus
// the sampled distance times the sampled gradient on each axis that wasn't
// clamped, divided by that root. Results are at most 25, where one `f32` step is
// 1.9e-6, so an absolute tolerance of 8e-6 allows four.
//
// Central differences use a step of 1/64. Their truncation error is about
// step^2 / 6 times the third derivative of the distance, which is at most about
// 10 at the points chosen, giving an error below 5e-4. Rounding adds less than
// 1e-4. A tolerance of 1e-3 covers both. Every point is further than the step
// from where the set of clamped axes changes.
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

// Outside one, two and three faces. The sampled gradient differs on every axis,
// so keeping a clamped axis or dropping a free one changes the result.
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

// Inside the box, the sample comes back exactly, even when it is negative or
// zero.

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

// Where the shape reaches the box's surface, only the offset counts, and the
// sampled gradient has no effect on any axis.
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

// An offset of 1e-30 is nonzero, but its square underflows, so no direction can
// be found for it.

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

// 1/1024 outside a face, where the sampled distance is 0.5, the distance has
// grown by less than 1e-6. The slope along the face carries over and the slope
// across it has dropped from 0.8 to 1/512.
@expects(true)
fn test_sdf_extend_grad_just_outside_face() -> bool {
    let actual = sdf_extend_grad_3d(vec4f(0.5, 0.8, 0.6, 0.0), vec3f(0.0009765625, 0.0, 0.0));
    return approx_eq_abs_vec4f(actual, vec4f(0.5, 0.001953125, 0.6, 0.0), 0.000003);
}

// A ball sampled exactly in a box with unequal sides.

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

// With exact samples, the distance is from 1 / sqrt(2) of the true distance up
// to the true distance. Check 9 points per axis from beyond one side of the box
// to beyond the other. Of the 729 points, 3 * 5 * 3 = 45 are inside it, which
// leaves 684 to count.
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

// The true distance is reached when the nearest part of the shape is on the box's
// surface, level with the clamped point. Here the shape is the single point
// (1.5, -1, 0) on the high x face, 1.5 away along x and 2 along y.
@expects(true)
fn test_sdf_extend_grad_reaches_true_distance() -> bool {
    let shape = vec3f(1.5, -1.0, 0.0);
    let point = vec3f(3.0, 1.0, 0.0);
    let clamped = clamp(point, box_low, box_high);
    let actual = sdf_extend_grad_3d(sdf_sphere_grad(clamped - shape, 0.0), point - clamped);
    return approx_eq_abs_vec4f(actual, vec4f(2.5, 0.6, 0.8, 0.0), tolerance);
}

// One grid cell with a different spacing on each axis, whose far x face is on the
// box's surface.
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

// In the middle of that face the sample is 2.8875, with slopes of 0.725 along y
// and 0.5 along z.
@expects(vec2<bool>(true))
fn test_sdf_extend_grad_unequal_spacing() -> vec2<bool> {
    let point = vec3f(2.0, 1.0, 0.125);
    let actual = cell(point);
    // sqrt(2.8875^2 + 1.5^2) = 3.2538679, and each component is
    // (1.5, 2.8875 * 0.725, 2.8875 * 0.5) over it.
    return vec2(
            approx_eq_abs_vec4f(
                actual,
                vec4f(3.2538679, 0.4609898, 0.6433689, 0.4437027),
                tolerance,
            ),
            approx_eq_abs_vec3f(actual.yzw, cell_differences(point), difference_tolerance),
        );
}

// A ball of radius 0.5 centred 1 behind the face `x = 0`, on a grid with samples
// 1 apart. Opposite the centre, the four samples on the face are all
// `sqrt(1.5) - 0.5`, so interpolation reads 0.7247449 where the distance is 0.5.
// The extended distance starts from that value. It is above the true distance
// of 0.75 a quarter of the way out, and below the true 1.5 one unit out.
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
