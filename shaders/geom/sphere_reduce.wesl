// Generated from src/shaders/geom/sphere_reduce.wesl.j2. Do not edit.
//! Enclose a point set in one pass over the points. Split the points among
//! lanes in any order. Each lane builds a local box, then all lanes call
//! [`reduce_enclosing_sphere`] once, including lanes with no points.
//!
//! ```wesl
//! import workgroup::context::WORKGROUP_SIZE;
//! import nibe_gpu::geom::box::{box_empty_3d_f32, box_expand_3d_f32};
//! import nibe_gpu::geom::sphere_reduce::reduce_enclosing_sphere;
//!
//! var bounds = box_empty_3d_f32();
//! for (var i = ctx.index; i < count; i += WORKGROUP_SIZE) {
//!     bounds = box_expand_3d_f32(bounds, points[i]);
//! }
//! let sphere = reduce_enclosing_sphere(bounds, ctx);
//! ```

// Provenance: original Nibe code.
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::reduce::reduce_min_max_vec3f;
import nibe_gpu::geom::box::{Box_3d_f32, box_centre_3d, box_empty_3d_f32, box_is_empty_3d_f32};

/// Returns a closed sphere enclosing all lanes' boxes, with centre in
/// `xyz` and radius in `w`, as in [`sphere_merge`](nibe_gpu::geom::sphere::sphere_merge).
/// Empty boxes contribute nothing. An empty set returns `vec4f(0, 0, 0, -1)`.
/// Check for that sentinel before using the sphere. Coincident points give
/// radius zero, which represents a point here.
///
/// The centre is the midpoint of the combined box. The radius reaches its
/// farthest corner with a rounding margin, so it can exceed the smallest
/// enclosing radius when corners are unoccupied. Only coordinate extrema
/// cross lanes. For fixed floating-point evaluation the result is independent
/// of point order and lane count, apart from the sign of zero.
///
/// The usual magnitude limits apply only to nonempty boxes. Empty boxes,
/// including the sentinel from [`box_empty_3d_f32`](nibe_gpu::geom::box::box_empty_3d_f32),
/// are exempt. The radius includes a relative margin of 2^-18 for ordinary
/// WGSL rounding. Enclosure depends on preserving the offsets from the
/// rounded centre. If fast math reassociates them into half-spans, the
/// sphere can miss an endpoint when the midpoint rounds to the other one.
///
/// Workgroup collective, compute only. All lanes call in uniform control flow
/// with the entry point's `ctx` unchanged. The `WORKGROUP_SIZE` override must
/// match the total invocation count in the workgroup, which need not be a
/// power of two. With `subgroups` enabled, Naga requires both Y and Z to be 1.
/// The result is workgroup-uniform and can control branches or loops that
/// call other collectives.
///
/// Requires `4 * WORKGROUP_SIZE` free ordinary scratch words. With
/// `6 * WORKGROUP_SIZE` free, the extrema take one reduction instead of two.
/// With `subgroups`, three additional workgroup variables of 4, 16 and 32
/// bytes count as 64 bytes total toward the device limit. On exhaustion the
/// reduction records the shortfall without touching the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn reduce_enclosing_sphere(bounds: Box_3d_f32, ctx: WorkgroupContext) -> vec4f {
    // A box can be inverted on just one axis. Ignore all three in that case.
    var local = bounds;
    if box_is_empty_3d_f32(bounds) {
        local = box_empty_3d_f32();
    }
    let limits = reduce_min_max_vec3f(local.low, local.high, ctx);
    let box = Box_3d_f32(limits.min, limits.max);
    if box_is_empty_3d_f32(box) {
        return vec4f(0.0, 0.0, 0.0, -1.0);
    }

    // A midpoint can round to one endpoint. Bound each axis from the
    // returned centre, even when the farthest faces meet at an unused corner.
    let centre = box_centre_3d(box);
    let reach = max(centre - box.low, box.high - centre);
    // Each nonzero reach is at least 2^-61, so its square stays normal.
    // With e = 2^-23, subtraction costs at most e relative error. Squaring
    // and two positive additions give at most five factors of (1 - e)
    // including the two copies of the offset. A 32e margin also covers
    // sqrt (inherited from inverseSqrt and division) and final rounding.
    return vec4f(centre, length(reach) * 1.000003814697265625);
}
