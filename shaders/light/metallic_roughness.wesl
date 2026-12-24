// Generated from src/shaders/light/metallic_roughness.wesl.j2. Do not edit.
//! Shade metals and nonmetals with one material: a base colour, a metallic
//! setting and a roughness.
//!
//! Describe the surface with [`MetallicRoughness`]. Then:
//!
//! - For a light you already know the direction of, such as a lamp or the sun,
//!   call [`metallic_roughness_brdf`].
//! - In a path tracer, call [`metallic_roughness_sample`] to choose the next
//!   ray and the weight for the light it finds.
//! - To combine those rays with rays aimed at lights, use the probability
//!   density from [`metallic_roughness_pdf`].
//!
//! A metal reflects light only from its surface, tinted by the base colour. A
//! nonmetal, such as plastic or wood, has a mostly colourless highlight over a
//! matte (diffuse) base. The highlight is
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) with
//! [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) reflectance.
//!
//! ### Material directions
//!
//! Every direction is a unit vector pointing away from the surface, in a local
//! frame whose `+z` axis is the surface normal. Build the frame with
//! [`orthonormal_basis`](nibe_gpu::transforms::frame::orthonormal_basis).
//! `direction * frame` converts to local coordinates and `frame * direction`
//! converts back.
//!
//! `view` points towards the viewer. Its `z` must be in [0, 1]. If
//! interpolation or normal mapping tilts the normal away from the viewer,
//! correct the normal or skip the surface.
//!
//! ### Shade one light
//!
//! Multiply the BRDF by the light's radiance and by `to_light.z`, the cosine of
//! the light's angle. A point light on a very smooth surface makes a highlight
//! too small and bright to show, so this example raises the roughness to at
//! least 0.045.
//!
//! ```wesl
//! import nibe_gpu::light::metallic_roughness::{MetallicRoughness, metallic_roughness_brdf};
//! import nibe_gpu::transforms::frame::orthonormal_basis;
//!
//! fn shade(material: MetallicRoughness, normal: vec3f, view: vec3f, to_light: vec3f, radiance: vec3f) -> vec3f {
//!     let frame = orthonormal_basis(normal);
//!     let local_light = to_light * frame;
//!     var visible = material;
//!     visible.roughness = max(material.roughness, 0.045);
//!     let brdf = metallic_roughness_brdf(visible, view * frame, local_light);
//!     return brdf * radiance * max(local_light.z, 0.0);
//! }
//! ```
//!
//! ### Trace a reflected ray
//!
//! Average `weight * radiance` over many rays, where `radiance` is the light
//! found along each one. The weight already includes the BRDF, the cosine and
//! the density.
//!
//! ```wesl
//! import nibe_gpu::light::metallic_roughness::{
//!     MetallicRoughness, MetallicRoughnessSample, metallic_roughness_sample,
//! };
//! import nibe_gpu::transforms::frame::orthonormal_basis;
//!
//! // `ray` travels towards the surface. `u` holds three uniform random numbers.
//! fn bounce(material: MetallicRoughness, ray: vec3f, normal: vec3f, u: vec3f) -> MetallicRoughnessSample {
//!     let frame = orthonormal_basis(normal);
//!     var next = metallic_roughness_sample(material, -ray * frame, u);
//!     next.to_light = frame * next.to_light;
//!     return next;
//! }
//! ```
//!
//! ### Missing light on rough surfaces
//!
//! Light that bounces more than once between the tiny facets of a rough surface
//! is left out, so rough metals look too dark. These are the fractions of light
//! a pure white material reflects under even light from all directions. A
//! material that lost nothing would reflect 1.
//!
//! | Roughness | Metal, seen head-on | Metal, average | Nonmetal, average |
//! | --- | --- | --- | --- |
//! | 0.3 | 0.991 | 0.977 | 0.987 |
//! | 0.5 | 0.916 | 0.882 | 0.968 |
//! | 0.8 | 0.555 | 0.604 | 0.944 |
//! | 1.0 | 0.307 | 0.409 | 0.933 |
//!
//! The averages cover all view directions, weighted by the cosine of the view
//! angle. The nonmetal has a `dielectric_f0` of 0.04. Seen at a shallow angle, a
//! rough nonmetal is darker than its average: at roughness 1 and a view cosine
//! of 0.1, it reflects 0.45.
//!
//! The model also leaves out clear coats, sheen, anisotropic highlights and
//! light passing through the surface.
//!
//! ### Matching other renderers
//!
//! The matte base fades to black as the view or the light nears the horizon.
//! This keeps the material from reflecting more light than it receives, but
//! many real matte surfaces darken less. A material made for a renderer with a
//! brighter base, including many glTF viewers, can look darker here near the
//! edges of curved objects.
//!
//! For a perfect mirror, reflect the view about the normal yourself and
//! multiply by
//! [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick). At roughness
//! 0 this material still blurs the reflection slightly.

import nibe_gpu::light::brdf::{diffuse_lambert_vec3f, visibility_smith_ggx};
import nibe_gpu::light::fresnel::{fresnel_schlick_f32, fresnel_schlick_vec3f};
import nibe_gpu::light::ggx_sampling::{ggx_reflection_pdf, ggx_sample_reflection};
import nibe_gpu::rand::sample::{cosine_hemisphere_direction, cosine_hemisphere_direction_pdf};

// Smoother surfaces use this roughness, 2^-5. Its GGX width, 2^-10, is the
// narrowest for which rounding in the directions leaves the density accurate to
// about 0.1%.
const min_roughness: f32 = 0.03125;

// The largest `f32` below one.
const below_one: f32 = 0.99999994;

// Keep `base_colour` last in the struct. With the `vec3f` first, a module-scope
// constant of this type can fail to compile on Metal. See "Padded struct
// constants in Naga's Metal output" in docs/known_issues.md.

/// An opaque surface that can be a metal, a nonmetal or a blend of the two.
public struct MetallicRoughness {
    /// How metallic the surface is, from 0 for a nonmetal to 1 for a metal.
    ///
    /// Values between them blend the light reflected by the two materials.
    metallic: f32,

    /// The perceptual roughness, from 0 for a near mirror to 1 for fully rough.
    ///
    /// The width of the GGX highlight, often called `alpha`, is the square of
    /// this value. Values below 2^-5 act as 2^-5, which blurs a mirror
    /// reflection by about 0.1°.
    roughness: f32,

    /// The reflectance of the nonmetal seen head-on, in [0, 1].
    ///
    /// Use `0.04` for most materials, or
    /// [`f0_from_ior`](nibe_gpu::light::fresnel::f0_from_ior) for a known index
    /// of refraction. Some tools store a reflectance slider $`r`$ from 0 to 1
    /// instead. Convert it with $`0.16 r^2`$, so that a slider at `0.5` gives
    /// `0.04`.
    ///
    /// It has no effect when `metallic` is 1.
    dielectric_f0: f32,

    /// The colour of the material in linear RGB, with each channel in [0, 1].
    ///
    /// For a metal, this is the reflectance seen head-on. For a nonmetal, it is
    /// the colour of the matte base.
    base_colour: vec3f,
}

/// A reflected direction chosen by [`metallic_roughness_sample`].
public struct MetallicRoughnessSample {
    /// The unit direction to trace, pointing away from the surface in the local
    /// frame.
    ///
    /// A `z` at or below 0 means the direction points into the surface.
    to_light: vec3f,

    /// The factor for the light arriving along `to_light`.
    ///
    /// It equals the BRDF times `to_light.z` divided by `pdf`, so don't divide
    /// by the density again. It is 0 when `to_light` points into the surface.
    weight: vec3f,

    /// The probability density per steradian of choosing `to_light`.
    pdf: f32,
}

// Returns the GGX highlight width.
fn ggx_width(material: MetallicRoughness) -> f32 {
    let roughness = max(material.roughness, min_roughness);
    return roughness * roughness;
}

// Returns the head-on reflectance of the blended surface. Schlick's
// approximation is linear in this value, so blending it blends the highlights.
fn specular_f0(material: MetallicRoughness) -> vec3f {
    return mix(vec3f(material.dielectric_f0), material.base_colour, material.metallic);
}

// Returns the albedo of the matte base for light that has entered the surface.
fn diffuse_colour(material: MetallicRoughness) -> vec3f {
    return material.base_colour * (1.0 - material.metallic);
}

// Returns the fraction of light that crosses the nonmetal's surface.
fn transmitted(material: MetallicRoughness, cos_theta: f32) -> f32 {
    return 1.0 - fresnel_schlick_f32(cos_theta, material.dielectric_f0);
}

// Returns the chance of sampling the highlight rather than the matte base. It
// depends on the view alone, so the density can recompute it for any light.
//
// The two parts are compared by the light each would reflect from a smooth
// surface, averaged over the colour channels.
fn specular_chance(material: MetallicRoughness, n_dot_v: f32) -> f32 {
    let fresnel = fresnel_schlick_vec3f(n_dot_v, specular_f0(material));
    let specular = dot(fresnel, vec3f(1.0));
    let diffuse = dot(diffuse_colour(material), vec3f(1.0)) * transmitted(material, n_dot_v);

    // Without a matte base, return exactly 1 rather than a rounded quotient.
    // This also covers a black surface, where both parts can be 0.
    if diffuse <= 0.0 {
        return 1.0;
    }
    return specular / (specular + diffuse);
}

/// Returns the BRDF: how strongly light from `to_light` reflects towards
/// `view`, per steradian, in each colour channel.
///
/// - `view` is the unit direction to the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - `to_light` is the unit direction to the light in the same frame. The
///   result is 0 when its `z` is 0 or less.
///
/// Multiply by the light's radiance and by `to_light.z` to get the reflected
/// light.
///
/// With the half vector $`h`$, metallic blend $`m`$, base colour $`c`$ and
/// Schlick reflectance $`F`$, the result is
///
/// ```math
/// F(v \cdot h) \, \frac{D \, G_2}{4 (n \cdot l)(n \cdot v)}
/// + (1 - m) \, \frac{c}{\pi} \,
/// \frac{(1 - F_d(n \cdot l))(1 - F_d(n \cdot v))}{\frac{20}{21} (1 - F_d(1))}
/// ```
///
/// The first term is the highlight. The second is the matte base, where
/// $`F_d`$ is the reflectance of the nonmetal alone. Its light crosses the
/// surface on the way in and on the way out.
///
/// - Swapping `view` and `to_light` gives the same result up to rounding, when
///   both have positive `z`.
/// - The total light reflected towards one view can exceed the light received
///   by at most 0.3%. Averaged over all views, it never does.
/// - The matte base is darker at shallow angles than
///   [`diffuse_lambert`](nibe_gpu::light::brdf::diffuse_lambert). Renderers that
///   scale that function by $`1 - F(v \cdot h)`$ look brighter there, but can
///   reflect more light than arrives.
///
/// The peak of a highlight reaches about `8.3e4` at roughness 0. The relative
/// error grows as the highlight narrows, to about 2^-10 there.
@must_use
public fn metallic_roughness_brdf(
    material: MetallicRoughness,
    view: vec3f,
    to_light: vec3f,
) -> vec3f {
    if to_light.z <= 0.0 {
        return vec3f(0.0);
    }
    let alpha = ggx_width(material);

    // The reflection density is D G1 / (4 n·v). Exchanging its view factor for
    // the full visibility gives the highlight before Fresnel weighting. The
    // density resolves narrow highlights that the cosine n·h alone cannot.
    let density = ggx_reflection_pdf(view, to_light, alpha);
    let visibility = visibility_smith_ggx(to_light.z, view.z, alpha);
    let highlight = density * visibility / visibility_smith_ggx(1.0, view.z, alpha);

    // Unit directions separated by twice the half angle have a sum of length
    // 2 v·h. This needs no division when they are nearly opposite.
    let v_dot_h = saturate(0.5 * length(view + to_light));
    let specular = fresnel_schlick_vec3f(v_dot_h, specular_f0(material)) * highlight;

    // Dividing by the cosine-weighted average of the light transmitted makes the
    // matte base reflect exactly its albedo times the light transmitted towards
    // the viewer. Cancel 1 - F0 so that a reflectance of 1 gives 0, not 0/0.
    let entering = 1.0 - fresnel_schlick_f32(to_light.z, 0.0);
    let coupling = 1.05 * entering * transmitted(material, view.z);
    return specular + coupling * diffuse_lambert_vec3f(diffuse_colour(material));
}

/// Returns the probability density per steradian for
/// [`metallic_roughness_sample`] to choose `to_light`.
///
/// - `view` is the unit direction to the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - `to_light` is a unit direction in the same frame. Any sampler can supply
///   it.
///
/// Use it to weight samples against those of another sampler, such as one that
/// aims at lights.
///
/// The density integrates to 1 over the full sphere. It can be positive below
/// the surface, because some samples of a rough highlight point there.
///
/// The relative error grows as the highlight narrows, to about 2^-10 at
/// roughness 0.
@must_use
public fn metallic_roughness_pdf(material: MetallicRoughness, view: vec3f, to_light: vec3f) -> f32 {
    let specular = ggx_reflection_pdf(view, to_light, ggx_width(material));
    let chance = specular_chance(material, view.z);

    // Leave the matte density out entirely when it is never sampled. Blending
    // it with a factor of 0 can still round away a much smaller highlight
    // density, because compilers may subtract the two before scaling.
    if chance >= 1.0 {
        return specular;
    }
    return mix(cosine_hemisphere_direction_pdf(to_light.z), specular, chance);
}

/// Returns a random direction to trace for light reflected towards `view`, with
/// its weight and density.
///
/// - `view` is the unit direction to the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - `u` holds three independent, uniformly distributed random numbers in
///   [0, 1]. `u.xy` sets the direction. `u.z` chooses between the highlight and
///   the matte base.
///
/// Averaging `weight * radiance` over many samples gives the reflected light
/// described by [`metallic_roughness_brdf`].
///
/// - Some samples on rough surfaces point into the surface and have weight 0.
///   Count them as black. Replacing them makes the average too bright.
/// - A weight can exceed 1. For a grey or white `base_colour` it stays below
///   about 2.2. For a strongly coloured one, a single channel can reach about
///   3.1.
@must_use
public fn metallic_roughness_sample(
    material: MetallicRoughness,
    view: vec3f,
    u: vec3f,
) -> MetallicRoughnessSample {
    // Draw from one part of the material, chosen in proportion to its brightness.
    // Keep `u.z` below 1, so a chance of 1 always selects the highlight. A
    // chance of 0 never does, even when `u.z` is 0.
    var to_light: vec3f;
    if min(u.z, below_one) < specular_chance(material, view.z) {
        to_light = ggx_sample_reflection(view, ggx_width(material), u.xy);
    } else {
        to_light = cosine_hemisphere_direction(u.xy);
    }

    // Weigh the sample against both parts, since either could have drawn it.
    let pdf = metallic_roughness_pdf(material, view, to_light);
    if to_light.z <= 0.0 {
        return MetallicRoughnessSample(to_light, vec3f(0.0), pdf);
    }
    let weight = metallic_roughness_brdf(material, view, to_light) * (to_light.z / pdf);
    return MetallicRoughnessSample(to_light, weight, pdf);
}
