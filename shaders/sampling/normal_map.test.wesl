// Generated from src/shaders/sampling/normal_map.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;
import nibe_gpu::sampling::normal_map::{blend_normals_rnm, blend_normals_whiteout};

const flat = vec3f(0.0, 0.0, 1.0);
// Allow a few f32 rounding steps in normalization or rotation, including near zero.
const tolerance = 1e-6;

@expects(vec2<bool>(true))
fn test_whiteout_flat_map() -> vec2<bool> {
    let normal = vec3f(-0.48, 0.64, 0.6);
    return vec2(
            approx_eq_abs_vec3f(blend_normals_whiteout(flat, normal), normal, tolerance),
            approx_eq_abs_vec3f(blend_normals_whiteout(normal, flat), normal, tolerance),
        );
}

@expects(vec2<bool>(true))
fn test_rnm_flat_map() -> vec2<bool> {
    let normal = vec3f(-0.48, 0.64, 0.6);
    return vec2(
            approx_eq_abs_vec3f(blend_normals_rnm(flat, normal), normal, tolerance),
            approx_eq_abs_vec3f(blend_normals_rnm(normal, flat), normal, tolerance),
        );
}

@expects(vec2<bool>(true))
fn test_whiteout_crossed_tilts() -> vec2<bool> {
    let a = vec3f(0.6, 0.0, 0.8);
    let b = vec3f(0.0, -0.8, 0.6);
    // Direction (15, -20, 12) with length sqrt(769) before scaling to unity.
    let expected = vec3f(0.54091383, -0.72121845, 0.43273107);
    return vec2(
            approx_eq_abs_vec3f(blend_normals_whiteout(a, b), expected, tolerance),
            approx_eq_abs_vec3f(blend_normals_whiteout(b, a), expected, tolerance),
        );
}

@expects(true)
fn test_whiteout_partially_opposing_tilts() -> bool {
    // The residual tilt has length 0.2 along (3, 4). With z = 0.48,
    // the unit direction is (3, 4, 12) / 13.
    let result = blend_normals_whiteout(vec3f(0.48, 0.64, 0.6), vec3f(-0.36, -0.48, 0.8));
    return approx_eq_abs_vec3f(result, vec3f(0.23076923, 0.30769231, 0.92307692), tolerance);
}

@expects(vec3f(0.0, 0.0, 1.0))
fn test_whiteout_opposite_tangents() -> vec3f {
    return blend_normals_whiteout(vec3f(1.0, 0.0, 0.0), vec3f(-1.0, 0.0, 0.0));
}

@expects(vec2<bool>(true))
fn test_whiteout_cancellation_threshold() -> vec2<bool> {
    let base = vec3f(1.0, 0.0, 0.0);
    let threshold = 4.440892098500626e-16; // 2^-51
    let below = blend_normals_whiteout(base, vec3f(-1.0, threshold * 0.5, 0.0));
    let at = blend_normals_whiteout(base, vec3f(-1.0, threshold, 0.0));
    return vec2(all(below == flat), approx_eq_abs_vec3f(at, vec3f(0.0, 1.0, 0.0), tolerance));
}

@expects(true)
fn test_rnm_oblique_base() -> bool {
    // Rotate around (-0.8, 0.6, 0) with sine 0.8 and cosine 0.6.
    let result = blend_normals_rnm(vec3f(0.48, 0.64, 0.6), vec3f(0.6, 0.0, 0.8));
    return approx_eq_abs_vec3f(result, vec3f(0.8976, 0.3968, 0.192), tolerance);
}

@expects(true)
fn test_rnm_two_quarter_turns() -> bool {
    let result = blend_normals_rnm(vec3f(0.0, -1.0, 0.0), vec3f(0.0, -1.0, 0.0));
    return approx_eq_abs_vec3f(result, vec3f(0.0, 0.0, -1.0), tolerance);
}

@expects(true)
fn test_rnm_inward_detail() -> bool {
    // A quarter turn about +y maps (x, y, z) to (z, y, -x).
    let result = blend_normals_rnm(vec3f(1.0, 0.0, 0.0), vec3f(-0.48, 0.64, -0.6));
    return approx_eq_abs_vec3f(result, vec3f(-0.6, 0.64, 0.48), tolerance);
}
