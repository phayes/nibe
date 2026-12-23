// Generated from src/shaders/curve/curvature.wesl.j2. Do not edit.
//! [Curvature](https://en.wikipedia.org/wiki/Curvature#Plane_curves) of parametric curves: how sharply a curve bends at a point.
//!
//! Curvature is one divided by the radius of the circle that fits the curve best
//! at that point. A straight line has curvature 0, and a circle of radius 2 has
//! curvature 0.5 everywhere.
//!
//! The functions take a curve's first and second derivatives, so they work with
//! every curve in `nibe_gpu::curve` and with your own. The result depends only on
//! the curve's shape. The speed at which the parameter moves along it makes no
//! difference.
//!
//! ```wesl
//! import nibe_gpu::curve::bezier::{CubicBezier_vec2f, cubic_bezier_derivative_vec2f, cubic_bezier_second_derivative_vec2f};
//! import nibe_gpu::curve::curvature::curvature_2d;
//!
//! // The signed curvature of `curve` at `t`.
//! fn bend(curve: CubicBezier_vec2f, t: f32) -> f32 {
//!     return curvature_2d(cubic_bezier_derivative_vec2f(curve, t), cubic_bezier_second_derivative_vec2f(curve, t));
//! }
//! ```

import nibe_gpu::math::vector::cross_2d;

// The smallest squared speed, 2^-102, that gives a direction. The unit tangents
// of `curve::bezier` use the same limit.
const min_speed_squared = 1.9721522630525295e-31;

/// Returns the signed curvature of a 2D curve at a point, in inverse length
/// units.
///
/// The result is positive where the curve turns counter-clockwise, from the +x
/// axis toward the +y axis, and negative where it turns clockwise. Following the
/// curve in the opposite direction flips the sign.
///
/// `derivative` and `second_derivative` are the curve's first and second
/// derivatives at that point, with respect to the same parameter.
///
/// Returns 0 when `derivative` is shorter than 2^-51, because these two
/// derivatives don't determine the curvature there. This happens:
///
/// - at a [cusp](https://en.wikipedia.org/wiki/Cusp_%28singularity%29);
/// - at an end of a Bézier curve whose neighbouring control point coincides with
///   that end.
///
/// At both, the curvature of a curve that is not straight usually grows without
/// limit as the parameter approaches the point, although the result at the point
/// is 0. Requires a result within the range of `f32`, which such a point can
/// exceed: a derivative of length 2^-50 with a second derivative of length 2^40
/// can overflow. A second derivative shorter than 2^-60 can count as zero.
///
/// The error is a few ULP of
/// `length(second_derivative) / dot(derivative, derivative)`. On a nearly
/// straight part of a curve whose speed changes, that can exceed the curvature itself.
///
/// @family curvature
/// @variant dim=2d
@must_use public fn curvature_2d(derivative: vec2f, second_derivative: vec2f) -> f32 {
    // Divide by the speed in steps, since its cube can overflow or underflow.
    let speed_squared = dot(derivative, derivative);
    let inv_speed = inverseSqrt(max(speed_squared, min_speed_squared));
    let turn = cross_2d(derivative * inv_speed, second_derivative);
    return select(0.0, (turn * inv_speed) * inv_speed, speed_squared >= min_speed_squared);
}

/// Returns the curvature of a 3D curve at a point, in inverse length units.
///
/// The result is never negative: a 3D curve has no clockwise or
/// counter-clockwise side.
///
/// `derivative` and `second_derivative` are the curve's first and second
/// derivatives at that point, with respect to the same parameter.
///
/// Returns 0 when `derivative` is shorter than 2^-51, because these two
/// derivatives don't determine the curvature there. This happens:
///
/// - at a [cusp](https://en.wikipedia.org/wiki/Cusp_%28singularity%29);
/// - at an end of a Bézier curve whose neighbouring control point coincides with
///   that end.
///
/// At both, the curvature of a curve that is not straight usually grows without
/// limit as the parameter approaches the point, although the result at the point
/// is 0. Requires a result within the range of `f32`, which such a point can
/// exceed: a derivative of length 2^-50 with a second derivative of length 2^40
/// can overflow. A second derivative shorter than 2^-60 can count as zero.
///
/// The error is a few ULP of
/// `length(second_derivative) / dot(derivative, derivative)`. On a nearly
/// straight part of a curve whose speed changes, that can exceed the curvature itself.
///
/// @family curvature
/// @variant dim=3d
@must_use public fn curvature_3d(derivative: vec3f, second_derivative: vec3f) -> f32 {
    // Divide by the speed in steps, since its cube can overflow or underflow.
    let speed_squared = dot(derivative, derivative);
    let inv_speed = inverseSqrt(max(speed_squared, min_speed_squared));
    let turn = length(cross(derivative * inv_speed, second_derivative));
    return select(0.0, (turn * inv_speed) * inv_speed, speed_squared >= min_speed_squared);
}
