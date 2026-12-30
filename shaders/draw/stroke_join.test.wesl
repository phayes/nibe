// Generated from src/shaders/draw/stroke_join.test.wesl.j2. Do not edit.
// The tip of a miter join is where the two left edges meet. For a stroke
// travelling along +x, the incoming left edge is `y = 1`. Turning left by φ
// puts the intersection at `(-tan(φ / 2), 1)`.
//
// For the 3–4–5 triangle, the turn has `cos(φ) = -0.28`. This gives
// `cos(φ / 2) = 0.6` and `tan(φ / 2) = 4/3`, so the tip lies 5/3 units from the
// join.

import nibe_gpu::draw::stroke::stroke_join;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

const tol = 0.000001;

@expects(vec4<bool>(true))
fn test_stroke_join_right_angle() -> vec4<bool> {
    // The two directions have lengths 3 and 0.5. Normalising them should give
    // unit offsets on both sides of the turn.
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

// A limit of 1.66 cuts off the miter of length 5/3. A limit of 1.67 allows it.
@expects(vec2<bool>(false, true))
fn test_stroke_join_limit() -> vec2<bool> {
    return vec2(
            stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.66).is_miter,
            stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.67).is_miter,
        );
}

// A bevel places the tip halfway between `(0, 1)` and `(-0.96, -0.28)`.
@expects(true)
fn test_stroke_join_bevel_tip() -> bool {
    let join = stroke_join(vec2f(2.0, 0.0), vec2f(-7.0, 24.0), 1.66);
    return approx_eq_abs_vec2f(join.tip, vec2f(-0.48, 0.36), tol);
}

@expects(vec3<bool>(true))
fn test_stroke_join_straight() -> vec3<bool> {
    let join = stroke_join(vec2f(3.0, 4.0), vec2f(30.0, 40.0), 1.001);
    // At the exact limit, rounding may select either join. Both give the same
    // tip on a straight stroke.
    let tight = stroke_join(vec2f(3.0, 4.0), vec2f(30.0, 40.0), 1.0);
    return vec3(
            join.is_miter,
            approx_eq_abs_vec2f(join.tip, vec2f(-0.8, 0.6), tol),
            approx_eq_abs_vec2f(tight.tip, vec2f(-0.8, 0.6), tol),
        );
}

@expects(vec4<bool>(true))
fn test_stroke_join_reversal() -> vec4<bool> {
    // The slanted directions are opposites even if normalising them rounds
    // their components differently.
    let axis = stroke_join(vec2f(1.0, 0.0), vec2f(-5.0, 0.0), 1024.0);
    let slanted = stroke_join(vec2f(3.0, 1.0), vec2f(-21.0, -7.0), 1024.0);
    return vec4(
            !axis.is_miter,
            approx_eq_abs_vec2f(axis.tip, vec2f(0.0), tol),
            !slanted.is_miter,
            approx_eq_abs_vec2f(slanted.tip, vec2f(0.0), tol),
        );
}

// For this near reversal, `tan(φ / 2) = 512`. Rotating the stroke to follow
// `(3, 4)` moves the tip from `(-512, 1)` to `(-308, -409)`. The documented
// relative error scales with length, from 2^-12 at 1024 to about 2^-13 at 512.
// That gives an absolute tolerance of 0.0625.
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

// The directions have lengths near 2^60 and 2^-60. The join should still form a
// right angle.
@expects(vec2<bool>(true))
fn test_stroke_join_extreme_lengths() -> vec2<bool> {
    let join = stroke_join(vec2f(1e18, 0.0), vec2f(0.0, 1e-18), 2.0);
    return vec2(join.is_miter, approx_eq_abs_vec2f(join.tip, vec2f(-1.0, 1.0), tol));
}
