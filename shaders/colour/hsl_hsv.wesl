// Generated from src/shaders/colour/hsl_hsv.wesl.j2. Do not edit.
//! Convert RGB colours to and from HSL (hue, saturation, lightness) and HSV
//! (hue, saturation, value), for picking and adjusting colours by hue.
//!
//! Each HSL or HSV colour is a `vec3f` holding hue, saturation, and lightness
//! or value, in that order:
//!
//! - Hue is measured in turns around the colour wheel: `0` is red, `1/3` is
//!   green, and `2/3` is blue. It repeats every turn, so `1`, `-1`, and `5`
//!   are red too.
//! - Saturation runs from `0`, a grey, to `1`, the most vivid colour of that
//!   hue.
//! - HSL lightness runs from `0`, black, through the pure hue at `0.5`, to
//!   `1`, white.
//! - HSV value is the largest RGB component: `0` is black and `1` is the
//!   brightest colour of that hue and saturation.
//!
//! These functions do no colour-space conversion, so use them on whichever
//! RGB encoding you want hue, saturation, and lightness to follow. HSL of
//! sRGB-encoded colours, the usual choice for colour pickers, differs from
//! HSL of the same colours in linear light.
//!
//! This example rotates the hue of a colour by a third of a turn, keeping its
//! saturation and lightness.
//!
//! ```wesl
//! import nibe_gpu::colour::hsl_hsv::{hsl_to_rgb_vec3f, rgb_to_hsl_vec3f};
//!
//! fn rotate_hue(rgb: vec3f) -> vec3f {
//!     let hsl = rgb_to_hsl_vec3f(rgb);
//!     return hsl_to_rgb_vec3f(hsl + vec3f(1.0 / 3.0, 0.0, 0.0));
//! }
//! ```

// The RGB-to-hue conversions divide by at least this amount, so greys,
// black, and white give `0 / min_divisor = 0` instead of `0 / 0`. Every
// divisor is at least the chroma, which callers keep either `0` or at least
// `1e-30`, so the floor changes only the results for greys.
const min_divisor = 1e-30;

/// Returns the pure colour of `hue`: the fully saturated RGB colour of that
/// hue, with its largest component `1` and its smallest `0`.
///
/// Hue is in turns and may be any value: `0` is red, `1/3` is green, `2/3` is
/// blue, and adding whole turns gives the same colour. Each component is in
/// [0, 1]. This is the colour `hsv_to_rgb` gives at saturation and value `1`,
/// and `hsl_to_rgb` at saturation `1` and lightness `0.5`.
///
/// Each component of the result is within `2e-6` of the exact colour for the
/// hue as passed. A hue of large magnitude holds fewer bits of its fraction
/// of a turn, about $`23 - \log_2 |h|`$ for hue $`h`$, so keep hues small
/// when you need smooth changes. From a magnitude of $`2^{23}`$, every hue is
/// a whole number of turns and gives red.
///
/// @family hue_to_rgb
/// @variant type=vec3f
@must_use public fn hue_to_rgb_vec3f(hue: f32) -> vec3f {
    // Each channel is a periodic trapezoid of the hue: `1` for the sixth of a
    // turn either side of its primary, `0` over the opposite third, and
    // linear between. Reducing the hue to one turn before adding the channel
    // offsets keeps the offsets exact for hues of any magnitude. When `fract`
    // rounds a tiny negative input up to `1`, the trapezoid gives the same
    // value as at `0`.
    let turns = fract(fract(hue) + vec3f(0.0, 2.0 / 3.0, 1.0 / 3.0));
    return saturate(abs(turns * 6.0 - 3.0) - 1.0);
}

// Returns the hue of `rgb` in turns, in [0, 1), given its largest component
// `hi` and its chroma, the largest minus the smallest component. Greys give
// `0`.
fn rgb_hue(rgb: vec3f, hi: f32, chroma: f32) -> f32 {
    // Measure the hue in sixths of a turn from the primary of the largest
    // channel, checking red last so that it wins ties. The red sector gives
    // [-1, 1], green [1, 3], and blue [3, 5].
    let offsets = vec3f(rgb.g - rgb.b, rgb.b - rgb.r, rgb.r - rgb.g) / max(chroma, min_divisor);
    var sixths = offsets.b + 4.0;
    sixths = select(sixths, offsets.g + 2.0, rgb.g == hi);
    sixths = select(sixths, offsets.r, rgb.r == hi);

    // Wrap the negative part of the red sector to the end of the turn. A hue
    // just below a whole turn can round up to `1`, which is red again.
    let hue = (sixths + select(0.0, 6.0, sixths < 0.0)) / 6.0;
    return select(hue, 0.0, hue >= 1.0);
}

/// Returns the HSL colour of `rgb` as hue, saturation, and lightness.
///
/// Hue is in turns, in [0, 1). Saturation and lightness are in [0, 1]. Greys,
/// including black and white, have hue `0` and saturation `0`.
///
/// Requires each component of `rgb` to be in [0, 1], and the largest and
/// smallest components to be equal or to differ by at least `1e-30`.
///
/// Each component of the result is within `1e-6` of the exact value, and
/// lightness also has a relative error of at most `1e-7`, so it stays
/// accurate for dark colours. Hue is measured around the colour wheel: a hue
/// just below `1` may come back as `0`.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled. The compiler may regroup the saturation's divisor into a form
/// that cancels near white, so for colours whose components are all within a
/// few ULP of `1` the saturation can be far outside the documented bound.
/// Such a regrouping was observed to return saturation `0.75` instead of `1`.
/// See [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family rgb_to_hsl
/// @variant type=vec3f
@must_use public fn rgb_to_hsl_vec3f(rgb: vec3f) -> vec3f {
    let hi = max(rgb.r, max(rgb.g, rgb.b));
    let lo = min(rgb.r, min(rgb.g, rgb.b));
    let chroma = hi - lo;

    // Saturation divides the chroma by the largest chroma possible at this
    // lightness, `1 - |2 l - 1|`, which equals `min(hi + lo, 2 - hi - lo)`.
    // Writing it as the chroma plus twice the smaller distance to black or
    // white sums nonnegative terms without cancellation, so it stays
    // accurate near white, where it is small.
    let headroom = chroma + 2.0 * min(lo, 1.0 - hi);
    let saturation = chroma / max(headroom, min_divisor);
    return vec3f(rgb_hue(rgb, hi, chroma), saturation, 0.5 * (hi + lo));
}

/// Returns the RGB colour of `hsl`, a hue, saturation, and lightness.
///
/// Hue is in turns and may be any value: adding whole turns gives the same
/// colour. Saturation and lightness in [0, 1] give components in [0, 1].
/// Values outside [0, 1] extrapolate the same formula and can give components
/// outside that range.
///
/// For saturation and lightness in [0, 1], each component of the result is
/// within `2e-6` of the exact colour for the hue as passed, and also within
/// `4e-6 * l`, where `l` is the lightness, so dark colours keep their
/// relative accuracy.
///
/// A hue of large magnitude holds fewer bits of its fraction of a turn, about
/// $`23 - \log_2 |h|`$ for hue $`h`$, so keep hues small when you need smooth
/// changes. From a magnitude of $`2^{23}`$, every hue is a whole number of
/// turns and gives red.
///
/// @family hsl_to_rgb
/// @variant type=vec3f
@must_use public fn hsl_to_rgb_vec3f(hsl: vec3f) -> vec3f {
    // Centre the pure hue on lightness, scaled by the chroma, which is
    // largest at lightness `0.5` and falls to `0` at black and white. Taking
    // twice the distance to black or white, rather than `1 - |2 l - 1|`,
    // avoids cancellation near black, so the smallest component of a fully
    // saturated colour is exactly `0` and never negative.
    let chroma = 2.0 * min(hsl.z, 1.0 - hsl.z) * hsl.y;
    return hsl.z + chroma * (hue_to_rgb_vec3f(hsl.x) - 0.5);
}

/// Returns the HSV colour of `rgb` as hue, saturation, and value.
///
/// Hue is in turns, in [0, 1). Saturation is in [0, 1]. Value is the largest
/// component of `rgb`, so it exceeds `1` for brighter colours. Greys,
/// including black, have hue `0` and saturation `0`.
///
/// Requires nonnegative components in `rgb`, with the largest and smallest
/// equal or differing by at least `1e-30`.
///
/// Hue and saturation are within `1e-6` of their exact values, and value is
/// exact. Hue is measured around the colour wheel: a hue just below `1` may
/// come back as `0`.
///
/// @family rgb_to_hsv
/// @variant type=vec3f
@must_use public fn rgb_to_hsv_vec3f(rgb: vec3f) -> vec3f {
    let hi = max(rgb.r, max(rgb.g, rgb.b));
    let lo = min(rgb.r, min(rgb.g, rgb.b));
    let chroma = hi - lo;
    return vec3f(rgb_hue(rgb, hi, chroma), chroma / max(hi, min_divisor), hi);
}

/// Returns the RGB colour of `hsv`, a hue, saturation, and value.
///
/// Hue is in turns and may be any value: adding whole turns gives the same
/// colour. Saturation in [0, 1] gives components between `(1 - s) v` and
/// `v`, up to rounding, where `s` is the saturation and `v` the value. Value
/// scales the whole colour, so a value above `1` gives components above `1`.
/// Saturation outside [0, 1] extrapolates the same formula.
///
/// For saturation in [0, 1], each component of the result is within
/// `2e-6 * |v|` of the exact colour for the hue as passed, where `v` is the
/// value. A hue of large magnitude holds fewer bits of its fraction of a
/// turn, about $`23 - \log_2 |h|`$ for hue $`h`$, so keep hues small when you
/// need smooth changes. From a magnitude of $`2^{23}`$, every hue is a whole
/// number of turns and gives red.
///
/// @family hsv_to_rgb
/// @variant type=vec3f
@must_use public fn hsv_to_rgb_vec3f(hsv: vec3f) -> vec3f {
    // Fade the pure hue toward white by the saturation, then scale by value.
    return hsv.z * mix(vec3f(1.0), hue_to_rgb_vec3f(hsv.x), hsv.y);
}
