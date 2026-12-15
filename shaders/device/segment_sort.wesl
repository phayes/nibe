// Generated from src/shaders/device/segment_sort.wesl.j2. Do not edit.
//! [Stable radix sort within rows](../tutorial/segment_sort.md).
//! With offsets `[0, 3, 3, 5]` and keys `[9, 2, 2, 7, 1]`, the result
//! is `[1, 2, 0, 4, 3]`. Equal keys retain their order and the empty
//! middle row needs no special case on the host.
//!
//! Use `SegmentSortPlan`. Dispatch once per column, secondary columns
//! first. A full grid uses one group per row. A packed grid uses
//! `ceil(segments / WORKGROUP_SIZE)` groups for rows shorter than 32
//! items and `floor(capacity / 32)` groups to locate the remaining rows.
//! Small rows can rank IDs directly. Radix passes handle larger rows,
//! processing two or four low bits at a time from least significant up.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::scratch_max_missing;
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::collectives::scan::inclusive_scan_sum_total;

import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_probe,
    sorted_search_result,
    sorted_search_upper_step_u32
};

const LONG_ROW: u32 = 32u;

// A full grid preserves the original one-group-per-row interface.
// A smaller grid puts all lane-owned rows before the probe groups.
fn packed_groups(step: SegmentSortStep, groups: vec3u) -> u32 {
    let last = linear_invocation_index(groups - vec3u(1u), groups, 0u, 1u);
    if step.segments == 0u || last >= step.segments - 1u {
        return 0u;
    }
    return (step.segments - 1u) / WORKGROUP_SIZE + 1u;
}

// Probe the last position in each complete block of LONG_ROW elements.
// Every long row contains a probe. Only the first such probe owns the row.
// Search the ends so repeated offsets and empty rows are skipped.
fn long_row(
    step: SegmentSortStep,
    offsets: ptr<storage, array<u32>, read>,
    block: u32,
    tiles: u32,
) -> u32 {
    if tiles == 0u {
        return block;
    }
    let slot = block - tiles;
    if slot >= step.capacity / LONG_ROW {
        return step.segments;
    }
    let probe = slot * LONG_ROW + (LONG_ROW - 1u);
    var search = sorted_search_begin(0u, step.segments);
    while !sorted_search_done(search) {
        let at = sorted_search_probe(search);
        search = sorted_search_upper_step_u32(search, (*offsets)[step.first + at + 1u], probe);
    }
    let row = sorted_search_result(search);
    if row == step.segments {
        return row;
    }
    let start = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    if probe < start || probe - start >= LONG_ROW || end - start < LONG_ROW {
        return step.segments;
    }
    return row;
}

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
    round_index: u32,
    generate: bool,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
) -> u32 {
    if generate && round_index == 0u {
        return pos;
    }
    if (round_index & 1u) == 0u {
        return (*indices)[pos];
    }
    return (*workspace)[pos];
}

// Rank by (masked key, original position). The input list stays intact
// until every reader has finished, including for repeated existing IDs.
fn rank_slice(
    step: SegmentSortStep,
    base: u32,
    n: u32,
    begin: u32,
    size: u32,
    keys: ptr<storage, array<u32>, read>,
    indices: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
) {
    let mask = 0xffffffffu >> (32u - step.bits);
    let generate = step.generate != 0u;
    for(var i = begin; i < begin + size; i++) {
        let id = source_id(base + i, 0u, generate, indices, workspace);
        let key = (*keys)[step.keys + id] & mask;
        var rank = 0u;
        var j = 0u;
        while n - j >= 4u {
            let p = vec4u(j) + vec4u(0u, 1u, 2u, 3u);
            var ids = vec4u(base) + p;
            if !generate {
                ids = vec4u(
                        (*indices)[ids.x],
                        (*indices)[ids.y],
                        (*indices)[ids.z],
                        (*indices)[ids.w],
                    );
            }
            let k = vec4u(
                    (*keys)[step.keys + ids.x],
                    (*keys)[step.keys + ids.y],
                    (*keys)[step.keys + ids.z],
                    (*keys)[step.keys + ids.w],
                ) & vec4u(mask);
            let before = (k < vec4u(key)) | ((k == vec4u(key)) & (p < vec4u(i)));
            rank += dot(vec4u(before), vec4u(1u));
            j += 4u;
        }
        for(; j < n; j++) {
            let other = source_id(base + j, 0u, generate, indices, workspace);
            let k = (*keys)[step.keys + other] & mask;
            rank += u32(k < key || (k == key && j < i));
        }
        (*workspace)[base + rank] = id;
    }
}

/// Stably sorts IDs in each half-open row in ascending unsigned key
/// order. Only the selected low bits participate. Positions outside the
/// table's rows are untouched. Existing IDs must be below capacity.
/// Repeated IDs are allowed. Generated IDs are absolute input positions.
///
/// Compute only. Every lane calls uniformly with the same 32-byte
/// uniform `step`, unmodified builtins and context. Use disjoint
/// bindings. Match `WORKGROUP_SIZE` to the plan's lane count and use the
/// exact planned grid. Supply `segments + 1` immutable nondecreasing offsets bounded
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
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    if block < tiles {
        let first = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - first {
            let r = first + ctx.index;
            let start = (*offsets)[step.first + r];
            let length = (*offsets)[step.first + r + 1u] - start;
            if length < LONG_ROW {
                rank_slice(step, start, length, 0u, length, keys, indices, workspace);
                for(var j = 0u; j < length; j++) {
                    (*indices)[start + j] = (*workspace)[start + j];
                }
            }
        }
        return;
    }
    let row = long_row(step, offsets, block, tiles);
    if row >= step.segments {
        return;
    }
    let base = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    let n = end - min(base, end);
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
    // Bound quadratic ranking by both row length and items per lane.
    let rank_limit = select(128u, 256u, step.bits >= 16u);
    if n <= min(rank_limit, 8u * WORKGROUP_SIZE) && step.bits >= 8u {
        rank_slice(step, base, n, begin, size, keys, indices, workspace);
        storageBarrier();
        for(var j = 0u; j < size; j++) {
            (*indices)[base + begin + j] = (*workspace)[base + begin + j];
        }
        return;
    }
    // Use wider digits only when the reduction in memory traffic pays for
    // the extra scans. The final digit can be narrower than the others.
    let items = n / WORKGROUP_SIZE;
    let width = select(2u, 4u, items >= 8u);
    var round_index = 0u;
    for(var bit = 0u; bit < step.bits; bit += width) {
        let mask = (1u << min(width, step.bits - bit)) - 1u;
        var counts: array<u32, 16>;
        for(var j = 0u; j < size; j++) {
            let id = source_id(base + begin + j, round_index, generate, indices, workspace);
            let digit = ((*keys)[step.keys + id] >> bit) & mask;
            counts[digit]++;
        }
        // Convert counts to scatter cursors. Exactly begin items precede
        // this slice, so the last bucket needs no scan.
        var cursor = base;
        var remaining = begin;
        if n < 1024u && width == 2u {
            // At most 1,023 items contribute to any bucket. Three
            // ten-bit fields can share one scan without a carry.
            let packed = counts[0] | (counts[1] << 10u) | (counts[2] << 20u);
            let scan = inclusive_scan_sum_total(packed, ctx);
            let prefix = scan.through - packed;
            for(var d = 0u; d < 3u; d++) {
                let earlier = (prefix >> (10u * d)) & 1023u;
                counts[d] = cursor + earlier;
                remaining -= earlier;
                cursor += (scan.total >> (10u * d)) & 1023u;
            }
            counts[3] = cursor + remaining;
        } else {
            for(var d = 0u; d < mask; d++) {
                let scan = inclusive_scan_sum_total(counts[d], ctx);
                let earlier = scan.through - counts[d];
                counts[d] = cursor + earlier;
                remaining -= earlier;
                cursor += scan.total;
            }
            counts[mask] = cursor + remaining;
        }
        // Never scatter from a failed scan. Every scan uses the same scratch.
        if bit == 0u {
            if scratch_max_missing(ctx) != 0u {
                return;
            }
        }
        for(var j = 0u; j < size; j++) {
            let id = source_id(base + begin + j, round_index, generate, indices, workspace);
            let digit = ((*keys)[step.keys + id] >> bit) & mask;
            let dst = counts[digit];
            counts[digit]++;
            if (round_index & 1u) == 0u {
                (*workspace)[dst] = id;
            } else {
                (*indices)[dst] = id;
            }
        }
        storageBarrier();
        round_index++;
    }
    if (round_index & 1u) != 0u {
        for(var j = 0u; j < size; j++) {
            let pos = base + begin + j;
            (*indices)[pos] = (*workspace)[pos];
        }
    }
}
