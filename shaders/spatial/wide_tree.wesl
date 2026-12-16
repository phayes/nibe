// Generated from src/shaders/spatial/wide_tree.wesl.j2. Do not edit.
//! Plan an eight-way reduction tree over items in their existing order.
//! No sort or keys are needed. The item count alone determines the plan,
//! so the same tree works for boxes, spheres or other caller-defined values.
//!
//! Keep the items in one array and allocate `node_count` values in a
//! separate array for all internal nodes. Start with the items. While
//! more than one value remains, dispatch one invocation per group of
//! eight consecutive values, including a final short group. Use the
//! resulting number of groups as the next value count. Give each dispatch
//! its own zero-based level number and finish its writes before reading
//! them in the next dispatch. No other temporary storage is needed.
//!
//! For example, to sum `u32` values modulo 2^32, bind `items` for reading
//! and `nodes` for reading and writing. Call this helper with the global
//! invocation index `i` in a one-dimensional dispatch.
//!
//! ```wesl
//! import nibe_gpu::spatial::wide_tree::{wide_tree_level, wide_tree_children};
//!
//! @group(0) @binding(0) var<storage, read> items: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> nodes: array<u32>;
//!
//! fn sum_node(count: u32, level: u32, i: u32) {
//!     let row = wide_tree_level(count, level);
//!     let children = wide_tree_children(row, i);
//!     if children.count == 0u { return; }
//!     var sum = 0u;
//!     for (var j = 0u; j < children.count; j++) {
//!         let k = children.first + j;
//!         if level == 0u { sum += items[k]; }
//!         else { sum += nodes[k]; }
//!     }
//!     nodes[row.first + i] = sum;
//! }
//! ```
//!
//! Surplus invocations get an empty child range and must skip the write.
//! For two or more items, read the root at node index `node_count - 1`
//! in a later dispatch. Skip all passes for zero
//! items (no root) or one item (the item itself is the root).
//! All plan indices and counts are exact for every `u32` item count.
//! The caller must ensure the arrays fit the device and any added base
//! offsets fit `u32`.

import nibe_gpu::math::integer::division::div_ceil_u32;

/// Storage and dispatch counts for a wide tree.
public struct WideTreePlan {
    /// Number of internal nodes across all levels, at most 613566757.
    node_count: u32,
    /// Number of reduction dispatches, at most 11.
    level_count: u32,
}

/// A contiguous range of items or internal nodes.
public struct WideTreeRange {
    /// Index of the first element in its array.
    first: u32,
    /// Number of elements.
    count: u32,
}

/// One reduction pass in a wide tree.
public struct WideTreeLevel {
    /// Index of the first output in the node array.
    first: u32,
    /// Number of output nodes.
    count: u32,
    /// Input items at level zero or the preceding level's nodes otherwise.
    inputs: WideTreeRange,
}

/// Returns the storage and dispatch counts for `item_count` ordered items.
/// Both counts are zero for fewer than two items.
@must_use public fn wide_tree_plan(item_count: u32) -> WideTreePlan {
    var plan = WideTreePlan();
    var count = item_count;
    while count > 1u {
        count = div_ceil_u32(count, 8u);
        plan.node_count += count;
        plan.level_count++;
    }
    return plan;
}

/// Returns the input and output ranges for zero-based reduction `level`
/// over `item_count` items. Outputs are packed from index zero in ascending
/// level order. Returns all zeros for any absent level.
///
/// Known issue: [Metal wide tree indexing](../known_issues.md#metal-wide-tree-indexing).
/// On Apple M1 Max with Metal, carrying the input start through the loop
/// gave the wrong root children for 83 items. Subtracting the input count
/// from the output start above level zero avoids that extra loop variable.
@must_use public fn wide_tree_level(item_count: u32, level: u32) -> WideTreeLevel {
    var input_count = item_count;
    var first = 0u;
    for(var i = 0u; input_count > 1u; i++) {
        let count = div_ceil_u32(input_count, 8u);
        if i == level {
            // The preceding level ends at first. Carrying its start through
            // the loop led to incorrect storage reads on Metal.
            var input_first = 0u;
            if level > 0u {
                input_first = first - input_count;
            }
            return WideTreeLevel(first, count, WideTreeRange(input_first, input_count));
        }
        input_count = count;
        first += count;
    }
    return WideTreeLevel();
}

/// Returns the ordered children of local node `i` in a level returned by
/// [`wide_tree_level`]. Node `i` consumes inputs starting at position
/// `8 * i` within the level's input range. Each node has eight children
/// except the last, which has one to eight. Returns an empty range at
/// zero for `i >= level.count`.
@must_use public fn wide_tree_children(level: WideTreeLevel, i: u32) -> WideTreeRange {
    if i >= level.count {
        return WideTreeRange();
    }
    let offset = i * 8u;
    return WideTreeRange(level.inputs.first + offset, min(8u, level.inputs.count - offset));
}
