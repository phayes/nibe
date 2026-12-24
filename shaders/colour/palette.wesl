// Generated from src/shaders/colour/palette.wesl.j2. Do not edit.
//! Generate smoothly cycling RGB colours from a position or time value.

import nibe_gpu::math::consts::below_pi_f32;
import nibe_gpu::signal::window::lanczos_window_vec3f;

/// Returns an RGB colour at position `t` in Inigo Quilez's cosine palette,
/// which smoothly varies each colour channel using:
///
/// ```math
/// a + b \cos\left(2\pi (c t + d)\right)
/// ```
///
/// Use `t` as a position or time value. The components of each vector control
/// red, green, and blue separately:
///
/// - `a` sets the centre value of each channel.
/// - `b` sets how far each channel swings from its centre. The endpoints are
///   `a - b` and `a + b`; a negative `b` reverses the swing.
/// - `c` sets the number of cycles per unit of `t`. Whole numbers make the
///   palette repeat exactly over `t` in [0, 1], up to rounding.
/// - `d` shifts each channel's starting point, measured in cycles. With
///   `d = 0`, the colour at `t = 0` is `a + b`.
///
/// Choose `a` and `b` in the RGB colour space you want to use. The function
/// does no colour-space conversion: parameters chosen for linear RGB produce
/// linear RGB, while parameters chosen for encoded sRGB produce encoded sRGB.
///
/// Each channel is within about $`|b| \cdot 2^{-11}`$ of the exact palette for
/// the rounded phase `c * t + d`, plus rounding error. This bound accounts
/// for the error WGSL permits in `cos`. The phase is the cycle position
/// `c * t + d`; adding whole cycles to its rounded value does not change the
/// colour, regardless of the phase magnitude.
///
/// Large phase values make smooth changes harder to represent. About
/// $`23 - \log_2(|c t + d|)`$ bits of a cycle remain in the phase. At a
/// magnitude of 2^23 or more, the rounded phase contains
/// only whole cycles, so the result is `a + b` within the error bound above.
/// Keep the phase small for smooth changes: for example, pass `fract(t)`
/// when each component of `c` is a whole number.
///
/// Known issue: on NVIDIA GPUs with Vulkan, a channel's error can slightly
/// exceed the bound above when its phase is a shader constant thousands of
/// cycles from zero. Keep the phase small or read inputs from a buffer. See
/// [known issues](../known_issues.md#large-constant-inputs-on-nvidia-with-vulkan).
@must_use public fn cosine_palette(t: f32, a: vec3f, b: vec3f, c: vec3f, d: vec3f) -> vec3f {
    // Wrap each phase to one cycle, then shift it by half a turn to put
    // the cosine argument in [-π, π], where WGSL bounds its error.
    // Subtract the cosine term to undo the sign change from that shift.
    let half_turns = 2.0 * fract(c * t + d) - 1.0;
    return a - b * cos(below_pi_f32 * half_turns);
}

/// Returns the average RGB colour of [`cosine_palette`] over an interval
/// centred on `t`. Averaging helps reduce noise and moiré patterns when `t`
/// changes quickly between pixels or samples.
///
/// Pass the full length of the interval as `width`, in the same units as `t`.
/// Only its magnitude matters. For example, a width of 0.5 averages colours
/// from $`t - 0.25`$ to $`t + 0.25`$. A width of 0 returns the colour of
/// [`cosine_palette`] at `t`.
///
/// Use the change in `t` from one sample to the next as `width`. In a fragment
/// shader, `fwidth(t)` estimates how much `t` varies across a pixel. Compute
/// it before wrapping `t` with `fract` so the jump at each wrap doesn't
/// inflate the estimate.
///
/// `fwidth` adds the absolute change of `t` across one pixel horizontally
/// and one vertically. For a steady change in `t`, the interval covers
/// about one pixel's worth of change along either axis and up to about
/// 1.4 pixels' worth when `t` changes diagonally.
///
/// As in [`cosine_palette`], `a` sets each channel's centre, `b` its swing,
/// `c` its cycles per unit of `t`, and `d` its starting phase in cycles.
/// Averaging scales the swing by a weight $`w`$. For each channel, let
/// $`x = c \cdot \text{width}`$, so $`|x|`$ counts the cycles in the interval.
///
/// ```math
/// a + b \, w \cos\left(2\pi (c t + d)\right),
/// \qquad w = \frac{\sin(\pi x)}{\pi x}
/// ```
///
/// - At $`x = 0`$, the weight is 1. A channel with zero frequency keeps
///   its colour at any width.
/// - Over the first cycle the weight falls to about 0.64 at half a cycle
///   and to 0 at one cycle. Every positive whole number of cycles averages
///   the channel to its centre `a`.
/// - Beyond one cycle, the weight stays within $`1 / (\pi |x|)`$ of zero.
///   It is negative between each odd cycle count and the next even one,
///   reaching about -0.22 near 1.43 cycles. A negative weight reverses
///   the swing around `a`. For example, if the channel is above `a` at
///   `t`, its average is below `a`.
///
/// The weight is within about 2^-21 of its exact value. For the rounded
/// phase `c * t + d`, each channel is within about
/// $`|b| \cdot (|w| \cdot 2^{-11} + 2^{-21})`$ of the exact average, plus
/// rounding error. This includes the error WGSL allows in `cos`. The same
/// limits on large phases apply as in [`cosine_palette`].
@must_use
public fn cosine_palette_filtered(
    t: f32,
    a: vec3f,
    b: vec3f,
    c: vec3f,
    d: vec3f,
    width: f32,
) -> vec3f {
    // Reversing the interval or the direction of a cycle leaves the weight
    // unchanged, so use the magnitude of each channel's cycle count.
    let cycles = abs(c * width);

    // Subtract the nearest even number of cycles. This preserves the sine
    // and puts the remainder `r` in [-1, 1]. Map that range to [0, 1] so
    // the Lanczos window evaluates `sin(πr) / (πr)`, with value 1 at zero.
    let remainder = cycles - 2.0 * round(0.5 * cycles);
    let lobe = lanczos_window_vec3f(0.5 + 0.5 * remainder);

    // Up to one cycle the window already gives the weight. Beyond that,
    // multiply by `r / cycles` to restore the full denominator and the sign.
    // `max` avoids dividing by zero even when `select` discards the quotient.
    let rescale = select(remainder / max(cycles, vec3f(1.0)), vec3f(1.0), cycles <= vec3f(1.0));
    return cosine_palette(t, a, b * (lobe * rescale), c, d);
}
