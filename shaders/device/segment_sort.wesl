// Generated from src/shaders/device/segment_sort.wesl.j2. Do not edit.
//! [Stable radix sort within rows](../tutorial/segment_sort.md).
//! With offsets `[0, 3, 3, 5]` and keys `[9, 2, 2, 7, 1]`, the result
//! is `[1, 2, 0, 4, 3]`. Equal keys retain their order and the empty
//! middle row needs no special case on the host.
//!
//! Use `SegmentSortPlan`. Dispatch one group per row for each column,
//! processing secondary columns first. Within a column each lane owns a
//! consecutive slice. For each bit from low to high, scan zero counts
//! across the slices and scatter IDs into the zero and one ranges in
//! order. Alternate the two lists and copy back after an odd bit count.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::scratch_max_missing;
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::collectives::scan::inclusive_scan_sum_total;

/// One dynamic uniform per key column. All offsets are in u32 words.
public struct SegmentSortStep {
    /// Host-validated bound on IDs and elements per column. The shader trusts this bound.
    capacity: u32,
    /// Number of rows in the table.
    segments: u32,
    /// First offset word in the table.
    first: u32,
    /// First key word in the current column.
    keys: u32,
    /// Compare this many low bits, from 1 to 32.
    bits: u32,
    /// One to start with absolute positions, zero to read existing IDs.
    generate: u32,
    /// Reserved. Set to zero.
    reserved: vec2u,
}

fn source_id(
    pos: u32,
    bit: u32,
    generate: bool,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
) -> u32 {
    if generate && bit == 0u {
        return pos;
    }
    if (bit & 1u) == 0u {
        return (*indices)[pos];
    }
    return (*workspace)[pos];
}

/// Stably sorts IDs in each half-open row in ascending unsigned key
/// order. Only the selected low bits participate. Positions outside the
/// table's rows are untouched. Existing IDs must be below capacity.
/// Repeated IDs are allowed. Generated IDs are absolute input positions.
///
/// Compute only. Every lane calls uniformly with the same 32-byte
/// uniform `step`, unmodified builtins and context. Use disjoint
/// bindings with `segments + 1` immutable nondecreasing offsets bounded
/// by capacity starting at `first`, immutable key columns, and two lists
/// of capacity words each. Supply dummy words for empty bindings.
/// Use `unrestricted_pointer_parameters`. Reserve `WORKGROUP_SIZE` free
/// ordinary scratch words and 16 additional workgroup bytes with subgroups.
/// On exhaustion discard the result and restore any initial index list
/// before retrying. No workspace clearing is required.
public fn segmented_radix_sort_indices(
    step: SegmentSortStep,
    offsets: ptr<storage, array<u32>, read>,
    keys: ptr<storage, array<u32>, read>,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let row = linear_invocation_index(group, groups, 0u, 1u);
    if row >= step.segments {
        return;
    }
    let base = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    let n = end - base;
    let generate = step.generate != 0u;
    if n < 2u {
        if n == 1u && generate && ctx.index == 0u {
            (*indices)[base] = base;
        }
        return;
    }
    let extra = n % WORKGROUP_SIZE;
    let begin = ctx.index * (n / WORKGROUP_SIZE) + min(ctx.index, extra);
    let size = n / WORKGROUP_SIZE + u32(ctx.index < extra);
    for(var bit = 0u; bit < step.bits; bit++) {
        var zeros = 0u;
        for(var j = 0u; j < size; j++) {
            let id = source_id(base + begin + j, bit, generate, indices, workspace);
            zeros += 1u - (((*keys)[step.keys + id] >> bit) & 1u);
        }
        let scan = inclusive_scan_sum_total(zeros, ctx);
        // A failed scan cannot provide safe scatter destinations. Each
        // pass uses the same scratch size with no intervening allocations.
        if bit == 0u {
            if scratch_max_missing(ctx) != 0u {
                return;
            }
        }
        var low = scan.through - zeros;
        var high = scan.total + (begin - low);
        for(var j = 0u; j < size; j++) {
            let id = source_id(base + begin + j, bit, generate, indices, workspace);
            let digit = ((*keys)[step.keys + id] >> bit) & 1u;
            let dst = base + select(low, high, digit == 1u);
            low += 1u - digit;
            high += digit;
            if (bit & 1u) == 0u {
                (*workspace)[dst] = id;
            } else {
                (*indices)[dst] = id;
            }
        }
        storageBarrier();
    }
    if (step.bits & 1u) != 0u {
        for(var j = 0u; j < size; j++) {
            let pos = base + begin + j;
            (*indices)[pos] = (*workspace)[pos];
        }
    }
}
