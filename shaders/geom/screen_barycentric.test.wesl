// Generated from src/shaders/geom/screen_barycentric.test.wesl.j2. Do not edit.
// Unless indicated otherwise,
// `misc/tools/references/geom/screen_barycentric.py` computes expected values
// with exact rational arithmetic in view space. It intersects the pixel ray
// with the plane and derives weights from 3D triangle areas. Central
// differences over 1e-9 of a pixel distinguish local derivatives from changes
// over a full pixel.
//
// Scale x by 1 and y by 2. Use view depth for `w` and ignore `z` throughout.
import nibe_gpu::geom::screen_barycentric::{ScreenBarycentric, screen_barycentric};
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::transforms::projection::clip_to_uv;

const small_viewport = vec2f(8.0, 4.0);
const large_viewport = vec2f(1920.0, 1080.0);

// Read scale bits for `scaled` from a buffer to force GPU evaluation.
// Compile-time arithmetic can differ in overflow and flushing to zero.
@group(1) @binding(0)
var<storage, read_write> scales: array<u32>;

// Applying scale `index` to every clip component preserves the screen position.
fn scaled(clip: vec4f, index: u32) -> vec4f {
    return clip * bitcast<f32>(scales[index]);
}

// Lanes give weights, rightward slopes and downward slopes in that order.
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

// Place corners at the top left, top right and bottom left. By hand the weights
// are `(1 - u - v, u, v)`. A pixel right adds 1/8 to `b` and a pixel down adds
// 1/4 to `c`.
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

// With depths 2, 4 and 8, a full pixel step right changes weights by
// `(-0.293, 0.276, 0.016)`. Substituting that difference for the derivative
// exceeds the tolerance.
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

// Try extreme scales while keeping intermediate values finite and either normal
// or zero. Paired columns or lanes put the larger scale first.

// Scaling by 2^27 and 2^-31 exercises corner magnitudes up to 2^30 and down to
// 2^-30.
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

// For this distant sliver one corner lies at eye level. Hand calculations use
// exact fractions. Large weights nearly cancel in the visible depth, allowing
// relative error of a few times 2^-24 times 2049. Use scales 2^29 and 2^-30.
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

// Near `a`, two weights equal 1/128. At NDC position `(x, y)` the weights are
// `(1 - x - y, x, y)`. Use scales 2^30 and 2^-30.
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

// Move `uv` far off screen for the triangle in
// `test_screen_barycentric_orthographic`. The weights remain
// `(1 - u - v, u, v)`. Allow a few times 1e-7 relative error in weights near
// 2^11 and the resulting visible depth. Use scales 2^30 and 2^-30.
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

// Project a point with known weights using `clip_to_uv` and check that
// interpolation recovers them.
@expects(true)
fn test_screen_barycentric_inverts_clip_to_uv() -> bool {
    let clip = 0.5 * near_a + 0.25 * near_b + 0.25 * near_c;
    let at = screen_barycentric(clip_to_uv(clip), near_a, near_b, near_c, small_viewport);
    return approx_eq_abs_vec3f(at.weights, vec3f(0.5, 0.25, 0.25), 5e-7);
}

// For this tiny triangle the cross products sum to 1.25 * 2^-100. At corner `w`
// values of 2^-30, 2^-29 and 2^-28, the x and y offsets from the pixel are
// 2^-51 or 2^-50. This test and the next use exact fractions calculated by
// hand.
@buffer(scales, array(0x26800000u, 0x30800000u))
@expects(vec3<bool>(true))
fn test_screen_barycentric_tiny_cross_products() -> vec3<bool> {
    let offset = bitcast<f32>(scales[0]);
    let w = bitcast<f32>(scales[1]) * vec3f(1.0, 2.0, 4.0);
    // Use NDC pixel position (2^-20, 2^-19).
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

// Two large weights cancel to leave visible `w` equal to 2^30. Gradients reach
// almost 2^102 before pixel scaling and almost 2^89 after it. Allow 1e-6 times
// the largest gradient.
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

// The floor at `y = -1` spans depths from 6 ahead of the eye to 2 behind it.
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

// The ray hits the floor 8 units ahead of the eye beyond the edge joining
// `floor_a` and `floor_b`.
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

// Move the last floor corner to eye depth.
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

// At depths near 1000 this triangle spans about 0.1 pixel. Allow about
// `1e-7 * 1920 / 0.1` or 2e-3, with a largest gradient of 12. Computing areas
// before centring on the pixel exceeds these tolerances.
//
// Columns use scales 1, 2^19 and 2^-39 respectively.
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

// The visible point at 0.48 is 493 times farther than the corner at 2^-10.
// Allow weight error of about `1e-7 * 493` or 5e-5. Scale that allowance by the
// largest gradient, 125, for derivatives.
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

// View a 100 km floor from 1.75 m above it. The visible point is 5.24 m away
// and two corners lie behind the eye. The largest `w` is 1.7e4 times the
// visible point's, allowing errors of about 1.7e-3 times the largest gradient,
// 1.2e-7.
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

// Expect zeros here because every product is exact and no plane is visible in
// front of the eye.

// Test collinear corners with the pixel off the line, then on it. The final
// lane uses coincident corners.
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

// The triangle has area but its plane `x = y` contains the eye. Off the
// projected line, solving only the plane equations gives the eye's weights
// `(1, 1, -1)`. The second lane lies on the line.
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

// The first ray above the horizon meets the triangle behind the eye despite all
// positive weights. The next meets the plane beyond the triangle. Then test the
// horizon itself and a triangle wholly behind the eye.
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
