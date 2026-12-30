// Generated from src/shaders/draw/stroke_join.test.wesl.j2. Do not edit.
// Expected tips come from intersecting the two left edges by hand. Travelling
// along +x, the incoming edge is the line `y = 1`. After a left turn by φ, the
// outgoing left edge meets it at `(-tan(φ / 2), 1)`.
//
// The 3-4-5 cases turn by the angle whose cosine is -0.28, so that
// `cos(φ / 2) = 0.6` and `tan(φ / 2) = 4/3`. The miter is then 5/3 long.

import nibe_gpu::draw::stroke::stroke_join;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

const tol = 0.000001;

@expects(vec4<bool>(true))
fn test_stroke_join_right_angle() -> vec4<bool> {
    // Lengths of 3 and 0.5 check that the directions are normalized.
    let join = stroke_join(vec2f(3.0, 0.0), vec2f(0.0, 0.5), 4.0);
    return vec4(
            approx_eq_abs_vec2f(join.incoming, vec2f(0.0, 1.0), tol),
            approx_eq_abs_vec2f(join.outgoing, vec2f(-1.0, 0.0), tol),
            approx_eq_abs_vec2f(join.tip, vec2f(-1.0, 1.0), tol),
            join.is_miter,
        );
}

@expects(vec4<bool>(true))
fn test_stroke_join_left_and_right_turns() -> vec4<bool> {
    let left = stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 2.0);
    let right = stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, -24.0), 2.0);
    return vec4(
            approx_eq_abs_vec2f(left.tip, vec2f(-1.3333333, 1.0), 0.000002),
            approx_eq_abs_vec2f(left.outgoing, vec2f(-0.96, -0.28), tol),
            approx_eq_abs_vec2f(right.tip, vec2f(1.3333333, 1.0), 0.000002),
            approx_eq_abs_vec2f(right.outgoing, vec2f(0.96, -0.28), tol),
        );
}

// The miter is 5/3 long, so limits of 1.66 and 1.67 fall on either side of it.
@expects(vec2<bool>(false, true))
fn test_stroke_join_limit() -> vec2<bool> {
    return vec2(
            stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.66).is_miter,
            stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.67).is_miter,
        );
}

// The midpoint of the offsets (0, 1) and (-0.96, -0.28).
@expects(true)
fn test_stroke_join_bevel_tip() -> bool {
    let join = stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.66);
    return approx_eq_abs_vec2f(join.tip, vec2f(-0.48, 0.36), tol);
}

@expects(vec3<bool>(true))
fn test_stroke_join_straight() -> vec3<bool> {
    let join = stroke_join(vec2f(3.0, 4.0), vec2f(30.0, 40.0), 1.001);
    // Rounding may decide this one either way, without moving the tip.
    let tight = stroke_join(vec2f(3.0, 4.0), vec2f(30.0, 40.0), 1.0);
    return vec3(
            join.is_miter,
            approx_eq_abs_vec2f(join.tip, vec2f(-0.8, 0.6), tol),
            approx_eq_abs_vec2f(tight.tip, vec2f(-0.8, 0.6), tol),
        );
}

@expects(vec4<bool>(true))
fn test_stroke_join_reversal() -> vec4<bool> {
    // The second pair rounds differently when normalized.
    let axis = stroke_join(vec2f(1.0, 0.0), vec2f(-5.0, 0.0), 1024.0);
    let slanted = stroke_join(vec2f(3.0, 1.0), vec2f(-21.0, -7.0), 1024.0);
    return vec4(
            !axis.is_miter,
            approx_eq_abs_vec2f(axis.tip, vec2f(0.0), tol),
            !slanted.is_miter,
            approx_eq_abs_vec2f(slanted.tip, vec2f(0.0), tol),
        );
}

// A turn with `tan(φ / 2) = 512`, rotated by the 3-4-5 angle: the tip
// `(-512, 1)` becomes `(-308, -409)`. The documented relative error is
// 2^-12 at a length of 1024 and grows with the length, so it is 2^-13 here. Over a
// length of 512, that is a distance of 0.0625.
@expects(vec3<bool>(true, true, false))
fn test_stroke_join_near_reversal() -> vec3<bool> {
    let incoming = vec2f(3.0, 4.0);
    let outgoing = vec2f(-0.603122711181640625, -0.7976531982421875);
    let join = stroke_join(incoming, outgoing, 520.0);
    return vec3(
            join.is_miter,
            approx_eq_abs_vec2f(join.tip, vec2f(-308.0, -409.0), 0.0625),
            stroke_join(incoming, outgoing, 500.0).is_miter,
        );
}

// Directions about 2^60 and 2^-60 long.
@expects(vec2<bool>(true))
fn test_stroke_join_extreme_lengths() -> vec2<bool> {
    let join = stroke_join(vec2f(1e18, 0.0), vec2f(0.0, 1e-18), 2.0);
    return vec2(join.is_miter, approx_eq_abs_vec2f(join.tip, vec2f(-1.0, 1.0), tol));
}
