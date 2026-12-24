// Generated from src/shaders/light/soft_shadow.wesl.j2. Do not edit.
//! Estimate how much of a round light is visible from a point. Use the
//! result to shade the point with a soft shadow.
//!
//! Near the edge of a shadow, an object blocks only part of the light.
//! Imagine a cone that widens from the point towards the light's rim.
//! A single ray towards the light's centre is enough to estimate the shadow.
//! At each step, the ray compares the distance to the nearest surface with
//! the cone's radius. You don't need to cast random rays or blur the result.
//!
//! Supply a signed distance function (SDF) for your scene. It gives the
//! distance to the nearest surface, positive outside objects and negative
//! inside. You can build one with [`sdf::primitives`](sdf.md#module-sdfprimitives).
//! Leave the light itself out of the scene.
//!
//! 1. Create a ray with [`soft_shadow_begin`].
//! 2. While [`soft_shadow_done`] is false, evaluate your SDF at
//!    [`soft_shadow_point`] and pass the result to [`soft_shadow_step`].
//!    Keep the ray it returns.
//! 3. Multiply the light's contribution by [`soft_shadow_visibility`].
//!
//! ```wesl
//! import nibe_gpu::light::soft_shadow::{
//!     soft_shadow_begin, soft_shadow_done, soft_shadow_point, soft_shadow_step, soft_shadow_visibility,
//! };
//! import nibe_gpu::sdf::primitives::{sdf_plane, sdf_sphere};
//!
//! // Combine the ground and a ball above it by taking the smaller distance.
//! fn scene_distance(point: vec3f) -> f32 {
//!     let ground = sdf_plane(point, vec3f(0.0, 1.0, 0.0), 0.0);
//!     return min(ground, sdf_sphere(point - vec3f(0.0, 0.5, 0.0), 0.3));
//! }
//!
//! // Partial shadows give values between 0 (fully hidden) and 1 (fully visible).
//! fn light_visibility(point: vec3f, light_centre: vec3f, light_radius: f32) -> f32 {
//!     let max_step = distance(point, light_centre);
//!     var ray = soft_shadow_begin(point, light_centre, light_radius, 0.15, 0.15, max_step);
//!     for (var i = 0u; i < 32u && !soft_shadow_done(ray); i++) {
//!         ray = soft_shadow_step(ray, scene_distance(soft_shadow_point(ray)));
//!     }
//!     return soft_shadow_visibility(ray);
//! }
//! ```
//!
//! Set a step limit even when you check [`soft_shadow_done`]. A ray that
//! runs close to a surface can take many short steps.
//!
//! ### Choosing distances
//!
//! Measure all distances in scene units. The example suits objects at least
//! 0.6 units thick with the light's centre up to 4.5 units away.
//!
//! - Set `min_step` to about a quarter of the thickness of the thinnest object
//!   that should cast a shadow. Shorter steps follow sharp corners more
//!   closely but require more samples.
//! - For the first sample, try setting `start` equal to `min_step`.
//!   Sampling a little way off the surface helps prevent rounding or SDF
//!   errors from making it shadow itself. Increase `start` if you see dark
//!   specks on lit surfaces. Reduce it if shadows look detached from objects.
//! - Set `max_step` to the distance to the light's centre if your SDF never
//!   overestimates the distance to a surface. Otherwise, choose a value
//!   smaller than both the narrowest gap and the thinnest object the ray
//!   could skip.
//!
//! Allow enough steps to reach the light. If the loop ends early, the ray
//! can miss an object and leave a point lit when it should be in shadow.
//! For a limit of `n` steps, from 2 to 1000, the ray always finishes if
//! `min_step` is at least the distance to the light's centre divided by
//! `n - 1`. With [`soft_shadow_jitter`], double this minimum because jitter
//! can halve each step.
//!
//! ### Accuracy
//!
//! The estimate treats the nearest object's outline as a straight edge
//! across the light. The table compares the estimate with the actual
//! visible fraction for a light whose radius was 1/8 of the distance to
//! its centre. The measurements used very short steps. An error of 0.03
//! means 3 percentage points of visibility.
//!
//! | Object | Largest error |
//! | --- | --- |
//! | Edge of a thick wall | 0.03 too bright |
//! | Ball that looks 4 times as wide as the light | 0.03 too dark |
//! | Ball that looks 2 times as wide as the light | 0.06 too dark |
//! | Ball that looks as wide as the light | 0.13 too dark |
//! | Ball that looks half as wide as the light | 0.56 too dark |
//!
//! Using the example's step settings increased the largest error for the
//! wall to 0.04. With very short steps and a light radius of 3/8 of the
//! distance to the centre, the wall error reached 0.07.
//!
//! ### Where the estimate can be misleading
//!
//! - Small objects can cast shadows that are too dark. Even a speck seen
//!   against the centre of the light appears to block about half of it.
//! - Thin objects can cast shadows that are too light. For full shadow, an
//!   object must be at least as thick along the ray as the cone is wide
//!   at the sample. A thin sheet across the ray blocks about half the
//!   light in the estimate.
//! - Only the sample that blocks the most light counts. If two objects
//!   cover opposite sides of the light, their shadows don't add together.

// Provenance: Original Nibe code. In 2010, Inigo Quilez published the technique
// of keeping the smallest ratio of scene distance to distance travelled along
// one ray (https://iquilezles.org/articles/rmshadows/).

import nibe_gpu::math::consts::pi;

/// Tracks the samples along one ray from the shaded point to the light.
/// Create it with [`soft_shadow_begin`] and replace it with the result of
/// each [`soft_shadow_step`]. Use the module's functions to read it.
public struct SoftShadow {
    // Point where the shadow is being estimated.
    origin: vec3f,

    // Distance along the ray from `origin` to the next sample.
    travelled: f32,

    // Unit vector towards the light's centre, or zero on or inside the light.
    direction: vec3f,

    // Distance to the near surface of the light, zero on or inside it.
    reach: f32,

    // Amount the cone radius grows per unit travelled.
    cone_slope: f32,

    // Smallest ratio of signed distance to cone radius seen so far,
    // limited to the range from -1 to 1.
    clearance: f32,

    // Lower and upper limits on step length before jitter.
    min_step: f32,
    max_step: f32,

    // Multiplier applied after limiting each step, initially 1.
    step_scale: f32,
}

/// Returns a ray from the shaded `point` towards `light_centre`, the centre
/// of a spherical light. Use scene units for all positions and distances.
///
/// - `light_radius` sets the light's radius. A zero or negative radius
///   gives a point light with hard shadows.
/// - `start` is the distance from `point` to the first sample along the ray.
///   Use a positive value. Zero or negative values put the first sample
///   at `point`. Sampling the surface itself gives full shadow.
/// - `min_step` and `max_step` set the shortest and longest steps before
///   jitter. If `max_step` is smaller than `min_step`, every step has
///   length `min_step` before jitter.
///
/// Set `min_step` to at least one millionth of the distance to the light's
/// centre. With a smaller step, rounding can leave the distance travelled
/// unchanged. See the module introduction for
/// help choosing these distances.
///
/// For soft edges, keep `light_radius * start / light_distance` at least
/// `2^-126`, where `light_distance` is the distance to the light's centre.
/// Below this limit the light can behave like a point light.
///
/// Sampling stops at the near surface of the light. If `start` reaches
/// or passes that surface, or if `point` is on or inside the light, the
/// ray is already done. Visibility is 1 because the ray takes no samples.
///
/// An object entirely inside the light can still dim it if it lies close
/// enough to the near surface to affect samples just outside the light.
@must_use
public fn soft_shadow_begin(
    point: vec3f,
    light_centre: vec3f,
    light_radius: f32,
    start: f32,
    min_step: f32,
    max_step: f32,
) -> SoftShadow {
    let offset = light_centre - point;
    let light_distance = length(offset);
    let radius = max(light_radius, 0.0);

    // At the centre the direction is undefined. No point on or inside the
    // light needs a direction because sampling is already complete.
    if light_distance <= radius {
        return SoftShadow(point, 0.0, vec3f(0.0), 0.0, 0.0, 1.0, min_step, max_step, 1.0);
    }
    return SoftShadow(
            point,
            max(start, 0.0),
            offset / light_distance,
            light_distance - radius,
            radius / light_distance,
            1.0,
            min_step,
            max_step,
            1.0,
        );
}

/// Returns `ray` with a step length multiplier to reduce visible bands
/// in a shadow.
///
/// Neighbouring pixels often sample similar positions, so errors can line
/// up in bands. Varying the spacing from pixel to pixel turns those bands
/// into fine noise.
///
/// Call this once just after [`soft_shadow_begin`]. Vary `random` from 0 to 1
/// across pixels, for example with
/// [`bayer_threshold`](nibe_gpu::filtering::dither::bayer_threshold).
/// Each step is multiplied by `1 - random / 2` after applying the step
/// limits. Steps can be as short as half of `min_step`, so allow up to
/// twice as many steps to cover the same distance.
@must_use public fn soft_shadow_jitter(ray: SoftShadow, random: f32) -> SoftShadow {
    var jittered = ray;
    jittered.step_scale = 1.0 - 0.5 * random;
    return jittered;
}

/// Returns `true` when the light is fully hidden or the next sample
/// would be at or beyond the light's near surface. Stop sampling then.
@must_use public fn soft_shadow_done(ray: SoftShadow) -> bool {
    return ray.travelled >= ray.reach || ray.clearance <= -1.0;
}

/// Returns the next position at which to evaluate your scene's signed
/// distance function.
///
/// Call only while [`soft_shadow_done`] returns `false`.
@must_use public fn soft_shadow_point(ray: SoftShadow) -> vec3f {
    return ray.origin + ray.travelled * ray.direction;
}

/// Returns the updated ray after recording one sample and advancing
/// towards the light. Call only while [`soft_shadow_done`] returns `false`.
///
/// Pass the signed distance from [`soft_shadow_point`] to the nearest
/// surface in scene units. Use a positive `scene_distance` outside objects,
/// zero on a surface and a negative value inside. At a nonzero cone radius,
/// a surface through the sample hides half the light. Negative distances
/// let the estimate reach the darker half of the shadow.
///
/// The ray advances by the absolute distance to the surface, subject to
/// the limits in [`soft_shadow_begin`] and any [`soft_shadow_jitter`].
/// It keeps sampling inside objects until the light is fully hidden or
/// the ray reaches the light.
@must_use public fn soft_shadow_step(ray: SoftShadow, scene_distance: f32) -> SoftShadow {
    let gap = abs(scene_distance);

    // A surface at least one cone radius away leaves the whole disc visible
    // or hidden. This also handles a zero radius without dividing by zero.
    let cone_radius = ray.cone_slope * ray.travelled;
    var clearance = select(-1.0, 1.0, scene_distance > 0.0);
    if gap < cone_radius {
        clearance = scene_distance / cone_radius;
    }

    var next = ray;
    next.clearance = min(ray.clearance, clearance);
    next.travelled += ray.step_scale * max(min(gap, ray.max_step), ray.min_step);
    return next;
}

/// Returns the estimated visible fraction of the light so far, from 0
/// in full shadow to 1 in full light. Multiply this light's contribution
/// by the result.
///
/// If you reach your step limit before [`soft_shadow_done`] returns `true`,
/// the estimate treats the remaining path as clear. The point may look
/// too bright.
///
/// For a point light, any sample on or inside an object gives 0.
/// Otherwise the result is 1.
@must_use public fn soft_shadow_visibility(ray: SoftShadow) -> f32 {
    // Treat the blocking edge as a straight line across a unit disc.
    // Its signed offset from the centre, `c`, determines the visible area.
    let c = ray.clearance;
    if abs(c) >= 1.0 {
        return select(0.0, 1.0, c > 0.0);
    }
    return clamp(0.5 + (c * sqrt(1.0 - c * c) + asin(c)) / pi, 0.0, 1.0);
}
