// Generated from src/shaders/diff/stencil.wesl.j2. Do not edit.
//! Finite-difference stencils on a regular grid, computed from neighbour
//! samples that you have already loaded or evaluated.
//!
//! - `central_gradient` estimates the gradient of a scalar field.
//! - `central_laplacian` estimates the Laplacian of a scalar field, with the
//!   5-point stencil in 2D and the 7-point stencil in 3D.
//! - `central_divergence` and `central_curl` estimate the divergence and curl
//!   of a vector field.
//!
//! ### Samples and spacing
//!
//! Every function takes the field's values at the neighbours of a point `p`,
//! one step away along each axis. `x_minus` is the sample at `p` minus
//! `spacing.x` along x, and `x_plus` the sample at `p` plus `spacing.x`; the
//! `y` and `z` samples follow the same pattern. `central_laplacian` also takes
//! `centre`, the sample at `p` itself.
//!
//! `spacing` is the distance between neighbouring samples on each axis, in the
//! units you want the derivatives in. Use `1` on each axis for derivatives per
//! texel or per cell. Every component must be positive.
//!
//! The functions read no textures or buffers, so they work the same for a
//! texture, a grid in a buffer, or a field you evaluate as a function, such as
//! a signed distance field.
//!
//! When you evaluate a field at `p ± spacing`, those positions are rounded to
//! `f32`, so the true offset differs from `spacing`. Keep `spacing` many times
//! larger than the rounding step of `p`; a spacing near that step gives a
//! poor or zero result.
//!
//! ### Grid edges
//!
//! At the edge of a grid, choose the samples to pass yourself, for example
//! with the index modes in `memory::stride`. Clamping a missing neighbour to
//! the centre sample halves the difference on that axis: the result becomes
//! `(x_plus - centre) / (2 spacing.x)` rather than a one-sided derivative.
//!
//! ### Accuracy
//!
//! Central differences are exact for fields that are quadratic in the
//! position: `central_gradient`, `central_divergence` and `central_curl` then
//! return the true derivatives, up to `f32` rounding. `central_laplacian` is
//! exact for cubic fields. For other fields the error shrinks with the square
//! of `spacing`.
//!
//! Each difference subtracts nearby samples, so its rounding error is relative
//! to the samples, not to the result. When the samples are large and nearly
//! equal, the result has few correct bits.
//!
//! ### Example
//!
//! The normal of a surface given by a signed distance function is the
//! direction of the function's gradient. Here the surface is a unit sphere,
//! and `h` sets the spacing. Choose it relative to the size of the surface's
//! details, or to the size of a pixel at `p` when rendering. For shapes built
//! from `nibe_gpu::sdf::gradient`, the exact gradient comes with the distance,
//! with no extra samples.
//!
//! ```wesl
//! import nibe_gpu::diff::stencil::central_gradient_3d;
//!
//! fn sphere_distance(p: vec3f) -> f32 {
//!     return length(p) - 1.0;
//! }
//!
//! fn surface_normal(p: vec3f, h: f32) -> vec3f {
//!     let gradient = central_gradient_3d(
//!         sphere_distance(p - vec3f(h, 0.0, 0.0)),
//!         sphere_distance(p + vec3f(h, 0.0, 0.0)),
//!         sphere_distance(p - vec3f(0.0, h, 0.0)),
//!         sphere_distance(p + vec3f(0.0, h, 0.0)),
//!         sphere_distance(p - vec3f(0.0, 0.0, h)),
//!         sphere_distance(p + vec3f(0.0, 0.0, h)),
//!         vec3f(h),
//!     );
//!     return normalize(gradient);
//! }
//! ```
//!
//! `normalize` needs a nonzero gradient. Where the field is flat, or every
//! sample rounds to the same value, the gradient is zero; check its length
//! first if `p` can be there.

// Provenance: original Nibe code.

/// Returns the central-difference gradient of a 2D scalar field from its four
/// neighbour samples: `(x_plus - x_minus) / (2 spacing.x)` along x, and the
/// same along y.
///
/// Every component of `spacing` must be positive.
///
/// @family central_gradient
/// @variant type=vec2f
@must_use
public fn central_gradient_2d(
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    spacing: vec2f,
) -> vec2f {
    return (vec2f(x_plus, y_plus) - vec2f(x_minus, y_minus)) / (2.0 * spacing);
}

/// Returns the central-difference gradient of a 3D scalar field from its six
/// neighbour samples: `(x_plus - x_minus) / (2 spacing.x)` along x, and the
/// same along y and z.
///
/// Every component of `spacing` must be positive.
///
/// @family central_gradient
/// @variant type=vec3f
@must_use
public fn central_gradient_3d(
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    z_minus: f32,
    z_plus: f32,
    spacing: vec3f,
) -> vec3f {
    return (vec3f(x_plus, y_plus, z_plus) - vec3f(x_minus, y_minus, z_minus)) / (2.0 * spacing);
}

/// Returns the 5-point Laplacian of a 2D scalar field from the sample at the
/// centre and its four neighbours: the sum over both axes of
/// `(minus - 2 centre + plus) / spacing²`.
///
/// Every component of `spacing` must be positive.
///
/// Each axis's term, and their sum, must stay finite. Dividing by `spacing²`
/// can overflow when the spacing is tiny and the samples differ greatly.
///
/// @family central_laplacian
/// @variant type=vec2f
@must_use
public fn central_laplacian_2d(
    centre: f32,
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    spacing: vec2f,
) -> f32 {
    // Differences from the centre cancel exactly when samples are close.
    let minus = vec2f(x_minus, y_minus) - centre;
    let plus = vec2f(x_plus, y_plus) - centre;
    let terms = (minus + plus) / (spacing * spacing);
    return terms.x + terms.y;
}

/// Returns the 7-point Laplacian of a 3D scalar field from the sample at the
/// centre and its six neighbours: the sum over all three axes of
/// `(minus - 2 centre + plus) / spacing²`.
///
/// Every component of `spacing` must be positive.
///
/// Each axis's term, and their sum, must stay finite. Dividing by `spacing²`
/// can overflow when the spacing is tiny and the samples differ greatly.
///
/// @family central_laplacian
/// @variant type=vec3f
@must_use
public fn central_laplacian_3d(
    centre: f32,
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    z_minus: f32,
    z_plus: f32,
    spacing: vec3f,
) -> f32 {
    // Differences from the centre cancel exactly when samples are close.
    let minus = vec3f(x_minus, y_minus, z_minus) - centre;
    let plus = vec3f(x_plus, y_plus, z_plus) - centre;
    let terms = (minus + plus) / (spacing * spacing);
    return terms.x + terms.y + terms.z;
}

/// Returns the central-difference divergence of a 2D vector field from the
/// field's values at the four neighbours: `dFx/dx + dFy/dy`.
///
/// Only the x components of `x_minus` and `x_plus`, and the y components of
/// `y_minus` and `y_plus`, affect the result.
///
/// Every component of `spacing` must be positive.
///
/// @family central_divergence
/// @variant type=vec2f
@must_use
public fn central_divergence_2d(
    x_minus: vec2f,
    x_plus: vec2f,
    y_minus: vec2f,
    y_plus: vec2f,
    spacing: vec2f,
) -> f32 {
    let d = (vec2f(x_plus.x, y_plus.y) - vec2f(x_minus.x, y_minus.y)) / (2.0 * spacing);
    return d.x + d.y;
}

/// Returns the central-difference divergence of a 3D vector field from the
/// field's values at the six neighbours: `dFx/dx + dFy/dy + dFz/dz`.
///
/// Only the x components of `x_minus` and `x_plus`, and the matching
/// components of the y and z samples, affect the result.
///
/// Every component of `spacing` must be positive.
///
/// @family central_divergence
/// @variant type=vec3f
@must_use
public fn central_divergence_3d(
    x_minus: vec3f,
    x_plus: vec3f,
    y_minus: vec3f,
    y_plus: vec3f,
    z_minus: vec3f,
    z_plus: vec3f,
    spacing: vec3f,
) -> f32 {
    let d = (vec3f(x_plus.x, y_plus.y, z_plus.z) - vec3f(x_minus.x, y_minus.y, z_minus.z))
        / (2.0 * spacing);
    return d.x + d.y + d.z;
}

/// Returns the central-difference curl of a 2D vector field from the field's
/// values at the four neighbours: the scalar `dFy/dx - dFx/dy`.
///
/// This is the z component of the 3D curl of `(Fx, Fy, 0)`. With x to the
/// right and y up, it is positive where the field turns counter-clockwise.
///
/// Every component of `spacing` must be positive.
///
/// @family central_curl
/// @variant type=vec2f
@must_use
public fn central_curl_2d(
    x_minus: vec2f,
    x_plus: vec2f,
    y_minus: vec2f,
    y_plus: vec2f,
    spacing: vec2f,
) -> f32 {
    // Derivatives of the whole field along each axis.
    let dx = (x_plus - x_minus) / (2.0 * spacing.x);
    let dy = (y_plus - y_minus) / (2.0 * spacing.y);
    return dx.y - dy.x;
}

/// Returns the central-difference curl of a 3D vector field from the field's
/// values at the six neighbours:
/// `(dFz/dy - dFy/dz, dFx/dz - dFz/dx, dFy/dx - dFx/dy)`.
///
/// Every component of `spacing` must be positive.
///
/// @family central_curl
/// @variant type=vec3f
@must_use
public fn central_curl_3d(
    x_minus: vec3f,
    x_plus: vec3f,
    y_minus: vec3f,
    y_plus: vec3f,
    z_minus: vec3f,
    z_plus: vec3f,
    spacing: vec3f,
) -> vec3f {
    // Derivatives of the whole field along each axis.
    let dx = (x_plus - x_minus) / (2.0 * spacing.x);
    let dy = (y_plus - y_minus) / (2.0 * spacing.y);
    let dz = (z_plus - z_minus) / (2.0 * spacing.z);
    return vec3f(dy.z - dz.y, dz.x - dx.z, dx.y - dy.x);
}
