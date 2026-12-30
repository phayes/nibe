// Generated from src/shaders/draw/radial_gradient_parameter.test.wesl.j2. Do not edit.
// To work out most expected values by hand, choose `t` first. Place the point
// on that circle at `centre + radius * n`, where `n` is a unit direction such
// as `(0.6, 0.8)`.
//
// If two circles reach the point, the gradient uses the larger `t`. Choose the
// trailing side, where the circle moves away from the point as `t` increases.
// Here `dot(n, centre1 - centre0) < radius0 - radius1`.
import nibe_gpu::draw::gradient::{RadialGradientParameter, radial_gradient_parameter};
import nibe_gpu::geom::segment::segment_closest_parameter_2d;
import nibe_gpu::math::complex::complex_arg;
import nibe_gpu::math::consts::frac_1_tau;
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f, approx_eq_f32};
import nibe_gpu::math::vector::distance_squared_vec2f;
import nibe_gpu::sampling::texel::repeat_uv_1d;

// About 2^-20 allows for a few rounding steps where `t` changes slowly.
const tol = 0.000001;

// Check that the point lies on a valid circle at the expected `t`. Use `tol` as
// an absolute tolerance near zero and a relative tolerance for larger values.
fn at(result: RadialGradientParameter, t: f32) -> bool {
    return result.valid && approx_eq_f32(result.t, t, tol, tol);
}

fn rejected(result: RadialGradientParameter) -> bool {
    return !result.valid && result.t == 0.0;
}

// One circle contains the other. At `t`, the centre is `(2t, t)` and the radius
// is `1 + 4t`.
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

// Swapping the circles changes each expected parameter from `t` to `1 - t`.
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

// With a shared centre, the radius must equal the point's distance from it,
// either 5 or 0. The growing radius reaches zero at `t = -0.5` and the
// shrinking radius at `t = 1.5`.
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

// A circle of radius 5 moving along the x axis sweeps out a strip. The first
// two points use directions `(-0.6, ±0.8)`. The last two lie just inside and
// just outside the edge at `y = 5`.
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

// The growing circle sweeps out a cone. Its centre is `(10t, 0)` and its radius
// is `1 + 2t`. The first two points use `n = (-0.6, 0.8)`. The last two
// straddle the upper edge at `x = 5`, where the height above the axis is
// `2 / sqrt(0.96)`, about 2.0412.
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

// The radius now shrinks from 3 to 1 as `3 - 2t`. At `x = 5` the cone has the
// same height as before.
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

// The growing cone starts at `x = -5` and the shrinking cone ends at `x = 15`.
// Reaching these points beyond the tips would require a negative radius.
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

// The centres are 5 units apart and the radii differ by 5, so the circles touch
// at `(-3, -4)`. At `t`, the centre is `(3t, 4t)` and the radius is `5 + 5t`.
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

// The gradient excludes the tangent line and the region beyond it. First check
// the contact point `(0, 0)` of a zero-radius circle and another point on its
// tangent. Then check a point beyond the previous pair's tangent in both circle
// orders.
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

// In exact arithmetic these circles touch. Rounding the decimal inputs to `f32`
// moves them slightly apart or together. Subtracting the centres can even
// reverse that change.
//
// From `(0.1, 0.2)`, the centre moves `0.5t` along `(0.6, 0.8)` in one pair and
// `(0.8, 0.6)` in the other. The radius grows as `0.1 + 0.5t`.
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

// The centre moves from the origin to `(1, 0)` as the radius grows from 0 to
// `growth`. The circle crosses the x axis at `t * (1 ± growth)`, so it reaches
// `(1, 0)` at about `t = 0.5`.
//
// For `growth < 1`, a second solution exists at `1 / (1 - growth)`. Within
// about 2^-21 of tangency the gradient keeps only the first solution. Farther
// below 1 it picks the larger one, 524288 here.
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
            // Reversing the exterior pair makes the solution near 0.5 the larger
            // one.
            at(radial_gradient_parameter(c1, c1, exterior, c0, 0.0), 0.5),
            at(radial_gradient_parameter(c1, c0, 0.0, c1, contained), 0.5),
        );
}

// Check both `t` and the radius it gives. The exact radius is positive but may
// round to zero. The documented allowance below zero is 2^-19 times the largest
// distance or radius, here the larger radius. Scale it by `abs(t)` when that
// exceeds 1.
fn at_real_circle(result: RadialGradientParameter, t: f32, radius0: f32, radius1: f32) -> bool {
    let allowance = 0.0000019073486328125 * max(radius0, radius1) * max(1.0, abs(t));
    return at(result, t) && radius0 + result.t * (radius1 - radius0) >= -allowance;
}

// Near the tip, the radius is tiny. From either centre, the point and the tip
// are almost equally far away.
//
// The first pair is within 2^-22 of touching at `(-1, 0)`. Treating it as
// tangent puts the right edge at `1 + 2t`, which reaches `p` at
// `t = -1 + 2^-13`. The second pair's right edge is at `4098 + 8197t`, so it
// reaches `q` at `t = -8195 / 8197`.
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

// The cone has its tip at the origin and edges `y = ±0.75x`. The circle has
// centre `(5 + 5t, 0)` and radius `3 + 3t`. The trailing edge crosses the x
// axis at `2 + 2t`, or `16 - 8t` when the circles swap places.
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

// The focus is only 2^-10 inside the unit circle. Towards the nearest rim, `t`
// rises from 0 to 1 over that short distance. Rounding can shift `t` by about
// 2^-14, so the midpoint check allows 0.0001.
@expects(vec4<bool>(true))
fn test_radial_gradient_focal_near_rim() -> vec4<bool> {
    let focal = vec2f(0.9990234375, 0.0);
    let crowded = radial_gradient_parameter(vec2f(0.99951171875, 0.0), focal, 0.0, vec2f(0.0), 1.0);
    return vec4(
            crowded.valid && approx_eq_abs_f32(crowded.t, 0.5, 0.0001),
            // Away from the near rim, the usual tolerance still applies with the
            // focus just 2^-16 inside and `n = (0.6, 0.8)`.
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

// The strip has half width 1 and the cone reaches about 0.5 above the axis at
// `x = 500`. Both are narrow compared with the distance along the axis.
// Subtracting nearly equal terms in `b² - a * c` could admit points about 10%
// beyond the edge.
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

// The small circle has radius 2^-14 and the other centre is 5000 units away.
// The points lie half a radius and one and a half radii from the small centre,
// perpendicular to the line of centres. Measuring from the far centre would
// round both points onto that line.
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

// Scaling the growing cone by 2^56 or 2^-56 should preserve `t`. For a radius
// that grows from 0 to 1 around a fixed centre, `t` equals the distance from
// that centre, even at 2^60 and 2^-60.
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
            // Identical circles give no unique `t`, even on the circumference.
            rejected(radial_gradient_parameter(vec2f(0.0), c, 5.0, c, 5.0)),
            rejected(radial_gradient_parameter(vec2f(1.0, 1.0), c, 5.0, c, 5.0)),
            rejected(radial_gradient_parameter(c, c, 0.0, c, 0.0)),
        );
}

// With both radii zero, the gradient paints nothing, even on the line through
// the centres.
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

// Check the highlight, the midpoint colour at `(85, 80) + 42.5 * (0.6, 0.8)`
// and the rim colour beyond the ball.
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

// The first point projects a quarter of the way along the segment. The second
// projects past its end, where clamping changes 1.5 to 1.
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

// The directions span an eighth, a quarter, half and three quarters of a turn.
// The error bound for `complex_arg` is 2.5e-4 radians, about 4e-5 turns.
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
