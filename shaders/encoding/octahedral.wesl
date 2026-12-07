// Generated from src/shaders/encoding/octahedral.wesl.j2. Do not edit.
//! Store a 3D direction, such as a [surface normal](https://en.wikipedia.org/wiki/Normal_%28geometry%29), as two coordinates or one `u32`.
//!
//! Packed coordinates support `2..=16` bits each; fewer bits save space but add
//! angular error. Nearby directions can map to opposite edges of the square.
//!
//! These examples store and recover a normal using two floats or 16 bits per
//! packed coordinate:
//!
//! ```wesl
//! import nibe_gpu::encoding::octahedral::{
//!     octahedral_decode, octahedral_encode, octahedral_pack, octahedral_unpack,
//! };
//!
//! fn normal_round_trip(normal: vec3f) -> vec3f {
//!     // A normal of vec3f(0.0, 0.6, -0.8) is stored as two coordinates,
//!     // approximately vec2f(0.5714286, 1.0).
//!     let point = octahedral_encode(normal);
//!     return octahedral_decode(point);
//! }
//!
//! fn packed_normal_round_trip(normal: vec3f) -> vec3f {
//!     // A normal of vec3f(0.0, 0.6, -0.8) is stored as 0x7FFF4924u.
//!     let packed = octahedral_pack(normal, 16u);
//!     return octahedral_unpack(packed, 16u);
//! }
//! ```
//!
//! For the example input, both functions recover approximately
//! `vec3f(0.0, 0.6, -0.8)`; storing and recovering a direction can add rounding error.
//!
//! To store an encoded point without `octahedral_pack`, use `pack2x16snorm` or
//! `nibe_gpu::encoding::quantize`.
//!
//! ### Hemispheres and spherical caps
//!
//! When only directions around `+z` matter, such as the views of an
//! [impostor](https://en.wikipedia.org/wiki/Impostor_%28computer_graphics%29), the
//! square can hold a smaller part of the sphere at higher resolution:
//!
//! - `hemi_octahedral_encode` and `hemi_octahedral_decode` map the upper
//!   hemisphere (`z >= 0`) onto the whole square.
//! - `spherical_cap_encode` and `spherical_cap_decode` map a
//!   [spherical cap](https://en.wikipedia.org/wiki/Spherical_cap), all
//!   directions within a chosen angle of `+z`, onto the whole square. The cap
//!   may be smaller or larger than a hemisphere.
//!
//! This example stores views from up to 30 degrees below the horizon, a cap of
//! 120 degrees around `+z`:
//!
//! ```wesl
//! import nibe_gpu::encoding::octahedral::{spherical_cap_decode, spherical_cap_encode};
//!
//! // 120 degrees in radians.
//! const cap_angle = 2.0943951;
//!
//! fn view_round_trip(view: vec3f) -> vec3f {
//!     // A view of vec3f(1.0, 0.0, 0.0), on the horizon, is stored as
//!     // approximately vec2f(0.7071068, 0.7071068).
//!     let point = spherical_cap_encode(view, cap_angle);
//!     return spherical_cap_decode(point, cap_angle);
//! }
//! ```
//!
//! Octahedral mapping: [Meyer et al. (2010)](https://doi.org/10.1111/j.1467-8659.2010.01737.x);
//! [Cigolle et al. (2014)](https://jcgt.org/published/0003/02/01/).

import nibe_gpu::encoding::quantize::unpack_snorm_vec2f;
import nibe_gpu::encoding::quantize::dequantize_snorm_vec2f;
import nibe_gpu::math::consts::pi;
import nibe_gpu::math::vector::{angle_between_vec2f, normalize_or_vec2f};

// Return `1.0` for nonnegative components (including both zeros), else `-1.0`.
fn sign_not_zero(value: vec2f) -> vec2f {
    return select(vec2f(-1.0), vec2f(1.0), value >= vec2f(0.0));
}

// Fold between the square's inner diamond and its corner triangles.
fn fold(point: vec2f) -> vec2f {
    return (vec2f(1.0) - abs(point.yx)) * sign_not_zero(point);
}

/// Returns a point in [-1, 1]^2 representing the orientation of `direction`.
///
/// Unit length is not required. The zero vector gives an unspecified result.
///
/// Coordinates stay in [-1, 1] after rounding. The upper half maps to the diamond
/// `|x| + |y| <= 1`; the lower half folds into corner triangles. When
/// `direction.z >= 0`, zero `x` or `y` gives an exactly zero coordinate; below the
/// equator it need not.
/// The poles map exactly: `(0, 0, 1)` to `(0, 0)`, and `(0, 0, -1)` to `(1, 1)`.
/// Directions in the `z = 0` plane lie on the inner diamond's edge; `(1, 0, 0)`
/// maps to `(1, 0)`, up to rounding in the first coordinate.
///
/// Observed on an Apple M1 Max through Metal: decoding with `octahedral_decode`
/// recovered the direction within 2^-20 radians (about 9.5e-7). This is not a
/// guarantee for every input or device. Tests covered axes, poles, octant
/// boundaries and a grid of 8,320 directions over the sphere.
@must_use public fn octahedral_encode(direction: vec3f) -> vec2f {
    // Project onto the octahedron, preserving exact zeros before folding.
    let l1_length = abs(direction.x) + abs(direction.y) + abs(direction.z);
    let upper = select(direction.xy / l1_length, vec2f(0.0), direction.xy == vec2f(0.0));

    // Fold the lower half into corner triangles; clamp rounding at the edges.
    let point = select(upper, fold(upper), direction.z < 0.0);
    return clamp(point, vec2f(-1.0), vec2f(1.0));
}

/// Returns the unit-length direction represented by the octahedral `point`.
///
/// Clamps to [-1, 1], so every finite input gives a direction. `(0, 0)` maps to
/// `(0, 0, 1)`; all four corners map to `(0, 0, -1)`. Mirrored outer-edge points,
/// such as `(1, 0.5)` and `(1, -0.5)`, give the same direction.
///
/// Length is within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of `1.0` (ULP is floating-point spacing). Components
/// exactly zero before normalization stay exactly zero, including `x` and `y` at
/// both poles.
@must_use public fn octahedral_decode(point: vec2f) -> vec3f {
    // Clamp to the square, recover height, and unfold the lower half.
    let inside = clamp(point, vec2f(-1.0), vec2f(1.0));
    let z = 1.0 - abs(inside.x) - abs(inside.y);
    let xy = select(inside, fold(inside), z < 0.0);

    // Restore exact zeros after normalization.
    let unnormalized = vec3f(xy, z);
    return select(normalize(unnormalized), vec3f(0.0), unnormalized == vec3f(0.0));
}

/// Returns one `u32` storing the orientation of `direction` as two coordinates.
///
/// - `bits` is the width of each coordinate, in `2..=16`; other counts give
///   unspecified results. Pass the same `bits` to `octahedral_unpack`.
/// - Only orientation is stored; length is ignored. The zero vector gives an
///   unspecified result.
///
/// Fields use [two's complement](https://en.wikipedia.org/wiki/Two%27s_complement) snorm codes for [-1, 1], as in `quantize_snorm`.
/// The first occupies bits `0` to `bits - 1`, the second sits directly above it,
/// and higher bits are zero. With `bits = 16`, `(0, 0, 1)` gives `0x00000000` and
/// `(0, 0, -1)` gives `0x7FFF7FFF`.
///
/// It stores the nearby code that decodes closest to `direction`, so the recovered
/// direction can be more accurate than when quantizing the result of
/// `octahedral_encode` directly.
///
/// Observed on an Apple M1 Max through Metal: unpacking recovered the direction
/// within `1.5 / (2^(bits - 1) - 1)` radians for every `bits` in `2..=16`. That is
/// about 0.0118 at `bits = 8` and 4.6e-5 at `bits = 16`. This is not a guarantee for
/// every input or device. Tests covered axes, poles, octant boundaries and a grid
/// of 8,320 directions over the sphere.
///
/// Known issue: on Metal through wgpu, fast math can change the chosen code when
/// two candidates decode to nearly equally accurate directions. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn octahedral_pack(direction: vec3f, bits: u32) -> u32 {
    let scale = i32((1u << (bits - 1u)) - 1u);
    let unit = normalize(direction);

    // Round each scaled coordinate down to an integer code, clamped to the valid
    // range. Try all four pairs of that code and the next higher code, capped at
    // the largest code. Keep the pair whose decoded direction is closest to
    // `unit`; keep the first pair on ties.
    let point = octahedral_encode(direction);
    let base = clamp(vec2i(floor(point * f32(scale))), vec2i(-scale), vec2i(scale));
    var best = base;
    var best_distance = 5.0;
    for(var step = 0u; step < 4u; step++) {
        let offset = vec2i(i32(step & 1u), i32(step >> 1u));
        let candidate = min(base + offset, vec2i(scale));
        let decoded = octahedral_decode(dequantize_snorm_vec2f(candidate, vec2u(bits)));
        let difference = decoded - unit;
        let distance = dot(difference, difference);
        if distance < best_distance {
            best = candidate;
            best_distance = distance;
        }
    }

    // Pack the two's complement fields.
    let fields = bitcast<vec2u>(best);
    return insertBits(insertBits(0u, fields.x, 0u, bits), fields.y, bits, bits);
}

/// Returns the unit-length direction stored in `packed`.
///
/// Pass `bits` in `2..=16`, matching the width used by `octahedral_pack`; other
/// counts give unspecified results.
///
/// The first coordinate occupies bits `0` to `bits - 1`, the second sits directly
/// above it, and higher bits are ignored. Fields use two's complement snorm codes,
/// converted to [-1, 1] by `dequantize_snorm`, then decoded by `octahedral_decode`.
/// Code `-2^(bits - 1)` reads as `-1.0`, though `octahedral_pack` never writes it.
@must_use public fn octahedral_unpack(packed: u32, bits: u32) -> vec3f {
    return octahedral_decode(unpack_snorm_vec2f(packed, vec2u(bits)));
}

/// Returns a point in [-1, 1]^2 representing the orientation of `direction`,
/// using the whole square for the upper hemisphere (`z >= 0`).
///
/// Unit length is not required. The zero vector gives an unspecified result.
/// The sign of `z` is ignored, so a direction below the equator gives the point
/// of its mirror image `(x, y, -z)`. To move such directions onto the equator
/// instead, as when looking up an impostor view from below, use
/// `spherical_cap_encode` with a `cap_angle` of `π / 2`.
///
/// The square is the inner diamond of `octahedral_encode`, turned 45 degrees
/// counterclockwise and scaled to fill the square:
///
/// - `(0, 0, 1)` maps exactly to `(0, 0)`.
/// - Directions in the `z = 0` plane lie on the square's edge. The axes map to
///   the corners, up to rounding: `(1, 0, 0)` to `(1, 1)`, `(0, 1, 0)` to `(-1, 1)`,
///   `(-1, 0, 0)` to `(-1, -1)` and `(0, -1, 0)` to `(1, -1)`.
/// - Directions with `x == y` give an exactly zero first coordinate, and those
///   with `x == -y` an exactly zero second coordinate.
///
/// Coordinates stay in [-1, 1] after rounding.
///
/// Observed on an Apple M1 Max through Metal: decoding with
/// `hemi_octahedral_decode` recovered the direction within 2^-20 radians (about
/// 9.5e-7). This is not a guarantee for every input or device. Tests covered the
/// axes, the pole and a grid of 4,224 directions over the hemisphere.
@must_use public fn hemi_octahedral_encode(direction: vec3f) -> vec2f {
    // Project onto the octahedron, then turn the upper diamond onto the square.
    let l1_length = abs(direction.x) + abs(direction.y) + abs(direction.z);
    let upper = direction.xy / l1_length;
    let point = vec2f(upper.x - upper.y, upper.x + upper.y);
    return clamp(point, vec2f(-1.0), vec2f(1.0));
}

/// Returns the unit-length direction represented by the hemi-octahedral `point`.
///
/// Clamps to [-1, 1], so every finite input gives a direction with `z >= 0`.
/// `(0, 0)` maps to `(0, 0, 1)`; the square's edge maps to the `z = 0` plane,
/// with each edge point giving a different direction. See
/// `hemi_octahedral_encode` for the corners.
///
/// Length is within a few ULP of `1.0`. Components exactly zero before
/// normalization stay exactly zero, including `x` and `y` at the pole and `z`
/// on the edge.
@must_use public fn hemi_octahedral_decode(point: vec2f) -> vec3f {
    // Turn the square back onto the upper diamond and recover the height. The
    // height uses `max`, equal to `|x| + |y|` on the diamond, so it can't round
    // below zero.
    let inside = clamp(point, vec2f(-1.0), vec2f(1.0));
    let xy = vec2f(inside.x + inside.y, inside.y - inside.x) * 0.5;
    let z = 1.0 - max(abs(inside.x), abs(inside.y));
    return normalize(vec3f(xy, z));
}

// Returns the angle of `direction` from `+z`, in [0, pi]. Accurate near both
// poles, unlike `acos(direction.z)`; `direction` need not have unit length.
fn polar_angle(direction: vec3f) -> f32 {
    return angle_between_vec2f(vec2f(1.0, 0.0), vec2f(direction.z, length(direction.xy)));
}

// Returns the direction at angle `polar` from `+z` that has the same azimuth as
// `xy`, or the azimuth of `+x` when `xy` is shorter than 2^-51. Pass the `xy` of
// a unit vector, so that only directions within 2^-51 radians of a pole fall
// back. The result's length is close to, but not exactly, one.
fn with_polar_angle(xy: vec2f, polar: f32) -> vec3f {
    let around = normalize_or_vec2f(xy, vec2f(1.0, 0.0));
    return vec3f(around * sin(polar), cos(polar));
}

/// Returns a point in [-1, 1]^2 representing `direction`, using the whole square
/// for the spherical cap of directions within `cap_angle` of `+z`.
///
/// - `cap_angle` is the cap's half-angle in radians, the largest angle from
///   `+z` it covers, in (0, π]. Use `π / 2` for a hemisphere; larger angles
///   include directions below the equator. Other values give unspecified
///   results. Pass the same `cap_angle` to `spherical_cap_decode`.
/// - Unit length is not required. The zero vector gives an unspecified result.
///
/// The cap is stretched or squeezed onto the hemisphere by scaling each
/// direction's angle from `+z` by `(π / 2) / cap_angle`, keeping its azimuth,
/// and then encoded as by `hemi_octahedral_encode`:
///
/// - `(0, 0, 1)` maps to `(0, 0)`.
/// - Directions at `cap_angle` from `+z` map to the square's edge. Directions
///   outside the cap map to the same edge point as the cap's rim at their
///   azimuth.
/// - `(0, 0, -1)` has no azimuth and maps to `(1, 1)`, the edge point for `+x`,
///   both when it lies outside the cap and when `cap_angle` is `π`. Other
///   directions within 2^-51 radians (about 4.4e-16) of `-z` do the same, and
///   those within 2^-51 radians of `+z` are encoded as if they had the azimuth
///   of `+x`.
///
/// Coordinates stay in [-1, 1] after rounding. With `cap_angle` equal to `π / 2`,
/// directions with `z >= 0` give the point `hemi_octahedral_encode` gives, up to
/// rounding, except within 2^-51 radians of `+z`. Below the equator they differ:
/// this function moves a direction to the equator at its azimuth, while
/// `hemi_octahedral_encode` mirrors it, so `(0, 0, -1)` gives `(1, 1)` here and
/// `(0, 0)` there.
///
/// Observed on an Apple M1 Max through Metal: decoding with
/// `spherical_cap_decode` recovered directions inside the cap within 2^-19
/// radians (about 1.9e-6), for cap angles from 10 to 180 degrees. This is not a
/// guarantee for every input or device; WGSL allows `sin`, `cos` and `atan` far
/// larger errors than most GPUs have.
@must_use public fn spherical_cap_encode(direction: vec3f, cap_angle: f32) -> vec2f {
    // Clamp directions outside the cap to its rim, then scale the angle from
    // `+z` so the rim lands on the equator. Normalize first so that the
    // azimuth survives for short directions.
    let unit = normalize(direction);
    let polar = min(polar_angle(unit), cap_angle);
    let warped = with_polar_angle(unit.xy, polar * ((0.5 * pi) / cap_angle));

    // Rounding can put the rim just below the equator; encoding ignores the sign
    // of `z`, so it still lands on the square's edge.
    return hemi_octahedral_encode(warped);
}

/// Returns the unit-length direction represented by `point` in the spherical cap
/// of directions within `cap_angle` of `+z`.
///
/// `cap_angle` is the cap's half-angle in radians, in (0, π], and must match the
/// value passed to `spherical_cap_encode`. Other values give unspecified
/// results.
///
/// Clamps to [-1, 1], so every finite input gives a direction within the cap,
/// up to rounding. `(0, 0)` maps to `(0, 0, 1)`; the square's edge maps to the
/// cap's rim. With `cap_angle` equal to `π`, the whole edge maps to
/// `(0, 0, -1)`, up to rounding.
///
/// Length is within a few ULP of `1.0`.
@must_use public fn spherical_cap_decode(point: vec2f, cap_angle: f32) -> vec3f {
    // Decode onto the hemisphere, then scale the angle from `+z` so the equator
    // lands on the cap's rim.
    let hemisphere = hemi_octahedral_decode(point);
    let polar = polar_angle(hemisphere) * (cap_angle / (0.5 * pi));
    return normalize(with_polar_angle(hemisphere.xy, polar));
}
