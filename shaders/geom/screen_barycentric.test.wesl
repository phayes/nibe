// Generated from src/shaders/geom/screen_barycentric.test.wesl.j2. Do not edit.
// Unless a comment says otherwise, expected values come from a calculation in view space with exact
// rationals. It intersects the pixel's ray with the triangle's plane and takes the weights from 3D
// triangle areas. The gradients are central differences of that calculation over 1e-9 of a pixel,
// so they tell the derivative apart from the difference to the neighbouring pixel. The script is
// `misc/tools/references/geom/screen_barycentric.py`.
//
// The projection scales x by 1 and y by 2, and `w` is the view depth. No test uses `z`.
import nibe_gpu::geom::screen_barycentric::{ScreenBarycentric, screen_barycentric};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::transforms::projection::clip_to_uv;

const small_viewport = vec2f(8.0, 4.0);
const large_viewport = vec2f(1920.0, 1080.0);

// Bits of the scales for `scaled`. Reading them from a buffer keeps the compiler from working out
// the results itself, where overflow and flushing to zero can differ from the GPU's.
@group(1) @binding(0)
var<storage, read_write> scales: array<u32>;

// Multiplies a clip position by scale number `index`, which leaves it at the same place on screen.
fn scaled(clip: vec4f, index: u32) -> vec4f {
    return clip * bitcast<f32>(scales[index]);
}

// Lanes: weights, change to the right, change down.
fn matches(
    at: ScreenBarycentric,
    weights: vec3f,
    ddx: vec3f,
    ddy: vec3f,
    weight_tol: f32,
    grad_tol: f32,
) -> vec3<bool> {
    return vec3(
            approx_eq_abs_vec3f(at.weights, weights, weight_tol),
            approx_eq_abs_vec3f(at.ddx, ddx, grad_tol),
            approx_eq_abs_vec3f(at.ddy, ddy, grad_tol),
        );
}

fn is_zero(at: ScreenBarycentric) -> bool {
    return all(at.weights == vec3f(0.0)) && all(at.ddx == vec3f(0.0)) && all(at.ddy == vec3f(0.0));
}

// Orthographic projection

// Corners at the top-left, top-right and bottom-left of the screen, worked out by hand. The weights
// are `(1 - u - v, u, v)`, so moving right favours `b` by 1/8 and moving down favours `c` by 1/4.
@expects(vec3<bool>(true))
fn test_screen_barycentric_orthographic() -> vec3<bool> {
    let at = screen_barycentric(
            vec2f(0.1875, 0.625),
            vec4f(-1.0, 1.0, 0.5, 1.0),
            vec4f(1.0, 1.0, 0.5, 1.0),
            vec4f(-1.0, -1.0, 0.5, 1.0),
            small_viewport,
        );
    return matches(
            at,
            vec3f(0.1875, 0.1875, 0.625),
            vec3f(-0.125, 0.125, 0.0),
            vec3f(-0.25, 0.0, 0.25),
            5e-7,
            5e-7,
        );
}

// Perspective projection

// View depths 2, 4 and 8. The weights to the right change by `(-0.293, 0.276, 0.016)` from this
// pixel to the next, which is well outside the tolerance.
const near_a = vec4f(-2.0, -2.0, 0.0, 2.0);
const near_b = vec4f(3.0, -2.0, 0.0, 4.0);
const near_c = vec4f(0.0, 8.0, 0.0, 8.0);
const near_uv = vec2f(0.5625, 0.375);
const near_weights = vec3f(0.292682927, 0.390243902, 0.317073171);
const near_ddx = vec3f(-0.256989887, 0.242712671, 0.0142772159);
const near_ddy = vec3f(0.199881023, 0.0713860797, -0.271267103);

@expects(vec3<bool>(true))
fn test_screen_barycentric_perspective() -> vec3<bool> {
    let at = screen_barycentric(near_uv, near_a, near_b, near_c, small_viewport);
    return matches(at, near_weights, near_ddx, near_ddy, 5e-7, 5e-7);
}

@expects(vec3<bool>(true))
fn test_screen_barycentric_opposite_winding() -> vec3<bool> {
    let at = screen_barycentric(near_uv, near_a, near_c, near_b, small_viewport);
    return matches(at, near_weights.xzy, near_ddx.xzy, near_ddy.xzy, 5e-7, 5e-7);
}

// Very large and very small values, where every intermediate value is still finite and either zero
// or normal. In tests with two scales, the columns or lanes hold the large scale, then the small.

// Scales 2^27 and 2^-31 put the largest corner at 2^30 and the smallest at 2^-30.
@buffer(scales, array(0x4d000000u, 0x30000000u))
@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_screen_barycentric_range_ends() -> mat2x3f {
    var results: mat2x3f;
    for(var i = 0u; i < 2u; i++) {
        let at = screen_barycentric(
                near_uv,
                scaled(near_a, i),
                scaled(near_b, i),
                scaled(near_c, i),
                small_viewport,
            );
        results[i] = vec3f(matches(at, near_weights, near_ddx, near_ddy, 5e-7, 5e-7));
    }
    return results;
}

// A thin sliver far from the pixel, with a corner level with the eye, worked out by hand with
// exact fractions. The large weights nearly cancel in the visible depth, so its relative error
// can reach a few times 2^-24 times 2049. Scales 2^29 and 2^-30.
@buffer(scales, array(0x4e000000u, 0x30800000u))
@expects(
    mat2x2f(
        vec2f(1.0),
        vec2f(1.0),
    ),
)
fn test_screen_barycentric_range_ends_large_gradient() -> mat2x2f {
    var results: mat2x2f;
    for(var i = 0u; i < 2u; i++) {
        let at = screen_barycentric(
                vec2f(0.5),
                scaled(vec4f(0.0, 1.0, 0.0, 1.0), i),
                scaled(vec4f(1.0, 1.0, 0.0, 1.0), i),
                scaled(vec4f(0.0, 1.00048828125, 0.0, 0.0), i),
                small_viewport,
            );
        results[i] = vec2f(
                vec2(
                    approx_eq_abs_vec3f(at.weights, vec3f(2049.0, 0.0, -2048.0), 1e-3),
                    approx_eq_abs_vec3f(at.ddy, vec3f(2098176.0, 0.0, -2098176.0), 2000.0),
                ),
            );
    }
    return results;
}

// A pixel close to corner `a`, so that two weights are 1/128. The weights are `(1 - x - y, x, y)`
// for the NDC position `(x, y)`. Scales 2^30 and 2^-30.
@buffer(scales, array(0x4e800000u, 0x30800000u))
@expects(vec2<bool>(true))
fn test_screen_barycentric_range_ends_small_weights() -> vec2<bool> {
    var results: vec2<bool>;
    for(var i = 0u; i < 2u; i++) {
        let at = screen_barycentric(
                vec2f(0.50390625, 0.49609375),
                scaled(vec4f(0.0, 0.0, 0.0, 1.0), i),
                scaled(vec4f(1.0, 0.0, 0.0, 1.0), i),
                scaled(vec4f(0.0, 1.0, 0.0, 1.0), i),
                small_viewport,
            );
        results[i] = approx_eq_abs_vec3f(at.weights, vec3f(0.984375, 0.0078125, 0.0078125), 1e-7);
    }
    return results;
}

// The triangle of `test_screen_barycentric_orthographic` with `uv` far off screen, where the
// weights are `(1 - u - v, u, v)`. The tolerances allow relative errors of a few times 1e-7 in
// weights near 2^11, which carry over to the visible depth. Scales 2^30 and 2^-30.
@buffer(scales, array(0x4e800000u, 0x30800000u))
@expects(mat2x3f(vec3f(1.0), vec3f(1.0)))
fn test_screen_barycentric_range_ends_uv() -> mat2x3f {
    var results: mat2x3f;
    for(var i = 0u; i < 2u; i++) {
        let at = screen_barycentric(
                vec2f(1024.0),
                scaled(vec4f(-1.0, 1.0, 0.0, 1.0), i),
                scaled(vec4f(1.0, 1.0, 0.0, 1.0), i),
                scaled(vec4f(-1.0, -1.0, 0.0, 1.0), i),
                small_viewport,
            );
        results[i] = vec3f(
                matches(
                    at,
                    vec3f(-2047.0, 1024.0, 1024.0),
                    vec3f(-0.125, 0.125, 0.0),
                    vec3f(-0.25, 0.0, 0.25),
                    1e-3,
                    2e-4,
                ),
            );
    }
    return results;
}

// Project a point built from known weights with `clip_to_uv`, and get those weights back.
@expects(true)
fn test_screen_barycentric_inverts_clip_to_uv() -> bool {
    let clip = 0.5 * near_a + 0.25 * near_b + 0.25 * near_c;
    let at = screen_barycentric(clip_to_uv(clip), near_a, near_b, near_c, small_viewport);
    return approx_eq_abs_vec3f(at.weights, vec3f(0.5, 0.25, 0.25), 5e-7);
}

// A tiny triangle whose cross products sum to 1.25 * 2^-100. The corners have `w` of 2^-30, 2^-29
// and 2^-28, and lie 2^-51 or 2^-50 from the pixel's own x and y at that `w`. Worked out by hand
// with exact fractions, as is the next test.
@buffer(scales, array(0x26800000u, 0x30800000u))
@expects(vec3<bool>(true))
fn test_screen_barycentric_tiny_cross_products() -> vec3<bool> {
    let offset = bitcast<f32>(scales[0]);
    let w = bitcast<f32>(scales[1]) * vec3f(1.0, 2.0, 4.0);
    // The pixel is at (2^-20, 2^-19) in NDC.
    let ndc = vec2f(9.5367431640625e-7, 0.0000019073486328125);
    let at = screen_barycentric(
            vec2f(0.500000476837158203125, 0.49999904632568359375),
            vec4f(ndc * w.x + offset * vec2f(-0.5, -0.5), 0.0, w.x),
            vec4f(ndc * w.y + offset * vec2f(0.5, 0.0), 0.0, w.y),
            vec4f(ndc * w.z + offset * vec2f(0.0, 1.0), 0.0, w.z),
            vec2f(16384.0),
        );
    return matches(
            at,
            vec3f(0.4, 0.4, 0.2),
            vec3f(-204.8, 307.2, -102.4),
            vec3f(102.4, 102.4, -204.8),
            5e-7,
            5e-4,
        );
}

// Gradients of almost 2^89, and 2^102 before they are scaled to a pixel. The two large weights
// cancel, which leaves a visible `w` of 2^30. The tolerance is 1e-6 of the largest gradient.
@buffer(scales, array(0x2d800000u, 0x30800000u, 0x4e800000u))
@expects(vec2<bool>(true))
fn test_screen_barycentric_huge_gradient() -> vec2<bool> {
    let offset = bitcast<f32>(scales[0]);
    let near_w = bitcast<f32>(scales[1]);
    let at = screen_barycentric(
            vec2f(0.5),
            vec4f(0.0, offset, 0.0, near_w),
            vec4f(offset, offset, 0.0, near_w),
            vec4f(1.0, 0.0, 0.0, bitcast<f32>(scales[2])),
            vec2f(16384.0),
        );
    return vec2(
            approx_eq_abs_vec3f(at.weights, vec3f(68719476736.0, -68719476736.0, 1.0), 70000.0),
            approx_eq_abs_vec3f(
                at.ddy,
                vec3f(6.1897001963e26, -6.1897001964e26, 9007199254740992.0),
                6.2e20,
            ),
        );
}

// Corners behind the eye

// The floor `y = -1`, from depth 6 in front of the eye to 2 behind it.
const floor_a = vec4f(-4.0, -2.0, 0.0, 6.0);
const floor_b = vec4f(4.0, -2.0, 0.0, 6.0);
const floor_c = vec4f(0.0, -2.0, 0.0, -2.0);

@expects(vec3<bool>(true))
fn test_screen_barycentric_corner_behind_eye() -> vec3<bool> {
    let at = screen_barycentric(vec2f(0.5625, 0.875), floor_a, floor_b, floor_c, small_viewport);
    return matches(
            at,
            vec3f(0.25, 0.333333333, 0.416666667),
            vec3f(-0.0833333333, 0.0833333333, 0.0),
            vec3f(-0.0833333333, -0.138888889, 0.222222222),
            5e-7,
            5e-7,
        );
}

// A pixel that sees the floor beyond the edge from `floor_a` to `floor_b`, 8 in front of the eye.
@expects(vec3<bool>(true))
fn test_screen_barycentric_outside_triangle() -> vec3<bool> {
    let at = screen_barycentric(vec2f(0.5625, 0.625), floor_a, floor_b, floor_c, small_viewport);
    return matches(
            at,
            vec3f(0.5, 0.75, -0.25),
            vec3f(-0.25, 0.25, 0.0),
            vec3f(-0.75, -1.25, 2.0),
            1e-6,
            2e-6,
        );
}

// The same floor, with the last corner level with the eye.
@expects(vec3<bool>(true))
fn test_screen_barycentric_corner_at_zero_w() -> vec3<bool> {
    let at = screen_barycentric(
            vec2f(0.4375, 0.875),
            floor_a,
            floor_b,
            vec4f(1.0, -2.0, 0.0, 0.0),
            small_viewport,
        );
    return matches(
            at,
            vec3f(0.333333333, 0.111111111, 0.555555556),
            vec3f(-0.0833333333, 0.0833333333, 0.0),
            vec3f(-0.138888889, -0.157407407, 0.296296296),
            5e-7,
            5e-7,
        );
}

@expects(vec3<bool>(true))
fn test_screen_barycentric_tilted_behind_eye() -> vec3<bool> {
    let at = screen_barycentric(
            vec2f(0.6875, 0.125),
            vec4f(-1.0, 6.0, 0.0, 3.0),
            vec4f(6.0, -2.0, 0.0, 5.0),
            vec4f(-1.0, -4.0, 0.0, -1.0),
            small_viewport,
        );
    return matches(
            at,
            vec3f(0.576271186, 0.313559322, 0.110169492),
            vec3f(0.0675093364, 0.189026142, -0.256535478),
            vec3f(-0.256535478, -0.0810112037, 0.337546682),
            5e-7,
            5e-7,
        );
}

// Precision

// About a tenth of a pixel across, at depths near 1000. The error may reach about
// `1e-7 * 1920 / 0.1`, or 2e-3, and the largest gradient is 12. Computing the areas from the
// clip positions before moving the pixel to the origin misses these tolerances.
//
// Columns: scales 1, 2^19 and 2^-39.
@buffer(scales, array(0x3f800000u, 0x49000000u, 0x2c000000u))
@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_screen_barycentric_tiny_distant() -> mat3x3f {
    var results: mat3x3f;
    for(var i = 0u; i < 3u; i++) {
        let at = screen_barycentric(
                vec2f(0.781510413, 0.185648143),
                scaled(vec4f(562.958313, 628.759277, 0.0, 1000.0), i),
                scaled(vec4f(619.380188, 691.614807, 0.0, 1100.0), i),
                scaled(vec4f(591.1828, 660.022217, 0.0, 1050.0), i),
                large_viewport,
            );
        results[i] = vec3f(
                matches(
                    at,
                    vec3f(0.364761858, 0.34213371, 0.293104432),
                    vec3f(-8.79953355, 9.62923436, -0.82970081),
                    vec3f(-4.6061257, -7.29941227, 11.905538),
                    2e-3,
                    2.4e-2,
                ),
            );
    }
    return results;
}

// One corner is 2^-10 from the eye and the visible point 0.48, a ratio of 493. The weights may be
// off by about `1e-7 * 493`, or 5e-5, and the gradients by that much of the largest one, 125.
@buffer(scales, array(0x3f800000u))
@expects(vec3<bool>(true))
fn test_screen_barycentric_corner_near_eye() -> vec3<bool> {
    let at = screen_barycentric(
            vec2f(0.550000012, 0.449499995),
            scaled(vec4f(0.0, 0.0009765625, 0.0, 0.0009765625), 0u),
            scaled(vec4f(-0.699999988, -0.300000012, 0.0, 1.0), 0u),
            scaled(vec4f(0.899999976, 0.5, 0.0, 1.0), 0u),
            small_viewport,
        );
    return matches(
            at,
            vec3f(0.519007094, 0.240464766, 0.24052814),
            vec3f(-31.237661, 15.5455022, 15.6921588),
            vec3f(-124.950639, 62.4829438, 62.4676957),
            5e-5,
            6e-3,
        );
}

// A floor 100 km across, seen from 1.75 m above, 5.24 m from the eye. Two corners are behind the
// eye. The largest `w` is 1.7e4 times that of the visible point, so the gradients may be off
// by about 1.7e-3 of the largest one, 1.2e-7.
@buffer(scales, array(0x3f800000u))
@expects(vec3<bool>(true))
fn test_screen_barycentric_huge() -> vec3<bool> {
    let at = screen_barycentric(
            vec2f(0.364843756, 0.833796322),
            scaled(vec4f(-60000.0, -3.5, 0.0, -40000.0), 0u),
            scaled(vec4f(50000.0, -3.5, 0.0, -30000.0), 0u),
            scaled(vec4f(3000.0, -3.5, 0.0, 90000.0), 0u),
            large_viewport,
        );
    return matches(
            at,
            vec3f(0.335766178, 0.386209618, 0.278024204),
            vec3f(-4.79399967e-8, 5.19349964e-8, -3.99499972e-9),
            vec3f(1.54923987e-8, 1.04407452e-7, -1.1989985e-7),
            5e-7,
            2e-10,
        );
}

// Zero results. Every product below is exact.

// Lanes: collinear corners with the pixel off their line and on it, then coincident corners.
@expects(vec3<bool>(true))
fn test_screen_barycentric_zero_area() -> vec3<bool> {
    let a = vec4f(-1.0, -1.0, 0.0, 1.0);
    let b = vec4f(0.0, 0.0, 0.0, 1.0);
    let c = vec4f(1.0, 1.0, 0.0, 1.0);
    return vec3(
            is_zero(screen_barycentric(vec2f(0.75, 0.5), a, b, c, small_viewport)),
            is_zero(screen_barycentric(vec2f(0.75, 0.25), a, b, c, small_viewport)),
            is_zero(screen_barycentric(vec2f(0.75, 0.5), c, c, c, small_viewport)),
        );
}

// A triangle with area whose plane `x = y` contains the eye. Lanes: the pixel off the line it
// projects to, where the plane equations alone give the weights `(1, 1, -1)` of the eye itself,
// and on that line.
@expects(vec2<bool>(true))
fn test_screen_barycentric_edge_on() -> vec2<bool> {
    let a = vec4f(-1.0, -1.0, 0.0, 1.0);
    let b = vec4f(1.0, 1.0, 0.0, 1.0);
    let c = vec4f(0.0, 0.0, 0.0, 2.0);
    return vec2(
            is_zero(screen_barycentric(vec2f(0.75, 0.5), a, b, c, small_viewport)),
            is_zero(screen_barycentric(vec2f(0.75, 0.25), a, b, c, small_viewport)),
        );
}

// Lanes: above the floor's horizon, where the pixel lines up with a point of the triangle behind
// the eye, whose weights are all positive; closer to the horizon, where it lines up with the plane
// beyond the triangle; exactly at the horizon; and a whole triangle behind the eye.
@expects(vec4<bool>(true))
fn test_screen_barycentric_not_in_front() -> vec4<bool> {
    return vec4(
            is_zero(
                screen_barycentric(vec2f(0.5, -0.25), floor_a, floor_b, floor_c, small_viewport),
            ),
            is_zero(
                screen_barycentric(vec2f(0.5625, 0.125), floor_a, floor_b, floor_c, small_viewport),
            ),
            is_zero(
                screen_barycentric(vec2f(0.5625, 0.5), floor_a, floor_b, floor_c, small_viewport),
            ),
            is_zero(screen_barycentric(near_uv, -near_a, -near_b, -near_c, small_viewport)),
        );
}
