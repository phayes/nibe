// Generated from src/shaders/light/sggx.wesl.j2. Do not edit.
//! Model how the orientation of small, two-sided flakes affects visibility
//! and scattering in a volume. Examples include leaves, fibres and cloth.
//!
//! [Symmetric GGX](https://research.nvidia.com/publication/2015-08_sggx-microflake-distribution)
//! (SGGX) describes the flakes with a symmetric 3 × 3 matrix `s`. Its
//! eigenvectors give the principal directions and its eigenvalues give
//! the squared projected areas along them. Opposite normals describe
//! the same flake. Supply all directions as unit vectors in the same
//! coordinate system as `s`.
//!
//! - Use [`sggx_surface`] for normals clustered around an axis and
//!   [`sggx_fiber`] for normals concentrated perpendicular to it.
//! - Multiply [`sggx_projected_area`] by the flake density to get the
//!   extinction coefficient along a ray. Keep the density separate
//!   when changing the flake orientation.
//! - For a ray that hits a flake, [`sggx_sample_visible_normal`] draws
//!   a normal weighted by the area the ray sees. Reflect the ray about
//!   that normal to sample [`sggx_phase_specular`].
//!
//! ```wesl
//! import nibe_gpu::light::sggx::{sggx_fiber, sggx_sample_visible_normal};
//!
//! // The ray travels towards the flake. The sampler takes the direction
//! // back towards the ray origin.
//! fn scatter(tangent: vec3f, ray: vec3f, u: vec2f) -> vec3f {
//!     let s = sggx_fiber(tangent, 0.25);
//!     let normal = sggx_sample_visible_normal(s, -ray, u);
//!     return reflect(ray, normal);
//! }
//! ```
//!
//! ### Interpolation and precision
//!
//! A convenient storage order is `(xx, yy, zz)` and `(xy, xz, yz)`. You
//! can interpolate the six matrix entries with the same convex weights.
//! This preserves positive definiteness in exact arithmetic and blends
//! **squared** projected areas. It approximates a mixture by a single
//! distribution. Decode nonlinear encodings such as the one in §4.4 of
//! the paper before interpolating.
//!
//! Scaling `s` by $`k^2`$ for positive `k` multiplies the projected area
//! and normal distribution by `k`. The visible normal PDF and specular
//! phase function stay the same.
//!
//! For densities and sampling, use positive definite matrices with
//! eigenvalues between 2^-60 and 2^60 and a ratio of largest to smallest
//! at most 2^16. Widths of 1/128 or more in either constructor leave room
//! for rounding. Check this condition again after quantization. Errors grow
//! with the eigenvalue ratio as rounding obscures the smaller projected
//! areas. [`sggx_projected_area`] also handles zero widths.

import nibe_gpu::linalg::matrix::outer_product_mat3x3f;
import nibe_gpu::math::consts::frac_1_pi;
import nibe_gpu::rand::sample::cosine_hemisphere_direction;
import nibe_gpu::transforms::frame::orthonormal_basis;

const identity = mat3x3f(
        vec3f(1.0, 0.0, 0.0),
        vec3f(0.0, 1.0, 0.0),
        vec3f(0.0, 0.0, 1.0),
    );

/// Returns a surface-like SGGX matrix with projected area 1 along the
/// unit vector `normal` and `width` in every direction perpendicular to it.
///
/// Pass `width` in [0, 1]. At 1 the distribution is isotropic. At 0 the
/// flakes are parallel and only [`sggx_projected_area`] applies. For
/// densities and sampling, see the matrix limits in [`sggx_distribution`].
@must_use public fn sggx_surface(normal: vec3f, width: f32) -> mat3x3f {
    let w2 = width * width;
    return w2 * identity + (1.0 - w2) * outer_product_mat3x3f(normal, normal);
}

/// Returns a fibre-like SGGX matrix with projected area `width` along the
/// unit vector `tangent` and 1 in every direction perpendicular to it.
///
/// Pass `width` in [0, 1]. At 1 the distribution is isotropic. At 0 the
/// flake normals lie in the plane perpendicular to `tangent` and only
/// [`sggx_projected_area`] applies. For densities and sampling, see the
/// matrix limits in [`sggx_distribution`].
@must_use public fn sggx_fiber(tangent: vec3f, width: f32) -> mat3x3f {
    let axis = outer_product_mat3x3f(tangent, tangent);
    return (identity - axis) + (width * width) * axis;
}

/// Returns the projected area $`\sqrt{w^T S w}`$ of the flakes seen from
/// the unit direction `w`. Reversing `w` gives the same area.
///
/// Pass a symmetric positive semidefinite matrix `s`. Near zero, rounding
/// in the quadratic form can produce an area on the order of the largest
/// projected area times the square root of machine epsilon. Negative
/// squared areas from rounding give zero.
@must_use public fn sggx_projected_area(s: mat3x3f, w: vec3f) -> f32 {
    return sqrt(max(0.0, dot(w, s * w)));
}

// Factor S = L L^T. Computing det(S) by cofactor expansion can lose both
// small eigenvalues of a narrow surface lobe to cancellation. The Cholesky
// pivots only need to resolve one small eigenvalue at a time.
fn sggx_cholesky(s: mat3x3f) -> mat3x3f {
    let xx = sqrt(s[0].x);
    let yz = s[0].yz / xx;
    let yy = sqrt(s[1].y - yz.x * yz.x);
    let zy = (s[1].z - yz.x * yz.y) / yy;
    let zz = sqrt(s[2].z - yz.y * yz.y - zy * zy);
    return mat3x3f(
            vec3f(xx, yz),
            vec3f(0.0, yy, zy),
            vec3f(0.0, 0.0, zz),
        );
}

/// Returns the SGGX density of flake normals along the unit vector `normal`.
/// Its cosine-weighted integral over a hemisphere gives the projected area
/// along the hemisphere axis. For a probability density per steradian, use
/// [`sggx_visible_normal_pdf`].
///
/// ```math
/// D(m) = \frac{1}{\pi\sqrt{\det S}\,(m^T S^{-1}m)^2}
/// ```
///
/// Requires a symmetric positive definite `s` with eigenvalues in
/// [2^-60, 2^60] and largest-to-smallest eigenvalue ratio at most 2^16.
/// The relative error grows with this ratio, especially at narrow peaks.
@must_use public fn sggx_distribution(s: mat3x3f, normal: vec3f) -> f32 {
    // Solve L v = normal. Then v·v = normal^T S^-1 normal.
    let l = sggx_cholesky(s);
    let x = normal.x / l[0].x;
    let y = (normal.y - l[0].y * x) / l[1].y;
    let z = (normal.z - l[0].z * x - l[1].z * y) / l[2].z;
    let v = vec3f(x, y, z);
    let q = dot(v, v);
    let det_l = l[0].x * l[1].y * l[2].z;
    return frac_1_pi / (det_l * q * q);
}

/// Returns the probability density per steradian of [`sggx_sample_visible_normal`].
///
/// Pass unit vectors `view` pointing towards the observer and `normal`
/// pointing out of the flake. Use the matrix limits of [`sggx_distribution`].
/// The density is proportional to the flake's projected area and is zero
/// for normals perpendicular to or facing away from `view`. At grazing
/// angles, rounding in the dot product can change which side is visible.
@must_use public fn sggx_visible_normal_pdf(s: mat3x3f, view: vec3f, normal: vec3f) -> f32 {
    let cosine = max(0.0, dot(view, normal));
    let density = sggx_distribution(s, normal) / sggx_projected_area(s, view);
    return cosine * density;
}

/// Returns a unit flake normal visible from the unit direction `view`,
/// which points back towards the ray origin.
///
/// Use the matrix limits of [`sggx_distribution`]. Two independent uniform
/// components of `u` in [0, 1) give [`sggx_visible_normal_pdf`]. At `u.x = 0`
/// the normal points along `s * view`. At `u.x = 1` the normal lies on
/// the horizon and rounding can move it to either side. Skip samples with
/// zero density when dividing by the PDF.
@must_use public fn sggx_sample_visible_normal(s: mat3x3f, view: vec3f, u: vec2f) -> vec3f {
    // Sample the cosine hemisphere about L^T view, whose length is the
    // projected area. For m = normalize(L v), dm/dv = det(L) / |L v|³
    // in solid angle. The cosine contributes a fourth factor of |L v|
    // since dot(L^T view, v) = dot(view, m) * |L v|. This gives Eq. 21.
    let l = sggx_cholesky(s);
    let basis = orthonormal_basis(normalize(view * l));
    let v = basis * cosine_hemisphere_direction(u);
    return normalize(l * v);
}

/// Returns the probability density per steradian of scattering towards
/// `outgoing` after mirror reflection by an SGGX flake.
///
/// Both unit vectors point away from the scattering point. `incident`
/// points towards the light source. Use the matrix limits of
/// [`sggx_distribution`]. This phase function assumes perfect reflection.
/// Apply the scattering albedo separately.
///
/// At exactly opposite directions the half vector is undefined and the
/// function returns zero. Close to this case, small changes in the input
/// directions can turn the half vector by a large angle.
@must_use public fn sggx_phase_specular(s: mat3x3f, incident: vec3f, outgoing: vec3f) -> f32 {
    let sum = incident + outgoing;
    // Nearly opposite directions can leave a nonzero sum whose squared
    // length underflows. Scale the largest component to unit magnitude.
    let a = abs(sum);
    let scale = max(a.x, max(a.y, a.z));
    if scale == 0.0 {
        return 0.0;
    }
    let half_vector = normalize(sum / scale);
    // Reflection's solid angle Jacobian cancels the projected cosine of
    // the visible normal, leaving Eq. 24 of Heitz et al.
    return 0.25 * sggx_distribution(s, half_vector) / sggx_projected_area(s, incident);
}
