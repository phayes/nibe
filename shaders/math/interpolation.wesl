// Generated from src/shaders/math/interpolation.wesl.j2. Do not edit.
//! Interpolation and range mapping that complement WGSL's `mix`.
//!
//! - [`inverse_lerp`] finds where a value lies between two endpoints: it returns
//!   `t` such that `mix(a, b, t)` equals `value`.
//! - [`remap`] moves a value from one range to another by applying
//!   `inverse_lerp` on the input range and `mix` on the output range.
//! - [`bilinear`] blends four corner values over a unit square.
//! - [`trilinear`] blends eight corner values over a unit cube.
//!
//! All four accept values outside their ranges and extrapolate linearly.
//! [`inverse_lerp`] and [`remap`] accept reversed ranges, where the first
//! endpoint is the larger. Vector variants blend or map each component separately.

/// Returns `(value - a) / (b - a)`: `0` at `a`, `1` at `b`, and a proportional
/// value elsewhere, including outside the range from `a` to `b`.
///
/// Requires `a` to differ from `b` in every component.
///
/// Follows WGSL `f32` evaluation: both subtractions are correctly rounded and the
/// division is within 2.5 ULP. The results at `a` and `b` approximate `0` and `1`.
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
/// division is within 2.5 ULP. The results at `a` and `b` approximate `0` and `1`.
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
/// division is within 2.5 ULP. The results at `a` and `b` approximate `0` and `1`.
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
/// division is within 2.5 ULP. The results at `a` and `b` approximate `0` and `1`.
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
/// have a large relative error. The results at `in_a` and `in_b` approximate
/// `out_a` and `out_b`.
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
/// have a large relative error. The results at `in_a` and `in_b` approximate
/// `out_a` and `out_b`.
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
/// have a large relative error. The results at `in_a` and `in_b` approximate
/// `out_a` and `out_b`.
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
/// have a large relative error. The results at `in_a` and `in_b` approximate
/// `out_a` and `out_b`.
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// four corners form the `z = 0` face, in the same order as [`bilinear`]'s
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// four corners form the `z = 0` face, in the same order as [`bilinear`]'s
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// four corners form the `z = 0` face, in the same order as [`bilinear`]'s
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
/// four corners form the `z = 0` face, in the same order as [`bilinear`]'s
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
/// Follows WGSL `f32` evaluation of `mix`. The results at the corners
/// approximate the corner values: when corners differ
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
