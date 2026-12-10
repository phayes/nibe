// Generated from src/shaders/math/interpolation.test.wesl.j2. Do not edit.
import nibe_gpu::math::interpolation::inverse_lerp_f32;

import nibe_gpu::math::interpolation::inverse_lerp_vec2f;

import nibe_gpu::math::interpolation::inverse_lerp_vec3f;

import nibe_gpu::math::interpolation::inverse_lerp_vec4f;

import nibe_gpu::math::interpolation::remap_f32;

import nibe_gpu::math::interpolation::remap_vec2f;

import nibe_gpu::math::interpolation::remap_vec3f;

import nibe_gpu::math::interpolation::remap_vec4f;

import nibe_gpu::math::float::comparison::{
    approx_eq_f32,
    approx_eq_vec2f,
    approx_eq_vec3f,
    approx_eq_vec4f
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_abs_vec4f
};

// `inverse_lerp` tolerance. In these cases both subtractions are exact, so the
// only error is the division's 2.5 ULP. One ULP is at most 2^-23 relative, so a
// relative bound of 4e-7 (about 3.4 ULP) covers it. Results that should be `0`
// come from `0 / (b - a)`, which needs the small absolute floor instead.
const lerp_abs = 0.0000001;
const lerp_rel = 0.0000004;

// `remap` tolerances. `t` carries up to 3 ULP of error, scaled by `|out_b - out_a|`;
// `mix` adds up to about 2 ULP of the largest of `|out_a|`, `|out_b|`, and the result.
// Output range `100` to `200` with results up to `250`: 3 ULP of `t <= 1.5` is at most
// 3.6e-7, times 100 is 3.6e-5; 2 ULP of 250 is 3.1e-5; total 6.7e-5.
const remap_hundreds_tol = 0.00008;
// Outputs within [-1, 1]: `t = 0.8` over a range of 1 and `t = 0.25` over a range
// of 2 each contribute 3 * 2^-24 = 1.8e-7; 2 ULP of 1 is 2.4e-7; total 4.2e-7.
const remap_unit_tol = 0.0000007;

// `inverse_lerp`, `f32`.

@expects(vec2<bool>(true))
fn test_inverse_lerp_endpoints_f32() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(inverse_lerp_f32(2.0, 6.0, 2.0), 0.0, lerp_abs),
            approx_eq_f32(inverse_lerp_f32(2.0, 6.0, 6.0), 1.0, lerp_abs, lerp_rel),
        );
}

@expects(true)
fn test_inverse_lerp_midpoint_f32() -> bool {
    return approx_eq_f32(inverse_lerp_f32(2.0, 6.0, 4.0), 0.5, lerp_abs, lerp_rel);
}

@expects(vec2<bool>(true))
fn test_inverse_lerp_extrapolates_f32() -> vec2<bool> {
    return vec2(
            approx_eq_f32(inverse_lerp_f32(2.0, 6.0, -2.0), -1.0, lerp_abs, lerp_rel),
            approx_eq_f32(inverse_lerp_f32(2.0, 6.0, 12.0), 2.5, lerp_abs, lerp_rel),
        );
}

@expects(vec2<bool>(true))
fn test_inverse_lerp_reversed_range_f32() -> vec2<bool> {
    return vec2(
            approx_eq_f32(inverse_lerp_f32(6.0, 2.0, 3.0), 0.75, lerp_abs, lerp_rel),
            approx_eq_f32(inverse_lerp_f32(6.0, 2.0, 2.0), 1.0, lerp_abs, lerp_rel),
        );
}

@expects(vec2<bool>(true))
fn test_inverse_lerp_range_limits_f32() -> vec2<bool> {
    // `|b - a|` at the edges of the supported range: 2^60 and 2^-60.
    let two_pow_59 = 576460752303423488.0;
    let two_pow_neg_60 = 8.673617379884035e-19;
    let two_pow_neg_59 = 1.734723475976807e-18;
    return vec2(
            approx_eq_f32(
                inverse_lerp_f32(-two_pow_59, two_pow_59, two_pow_59 * 0.5),
                0.75,
                lerp_abs,
                lerp_rel,
            ),
            approx_eq_f32(
                inverse_lerp_f32(two_pow_neg_60, two_pow_neg_59, 3.0 * two_pow_neg_60),
                2.0,
                lerp_abs,
                lerp_rel,
            ),
        );
}

// `inverse_lerp`, `vec2f`.

@expects(true)
fn test_inverse_lerp_lanes_vec2f() -> bool {
    // Lanes: midpoint; extrapolation below; reversed range beyond its end;
    // the `b` endpoint of a negative-going range.
    let a = vec2f(2.0, -1.0);
    let b = vec2f(6.0, 3.0);
    let value = vec2f(4.0, -3.0);
    return approx_eq_vec2f(inverse_lerp_vec2f(a, b, value), vec2f(0.5, -0.5), lerp_abs, lerp_rel);
}

@expects(true)
fn test_inverse_lerp_a_endpoint_vec2f() -> bool {
    let a = vec2f(2.0, -1.0);
    let b = vec2f(6.0, 3.0);
    return approx_eq_abs_vec2f(inverse_lerp_vec2f(a, b, a), vec2f(0.0), lerp_abs);
}

// `inverse_lerp`, `vec3f`.

@expects(true)
fn test_inverse_lerp_lanes_vec3f() -> bool {
    // Lanes: midpoint; extrapolation below; reversed range beyond its end;
    // the `b` endpoint of a negative-going range.
    let a = vec3f(2.0, -1.0, 8.0);
    let b = vec3f(6.0, 3.0, 4.0);
    let value = vec3f(4.0, -3.0, 2.0);
    return approx_eq_vec3f(
            inverse_lerp_vec3f(a, b, value),
            vec3f(0.5, -0.5, 1.5),
            lerp_abs,
            lerp_rel,
        );
}

@expects(true)
fn test_inverse_lerp_a_endpoint_vec3f() -> bool {
    let a = vec3f(2.0, -1.0, 8.0);
    let b = vec3f(6.0, 3.0, 4.0);
    return approx_eq_abs_vec3f(inverse_lerp_vec3f(a, b, a), vec3f(0.0), lerp_abs);
}

// `inverse_lerp`, `vec4f`.

@expects(true)
fn test_inverse_lerp_lanes_vec4f() -> bool {
    // Lanes: midpoint; extrapolation below; reversed range beyond its end;
    // the `b` endpoint of a negative-going range.
    let a = vec4f(2.0, -1.0, 8.0, 0.0);
    let b = vec4f(6.0, 3.0, 4.0, -0.5);
    let value = vec4f(4.0, -3.0, 2.0, -0.5);
    return approx_eq_vec4f(
            inverse_lerp_vec4f(a, b, value),
            vec4f(0.5, -0.5, 1.5, 1.0),
            lerp_abs,
            lerp_rel,
        );
}

@expects(true)
fn test_inverse_lerp_a_endpoint_vec4f() -> bool {
    let a = vec4f(2.0, -1.0, 8.0, 0.0);
    let b = vec4f(6.0, 3.0, 4.0, -0.5);
    return approx_eq_abs_vec4f(inverse_lerp_vec4f(a, b, a), vec4f(0.0), lerp_abs);
}

// `remap`, `f32`.

@expects(vec3<bool>(true))
fn test_remap_endpoints_and_midpoint_f32() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(remap_f32(0.0, 0.0, 10.0, 100.0, 200.0), 100.0, remap_hundreds_tol),
            approx_eq_abs_f32(remap_f32(10.0, 0.0, 10.0, 100.0, 200.0), 200.0, remap_hundreds_tol),
            approx_eq_abs_f32(remap_f32(5.0, 0.0, 10.0, 100.0, 200.0), 150.0, remap_hundreds_tol),
        );
}

@expects(vec2<bool>(true))
fn test_remap_extrapolates_f32() -> vec2<bool> {
    return vec2(
            approx_eq_abs_f32(remap_f32(15.0, 0.0, 10.0, 100.0, 200.0), 250.0, remap_hundreds_tol),
            approx_eq_abs_f32(remap_f32(-5.0, 0.0, 10.0, 100.0, 200.0), 50.0, remap_hundreds_tol),
        );
}

@expects(vec2<bool>(true))
fn test_remap_reversed_ranges_f32() -> vec2<bool> {
    // A reversed input range (`t = 0.8`) and a reversed output range (`t = 0.25`).
    return vec2(
            approx_eq_abs_f32(remap_f32(2.0, 10.0, 0.0, 0.0, 1.0), 0.8, remap_unit_tol),
            approx_eq_abs_f32(remap_f32(0.25, 0.0, 1.0, 1.0, -1.0), 0.5, remap_unit_tol),
        );
}

// `remap`, `vec2f`.

// Lanes: midpoint of `10` to `20`; the `in_a` endpoint with a reversed output;
// extrapolation to `t = 2`; a reversed input range at `t = 0.75`. The worst lane
// bound is lane `0` at `value = in_b`: 3 ULP of `t = 1` is 3.6e-7, times 10 is
// 3.6e-6, plus 2 ULP of 20, 3.8e-6, for 7.4e-6.
const remap_lanes_tol_vec2f = 0.000008;

@expects(vec2<bool>(true))
fn test_remap_lanes_vec2f() -> vec2<bool> {
    let in_a = vec2f(0.0, -2.0);
    let in_b = vec2f(10.0, 2.0);
    let out_a = vec2f(10.0, 10.0);
    let out_b = vec2f(20.0, -10.0);
    let value = vec2f(5.0, -2.0);
    return vec2(
            approx_eq_abs_vec2f(
                remap_vec2f(value, in_a, in_b, out_a, out_b),
                vec2f(15.0, 10.0),
                remap_lanes_tol_vec2f,
            ),
            // `value = in_b` maps to `out_b`.
            approx_eq_abs_vec2f(
                remap_vec2f(in_b, in_a, in_b, out_a, out_b),
                out_b,
                remap_lanes_tol_vec2f,
            ),
        );
}

// `remap`, `vec3f`.

// Lanes: midpoint of `10` to `20`; the `in_a` endpoint with a reversed output;
// extrapolation to `t = 2`; a reversed input range at `t = 0.75`. The worst lane
// bound is lane `0` at `value = in_b`: 3 ULP of `t = 1` is 3.6e-7, times 10 is
// 3.6e-6, plus 2 ULP of 20, 3.8e-6, for 7.4e-6.
const remap_lanes_tol_vec3f = 0.000008;

@expects(vec2<bool>(true))
fn test_remap_lanes_vec3f() -> vec2<bool> {
    let in_a = vec3f(0.0, -2.0, 1.0);
    let in_b = vec3f(10.0, 2.0, 2.0);
    let out_a = vec3f(10.0, 10.0, 0.0);
    let out_b = vec3f(20.0, -10.0, 4.0);
    let value = vec3f(5.0, -2.0, 3.0);
    return vec2(
            approx_eq_abs_vec3f(
                remap_vec3f(value, in_a, in_b, out_a, out_b),
                vec3f(15.0, 10.0, 8.0),
                remap_lanes_tol_vec3f,
            ),
            // `value = in_b` maps to `out_b`.
            approx_eq_abs_vec3f(
                remap_vec3f(in_b, in_a, in_b, out_a, out_b),
                out_b,
                remap_lanes_tol_vec3f,
            ),
        );
}

// `remap`, `vec4f`.

// Lanes: midpoint of `10` to `20`; the `in_a` endpoint with a reversed output;
// extrapolation to `t = 2`; a reversed input range at `t = 0.75`. The worst lane
// bound is lane `0` at `value = in_b`: 3 ULP of `t = 1` is 3.6e-7, times 10 is
// 3.6e-6, plus 2 ULP of 20, 3.8e-6, for 7.4e-6.
const remap_lanes_tol_vec4f = 0.000008;

@expects(vec2<bool>(true))
fn test_remap_lanes_vec4f() -> vec2<bool> {
    let in_a = vec4f(0.0, -2.0, 1.0, 1.0);
    let in_b = vec4f(10.0, 2.0, 2.0, 0.0);
    let out_a = vec4f(10.0, 10.0, 0.0, -1.0);
    let out_b = vec4f(20.0, -10.0, 4.0, 1.0);
    let value = vec4f(5.0, -2.0, 3.0, 0.25);
    return vec2(
            approx_eq_abs_vec4f(
                remap_vec4f(value, in_a, in_b, out_a, out_b),
                vec4f(15.0, 10.0, 8.0, 0.5),
                remap_lanes_tol_vec4f,
            ),
            // `value = in_b` maps to `out_b`.
            approx_eq_abs_vec4f(
                remap_vec4f(in_b, in_a, in_b, out_a, out_b),
                out_b,
                remap_lanes_tol_vec4f,
            ),
        );
}
