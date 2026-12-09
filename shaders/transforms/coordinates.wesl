// Generated from src/shaders/transforms/coordinates.wesl.j2. Do not edit.
//! Conversions between Cartesian coordinates and [spherical](https://en.wikipedia.org/wiki/Spherical_coordinate_system) or
//! [cylindrical](https://en.wikipedia.org/wiki/Cylindrical_coordinate_system) coordinates, both about the +y axis.
//!
//! Both systems follow the library's +y-up convention:
//!
//! - Spherical coordinates are `vec3f(radius, polar, azimuth)`. `radius` is
//!   the distance from the origin, and `polar` is the angle from +y, from 0
//!   at +y to π at -y.
//! - Cylindrical coordinates are `vec3f(radius, azimuth, height)`. `radius` is
//!   the distance from the y axis, and `height` is the y coordinate.
//! - In both, `azimuth` is the angle about +y, from -π to π. It is 0 toward
//!   +x and increases counter-clockwise when viewed from above, so π/2 is
//!   toward -z. The horizontal direction at azimuth `a` is +x rotated by `a`
//!   about +y, as `rotate_axis_angle` in `nibe_gpu::transforms::rotation`
//!   turns it.
//!
//! Some libraries, such as three.js and GLM, put azimuth 0 at +z and increase
//! it toward +x. Subtract π/2 from such an azimuth, and wrap the result into
//! -π to π, to get the azimuth used here.
//!
//! Angles are in [radians](https://en.wikipedia.org/wiki/Radian). The spherical azimuth equals the cylindrical one for
//! the same point. Conventions with the pole on +z, such as the textbook
//! formulas or `sphere_direction_vec3f` in `nibe_gpu::rand::sample`, need their
//! points rotated first, as the [geometry conventions](../contributing/writing_shaders.md#follow-the-geometry-conventions)
//! describe.
//!
//! For 2D polar coordinates, use the builtin `length` with `complex_arg` and
//! `complex_from_polar` from `nibe_gpu::math::complex`.
//!
//! ```wesl
//! import nibe_gpu::math::consts::pi;
//! import nibe_gpu::transforms::coordinates::{cartesian_to_spherical, spherical_to_cartesian};
//!
//! // Moves an orbiting camera at `p` toward the horizon, so that it stays at
//! // least `margin` radians from straight above or below the origin. Keeps its
//! // distance from the origin and its azimuth. `margin` is from 0.001 to π/2.
//! fn keep_off_poles(p: vec3f, margin: f32) -> vec3f {
//!     let s = cartesian_to_spherical(p);
//!     let polar = clamp(s.y, margin, pi - margin);
//!     return spherical_to_cartesian(vec3f(s.x, polar, s.z));
//! }
//! ```

import nibe_gpu::math::complex::complex_arg;

/// Returns the spherical coordinates `vec3f(radius, polar, azimuth)` of the
/// point `p`.
///
/// `radius` is `length(p)`, `polar` is from 0 to π, and `azimuth` is from -π
/// to π, as the module introduction defines them.
///
/// The polar angle is 0 at the origin and on +y, and π on -y.
///
/// On the y axis, where the azimuth is undefined, the azimuth is 0. A point
/// with z = 0 and a negative x has an azimuth of π or -π: a zero z may be
/// treated as either sign.
///
/// Requires components no larger than 2^63, about 9.2e18, in magnitude.
///
/// The radius is within a few ULP of the exact value. Unlike `acos(p.y /
/// radius)`, the polar angle stays accurate near the poles.
///
/// Very small coordinates lose accuracy, because squares below 2^-126 may be
/// flushed to zero:
///
/// - When x and z are both below 2^-63, about 1.1e-19, in magnitude, the
///   polar angle may be 0 or π, by the sign of y, as on the y axis. It is 0
///   when y is also below 2^-126.
/// - When all three components are below 2^-63 in magnitude, the radius may
///   be 0 or inaccurate.
///
/// The error of each angle is at most 4096 ULP of the angle's distance to the
/// nearest multiple of π/2, the bound WGSL gives `atan`, plus a few multiples
/// of 2^-24 radians.
/// That is at most about 2.5e-4 radians; most GPUs are far more accurate.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, so the accuracy bound of `complex_arg`, which computes the angles,
/// is not guaranteed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn cartesian_to_spherical(p: vec3f) -> vec3f {
    // The horizontal distance is never negative, so the polar angle falls in
    // [0, π] with no sign ambiguity.
    let horizontal = length(p.xz);
    let polar = complex_arg(vec2f(p.y, horizontal));
    let azimuth = complex_arg(vec2f(p.x, -p.z));
    return vec3f(length(p), polar, azimuth);
}

/// Returns the Cartesian point at the spherical coordinates
/// `s = vec3f(radius, polar, azimuth)`: `radius * vec3f(sin(polar) *
/// cos(azimuth), cos(polar), -sin(polar) * sin(azimuth))`.
///
/// A negative radius reflects the result through the origin.
///
/// Any finite angles are accepted, but the accuracy bound holds only for
/// `polar` and `azimuth` from -π to π. There, each component is within about
/// 2^-10 times |`radius`| of the exact value, by WGSL's bound of 2^-11 for
/// `sin` and `cos`; most GPUs are far more accurate. Outside that range WGSL
/// gives no bound.
///
/// An angle of π from `cartesian_to_spherical` is the `f32` nearest π, which
/// lies just above that range.
@must_use public fn spherical_to_cartesian(s: vec3f) -> vec3f {
    let ring = s.x * sin(s.y);
    return vec3f(ring * cos(s.z), s.x * cos(s.y), -ring * sin(s.z));
}

/// Returns the cylindrical coordinates `vec3f(radius, azimuth, height)` of the
/// point `p`.
///
/// `radius` is `length(p.xz)`, the distance from the y axis, `azimuth` is from
/// -π to π, as the module introduction defines it, and `height` is `p.y`.
///
/// On the y axis, where the azimuth is undefined, the azimuth is 0. A point
/// with z = 0 and a negative x has an azimuth of π or -π: a zero z may be
/// treated as either sign.
///
/// Requires x and z no larger than 2^63, about 9.2e18, in magnitude.
///
/// The radius is within a few ULP of the exact value, and the height is exact.
/// When x and z are both below 2^-63, about 1.1e-19, in magnitude, the radius
/// may be 0 or inaccurate, because squares below 2^-126 may be flushed to
/// zero.
///
/// The error of each angle is at most 4096 ULP of the angle's distance to the
/// nearest multiple of π/2, the bound WGSL gives `atan`, plus a few multiples
/// of 2^-24 radians.
/// That is at most about 2.5e-4 radians; most GPUs are far more accurate.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled, so the accuracy bound of `complex_arg`, which computes the angles,
/// is not guaranteed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn cartesian_to_cylindrical(p: vec3f) -> vec3f {
    return vec3f(length(p.xz), complex_arg(vec2f(p.x, -p.z)), p.y);
}

/// Returns the Cartesian point at the cylindrical coordinates
/// `c = vec3f(radius, azimuth, height)`: `vec3f(radius * cos(azimuth), height,
/// -radius * sin(azimuth))`.
///
/// The y component is exactly `height`. A negative radius reflects the result
/// through the y axis, keeping its height.
///
/// Any finite azimuth is accepted, but the accuracy bound holds only for an
/// azimuth from -π to π. There, the x and z components are within about 2^-11
/// times |`radius`| of the exact value, by WGSL's bound for `sin` and `cos`;
/// most GPUs are far more accurate. Outside that range WGSL gives no bound.
///
/// An azimuth of π from `cartesian_to_cylindrical` is the `f32` nearest π,
/// which lies just above that range.
@must_use public fn cylindrical_to_cartesian(c: vec3f) -> vec3f {
    return vec3f(c.x * cos(c.y), c.z, -c.x * sin(c.y));
}
