// Generated from src/shaders/spatial/ray_query.wesl.j2. Do not edit.
//! Find the closest triangle along a ray with [`trace_closest`], or use
//! [`trace_any`] to check whether a triangle blocks the ray.
//!
//! Both functions search an `acceleration_structure`, an index the graphics
//! driver builds from your meshes so the GPU can skip parts of the scene.
//! GPUs with ray tracing hardware can speed up this search.
//!
//! A mesh can appear several times in the scene. Each copy is an instance
//! with its own position, orientation and scale.
//!
//! Bind the scene to your shader and pass it as the first argument.
//!
//! ```wesl
//! import nibe_gpu::spatial::ray_query::trace_closest;
//!
//! @group(0) @binding(0) var scene: acceleration_structure;
//!
//! // With a unit vector `forward`, return the distance to the nearest
//! // triangle within 1000 units of `eye`, or -1 if the ray misses.
//! fn distance_ahead(eye: vec3f, forward: vec3f) -> f32 {
//!     let found = trace_closest(scene, eye, forward, 0.0, 1000.0);
//!     return select(-1.0, found.t, found.hit);
//! }
//! ```
//!
//! ### Requirements
//!
//! Ray queries are an experimental [wgpu](https://docs.rs/wgpu) extension
//! to WGSL. Browsers do not support them. For a search tree your shaders can
//! build and read on any GPU, use [`spatial::bvh`](spatial.md#module-spatialbvh).
//!
//! Choose an adapter that supports `Features::EXPERIMENTAL_RAY_QUERY`. When
//! creating the device, request that feature and nonzero acceleration
//! structure limits, and turn on `experimental_features`. If you link shaders with the Rust crate `wesl`,
//! enable its `naga-ext` feature. Shaders that do not import this module
//! need none of these settings.

enable wgpu_ray_query;

// Accept triangle hits automatically, even for transparent geometry.
const FORCE_OPAQUE = 1u;
// End the search as soon as a hit is accepted, even if a closer one exists.
const STOP_AT_FIRST_HIT = 4u;
// Match every instance with at least one bit set in its eight-bit mask.
const EVERY_INSTANCE = 0xffu;

/// Describes the nearest triangle that [`trace_closest`] found. Check `hit`
/// first. On a miss, all numbers are zero and both flags are `false`.
public struct SceneRayHit {
    /// `true` if the ray hit a triangle in the requested range.
    hit: bool,

    /// The hit point is `origin + t * direction`. Only a unit-length
    /// `direction` makes `t` the distance from `origin`.
    t: f32,

    /// Weights for the three vertices in mesh order. Use them to blend
    /// vertex values, such as colours, at the hit point. On a hit they
    /// sum to 1 up to rounding.
    weights: vec3f,

    /// `true` if the vertices appear counter-clockwise from the ray's
    /// origin in the mesh's right-handed coordinates. Mirroring the
    /// instance leaves the front and back faces unchanged.
    front: bool,

    /// Position of the instance in the scene's instance list, counting only
    /// the slots that hold an instance. With slot 0 empty, the instance in
    /// slot 1 has position 0.
    instance: u32,

    /// The 24-bit value the application assigned to the instance as
    /// `custom_data`, for example a material index.
    instance_data: u32,

    /// Index of the group of triangles in the list used to build the mesh.
    geometry: u32,

    /// Index of the triangle within that group.
    primitive: u32,
}

fn is_finite_vec3f(v: vec3f) -> bool {
    return all((bitcast<vec3u>(v) & vec3u(0x7f800000u)) != vec3u(0x7f800000u));
}

// Whether a query gives the same result for this ray on every GPU, apart from
// rounding. Ray queries leave the result undefined for other rays.
// Both searches return a miss if this check fails.
fn is_traceable(origin: vec3f, direction: vec3f, t_min: f32, t_max: f32) -> bool {
    let finite = is_finite_vec3f(origin) && is_finite_vec3f(direction)
        && is_finite_vec3f(vec3f(t_min, t_max, 0.0));
    return finite && dot(direction, direction) != 0.0 && t_min >= 0.0 && t_max >= t_min;
}

/// Returns `true` if any triangle in `scene` blocks the ray. For a shadow
/// test, this can be faster than [`trace_closest`] because the search can
/// stop as soon as it finds a blocker.
///
/// The search follows `origin + t * direction` between `t_min` and `t_max`.
/// To check the segment from `a` to `b`, use `trace_any(scene, a, b - a, 0.0, 1.0)`.
/// If `a` is on a surface, raise `t_min` slightly above 0 to avoid hitting
/// it. If `b` is on a surface, lower `t_max` slightly below 1.
///
/// The direction length limits, miss conditions and rules for which
/// triangles count are the same as for [`trace_closest`].
@must_use
public fn trace_any(
    scene: acceleration_structure,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> bool {
    if !is_traceable(origin, direction, t_min, t_max) {
        return false;
    }

    var query: ray_query;
    let flags = FORCE_OPAQUE | STOP_AT_FIRST_HIT;
    rayQueryInitialize(
        &query,
        scene,
        RayDesc(flags, EVERY_INSTANCE, t_min, t_max, origin, direction),
    );
    while rayQueryProceed(&query) {}
    return rayQueryGetCommittedIntersection(&query).kind == RAY_QUERY_INTERSECTION_TRIANGLE;
}

/// Returns the closest triangle hit in `scene` along the ray from `origin`.
/// The hit point is `origin + t * direction`, with `t` between `t_min` and
/// `t_max`. Check the `hit` field of [`SceneRayHit`] before using the result.
///
/// The length of `direction` must be from 2^-60 to 2^60. It need not be 1.
/// Each unit of `t` moves the point by one `direction` vector.
///
/// A zero direction, a NaN or infinity in any argument, or a range that
/// fails `0 <= t_min <= t_max` always gives a miss.
///
/// Both sides of every triangle count as solid, regardless of opacity
/// flags. The search includes every instance with a nonzero mask and
/// ignores bounding boxes. Leave `FRONT_FACE_CCW` off when building
/// instances. Turning it on reverses the meaning of `front`.
///
/// The GPU decides whether a ray along an edge or through a corner hits, and
/// whether a hit exactly at `t_min` or `t_max` counts. It also decides which
/// triangle to return when several share the same `t`.
///
/// A ray starting on a surface can hit it again near `t = 0`. For example,
/// when tracing a shadow ray from a hit point, use a small positive `t_min`
/// or move `origin` off the surface.
@must_use
public fn trace_closest(
    scene: acceleration_structure,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> SceneRayHit {
    if !is_traceable(origin, direction, t_min, t_max) {
        return SceneRayHit();
    }

    // The GPU keeps the closest triangle because all triangles count as
    // opaque. The loop only passes over bounding boxes, which count as hits
    // only if the shader accepts them.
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
