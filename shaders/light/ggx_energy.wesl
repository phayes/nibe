// Generated from src/shaders/light/ggx_energy.wesl.j2. Do not edit.
//! Restore the light that rough GGX highlights lose, so rough metals keep their
//! brightness and nonmetals reflect no more light than they receive.
//!
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) treats a rough surface
//! as tiny mirrors, called microfacets, and follows light for one bounce. Light
//! that would bounce again between facets is lost. The loss grows with
//! roughness: a white metal of width 1 seen head-on reflects only 31% of the
//! light that reaches it.
//!
//! - To add the missing light, use [`ggx_multiscatter_brdf`]. It gives a second
//!   highlight to add to the first.
//! - To brighten the highlight you already have, use
//!   [`ggx_multiscatter_scale`]. It is cheaper and suits sampled rays and
//!   environment maps, but the result depends on which direction is the view.
//! - To light the matte base of a nonmetal with only the light its highlight
//!   leaves over, use [`ggx_base_weight`].
//! - To find how much light the uncorrected highlight reflects, use
//!   [`ggx_albedo`], [`ggx_albedo_average`] and [`ggx_albedo_schlick`].
//!
//! No lookup texture is needed. The functions evaluate short formulas fitted to
//! numerical integrals of the highlight. The fit is for
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) alone, which uses GGX
//! with height-correlated Smith visibility. With another highlight formula, the
//! result can be much too bright or too dark.
//!
//! ### Terms
//!
//! - A BRDF says how strongly light from one direction reflects towards another,
//!   per steradian.
//! - The Fresnel term is the fraction of light that a single facet reflects. It
//!   rises towards 1 at shallow angles.
//! - An albedo is the fraction of all the light received that leaves again.
//!
//! ### Inputs
//!
//! - `n_dot_v` and `n_dot_l` are the cosines of the angles from the surface
//!   normal to the viewer and to the light. Each must be in [0, 1]. If a dot
//!   product can fall outside, clamp it with `saturate`: the functions take its
//!   square root, so a negative cosine gives an invalid result.
//! - `alpha` is the width of the GGX highlight, as for
//!   [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). It must be in
//!   [0, 1]. Widths below 2^-20, including 0, act as 2^-20 when the lost light
//!   is computed. Many materials store a perceptual roughness instead. Square it
//!   to get the width.
//! - `f0` is the reflectance seen head-on, in [0, 1], as for
//!   [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick). For a
//!   metal, pass its colour. For most nonmetals, pass 0.04.
//!
//! ### Shade a metal
//!
//! ```wesl
//! import nibe_gpu::light::brdf::specular_ggx;
//! import nibe_gpu::light::fresnel::fresnel_schlick_vec3f;
//! import nibe_gpu::light::ggx_energy::ggx_multiscatter_brdf_vec3f;
//!
//! // Returns the BRDF. Multiply it by the light's radiance and by `n_dot_l`.
//! fn metal(n_dot_h: f32, n_dot_l: f32, n_dot_v: f32, v_dot_h: f32, alpha: f32, colour: vec3f) -> vec3f {
//!     let first = fresnel_schlick_vec3f(v_dot_h, colour) * specular_ggx(n_dot_h, n_dot_l, n_dot_v, alpha);
//!     return first + ggx_multiscatter_brdf_vec3f(n_dot_l, n_dot_v, alpha, colour);
//! }
//! ```
//!
//! ### Shade a nonmetal
//!
//! ```wesl
//! import nibe_gpu::light::brdf::{diffuse_lambert_vec3f, specular_ggx};
//! import nibe_gpu::light::fresnel::fresnel_schlick_f32;
//! import nibe_gpu::light::ggx_energy::{ggx_base_weight_f32, ggx_multiscatter_brdf_f32};
//!
//! // Returns the BRDF. Multiply it by the light's radiance and by `n_dot_l`.
//! fn plastic(n_dot_h: f32, n_dot_l: f32, n_dot_v: f32, v_dot_h: f32, alpha: f32, colour: vec3f) -> vec3f {
//!     let first = fresnel_schlick_f32(v_dot_h, 0.04) * specular_ggx(n_dot_h, n_dot_l, n_dot_v, alpha);
//!     let highlight = first + ggx_multiscatter_brdf_f32(n_dot_l, n_dot_v, alpha, 0.04);
//!     let base = ggx_base_weight_f32(n_dot_l, n_dot_v, alpha, 0.04) * diffuse_lambert_vec3f(colour);
//!     return highlight + base;
//! }
//! ```
//!
//! ### Accuracy
//!
//! Under even light from every direction, a surface that loses nothing reflects
//! exactly 1. These surfaces come close from every view:
//!
//! | Surface | Light reflected |
//! | --- | --- |
//! | White metal with [`ggx_multiscatter_brdf`] | 0.995 to 1.005 |
//! | White metal with [`ggx_multiscatter_scale`] | 0.993 to 1.008 |
//! | Nonmetal, white base with [`ggx_base_weight`] | 0.993 to 1.007 |
//!
//! These figures hold for widths from 2^-20 to 1.
//!
//! For coloured metals, the added light is an estimate. It uses the average
//! Fresnel term over all angles, for every bounce in [`ggx_multiscatter_brdf`]
//! and for every bounce after the first in [`ggx_multiscatter_scale`].
//!
//! Compared with simulations that follow every bounce, the total light reflected
//! is:
//!
//! - Within 0.02 for `alpha` of 0.25 and more. Without the added light, the
//!   total at `alpha` equal to 1 is up to 0.39 too low for an `f0` of 0.8, and
//!   0.69 too low for a white metal.
//! - Up to 0.07 too low for narrower highlights at shallow views. A white metal
//!   stays within the range in the table.

import nibe_gpu::light::fresnel::fresnel_schlick_f32;
import nibe_gpu::math::consts::frac_1_pi;

// The formulas come from misc/tools/references/light/ggx_energy.py. It
// integrates the highlight numerically, fits the coefficients and measures the
// errors given in the documentation.
//
// The fits use the square roots of the cosine and the width, because the
// integrals change like fractional powers near grazing angles and at small
// widths. Their leading terms scale together: for narrow highlights the loss
// depends only on `n_dot_v / alpha`.

// Narrower highlights lose the same light as this one, except at cosines too
// small to matter. It keeps powers of the width from rounding to 0.
const min_alpha: f32 = 9.5367432e-7;

// Schlick's $`(1 - \cos\theta)^5`$ averages 1/21 over the hemisphere, weighted
// by the cosine. The rest of `1 - f0` is what an average bounce absorbs.
const absorbed_average: f32 = 20.0 / 21.0;

// Light that has already bounced once leaves more easily than light arriving
// from outside, so it is lost less often by this factor. Simulations of coloured
// metals that follow every bounce agree best with a factor near 2/3.
const later_loss_factor: f32 = 2.0 / 3.0;

// Returns the fraction of light from one direction that the first bounce loses,
// which is 1 minus the albedo. It lies in [0, 0.7].
fn single_scatter_loss(cos_theta: f32, alpha: f32) -> f32 {
    let a = max(alpha, min_alpha);
    let a2 = a * a;
    let s = sqrt(cos_theta);
    let r = sqrt(a);

    // The loss vanishes at grazing angles, where the facets that a ray can
    // reach always reflect it away from the surface.
    let numerator = 1.0 + 8.7861 * a2 - s * (0.43135 + 3.9064 * a2);
    let cube_terms = cos_theta * cos_theta * cos_theta * (1.7391 - 1.2493 * s)
        + a2 * a * (3.4752 - 2.1467 * r);
    let mixed_terms = s * a * r
        * (a * (3.7219 + 3.0723 * a2) + cos_theta * (0.19909 - 0.97622 * cos_theta * a));
    return a2 * cos_theta * numerator / (cube_terms + mixed_terms);
}

// Returns the average of `single_scatter_loss` over the hemisphere, weighted by
// the cosine. It lies in (0, 0.6].
//
// The loss falls off as the squared width over the squared cosine, whose average
// grows with the logarithm of the width.
fn single_scatter_loss_average(alpha: f32) -> f32 {
    let a = max(alpha, min_alpha);
    return a * a * (0.38002 * sqrt(a) + 0.26159 * a - 0.050429 - 1.2142 * log(a));
}

// Returns the average of $`(1 - v \cdot h)^5`$ over the highlight, in [0, 1].
//
// This is the weight at one effective cosine. Its square is close to a sum of
// the squared view cosine and a power of the width.
fn schlick_weight_in_highlight(n_dot_v: f32, alpha: f32) -> f32 {
    let s = sqrt(n_dot_v);
    let r = sqrt(alpha);

    let from_view = 1.0088 * n_dot_v * n_dot_v;
    let from_width = 1.2976 * alpha * r;
    let mixed = s * r
        * (r * (-0.6861 + r * (2.2589 - 1.1189 * r)) + n_dot_v * (0.36824 - 0.46447 * n_dot_v));
    let scale = 1.0 + alpha * (3.951 + 1.2715 * alpha - 2.9024 * n_dot_v);
    let cosine = sqrt(saturate((from_view + from_width + mixed) / scale));

    // Schlick's reflectance with an `f0` of 0 is the weight alone.
    return fresnel_schlick_f32(cosine, 0.0);
}

/// Returns the fraction of light that the GGX highlight reflects when the
/// surface is seen from one direction under even light, before the Fresnel
/// term.
///
/// - `n_dot_v` is the cosine of the angle from the surface normal to the
///   viewer. It must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
///
/// This is the integral of [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx)
/// times `n_dot_l` over all light directions, also called the directional
/// albedo. The missing part, 1 minus the result, is light that would bounce more
/// than once.
///
/// - For `alpha` of 2^-20 and more, the result is within 0.004 of the exact
///   integral.
/// - It is 1 at grazing views, where `n_dot_v` is 0.
/// - It is lowest at `alpha` equal to 1 seen head-on, where the exact integral is
///   0.307 and the result is 0.305.
/// - Narrower highlights, including a perfect mirror with `alpha` equal to 0, act
///   as 2^-20. An exact mirror always gives 1, but the result dips to about 0.89
///   where `n_dot_v` is near 2^-20.
///
/// To include the Fresnel term, use [`ggx_albedo_schlick`].
@must_use public fn ggx_albedo(n_dot_v: f32, alpha: f32) -> f32 {
    return 1.0 - single_scatter_loss(n_dot_v, alpha);
}

/// Returns the fraction of light that the GGX highlight reflects over all view
/// directions, before the Fresnel term.
///
/// `alpha` is the width of the highlight. It must be in [0, 1].
///
/// This averages [`ggx_albedo`] over the hemisphere, weighted by the cosine of
/// the view angle:
///
/// ```math
/// E_{avg} = 2 \int_0^1 E(\mu) \, \mu \, d\mu
/// ```
///
/// The result is within 0.003 of the exact integral. It falls from 1 for a
/// mirror to 0.41 for `alpha` equal to 1.
@must_use public fn ggx_albedo_average(alpha: f32) -> f32 {
    return 1.0 - single_scatter_loss_average(alpha);
}

// Returns the reflectance of an average bounce between facets.
fn average_fresnel_f32(f0: f32) -> f32 {
    return 1.0 - absorbed_average * (1.0 - f0);
}

// Returns the share of the lost light that leaves again after more bounces,
// relative to the reflectance of the first bounce. It is 1 for a white surface.
//
// After each later bounce, `staying` of the light remains between the facets and
// the rest escapes. Summing over every later bounce gives a geometric series.
fn returned_share_f32(fresnel: f32, loss_average: f32) -> f32 {
    let staying = later_loss_factor * loss_average;
    return fresnel * (1.0 - staying) / (1.0 - fresnel * staying);
}

/// Returns the fraction of light that the GGX highlight reflects when the
/// surface is seen from one direction under even light, including Schlick's
/// Fresnel term.
///
/// - `n_dot_v` is the cosine of the angle from the surface normal to the
///   viewer. It must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// This is the integral of [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx)
/// times [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) and
/// `n_dot_l` over all light directions. The result never exceeds [`ggx_albedo`].
/// For `alpha` of 2^-20 and more, it is within 0.007 of the exact integral.
///
/// To light a glossy surface from an environment map that is already blurred to
/// match its roughness, multiply the blurred light by this. Multiply by
/// [`ggx_multiscatter_scale`] as well to include the light from later bounces.
///
/// @family ggx_albedo_schlick
/// @variant type=f32
@must_use public fn ggx_albedo_schlick_f32(n_dot_v: f32, alpha: f32, f0: f32) -> f32 {
    let fresnel = f0 + (1.0 - f0) * schlick_weight_in_highlight(n_dot_v, alpha);
    return fresnel * ggx_albedo(n_dot_v, alpha);
}

/// Returns a BRDF to add to the GGX highlight for the light that bounces more
/// than once between microfacets.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Each must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// Add the result to
/// [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) times
/// [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). It already includes
/// the Fresnel term. Multiply the sum by the light's radiance and by `n_dot_l`.
///
/// With the single-bounce albedo $`E`$ from [`ggx_albedo`] and its average
/// $`E_{avg}`$ from [`ggx_albedo_average`], the result is
///
/// ```math
/// \frac{F_{avg}^2 \, (1 - S)}{1 - F_{avg} \, S} \cdot
/// \frac{(1 - E(n \cdot l))(1 - E(n \cdot v))}{\pi (1 - E_{avg})}
/// ```
///
/// Here $`F_{avg} = F_0 + (1 - F_0) / 21`$ is the Fresnel term averaged over all
/// angles. $`S = \frac{2}{3} (1 - E_{avg})`$ is the fraction of light that stays
/// between the facets after each later bounce.
///
/// - Swapping `n_dot_l` and `n_dot_v` gives the same result up to rounding.
/// - With `f0` equal to 1, the two highlights together reflect all the light
///   they receive, to within 0.5%, for `alpha` of 2^-20 and more.
/// - The result is 0 when either cosine is 0.
/// - On rough surfaces the added light is broad. As `alpha` falls, it shrinks to
///   a thin ring at the horizon, where both cosines are about as small as
///   `alpha`. The ring holds little light but is very bright: at an `alpha` of
///   0.001 it reaches about 470 per steradian.
/// - For `alpha` of at least 0.25 and cosines of at least 0.05, the result is
///   within 5% of the formula. The relative error grows for narrower
///   highlights, to about 50% at an `alpha` of 0.01, where little light is
///   added.
///
/// In a path tracer, choose rays for this part with
/// [`cosine_hemisphere_direction`](nibe_gpu::rand::sample::cosine_hemisphere_direction).
/// To keep using only the highlight's own rays, scale them with
/// [`ggx_multiscatter_scale`] instead.
///
/// @family ggx_multiscatter_brdf
/// @variant type=f32
@must_use
public fn ggx_multiscatter_brdf_f32(n_dot_l: f32, n_dot_v: f32, alpha: f32, f0: f32) -> f32 {
    let loss_average = single_scatter_loss_average(alpha);

    // Spread the lost light so that it integrates to the loss at `n_dot_v` and
    // stays the same when the directions are swapped.
    //
    // The ratio stays below 5e10, so the clamp leaves it unchanged. It stops
    // the compiler from combining the divisions. For narrow highlights at
    // grazing angles, the combined divisor can round to zero.
    let loss_v = single_scatter_loss(n_dot_v, alpha);
    let loss_l = single_scatter_loss(n_dot_l, alpha);
    let lobe = frac_1_pi * loss_l * clamp(loss_v / loss_average, 0.0, 1e11);

    let fresnel = average_fresnel_f32(f0);
    return fresnel * returned_share_f32(fresnel, loss_average) * lobe;
}

/// Returns a factor of at least 1 that brightens the GGX highlight to include
/// the light that bounces more than once between microfacets.
///
/// - `n_dot_v` is the cosine of the angle from the surface normal to the
///   viewer. It must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// Multiply the whole highlight by the result, including its Fresnel term. You
/// can also multiply the weight of a ray from
/// [`ggx_sample_reflection`](nibe_gpu::light::ggx_sampling::ggx_sample_reflection)
/// or the result of [`ggx_albedo_schlick`].
///
/// - The result is at most 3.3. For an `f0` of 0.04 it stays below 1.13.
/// - With `f0` equal to 1, the scaled highlight reflects all the light it
///   receives, to within 0.8%, for `alpha` of 2^-20 and more.
/// - The fit changes the result by at most 0.03.
/// - For any `f0` in [0, 1], [`ggx_albedo_schlick`] times this factor is at most
///   1, up to rounding.
/// - Swapping the light and the viewer changes the result. Use
///   [`ggx_multiscatter_brdf`] if your renderer needs both orders to agree, as
///   bidirectional path tracing does.
///
/// The extra light has the shape of the highlight itself. In simulations with
/// `alpha` of 0.25 and more, light that has bounced several times is spread more
/// like [`ggx_multiscatter_brdf`] than like the highlight.
///
/// @family ggx_multiscatter_scale
/// @variant type=f32
@must_use public fn ggx_multiscatter_scale_f32(n_dot_v: f32, alpha: f32, f0: f32) -> f32 {
    let loss = single_scatter_loss(n_dot_v, alpha);
    let share = returned_share_f32(average_fresnel_f32(f0), single_scatter_loss_average(alpha));
    return 1.0 + share * (loss / (1.0 - loss));
}

/// Returns the factor for a matte base under a GGX highlight, so the base
/// receives only the light that the highlight does not reflect.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Each must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance of the highlight seen head-on, in [0, 1].
///
/// Multiply [`diffuse_lambert`](nibe_gpu::light::brdf::diffuse_lambert) by the
/// result. Add the highlight and [`ggx_multiscatter_brdf`] to complete the
/// material.
///
/// With $`R(\mu)`$ the fraction of light that the two highlights reflect at a
/// cosine $`\mu`$ and $`R_{avg}`$ its average over the hemisphere, the result is
///
/// ```math
/// \frac{(1 - R(n \cdot l))(1 - R(n \cdot v))}{1 - R_{avg}}
/// ```
///
/// - Swapping `n_dot_l` and `n_dot_v` gives the same result up to rounding.
/// - A white base makes the whole material reflect all the light it receives,
///   to within 0.7%, for `alpha` of 2^-20 and more. A darker base absorbs its
///   share of the light that reaches it.
/// - The result is within 0.007 of the formula.
/// - The result can slightly exceed 1 when both directions are near the normal.
///   It falls towards 0 near grazing angles on smooth surfaces.
/// - With `f0` equal to 1, no light reaches the base and the result is 0.
///
/// @family ggx_base_weight
/// @variant type=f32
@must_use public fn ggx_base_weight_f32(n_dot_l: f32, n_dot_v: f32, alpha: f32, f0: f32) -> f32 {
    // Write 1 - R as (1 - f0) times a sum of positive terms. This keeps its
    // precision as `f0` approaches 1, and cancels one factor of 1 - f0.
    //
    // The first bounce lets through its albedo times 1 minus the Schlick weight.
    // Of the light it loses, `absorbed` is let through by later bounces.
    let loss_average = single_scatter_loss_average(alpha);
    let fresnel = average_fresnel_f32(f0);
    let staying = later_loss_factor * loss_average;
    let absorbed = absorbed_average * (1.0 + (1.0 - staying) * fresnel) / (1.0 - fresnel * staying);

    let loss_l = single_scatter_loss(n_dot_l, alpha);
    let loss_v = single_scatter_loss(n_dot_v, alpha);
    let through_l = (1.0 - loss_l) * (1.0 - schlick_weight_in_highlight(n_dot_l, alpha))
        + absorbed * loss_l;
    let through_v = (1.0 - loss_v) * (1.0 - schlick_weight_in_highlight(n_dot_v, alpha))
        + absorbed * loss_v;

    // The average over the hemisphere of the albedo times the Schlick weight.
    let schlick_average = (0.047388 + 0.064861 * alpha) / (1.0 + alpha * (2.228 + 32.6 * alpha));
    let through_average = 1.0 - loss_average - schlick_average + absorbed * loss_average;
    return (1.0 - f0) * through_l * through_v / through_average;
}

// Returns the reflectance of an average bounce between facets.
fn average_fresnel_vec3f(f0: vec3f) -> vec3f {
    return 1.0 - absorbed_average * (1.0 - f0);
}

// Returns the share of the lost light that leaves again after more bounces,
// relative to the reflectance of the first bounce. It is 1 for a white surface.
//
// After each later bounce, `staying` of the light remains between the facets and
// the rest escapes. Summing over every later bounce gives a geometric series.
fn returned_share_vec3f(fresnel: vec3f, loss_average: f32) -> vec3f {
    let staying = later_loss_factor * loss_average;
    return fresnel * (1.0 - staying) / (1.0 - fresnel * staying);
}

/// Returns the fraction of light that the GGX highlight reflects when the
/// surface is seen from one direction under even light, including Schlick's
/// Fresnel term.
///
/// Each component of `f0` is a colour channel, and the result has the same
/// channels.
///
/// - `n_dot_v` is the cosine of the angle from the surface normal to the
///   viewer. It must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// This is the integral of [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx)
/// times [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) and
/// `n_dot_l` over all light directions. The result never exceeds [`ggx_albedo`].
/// For `alpha` of 2^-20 and more, it is within 0.007 of the exact integral.
///
/// To light a glossy surface from an environment map that is already blurred to
/// match its roughness, multiply the blurred light by this. Multiply by
/// [`ggx_multiscatter_scale`] as well to include the light from later bounces.
///
/// @family ggx_albedo_schlick
/// @variant type=vec3f
@must_use public fn ggx_albedo_schlick_vec3f(n_dot_v: f32, alpha: f32, f0: vec3f) -> vec3f {
    let fresnel = f0 + (1.0 - f0) * schlick_weight_in_highlight(n_dot_v, alpha);
    return fresnel * ggx_albedo(n_dot_v, alpha);
}

/// Returns a BRDF to add to the GGX highlight for the light that bounces more
/// than once between microfacets.
///
/// Each component of `f0` is a colour channel, and the result has the same
/// channels. Every extra bounce tints the light again, so rough coloured metals
/// become more saturated.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Each must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// Add the result to
/// [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick) times
/// [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). It already includes
/// the Fresnel term. Multiply the sum by the light's radiance and by `n_dot_l`.
///
/// With the single-bounce albedo $`E`$ from [`ggx_albedo`] and its average
/// $`E_{avg}`$ from [`ggx_albedo_average`], the result is
///
/// ```math
/// \frac{F_{avg}^2 \, (1 - S)}{1 - F_{avg} \, S} \cdot
/// \frac{(1 - E(n \cdot l))(1 - E(n \cdot v))}{\pi (1 - E_{avg})}
/// ```
///
/// Here $`F_{avg} = F_0 + (1 - F_0) / 21`$ is the Fresnel term averaged over all
/// angles. $`S = \frac{2}{3} (1 - E_{avg})`$ is the fraction of light that stays
/// between the facets after each later bounce.
///
/// - Swapping `n_dot_l` and `n_dot_v` gives the same result up to rounding.
/// - With `f0` equal to 1, the two highlights together reflect all the light
///   they receive, to within 0.5%, for `alpha` of 2^-20 and more.
/// - The result is 0 when either cosine is 0.
/// - On rough surfaces the added light is broad. As `alpha` falls, it shrinks to
///   a thin ring at the horizon, where both cosines are about as small as
///   `alpha`. The ring holds little light but is very bright: at an `alpha` of
///   0.001 it reaches about 470 per steradian.
/// - For `alpha` of at least 0.25 and cosines of at least 0.05, the result is
///   within 5% of the formula. The relative error grows for narrower
///   highlights, to about 50% at an `alpha` of 0.01, where little light is
///   added.
///
/// In a path tracer, choose rays for this part with
/// [`cosine_hemisphere_direction`](nibe_gpu::rand::sample::cosine_hemisphere_direction).
/// To keep using only the highlight's own rays, scale them with
/// [`ggx_multiscatter_scale`] instead.
///
/// @family ggx_multiscatter_brdf
/// @variant type=vec3f
@must_use
public fn ggx_multiscatter_brdf_vec3f(n_dot_l: f32, n_dot_v: f32, alpha: f32, f0: vec3f) -> vec3f {
    let loss_average = single_scatter_loss_average(alpha);

    // Spread the lost light so that it integrates to the loss at `n_dot_v` and
    // stays the same when the directions are swapped.
    //
    // The ratio stays below 5e10, so the clamp leaves it unchanged. It stops
    // the compiler from combining the divisions. For narrow highlights at
    // grazing angles, the combined divisor can round to zero.
    let loss_v = single_scatter_loss(n_dot_v, alpha);
    let loss_l = single_scatter_loss(n_dot_l, alpha);
    let lobe = frac_1_pi * loss_l * clamp(loss_v / loss_average, 0.0, 1e11);

    let fresnel = average_fresnel_vec3f(f0);
    return fresnel * returned_share_vec3f(fresnel, loss_average) * lobe;
}

/// Returns a factor of at least 1 that brightens the GGX highlight to include
/// the light that bounces more than once between microfacets.
///
/// Each component of `f0` is a colour channel, and the result has the same
/// channels.
///
/// - `n_dot_v` is the cosine of the angle from the surface normal to the
///   viewer. It must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance seen head-on, in [0, 1].
///
/// Multiply the whole highlight by the result, including its Fresnel term. You
/// can also multiply the weight of a ray from
/// [`ggx_sample_reflection`](nibe_gpu::light::ggx_sampling::ggx_sample_reflection)
/// or the result of [`ggx_albedo_schlick`].
///
/// - The result is at most 3.3. For an `f0` of 0.04 it stays below 1.13.
/// - With `f0` equal to 1, the scaled highlight reflects all the light it
///   receives, to within 0.8%, for `alpha` of 2^-20 and more.
/// - The fit changes the result by at most 0.03.
/// - For any `f0` in [0, 1], [`ggx_albedo_schlick`] times this factor is at most
///   1, up to rounding.
/// - Swapping the light and the viewer changes the result. Use
///   [`ggx_multiscatter_brdf`] if your renderer needs both orders to agree, as
///   bidirectional path tracing does.
///
/// The extra light has the shape of the highlight itself. In simulations with
/// `alpha` of 0.25 and more, light that has bounced several times is spread more
/// like [`ggx_multiscatter_brdf`] than like the highlight.
///
/// @family ggx_multiscatter_scale
/// @variant type=vec3f
@must_use public fn ggx_multiscatter_scale_vec3f(n_dot_v: f32, alpha: f32, f0: vec3f) -> vec3f {
    let loss = single_scatter_loss(n_dot_v, alpha);
    let share = returned_share_vec3f(average_fresnel_vec3f(f0), single_scatter_loss_average(alpha));
    return 1.0 + share * (loss / (1.0 - loss));
}

/// Returns the factor for a matte base under a GGX highlight, so the base
/// receives only the light that the highlight does not reflect.
///
/// Each component of `f0` is a colour channel, and the result has the same
/// channels.
///
/// - `n_dot_l` and `n_dot_v` are the cosines of the angles from the surface
///   normal to the light and viewer. Each must be in [0, 1].
/// - `alpha` is the width of the highlight. It must be in [0, 1].
/// - `f0` is the reflectance of the highlight seen head-on, in [0, 1].
///
/// Multiply [`diffuse_lambert`](nibe_gpu::light::brdf::diffuse_lambert) by the
/// result. Add the highlight and [`ggx_multiscatter_brdf`] to complete the
/// material.
///
/// With $`R(\mu)`$ the fraction of light that the two highlights reflect at a
/// cosine $`\mu`$ and $`R_{avg}`$ its average over the hemisphere, the result is
///
/// ```math
/// \frac{(1 - R(n \cdot l))(1 - R(n \cdot v))}{1 - R_{avg}}
/// ```
///
/// - Swapping `n_dot_l` and `n_dot_v` gives the same result up to rounding.
/// - A white base makes the whole material reflect all the light it receives,
///   to within 0.7%, for `alpha` of 2^-20 and more. A darker base absorbs its
///   share of the light that reaches it.
/// - The result is within 0.007 of the formula.
/// - A coloured `f0` tints the base with the opposite colour, because each
///   channel of the base receives what the highlight leaves over. To keep the
///   base's own hue, pass the largest channel of `f0` in all three.
/// - The result can slightly exceed 1 when both directions are near the normal.
///   It falls towards 0 near grazing angles on smooth surfaces.
/// - With `f0` equal to 1, no light reaches the base and the result is 0.
///
/// @family ggx_base_weight
/// @variant type=vec3f
@must_use
public fn ggx_base_weight_vec3f(n_dot_l: f32, n_dot_v: f32, alpha: f32, f0: vec3f) -> vec3f {
    // Write 1 - R as (1 - f0) times a sum of positive terms. This keeps its
    // precision as `f0` approaches 1, and cancels one factor of 1 - f0.
    //
    // The first bounce lets through its albedo times 1 minus the Schlick weight.
    // Of the light it loses, `absorbed` is let through by later bounces.
    let loss_average = single_scatter_loss_average(alpha);
    let fresnel = average_fresnel_vec3f(f0);
    let staying = later_loss_factor * loss_average;
    let absorbed = absorbed_average * (1.0 + (1.0 - staying) * fresnel) / (1.0 - fresnel * staying);

    let loss_l = single_scatter_loss(n_dot_l, alpha);
    let loss_v = single_scatter_loss(n_dot_v, alpha);
    let through_l = (1.0 - loss_l) * (1.0 - schlick_weight_in_highlight(n_dot_l, alpha))
        + absorbed * loss_l;
    let through_v = (1.0 - loss_v) * (1.0 - schlick_weight_in_highlight(n_dot_v, alpha))
        + absorbed * loss_v;

    // The average over the hemisphere of the albedo times the Schlick weight.
    let schlick_average = (0.047388 + 0.064861 * alpha) / (1.0 + alpha * (2.228 + 32.6 * alpha));
    let through_average = 1.0 - loss_average - schlick_average + absorbed * loss_average;
    return (1.0 - f0) * through_l * through_v / through_average;
}
