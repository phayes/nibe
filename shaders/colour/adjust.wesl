// Generated from src/shaders/colour/adjust.wesl.j2. Do not edit.
//! Recolour linear-light RGB colours: tint them toward another colour, or
//! round their brightness into flat bands for toon-style shading.
//!
//! Every function here works on linear-light colours, where doubling a value
//! doubles the light. If your colours are sRGB-encoded, convert them first
//! with [`srgb_decode`](nibe_gpu::colour::transfer::srgb_decode) from
//! `colour::transfer`, and convert the result back with
//! [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
//!
//! Brightness here means relative luminance, as
//! [`luminance`](nibe_gpu::colour::luminance::luminance) from
//! `colour::luminance` measures it. Results are not clamped: they can exceed
//! `1`. Apply `saturate` or your own limit when you need one.

import nibe_gpu::colour::luminance::luminance_vec3f;
import nibe_gpu::math::float::rounding::round_half_away_f32;

// `band_luminance` divides by at least this luminance, so black gives `0`. A
// colour with a smaller nonzero luminance gets a result
// that is too dark only if its level rounds above `0`, which needs `steps` of
// at least `0.5 / min_luminance_divisor` (about 5e29). That is beyond the
// supported magnitude 2^60, and supported colours have a luminance of at
// least `0.0722 * 2^-60` (about 6e-20) anyway.
const min_luminance_divisor = 1e-30;

/// Returns `rgb` recoloured so that an image whose average colour is
/// `average` gets the average colour `new_average` instead.
///
/// Use this to colour a texture with a chosen colour while keeping the
/// texture's light and dark detail. `rgb` is a sample of the texture and
/// `average` is the texture's average colour, for example from its smallest
/// mip level. A sample equal to `average` becomes `new_average`; a sample
/// twice as bright in a channel becomes twice `new_average` in that channel.
/// Each channel is scaled separately:
///
/// ```math
/// rgb \cdot \frac{new\_average}{average}
/// ```
///
/// Requires each component of `average` to be positive, and a result within
/// the finite `f32` range. Extreme inputs can break that: `average` of 2^-60
/// with `rgb` and `new_average` of 2^60 overflows.
///
/// Each component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `4e-7`. Smaller results, such as
/// those of the reverse of the example above, may lose precision or become
/// zero.
///
/// @family retint
/// @variant type=vec3f
@must_use public fn retint_vec3f(rgb: vec3f, average: vec3f, new_average: vec3f) -> vec3f {
    return rgb * (new_average / average);
}

/// Returns `rgb` tinted toward the colour of `tint` by `amount`, with its
/// luminance unchanged.
///
/// At `amount = 1`, the result has the hue and saturation of `tint` and the
/// luminance of `rgb`. At `amount = 0`, it is `rgb`. Values in between mix
/// the two linearly, and every mix keeps the luminance of `rgb`, up to
/// rounding. Amounts outside [0, 1] extrapolate and still keep the
/// luminance, but can give negative components.
///
/// Matching the luminance scales the whole tint, so a channel that adds little
/// to luminance can grow far above `1`. Blue has the smallest weight: fully
/// tinting a mid-grey of luminance `0.5` toward pure blue gives a blue
/// component of about `6.9`.
///
/// Requires [`luminance(tint)`](nibe_gpu::colour::luminance::luminance) to be
/// positive, and a result within the finite `f32` range. `rgb` may be black,
/// which returns black.
///
/// For colours with nonnegative components and `amount` in [0, 1], each
/// component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `2e-6`.
///
/// @family tint_preserve_luminance
/// @variant type=vec3f
@must_use public fn tint_preserve_luminance_vec3f(rgb: vec3f, tint: vec3f, amount: f32) -> vec3f {
    // Scale `tint` to the luminance of `rgb`, then mix. Luminance is linear in
    // the colour, so mixing two colours of equal luminance keeps it.
    let matched = tint * (luminance_vec3f(rgb) / luminance_vec3f(tint));
    return mix(rgb, matched, amount);
}

/// Returns `rgb` scaled so that its luminance is rounded to the nearest
/// multiple of `1 / steps`, keeping its hue and saturation.
///
/// Use this for posterized or toon-style colours. With `steps = 4`, the
/// luminance becomes one of `0`, `0.25`, `0.5`, `0.75`, `1`, and so on above
/// `1`. It rounds to the nearest level, so with `steps = 4`
/// any luminance from `0.875` up to, but not including, `1.125` becomes `1`. A luminance
/// halfway between two levels rounds up, though one within rounding error of
/// a halfway point may round either way. A colour whose luminance rounds to
/// `0` becomes black, and black stays black.
///
/// Requires nonnegative components in `rgb` and a positive `steps`. `steps`
/// need not be a whole number.
///
/// Apart from the choice of level, each component of the result has a
/// relative error of at most `2e-6`.
///
/// @family band_luminance
/// @variant type=vec3f
@must_use public fn band_luminance_vec3f(rgb: vec3f, steps: f32) -> vec3f {
    // Round the luminance to a whole number of steps. Luminance is
    // nonnegative, so rounding halves away from zero rounds them up.
    let level = luminance_vec3f(rgb);
    let banded = round_half_away_f32(level * steps) / steps;

    // Scale the colour to the banded luminance. Black has luminance `0` and
    // bands to `0`; the floor on the divisor turns its `0 / 0` into `0`.
    return rgb * (banded / max(level, min_luminance_divisor));
}

/// Returns `base` scaled by the light level of `lit`, rounded to the nearest
/// multiple of `1 / steps`, for flat toon shading.
///
/// `base` is a surface's own colour and `lit` is the colour it shows after
/// lighting. The light level is their luminance ratio,
/// `luminance(lit) / luminance(base)`. The result keeps the hue and
/// saturation of `base`, so coloured light changes only the level. With
/// `steps = 3`, the level becomes one of `0`, `1/3`, `2/3`, `1`,
/// and so on above `1`. It rounds to the nearest band. A
/// level halfway between two bands rounds up, though one within rounding
/// error of a halfway point may round either way.
///
/// Requires [`luminance(base)`](nibe_gpu::colour::luminance::luminance) to be
/// positive, nonnegative components in `lit`, and a positive `steps`. `steps`
/// need not be a whole number. The light level times `steps`, and the result,
/// must be within the finite `f32` range. A bright `lit` on a very dark
/// `base` with a large `steps` can break that.
///
/// Apart from the choice of level, each component of the result whose
/// magnitude is at least 2^-126 (a normal `f32`) has a relative error of at
/// most `1e-6`.
///
/// @family band_lighting
/// @variant type=vec3f
@must_use public fn band_lighting_vec3f(lit: vec3f, base: vec3f, steps: f32) -> vec3f {
    let level = luminance_vec3f(lit) / luminance_vec3f(base);
    return base * (round_half_away_f32(level * steps) / steps);
}
