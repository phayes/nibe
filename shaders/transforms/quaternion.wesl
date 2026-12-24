// Generated from src/shaders/transforms/quaternion.wesl.j2. Do not edit.
//! Rotation [quaternions](https://en.wikipedia.org/wiki/Quaternions_and_spatial_rotation) stored as `vec4f` in XYZW order: `xyz` is the vector
//! part and `w` the scalar part.
//!
//! A [unit quaternion](https://en.wikipedia.org/wiki/Versor) `(sin(a / 2) * axis, cos(a / 2))` rotates by angle `a`
//! ([radians](https://en.wikipedia.org/wiki/Radian)) about the unit vector `axis`. Rotations are [right-handed](https://en.wikipedia.org/wiki/Right-hand_rule): a
//! positive angle turns counter-clockwise when viewed from the tip of `axis`
//! looking toward the origin. For example, a quarter turn about +z takes +x
//! to +y. `q` and `-q` describe the same rotation.
//!
//! [`quat_mul(a, b)`](nibe_gpu::transforms::quaternion::quat_mul) is the [Hamilton product](https://en.wikipedia.org/wiki/Quaternion#Hamilton_product): rotating by it rotates by `b`
//! first, then by `a`, matching matrix order
//! ([`quat_to_mat3(quat_mul(a, b))`](nibe_gpu::transforms::quaternion::quat_to_mat3)
//! equals `quat_to_mat3(a) * quat_to_mat3(b)`).
//!
//! Functions that rotate or convert expect unit quaternions, accurate to a few
//! [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place). Products and interpolations of unit quaternions drift from unit length
//! as rounding accumulates; [`quat_normalize`] restores it.
//!
//! A [rotation vector](https://en.wikipedia.org/wiki/Axis%E2%80%93angle_representation#Rotation_vector) describes a turn with one `vec3f`.
//! Its direction gives the axis and its length gives the angle in radians.
//! For example, `vec3f(0.0, 0.0, 0.1)` turns by 0.1 radians about +z.
//! [`quat_from_rotation_vector`] and [`quat_to_rotation_vector`] convert
//! between rotation vectors and quaternions even for very small turns.
//! These conversions are also called the exponential and logarithm maps.
//! Use [`quat_apply_rotation_vector`] to update an orientation, and
//! [`quat_rotation_vector_between`] to find the turn from one to another.
//!
//! To animate between two orientations, use [`quat_nlerp`] or [`quat_slerp`].
//! For a longer sequence of rotation keys, [`quat_catmull_rom`] and
//! [`quat_hermite`] also keep the angular velocity continuous at each key.
//!
//! ```wesl
//! import nibe_gpu::transforms::quaternion::{quat_from_axis_angle, quat_mul, quat_rotate};
//!
//! // Yaw about +y, then pitch about the rotated +x, applied to `v`.
//! fn turn(v: vec3f, yaw: f32, pitch: f32) -> vec3f {
//!     let q = quat_mul(
//!         quat_from_axis_angle(vec3f(0.0, 1.0, 0.0), yaw),
//!         quat_from_axis_angle(vec3f(1.0, 0.0, 0.0), pitch),
//!     );
//!     return quat_rotate(q, v);
//! }
//! ```

import nibe_gpu::math::consts::below_pi_f32;
import nibe_gpu::math::vector::{angle_between_vec2f, normalize_or_vec3f, normalize_or_vec4f};
import nibe_gpu::transforms::frame::orthonormal_basis;

/// The identity rotation, `vec4f(0.0, 0.0, 0.0, 1.0)`.
public const quat_identity = vec4f(0.0, 0.0, 0.0, 1.0);

/// A rotation given as a unit axis and an angle in radians.
public struct AxisAngle {
    /// Unit vector to rotate about.
    axis: vec3f,

    /// Angle in radians, counter-clockwise when viewed from the tip of `axis`.
    angle: f32,
}

/// Returns the unit quaternion that rotates by `angle` radians about the unit
/// vector `axis`.
///
/// Requires a unit-length `axis`, accurate to a few ULP, and an `angle` from
/// -2π to 2π. Outside that range WGSL gives no accuracy bound for `sin` and
/// `cos`. Each component is within about 2^-11 of the exact value by WGSL's
/// bound for `sin` and `cos`.
@must_use public fn quat_from_axis_angle(axis: vec3f, angle: f32) -> vec4f {
    let half = 0.5 * angle;
    return vec4f(axis * sin(half), cos(half));
}

/// Returns the axis and angle of the rotation `q`, with the angle from 0 to π.
///
/// `q` and `-q` give the same result, except for a half turn (`q.w` = 0): then
/// either sign of the axis may be returned, and `q` and `-q` return opposite
/// signs.
///
/// Requires a unit-length `q`, accurate to a few ULP.
///
/// The axis is +x when the computed length of `q.xyz` is below 2^-51, as
/// for the identity. The angle is then below about 9e-16 radians.
///
/// The angle is twice an angle from
/// [`angle_between`](nibe_gpu::math::vector::angle_between) in
/// `nibe_gpu::math::vector`, and has twice its error: at most about 5e-4
/// radians by WGSL's `atan` bound.
@must_use public fn quat_to_axis_angle(q: vec4f) -> AxisAngle {
    // Use the representative with w >= 0, so the angle is at most π.
    let s = select(1.0, -1.0, q.w < 0.0);
    let vector = q.xyz * s;
    let half = angle_between_vec2f(vec2f(1.0, 0.0), vec2f(abs(q.w), length(vector)));
    return AxisAngle(normalize_or_vec3f(vector, vec3f(1.0, 0.0, 0.0)), 2.0 * half);
}

/// Returns the unit quaternion for the rotation described by `rotation_vector`.
///
/// The vector points along the rotation axis. Its length gives the angle
/// in radians and must be at most 2π. The function treats any longer vector
/// as a full turn, including one whose length rounds just above 2π.
///
/// A zero vector gives exactly [`quat_identity`]. For tiny turns, this stays
/// accurate without the separate unit axis that [`quat_from_axis_angle`] needs.
///
/// For turns smaller than π radians, `w` is positive. For larger turns,
/// `w` is negative. Within about 2^-10 radians of π, `w` is close enough
/// to zero that rounding in `cos` can give it either sign.
///
/// The result is within a few ULP of unit length. Component accuracy
/// depends on the computed squared length of `rotation_vector`.
///
/// - At 1 or below, the error in each component of `xyz` is at most a few
///   ULP of the exact length of `xyz`. The error in `w` is at most a few
///   ULP of 1.
/// - Above 1, WGSL's bounds for `sin` and `cos` allow an error of about
///   2^-10 per component. The angle can be off by up to about 1.4e-3
///   radians. `xyz` stays on the line through `rotation_vector` to within
///   a few ULP. Within about 2^-10 radians of 2π, where the exact `xyz` is
///   shorter than the error in `sin`, it may point the opposite way.
@must_use public fn quat_from_rotation_vector(rotation_vector: vec3f) -> vec4f {
    let angle_squared = dot(rotation_vector, rotation_vector);
    if angle_squared <= 1.0 {
        // For angles up to 1 radian, approximate `sin(angle / 2) / angle`
        // and `cos(angle / 2)` as polynomials in the squared half-angle.
        // The first factor approaches 0.5 at zero, so scaling the vector
        // this way also handles a zero angle without dividing by it.
        // With x = (angle / 2)^2, which is at most 1/4, the Taylor series are:
        //   sin(angle / 2) / angle = 1/2 - x/12 + x^2/240 - x^3/10080
        //   cos(angle / 2) = 1 - x/2 + x^2/24 - x^3/720 + x^4/40320
        // The first omitted terms, x^4/725760 and x^5/3628800, are below
        // 2^-27 and 2^-31, less than one ULP of either result.
        let x = 0.25 * angle_squared;
        let sine_over_angle = 0.5
            + x * (-0.08333333333333333 + x * (0.004166666666666667 - x * 0.0000992063492063492));
        let cosine = 1.0
            + x
            * (-0.5
                + x
                * (0.041666666666666664 + x * (-0.001388888888888889 + x * 0.0000248015873015873)));
        return vec4f(rotation_vector * sine_over_angle, cosine);
    }

    // Near a full turn, the half-angle can round just above π. Cap it at
    // the largest `f32` below π so WGSL's error bounds for `sin` and `cos` apply.
    let angle = sqrt(angle_squared);
    let half = min(0.5 * angle, below_pi_f32);

    // Rounding in `sin` and `cos` can change the length. Normalize the result.
    return quat_normalize(vec4f(rotation_vector * (sin(half) / angle), cos(half)));
}

/// Returns the shortest rotation vector for `q`. Its direction gives the
/// axis and its length gives the angle in radians, from 0 to π.
///
/// Requires a nonzero `q`. Its length does not affect the rotation, so
/// you can use a quaternion that has drifted from unit length.
///
/// - When `q.xyz` is zero, including for the identity, the result is
///   exactly the zero vector.
/// - For a half turn (`q.w` = 0), either direction along the axis is valid.
///   `q` and `-q` give opposite vectors.
/// - For all other turns, `q` and `-q` give the same vector.
///
/// After [`quat_from_rotation_vector`], a vector shorter than π comes back
/// within the conversion error. A vector longer than π comes back as
/// the shorter turn about the opposite axis.
///
/// Within about 2^-10 radians of π, rounding can give `w` either sign.
/// You may get back either vector. Both describe the same rotation
/// within the accuracy of [`quat_from_rotation_vector`].
///
/// If the original angle is within about 2^-10 radians of a full turn
/// (2π), the shortest turn is nearly zero. Rounding can make the returned
/// vector point either way along the original axis.
///
/// Small turns stay accurate without having to recover a separate axis
/// as in [`quat_to_axis_angle`].
///
/// - When the computed length of `q.xyz` is at most a quarter of `abs(q.w)`
///   (angles up to about 0.49 radians), the error in each component is
///   at most a few ULP of the exact vector's length.
/// - Otherwise the direction is accurate to a few ULP. The length is
///   within about 5e-4 radians of the exact angle by WGSL's `atan` bound.
@must_use public fn quat_to_rotation_vector(q: vec4f) -> vec3f {
    // Choose the sign of `q` that gives the shorter turn. Both half-angle
    // terms carry the same scale factor, the length of `q`.
    let vector = select(q.xyz, -q.xyz, q.w < 0.0);
    let sine = length(vector);
    let cosine = abs(q.w);
    if sine <= 0.25 * cosine {
        // The length `t` of `tangent` is the tangent of half the angle and is at
        // most 1/4. Approximate `atan(t) / t` with a polynomial that gives 1 at
        // zero. This avoids dividing by the length of a tiny or zero vector.
        // With y = t^2, which is at most 1/16, the Taylor series is:
        //   atan(t) / t = 1 - y/3 + y^2/5 - y^3/7 + y^4/9 - y^5/11
        // The first omitted term, y^6/13, is below 2^-27, less than one ULP.
        //
        // Keep `y` as a dot product. With `sine / cosine` squared, Metal's fast
        // math gives wrong results when this function is called in a loop.
        let tangent = vector / cosine;
        let y = dot(tangent, tangent);
        let atan_over_t = 1.0
            + y
            * (-0.3333333333333333
                + y
                * (0.2
                    + y
                    * (-0.14285714285714285 + y * (0.1111111111111111 - y * 0.09090909090909091))));
        return tangent * (2.0 * atan_over_t);
    }

    // The vector now has a well-defined direction. Scale it to the full angle.
    let angle = 2.0 * angle_between_vec2f(vec2f(1.0, 0.0), vec2f(cosine, sine));
    return vector * (angle / sine);
}

/// Returns the unit quaternion that applies `q` first, then turns about
/// the direction of `rotation_vector` by its length in radians.
///
/// Express `rotation_vector` in the coordinate system that `q` rotates into.
/// For example, if `q` maps local coordinates to world coordinates, use
/// a world-space axis. To advance one time step, multiply angular velocity
/// in radians per second by the time step in seconds.
///
/// The result is
/// [`quat_mul(quat_from_rotation_vector(rotation_vector), q)`](nibe_gpu::transforms::quaternion::quat_mul),
/// normalized with [`quat_normalize`] to keep the length from drifting
/// over repeated updates.
///
/// If the axis is in the starting coordinate system (local coordinates
/// in the example), put `q` first and normalize the product. Use
/// [`quat_normalize(quat_mul(q, quat_from_rotation_vector(rotation_vector)))`](nibe_gpu::transforms::quaternion::quat_mul).
///
/// `q` need not be exactly unit length, since the result is normalized. The
/// requirements of [`quat_normalize`] apply to `q`.
///
/// Requires a `rotation_vector` no longer than 2π. The requirements and
/// accuracy of [`quat_from_rotation_vector`] apply to the turn.
@must_use public fn quat_apply_rotation_vector(q: vec4f, rotation_vector: vec3f) -> vec4f {
    return quat_normalize(quat_mul(quat_from_rotation_vector(rotation_vector), q));
}

/// Returns the rotation vector of the shortest turn that takes orientation `a`
/// to orientation `b`.
///
/// Its direction gives the axis and its length gives the angle in radians,
/// from 0 to π. Applying it to `a` gives `b`, up to sign:
/// [`quat_apply_rotation_vector(a, quat_rotation_vector_between(a, b))`](nibe_gpu::transforms::quaternion::quat_apply_rotation_vector).
/// To get an average angular velocity in radians per second, divide by the
/// seconds between the two orientations.
///
/// The vector is in the coordinate system that `a` and `b` rotate into. For
/// example, if they map local coordinates to world coordinates, it is a
/// world-space vector. For the same turn in local coordinates, use
/// [`quat_rotate(quat_conjugate(a), v)`](nibe_gpu::transforms::quaternion::quat_rotate)
/// on the result `v`.
///
/// - When `a` and `b` are equal or opposite (`b` = `-a`), the result is exactly
///   the zero vector.
/// - Replacing `a` or `b` with its negation gives the same vector, unless the
///   turn is a half turn.
/// - For a half turn, where `dot(a, b)` is 0, either direction along the axis is
///   valid, and negating `a` or `b` reverses the vector. Within about 2^-21
///   radians of a half turn, rounding can also choose the direction.
///
/// Requires unit-length `a` and `b`, accurate to a few ULP. The accuracy
/// depends on the angle:
///
/// - Up to about 0.49 radians, the error in each component is at most a few
///   ULP of the exact vector's length. This holds even when `a` and `b` differ
///   only in their last bits.
/// - Above that, the direction is accurate to a few ULP and the length is
///   within about 5e-4 radians, as for [`quat_to_rotation_vector`].
@must_use public fn quat_rotation_vector_between(a: vec4f, b: vec4f) -> vec3f {
    // The turn is `near * conjugate(a)`. Its vector part is a difference of
    // products that nearly cancel when `near` is close to `a`. Since
    // `a * conjugate(a)` has no vector part, `near` can be replaced there by
    // `near - a`, which is exact for close inputs and keeps small turns accurate.
    let near = same_hemisphere(a, b);
    let step = near - a;
    let vector = a.w * step.xyz - step.w * a.xyz + cross(a.xyz, step.xyz);
    return quat_to_rotation_vector(vec4f(vector, dot(a, near)));
}

/// Returns the Hamilton product `a * b`: the rotation by `b` followed by the
/// rotation by `a`.
///
/// The product is not commutative. For unit `a` and `b` the result is unit
/// length to within a few ULP.
@must_use public fn quat_mul(a: vec4f, b: vec4f) -> vec4f {
    return vec4f(a.w * b.xyz + b.w * a.xyz + cross(a.xyz, b.xyz), a.w * b.w - dot(a.xyz, b.xyz));
}

/// Returns the conjugate of `q`, `vec4f(-q.xyz, q.w)`.
///
/// For a unit `q` this is the inverse rotation.
@must_use public fn quat_conjugate(q: vec4f) -> vec4f {
    return vec4f(-q.xyz, q.w);
}

/// Returns the inverse of `q`, its conjugate divided by its squared length, so
/// that
/// [`quat_mul(q, quat_inverse(q))`](nibe_gpu::transforms::quaternion::quat_mul)
/// is the identity.
///
/// For a unit `q`, [`quat_conjugate`] gives the same rotation more cheaply.
///
/// Requires a nonzero `q`. The result is within a few ULP of the exact inverse.
@must_use public fn quat_inverse(q: vec4f) -> vec4f {
    return quat_conjugate(q) / dot(q, q);
}

/// Returns `q` scaled to unit length, or the identity when `q` is too short to
/// normalize reliably.
///
/// The identity is returned when the computed squared length of `q` is below
/// 2^-102, as in [`normalize_or`](nibe_gpu::math::vector::normalize_or) from
/// `nibe_gpu::math::vector`, whose requirements and accuracy apply.
@must_use public fn quat_normalize(q: vec4f) -> vec4f {
    return normalize_or_vec4f(q, quat_identity);
}

/// Returns `v` rotated by the unit quaternion `q`.
///
/// Equals `quat_to_mat3(q) * v` up to rounding, and is cheaper for a single
/// vector. For many vectors, convert to a matrix once.
///
/// Requires a unit-length `q`, accurate to a few ULP. The error in each
/// component is a few ULP of the length of `v`.
@must_use public fn quat_rotate(q: vec4f, v: vec3f) -> vec3f {
    let t = 2.0 * cross(q.xyz, v);
    return v + q.w * t + cross(q.xyz, t);
}

/// Returns the rotation matrix of the unit quaternion `q`.
///
/// The matrix times a vector rotates it as [`quat_rotate`] does. Its columns
/// are the images of +x, +y, and +z.
///
/// Requires a unit-length `q`, accurate to a few ULP. The entries are within a
/// few ULP of 1 of the exact rotation.
@must_use public fn quat_to_mat3(q: vec4f) -> mat3x3f {
    let x2 = q.x + q.x;
    let y2 = q.y + q.y;
    let z2 = q.z + q.z;
    let xx = q.x * x2;
    let yy = q.y * y2;
    let zz = q.z * z2;
    let xy = q.x * y2;
    let xz = q.x * z2;
    let yz = q.y * z2;
    let wx = q.w * x2;
    let wy = q.w * y2;
    let wz = q.w * z2;
    return mat3x3f(
            vec3f(1.0 - (yy + zz), xy + wz, xz - wy),
            vec3f(xy - wz, 1.0 - (xx + zz), yz + wx),
            vec3f(xz + wy, yz - wx, 1.0 - (xx + yy)),
        );
}

/// Returns the unit quaternion of the rotation matrix `m`, with `w` at least 0.
///
/// For a half turn, where `w` is 0, either sign of the vector part may be
/// returned.
///
/// Requires a rotation matrix: orthonormal columns with determinant +1,
/// accurate to a few ULP. The result is normalized, so small drift in `m` does
/// not make it non-unit. Its components are within a few ULP of 1 of the exact
/// value.
@must_use public fn quat_from_mat3(m: mat3x3f) -> vec4f {
    // Shepperd's method: solve for the largest of |w|, |x|, |y|, and |z| from
    // the diagonal, then take the others from the off-diagonal sums and
    // differences. `m[c][r]` is the entry at row r, column c.
    let m00 = m[0][0];
    let m11 = m[1][1];
    let m22 = m[2][2];
    let trace = m00 + m11 + m22;
    var q: vec4f;
    if trace > 0.0 {
        let s = 2.0 * sqrt(1.0 + trace);
        q = vec4f(
                (m[1][2] - m[2][1]) / s,
                (m[2][0] - m[0][2]) / s,
                (m[0][1] - m[1][0]) / s,
                0.25 * s,
            );
    } else if m00 > m11 && m00 > m22 {
        let s = 2.0 * sqrt(1.0 + m00 - m11 - m22);
        q = vec4f(
                0.25 * s,
                (m[1][0] + m[0][1]) / s,
                (m[2][0] + m[0][2]) / s,
                (m[1][2] - m[2][1]) / s,
            );
    } else if m11 > m22 {
        let s = 2.0 * sqrt(1.0 + m11 - m00 - m22);
        q = vec4f(
                (m[1][0] + m[0][1]) / s,
                0.25 * s,
                (m[2][1] + m[1][2]) / s,
                (m[2][0] - m[0][2]) / s,
            );
    } else {
        let s = 2.0 * sqrt(1.0 + m22 - m00 - m11);
        q = vec4f(
                (m[2][0] + m[0][2]) / s,
                (m[2][1] + m[1][2]) / s,
                0.25 * s,
                (m[0][1] - m[1][0]) / s,
            );
    }

    // Choose the representative with w >= 0 and remove drift from unit length.
    let sign = select(1.0, -1.0, q.w < 0.0);
    return quat_normalize(q * sign);
}

// Returns `b`, or `-b` when it is on the other side of `a`, so that
// interpolating from `a` takes the shorter way.
fn same_hemisphere(a: vec4f, b: vec4f) -> vec4f {
    return select(b, -b, dot(a, b) < 0.0);
}

/// Returns the normalized linear interpolation from `a` (at `t` = 0) to `b`
/// (at `t` = 1).
///
/// Takes the shorter way: when `dot(a, b)` is negative, interpolates toward
/// `-b`, which is the same rotation as `b`, so the result at `t` = 1 may be
/// `-b`. The rotation angle changes at a varying rate in `t`. It follows the
/// same path as [`quat_slerp`] at lower cost.
///
/// Requires unit-length `a` and `b`, accurate to a few ULP, and `t` from 0 to 1.
/// The result is unit length, as for [`quat_normalize`].
@must_use public fn quat_nlerp(a: vec4f, b: vec4f, t: f32) -> vec4f {
    return quat_normalize(mix(a, same_hemisphere(a, b), t));
}

// The sine of the angle between two unit quaternions below which `quat_slerp`
// uses normalized linear interpolation, 2^-12. Below it the two differ by less
// than about 2^-38 radians.
const min_slerp_sine = 0.000244140625;

/// Returns the [spherical linear interpolation](https://en.wikipedia.org/wiki/Spherical_linear_interpolation) from `a` (at `t` = 0) to `b`
/// (at `t` = 1): the rotation a fraction `t` of the way along the shortest
/// path, turning at a constant rate.
///
/// Takes the shorter way: when `dot(a, b)` is negative, interpolates toward
/// `-b`, which is the same rotation as `b`, so the result at `t` = 1 may be
/// `-b`. When `a` and `b` are within an angle whose sine is 2^-12 of each other,
/// uses [`quat_nlerp`], which is then equal to within rounding.
///
/// Requires unit-length `a` and `b`, accurate to a few ULP, and `t` from 0 to 1.
///
/// The interpolation weights use `sin`, so by WGSL's bound each component's
/// error is up to about 2^-10 divided by the sine of the angle between `a` and
/// `b` (the quaternion angle, half the rotation angle between them).
/// For angles with small sines, `quat_nlerp` gives a
/// more predictable error.
@must_use public fn quat_slerp(a: vec4f, b: vec4f, t: f32) -> vec4f {
    let near = same_hemisphere(a, b);
    let cosine = dot(a, near);
    let sine = length(near - a * cosine);
    if sine < min_slerp_sine {
        return quat_normalize(mix(a, near, t));
    }

    // Weights sin((1 - t) * angle) / sin(angle) and sin(t * angle) / sin(angle).
    let angle = angle_between_vec2f(vec2f(1.0, 0.0), vec2f(cosine, sine));
    return (sin((1.0 - t) * angle) * a + sin(t * angle) * near) / sine;
}

// Returns the turn of a unit quaternion scaled to the fraction `t` of its angle,
// from the identity at `t` = 0 to `turn` or `-turn` at `t` = 1. Takes the shorter
// way round.
fn partial_turn(turn: vec4f, t: f32) -> vec4f {
    let near = select(turn, -turn, turn.w < 0.0);
    let vector = quat_to_rotation_vector(near);

    // Measure from the closer end. Conversions of small turns are accurate, so
    // both ends are met to within a few ULP.
    let from_end = t > 0.5;
    let start = select(quat_identity, near, vec4<bool>(from_end));
    let fraction = select(t, t - 1.0, from_end);
    return quat_mul(quat_from_rotation_vector(vector * fraction), start);
}

/// Returns the orientation at `t` of a smooth turn from `q0` (at `t` = 0) to
/// `q1` (at `t` = 1), with angular velocity `v0` at the start and `v1` at the
/// end.
///
/// Use it to join rotation keyframes without a sudden change in turning speed
/// or axis. It is the rotation counterpart of
/// [`cubic_hermite_point`](nibe_gpu::curve::hermite::cubic_hermite_point), and
/// follows the same curve in the angle when all the turns share one axis.
/// [`quat_slerp`] is cheaper when a jump in angular velocity at each key is
/// acceptable. To choose the velocities from the neighbouring keys, use
/// [`quat_catmull_rom_velocity`].
///
/// `v0` and `v1` are rotation vectors: the direction is the axis, and the length
/// is the turning rate in radians per unit of `t`. They are in the coordinate
/// system that the quaternions rotate into, like the vector of
/// [`quat_apply_rotation_vector`]. Zero vectors make the turn start and stop at
/// rest.
///
/// For keys at times `time0` and `time1`, multiply velocities in radians per
/// second by `time1 - time0`, and pass `(time - time0) / (time1 - time0)` as `t`.
///
/// When two segments share a key and its angular velocity per second,
/// orientation and angular velocity are continuous across the key. Angular
/// acceleration usually jumps there. Within a segment, the turn is smooth.
///
/// Negating `q0` or `q1` does not change the turn, so neighbouring keys can have
/// opposite signs. The result at `t` = 1 may be `-q1`, the same rotation.
///
/// The velocities help choose the way round:
///
/// - When both are zero, the turn goes the shorter way.
/// - When both equal the same whole turn, the result is a steady spin in that
///   direction, for any turn of less than one and a half revolutions.
/// - In general, a third of each velocity is used up as a turn at its end, and
///   the rest of the turn goes the shorter way. If the rest is within rounding
///   of a half turn, it can go either way.
///
/// Requires unit-length `q0` and `q1`, accurate to a few ULP, `t` from 0 to 1,
/// and `v0` and `v1` no longer than 6π (three turns per segment).
///
/// The result is unit length, as for [`quat_normalize`]. At `t` = 0 and `t` = 1
/// it matches the key to within a few ULP. In between, WGSL's bounds for `sin`,
/// `cos` and `atan` allow the rotation to be off by up to about 0.006 radians.
///
/// Swapping the ends and negating the velocities retraces the same path
/// backwards, to within that accuracy.
@must_use public fn quat_hermite(q0: vec4f, v0: vec3f, q1: vec4f, v1: vec3f, t: f32) -> vec4f {
    // As with the inner control points of a cubic Bézier curve, step a third of
    // each end velocity inward from its key. `middle` turns the first of these
    // orientations into the second and does not depend on `t`, so its axis can't
    // change part-way.
    let first = v0 / 3.0;
    let last = v1 / 3.0;
    let after_first = quat_mul(quat_from_rotation_vector(first), q0);
    let before_last = quat_mul(quat_from_rotation_vector(-last), q1);
    let middle = quat_mul(before_last, quat_conjugate(after_first));

    // Turn from `after_first` to `before_last`, starting and stopping at rest.
    let inner = quat_mul(partial_turn(middle, t * t * (3.0 - 2.0 * t)), after_first);

    // Add the turn back out to the nearer key. It undoes `first` at `t` = 0 and
    // `-last` at `t` = 1. Its rate of change there is `v0` and `v1`, along its own
    // axis, so these are the angular velocities at the ends. Using one rotation
    // for both ends makes the path the same in reverse.
    let s = 1.0 - t;
    let outer = quat_from_rotation_vector(last * (t * t * t) - first * (s * s * s));
    return quat_normalize(quat_mul(outer, inner));
}

/// Returns an angular velocity for the keyframe `key`, chosen from the keys
/// before and after it, for use with [`quat_hermite`].
///
/// `time_before` is the time from `previous` to `key`, and `time_after` the time
/// from `key` to `next`. The result is a rotation vector in radians per unit of
/// that time, in the coordinate system that the quaternions rotate into.
/// Multiply it by the length of a segment before passing it to [`quat_hermite`].
///
/// It averages the turning rates on the two sides of the key, giving the
/// shorter side more weight. For turns about one axis, this is the slope at
/// `key` of the parabola through the three angles, so uneven key times do not
/// disturb a steady turn or a steady acceleration.
///
/// Between each pair of keys it assumes the shorter way round, so the signs of
/// the quaternions do not matter. For keys a half turn apart, the direction is
/// chosen as in [`quat_rotation_vector_between`].
///
/// At the first or last key there is no neighbour on one side. Use
/// [`quat_rotation_vector_between`] divided by the time between the two keys, or
/// a zero vector to start or stop at rest.
///
/// Requires unit-length quaternions, accurate to a few ULP, and times above 0.
/// If one side is much shorter than the other, a fast turn there gives a high
/// velocity across the longer side. The curve then swings past its keys, and the
/// scaled velocity can exceed the limit of [`quat_hermite`]. Shorten the velocity
/// to reduce the swing.
///
/// If two neighbouring keys share a time, the orientation jumps there. Split the
/// sequence at that time and treat the two keys as the end of one part and the
/// start of the next.
///
/// ```wesl
/// import nibe_gpu::transforms::quaternion::{quat_catmull_rom_velocity, quat_hermite};
///
/// // The orientation at `time`, between keys 1 and 2 of four keys. `times`
/// // holds their increasing times.
/// fn animate(q0: vec4f, q1: vec4f, q2: vec4f, q3: vec4f, times: vec4f, time: f32) -> vec4f {
///     let spans = times.yzw - times.xyz;
///     let v1 = quat_catmull_rom_velocity(q0, q1, q2, spans.x, spans.y);
///     let v2 = quat_catmull_rom_velocity(q1, q2, q3, spans.y, spans.z);
///     return quat_hermite(q1, v1 * spans.y, q2, v2 * spans.y, (time - times.y) / spans.y);
/// }
/// ```
@must_use
public fn quat_catmull_rom_velocity(
    previous: vec4f,
    key: vec4f,
    next: vec4f,
    time_before: f32,
    time_after: f32,
) -> vec3f {
    let rate_before = quat_rotation_vector_between(previous, key) / time_before;
    let rate_after = quat_rotation_vector_between(key, next) / time_after;
    return mix(rate_before, rate_after, time_before / (time_before + time_after));
}

/// Returns the orientation at `t` of a smooth turn from `q1` (at `t` = 0) to `q2`
/// (at `t` = 1), with neighbouring keys `q0` before and `q3` after.
///
/// Use it to play a sequence of evenly spaced rotation keys. A chain of these
/// segments passes through every interior key with continuous orientation and
/// angular velocity. Angular acceleration usually jumps at the keys. For keys
/// at uneven times, combine [`quat_catmull_rom_velocity`] and [`quat_hermite`]
/// instead.
///
/// It is [`quat_hermite`] with the average of the turns on both sides of each
/// key as its velocity. For turns about one axis, the angle follows
/// [`catmull_rom_point`](nibe_gpu::curve::hermite::catmull_rom_point).
///
/// Between neighbouring keys the velocities assume the shorter way round.
/// Negating any key gives the same rotations, unless two neighbours are a half
/// turn apart, when the direction is chosen as in
/// [`quat_rotation_vector_between`]. The result at `t` = 1 may be `-q2`.
///
/// At the start or end of a sequence, repeating the end key for the missing
/// neighbour works, but halves the turning speed there. For a more even start or
/// finish, call [`quat_hermite`] for that segment with `1.5 * turn - 0.5 * v` as
/// the velocity at the end key. Here `turn` is
/// [`quat_rotation_vector_between`] the segment's two keys, in order, and `v` is
/// the velocity at its other key, both per segment. For turns about one axis,
/// the angular acceleration at the end key is then zero.
///
/// Requires unit-length keys, accurate to a few ULP, and `t` from 0 to 1. The
/// accuracy is that of [`quat_hermite`], with a further error of up to about
/// 2.5e-4 radians between keys from the chosen velocities.
@must_use public fn quat_catmull_rom(q0: vec4f, q1: vec4f, q2: vec4f, q3: vec4f, t: f32) -> vec4f {
    let across = quat_rotation_vector_between(q1, q2);
    let v1 = 0.5 * (quat_rotation_vector_between(q0, q1) + across);
    let v2 = 0.5 * (across + quat_rotation_vector_between(q2, q3));
    return quat_hermite(q1, v1, q2, v2, t);
}

/// Returns the unit quaternion of the shortest rotation that takes the unit
/// vector `from_dir` to the unit vector `to_dir`.
///
/// The rotation axis is perpendicular to both vectors and the angle is the
/// angle between them, up to rounding, including for nearly opposite vectors.
///
/// When the vectors are opposite, every half turn about a perpendicular axis is
/// shortest. The axis used is the second column of
/// [`orthonormal_basis(from_dir)`](nibe_gpu::transforms::frame::orthonormal_basis)
/// from `nibe_gpu::transforms::frame`. This happens when `dot(from_dir, to_dir)` is
/// negative and the computed length of `cross(from_dir, from_dir + to_dir)` is
/// below 2^-51: that is, when the vectors are within about 2^-51
/// radians of opposite.
///
/// Requires unit-length `from_dir` and `to_dir`, accurate to a few ULP. The
/// result is unit length to within a few ULP. Rotating `from_dir` by it lands
/// on `to_dir` to within a few ULP plus the difference in their lengths, at
/// every angle between them.
@must_use public fn quat_from_to(from_dir: vec3f, to_dir: vec3f) -> vec4f {
    // A rotation by angle `a` about unit `axis` is proportional to
    // (axis * sin(a), 1 + cos(a)), and also to (axis * (1 - cos(a)), sin(a)).
    // Use the first form when the vectors are within a quarter turn of each
    // other and the second otherwise, so that neither 1 + cos nor 1 - cos
    // cancels.
    let c = dot(from_dir, to_dir);
    if c >= 0.0 {
        return quat_normalize(vec4f(cross(from_dir, to_dir), 1.0 + c));
    }

    // Nearly opposite vectors: `from_dir + to_dir` is computed with small
    // relative error, so its cross product with `from_dir` gives an accurate
    // axis, where `cross(from_dir, to_dir)` would be dominated by rounding.
    let raw = cross(from_dir, from_dir + to_dir);
    let sine = length(raw);
    let fallback = orthonormal_basis(from_dir)[1];
    let candidate = normalize_or_vec3f(raw, fallback);

    // Remove any part along `from_dir` left by rounding: an axis that is not
    // perpendicular to `from_dir` would send it far from `to_dir` under a
    // nearly half turn.
    let axis = normalize_or_vec3f(cross(from_dir, cross(candidate, from_dir)), fallback);
    return quat_normalize(vec4f(axis * (1.0 - c), sine));
}
