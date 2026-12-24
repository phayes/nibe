// Generated from src/shaders/colour/blend.wesl.j2. Do not edit.
//! Combine two layers with a blend mode, or composite them using alpha. Pass
//! the top layer as `source` and the layer beneath as `backdrop`, in that
//! order.
//!
//! ### Blend modes
//!
//! Use `blend_*` for two opaque colours. Pass values from `0` (black) to
//! `1` (white) without multiplying them by alpha. Use `f32` for a single
//! channel or mask and `vec3f` to blend red, green, and blue independently.
//!
//! [`blend_multiply`] and [`blend_darken`] can only darken the backdrop or
//! leave it unchanged. [`blend_screen`] and [`blend_lighten`] lighten the
//! backdrop or leave it unchanged. Rounding in [`blend_screen`] can make
//! the result slightly darker.
//!
//! [`blend_overlay`] uses the backdrop to choose between multiply and
//! screen. [`blend_hard_light`] uses the source instead. For a gentler
//! change in contrast, use [`blend_soft_light`].
//!
//! [`blend_colour_dodge`] can brighten a colour all the way to white.
//! [`blend_colour_burn`] can darken it all the way to black.
//!
//! Use [`blend_difference`] to see where two images differ. Matching
//! colours turn black. [`blend_exclusion`] gives a lower-contrast effect
//! that keeps mid-grey areas grey.
//!
//! Four modes treat the colour as a whole instead of blending each channel,
//! so they take only `vec3f`. Each takes some properties from the source and
//! keeps the rest from the backdrop:
//!
//! - [`blend_hue`] takes the hue.
//! - [`blend_saturation`] takes the saturation.
//! - [`blend_colour`] takes the hue and saturation, which suits tinting.
//! - [`blend_luminosity`] takes the brightness.
//!
//! The modes blend the values you pass without converting them. To match
//! CSS or a design tool that blends in sRGB, pass sRGB-encoded colours.
//! Linear-light colours give a different look.
//!
//! For partial opacity over an opaque backdrop, blend first, then use
//! `mix(backdrop, blended, opacity)`. An opacity of `0` keeps the backdrop
//! and `1` gives the full blend. If the backdrop is translucent too, use
//! [`source_over_blended`].
//!
//! ### Compositing
//!
//! Compositing functions use alpha to decide how much of each layer to keep.
//! They take and return premultiplied colours: red, green, and blue already
//! multiplied by alpha. To premultiply a straight colour `c`, use
//! `vec4f(c.rgb * c.a, c.a)`. Use [`unpremultiply`] to convert back. Use
//! linear-light colours for physically correct compositing.
//!
//! - [`source_over`] draws the source on top of the backdrop.
//! - [`source_in`] keeps the source only where the backdrop is.
//! - [`source_out`] keeps the source only where the backdrop is not.
//! - [`source_atop`] draws the source on top, but only where the backdrop is.
//! - [`source_xor`] keeps each layer only where the other is not.
//! - [`plus_lighter`] adds the layers.
//!
//! For the destination operators, swap the arguments. For example,
//! destination-over is `source_over(backdrop, source)` and destination-in
//! is `source_in(backdrop, source)`. Destination-out and destination-atop
//! work the same way.
//!
//! This example uses overlay to add detail to an opaque base, then draws
//! a label on top. Pass `label` premultiplied by its alpha.
//!
//! ```wesl
//! import nibe_gpu::colour::blend::{blend_overlay_vec3f, source_over};
//!
//! fn layered_colour(base: vec3f, detail: vec3f, label: vec4f) -> vec4f {
//!     let blended = blend_overlay_vec3f(detail, base);
//!     return source_over(label, vec4f(blended, 1.0));
//! }
//! ```
//!
//! ### Blending translucent layers
//!
//! Blend modes take straight colours, not premultiplied ones. To blend two
//! translucent layers, unpremultiply both, apply any `blend_*` mode to their
//! RGB, then pass the result to [`source_over_blended`]. Unpremultiplying can
//! round slightly above `1`, so apply `saturate` before blending:
//!
//! ```wesl
//! import nibe_gpu::colour::blend::{
//!     blend_multiply_vec3f,
//!     source_over_blended,
//!     unpremultiply,
//! };
//!
//! // `layer`, `base`, and the result are premultiplied.
//! fn multiply_layer(layer: vec4f, base: vec4f) -> vec4f {
//!     let source = saturate(unpremultiply(layer).rgb);
//!     let backdrop = saturate(unpremultiply(base).rgb);
//!     return source_over_blended(layer, base, blend_multiply_vec3f(source, backdrop));
//! }
//! ```

// The weights that W3C Compositing and Blending gives for luminosity.
const luminosity_weights = vec3f(0.3, 0.59, 0.11);

// Dodge, burn, and the hue, saturation, colour, and luminosity modes use this
// minimum divisor to avoid division by zero.
// It leaves supported nonzero divisors (at least 2^-60) unchanged.
// With a zero divisor, a zero numerator still gives zero. Any supported
// positive numerator from 2^-60 (about 8.7e-19) to 1 gives a quotient
// large enough to reach the clamp limit but small enough to stay finite.
const min_blend_divisor = 1e-30;

/// Returns the product of `source` and `backdrop`.
///
/// The result is $`s \cdot b`$, with $`s`$ for `source` and $`b`$ for `backdrop`.
/// The order of the inputs makes no difference.
///
/// For inputs in [0, 1], the result is no brighter than either input.
/// A white source (`1`) leaves the backdrop unchanged. A black source (`0`)
/// gives black. Values outside [0, 1] are also multiplied without clamping.
///
/// Each result whose magnitude is at least 2^-126 (a normal `f32`) has a
/// relative error of at most `1.2e-7`.
///
/// @family blend_multiply
/// @variant type=f32
@must_use public fn blend_multiply_f32(source: f32, backdrop: f32) -> f32 {
    return source * backdrop;
}

/// Returns the product of `source` and `backdrop`.
///
/// Blends each RGB channel independently.
///
/// The result is $`s \cdot b`$, with $`s`$ for `source` and $`b`$ for `backdrop`.
/// The order of the inputs makes no difference.
///
/// For inputs in [0, 1], the result is no brighter than either input.
/// A white source (`1`) leaves the backdrop unchanged. A black source (`0`)
/// gives black. Values outside [0, 1] are also multiplied without clamping.
///
/// Each result whose magnitude is at least 2^-126 (a normal `f32`) has a
/// relative error of at most `1.2e-7`.
///
/// @family blend_multiply
/// @variant type=vec3f
@must_use public fn blend_multiply_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    return source * backdrop;
}

/// Returns a screen blend of `source` and `backdrop` that is at least as
/// light as either input, apart from rounding.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// s + b - s \cdot b
/// ```
///
/// Screen works like projecting two images onto the same screen. It inverts
/// both colours, multiplies them, then inverts the product. Swapping the
/// inputs gives the same result.
///
/// A black source (`0`) returns the backdrop exactly. A white source (`1`)
/// gives white within the error below.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped. Rounding can make it slightly greater than `1` or
/// slightly darker than one of the inputs. For example, a white source over
/// a backdrop of `0.3` can give `0.99999994`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_screen
/// @variant type=f32
@must_use public fn blend_screen_f32(source: f32, backdrop: f32) -> f32 {
    // When either input is zero, this preserves the other input exactly.
    // For tiny values, `1 - (1 - s) * (1 - b)` can round to zero instead.
    return source + backdrop - source * backdrop;
}

/// Returns a screen blend of `source` and `backdrop` that is at least as
/// light as either input, apart from rounding.
///
/// Blends each RGB channel independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// s + b - s \cdot b
/// ```
///
/// Screen works like projecting two images onto the same screen. It inverts
/// both colours, multiplies them, then inverts the product. Swapping the
/// inputs gives the same result.
///
/// A black source (`0`) returns the backdrop exactly. A white source (`1`)
/// gives white within the error below.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped. Rounding can make it slightly greater than `1` or
/// slightly darker than one of the inputs. For example, a white source over
/// a backdrop of `0.3` can give `0.99999994`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_screen
/// @variant type=vec3f
@must_use public fn blend_screen_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // When either input is zero, this preserves the other input exactly.
    // For tiny values, `1 - (1 - s) * (1 - b)` can round to zero instead.
    return source + backdrop - source * backdrop;
}

/// Returns the darker of `source` and `backdrop`.
///
/// `min(source, backdrop)` picks the darker value exactly, even when
/// one or both values fall outside [0, 1].
///
/// @family blend_darken
/// @variant type=f32
@must_use public fn blend_darken_f32(source: f32, backdrop: f32) -> f32 {
    return min(source, backdrop);
}

/// Returns the darker of `source` and `backdrop`.
///
/// Each RGB channel can take its value from a different layer.
///
/// `min(source, backdrop)` picks the darker value exactly, even when
/// one or both values fall outside [0, 1].
///
/// @family blend_darken
/// @variant type=vec3f
@must_use public fn blend_darken_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    return min(source, backdrop);
}

/// Returns the lighter of `source` and `backdrop`.
///
/// `max(source, backdrop)` picks the lighter value exactly, even when
/// one or both values fall outside [0, 1].
///
/// @family blend_lighten
/// @variant type=f32
@must_use public fn blend_lighten_f32(source: f32, backdrop: f32) -> f32 {
    return max(source, backdrop);
}

/// Returns the lighter of `source` and `backdrop`.
///
/// Each RGB channel can take its value from a different layer.
///
/// `max(source, backdrop)` picks the lighter value exactly, even when
/// one or both values fall outside [0, 1].
///
/// @family blend_lighten
/// @variant type=vec3f
@must_use public fn blend_lighten_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    return max(source, backdrop);
}

/// Returns `backdrop` blended using multiply when `source` is dark and
/// screen when `source` is light.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b`$ where $`s \le 0.5`$, using multiply.
/// - $`b + t - b \cdot t`$ with $`t = 2 s - 1`$ where $`s > 0.5`$, using
///   screen.
///
/// A source of `0.5` returns the backdrop exactly. A source of `0` gives
/// black and `1` gives white within the error below. Use [`blend_overlay`]
/// to swap the roles of the two layers.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_hard_light
/// @variant type=f32
@must_use public fn blend_hard_light_f32(source: f32, backdrop: f32) -> f32 {
    // Map each half of the source range to [0, 1]. Doubling is exact,
    // as is subtracting 1 from the doubled value when the source exceeds 0.5.
    let multiplied = 2.0 * source * backdrop;
    let screened = blend_screen_f32(2.0 * source - 1.0, backdrop);
    return select(screened, multiplied, source <= 0.5);
}

/// Returns `backdrop` blended using multiply when `source` is dark and
/// screen when `source` is light.
///
/// Each RGB channel chooses between multiply and screen independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b`$ where $`s \le 0.5`$, using multiply.
/// - $`b + t - b \cdot t`$ with $`t = 2 s - 1`$ where $`s > 0.5`$, using
///   screen.
///
/// A source of `0.5` returns the backdrop exactly. A source of `0` gives
/// black and `1` gives white within the error below. Use [`blend_overlay`]
/// to swap the roles of the two layers.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_hard_light
/// @variant type=vec3f
@must_use public fn blend_hard_light_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // Map each half of the source range to [0, 1]. Doubling is exact,
    // as is subtracting 1 from the doubled value when the source exceeds 0.5.
    let multiplied = 2.0 * source * backdrop;
    let screened = blend_screen_vec3f(2.0 * source - 1.0, backdrop);
    return select(screened, multiplied, source <= vec3f(0.5));
}

/// Returns `source` blended with `backdrop` using multiply in the shadows
/// of the backdrop and screen in its highlights.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b`$ where $`b \le 0.5`$, using multiply.
/// - $`s + t - s \cdot t`$ with $`t = 2 b - 1`$ where $`b > 0.5`$, using
///   screen.
///
/// With a mid-grey backdrop (`0.5`), the result is exactly the source.
/// With a black backdrop (`0`), the result is exactly black.
///
/// A white backdrop (`1`) stays white within the error bound below.
/// With a mid-grey source (`0.5`), the result matches the backdrop
/// within the same bound.
///
/// Use [`blend_hard_light`] to swap the roles of the layers.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_overlay
/// @variant type=f32
@must_use public fn blend_overlay_f32(source: f32, backdrop: f32) -> f32 {
    return blend_hard_light_f32(backdrop, source);
}

/// Returns `source` blended with `backdrop` using multiply in the shadows
/// of the backdrop and screen in its highlights.
///
/// Each RGB channel chooses between multiply and screen independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b`$ where $`b \le 0.5`$, using multiply.
/// - $`s + t - s \cdot t`$ with $`t = 2 b - 1`$ where $`b > 0.5`$, using
///   screen.
///
/// With a mid-grey backdrop (`0.5`), the result is exactly the source.
/// With a black backdrop (`0`), the result is exactly black.
///
/// A white backdrop (`1`) stays white within the error bound below.
/// With a mid-grey source (`0.5`), the result matches the backdrop
/// within the same bound.
///
/// Use [`blend_hard_light`] to swap the roles of the layers.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_overlay
/// @variant type=vec3f
@must_use public fn blend_overlay_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    return blend_hard_light_vec3f(backdrop, source);
}

/// Returns a soft light blend that gently darkens `backdrop` when `source`
/// is below `0.5` and lightens it when `source` is above `0.5`, though
/// rounding can erase or reverse a small change.
///
/// This function uses the soft light curve from W3C Compositing and
/// Blending. Some tools use a different curve for soft light.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b + b^2 \cdot (1 - 2 s)`$ where $`s \le 0.5`$.
/// - $`d \cdot (2 s - 1) + 2 b \cdot (1 - s)`$ where $`s > 0.5`$.
///
/// For $`b \le 0.25`$, $`d = ((16 b - 12) \cdot b + 4) \cdot b`$.
/// For $`b > 0.25`$, $`d = \sqrt{b}`$.
///
/// A mid-grey source (`0.5`) returns the backdrop exactly.
/// A black source (`0`) returns the rounded product $`b \cdot b`$.
/// A white source (`1`) returns $`d`$.
///
/// A black backdrop (`0`) stays exactly black. A white backdrop (`1`)
/// stays white within the error bound below.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result whose magnitude is at least 2^-126 (a normal `f32`) has a
/// relative error of at most `1e-6`.
///
/// @family blend_soft_light
/// @variant type=f32
@must_use public fn blend_soft_light_f32(source: f32, backdrop: f32) -> f32 {
    // In each selected branch, both terms are nonnegative. Adding them
    // preserves precision even when the result is close to black.

    // A darker source gives more weight to the square of the backdrop.
    let darkened = 2.0 * source * backdrop + backdrop * backdrop * (1.0 - 2.0 * source);

    // As the source lightens, the weight shifts to the curve value d.
    // Near black the polynomial rises more gently than the square root.
    // Both give 0.5 at a backdrop of 0.25.
    let polynomial = ((16.0 * backdrop - 12.0) * backdrop + 4.0) * backdrop;
    let curve = select(sqrt(backdrop), polynomial, backdrop <= 0.25);
    let lightened = curve * (2.0 * source - 1.0) + 2.0 * backdrop * (1.0 - source);

    return select(lightened, darkened, source <= 0.5);
}

/// Returns a soft light blend that gently darkens `backdrop` when `source`
/// is below `0.5` and lightens it when `source` is above `0.5`, though
/// rounding can erase or reverse a small change.
///
/// Blends each RGB channel independently.
///
/// This function uses the soft light curve from W3C Compositing and
/// Blending. Some tools use a different curve for soft light.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// - $`2 s \cdot b + b^2 \cdot (1 - 2 s)`$ where $`s \le 0.5`$.
/// - $`d \cdot (2 s - 1) + 2 b \cdot (1 - s)`$ where $`s > 0.5`$.
///
/// For $`b \le 0.25`$, $`d = ((16 b - 12) \cdot b + 4) \cdot b`$.
/// For $`b > 0.25`$, $`d = \sqrt{b}`$.
///
/// A mid-grey source (`0.5`) returns the backdrop exactly.
/// A black source (`0`) returns the rounded product $`b \cdot b`$.
/// A white source (`1`) returns $`d`$.
///
/// A black backdrop (`0`) stays exactly black. A white backdrop (`1`)
/// stays white within the error bound below.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result whose magnitude is at least 2^-126 (a normal `f32`) has a
/// relative error of at most `1e-6`.
///
/// @family blend_soft_light
/// @variant type=vec3f
@must_use public fn blend_soft_light_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // In each selected branch, both terms are nonnegative. Adding them
    // preserves precision even when the result is close to black.

    // A darker source gives more weight to the square of the backdrop.
    let darkened = 2.0 * source * backdrop + backdrop * backdrop * (1.0 - 2.0 * source);

    // As the source lightens, the weight shifts to the curve value d.
    // Near black the polynomial rises more gently than the square root.
    // Both give 0.5 at a backdrop of 0.25.
    let polynomial = ((16.0 * backdrop - 12.0) * backdrop + 4.0) * backdrop;
    let curve = select(sqrt(backdrop), polynomial, backdrop <= vec3f(0.25));
    let lightened = curve * (2.0 * source - 1.0) + 2.0 * backdrop * (1.0 - source);

    return select(lightened, darkened, source <= vec3f(0.5));
}

/// Returns `backdrop` brightened towards white as `source` gets lighter.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// \min\left(1,\ \frac{b}{1 - s}\right)
/// ```
///
/// With a black source (`0`), the result matches the backdrop within the
/// error bound below. A black backdrop stays black even under a white
/// source (`1`). Any other backdrop turns exactly white under a white
/// source, and white within the error bound wherever $`s \ge 1 - b`$.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is clamped to [0, 1].
///
/// If rounding puts an input just below `0`, the result matches that for
/// `0` within the error bound below. The same applies to inputs just
/// above `1`, which give the result for `1` within that bound.
///
/// Each result has an absolute error of at most `5e-7`.
///
/// @family blend_colour_dodge
/// @variant type=f32
@must_use public fn blend_colour_dodge_f32(source: f32, backdrop: f32) -> f32 {
    // At a source of 1, only a black backdrop gives a zero quotient.
    // All other results clamp to white.
    return saturate(backdrop / max(1.0 - source, f32(min_blend_divisor)));
}

/// Returns `backdrop` brightened towards white as `source` gets lighter.
///
/// Blends each RGB channel independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// \min\left(1,\ \frac{b}{1 - s}\right)
/// ```
///
/// With a black source (`0`), the result matches the backdrop within the
/// error bound below. A black backdrop stays black even under a white
/// source (`1`). Any other backdrop turns exactly white under a white
/// source, and white within the error bound wherever $`s \ge 1 - b`$.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is clamped to [0, 1].
///
/// If rounding puts an input just below `0`, the result matches that for
/// `0` within the error bound below. The same applies to inputs just
/// above `1`, which give the result for `1` within that bound.
///
/// Each result has an absolute error of at most `5e-7`.
///
/// @family blend_colour_dodge
/// @variant type=vec3f
@must_use public fn blend_colour_dodge_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // At a source of 1, only a black backdrop gives a zero quotient.
    // All other results clamp to white.
    return saturate(backdrop / max(1.0 - source, vec3f(min_blend_divisor)));
}

/// Returns `backdrop` darkened towards black as `source` gets darker.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// 1 - \min\left(1,\ \frac{1 - b}{s}\right)
/// ```
///
/// With a white source (`1`), the result matches the backdrop within the
/// error bound below. A white backdrop stays white even under a black
/// source (`0`). Any other backdrop turns exactly black under a black
/// source, and black within the error bound wherever $`s \le 1 - b`$.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is clamped to [0, 1].
///
/// If rounding puts an input just below `0`, the result matches that for
/// `0` within the error bound below. The same applies to inputs just
/// above `1`, which give the result for `1` within that bound.
///
/// Each result has an absolute error of at most `5e-7`.
///
/// @family blend_colour_burn
/// @variant type=f32
@must_use public fn blend_colour_burn_f32(source: f32, backdrop: f32) -> f32 {
    // At a source of 0, only a white backdrop gives a zero quotient and
    // stays white. All other results clamp to black after subtraction.
    return saturate(1.0 - (1.0 - backdrop) / max(source, f32(min_blend_divisor)));
}

/// Returns `backdrop` darkened towards black as `source` gets darker.
///
/// Blends each RGB channel independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// 1 - \min\left(1,\ \frac{1 - b}{s}\right)
/// ```
///
/// With a white source (`1`), the result matches the backdrop within the
/// error bound below. A white backdrop stays white even under a black
/// source (`0`). Any other backdrop turns exactly black under a black
/// source, and black within the error bound wherever $`s \le 1 - b`$.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is clamped to [0, 1].
///
/// If rounding puts an input just below `0`, the result matches that for
/// `0` within the error bound below. The same applies to inputs just
/// above `1`, which give the result for `1` within that bound.
///
/// Each result has an absolute error of at most `5e-7`.
///
/// @family blend_colour_burn
/// @variant type=vec3f
@must_use public fn blend_colour_burn_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // At a source of 0, only a white backdrop gives a zero quotient and
    // stays white. All other results clamp to black after subtraction.
    return saturate(1.0 - (1.0 - backdrop) / max(source, vec3f(min_blend_divisor)));
}

/// Returns the magnitude of the difference between `source` and `backdrop`.
///
/// The absolute difference is $`|s - b|`$, where $`s`$ is `source` and $`b`$
/// is `backdrop`. Swapping the inputs gives the same result. Equal values
/// give black, so differences stand out when comparing two images.
///
/// For values in [0, 1], a black source (`0`) leaves the backdrop unchanged
/// and a white source (`1`) inverts it. The same formula applies outside
/// [0, 1].
///
/// Each result has a relative error of at most `1.2e-7`.
///
/// @family blend_difference
/// @variant type=f32
@must_use public fn blend_difference_f32(source: f32, backdrop: f32) -> f32 {
    return abs(source - backdrop);
}

/// Returns the magnitude of the difference between `source` and `backdrop`.
///
/// Blends each RGB channel independently.
///
/// The absolute difference is $`|s - b|`$, where $`s`$ is `source` and $`b`$
/// is `backdrop`. Swapping the inputs gives the same result. Equal values
/// give black, so differences stand out when comparing two images.
///
/// For values in [0, 1], a black source (`0`) leaves the backdrop unchanged
/// and a white source (`1`) inverts it. The same formula applies outside
/// [0, 1].
///
/// Each result has a relative error of at most `1.2e-7`.
///
/// @family blend_difference
/// @variant type=vec3f
@must_use public fn blend_difference_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    return abs(source - backdrop);
}

/// Returns a lower-contrast version of [`blend_difference`].
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// s + b - 2 s \cdot b
/// ```
///
/// A black source (`0`) returns the backdrop exactly. A white source (`1`)
/// inverts it. Swapping the inputs gives the same result.
///
/// Mid-grey (`0.5`) in either layer gives `0.5` within the error bound
/// below, whatever the other layer contains. With two mid-grey layers,
/// exclusion gives mid-grey and [`blend_difference`] gives black.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_exclusion
/// @variant type=f32
@must_use public fn blend_exclusion_f32(source: f32, backdrop: f32) -> f32 {
    // Adding two nonnegative terms avoids subtracting nearly equal values
    // when both inputs are close to white.
    return source * (1.0 - backdrop) + backdrop * (1.0 - source);
}

/// Returns a lower-contrast version of [`blend_difference`].
///
/// Blends each RGB channel independently.
///
/// Let $`s`$ be `source` and $`b`$ be `backdrop`. The result is
///
/// ```math
/// s + b - 2 s \cdot b
/// ```
///
/// A black source (`0`) returns the backdrop exactly. A white source (`1`)
/// inverts it. Swapping the inputs gives the same result.
///
/// Mid-grey (`0.5`) in either layer gives `0.5` within the error bound
/// below, whatever the other layer contains. With two mid-grey layers,
/// exclusion gives mid-grey and [`blend_difference`] gives black.
///
/// Requires each component of `source` and `backdrop` in [0, 1]. The result
/// is not clamped, so rounding can leave it slightly above `1`.
///
/// Each result has an absolute error of at most `3e-7`.
///
/// @family blend_exclusion
/// @variant type=vec3f
@must_use public fn blend_exclusion_vec3f(source: vec3f, backdrop: vec3f) -> vec3f {
    // Adding two nonnegative terms avoids subtracting nearly equal values
    // when both inputs are close to white.
    return source * (1.0 - backdrop) + backdrop * (1.0 - source);
}

// The hue, saturation, colour, and luminosity modes work on a colour's chroma:
// the colour minus its smallest component. The largest component of a chroma
// is the specification's `Sat`, and the chroma of a grey is exactly zero.
// Subtracting a grey changes neither hue nor saturation, and `with_luminosity`
// sets the brightness afterwards.

fn min_component(colour: vec3f) -> f32 {
    return min(colour.r, min(colour.g, colour.b));
}

fn max_component(colour: vec3f) -> f32 {
    return max(colour.r, max(colour.g, colour.b));
}

fn chroma(colour: vec3f) -> vec3f {
    return colour - min_component(colour);
}

// The specification's `Lum`. Weighting the chroma instead of the colour keeps
// the luminosity of a grey exact.
fn luminosity(colour: vec3f) -> f32 {
    return min_component(colour) + dot(chroma(colour), luminosity_weights);
}

// The specification's `SetSat`: scales a chroma to a new saturation. A grey
// has no hue to scale, so its chroma stays zero.
fn with_saturation(colour_chroma: vec3f, saturation: f32) -> vec3f {
    return colour_chroma * (saturation / max(max_component(colour_chroma), min_blend_divisor));
}

// The specification's `SetLum`, including `ClipColor`: shifts a chroma to the
// luminosity `level`, then scales it towards that grey if it leaves [0, 1].
fn with_luminosity(colour_chroma: vec3f, level: f32) -> vec3f {
    // The darkest component lies `below` under the grey level, and the
    // lightest lies `above` over it.
    let below = dot(colour_chroma, luminosity_weights);
    let above = max_component(colour_chroma) - below;

    // The saturation is at most 1, so at most one of these limits applies.
    let fit_black = level / max(below, min_blend_divisor);
    let fit_white = (1.0 - level) / max(above, min_blend_divisor);
    let scale = min(1.0, min(fit_black, fit_white));

    return saturate(level + (colour_chroma - below) * scale);
}

/// Returns the hue of `source` with the saturation and brightness of
/// `backdrop`.
///
/// Saturation here is the largest component minus the smallest. A grey in
/// either layer gives a grey with the brightness of the backdrop. A source that
/// is only nearly grey still sets the hue at full strength, so noise in such a
/// source can show up as strong colour.
///
/// Uses the W3C Compositing and Blending formula, so sRGB-encoded inputs match
/// CSS. Brightness is the specification's luminosity,
/// $`0.3 r + 0.59 g + 0.11 b`$. These weights are meant for encoded colours and
/// differ from those of [`luminance`](nibe_gpu::colour::luminance::luminance),
/// which measures linear light.
///
/// Where the combination falls outside [0, 1], the colour moves towards grey
/// until it fits. This keeps the brightness but lowers the saturation.
///
/// Pass straight colours, not premultiplied by alpha. Components of `source`
/// and `backdrop` outside [0, 1] are clamped first, and the result is clamped
/// to [0, 1].
///
/// Each component of the result has an absolute error of at most `8e-6`.
@must_use public fn blend_hue(source: vec3f, backdrop: vec3f) -> vec3f {
    // Clamping turns a white that rounded to just above 1 in one channel back
    // into a grey. Otherwise it would set a strong hue.
    let s = saturate(source);
    let b = saturate(backdrop);
    return with_luminosity(with_saturation(chroma(s), max_component(chroma(b))), luminosity(b));
}

/// Returns the saturation of `source` with the hue and brightness of
/// `backdrop`.
///
/// Saturation here is the largest component minus the smallest. A grey source
/// removes the colour from the backdrop. A grey backdrop has no hue to
/// strengthen, so it stays unchanged within the error below. A backdrop that is
/// only nearly grey can become strongly coloured.
///
/// Uses the W3C Compositing and Blending formula, so sRGB-encoded inputs match
/// CSS. Brightness is the specification's luminosity,
/// $`0.3 r + 0.59 g + 0.11 b`$. These weights are meant for encoded colours and
/// differ from those of [`luminance`](nibe_gpu::colour::luminance::luminance),
/// which measures linear light.
///
/// Where the combination falls outside [0, 1], the colour moves towards grey
/// until it fits. This keeps the brightness but lowers the saturation.
///
/// Pass straight colours, not premultiplied by alpha. Components of `source`
/// and `backdrop` outside [0, 1] are clamped first, and the result is clamped
/// to [0, 1].
///
/// Each component of the result has an absolute error of at most `8e-6`.
@must_use public fn blend_saturation(source: vec3f, backdrop: vec3f) -> vec3f {
    let s = saturate(source);
    let b = saturate(backdrop);
    return with_luminosity(with_saturation(chroma(b), max_component(chroma(s))), luminosity(b));
}

/// Returns the hue and saturation of `source` with the brightness of
/// `backdrop`.
///
/// Use this to colour a grey image, or to tint a coloured one while keeping its
/// light and dark detail. A grey source removes the colour from the backdrop. A
/// black or white backdrop stays unchanged within the error below.
///
/// To take the brightness from the source instead, use [`blend_luminosity`]. To
/// tint linear-light colours, see
/// [`tint_preserve_luminance`](nibe_gpu::colour::adjust::tint_preserve_luminance).
///
/// Uses the W3C Compositing and Blending formula, so sRGB-encoded inputs match
/// CSS. Brightness is the specification's luminosity,
/// $`0.3 r + 0.59 g + 0.11 b`$. These weights are meant for encoded colours and
/// differ from those of [`luminance`](nibe_gpu::colour::luminance::luminance),
/// which measures linear light.
///
/// Where the combination falls outside [0, 1], the colour moves towards grey
/// until it fits. This keeps the brightness but lowers the saturation.
///
/// Pass straight colours, not premultiplied by alpha. Components of `source`
/// and `backdrop` outside [0, 1] are clamped first, and the result is clamped
/// to [0, 1].
///
/// Each component of the result has an absolute error of at most `8e-6`.
@must_use public fn blend_colour(source: vec3f, backdrop: vec3f) -> vec3f {
    return with_luminosity(chroma(saturate(source)), luminosity(saturate(backdrop)));
}

/// Returns the brightness of `source` with the hue and saturation of
/// `backdrop`.
///
/// This is [`blend_colour`] with the roles of the layers swapped. A black or
/// white source gives black or white within the error below. A grey backdrop
/// gives a grey with the brightness of the source.
///
/// Uses the W3C Compositing and Blending formula, so sRGB-encoded inputs match
/// CSS. Brightness is the specification's luminosity,
/// $`0.3 r + 0.59 g + 0.11 b`$. These weights are meant for encoded colours and
/// differ from those of [`luminance`](nibe_gpu::colour::luminance::luminance),
/// which measures linear light.
///
/// Where the combination falls outside [0, 1], the colour moves towards grey
/// until it fits. This keeps the brightness but lowers the saturation.
///
/// Pass straight colours, not premultiplied by alpha. Components of `source`
/// and `backdrop` outside [0, 1] are clamped first, and the result is clamped
/// to [0, 1].
///
/// Each component of the result has an absolute error of at most `8e-6`.
@must_use public fn blend_luminosity(source: vec3f, backdrop: vec3f) -> vec3f {
    return blend_colour(backdrop, source);
}

/// Returns the premultiplied colour of `source` drawn over `backdrop`.
///
/// Use Porter-Duff source-over to let the backdrop show through transparent
/// areas of the source. For each input, put alpha in the fourth component
/// and multiply red, green, and blue by that alpha. To fade the source,
/// multiply all four premultiplied components by the desired opacity.
///
/// With $`s`$ for `source`, $`b`$ for `backdrop`, and $`s_a`$ for `source.a`,
/// the result is
///
/// ```math
/// s + b \cdot (1 - s_a)
/// ```
///
/// The formula applies to all four components. The resulting alpha gives
/// the combined coverage of both layers. An opaque source (alpha `1`)
/// returns `source` exactly. A fully transparent source (all zeros)
/// returns `backdrop` exactly. If the source has alpha `0` and a nonzero
/// RGB colour, it adds that colour to the backdrop without hiding any of it.
///
/// Requires `source.a` in [0, 1]. Red, green, and blue may exceed `1`, as
/// they do for HDR colours. The result is not clamped.
///
/// For components in [0, 1], each component of the result has an absolute
/// error of at most `3e-7`.
@must_use public fn source_over(source: vec4f, backdrop: vec4f) -> vec4f {
    return source + backdrop * (1.0 - source.a);
}

/// Returns the part of `source` that lies inside `backdrop`.
///
/// Use Porter-Duff source-in to mask the source with the backdrop's alpha.
/// The backdrop's colour does not appear in the result. For destination-in,
/// which masks the backdrop with the source, swap the arguments.
///
/// `source` and the result are premultiplied. The result is
/// `source * backdrop.a`, for all four components. Where `backdrop.a` is `0`,
/// the result is all zeros. Where it is `1`, the result is exactly `source`.
///
/// Requires `backdrop.a` in [0, 1]. Red, green, and blue may exceed `1`. The
/// result is not clamped.
///
/// Each result component whose magnitude is at least 2^-126 (a normal `f32`)
/// has a relative error of at most `1.2e-7`.
@must_use public fn source_in(source: vec4f, backdrop: vec4f) -> vec4f {
    return source * backdrop.a;
}

/// Returns the part of `source` that lies outside `backdrop`.
///
/// Use Porter-Duff source-out to cut the shape of the backdrop out of the
/// source. The backdrop's colour does not appear in the result. For
/// destination-out, which erases the backdrop with the source, swap the
/// arguments.
///
/// `source` and the result are premultiplied. The result is
/// `source * (1 - backdrop.a)`, for all four components. Where `backdrop.a` is
/// `0`, the result is exactly `source`. Where it is `1`, the result is all
/// zeros.
///
/// Requires `backdrop.a` in [0, 1]. Red, green, and blue may exceed `1`. The
/// result is not clamped.
///
/// Each result component whose magnitude is at least 2^-126 (a normal `f32`)
/// has a relative error of at most `3e-7`.
@must_use public fn source_out(source: vec4f, backdrop: vec4f) -> vec4f {
    return source * (1.0 - backdrop.a);
}

/// Returns `source` drawn over `backdrop`, but only where the backdrop already
/// is.
///
/// Use Porter-Duff source-atop to paint shading or a decal onto a shape
/// without spilling past its edges. For destination-atop, swap the arguments.
///
/// Both inputs and the result are premultiplied. With $`s`$ for `source`,
/// $`b`$ for `backdrop`, and $`s_a`$ and $`b_a`$ for their alphas, the red,
/// green, and blue of the result are
///
/// ```math
/// s \cdot b_a + b \cdot (1 - s_a)
/// ```
///
/// The result's alpha is exactly `backdrop.a`. An all-zero source returns
/// `backdrop` exactly. An all-zero backdrop gives all zeros.
///
/// Requires both alphas in [0, 1]. Red, green, and blue may exceed `1`. The
/// result is not clamped.
///
/// When every colour component lies between `0` and its own alpha, each
/// component of the result has an absolute error of at most `3e-7`.
@must_use public fn source_atop(source: vec4f, backdrop: vec4f) -> vec4f {
    // The same formula gives `backdrop.a` for alpha. Copying it avoids rounding.
    return vec4f(source.rgb * backdrop.a + backdrop.rgb * (1.0 - source.a), backdrop.a);
}

/// Returns each layer only where the other one is absent.
///
/// Use Porter-Duff XOR to combine two shapes and cut out their overlap.
/// Swapping the inputs gives the same result.
///
/// Both inputs and the result are premultiplied. With $`s`$ for `source`,
/// $`b`$ for `backdrop`, and $`s_a`$ and $`b_a`$ for their alphas, the result
/// is
///
/// ```math
/// s \cdot (1 - b_a) + b \cdot (1 - s_a)
/// ```
///
/// The formula applies to all four components. Two opaque layers give all
/// zeros. If one layer is all zeros, the result is exactly the other layer.
///
/// Requires both alphas in [0, 1]. Red, green, and blue may exceed `1`. The
/// result is not clamped.
///
/// When every colour component lies between `0` and its own alpha, each
/// component of the result has an absolute error of at most `3e-7`.
@must_use public fn source_xor(source: vec4f, backdrop: vec4f) -> vec4f {
    return source * (1.0 - backdrop.a) + backdrop * (1.0 - source.a);
}

/// Returns the sum of `source` and `backdrop`, with each component limited to
/// `1`.
///
/// Use this for glows and other added light, or to cross-fade two layers. When
/// one premultiplied layer is scaled by `t` and the other by `1 - t`, areas
/// where both are opaque stay opaque. This is `plus-lighter` in CSS. Swapping
/// the inputs gives the same result.
///
/// Both inputs and the result are premultiplied. The sum and the limit apply
/// to all four components, including alpha. A source with alpha `0` and a
/// nonzero RGB colour brightens the backdrop without adding coverage.
///
/// To keep HDR colours above `1`, limit only alpha:
/// `vec4f(source.rgb + backdrop.rgb, min(source.a + backdrop.a, 1.0))`.
///
/// For nonnegative components, each component of the result has an absolute
/// error of at most `1.2e-7`.
@must_use public fn plus_lighter(source: vec4f, backdrop: vec4f) -> vec4f {
    return min(source + backdrop, vec4f(1.0));
}

/// Returns `source` drawn over `backdrop`, showing `blended` where the two
/// overlap.
///
/// Use this to apply a blend mode when either layer is translucent. For
/// `blended`, pass the result of any `blend_*` mode on the two layers' straight
/// colours. [`unpremultiply`] gives these. Apply `saturate` to its RGB, since it
/// can round slightly above `1` and many modes require [0, 1].
///
/// `source`, `backdrop`, and the result are premultiplied by alpha. `blended`
/// is not. With $`s`$ for `source`, $`b`$ for `backdrop`, $`s_a`$ and $`b_a`$
/// for their alphas, and $`m`$ for `blended`, the red, green, and blue of the
/// result are
///
/// ```math
/// s \cdot (1 - b_a) + b \cdot (1 - s_a) + s_a \cdot b_a \cdot m
/// ```
///
/// The resulting alpha is $`s_a + b_a - s_a \cdot b_a`$, as for
/// [`source_over`].
///
/// - Two opaque layers give exactly `blended`.
/// - If one layer is all zeros, the result is exactly the other layer, whatever
///   `blended` is.
/// - If the source has alpha `0` and a nonzero RGB colour, it adds light only
///   where the backdrop is not opaque. Use [`source_over`] or [`plus_lighter`]
///   to add light everywhere.
///
/// Requires both alphas in [0, 1]. Red, green, and blue may exceed `1`, though
/// most blend modes do not accept such colours. The result is not clamped.
///
/// When every premultiplied component lies between `0` and its own alpha, and
/// `blended` lies in [0, 1], each component of the result has an absolute
/// error of at most `5e-7`, plus any error in `blended`.
@must_use public fn source_over_blended(source: vec4f, backdrop: vec4f, blended: vec3f) -> vec4f {
    let overlap = source.a * backdrop.a;
    return source * (1.0 - backdrop.a) + backdrop * (1.0 - source.a)
        + vec4f(blended, 1.0) * overlap;
}

/// Returns `colour` with its red, green, and blue divided by its alpha.
///
/// Use this to turn a premultiplied colour into a straight one, for example
/// before applying a blend mode. Alpha is returned unchanged.
///
/// With alpha `0`, there is no straight colour to recover, so `colour` is
/// returned unchanged. A fully transparent colour (all zeros) stays all zeros.
///
/// Requires `colour.a` to be zero or positive. The result is not clamped.
/// Rounding can leave a component slightly above `1`, and a component larger
/// than alpha gives a result above `1`. Apply `saturate` if you need [0, 1].
///
/// A low alpha magnifies any rounding already in `colour`. For example, a soft
/// tint stored at low alpha with 8 bits per channel can come back as a strong
/// one, and [`blend_hue`] would treat it as a real hue. Store
/// premultiplied layers with more bits, such as `rgba16float`, to avoid this.
///
/// Each result component whose magnitude is at least 2^-126 (a normal `f32`)
/// has a relative error of at most `3e-7`.
@must_use public fn unpremultiply(colour: vec4f) -> vec4f {
    let divisor = select(1.0, colour.a, colour.a > 0.0);
    return vec4f(colour.rgb / divisor, colour.a);
}
