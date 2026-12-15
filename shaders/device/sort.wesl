// Generated from src/shaders/device/sort.wesl.j2. Do not edit.
//! Sort the indices of unsigned keys while leaving the keys in place.
//! For keys `[8, 2, 8, 3]` the result is `[1, 3, 0, 2]`. Equal keys keep
//! their input order, even across workgroups.
//!
//! Use `SortPlan` from Rust or TypeScript. Bind its 48-byte record at
//! each dynamic offset and dispatch the same entry point for every step.
//! See the [sorting tutorial](../tutorial/sort.md) for buffer sizes,
//! multi-word keys and counts produced on the GPU.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::device::sort::{SortStep, radix_sort_indices};
//!
//! @group(0) @binding(0) var<uniform> step: SortStep;
//! @group(0) @binding(1) var<storage, read> keys: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> indices: array<u32>;
//! @group(0) @binding(3) var<storage, read_write> workspace: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn sort_indices(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
//!                 @builtin(num_workgroups) grid: vec3u) {
//!     radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
//! }
//! ```
//!
//! ### Dispatch schedule
//!
//! Let `B = max(1, ceil(capacity / WORKGROUP_SIZE))`. Reserve
//! `capacity` workspace words for a second list followed by `16 × B`
//! histogram words and a [raw scan](device.md#module-devicerawscan)
//! workspace for that histogram. All arrays have four-byte stride.
//!
//! Process key columns from least to most significant. Within each,
//! take up to four bits at a time from low to high. For each digit
//! run these dispatches in order, with x varying fastest.
//!
//! 1. Count (phase 1) over `B` groups. Each writes one count per digit
//!    at `histogram + digit × B + block`.
//! 2. Exclusive scan (phase 0) over the histogram, using all dispatches
//!    of the scan plan. Set the other fields to zero.
//! 3. Scatter (phase 2) over `B` groups. Each lane adds its rank among
//!    equal digits in its block to the scanned offset.
//!
//! Alternate the two lists after each scatter. With implicit indices,
//! choose the first destination so the last pass writes `indices`.
//! With supplied indices, start by reading `indices`. If the result
//! ends in workspace, copy it back with phase 3 over `B` groups.
//! Extra groups are harmless. Keep the same lane count throughout.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{atomic_scratch, atomic_scratch_acquire, atomic_scratch_release};
import workgroup::arena::allocation_ok;
import nibe_gpu::device::raw::scan::{RawScanStep, exclusive_scan_sum_u32};
import nibe_gpu::dispatch::linear_invocation_index;

/// One 48-byte uniform record from `SortPlan`. Offsets count `u32` words
/// from the start of the corresponding binding.
public struct SortStep {
    /// First 16 bytes. Only phase 0 uses this histogram scan record.
    scan: RawScanStep,
    /// Maximum number of indices. Determines the grid and histogram stride.
    capacity: u32,
    /// Start of the input or output index list.
    indices: u32,
    /// Start of the temporary list, followed by the histogram and scan workspace.
    workspace: u32,
    /// Start of this key column, indexed by element ID.
    keys: u32,
    /// First bit of the digit, counting from bit zero.
    shift: u32,
    /// Number of bits in the digit, 1 through 4 with `shift + width <= 32`.
    width: u32,
    /// Low two bits select scan (0), count (1), scatter (2) or copy (3).
    /// Add 4 to read the temporary list and write the index list, 8 to
    /// generate input IDs from positions and 16 to read a GPU count.
    mode: u32,
    /// Optional count word in `indices`, clamped to `capacity`.
    count_at: u32,
}

/// Runs one dispatch of a stable ascending sort. After the last dispatch
/// `indices` holds the sorted IDs starting at `step.indices`. A GPU count
/// limits the operation to the live prefix. The unused tail is untouched.
///
/// Compute only. Every lane calls in uniform control flow with the same
/// uniform `step` and the unchanged entry-point builtins and context.
/// Follow the module schedule. Each key column and index list must have
/// `capacity` words. Supply IDs below `capacity` when sorting an existing
/// list. Keep keys and count fixed, all regions disjoint, and exclusive
/// ends within their bindings and `u32`. No workspace initialization is needed.
///
/// Reserve `WORKGROUP_SIZE` free ordinary and
/// `16 × ceil(WORKGROUP_SIZE / 32)` free atomic scratch words. Subgroup
/// scans use another 48 bytes of workgroup storage. Exhaustion records
/// a shortfall. Discard the sort and restore any input list before retrying
/// if either scratch arena reports a failure.
public fn radix_sort_indices(
    step: SortStep,
    keys: ptr<storage, array<u32>, read>,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let phase = step.mode & 3u;
    if phase == 0u {
        exclusive_scan_sum_u32(step.scan, workspace, group, groups, ctx);
        return;
    }
    let blocks = max(
            1u,
            step.capacity / WORKGROUP_SIZE + u32(step.capacity % WORKGROUP_SIZE != 0u),
        );
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    var count = step.capacity;
    if (step.mode & 16u) != 0u {
        count = min(count, (*indices)[step.count_at]);
    }
    if phase == 3u {
        if i < count {
            (*indices)[step.indices + i] = (*workspace)[step.workspace + i];
        }
        return;
    }

    // A bit per lane in each digit avoids relying on atomic arrival order
    // or a particular subgroup layout. Count whole words before this lane
    // and only lower bits of its own word to obtain a stable rank.
    let words = (WORKGROUP_SIZE - 1u) / 32u + 1u;
    let masks = atomic_scratch_acquire(16u * words, ctx);
    if !allocation_ok(masks) {
        return;
    }
    for(var j = ctx.index; j < masks.length; j += WORKGROUP_SIZE) {
        atomicStore(&atomic_scratch[masks.first + j], 0u);
    }
    workgroupBarrier();
    let temporary = (step.mode & 4u) != 0u;
    let word = ctx.index / 32u;
    let bit = 1u << (ctx.index % 32u);
    var id = i;
    var digit = 0u;
    if i < count {
        if (step.mode & 8u) == 0u {
            if temporary {
                id = (*workspace)[step.workspace + i];
            } else {
                id = (*indices)[step.indices + i];
            }
        }
        // A failed earlier dispatch can leave stale IDs or offsets.
        // Keep accesses inside the sort regions even on a discarded run.
        id = min(id, step.capacity - 1u);
        digit = extractBits((*keys)[step.keys + id], step.shift, step.width);
        atomicOr(&atomic_scratch[masks.first + digit * words + word], bit);
    }
    workgroupBarrier();
    let histogram = step.workspace + step.capacity;
    if phase == 1u && block < blocks {
        for(var d = ctx.index; d < 16u; d += WORKGROUP_SIZE) {
            var total = 0u;
            for(var k = 0u; k < words; k++) {
                total += countOneBits(atomicLoad(&atomic_scratch[masks.first + d * words + k]));
            }
            (*workspace)[histogram + d * blocks + block] = total;
        }
    }
    if phase == 2u && i < count {
        let first = masks.first + digit * words;
        var rank = countOneBits(atomicLoad(&atomic_scratch[first + word]) & (bit - 1u));
        for(var k = 0u; k < word; k++) {
            rank += countOneBits(atomicLoad(&atomic_scratch[first + k]));
        }
        let dst = (*workspace)[histogram + digit * blocks + block] + rank;
        if dst < count {
            if temporary {
                (*indices)[step.indices + dst] = id;
            } else {
                (*workspace)[step.workspace + dst] = id;
            }
        }
    }
    atomic_scratch_release(masks, ctx);
}
