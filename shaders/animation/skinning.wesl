// Generated from src/shaders/animation/skinning.wesl.j2. Do not edit.
//! [Skinning](https://en.wikipedia.org/wiki/Skeletal_animation): moves a mesh vertex with a weighted mix of up to four bones.
//!
//! Load the vertex's four bone transforms, blend them into one transform with
//! the vertex's weights, then apply the result to the position and normal.
//! Each bone transform takes the mesh's rest pose to its animated pose. It is
//! the bone's current transform times the inverse of its rest transform.
//!
//! There are two ways to blend:
//!
//! - **Linear blend skinning**, with [`affine_rows_blend`], averages the
//!   matrices. It is the cheaper blend and accepts any affine bone, including
//!   nonuniform scale and shear. The mesh loses volume where bones turn far
//!   apart, most visibly in a twisted wrist or shoulder. Halfway between two
//!   bones twisted by 180°, it collapses onto the twist axis.
//! - **Dual quaternion skinning**, with [`dual_quat_blend`], averages rigid
//!   motions and always gives a rigid motion, so twisted joints keep their
//!   volume. Bones can only rotate and translate. Bent joints can bulge
//!   outward, and the mesh can jump when two bones turn past 180° from each
//!   other. Each bone takes 32 bytes, against 48 for matrix rows.
//!
//! Start with linear blending. Choose dual quaternions for joints that twist,
//! when the bones have no scale or you can split it off as shown below.
//!
//! ```wesl
//! import nibe_gpu::animation::skinning::{DualQuat, affine_rows_blend, affine_rows_normal, dual_quat_blend, dual_quat_point, dual_quat_vector};
//! import nibe_gpu::transforms::affine::affine_rows_point;
//!
//! struct Vertex {
//!     position: vec3f,
//!     normal: vec3f,
//! }
//!
//! // Load `bones` from a palette with
//! // `array(palette[joints.x], palette[joints.y], palette[joints.z], palette[joints.w])`.
//! fn skin_linear(v: Vertex, bones: array<mat3x4f, 4>, weights: vec4f) -> Vertex {
//!     let rows = affine_rows_blend(bones, weights);
//!     return Vertex(affine_rows_point(rows, v.position), affine_rows_normal(rows, v.normal));
//! }
//!
//! fn skin_rigid(v: Vertex, bones: array<DualQuat, 4>, weights: vec4f) -> Vertex {
//!     let motion = dual_quat_blend(bones, weights);
//!     return Vertex(dual_quat_point(motion, v.position), dual_quat_vector(motion, v.normal));
//! }
//! ```
//!
//! ### Weights
//!
//! Both blends treat weights the same way:
//!
//! - Weights must not be negative.
//! - Only their ratios matter. They are divided by their sum, so weights that
//!   miss 1 after quantization do not shrink or move the mesh.
//! - For fewer than four bones, set the unused weights to zero. A bone with
//!   zero weight has no effect, so its transform can be all zeros.
//! - If every weight is zero, the blend is the identity transform. The vertex
//!   stays at its rest position in mesh space, which can be far from the rest
//!   of the mesh when the bones also move it into the world.
//!
//! For more than four bones, blend each group of four with
//! [`affine_rows_blend`], then blend the results, weighting each by its group's
//! total weight. Results of [`dual_quat_blend`] can't be combined this way,
//! because each has been scaled to unit length.
//!
//! ### Bones with scale
//!
//! A dual quaternion cannot hold scale, shear or mirroring. To use scaled bones
//! with dual quaternion skinning, split each bone into a scale and a rigid
//! motion that follows it. Blend the two kinds separately. Apply the blended
//! scale to the vertex first, then the blended motion.
//!
//! Scale each bone about its own joint: the point it turns about, where it meets
//! its parent. A scale about the mesh's origin gives the same result for one
//! bone, but pulls joints out of place when bones with different scales are
//! blended.
//!
//! ```wesl
//! import nibe_gpu::animation::skinning::{DualQuat, dual_quat_from_rigid};
//! import nibe_gpu::linalg::decomposition::polar_mat3x3f;
//! import nibe_gpu::transforms::affine::affine_rows_point;
//! import nibe_gpu::transforms::quaternion::quat_from_mat3;
//!
//! struct SplitBone {
//!     // Packed rows. Blend with `affine_rows_blend` and apply first.
//!     scale: mat3x4f,
//!     // Blend with `dual_quat_blend` and apply second.
//!     motion: DualQuat,
//! }
//!
//! // Splits a bone given as packed rows. `joint` is the position of the bone's
//! // joint in the mesh's rest pose, in mesh space.
//! fn split_bone(bone: mat3x4f, joint: vec3f) -> SplitBone {
//!     let parts = polar_mat3x3f(transpose(mat3x3f(bone[0].xyz, bone[1].xyz, bone[2].xyz)));
//!
//!     // Scaling moves a point `p` to `stretch * p + offset`, which keeps the
//!     // joint in place. `stretch` is symmetric, so its columns are its rows.
//!     let stretch = parts.stretch;
//!     let offset = joint - stretch * joint;
//!     let scale = mat3x4f(vec4f(stretch[0], offset.x), vec4f(stretch[1], offset.y), vec4f(stretch[2], offset.z));
//!
//!     // The motion then takes the joint to where the whole bone takes it.
//!     let translation = affine_rows_point(bone, joint) - parts.rotation * joint;
//!     return SplitBone(scale, dual_quat_from_rigid(quat_from_mat3(parts.rotation), translation));
//! }
//! ```

import nibe_gpu::transforms::affine::{Similarity, transform_normal};
import nibe_gpu::transforms::quaternion::{quat_conjugate, quat_identity, quat_mul, quat_rotate};

/// A rigid motion, a rotation followed by a translation, stored as a unit
/// [dual quaternion](https://en.wikipedia.org/wiki/Dual_quaternion).
///
/// Create one with [`dual_quat_from_rigid`]. Negating both fields gives the same
/// motion.
///
/// In storage and uniform buffers the struct is 32 bytes with 16-byte
/// alignment: `real` at byte 0 and `dual` at byte 16.
public struct DualQuat {
    /// Unit quaternion (XYZW) of the rotation.
    real: vec4f,

    /// Half the product of the translation, as a quaternion with `w` = 0, and
    /// `real`. It is perpendicular to `real`: their dot product is zero.
    dual: vec4f,
}

/// Returns the dual quaternion that rotates by `rotation`, then moves by
/// `translation`.
///
/// Requires a unit-length `rotation` (XYZW), accurate to a few ULP. For a
/// rotation matrix, get it from
/// [`quat_from_mat3`](nibe_gpu::transforms::quaternion::quat_from_mat3).
@must_use public fn dual_quat_from_rigid(rotation: vec4f, translation: vec3f) -> DualQuat {
    return DualQuat(rotation, 0.5 * quat_mul(vec4f(translation, 0.0), rotation));
}

/// Returns the rotation and translation of `q`, as a
/// [`Similarity`](nibe_gpu::transforms::affine::Similarity) with a scale of 1.
///
/// The rotation is `q.real` unchanged. The error in the translation is a few
/// ULP of its length.
///
/// Requires a unit `q`, as [`dual_quat_from_rigid`] and [`dual_quat_blend`]
/// return.
@must_use public fn dual_quat_to_rigid(q: DualQuat) -> Similarity {
    return Similarity(q.real, dual_quat_translation(q), 1.0);
}

// Returns the translation of the unit dual quaternion `q`: the vector part of
// 2 * dual * conjugate(real).
fn dual_quat_translation(q: DualQuat) -> vec3f {
    return 2.0 * quat_mul(q.dual, quat_conjugate(q.real)).xyz;
}

/// Returns the point `p` rotated and then translated by `q`.
///
/// Requires a unit `q`, as [`dual_quat_from_rigid`] and [`dual_quat_blend`]
/// return. The error in each component is a few ULP of the larger of the
/// lengths of `p` and the translation.
@must_use public fn dual_quat_point(q: DualQuat, p: vec3f) -> vec3f {
    return quat_rotate(q.real, p) + dual_quat_translation(q);
}

/// Returns the direction `v` rotated by `q`, without the translation.
///
/// Use it for normals and tangents too: a rigid motion keeps their lengths and
/// the angles between them.
///
/// Requires a unit `q`, as [`dual_quat_from_rigid`] and [`dual_quat_blend`]
/// return.
@must_use public fn dual_quat_vector(q: DualQuat, v: vec3f) -> vec3f {
    return quat_rotate(q.real, v);
}

// Weights scaled to sum to 1, or all zero when no bone is used.
struct Shares {
    weights: vec4f,
    used: bool,
}

fn weight_shares(weights: vec4f) -> Shares {
    let total = dot(weights, vec4f(1.0));
    let used = total > 0.0;
    return Shares(weights / select(1.0, total, used), used);
}

/// Returns the weighted average of four affine transforms, for linear blend
/// skinning.
///
/// Each bone is given as packed rows, the format of
/// [`affine_rows_from_mat4`](nibe_gpu::transforms::affine::affine_rows_from_mat4),
/// and so is the result. Apply the result to positions with
/// [`affine_rows_point`](nibe_gpu::transforms::affine::affine_rows_point) and to
/// normals with [`affine_rows_normal`].
///
/// Bones may scale unevenly, shear or mirror. The average of rotations is not a
/// rotation: it shrinks the mesh, more so the further apart the bones turn. Use
/// [`dual_quat_blend`] where that shows.
///
/// Requires nonnegative `weights`. They are divided by their sum, so they need
/// not add up to 1. If all four are zero, the result is the identity transform,
/// which leaves the vertex in mesh space.
@must_use public fn affine_rows_blend(bones: array<mat3x4f, 4>, weights: vec4f) -> mat3x4f {
    let shares = weight_shares(weights);
    let w = shares.weights;
    var rows = bones[0] * w.x + bones[1] * w.y + bones[2] * w.z + bones[3] * w.w;
    if !shares.used {
        rows = mat3x4f(
                vec4f(1.0, 0.0, 0.0, 0.0),
                vec4f(0.0, 1.0, 0.0, 0.0),
                vec4f(0.0, 0.0, 1.0, 0.0),
            );
    }
    return rows;
}

/// Returns the unit normal of a surface after the packed affine transform
/// `rows`, given its normal `n` before it.
///
/// The result stays perpendicular to the surface under nonuniform scale and
/// shear, and on the same side of it under mirroring. `n` need not be unit
/// length. The result is the zero vector when `rows` flattens the surface onto a
/// line or a point.
///
/// This is [`transform_normal`](nibe_gpu::transforms::affine::transform_normal)
/// for packed rows, and its requirements and known issue apply to the linear
/// part of `rows`. For example, its entries and the components of `n` must be
/// no larger than 2^20 in magnitude.
///
/// After [`affine_rows_blend`], the result ignores how the weights change across
/// the surface, as is usual in skinning. Where they change quickly between
/// bones that are far apart in pose, it can lean away from the true normal of
/// the skinned surface.
@must_use public fn affine_rows_normal(rows: mat3x4f, n: vec3f) -> vec3f {
    let linear = transpose(
            mat3x3f(
                rows[0].xyz,
                rows[1].xyz,
                rows[2].xyz,
            ),
        );
    return transform_normal(linear, n);
}

/// Returns the weighted blend of four rigid motions, for dual quaternion
/// skinning.
///
/// The result is a unit dual quaternion, so it never scales or shears the
/// mesh. Apply it to positions with [`dual_quat_point`] and to normals with
/// [`dual_quat_vector`].
///
/// A bone and its negation, with both fields negated, are the same motion and
/// give the same result. Every bone is blended along the shorter turn from the
/// bone with the largest weight. The mesh can jump in two cases:
///
/// - A bone moves past a half turn from the heaviest one. At a half turn, both
///   ways are equally short and either may be used.
/// - Three or more bones have turns that span more than 180°, and a different
///   bone becomes the heaviest from one vertex to the next.
///
/// Neither happens while all of a vertex's bones are turned less than 90° from
/// some common orientation.
///
/// Requires unit dual quaternions, as [`dual_quat_from_rigid`] returns, for
/// every bone with a nonzero weight.
///
/// Requires nonnegative `weights`. They are divided by their sum, so they need
/// not add up to 1. If all four are zero, the result is the identity motion,
/// which leaves the vertex in mesh space.
@must_use public fn dual_quat_blend(bones: array<DualQuat, 4>, weights: vec4f) -> DualQuat {
    let shares = weight_shares(weights);
    let w = shares.weights;

    // Find the rotation of the heaviest bone. Slot 0 may be unused, so it cannot
    // serve as the reference for the signs.
    var pivot = bones[0].real;
    var heaviest = w.x;
    if w.y > heaviest {
        pivot = bones[1].real;
        heaviest = w.y;
    }
    if w.z > heaviest {
        pivot = bones[2].real;
        heaviest = w.z;
    }
    if w.w > heaviest {
        pivot = bones[3].real;
    }

    // Negate the bones on the far side of the pivot, then sum. Every term now
    // has a nonnegative component along the pivot, whose own share is at least
    // 1/4, so the real sum is never shorter than 1/4.
    let reals = mat4x4f(
            bones[0].real,
            bones[1].real,
            bones[2].real,
            bones[3].real,
        );
    let duals = mat4x4f(
            bones[0].dual,
            bones[1].dual,
            bones[2].dual,
            bones[3].dual,
        );
    let signed_weights = select(w, -w, pivot * reals < vec4f(0.0));
    let real_sum = reals * signed_weights;
    let dual_sum = duals * signed_weights;

    // Scale to a unit rotation. With no bones used both sums are zero, and the
    // identity rotation completes the identity motion.
    let inverse_length = inverseSqrt(select(1.0, dot(real_sum, real_sum), shares.used));
    let real = select(quat_identity, real_sum * inverse_length, shares.used);
    let dual = dual_sum * inverse_length;

    // Remove the part of `dual` along `real`, which a unit dual quaternion does
    // not have.
    return DualQuat(real, dual - real * dot(real, dual));
}
