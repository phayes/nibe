// Generated from src/shaders/sampling/normal_map.wesl.j2. Do not edit.
//! Blend two normal maps in the same tangent frame. The x and y axes follow
//! the tangent and bitangent. The flat normal points along +z and leaves
//! the other normal unchanged up to rounding.
//!
//! Choose Whiteout for a symmetric blend or RNM to preserve the detail
//! map's tilt relative to the base.
//!
//! Decode a linear RGB sample in [0, 1] with `rgb * 2.0 - 1.0`. Normalize
//! after filtering and use the same green-channel convention for both maps.

import nibe_gpu::math::vector::normalize_or_vec3f;

/// Returns the unit tangent-space normal from a Whiteout blend.
/// It adds the xy tilts and multiplies the z components before normalizing.
/// Swapping the maps gives the same result.
///
/// `base` and `detail` must be unit normals with nonnegative z.
/// Near cancellation, small input errors can change the direction sharply.
/// If the blend has length below 2^-51 before normalization, as for opposite
/// normals in the tangent plane, the result is the flat normal (+z).
@must_use public fn blend_normals_whiteout(base: vec3f, detail: vec3f) -> vec3f {
    let blended = vec3f(base.xy + detail.xy, base.z * detail.z);
    return normalize_or_vec3f(blended, vec3f(0.0, 0.0, 1.0));
}

/// Returns the unit tangent-space normal from reoriented normal mapping (RNM).
/// It applies the shortest rotation from +z to `base` to the `detail` normal,
/// preserving the angle of the detail relative to its new surface.
/// The rotation preserves length up to rounding and the function does
/// not renormalize the result.
///
/// Both normals must have unit length. `base` must have nonnegative z,
/// which excludes the ambiguous half-turn to −z. `detail` may point in
/// either hemisphere. Even with both inputs facing outward, the result
/// can have negative z.
@must_use public fn blend_normals_rnm(base: vec3f, detail: vec3f) -> vec3f {
    // Rotate in the plane spanned by +z and base, leaving the perpendicular
    // component unchanged. The denominator stays in [1, 2] even for a flat base.
    let projection = dot(base.xy, detail.xy);
    let tilt = detail.z - projection / (1.0 + base.z);
    return vec3f(detail.xy + base.xy * tilt, base.z * detail.z - projection);
}
