// Generated from src/shaders/device/compact.wesl.j2. Do not edit.
//! Keep matching items in input order. For flags `[0, 7, 0, 1, 1]`
//! selection writes indices `[1, 3, 4]`. Partition also appends the
//! rejected indices `[0, 2]`. Both report three matches.
//!
//! Use `CompactPlan` in Rust or TypeScript. Bind the 48-byte uniform
//! at each step's dynamic offset and run this same entry point.
//! See the [compaction tutorial](../tutorial/compact.md) for indirect
//! dispatch, custom predicates and writing records directly.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::device::compact::{CompactStep, compact_indices};
//!
//! @group(0) @binding(0) var<uniform> step: CompactStep;
//! @group(0) @binding(1) var<storage, read> flags: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> indices: array<u32>;
//! @group(0) @binding(3) var<storage, read_write> workspace: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn compact(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
//!            @builtin(num_workgroups) grid: vec3u) {
//!     compact_indices(step, &flags, &indices, &workspace, id, grid, ctx);
//! }
//! ```
//!
//! ### Schedule and storage
//!
//! Use `B = max(1, ceil(count / WORKGROUP_SIZE))` blocks. Each handles
//! consecutive inputs in local index order. Launch blocks in a grid
//! with x varying fastest. Use the same lane count throughout.
//!
//! 1. When `B > 1`, count matches (phase 1) in `B` groups. Store the
//!    block counts starting four words into the workspace.
//! 2. With `B > 1`, run a [raw exclusive scan](device.md#module-devicerawscan)
//!    of those `B` counts with scan workspace immediately following.
//!    Use one phase 0 record per scan dispatch. Set all fields after
//!    `scan` to zero. The scan writes the total after the block offsets.
//! 3. Select (phase 2) or partition (phase 3) over `B` groups. A single
//!    block computes its total locally, including for zero inputs.
//!
//! Reserve four words for the result header, plus the block counts and
//! scan workspace for multiple blocks. After the final dispatch, word 0
//! holds the selected count. Words 1 through 3 hold x, y and z workgroup
//! counts for processing that prefix, all zero for no matches. No
//! initialization is required. Offsets count four-byte words.
//!
//! For a computed predicate, call [`compact_position`] and write the
//! payload of your choice. For a single array see
//! [arena compaction](device.md#module-devicerawcompact).

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::scratch_max_missing;
import nibe_gpu::dispatch::{dispatch_size_1d, linear_invocation_index};
import nibe_gpu::device::raw::scan::{RawScanStep, exclusive_scan_sum_u32};
import nibe_gpu::collectives::scan::inclusive_scan_sum_total;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

/// A 48-byte `CompactPlan` uniform. Offsets are absolute word indices
/// in their respective bindings.
public struct CompactStep {
    /// First 16 bytes. Only phase 0 reads this record.
    scan: RawScanStep,
    /// Input length. Zero during scan steps.
    count: u32,
    /// First input flag.
    flags: u32,
    /// First output index.
    indices: u32,
    /// Start of the result header.
    workspace: u32,
    /// Number of blocks covering the input, at least one outside phase 0.
    blocks: u32,
    /// Scan (0), count (1), select (2) or partition (3).
    phase: u32,
    /// Positive device limit on workgroups along each axis.
    max_groups: u32,
    /// Positive workgroup size for the indirect consumer of the selected prefix.
    consumer_lanes: u32,
}

/// One lane's output decision. Only use the indices when `write_item` is true.
public struct CompactPosition {
    /// Input index relative to the first item.
    index: u32,
    /// Output index relative to the first slot.
    destination: u32,
    /// True for this lane's unique output slot in the final dispatch.
    write_item: bool,
}

/// Returns where to write this lane's input and updates the workspace.
/// Selected items keep their input order. Partition also puts rejected
/// items in input order after them. Only the final dispatch emits items.
///
/// Compute only. Every lane calls in uniform control flow for every step
/// with the same uniform `step` and the entry point's unchanged builtins
/// and context. Use the module schedule and a disjoint read-write `u32`
/// workspace sized by `CompactPlan`. All exclusive ends must fit `u32`.
/// Choose consumer lanes and a grid limit that can cover `count` items.
///
/// For [`linear_invocation_index`](nibe_gpu::dispatch::linear_invocation_index)
/// below `step.count`, pass the same `keep` decision for the same input
/// in both count and scatter. Other lanes pass false. Keep inputs immutable
/// and write into a disjoint output with room for `count` elements.
///
/// Requires `WORKGROUP_SIZE` free ordinary scratch words. Subgroup scans
/// and reductions also use 48 bytes of workgroup storage. On exhaustion
/// the arena records the shortfall. Discard all results if any workgroup
/// reports nonzero `scratch_max_missing(ctx)`. A shortfall in the first
/// group of the final dispatch clears the header. This is a local check
/// and cannot detect a failure in another group or a previous dispatch.
@must_use
public fn compact_position(
    step: CompactStep,
    keep: bool,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) -> CompactPosition {
    if step.phase == 0u {
        exclusive_scan_sum_u32(step.scan, workspace, group, groups, ctx);
        return CompactPosition();
    }
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    let match_bit = u32(keep && i < step.count);
    let base = step.workspace;
    if step.phase == 1u {
        let matches = reduce_sum_u32(match_bit, ctx);
        if ctx.index == 0u && block < step.blocks {
            (*workspace)[base + 4u + block] = matches;
        }
        return CompactPosition();
    }
    let local = inclusive_scan_sum_total(match_bit, ctx);
    var total = min(step.count, local.total);
    var before = local.through - match_bit;
    if step.blocks > 1u {
        total = min(step.count, (*workspace)[base + 4u + step.blocks]);
        if block < step.blocks {
            before += (*workspace)[base + 4u + block];
        }
    }
    // Only this workgroup can report its own shortfall. The caller must
    // reserve enough scratch in every group and every dispatch.
    let failed = scratch_max_missing(ctx) != 0u;
    if failed {
        total = 0u;
    }
    if i == 0u {
        let grid = dispatch_size_1d(total, step.consumer_lanes, step.max_groups);
        (*workspace)[base] = total;
        (*workspace)[base + 1u] = grid.x;
        (*workspace)[base + 2u] = grid.y;
        (*workspace)[base + 3u] = grid.z;
    }
    if failed || i >= step.count || (!keep && step.phase == 2u) {
        return CompactPosition();
    }
    // Of the i preceding inputs, exactly i - before were rejected.
    let dst = select(total + (i - before), before, keep);
    return CompactPosition(i, dst, dst < step.count);
}

/// Writes the input indices with nonzero flags, in order. In selection
/// mode the unused output tail stays untouched. In partition mode all
/// remaining indices follow, in order. The workspace header reports the
/// selected count and indirect grid even for an empty input.
///
/// Compute only. Follow the module schedule. All lanes call in uniform
/// control flow with the same uniform `step` and unchanged entry-point
/// builtins and context. Reserve `count` words each for immutable flags
/// and output indices and the `CompactPlan` workspace. Keep the regions
/// disjoint and their exclusive ends within the bindings and `u32`.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words and 48 additional
/// workgroup bytes with subgroups. Exhaustion records the shortfall.
/// Discard the result if any group reports nonzero `scratch_max_missing(ctx)`.
public fn compact_indices(
    step: CompactStep,
    flags: ptr<storage, array<u32>, read>,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    let keep = i < step.count && (*flags)[step.flags + i] != 0u;
    let pos = compact_position(step, keep, workspace, group, groups, ctx);
    if pos.write_item {
        (*indices)[step.indices + pos.destination] = pos.index;
    }
}
