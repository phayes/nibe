// Generated from src/shaders/diff/stencil.wesl.j2. Do not edit.
//! Finite-difference stencils on a regular grid, computed from neighbour
//! samples that you have already loaded or evaluated.
//!
//! - [`central_gradient`] estimates the gradient of a scalar field.
//! - [`central_hessian`] estimates axial and mixed second derivatives
//!   from nine samples in 2D or nineteen in 3D.
//! - [`central_laplacian`] estimates the Laplacian of a scalar field, with the
//!   5-point stencil in 2D and the 7-point stencil in 3D.
//! - [`central_jacobian`] gives the full derivative matrix of a vector field.
//! - [`forward_derivative`] and [`backward_derivative`] estimate the first
//!   derivative from one side of a grid point.
//! - [`central_first_derivative`] and [`central_second_derivative`] give
//!   fourth-order accuracy along one axis.
//! - [`central_third_derivative`] and [`central_fourth_derivative`] estimate
//!   higher derivatives along one axis.
//! - [`central_divergence`] and [`central_curl`] estimate the divergence and
//!   curl of a vector field.
//!
//! ### Samples and spacing
//!
//! The single-axis stencils accept scalar or vector samples. For vectors
//! they differentiate each component independently using the same spacing.
//!
//! The 2D and 3D functions take samples around a point `p`,
//! one step away along each axis. `x_minus` is the sample at `p` minus
//! `spacing.x` along x, and `x_plus` the sample at `p` plus `spacing.x`; the
//! `y` and `z` samples follow the same pattern. [`central_laplacian`] and
//! [`central_hessian`] also take the sample at `p` itself.
//!
//! `spacing` is the distance between neighbouring samples on each axis, in the
//! units you want the derivatives in. Use `1` on each axis for derivatives per
//! texel or per cell. Every component must be positive.
//!
//! When you evaluate a field at `p ± spacing`, those positions are rounded to
//! `f32`, so the true offset differs from `spacing`. Keep `spacing` many times
//! larger than the rounding step of `p`; a spacing near that step gives a
//! poor or zero result.
//!
//! ### Grid edges
//!
//! Use [`forward_derivative`] at the low end of an axis and
//! [`backward_derivative`] at the high end. Each needs two neighbours on
//! the available side. For a vector field the result is one Jacobian column.
//!
//! For centred stencils you can choose boundary samples with the index modes
//! in `memory::stride`. At the low x edge, clamping `x_minus` to `centre` in
//! the two-sample centred first derivative gives
//! `(x_plus - centre) / (2 spacing.x)`. For a locally linear field this is
//! half the true x derivative. In general the ratio depends on the field.
//!
//! ### Accuracy
//!
//! For smooth fields the 2D and 3D stencils have second-order truncation
//! error in the largest spacing. Up to rounding, their first derivatives
//! are exact for quadratic fields and their second derivatives for cubics.
//! The single-axis stencils give their accuracy below.
//!
//! Each difference subtracts nearby samples, so its rounding error is relative
//! to the samples. When the samples are large and nearly
//! equal, the result has few correct bits. For a derivative of order `n`
//! along one axis, decreasing the spacing `h` amplifies sample errors
//! in proportion to $`1/h^n`$.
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
/// @variant dim=2d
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
/// @variant dim=3d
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

/// Returns the second derivatives of a scalar field as `(xx, xy, yy)`.
/// Pass three rows at increasing y, each ordered from minus x to plus x.
/// The middle component of `centre` is the field value at the query point.
///
/// Both components of `spacing` must be positive. Each derivative must fit
/// in `f32`. Small spacing amplifies sample rounding and can cause overflow.
/// The stencil is exact for cubic polynomials up to rounding.
///
/// Use [`symmetric_eigenvalues_2x2`](nibe_gpu::linalg::matrix::symmetric_eigenvalues_2x2)
/// to get the minimum and maximum directional second derivatives.
///
/// @family central_hessian
/// @variant dim=2d
@must_use
public fn central_hessian_2d(
    y_minus: vec3f,
    centre: vec3f,
    y_plus: vec3f,
    spacing: vec2f,
) -> vec3f {
    let minus = vec2f(centre.x, y_minus.y) - centre.y;
    let plus = vec2f(centre.z, y_plus.y) - centre.y;
    let axial = (minus + plus) / (spacing * spacing);
    let mixed = ((y_plus.z - y_plus.x) - (y_minus.z - y_minus.x)) / (4.0 * spacing.x * spacing.y);
    return vec3f(axial.x, mixed, axial.y);
}

/// Returns the symmetric matrix of second derivatives of a 3D scalar field
/// from 19 samples. Column zero is `(xx, xy, xz)`, column one is `(xy, yy, yz)`
/// and column two is `(xz, yz, zz)`.
///
/// Pass the value at the query point as `centre`. The three entries of
/// `minus` sample one step back along x, y and z separately. `plus` samples
/// one step forward. Each remaining vector holds the four diagonal samples
/// in the named plane, ordered `(--, +-, -+, ++)` with the first axis
/// changing fastest. For example, `xz.y` is one step along +x and −z.
///
/// Every component of `spacing` must be positive. Each derivative must fit
/// in `f32`. Small spacing amplifies sample rounding and can cause overflow.
/// The stencil is exact for cubic polynomials up to rounding.
///
/// @family central_hessian
/// @variant dim=3d
@must_use
public fn central_hessian_3d(
    centre: f32,
    minus: vec3f,
    plus: vec3f,
    xy: vec4f,
    xz: vec4f,
    yz: vec4f,
    spacing: vec3f,
) -> mat3x3f {
    let axial = ((minus - centre) + (plus - centre)) / (spacing * spacing);
    let high = vec3f(xy.w - xy.z, xz.w - xz.z, yz.w - yz.z);
    let low = vec3f(xy.y - xy.x, xz.y - xz.x, yz.y - yz.x);
    let mixed = (high - low) / (4.0 * spacing.xxy * spacing.yzz);
    return mat3x3f(
            vec3f(axial.x, mixed.x, mixed.y),
            vec3f(mixed.x, axial.y, mixed.z),
            vec3f(mixed.y, mixed.z, axial.z),
        );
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
/// @variant dim=2d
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
/// @variant dim=3d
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
/// @variant dim=2d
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
/// @variant dim=3d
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
/// @variant dim=2d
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
/// @variant dim=3d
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

/// Returns the Jacobian of a vector field at `p` by central differences.
/// Column `i` differentiates the whole vector along axis `i` in coordinate
/// order. Entry `J[i][j]` differentiates field component `j` along axis `i`.
///
/// Pass the field one step before and after `p` on each axis separately.
/// Each component of `spacing` must be positive. For smooth fields each
/// column has second-order accuracy in its axis spacing.
///
/// @family central_jacobian
/// @variant dim=2d
@must_use
public fn central_jacobian_2d(
    x_minus: vec2f,
    x_plus: vec2f,
    y_minus: vec2f,
    y_plus: vec2f,
    spacing: vec2f,
) -> mat2x2f {
    return mat2x2f(
            (x_plus - x_minus) / (2.0 * spacing.x),
            (y_plus - y_minus) / (2.0 * spacing.y),
        );
}

/// Returns the Jacobian of a vector field at `p` by central differences.
/// Column `i` differentiates the whole vector along axis `i` in coordinate
/// order. Entry `J[i][j]` differentiates field component `j` along axis `i`.
///
/// Pass the field one step before and after `p` on each axis separately.
/// Each component of `spacing` must be positive. For smooth fields each
/// column has second-order accuracy in its axis spacing.
///
/// @family central_jacobian
/// @variant dim=3d
@must_use
public fn central_jacobian_3d(
    x_minus: vec3f,
    x_plus: vec3f,
    y_minus: vec3f,
    y_plus: vec3f,
    z_minus: vec3f,
    z_plus: vec3f,
    spacing: vec3f,
) -> mat3x3f {
    return mat3x3f(
            (x_plus - x_minus) / (2.0 * spacing.x),
            (y_plus - y_minus) / (2.0 * spacing.y),
            (z_plus - z_minus) / (2.0 * spacing.z),
        );
}

/// Returns the first derivative at `p` along the positive axis
/// using a forward difference.
///
/// Pass samples at `p`, `p + h` and `p + 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family forward_derivative
/// @variant type=f32
@must_use public fn forward_derivative_f32(centre: f32, one: f32, two: f32, h: f32) -> f32 {
    return (4.0 * (one - centre) - (two - centre)) / (2.0 * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a backward difference.
///
/// Pass samples at `p`, `p - h` and `p - 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family backward_derivative
/// @variant type=f32
@must_use public fn backward_derivative_f32(centre: f32, one: f32, two: f32, h: f32) -> f32 {
    return (4.0 * (centre - one) - (centre - two)) / (2.0 * h);
}

/// Returns the first derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)` with positive spacing `h`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_first_derivative
/// @variant type=f32
@must_use
public fn central_first_derivative_f32(
    minus_two: f32,
    minus: f32,
    plus: f32,
    plus_two: f32,
    h: f32,
) -> f32 {
    return (8.0 * (plus - minus) - (plus_two - minus_two)) / (12.0 * h);
}

/// Returns the second derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)` with positive spacing `h`.
/// Each result must fit in `f32`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_second_derivative
/// @variant type=f32
@must_use
public fn central_second_derivative_f32(
    minus_two: f32,
    minus: f32,
    centre: f32,
    plus: f32,
    plus_two: f32,
    h: f32,
) -> f32 {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (16.0 * inner - outer) / (12.0 * h * h);
}

/// Returns the third derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)`. Keep `h` between 2^-40 and
/// 2^40 inclusive so its cube stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_third_derivative
/// @variant type=f32
@must_use
public fn central_third_derivative_f32(
    minus_two: f32,
    minus: f32,
    plus: f32,
    plus_two: f32,
    h: f32,
) -> f32 {
    return ((plus_two - minus_two) - 2.0 * (plus - minus)) / (2.0 * h * h * h);
}

/// Returns the fourth derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)`. Keep `h` between 2^-30 and
/// 2^30 inclusive so its fourth power stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_fourth_derivative
/// @variant type=f32
@must_use
public fn central_fourth_derivative_f32(
    minus_two: f32,
    minus: f32,
    centre: f32,
    plus: f32,
    plus_two: f32,
    h: f32,
) -> f32 {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (outer - 4.0 * inner) / (h * h * h * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a forward difference.
///
/// Pass samples at `p`, `p + h` and `p + 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family forward_derivative
/// @variant type=vec2f
@must_use
public fn forward_derivative_vec2f(centre: vec2f, one: vec2f, two: vec2f, h: f32) -> vec2f {
    return (4.0 * (one - centre) - (two - centre)) / (2.0 * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a backward difference.
///
/// Pass samples at `p`, `p - h` and `p - 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family backward_derivative
/// @variant type=vec2f
@must_use
public fn backward_derivative_vec2f(centre: vec2f, one: vec2f, two: vec2f, h: f32) -> vec2f {
    return (4.0 * (centre - one) - (centre - two)) / (2.0 * h);
}

/// Returns the first derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)` with positive spacing `h`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_first_derivative
/// @variant type=vec2f
@must_use
public fn central_first_derivative_vec2f(
    minus_two: vec2f,
    minus: vec2f,
    plus: vec2f,
    plus_two: vec2f,
    h: f32,
) -> vec2f {
    return (8.0 * (plus - minus) - (plus_two - minus_two)) / (12.0 * h);
}

/// Returns the second derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)` with positive spacing `h`.
/// Each result must fit in `f32`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_second_derivative
/// @variant type=vec2f
@must_use
public fn central_second_derivative_vec2f(
    minus_two: vec2f,
    minus: vec2f,
    centre: vec2f,
    plus: vec2f,
    plus_two: vec2f,
    h: f32,
) -> vec2f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (16.0 * inner - outer) / (12.0 * h * h);
}

/// Returns the third derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)`. Keep `h` between 2^-40 and
/// 2^40 inclusive so its cube stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_third_derivative
/// @variant type=vec2f
@must_use
public fn central_third_derivative_vec2f(
    minus_two: vec2f,
    minus: vec2f,
    plus: vec2f,
    plus_two: vec2f,
    h: f32,
) -> vec2f {
    return ((plus_two - minus_two) - 2.0 * (plus - minus)) / (2.0 * h * h * h);
}

/// Returns the fourth derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)`. Keep `h` between 2^-30 and
/// 2^30 inclusive so its fourth power stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_fourth_derivative
/// @variant type=vec2f
@must_use
public fn central_fourth_derivative_vec2f(
    minus_two: vec2f,
    minus: vec2f,
    centre: vec2f,
    plus: vec2f,
    plus_two: vec2f,
    h: f32,
) -> vec2f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (outer - 4.0 * inner) / (h * h * h * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a forward difference.
///
/// Pass samples at `p`, `p + h` and `p + 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family forward_derivative
/// @variant type=vec3f
@must_use
public fn forward_derivative_vec3f(centre: vec3f, one: vec3f, two: vec3f, h: f32) -> vec3f {
    return (4.0 * (one - centre) - (two - centre)) / (2.0 * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a backward difference.
///
/// Pass samples at `p`, `p - h` and `p - 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family backward_derivative
/// @variant type=vec3f
@must_use
public fn backward_derivative_vec3f(centre: vec3f, one: vec3f, two: vec3f, h: f32) -> vec3f {
    return (4.0 * (centre - one) - (centre - two)) / (2.0 * h);
}

/// Returns the first derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)` with positive spacing `h`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_first_derivative
/// @variant type=vec3f
@must_use
public fn central_first_derivative_vec3f(
    minus_two: vec3f,
    minus: vec3f,
    plus: vec3f,
    plus_two: vec3f,
    h: f32,
) -> vec3f {
    return (8.0 * (plus - minus) - (plus_two - minus_two)) / (12.0 * h);
}

/// Returns the second derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)` with positive spacing `h`.
/// Each result must fit in `f32`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_second_derivative
/// @variant type=vec3f
@must_use
public fn central_second_derivative_vec3f(
    minus_two: vec3f,
    minus: vec3f,
    centre: vec3f,
    plus: vec3f,
    plus_two: vec3f,
    h: f32,
) -> vec3f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (16.0 * inner - outer) / (12.0 * h * h);
}

/// Returns the third derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)`. Keep `h` between 2^-40 and
/// 2^40 inclusive so its cube stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_third_derivative
/// @variant type=vec3f
@must_use
public fn central_third_derivative_vec3f(
    minus_two: vec3f,
    minus: vec3f,
    plus: vec3f,
    plus_two: vec3f,
    h: f32,
) -> vec3f {
    return ((plus_two - minus_two) - 2.0 * (plus - minus)) / (2.0 * h * h * h);
}

/// Returns the fourth derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)`. Keep `h` between 2^-30 and
/// 2^30 inclusive so its fourth power stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_fourth_derivative
/// @variant type=vec3f
@must_use
public fn central_fourth_derivative_vec3f(
    minus_two: vec3f,
    minus: vec3f,
    centre: vec3f,
    plus: vec3f,
    plus_two: vec3f,
    h: f32,
) -> vec3f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (outer - 4.0 * inner) / (h * h * h * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a forward difference.
///
/// Pass samples at `p`, `p + h` and `p + 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family forward_derivative
/// @variant type=vec4f
@must_use
public fn forward_derivative_vec4f(centre: vec4f, one: vec4f, two: vec4f, h: f32) -> vec4f {
    return (4.0 * (one - centre) - (two - centre)) / (2.0 * h);
}

/// Returns the first derivative at `p` along the positive axis
/// using a backward difference.
///
/// Pass samples at `p`, `p - h` and `p - 2h` in that order, with positive
/// spacing `h`. The truncation error is second order in `h` for smooth
/// fields. Quadratics are exact up to rounding.
///
/// @family backward_derivative
/// @variant type=vec4f
@must_use
public fn backward_derivative_vec4f(centre: vec4f, one: vec4f, two: vec4f, h: f32) -> vec4f {
    return (4.0 * (centre - one) - (centre - two)) / (2.0 * h);
}

/// Returns the first derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)` with positive spacing `h`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_first_derivative
/// @variant type=vec4f
@must_use
public fn central_first_derivative_vec4f(
    minus_two: vec4f,
    minus: vec4f,
    plus: vec4f,
    plus_two: vec4f,
    h: f32,
) -> vec4f {
    return (8.0 * (plus - minus) - (plus_two - minus_two)) / (12.0 * h);
}

/// Returns the second derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)` with positive spacing `h`.
/// Each result must fit in `f32`.
///
/// The truncation error is fourth order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_second_derivative
/// @variant type=vec4f
@must_use
public fn central_second_derivative_vec4f(
    minus_two: vec4f,
    minus: vec4f,
    centre: vec4f,
    plus: vec4f,
    plus_two: vec4f,
    h: f32,
) -> vec4f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (16.0 * inner - outer) / (12.0 * h * h);
}

/// Returns the third derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, h, 2h)`. Keep `h` between 2^-40 and
/// 2^40 inclusive so its cube stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Quartics are exact up to rounding.
///
/// @family central_third_derivative
/// @variant type=vec4f
@must_use
public fn central_third_derivative_vec4f(
    minus_two: vec4f,
    minus: vec4f,
    plus: vec4f,
    plus_two: vec4f,
    h: f32,
) -> vec4f {
    return ((plus_two - minus_two) - 2.0 * (plus - minus)) / (2.0 * h * h * h);
}

/// Returns the fourth derivative at `p` along one axis.
/// Pass samples at offsets `(-2h, -h, 0, h, 2h)`. Keep `h` between 2^-30 and
/// 2^30 inclusive so its fourth power stays normal. Each result must fit in `f32`.
///
/// The truncation error is second order in `h` for smooth fields.
/// Polynomials through degree five are exact up to rounding.
///
/// @family central_fourth_derivative
/// @variant type=vec4f
@must_use
public fn central_fourth_derivative_vec4f(
    minus_two: vec4f,
    minus: vec4f,
    centre: vec4f,
    plus: vec4f,
    plus_two: vec4f,
    h: f32,
) -> vec4f {
    let inner = (plus - centre) + (minus - centre);
    let outer = (plus_two - centre) + (minus_two - centre);
    return (outer - 4.0 * inner) / (h * h * h * h);
}
