// Generated from src/shaders/light/ggx_sampling.wesl.j2. Do not edit.
//! Choose reflected ray directions for a glossy surface, favouring those
//! that contribute most to its highlight.
//!
//! These functions sample the GGX highlight evaluated by
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). Use them in a path
//! tracer, or anywhere else you average light over random directions.
//!
//! - [`ggx_sample_reflection`] picks a direction to trace. Multiply the light
//!   it finds by [`ggx_reflection_weight`] and a Fresnel term.
//! - [`ggx_reflection_pdf`] gives the probability density of that direction.
//!   Use it to combine this sampler with another, such as one that aims at
//!   lights.
//! - [`ggx_sample_visible_normal`] and [`ggx_visible_normal_pdf`] work with
//!   the microfacet normal instead. Microfacets are the tiny mirrors that
//!   make up the surface.
//!
//! Only microfacets visible from the view direction are sampled. This wastes
//! fewer samples at shallow angles than sampling every microfacet. The method
//! is Dupuy and Benyoub's
//! [spherical cap sampling](https://arxiv.org/abs/2306.05044) (2023).
//!
//! ### Directions
//!
//! All vectors are unit length and point away from the surface, in a local
//! frame with the surface normal along `+z`. Build the frame with
//! [`orthonormal_basis`](nibe_gpu::transforms::frame::orthonormal_basis).
//! Multiply by the transposed frame to enter it and by the frame to leave.
//!
//! `view` points towards the viewer, or back along the incoming ray. Its `z`
//! component is `n_dot_v` and must lie in [0, 1]. An interpolated or
//! normal-mapped surface normal can tilt away from the viewer. Correct the
//! normal or skip the surface in that case.
//!
//! ### Roughness
//!
//! `alpha` is the width of the highlight, the same value that
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) takes. Every function
//! here requires it to lie in [2^-20, 4]. Most materials stay at or below 1.
//!
//! Below about 0.001 a surface looks like a perfect mirror, and rounding
//! makes [`ggx_reflection_pdf`] less accurate. Consider reflecting the ray
//! directly there instead of sampling.
//!
//! ### Estimating reflected light
//!
//! Average `fresnel * weight * radiance` over many samples, where `radiance`
//! is the light arriving along the sampled direction. The weight already
//! contains the BRDF, the light's cosine and the density, so do not divide
//! by the density again.
//!
//! Some samples point below the surface. Their weight is 0. Count them in
//! the average as black instead of drawing again, which would make the
//! result too bright.
//!
//! ```wesl
//! import nibe_gpu::light::fresnel::fresnel_schlick_vec3f;
//! import nibe_gpu::light::ggx_sampling::{ggx_reflection_weight, ggx_sample_reflection};
//! import nibe_gpu::transforms::frame::orthonormal_basis;
//!
//! struct Bounce {
//!     direction: vec3f,
//!     // Multiply the light found along `direction` by this.
//!     throughput: vec3f,
//! }
//!
//! // `ray` travels towards the surface. `u` holds two uniform random numbers.
//! fn glossy_bounce(ray: vec3f, normal: vec3f, f0: vec3f, alpha: f32, u: vec2f) -> Bounce {
//!     let frame = orthonormal_basis(normal);
//!     let view = -ray * frame;
//!     let to_light = ggx_sample_reflection(view, alpha, u);
//!
//!     // No light arrives from below the surface.
//!     if to_light.z <= 0.0 {
//!         return Bounce(frame * to_light, vec3f(0.0));
//!     }
//!
//!     let weight = ggx_reflection_weight(to_light.z, view.z, alpha);
//!     let half_vector = normalize(view + to_light);
//!     let fresnel = fresnel_schlick_vec3f(saturate(dot(view, half_vector)), f0);
//!     return Bounce(frame * to_light, fresnel * weight);
//! }
//! ```

import nibe_gpu::light::brdf::visibility_smith_ggx;
import nibe_gpu::math::consts::{below_pi_f32, frac_1_pi};

// The largest `f32` below one.
const below_one: f32 = 0.99999994;

// Returns the GGX density of normals along `m`, which need not be unit length
// but must have a squared length that neither underflows nor overflows.
//
// This matches `light::brdf::distribution_ggx`. Taking the squared sine from
// `m.xy` resolves narrow lobes that a cosine rounded near 1 cannot.
fn distribution_along(m: vec3f, alpha: f32) -> f32 {
    let width = alpha * alpha * m.z * m.z + dot(m.xy, m.xy);
    let ratio = alpha * dot(m, m) / width;
    return ratio * ratio * frac_1_pi;
}

// Returns G1 / (4 n·v), the view-dependent part of both densities. With one
// cosine at 1, Smith visibility reduces to this and stays finite at n·v = 0.
fn view_factor(n_dot_v: f32, alpha: f32) -> f32 {
    return visibility_smith_ggx(1.0, n_dot_v, alpha);
}

/// Returns a random microfacet normal visible from `view`, chosen by `u`.
///
/// - `view` is the unit direction towards the viewer in the local frame,
///   with `view.z` in [0, 1].
/// - `alpha` is the width of the GGX distribution. It must lie in [2^-20, 4].
/// - `u` holds two independent uniform random numbers in [0, 1].
///
/// The result has unit length and a positive `z`. Its density per steradian
/// is [`ggx_visible_normal_pdf`]. Rounding can occasionally make a normal at
/// the edge of visibility face away from `view`, where the density is 0.
/// Skip such a sample when dividing by the density.
///
/// - At `u.x = 0` the normal is the one halfway between `+z` and `view`
///   on a surface of width 1. Smaller widths move it towards `+z`.
/// - At `u.x = 1` the function uses the largest `f32` below 1. For most widths
///   the normal is then usually close to the horizon. For very small widths it can
///   stay close to `+z`. With `alpha` equal to 2^-20 and `view` equal to `+z`,
///   it is about 0.22° from `+z`.
/// - `u.y` sets the angle around `z` before the view direction shifts the
///   normal. It runs from about -π to π, measured from `+x` toward `+y`.
///
/// One small region of `u` is very sensitive at grazing views: `u.x` near 1
/// with `u.y` setting the azimuth opposite to `view`. There, rounding or a tiny
/// change in `u` can turn the normal by a large angle, except on narrow lobes.
/// The result is still a unit vector with a positive `z`.
///
/// To sample every microfacet regardless of the viewer, pass `+z` as `view`.
/// The density is then
/// [`distribution_ggx`](nibe_gpu::light::brdf::distribution_ggx) times the
/// normal's `z`.
@must_use public fn ggx_sample_visible_normal(view: vec3f, alpha: f32, u: vec2f) -> vec3f {
    // Stretch the surface so that its microfacets form a unit hemisphere.
    // Seen from the stretched view, the hemisphere's mirror reflections cover
    // the spherical cap above z = -stretched.z with uniform density.
    let stretched = normalize(vec3f(alpha * view.xy, view.z));

    // Draw a point on the cap. `height` is its distance above the cap's rim,
    // which is also the z component of the unnormalized half vector. Keeping
    // it positive avoids a zero half vector at the rim.
    let ux = min(u.x, below_one);
    let cap_height = 1.0 + stretched.z;
    let height = (1.0 - ux) * cap_height;

    // The ring radius is sqrt((1 - z) * (1 + z)). Forming each factor
    // from the height avoids cancellation at both poles.
    let ring = sqrt(ux * cap_height * (max(1.0 - stretched.z, 0.0) + height));
    let angle = below_pi_f32 * (2.0 * u.y - 1.0);
    let ring_point = ring * vec2f(cos(angle), sin(angle));

    // The half vector of the view and the cap point is the hemisphere's
    // normal. Undo the stretch.
    return normalize(vec3f(alpha * (stretched.xy + ring_point), height));
}

/// Returns the probability density per steradian of
/// [`ggx_sample_visible_normal`].
///
/// - `view` is the unit direction towards the viewer in the local frame,
///   with `view.z` in [0, 1].
/// - `normal` is the unit microfacet normal in the same frame.
/// - `alpha` is the width of the GGX distribution. It must lie in [2^-20, 4].
///
/// For $`D`$ from [`distribution_ggx`](nibe_gpu::light::brdf::distribution_ggx)
/// and $`G_1`$ from [`masking_smith_ggx`](nibe_gpu::light::brdf::masking_smith_ggx),
/// the density of a normal $`m`$ seen from $`v`$ is
///
/// ```math
/// \frac{G_1(v) \, \max(v \cdot m,\ 0) \, D(m)}{n \cdot v}
/// ```
///
/// It stays finite at grazing views (`view.z` equal to 0). It is 0 for normals
/// that face away from `view` or have a `z` of 0 or less.
@must_use public fn ggx_visible_normal_pdf(view: vec3f, normal: vec3f, alpha: f32) -> f32 {
    if normal.z <= 0.0 {
        return 0.0;
    }
    let v_dot_m = max(dot(view, normal), 0.0);
    return 4.0 * v_dot_m * distribution_along(normal, alpha) * view_factor(view.z, alpha);
}

/// Returns a random direction for light that reflects towards `view`,
/// chosen by `u`.
///
/// Mirrors `view` about a normal from [`ggx_sample_visible_normal`].
///
/// - `view` is the unit direction towards the viewer in the local frame,
///   with `view.z` in [0, 1].
/// - `alpha` is the width of the GGX distribution. It must lie in [2^-20, 4].
/// - `u` holds two independent uniform random numbers in [0, 1].
///
/// The result is a unit vector pointing away from the surface. Its density
/// per steradian is [`ggx_reflection_pdf`].
///
/// The direction can fall below the surface, with a `z` of 0 or less. This
/// happens more often on rough surfaces. [`ggx_reflection_weight`] is 0
/// there, so you can skip tracing the ray, but still count the sample.
@must_use public fn ggx_sample_reflection(view: vec3f, alpha: f32, u: vec2f) -> vec3f {
    return reflect(-view, ggx_sample_visible_normal(view, alpha, u));
}

/// Returns the probability density per steradian of
/// [`ggx_sample_reflection`].
///
/// - `view` is the unit direction towards the viewer in the local frame,
///   with `view.z` in [0, 1].
/// - `to_light` is the unit direction towards the light in the same frame.
///   It can come from any sampler.
/// - `alpha` is the width of the GGX distribution. It must lie in [2^-20, 4].
///
/// With the half vector $`h`$ midway between the two directions, the density is
///
/// ```math
/// \frac{G_1(v) \, D(h)}{4 (n \cdot v)}
/// ```
///
/// It stays finite at grazing views (`view.z` equal to 0). It is 0 when the
/// half vector has a `z` of 0 or less, which includes exactly opposite
/// directions.
///
/// The density includes directions below the surface, which the sampler can
/// return. It integrates to 1 over the whole sphere, and to less than 1 over
/// the directions above the surface.
///
/// The relative error is typically about 10 ULP or less. For narrow highlights, with
/// `alpha` below about 0.1, rounding in the two directions raises it to about
/// `2^-20 / alpha`. It grows further when the directions are nearly opposite,
/// as they are for a mirror reflection at a grazing view.
/// [`ggx_reflection_weight`] does not have this error.
@must_use public fn ggx_reflection_pdf(view: vec3f, to_light: vec3f, alpha: f32) -> f32 {
    let sum = view + to_light;
    if sum.z <= 0.0 {
        return 0.0;
    }

    // The density of the half vector depends only on its direction. Scale the
    // largest component to 1 so that the squares of a short sum, from nearly
    // opposite directions, cannot underflow.
    let size = abs(sum);
    let half_vector = sum / max(size.x, max(size.y, size.z));

    // Reflection spreads each solid angle of normals by 4 (v·h), which
    // cancels the projected area in the density of visible normals.
    return distribution_along(half_vector, alpha) * view_factor(view.z, alpha);
}

/// Returns the factor that multiplies the light found along a direction from
/// [`ggx_sample_reflection`], before Fresnel weighting.
///
/// - `n_dot_l` is the `z` component of the sampled direction, in [-1, 1].
/// - `n_dot_v` is `view.z`, in [0, 1].
/// - `alpha` is the width used to draw the sample, in [2^-20, 4].
///
/// This is the specular BRDF times `n_dot_l`, divided by
/// [`ggx_reflection_pdf`]. The distribution of normals cancels, leaving
///
/// ```math
/// \frac{G_2(l, v)}{G_1(v)}
/// ```
///
/// where $`G_2`$ is [`masking_shadowing_smith_ggx`](nibe_gpu::light::brdf::masking_shadowing_smith_ggx)
/// and $`G_1`$ is [`masking_smith_ggx`](nibe_gpu::light::brdf::masking_smith_ggx)
/// for the viewer. The result lies in [0, 1] up to rounding, so a sample never
/// brightens the light it carries.
///
/// - When `n_dot_l` is 0 or less, the light is below the surface and the
///   result is 0.
/// - When `n_dot_v` is 0 and `n_dot_l` is positive, the result is its limit, 1.
///
/// To include Fresnel, multiply by the reflectance at the angle between the
/// view direction and the half vector. For example, pass
/// `saturate(dot(view, half_vector))` to
/// [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick).
///
/// Use this only for directions drawn by [`ggx_sample_reflection`]. For a
/// direction from another sampler, multiply
/// [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) by `n_dot_l` and
/// divide by that sampler's density.
@must_use public fn ggx_reflection_weight(n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    // G2 / (4 (n·l)(n·v)) over G1 / (4 n·v), times n·l. Both visibilities
    // are finite at grazing views, where G2 / G1 would be 0/0.
    let cos_l = max(n_dot_l, 0.0);
    return cos_l * visibility_smith_ggx(cos_l, n_dot_v, alpha) / view_factor(n_dot_v, alpha);
}
