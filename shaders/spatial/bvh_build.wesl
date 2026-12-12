// Generated from src/shaders/spatial/bvh_build.wesl.j2. Do not edit.
//! Build a linear bounding volume hierarchy (LBVH) on the GPU, then
//! [query it with `spatial::bvh`](spatial.md#module-spatialbvh).
//!
//! - **Build** a new tree when you first load the objects or their count
//!   changes. [`bvh_build_plan`] decides which objects belong together.
//!   [`bvh_refit`] then computes the boxes that enclose them.
//! - **Refit** when objects move. Update their boxes in the same item
//!   order and run just the refit passes. The plan stays valid.
//! - **Rebuild** if movement has scattered objects that used to be close
//!   together. Sorting again and making a new plan can reduce the number
//!   of boxes a query visits.
//!
//! See [Build on the GPU](../tutorial/bvh.md#build-on-the-gpu) for a full example.
//!
//! ### Prepare the items
//!
//! Create one [`BvhItem`] per object. Keep its ID stable so you can look
//! up the object after sorting. Choose one of two ways to order the items.
//!
//! - **Sort by position.** Call [`bvh_item`] with the same scene box for
//!   every object. Sort the records by increasing unsigned `key` on the
//!   host or GPU. Equal keys are fine.
//! - **Keep an existing spatial order.** Use
//!   `BvhItem(bounds.low, id, bounds.high, 0u)` for every object.
//!   The tree groups consecutive items without a sort.
//!
//! ### Dispatches
//!
//! For up to 2^31 objects, let `n` be
//! [`bvh_node_count(count)`](nibe_gpu::spatial::bvh::bvh_node_count).
//! Skip an empty tree. Otherwise dispatch one invocation per node for
//! each pass. Any workgroup size works. Extra invocations with node
//! indices at or above `n` do nothing.
//!
//! This example places all three arrays at offset zero. Bind the same
//! plan buffer for writing in `build` and reading in `fit`.
//!
//! ```wesl
//! import nibe_gpu::spatial::bvh::{BvhNode, bvh_view};
//! import nibe_gpu::spatial::bvh_build::{
//!     BvhBranch, BvhItem, bvh_build_plan, bvh_refit,
//! };
//!
//! @group(0) @binding(0) var<storage, read> params: vec2u;
//! @group(0) @binding(1) var<storage, read> items: array<BvhItem>;
//! @group(0) @binding(2) var<storage, read_write> output_plan: array<BvhBranch>;
//! @group(0) @binding(3) var<storage, read> plan: array<BvhBranch>;
//! @group(0) @binding(4) var<storage, read_write> nodes: array<BvhNode>;
//!
//! @compute @workgroup_size(64)
//! fn build(@builtin(global_invocation_id) i: vec3u) {
//!     bvh_build_plan(bvh_view(0u, params.x), i.x, 0u, &items, &output_plan);
//! }
//!
//! @compute @workgroup_size(64)
//! fn fit(@builtin(global_invocation_id) i: vec3u) {
//!     bvh_refit(bvh_view(0u, params.x), i.x, params.y, 0u, &items, &plan, &nodes);
//! }
//! ```
//!
//! Use `ceil(n / 64)` workgroups per dispatch for these entry points.
//!
//! 1. Dispatch `build` once with `params.x = count`. Skip this step when
//!    reusing a plan.
//! 2. Dispatch `fit` once per level in ascending order. Each parent
//!    reads boxes written by its children, which may run in other
//!    workgroups. Separate dispatches let the children finish first.
//! 3. Query `nodes` in a later dispatch.
//!
//! **Give each refit dispatch its own `(count, level)` pair.** For
//! example, bind a different buffer range for each level. Rewriting
//! one address before submitting the commands can give every dispatch
//! the same `params.y`.
//!
//! ### Refit levels
//!
//! Levels depend on the keys **when you built the plan**. Use the same
//! levels every time you refit. For two or more objects, running all
//! 64 levels is always safe. You can skip levels known to be empty.
//!
//! | Items at plan creation | Levels to dispatch, in order |
//! | --- | --- |
//! | One object | 0 |
//! | Two or more, any mix of keys | 0 through 63 |
//! | Two or more, all keys distinct | 32 through 63 |
//! | Two or more, all keys equal | The first `ceil(log2(count))` levels, starting at 0 |
//!
//! Each node writes its child boxes in just one pass. The level is the bit
//! where its children split, counting from the low end. Bits 0 through
//! 31 distinguish sorted positions when keys tie. Bits 32 through 63
//! distinguish the keys themselves.
//!
//! ### Memory
//!
//! Use non-overlapping storage arrays. Offsets count elements in each
//! array. All indices must fit `u32` and the bound buffers.
//!
//! | Buffer | Elements | Start | Bytes per element | Alignment in bytes | Access |
//! | --- | --- | --- | ---: | ---: | --- |
//! | `items` | `count` [`BvhItem`] | `first` | 32 | 16 | Read during planning and refit |
//! | `plan` | `n` [`BvhBranch`] | `tree.offset` | 16 | 4 | Read-write during planning, read during refit |
//! | `nodes` | `n` [`BvhNode`](nibe_gpu::spatial::bvh::BvhNode) | `tree.offset` | 64 | 16 | Read-write during refit, read during queries |
//!
//! Keep `items` and `plan` through the last refit. Queries need only
//! `nodes` and your object data. The node buffer needs no initialization.
//! Planning and refitting use no workgroup memory.
//!
//! Under the [WGSL layout rules](https://www.w3.org/TR/WGSL/#memory-layouts),
//! the byte offsets of `low`, `id`, `high` and `key` in a [`BvhItem`] are
//! 0, 12, 16 and 28.
//!
//! ### Custom storage
//!
//! Both dispatch functions require [`unrestricted_pointer_parameters`](../workgroup.md#compiler-support).
//! To handle loads and stores yourself with 32-bit keys, use the
//! [node search in `spatial::lbvh`](spatial.md#module-spatiallbvh).
//!
//! 1. Use the range and common prefix to make a [`bvh_branch`].
//!    Set the parent index for each non-root branch.
//! 2. Fit each [`bvh_node`] from two child items. For a leaf, use its
//!    original item. For an internal child, use [`bvh_subtree`].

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
