// Generated from src/shaders/draw/radial_gradient_parameter.test.wesl.j2. Do not edit.
// Expected values are worked out by hand. Most points are built to lie on the
// circle at a chosen `t`: its centre plus its radius times a unit vector `n`,
// such as (0.6, 0.8). When two circles pass through the point, `n` is chosen so
// that `t` is the larger. The point is then at the trailing side of the circle,
// where the circle moves away from it: `dot(n, centre1 - centre0)` is less than
// `radius0 - radius1`.
import nibe_gpu::draw::gradient::{RadialGradientParameter, radial_gradient_parameter};
import nibe_gpu::geom::segment::segment_closest_parameter_2d;
import nibe_gpu::math::complex::complex_arg;
import nibe_gpu::math::consts::frac_1_tau;
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f, approx_eq_f32};
import nibe_gpu::math::vector::distance_squared_vec2f;
import nibe_gpu::sampling::texel::repeat_uv_1d;

// About 2^-20, a few rounding steps for points where `t` changes slowly.
const tol = 0.000001;

// Whether the gradient reaches the point at `t`, within `tol` or a relative
// `tol` for larger values.
fn at(result: RadialGradientParameter, t: f32) -> bool {
    return result.valid && approx_eq_f32(result.t, t, tol, tol);
}

fn rejected(result: RadialGradientParameter) -> bool {
    return !result.valid && result.t == 0.0;
}

// One circle inside the other. The circle at `t` has centre (2t, t) and radius 1 + 4t.
@expects(vec4<bool>(true))
fn test_radial_gradient_contained() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(2.0, 1.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(2.8, 2.9), c0, 1.0, c1, 5.0), 0.5),
            at(radial_gradient_parameter(vec2f(-2.0, 4.0), c0, 1.0, c1, 5.0), 1.0),
            at(radial_gradient_parameter(vec2f(9.4, -5.2), c0, 1.0, c1, 5.0), 2.0),
            at(radial_gradient_parameter(vec2f(-0.55, 0.275), c0, 1.0, c1, 5.0), -0.125),
        );
}

// The same circles in the opposite order.
@expects(vec4<bool>(true))
fn test_radial_gradient_contained_shrinking() -> vec4<bool> {
    let c0 = vec2f(2.0, 1.0);
    let c1 = vec2f(0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(2.8, 2.9), c0, 5.0, c1, 1.0), 0.5),
            at(radial_gradient_parameter(vec2f(-2.0, 4.0), c0, 5.0, c1, 1.0), 0.0),
            at(radial_gradient_parameter(vec2f(9.4, -5.2), c0, 5.0, c1, 1.0), -1.0),
            at(radial_gradient_parameter(vec2f(-0.55, 0.275), c0, 5.0, c1, 1.0), 1.125),
        );
}

// Points at distance 5 and 0 from the shared centre. The radius reaches zero at
// `t = -0.5` when it grows, and at `t = 1.5` when it shrinks.
@expects(vec4<bool>(true))
fn test_radial_gradient_concentric() -> vec4<bool> {
    let c = vec2f(3.0, -2.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(6.0, 2.0), c, 2.0, c, 6.0), 0.75),
            at(radial_gradient_parameter(c, c, 2.0, c, 6.0), -0.5),
            at(radial_gradient_parameter(vec2f(0.0, 2.0), c, 6.0, c, 2.0), 0.25),
            at(radial_gradient_parameter(c, c, 6.0, c, 2.0), 1.5),
        );
}

// A strip of half-width 5 along the x axis, with `n` = (-0.6, 0.8), and points
// just inside and outside its edge.
@expects(vec4<bool>(true))
fn test_radial_gradient_equal_radii() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(8.0, 0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(1.0, 4.0), c0, 5.0, c1, 5.0), 0.5),
            at(radial_gradient_parameter(vec2f(-19.0, -4.0), c0, 5.0, c1, 5.0), -2.0),
            radial_gradient_parameter(vec2f(1.0, 4.999), c0, 5.0, c1, 5.0).valid,
            rejected(radial_gradient_parameter(vec2f(1.0, 5.001), c0, 5.0, c1, 5.0)),
        );
}

// A cone along the x axis. The circle at `t` has centre (10t, 0), radius
// 1 + 2t and `n` = (-0.6, 0.8). At x = 5 the cone's half-height is
// 2 / sqrt(0.96) = 2.0412.
@expects(vec4<bool>(true))
fn test_radial_gradient_cone_growing() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(10.0, 0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(3.8, 1.6), c0, 1.0, c1, 3.0), 0.5),
            at(radial_gradient_parameter(vec2f(-2.8, 0.4), c0, 1.0, c1, 3.0), -0.25),
            radial_gradient_parameter(vec2f(5.0, 2.041), c0, 1.0, c1, 3.0).valid,
            rejected(radial_gradient_parameter(vec2f(5.0, 2.0414), c0, 1.0, c1, 3.0)),
        );
}

// The radius shrinks from 3 to 1 instead: it is 3 - 2t.
@expects(vec4<bool>(true))
fn test_radial_gradient_cone_shrinking() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(10.0, 0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(3.8, 1.6), c0, 3.0, c1, 1.0), 0.5),
            at(radial_gradient_parameter(vec2f(12.2, 0.4), c0, 3.0, c1, 1.0), 1.25),
            radial_gradient_parameter(vec2f(5.0, 2.041), c0, 3.0, c1, 1.0).valid,
            rejected(radial_gradient_parameter(vec2f(5.0, 2.0414), c0, 3.0, c1, 1.0)),
        );
}

// The tips of the two cones above are at x = -5 and x = 15. Past the tip, only
// circles of negative radius pass through a point.
@expects(vec4<bool>(true))
fn test_radial_gradient_behind_cone_tip() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(10.0, 0.0);
    return vec4(
            rejected(radial_gradient_parameter(vec2f(-5.5, 0.0), c0, 1.0, c1, 3.0)),
            rejected(radial_gradient_parameter(vec2f(-20.0, 1.0), c0, 1.0, c1, 3.0)),
            rejected(radial_gradient_parameter(vec2f(15.5, 0.0), c0, 3.0, c1, 1.0)),
            rejected(radial_gradient_parameter(vec2f(30.0, 1.0), c0, 3.0, c1, 1.0)),
        );
}

// Centres 5 apart and radii that differ by 5, so the circles touch at (-3, -4).
// The circle at `t` has centre (3t, 4t) and radius 5 + 5t.
@expects(vec4<bool>(true))
fn test_radial_gradient_tangent() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(3.0, 4.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(7.5, -2.5), c0, 5.0, c1, 10.0), 0.5),
            at(radial_gradient_parameter(vec2f(-9.0, 8.0), c0, 5.0, c1, 10.0), 2.0),
            at(radial_gradient_parameter(vec2f(7.5, -2.5), c1, 10.0, c0, 5.0), 0.5),
            at(radial_gradient_parameter(vec2f(-9.0, 8.0), c1, 10.0, c0, 5.0), -1.0),
        );
}

// The touching point (0, 0) of a zero-radius circle and another point of the
// tangent line there, then points past the line for both orders of the circles
// above.
@expects(vec4<bool>(true))
fn test_radial_gradient_beyond_tangent_line() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(3.0, 4.0);
    return vec4(
            rejected(radial_gradient_parameter(c0, c0, 0.0, c1, 5.0)),
            rejected(radial_gradient_parameter(vec2f(4.0, -3.0), c0, 0.0, c1, 5.0)),
            rejected(radial_gradient_parameter(vec2f(-3.5, -4.0), c0, 5.0, c1, 10.0)),
            rejected(radial_gradient_parameter(vec2f(-3.5, -4.0), c1, 10.0, c0, 5.0)),
        );
}

// Circles meant to touch, whose decimal coordinates and radii are not exact in
// `f32`, so the stored pairs miss tangency slightly. Subtracting the centres
// rounds again and can even change which side of tangency a pair is on. The
// circle at `t` has radius 0.1 + 0.5t; its centre starts at (0.1, 0.2) and moves
// by 0.5t along (0.6, 0.8), then along (0.8, 0.6).
@expects(vec4<bool>(true))
fn test_radial_gradient_rounded_tangent() -> vec4<bool> {
    let c0 = vec2f(0.1, 0.2);
    let steep = vec2f(0.4, 0.6);
    let shallow = vec2f(0.5, 0.5);
    return vec4(
            at(radial_gradient_parameter(vec2f(0.6, 0.4), c0, 0.1, steep, 0.6), 0.5),
            at(radial_gradient_parameter(vec2f(0.6, 0.4), steep, 0.6, c0, 0.1), 0.5),
            at(radial_gradient_parameter(vec2f(0.65, 0.35), c0, 0.1, shallow, 0.6), 0.5),
            at(radial_gradient_parameter(vec2f(0.65, 0.35), shallow, 0.6, c0, 0.1), 0.5),
        );
}

// Circles of radius 0 at the origin and `growth` at (1, 0), just off tangency.
// The circle at `t` crosses the x axis at `t (1 + growth)` and `t (1 - growth)`.
// So (1, 0) is on the circle at about 0.5. If `growth` is below 1, neither circle
// contains the other, and it is also on the one at `1 / (1 - growth)`. A pair
// within 2^-21 of tangency has only the first, and one farther off has both.
@expects(vec4<bool>(true))
fn test_radial_gradient_tangent_threshold() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let c1 = vec2f(1.0, 0.0);
    // 1 - 2^-22, 1 - 2^-19 and 1 + 2^-19.
    let within = 0.9999997615814208984375;
    let exterior = 0.9999980926513671875;
    let contained = 1.0000019073486328125;
    let far = radial_gradient_parameter(c1, c0, 0.0, c1, exterior);
    return vec4(
            at(radial_gradient_parameter(c1, c0, 0.0, c1, within), 0.5),
            far.valid && approx_eq_f32(far.t, 524288.0, 0.0, 0.00001),
            // In the opposite order, 0.5 is the largest `t` of the exterior pair.
            at(radial_gradient_parameter(c1, c1, exterior, c0, 0.0), 0.5),
            at(radial_gradient_parameter(c1, c0, 0.0, c1, contained), 0.5),
        );
}

// Whether the result is `t`, and the radius there is below zero by no more than
// the documented 2^-19 of the largest distance or radius, times `|t|` beyond the
// ends. Here that size is the larger radius. The exact radius is positive, but
// rounding in this check can make it zero.
fn at_real_circle(result: RadialGradientParameter, t: f32, radius0: f32, radius1: f32) -> bool {
    let allowance = 0.0000019073486328125 * max(radius0, radius1) * max(1.0, abs(t));
    return at(result, t) && radius0 + result.t * (radius1 - radius0) >= -allowance;
}

// Points beside the tip, where the circles have almost no radius. Seen from
// either circle, the point and the tip are nearly the same distance away.
//
// The first pair is within 2^-22 of touching at (-1, 0). As if touching, the
// right edge of the circle at `t` is `1 + 2t`, which is the point's x at
// `t = -1 + 2^-13`. In the second pair the right edge is `4098 + 8197t`, so
// `t = -8195 / 8197`.
@expects(vec4<bool>(true))
fn test_radial_gradient_beside_contact_point() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let p = vec2f(-0.999755859375, 0.0);
    let r1 = 1.9999997615814208984375;
    let q = vec2f(-4097.0, 0.0);
    let c1 = vec2f(4098.0, 0.0);
    return vec4(
            at_real_circle(
                radial_gradient_parameter(p, c0, 1.0, vec2f(1.0, 0.0), r1),
                -0.9998779296875,
                1.0,
                r1,
            ),
            at_real_circle(
                radial_gradient_parameter(p, vec2f(1.0, 0.0), r1, c0, 1.0),
                1.9998779296875,
                r1,
                1.0,
            ),
            at_real_circle(
                radial_gradient_parameter(q, c0, 4098.0, c1, 8197.0),
                -0.99975600829571794,
                4098.0,
                8197.0,
            ),
            at_real_circle(
                radial_gradient_parameter(q, c1, 8197.0, c0, 4098.0),
                1.99975600829571794,
                8197.0,
                4098.0,
            ),
        );
}

// A cone with its tip at (0, 0), whose edges are the lines y = ±0.75x. The circle
// at `t` has centre (5 + 5t, 0) and radius 3 + 3t. Its trailing edge on the x axis
// is 2 + 2t. In the opposite order, that edge is 16 - 8t.
@expects(vec4<bool>(true))
fn test_radial_gradient_steep_cone() -> vec4<bool> {
    let c0 = vec2f(5.0, 0.0);
    let c1 = vec2f(10.0, 0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(20.0, 0.0), c0, 3.0, c1, 6.0), 9.0),
            at(radial_gradient_parameter(vec2f(20.0, 0.0), c1, 6.0, c0, 3.0), -0.5),
            radial_gradient_parameter(vec2f(20.0, 14.999), c0, 3.0, c1, 6.0).valid,
            rejected(radial_gradient_parameter(vec2f(20.0, 15.001), c0, 3.0, c1, 6.0)),
        );
}

// A focal point 2^-10 inside the rim of the unit circle. Between the focal point
// and the near rim, `t` goes from 0 to 1 over that distance, so rounding moves it
// by about 2^-14.
@expects(vec4<bool>(true))
fn test_radial_gradient_focal_near_rim() -> vec4<bool> {
    let focal = vec2f(0.9990234375, 0.0);
    let crowded = radial_gradient_parameter(vec2f(0.99951171875, 0.0), focal, 0.0, vec2f(0.0), 1.0);
    return vec4(
            crowded.valid && approx_eq_abs_f32(crowded.t, 0.5, 0.0001),
            // Away from the near rim, `t` stays accurate however close the focal point
            // is: here 2^-16 inside, with `n` = (0.6, 0.8).
            at(
                radial_gradient_parameter(
                    vec2f(0.79999237060546875, 0.4),
                    vec2f(0.9999847412109375, 0.0),
                    0.0,
                    vec2f(0.0),
                    1.0,
                ),
                0.5,
            ),
            // The focal point itself.
            at(radial_gradient_parameter(focal, focal, 0.0, vec2f(0.0), 1.0), 0.0),
            at(radial_gradient_parameter(focal, vec2f(0.0), 1.0, focal, 0.0), 1.0),
        );
}

// A strip of half-width 1 far from its circles, and a cone of half-height 0.5 at
// x = 500. The width is tiny compared with the distance along the axis, so a
// discriminant from `b² - a c` would accept points about 10% outside the edge.
@expects(vec4<bool>(true))
fn test_radial_gradient_thin_strip_and_cone() -> vec4<bool> {
    let c0 = vec2f(0.0);
    let strip = vec2f(100.0, 0.0);
    let cone = vec2f(1000.0, 0.0);
    return vec4(
            at(radial_gradient_parameter(vec2f(999.2, 0.6), c0, 1.0, strip, 1.0), 10.0),
            rejected(radial_gradient_parameter(vec2f(1000.0, 1.001), c0, 1.0, strip, 1.0)),
            radial_gradient_parameter(vec2f(500.0, 0.4995), c0, 0.0, cone, 1.0).valid,
            rejected(radial_gradient_parameter(vec2f(500.0, 0.5005), c0, 0.0, cone, 1.0)),
        );
}

// Points beside a circle of radius 2^-14, whose partner is 5000 away. They lie
// across the axis at 0.5 and 1.5 radii from the centre. Subtracting the far
// centre would round both onto the axis.
@expects(vec4<bool>(true))
fn test_radial_gradient_beside_small_circle() -> vec4<bool> {
    let small = 0.00006103515625;
    let far = vec2f(3000.0, 4000.0);
    let inside = 0.5 * small * vec2f(-0.8, 0.6);
    let outside = 1.5 * small * vec2f(-0.8, 0.6);
    return vec4(
            at(radial_gradient_parameter(inside, vec2f(0.0), small, far, 1.0), 0.0),
            rejected(radial_gradient_parameter(outside, vec2f(0.0), small, far, 1.0)),
            at(radial_gradient_parameter(inside, far, 1.0, vec2f(0.0), small), 1.0),
            rejected(radial_gradient_parameter(outside, far, 1.0, vec2f(0.0), small)),
        );
}

// The growing cone at 2^56 and 2^-56 times its size, then a point 2^60 away from
// unit circles and one 2^-60 away from the centre.
@expects(vec4<bool>(true))
fn test_radial_gradient_extreme_scales() -> vec4<bool> {
    let large = 72057594037927936.0;
    let small = 1.3877787807814457e-17;
    let farthest = radial_gradient_parameter(
            vec2f(1152921504606846976.0, 0.0),
            vec2f(0.0),
            0.0,
            vec2f(0.0),
            1.0,
        );
    let nearest = radial_gradient_parameter(
            vec2f(0.0, 8.6736173798840355e-19),
            vec2f(0.0),
            0.0,
            vec2f(0.0),
            1.0,
        );
    return vec4(
            at(
                radial_gradient_parameter(
                    large * vec2f(3.8, 1.6),
                    vec2f(0.0),
                    large,
                    large * vec2f(10.0, 0.0),
                    3.0 * large,
                ),
                0.5,
            ),
            at(
                radial_gradient_parameter(
                    small * vec2f(3.8, 1.6),
                    vec2f(0.0),
                    small,
                    small * vec2f(10.0, 0.0),
                    3.0 * small,
                ),
                0.5,
            ),
            farthest.valid && approx_eq_f32(farthest.t, 1152921504606846976.0, 0.0, tol),
            nearest.valid && approx_eq_f32(nearest.t, 8.6736173798840355e-19, 0.0, tol),
        );
}

@expects(vec3<bool>(true))
fn test_radial_gradient_same_circle_twice() -> vec3<bool> {
    let c = vec2f(3.0, 4.0);
    return vec3(
            // On the circle, and off it.
            rejected(radial_gradient_parameter(vec2f(0.0), c, 5.0, c, 5.0)),
            rejected(radial_gradient_parameter(vec2f(1.0, 1.0), c, 5.0, c, 5.0)),
            rejected(radial_gradient_parameter(c, c, 0.0, c, 0.0)),
        );
}

// Every circle has zero radius, so canvas paints nothing, even on the line
// through the centres.
@expects(vec2<bool>(true))
fn test_radial_gradient_zero_radii() -> vec2<bool> {
    let c0 = vec2f(1.0, 2.0);
    let c1 = vec2f(9.0, 2.0);
    return vec2(
            rejected(radial_gradient_parameter(vec2f(3.0, 2.0), c0, 0.0, c1, 0.0)),
            rejected(radial_gradient_parameter(vec2f(3.0, 2.125), c0, 0.0, c1, 0.0)),
        );
}

// The module examples.

fn ball_colour(point: vec2f) -> vec4f {
    let gradient = radial_gradient_parameter(point, vec2f(70.0, 60.0), 5.0, vec2f(100.0), 80.0);
    if !gradient.valid {
        return vec4f();
    }
    let light = vec4f(1.0, 0.9, 0.7, 1.0);
    let dark = vec4f(0.4, 0.05, 0.0, 1.0);
    return mix(light, dark, saturate(gradient.t));
}

fn linear_parameter(point: vec2f, start: vec2f, end: vec2f) -> f32 {
    return segment_closest_parameter_2d(point, start, end);
}

fn unclamped_linear_parameter(point: vec2f, start: vec2f, end: vec2f) -> f32 {
    return dot(point - start, end - start) / distance_squared_vec2f(start, end);
}

fn conic_parameter(point: vec2f, centre: vec2f) -> f32 {
    return repeat_uv_1d(complex_arg(point - centre) * frac_1_tau);
}

// The highlight, halfway to the rim at (85, 80) + 42.5 n, and outside the ball.
@expects(vec3<bool>(true))
fn test_module_example_ball() -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec4f(ball_colour(vec2f(70.0, 60.0)), vec4f(1.0, 0.9, 0.7, 1.0), tol),
            approx_eq_abs_vec4f(
                ball_colour(vec2f(110.5, 114.0)),
                vec4f(0.7, 0.475, 0.35, 1.0),
                tol,
            ),
            approx_eq_abs_vec4f(ball_colour(vec2f(300.0, 0.0)), vec4f(0.4, 0.05, 0.0, 1.0), tol),
        );
}

// A point beside the line, a quarter of the way along it, and one past its end.
@expects(vec4<bool>(true))
fn test_module_example_linear() -> vec4<bool> {
    let start = vec2f(1.0, 1.0);
    let end = vec2f(5.0, 5.0);
    return vec4(
            approx_eq_abs_f32(linear_parameter(vec2f(3.0, 1.0), start, end), 0.25, tol),
            approx_eq_abs_f32(unclamped_linear_parameter(vec2f(3.0, 1.0), start, end), 0.25, tol),
            linear_parameter(vec2f(7.0, 7.0), start, end) == 1.0,
            approx_eq_abs_f32(unclamped_linear_parameter(vec2f(7.0, 7.0), start, end), 1.5, tol),
        );
}

// An eighth, a quarter, half and three quarters of a turn. `complex_arg` is
// within 2.5e-4 radians, or 4e-5 turns.
@expects(vec4<bool>(true))
fn test_module_example_conic() -> vec4<bool> {
    let centre = vec2f(2.0, 3.0);
    return vec4(
            approx_eq_abs_f32(conic_parameter(centre + vec2f(1.0, 1.0), centre), 0.125, 0.00004),
            approx_eq_abs_f32(conic_parameter(centre + vec2f(0.0, 2.0), centre), 0.25, 0.00004),
            approx_eq_abs_f32(conic_parameter(centre + vec2f(-2.0, 0.0), centre), 0.5, 0.00004),
            approx_eq_abs_f32(conic_parameter(centre + vec2f(0.0, -2.0), centre), 0.75, 0.00004),
        );
}
