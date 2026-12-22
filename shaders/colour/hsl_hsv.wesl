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
//! The `vec4f` variants of the conversions take and return a colour with
//! alpha as its fourth component, and pass alpha through unchanged.
//!
//! This example halves the saturation of a colour, keeping its hue and
//! lightness.
//!
//! ```wesl
//! import nibe_gpu::colour::hsl_hsv::{hsl_to_rgb_vec3f, rgb_to_hsl_vec3f};
//!
//! fn desaturate_half(rgb: vec3f) -> vec3f {
//!     let hsl = rgb_to_hsl_vec3f(rgb);
//!     return hsl_to_rgb_vec3f(hsl * vec3f(1.0, 0.5, 1.0));
//! }
//! ```
//!
//! To change only the hue of an RGB colour, use [`rotate_hue`], which needs no
//! round trip. To blend hues, use [`mix_hue`], or [`mix_hsl`] and [`mix_hsv`]
//! for whole colours: these go the shorter way around the colour wheel.

// The RGB-to-hue conversions divide by at least this amount, so greys,
// black, and white give `0 / min_divisor = 0`. Every
// divisor is at least the chroma, which callers keep either `0` or at least
// `1e-30`, so the floor changes only the results for greys.
const min_divisor = 1e-30;

// Reduces `hue` to one turn, in [0, 1]. A tiny negative hue can round up to
// `1`.
//
// Written without `fract` because on DX12 the DXC compiler returns `0.75` for
// `fract(-0.75)`, and other wrong values for negative constants.
fn one_turn(hue: f32) -> f32 {
    return hue - floor(hue);
}

/// Returns the pure colour of `hue`: the fully saturated RGB colour of that
/// hue, with its largest component `1` and its smallest `0`.
///
/// Hue is in turns and may be any value: `0` is red, `1/3` is green, `2/3` is
/// blue, and adding whole turns gives the same colour. Each component is in
/// [0, 1]. This is the colour [`hsv_to_rgb`] gives at saturation and value `1`,
/// and [`hsl_to_rgb`] at saturation `1` and lightness `0.5`.
///
/// Each component of the result is within `2e-6` of the exact colour for the
/// hue as passed. A hue of large magnitude holds fewer bits of its fraction
/// of a turn, about $`23 - \log_2 |h|`$ for hue $`h`$, so keep hues small
/// when you need smooth changes. From a magnitude of 2^23, every hue is
/// a whole number of turns and gives red.
@must_use public fn hue_to_rgb(hue: f32) -> vec3f {
    // Each channel is a periodic trapezoid of the hue: `1` for the sixth of a
    // turn either side of its primary, `0` over the opposite third, and
    // linear between. Reducing the hue to one turn before adding the channel
    // offsets keeps the offsets exact for hues of any magnitude. When a tiny
    // negative input rounds up to `1`, the trapezoid gives the same value as
    // at `0`.
    let turns = fract(one_turn(hue) + vec3f(0.0, 2.0 / 3.0, 1.0 / 3.0));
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
/// changes. From a magnitude of 2^23, every hue is a whole number of
/// turns and gives red.
///
/// @family hsl_to_rgb
/// @variant type=vec3f
@must_use public fn hsl_to_rgb_vec3f(hsl: vec3f) -> vec3f {
    // Centre the pure hue on lightness, scaled by the chroma, which is
    // largest at lightness `0.5` and falls to `0` at black and white. Taking
    // twice the distance to black or white
    // avoids cancellation near black, so the smallest component of a fully
    // saturated colour is exactly `0` and never negative.
    let chroma = 2.0 * min(hsl.z, 1.0 - hsl.z) * hsl.y;
    return hsl.z + chroma * (hue_to_rgb(hsl.x) - 0.5);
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
/// need smooth changes. From a magnitude of 2^23, every hue is a whole
/// number of turns and gives red.
///
/// @family hsv_to_rgb
/// @variant type=vec3f
@must_use public fn hsv_to_rgb_vec3f(hsv: vec3f) -> vec3f {
    // Fade the pure hue toward white by the saturation, then scale by value.
    return hsv.z * mix(vec3f(1.0), hue_to_rgb(hsv.x), hsv.y);
}

/// Returns `rgb` with its hue turned by `turns` around the colour wheel,
/// keeping its largest and smallest components.
///
/// A positive `turns` moves red toward green, green toward blue, and blue
/// toward red; `1/3` of a turn moves each primary to the next. Adding whole
/// turns gives the same colour. Because the largest and smallest components
/// stay the same, the HSL saturation and lightness and the HSV saturation and
/// value stay the same too. Greys come back unchanged. Luminance generally
/// changes, since the primaries differ in brightness.
///
/// Components may be any values, including negative and above `1`. Requires
/// the largest and smallest components to be equal or to differ by at least
/// `1e-30`.
///
/// Each component of the result is within `1e-5 * c + 3e-7 * m` of the exact
/// colour for `turns` as passed, where `c` is the largest minus the smallest
/// component and `m` is the largest magnitude among the components.
///
/// A `turns` of large magnitude holds fewer bits of its fraction of a turn,
/// about $`23 - \log_2 |t|`$ for `turns` $`t`$, so keep it small when you
/// need smooth changes.
///
/// Known issue: on NVIDIA GPUs with Vulkan, a constant `turns` thousands of
/// turns from zero can exceed the error bound above. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family rotate_hue
/// @variant type=vec3f
@must_use public fn rotate_hue_vec3f(rgb: vec3f, turns: f32) -> vec3f {
    // The colour is its smallest component plus the chroma times the pure
    // colour of its hue, so only the pure colour changes. Reducing `turns` to
    // one turn first keeps the sum with the hue, in [0, 1), accurate.
    let hi = max(rgb.r, max(rgb.g, rgb.b));
    let lo = min(rgb.r, min(rgb.g, rgb.b));
    let chroma = hi - lo;
    let hue = rgb_hue(rgb, hi, chroma) + one_turn(turns);
    return lo + chroma * hue_to_rgb(hue);
}

/// Returns the HSL colour of `rgb` as hue, saturation, and lightness.
///
/// Returns alpha, the fourth component, unchanged, whatever its value. The
/// requirements and error bounds below apply to the other three.
///
/// Requires red, green, and blue not premultiplied by alpha: the HSL of a
/// premultiplied colour has the wrong saturation and lightness.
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
/// See [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family rgb_to_hsl
/// @variant type=vec4f
@must_use public fn rgb_to_hsl_vec4f(rgb: vec4f) -> vec4f {
    return vec4f(rgb_to_hsl_vec3f(rgb.rgb), rgb.a);
}

/// Returns the RGB colour of `hsl`, a hue, saturation, and lightness.
///
/// Returns alpha, the fourth component, unchanged, whatever its value. The
/// ranges and error bounds below apply to the other three.
///
/// The red, green, and blue of the result are not premultiplied by alpha.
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
/// changes. From a magnitude of 2^23, every hue is a whole number of
/// turns and gives red.
///
/// @family hsl_to_rgb
/// @variant type=vec4f
@must_use public fn hsl_to_rgb_vec4f(hsl: vec4f) -> vec4f {
    return vec4f(hsl_to_rgb_vec3f(hsl.xyz), hsl.w);
}

/// Returns the HSV colour of `rgb` as hue, saturation, and value.
///
/// Returns alpha, the fourth component, unchanged, whatever its value. The
/// requirements and error bounds below apply to the other three.
///
/// Requires red, green, and blue not premultiplied by alpha: the HSV of a
/// premultiplied colour has the wrong value.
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
/// @variant type=vec4f
@must_use public fn rgb_to_hsv_vec4f(rgb: vec4f) -> vec4f {
    return vec4f(rgb_to_hsv_vec3f(rgb.rgb), rgb.a);
}

/// Returns the RGB colour of `hsv`, a hue, saturation, and value.
///
/// Returns alpha, the fourth component, unchanged, whatever its value. The
/// ranges and error bounds below apply to the other three.
///
/// The red, green, and blue of the result are not premultiplied by alpha.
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
/// need smooth changes. From a magnitude of 2^23, every hue is a whole
/// number of turns and gives red.
///
/// @family hsv_to_rgb
/// @variant type=vec4f
@must_use public fn hsv_to_rgb_vec4f(hsv: vec4f) -> vec4f {
    return vec4f(hsv_to_rgb_vec3f(hsv.xyz), hsv.w);
}

/// Returns `rgb` with its hue turned by `turns` around the colour wheel,
/// keeping its largest and smallest components.
///
/// Returns alpha, the fourth component, unchanged, whatever its value. The
/// requirements and error bounds below apply to the other three.
///
/// Red, green, and blue may be premultiplied by alpha or not: scaling them by
/// a nonnegative alpha scales the result by the same amount, up to rounding.
///
/// A positive `turns` moves red toward green, green toward blue, and blue
/// toward red; `1/3` of a turn moves each primary to the next. Adding whole
/// turns gives the same colour. Because the largest and smallest components
/// stay the same, the HSL saturation and lightness and the HSV saturation and
/// value stay the same too. Greys come back unchanged. Luminance generally
/// changes, since the primaries differ in brightness.
///
/// Components may be any values, including negative and above `1`. Requires
/// the largest and smallest components to be equal or to differ by at least
/// `1e-30`.
///
/// Each component of the result is within `1e-5 * c + 3e-7 * m` of the exact
/// colour for `turns` as passed, where `c` is the largest minus the smallest
/// component and `m` is the largest magnitude among the components.
///
/// A `turns` of large magnitude holds fewer bits of its fraction of a turn,
/// about $`23 - \log_2 |t|`$ for `turns` $`t`$, so keep it small when you
/// need smooth changes.
///
/// Known issue: on NVIDIA GPUs with Vulkan, a constant `turns` thousands of
/// turns from zero can exceed the error bound above. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
///
/// @family rotate_hue
/// @variant type=vec4f
@must_use public fn rotate_hue_vec4f(rgb: vec4f, turns: f32) -> vec4f {
    return vec4f(rotate_hue_vec3f(rgb.rgb, turns), rgb.a);
}

/// Returns the hue a fraction `t` of the way from hue `a` to hue `b`, going
/// the shorter way around the colour wheel.
///
/// Hues are in turns and may be any values: adding whole turns to `a` or `b`
/// gives the same result. The result is in [0, 1). `t = 0` gives `a` and
/// `t = 1` gives `b`, reduced to [0, 1). Values of `t` outside [0, 1]
/// continue along the same arc.
///
/// When `a` and `b` are exactly half a turn apart, both ways are equally
/// short. The blend then goes directly between the hues reduced to [0, 1),
/// increasing when reduced `b` is the larger, as CSS `color-mix` does with
/// its default `shorter` hue method.
///
/// For `t` in [0, 1], the result is within `5e-7` turns of the exact hue for
/// the hues as passed, measured around the wheel: a hue just below `1` may
/// come back as `0`. Hues of large magnitude hold fewer bits of their
/// fraction of a turn, about $`23 - \log_2 |h|`$ for hue $`h`$.
@must_use public fn mix_hue(a: f32, b: f32, t: f32) -> f32 {
    // Reduce both hues to one turn, then reduce their difference to the
    // signed shorter arc, in [-0.5, 0.5]. Comparing the difference directly
    // avoids the rounding of `difference + 0.5` just below half a turn, and
    // subtracting or adding a whole turn here is exact.
    let start = one_turn(a);
    let difference = one_turn(b) - start;
    var arc = select(difference, difference - 1.0, difference > 0.5);
    arc = select(arc, difference + 1.0, difference < -0.5);

    // Wrap the blended hue back into one turn. A hue just below a whole turn
    // can round up to `1`, which is red again.
    let hue = one_turn(start + t * arc);
    return select(hue, 0.0, hue >= 1.0);
}

// Returns the blend of the HSL or HSV colours `a` and `b` that `mix_hsl` and
// `mix_hsv` describe. `hue_hidden` and `saturation_hidden` say, for `a` in x
// and `b` in y, whether that component shows nowhere in the colour's RGB
// value and should be ignored.
fn mix_hue_colour(
    a: vec3f,
    b: vec3f,
    t: f32,
    hue_hidden: vec2<bool>,
    saturation_hidden: vec2<bool>,
) -> vec3f {
    // A hidden hue or saturation takes the other colour's, unless both are
    // hidden, so only the visible components blend.
    let hue_a = select(a.x, b.x, hue_hidden.x && !hue_hidden.y);
    let hue_b = select(b.x, a.x, hue_hidden.y && !hue_hidden.x);
    let saturation_a = select(a.y, b.y, saturation_hidden.x && !saturation_hidden.y);
    let saturation_b = select(b.y, a.y, saturation_hidden.y && !saturation_hidden.x);
    return vec3f(mix_hue(hue_a, hue_b, t), mix(saturation_a, saturation_b, t), mix(a.z, b.z, t));
}

/// Returns the HSL colour a fraction `t` of the way from `a` to `b`, blending
/// hue the shorter way around the colour wheel.
///
/// Saturation and lightness blend linearly, like `mix`. Hue blends as
/// [`mix_hue`] does, and is in [0, 1).
///
/// Components that show nowhere in a colour's RGB value take their value
/// from the other colour, so they don't pull the blend toward an arbitrary
/// value:
///
/// - Black and white, at lightness exactly `0` or `1`, take the hue and
///   saturation of the other colour. A blend from white to red is a fully
///   saturated red throughout, darkening from white.
/// - Other greys, at saturation `0`, take the hue of the other colour, and
///   their saturation blends from `0`.
///
/// When neither colour shows a component, that component blends as given.
/// Because of these rules, the result can change abruptly as the saturation
/// of `a` or `b` reaches `0` or its lightness reaches `0` or `1`.
///
/// For `t` in [0, 1], the hue has the accuracy of `mix_hue`, and saturation
/// and lightness that of the WGSL `mix` builtin.
@must_use public fn mix_hsl(a: vec3f, b: vec3f, t: f32) -> vec3f {
    let saturation_hidden = vec2(a.z == 0.0 || a.z == 1.0, b.z == 0.0 || b.z == 1.0);
    let hue_hidden = saturation_hidden | vec2(a.y == 0.0, b.y == 0.0);
    return mix_hue_colour(a, b, t, hue_hidden, saturation_hidden);
}

/// Returns the HSV colour a fraction `t` of the way from `a` to `b`, blending
/// hue the shorter way around the colour wheel.
///
/// Saturation and value blend linearly, like `mix`. Hue blends as [`mix_hue`]
/// does, and is in [0, 1).
///
/// Components that show nowhere in a colour's RGB value take their value
/// from the other colour, so they don't pull the blend toward an arbitrary
/// value:
///
/// - Black, at value `0`, takes the hue and saturation of the other colour.
///   A blend from black to red is a fully saturated red throughout,
///   brightening from black.
/// - Other greys, at saturation `0`, take the hue of the other colour, and
///   their saturation blends from `0`.
///
/// When neither colour shows a component, that component blends as given.
/// Because of these rules, the result can change abruptly as the saturation
/// or value of `a` or `b` reaches `0`.
///
/// For `t` in [0, 1], the hue has the accuracy of `mix_hue`, and saturation
/// and value that of the WGSL `mix` builtin.
@must_use public fn mix_hsv(a: vec3f, b: vec3f, t: f32) -> vec3f {
    let saturation_hidden = vec2(a.z == 0.0, b.z == 0.0);
    let hue_hidden = saturation_hidden | vec2(a.y == 0.0, b.y == 0.0);
    return mix_hue_colour(a, b, t, hue_hidden, saturation_hidden);
}
