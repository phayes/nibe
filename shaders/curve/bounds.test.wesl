// Generated from src/shaders/curve/bounds.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::{
    CubicBezier_vec2f,
    QuadraticBezier_vec2f,
    cubic_bezier_point_vec2f,
    quadratic_bezier_point_vec2f
};
import nibe_gpu::curve::bounds::{cubic_bezier_bounds_2d, quadratic_bezier_bounds_2d};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::bezier::{
    CubicBezier_vec3f,
    QuadraticBezier_vec3f,
    cubic_bezier_point_vec3f,
    quadratic_bezier_point_vec3f
};
import nibe_gpu::curve::bounds::{cubic_bezier_bounds_3d, quadratic_bezier_bounds_3d};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::geom::box::box_pad_3d;
import nibe_gpu::hash::integer::pcg3d;

// A few ULP of the control-point components, which are at most 9.
const tol = 0.000002;

@expects(vec4<bool>(true))
fn test_quadratic_bezier_bounds_2d() -> vec4<bool> {
    // x: 0, 4, 2 turns at t = 2/3, reaching 8/3. y: 1, 2, 5 never turns back.
    // z: 1, -3, 1 turns at t = 1/2, reaching -1.
    let box = quadratic_bezier_bounds_2d(
            QuadraticBezier_vec2f(vec2f(0.0, 1.0), vec2f(4.0, 2.0), vec2f(2.0, 5.0)),
        );
    // Coincident points.
    let p = vec2f(3.0, -7.0);
    let single = quadratic_bezier_bounds_2d(QuadraticBezier_vec2f(p, p, p));
    return vec4(
            approx_eq_abs_vec2f(box.low, vec2f(0.0, 1.0), tol),
            approx_eq_abs_vec2f(box.high, vec2f(2.6666667, 5.0), tol),
            approx_eq_abs_vec2f(single.low, p, tol),
            approx_eq_abs_vec2f(single.high, p, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_bounds_2d() -> vec4<bool> {
    // x: 0, 8, -9, -1 has derivative 3 (8, -17, 8), zero at t = 1/5 and 4/5, where
    // x is 2.2 and -3.2.
    // y: 0, 1, 2, 3 is a straight ramp.
    // z: 0, -4, -4, 0 has derivative 3 (-4, 0, 4), zero at t = 1/2 only, where
    // z is -3.
    let box = cubic_bezier_bounds_2d(
            CubicBezier_vec2f(vec2f(0.0, 0.0), vec2f(8.0, 1.0), vec2f(-9.0, 2.0), vec2f(-1.0, 3.0)),
        );
    // x: 0, 1, 1, 2 always increases, though its middle leg is zero. y: 0, 1, 0, 1 has a double zero at t = 1/2. z: 2, 2, 2, -1
    // starts at rest.
    let monotone = cubic_bezier_bounds_2d(
            CubicBezier_vec2f(vec2f(0.0, 0.0), vec2f(1.0, 1.0), vec2f(1.0, 0.0), vec2f(2.0, 1.0)),
        );
    return vec4(
            approx_eq_abs_vec2f(box.low, vec2f(-3.2, 0.0), tol),
            approx_eq_abs_vec2f(box.high, vec2f(2.2, 3.0), tol),
            approx_eq_abs_vec2f(monotone.low, vec2f(0.0, 0.0), tol),
            approx_eq_abs_vec2f(monotone.high, vec2f(2.0, 1.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_bounds_from_rest_2d() -> vec2<bool> {
    // The derivative is zero at an end and also inside. x: 0, 0, -9, 0 is
    // -27 (1 - t) t², which reaches -4 at t = 2/3. y is its negative, and z is x in
    // reverse, turning at t = 1/3.
    let box = cubic_bezier_bounds_2d(
            CubicBezier_vec2f(vec2f(0.0, 0.0), vec2f(0.0, 0.0), vec2f(-9.0, 9.0), vec2f(0.0, 0.0)),
        );
    return vec2(
            approx_eq_abs_vec2f(box.low, vec2f(-4.0, 0.0), tol),
            approx_eq_abs_vec2f(box.high, vec2f(0.0, 4.0), tol),
        );
}

@expects(vec4<bool>(true))
fn test_quadratic_bezier_bounds_3d() -> vec4<bool> {
    // x: 0, 4, 2 turns at t = 2/3, reaching 8/3. y: 1, 2, 5 never turns back.
    // z: 1, -3, 1 turns at t = 1/2, reaching -1.
    let box = quadratic_bezier_bounds_3d(
            QuadraticBezier_vec3f(
                vec3f(0.0, 1.0, 1.0),
                vec3f(4.0, 2.0, -3.0),
                vec3f(2.0, 5.0, 1.0),
            ),
        );
    // Coincident points.
    let p = vec3f(3.0, -7.0, 5.0);
    let single = quadratic_bezier_bounds_3d(QuadraticBezier_vec3f(p, p, p));
    return vec4(
            approx_eq_abs_vec3f(box.low, vec3f(0.0, 1.0, -1.0), tol),
            approx_eq_abs_vec3f(box.high, vec3f(2.6666667, 5.0, 1.0), tol),
            approx_eq_abs_vec3f(single.low, p, tol),
            approx_eq_abs_vec3f(single.high, p, tol),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bezier_bounds_3d() -> vec4<bool> {
    // x: 0, 8, -9, -1 has derivative 3 (8, -17, 8), zero at t = 1/5 and 4/5, where
    // x is 2.2 and -3.2.
    // y: 0, 1, 2, 3 is a straight ramp.
    // z: 0, -4, -4, 0 has derivative 3 (-4, 0, 4), zero at t = 1/2 only, where
    // z is -3.
    let box = cubic_bezier_bounds_3d(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 0.0),
                vec3f(8.0, 1.0, -4.0),
                vec3f(-9.0, 2.0, -4.0),
                vec3f(-1.0, 3.0, 0.0),
            ),
        );
    // x: 0, 1, 1, 2 always increases, though its middle leg is zero. y: 0, 1, 0, 1 has a double zero at t = 1/2. z: 2, 2, 2, -1
    // starts at rest.
    let monotone = cubic_bezier_bounds_3d(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 2.0),
                vec3f(1.0, 1.0, 2.0),
                vec3f(1.0, 0.0, 2.0),
                vec3f(2.0, 1.0, -1.0),
            ),
        );
    return vec4(
            approx_eq_abs_vec3f(box.low, vec3f(-3.2, 0.0, -3.0), tol),
            approx_eq_abs_vec3f(box.high, vec3f(2.2, 3.0, 0.0), tol),
            approx_eq_abs_vec3f(monotone.low, vec3f(0.0, 0.0, -1.0), tol),
            approx_eq_abs_vec3f(monotone.high, vec3f(2.0, 1.0, 2.0), tol),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_bounds_from_rest_3d() -> vec2<bool> {
    // The derivative is zero at an end and also inside. x: 0, 0, -9, 0 is
    // -27 (1 - t) t², which reaches -4 at t = 2/3. y is its negative, and z is x in
    // reverse, turning at t = 1/3.
    let box = cubic_bezier_bounds_3d(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 0.0),
                vec3f(0.0, 0.0, -9.0),
                vec3f(-9.0, 9.0, 0.0),
                vec3f(0.0, 0.0, 0.0),
            ),
        );
    return vec2(
            approx_eq_abs_vec3f(box.low, vec3f(-4.0, 0.0, -4.0), tol),
            approx_eq_abs_vec3f(box.high, vec3f(0.0, 4.0, 0.0), tol),
        );
}

// Control point `i` of a pseudorandom curve numbered `n`. Components lie in
// [-1, 1], or on a coarse grid in [-1.5, 1.5] for a quarter of the curves, which
// often makes coordinates coincide. The offset moves the curve away from zero.
fn control_point(n: u32, i: u32) -> vec3f {
    let bits = pcg3d(vec3u(n, i, 11u));
    let smooth_point = vec3f(bits >> vec3u(8u)) / 8388608.0 - 1.0;
    let grid_point = vec3f((bits >> vec3u(16u)) & vec3u(3u)) - 1.5;
    return select(smooth_point, grid_point, n % 4u == 0u) + vec3f(0.0, 5.0, -80.0) * f32(n % 3u);
}

@expects(vec2<bool>(true))
fn test_quadratic_bezier_bounds_contain_and_touch(lane: u32) -> vec2<bool> {
    let curve = QuadraticBezier_vec3f(
            control_point(lane, 0u),
            control_point(lane, 1u),
            control_point(lane, 2u),
        );
    let box = quadratic_bezier_bounds_3d(curve);
    var low = curve.p0;
    var high = curve.p0;
    var largest = abs(curve.p0);

    largest = max(largest, abs(curve.p1));

    largest = max(largest, abs(curve.p2));

    for(var i = 1u; i <= 256u; i++) {
        let p = quadratic_bezier_point_vec3f(curve, f32(i) / 256.0);
        low = min(low, p);
        high = max(high, p);
    }

    // Every sample is inside the box padded as documented. The nearest sample to
    // a turn is within 2^-9 of it in `t`. Second derivatives are at most 36
    // here, so it falls short by at most 36 / 2 * 2^-18, or 7e-5.
    let padded = box_pad_3d(box, largest * 0.0000019073486328125);
    return vec2(
            all(padded.low <= low) && all(high <= padded.high),
            all(low - box.low <= 0.00007 + largest * 0.000002)
            && all(box.high - high <= 0.00007 + largest * 0.000002),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_bezier_bounds_contain_and_touch(lane: u32) -> vec2<bool> {
    let curve = CubicBezier_vec3f(
            control_point(lane, 0u),
            control_point(lane, 1u),
            control_point(lane, 2u),
            control_point(lane, 3u),
        );
    let box = cubic_bezier_bounds_3d(curve);
    var low = curve.p0;
    var high = curve.p0;
    var largest = abs(curve.p0);

    largest = max(largest, abs(curve.p1));

    largest = max(largest, abs(curve.p2));

    largest = max(largest, abs(curve.p3));

    for(var i = 1u; i <= 256u; i++) {
        let p = cubic_bezier_point_vec3f(curve, f32(i) / 256.0);
        low = min(low, p);
        high = max(high, p);
    }

    // Every sample is inside the box padded as documented. The nearest sample to
    // a turn is within 2^-9 of it in `t`. Second derivatives are at most 36
    // here, so it falls short by at most 36 / 2 * 2^-18, or 7e-5.
    let padded = box_pad_3d(box, largest * 0.0000019073486328125);
    return vec2(
            all(padded.low <= low) && all(high <= padded.high),
            all(low - box.low <= 0.00007 + largest * 0.000002)
            && all(box.high - high <= 0.00007 + largest * 0.000002),
        );
}
