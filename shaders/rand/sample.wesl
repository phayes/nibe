// Generated from src/shaders/rand/sample.wesl.j2. Do not edit.
//! Map uniform random numbers in [0, 1) to points on shapes and to choices.
//!
//! Each function takes its random inputs as `f32` values, so any source works: a
//! [`Pcg32`](nibe_gpu::rand::pcg::Pcg32) from `nibe_gpu::rand::pcg`, hashes through
//! [`nibe_gpu::hash::float::hash_to_unit`](nibe_gpu::hash::float::hash_to_unit),
//! or a low-discrepancy sequence from `nibe_gpu::rand::sequence`. For evenly spread
//! directions without random inputs, use
//! [`fibonacci_sphere`](nibe_gpu::rand::sequence::fibonacci_sphere) in
//! `nibe_gpu::rand::sequence`.
//!
//! Directions use `+z` as the polar axis, so they drop straight into a frame from
//! [`orthonormal_basis`](nibe_gpu::transforms::frame::orthonormal_basis) in
//! `nibe_gpu::transforms::frame`, which puts its normal on `+z`.
//!
//! Choose a sampler according to which directions you want to draw most often.
//!
//! - [`hemisphere_direction`] samples all directions above the horizon equally.
//! - [`cosine_hemisphere_direction`] favours directions near `+z`. Use it for
//!   a matte surface, where light arriving head-on contributes more than light
//!   arriving at a shallow angle.
//! - [`cone_direction`] samples evenly within a cone around `+z`, for example
//!   to aim rays at a spherical light.
//!
//! Each sampler has a matching `_pdf` function. It returns the probability
//! density per unit solid angle (per steradian). Solid angle measures the area
//! a set of directions covers on the unit sphere.
//!
//! To estimate an integral by importance sampling, choose a sampler that
//! covers every direction that contributes. Divide each sample's contribution
//! by its density and average the results. Skip samples with zero density.
//!
//! You can also evaluate the density of a direction drawn another way. Pass
//! the cosine of its angle to the sampling axis. In this example, `local.z`
//! already gives that cosine because the rotation takes `+z` to the surface
//! normal.
//!
//! ```wesl
//! import nibe_gpu::rand::sample::{cosine_hemisphere_direction, cosine_hemisphere_direction_pdf};
//! import nibe_gpu::transforms::frame::orthonormal_basis;
//!
//! // Pass a unit surface normal. The result holds the sampled direction in
//! // `xyz` and its density per steradian in `w`.
//! fn diffuse_direction(u: vec2f, normal: vec3f) -> vec4f {
//!     let local = cosine_hemisphere_direction(u);
//!     return vec4f(orthonormal_basis(normal) * local, cosine_hemisphere_direction_pdf(local.z));
//! }
//! ```
//!
//! To choose among categories:
//!
//! - Use [`categorical`] when you know each category's relative weight. It needs one
//!   draw.
//! - Use [`categorical_conditional`] when each category has its own chance of being
//!   taken once the earlier ones were passed over, and its own draw. Each draw can
//!   then come from a different source, such as one shared by neighbours to make
//!   clusters.
//!
//! This example places a point on a triangle with draws from a generator, then
//! nudges it in a random direction chosen by a hash of the index and seed:
//!
//! ```wesl
//! import nibe_gpu::hash::float::{hash_to_unit_f32, hash_to_unit_vec2f};
//! import nibe_gpu::hash::integer::pcg3d;
//! import nibe_gpu::math::integer::wide::U64;
//! import nibe_gpu::rand::pcg::{pcg32_from_seed, pcg32_next_f32};
//! import nibe_gpu::rand::sample::{sphere_direction, triangle_point_3d};
//!
//! fn scatter(index: u32, seed: u32, a: vec3f, b: vec3f, c: vec3f) -> vec3f {
//!     var rng = pcg32_from_seed(U64(vec2u(seed, index)));
//!     let u = vec2f(pcg32_next_f32(&rng), pcg32_next_f32(&rng));
//!     let point = triangle_point_3d(u, a, b, c);
//!
//!     let bits = pcg3d(vec3u(index, seed, 0u));
//!     let direction = sphere_direction(hash_to_unit_vec2f(bits.xy));
//!     return point + 0.1 * hash_to_unit_f32(bits.z) * direction;
//! }
//! ```

import nibe_gpu::geom::barycentric::{barycentric_interpolate_vec2f, barycentric_interpolate_vec3f};
import nibe_gpu::math::consts::{below_pi_f32, pi, tau};

// The largest `f32` below one.
const below_one: f32 = 0.99999994;

// The densities use 1/π for cosine weighting and 1/(2π) for uniform hemispheres
// and cones.
const inv_pi: f32 = 1.0 / pi;
const inv_tau: f32 = 1.0 / tau;

// Returns the unit vector in the xy plane at the angle set by `u` in [0, 1]:
// one turn, from just above -π to just below π. The angle is zero (`+x`) at
// `u = 0.5` and increases toward `+y`.
fn around_z(u: f32) -> vec2f {
    let angle = below_pi_f32 * (2.0 * u - 1.0);
    return vec2f(cos(angle), sin(angle));
}

/// Returns barycentric weights `(wa, wb, wc)` of a point spread evenly over a
/// triangle, chosen by `u`.
///
/// Pass `u` with both components in [0, 1]. The map is Heitz's
/// [low-distortion map](https://core.ac.uk/download/222881599.pdf), which keeps evenly
/// spread or stratified inputs, such as
/// [`r2`](nibe_gpu::rand::sequence::r2), evenly spread:
///
/// - When `u.x < u.y`: `wa = u.x / 2` and `wb = u.y - wa`.
/// - Otherwise: `wb = u.y / 2` and `wa = u.x - wb`.
/// - In both cases, `wc = 1 - max(u.x, u.y)`. In exact arithmetic this equals
///   `1 - wa - wb`.
///
/// Results:
///
/// - Each weight is in [0, 1], and the three sum to 1 up to rounding.
/// - The corners of the input square map to `(1, 0)` → `a`, `(0, 1)` → `b`,
///   `(0, 0)` → `c`, and `(1, 1)` → the midpoint of edge `ab`.
/// - Inputs on the diagonal `u.x = u.y` map to the line from `c` to that
///   midpoint.
///
/// To get a point, pass the weights to
/// [`barycentric_interpolate`](nibe_gpu::geom::barycentric::barycentric_interpolate) in
/// `nibe_gpu::geom::barycentric`, or call [`triangle_point`].
@must_use public fn triangle_weights(u: vec2f) -> vec3f {
    // Halve the smaller input and subtract it from the larger. Multiplying by
    // 0.5 is exact, where WGSL lets division round.
    var wa: f32;
    var wb: f32;
    if u.x < u.y {
        wa = u.x * 0.5;
        wb = u.y - wa;
    } else {
        wb = u.y * 0.5;
        wa = u.x - wb;
    }
    // `wa + wb` is the larger input, so this form of `wc` can't round below zero.
    return vec3f(wa, wb, 1.0 - max(u.x, u.y));
}

/// Returns a point spread evenly over the triangle with corners `a`, `b` and `c`,
/// chosen by `u`.
///
/// Uses [`triangle_weights(u)`](nibe_gpu::rand::sample::triangle_weights)
/// as barycentric weights, with the same range for `u` and the same corners. The
/// point lies in the triangle up to rounding.
///
/// @family triangle_point
/// @variant dim=2d
@must_use public fn triangle_point_2d(u: vec2f, a: vec2f, b: vec2f, c: vec2f) -> vec2f {
    return barycentric_interpolate_vec2f(triangle_weights(u), a, b, c);
}

/// Returns a point spread evenly over the triangle with corners `a`, `b` and `c`,
/// chosen by `u`.
///
/// Uses [`triangle_weights(u)`](nibe_gpu::rand::sample::triangle_weights)
/// as barycentric weights, with the same range for `u` and the same corners. The
/// point lies in the triangle up to rounding.
///
/// @family triangle_point
/// @variant dim=3d
@must_use public fn triangle_point_3d(u: vec2f, a: vec3f, b: vec3f, c: vec3f) -> vec3f {
    return barycentric_interpolate_vec3f(triangle_weights(u), a, b, c);
}

/// Returns a point spread evenly over the unit disk, chosen by `u`.
///
/// Pass `u` with both components in [0, 1]. The map is Shirley and Chiu's
/// [concentric map](https://doi.org/10.1080/10867651.1997.10487479): it turns
/// each square ring around `u = (0.5, 0.5)` into a ring of the disk, so evenly
/// spread or stratified inputs, such as
/// [`r2`](nibe_gpu::rand::sequence::r2), stay evenly spread.
///
/// - `u = (0.5, 0.5)` gives the origin.
/// - The result's length is `max(|2 * u.x - 1|, |2 * u.y - 1|)` up to the
///   error WGSL allows in `cos` and `sin`, so it is at most 1.001.
@must_use public fn disk_point(u: vec2f) -> vec2f {
    // Centre the square on the origin. The centre has no angle.
    let p = 2.0 * u - 1.0;
    if all(p == vec2f(0.0)) {
        return vec2f(0.0);
    }

    // Use the larger component as the radius. The angle stays within
    // [-pi/4, 3pi/4], inside the range where WGSL bounds `cos` and `sin` error.
    var radius: f32;
    var angle: f32;
    if abs(p.x) > abs(p.y) {
        radius = p.x;
        angle = (pi / 4.0) * (p.y / p.x);
    } else {
        radius = p.y;
        angle = (pi / 2.0) - (pi / 4.0) * (p.x / p.y);
    }
    return radius * vec2f(cos(angle), sin(angle));
}

/// Returns a direction spread evenly over the unit sphere, chosen by `u`.
///
/// Pass `u` with both components in [0, 1].
///
/// - `u.x` sets the height along `z`: `z = 1 - 2 * u.x`, so `u.x = 0` gives the
///   `+z` pole, `(0, 0, 1)`, up to the length error below, and `u.x` near `1`
///   gives directions near `(0, 0, -1)`.
/// - `u.y` sets the angle around `z`, from `-pi` (`u.y = 0`) to `pi`, measured from
///   `+x` toward `+y`. `u.y = 0.5` gives the `+x` side.
/// - The result's length is within 0.001 of 1, the error WGSL allows in `cos` and
///   `sin`.
@must_use public fn sphere_direction(u: vec2f) -> vec3f {
    // The ring radius is sqrt(1 - z^2) written as 2 * sqrt(u * (1 - u)), which
    // avoids cancellation near the poles.
    let z = 1.0 - 2.0 * u.x;
    let ring = 2.0 * sqrt(max(u.x * (1.0 - u.x), 0.0));
    return vec3f(ring * around_z(u.y), z);
}

/// Returns a direction on the hemisphere around `+z`. Uniform samples of `u`
/// give equal probability to patches of equal area on the hemisphere.
///
/// Pass both components of `u` in [0, 1].
///
/// - `u.x` sets the height `z = 1 - u.x`. At `u.x = 0` the direction
///   points to the pole `(0, 0, 1)`. At `u.x = 1` it lies on the horizon (`z = 0`).
/// - `u.y` sets the angle around `z`, measured from `+x` toward `+y`. It runs
///   from about -π to π as `u.y` goes from 0 to 1, with `+x` at `u.y = 0.5`.
///
/// The direction never falls below the horizon. Its length is within 0.001 of 1.
/// Pass its `z` component to [`hemisphere_direction_pdf`] for the density.
@must_use public fn hemisphere_direction(u: vec2f) -> vec3f {
    // Use `u.x` for `1 - z` in `sqrt((1 - z) * (1 + z))` so the radius stays
    // accurate near the pole, where `z` can round to 1.
    let ring = sqrt(u.x * (2.0 - u.x));
    return vec3f(ring * around_z(u.y), 1.0 - u.x);
}

/// Returns the probability density per steradian for [`hemisphere_direction`].
///
/// Pass the cosine of the angle between the direction and the axis as
/// `cos_theta`. Use the sample's `z` component for the `+z` axis. For another
/// axis, use `dot(axis, direction)` with both vectors of unit length.
///
/// On or above the horizon (`cos_theta >= 0`), the density is constant at
/// `1 / (2 * pi)`, about 0.159155. Below the horizon it is zero.
///
/// If rounding in `dot(axis, direction)` puts `cos_theta` slightly above 1,
/// you get the same density as for `cos_theta = 1`.
@must_use public fn hemisphere_direction_pdf(cos_theta: f32) -> f32 {
    return select(0.0, inv_tau, cos_theta >= 0.0);
}

/// Returns a direction on the hemisphere around `+z`. With uniform samples of
/// `u`, the density is proportional to the cosine of the angle to `+z`. This
/// matches how a matte surface weights incoming light.
///
/// Pass both components of `u` in [0, 1].
///
/// - `u.x` sets the height `z = sqrt(1 - u.x)`. At `u.x = 0` the direction
///   points to the pole `(0, 0, 1)`. At `u.x = 1` it lies on the horizon (`z = 0`).
/// - `u.y` sets the angle around `z`, measured from `+x` toward `+y`. It runs
///   from about -π to π as `u.y` goes from 0 to 1, with `+x` at `u.y = 0.5`.
///
/// The direction never falls below the horizon. Its length is within 0.001 of 1.
/// The `x` and `y` components together sample the unit disk uniformly.
///
/// Pass `z` to [`cosine_hemisphere_direction_pdf`] for the density. For `u.x < 1`,
/// `z` is at least 0.00024 and the density is positive. At `u.x = 1` the density
/// is zero. Skip that sample to avoid dividing by zero.
@must_use public fn cosine_hemisphere_direction(u: vec2f) -> vec3f {
    return vec3f(sqrt(u.x) * around_z(u.y), sqrt(1.0 - u.x));
}

/// Returns the probability density per steradian for [`cosine_hemisphere_direction`].
///
/// Pass the cosine of the angle between the direction and the axis as
/// `cos_theta`. Use the sample's `z` component for the `+z` axis. For another
/// axis, use `dot(axis, direction)` with both vectors of unit length.
///
/// Above the horizon (`cos_theta > 0`), the density is `cos_theta / pi`.
/// It peaks at about 0.318310 along the axis and falls to zero at the horizon.
/// Below the horizon it stays zero. The relative error is at most 2^-22 for
/// positive densities.
///
/// Rounding in `dot(axis, direction)` can put `cos_theta` slightly above 1.
/// The function does not clamp it to 1, so the density slightly exceeds `1 / pi`.
@must_use public fn cosine_hemisphere_direction_pdf(cos_theta: f32) -> f32 {
    return max(cos_theta, 0.0) * inv_pi;
}

/// Returns a direction in a cone around `+z`. Uniform samples of `u` spread
/// directions evenly over the part of the unit sphere inside the cone.
///
/// Pass the cosine of the angle from the axis to the edge as `cos_theta_max`.
/// The range is `-1 <= cos_theta_max <= 1`.
///
/// - `-1` covers the whole sphere.
/// - `0` covers the upper hemisphere, as in [`hemisphere_direction`].
/// - `1` returns only `(0, 0, 1)`.
///
/// Pass both components of `u` in [0, 1].
///
/// - `u.x` sets the height `z = 1 - u.x * (1 - cos_theta_max)`, from the pole
///   `(0, 0, 1)` at `u.x = 0` to the edge at `u.x = 1`. Rounding can put the
///   height slightly above `cos_theta_max` at the edge. The returned `z` is
///   always at least `cos_theta_max`.
/// - `u.y` sets the angle around `z`, measured from `+x` toward `+y`. It runs
///   from about -π to π as `u.y` goes from 0 to 1, with `+x` at `u.y = 0.5`.
///
/// The direction's length is within 0.001 of 1. For `cos_theta_max < 1`, pass
/// `z` and the same `cos_theta_max` to [`cone_direction_pdf`] for the density.
///
/// For narrow cones, rounding `cos_theta_max` can noticeably change the area
/// covered on the unit sphere. Just below 1, one `f32` step is 2^-24. That
/// changes the solid angle by about 0.04% for an edge 1° from the axis and
/// 0.6% for 0.25°. The sampler and its density use the same rounded value.
@must_use public fn cone_direction(u: vec2f, cos_theta_max: f32) -> vec3f {
    // Compute the radius from `t = 1 - z` before rounding `z`. In a narrow cone,
    // distinct radii can share the same rounded height.
    let t = u.x * (1.0 - cos_theta_max);
    let ring = sqrt(t * (2.0 - t));

    // Clamp the height so rounding cannot put an edge sample outside the cone.
    let z = max(1.0 - t, cos_theta_max);
    return vec3f(ring * around_z(u.y), z);
}

/// Returns the probability density per steradian for [`cone_direction`].
///
/// Pass the cosine of the angle between the direction and the axis as
/// `cos_theta`. Use the sample's `z` component for the `+z` axis. For another
/// axis, use `dot(axis, direction)` with both vectors of unit length.
///
/// Use the same `cos_theta_max` as for [`cone_direction`], the cosine of the
/// angle from the axis to the edge. The density requires `-1 <= cos_theta_max < 1`.
/// At 1 the cone covers zero solid angle.
///
/// Inside the cone and on its edge (`cos_theta >= cos_theta_max`), the density
/// is the reciprocal of the cone's solid angle, `1 / (2 * pi * (1 - cos_theta_max))`.
/// The relative error is at most 2^-20. Outside the cone the density is zero.
///
/// Passing the sample's `z` directly as `cos_theta` gives a positive density
/// even at the edge.
///
/// If rounding in `dot(axis, direction)` puts `cos_theta` slightly above 1,
/// you get the same density as for `cos_theta = 1`.
@must_use public fn cone_direction_pdf(cos_theta: f32, cos_theta_max: f32) -> f32 {
    return select(0.0, inv_tau / (1.0 - cos_theta_max), cos_theta >= cos_theta_max);
}

/// Returns `(index + u) / count`: a value in slice `index` of [0, 1) cut into
/// `count` equal slices, placed within the slice by `u`.
///
/// Requires `0 < count` and `index < count`. Pass `u` in [0, 1): `0.5` gives the
/// slice's centre, and a random `u` jitters the value across the slice.
///
/// - The result is in [0, 1). A value that would round to `1.0` is returned as
///   `0.99999994`.
/// - Rounding can move a result onto the edge of a neighbouring slice.
/// - `index + u` is rounded to an `f32`, whose spacing near `index` is about
///   `index * 2^-23`. From `index = 2^23`, the sum rounds to a whole number, so
///   the result lands on a slice edge.
///
/// To rotate the whole set, add an offset in turns and take `fract`.
@must_use public fn stratified(index: u32, count: u32, u: f32) -> f32 {
    return min((f32(index) + u) / f32(count), below_one);
}

/// Returns a category chosen by `u` with chance proportional to its weight:
/// category `k` with chance `weights[k] / sum(weights)`.
///
/// Requires every weight to be zero or positive, and at least one to be
/// positive.
///
/// Pass `u` in [0, 1].
///
/// - Categories split [0, 1) in order: `u` below `weights[0] / sum` gives `0`, and
///   so on. The chances match the weights up to rounding.
/// - `u = 1` gives the last category with a positive weight.
/// - Never returns a category of weight `0.0`, and always returns a category: the
///   result is below the vector's length, even when rounding pushes `u * sum`
///   past the last boundary.
///
/// To choose with one draw per category, use [`categorical_conditional`].
///
/// @family categorical
/// @variant type=vec2f
@must_use public fn categorical_vec2f(u: f32, weights: vec2f) -> u32 {
    // Build the running totals once, in order, and scale the last of them, so the
    // goal never exceeds the totals it is compared with.
    var cumulative: vec2f;
    var total = 0.0;

    total += weights[0];
    cumulative[0] = total;

    total += weights[1];
    cumulative[1] = total;

    let goal = u * total;

    // Return the first positive-weight category whose running total exceeds the
    // goal. A goal at the total (`u = 1`, or `u` near one after rounding) passes
    // every running total, so fall back to the last positive-weight category.
    var last = 0u;

    if weights[0] > 0.0 {
        if goal < cumulative[0] {
            return 0u;
        }
        last = 0u;
    }

    if weights[1] > 0.0 {
        if goal < cumulative[1] {
            return 1u;
        }
        last = 1u;
    }

    return last;
}

/// Returns a category chosen by `u` with chance proportional to its weight:
/// category `k` with chance `weights[k] / sum(weights)`.
///
/// Requires every weight to be zero or positive, and at least one to be
/// positive.
///
/// Pass `u` in [0, 1].
///
/// - Categories split [0, 1) in order: `u` below `weights[0] / sum` gives `0`, and
///   so on. The chances match the weights up to rounding.
/// - `u = 1` gives the last category with a positive weight.
/// - Never returns a category of weight `0.0`, and always returns a category: the
///   result is below the vector's length, even when rounding pushes `u * sum`
///   past the last boundary.
///
/// To choose with one draw per category, use [`categorical_conditional`].
///
/// @family categorical
/// @variant type=vec3f
@must_use public fn categorical_vec3f(u: f32, weights: vec3f) -> u32 {
    // Build the running totals once, in order, and scale the last of them, so the
    // goal never exceeds the totals it is compared with.
    var cumulative: vec3f;
    var total = 0.0;

    total += weights[0];
    cumulative[0] = total;

    total += weights[1];
    cumulative[1] = total;

    total += weights[2];
    cumulative[2] = total;

    let goal = u * total;

    // Return the first positive-weight category whose running total exceeds the
    // goal. A goal at the total (`u = 1`, or `u` near one after rounding) passes
    // every running total, so fall back to the last positive-weight category.
    var last = 0u;

    if weights[0] > 0.0 {
        if goal < cumulative[0] {
            return 0u;
        }
        last = 0u;
    }

    if weights[1] > 0.0 {
        if goal < cumulative[1] {
            return 1u;
        }
        last = 1u;
    }

    if weights[2] > 0.0 {
        if goal < cumulative[2] {
            return 2u;
        }
        last = 2u;
    }

    return last;
}

/// Returns a category chosen by `u` with chance proportional to its weight:
/// category `k` with chance `weights[k] / sum(weights)`.
///
/// Requires every weight to be zero or positive, and at least one to be
/// positive.
///
/// Pass `u` in [0, 1].
///
/// - Categories split [0, 1) in order: `u` below `weights[0] / sum` gives `0`, and
///   so on. The chances match the weights up to rounding.
/// - `u = 1` gives the last category with a positive weight.
/// - Never returns a category of weight `0.0`, and always returns a category: the
///   result is below the vector's length, even when rounding pushes `u * sum`
///   past the last boundary.
///
/// To choose with one draw per category, use [`categorical_conditional`].
///
/// @family categorical
/// @variant type=vec4f
@must_use public fn categorical_vec4f(u: f32, weights: vec4f) -> u32 {
    // Build the running totals once, in order, and scale the last of them, so the
    // goal never exceeds the totals it is compared with.
    var cumulative: vec4f;
    var total = 0.0;

    total += weights[0];
    cumulative[0] = total;

    total += weights[1];
    cumulative[1] = total;

    total += weights[2];
    cumulative[2] = total;

    total += weights[3];
    cumulative[3] = total;

    let goal = u * total;

    // Return the first positive-weight category whose running total exceeds the
    // goal. A goal at the total (`u = 1`, or `u` near one after rounding) passes
    // every running total, so fall back to the last positive-weight category.
    var last = 0u;

    if weights[0] > 0.0 {
        if goal < cumulative[0] {
            return 0u;
        }
        last = 0u;
    }

    if weights[1] > 0.0 {
        if goal < cumulative[1] {
            return 1u;
        }
        last = 1u;
    }

    if weights[2] > 0.0 {
        if goal < cumulative[2] {
            return 2u;
        }
        last = 2u;
    }

    if weights[3] > 0.0 {
        if goal < cumulative[3] {
            return 3u;
        }
        last = 3u;
    }

    return last;
}

/// Returns the first category `k` with `u[k] < conditional[k]`, or the number of
/// categories (the vector's length) if none qualifies.
///
/// `conditional[k]` is the chance of choosing category `k` given that no earlier
/// category was chosen. Requires each component of `conditional` in [0, 1]. Pass
/// each component of `u` in [0, 1), drawn independently.
///
/// - A probability of `0.0` never chooses its category, and `1.0` always does if
///   reached. Set the last probability to `1.0` to always choose a category.
/// - The chance of category `k` is `conditional[k]` times `1 - conditional[j]` for
///   every earlier `j`.
///
/// For more categories, test `u_k < p_k` for each one in a loop, with a fresh draw
/// per category.
///
/// @family categorical_conditional
/// @variant type=vec2f
@must_use public fn categorical_conditional_vec2f(u: vec2f, conditional: vec2f) -> u32 {
    let accepted = u < conditional;

    if accepted[0] {
        return 0u;
    }

    if accepted[1] {
        return 1u;
    }

    return 2u;
}

/// Returns the first category `k` with `u[k] < conditional[k]`, or the number of
/// categories (the vector's length) if none qualifies.
///
/// `conditional[k]` is the chance of choosing category `k` given that no earlier
/// category was chosen. Requires each component of `conditional` in [0, 1]. Pass
/// each component of `u` in [0, 1), drawn independently.
///
/// - A probability of `0.0` never chooses its category, and `1.0` always does if
///   reached. Set the last probability to `1.0` to always choose a category.
/// - The chance of category `k` is `conditional[k]` times `1 - conditional[j]` for
///   every earlier `j`.
///
/// For more categories, test `u_k < p_k` for each one in a loop, with a fresh draw
/// per category.
///
/// @family categorical_conditional
/// @variant type=vec3f
@must_use public fn categorical_conditional_vec3f(u: vec3f, conditional: vec3f) -> u32 {
    let accepted = u < conditional;

    if accepted[0] {
        return 0u;
    }

    if accepted[1] {
        return 1u;
    }

    if accepted[2] {
        return 2u;
    }

    return 3u;
}

/// Returns the first category `k` with `u[k] < conditional[k]`, or the number of
/// categories (the vector's length) if none qualifies.
///
/// `conditional[k]` is the chance of choosing category `k` given that no earlier
/// category was chosen. Requires each component of `conditional` in [0, 1]. Pass
/// each component of `u` in [0, 1), drawn independently.
///
/// - A probability of `0.0` never chooses its category, and `1.0` always does if
///   reached. Set the last probability to `1.0` to always choose a category.
/// - The chance of category `k` is `conditional[k]` times `1 - conditional[j]` for
///   every earlier `j`.
///
/// For more categories, test `u_k < p_k` for each one in a loop, with a fresh draw
/// per category.
///
/// @family categorical_conditional
/// @variant type=vec4f
@must_use public fn categorical_conditional_vec4f(u: vec4f, conditional: vec4f) -> u32 {
    let accepted = u < conditional;

    if accepted[0] {
        return 0u;
    }

    if accepted[1] {
        return 1u;
    }

    if accepted[2] {
        return 2u;
    }

    if accepted[3] {
        return 3u;
    }

    return 4u;
}
