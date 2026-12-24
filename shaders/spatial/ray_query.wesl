// Generated from src/shaders/spatial/ray_query.wesl.j2. Do not edit.
//! Find the closest triangle along a ray with [`trace_closest`], or use
//! [`trace_any`] to check whether a triangle blocks the ray. To trace your own
//! shapes, such as spheres, put a box around each one and use [`shape_ray`].
//!
//! These functions search an `acceleration_structure`, an index the graphics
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
//! ### Tracing your own shapes
//!
//! The GPU finds the boxes a ray reaches. Your shader tests the shape in each
//! box and accepts the hits it wants. The search keeps the closest one.
//!
//! ```wesl
//! import nibe_gpu::spatial::ray_query::{
//!     shape_ray, shape_ray_accept, shape_ray_candidate, shape_ray_desc,
//! };
//! import nibe_gpu::geom::sphere::sphere_ray_interval;
//!
//! @group(0) @binding(0) var scene: acceleration_structure;
//! // One sphere per box, in the same order: centre, then radius.
//! @group(0) @binding(1) var<storage, read> spheres: array<vec4f>;
//!
//! // Returns the index of the closest sphere, or -1 if the ray misses.
//! fn closest_sphere(eye: vec3f, forward: vec3f) -> i32 {
//!     var q = shape_ray(eye, forward, 0.0, 1000.0);
//!     var rays: ray_query;
//!     rayQueryInitialize(&rays, scene, shape_ray_desc(q));
//!     while rayQueryProceed(&rays) {
//!         if !shape_ray_candidate(&q, rayQueryGetCandidateIntersection(&rays)) {
//!             continue;
//!         }
//!         let sphere = spheres[q.id];
//!         let span = sphere_ray_interval(
//!             sphere.xyz, sphere.w, q.local_origin, q.local_direction, q.t_min, q.t_max,
//!         );
//!         if span.x <= span.y && shape_ray_accept(&q, span.x) {
//!             rayQueryGenerateIntersection(&rays, q.limit);
//!         }
//!     }
//!     return select(-1, i32(q.best_id), q.found);
//! }
//! ```
//!
//! wgpu does not let you pass a `ray_query` to a function, so your shader
//! declares it and makes the four `rayQuery` calls.
//!
//! - **Find the shape** from `q.id`, the position of its box in the buffer used
//!   to build the mesh. Store your shapes in the same order. If the scene has
//!   several meshes, set each instance's `custom_data` to the index of its
//!   mesh's first shape and use `q.instance_data + q.id`.
//! - **Test the shape** against `q.local_origin` and `q.local_direction`, which
//!   are in the same coordinates as the box. Accept the first crossing at or
//!   after `q.t_min`. A ray that starts inside a shape has already passed the
//!   crossing where it would have entered.
//! - **Find any hit** by returning as soon as [`shape_ray_accept`] returns
//!   `true`.
//! - **Mix shapes and triangles** by calling [`trace_closest`] first. If it hit,
//!   pass its `t` as the `t_max` of [`shape_ray`], as in
//!   `select(t_max, found.t, found.hit)`. This search ignores triangles, and the
//!   triangle searches ignore boxes.
//!
//! The loop follows [`bvh_ray`](nibe_gpu::spatial::bvh::bvh_ray), which
//! works on any GPU. Both accept hits at `t_min` and `t_max`, and favour the
//! smaller ID when hits are equal. Unlike `bvh_ray`, [`shape_ray`]:
//!
//! - gives no candidates for a zero direction or a negative `t_min`;
//! - visits boxes in an order the driver chooses;
//! - needs a structure that the application builds with
//!   `BlasGeometries::AabbGeometries` and rebuilds after a change.
//!
//! When you build the boxes:
//!
//! - **Keep each shape inside its box**, with a little room to spare. The GPU
//!   can miss a hit outside the box. The spare room covers rounding in `t`.
//! - **Don't swap the corners.** Every minimum must be at most its maximum.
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

import nibe_gpu::bits::float::classify::{is_finite_bits_f32, is_finite_bits_vec3f};

enable wgpu_ray_query;

// Accept triangle hits automatically, even for transparent geometry.
const FORCE_OPAQUE = 1u;
// Leave every triangle hit for the shader to accept or ignore.
const FORCE_NO_OPAQUE = 2u;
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

// Whether a query gives the same result for this ray on every GPU, apart from
// rounding. Ray queries leave the result undefined for other rays.
// Every search finds nothing if this check fails.
fn is_traceable(origin: vec3f, direction: vec3f, t_min: f32, t_max: f32) -> bool {
    let finite =
        all(is_finite_bits_vec3f(origin)) && all(is_finite_bits_vec3f(direction))
        && is_finite_bits_f32(t_min) && is_finite_bits_f32(t_max);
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

/// State of a [`shape_ray`] search. Read its fields only.
///
/// The current box and the best hit are each identified by four numbers. In a
/// scene with one instance of one group of boxes, `id` and `best_id` are enough.
public struct ShapeRayQuery {
    /// Index of the current box within its group. Valid, like the other
    /// fields for the current box, after [`shape_ray_candidate`] returns `true`.
    id: u32,
    /// Index of the current box's group in the list used to build the mesh.
    geometry: u32,
    /// Position of the current box's instance in the scene's instance list,
    /// counted as in [`SceneRayHit`].
    instance: u32,
    /// The 24-bit `custom_data` of the current box's instance.
    instance_data: u32,
    /// Ray origin in the coordinates the current box was built in.
    local_origin: vec3f,
    /// Ray direction in the coordinates the current box was built in. A hit
    /// has the same `t` along the local ray as along the original ray. In a
    /// scaled instance this is not a unit vector, even if `direction` is.
    local_direction: vec3f,

    /// Whether any hit has been accepted.
    found: bool,
    /// Index of the winning box within its group when `found` is true.
    best_id: u32,
    /// Group of the winning box when `found` is true.
    best_geometry: u32,
    /// Instance of the winning box when `found` is true.
    best_instance: u32,
    /// The `custom_data` of the winning instance when `found` is true.
    best_instance_data: u32,

    /// Ray origin in world coordinates.
    origin: vec3f,
    /// Ray direction in world coordinates.
    direction: vec3f,
    /// Lower inclusive ray parameter.
    t_min: f32,
    /// Upper inclusive ray parameter, tightened to `t` on each accepted hit.
    t_max: f32,
    /// Value to pass to `rayQueryGenerateIntersection` after a hit is
    /// accepted. It lies slightly beyond `t_max`.
    limit: f32,
}

// The GPU may leave out a box that the ray touches only at an end of the search
// range. Search slightly past the ends, so `shape_ray_accept` alone decides
// which hits count. The added constant, 2^-100, moves a `t_max` of zero.
fn widen_up(t: f32) -> f32 {
    // Widening the largest values would overflow. Use the largest `f32`.
    let widest = 3.40281e38;
    let widened = min(t, widest) * 1.00000095367431640625 + 7.888609e-31;
    return select(widened, 3.4028234663852886e38, t > widest);
}

// Ray queries do not allow a negative start, so zero stays where it is.
fn widen_down(t: f32) -> f32 {
    return max(t * 0.99999904632568359375 - 7.888609e-31, 0.0);
}

/// Starts a search for shapes inside bounding boxes, over the inclusive
/// interval `t_min` to `t_max` along `origin + t * direction`. See
/// [the example](spatial.md#module-spatialray_query) for the full loop.
///
/// The length of `direction` need not be 1. For a segment from `a` to `b`, use
/// origin `a`, direction `b - a` and the interval `[0, 1]`.
///
/// A zero direction, a NaN or infinity in any argument, or a range that
/// fails `0 <= t_min <= t_max` gives no candidates. The search skips instances
/// whose mask is zero.
///
/// With a `t_min` of 0, the GPU can miss a box that the ray leaves exactly at
/// its origin. If a shape's surface there should count as a hit, make its box
/// slightly larger than the shape.
@must_use
public fn shape_ray(origin: vec3f, direction: vec3f, t_min: f32, t_max: f32) -> ShapeRayQuery {
    var q: ShapeRayQuery;
    q.origin = origin;
    q.direction = direction;
    q.t_min = t_min;
    q.t_max = t_max;
    q.limit = widen_up(t_max);
    return q;
}

/// Returns the ray to pass to `rayQueryInitialize`. Call it once on a new
/// query from [`shape_ray`], before accepting any hit.
@must_use public fn shape_ray_desc(q: ShapeRayQuery) -> RayDesc {
    // The GPU's behavior is undefined for an invalid ray. Send a valid one
    // that matches no instance.
    if !is_traceable(q.origin, q.direction, q.t_min, q.t_max) {
        return RayDesc(FORCE_NO_OPAQUE, 0u, 0.0, 1.0, vec3f(), vec3f(0.0, 0.0, 1.0));
    }

    // Opaque triangles would shorten the search without asking the shader.
    // The flag that skips triangles needs a Vulkan feature that wgpu does not
    // enable, and has no effect on Metal.
    let start = widen_down(q.t_min);
    return RayDesc(FORCE_NO_OPAQUE, EVERY_INSTANCE, start, q.limit, q.origin, q.direction);
}

/// Returns `true` if `candidate` is a bounding box, and stores which box it is
/// and the ray in that box's coordinates in `q`. Returns `false` for a
/// triangle, which you should skip.
///
/// Call it after each `rayQueryProceed` that returns `true`, with the result
/// of `rayQueryGetCandidateIntersection`.
///
/// Every box the ray touches within `t_min` to `t_max` becomes a candidate,
/// in no particular order, with one exception at a `t_min` of 0 described in
/// [`shape_ray`]. Accepting a hit narrows that range. The GPU can also report
/// boxes the ray misses, and can report a box more than once. If repeats
/// matter, as when counting, build the boxes with the wgpu geometry flag
/// `NO_DUPLICATE_ANY_HIT_INVOCATION`.
@must_use
public fn shape_ray_candidate(q: ptr<function, ShapeRayQuery>, candidate: RayIntersection) -> bool {
    if candidate.kind != RAY_QUERY_INTERSECTION_AABB {
        return false;
    }
    (*q).id = candidate.primitive_index;
    (*q).geometry = candidate.geometry_index;
    (*q).instance = candidate.instance_index;
    (*q).instance_data = candidate.instance_custom_data;
    (*q).local_origin = candidate.world_to_object * vec4f((*q).origin, 1.0);
    (*q).local_direction = candidate.world_to_object * vec4f((*q).direction, 0.0);
    return true;
}

// Whether the current box precedes the best one by instance, then group,
// then index within the group.
fn shape_precedes_best(q: ptr<function, ShapeRayQuery>) -> bool {
    if (*q).instance != (*q).best_instance {
        return (*q).instance < (*q).best_instance;
    }
    if (*q).geometry != (*q).best_geometry {
        return (*q).geometry < (*q).best_geometry;
    }
    return (*q).id < (*q).best_id;
}

/// Returns `true` if the shape in the current box wins, and updates `found`,
/// the `best_` fields, `t_max` and `limit`. Pass the ray parameter of the first
/// place the ray crosses the shape at or after `t_min`. Values outside the
/// current interval lose, so passing an earlier crossing loses the hit. You can
/// call this several times for one candidate, and the smallest valid value wins.
///
/// When it returns `true`, call `rayQueryGenerateIntersection(&rays, q.limit)`
/// so the GPU skips boxes beyond the hit. Leaving out that call gives the
/// same result more slowly. Don't pass `t` itself, because the GPU could then
/// skip a box holding an equal hit.
///
/// Equal values favour the smaller `instance`, then the smaller `geometry`,
/// then the smaller `id`. The same shape placed by two different transforms can
/// give values that differ by rounding, and the smaller value then wins.
///
/// Keep each shape inside its box, with room for the rounding error in `t`.
/// Otherwise the GPU can skip a box that holds the closest hit.
///
/// Supply finite values. The function rejects nonfinite bit patterns that
/// reach it, but WGSL can change them before the call.
///
/// Known issue on Metal. If you pass a variable named `t` directly to
/// `rayQueryGenerateIntersection`, wgpu generates code that reads an
/// uninitialized value instead. The call can then do nothing, or tell the GPU
/// the wrong distance and hide closer shapes. Passing `q.limit` avoids this.
/// See [known issues](../known_issues.md#naga-metal-ray-query-hit-named-t).
@must_use public fn shape_ray_accept(q: ptr<function, ShapeRayQuery>, t: f32) -> bool {
    if !is_finite_bits_f32(t) || t < (*q).t_min || t > (*q).t_max {
        return false;
    }
    if (*q).found && t == (*q).t_max && !shape_precedes_best(q) {
        return false;
    }

    (*q).found = true;
    (*q).best_id = (*q).id;
    (*q).best_geometry = (*q).geometry;
    (*q).best_instance = (*q).instance;
    (*q).best_instance_data = (*q).instance_data;
    (*q).t_max = t;
    // Never raise the limit. wgpu's check would drop the call that passes it.
    (*q).limit = min((*q).limit, widen_up(t));
    return true;
}
