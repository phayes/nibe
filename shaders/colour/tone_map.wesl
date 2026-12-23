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
//! - [`tone_map_aces_hill`] is another fit of the ACES filmic curve. It also
//!   models how ACES mixes the channels.
//! - [`tone_map_hable`] is John Hable's filmic curve, scaled so that a white
//!   point maps to `1`.
//! - [`tone_map_exponential`] returns $`1 - e^{-x}`$, which approaches `1`
//!   faster than Reinhard.
//! - [`tone_map_agx`] is AgX, a filmic operator with lower contrast than the
//!   ACES fits. [`tone_map_agx_look`] adds contrast, saturation and tint
//!   controls.
//!
//! They also differ in how they treat the channels:
//!
//! | Operator | Channels | Result in [0, 1] | Input primaries |
//! | --- | --- | --- | --- |
//! | [`tone_map_reinhard`] | separate | yes | any |
//! | [`tone_map_reinhard_extended`] | separate | for inputs up to `white` | any |
//! | [`tone_map_reinhard_luminance`] | scaled together | no | sRGB |
//! | [`tone_map_reinhard_extended_luminance`] | scaled together | no | sRGB |
//! | [`tone_map_aces_narkowicz`] | separate | clamped | any |
//! | [`tone_map_aces_hill`] | mixed | clamped | sRGB |
//! | [`tone_map_hable`] | separate | for inputs up to `white` | any |
//! | [`tone_map_exponential`] | separate | yes, within rounding | any |
//! | [`tone_map_agx`] | mixed | clamped | sRGB |
//! | [`tone_map_agx_look`] | mixed | clamped | sRGB |
//!
//! Bright saturated colours shift toward white when the channels are separate
//! or mixed, and keep their hue when scaled together. sRGB primaries are the
//! same as Rec. 709's. Where the table doesn't promise [0, 1], apply `saturate`
//! to the result if you need that range.
//!
//! Every function returns linear light, never display-encoded colour. The
//! `vec4f` variants return alpha unchanged.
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

import nibe_gpu::colour::luminance::luminance;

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

// The constants of `tone_map_aces_hill` and `tone_map_agx`, and the steps that
// use them, are adapted from two MIT-licensed sources:
//
// - `ACES.hlsl` in https://github.com/TheRealMJP/BakingLab, which credits
//   Stephen Hill with the fit and the original code.
// - "Minimal AgX Implementation" by Benjamin Wrensch,
//   https://iolite-engine.com/blog_posts/minimal_agx_implementation, which
//   takes its values from Troy Sobotka's AgX.
//
// Their licence notices read:
//
//   Copyright (c) 2016 MJP
//   Copyright (c) 2024 Missing Deadlines (Benjamin Wrensch)
//
//   Permission is hereby granted, free of charge, to any person obtaining a copy
//   of this software and associated documentation files (the "Software"), to deal
//   in the Software without restriction, including without limitation the rights
//   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//   copies of the Software, and to permit persons to whom the Software is
//   furnished to do so, subject to the following conditions:
//
//   The above copyright notice and this permission notice shall be included in
//   all copies or substantial portions of the Software.
//
//   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
//   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
//   SOFTWARE.
//
// Differences from the AgX source:
// - Negative inputs, the curve and the final colour are clamped, so no negative
//   number is raised to a power.
// - The documented Golden look has a saturation of 1.3, as in Sobotka's
//   configuration. The source has 0.8.

// Linear sRGB to the ACES AP1 primaries, with the RRT's desaturation. Matrices
// here list columns, so they look transposed beside `ACES.hlsl`.
const aces_hill_input = mat3x3f(
        vec3f(0.59719, 0.07600, 0.02840),
        vec3f(0.35458, 0.90834, 0.13383),
        vec3f(0.04823, 0.01566, 0.83777),
    );

// The ODT's desaturation, then AP1 back to linear sRGB.
const aces_hill_output = mat3x3f(
        vec3f(1.60475, -0.10208, -0.00327),
        vec3f(-0.53108, 1.10813, -0.07276),
        vec3f(-0.07367, -0.00605, 1.07602),
    );

// Linear sRGB to AgX's wider working primaries.
const agx_input = mat3x3f(
        vec3f(0.842479062253094, 0.0423282422610123, 0.0423756549057051),
        vec3f(0.0784335999999992, 0.878468636469772, 0.0784336),
        vec3f(0.0792237451477643, 0.0791661274605434, 0.879142973793104),
    );

// The published inverse of `agx_input`.
const agx_output = mat3x3f(
        vec3f(1.19687900512017, -0.0528968517574562, -0.0529716355144438),
        vec3f(-0.0980208811401368, 1.15190312990417, -0.0980434501171241),
        vec3f(-0.0990297440797205, -0.0989611768448433, 1.15107367264116),
    );

// AgX's exposure range as log2 of linear light: 10 stops below and 6.5 stops
// above a middle grey of 0.18.
const agx_min_ev = -12.47393;
const agx_max_ev = 4.026069;

// 2^-126, the smallest positive normal `f32`.
const min_normal = 1.1754943508222875e-38;

// Raises each component of `base` to the matching positive `exponent`. A base
// of zero or less gives exactly `0`.
fn pow_or_zero(base: vec3f, exponent: vec3f) -> vec3f {
    // The floor keeps `pow` away from zero, where WGSL leaves its accuracy
    // unspecified.
    let raised = pow(max(base, vec3f(min_normal)), exponent);
    return select(raised, vec3f(0.0), base <= vec3f(0.0));
}

// Returns linear sRGB `value` as AgX's display-encoded colour, in its own
// primaries and at least `0`. Negative components of `value` count as `0`.
fn agx_curve(value: vec3f) -> vec3f {
    // Place each channel in the exposure range. The floor is far below the
    // range and avoids the logarithm of zero.
    let mixed = agx_input * max(value, vec3f(0.0));
    let exposure = log2(max(mixed, vec3f(1e-10)));
    let x = saturate((exposure - agx_min_ev) / (agx_max_ev - agx_min_ev));

    // Evaluate the contrast curve, a sixth-order fit that dips to -0.00232 at
    // zero.
    let high = ((15.5 * x - 40.14) * x + 31.96) * x - 6.868;
    return max(((high * x + 0.4298) * x + 0.1191) * x - 0.00232, vec3f(0.0));
}

// Returns linear sRGB in [0, 1] for `encoded`, a colour in the form that
// `agx_curve` returns. AgX encodes for a display with a gamma of 2.2.
fn agx_to_linear(encoded: vec3f) -> vec3f {
    return pow_or_zero(saturate(agx_output * encoded), vec3f(2.2));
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
    return value / (1.0 + luminance(value));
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
    let level = luminance(value);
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

/// Returns `value` tone mapped with Stephen Hill's fit of the ACES filmic
/// look, which desaturates bright colours as ACES does.
///
/// ACES is the film industry's standard colour pipeline. This fit covers its
/// reference rendering transform (RRT) and its output transform (ODT) for
/// standard displays. It mixes the channels before and after its curve, so
/// each result depends on all three.
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// A grey of `1` maps to about `0.619`, and greys above about `25.7` map to
/// `1`. Greys below about `0.0032` map to `0`, so the darkest shadows are
/// lost.
///
/// The result is darker than [`tone_map_aces_narkowicz`], which brightens its
/// input. Dividing the input by `0.6` first brings them closer: the result is
/// then about 20% darker for a grey of `0.18` and 5% darker for a grey of `1`.
///
/// Requires nonnegative components.
///
/// Each component has an absolute error of at most `2e-6` from the published
/// fit.
///
/// @family tone_map_aces_hill
/// @variant type=vec3f
@must_use public fn tone_map_aces_hill_vec3f(value: vec3f) -> vec3f {
    // Convert to the ACES working space.
    let v = aces_hill_input * value;

    // Apply the fitted curve to each channel.
    let numerator = v * (v + 0.0245786) - 0.000090537;
    let denominator = v * (0.983729 * v + 0.4329510) + 0.238081;

    // Convert back to linear sRGB.
    return saturate(aces_hill_output * (numerator / denominator));
}

/// Returns `value` tone mapped with Stephen Hill's fit of the ACES filmic
/// look, which desaturates bright colours as ACES does.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// ACES is the film industry's standard colour pipeline. This fit covers its
/// reference rendering transform (RRT) and its output transform (ODT) for
/// standard displays. It mixes the channels before and after its curve, so
/// each result depends on all three.
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// A grey of `1` maps to about `0.619`, and greys above about `25.7` map to
/// `1`. Greys below about `0.0032` map to `0`, so the darkest shadows are
/// lost.
///
/// The result is darker than [`tone_map_aces_narkowicz`], which brightens its
/// input. Dividing the input by `0.6` first brings them closer: the result is
/// then about 20% darker for a grey of `0.18` and 5% darker for a grey of `1`.
///
/// Requires nonnegative components.
///
/// Each component has an absolute error of at most `2e-6` from the published
/// fit.
///
/// @family tone_map_aces_hill
/// @variant type=vec4f
@must_use public fn tone_map_aces_hill_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_aces_hill_vec3f(value.rgb), value.a);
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

/// Returns `value` tone mapped with AgX, a low-contrast filmic operator that
/// fades bright saturated colours smoothly toward white.
///
/// Use [`tone_map_agx_look`] for more contrast or saturation.
///
/// AgX has several versions that give different colours. This one is Benjamin
/// Wrensch's minimal AgX, a fit of Troy Sobotka's original. It undoes the
/// original's channel mixing after the curve, which makes colours more
/// saturated. Blender's AgX, which several game engines follow, uses other
/// matrices, based on Rec. 2020 primaries.
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode). Some other AgX
/// code returns display-encoded colours instead.
///
/// The curve covers 10 stops below and 6.5 stops above a middle grey of
/// `0.18`, which maps to about `0.215`. A grey of `1` maps to about `0.59`,
/// and greys above about `16.3` all map to about `0.997`, just short of
/// white. Black maps to `0`, as do greys below about `0.0002`. Greys come
/// out with channels up to `0.0006` apart.
///
/// Negative components are treated as `0`.
///
/// Each component has an absolute error of at most `5e-5` from the published
/// approximation.
///
/// @family tone_map_agx
/// @variant type=vec3f
@must_use public fn tone_map_agx_vec3f(value: vec3f) -> vec3f {
    return agx_to_linear(agx_curve(value));
}

/// Returns `value` tone mapped with AgX, a low-contrast filmic operator that
/// fades bright saturated colours smoothly toward white.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// Use [`tone_map_agx_look`] for more contrast or saturation.
///
/// AgX has several versions that give different colours. This one is Benjamin
/// Wrensch's minimal AgX, a fit of Troy Sobotka's original. It undoes the
/// original's channel mixing after the curve, which makes colours more
/// saturated. Blender's AgX, which several game engines follow, uses other
/// matrices, based on Rec. 2020 primaries.
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode). Some other AgX
/// code returns display-encoded colours instead.
///
/// The curve covers 10 stops below and 6.5 stops above a middle grey of
/// `0.18`, which maps to about `0.215`. A grey of `1` maps to about `0.59`,
/// and greys above about `16.3` all map to about `0.997`, just short of
/// white. Black maps to `0`, as do greys below about `0.0002`. Greys come
/// out with channels up to `0.0006` apart.
///
/// Negative components are treated as `0`.
///
/// Each component has an absolute error of at most `5e-5` from the published
/// approximation.
///
/// @family tone_map_agx
/// @variant type=vec4f
@must_use public fn tone_map_agx_vec4f(value: vec4f) -> vec4f {
    return vec4f(tone_map_agx_vec3f(value.rgb), value.a);
}

/// Returns `value` tone mapped with AgX and graded with a look: a
/// `slope`, `power` and `saturation` that adjust its colour and contrast.
///
/// AgX applies a look partway through, to its display-encoded colours, so
/// grading the result of [`tone_map_agx`] is not equivalent.
///
/// - `slope` multiplies each channel. Values above `1` brighten it.
/// - `power` is then the exponent of each channel. Values above `1` darken
///   the mid-tones and add contrast.
/// - `saturation` then scales each channel's distance from the colour's luma.
///   `0` gives grey and values above `1` give stronger colours.
///
/// These are the steps of the ASC CDL, a standard for exchanging colour
/// grades, without its offset. With all three at `1`, the result matches
/// [`tone_map_agx`] within the error bounds.
///
/// Troy Sobotka's original AgX defines two looks. They come out more saturated
/// here, because [`tone_map_agx`] undoes the original's channel mixing:
///
/// | Look | `slope` | `power` | `saturation` |
/// | --- | --- | --- | --- |
/// | Punchy | `vec3f(1.0)` | `vec3f(1.35)` | `1.4` |
/// | Golden | `vec3f(1.0, 0.9, 0.5)` | `vec3f(0.8)` | `1.3` |
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// Negative components of `value` are treated as `0`. Requires nonnegative
/// components in `slope`, positive components in `power`, and a nonnegative
/// `saturation`. In each channel, $`slope^{power}`$ must be at most 2^60, or
/// the result can overflow. A `slope` of at most `1` always meets that.
///
/// For `slope` and `saturation` up to `2` and `power` from `0.5` to `2`, each
/// component has an absolute error of at most `5e-4`.
///
/// @family tone_map_agx_look
/// @variant type=vec3f
@must_use
public fn tone_map_agx_look_vec3f(
    value: vec3f,
    slope: vec3f,
    power: vec3f,
    saturation: f32,
) -> vec3f {
    let graded = pow_or_zero(agx_curve(value) * slope, power);

    // Measure luma after the power, as the ASC CDL defines, so that
    // `saturation` leaves greys unchanged.
    let luma = luminance(graded);
    return agx_to_linear(luma + saturation * (graded - luma));
}

/// Returns `value` tone mapped with AgX and graded with a look: a
/// `slope`, `power` and `saturation` that adjust its colour and contrast.
///
/// Returns alpha unchanged, whatever its value. The requirements and error
/// bound below apply to red, green, and blue.
///
/// AgX applies a look partway through, to its display-encoded colours, so
/// grading the result of [`tone_map_agx`] is not equivalent.
///
/// - `slope` multiplies each channel. Values above `1` brighten it.
/// - `power` is then the exponent of each channel. Values above `1` darken
///   the mid-tones and add contrast.
/// - `saturation` then scales each channel's distance from the colour's luma.
///   `0` gives grey and values above `1` give stronger colours.
///
/// These are the steps of the ASC CDL, a standard for exchanging colour
/// grades, without its offset. With all three at `1`, the result matches
/// [`tone_map_agx`] within the error bounds.
///
/// Troy Sobotka's original AgX defines two looks. They come out more saturated
/// here, because [`tone_map_agx`] undoes the original's channel mixing:
///
/// | Look | `slope` | `power` | `saturation` |
/// | --- | --- | --- | --- |
/// | Punchy | `vec3f(1.0)` | `vec3f(1.35)` | `1.4` |
/// | Golden | `vec3f(1.0, 0.9, 0.5)` | `vec3f(0.8)` | `1.3` |
///
/// Takes and returns linear-light colours with sRGB (Rec. 709) primaries. The
/// result is clamped to [0, 1] and is not display-encoded: pass it to
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// Negative components of `value` are treated as `0`. Requires nonnegative
/// components in `slope`, positive components in `power`, and a nonnegative
/// `saturation`. In each channel, $`slope^{power}`$ must be at most 2^60, or
/// the result can overflow. A `slope` of at most `1` always meets that.
///
/// For `slope` and `saturation` up to `2` and `power` from `0.5` to `2`, each
/// component has an absolute error of at most `5e-4`.
///
/// @family tone_map_agx_look
/// @variant type=vec4f
@must_use
public fn tone_map_agx_look_vec4f(
    value: vec4f,
    slope: vec3f,
    power: vec3f,
    saturation: f32,
) -> vec4f {
    return vec4f(tone_map_agx_look_vec3f(value.rgb, slope, power, saturation), value.a);
}
