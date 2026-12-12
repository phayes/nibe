// Generated from src/shaders/spatial/bvh_build.wesl.j2. Do not edit.
//! Build and refit a linear bounding volume hierarchy (LBVH) for
//! `nibe_gpu::spatial::bvh`. Put an object's box and ID in each [`BvhItem`].
//! Use [`bvh_item`] with the same scene box for all objects, then sort
//! the records by increasing unsigned `key` on the host or GPU. Equal
//! keys are fine. For objects already in a useful spatial order you can
//! also set every key to zero and keep that order.
//!
//! ### Dispatches
//!
//! For `count` objects (at most 2^31) let `n` be
//! [`nibe_gpu::spatial::bvh::bvh_node_count`]. Skip empty trees. Dispatch
//! one invocation per node, in any workgroup size, for each step below.
//! Extra invocations with indices at or above `n` do nothing.
//!
//! 1. Call [`bvh_build_plan`] once per node to record the topology.
//! 2. Call [`bvh_refit`] once per node in each of 64 ordered dispatches,
//!    with `level` increasing from 0 through 63. Each node writes its
//!    bounds in just one pass. Children finish before their parents.
//! 3. Query the nodes in a later dispatch. To move objects, update their
//!    boxes in place, preserving the order, then repeat step 2. Large
//!    changes can make the boxes overlap more. Rebuild to improve pruning.
//!
//! Each key has 32 bits followed by the 32 bits of its array position.
//! Each node splits on a different bit from its ancestors. Counting from
//! the low end lets us process that bit in its own dispatch, without
//! cross-workgroup barriers. You can omit passes known to have no nodes.
//! A singleton needs pass 0 only. For two or more items, the keys at
//! plan creation determine the schedule even when refitting. Distinct
//! keys need only passes 32 through 63. With all keys equal use just the
//! low `ceil(log2(count))` passes.
//!
//! ### Memory
//!
//! Use non-overlapping storage arrays following the
//! [WGSL layout rules](https://www.w3.org/TR/WGSL/#memory-layouts).
//! All offsets are element counts.
//!
//! - `items` holds `count` records starting at `first`. Each is 32 bytes,
//!   aligned to 16. The byte offsets of `low`, `id`, `high` and `key` are
//!   0, 12, 16 and 28. Keep it read-only during the build or refit.
//! - `plan` holds `n` [`BvhBranch`] records starting at `tree.offset`,
//!   16 bytes each, aligned to 4. Bind it read-write for step 1 and
//!   read-only for step 2. Keep it only if you want to refit.
//! - `nodes` holds `n` [`nibe_gpu::spatial::bvh::BvhNode`] records at
//!   `tree.offset`, 64 bytes each, aligned to 16. Bind it read-write for
//!   step 2 and read-only for queries. No initialization is needed.
//!
//! All indices must fit `u32` and their buffers. No workgroup memory is
//! needed. Both dispatch functions require `unrestricted_pointer_parameters`.
//! To use your own loads and stores, find the range with
//! [`nibe_gpu::spatial::lbvh::lbvh_search_begin`], make a [`bvh_branch`],
//! and fit each [`bvh_node`] from two items. Use [`bvh_subtree`] for any
//! child that is itself a node.

import nibe_gpu::geom::box::{Box_3d_f32, box_centre_3d};
import nibe_gpu::spatial::morton::morton_code_3d;
import nibe_gpu::spatial::lbvh::{
    LbvhNodeRange,
    lbvh_common_prefix,
    lbvh_search_begin,
    lbvh_search_done,
    lbvh_search_probe,
    lbvh_search_result,
    lbvh_search_step
};
import nibe_gpu::spatial::bvh::{Bvh, BvhNode, bvh_node_count};

/// A nonempty object box with a user-defined ID and sort key.
public struct BvhItem {
    /// Lower corner.
    low: vec3f,
    /// Any object ID, including zero and `0xffffffffu`.
    id: u32,
    /// Upper corner.
    high: vec3f,
    /// Sort key, consulted only when building the plan.
    key: u32,
}

/// Returns an item keyed by the Morton code of the centre of `bounds`
/// in `scene`. Both boxes must be nonempty. Rounding can change the sort
/// order without affecting query correctness. See
/// [`nibe_gpu::spatial::morton::morton_code_3d`] for clamping and rounding.
@must_use public fn bvh_item(bounds: Box_3d_f32, id: u32, scene: Box_3d_f32) -> BvhItem {
    let key = morton_code_3d(box_centre_3d(bounds), scene.low, scene.high);
    return BvhItem(bounds.low, id, bounds.high, key);
}

/// One node's topology and refit schedule.
public struct BvhBranch {
    /// Last position on the left. The right child starts one position later.
    split: u32,
    /// Refit pass, from 0 through 63.
    level: u32,
    /// Leaf bits as in [`nibe_gpu::spatial::bvh::BvhNode`].
    flags: u32,
    /// Parent node relative to the root. Zero at the root.
    parent: u32,
}

/// Returns a branch from an LBVH search result and the common prefix
/// length of the first and last keys, including the index tie-breaker
/// (0 through 63). Fill in `parent` for non-root nodes. The left and
/// right children are at `split` and `split + 1` in the item array for
/// leaves or the node array for branches, relative to their own bases.
@must_use public fn bvh_branch(range: LbvhNodeRange, prefix: u32) -> BvhBranch {
    let left = select(0u, 1u, range.first == range.split);
    let right = select(0u, 2u, range.last == range.split + 1u);
    return BvhBranch(range.split, 63u - prefix, left | right, 0u);
}

/// Returns the bounding item of an internal node for use by its parent.
/// Supply the node's relative index as `node_index`. The key is unused.
@must_use public fn bvh_subtree(node_index: u32, node: BvhNode) -> BvhItem {
    return BvhItem(
            min(node.left_low, node.right_low),
            node_index,
            max(node.left_high, node.right_high),
            0u,
        );
}

/// Returns a node with the supplied child boxes and references. For
/// branches use [`bvh_subtree`] to supply the relative node index.
/// For a singleton pass `BvhBranch(0u, 0u, 1u, 0u)` and a zero right item.
@must_use public fn bvh_node(branch: BvhBranch, left: BvhItem, right: BvhItem) -> BvhNode {
    return BvhNode(
            left.low,
            left.id,
            left.high,
            right.id,
            right.low,
            branch.parent,
            right.high,
            branch.flags,
        );
}

/// Writes the topology for relative node `node_index` of `tree`. Supply sorted
/// `items` starting at `first`. Follow the module's dispatch and storage
/// requirements. Each invocation writes its own split, pass and flags,
/// and the parent word of each internal child.
public fn bvh_build_plan(
    tree: Bvh,
    node_index: u32,
    first: u32,
    items: ptr<storage, array<BvhItem>, read>,
    plan: ptr<storage, array<BvhBranch>, read_write>,
) {
    if node_index >= bvh_node_count(tree.count) {
        return;
    }
    let at = tree.offset + node_index;
    if tree.count == 1u {
        (*plan)[at] = BvhBranch(0u, 0u, 1u, 0u);
        return;
    }
    let code = (*items)[first + node_index].key;
    var search = lbvh_search_begin(node_index, tree.count);
    while !lbvh_search_done(search) {
        let j = lbvh_search_probe(search);
        search = lbvh_search_step(
                search,
                lbvh_common_prefix(code, node_index, (*items)[first + j].key, j),
            );
    }
    let range = lbvh_search_result(search);
    let low = (*items)[first + range.first].key;
    let high = (*items)[first + range.last].key;
    let branch = bvh_branch(range, lbvh_common_prefix(low, range.first, high, range.last));

    // Never write a whole record here. The parent can be running in
    // another workgroup and owns the last word.
    (*plan)[at].split = branch.split;
    (*plan)[at].level = branch.level;
    (*plan)[at].flags = branch.flags;
    if node_index == 0u {
        (*plan)[at].parent = 0u;
    }
    if (branch.flags & 1u) == 0u {
        (*plan)[tree.offset + branch.split].parent = node_index;
    }
    if (branch.flags & 2u) == 0u {
        (*plan)[tree.offset + branch.split + 1u].parent = node_index;
    }
}

/// Fits relative node `node_index` of `tree` if it belongs to this `level`.
/// Use the same `tree` and item order as [`bvh_build_plan`] and the
/// module's dispatch and storage requirements. The first item is at
/// `first`. Run the passes in ascending order in separate dispatches.
public fn bvh_refit(
    tree: Bvh,
    node_index: u32,
    level: u32,
    first: u32,
    items: ptr<storage, array<BvhItem>, read>,
    plan: ptr<storage, array<BvhBranch>, read>,
    nodes: ptr<storage, array<BvhNode>, read_write>,
) {
    if node_index >= bvh_node_count(tree.count) {
        return;
    }
    let at = tree.offset + node_index;
    let branch = (*plan)[at];
    if branch.level != level {
        return;
    }
    var left: BvhItem;
    var right: BvhItem;
    if (branch.flags & 1u) != 0u {
        left = (*items)[first + branch.split];
    } else {
        left = bvh_subtree(branch.split, (*nodes)[tree.offset + branch.split]);
    }
    if tree.count > 1u {
        let j = branch.split + 1u;
        if (branch.flags & 2u) != 0u {
            right = (*items)[first + j];
        } else {
            right = bvh_subtree(j, (*nodes)[tree.offset + j]);
        }
    }
    (*nodes)[at] = bvh_node(branch, left, right);
}
