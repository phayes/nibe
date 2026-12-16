// Generated from src/shaders/light/brdf.wesl.j2. Do not edit.
//! Compute diffuse reflection and specular highlights for a given pair of
//! light and view directions.
//!
//! A bidirectional reflectance distribution function (BRDF) describes how
//! light from one direction scatters towards another. An ideal matte surface
//! looks equally bright from every direction. A glossy surface also shows a
//! highlight where tiny mirror-like patches, called microfacets, reflect
//! light towards the viewer.
//!
//! - [`diffuse_lambert`] gives the matte, or diffuse, part of the BRDF.
//! - [`specular_ggx`] combines the shape of the highlight with visibility.
//!   Multiply by a Fresnel term such as
//!   [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) to account
//!   for the fraction of light each microfacet reflects.
//!
//! To build the highlight yourself, use [`distribution_ggx`] for its shape
//! and [`visibility_smith_ggx`] for the effect of microfacets hiding one
//! another. Visibility includes the specular denominator. If you handle
//! that denominator separately, as in some path tracing weights, use
//! [`masking_smith_ggx`] for one direction or [`masking_shadowing_smith_ggx`]
//! for both.
//!
//! ### Cosines
//!
//! The specular terms take cosines measured from the surface normal.
//! Use unit vectors pointing away from the surface. A cosine of 1 means
//! straight out along the normal and 0 means along the surface (grazing).
//!
//! - `n_dot_l` is `dot(normal, to_light)`.
//! - `n_dot_v` is `dot(normal, view)`.
//! - `n_dot_h` is `dot(normal, half_vector)`. The half vector,
//!   `normalize(view + to_light)`, points midway between the two directions.
//!   A microfacet facing this way reflects the light towards the viewer.
//!
//! If a dot product can fall outside [0, 1], clamp it with `saturate`.
//! [`visibility_smith_ggx`] and [`specular_ggx`] accept any pair of light
//! and view cosines in that range, including two zeros.
//!
//! ### Roughness
//!
//! `alpha` controls the width of the GGX highlight. Values near 0 give a
//! sharp, mirror-like reflection. A width of 1 describes a fully rough
//! surface. Many material systems store a perceptual roughness instead and
//! use its square as the width, $`\alpha = \mathrm{roughness}^2`$. Convert
//! such a roughness before calling these functions.
//!
//! Pass a positive `alpha` to every specular function. [`specular_ggx`]
//! requires at least 2^-20.
//!
//! ### Results
//!
//! The diffuse and specular BRDFs are measured per steradian. To shade a
//! point, add the two contributions and multiply by the light's radiance
//! and by `n_dot_l`. This last factor accounts for the smaller amount of
//! light a surface receives at a shallow angle.
//!
//! This example shades a non-metal under a single light. The light and
//! view directions must not be exact opposites. Their sum would be zero,
//! so you could not normalise it to get the half vector.
//!
//! The example sets a minimum perceptual roughness of 0.045 before
//! squaring it. On a perfectly smooth surface, a point light produces a
//! highlight too small and too bright to show. The example also keeps
//! `n_dot_v` at or above `1e-4` to limit the brightness of reflections
//! when you look along the surface.
//!
//! ```wesl
//! import nibe_gpu::light::brdf::{diffuse_lambert_vec3f, specular_ggx};
//! import nibe_gpu::light::fresnel::fresnel_schlick_f32;
//!
//! fn shade(normal: vec3f, view: vec3f, to_light: vec3f, albedo: vec3f, roughness: f32, radiance: vec3f) -> vec3f {
//!     let half_vector = normalize(view + to_light);
//!     let n_dot_l = saturate(dot(normal, to_light));
//!     let n_dot_v = clamp(dot(normal, view), 1e-4, 1.0);
//!     let n_dot_h = saturate(dot(normal, half_vector));
//!     let v_dot_h = saturate(dot(view, half_vector));
//!     let clamped_roughness = max(roughness, 0.045);
//!     let alpha = clamped_roughness * clamped_roughness;
//!
//!     let fresnel = fresnel_schlick_f32(v_dot_h, 0.04);
//!     let specular = fresnel * specular_ggx(n_dot_h, n_dot_l, n_dot_v, alpha);
//!     let diffuse = (1.0 - fresnel) * diffuse_lambert_vec3f(albedo);
//!     return (diffuse + specular) * radiance * n_dot_l;
//! }
//! ```

import nibe_gpu::math::consts::pi;

const inv_pi = 1.0 / pi;

/// Returns the Lambertian diffuse BRDF, $`\mathrm{albedo} / \pi`$.
///
/// `albedo` is the fraction of incoming light the surface reflects.
/// It must lie in [0, 1].
///
/// The BRDF is the same for every light and view direction. Dividing by
/// $`\pi`$ makes the total fraction reflected over the hemisphere equal to
/// `albedo`. Multiply the result by `n_dot_l` to account for the light's
/// angle.
///
/// @family diffuse_lambert
/// @variant type=f32
@must_use public fn diffuse_lambert_f32(albedo: f32) -> f32 {
    return albedo * inv_pi;
}

/// Returns the Lambertian diffuse BRDF, $`\mathrm{albedo} / \pi`$.
///
/// `albedo` is the fraction of incoming light the surface reflects.
/// It must lie in [0, 1].
///
/// For a colour, each channel of `albedo` gives the reflectance in that
/// channel. The result divides each channel by $`\pi`$ independently.
///
/// The BRDF is the same for every light and view direction. Dividing by
/// $`\pi`$ makes the total fraction reflected over the hemisphere equal to
/// `albedo`. Multiply the result by `n_dot_l` to account for the light's
/// angle.
///
/// @family diffuse_lambert
/// @variant type=vec3f
@must_use public fn diffuse_lambert_vec3f(albedo: vec3f) -> vec3f {
    return albedo * inv_pi;
}

/// Returns the GGX (Trowbridge–Reitz) density of microfacet normals
/// pointing along the half vector.
///
/// - `n_dot_h` is the cosine of the angle $`\theta`$ between the surface
///   normal and the half vector. It must lie in [0, 1].
/// - `alpha` is the width of the distribution. It must be positive.
///
/// ```math
/// D = \frac{\alpha^2}{\pi \left(\alpha^2 \cos^2\theta + \sin^2\theta\right)^2}
/// ```
///
/// At `n_dot_h` equal to 1 the density is $`1 / (\pi \alpha^2)`$. At 0
/// it is $`\alpha^2 / \pi`$. For `alpha` below 1 the peak is along the
/// normal. At 1 the density is $`1 / \pi`$ everywhere. Above 1 the peak
/// is at grazing angles.
///
/// Weighted by `n_dot_h`, the density integrates to 1 over the hemisphere.
/// As `alpha` decreases towards 0, the highlight gets narrower and brighter.
/// Below about 2^-10, rounding in a dot product near 1 can make it hard
/// to resolve the highlight.
@must_use public fn distribution_ggx(n_dot_h: f32, alpha: f32) -> f32 {
    // Near the peak, even a small error in the squared sine can change the
    // highlight. Factor it as $`(1-c)(1+c)`$ to preserve the difference from 1.
    let sin2 = (1.0 - n_dot_h) * (1.0 + n_dot_h);
    let width = alpha * alpha * n_dot_h * n_dot_h + sin2;

    // Divide first so that squaring a very small `width` cannot round the
    // denominator to zero.
    let ratio = alpha / width;
    return ratio * ratio * inv_pi;
}

// The Smith terms share the factor $`\sqrt{\cos^2\theta + \alpha^2 \sin^2\theta}`$.
// For widths up to 1 it lies between `cos_theta` and 1.
fn smith_ggx_root(cos_theta: f32, alpha: f32) -> f32 {
    let sin2 = (1.0 - cos_theta) * (1.0 + cos_theta);
    return sqrt(cos_theta * cos_theta + alpha * alpha * sin2);
}

// The Smith masking-shadowing fraction and visibility share a denominator.
// Their numerators are $`2 (n \cdot l)(n \cdot v)`$ and 0.5 respectively.
// The denominator vanishes only when both directions graze the surface.
fn smith_ggx_denominator(n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    return n_dot_l * smith_ggx_root(n_dot_v, alpha) + n_dot_v * smith_ggx_root(n_dot_l, alpha);
}

/// Returns the fraction of GGX microfacets visible from one direction
/// under Smith's masking model.
///
/// - `cos_theta` is the cosine of the angle $`\theta`$ from the surface
///   normal to the light or viewer. Pass `n_dot_l` or `n_dot_v` in [0, 1].
/// - `alpha` is the width of the GGX distribution. It must be positive.
///
/// ```math
/// G_1 = \frac{2 \cos\theta}{\cos\theta + \sqrt{\cos^2\theta + \alpha^2 \sin^2\theta}}
/// ```
///
/// Looking straight down (`cos_theta` equal to 1), all microfacets are
/// visible and the result is 1. At grazing incidence (`cos_theta` equal
/// to 0), the result is 0. In between, rougher surfaces hide more of
/// themselves.
///
/// For both directions together, use [`masking_shadowing_smith_ggx`].
/// For shading, [`visibility_smith_ggx`] also includes the specular
/// denominator.
@must_use public fn masking_smith_ggx(cos_theta: f32, alpha: f32) -> f32 {
    return 2.0 * cos_theta / (cos_theta + smith_ggx_root(cos_theta, alpha));
}

/// Returns the fraction of GGX microfacets that receive light and are
/// visible to the viewer under the height-correlated Smith model.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Each must lie in [0, 1]. Swapping
///   them gives the same result.
/// - `alpha` is the width of the GGX distribution. It must be positive.
///
/// A low microfacet is more likely to be hidden from both directions.
/// Accounting for this gives a fraction at least as large as multiplying
/// the two independent [`masking_smith_ggx`] results.
///
/// For positive cosines, each direction contributes
/// $`\Lambda(c) = \frac{1}{2}\left(\sqrt{1 + \alpha^2 (1 - c^2) / c^2} - 1\right)`$
/// to the denominator, where $`c`$ is its cosine.
///
/// ```math
/// G_2 = \frac{1}{1 + \Lambda(n \cdot l) + \Lambda(n \cdot v)}
/// ```
///
/// The result is 1 when both cosines are 1 and 0 when either is 0.
/// Use [`visibility_smith_ggx`] for the specular BRDF, which divides
/// $`G_2`$ by $`4 (n \cdot l)(n \cdot v)`$.
@must_use public fn masking_shadowing_smith_ggx(n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    let denominator = smith_ggx_denominator(n_dot_l, n_dot_v, alpha);

    // When both directions graze the surface, the quotient becomes 0/0.
    // Return its limiting value.
    if denominator <= 0.0 {
        return 0.0;
    }
    return 2.0 * n_dot_l * n_dot_v / denominator;
}

/// Returns the GGX visibility factor for specular shading, including
/// the specular denominator.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Pass any pair in [0, 1].
///   Swapping the two cosines leaves the result unchanged.
/// - `alpha` sets the width of the GGX distribution and must be positive.
///
/// For positive cosines, $`G_2`$ is the fraction returned by
/// [`masking_shadowing_smith_ggx`] and the visibility factor is
///
/// ```math
/// V = \frac{G_2}{4 (n \cdot l)(n \cdot v)}
/// ```
///
/// - With both cosines at 1, the visibility factor is $`1/4`$.
/// - With one cosine at 0 and the other at $`c > 0`$, the factor takes
///   its finite limiting value $`1/(2\alpha c)`$.
/// - With both cosines at 0, the function returns 0. This is a convention
///   rather than a limit: the factor grows without bound as both cosines
///   approach 0. The surface receives no energy from a light at this
///   angle, so the BRDF should contribute 0 after multiplication by
///   `n_dot_l`.
///
/// To keep the factor from growing too large at grazing angles, give
/// `n_dot_v` a small positive lower bound such as `1e-4`.
///
/// Multiply by [`distribution_ggx`] and a Fresnel term for the specular
/// BRDF. [`specular_ggx`] includes the distribution for you.
@must_use public fn visibility_smith_ggx(n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    let denominator = smith_ggx_denominator(n_dot_l, n_dot_v, alpha);

    // When both directions graze the surface, return 0 by convention
    // instead of dividing by zero.
    if denominator <= 0.0 {
        return 0.0;
    }
    return 0.5 / denominator;
}

/// Returns the GGX specular BRDF before Fresnel weighting, the product
/// of [`distribution_ggx`] and [`visibility_smith_ggx`].
///
/// - `n_dot_h` is the cosine of the angle between the surface normal and
///   the half vector. It must lie in [0, 1].
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Any pair in [0, 1] is valid.
/// - `alpha` sets the width of the GGX distribution. It must be at least
///   2^-20 to keep the product finite.
///
/// For positive light and view cosines, the distribution $`D`$ and the
/// masking-shadowing fraction $`G_2`$ give
///
/// ```math
/// \frac{D \, G_2}{4 (n \cdot l)(n \cdot v)}
/// ```
///
/// When exactly one of the light and view cosines is 0, the product uses
/// the finite limit of [`visibility_smith_ggx`]. When both are 0, the
/// result is 0 by convention.
///
/// For very large `alpha`, the product can be so small that it rounds
/// to 0 in `f32`.
///
/// To complete the specular BRDF, multiply by the Fresnel reflectance
/// at the angle between the view direction and the half vector. For
/// example, pass `saturate(dot(view, half_vector))` to
/// [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick).
/// When shading, also multiply by `n_dot_l` to account for the light's
/// angle.
@must_use public fn specular_ggx(n_dot_h: f32, n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    return distribution_ggx(n_dot_h, alpha) * visibility_smith_ggx(n_dot_l, n_dot_v, alpha);
}
