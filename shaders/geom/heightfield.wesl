// Generated from src/shaders/geom/heightfield.wesl.j2. Do not edit.
//! Surface curvature of a graph `y = h(x, z)` from its first and second
//! derivatives. Slopes change the surface distances and normal, so the
//! Hessian eigenvalues alone describe the principal curvatures only at
//! a horizontal tangent.
//!
//! Pass `gradient = (x, z)` and `hessian = (xx, xz, zz)` in derivative
//! notation. Use the same length unit on all three axes. For sampled
//! heights, reuse the four axial neighbours from
//! [`central_gradient_2d`](nibe_gpu::diff::stencil::central_gradient_2d)
//! in [`central_hessian_2d`](nibe_gpu::diff::stencil::central_hessian_2d).
//! Near zero curvature, cancellation can obscure the sign.

/// Returns the mean of the two principal curvatures in inverse length
/// units. With the upward normal a bowl is positive and a dome negative.
/// At a horizontal tangent this is half the trace of `hessian`.
@must_use public fn heightfield_mean_curvature(gradient: vec2f, hessian: vec3f) -> f32 {
    // Divide the coefficients by 1 + |gradient|² before multiplying
    // by second derivatives. Cubing the normal length can overflow.
    let inv = inverseSqrt(1.0 + dot(gradient, gradient));
    let slope = gradient * inv;
    let axial = vec2f(inv * inv) + slope.yx * slope.yx;
    let mixed = -2.0 * slope.x * slope.y;
    return (0.5 * inv) * (dot(axial, hessian.xz) + mixed * hessian.y);
}

/// Returns the product of the two principal curvatures in inverse
/// length squared. Saddles have negative Gaussian curvature. Reversing
/// the normal leaves this value unchanged.
@must_use public fn heightfield_gaussian_curvature(gradient: vec2f, hessian: vec3f) -> f32 {
    let det = hessian.x * hessian.z - hessian.y * hessian.y;
    let inv = 1.0 / (1.0 + dot(gradient, gradient));
    // Apply the divisor in two steps, since its square can overflow. The clamp
    // to the f32 range never changes the value: it stops the compiler from
    // squaring the divisor first.
    const largest = 3.4028234663852886e38;
    return clamp(det * inv, -largest, largest) * inv;
}
