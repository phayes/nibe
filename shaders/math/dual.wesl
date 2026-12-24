// Generated from src/shaders/math/dual.wesl.j2. Do not edit.
//! Exact derivatives of your own formulas, up to rounding, with
//! [dual numbers](https://en.wikipedia.org/wiki/Dual_number). A dual number
//! holds a value together with its derivatives. Write a formula with the
//! functions here, and its result carries its own gradient. There is no step
//! size to choose and nothing to differentiate by hand.
//!
//! When you can only sample a function and not rewrite it, estimate its
//! gradient with
//! [`central_gradient_3d`](nibe_gpu::diff::stencil::central_gradient_3d) in
//! `nibe_gpu::diff::stencil` instead.
//!
//! ### Layout
//!
//! A 2D dual number is `vec3f(value, d/dx, d/dy)`, and a 3D one is
//! `vec4f(value, d/dx, d/dy, d/dz)`. The `_grad` functions of
//! `sdf::gradient`, `noise::gradient` and `noise::value` return the same
//! layout, so you can use their results here directly, and pass results from
//! here to functions that take that layout.
//!
//! [`dual_point`] turns a point into one dual number per coordinate. Use
//! [`dual_constant`] for a number that does not depend on the point.
//!
//! This example returns the signed distance to a torus around the y axis,
//! with its gradient:
//!
//! ```wesl
//! import nibe_gpu::math::dual::{dual_constant_3d, dual_hypot_3d, dual_point_3d};
//!
//! fn torus(point: vec3f, ring_radius: f32, tube_radius: f32) -> vec4f {
//!     let p = dual_point_3d(point);
//!     let from_ring = dual_hypot_3d(p[0], p[2]) - dual_constant_3d(ring_radius);
//!     return dual_hypot_3d(from_ring, p[1]) - dual_constant_3d(tube_radius);
//! }
//! ```
//!
//! ### Moved and warped points
//!
//! To use an existing `_grad` function at a point that you have rotated or
//! warped, work out the moved point with dual numbers. Pass its plain
//! coordinates, from [`dual_values`], to the function. Then use
//! [`dual_chain_grad`] to get derivatives with respect to the original point:
//!
//! ```wesl
//! import nibe_gpu::math::dual::{dual_chain_grad_2d, dual_mul_2d, dual_point_2d, dual_values_2d};
//! import nibe_gpu::sdf::gradient::sdf_circle_grad;
//!
//! // A circle bent sideways by the square of its height.
//! fn bent_circle(point: vec2f, radius: f32) -> vec3f {
//!     let p = dual_point_2d(point);
//!     let q = mat2x3f(p[0] + dual_mul_2d(p[1], p[1]), p[1]);
//!     return dual_chain_grad_2d(q, sdf_circle_grad(dual_values_2d(q), radius));
//! }
//! ```
//!
//! ### Plain operators
//!
//! For dual numbers `a` and `b` and an `f32` `s`, these WGSL expressions are
//! already correct:
//!
//! - `a + b`, `a - b` and `-a`.
//! - `s * a` and `a / s`.
//! - `mix(a, b, s)`. For a weight that depends on the point, use [`dual_mix`].
//! - `p * transpose(m)`, which applies the matrix `m` to a point `p` from
//!   [`dual_point`], for example to rotate it.
//!
//! These compile but give wrong derivatives:
//!
//! - `a + s` also adds `s` to every derivative. Use `a + dual_constant_2d(s)`
//!   or its 3D version.
//! - `a * b` and `a / b` work component by component. Use [`dual_mul`] and
//!   [`dual_div`].
//! - WGSL functions such as `sin(a)`, `min(a, b)` and `length(a)` treat the
//!   derivatives as more values. Use the versions here, or [`dual_chain`] for
//!   a function that has none.
//!
//! ### Branches and rounding
//!
//! You can compare values, as in `if (a.x < b.x)`, and branch on the result.
//! The derivatives are those of the branch taken. They do not account for the
//! condition changing, so they miss any jump between the branches.
//!
//! `floor`, `ceil` and `round` have zero slope between their jumps, so treat
//! their results as constants. For example,
//! `a - dual_constant_2d(floor(a.x))` repeats `a` over each unit interval and
//! keeps its derivatives.
//!
//! ### Points with no derivative
//!
//! Some functions have points where the value exists but the derivative does
//! not. The result there is always finite:
//!
//! - Where the slope is infinite, the derivatives are zero. This happens in
//!   [`dual_sqrt`] at zero, [`dual_pow`] at zero with an exponent between 0
//!   and 1, and [`dual_asin`] and [`dual_acos`] at -1 and 1.
//! - Where every direction is equally valid, the derivatives are zero. This
//!   happens in [`dual_length`] and [`dual_hypot`] at zero length, and in
//!   [`dual_atan2`] at the origin.
//! - Where two smooth pieces meet, the result uses the derivatives of one
//!   piece. [`dual_min`] and [`dual_max`] use their first argument on a tie,
//!   and [`dual_abs`] uses the positive side at zero.
//!
//! [`dual_div`] by zero and [`dual_log`] of zero have no value either, so
//! those inputs are not allowed.

import nibe_gpu::math::complex::complex_arg;
import nibe_gpu::math::float::reciprocal::{div_or_f32, div_or_vec2f};
import nibe_gpu::math::vector::{normalize_or_zero_vec2f, normalize_or_zero_vec3f};

/// Returns `value` as a dual number whose derivatives are all zero: a number
/// that does not change as the point moves.
///
/// @family dual_constant
/// @variant dim=2d
@must_use public fn dual_constant_2d(value: f32) -> vec3f {
    return vec3f(value, vec2f(0.0));
}

/// Returns the coordinates of `point` as dual numbers, one per column, to use
/// as the inputs of a formula.
///
/// With `let p = dual_point_2d(point)`, `p[0]` is x and `p[1]` is y.
///
/// The formula's derivatives are then taken with respect to those coordinates.
///
/// @family dual_point
/// @variant dim=2d
@must_use public fn dual_point_2d(point: vec2f) -> mat2x3f {
    return mat2x3f(vec3f(point.x, 1.0, 0.0), vec3f(point.y, 0.0, 1.0));
}

/// Returns the values of the dual coordinates `q`, without their derivatives.
/// `q` holds one dual number per column, as [`dual_point`] returns.
///
/// Use it to pass a computed point to a function that takes a plain one. See
/// [`dual_chain_grad`] for restoring the derivatives afterwards.
///
/// @family dual_values
/// @variant dim=2d
@must_use public fn dual_values_2d(q: mat2x3f) -> vec2f {
    return vec2f(q[0].x, q[1].x);
}

/// Returns the result of a `_grad` function at the computed point `q`, with
/// its derivatives taken with respect to the original point.
///
/// `q` holds one dual number per column: coordinates worked out from
/// [`dual_point`], such as a rotated or warped point. `sample` is the
/// function's value and gradient at
/// [`dual_values(q)`](nibe_gpu::math::dual::dual_values).
///
/// For a function of a single dual number, use [`dual_chain`].
///
/// @family dual_chain_grad
/// @variant dim=2d
@must_use public fn dual_chain_grad_2d(q: mat2x3f, sample: vec3f) -> vec3f {
    // Sum each coordinate's derivatives, weighted by the slope along that
    // coordinate. The first component of the sum has no meaning here.
    let weighted = q * sample.yz;
    return vec3f(sample.x, weighted.yz);
}

/// Returns `f(a)` for a function `f` of your own, using the chain rule.
///
/// Pass `f(a.x)` as `value` and the slope of `f` at `a.x` as `derivative`.
/// For example, `dual_chain_2d(a, sinh(a.x), cosh(a.x))` is the hyperbolic
/// sine of `a`.
///
/// For a function of two dual numbers, add one call per argument. Give the
/// value to only one of them:
/// `dual_chain_2d(a, value, slope_in_a) + dual_chain_2d(b, 0.0, slope_in_b)`.
///
/// @family dual_chain
/// @variant dim=2d
@must_use public fn dual_chain_2d(a: vec3f, value: f32, derivative: f32) -> vec3f {
    return vec3f(value, derivative * a.yz);
}

/// Returns the product `a * b`.
///
/// To multiply by a plain `f32`, use `s * a`.
///
/// @family dual_mul
/// @variant dim=2d
@must_use public fn dual_mul_2d(a: vec3f, b: vec3f) -> vec3f {
    return vec3f(a.x * b.x, a.x * b.yz + b.x * a.yz);
}

/// Returns the quotient `a / b`.
///
/// `b.x` must be nonzero. The result must stay finite, which a divisor very
/// close to zero can prevent: the derivatives grow with `1 / b.x²`.
///
/// To divide by a plain `f32`, use `a / s`.
///
/// @family dual_div
/// @variant dim=2d
@must_use public fn dual_div_2d(a: vec3f, b: vec3f) -> vec3f {
    let quotient = a.x / b.x;
    return vec3f(quotient, (a.yz - quotient * b.yz) / b.x);
}

/// Returns the square root of `a`.
///
/// At zero the slope is infinite, and the result is zero with zero
/// derivatives. A negative `a.x`, such as rounding can leave in `1 - x²`,
/// gives the same result.
///
/// For the root of a sum of squares, use [`dual_hypot`] or [`dual_length`].
///
/// @family dual_sqrt
/// @variant dim=2d
@must_use public fn dual_sqrt_2d(a: vec3f) -> vec3f {
    let root = sqrt(max(a.x, 0.0));
    return dual_chain_2d(a, root, div_or_f32(0.5, root, 0.0));
}

/// Returns `a` raised to a constant `exponent`.
///
/// `a.x` must not be negative. For a small whole exponent, repeated
/// [`dual_mul`] is more accurate and accepts negative values.
///
/// When `a.x` is zero, `exponent` must not be negative. The result there
/// depends on the exponent:
///
/// - Above 1, the value and the derivatives are zero.
/// - Exactly 1, the result is `a`.
/// - Between 0 and 1, the slope is infinite, and the value and the
///   derivatives are zero.
/// - Exactly 0, the value is 1 and the derivatives are zero.
///
/// The result must stay finite. A positive `a.x` close to zero with a negative
/// exponent can prevent that: the derivatives can overflow even when the value
/// does not.
///
/// For an exponent `b` that is itself a dual number, use
/// `dual_exp_2d(dual_mul_2d(b, dual_log_2d(a)))`, which needs a positive `a.x`.
///
/// @family dual_pow
/// @variant dim=2d
@must_use public fn dual_pow_2d(a: vec3f, exponent: f32) -> vec3f {
    // WGSL leaves some powers of zero undefined, so evaluate `pow` at one
    // there and choose the result separately.
    let is_zero = a.x == 0.0;
    let base = select(a.x, 1.0, is_zero);
    let value = pow(base, exponent);
    let slope = exponent * pow(base, exponent - 1.0);

    let value_at_zero = select(0.0, 1.0, exponent == 0.0);
    let slope_at_zero = select(0.0, 1.0, exponent == 1.0);
    return dual_chain_2d(
            a,
            select(value, value_at_zero, is_zero),
            select(slope, slope_at_zero, is_zero),
        );
}

/// Returns [`e`](nibe_gpu::math::consts::e) raised to the power `a`.
///
/// `a.x` must be no larger than 88, so that the result stays finite.
///
/// @family dual_exp
/// @variant dim=2d
@must_use public fn dual_exp_2d(a: vec3f) -> vec3f {
    let value = exp(a.x);
    return dual_chain_2d(a, value, value);
}

/// Returns the natural logarithm of `a`.
///
/// `a.x` must be positive.
///
/// @family dual_log
/// @variant dim=2d
@must_use public fn dual_log_2d(a: vec3f) -> vec3f {
    return dual_chain_2d(a, log(a.x), 1.0 / a.x);
}

/// Returns the sine of `a`, an angle in radians.
///
/// WGSL bounds the error of `sin` and `cos` to 2^-11 for angles from -π to π,
/// and gives no bound outside that range. The derivatives have that error
/// times the derivatives of `a`.
///
/// @family dual_sin
/// @variant dim=2d
@must_use public fn dual_sin_2d(a: vec3f) -> vec3f {
    return dual_chain_2d(a, sin(a.x), cos(a.x));
}

/// Returns the cosine of `a`, an angle in radians.
///
/// WGSL bounds the error of `sin` and `cos` to 2^-11 for angles from -π to π,
/// and gives no bound outside that range. The derivatives have that error
/// times the derivatives of `a`.
///
/// @family dual_cos
/// @variant dim=2d
@must_use public fn dual_cos_2d(a: vec3f) -> vec3f {
    return dual_chain_2d(a, cos(a.x), -sin(a.x));
}

/// Returns the tangent of `a`, an angle in radians.
///
/// Near odd multiples of π/2 the value and the derivatives grow without bound
/// and lose accuracy.
///
/// @family dual_tan
/// @variant dim=2d
@must_use public fn dual_tan_2d(a: vec3f) -> vec3f {
    let value = tan(a.x);
    return dual_chain_2d(a, value, 1.0 + value * value);
}

/// Returns the arcsine of `a` in radians, from -π/2 to π/2.
///
/// At -1 and 1 the slope is infinite, and the derivatives are zero. An `a.x`
/// beyond either end gives the same result as that end.
///
/// @family dual_asin
/// @variant dim=2d
@must_use public fn dual_asin_2d(a: vec3f) -> vec3f {
    let x = clamp(a.x, -1.0, 1.0);
    let slope = div_or_f32(1.0, sqrt((1.0 - x) * (1.0 + x)), 0.0);
    return dual_chain_2d(a, asin(x), slope);
}

/// Returns the arccosine of `a` in radians, from 0 to π.
///
/// At -1 and 1 the slope is infinite, and the derivatives are zero. An `a.x`
/// beyond either end gives the same result as that end.
///
/// @family dual_acos
/// @variant dim=2d
@must_use public fn dual_acos_2d(a: vec3f) -> vec3f {
    let x = clamp(a.x, -1.0, 1.0);
    let slope = div_or_f32(-1.0, sqrt((1.0 - x) * (1.0 + x)), 0.0);
    return dual_chain_2d(a, acos(x), slope);
}

/// Returns the arctangent of `a` in radians, from -π/2 to π/2.
///
/// For the angle of a point, use [`dual_atan2`].
///
/// @family dual_atan
/// @variant dim=2d
@must_use public fn dual_atan_2d(a: vec3f) -> vec3f {
    return dual_chain_2d(a, atan(a.x), 1.0 / (1.0 + a.x * a.x));
}

/// Returns the angle of the point `(x, y)` from the positive x axis, in
/// radians from -π to π. The arguments are in the same order as in WGSL's
/// `atan2`, with `y` first.
///
/// The angle jumps between π and -π across the negative x axis, where either
/// value may be returned. The derivatives do not jump there.
///
/// When both values are zero, the angle and the derivatives are zero. The
/// derivatives are also zero when `x.x² + y.x²` is below 2^-126.
///
/// @family dual_atan2
/// @variant dim=2d
@must_use public fn dual_atan2_2d(y: vec3f, x: vec3f) -> vec3f {
    let position = vec2f(x.x, y.x);
    let slopes = div_or_vec2f(position, vec2f(dot(position, position)), vec2f(0.0));
    return vec3f(complex_arg(position), slopes.x * y.yz - slopes.y * x.yz);
}

/// Returns the absolute value of `a`.
///
/// At zero, where the slope changes sign, the result is `a` with its
/// derivatives unchanged.
///
/// @family dual_abs
/// @variant dim=2d
@must_use public fn dual_abs_2d(a: vec3f) -> vec3f {
    return select(-a, a, a.x >= 0.0);
}

/// Returns whichever of `a` and `b` has the smaller value, with its
/// derivatives.
///
/// When the values are equal, the result is `a`.
///
/// @family dual_min
/// @variant dim=2d
@must_use public fn dual_min_2d(a: vec3f, b: vec3f) -> vec3f {
    return select(b, a, a.x <= b.x);
}

/// Returns whichever of `a` and `b` has the larger value, with its
/// derivatives.
///
/// When the values are equal, the result is `a`.
///
/// @family dual_max
/// @variant dim=2d
@must_use public fn dual_max_2d(a: vec3f, b: vec3f) -> vec3f {
    return select(b, a, a.x >= b.x);
}

/// Returns the blend `a * (1 - t) + b * t`, where the weight `t` is itself a
/// dual number.
///
/// The derivatives include the change in the weight. `t.x` may lie outside 0
/// to 1, which extrapolates. For a constant weight, use WGSL's `mix(a, b, s)`
/// with an `f32` `s`.
///
/// @family dual_mix
/// @variant dim=2d
@must_use public fn dual_mix_2d(a: vec3f, b: vec3f, t: vec3f) -> vec3f {
    let blended = mix(a, b, t.x);
    return vec3f(blended.x, blended.yz + (b.x - a.x) * t.yz);
}

/// Returns `sqrt(a² + b²)`, the length of a vector with components `a` and
/// `b`.
///
/// At zero length the derivatives are zero. This also happens for lengths
/// below about 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// For a vector with one component per axis, such as a point, use
/// [`dual_length`].
///
/// @family dual_hypot
/// @variant dim=2d
@must_use public fn dual_hypot_2d(a: vec3f, b: vec3f) -> vec3f {
    let values = vec2f(a.x, b.x);
    let direction = normalize_or_zero_vec2f(values);
    return vec3f(sqrt(dot(values, values)), direction.x * a.yz + direction.y * b.yz);
}

/// Returns the length of the vector `v`, which holds one dual number per
/// column, as [`dual_point`] returns.
///
/// At zero length the derivatives are zero. This also happens for lengths
/// below about 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// For the length of just two components, use [`dual_hypot`].
///
/// @family dual_length
/// @variant dim=2d
@must_use public fn dual_length_2d(v: mat2x3f) -> vec3f {
    let values = dual_values_2d(v);
    // Each component's derivatives count in proportion to its share of the
    // unit direction.
    let weighted = v * normalize_or_zero_vec2f(values);
    return vec3f(sqrt(dot(values, values)), weighted.yz);
}

/// Returns `value` as a dual number whose derivatives are all zero: a number
/// that does not change as the point moves.
///
/// @family dual_constant
/// @variant dim=3d
@must_use public fn dual_constant_3d(value: f32) -> vec4f {
    return vec4f(value, vec3f(0.0));
}

/// Returns the coordinates of `point` as dual numbers, one per column, to use
/// as the inputs of a formula.
///
/// With `let p = dual_point_3d(point)`, `p[0]` is x, `p[1]` is y and `p[2]`
/// is z.
///
/// The formula's derivatives are then taken with respect to those coordinates.
///
/// @family dual_point
/// @variant dim=3d
@must_use public fn dual_point_3d(point: vec3f) -> mat3x4f {
    return mat3x4f(
            vec4f(point.x, 1.0, 0.0, 0.0),
            vec4f(point.y, 0.0, 1.0, 0.0),
            vec4f(point.z, 0.0, 0.0, 1.0),
        );
}

/// Returns the values of the dual coordinates `q`, without their derivatives.
/// `q` holds one dual number per column, as [`dual_point`] returns.
///
/// Use it to pass a computed point to a function that takes a plain one. See
/// [`dual_chain_grad`] for restoring the derivatives afterwards.
///
/// @family dual_values
/// @variant dim=3d
@must_use public fn dual_values_3d(q: mat3x4f) -> vec3f {
    return vec3f(q[0].x, q[1].x, q[2].x);
}

/// Returns the result of a `_grad` function at the computed point `q`, with
/// its derivatives taken with respect to the original point.
///
/// `q` holds one dual number per column: coordinates worked out from
/// [`dual_point`], such as a rotated or warped point. `sample` is the
/// function's value and gradient at
/// [`dual_values(q)`](nibe_gpu::math::dual::dual_values).
///
/// For a function of a single dual number, use [`dual_chain`].
///
/// @family dual_chain_grad
/// @variant dim=3d
@must_use public fn dual_chain_grad_3d(q: mat3x4f, sample: vec4f) -> vec4f {
    // Sum each coordinate's derivatives, weighted by the slope along that
    // coordinate. The first component of the sum has no meaning here.
    let weighted = q * sample.yzw;
    return vec4f(sample.x, weighted.yzw);
}

/// Returns `f(a)` for a function `f` of your own, using the chain rule.
///
/// Pass `f(a.x)` as `value` and the slope of `f` at `a.x` as `derivative`.
/// For example, `dual_chain_3d(a, sinh(a.x), cosh(a.x))` is the hyperbolic
/// sine of `a`.
///
/// For a function of two dual numbers, add one call per argument. Give the
/// value to only one of them:
/// `dual_chain_3d(a, value, slope_in_a) + dual_chain_3d(b, 0.0, slope_in_b)`.
///
/// @family dual_chain
/// @variant dim=3d
@must_use public fn dual_chain_3d(a: vec4f, value: f32, derivative: f32) -> vec4f {
    return vec4f(value, derivative * a.yzw);
}

/// Returns the product `a * b`.
///
/// To multiply by a plain `f32`, use `s * a`.
///
/// @family dual_mul
/// @variant dim=3d
@must_use public fn dual_mul_3d(a: vec4f, b: vec4f) -> vec4f {
    return vec4f(a.x * b.x, a.x * b.yzw + b.x * a.yzw);
}

/// Returns the quotient `a / b`.
///
/// `b.x` must be nonzero. The result must stay finite, which a divisor very
/// close to zero can prevent: the derivatives grow with `1 / b.x²`.
///
/// To divide by a plain `f32`, use `a / s`.
///
/// @family dual_div
/// @variant dim=3d
@must_use public fn dual_div_3d(a: vec4f, b: vec4f) -> vec4f {
    let quotient = a.x / b.x;
    return vec4f(quotient, (a.yzw - quotient * b.yzw) / b.x);
}

/// Returns the square root of `a`.
///
/// At zero the slope is infinite, and the result is zero with zero
/// derivatives. A negative `a.x`, such as rounding can leave in `1 - x²`,
/// gives the same result.
///
/// For the root of a sum of squares, use [`dual_hypot`] or [`dual_length`].
///
/// @family dual_sqrt
/// @variant dim=3d
@must_use public fn dual_sqrt_3d(a: vec4f) -> vec4f {
    let root = sqrt(max(a.x, 0.0));
    return dual_chain_3d(a, root, div_or_f32(0.5, root, 0.0));
}

/// Returns `a` raised to a constant `exponent`.
///
/// `a.x` must not be negative. For a small whole exponent, repeated
/// [`dual_mul`] is more accurate and accepts negative values.
///
/// When `a.x` is zero, `exponent` must not be negative. The result there
/// depends on the exponent:
///
/// - Above 1, the value and the derivatives are zero.
/// - Exactly 1, the result is `a`.
/// - Between 0 and 1, the slope is infinite, and the value and the
///   derivatives are zero.
/// - Exactly 0, the value is 1 and the derivatives are zero.
///
/// The result must stay finite. A positive `a.x` close to zero with a negative
/// exponent can prevent that: the derivatives can overflow even when the value
/// does not.
///
/// For an exponent `b` that is itself a dual number, use
/// `dual_exp_3d(dual_mul_3d(b, dual_log_3d(a)))`, which needs a positive `a.x`.
///
/// @family dual_pow
/// @variant dim=3d
@must_use public fn dual_pow_3d(a: vec4f, exponent: f32) -> vec4f {
    // WGSL leaves some powers of zero undefined, so evaluate `pow` at one
    // there and choose the result separately.
    let is_zero = a.x == 0.0;
    let base = select(a.x, 1.0, is_zero);
    let value = pow(base, exponent);
    let slope = exponent * pow(base, exponent - 1.0);

    let value_at_zero = select(0.0, 1.0, exponent == 0.0);
    let slope_at_zero = select(0.0, 1.0, exponent == 1.0);
    return dual_chain_3d(
            a,
            select(value, value_at_zero, is_zero),
            select(slope, slope_at_zero, is_zero),
        );
}

/// Returns [`e`](nibe_gpu::math::consts::e) raised to the power `a`.
///
/// `a.x` must be no larger than 88, so that the result stays finite.
///
/// @family dual_exp
/// @variant dim=3d
@must_use public fn dual_exp_3d(a: vec4f) -> vec4f {
    let value = exp(a.x);
    return dual_chain_3d(a, value, value);
}

/// Returns the natural logarithm of `a`.
///
/// `a.x` must be positive.
///
/// @family dual_log
/// @variant dim=3d
@must_use public fn dual_log_3d(a: vec4f) -> vec4f {
    return dual_chain_3d(a, log(a.x), 1.0 / a.x);
}

/// Returns the sine of `a`, an angle in radians.
///
/// WGSL bounds the error of `sin` and `cos` to 2^-11 for angles from -π to π,
/// and gives no bound outside that range. The derivatives have that error
/// times the derivatives of `a`.
///
/// @family dual_sin
/// @variant dim=3d
@must_use public fn dual_sin_3d(a: vec4f) -> vec4f {
    return dual_chain_3d(a, sin(a.x), cos(a.x));
}

/// Returns the cosine of `a`, an angle in radians.
///
/// WGSL bounds the error of `sin` and `cos` to 2^-11 for angles from -π to π,
/// and gives no bound outside that range. The derivatives have that error
/// times the derivatives of `a`.
///
/// @family dual_cos
/// @variant dim=3d
@must_use public fn dual_cos_3d(a: vec4f) -> vec4f {
    return dual_chain_3d(a, cos(a.x), -sin(a.x));
}

/// Returns the tangent of `a`, an angle in radians.
///
/// Near odd multiples of π/2 the value and the derivatives grow without bound
/// and lose accuracy.
///
/// @family dual_tan
/// @variant dim=3d
@must_use public fn dual_tan_3d(a: vec4f) -> vec4f {
    let value = tan(a.x);
    return dual_chain_3d(a, value, 1.0 + value * value);
}

/// Returns the arcsine of `a` in radians, from -π/2 to π/2.
///
/// At -1 and 1 the slope is infinite, and the derivatives are zero. An `a.x`
/// beyond either end gives the same result as that end.
///
/// @family dual_asin
/// @variant dim=3d
@must_use public fn dual_asin_3d(a: vec4f) -> vec4f {
    let x = clamp(a.x, -1.0, 1.0);
    let slope = div_or_f32(1.0, sqrt((1.0 - x) * (1.0 + x)), 0.0);
    return dual_chain_3d(a, asin(x), slope);
}

/// Returns the arccosine of `a` in radians, from 0 to π.
///
/// At -1 and 1 the slope is infinite, and the derivatives are zero. An `a.x`
/// beyond either end gives the same result as that end.
///
/// @family dual_acos
/// @variant dim=3d
@must_use public fn dual_acos_3d(a: vec4f) -> vec4f {
    let x = clamp(a.x, -1.0, 1.0);
    let slope = div_or_f32(-1.0, sqrt((1.0 - x) * (1.0 + x)), 0.0);
    return dual_chain_3d(a, acos(x), slope);
}

/// Returns the arctangent of `a` in radians, from -π/2 to π/2.
///
/// For the angle of a point, use [`dual_atan2`].
///
/// @family dual_atan
/// @variant dim=3d
@must_use public fn dual_atan_3d(a: vec4f) -> vec4f {
    return dual_chain_3d(a, atan(a.x), 1.0 / (1.0 + a.x * a.x));
}

/// Returns the angle of the point `(x, y)` from the positive x axis, in
/// radians from -π to π. The arguments are in the same order as in WGSL's
/// `atan2`, with `y` first.
///
/// The angle jumps between π and -π across the negative x axis, where either
/// value may be returned. The derivatives do not jump there.
///
/// When both values are zero, the angle and the derivatives are zero. The
/// derivatives are also zero when `x.x² + y.x²` is below 2^-126.
///
/// @family dual_atan2
/// @variant dim=3d
@must_use public fn dual_atan2_3d(y: vec4f, x: vec4f) -> vec4f {
    let position = vec2f(x.x, y.x);
    let slopes = div_or_vec2f(position, vec2f(dot(position, position)), vec2f(0.0));
    return vec4f(complex_arg(position), slopes.x * y.yzw - slopes.y * x.yzw);
}

/// Returns the absolute value of `a`.
///
/// At zero, where the slope changes sign, the result is `a` with its
/// derivatives unchanged.
///
/// @family dual_abs
/// @variant dim=3d
@must_use public fn dual_abs_3d(a: vec4f) -> vec4f {
    return select(-a, a, a.x >= 0.0);
}

/// Returns whichever of `a` and `b` has the smaller value, with its
/// derivatives.
///
/// When the values are equal, the result is `a`.
///
/// @family dual_min
/// @variant dim=3d
@must_use public fn dual_min_3d(a: vec4f, b: vec4f) -> vec4f {
    return select(b, a, a.x <= b.x);
}

/// Returns whichever of `a` and `b` has the larger value, with its
/// derivatives.
///
/// When the values are equal, the result is `a`.
///
/// @family dual_max
/// @variant dim=3d
@must_use public fn dual_max_3d(a: vec4f, b: vec4f) -> vec4f {
    return select(b, a, a.x >= b.x);
}

/// Returns the blend `a * (1 - t) + b * t`, where the weight `t` is itself a
/// dual number.
///
/// The derivatives include the change in the weight. `t.x` may lie outside 0
/// to 1, which extrapolates. For a constant weight, use WGSL's `mix(a, b, s)`
/// with an `f32` `s`.
///
/// @family dual_mix
/// @variant dim=3d
@must_use public fn dual_mix_3d(a: vec4f, b: vec4f, t: vec4f) -> vec4f {
    let blended = mix(a, b, t.x);
    return vec4f(blended.x, blended.yzw + (b.x - a.x) * t.yzw);
}

/// Returns `sqrt(a² + b²)`, the length of a vector with components `a` and
/// `b`.
///
/// At zero length the derivatives are zero. This also happens for lengths
/// below about 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// For a vector with one component per axis, such as a point, use
/// [`dual_length`].
///
/// @family dual_hypot
/// @variant dim=3d
@must_use public fn dual_hypot_3d(a: vec4f, b: vec4f) -> vec4f {
    let values = vec2f(a.x, b.x);
    let direction = normalize_or_zero_vec2f(values);
    return vec4f(sqrt(dot(values, values)), direction.x * a.yzw + direction.y * b.yzw);
}

/// Returns the length of the vector `v`, which holds one dual number per
/// column, as [`dual_point`] returns.
///
/// At zero length the derivatives are zero. This also happens for lengths
/// below about 4.4e-16, the threshold of
/// [`normalize_or_zero`](nibe_gpu::math::vector::normalize_or_zero).
///
/// For the length of just two components, use [`dual_hypot`].
///
/// @family dual_length
/// @variant dim=3d
@must_use public fn dual_length_3d(v: mat3x4f) -> vec4f {
    let values = dual_values_3d(v);
    // Each component's derivatives count in proportion to its share of the
    // unit direction.
    let weighted = v * normalize_or_zero_vec3f(values);
    return vec4f(sqrt(dot(values, values)), weighted.yzw);
}
