// Generated from src/shaders/spatial/ray_query.wesl.j2. Do not edit.
//! Trace rays through a scene with the GPU's built-in ray tracing.
//!
//! The application puts its triangle meshes in an *acceleration structure*, a
//! search tree that the graphics driver builds and stores in its own format.
//! [`trace_closest`] then finds the first triangle a ray meets. GPUs with ray
//! tracing hardware speed up the search.
//!
//! To search a tree that your own shaders can build and read, on any GPU, use
//! [`spatial::bvh`](spatial.md#module-spatialbvh) instead.
//!
//! ```wesl
//! import nibe_gpu::spatial::ray_query::trace_closest;
//!
//! @group(0) @binding(0) var scene: acceleration_structure;
//!
//! // Returns the distance to the scene from `eye`, or -1 when nothing is there.
//! // `forward` must have unit length.
//! fn distance_ahead(eye: vec3f, forward: vec3f) -> f32 {
//!     let found = trace_closest(scene, eye, forward, 0.0, 1000.0);
//!     return select(-1.0, found.t, found.hit);
//! }
//! ```
//!
//! ### Requirements
//!
//! This module uses ray queries, an experimental
//! [wgpu](https://docs.rs/wgpu) extension that is not part of standard WGSL.
//! Browsers do not support it. Create the device with
//! `Features::EXPERIMENTAL_RAY_QUERY` and nonzero acceleration structure
//! limits. If you link shaders with the `wesl` Rust crate, turn on its
//! `naga-ext` feature. Shaders that do not import this module need none of this.

enable wgpu_ray_query;

// Values for `RayDesc.flags` and `RayDesc.cull_mask`.
const FORCE_OPAQUE = 1u;
const EVERY_INSTANCE = 0xffu;

/// The closest hit found by [`trace_closest`]. Every field is zero or `false`
/// on a miss.
public struct SceneRayHit {
    /// Whether the ray hit a triangle.
    hit: bool,

    /// Ray parameter at the hit: `origin + t * direction` locates the point.
    /// This is a distance only when `direction` has unit length.
    t: f32,

    /// Weights of the triangle's first, second and third corners at the hit.
    /// They sum to 1 up to rounding.
    weights: vec3f,

    /// Whether the ray hit the front face: the side from which the triangle's
    /// corners appear counter-clockwise in the mesh's own coordinates.
    /// Mirroring an instance does not swap its faces.
    front: bool,

    /// Position of the instance in the scene's instance list.
    instance: u32,

    /// The instance's `custom_data`, a 24-bit number set by the application.
    instance_data: u32,

    /// Position of the geometry in the list the mesh was built from.
    geometry: u32,

    /// Position of the triangle in its geometry.
    primitive: u32,
}

fn is_finite_vec3f(v: vec3f) -> bool {
    return all((bitcast<vec3u>(v) & vec3u(0x7f800000u)) != vec3u(0x7f800000u));
}

/// Finds the closest triangle in `scene` that a ray meets. A hit lies at
/// `origin + t * direction`, with `t` between `t_min` and `t_max`.
///
/// `direction` need not have unit length, but its length must be from 2^-60 to
/// 2^60. `t` measures multiples of `direction`.
///
/// Returns a miss when `direction` is zero, when any argument is infinite or
/// NaN, or unless `0 <= t_min <= t_max`.
///
/// Every triangle counts as solid and is hit from both sides, whatever its
/// opacity flags or its instance's mask, unless that mask is 0. Bounding-box
/// geometry is ignored. Build instances without the `FRONT_FACE_CCW` flag,
/// which would reverse `front`.
///
/// Whether a ray along an edge or through a corner hits, and which of several
/// triangles at the same `t` is returned, depends on the GPU.
///
/// A ray that starts on a triangle, such as a shadow ray leaving a hit point,
/// can hit that triangle again near `t = 0`. Start such a ray with a small
/// positive `t_min`, or move its origin off the surface.
@must_use
public fn trace_closest(
    scene: acceleration_structure,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> SceneRayHit {
    // Handle rays for which a query's result would depend on the GPU.
    let finite = is_finite_vec3f(origin) && is_finite_vec3f(direction)
        && is_finite_vec3f(vec3f(t_min, t_max, 0.0));
    if !finite || dot(direction, direction) == 0.0 || t_min < 0.0 || t_max < t_min {
        return SceneRayHit();
    }

    // Treating triangles as opaque makes the search keep the closest one. The
    // loop only passes over bounding boxes, which are never opaque.
    var query: ray_query;
    rayQueryInitialize(
        &query,
        scene,
        RayDesc(FORCE_OPAQUE, EVERY_INSTANCE, t_min, t_max, origin, direction),
    );
    while rayQueryProceed(&query) {}

    let found = rayQueryGetCommittedIntersection(&query);
    if found.kind != RAY_QUERY_INTERSECTION_TRIANGLE {
        return SceneRayHit();
    }
    let uv = found.barycentrics;
    return SceneRayHit(
            true,
            found.t,
            vec3f(1.0 - uv.x - uv.y, uv),
            found.front_face,
            found.instance_index,
            found.instance_custom_data,
            found.geometry_index,
            found.primitive_index,
        );
}
