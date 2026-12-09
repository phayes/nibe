// Generated from src/shaders/math/interpolation.wesl.j2. Do not edit.
//! Interpolation helpers that complement WGSL's `mix` and `smoothstep`.
//!
//! - `inverse_lerp` finds where a value lies between two endpoints: it returns
//!   `t` such that `mix(a, b, t)` equals `value`.
//! - `remap` moves a value from one range to another by applying
//!   `inverse_lerp` on the input range and `mix` on the output range.
//! - `bilinear` blends four corner values over a unit square.
//! - `trilinear` blends eight corner values over a unit cube.
//! - `fade_cubic` and `fade_quintic` are the smooth ramps used by noise and
//!   easing, with their first and second derivatives.
//! - `smootherstep` is a clamped `fade_quintic` between two edges, smoother
//!   than WGSL's `smoothstep` at the edges.
//! - `smoothstep_or_step` follows WGSL's `smoothstep` curve between two edges,
//!   and becomes a hard step when the two edges are equal.
//! - `ease_in`, `ease_out` and `ease_in_out` are easing curves that raise the
//!   animation progress to a power: the higher the power, the slower the start,
//!   the end, or both.
//! - `ease_in_quadratic`, `ease_in_cubic`, `ease_in_quartic` and
//!   `ease_in_quintic`, with their `ease_out_` and `ease_in_out_` forms, are the
//!   same curves for a fixed power, computed by multiplication and exact at the
//!   ends.
//! - `ease_in_back`, `ease_out_back` and `ease_in_out_back` are easing curves
//!   that overshoot: they pull back below `0` before starting, run past `1`
//!   before settling, or both.
//! - `ease_in_exponential`, `ease_out_exponential` and
//!   `ease_in_out_exponential` are exponential easing curves, which change
//!   speed more sharply than the power curves.
//! - `ease_in_elastic`, `ease_out_elastic` and `ease_in_out_elastic` are easing
//!   curves that swing back and forth like a spring, around `0` before
//!   starting or around `1` before settling.
//! - `ease_in_bounce`, `ease_out_bounce` and `ease_in_out_bounce` are easing
//!   curves that bounce like a dropped ball, off `0` before starting or off `1`
//!   before settling.
//!
//! The easing curves map progress `t` from 0 to 1 onto a value that also runs
//! from 0 to 1, apart from the overshoot of the back and elastic curves.
//!
//! `inverse_lerp`, `remap`, `bilinear` and `trilinear` accept values outside
//! their ranges and extrapolate linearly. `inverse_lerp`, `remap`,
//! `smootherstep` and `smoothstep_or_step` accept reversed ranges, where the
//! first endpoint is the larger. Vector variants work component by component
//! with vector endpoints.

import nibe_gpu::math::consts::below_pi_f32;

/// Returns `(value - a) / (b - a)`: `0` at `a`, `1` at `b`, and a proportional
/// value elsewhere, including outside the range from `a` to `b`.
///
/// Requires `a` to differ from `b` in every component.
///
/// Follows WGSL `f32` evaluation: both subtractions are correctly rounded and the
/// division is within 2.5 ULP. The results at `a` and `b` are close to, but not
/// guaranteed to equal, `0` and `1`.
///
/// @family inverse_lerp
/// @variant type=f32
@must_use public fn inverse_lerp_f32(a: f32, b: f32, value: f32) -> f32 {
    return (value - a) / (b - a);
}

/// Returns `(value - a) / (b - a)`: `0` at `a`, `1` at `b`, and a proportional
/// value elsewhere, including outside the range from `a` to `b`.
///
/// Works on each component separately.
///
/// Requires `a` to differ from `b` in every component.
///
/// Follows WGSL `f32` evaluation: both subtractions are correctly rounded and the
/// division is within 2.5 ULP. The results at `a` and `b` are close to, but not
/// guaranteed to equal, `0` and `1`.
///
/// @family inverse_lerp
/// @variant type=vec2f
@must_use public fn inverse_lerp_vec2f(a: vec2f, b: vec2f, value: vec2f) -> vec2f {
    return (value - a) / (b - a);
}

/// Returns `(value - a) / (b - a)`: `0` at `a`, `1` at `b`, and a proportional
/// value elsewhere, including outside the range from `a` to `b`.
///
/// Works on each component separately.
///
/// Requires `a` to differ from `b` in every component.
///
/// Follows WGSL `f32` evaluation: both subtractions are correctly rounded and the
/// division is within 2.5 ULP. The results at `a` and `b` are close to, but not
/// guaranteed to equal, `0` and `1`.
///
/// @family inverse_lerp
/// @variant type=vec3f
@must_use public fn inverse_lerp_vec3f(a: vec3f, b: vec3f, value: vec3f) -> vec3f {
    return (value - a) / (b - a);
}

/// Returns `(value - a) / (b - a)`: `0` at `a`, `1` at `b`, and a proportional
/// value elsewhere, including outside the range from `a` to `b`.
///
/// Works on each component separately.
///
/// Requires `a` to differ from `b` in every component.
///
/// Follows WGSL `f32` evaluation: both subtractions are correctly rounded and the
/// division is within 2.5 ULP. The results at `a` and `b` are close to, but not
/// guaranteed to equal, `0` and `1`.
///
/// @family inverse_lerp
/// @variant type=vec4f
@must_use public fn inverse_lerp_vec4f(a: vec4f, b: vec4f, value: vec4f) -> vec4f {
    return (value - a) / (b - a);
}

/// Maps `value` from the range `in_a` to `in_b` onto the range `out_a` to `out_b`,
/// so `in_a` maps to `out_a` and `in_b` maps to `out_b`.
///
/// Computes `t = inverse_lerp(in_a, in_b, value)`, then returns
/// `mix(out_a, out_b, t)`, mathematically `out_a * (1 - t) + out_b * t`.
///
/// Requires `in_a` to differ from `in_b` in every component. WGSL
/// implementations may evaluate `mix` as `out_a * (1 - t) + out_b * t` or as
/// `out_a + (out_b - out_a) * t`, so every intermediate of both forms must be
/// finite: `out_a * (1 - t)`,
/// `out_b * t`, `out_b - out_a`, `(out_b - out_a) * t`, and the result. This limits
/// how far `value` may extrapolate.
///
/// Follows WGSL `f32` evaluation. The error in `t`, a few ULP, is scaled by
/// `|out_b - out_a|`, and `mix` adds rounding of its own, so results near zero can
/// have a large relative error. The results at `in_a` and `in_b` are close to, but
/// not guaranteed to equal, `out_a` and `out_b`.
///
/// @family remap
/// @variant type=f32
@must_use public fn remap_f32(value: f32, in_a: f32, in_b: f32, out_a: f32, out_b: f32) -> f32 {
    return mix(out_a, out_b, inverse_lerp_f32(in_a, in_b, value));
}

/// Maps `value` from the range `in_a` to `in_b` onto the range `out_a` to `out_b`,
/// so `in_a` maps to `out_a` and `in_b` maps to `out_b`.
///
/// Works on each component separately.
///
/// Computes `t = inverse_lerp(in_a, in_b, value)`, then returns
/// `mix(out_a, out_b, t)`, mathematically `out_a * (1 - t) + out_b * t`.
///
/// Requires `in_a` to differ from `in_b` in every component. WGSL
/// implementations may evaluate `mix` as `out_a * (1 - t) + out_b * t` or as
/// `out_a + (out_b - out_a) * t`, so every intermediate of both forms must be
/// finite: `out_a * (1 - t)`,
/// `out_b * t`, `out_b - out_a`, `(out_b - out_a) * t`, and the result. This limits
/// how far `value` may extrapolate.
///
/// Follows WGSL `f32` evaluation. The error in `t`, a few ULP, is scaled by
/// `|out_b - out_a|`, and `mix` adds rounding of its own, so results near zero can
/// have a large relative error. The results at `in_a` and `in_b` are close to, but
/// not guaranteed to equal, `out_a` and `out_b`.
///
/// @family remap
/// @variant type=vec2f
@must_use
public fn remap_vec2f(value: vec2f, in_a: vec2f, in_b: vec2f, out_a: vec2f, out_b: vec2f) -> vec2f {
    return mix(out_a, out_b, inverse_lerp_vec2f(in_a, in_b, value));
}

/// Maps `value` from the range `in_a` to `in_b` onto the range `out_a` to `out_b`,
/// so `in_a` maps to `out_a` and `in_b` maps to `out_b`.
///
/// Works on each component separately.
///
/// Computes `t = inverse_lerp(in_a, in_b, value)`, then returns
/// `mix(out_a, out_b, t)`, mathematically `out_a * (1 - t) + out_b * t`.
///
/// Requires `in_a` to differ from `in_b` in every component. WGSL
/// implementations may evaluate `mix` as `out_a * (1 - t) + out_b * t` or as
/// `out_a + (out_b - out_a) * t`, so every intermediate of both forms must be
/// finite: `out_a * (1 - t)`,
/// `out_b * t`, `out_b - out_a`, `(out_b - out_a) * t`, and the result. This limits
/// how far `value` may extrapolate.
///
/// Follows WGSL `f32` evaluation. The error in `t`, a few ULP, is scaled by
/// `|out_b - out_a|`, and `mix` adds rounding of its own, so results near zero can
/// have a large relative error. The results at `in_a` and `in_b` are close to, but
/// not guaranteed to equal, `out_a` and `out_b`.
///
/// @family remap
/// @variant type=vec3f
@must_use
public fn remap_vec3f(value: vec3f, in_a: vec3f, in_b: vec3f, out_a: vec3f, out_b: vec3f) -> vec3f {
    return mix(out_a, out_b, inverse_lerp_vec3f(in_a, in_b, value));
}

/// Maps `value` from the range `in_a` to `in_b` onto the range `out_a` to `out_b`,
/// so `in_a` maps to `out_a` and `in_b` maps to `out_b`.
///
/// Works on each component separately.
///
/// Computes `t = inverse_lerp(in_a, in_b, value)`, then returns
/// `mix(out_a, out_b, t)`, mathematically `out_a * (1 - t) + out_b * t`.
///
/// Requires `in_a` to differ from `in_b` in every component. WGSL
/// implementations may evaluate `mix` as `out_a * (1 - t) + out_b * t` or as
/// `out_a + (out_b - out_a) * t`, so every intermediate of both forms must be
/// finite: `out_a * (1 - t)`,
/// `out_b * t`, `out_b - out_a`, `(out_b - out_a) * t`, and the result. This limits
/// how far `value` may extrapolate.
///
/// Follows WGSL `f32` evaluation. The error in `t`, a few ULP, is scaled by
/// `|out_b - out_a|`, and `mix` adds rounding of its own, so results near zero can
/// have a large relative error. The results at `in_a` and `in_b` are close to, but
/// not guaranteed to equal, `out_a` and `out_b`.
///
/// @family remap
/// @variant type=vec4f
@must_use
public fn remap_vec4f(value: vec4f, in_a: vec4f, in_b: vec4f, out_a: vec4f, out_b: vec4f) -> vec4f {
    return mix(out_a, out_b, inverse_lerp_vec4f(in_a, in_b, value));
}

/// Returns the [bilinear](https://en.wikipedia.org/wiki/Bilinear_interpolation) blend of four corner values at `t` in the unit square.
///
/// The corners sit at `c00` = (0, 0), `c10` = (1, 0), `c01` = (0, 1) and
/// `c11` = (1, 1). `t.x` blends along the first axis, from `c00` to `c10` and
/// from `c01` to `c11`; `t.y` then blends between those two results.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family bilinear
/// @variant type=f32
@must_use public fn bilinear_f32(c00: f32, c10: f32, c01: f32, c11: f32, t: vec2f) -> f32 {
    return mix(mix(c00, c10, t.x), mix(c01, c11, t.x), t.y);
}

/// Returns the [bilinear](https://en.wikipedia.org/wiki/Bilinear_interpolation) blend of four corner values at `t` in the unit square.
///
/// The corners sit at `c00` = (0, 0), `c10` = (1, 0), `c01` = (0, 1) and
/// `c11` = (1, 1). `t.x` blends along the first axis, from `c00` to `c10` and
/// from `c01` to `c11`; `t.y` then blends between those two results.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family bilinear
/// @variant type=vec2f
@must_use
public fn bilinear_vec2f(c00: vec2f, c10: vec2f, c01: vec2f, c11: vec2f, t: vec2f) -> vec2f {
    return mix(mix(c00, c10, t.x), mix(c01, c11, t.x), t.y);
}

/// Returns the [bilinear](https://en.wikipedia.org/wiki/Bilinear_interpolation) blend of four corner values at `t` in the unit square.
///
/// The corners sit at `c00` = (0, 0), `c10` = (1, 0), `c01` = (0, 1) and
/// `c11` = (1, 1). `t.x` blends along the first axis, from `c00` to `c10` and
/// from `c01` to `c11`; `t.y` then blends between those two results.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family bilinear
/// @variant type=vec3f
@must_use
public fn bilinear_vec3f(c00: vec3f, c10: vec3f, c01: vec3f, c11: vec3f, t: vec2f) -> vec3f {
    return mix(mix(c00, c10, t.x), mix(c01, c11, t.x), t.y);
}

/// Returns the [bilinear](https://en.wikipedia.org/wiki/Bilinear_interpolation) blend of four corner values at `t` in the unit square.
///
/// The corners sit at `c00` = (0, 0), `c10` = (1, 0), `c01` = (0, 1) and
/// `c11` = (1, 1). `t.x` blends along the first axis, from `c00` to `c10` and
/// from `c01` to `c11`; `t.y` then blends between those two results.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family bilinear
/// @variant type=vec4f
@must_use
public fn bilinear_vec4f(c00: vec4f, c10: vec4f, c01: vec4f, c11: vec4f, t: vec2f) -> vec4f {
    return mix(mix(c00, c10, t.x), mix(c01, c11, t.x), t.y);
}

/// Returns the [trilinear](https://en.wikipedia.org/wiki/Trilinear_interpolation) blend of eight corner values at `t` in the unit cube.
///
/// Each corner is named by its position: `cXYZ` sits at (X, Y, Z), so `c000`
/// is at (0, 0, 0), `c100` at (1, 0, 0), and `c111` at (1, 1, 1). The first
/// four corners form the `z = 0` face, in the same order as `bilinear`'s
/// corners; the last four form the `z = 1` face. `t.x` and `t.y` blend each
/// face as `bilinear` does, and `t.z` then blends between the two faces.
///
/// At `t.z = 0` the result equals `bilinear` of the first four corners at
/// `t.xy` exactly, for any `t.xy`, so a 3D lookup on the near face matches the
/// 2D one.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family trilinear
/// @variant type=f32
@must_use
public fn trilinear_f32(
    c000: f32,
    c100: f32,
    c010: f32,
    c110: f32,
    c001: f32,
    c101: f32,
    c011: f32,
    c111: f32,
    t: vec3f,
) -> f32 {
    let near = bilinear_f32(c000, c100, c010, c110, t.xy);
    let far = bilinear_f32(c001, c101, c011, c111, t.xy);
    return mix(near, far, t.z);
}

/// Returns the [trilinear](https://en.wikipedia.org/wiki/Trilinear_interpolation) blend of eight corner values at `t` in the unit cube.
///
/// Each corner is named by its position: `cXYZ` sits at (X, Y, Z), so `c000`
/// is at (0, 0, 0), `c100` at (1, 0, 0), and `c111` at (1, 1, 1). The first
/// four corners form the `z = 0` face, in the same order as `bilinear`'s
/// corners; the last four form the `z = 1` face. `t.x` and `t.y` blend each
/// face as `bilinear` does, and `t.z` then blends between the two faces.
///
/// At `t.z = 0` the result equals `bilinear` of the first four corners at
/// `t.xy` exactly, for any `t.xy`, so a 3D lookup on the near face matches the
/// 2D one.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family trilinear
/// @variant type=vec2f
@must_use
public fn trilinear_vec2f(
    c000: vec2f,
    c100: vec2f,
    c010: vec2f,
    c110: vec2f,
    c001: vec2f,
    c101: vec2f,
    c011: vec2f,
    c111: vec2f,
    t: vec3f,
) -> vec2f {
    let near = bilinear_vec2f(c000, c100, c010, c110, t.xy);
    let far = bilinear_vec2f(c001, c101, c011, c111, t.xy);
    return mix(near, far, t.z);
}

/// Returns the [trilinear](https://en.wikipedia.org/wiki/Trilinear_interpolation) blend of eight corner values at `t` in the unit cube.
///
/// Each corner is named by its position: `cXYZ` sits at (X, Y, Z), so `c000`
/// is at (0, 0, 0), `c100` at (1, 0, 0), and `c111` at (1, 1, 1). The first
/// four corners form the `z = 0` face, in the same order as `bilinear`'s
/// corners; the last four form the `z = 1` face. `t.x` and `t.y` blend each
/// face as `bilinear` does, and `t.z` then blends between the two faces.
///
/// At `t.z = 0` the result equals `bilinear` of the first four corners at
/// `t.xy` exactly, for any `t.xy`, so a 3D lookup on the near face matches the
/// 2D one.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family trilinear
/// @variant type=vec3f
@must_use
public fn trilinear_vec3f(
    c000: vec3f,
    c100: vec3f,
    c010: vec3f,
    c110: vec3f,
    c001: vec3f,
    c101: vec3f,
    c011: vec3f,
    c111: vec3f,
    t: vec3f,
) -> vec3f {
    let near = bilinear_vec3f(c000, c100, c010, c110, t.xy);
    let far = bilinear_vec3f(c001, c101, c011, c111, t.xy);
    return mix(near, far, t.z);
}

/// Returns the [trilinear](https://en.wikipedia.org/wiki/Trilinear_interpolation) blend of eight corner values at `t` in the unit cube.
///
/// Each corner is named by its position: `cXYZ` sits at (X, Y, Z), so `c000`
/// is at (0, 0, 0), `c100` at (1, 0, 0), and `c111` at (1, 1, 1). The first
/// four corners form the `z = 0` face, in the same order as `bilinear`'s
/// corners; the last four form the `z = 1` face. `t.x` and `t.y` blend each
/// face as `bilinear` does, and `t.z` then blends between the two faces.
///
/// At `t.z = 0` the result equals `bilinear` of the first four corners at
/// `t.xy` exactly, for any `t.xy`, so a 3D lookup on the near face matches the
/// 2D one.
///
/// Each component blends the matching components of the corners, with the same
/// `t` for every component.
///
/// `t` outside [0, 1] extrapolates linearly along each axis.
///
/// WGSL implementations may evaluate `mix` as
/// `a * (1 - s) + b * s` or as `a + (b - a) * s`, so every intermediate of both
/// forms must be finite. This limits how far `t` may extrapolate.
///
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners are close
/// to, but not guaranteed to equal, the corner values: when corners differ
/// greatly in magnitude, `a + (b - a) * s` can lose the smaller one.
///
/// @family trilinear
/// @variant type=vec4f
@must_use
public fn trilinear_vec4f(
    c000: vec4f,
    c100: vec4f,
    c010: vec4f,
    c110: vec4f,
    c001: vec4f,
    c101: vec4f,
    c011: vec4f,
    c111: vec4f,
    t: vec3f,
) -> vec4f {
    let near = bilinear_vec4f(c000, c100, c010, c110, t.xy);
    let far = bilinear_vec4f(c001, c101, c011, c111, t.xy);
    return mix(near, far, t.z);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=f32
@must_use public fn fade_cubic_f32(t: f32) -> f32 {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of `fade_cubic` at `t`: `6t(1 - t)`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=f32
@must_use public fn fade_cubic_derivative_f32(t: f32) -> f32 {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of `fade_cubic` at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=f32
@must_use public fn fade_cubic_second_derivative_f32(t: f32) -> f32 {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// For a clamped version between two edges, use `smootherstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=f32
@must_use public fn fade_quintic_f32(t: f32) -> f32 {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of `fade_quintic` at `t`: `30t^2(t - 1)^2`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=f32
@must_use public fn fade_quintic_derivative_f32(t: f32) -> f32 {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of `fade_quintic` at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=f32
@must_use public fn fade_quintic_second_derivative_f32(t: f32) -> f32 {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec2f
@must_use public fn fade_cubic_vec2f(t: vec2f) -> vec2f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of `fade_cubic` at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec2f
@must_use public fn fade_cubic_derivative_vec2f(t: vec2f) -> vec2f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of `fade_cubic` at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec2f
@must_use public fn fade_cubic_second_derivative_vec2f(t: vec2f) -> vec2f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use `smootherstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec2f
@must_use public fn fade_quintic_vec2f(t: vec2f) -> vec2f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of `fade_quintic` at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec2f
@must_use public fn fade_quintic_derivative_vec2f(t: vec2f) -> vec2f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of `fade_quintic` at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec2f
@must_use public fn fade_quintic_second_derivative_vec2f(t: vec2f) -> vec2f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec3f
@must_use public fn fade_cubic_vec3f(t: vec3f) -> vec3f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of `fade_cubic` at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec3f
@must_use public fn fade_cubic_derivative_vec3f(t: vec3f) -> vec3f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of `fade_cubic` at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec3f
@must_use public fn fade_cubic_second_derivative_vec3f(t: vec3f) -> vec3f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use `smootherstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec3f
@must_use public fn fade_quintic_vec3f(t: vec3f) -> vec3f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of `fade_quintic` at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec3f
@must_use public fn fade_quintic_derivative_vec3f(t: vec3f) -> vec3f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of `fade_quintic` at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec3f
@must_use public fn fade_quintic_second_derivative_vec3f(t: vec3f) -> vec3f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns the cubic fade `3t^2 - 2t^3` of `t`: `0` at `0`, `1` at `1`, with
/// zero slope at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use WGSL's `smoothstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic
/// @variant type=vec4f
@must_use public fn fade_cubic_vec4f(t: vec4f) -> vec4f {
    return t * t * (3.0 - 2.0 * t);
}

/// Returns the first derivative of `fade_cubic` at `t`: `6t(1 - t)`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_derivative
/// @variant type=vec4f
@must_use public fn fade_cubic_derivative_vec4f(t: vec4f) -> vec4f {
    return 6.0 * t * (1.0 - t);
}

/// Returns the second derivative of `fade_cubic` at `t`: `6 - 12t`.
/// It is `6` at `0` and `-6` at `1`, so `fade_cubic` is not smooth to the second
/// derivative where it joins constant values.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_cubic_second_derivative
/// @variant type=vec4f
@must_use public fn fade_cubic_second_derivative_vec4f(t: vec4f) -> vec4f {
    return 6.0 - 12.0 * t;
}

/// Returns the quintic fade `6t^5 - 15t^4 + 10t^3` of `t`: `0` at `0`, `1` at
/// `1`, with zero first and second derivatives at both ends.
///
/// Works on each component separately.
///
/// For a clamped version between two edges, use `smootherstep`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic
/// @variant type=vec4f
@must_use public fn fade_quintic_vec4f(t: vec4f) -> vec4f {
    return t * t * t * (t * (t * 6.0 - 15.0) + 10.0);
}

/// Returns the first derivative of `fade_quintic` at `t`: `30t^2(t - 1)^2`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_derivative
/// @variant type=vec4f
@must_use public fn fade_quintic_derivative_vec4f(t: vec4f) -> vec4f {
    return 30.0 * t * t * (t * (t - 2.0) + 1.0);
}

/// Returns the second derivative of `fade_quintic` at `t`:
/// `60t(t - 1)(2t - 1)`. It is `0` at `0` and at `1`.
///
/// Works on each component separately.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exact. Elsewhere, expect a few ULP of
/// rounding error relative to the polynomial's largest term.
///
/// @family fade_quintic_second_derivative
/// @variant type=vec4f
@must_use public fn fade_quintic_second_derivative_vec4f(t: vec4f) -> vec4f {
    return 60.0 * t * (t * (2.0 * t - 3.0) + 1.0);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// `fade_quintic`. Values at or beyond either edge give exactly `0` or `1`.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=f32
@must_use public fn smootherstep_f32(edge0: f32, edge1: f32, x: f32) -> f32 {
    let t = clamp(inverse_lerp_f32(edge0, edge1, x), 0.0, 1.0);
    return fade_quintic_f32(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// `fade_quintic`. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec2f
@must_use public fn smootherstep_vec2f(edge0: vec2f, edge1: vec2f, x: vec2f) -> vec2f {
    let t = clamp(inverse_lerp_vec2f(edge0, edge1, x), vec2f(0.0), vec2f(1.0));
    return fade_quintic_vec2f(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// `fade_quintic`. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec3f
@must_use public fn smootherstep_vec3f(edge0: vec3f, edge1: vec3f, x: vec3f) -> vec3f {
    let t = clamp(inverse_lerp_vec3f(edge0, edge1, x), vec3f(0.0), vec3f(1.0));
    return fade_quintic_vec3f(t);
}

/// Returns a smooth step from `0` at `edge0` to `1` at `edge1`, following
/// `fade_quintic`. Values at or beyond either edge give exactly `0` or `1`.
///
/// Works on each component separately.
///
/// Like WGSL's `smoothstep`, but its first and second derivatives are zero at
/// both edges, so it joins the constant regions more smoothly.
///
/// `edge0` may be larger than `edge1`; the result still runs from `0` at
/// `edge0` to `1` at `edge1`.
///
/// Requires `edge0` to differ from `edge1` in every component.
///
/// @family smootherstep
/// @variant type=vec4f
@must_use public fn smootherstep_vec4f(edge0: vec4f, edge1: vec4f, x: vec4f) -> vec4f {
    let t = clamp(inverse_lerp_vec4f(edge0, edge1, x), vec4f(0.0), vec4f(1.0));
    return fade_quintic_vec4f(t);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=f32
@must_use public fn smoothstep_or_step_f32(edge0: f32, edge1: f32, x: f32) -> f32 {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == 0.0;
    let t = clamp((x - edge0) / select(width, 1.0, hard), 0.0, 1.0);
    return select(fade_cubic_f32(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec2f
@must_use public fn smoothstep_or_step_vec2f(edge0: vec2f, edge1: vec2f, x: vec2f) -> vec2f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec2f(0.0);
    let t = clamp((x - edge0) / select(width, vec2f(1.0), hard), vec2f(0.0), vec2f(1.0));
    return select(fade_cubic_vec2f(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec3f
@must_use public fn smoothstep_or_step_vec3f(edge0: vec3f, edge1: vec3f, x: vec3f) -> vec3f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec3f(0.0);
    let t = clamp((x - edge0) / select(width, vec3f(1.0), hard), vec3f(0.0), vec3f(1.0));
    return select(fade_cubic_vec3f(t), step(edge0, x), hard);
}

/// Returns WGSL's `smoothstep` curve from `0` at `edge0` to `1` at `edge1`, or a
/// hard step at `edge0` when the edges are equal.
///
/// Works on each component separately.
///
/// When the edges differ, the result is `3t^2 - 2t^3` with
/// `t = (x - edge0) / (edge1 - edge0)` clamped to [0, 1], as WGSL's
/// `smoothstep` computes it. Values at or beyond either edge give exactly `0`
/// or `1`. `edge0` may be larger than `edge1`; the result still runs from `0`
/// at `edge0` to `1` at `edge1`, so it falls as `x` grows.
///
/// When the edges are equal, the result is `step(edge0, x)`: `0` for
/// `x < edge0` and `1` for `x >= edge0`. Use this function when a computed
/// transition width can shrink to zero, where WGSL's `smoothstep` gives an
/// indeterminate result.
///
/// Follows WGSL `f32` evaluation. Inside the edges the division is within
/// 2.5 ULP, which the curve scales by at most its largest slope, `1.5`.
///
/// @family smoothstep_or_step
/// @variant type=vec4f
@must_use public fn smoothstep_or_step_vec4f(edge0: vec4f, edge1: vec4f, x: vec4f) -> vec4f {
    // Divide by one in hard-step lanes, so no lane divides by zero.
    let width = edge1 - edge0;
    let hard = width == vec4f(0.0);
    let t = clamp((x - edge0) / select(width, vec4f(1.0), hard), vec4f(0.0), vec4f(1.0));
    return select(fade_cubic_vec4f(t), step(edge0, x), hard);
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=f32
@must_use public fn ease_in_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is `ease_in` turned upside down and reversed in time.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=f32
@must_use public fn ease_out_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return 1.0 - pow(1.0 - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in` over the first half, compressed to end at `0.5`,
/// and `ease_out` over the second half.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=f32
@must_use public fn ease_in_out_f32(t: f32, power: f32) -> f32 {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, 1.0 - s), power);
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec2f
@must_use public fn ease_in_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is `ease_in` turned upside down and reversed in time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec2f
@must_use public fn ease_out_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec2f(1.0) - pow(vec2f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in` over the first half, compressed to end at `0.5`,
/// and `ease_out` over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec2f
@must_use public fn ease_in_out_vec2f(t: vec2f, power: vec2f) -> vec2f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec2f(1.0) - s), power);
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec3f
@must_use public fn ease_in_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is `ease_in` turned upside down and reversed in time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec3f
@must_use public fn ease_out_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec3f(1.0) - pow(vec3f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in` over the first half, compressed to end at `0.5`,
/// and `ease_out` over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec3f
@must_use public fn ease_in_out_vec3f(t: vec3f, power: vec3f) -> vec3f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec3f(1.0) - s), power);
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns `t^power`, an easing curve that starts slowly and speeds up towards
/// `1`.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start fast and slow down instead, with an
/// infinite slope at `t = 0`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in
/// @variant type=vec4f
@must_use public fn ease_in_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps the base of `pow` from going negative when the compiler
    // fuses the caller's arithmetic, leaving a nominal `0` slightly below it.
    return pow(saturate(t), power);
}

/// Returns `1 - (1 - t)^power`, an easing curve that starts fast and slows down
/// as it reaches `1`. It is `ease_in` turned upside down and reversed in time.
///
/// Works on each component separately, with the matching component of `power`.
///
/// `power` sets how sharp the curve is: `1` is linear, `2` quadratic, `3`
/// cubic. Powers between `0` and `1` start slowly and speed up instead, with an
/// infinite slope at `t = 1`.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_out
/// @variant type=vec4f
@must_use public fn ease_out_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps `1 - t` from going negative at `t = 1` when the compiler
    // fuses it with the multiply that computed `t`.
    return vec4f(1.0) - pow(vec4f(1.0) - saturate(t), power);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in` over the first half, compressed to end at `0.5`,
/// and `ease_out` over the second half.
///
/// Works on each component separately, with the matching component of `power`.
///
/// The curve is `0.5 * (2t)^power` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^power` above, so it passes through `0.5` at `t = 0.5`
/// and is symmetric about that point. `power` sets how sharp it is: `1` is
/// linear.
///
/// The two halves meet at `t = 0.5` with the same slope, `power`, but the
/// curvature jumps there from `2 * power * (power - 1)` to its negative, so the
/// motion's acceleration changes abruptly unless `power` is `1`. Powers below
/// `1` give an infinite slope at both ends.
///
/// Clamps `t` to [0, 1] first, so values below `0` give the result at `0` and
/// values above `1` the result at `1`.
///
/// Requires `0 < power <= 64`.
///
/// Accuracy follows WGSL's `pow`. The absolute error grows linearly with the
/// power: it is at most about `power * 4e-7 + 1e-6`, so under `3e-5` at the
/// largest allowed power. Results near `0` can therefore have a large relative
/// error. The results at `t = 0` and `t = 1` are close to, but not guaranteed to
/// equal, `0` and `1`.
///
/// Where the base of the power is `0`, WGSL evaluates `pow` through `log2(0)`,
/// which is outside its finite-math rules. A result of `0` there has been
/// confirmed on Metal only.
///
/// @family ease_in_out
/// @variant type=vec4f
@must_use public fn ease_in_out_vec4f(t: vec4f, power: vec4f) -> vec4f {
    // Clamping keeps the base of `pow` from going negative at either end when
    // the compiler fuses `t` or `1 - t` with the caller's arithmetic.
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * pow(2.0 * min(s, vec4f(1.0) - s), power);
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as `ease_in` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=f32
@must_use public fn ease_in_quadratic_f32(t: f32) -> f32 {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quadratic` turned upside down and
/// reversed in time.
///
/// Follows the same curve as `ease_out` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=f32
@must_use public fn ease_out_quadratic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quadratic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quadratic` over the second half.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `2`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=f32
@must_use public fn ease_in_out_quadratic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * (x * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec2f
@must_use public fn ease_in_quadratic_vec2f(t: vec2f) -> vec2f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quadratic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec2f
@must_use public fn ease_out_quadratic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quadratic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quadratic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `2`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec2f
@must_use public fn ease_in_out_quadratic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec3f
@must_use public fn ease_in_quadratic_vec3f(t: vec3f) -> vec3f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quadratic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec3f
@must_use public fn ease_out_quadratic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quadratic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quadratic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `2`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec3f
@must_use public fn ease_in_out_quadratic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^2`, the square of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quadratic
/// @variant type=vec4f
@must_use public fn ease_in_quadratic_vec4f(t: vec4f) -> vec4f {
    return t * t;
}

/// Returns `1 - (1 - t)^2`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quadratic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `2`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quadratic
/// @variant type=vec4f
@must_use public fn ease_out_quadratic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quadratic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quadratic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^2` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^2` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `2`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `2`, but the
/// curvature jumps there from `4` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quadratic
/// @variant type=vec4f
@must_use public fn ease_in_out_quadratic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * (x * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as `ease_in` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=f32
@must_use public fn ease_in_cubic_f32(t: f32) -> f32 {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_cubic` turned upside down and
/// reversed in time.
///
/// Follows the same curve as `ease_out` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=f32
@must_use public fn ease_out_cubic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_cubic` over the first half, compressed to
/// end at `0.5`, and `ease_out_cubic` over the second half.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `3`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=f32
@must_use public fn ease_in_out_cubic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * (x * x * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec2f
@must_use public fn ease_in_cubic_vec2f(t: vec2f) -> vec2f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_cubic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec2f
@must_use public fn ease_out_cubic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_cubic` over the first half, compressed to
/// end at `0.5`, and `ease_out_cubic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `3`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec2f
@must_use public fn ease_in_out_cubic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec3f
@must_use public fn ease_in_cubic_vec3f(t: vec3f) -> vec3f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_cubic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec3f
@must_use public fn ease_out_cubic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_cubic` over the first half, compressed to
/// end at `0.5`, and `ease_out_cubic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `3`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec3f
@must_use public fn ease_in_out_cubic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^3`, the cube of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_cubic
/// @variant type=vec4f
@must_use public fn ease_in_cubic_vec4f(t: vec4f) -> vec4f {
    return t * t * t;
}

/// Returns `1 - (1 - t)^3`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_cubic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `3`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_cubic
/// @variant type=vec4f
@must_use public fn ease_out_cubic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - u * u * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_cubic` over the first half, compressed to
/// end at `0.5`, and `ease_out_cubic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^3` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^3` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `3`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `3`, but the
/// curvature jumps there from `12` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_cubic
/// @variant type=vec4f
@must_use public fn ease_in_out_cubic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * (x * x * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as `ease_in` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=f32
@must_use public fn ease_in_quartic_f32(t: f32) -> f32 {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quartic` turned upside down and
/// reversed in time.
///
/// Follows the same curve as `ease_out` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=f32
@must_use public fn ease_out_quartic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quartic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quartic` over the second half.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `4`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=f32
@must_use public fn ease_in_out_quartic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec2f
@must_use public fn ease_in_quartic_vec2f(t: vec2f) -> vec2f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quartic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec2f
@must_use public fn ease_out_quartic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quartic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quartic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `4`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec2f
@must_use public fn ease_in_out_quartic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec3f
@must_use public fn ease_in_quartic_vec3f(t: vec3f) -> vec3f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quartic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec3f
@must_use public fn ease_out_quartic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quartic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quartic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `4`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec3f
@must_use public fn ease_in_out_quartic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^4`, the fourth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quartic
/// @variant type=vec4f
@must_use public fn ease_in_quartic_vec4f(t: vec4f) -> vec4f {
    return (t * t) * (t * t);
}

/// Returns `1 - (1 - t)^4`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quartic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `4`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quartic
/// @variant type=vec4f
@must_use public fn ease_out_quartic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - (u * u) * (u * u);
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quartic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quartic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^4` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^4` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `4`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `4`, but the
/// curvature jumps there from `24` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quartic
/// @variant type=vec4f
@must_use public fn ease_in_out_quartic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x));
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Follows the same curve as `ease_in` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=f32
@must_use public fn ease_in_quintic_f32(t: f32) -> f32 {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quintic` turned upside down and
/// reversed in time.
///
/// Follows the same curve as `ease_out` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=f32
@must_use public fn ease_out_quintic_f32(t: f32) -> f32 {
    let u = 1.0 - t;
    return 1.0 - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quintic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quintic` over the second half.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `5`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=f32
@must_use public fn ease_in_out_quintic_f32(t: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, 1.0 - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec2f
@must_use public fn ease_in_quintic_vec2f(t: vec2f) -> vec2f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quintic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec2f
@must_use public fn ease_out_quintic_vec2f(t: vec2f) -> vec2f {
    let u = vec2f(1.0) - t;
    return vec2f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quintic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quintic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `5`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec2f
@must_use public fn ease_in_out_quintic_vec2f(t: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec2f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec3f
@must_use public fn ease_in_quintic_vec3f(t: vec3f) -> vec3f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quintic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec3f
@must_use public fn ease_out_quintic_vec3f(t: vec3f) -> vec3f {
    let u = vec3f(1.0) - t;
    return vec3f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quintic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quintic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `5`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec3f
@must_use public fn ease_in_out_quintic_vec3f(t: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec3f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns `t^5`, the fifth power of `t`: an easing curve that
/// starts slowly and speeds up towards `1`.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_in` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect a
/// few ULP of rounding error relative to the result.
///
/// @family ease_in_quintic
/// @variant type=vec4f
@must_use public fn ease_in_quintic_vec4f(t: vec4f) -> vec4f {
    return (t * t) * (t * t) * t;
}

/// Returns `1 - (1 - t)^5`, an easing curve that starts fast and slows
/// down as it reaches `1`. It is `ease_in_quintic` turned upside down and
/// reversed in time.
///
/// Works on each component separately.
///
/// Follows the same curve as `ease_out` with power `5`, computed by
/// multiplication instead of `pow`.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere inside
/// [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_out_quintic
/// @variant type=vec4f
@must_use public fn ease_out_quintic_vec4f(t: vec4f) -> vec4f {
    let u = vec4f(1.0) - t;
    return vec4f(1.0) - (u * u) * (u * u) * u;
}

/// Returns an easing curve that starts slowly, speeds up through the middle and
/// slows down again: `ease_in_quintic` over the first half, compressed to
/// end at `0.5`, and `ease_out_quintic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * (2t)^5` for `t <= 0.5` and
/// `1 - 0.5 * (2 - 2t)^5` above, so it passes through exactly `0.5` at
/// `t = 0.5` and is symmetric about that point. It follows the same curve as
/// `ease_in_out` with power `5`, computed by multiplication instead
/// of `pow`.
///
/// The two halves meet at `t = 0.5` with the same slope, `5`, but the
/// curvature jumps there from `40` to its negative.
///
/// Does not clamp: outside [0, 1] the polynomial continues. Requires
/// `|t| <= 2^23`, so that every intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`. Elsewhere
/// inside [0, 1], the absolute error is at most about `4e-7`.
///
/// @family ease_in_out_quintic
/// @variant type=vec4f
@must_use public fn ease_in_out_quintic_vec4f(t: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let x = 2.0 * min(t, vec4f(1.0) - t);
    let half = 0.5 * ((x * x) * (x * x) * x);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=f32
@must_use public fn ease_in_back_f32(t: f32, overshoot: f32) -> f32 {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - 1.0));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// `ease_in_back` turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=f32
@must_use public fn ease_out_back_f32(t: f32, overshoot: f32) -> f32 {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - 1.0;
    return 1.0 + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: `ease_in_back` over the first
/// half, compressed to end at `0.5`, and `ease_out_back` over the second half.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=f32
@must_use public fn ease_in_out_back_f32(t: f32, overshoot: f32) -> f32 {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_f32(2.0 * min(t, 1.0 - t), overshoot);
    return select(half, 1.0 - half, t > 0.5);
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec2f
@must_use public fn ease_in_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec2f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// `ease_in_back` turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec2f
@must_use public fn ease_out_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec2f(1.0);
    return vec2f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: `ease_in_back` over the first
/// half, compressed to end at `0.5`, and `ease_out_back` over the second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec2f
@must_use public fn ease_in_out_back_vec2f(t: vec2f, overshoot: vec2f) -> vec2f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec2f(2.0 * min(t, vec2f(1.0) - t), overshoot);
    return select(half, vec2f(1.0) - half, t > vec2f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec3f
@must_use public fn ease_in_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec3f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// `ease_in_back` turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec3f
@must_use public fn ease_out_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec3f(1.0);
    return vec3f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: `ease_in_back` over the first
/// half, compressed to end at `0.5`, and `ease_out_back` over the second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec3f
@must_use public fn ease_in_out_back_vec3f(t: vec3f, overshoot: vec3f) -> vec3f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec3f(2.0 * min(t, vec3f(1.0) - t), overshoot);
    return select(half, vec3f(1.0) - half, t > vec3f(0.5));
}

/// Returns an easing curve that first pulls back below `0`, then accelerates
/// to `1`: `t^2 * ((overshoot + 1) * t - overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve pulls back. `0` gives the plain cubic
/// `t^3`; the conventional `1.70158` dips to about `-0.1`. Larger values dip
/// further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_in_back
/// @variant type=vec4f
@must_use public fn ease_in_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Written so that `t = 0` and `t = 1` give exact results.
    return t * t * (t + overshoot * (t - vec4f(1.0)));
}

/// Returns an easing curve that runs past `1`, then settles back to it:
/// `ease_in_back` turned upside down and reversed in time,
/// `1 + (t - 1)^2 * ((overshoot + 1) * (t - 1) + overshoot)`.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// `overshoot` sets how far the curve runs past `1`. `0` gives the plain cubic
/// `1 - (1 - t)^3`; the conventional `1.70158` peaks at about `1.1`. Larger
/// values run further.
///
/// Does not clamp: outside [0, 1] the cubic continues. Requires `|t| <= 2^24`
/// and `|overshoot| <= 2^24`, so that every intermediate stays finite.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`, for any `overshoot`.
/// Elsewhere, expect a few ULP of rounding error relative to the polynomial's
/// largest term.
///
/// @family ease_out_back
/// @variant type=vec4f
@must_use public fn ease_out_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Written so that `t = 0` and `t = 1` give exact results.
    let u = t - vec4f(1.0);
    return vec4f(1.0) + u * u * (u + overshoot * t);
}

/// Returns an easing curve that pulls back below `0`, accelerates through the
/// middle, runs past `1` and settles back to it: `ease_in_back` over the first
/// half, compressed to end at `0.5`, and `ease_out_back` over the second half.
///
/// Works on each component separately, with the matching component of
/// `overshoot`.
///
/// The curve is `0.5 * ease_in_back(2t, overshoot)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_back(2 - 2t, overshoot)` above, so it passes through
/// exactly `0.5` at `t = 0.5` and is symmetric about that point.
///
/// `overshoot` is used as given, so the halving makes each swing half as deep as
/// in `ease_in_back`: `1.70158` dips to about `-0.05` and peaks at about `1.05`.
/// Penner's in-out back curve multiplies the overshoot by `1.525` instead. To
/// match it, pass `1.70158 * 1.525`, about `2.5949`, which dips to about `-0.1`
/// and peaks at about `1.1`, like `ease_in_back` and `ease_out_back` with
/// `1.70158`.
///
/// Does not clamp: below `0` and above `1` the cubic of the nearer half
/// continues. Requires `|t| <= 2^23` and `|overshoot| <= 2^24`, so that every
/// intermediate stays finite.
///
/// Results at `t = 0`, `0.5` and `1` are exactly `0`, `0.5` and `1`, for any
/// `overshoot`. Elsewhere, expect a few ULP of rounding error relative to the
/// polynomial's largest term.
///
/// @family ease_in_out_back
/// @variant type=vec4f
@must_use public fn ease_in_out_back_vec4f(t: vec4f, overshoot: vec4f) -> vec4f {
    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_back_vec4f(2.0 * min(t, vec4f(1.0) - t), overshoot);
    return select(half, vec4f(1.0) - half, t > vec4f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=f32
@must_use public fn ease_in_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: `ease_in_elastic` turned upside down and
/// reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=f32
@must_use public fn ease_out_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: `ease_in_elastic` over the first half,
/// compressed to end at `0.5`, and `ease_out_elastic` over the second half.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=f32
@must_use public fn ease_in_out_elastic_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec2f
@must_use public fn ease_in_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: `ease_in_elastic` turned upside down and
/// reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec2f
@must_use public fn ease_out_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: `ease_in_elastic` over the first half,
/// compressed to end at `0.5`, and `ease_out_elastic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec2f
@must_use public fn ease_in_out_elastic_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec3f
@must_use public fn ease_in_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: `ease_in_elastic` turned upside down and
/// reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec3f
@must_use public fn ease_out_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: `ease_in_elastic` over the first half,
/// compressed to end at `0.5`, and `ease_out_elastic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec3f
@must_use public fn ease_in_out_elastic_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that swings around `0` with growing amplitude, then
/// rises to `1`: `2^(10(t - 1)) * sin(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its deepest swing, to about
/// `-0.36` near `t = 0.86`, comes just before it rises to `1`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_elastic
/// @variant type=vec4f
@must_use public fn ease_in_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `sin` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the sine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = -exp2(10.0 * s - 10.0) * sin(below_pi_f32 * half_turns);

    // `sin` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that runs past `1`, then swings around it with
/// shrinking amplitude as it settles: `ease_in_elastic` turned upside down and
/// reversed in time, `1 - 2^(-10t) * cos(6.5π t)`.
///
/// Works on each component separately.
///
/// The curve makes three and a quarter oscillations. Its largest swing, to about
/// `1.36` near `t = 0.14`, comes first.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_out_elastic
/// @variant type=vec4f
@must_use public fn ease_out_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Wrap the phase, `3.25 * s` turns, to one cycle and shift it by half a
    // turn, so the `cos` argument stays in [-π, π], where WGSL bounds its
    // error. The shift flips the sign of the cosine.
    let half_turns = 2.0 * fract(3.25 * s) - 1.0;
    let curve = 1.0 + exp2(-10.0 * s) * cos(below_pi_f32 * half_turns);

    // `cos` and `exp2` are only approximate, so pin the ends.
    return select(curve, s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that swings around `0`, crosses the middle, then
/// swings around `1` as it settles: `ease_in_elastic` over the first half,
/// compressed to end at `0.5`, and `ease_out_elastic` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_elastic(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_elastic(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point. It swings to about `-0.18`
/// and `1.18`.
///
/// Each half has the full three and a quarter oscillations, so the curve swings
/// twice as fast as `ease_in_elastic` or `ease_out_elastic`.
///
/// This is the elastic curve with frequency `13π/2` and a `2^±10` envelope, the
/// form glsl-easings uses. Its values differ from the Penner and easings.net
/// elastic curves, which use a period of `0.3`. It is continuous at both ends,
/// so the exact `0` and `1` there come with no jump. The shape is fixed: there
/// is no amplitude or period parameter.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, accuracy
/// follows WGSL's `sin` and `cos`, whose absolute error WGSL bounds only to
/// `2^-11`, about `4.9e-4`. The absolute error of the result is at most about
/// `5e-4`.
///
/// @family ease_in_out_elastic
/// @variant type=vec4f
@must_use public fn ease_in_out_elastic_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_elastic_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=f32
@must_use public fn ease_out_bounce_f32(t: f32) -> f32 {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(select(select(2.625, 2.25, x < 2.5), 1.5, x < 2.0), 0.0, x < 1.0);
    let low = select(select(select(0.984375, 0.9375, x < 2.5), 0.75, x < 2.0), 0.0, x < 1.0);
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: `ease_out_bounce` turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=f32
@must_use public fn ease_in_bounce_f32(t: f32) -> f32 {
    return 1.0 - ease_out_bounce_f32(1.0 - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: `ease_in_bounce` over the first half,
/// compressed to end at `0.5`, and `ease_out_bounce` over the second half.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=f32
@must_use public fn ease_in_out_bounce_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec2f
@must_use public fn ease_out_bounce_vec2f(t: vec2f) -> vec2f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec2f(2.625), vec2f(2.25), x < vec2f(2.5)), vec2f(1.5), x < vec2f(2.0)),
            vec2f(0.0),
            x < vec2f(1.0),
        );
    let low = select(
            select(
                select(vec2f(0.984375), vec2f(0.9375), x < vec2f(2.5)),
                vec2f(0.75),
                x < vec2f(2.0),
            ),
            vec2f(0.0),
            x < vec2f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: `ease_out_bounce` turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec2f
@must_use public fn ease_in_bounce_vec2f(t: vec2f) -> vec2f {
    return vec2f(1.0) - ease_out_bounce_vec2f(vec2f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: `ease_in_bounce` over the first half,
/// compressed to end at `0.5`, and `ease_out_bounce` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec2f
@must_use public fn ease_in_out_bounce_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec3f
@must_use public fn ease_out_bounce_vec3f(t: vec3f) -> vec3f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec3f(2.625), vec3f(2.25), x < vec3f(2.5)), vec3f(1.5), x < vec3f(2.0)),
            vec3f(0.0),
            x < vec3f(1.0),
        );
    let low = select(
            select(
                select(vec3f(0.984375), vec3f(0.9375), x < vec3f(2.5)),
                vec3f(0.75),
                x < vec3f(2.0),
            ),
            vec3f(0.0),
            x < vec3f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: `ease_out_bounce` turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec3f
@must_use public fn ease_in_bounce_vec3f(t: vec3f) -> vec3f {
    return vec3f(1.0) - ease_out_bounce_vec3f(vec3f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: `ease_in_bounce` over the first half,
/// compressed to end at `0.5`, and `ease_out_bounce` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec3f
@must_use public fn ease_in_out_bounce_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that rises to `1` like a falling ball, then bounces
/// off it three times, each bounce lower than the last.
///
/// Works on each component separately.
///
/// With `x = 2.75t`, the curve is made of four parabolas:
///
/// - `x^2` for `x < 1`, the fall;
/// - `(x - 1.5)^2 + 0.75` for `1 <= x < 2`, dipping to `0.75`;
/// - `(x - 2.25)^2 + 0.9375` for `2 <= x < 2.5`, dipping to `0.9375`;
/// - `(x - 2.625)^2 + 0.984375` for `x >= 2.5`, dipping to `0.984375`.
///
/// It touches `1` at `t = 4/11`, `8/11` and `10/11`, where its slope changes
/// sign, and ends there at `t = 1`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_out_bounce
/// @variant type=vec4f
@must_use public fn ease_out_bounce_vec4f(t: vec4f) -> vec4f {
    let x = 2.75 * saturate(t);

    // Pick the parabola's centre and the height of its lowest point.
    let centre = select(
            select(select(vec4f(2.625), vec4f(2.25), x < vec4f(2.5)), vec4f(1.5), x < vec4f(2.0)),
            vec4f(0.0),
            x < vec4f(1.0),
        );
    let low = select(
            select(
                select(vec4f(0.984375), vec4f(0.9375), x < vec4f(2.5)),
                vec4f(0.75),
                x < vec4f(2.0),
            ),
            vec4f(0.0),
            x < vec4f(1.0),
        );
    let d = x - centre;
    return d * d + low;
}

/// Returns an easing curve that bounces off `0` three times, each bounce higher
/// than the last, then rises to `1`: `ease_out_bounce` turned upside down and
/// reversed in time, `1 - ease_out_bounce(1 - t)`.
///
/// Works on each component separately.
///
/// The bounces reach `0.015625`, `0.0625` and `0.25`, and the curve touches `0`
/// between them at `t = 1/11`, `3/11` and `7/11`.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_bounce
/// @variant type=vec4f
@must_use public fn ease_in_bounce_vec4f(t: vec4f) -> vec4f {
    return vec4f(1.0) - ease_out_bounce_vec4f(vec4f(1.0) - saturate(t));
}

/// Returns an easing curve that bounces off `0`, crosses the middle, then
/// bounces off `1` as it settles: `ease_in_bounce` over the first half,
/// compressed to end at `0.5`, and `ease_out_bounce` over the second half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_bounce(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_bounce(2 - 2t)` above, so it passes through exactly `0.5`
/// at `t = 0.5` and is symmetric about that point.
///
/// This is Penner's standard bounce: each rebound is a quarter the height of
/// the one before.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results at `t = 0` and `t = 1` are exactly `0` and `1`. Elsewhere, expect an
/// absolute error of a few times `1e-7`.
///
/// @family ease_in_out_bounce
/// @variant type=vec4f
@must_use public fn ease_in_out_bounce_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_bounce_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=f32
@must_use public fn ease_in_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: `ease_in_exponential` turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=f32
@must_use public fn ease_out_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == 0.0) | (s == 1.0));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: `ease_in_exponential` over the first
/// half, compressed to end at `0.5`, and `ease_out_exponential` over the second
/// half.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=f32
@must_use public fn ease_in_out_exponential_f32(t: f32) -> f32 {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_f32(2.0 * min(s, 1.0 - s));
    return select(half, 1.0 - half, s > 0.5);
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec2f
@must_use public fn ease_in_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: `ease_in_exponential` turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec2f
@must_use public fn ease_out_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec2f(0.0)) | (s == vec2f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: `ease_in_exponential` over the first
/// half, compressed to end at `0.5`, and `ease_out_exponential` over the second
/// half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec2f
@must_use public fn ease_in_out_exponential_vec2f(t: vec2f) -> vec2f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec2f(2.0 * min(s, vec2f(1.0) - s));
    return select(half, vec2f(1.0) - half, s > vec2f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec3f
@must_use public fn ease_in_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: `ease_in_exponential` turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec3f
@must_use public fn ease_out_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec3f(0.0)) | (s == vec3f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: `ease_in_exponential` over the first
/// half, compressed to end at `0.5`, and `ease_out_exponential` over the second
/// half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec3f
@must_use public fn ease_in_out_exponential_vec3f(t: vec3f) -> vec3f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec3f(2.0 * min(s, vec3f(1.0) - s));
    return select(half, vec3f(1.0) - half, s > vec3f(0.5));
}

/// Returns an easing curve that starts very slowly and rises ever faster to
/// `1`: `(2^(10t) - 1) / (2^10 - 1)`.
///
/// Works on each component separately.
///
/// The curve roughly doubles with every tenth of progress: it reaches about
/// `0.03` at `t = 0.5` and `0.5` at `t = 0.9`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_exponential
/// @variant type=vec4f
@must_use public fn ease_in_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // `(2^(10s) - 1) / 1023`, written with the exponent in [-10, 0] and the
    // exact `f32` constants `2^-10` and `1 - 2^-10`.
    let curve = (exp2(10.0 * s - 10.0) - 0.0009765625) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that rises very fast, then slows ever more as it
/// settles at `1`: `ease_in_exponential` turned upside down and reversed in
/// time, `(1 - 2^(-10t)) / (1 - 2^-10)`.
///
/// Works on each component separately.
///
/// The distance left to `1` halves with every tenth of progress: the curve
/// reaches about `0.5` at `t = 0.1` and `0.97` at `t = 0.5`.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_out_exponential
/// @variant type=vec4f
@must_use public fn ease_out_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);
    let curve = (1.0 - exp2(-10.0 * s)) / 0.9990234375;

    // `exp2` is only approximate, so keep rounding just inside the ends from
    // leaving [0, 1], and pin the ends.
    return select(saturate(curve), s, (s == vec4f(0.0)) | (s == vec4f(1.0)));
}

/// Returns an easing curve that starts very slowly, rises steeply through the
/// middle and settles slowly at `1`: `ease_in_exponential` over the first
/// half, compressed to end at `0.5`, and `ease_out_exponential` over the second
/// half.
///
/// Works on each component separately.
///
/// The curve is `0.5 * ease_in_exponential(2t)` for `t <= 0.5` and
/// `1 - 0.5 * ease_in_exponential(2 - 2t)` above, so it passes through exactly
/// `0.5` at `t = 0.5` and is symmetric about that point. Results below the midpoint
/// never exceed `0.5` and results above it are never below `0.5`, so rounding
/// can't make the curve fall back as it crosses the midpoint.
///
/// The curve is rescaled so that it starts at exactly `0` and ends at exactly
/// `1`. Penner's exponential curves stop `2^-10` short of `0` or `1` and jump
/// the rest of the way there. The two forms differ by less than `0.001`
/// everywhere.
///
/// Clamps `t` to [0, 1] first, so values below `0` give `0` and values above
/// `1` give `1`.
///
/// Results always lie in [0, 1], and at `t = 0` and `t = 1` they are exactly `0`
/// and `1`. Elsewhere, accuracy follows WGSL's `exp2`, and the absolute error is
/// at most about `1.5e-6`.
///
/// @family ease_in_out_exponential
/// @variant type=vec4f
@must_use public fn ease_in_out_exponential_vec4f(t: vec4f) -> vec4f {
    let s = saturate(t);

    // Ease in from the nearer end, then mirror the second half.
    let half = 0.5 * ease_in_exponential_vec4f(2.0 * min(s, vec4f(1.0) - s));
    return select(half, vec4f(1.0) - half, s > vec4f(0.5));
}
