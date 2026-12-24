// Benchmark baseline for `spatial::bvh`. All searches follow parent links.
// Keep this copy fixed so results stay comparable across runs.
//! Search a binary bounding volume hierarchy (BVH) of 3D boxes. Each leaf
//! has an application-defined `u32` ID. Use that ID to look up a particle,
//! a mesh, a group of triangles or anything else inside the box.
//!
//! Upload your own tree or build one on the GPU with
//! [`spatial::bvh_build`](spatial.md#module-spatialbvh_build).
//!
//! See [BVH (Bounding Volume Hierarchy)](../tutorial/bvh.md) for a full tutorial.
//!
//! ### Choose a query
//!
//! | Start with | Search region | Example |
//! | --- | --- | --- |
//! | [`bvh_overlap`] | A box, including its boundary | [Find possible collision pairs](../tutorial/bvh.md#overlap-queries) |
//! | [`bvh_ray`] | A segment of a ray | [Pick a triangle](../tutorial/bvh.md#pick-a-triangle) |
//! | [`bvh_nearest`] | A sphere around a point | [Snap to a mesh](../tutorial/bvh.md#nearest-queries) or [apply a brush](../tutorial/bvh.md#find-every-triangle-within-the-radius) |
//!
//! Each time the matching `next` function returns `true`, use `q.id` to
//! look up the object and test it against your query.
//!
//! - **Skip a candidate** with `continue` if the object fails your test.
//! - **Find any hit** by returning as soon as an object passes.
//! - **Find the closest hit** by calling [`bvh_ray_accept`] or
//!   [`bvh_nearest_accept`] for each hit. A closer hit narrows the search.
//!   Keep going until `next` returns `false`.
//!
//! Ray and nearest queries visit the nearer child first at each branch.
//! The first hit can still be farther away than a later one.
//!
//! ```wesl
//! import nibe_gpu::spatial::bvh::{BvhNode, bvh_view, bvh_overlap, bvh_overlap_next};
//! import nibe_gpu::geom::box::Box_3d_f32;
//!
//! @group(0) @binding(0) var<storage, read> nodes: array<BvhNode>;
//!
//! fn count_overlaps(region: Box_3d_f32, count: u32) -> u32 {
//!     var q = bvh_overlap(bvh_view(0u, count), region);
//!     var total = 0u;
//!     while bvh_overlap_next(&q, &nodes) {
//!         total += 1u;
//!     }
//!     return total;
//! }
//! ```
//!
//! Each invocation holds its own query, with constant space at any tree
//! depth. No barriers or workgroup storage are needed.
//!
//! ### Loading nodes yourself
//!
//! Use a step loop if you store nodes in a custom layout or your compiler
//! lacks [`unrestricted_pointer_parameters`](../workgroup.md#compiler-support),
//! which the `next` functions require.
//!
//! 1. While `!q.cursor.done`, load the node at `q.cursor.index`. This
//!    index already includes the tree's offset.
//! 2. Pass the node to [`bvh_overlap_step`], [`bvh_ray_step`] or [`bvh_nearest_step`].
//! 3. On `true`, process `q.id`. On `false`, check `q.cursor.done` again.
//!    A single step can visit a node without finding a candidate.
//!
//! For custom child tests, use [`bvh_cursor`] and [`bvh_step`].
//!
//! ### Storage
//!
//! Bind a read-only storage array of [`BvhNode`] and keep it unchanged
//! during traversal. Use [`bvh_node_count`] to size the tree.
//!
//! | Objects (`n`) | Nodes | Layout |
//! | --- | --- | --- |
//! | 0 | 0 | Traversal reads nothing. A bound runtime array still needs room for one element. |
//! | 1 | 1 | Put the object in the left leaf, set `flags = 1u` and zero the unused right fields. |
//! | 2 or more | `n - 1` | Each node has two children. |
//!
//! ### Node indices
//!
//! The view's offset locates the root in the array. Child and parent
//! node indices count from that root. Leaf IDs are independent of the offset.
//!
//! For example, `bvh_view(8u, 3u)` uses two nodes for three objects.
//!
//! - The root is at `nodes[8]`. It stores `1u` to refer to its child node.
//! - The child is at `nodes[9]`. Its `parent` is `0u`, the root's index.
//!
//! ### Checking an imported tree
//!
//! Validate the tree before use. A cycle or an incorrect parent link
//! can cause traversal to loop forever.
//!
//! - **Structure** — Check that the child links form a finite binary tree
//!   with no cycles. Every node except the root must have exactly one parent.
//! - **Parent links** — Check that each child node points back to its
//!   parent. Set the root's `parent` to `0u`.
//! - **Bounds** — Each child box must be nonempty and enclose its entire
//!   subtree. Allow for rounding in your object tests when sizing the box.
//!
//! A full walk of a valid tree takes at most three steps per node.
//! Each child takes one step to descend or yield an ID, and returning
//! to the parent takes one more.

import nibe_gpu::bits::float::classify::is_finite_bits_f32;
import nibe_gpu::geom::box::{
    Box_3d_f32,
    box_distance_squared_3d,
    box_overlaps_3d_f32,
    box_ray_interval_conservative_3d
};

/// Two child boxes and their references, aligned to 16 bytes with a
/// 64-byte stride. Each vector and its following word occupy 16 bytes
/// under the [WGSL layout rules](https://www.w3.org/TR/WGSL/#memory-layouts).
public struct BvhNode {
    /// Left lower corner.
    left_low: vec3f,
    /// Left object ID or node index.
    left: u32,
    /// Left upper corner.
    left_high: vec3f,
    /// Right object ID or node index.
    right: u32,
    /// Right lower corner.
    right_low: vec3f,
    /// Parent node index. Use zero at the root.
    parent: u32,
    /// Right upper corner.
    right_high: vec3f,
    /// Set bit 0 for a left leaf and bit 1 for a right leaf. Clear other bits.
    flags: u32,
}

/// A tree in an array of [`BvhNode`].
public struct Bvh {
    /// First node, in array elements.
    offset: u32,
    /// Number of objects.
    count: u32,
}

/// Returns a view starting at `offset` nodes, with `count` objects.
/// The node range must fit the buffer and all indices must fit `u32`.
@must_use public fn bvh_view(offset: u32, count: u32) -> Bvh {
    return Bvh(offset, count);
}

/// Returns the number of [`BvhNode`] elements needed for `count` objects.
@must_use public fn bvh_node_count(count: u32) -> u32 {
    return count - select(0u, 1u, count >= 2u);
}

/// State of a [`bvh_overlap`] query. Read its fields only.
public struct BvhOverlapQuery {
    /// Traversal state for callers that load their own nodes.
    cursor: BvhCursor,
    /// Current candidate, valid after a successful next step.
    id: u32,

    /// Query box.
    region: Box_3d_f32,
}

/// Starts a search for boxes overlapping `region`, including touching
/// faces, edges and corners. An empty region gives no candidates.
@must_use public fn bvh_overlap(tree: Bvh, region: Box_3d_f32) -> BvhOverlapQuery {
    return BvhOverlapQuery(bvh_cursor(tree), 0u, region);
}

/// Advances [`bvh_overlap`] to the next candidate in `nodes`. Returns
/// `true` with its object ID in `q.id`, or `false` when exhausted.
@must_use
public fn bvh_overlap_next(
    q: ptr<function, BvhOverlapQuery>,
    nodes: ptr<storage, array<BvhNode>, read>,
) -> bool {
    while !(*q).cursor.done {
        if bvh_overlap_step(q, (*nodes)[(*q).cursor.index]) {
            return true;
        }
    }
    return false;
}

/// State of a [`bvh_ray`] query. Read its fields only.
public struct BvhRayQuery {
    /// Traversal state for callers that load their own nodes.
    cursor: BvhCursor,
    /// Current candidate, valid after a successful next step.
    id: u32,

    /// Whether any candidate has been accepted.
    found: bool,
    /// Winning object ID when `found` is true.
    best_id: u32,

    /// Ray origin.
    origin: vec3f,
    /// Ray direction.
    direction: vec3f,
    /// Lower inclusive ray parameter.
    t_min: f32,
    /// Upper inclusive ray parameter, tightened on each accepted hit.
    t_max: f32,
    // Original upper ray parameter for stable ordering.
    end: f32,
}

/// Starts a ray search over the inclusive interval `t_min` to `t_max`.
/// For a segment from `a` to `b`, use origin `a`, direction `b - a` and
/// the interval `[0, 1]`. For a ray with no fixed endpoint, choose a finite
/// `t_max` that reaches beyond the scene. Only a unit direction makes
/// `t` a distance.
///
/// A zero direction tests which boxes contain the origin. A reversed
/// interval gives no candidates. The box test can include near misses,
/// as described by
/// [`nibe_gpu::geom::box::box_ray_interval_conservative_3d`].
///
/// Known issue: Metal fast math can miss grazing hits. See
/// [known issues](../known_issues.md#fast-math-on-metal). On an Apple
/// M1 Max, a loop accepting a constant hit at the upper endpoint also
/// gave incorrect IDs. See [Metal endpoint hits](../known_issues.md#metal-bvh-endpoint-hits).
@must_use
public fn bvh_ray(
    tree: Bvh,
    origin: vec3f,
    direction: vec3f,
    t_min: f32,
    t_max: f32,
) -> BvhRayQuery {
    return BvhRayQuery(bvh_cursor(tree), 0u, false, 0u, origin, direction, t_min, t_max, t_max);
}

/// Advances [`bvh_ray`] to the next candidate in `nodes`. Returns
/// `true` with its object ID in `q.id`, or `false` when exhausted.
@must_use
public fn bvh_ray_next(
    q: ptr<function, BvhRayQuery>,
    nodes: ptr<storage, array<BvhNode>, read>,
) -> bool {
    while !(*q).cursor.done {
        if bvh_ray_step(q, (*nodes)[(*q).cursor.index]) {
            return true;
        }
    }
    return false;
}

/// Returns `true` if the current candidate wins and updates `found`,
/// `best_id` and `t_max`. Call after a successful next step with
/// the primitive's ray parameter. Hits outside the current interval lose.
/// Equal values favour the smaller ID. Account for any error in the
/// accepted value when padding the boxes used for pruning.
/// Supply finite values. The function rejects nonfinite bit patterns
/// that reach it, but WGSL can change them before the call.
@must_use public fn bvh_ray_accept(q: ptr<function, BvhRayQuery>, value: f32) -> bool {
    if !is_finite_bits_f32(value) {
        return false;
    }
    if value < (*q).t_min || value > (*q).t_max {
        return false;
    }
    if (*q).found && value == (*q).t_max && (*q).id >= (*q).best_id {
        return false;
    }
    (*q).found = true;
    (*q).best_id = (*q).id;
    (*q).t_max = value;
    return true;
}

/// State of a [`bvh_nearest`] query. Read its fields only.
public struct BvhNearestQuery {
    /// Traversal state for callers that load their own nodes.
    cursor: BvhCursor,
    /// Current candidate, valid after a successful next step.
    id: u32,

    /// Whether any candidate has been accepted.
    found: bool,
    /// Winning object ID when `found` is true.
    best_id: u32,

    /// Search point.
    point: vec3f,
    /// Current inclusive upper bound in squared distance units.
    distance_squared: f32,
}

/// Starts a search around `point` within `max_distance_squared`.
/// Pass `radius * radius` for a nonnegative radius. To find the nearest
/// object anywhere in the scene, use a finite squared radius that covers
/// the scene from `point`. For example, if every object is within 100
/// units of `point`, pass `10000.0`.
///
/// Leave the limit unchanged to enumerate candidates in a sphere, or
/// use [`bvh_nearest_accept`] to narrow it.
///
/// The test scales the computed squared box distance down by a factor of
/// `1 - 2^-20` to allow for rounding. Check candidates against your own
/// radius. This allowance does not cover errors in the supplied boxes
/// or distances returned by your own primitive tests.
///
/// Known issue: on an Apple M1 Max, accepting a constant squared
/// distance equal to the initial limit in a loop produced an incorrect
/// ID. See [Metal endpoint hits](../known_issues.md#metal-bvh-endpoint-hits).
@must_use
public fn bvh_nearest(tree: Bvh, point: vec3f, max_distance_squared: f32) -> BvhNearestQuery {
    return BvhNearestQuery(bvh_cursor(tree), 0u, false, 0u, point, max_distance_squared);
}

/// Advances [`bvh_nearest`] to the next candidate in `nodes`. Returns
/// `true` with its object ID in `q.id`, or `false` when exhausted.
@must_use
public fn bvh_nearest_next(
    q: ptr<function, BvhNearestQuery>,
    nodes: ptr<storage, array<BvhNode>, read>,
) -> bool {
    while !(*q).cursor.done {
        if bvh_nearest_step(q, (*nodes)[(*q).cursor.index]) {
            return true;
        }
    }
    return false;
}

/// Returns `true` if the current candidate wins and updates `found`,
/// `best_id` and `distance_squared`. Call after a successful next step with
/// the primitive's squared distance. Negative or out-of-range values lose.
/// Equal values favour the smaller ID. Account for any error in the
/// accepted value when padding the boxes used for pruning.
/// Supply finite values. The function rejects nonfinite bit patterns
/// that reach it, but WGSL can change them before the call.
@must_use public fn bvh_nearest_accept(q: ptr<function, BvhNearestQuery>, value: f32) -> bool {
    if !is_finite_bits_f32(value) {
        return false;
    }
    if value < 0.0 || value > (*q).distance_squared {
        return false;
    }
    if (*q).found && value == (*q).distance_squared && (*q).id >= (*q).best_id {
        return false;
    }
    (*q).found = true;
    (*q).best_id = (*q).id;
    (*q).distance_squared = value;
    return true;
}

// Parent-link traversal inspired by Hapala et al., Efficient Stack-less
// BVH Traversal for Ray Tracing (2011). Both child bounds live in the
// parent, so a leaf needs no node of its own.
const enter = 0u;
const after_left = 1u;
const after_right = 2u;
const ascending = 3u;

/// A stackless walk. Read only `index`, `done` and `id`.
public struct BvhCursor {
    /// Absolute index to load when `done` is false.
    index: u32,
    /// Whether the search is exhausted.
    done: bool,
    /// Object ID after a step yields a leaf.
    id: u32,
    base: u32,
    single: bool,
    phase: u32,
    previous: u32,
}

/// Starts at the root of `tree`, or finishes immediately on an empty view.
@must_use public fn bvh_cursor(tree: Bvh) -> BvhCursor {
    return BvhCursor(tree.offset, tree.count == 0u, 0u, tree.offset, tree.count == 1u, enter, 0u);
}

/// Advances a live cursor by one node visit. Supply the node at `c.index`,
/// which children still qualify and whether to prefer the right child.
/// Keep the preference fixed for this node throughout the search.
/// A qualifying child can become ineligible as you narrow the search.
///
/// Returns `true` when a leaf is ready in `c.id`. On `false` keep
/// stepping until `c.done`. A node can be requested again after a child.
@must_use
public fn bvh_step(
    c: ptr<function, BvhCursor>,
    node: BvhNode,
    left: bool,
    right: bool,
    right_first: bool,
) -> bool {
    var phase = (*c).phase;
    if phase == ascending {
        // IDs can equal internal indices. Only a branch can be the node
        // we just climbed out of.
        let from_left = (node.flags & 1u) == 0u && node.left == (*c).previous;
        phase = select(after_right, after_left, from_left);
    }

    let take_left = left && (phase == enter || (phase == after_right && right_first));
    let take_right = !(*c).single && right
        && (phase == enter || (phase == after_left && !right_first));
    if !take_left && !take_right {
        (*c).done = (*c).index == (*c).base;
        (*c).previous = (*c).index - (*c).base;
        (*c).index = (*c).base + node.parent;
        (*c).phase = ascending;
        return false;
    }

    let go_right = take_right && (right_first || !take_left);
    let child = select(node.left, node.right, go_right);
    let flag = select(1u, 2u, go_right);
    if (node.flags & flag) != 0u {
        (*c).phase = select(after_left, after_right, go_right);
        (*c).id = child;
        return true;
    }
    (*c).index = (*c).base + child;
    (*c).phase = enter;
    return false;
}

/// Advances a live [`bvh_overlap`] query
/// using the node at `q.cursor.index`. Returns `true` for a candidate
/// in `q.id`. Continue until `q.cursor.done`.
@must_use public fn bvh_overlap_step(q: ptr<function, BvhOverlapQuery>, node: BvhNode) -> bool {
    var cursor = (*q).cursor;
    let left = Box_3d_f32(node.left_low, node.left_high);
    let right = Box_3d_f32(node.right_low, node.right_high);

    let a = box_overlaps_3d_f32(left, (*q).region);
    let b = box_overlaps_3d_f32(right, (*q).region);
    let ready = bvh_step(&cursor, node, a, b, false);

    (*q).cursor = cursor;
    (*q).id = cursor.id;
    return ready;
}

/// Advances a live [`bvh_ray`] query
/// using the node at `q.cursor.index`. Returns `true` for a candidate
/// in `q.id`. Continue until `q.cursor.done`.
@must_use public fn bvh_ray_step(q: ptr<function, BvhRayQuery>, node: BvhNode) -> bool {
    var cursor = (*q).cursor;
    let left = Box_3d_f32(node.left_low, node.left_high);
    let right = Box_3d_f32(node.right_low, node.right_high);

    // Order by the original interval even when the accepted hit changes.
    let a = box_ray_interval_conservative_3d(
            left,
            (*q).origin,
            (*q).direction,
            (*q).t_min,
            (*q).end,
        );
    let b = box_ray_interval_conservative_3d(
            right,
            (*q).origin,
            (*q).direction,
            (*q).t_min,
            (*q).end,
        );
    let visit_a = a.x <= a.y && a.x <= (*q).t_max;
    let visit_b = b.x <= b.y && b.x <= (*q).t_max;
    let ready = bvh_step(&cursor, node, visit_a, visit_b, b.x < a.x);

    (*q).cursor = cursor;
    (*q).id = cursor.id;
    return ready;
}

/// Advances a live [`bvh_nearest`] query
/// using the node at `q.cursor.index`. Returns `true` for a candidate
/// in `q.id`. Continue until `q.cursor.done`.
@must_use public fn bvh_nearest_step(q: ptr<function, BvhNearestQuery>, node: BvhNode) -> bool {
    var cursor = (*q).cursor;
    let left = Box_3d_f32(node.left_low, node.left_high);
    let right = Box_3d_f32(node.right_low, node.right_high);

    let a = box_distance_squared_3d(left, (*q).point);
    let b = box_distance_squared_3d(right, (*q).point);
    // Allow for rounding in subtraction, squaring and summation. Scale
    // the lower bound down so a large search radius cannot overflow.
    let widen = 0.99999904632568359375;
    let visit_a = a * widen <= (*q).distance_squared;
    let visit_b = b * widen <= (*q).distance_squared;
    let ready = bvh_step(&cursor, node, visit_a, visit_b, b < a);

    (*q).cursor = cursor;
    (*q).id = cursor.id;
    return ready;
}
