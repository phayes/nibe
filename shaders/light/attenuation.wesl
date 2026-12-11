// Generated from src/shaders/light/attenuation.wesl.j2. Do not edit.
//! Compute how a light's brightness falls off with distance from the light.
//!
//! Light from a point spreads over a sphere whose area grows with the square
//! of its radius, so the illuminance it delivers falls as one over the squared
//! distance. That never reaches zero, so a renderer that gives each light a
//! limited range of influence also fades it out smoothly before that range.
//!
//! - [`inverse_square_attenuation`] gives the physical falloff, limited near
//!   the light so it stays finite.
//! - [`range_falloff_window`] fades from 1 at the light to 0 at a chosen
//!   range.
//! - [`windowed_inverse_square_attenuation`] multiplies the two, the usual
//!   falloff for point and spot lights.
//!
//! Each function takes the squared distance, which is `dot(offset, offset)`
//! for the offset between the light and the shaded point, so no square root
//! is needed. Multiply the result by the light's intensity, in candela for a
//! physically based renderer, to get the illuminance at the point.
//!
//! ```wesl
//! import nibe_gpu::light::attenuation::windowed_inverse_square_attenuation_f32;
//!
//! fn point_light_illuminance(light_position: vec3f, intensity: f32, range: f32, position: vec3f) -> f32 {
//!     let offset = light_position - position;
//!     let distance_squared = dot(offset, offset);
//!     return intensity * windowed_inverse_square_attenuation_f32(distance_squared, range, 0.01);
//! }
//! ```

/// Returns one over `distance_squared`, the inverse-square falloff of light
/// with distance, limited to the value at `min_distance`.
///
/// The result is
///
/// ```math
/// \frac{1}{\max(d^2, d_{min}^2)}
/// ```
///
/// - `distance_squared` is the squared distance from the light. It must not
///   be negative.
/// - `min_distance` is the distance within which the falloff stops growing,
///   to keep the result finite at the light. It must be positive. Choose it
///   for the scale of your scene, such as a centimetre (`0.01` in a scene
///   measured in metres) or the radius of the light's bulb.
///
/// The falloff never reaches zero. Use
/// [`windowed_inverse_square_attenuation`] to fade a light out at a limited
/// range.
///
/// @family inverse_square_attenuation
/// @variant type=f32
@must_use
public fn inverse_square_attenuation_f32(distance_squared: f32, min_distance: f32) -> f32 {
    return 1.0 / max(distance_squared, min_distance * min_distance);
}

/// Returns a smooth factor that falls from 1 at the light to 0 at distance
/// `range`, and stays 0 beyond it.
///
/// With $`x = d^2 / r^2`$, the squared distance as a fraction of the squared
/// range, the result is
///
/// ```math
/// \left(1 - \min(x, 1)^2\right)^2
/// ```
///
/// - `distance_squared` is the squared distance from the light. It must not
///   be negative.
/// - `range` is the distance at which the factor reaches 0. It must be
///   positive.
///
/// The factor stays close to 1 near the light, so it changes the physical
/// falloff little there, and it reaches 0 with zero slope, so a light's edge
/// leaves no visible ring. Use it to limit a light's influence, for example to
/// cull it from tiles or clusters beyond its range.
///
/// @family range_falloff_window
/// @variant type=f32
@must_use public fn range_falloff_window_f32(distance_squared: f32, range: f32) -> f32 {
    // Limiting the squared distance first keeps the ratio at most 1, so a
    // point far beyond a short range cannot overflow when squared.
    let range_squared = range * range;
    let x = min(distance_squared, range_squared) / range_squared;
    let fade = 1.0 - x * x;
    return fade * fade;
}

/// Returns the inverse-square falloff of light with distance, faded to 0 at
/// distance `range`.
///
/// The result is
/// [`inverse_square_attenuation(distance_squared, min_distance)`](nibe_gpu::light::attenuation::inverse_square_attenuation)
/// multiplied by
/// [`range_falloff_window(distance_squared, range)`](nibe_gpu::light::attenuation::range_falloff_window).
///
/// - `distance_squared` is the squared distance from the light. It must not
///   be negative.
/// - `range` is the distance at which the result reaches 0. It must be
///   positive.
/// - `min_distance` is the distance within which the falloff stops growing,
///   to keep the result finite at the light. It must be positive.
///
/// @family windowed_inverse_square_attenuation
/// @variant type=f32
@must_use
public fn windowed_inverse_square_attenuation_f32(
    distance_squared: f32,
    range: f32,
    min_distance: f32,
) -> f32 {
    return inverse_square_attenuation_f32(distance_squared, min_distance)
        * range_falloff_window_f32(distance_squared, range);
}
