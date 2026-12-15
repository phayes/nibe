// Generated from src/shaders/device/histogram.wesl.j2. Do not edit.
//! Count unsigned bin IDs and compute one contiguous range per bin.
//! Use [HistogramPlan](../tutorial/histogram.md) and bind 32 uniform bytes.
//! The plan clears counters, counts IDs, copies counts to an independent
//! arena, then scans them in place. Counts remain available after the scan.
//! Bin `b` owns `offsets[b]..offsets[b+1]` in bin order. The last offset is
//! the number of accepted items. The input itself stays in its original order.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::allocation_ok;
import workgroup::scratch::{atomic_scratch, atomic_scratch_release, atomic_scratch_try_acquire};
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::device::raw::scan::{RawScanStep, exclusive_scan_sum_u32};
import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram_add,
    histogram_begin
};

/// One dynamic uniform in a histogram plan.
public struct HistogramStep {
    /// Raw exclusive scan record in phase zero.
    scan: RawScanStep,
    /// Number of input positions.
    capacity: u32,
    /// Valid IDs are smaller than this.
    bins: u32,
    /// Scan (0), clear (1), count (2) or copy (3).
    phase: u32,
    /// Use workgroup counters for small tables when nonzero and available.
    local_counts: u32,
}

/// Counts IDs in the first `min(count, capacity)` elements. IDs outside
/// `0..bins` contribute nothing. Empty input clears the result. Zero bins
/// leaves the dummy counter untouched and produces a single zero offset.
/// Each group counts up to eight IDs per lane. With space for `bins` free
/// atomic scratch words it can merge local counts into storage. Otherwise
/// it increments storage counters directly.
///
/// Compute only. All lanes call every step in order with uniform `step`,
/// unchanged context and builtins, and the same immutable count and IDs.
/// Use `unrestricted_pointer_parameters`. Bind disjoint arrays for capacity
/// IDs, `bins` atomic counters and `HistogramPlan` workspace bytes of u32
/// offsets and temporaries. Bind a dummy word for each empty array.
/// Pass the live length as `count` and the original workgroup ID and
/// number of workgroups as `group` and `groups`. Both scratch arenas
/// are linked even when no atomic words are free.
/// Reserve one ordinary scratch word per lane plus 48 workgroup bytes
/// with subgroups. Discard results on ordinary scratch exhaustion.
public fn histogram_u32(
    step: HistogramStep,
    count: u32,
    ids: ptr<storage, array<u32>, read>,
    counts: ptr<storage, array<atomic<u32>>, read_write>,
    offsets: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    if step.phase == 0u {
        exclusive_scan_sum_u32(step.scan, offsets, group, groups, ctx);
        return;
    }
    if step.phase != 2u {
        let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
        if i < step.bins {
            if step.phase == 1u {
                atomicStore(&(*counts)[i], 0u);
            } else {
                (*offsets)[i] = atomicLoad(&(*counts)[i]);
            }
        }
        return;
    }
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tile = WORKGROUP_SIZE * 8u;
    if step.capacity == 0u || step.bins == 0u || block > (step.capacity - 1u) / tile {
        return;
    }
    let base = block * tile;
    let n = min(count, step.capacity);
    let width = min(tile, n - min(base, n));
    if step.local_counts != 0u {
        let region = atomic_scratch_try_acquire(step.bins, ctx);
        if allocation_ok(region) {
            let h = RawWorkgroupHistogram(region.first, step.bins);
            histogram_begin(&atomic_scratch, h, ctx);
            for(var j = ctx.index; j < width; j += WORKGROUP_SIZE) {
                histogram_add(&atomic_scratch, h, (*ids)[base + j]);
            }
            // Only counts are needed. Read them before any prefix conversion.
            workgroupBarrier();
            for(var b = ctx.index; b < step.bins; b += WORKGROUP_SIZE) {
                let total = atomicLoad(&atomic_scratch[region.first + b]);
                if total != 0u {
                    atomicAdd(&(*counts)[b], total);
                }
            }
            workgroupBarrier();
            _ = atomic_scratch_release(region, ctx);
            return;
        }
    }
    for(var j = ctx.index; j < width; j += WORKGROUP_SIZE) {
        let bin = (*ids)[base + j];
        if bin < step.bins {
            atomicAdd(&(*counts)[bin], 1u);
        }
    }
}
