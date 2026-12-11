// Generated from src/shaders/colour/tone_map.wesl.j2. Do not edit.
//! Tone map linear-light HDR colours into the displayable range: compress
//! values that can be far above `1` into a curve that approaches or reaches `1`.
//!
//! Every function takes linear-light colours with nonnegative components,
//! such as the result of lighting. Scale the colour by the exposure you want
//! first, tone map it, then encode the result with
//! [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode) from
//! `colour::transfer` for display.
//!
//! The operators differ in shape:
//!
//! - [`tone_map_reinhard`] approaches `1` without reaching it.
//!   [`tone_map_reinhard_extended`] takes a white point that maps to `1`.
//! - [`tone_map_reinhard_luminance`] and
//!   [`tone_map_reinhard_extended_luminance`] apply the same curves to the
//!   luminance and scale the colour by the change, keeping its hue and
//!   saturation. A saturated colour can then keep components above `1`.
//! - [`tone_map_aces_narkowicz`] is a fitted filmic curve with a toe and a
//!   shoulder that reaches `1` at a finite input.
//! - [`tone_map_hable`] is John Hable's filmic curve, scaled so that a white
//!   point maps to `1`.
//! - [`tone_map_exponential`] returns $`1 - e^{-x}`$, which approaches `1`
//!   faster than Reinhard.
//!
//! The per-channel operators map red, green, and blue separately, so bright
//! saturated colours shift toward white. The `vec4f` variants return alpha
//! unchanged.
//!
//! Only [`tone_map_aces_narkowicz`] clamps its result. The operators with a
//! white point, and the luminance forms, can return components above `1`.
//! Apply `saturate` to the result when you need it in [0, 1].
//!
//! This example tone maps a lit HDR colour for an sRGB display.
//!
//! ```wesl
//! import nibe_gpu::colour::tone_map::tone_map_reinhard_extended_vec4f;
//! import nibe_gpu::colour::transfer::srgb_encode_vec4f;
//!
//! fn display_colour(hdr: vec4f, exposure: f32) -> vec4f {
//!     let exposed = vec4f(hdr.rgb * exposure, hdr.a);
//!     return srgb_encode_vec4f(tone_map_reinhard_extended_vec4f(exposed, 4.0));
//! }
//! ```

import nibe_gpu::colour::luminance::luminance_vec3f;

// Hable's filmic curve, with the constants and white point of 11.2 from John
// Hable's GDC 2010 talk "Uncharted 2: HDR Lighting" and his 2010 blog post
// "Filmic Tonemapping Operators". The code here is Nibe's own. The curve is
//
//     f(x) = (x (A x + C B) + D E) / (x (A x + B) + D F) - E / F
//
// with A = 0.15, B = 0.50, C = 0.10, D = 0.20, E = 0.02 and F = 0.30. Putting
// it over one denominator cancels the constant terms, so black maps to exactly
// `0` and no subtraction of nearly equal values remains:
//
//     f(x) = x (A (F - E) x + B (C F - E)) / (F (A x^2 + B x + D F))
//
// These are its coefficients.
const hable_num_x = 0.042;
const hable_num_1 = 0.005;
const hable_den_x2 = 0.045;
const hable_den_x = 0.15;
const hable_den_1 = 0.018;

// Applies Hable's curve to each component of `x`, which must be nonnegative.
fn hable_curve_vec3f(x: vec3f) -> vec3f {
    return x * (hable_num_x * x + hable_num_1)
        / ((hable_den_x2 * x + hable_den_x) * x + hable_den_1);
}

// The same curve for a scalar, used for the white point.
fn hable_curve_f32(x: f32) -> f32 {
    return x * (hable_num_x * x + hable_num_1)
        / ((hable_den_x2 * x + hable_den_x) * x + hable_den_1);
}

/// Returns `value` tone mapped with the Reinhard operator, $`x / (1 + x)`$.
///
/// `0` maps to `0`, `1` to `0.5`, and larger values approach `1` without
/// reaching it, up to rounding. To make a chosen value map to `1`, use
/// [`tone_map_reinhard_extended`].
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `1e-6`.
///
/// @family tone_map_reinhard
/// @variant type=f32
@must_use public fn tone_map_reinhard_f32(value: f32) -> f32 {
    return value / (1.0 + value);
}

/// Returns `value` tone mapped with the Reinhard operator, $`x / (1 + x)`$.
///
/// Maps red, green, and blue separately.
///
/// `0` maps to `0`, `1` to `0.5`, and larger values approach `1` without
/// reaching it, up to rounding. To make a chosen value map to `1`, use
/// [`tone_map_reinhard_extended`].
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `1e-6`.
///
/// @family tone_map_reinhard
/// @variant type=vec3f
@must_use public fn tone_map_reinhard_vec3f(value: vec3f) -> vec3f {
    return value / (1.0 + value);
}

/// Returns `value` tone mapped with the Reinhard operator, $`x / (1 + x)`$.
///
/// Maps red, green, and blue separately.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// `0` maps to `0`, `1` to `0.5`, and larger values approach `1` without
/// reaching it, up to rounding. To make a chosen value map to `1`, use
/// [`tone_map_reinhard_extended`].
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `1e-6`.
///
/// @family tone_map_reinhard
/// @variant type=vec4f
@must_use public fn tone_map_reinhard_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_reinhard_vec3f(value.rgb), value.a);
}

/// Returns `value` tone mapped with the extended Reinhard operator, which
/// maps `white` to `1`.
///
/// The curve is
///
/// ```math
/// \frac{x \left(1 + x / white^2\right)}{1 + x}
/// ```
///
/// `0` maps to `0` and `white` maps to `1`. The result is not clamped: values
/// above `white` map above `1`. Set `white` to the brightest value you want
/// shown as full brightness. As `white` grows, the curve approaches
/// [`tone_map_reinhard`].
///
/// Requires nonnegative inputs and a positive `white`. Each input divided by
/// `white * white` must be within the finite `f32` range. Any `white` of at
/// least 2^-30 meets that for every supported input.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_reinhard_extended
/// @variant type=f32
@must_use public fn tone_map_reinhard_extended_f32(value: f32, white: f32) -> f32 {
    // Apply plain Reinhard first, which is at most `1`, so the product with
    // the white-point factor cannot overflow before the result does.
    return value / (1.0 + value) * (1.0 + value / (white * white));
}

/// Returns `value` tone mapped with the extended Reinhard operator, which
/// maps `white` to `1`.
///
/// Maps red, green, and blue separately.
///
/// The curve is
///
/// ```math
/// \frac{x \left(1 + x / white^2\right)}{1 + x}
/// ```
///
/// `0` maps to `0` and `white` maps to `1`. The result is not clamped: values
/// above `white` map above `1`. Set `white` to the brightest value you want
/// shown as full brightness. As `white` grows, the curve approaches
/// [`tone_map_reinhard`].
///
/// Requires nonnegative inputs and a positive `white`. Each input divided by
/// `white * white` must be within the finite `f32` range. Any `white` of at
/// least 2^-30 meets that for every supported input.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_reinhard_extended
/// @variant type=vec3f
@must_use public fn tone_map_reinhard_extended_vec3f(value: vec3f, white: f32) -> vec3f {
    // Apply plain Reinhard first, which is at most `1`, so the product with
    // the white-point factor cannot overflow before the result does.
    return value / (1.0 + value) * (1.0 + value / (white * white));
}

/// Returns `value` tone mapped with the extended Reinhard operator, which
/// maps `white` to `1`.
///
/// Maps red, green, and blue separately.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// The curve is
///
/// ```math
/// \frac{x \left(1 + x / white^2\right)}{1 + x}
/// ```
///
/// `0` maps to `0` and `white` maps to `1`. The result is not clamped: values
/// above `white` map above `1`. Set `white` to the brightest value you want
/// shown as full brightness. As `white` grows, the curve approaches
/// [`tone_map_reinhard`].
///
/// Requires nonnegative inputs and a positive `white`. Each input divided by
/// `white * white` must be within the finite `f32` range. Any `white` of at
/// least 2^-30 meets that for every supported input.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_reinhard_extended
/// @variant type=vec4f
@must_use public fn tone_map_reinhard_extended_vec4f(value: vec4f, white: f32) -> vec4f {
    return vec4f(tone_map_reinhard_extended_vec3f(value.rgb, white), value.a);
}

/// Returns `value` scaled so that its luminance is tone mapped with the
/// Reinhard operator, keeping its hue and saturation.
///
/// The colour is divided by $`1 + L`$, where $`L`$ is its relative luminance,
/// as [`luminance`](nibe_gpu::colour::luminance::luminance) from
/// `colour::luminance` measures it. The luminance of the result is
/// $`L / (1 + L)`$. A grey maps like [`tone_map_reinhard`]; a
/// saturated colour can keep components above `1`. A pure blue of `10` gives
/// a blue component of about `5.8`. Black maps to black.
///
/// Requires nonnegative components.
///
/// Each component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `1e-6`.
///
/// @family tone_map_reinhard_luminance
/// @variant type=vec3f
@must_use public fn tone_map_reinhard_luminance_vec3f(value: vec3f) -> vec3f {
    return value / (1.0 + luminance_vec3f(value));
}

/// Returns `value` scaled so that its luminance is tone mapped with the
/// Reinhard operator, keeping its hue and saturation.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// The colour is divided by $`1 + L`$, where $`L`$ is its relative luminance,
/// as [`luminance`](nibe_gpu::colour::luminance::luminance) from
/// `colour::luminance` measures it. The luminance of the result is
/// $`L / (1 + L)`$. A grey maps like [`tone_map_reinhard`]; a
/// saturated colour can keep components above `1`. A pure blue of `10` gives
/// a blue component of about `5.8`. Black maps to black.
///
/// Requires nonnegative components.
///
/// Each component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `1e-6`.
///
/// @family tone_map_reinhard_luminance
/// @variant type=vec4f
@must_use public fn tone_map_reinhard_luminance_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_reinhard_luminance_vec3f(value.rgb), value.a);
}

/// Returns `value` scaled so that its luminance is tone mapped with the
/// extended Reinhard operator, keeping its hue and saturation.
///
/// The colour is multiplied by
///
/// ```math
/// \frac{1 + L / white^2}{1 + L}
/// ```
///
/// where $`L`$ is its relative luminance, as
/// [`luminance`](nibe_gpu::colour::luminance::luminance) from
/// `colour::luminance` measures it. A colour whose luminance is `white` gets
/// luminance `1`; a grey of `white` maps to `1` in every component. The
/// result is not clamped: brighter colours, and saturated colours below
/// `white`, can have components above `1`. Black maps to black.
///
/// Requires nonnegative components and a positive `white`. The luminance
/// divided by `white * white`, and the result, must be within the finite
/// `f32` range. Any `white` of at least 2^-30 meets that for every supported
/// input.
///
/// Each component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `2e-6`.
///
/// @family tone_map_reinhard_extended_luminance
/// @variant type=vec3f
@must_use public fn tone_map_reinhard_extended_luminance_vec3f(value: vec3f, white: f32) -> vec3f {
    // The scale is finite at zero luminance, so black needs no special case.
    let level = luminance_vec3f(value);
    return value * ((1.0 + level / (white * white)) / (1.0 + level));
}

/// Returns `value` scaled so that its luminance is tone mapped with the
/// extended Reinhard operator, keeping its hue and saturation.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// The colour is multiplied by
///
/// ```math
/// \frac{1 + L / white^2}{1 + L}
/// ```
///
/// where $`L`$ is its relative luminance, as
/// [`luminance`](nibe_gpu::colour::luminance::luminance) from
/// `colour::luminance` measures it. A colour whose luminance is `white` gets
/// luminance `1`; a grey of `white` maps to `1` in every component. The
/// result is not clamped: brighter colours, and saturated colours below
/// `white`, can have components above `1`. Black maps to black.
///
/// Requires nonnegative components and a positive `white`. The luminance
/// divided by `white * white`, and the result, must be within the finite
/// `f32` range. Any `white` of at least 2^-30 meets that for every supported
/// input.
///
/// Each component of the result whose magnitude is at least 2^-126 (a normal
/// `f32`) has a relative error of at most `2e-6`.
///
/// @family tone_map_reinhard_extended_luminance
/// @variant type=vec4f
@must_use public fn tone_map_reinhard_extended_luminance_vec4f(value: vec4f, white: f32) -> vec4f {
    return vec4f(tone_map_reinhard_extended_luminance_vec3f(value.rgb, white), value.a);
}

/// Returns `value` tone mapped with Krzysztof Narkowicz's rational fit of the
/// ACES filmic curve.
///
/// The curve is
///
/// ```math
/// \operatorname{saturate}\left(\frac{x (2.51 x + 0.03)}{x (2.43 x + 0.59) + 0.14}\right)
/// ```
///
/// It darkens the shadows slightly, rises steeply through the mid-tones, and
/// reaches `1` at an input of about `7.24`; larger inputs return `1`. `0`
/// maps to `0` and `1` to about `0.804`.
///
/// It is a fit to the ACES reference rendering and output transforms, with a
/// maximum fit error of `0.0138` as published, and with the input already
/// brightened so that `1` maps to about `0.8`. Multiply the input by `0.6`
/// first to match the exposure of the original ACES curve. It maps each channel on its own, with no change of colour
/// space, so bright saturated colours come out more saturated than in a
/// colour-managed ACES pipeline.
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_aces_narkowicz
/// @variant type=f32
@must_use public fn tone_map_aces_narkowicz_f32(value: f32) -> f32 {
    // Coefficients from Krzysztof Narkowicz's 2016 blog post "ACES Filmic
    // Tone Mapping Curve". The code here is Nibe's own.
    return saturate(value * (2.51 * value + 0.03) / (value * (2.43 * value + 0.59) + 0.14));
}

/// Returns `value` tone mapped with Krzysztof Narkowicz's rational fit of the
/// ACES filmic curve.
///
/// Maps red, green, and blue separately.
///
/// The curve is
///
/// ```math
/// \operatorname{saturate}\left(\frac{x (2.51 x + 0.03)}{x (2.43 x + 0.59) + 0.14}\right)
/// ```
///
/// It darkens the shadows slightly, rises steeply through the mid-tones, and
/// reaches `1` at an input of about `7.24`; larger inputs return `1`. `0`
/// maps to `0` and `1` to about `0.804`.
///
/// It is a fit to the ACES reference rendering and output transforms, with a
/// maximum fit error of `0.0138` as published, and with the input already
/// brightened so that `1` maps to about `0.8`. Multiply the input by `0.6`
/// first to match the exposure of the original ACES curve. It maps each channel on its own, with no change of colour
/// space, so bright saturated colours come out more saturated than in a
/// colour-managed ACES pipeline.
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_aces_narkowicz
/// @variant type=vec3f
@must_use public fn tone_map_aces_narkowicz_vec3f(value: vec3f) -> vec3f {
    // Coefficients from Krzysztof Narkowicz's 2016 blog post "ACES Filmic
    // Tone Mapping Curve". The code here is Nibe's own.
    return saturate(value * (2.51 * value + 0.03) / (value * (2.43 * value + 0.59) + 0.14));
}

/// Returns `value` tone mapped with Krzysztof Narkowicz's rational fit of the
/// ACES filmic curve.
///
/// Maps red, green, and blue separately.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// The curve is
///
/// ```math
/// \operatorname{saturate}\left(\frac{x (2.51 x + 0.03)}{x (2.43 x + 0.59) + 0.14}\right)
/// ```
///
/// It darkens the shadows slightly, rises steeply through the mid-tones, and
/// reaches `1` at an input of about `7.24`; larger inputs return `1`. `0`
/// maps to `0` and `1` to about `0.804`.
///
/// It is a fit to the ACES reference rendering and output transforms, with a
/// maximum fit error of `0.0138` as published, and with the input already
/// brightened so that `1` maps to about `0.8`. Multiply the input by `0.6`
/// first to match the exposure of the original ACES curve. It maps each channel on its own, with no change of colour
/// space, so bright saturated colours come out more saturated than in a
/// colour-managed ACES pipeline.
///
/// Requires nonnegative inputs.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `2e-6`.
///
/// @family tone_map_aces_narkowicz
/// @variant type=vec4f
@must_use public fn tone_map_aces_narkowicz_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_aces_narkowicz_vec3f(value.rgb), value.a);
}

/// Returns `value` tone mapped with John Hable's filmic curve, scaled so
/// that `white` maps to `1`.
///
/// The curve, with $`A = 0.15`$, $`B = 0.5`$, $`C = 0.1`$, $`D = 0.2`$,
/// $`E = 0.02`$ and $`F = 0.3`$, is
///
/// ```math
/// f(x) = \frac{x (A x + C B) + D E}{x (A x + B) + D F} - \frac{E}{F}
/// ```
///
/// The result is $`f(value) / f(white)`$. `0` maps to `0` and `white` maps
/// to `1`. The result is not clamped: values above `white` map above `1`,
/// approaching $`(1 - E / F) / f(white)`$. The curve was designed with a
/// `white` of `11.2`, where that limit is about `1.29` and an input of `1`
/// maps to about `0.304`. That curve is darker than Reinhard, so callers
/// usually scale the colour up by an exposure first; Hable's original use
/// scaled it by `2`.
///
/// Requires nonnegative inputs and a positive `white`.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `4e-6`.
///
/// @family tone_map_hable
/// @variant type=f32
@must_use public fn tone_map_hable_f32(value: f32, white: f32) -> f32 {
    return hable_curve_f32(value) / hable_curve_f32(white);
}

/// Returns `value` tone mapped with John Hable's filmic curve, scaled so
/// that `white` maps to `1`.
///
/// Maps red, green, and blue separately.
///
/// The curve, with $`A = 0.15`$, $`B = 0.5`$, $`C = 0.1`$, $`D = 0.2`$,
/// $`E = 0.02`$ and $`F = 0.3`$, is
///
/// ```math
/// f(x) = \frac{x (A x + C B) + D E}{x (A x + B) + D F} - \frac{E}{F}
/// ```
///
/// The result is $`f(value) / f(white)`$. `0` maps to `0` and `white` maps
/// to `1`. The result is not clamped: values above `white` map above `1`,
/// approaching $`(1 - E / F) / f(white)`$. The curve was designed with a
/// `white` of `11.2`, where that limit is about `1.29` and an input of `1`
/// maps to about `0.304`. That curve is darker than Reinhard, so callers
/// usually scale the colour up by an exposure first; Hable's original use
/// scaled it by `2`.
///
/// Requires nonnegative inputs and a positive `white`.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `4e-6`.
///
/// @family tone_map_hable
/// @variant type=vec3f
@must_use public fn tone_map_hable_vec3f(value: vec3f, white: f32) -> vec3f {
    return hable_curve_vec3f(value) / hable_curve_f32(white);
}

/// Returns `value` tone mapped with John Hable's filmic curve, scaled so
/// that `white` maps to `1`.
///
/// Maps red, green, and blue separately.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// The curve, with $`A = 0.15`$, $`B = 0.5`$, $`C = 0.1`$, $`D = 0.2`$,
/// $`E = 0.02`$ and $`F = 0.3`$, is
///
/// ```math
/// f(x) = \frac{x (A x + C B) + D E}{x (A x + B) + D F} - \frac{E}{F}
/// ```
///
/// The result is $`f(value) / f(white)`$. `0` maps to `0` and `white` maps
/// to `1`. The result is not clamped: values above `white` map above `1`,
/// approaching $`(1 - E / F) / f(white)`$. The curve was designed with a
/// `white` of `11.2`, where that limit is about `1.29` and an input of `1`
/// maps to about `0.304`. That curve is darker than Reinhard, so callers
/// usually scale the colour up by an exposure first; Hable's original use
/// scaled it by `2`.
///
/// Requires nonnegative inputs and a positive `white`.
///
/// Each mapped value whose magnitude is at least 2^-126 (a normal `f32`) has
/// a relative error of at most `4e-6`.
///
/// @family tone_map_hable
/// @variant type=vec4f
@must_use public fn tone_map_hable_vec4f(value: vec4f, white: f32) -> vec4f {
    return vec4f(tone_map_hable_vec3f(value.rgb, white), value.a);
}

/// Returns `value` tone mapped with the exponential curve, $`1 - e^{-x}`$.
///
/// `0` maps to `0`, `1` to about `0.632`, and larger values approach `1`,
/// which inputs above about `17.3` reach after rounding. It starts with slope
/// `1`, like [`tone_map_reinhard`], but compresses highlights sooner.
///
/// Requires nonnegative inputs.
///
/// Each mapped value has an absolute error of at most `1e-6`, so `0` can map
/// to a small value of either sign, and results near `0` have a larger
/// relative error.
///
/// @family tone_map_exponential
/// @variant type=f32
@must_use public fn tone_map_exponential_f32(value: f32) -> f32 {
    return 1.0 - exp(-value);
}

/// Returns `value` tone mapped with the exponential curve, $`1 - e^{-x}`$.
///
/// Maps red, green, and blue separately.
///
/// `0` maps to `0`, `1` to about `0.632`, and larger values approach `1`,
/// which inputs above about `17.3` reach after rounding. It starts with slope
/// `1`, like [`tone_map_reinhard`], but compresses highlights sooner.
///
/// Requires nonnegative inputs.
///
/// Each mapped value has an absolute error of at most `1e-6`, so `0` can map
/// to a small value of either sign, and results near `0` have a larger
/// relative error.
///
/// @family tone_map_exponential
/// @variant type=vec3f
@must_use public fn tone_map_exponential_vec3f(value: vec3f) -> vec3f {
    return 1.0 - exp(-value);
}

/// Returns `value` tone mapped with the exponential curve, $`1 - e^{-x}`$.
///
/// Maps red, green, and blue separately.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// `0` maps to `0`, `1` to about `0.632`, and larger values approach `1`,
/// which inputs above about `17.3` reach after rounding. It starts with slope
/// `1`, like [`tone_map_reinhard`], but compresses highlights sooner.
///
/// Requires nonnegative inputs.
///
/// Each mapped value has an absolute error of at most `1e-6`, so `0` can map
/// to a small value of either sign, and results near `0` have a larger
/// relative error.
///
/// @family tone_map_exponential
/// @variant type=vec4f
@must_use public fn tone_map_exponential_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_exponential_vec3f(value.rgb), value.a);
}
