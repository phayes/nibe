// Generated from src/shaders/draw/stroke_segment_corner.test.wesl.j2. Do not edit.
// Expected corners are worked out by hand: cut the segment at the depth planes,
// find its direction in pixels, move sideways by the half width in pixels, then
// convert back with `ndc = 2 * pixels / viewport_size` and multiply by `w`.

import nibe_gpu::draw::stroke::{StrokeCorner, stroke_segment_corner};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec4f
};

const tol = 0.000002;

// √2 times 20, so that a diagonal line's edge is 20 pixels away on each axis.
const diagonal_20 = 28.284271;

// Returns whether all four corners are marked invalid and share one finite
// position outside the view, with `t` zero.
fn collapses(a: vec4f, b: vec4f) -> bool {
    let size = vec2f(800.0, 400.0);
    let first = stroke_segment_corner(a, b, false, 1.0, 5.0, size);
    let at = first.position;
    let outside = any(abs(at.xy) > vec2f(at.w)) || at.z < 0.0 || at.z > at.w;
    var ok = approx_eq_abs_vec4f(at, at, 0.0) && at.w > 0.0 && outside;
    for(var i = 0u; i < 4u; i++) {
        let side = select(1.0, -1.0, (i & 1u) == 1u);
        let corner = stroke_segment_corner(a, b, i >= 2u, side, 5.0, size);
        ok = ok && !corner.valid && corner.t == 0.0 && all(corner.position == first.position);
    }
    return ok;
}

fn matches(corner: StrokeCorner, position: vec4f, t: f32) -> bool {
    return corner.valid && approx_eq_abs_vec4f(corner.position, position, tol)
        && approx_eq_abs_f32(corner.t, t, tol);
}

// Ten pixels are 0.05 of the 400-pixel height. Left of +x is up.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_horizontal() -> vec4<bool> {
    let a = vec4f(-0.5, 0.25, 0.5, 1.0);
    let b = vec4f(0.5, 0.25, 0.75, 1.0);
    let size = vec2f(800.0, 400.0);
    return vec4(
            matches(
                stroke_segment_corner(a, b, false, 1.0, 10.0, size),
                vec4f(-0.5, 0.3, 0.5, 1.0),
                0.0,
            ),
            matches(
                stroke_segment_corner(a, b, false, -1.0, 10.0, size),
                vec4f(-0.5, 0.2, 0.5, 1.0),
                0.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, 10.0, size),
                vec4f(0.5, 0.3, 0.75, 1.0),
                1.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, -1.0, 10.0, size),
                vec4f(0.5, 0.2, 0.75, 1.0),
                1.0,
            ),
        );
}

// The ends project to (0, 0) and (0.3, 0.8), which is (120, 160) pixels apart.
// The left offset of 5 pixels is (-4, 3) pixels, or (-0.01, 0.015) after the
// division by `w`.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_unequal_w() -> vec4<bool> {
    let a = vec4f(0.0, 0.0, 1.0, 2.0);
    let b = vec4f(2.4, 6.4, 2.0, 8.0);
    let size = vec2f(800.0, 400.0);
    return vec4(
            matches(
                stroke_segment_corner(a, b, false, 1.0, 5.0, size),
                vec4f(-0.02, 0.03, 1.0, 2.0),
                0.0,
            ),
            matches(
                stroke_segment_corner(a, b, false, -1.0, 5.0, size),
                vec4f(0.02, -0.03, 1.0, 2.0),
                0.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, 5.0, size),
                vec4f(2.32, 6.52, 2.0, 8.0),
                1.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, -1.0, 5.0, size),
                vec4f(2.48, 6.28, 2.0, 8.0),
                1.0,
            ),
        );
}

// Scaling both ends by 2^57 or 2^-57 scales the corners and nothing else.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_extreme_magnitudes() -> vec2<bool> {
    let size = vec2f(800.0, 400.0);
    var result = vec2<bool>(true);
    for(var i = 0u; i < 2u; i++) {
        let scale = select(6.938893903907228e-18, 144115188075855872.0, i == 0u);
        let a = vec4f(0.0, 0.0, 1.0, 2.0) * scale;
        let b = vec4f(2.4, 6.4, 2.0, 8.0) * scale;
        let start = stroke_segment_corner(a, b, false, 1.0, 5.0, size);
        let end = stroke_segment_corner(a, b, true, -1.0, 5.0, size);
        result[i] =
            start.valid && end.valid
            && approx_eq_abs_vec4f(start.position / scale, vec4f(-0.02, 0.03, 1.0, 2.0), tol)
            && approx_eq_abs_vec4f(end.position / scale, vec4f(2.48, 6.28, 2.0, 8.0), tol);
    }
    return result;
}

// An infinite far plane with standard depth: `z = w - 1`, so the near plane is
// at `w = 1`. The segment crosses it halfway, at (1, 0, 0, 1). On screen it runs
// from (1, 0) to (0.8, 0.2), so left is down and to the left.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_start_behind_camera() -> vec4<bool> {
    let a = vec4f(-2.0, -1.0, -4.0, -3.0);
    let b = vec4f(4.0, 1.0, 4.0, 5.0);
    let size = vec2f(400.0);
    return vec4(
            matches(
                stroke_segment_corner(a, b, false, 1.0, diagonal_20, size),
                vec4f(0.9, -0.1, 0.0, 1.0),
                0.5,
            ),
            matches(
                stroke_segment_corner(a, b, false, -1.0, diagonal_20, size),
                vec4f(1.1, 0.1, 0.0, 1.0),
                0.5,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, diagonal_20, size),
                vec4f(3.5, 0.5, 4.0, 5.0),
                1.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, -1.0, diagonal_20, size),
                vec4f(4.5, 1.5, 4.0, 5.0),
                1.0,
            ),
        );
}

// The same segment with its ends swapped, which also swaps left and right.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_end_behind_camera() -> vec2<bool> {
    let a = vec4f(4.0, 1.0, 4.0, 5.0);
    let b = vec4f(-2.0, -1.0, -4.0, -3.0);
    let size = vec2f(400.0);
    return vec2(
            matches(
                stroke_segment_corner(a, b, false, 1.0, diagonal_20, size),
                vec4f(4.5, 1.5, 4.0, 5.0),
                0.0,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, diagonal_20, size),
                vec4f(1.1, 0.1, 0.0, 1.0),
                0.5,
            ),
        );
}

// The same segment again with reversed depth and an infinite far plane: `z` is
// always 1 and the near plane is `z = w`.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_reversed_depth() -> vec2<bool> {
    let a = vec4f(-2.0, -1.0, 1.0, -3.0);
    let b = vec4f(4.0, 1.0, 1.0, 5.0);
    let size = vec2f(400.0);
    return vec2(
            matches(
                stroke_segment_corner(a, b, false, 1.0, diagonal_20, size),
                vec4f(0.9, -0.1, 1.0, 1.0),
                0.5,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, diagonal_20, size),
                vec4f(3.5, 0.5, 1.0, 5.0),
                1.0,
            ),
        );
}

// Depth runs from -1 to 3, so the visible part is from t = 0.25 to t = 0.5.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_crosses_both_planes() -> vec2<bool> {
    let a = vec4f(-0.5, 0.0, -1.0, 1.0);
    let b = vec4f(0.5, 0.0, 3.0, 1.0);
    let size = vec2f(800.0, 400.0);
    return vec2(
            matches(
                stroke_segment_corner(a, b, false, 1.0, 10.0, size),
                vec4f(-0.25, 0.05, 0.0, 1.0),
                0.25,
            ),
            matches(
                stroke_segment_corner(a, b, true, 1.0, 10.0, size),
                vec4f(0.0, 0.05, 1.0, 1.0),
                0.5,
            ),
        );
}

// `a` is a million units behind the near plane and `b` a quarter of a unit in
// front, so the weight of `a` at the crossing is 0.25 / 1000000.25. Computing it
// as `1 - t` would move `x` by up to 0.03.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_far_behind_camera() -> vec2<bool> {
    let a = vec4f(1000000.0, 0.0, -1000000.0, -999999.0);
    let b = vec4f(0.0, 0.0, 0.25, 1.25);
    let corner = stroke_segment_corner(a, b, false, 0.0, 10.0, vec2f(400.0));
    return vec2(
            corner.valid,
            approx_eq_abs_vec4f(corner.position, vec4f(0.24999994, 0.0, 0.0, 1.0), 0.00001),
        );
}

// The segment crosses the near plane `z = w` at (0.5, 0, 1, 1), so half of the
// screen's half width is visible: 200 pixels. The weight of the near endpoint
// rounds to 1 at both ends of that part, in either order. Ten pixels are 0.05 of
// the height.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_weight_rounds_to_one() -> vec4<bool> {
    let far = vec4f(33554432.0, 0.0, 1.0, -33554432.0);
    let near = vec4f(0.0, 0.0, 1.0, 1.5);
    let size = vec2f(800.0, 400.0);
    return vec4(
            matches(
                stroke_segment_corner(far, near, false, 1.0, 10.0, size),
                vec4f(0.5, -0.05, 1.0, 1.0),
                1.0,
            ),
            matches(
                stroke_segment_corner(far, near, true, 1.0, 10.0, size),
                vec4f(0.0, -0.075, 1.0, 1.5),
                1.0,
            ),
            matches(
                stroke_segment_corner(near, far, false, 1.0, 10.0, size),
                vec4f(0.0, 0.075, 1.0, 1.5),
                0.0,
            ),
            matches(
                stroke_segment_corner(near, far, true, 1.0, 10.0, size),
                vec4f(0.5, 0.05, 1.0, 1.0),
                0.0,
            ),
        );
}

// With `z` always zero, only the camera's plane `w = 0` cuts the segment. The
// start is then infinitely far away toward (1, 1), and the line keeps its width
// at the other end, which projects to (0, 0.5).
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_crosses_camera_plane() -> vec4<bool> {
    let a = vec4f(1.0, 0.5, 0.0, -1.0);
    let b = vec4f(0.0, 0.5, 0.0, 1.0);
    let size = vec2f(400.0);
    let start = stroke_segment_corner(a, b, false, 1.0, diagonal_20, size);
    let end = stroke_segment_corner(a, b, true, 1.0, diagonal_20, size);
    return vec4(
            start.position.w > 0.0 && start.position.w < tol,
            approx_eq_abs_vec2f(start.position.xy, vec2f(0.5, 0.5), tol),
            start.valid && approx_eq_abs_f32(start.t, 0.5, tol),
            matches(end, vec4f(0.1, 0.4, 0.0, 1.0), 1.0),
        );
}

// `a` lies exactly on the camera's plane.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_starts_on_camera_plane() -> vec2<bool> {
    let a = vec4f(1.0, 1.0, 0.0, 0.0);
    let b = vec4f(0.0, 0.5, 0.0, 1.0);
    let size = vec2f(400.0);
    let start = stroke_segment_corner(a, b, false, 1.0, diagonal_20, size);
    return vec2(
            start.valid && start.position.w > 0.0
            && approx_eq_abs_vec2f(start.position.xy, vec2f(1.0), tol),
            matches(
                stroke_segment_corner(a, b, true, 1.0, diagonal_20, size),
                vec4f(0.1, 0.4, 0.0, 1.0),
                1.0,
            ),
        );
}

// Each component is one way to be fully outside the depth range: nearer than the
// near plane, beyond the far plane, outside a different plane at each end, and
// wholly on the camera's plane.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_fully_clipped() -> vec4<bool> {
    return vec4(
            collapses(vec4f(-0.5, 0.0, -1.0, 1.0), vec4f(0.5, 0.0, -0.5, 1.0)),
            collapses(vec4f(-0.5, 0.0, 2.0, 1.0), vec4f(0.5, 0.0, 1.5, 1.0)),
            collapses(vec4f(-0.5, 0.0, -2.0, 1.0), vec4f(0.5, 0.0, 1.0, -8.0)),
            collapses(vec4f(1.0, 0.0, 0.0, 0.0), vec4f(-1.0, 0.0, 0.0, 0.0)),
        );
}

// The same point twice, two depths along one line of sight, a segment that only
// touches the near plane, and two different points 2^-23 apart, which is shorter
// than 2^-21 times their distance from the centre.
@expects(vec4<bool>(true))
fn test_stroke_segment_corner_projects_to_point() -> vec4<bool> {
    return vec4(
            collapses(vec4f(0.3, 0.7, 0.9, 1.7), vec4f(0.3, 0.7, 0.9, 1.7)),
            collapses(vec4f(0.1, 0.2, 1.0, 2.0), vec4f(0.35, 0.7, 2.0, 7.0)),
            collapses(vec4f(-0.5, 0.0, -1.0, 1.0), vec4f(0.5, 0.0, 0.0, 1.0)),
            collapses(vec4f(0.75, 0.75, 0.5, 1.0), vec4f(0.75, 0.7500001192092896, 0.5, 1.0)),
        );
}

// A segment a tenth of a pixel long, near the edge of the screen, is still drawn.
// It points straight up, so left is toward -x.
@expects(vec2<bool>(true))
fn test_stroke_segment_corner_short() -> vec2<bool> {
    let a = vec4f(0.75, 0.75, 0.5, 1.0);
    let b = vec4f(0.75, 0.7505, 0.5, 1.0);
    let corner = stroke_segment_corner(a, b, false, 1.0, 10.0, vec2f(800.0, 400.0));
    return vec2(
            corner.valid,
            approx_eq_abs_vec4f(corner.position, vec4f(0.725, 0.75, 0.5, 1.0), tol),
        );
}
