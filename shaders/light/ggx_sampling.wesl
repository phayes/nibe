// Generated from src/shaders/light/ggx_sampling.wesl.j2. Do not edit.
//! Sample reflected rays on glossy surfaces. Directions that contribute more to
//! the highlight are more likely to be chosen.
//!
//! Use these functions in a path tracer to estimate the GGX highlight described
//! by [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). Each random
//! direction gives one sample of the incoming light.
//!
//! - Pick a ray with [`ggx_sample_reflection`]. Multiply the light it finds by
//!   [`ggx_reflection_weight`] and the Fresnel term, which describes how
//!   reflectance varies with angle.
//! - Use the probability density from [`ggx_reflection_pdf`] to combine these
//!   samples with others, such as rays aimed directly at lights.
//! - GGX models a rough surface as tiny mirrors called microfacets. To sample
//!   their orientations directly, use [`ggx_sample_visible_normal`] and
//!   [`ggx_visible_normal_pdf`].
//!
//! Sampling only microfacets visible to the viewer wastes fewer rays at shallow
//! angles. This uses Dupuy and Benyoub's [spherical cap
//! sampling](https://arxiv.org/abs/2306.05044) (2023).
//!
//! ### Directions
//!
//! Use unit direction vectors pointing away from the surface. In local
//! coordinates the surface normal points along `+z`. Build this frame with
//! [`orthonormal_basis`](nibe_gpu::transforms::frame::orthonormal_basis).
//! Multiply by its transpose to convert to local coordinates and by the frame
//! to convert back.
//!
//! Point `view` towards the viewer, back along the incoming ray. Its `z`
//! component (`n_dot_v`) must be in [0, 1]. If interpolation or normal mapping
//! tilts the surface normal away from the viewer, correct it or skip the
//! surface.
//!
//! ### Roughness
//!
//! Set `alpha` to the highlight width used by
//! [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx). All functions require
//! [2^-20, 4]. Most materials use 1 or less.
//!
//! For `alpha` below about 0.001, consider reflecting the ray directly. The
//! surface looks almost mirror-like and rounding reduces the accuracy of
//! [`ggx_reflection_pdf`].
//!
//! ### Estimating reflected light
//!
//! Average `fresnel * weight * radiance` over many rays. Here `radiance` is the
//! light arriving along each sampled direction. The weight accounts for the
//! surface response (BRDF), the light's cosine and the sampling density.
//! Dividing by the density again would give the wrong brightness.
//!
//! Count rays below the surface as black samples with weight 0. Replacing them
//! with new samples makes the average too bright.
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

// Use the largest `f32` below one to keep samples inside the cap.
const below_one: f32 = 0.99999994;

// Evaluates the GGX normal density along `m`. Its length can differ from 1,
// provided squaring the length neither underflows nor overflows.
//
// Use `m.xy` for the squared sine to resolve narrow highlights even when the
// cosine rounds to 1. The density matches `light::brdf::distribution_ggx`.
fn distribution_along(m: vec3f, alpha: f32) -> f32 {
    let width = alpha * alpha * m.z * m.z + dot(m.xy, m.xy);
    let ratio = alpha * dot(m, m) / width;
    return ratio * ratio * frac_1_pi;
}

// Both densities use G1 / (4 n·v). Setting one cosine to 1 in Smith visibility
// gives this factor even at n·v = 0, where it stays finite.
fn view_factor(n_dot_v: f32, alpha: f32) -> f32 {
    return visibility_smith_ggx(1.0, n_dot_v, alpha);
}

/// Returns a random unit normal for a tiny mirror on the surface visible from
/// `view`.
///
/// - Pass a unit `view` pointing towards the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - Set the GGX width `alpha` to a value in [2^-20, 4].
/// - Supply two independent, uniformly distributed random numbers in [0, 1] as
///   `u`.
///
/// The normal has positive `z`. [`ggx_visible_normal_pdf`] gives its
/// probability density per steradian (unit of solid angle). Near the visibility
/// boundary, rounding can turn the normal away from `view`. Its density is then
/// 0, so skip the sample before dividing by its density.
///
/// - At `u.x = 0` and width 1, the normal lies halfway between `+z` and `view`.
///   Smaller widths bring it closer to `+z`.
/// - At `u.x = 1`, sampling uses the largest `f32` below 1. This usually gives
///   a normal near the horizon, but very small widths can keep it near `+z`.
///   With `alpha` equal to 2^-20 and `view` equal to `+z`, the angle from `+z`
///   is about 0.22°.
/// - `u.y` selects the angle around `z` before adjustment for the view. It runs
///   from about -π to π, measured from `+x` towards `+y`.
///
/// At a grazing angle, watch for `u.x` near 1 and `u.y` pointing opposite
/// `view` around the z axis. Except for narrow highlights, rounding or tiny
/// changes in `u` can then turn the normal through a large angle. It still has
/// unit length and positive `z`.
///
/// To sample all microfacets regardless of visibility, use `+z` for `view`.
/// Multiply [`distribution_ggx`](nibe_gpu::light::brdf::distribution_ggx) by
/// the normal's `z` to get the density in this case.
@must_use public fn ggx_sample_visible_normal(view: vec3f, alpha: f32, u: vec2f) -> vec3f {
    // Stretch the surface until the microfacets form a unit hemisphere. In this
    // frame, reflected directions uniformly cover the spherical cap above z =
    // -stretched.z.
    let stretched = normalize(vec3f(alpha * view.xy, view.z));

    // Sample the cap at `height` above its rim. This is also the unnormalized
    // half vector's z component. A positive height prevents a zero vector at
    // the rim.
    let ux = min(u.x, below_one);
    let cap_height = 1.0 + stretched.z;
    let height = (1.0 - ux) * cap_height;

    // Compute both factors in sqrt((1 - z) * (1 + z)) from the height to keep
    // the ring radius accurate near either pole.
    let ring = sqrt(ux * cap_height * (max(1.0 - stretched.z, 0.0) + height));
    let angle = below_pi_f32 * (2.0 * u.y - 1.0);
    let ring_point = ring * vec2f(cos(angle), sin(angle));

    // Halfway between the stretched view and the sampled direction lies the
    // hemisphere normal. Transform it back to the original surface.
    return normalize(vec3f(alpha * (stretched.xy + ring_point), height));
}

/// Returns the probability density per steradian for
/// [`ggx_sample_visible_normal`] to sample `normal`.
///
/// - Pass a unit `view` pointing towards the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - Give `normal` as a unit microfacet normal in the same frame.
/// - Set the GGX width `alpha` to a value in [2^-20, 4].
///
/// The density of a microfacet normal $`m`$ seen from $`v`$ uses $`D`$ from
/// [`distribution_ggx`](nibe_gpu::light::brdf::distribution_ggx) and $`G_1`$
/// from [`masking_smith_ggx`](nibe_gpu::light::brdf::masking_smith_ggx). It
/// equals
///
/// ```math
/// \frac{G_1(v) \, \max(v \cdot m,\ 0) \, D(m)}{n \cdot v}
/// ```
///
/// The density remains finite even at `view.z = 0` (a grazing view). It
/// vanishes if the normal faces away from `view` or has `z` at or below 0.
@must_use public fn ggx_visible_normal_pdf(view: vec3f, normal: vec3f, alpha: f32) -> f32 {
    if normal.z <= 0.0 {
        return 0.0;
    }
    let v_dot_m = max(dot(view, normal), 0.0);
    return 4.0 * v_dot_m * distribution_along(normal, alpha) * view_factor(view.z, alpha);
}

/// Returns a random unit direction to trace for light reflected towards `view`.
///
/// The direction is the mirror image of `view` about a normal drawn with
/// [`ggx_sample_visible_normal`].
///
/// - Pass a unit `view` pointing towards the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - Set the GGX width `alpha` to a value in [2^-20, 4].
/// - Supply two independent, uniformly distributed random numbers in [0, 1] as
///   `u`.
///
/// The vector points away from the surface. Use [`ggx_reflection_pdf`] for its
/// density per steradian.
///
/// Rough surfaces more often give directions at or below the surface (`z` of 0
/// or less). [`ggx_reflection_weight`] then returns 0. Count the sample even if
/// you skip tracing the ray.
@must_use public fn ggx_sample_reflection(view: vec3f, alpha: f32, u: vec2f) -> vec3f {
    return reflect(-view, ggx_sample_visible_normal(view, alpha, u));
}

/// Returns the probability density per steradian for [`ggx_sample_reflection`]
/// to choose `to_light`.
///
/// - Pass a unit `view` pointing towards the viewer in the local frame, with
///   `view.z` in [0, 1].
/// - Give `to_light` as a unit direction towards the light in the same frame.
///   Any sampler can supply it.
/// - Set the GGX width `alpha` to a value in [2^-20, 4].
///
/// Let $`h`$ be the unit vector halfway between the two directions. The density
/// is
///
/// ```math
/// \frac{G_1(v) \, D(h)}{4 (n \cdot v)}
/// ```
///
/// Even at `view.z = 0` the density stays finite. It vanishes when the half
/// vector has `z` at or below 0 or the directions are exactly opposite.
///
/// The sampler can choose rays below the surface. The density therefore
/// integrates to 1 over the full sphere and to less than 1 above the surface
/// alone.
///
/// Typical relative error is about 10 ULP (steps between adjacent
/// floating-point values) or less. Below about `alpha = 0.1`, rounding in the
/// directions raises it to about `2^-20 / alpha`. Nearly opposite directions
/// increase it further, as in mirror reflection at grazing angles.
/// [`ggx_reflection_weight`] avoids this error.
@must_use public fn ggx_reflection_pdf(view: vec3f, to_light: vec3f, alpha: f32) -> f32 {
    let sum = view + to_light;
    if sum.z <= 0.0 {
        return 0.0;
    }

    // Nearly opposite directions can sum to a tiny vector. Only its direction
    // matters, so rescale its largest component magnitude to 1 before squaring
    // to prevent underflow.
    let size = abs(sum);
    let half_vector = sum / max(size.x, max(size.y, size.z));

    // Reflection expands a solid angle of normals by 4 (v·h). This cancels the
    // projected area factor in the visible normal density.
    return distribution_along(half_vector, alpha) * view_factor(view.z, alpha);
}

/// Returns the weight to apply to light from [`ggx_sample_reflection`] before
/// multiplying by Fresnel reflectance.
///
/// - Pass the sampled direction's `z` component in [-1, 1] as `n_dot_l`.
/// - Use `view.z` in [0, 1] for `n_dot_v`.
/// - Use the same `alpha` in [2^-20, 4] that generated the sample.
///
/// The weight equals the specular BRDF times `n_dot_l` divided by
/// [`ggx_reflection_pdf`]. Cancelling the normal distribution gives
///
/// ```math
/// \frac{G_2(l, v)}{G_1(v)}
/// ```
///
/// where $`G_2`$ is
/// [`masking_shadowing_smith_ggx`](nibe_gpu::light::brdf::masking_shadowing_smith_ggx)
/// and $`G_1`$ is the viewer's
/// [`masking_smith_ggx`](nibe_gpu::light::brdf::masking_smith_ggx). Up to
/// rounding, the weight stays in [0, 1] and cannot amplify the incoming light.
///
/// - For `n_dot_l` at or below 0, the sample contributes no light and the
///   weight is 0.
/// - For `n_dot_v` equal to 0 and positive `n_dot_l`, the weight takes its
///   limiting value of 1.
///
/// Multiply by Fresnel reflectance at the angle between `view` and the half
/// vector. For example, use `saturate(dot(view, half_vector))` with
/// [`fresnel_schlick`](nibe_gpu::light::fresnel::fresnel_schlick).
///
/// This weight applies only to rays from [`ggx_sample_reflection`]. For other
/// samplers, multiply [`specular_ggx`](nibe_gpu::light::brdf::specular_ggx) by
/// `n_dot_l` and divide by the density of the sampler you used.
@must_use public fn ggx_reflection_weight(n_dot_l: f32, n_dot_v: f32, alpha: f32) -> f32 {
    // Divide G2 / (4 (n·l)(n·v)) by G1 / (4 n·v), then multiply by n·l. Both
    // visibility terms stay finite at grazing views where G2 / G1 gives 0/0.
    let cos_l = max(n_dot_l, 0.0);
    return cos_l * visibility_smith_ggx(cos_l, n_dot_v, alpha) / view_factor(n_dot_v, alpha);
}
