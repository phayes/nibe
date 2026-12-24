// Generated from src/shaders/numerics/quadrature.wesl.j2. Do not edit.
//! [Gauss–Legendre quadrature](https://en.wikipedia.org/wiki/Gauss%E2%80%93Legendre_quadrature): integrates a smooth function over an interval
//! from a few samples.
//!
//! Each function gives one sample point of a rule: where to evaluate your
//! function, and the weight to multiply the result by. The integral is the sum
//! of the weighted values. You write the loop, so the function can be any
//! expression and can return a scalar, a vector or a colour.
//!
//! ```wesl
//! import nibe_gpu::numerics::quadrature::gauss_legendre_4;
//!
//! // Returns the integral of `exp(-x * x)` from `a` to `b`.
//! fn integrate_bell(a: f32, b: f32) -> f32 {
//!     var sum = 0.0;
//!     for (var i = 0u; i < 4u; i++) {
//!         let point = gauss_legendre_4(i, a, b);
//!         sum += point.weight * exp(-point.x * point.x);
//!     }
//!     return sum;
//! }
//! ```
//!
//! ### Choosing a rule
//!
//! A rule with `n` points is exact, up to rounding, for every polynomial of
//! degree `2 * n - 1` or less. For other smooth functions, use enough points to
//! follow the fastest change. The list gives the longest sine wave, counted in
//! full cycles over the interval, that each rule integrates with an error below
//! 0.1% of the wave's amplitude times the interval's length.
//!
//! - [`gauss_legendre_2`]: exact to degree 3; 0.2 cycles.
//! - [`gauss_legendre_3`]: exact to degree 5; 0.5 cycles.
//! - [`gauss_legendre_4`]: exact to degree 7; 0.9 cycles.
//! - [`gauss_legendre_5`]: exact to degree 9; 1.4 cycles.
//! - [`gauss_legendre_8`]: exact to degree 15; 2.9 cycles.
//! - [`gauss_legendre_16`]: exact to degree 31; 7.3 cycles.
//!
//! To check a choice, compare the result with that of a larger rule. The
//! difference is an estimate of the smaller rule's error.
//!
//! ### Splitting the interval
//!
//! More points help only where the function is smooth. Split the interval and
//! add the integrals of the pieces when the function has:
//!
//! - **A jump or a corner**, such as the edge of a shadow or an `abs`. Split
//!   exactly there, so that each piece is smooth.
//! - **A narrow peak.** Every sample can miss it. Use a short piece around it.
//! - **More cycles than the largest rule can follow.** Use equal pieces.
//!
//! Halving a short enough interval divides the error of an `n`-point rule by
//! about `4^n` when the function is smooth. A function that grows without limit
//! at an end, such as `1 / sqrt(x)` at 0, converges slowly in either case.
//! Substitute a variable that removes the infinite value first.

/// One sample point of an integration rule.
public struct QuadraturePoint {
    /// Where to evaluate the function.
    x: f32,

    /// Factor for the function's value at `x`. It includes the length of the
    /// interval.
    weight: f32,
}

// The 2-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_2 = array<vec2f, 1>(vec2f(0.21132486540518712, 0.5));

/// Returns point `i` of the 2-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 1. Sum `weight * f(x)` over all 2 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 3 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_2(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 1u - i;
    let entry = half_rule_2[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}

// The 3-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_3 = array<vec2f, 2>(
        vec2f(0.11270166537925831, 0.27777777777777778),
        vec2f(0.5, 0.44444444444444444),
    );

/// Returns point `i` of the 3-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 2. Sum `weight * f(x)` over all 3 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 5 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_3(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 2u - i;
    let entry = half_rule_3[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}

// The 4-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_4 = array<vec2f, 2>(
        vec2f(0.069431844202973714, 0.17392742256872692),
        vec2f(0.33000947820757187, 0.32607257743127305),
    );

/// Returns point `i` of the 4-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 3. Sum `weight * f(x)` over all 4 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 7 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_4(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 3u - i;
    let entry = half_rule_4[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}

// The 5-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_5 = array<vec2f, 3>(
        vec2f(0.046910077030668004, 0.11846344252809454),
        vec2f(0.23076534494715846, 0.23931433524968324),
        vec2f(0.5, 0.28444444444444444),
    );

/// Returns point `i` of the 5-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 4. Sum `weight * f(x)` over all 5 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 9 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_5(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 4u - i;
    let entry = half_rule_5[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}

// The 8-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_8 = array<vec2f, 4>(
        vec2f(0.019855071751231884, 0.050614268145188129),
        vec2f(0.10166676129318664, 0.11119051722668724),
        vec2f(0.2372337950418355, 0.15685332293894363),
        vec2f(0.40828267875217511, 0.181341891689181),
    );

/// Returns point `i` of the 8-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 7. Sum `weight * f(x)` over all 8 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 15 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_8(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 7u - i;
    let entry = half_rule_8[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}

// The 16-point rule on [0, 1], for the points nearer to 0: distance from 0, and
// weight. The other points mirror them.
const half_rule_16 = array<vec2f, 8>(
        vec2f(0.0052995325041750333, 0.013576229705877048),
        vec2f(0.02771248846338371, 0.031126761969323947),
        vec2f(0.067184398806084122, 0.047579255841246393),
        vec2f(0.12229779582249849, 0.062314485627766938),
        vec2f(0.19106187779867811, 0.074797994408288368),
        vec2f(0.27099161117138632, 0.084578259697501268),
        vec2f(0.35919822461037054, 0.091301707522461792),
        vec2f(0.45249374508118129, 0.094725305227534251),
    );

/// Returns point `i` of the 16-point Gauss–Legendre rule for integrating from
/// `a` to `b`.
///
/// Requires `i` from 0 to 15. Sum `weight * f(x)` over all 16 points to get
/// the integral of `f`. The result is exact, up to rounding, when `f` is a
/// polynomial of degree 31 or less.
///
/// The points run in order from `a` to `b`, without including either end. On an
/// interval only a few ULP wide, a point can round to an end. If `b` is less
/// than `a`, the weights are negative, so the integral changes sign as usual.
/// If they are equal, the weights are zero.
@must_use public fn gauss_legendre_16(i: u32, a: f32, b: f32) -> QuadraturePoint {
    // Measure each point from the nearer end, which keeps points close to an end
    // accurate and the rule symmetric.
    let mirrored = 15u - i;
    let entry = half_rule_16[min(i, mirrored)];
    let span = b - a;
    let offset = span * entry.x;
    return QuadraturePoint(select(b - offset, a + offset, i <= mirrored), span * entry.y);
}
