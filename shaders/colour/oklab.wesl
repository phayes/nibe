// Generated from src/shaders/colour/oklab.wesl.j2. Do not edit.
//! Convert between linear-light sRGB and Oklab to blend and compare colours,
//! or use OKLCh to adjust lightness, chroma, and hue separately.
//!
//! Equal steps in Oklab look about equally different. Blending along a
//! straight line in Oklab gives more even changes in perceived lightness
//! and helps avoid the shifts in hue you can get when blending in RGB.
//!
//! An Oklab colour is a `vec3f` holding `L`, `a`, and `b`, in that order.
//!
//! - `L` is perceived lightness, from 0 for black to 1 for white.
//! - Negative `a` points towards green and positive `a` towards red.
//! - Negative `b` points towards blue and positive `b` towards yellow.
//!
//! Greys have `a` and `b` of 0. Among the colours sRGB can display (its
//! gamut), `a` ranges from about -0.23 to 0.28 and `b` from about -0.31
//! to 0.20. Use `distance` on two Oklab `vec3f` values to estimate
//! how different the colours look.
//!
//! OKLCh describes the same colour as a `vec3f` holding lightness, chroma,
//! and hue, in that order.
//!
//! - Lightness is the same `L` as in Oklab.
//! - Chroma is the length of `(a, b)`, the colour's distance from grey.
//!   It runs from 0 for greys to about 0.32 in the sRGB gamut.
//! - Hue is the direction of `(a, b)`, measured in turns as in
//!   `colour::hsl_hsv`. Hue 0 points along positive `a` and 0.25 along
//!   positive `b`. In sRGB, red has hue about 0.08, green 0.40, and blue
//!   0.73. Multiply by 360 to get the angle in degrees used in CSS.
//!
//! Use linear-light RGB with the sRGB (Rec. 709) primaries and D65 white.
//! For sRGB-encoded colours, call
//! [`srgb_decode`](nibe_gpu::colour::transfer::srgb_decode) before converting
//! to Oklab and [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode)
//! after converting back to linear light.
//!
//! The `vec4f` variants pass alpha, the fourth component, through unchanged.
//!
//! This example blends two linear-light sRGB colours in Oklab. A `t` of
//! 0.5 gives the colour halfway between them in Oklab.
//!
//! ```wesl
//! import nibe_gpu::colour::oklab::{
//!     linear_srgb_to_oklab_vec3f,
//!     oklab_to_linear_srgb_vec3f,
//! };
//!
//! fn mix_oklab(first: vec3f, second: vec3f, t: f32) -> vec3f {
//!     let start = linear_srgb_to_oklab_vec3f(first);
//!     let end = linear_srgb_to_oklab_vec3f(second);
//!     return oklab_to_linear_srgb_vec3f(mix(start, end, t));
//! }
//! ```
//!
//! To follow the shorter arc around the colour wheel, convert to OKLCh
//! and blend the hues with [`mix_hue`](nibe_gpu::colour::hsl_hsv::mix_hue).

import nibe_gpu::math::complex::complex_arg;
import nibe_gpu::math::consts::{below_pi_f32, frac_1_tau};

// The coefficients come from Björn Ottosson's published Oklab matrices.
// The RGB matrix rows sum to 1 and the Oklab rows to 1, 0, and 0, within
// 4e-8. This lets us use one component as a starting point and add weighted
// differences from it.
//
// Subtract equal components first and the difference is exactly zero.
// If we weight them first, the compiler can fuse one multiplication with
// the subtraction. Only the other product rounds before the subtraction,
// so equal components can leave a small error.

// Use 2^-126, the smallest positive normal `f32`, as the floor for `pow`.
const min_normal = 1.1754943508222875e-38;

// Takes the cube root of each component, preserving its sign. Zero stays
// zero. WGSL does not guarantee that `pow` gives equal results for equal
// inputs.
fn signed_cbrt(value: vec3f) -> vec3f {
    // Take the root of the magnitude since WGSL leaves `pow` undefined for
    // negative bases. The floor avoids zero, where accuracy is unspecified.
    // Multiplying by `sign(value)` restores negative signs and zeros.
    let magnitude = max(abs(value), vec3f(min_normal));
    return sign(value) * pow(magnitude, vec3f(1.0 / 3.0));
}

/// Returns the Oklab components `L`, `a`, and `b` of the linear-light sRGB
/// colour `rgb`.
///
/// If `rgb` is sRGB-encoded, convert it to linear light first with
/// [`srgb_decode`](nibe_gpu::colour::transfer::srgb_decode).
///
/// Black gives exactly zero. For greys (equal red, green, and blue), `a`
/// and `b` are exactly 0. For white, `vec3f(1.0)`, `L` is 1 only within the
/// error bound below. Greys brighter than white have an exact `L` above 1.
/// For a grey barely brighter than white, `L` can round to 1 or just below.
///
/// Let `c` be the cube root of the largest absolute RGB component. For
/// nonnegative RGB components, each Oklab component is within `5e-5 * c`
/// of its exact value. This allows for the error WGSL permits in `pow`.
/// The bound scales with the colour, so dark colours keep their relative
/// accuracy.
///
/// Colours outside the sRGB gamut can have negative RGB components. The
/// same conversion applies, with each cube root keeping its input's sign.
/// Each Oklab component is then within `0.03 * c` of its exact value.
/// The error can approach this bound when a cube root's input is near
/// zero, where a small change in the input makes a large change in the
/// root. Elsewhere the error stays close to the bound for nonnegative RGB.
///
/// Use [`oklab_to_linear_srgb`] to convert back to linear light.
///
/// @family linear_srgb_to_oklab
/// @variant type=vec3f
@must_use public fn linear_srgb_to_oklab_vec3f(rgb: vec3f) -> vec3f {
    // Compute the three responses that model the eye's cones. Start with
    // green and add the weighted differences of red and blue from green.
    let from_red = vec3f(0.4122214708, 0.2119034982, 0.0883024619);
    let from_blue = vec3f(0.0514459929, 0.1073969566, 0.6299787005);
    let lms = rgb.g + (rgb.r - rgb.g) * from_red + (rgb.b - rgb.g) * from_blue;

    // Use the middle cube root as the lightness of a grey. Differences
    // from that root adjust the lightness and supply `a` and `b`.
    let root = signed_cbrt(lms);
    let from_long = vec3f(0.2104542553, 1.9779984951, 0.0259040371);
    let from_short = vec3f(-0.0040720468, 0.4505937099, -0.8086757660);
    let lab = vec3f(root.y, 0.0, 0.0) + (root.x - root.y) * from_long
        + (root.z - root.y) * from_short;

    // Slight differences between cube roots can give a grey a tint.
    // Check the original RGB components so we can set `a` and `b` to 0.
    let is_grey = rgb.r == rgb.g && rgb.g == rgb.b;
    return vec3f(lab.x, select(lab.yz, vec2f(0.0), is_grey));
}

/// Returns the linear-light sRGB colour of `lab`, given in Oklab order
/// `L`, `a`, `b`.
///
/// Requires each of `L`, `a`, and `b` to have magnitude at most 2^39 to
/// avoid overflow.
///
/// A grey (`a` and `b` both 0) gives exactly equal red, green, and blue.
/// Colours outside the sRGB gamut give components below 0 or above 1.
/// The conversion leaves these values unclamped.
///
/// To store or display the result as sRGB, encode it with
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// Let `m` be the largest absolute component of the exact RGB colour.
/// Each RGB component is within `1e-5 * m + 2^-123` of its exact value.
/// The extra 2^-123 (about 9.4e-38) allows for tiny intermediate values
/// that may become zero. It matters only when `m` is below about 2^-106,
/// far darker than any colour a display can show.
///
/// @family oklab_to_linear_srgb
/// @variant type=vec3f
@must_use public fn oklab_to_linear_srgb_vec3f(lab: vec3f) -> vec3f {
    // Recover the middle cube root and the offsets of the other two from
    // it. All three roots include the same `L`, so only `a` and `b`
    // contribute to the offsets.
    let middle = lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z;
    let from_a = vec2f(0.3963377774 + 0.1055613458, -0.0894841775 + 0.1055613458);
    let from_b = vec2f(0.2158037573 + 0.0638541728, -1.2914855480 + 0.0638541728);
    let offset = lab.y * from_a + lab.z * from_b;

    // Cube the middle root. Compute each difference of cubes directly as
    // `(m + d)^3 - m^3 = d (3 m (m + d) + d^2)` so a zero offset stays zero.
    let response = middle * middle * middle;
    let difference = offset * (3.0 * middle * (middle + offset) + offset * offset);

    // Start each RGB channel at the middle response and add the weighted
    // differences of the other two responses from it.
    let from_long = vec3f(4.0767416621, -1.2684380046, -0.0041960863);
    let from_short = vec3f(0.2309699292, -0.3413193965, 1.7076147010);
    return response + difference.x * from_long + difference.y * from_short;
}

/// Returns the lightness, chroma, and hue of the Oklab colour `lab`.
///
/// Lightness is `L`, unchanged. Chroma is the length of `(a, b)`, and hue
/// is its direction in turns in [0, 1). Hue 0 points along positive `a`
/// and 0.25 along positive `b`. A grey (`a` and `b` both 0) gives chroma
/// and hue of 0.
///
/// Ignore hue when chroma is small. Near grey, an error of `e` in `a` or
/// `b` can shift the hue by up to about `e / (6 * chroma)` turns. When
/// chroma is 4e-6 or less, CSS treats hue as missing and chroma as 0.
/// This function returns both hue and chroma as computed.
///
/// Chroma has a relative error of at most 1e-6. Hue is within 4e-5 turns
/// of the exact hue for `lab` as passed, which allows for the error WGSL
/// permits in `atan`. This error is measured around the colour wheel, so a
/// hue just below 1 may come back as 0.
///
/// @family oklab_to_oklch
/// @variant type=vec3f
@must_use public fn oklab_to_oklch_vec3f(lab: vec3f) -> vec3f {
    // `complex_arg` gives an angle from -π to π, or zero for a grey.
    // Wrap negative angles into the second half of the turn. If the sum
    // rounds up to 1, return the equivalent hue 0.
    let turns = complex_arg(lab.yz) * frac_1_tau;
    let hue = turns + select(0.0, 1.0, turns < 0.0);
    return vec3f(lab.x, length(lab.yz), select(hue, 0.0, hue >= 1.0));
}

/// Returns the Oklab components `L`, `a`, and `b` of `lch`, given as
/// lightness, chroma, and hue.
///
/// Lightness passes through unchanged as `L`. Hue is in turns and may be
/// any value. Adding whole turns gives the same colour.
///
/// Zero chroma gives a grey with `a` and `b` both 0 whatever the hue.
/// Negative chroma gives the same colour as positive chroma of the same
/// magnitude with the hue shifted by half a turn. CSS clamps negative
/// chroma to 0. This function does not clamp chroma.
///
/// For chroma `C`, `a` and `b` are each within `5e-4 * |C|` of their exact
/// values for the hue as passed. This allows for the error WGSL permits in
/// `sin` and `cos`.
///
/// Keep hues small for smooth changes. A hue $`h`$ has about
/// $`23 - \log_2 |h|`$ bits for the fraction of a turn. From a magnitude
/// of 2^23, every hue is a whole number of turns and gives hue 0.
///
/// @family oklch_to_oklab
/// @variant type=vec3f
@must_use public fn oklch_to_oklab_vec3f(lch: vec3f) -> vec3f {
    // Subtract the nearest whole turn exactly before converting to radians.
    // This keeps the angle in [-π, π], where WGSL bounds the error of `sin`
    // and `cos`. The difference is already within half a turn, so `clamp`
    // leaves it unchanged. It stops NVIDIA's Vulkan driver from merging the
    // subtraction with the multiplication, which loses the fraction when a
    // large hue is a constant.
    let turns = clamp(lch.z - round(lch.z), -0.5, 0.5);
    let angle = (2.0 * below_pi_f32) * turns;
    return vec3f(lch.x, lch.y * cos(angle), lch.y * sin(angle));
}

/// Returns the Oklab components `L`, `a`, and `b` of the linear-light sRGB
/// colour `rgb`.
///
/// The fourth component, alpha, passes through unchanged whatever its value.
/// Only the first three components are subject to the requirements and
/// error bounds below.
///
/// Pass red, green, and blue without premultiplying them by alpha.
/// Premultiplication can change the lightness and chroma.
///
/// If `rgb` is sRGB-encoded, convert it to linear light first with
/// [`srgb_decode`](nibe_gpu::colour::transfer::srgb_decode).
///
/// Black gives exactly zero. For greys (equal red, green, and blue), `a`
/// and `b` are exactly 0. For white, `vec3f(1.0)`, `L` is 1 only within the
/// error bound below. Greys brighter than white have an exact `L` above 1.
/// For a grey barely brighter than white, `L` can round to 1 or just below.
///
/// Let `c` be the cube root of the largest absolute RGB component. For
/// nonnegative RGB components, each Oklab component is within `5e-5 * c`
/// of its exact value. This allows for the error WGSL permits in `pow`.
/// The bound scales with the colour, so dark colours keep their relative
/// accuracy.
///
/// Colours outside the sRGB gamut can have negative RGB components. The
/// same conversion applies, with each cube root keeping its input's sign.
/// Each Oklab component is then within `0.03 * c` of its exact value.
/// The error can approach this bound when a cube root's input is near
/// zero, where a small change in the input makes a large change in the
/// root. Elsewhere the error stays close to the bound for nonnegative RGB.
///
/// Use [`oklab_to_linear_srgb`] to convert back to linear light.
///
/// @family linear_srgb_to_oklab
/// @variant type=vec4f
@must_use public fn linear_srgb_to_oklab_vec4f(rgb: vec4f) -> vec4f {
    return vec4f(linear_srgb_to_oklab_vec3f(rgb.rgb), rgb.a);
}

/// Returns the linear-light sRGB colour of `lab`, given in Oklab order
/// `L`, `a`, `b`.
///
/// The fourth component, alpha, passes through unchanged whatever its value.
/// Only the first three components are subject to the requirements and
/// error bounds below.
///
/// The result gives red, green, and blue without premultiplying by alpha.
///
/// Requires each of `L`, `a`, and `b` to have magnitude at most 2^39 to
/// avoid overflow.
///
/// A grey (`a` and `b` both 0) gives exactly equal red, green, and blue.
/// Colours outside the sRGB gamut give components below 0 or above 1.
/// The conversion leaves these values unclamped.
///
/// To store or display the result as sRGB, encode it with
/// [`srgb_encode`](nibe_gpu::colour::transfer::srgb_encode).
///
/// Let `m` be the largest absolute component of the exact RGB colour.
/// Each RGB component is within `1e-5 * m + 2^-123` of its exact value.
/// The extra 2^-123 (about 9.4e-38) allows for tiny intermediate values
/// that may become zero. It matters only when `m` is below about 2^-106,
/// far darker than any colour a display can show.
///
/// @family oklab_to_linear_srgb
/// @variant type=vec4f
@must_use public fn oklab_to_linear_srgb_vec4f(lab: vec4f) -> vec4f {
    return vec4f(oklab_to_linear_srgb_vec3f(lab.xyz), lab.w);
}

/// Returns the lightness, chroma, and hue of the Oklab colour `lab`.
///
/// The fourth component, alpha, passes through unchanged whatever its value.
///
/// Lightness is `L`, unchanged. Chroma is the length of `(a, b)`, and hue
/// is its direction in turns in [0, 1). Hue 0 points along positive `a`
/// and 0.25 along positive `b`. A grey (`a` and `b` both 0) gives chroma
/// and hue of 0.
///
/// Ignore hue when chroma is small. Near grey, an error of `e` in `a` or
/// `b` can shift the hue by up to about `e / (6 * chroma)` turns. When
/// chroma is 4e-6 or less, CSS treats hue as missing and chroma as 0.
/// This function returns both hue and chroma as computed.
///
/// Chroma has a relative error of at most 1e-6. Hue is within 4e-5 turns
/// of the exact hue for `lab` as passed, which allows for the error WGSL
/// permits in `atan`. This error is measured around the colour wheel, so a
/// hue just below 1 may come back as 0.
///
/// @family oklab_to_oklch
/// @variant type=vec4f
@must_use public fn oklab_to_oklch_vec4f(lab: vec4f) -> vec4f {
    return vec4f(oklab_to_oklch_vec3f(lab.xyz), lab.w);
}

/// Returns the Oklab components `L`, `a`, and `b` of `lch`, given as
/// lightness, chroma, and hue.
///
/// The fourth component, alpha, passes through unchanged whatever its value.
///
/// Lightness passes through unchanged as `L`. Hue is in turns and may be
/// any value. Adding whole turns gives the same colour.
///
/// Zero chroma gives a grey with `a` and `b` both 0 whatever the hue.
/// Negative chroma gives the same colour as positive chroma of the same
/// magnitude with the hue shifted by half a turn. CSS clamps negative
/// chroma to 0. This function does not clamp chroma.
///
/// For chroma `C`, `a` and `b` are each within `5e-4 * |C|` of their exact
/// values for the hue as passed. This allows for the error WGSL permits in
/// `sin` and `cos`.
///
/// Keep hues small for smooth changes. A hue $`h`$ has about
/// $`23 - \log_2 |h|`$ bits for the fraction of a turn. From a magnitude
/// of 2^23, every hue is a whole number of turns and gives hue 0.
///
/// @family oklch_to_oklab
/// @variant type=vec4f
@must_use public fn oklch_to_oklab_vec4f(lch: vec4f) -> vec4f {
    return vec4f(oklch_to_oklab_vec3f(lch.xyz), lch.w);
}
