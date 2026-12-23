// Generated from src/shaders/curve/bezier_patch.wesl.j2. Do not edit.
//! Bilinear and bicubic [Bézier patches](https://en.wikipedia.org/wiki/B%C3%A9zier_surface): points, partial derivatives, normals,
//! and curvature of parametric surfaces.
//!
//! A patch maps a parameter `uv` in the unit square to a point. `uv.x` is `u`
//! and `uv.y` is `v`; each runs from 0 to 1. [`BilinearPatch`] has four corner
//! points, and [`BicubicBezierPatch`] is four cubic Bézier rows of four control
//! points each. Partial derivatives are with respect to `u` and `v`, and
//! 3D patches also have a unit normal. There are second partial derivatives in
//! `u` twice, `v` twice, and the mixed `u` and `v`. Bicubic 3D patches also have
//! [mean](nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_mean_curvature) and
//! [Gaussian](nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_gaussian_curvature)
//! curvature, which describe how the surface bends.
//!
//! A point on an edge depends only on that edge's control points. So two
//! patches join without a gap when they run along their shared edge in the
//! same direction, with the same control points in the same order. Where one
//! runs along it in reverse, the points match only to within rounding.
//!
//! ```wesl
//! import nibe_gpu::curve::bezier_patch::{BicubicBezierPatch_vec3f, bicubic_bezier_patch_normal, bicubic_bezier_patch_point_vec3f};
//!
//! // Moves the point of `surface` at `uv` outward by `offset` along its normal.
//! fn displaced(surface: BicubicBezierPatch_vec3f, uv: vec2f, offset: f32) -> vec3f {
//!     return bicubic_bezier_patch_point_vec3f(surface, uv) + offset * bicubic_bezier_patch_normal(surface, uv);
//! }
//! ```

import nibe_gpu::curve::bezier::{
    CubicBezier_f32,
    CubicBezier_vec2f,
    CubicBezier_vec3f,
    CubicBezier_vec4f,
    cubic_bezier_derivative_f32,
    cubic_bezier_derivative_vec2f,
    cubic_bezier_derivative_vec3f,
    cubic_bezier_derivative_vec4f,
    cubic_bezier_point_f32,
    cubic_bezier_point_vec2f,
    cubic_bezier_point_vec3f,
    cubic_bezier_point_vec4f,
    cubic_bezier_second_derivative_f32,
    cubic_bezier_second_derivative_vec2f,
    cubic_bezier_second_derivative_vec3f,
    cubic_bezier_second_derivative_vec4f
};
import nibe_gpu::math::vector::normalize_or_zero_vec3f;

/// A bilinear patch: the surface that blends its four corners, `p00` at
/// `uv` = (0, 0), `p10` at (1, 0), `p01` at (0, 1), and `p11` at (1, 1).
///
/// Its edges are straight lines between the corners. When the corners do not
/// lie in one plane, the surface is curved, a
/// [hyperbolic paraboloid](https://en.wikipedia.org/wiki/Hyperbolic_paraboloid).
///
/// @family BilinearPatch
/// @variant type=f32
public struct BilinearPatch_f32 {
    /// Corner at `uv` = (0, 0).
    p00: f32,

    /// Corner at `uv` = (1, 0).
    p10: f32,

    /// Corner at `uv` = (0, 1).
    p01: f32,

    /// Corner at `uv` = (1, 1).
    p11: f32,
}

/// A bicubic Bézier patch: a surface shaped by a 4 × 4 grid of control points,
/// given as four cubic Bézier rows.
///
/// Each row is a curve in `u`, and the rows are spaced along `v`: `row0` is the
/// edge at `v` = 0 and `row3` the edge at `v` = 1. The control points at the
/// same position in each row form a curve in `v`; the first and last of these
/// are the edges at `u` = 0 and `u` = 1. The patch passes through its four
/// corners, `row0.p0`, `row0.p3`, `row3.p0`, and `row3.p3`, and is pulled toward
/// its other twelve control points.
///
/// @family BicubicBezierPatch
/// @variant type=f32
public struct BicubicBezierPatch_f32 {
    /// Edge at `v` = 0, from `u` = 0 to `u` = 1.
    row0: CubicBezier_f32,

    /// Second row of control points. The surface leaves `row0` toward it.
    row1: CubicBezier_f32,

    /// Third row of control points. The surface arrives at `row3` from it.
    row2: CubicBezier_f32,

    /// Edge at `v` = 1, from `u` = 0 to `u` = 1.
    row3: CubicBezier_f32,
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's two corners, so patches that run along a shared edge in
/// the same direction join without a gap. In between, each component's error
/// is at most a few
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest
/// matching corner component.
///
/// This is the blend [`bilinear`](nibe_gpu::math::interpolation::bilinear) in
/// `nibe_gpu::math::interpolation` computes,
/// with exact corners and edges.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_point
/// @variant type=f32
@must_use public fn bilinear_patch_point_f32(surface: BilinearPatch_f32, uv: vec2f) -> f32 {
    // Blend along `u` on both `v` edges, then along `v`. Explicit weights keep
    // the corners exact, which `mix` does not promise.
    let u = uv.x;
    let v = uv.y;
    let edge0 = surface.p00 * (1.0 - u) + surface.p10 * u;
    let edge1 = surface.p01 * (1.0 - u) + surface.p11 * u;
    return edge0 * (1.0 - v) + edge1 * v;
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// It changes linearly with `v`, from `p10 - p00` at `v` = 0 to `p11 - p01` at
/// `v` = 1, and does not depend on `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_u
/// @variant type=f32
@must_use public fn bilinear_patch_derivative_u_f32(surface: BilinearPatch_f32, uv: vec2f) -> f32 {
    let v = uv.y;
    return (surface.p10 - surface.p00) * (1.0 - v) + (surface.p11 - surface.p01) * v;
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// It changes linearly with `u`, from `p01 - p00` at `u` = 0 to `p11 - p10` at
/// `u` = 1, and does not depend on `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_v
/// @variant type=f32
@must_use public fn bilinear_patch_derivative_v_f32(surface: BilinearPatch_f32, uv: vec2f) -> f32 {
    let u = uv.x;
    return (surface.p01 - surface.p00) * (1.0 - u) + (surface.p11 - surface.p10) * u;
}

/// Returns the mixed second derivative of `surface`, `d²P/dudv`, which is the
/// same at every `uv`: `(p11 - p01) - (p10 - p00)`.
///
/// It is zero when the corners form a parallelogram. The second
/// derivatives in `u` twice and in `v` twice are zero everywhere, because the
/// patch is linear in each parameter.
///
/// @family bilinear_patch_second_derivative_uv
/// @variant type=f32
@must_use public fn bilinear_patch_second_derivative_uv_f32(surface: BilinearPatch_f32) -> f32 {
    return (surface.p11 - surface.p01) - (surface.p10 - surface.p00);
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's four control points, so patches that run along a shared
/// edge in the same direction, with the same control points, join without a
/// gap. In between, each component's error is
/// at most a few ULP of the largest matching control-point component.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_point
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_point_f32(surface: BicubicBezierPatch_f32, uv: vec2f) -> f32 {
    // Evaluate each row at `u`, then the curve through those points at `v`.
    let column = CubicBezier_f32(
            cubic_bezier_point_f32(surface.row0, uv.x),
            cubic_bezier_point_f32(surface.row1, uv.x),
            cubic_bezier_point_f32(surface.row2, uv.x),
            cubic_bezier_point_f32(surface.row3, uv.x),
        );
    return cubic_bezier_point_f32(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// Along the edge `v` = 0 it is the derivative of `row0` at `u`, and along
/// `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `3 * (row0.p1 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_u
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_derivative_u_f32(surface: BicubicBezierPatch_f32, uv: vec2f) -> f32 {
    // Differentiate each row at `u`, then blend those derivatives along `v`.
    let column = CubicBezier_f32(
            cubic_bezier_derivative_f32(surface.row0, uv.x),
            cubic_bezier_derivative_f32(surface.row1, uv.x),
            cubic_bezier_derivative_f32(surface.row2, uv.x),
            cubic_bezier_derivative_f32(surface.row3, uv.x),
        );
    return cubic_bezier_point_f32(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// At the corner (0, 0) it is `3 * (row1.p0 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_v
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_derivative_v_f32(surface: BicubicBezierPatch_f32, uv: vec2f) -> f32 {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points at `v`.
    let column = CubicBezier_f32(
            cubic_bezier_point_f32(surface.row0, uv.x),
            cubic_bezier_point_f32(surface.row1, uv.x),
            cubic_bezier_point_f32(surface.row2, uv.x),
            cubic_bezier_point_f32(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_f32(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `u` at
/// `uv`, `d²P/du²`.
///
/// Along the edge `v` = 0 it is the second derivative of `row0` at `u`, and
/// along `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `6 * (row0.p0 - 2 * row0.p1 + row0.p2)`. It changes linearly with `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uu
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_second_derivative_uu_f32(
    surface: BicubicBezierPatch_f32,
    uv: vec2f,
) -> f32 {
    // Differentiate each row twice at `u`, then blend those along `v`.
    let column = CubicBezier_f32(
            cubic_bezier_second_derivative_f32(surface.row0, uv.x),
            cubic_bezier_second_derivative_f32(surface.row1, uv.x),
            cubic_bezier_second_derivative_f32(surface.row2, uv.x),
            cubic_bezier_second_derivative_f32(surface.row3, uv.x),
        );
    return cubic_bezier_point_f32(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `v` at
/// `uv`, `d²P/dv²`.
///
/// At the corner (0, 0) it is `6 * (row0.p0 - 2 * row1.p0 + row2.p0)`. It
/// changes linearly with `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_vv
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_second_derivative_vv_f32(
    surface: BicubicBezierPatch_f32,
    uv: vec2f,
) -> f32 {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points twice at `v`.
    let column = CubicBezier_f32(
            cubic_bezier_point_f32(surface.row0, uv.x),
            cubic_bezier_point_f32(surface.row1, uv.x),
            cubic_bezier_point_f32(surface.row2, uv.x),
            cubic_bezier_point_f32(surface.row3, uv.x),
        );
    return cubic_bezier_second_derivative_f32(column, uv.y);
}

/// Returns the mixed second derivative of `surface` at `uv`, `d²P/dudv`: how
/// the partial derivative in `u` changes along `v`, and the reverse.
///
/// At the corner (0, 0) it is
/// `9 * ((row1.p1 - row1.p0) - (row0.p1 - row0.p0))`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uv
/// @variant type=f32
@must_use
public fn bicubic_bezier_patch_second_derivative_uv_f32(
    surface: BicubicBezierPatch_f32,
    uv: vec2f,
) -> f32 {
    // Differentiate each row at `u`, then differentiate the curve through
    // those derivatives at `v`.
    let column = CubicBezier_f32(
            cubic_bezier_derivative_f32(surface.row0, uv.x),
            cubic_bezier_derivative_f32(surface.row1, uv.x),
            cubic_bezier_derivative_f32(surface.row2, uv.x),
            cubic_bezier_derivative_f32(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_f32(column, uv.y);
}

/// A bilinear patch: the surface that blends its four corners, `p00` at
/// `uv` = (0, 0), `p10` at (1, 0), `p01` at (0, 1), and `p11` at (1, 1).
///
/// Its edges are straight lines between the corners. When the corners do not
/// lie in one plane, the surface is curved, a
/// [hyperbolic paraboloid](https://en.wikipedia.org/wiki/Hyperbolic_paraboloid).
///
/// @family BilinearPatch
/// @variant type=vec2f
public struct BilinearPatch_vec2f {
    /// Corner at `uv` = (0, 0).
    p00: vec2f,

    /// Corner at `uv` = (1, 0).
    p10: vec2f,

    /// Corner at `uv` = (0, 1).
    p01: vec2f,

    /// Corner at `uv` = (1, 1).
    p11: vec2f,
}

/// A bicubic Bézier patch: a surface shaped by a 4 × 4 grid of control points,
/// given as four cubic Bézier rows.
///
/// Each row is a curve in `u`, and the rows are spaced along `v`: `row0` is the
/// edge at `v` = 0 and `row3` the edge at `v` = 1. The control points at the
/// same position in each row form a curve in `v`; the first and last of these
/// are the edges at `u` = 0 and `u` = 1. The patch passes through its four
/// corners, `row0.p0`, `row0.p3`, `row3.p0`, and `row3.p3`, and is pulled toward
/// its other twelve control points.
///
/// @family BicubicBezierPatch
/// @variant type=vec2f
public struct BicubicBezierPatch_vec2f {
    /// Edge at `v` = 0, from `u` = 0 to `u` = 1.
    row0: CubicBezier_vec2f,

    /// Second row of control points. The surface leaves `row0` toward it.
    row1: CubicBezier_vec2f,

    /// Third row of control points. The surface arrives at `row3` from it.
    row2: CubicBezier_vec2f,

    /// Edge at `v` = 1, from `u` = 0 to `u` = 1.
    row3: CubicBezier_vec2f,
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's two corners, so patches that run along a shared edge in
/// the same direction join without a gap. In between, each component's error
/// is at most a few
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest
/// matching corner component.
///
/// This is the blend [`bilinear`](nibe_gpu::math::interpolation::bilinear) in
/// `nibe_gpu::math::interpolation` computes,
/// with exact corners and edges.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_point
/// @variant type=vec2f
@must_use public fn bilinear_patch_point_vec2f(surface: BilinearPatch_vec2f, uv: vec2f) -> vec2f {
    // Blend along `u` on both `v` edges, then along `v`. Explicit weights keep
    // the corners exact, which `mix` does not promise.
    let u = uv.x;
    let v = uv.y;
    let edge0 = surface.p00 * (1.0 - u) + surface.p10 * u;
    let edge1 = surface.p01 * (1.0 - u) + surface.p11 * u;
    return edge0 * (1.0 - v) + edge1 * v;
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// It changes linearly with `v`, from `p10 - p00` at `v` = 0 to `p11 - p01` at
/// `v` = 1, and does not depend on `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_u
/// @variant type=vec2f
@must_use
public fn bilinear_patch_derivative_u_vec2f(surface: BilinearPatch_vec2f, uv: vec2f) -> vec2f {
    let v = uv.y;
    return (surface.p10 - surface.p00) * (1.0 - v) + (surface.p11 - surface.p01) * v;
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// It changes linearly with `u`, from `p01 - p00` at `u` = 0 to `p11 - p10` at
/// `u` = 1, and does not depend on `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_v
/// @variant type=vec2f
@must_use
public fn bilinear_patch_derivative_v_vec2f(surface: BilinearPatch_vec2f, uv: vec2f) -> vec2f {
    let u = uv.x;
    return (surface.p01 - surface.p00) * (1.0 - u) + (surface.p11 - surface.p10) * u;
}

/// Returns the mixed second derivative of `surface`, `d²P/dudv`, which is the
/// same at every `uv`: `(p11 - p01) - (p10 - p00)`.
///
/// It is zero when the corners form a parallelogram. The second
/// derivatives in `u` twice and in `v` twice are zero everywhere, because the
/// patch is linear in each parameter.
///
/// @family bilinear_patch_second_derivative_uv
/// @variant type=vec2f
@must_use
public fn bilinear_patch_second_derivative_uv_vec2f(surface: BilinearPatch_vec2f) -> vec2f {
    return (surface.p11 - surface.p01) - (surface.p10 - surface.p00);
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's four control points, so patches that run along a shared
/// edge in the same direction, with the same control points, join without a
/// gap. In between, each component's error is
/// at most a few ULP of the largest matching control-point component.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_point
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_point_vec2f(surface: BicubicBezierPatch_vec2f, uv: vec2f) -> vec2f {
    // Evaluate each row at `u`, then the curve through those points at `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_point_vec2f(surface.row0, uv.x),
            cubic_bezier_point_vec2f(surface.row1, uv.x),
            cubic_bezier_point_vec2f(surface.row2, uv.x),
            cubic_bezier_point_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec2f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// Along the edge `v` = 0 it is the derivative of `row0` at `u`, and along
/// `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `3 * (row0.p1 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_u
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_derivative_u_vec2f(
    surface: BicubicBezierPatch_vec2f,
    uv: vec2f,
) -> vec2f {
    // Differentiate each row at `u`, then blend those derivatives along `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_derivative_vec2f(surface.row0, uv.x),
            cubic_bezier_derivative_vec2f(surface.row1, uv.x),
            cubic_bezier_derivative_vec2f(surface.row2, uv.x),
            cubic_bezier_derivative_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec2f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// At the corner (0, 0) it is `3 * (row1.p0 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_v
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_derivative_v_vec2f(
    surface: BicubicBezierPatch_vec2f,
    uv: vec2f,
) -> vec2f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points at `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_point_vec2f(surface.row0, uv.x),
            cubic_bezier_point_vec2f(surface.row1, uv.x),
            cubic_bezier_point_vec2f(surface.row2, uv.x),
            cubic_bezier_point_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec2f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `u` at
/// `uv`, `d²P/du²`.
///
/// Along the edge `v` = 0 it is the second derivative of `row0` at `u`, and
/// along `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `6 * (row0.p0 - 2 * row0.p1 + row0.p2)`. It changes linearly with `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uu
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_second_derivative_uu_vec2f(
    surface: BicubicBezierPatch_vec2f,
    uv: vec2f,
) -> vec2f {
    // Differentiate each row twice at `u`, then blend those along `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_second_derivative_vec2f(surface.row0, uv.x),
            cubic_bezier_second_derivative_vec2f(surface.row1, uv.x),
            cubic_bezier_second_derivative_vec2f(surface.row2, uv.x),
            cubic_bezier_second_derivative_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec2f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `v` at
/// `uv`, `d²P/dv²`.
///
/// At the corner (0, 0) it is `6 * (row0.p0 - 2 * row1.p0 + row2.p0)`. It
/// changes linearly with `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_vv
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_second_derivative_vv_vec2f(
    surface: BicubicBezierPatch_vec2f,
    uv: vec2f,
) -> vec2f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points twice at `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_point_vec2f(surface.row0, uv.x),
            cubic_bezier_point_vec2f(surface.row1, uv.x),
            cubic_bezier_point_vec2f(surface.row2, uv.x),
            cubic_bezier_point_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_second_derivative_vec2f(column, uv.y);
}

/// Returns the mixed second derivative of `surface` at `uv`, `d²P/dudv`: how
/// the partial derivative in `u` changes along `v`, and the reverse.
///
/// At the corner (0, 0) it is
/// `9 * ((row1.p1 - row1.p0) - (row0.p1 - row0.p0))`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uv
/// @variant type=vec2f
@must_use
public fn bicubic_bezier_patch_second_derivative_uv_vec2f(
    surface: BicubicBezierPatch_vec2f,
    uv: vec2f,
) -> vec2f {
    // Differentiate each row at `u`, then differentiate the curve through
    // those derivatives at `v`.
    let column = CubicBezier_vec2f(
            cubic_bezier_derivative_vec2f(surface.row0, uv.x),
            cubic_bezier_derivative_vec2f(surface.row1, uv.x),
            cubic_bezier_derivative_vec2f(surface.row2, uv.x),
            cubic_bezier_derivative_vec2f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec2f(column, uv.y);
}

/// A bilinear patch: the surface that blends its four corners, `p00` at
/// `uv` = (0, 0), `p10` at (1, 0), `p01` at (0, 1), and `p11` at (1, 1).
///
/// Its edges are straight lines between the corners. When the corners do not
/// lie in one plane, the surface is curved, a
/// [hyperbolic paraboloid](https://en.wikipedia.org/wiki/Hyperbolic_paraboloid).
///
/// @family BilinearPatch
/// @variant type=vec3f
public struct BilinearPatch_vec3f {
    /// Corner at `uv` = (0, 0).
    p00: vec3f,

    /// Corner at `uv` = (1, 0).
    p10: vec3f,

    /// Corner at `uv` = (0, 1).
    p01: vec3f,

    /// Corner at `uv` = (1, 1).
    p11: vec3f,
}

/// A bicubic Bézier patch: a surface shaped by a 4 × 4 grid of control points,
/// given as four cubic Bézier rows.
///
/// Each row is a curve in `u`, and the rows are spaced along `v`: `row0` is the
/// edge at `v` = 0 and `row3` the edge at `v` = 1. The control points at the
/// same position in each row form a curve in `v`; the first and last of these
/// are the edges at `u` = 0 and `u` = 1. The patch passes through its four
/// corners, `row0.p0`, `row0.p3`, `row3.p0`, and `row3.p3`, and is pulled toward
/// its other twelve control points.
///
/// @family BicubicBezierPatch
/// @variant type=vec3f
public struct BicubicBezierPatch_vec3f {
    /// Edge at `v` = 0, from `u` = 0 to `u` = 1.
    row0: CubicBezier_vec3f,

    /// Second row of control points. The surface leaves `row0` toward it.
    row1: CubicBezier_vec3f,

    /// Third row of control points. The surface arrives at `row3` from it.
    row2: CubicBezier_vec3f,

    /// Edge at `v` = 1, from `u` = 0 to `u` = 1.
    row3: CubicBezier_vec3f,
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's two corners, so patches that run along a shared edge in
/// the same direction join without a gap. In between, each component's error
/// is at most a few
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest
/// matching corner component.
///
/// This is the blend [`bilinear`](nibe_gpu::math::interpolation::bilinear) in
/// `nibe_gpu::math::interpolation` computes,
/// with exact corners and edges.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_point
/// @variant type=vec3f
@must_use public fn bilinear_patch_point_vec3f(surface: BilinearPatch_vec3f, uv: vec2f) -> vec3f {
    // Blend along `u` on both `v` edges, then along `v`. Explicit weights keep
    // the corners exact, which `mix` does not promise.
    let u = uv.x;
    let v = uv.y;
    let edge0 = surface.p00 * (1.0 - u) + surface.p10 * u;
    let edge1 = surface.p01 * (1.0 - u) + surface.p11 * u;
    return edge0 * (1.0 - v) + edge1 * v;
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// It changes linearly with `v`, from `p10 - p00` at `v` = 0 to `p11 - p01` at
/// `v` = 1, and does not depend on `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_u
/// @variant type=vec3f
@must_use
public fn bilinear_patch_derivative_u_vec3f(surface: BilinearPatch_vec3f, uv: vec2f) -> vec3f {
    let v = uv.y;
    return (surface.p10 - surface.p00) * (1.0 - v) + (surface.p11 - surface.p01) * v;
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// It changes linearly with `u`, from `p01 - p00` at `u` = 0 to `p11 - p10` at
/// `u` = 1, and does not depend on `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_v
/// @variant type=vec3f
@must_use
public fn bilinear_patch_derivative_v_vec3f(surface: BilinearPatch_vec3f, uv: vec2f) -> vec3f {
    let u = uv.x;
    return (surface.p01 - surface.p00) * (1.0 - u) + (surface.p11 - surface.p10) * u;
}

/// Returns the mixed second derivative of `surface`, `d²P/dudv`, which is the
/// same at every `uv`: `(p11 - p01) - (p10 - p00)`.
///
/// It is zero when the corners form a parallelogram. The second
/// derivatives in `u` twice and in `v` twice are zero everywhere, because the
/// patch is linear in each parameter.
///
/// @family bilinear_patch_second_derivative_uv
/// @variant type=vec3f
@must_use
public fn bilinear_patch_second_derivative_uv_vec3f(surface: BilinearPatch_vec3f) -> vec3f {
    return (surface.p11 - surface.p01) - (surface.p10 - surface.p00);
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's four control points, so patches that run along a shared
/// edge in the same direction, with the same control points, join without a
/// gap. In between, each component's error is
/// at most a few ULP of the largest matching control-point component.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_point
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_point_vec3f(surface: BicubicBezierPatch_vec3f, uv: vec2f) -> vec3f {
    // Evaluate each row at `u`, then the curve through those points at `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_point_vec3f(surface.row0, uv.x),
            cubic_bezier_point_vec3f(surface.row1, uv.x),
            cubic_bezier_point_vec3f(surface.row2, uv.x),
            cubic_bezier_point_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec3f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// Along the edge `v` = 0 it is the derivative of `row0` at `u`, and along
/// `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `3 * (row0.p1 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_u
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_derivative_u_vec3f(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> vec3f {
    // Differentiate each row at `u`, then blend those derivatives along `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_derivative_vec3f(surface.row0, uv.x),
            cubic_bezier_derivative_vec3f(surface.row1, uv.x),
            cubic_bezier_derivative_vec3f(surface.row2, uv.x),
            cubic_bezier_derivative_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec3f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// At the corner (0, 0) it is `3 * (row1.p0 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_v
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_derivative_v_vec3f(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> vec3f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points at `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_point_vec3f(surface.row0, uv.x),
            cubic_bezier_point_vec3f(surface.row1, uv.x),
            cubic_bezier_point_vec3f(surface.row2, uv.x),
            cubic_bezier_point_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec3f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `u` at
/// `uv`, `d²P/du²`.
///
/// Along the edge `v` = 0 it is the second derivative of `row0` at `u`, and
/// along `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `6 * (row0.p0 - 2 * row0.p1 + row0.p2)`. It changes linearly with `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uu
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_second_derivative_uu_vec3f(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> vec3f {
    // Differentiate each row twice at `u`, then blend those along `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_second_derivative_vec3f(surface.row0, uv.x),
            cubic_bezier_second_derivative_vec3f(surface.row1, uv.x),
            cubic_bezier_second_derivative_vec3f(surface.row2, uv.x),
            cubic_bezier_second_derivative_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec3f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `v` at
/// `uv`, `d²P/dv²`.
///
/// At the corner (0, 0) it is `6 * (row0.p0 - 2 * row1.p0 + row2.p0)`. It
/// changes linearly with `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_vv
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_second_derivative_vv_vec3f(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> vec3f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points twice at `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_point_vec3f(surface.row0, uv.x),
            cubic_bezier_point_vec3f(surface.row1, uv.x),
            cubic_bezier_point_vec3f(surface.row2, uv.x),
            cubic_bezier_point_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_second_derivative_vec3f(column, uv.y);
}

/// Returns the mixed second derivative of `surface` at `uv`, `d²P/dudv`: how
/// the partial derivative in `u` changes along `v`, and the reverse.
///
/// At the corner (0, 0) it is
/// `9 * ((row1.p1 - row1.p0) - (row0.p1 - row0.p0))`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uv
/// @variant type=vec3f
@must_use
public fn bicubic_bezier_patch_second_derivative_uv_vec3f(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> vec3f {
    // Differentiate each row at `u`, then differentiate the curve through
    // those derivatives at `v`.
    let column = CubicBezier_vec3f(
            cubic_bezier_derivative_vec3f(surface.row0, uv.x),
            cubic_bezier_derivative_vec3f(surface.row1, uv.x),
            cubic_bezier_derivative_vec3f(surface.row2, uv.x),
            cubic_bezier_derivative_vec3f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec3f(column, uv.y);
}

/// A bilinear patch: the surface that blends its four corners, `p00` at
/// `uv` = (0, 0), `p10` at (1, 0), `p01` at (0, 1), and `p11` at (1, 1).
///
/// Its edges are straight lines between the corners. When the corners do not
/// lie in one plane, the surface is curved, a
/// [hyperbolic paraboloid](https://en.wikipedia.org/wiki/Hyperbolic_paraboloid).
///
/// @family BilinearPatch
/// @variant type=vec4f
public struct BilinearPatch_vec4f {
    /// Corner at `uv` = (0, 0).
    p00: vec4f,

    /// Corner at `uv` = (1, 0).
    p10: vec4f,

    /// Corner at `uv` = (0, 1).
    p01: vec4f,

    /// Corner at `uv` = (1, 1).
    p11: vec4f,
}

/// A bicubic Bézier patch: a surface shaped by a 4 × 4 grid of control points,
/// given as four cubic Bézier rows.
///
/// Each row is a curve in `u`, and the rows are spaced along `v`: `row0` is the
/// edge at `v` = 0 and `row3` the edge at `v` = 1. The control points at the
/// same position in each row form a curve in `v`; the first and last of these
/// are the edges at `u` = 0 and `u` = 1. The patch passes through its four
/// corners, `row0.p0`, `row0.p3`, `row3.p0`, and `row3.p3`, and is pulled toward
/// its other twelve control points.
///
/// @family BicubicBezierPatch
/// @variant type=vec4f
public struct BicubicBezierPatch_vec4f {
    /// Edge at `v` = 0, from `u` = 0 to `u` = 1.
    row0: CubicBezier_vec4f,

    /// Second row of control points. The surface leaves `row0` toward it.
    row1: CubicBezier_vec4f,

    /// Third row of control points. The surface arrives at `row3` from it.
    row2: CubicBezier_vec4f,

    /// Edge at `v` = 1, from `u` = 0 to `u` = 1.
    row3: CubicBezier_vec4f,
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's two corners, so patches that run along a shared edge in
/// the same direction join without a gap. In between, each component's error
/// is at most a few
/// [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the largest
/// matching corner component.
///
/// This is the blend [`bilinear`](nibe_gpu::math::interpolation::bilinear) in
/// `nibe_gpu::math::interpolation` computes,
/// with exact corners and edges.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_point
/// @variant type=vec4f
@must_use public fn bilinear_patch_point_vec4f(surface: BilinearPatch_vec4f, uv: vec2f) -> vec4f {
    // Blend along `u` on both `v` edges, then along `v`. Explicit weights keep
    // the corners exact, which `mix` does not promise.
    let u = uv.x;
    let v = uv.y;
    let edge0 = surface.p00 * (1.0 - u) + surface.p10 * u;
    let edge1 = surface.p01 * (1.0 - u) + surface.p11 * u;
    return edge0 * (1.0 - v) + edge1 * v;
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// It changes linearly with `v`, from `p10 - p00` at `v` = 0 to `p11 - p01` at
/// `v` = 1, and does not depend on `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_u
/// @variant type=vec4f
@must_use
public fn bilinear_patch_derivative_u_vec4f(surface: BilinearPatch_vec4f, uv: vec2f) -> vec4f {
    let v = uv.y;
    return (surface.p10 - surface.p00) * (1.0 - v) + (surface.p11 - surface.p01) * v;
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// It changes linearly with `u`, from `p01 - p00` at `u` = 0 to `p11 - p10` at
/// `u` = 1, and does not depend on `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bilinear_patch_derivative_v
/// @variant type=vec4f
@must_use
public fn bilinear_patch_derivative_v_vec4f(surface: BilinearPatch_vec4f, uv: vec2f) -> vec4f {
    let u = uv.x;
    return (surface.p01 - surface.p00) * (1.0 - u) + (surface.p11 - surface.p10) * u;
}

/// Returns the mixed second derivative of `surface`, `d²P/dudv`, which is the
/// same at every `uv`: `(p11 - p01) - (p10 - p00)`.
///
/// It is zero when the corners form a parallelogram. The second
/// derivatives in `u` twice and in `v` twice are zero everywhere, because the
/// patch is linear in each parameter.
///
/// @family bilinear_patch_second_derivative_uv
/// @variant type=vec4f
@must_use
public fn bilinear_patch_second_derivative_uv_vec4f(surface: BilinearPatch_vec4f) -> vec4f {
    return (surface.p11 - surface.p01) - (surface.p10 - surface.p00);
}

/// Returns the point of `surface` at `uv`.
///
/// The result at each corner is that corner exactly. Along an edge it depends
/// only on that edge's four control points, so patches that run along a shared
/// edge in the same direction, with the same control points, join without a
/// gap. In between, each component's error is
/// at most a few ULP of the largest matching control-point component.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_point
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_point_vec4f(surface: BicubicBezierPatch_vec4f, uv: vec2f) -> vec4f {
    // Evaluate each row at `u`, then the curve through those points at `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_point_vec4f(surface.row0, uv.x),
            cubic_bezier_point_vec4f(surface.row1, uv.x),
            cubic_bezier_point_vec4f(surface.row2, uv.x),
            cubic_bezier_point_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec4f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `u` at `uv`.
///
/// Along the edge `v` = 0 it is the derivative of `row0` at `u`, and along
/// `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `3 * (row0.p1 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_u
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_derivative_u_vec4f(
    surface: BicubicBezierPatch_vec4f,
    uv: vec2f,
) -> vec4f {
    // Differentiate each row at `u`, then blend those derivatives along `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_derivative_vec4f(surface.row0, uv.x),
            cubic_bezier_derivative_vec4f(surface.row1, uv.x),
            cubic_bezier_derivative_vec4f(surface.row2, uv.x),
            cubic_bezier_derivative_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec4f(column, uv.y);
}

/// Returns the partial derivative of `surface` with respect to `v` at `uv`.
///
/// At the corner (0, 0) it is `3 * (row1.p0 - row0.p0)`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_derivative_v
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_derivative_v_vec4f(
    surface: BicubicBezierPatch_vec4f,
    uv: vec2f,
) -> vec4f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points at `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_point_vec4f(surface.row0, uv.x),
            cubic_bezier_point_vec4f(surface.row1, uv.x),
            cubic_bezier_point_vec4f(surface.row2, uv.x),
            cubic_bezier_point_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec4f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `u` at
/// `uv`, `d²P/du²`.
///
/// Along the edge `v` = 0 it is the second derivative of `row0` at `u`, and
/// along `v` = 1 that of `row3`. At the corner (0, 0) it is
/// `6 * (row0.p0 - 2 * row0.p1 + row0.p2)`. It changes linearly with `u`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uu
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_second_derivative_uu_vec4f(
    surface: BicubicBezierPatch_vec4f,
    uv: vec2f,
) -> vec4f {
    // Differentiate each row twice at `u`, then blend those along `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_second_derivative_vec4f(surface.row0, uv.x),
            cubic_bezier_second_derivative_vec4f(surface.row1, uv.x),
            cubic_bezier_second_derivative_vec4f(surface.row2, uv.x),
            cubic_bezier_second_derivative_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_point_vec4f(column, uv.y);
}

/// Returns the second partial derivative of `surface` with respect to `v` at
/// `uv`, `d²P/dv²`.
///
/// At the corner (0, 0) it is `6 * (row0.p0 - 2 * row1.p0 + row2.p0)`. It
/// changes linearly with `v`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_vv
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_second_derivative_vv_vec4f(
    surface: BicubicBezierPatch_vec4f,
    uv: vec2f,
) -> vec4f {
    // Evaluate each row at `u`, then differentiate the curve through those
    // points twice at `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_point_vec4f(surface.row0, uv.x),
            cubic_bezier_point_vec4f(surface.row1, uv.x),
            cubic_bezier_point_vec4f(surface.row2, uv.x),
            cubic_bezier_point_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_second_derivative_vec4f(column, uv.y);
}

/// Returns the mixed second derivative of `surface` at `uv`, `d²P/dudv`: how
/// the partial derivative in `u` changes along `v`, and the reverse.
///
/// At the corner (0, 0) it is
/// `9 * ((row1.p1 - row1.p0) - (row0.p1 - row0.p0))`.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
///
/// @family bicubic_bezier_patch_second_derivative_uv
/// @variant type=vec4f
@must_use
public fn bicubic_bezier_patch_second_derivative_uv_vec4f(
    surface: BicubicBezierPatch_vec4f,
    uv: vec2f,
) -> vec4f {
    // Differentiate each row at `u`, then differentiate the curve through
    // those derivatives at `v`.
    let column = CubicBezier_vec4f(
            cubic_bezier_derivative_vec4f(surface.row0, uv.x),
            cubic_bezier_derivative_vec4f(surface.row1, uv.x),
            cubic_bezier_derivative_vec4f(surface.row2, uv.x),
            cubic_bezier_derivative_vec4f(surface.row3, uv.x),
        );
    return cubic_bezier_derivative_vec4f(column, uv.y);
}

// The squared sine, 2^-24, below which two unit directions count as parallel.
// It is far above the rounding noise of normalized vectors, about 2^-22 in the
// sine, so a cross product of parallel directions never passes for a normal.
const min_sine_squared = 5.9604644775390625e-8;

// Returns the direction of `cross(a, b)` for `a` and `b` each of unit length or
// zero, or the zero vector when either is zero or they are parallel.
fn unit_cross(a: vec3f, b: vec3f) -> vec3f {
    // For unit vectors the cross product's length is the sine of the angle
    // between them.
    let perpendicular = cross(a, b);
    let sine_squared = dot(perpendicular, perpendicular);
    let unit = perpendicular * inverseSqrt(max(sine_squared, min_sine_squared));
    return select(vec3f(0.0), unit, sine_squared >= min_sine_squared);
}

// Returns the unit normal from the partial derivatives `du` and `dv` and the
// mixed derivative `duv` at `uv`, or, when they give none, from the diagonals
// of the corners `c00`, `c10`, `c01`, and `c11`, or the zero vector.
fn surface_normal(
    du: vec3f,
    dv: vec3f,
    duv: vec3f,
    uv: vec2f,
    c00: vec3f,
    c10: vec3f,
    c01: vec3f,
    c11: vec3f,
) -> vec3f {
    // Directions are normalized first, so the result does not depend on the
    // size of the patch.
    let twist = normalize_or_zero_vec3f(duv);
    var along_u = normalize_or_zero_vec3f(du);
    var along_v = normalize_or_zero_vec3f(dv);

    // Next to an edge where `du` vanishes, `du` grows like `duv` times the
    // signed distance in `v` from that edge: positive from the edge `v` = 0 and
    // negative from `v` = 1. The same holds for `dv` and the edges in `u`.
    if all(along_u == vec3f(0.0)) {
        along_u = select(twist, -twist, uv.y > 0.5);
    }
    if all(along_v == vec3f(0.0)) {
        along_v = select(twist, -twist, uv.x > 0.5);
    }
    let normal = unit_cross(along_u, along_v);
    if any(normal != vec3f(0.0)) {
        return normal;
    }

    // Last resort: the diagonals between the corners.
    return unit_cross(normalize_or_zero_vec3f(c11 - c00), normalize_or_zero_vec3f(c01 - c10));
}

/// Returns the unit normal of `surface` at `uv`.
///
/// The normal points along `cross(du, dv)`, where `du` and `dv` are the partial
/// derivatives in `u` and `v`. For example, a patch on the ground with `u`
/// running along +x and `v` along −z has the normal +y.
///
/// A partial derivative vanishes when it is too short for
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero)
/// in `nibe_gpu::math::vector`: shorter than 2^-51. Where one
/// vanishes, the mixed derivative `d²P/dudv` takes its place, negated on the
/// far half of the patch: for `du` where `v` > 0.5, and for `dv` where
/// `u` > 0.5. Along an edge that collapses to a point, such as the pole of a
/// dome, this gives the limit of the normal as `uv` approaches the edge.
///
/// The result is instead the direction of
/// `cross(p11 - p00, p01 - p10)`, from the diagonals between the corners,
/// which is a fallback and not a limit:
///
/// - when both partial derivatives vanish, as at a corner where two edges
///   collapse, or one vanishes and so does the mixed derivative;
/// - when the two partial derivatives, after any replacement, are parallel, or
///   within about 2^-12 radians, about 0.014°, of pointing the same or opposite
///   ways.
///
/// For a flat patch whose corners, in the order `p00`, `p10`, `p11`,
/// `p01`, form a convex quadrilateral, the fallback points to the same side
/// as the normal.
/// When a diagonal is also shorter than 2^-51, or the diagonals are within
/// 2^-12 radians of parallel, as for a patch whose points all lie on one line,
/// the result is the zero vector.
///
/// Requires every component of the differences between control points to be
/// at most 2^59 in magnitude, so that the derivatives stay within the
/// domain of `normalize_or_zero`.
///
/// A nonzero result has length within a few ULP of 1.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
@must_use public fn bilinear_patch_normal(surface: BilinearPatch_vec3f, uv: vec2f) -> vec3f {
    let du = bilinear_patch_derivative_u_vec3f(surface, uv);
    let dv = bilinear_patch_derivative_v_vec3f(surface, uv);
    let duv = bilinear_patch_second_derivative_uv_vec3f(surface);
    return surface_normal(du, dv, duv, uv, surface.p00, surface.p10, surface.p01, surface.p11);
}

/// Returns the unit normal of `surface` at `uv`.
///
/// The normal points along `cross(du, dv)`, where `du` and `dv` are the partial
/// derivatives in `u` and `v`. For example, a patch on the ground with `u`
/// running along +x and `v` along −z has the normal +y.
///
/// A partial derivative vanishes when it is too short for
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero)
/// in `nibe_gpu::math::vector`: shorter than 2^-51. Where one
/// vanishes, the mixed derivative `d²P/dudv` takes its place, negated on the
/// far half of the patch: for `du` where `v` > 0.5, and for `dv` where
/// `u` > 0.5. Along an edge that collapses to a point, such as the pole of a
/// dome, this gives the limit of the normal as `uv` approaches the edge.
///
/// The result is instead the direction of
/// `cross(row3.p3 - row0.p0, row3.p0 - row0.p3)`, from the diagonals between the corners,
/// which is a fallback and not a limit:
///
/// - when both partial derivatives vanish, as at a corner where two edges
///   collapse, or one vanishes and so does the mixed derivative;
/// - when the two partial derivatives, after any replacement, are parallel, or
///   within about 2^-12 radians, about 0.014°, of pointing the same or opposite
///   ways.
///
/// A bicubic patch can fold over itself, so the fallback may point to either
/// side of the nearby surface.
/// When a diagonal is also shorter than 2^-51, or the diagonals are within
/// 2^-12 radians of parallel, as for a patch whose points all lie on one line,
/// the result is the zero vector.
///
/// Requires every component of the differences between control points to be
/// at most 2^55 in magnitude, so that the derivatives stay within the
/// domain of `normalize_or_zero`.
///
/// A nonzero result has length within a few ULP of 1.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
@must_use
public fn bicubic_bezier_patch_normal(surface: BicubicBezierPatch_vec3f, uv: vec2f) -> vec3f {
    // Evaluate each row and its derivative at `u` once, for all three
    // derivatives.
    let points = CubicBezier_vec3f(
            cubic_bezier_point_vec3f(surface.row0, uv.x),
            cubic_bezier_point_vec3f(surface.row1, uv.x),
            cubic_bezier_point_vec3f(surface.row2, uv.x),
            cubic_bezier_point_vec3f(surface.row3, uv.x),
        );
    let slopes = CubicBezier_vec3f(
            cubic_bezier_derivative_vec3f(surface.row0, uv.x),
            cubic_bezier_derivative_vec3f(surface.row1, uv.x),
            cubic_bezier_derivative_vec3f(surface.row2, uv.x),
            cubic_bezier_derivative_vec3f(surface.row3, uv.x),
        );
    let du = cubic_bezier_point_vec3f(slopes, uv.y);
    let dv = cubic_bezier_derivative_vec3f(points, uv.y);
    let duv = cubic_bezier_derivative_vec3f(slopes, uv.y);
    return surface_normal(
            du,
            dv,
            duv,
            uv,
            surface.row0.p0,
            surface.row0.p3,
            surface.row3.p0,
            surface.row3.p3,
        );
}

// How a surface bends at a point, measured per unit of distance along the unit
// directions of its two partial derivatives.
struct Bending {
    // Bending toward the normal: `uu` along the `u` direction, `vv` along the `v`
    // direction, and `uv` the mixed term.
    uu: f32,
    uv: f32,
    vv: f32,

    // Cosine and squared sine of the angle between the two directions.
    cosine: f32,
    sine_squared: f32,
}

// Returns how `surface` bends at `uv`. Where the partial derivatives give no
// normal, the bending is zero and `sine_squared` is 1.
fn bicubic_bezier_patch_bending(surface: BicubicBezierPatch_vec3f, uv: vec2f) -> Bending {
    let du = bicubic_bezier_patch_derivative_u_vec3f(surface, uv);
    let dv = bicubic_bezier_patch_derivative_v_vec3f(surface, uv);
    let along_u = normalize_or_zero_vec3f(du);
    let along_v = normalize_or_zero_vec3f(dv);

    // The same direction and cutoffs as the patch normal, without its fallbacks.
    let normal = unit_cross(along_u, along_v);
    if all(normal == vec3f(0.0)) {
        return Bending(0.0, 0.0, 0.0, 0.0, 1.0);
    }

    // Divide the second derivatives by the lengths of the first in steps, so that
    // no product of lengths leaves the range of `f32`.
    let inv_u = inverseSqrt(dot(du, du));
    let inv_v = inverseSqrt(dot(dv, dv));
    let uu = (dot(normal, bicubic_bezier_patch_second_derivative_uu_vec3f(surface, uv)) * inv_u)
        * inv_u;
    let mixed = (dot(normal, bicubic_bezier_patch_second_derivative_uv_vec3f(surface, uv)) * inv_u)
        * inv_v;
    let vv = (dot(normal, bicubic_bezier_patch_second_derivative_vv_vec3f(surface, uv)) * inv_v)
        * inv_v;
    let perpendicular = cross(along_u, along_v);
    return Bending(uu, mixed, vv, dot(along_u, along_v), dot(perpendicular, perpendicular));
}

/// Returns the [mean curvature](https://en.wikipedia.org/wiki/Mean_curvature) of `surface` at `uv`: the average of its
/// two principal curvatures, in inverse length units.
///
/// The result is positive where the surface bends toward the side its normal
/// points to, and negative where it bends away. A bowl whose normal points up
/// is positive and a dome is negative, as for
/// [`heightfield_mean_curvature`](nibe_gpu::geom::heightfield::heightfield_mean_curvature)
/// in `nibe_gpu::geom::heightfield`. The normal points along `cross(du, dv)`, as
/// in [`bicubic_bezier_patch_normal`], so swapping `u` and `v` flips the sign.
///
/// Returns 0 where the partial derivatives give no normal:
///
/// - where either is shorter than 2^-51, as along an edge that collapses to a
///   point;
/// - where they are within about 2^-12 radians, about 0.014°, of pointing the
///   same or opposite ways.
///
/// The surface can still be curved there, and
/// [`bicubic_bezier_patch_normal`] can still return a normal. To estimate the
/// curvature at the pole of a dome, for example, move `uv` a little way into the
/// patch.
///
/// Close to such a point, rounding errors grow. For the mean curvature, they are
/// a few times 2^-24 times `b / s³`. Here `s` is the sine of the angle between the
/// partial derivatives, and `b` is the largest of the second derivatives, each divided by the
/// lengths of the two partial derivatives it corresponds to. For the Gaussian
/// curvature, replace `b` with `b²`. When the partial derivatives are within about
/// 0.3° of parallel, the error can exceed `b` itself, so treat the result as
/// meaningless unless the curvature is much larger than that.
///
/// Requires every component of the differences between control points to be
/// at most 2^55 in magnitude.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
@must_use
public fn bicubic_bezier_patch_mean_curvature(surface: BicubicBezierPatch_vec3f, uv: vec2f) -> f32 {
    let bend = bicubic_bezier_patch_bending(surface, uv);
    return 0.5 * (bend.uu - 2.0 * bend.uv * bend.cosine + bend.vv) / bend.sine_squared;
}

/// Returns the [Gaussian curvature](https://en.wikipedia.org/wiki/Gaussian_curvature) of `surface` at `uv`: the product
/// of its two principal curvatures, in inverse length squared.
///
/// The result is positive on a dome or a bowl, negative on a saddle, and zero on
/// a surface that bends in only one direction, such as a cylinder. It does not
/// depend on which way the normal points.
///
/// With the mean curvature `h` and this result `k`, the principal curvatures are
/// `h + sqrt(h * h - k)` and `h - sqrt(h * h - k)`. Rounding can make
/// `h * h - k` slightly negative where they are equal, so clamp it to 0 first.
///
/// Returns 0 where the partial derivatives give no normal:
///
/// - where either is shorter than 2^-51, as along an edge that collapses to a
///   point;
/// - where they are within about 2^-12 radians, about 0.014°, of pointing the
///   same or opposite ways.
///
/// The surface can still be curved there, and
/// [`bicubic_bezier_patch_normal`] can still return a normal. To estimate the
/// curvature at the pole of a dome, for example, move `uv` a little way into the
/// patch.
///
/// Close to such a point, rounding errors grow. For the mean curvature, they are
/// a few times 2^-24 times `b / s³`. Here `s` is the sine of the angle between the
/// partial derivatives, and `b` is the largest of the second derivatives, each divided by the
/// lengths of the two partial derivatives it corresponds to. For the Gaussian
/// curvature, replace `b` with `b²`. When the partial derivatives are within about
/// 0.3° of parallel, the error can exceed `b` itself, so treat the result as
/// meaningless unless the curvature is much larger than that.
///
/// Requires every component of the differences between control points to be
/// at most 2^55 in magnitude.
///
/// Requires `uv` in the unit square: both components from 0 to 1. Outside it
/// the polynomial is extrapolated, with no accuracy bound.
@must_use
public fn bicubic_bezier_patch_gaussian_curvature(
    surface: BicubicBezierPatch_vec3f,
    uv: vec2f,
) -> f32 {
    let bend = bicubic_bezier_patch_bending(surface, uv);
    return (bend.uu * bend.vv - bend.uv * bend.uv) / bend.sine_squared;
}
