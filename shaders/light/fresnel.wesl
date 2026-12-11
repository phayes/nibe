// Generated from src/shaders/light/fresnel.wesl.j2. Do not edit.
//! Compute how much light a surface reflects, rather than transmits or
//! absorbs, depending on the angle at which the light arrives.
//!
//! Reflection grows towards grazing angles: a lake is a mirror near the
//! horizon and clear when you look straight down. The Fresnel terms here give
//! the reflected fraction, from 0 to 1, for unpolarized light. Multiply a
//! specular contribution by it.
//!
//! Every Fresnel term takes `cos_theta`, the cosine of the angle between the
//! incoming light direction and the surface normal, from 0 at grazing
//! incidence to 1 when the light arrives head-on. In a microfacet model this is
//! usually `dot(view, half_vector)`. The cosine must lie in [0, 1]: clamp a
//! cosine that can fall outside, such as one from an interpolated or
//! normal-mapped normal, with `saturate`.
//!
//! The functions describe a surface in one of three ways:
//!
//! - [`fresnel_schlick`] approximates any material from `f0`, its reflectance
//!   at normal incidence. It is cheap and is the usual choice for real-time
//!   shading.
//! - [`fresnel_dielectric`] is exact for a transparent material such as glass or
//!   water, from the ratio of the two indices of refraction. It includes total
//!   internal reflection.
//! - [`fresnel_conductor`] is exact for a metal, from its complex index of
//!   refraction.
//!
//! [`f0_from_ior`] and [`ior_from_f0`] convert between a dielectric's index of
//! refraction and the `f0` that [`fresnel_schlick`] takes.
//!
//! This example shades a glass highlight with Schlick's approximation.
//!
//! ```wesl
//! import nibe_gpu::light::fresnel::{f0_from_ior_f32, fresnel_schlick_f32};
//!
//! fn glass_specular(view: vec3f, to_light: vec3f, highlight: f32) -> f32 {
//!     let half_vector = normalize(view + to_light);
//!     let cos_theta = saturate(dot(view, half_vector));
//!     return fresnel_schlick_f32(cos_theta, f0_from_ior_f32(1.5)) * highlight;
//! }
//! ```

// Returns `(1 - cos_theta)^5`, the angular weight of Schlick's approximation.
// Multiplication keeps a cosine rounded slightly above 1 harmless, where `pow`
// with a negative base would be undefined.
fn schlick_weight(cos_theta: f32) -> f32 {
    let m = 1.0 - cos_theta;
    let m2 = m * m;
    return m2 * m2 * m;
}

/// Returns Schlick's approximation of the Fresnel reflectance at the angle
/// whose cosine is `cos_theta`, for a surface that reflects `f0` at normal
/// incidence.
///
/// The result is
///
/// ```math
/// F_0 + (1 - F_0)(1 - \cos\theta)^5
/// ```
///
/// It equals `f0` when `cos_theta` is 1 and rises to 1 at grazing incidence,
/// when `cos_theta` is 0.
///
/// - `cos_theta` must lie in [0, 1].
/// - `f0` is a reflectance in [0, 1]. Use about `0.04` for common dielectrics
///   such as plastic and glass, [`f0_from_ior`] for a known index of
///   refraction, and the specular colour for a metal.
///
/// The approximation is good for `f0` up to about `0.5`. It ignores total
/// internal reflection, so it does not suit light leaving a denser medium; use
/// [`fresnel_dielectric`] there. To set the grazing reflectance yourself, use
/// [`fresnel_schlick_f90`].
///
/// @family fresnel_schlick
/// @variant type=f32
@must_use public fn fresnel_schlick_f32(cos_theta: f32, f0: f32) -> f32 {
    return f0 + (1.0 - f0) * schlick_weight(cos_theta);
}

/// Returns Schlick's approximation of the Fresnel reflectance with a chosen
/// reflectance `f90` at grazing incidence.
///
/// The result is
///
/// ```math
/// F_0 + (F_{90} - F_0)(1 - \cos\theta)^5
/// ```
///
/// It equals `f0` when `cos_theta` is 1 and `f90` when `cos_theta` is 0. With
/// `f90` equal to 1 this is [`fresnel_schlick`]. A smaller `f90` dims the
/// grazing highlight, for example to account for occluded specular light.
///
/// - `cos_theta` must lie in [0, 1].
/// - `f0` and `f90` are reflectances in [0, 1].
///
/// @family fresnel_schlick_f90
/// @variant type=f32
@must_use public fn fresnel_schlick_f90_f32(cos_theta: f32, f0: f32, f90: f32) -> f32 {
    return f0 + (f90 - f0) * schlick_weight(cos_theta);
}

/// Returns the reflectance at normal incidence of the boundary between two
/// dielectrics, where `ior` is the ratio of their indices of refraction.
///
/// The result is
///
/// ```math
/// F_0 = \left(\frac{\eta - 1}{\eta + 1}\right)^2
/// ```
///
/// For a material in air, pass its index of refraction: `1.5` for glass gives
/// `0.04`, and `1.33` for water gives about `0.02`. Swapping the two media
/// gives the same result, so `ior` and `1 / ior` agree.
///
/// `ior` must be positive. Use [`ior_from_f0`] to convert back.
///
/// @family f0_from_ior
/// @variant type=f32
@must_use public fn f0_from_ior_f32(ior: f32) -> f32 {
    let r = (ior - 1.0) / (ior + 1.0);
    return r * r;
}

/// Returns the index of refraction, relative to the surrounding medium, of a
/// dielectric that reflects `f0` at normal incidence.
///
/// The result is
///
/// ```math
/// \eta = \frac{1 + \sqrt{F_0}}{1 - \sqrt{F_0}}
/// ```
///
/// Two ratios give each `f0`, an index and its reciprocal. This returns the
/// one of at least 1, for a material denser than its surroundings, such as
/// glass in air. `0.04` gives `1.5`, and `0` gives `1`.
///
/// `f0` must lie in [0, 1): a reflectance of 1 has no finite index. The
/// result grows without bound as `f0` approaches 1. Use [`f0_from_ior`] to
/// convert back.
///
/// @family ior_from_f0
/// @variant type=f32
@must_use public fn ior_from_f0_f32(f0: f32) -> f32 {
    // Multiplying through by `1 + sqrt(f0)` leaves `1 - f0` in the
    // denominator, which is exact near 1, where `1 - sqrt(f0)` would magnify
    // the rounding of the square root.
    let r = 1.0 + sqrt(f0);
    return r * r / (1.0 - f0);
}

/// Returns Schlick's approximation of the Fresnel reflectance at the angle
/// whose cosine is `cos_theta`, for a surface that reflects `f0` at normal
/// incidence.
///
/// Each component of `f0` is a colour channel, such as the specular colour of
/// a metal, and the result has the same channels.
///
/// The result is
///
/// ```math
/// F_0 + (1 - F_0)(1 - \cos\theta)^5
/// ```
///
/// It equals `f0` when `cos_theta` is 1 and rises to 1 at grazing incidence,
/// when `cos_theta` is 0.
///
/// - `cos_theta` must lie in [0, 1].
/// - `f0` is a reflectance in [0, 1]. Use about `0.04` for common dielectrics
///   such as plastic and glass, [`f0_from_ior`] for a known index of
///   refraction, and the specular colour for a metal.
///
/// The approximation is good for `f0` up to about `0.5`. It ignores total
/// internal reflection, so it does not suit light leaving a denser medium; use
/// [`fresnel_dielectric`] there. To set the grazing reflectance yourself, use
/// [`fresnel_schlick_f90`].
///
/// @family fresnel_schlick
/// @variant type=vec3f
@must_use public fn fresnel_schlick_vec3f(cos_theta: f32, f0: vec3f) -> vec3f {
    return f0 + (1.0 - f0) * schlick_weight(cos_theta);
}

/// Returns Schlick's approximation of the Fresnel reflectance with a chosen
/// reflectance `f90` at grazing incidence.
///
/// Each component of `f0` and `f90` is a colour channel, and the result has
/// the same channels.
///
/// The result is
///
/// ```math
/// F_0 + (F_{90} - F_0)(1 - \cos\theta)^5
/// ```
///
/// It equals `f0` when `cos_theta` is 1 and `f90` when `cos_theta` is 0. With
/// `f90` equal to 1 this is [`fresnel_schlick`]. A smaller `f90` dims the
/// grazing highlight, for example to account for occluded specular light.
///
/// - `cos_theta` must lie in [0, 1].
/// - `f0` and `f90` are reflectances in [0, 1].
///
/// @family fresnel_schlick_f90
/// @variant type=vec3f
@must_use public fn fresnel_schlick_f90_vec3f(cos_theta: f32, f0: vec3f, f90: vec3f) -> vec3f {
    return f0 + (f90 - f0) * schlick_weight(cos_theta);
}

/// Returns the reflectance at normal incidence of the boundary between two
/// dielectrics, where `ior` is the ratio of their indices of refraction.
///
/// Converts each component separately, for an index of refraction that
/// differs between colour channels.
///
/// The result is
///
/// ```math
/// F_0 = \left(\frac{\eta - 1}{\eta + 1}\right)^2
/// ```
///
/// For a material in air, pass its index of refraction: `1.5` for glass gives
/// `0.04`, and `1.33` for water gives about `0.02`. Swapping the two media
/// gives the same result, so `ior` and `1 / ior` agree.
///
/// `ior` must be positive. Use [`ior_from_f0`] to convert back.
///
/// @family f0_from_ior
/// @variant type=vec3f
@must_use public fn f0_from_ior_vec3f(ior: vec3f) -> vec3f {
    let r = (ior - 1.0) / (ior + 1.0);
    return r * r;
}

/// Returns the index of refraction, relative to the surrounding medium, of a
/// dielectric that reflects `f0` at normal incidence.
///
/// Converts each component separately.
///
/// The result is
///
/// ```math
/// \eta = \frac{1 + \sqrt{F_0}}{1 - \sqrt{F_0}}
/// ```
///
/// Two ratios give each `f0`, an index and its reciprocal. This returns the
/// one of at least 1, for a material denser than its surroundings, such as
/// glass in air. `0.04` gives `1.5`, and `0` gives `1`.
///
/// `f0` must lie in [0, 1): a reflectance of 1 has no finite index. The
/// result grows without bound as `f0` approaches 1. Use [`f0_from_ior`] to
/// convert back.
///
/// @family ior_from_f0
/// @variant type=vec3f
@must_use public fn ior_from_f0_vec3f(f0: vec3f) -> vec3f {
    // Multiplying through by `1 + sqrt(f0)` leaves `1 - f0` in the
    // denominator, which is exact near 1, where `1 - sqrt(f0)` would magnify
    // the rounding of the square root.
    let r = 1.0 + sqrt(f0);
    return r * r / (1.0 - f0);
}

/// Returns the exact Fresnel reflectance of unpolarized light arriving at the
/// boundary between two dielectrics, such as air and glass.
///
/// - `cos_theta` is the cosine of the angle of incidence, measured on the side
///   the light arrives from. It must lie in [0, 1].
/// - `eta` is the index of refraction of the far side divided by that of the
///   side the light arrives from. Pass `1.5` for light entering glass from
///   air, and `1.0 / 1.5` for light leaving it. `eta` must be positive.
///
/// The result is the average of the reflectances of the two polarizations,
/// from Fresnel's equations:
///
/// ```math
/// R_s = \left(\frac{\cos\theta_i - \eta\cos\theta_t}{\cos\theta_i + \eta\cos\theta_t}\right)^2,
/// \quad
/// R_p = \left(\frac{\eta\cos\theta_i - \cos\theta_t}{\eta\cos\theta_i + \cos\theta_t}\right)^2
/// ```
///
/// Here $`\theta_t`$ is the angle of the refracted ray, from Snell's law.
///
/// - Returns 1 under total internal reflection, when the light leaves a
///   denser medium at an angle too shallow to escape.
/// - Returns 1 at grazing incidence, when `cos_theta` is 0.
/// - Returns 0 when `eta` is 1 and `cos_theta` is positive, since there is no
///   boundary to reflect from.
///
/// The transmitted fraction is 1 minus the result. [`fresnel_schlick`] with
/// [`f0_from_ior(eta)`](nibe_gpu::light::fresnel::f0_from_ior) is a cheaper
/// approximation for light entering the denser medium.
///
/// @family fresnel_dielectric
/// @variant type=f32
@must_use public fn fresnel_dielectric_f32(cos_theta: f32, eta: f32) -> f32 {
    // Snell's law gives the squared cosine of the refracted angle,
    // $`1 - (1 - \cos^2\theta)/\eta^2`$. Written as below it never subtracts
    // a rounded $`\sin^2\theta`$, which would lose the small cosines near
    // grazing incidence when `eta` is close to 1.
    let cos2_t = ((eta - 1.0) * (eta + 1.0) + cos_theta * cos_theta) / (eta * eta);
    if cos2_t <= 0.0 {
        return 1.0;
    }
    let cos_t = sqrt(cos2_t);

    // Average the s- and p-polarized reflectances.
    let rs = (cos_theta - eta * cos_t) / (cos_theta + eta * cos_t);
    let rp = (eta * cos_theta - cos_t) / (eta * cos_theta + cos_t);
    return 0.5 * (rs * rs + rp * rp);
}

/// Returns the exact Fresnel reflectance of unpolarized light arriving at a
/// conductor, such as a metal, from a dielectric such as air.
///
/// - `cos_theta` is the cosine of the angle of incidence. It must lie in
///   [0, 1].
/// - `eta` and `k` are the real and imaginary parts of the conductor's complex
///   index of refraction, divided by the index of the medium the light arrives
///   from. `k`, the extinction coefficient, measures how quickly the metal
///   absorbs light. Pass it as a positive number: tables write the complex
///   index as either $`\eta + ik`$ or $`\eta - ik`$, which give the same
///   reflectance.
/// - Each component of `eta` and `k` must lie in $`[2^{-30}, 2^{30}]`$.
///
/// At normal incidence the result is
///
/// ```math
/// \frac{(\eta - 1)^2 + k^2}{(\eta + 1)^2 + k^2}
/// ```
///
/// It rises to 1 at grazing incidence, when `cos_theta` is 0. For a
/// transparent material, with no extinction, use [`fresnel_dielectric`].
///
/// @family fresnel_conductor
/// @variant type=f32
@must_use public fn fresnel_conductor_f32(cos_theta: f32, eta: f32, k: f32) -> f32 {
    // With the complex index $`n = \eta + ik`$, Snell's law gives
    // $`n \cos\theta_t = u`$, where $`u^2 = w = n^2 - \sin^2\theta`$. The
    // amplitudes are then $`r_s = (\cos\theta - u) / (\cos\theta + u)`$ and
    // $`r_p = (n^2 \cos\theta - u) / (n^2 \cos\theta + u)`$, and the
    // reflectance averages their squared magnitudes.
    let cos2 = cos_theta * cos_theta;
    let n2_re = (eta - k) * (eta + k);
    let n2_im = 2.0 * eta * k;

    // The real part of `w`, written so that it never subtracts a rounded
    // $`\sin^2\theta`$, which would lose small cosines when `eta` is near 1.
    let w_re = (eta - 1.0) * (eta + 1.0) - k * k + cos2;
    let w_abs = sqrt(w_re * w_re + n2_im * n2_im);

    // Principal square root of `w`, `u_re + i u_im`. The imaginary part of `w`
    // is positive, so `u_im` is too. Taking the larger part from the square
    // root and the smaller by division avoids cancellation in either.
    let s = sqrt(0.5 * (w_abs + abs(w_re)));
    let d = n2_im / (2.0 * s);
    let w_re_positive = w_re >= 0.0;
    let u_re = select(d, s, w_re_positive);
    let u_im = select(s, d, w_re_positive);

    // Squared magnitudes of the s- and p-polarized amplitudes.
    let s_minus = (cos_theta - u_re) * (cos_theta - u_re) + u_im * u_im;
    let s_plus = (cos_theta + u_re) * (cos_theta + u_re) + u_im * u_im;
    let p_re = n2_re * cos_theta;
    let p_im = n2_im * cos_theta;
    let p_minus = (p_re - u_re) * (p_re - u_re) + (p_im - u_im) * (p_im - u_im);
    let p_plus = (p_re + u_re) * (p_re + u_re) + (p_im + u_im) * (p_im + u_im);
    return 0.5 * (s_minus / s_plus + p_minus / p_plus);
}

/// Returns the exact Fresnel reflectance of unpolarized light arriving at a
/// conductor, such as a metal, from a dielectric such as air.
///
/// Each component of `eta` and `k` is a colour channel, and the result has
/// the same channels. Metals have different indices for red, green and blue,
/// which gives gold and copper their colour.
///
/// - `cos_theta` is the cosine of the angle of incidence. It must lie in
///   [0, 1].
/// - `eta` and `k` are the real and imaginary parts of the conductor's complex
///   index of refraction, divided by the index of the medium the light arrives
///   from. `k`, the extinction coefficient, measures how quickly the metal
///   absorbs light. Pass it as a positive number: tables write the complex
///   index as either $`\eta + ik`$ or $`\eta - ik`$, which give the same
///   reflectance.
/// - Each component of `eta` and `k` must lie in $`[2^{-30}, 2^{30}]`$.
///
/// At normal incidence the result is
///
/// ```math
/// \frac{(\eta - 1)^2 + k^2}{(\eta + 1)^2 + k^2}
/// ```
///
/// It rises to 1 at grazing incidence, when `cos_theta` is 0. For a
/// transparent material, with no extinction, use [`fresnel_dielectric`].
///
/// @family fresnel_conductor
/// @variant type=vec3f
@must_use public fn fresnel_conductor_vec3f(cos_theta: f32, eta: vec3f, k: vec3f) -> vec3f {
    // With the complex index $`n = \eta + ik`$, Snell's law gives
    // $`n \cos\theta_t = u`$, where $`u^2 = w = n^2 - \sin^2\theta`$. The
    // amplitudes are then $`r_s = (\cos\theta - u) / (\cos\theta + u)`$ and
    // $`r_p = (n^2 \cos\theta - u) / (n^2 \cos\theta + u)`$, and the
    // reflectance averages their squared magnitudes.
    let cos2 = cos_theta * cos_theta;
    let n2_re = (eta - k) * (eta + k);
    let n2_im = 2.0 * eta * k;

    // The real part of `w`, written so that it never subtracts a rounded
    // $`\sin^2\theta`$, which would lose small cosines when `eta` is near 1.
    let w_re = (eta - 1.0) * (eta + 1.0) - k * k + cos2;
    let w_abs = sqrt(w_re * w_re + n2_im * n2_im);

    // Principal square root of `w`, `u_re + i u_im`. The imaginary part of `w`
    // is positive, so `u_im` is too. Taking the larger part from the square
    // root and the smaller by division avoids cancellation in either.
    let s = sqrt(0.5 * (w_abs + abs(w_re)));
    let d = n2_im / (2.0 * s);
    let w_re_positive = w_re >= vec3f(0.0);
    let u_re = select(d, s, w_re_positive);
    let u_im = select(s, d, w_re_positive);

    // Squared magnitudes of the s- and p-polarized amplitudes.
    let s_minus = (cos_theta - u_re) * (cos_theta - u_re) + u_im * u_im;
    let s_plus = (cos_theta + u_re) * (cos_theta + u_re) + u_im * u_im;
    let p_re = n2_re * cos_theta;
    let p_im = n2_im * cos_theta;
    let p_minus = (p_re - u_re) * (p_re - u_re) + (p_im - u_im) * (p_im - u_im);
    let p_plus = (p_re + u_re) * (p_re + u_re) + (p_im + u_im) * (p_im + u_im);
    return 0.5 * (s_minus / s_plus + p_minus / p_plus);
}
