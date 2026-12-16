// Generated from src/shaders/device/weighted_runs.wesl.j2. Do not edit.
//! Split weights in traversal order into the longest consecutive runs that
//! fit a cap. For Morton order, sort first and supply weights in that order.
//! No keys are needed. A tie fits, including any following zeros. For
//! `[3, 2, 0, 4]` with cap `5`, the offsets are `[0, 3, 4]`.
//! All zeros form one run even at cap zero. Cuts are independent of lane
//! count. Sums are exact even when the list total exceeds `u32`.
//!
//! ### Buffers and result
//!
//! For `n` items let `t = ceil(n / 256)`. Bind disjoint storage arrays of
//! `u32` (4-byte alignment and stride). All word counts must fit `u32`.
//! Supply at least `max(1, n)` read-only weights, `max(1, 3*n + 2*t)`
//! read-write work words and `n + 2` read-write output words. No clearing
//! is needed. Keep all three bindings unchanged through the last dispatch.
//!
//! Read the run count from `cuts[0]` and the offsets including the exclusive
//! end from `cuts[1]` through `cuts[count + 1]`. Empty input writes `[0, 0]`.
//! If any weight exceeds the cap, the entire split fails and also writes
//! `[0, 0]`. A zero count for nonempty input therefore signals failure.
//! Ignore remaining words. Reuse work storage after the last dispatch.
//!
//! ### Dispatch order
//!
//! Dispatch [`weighted_runs`] once per phase in order 0, 1, 2. Only phase 1
//! is required for empty input. Cover at least `t` invocations in phases 0
//! and 2. Phase 1 needs just one workgroup. Extra invocations are harmless.
//! Use a grid whose total invocation count fits `u32`.
//!
//! Keep the weights, count and cap fixed. Make writes to `work` and `cuts`
//! visible to the next dispatch and read the result only after the final
//! writes are visible. Phase 1 overwrites tile summaries. On retry or any
//! input change, restart the full sequence for the new input.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import nibe_gpu::device::weighted_runs::weighted_runs;
//! import nibe_gpu::dispatch::linear_invocation_index;
//!
//! @group(0) @binding(0) var<uniform> params: vec4u;
//! @group(0) @binding(1) var<storage, read> weights: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> work: array<u32>;
//! @group(0) @binding(3) var<storage, read_write> cuts: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn split(@builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u,
//!          @builtin(local_invocation_index) lane: u32) {
//!     let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
//!     weighted_runs(params.x, params.y, params.z, i, &weights, &work, &cuts);
//! }
//! ```
//!
//! The outer passes process tiles in parallel. The middle pass walks the
//! tiles serially with at most nine binary search probes per tile. Account
//! for this linear growth in tile count when budgeting dispatch time.

import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_probe,
    sorted_search_result,
    sorted_search_upper_step_u32
};
import nibe_gpu::math::integer::division::div_ceil_u32;

const tile_size = 256u;

// Store the next cut, run count and final run weight for every suffix.
// Moving the start left can only move the first cut left. Shrink the
// window until the new item fits, then reuse the already solved suffix
// beyond the cut. Each item leaves the window at most once.
fn summarize(
    start: u32,
    end: u32,
    header: u32,
    cap: u32,
    weights: ptr<storage, array<u32>, read>,
    work: ptr<storage, array<u32>, read_write>,
    cuts: ptr<storage, array<u32>, read_write>,
) {
    var stop = end;
    var sum = 0u;
    var i = end;
    while i > start {
        i--;
        let w = (*weights)[i];
        if w > cap {
            (*work)[header] = start;
            return;
        }
        while sum > cap - w {
            stop--;
            sum -= (*weights)[stop];
        }
        sum += w;
        (*work)[3u * i] = stop;
        var runs = 1u;
        var last = sum;
        if stop < end {
            runs += (*work)[3u * stop + 1u];
            last = (*work)[3u * stop + 2u];
        }
        (*work)[3u * i + 1u] = runs;
        (*work)[3u * i + 2u] = last;
    }
    // Only prefixes that fit an empty run can extend the incoming run.
    (*work)[header] = stop;
    var prefix = 0u;
    for(var j = start; j < stop; j++) {
        prefix += (*weights)[j];
        (*cuts)[2u + j] = prefix;
    }
}

// Resolve the first new run in each tile. Its suffix summary gives
// everything the next tile needs, even if every item starts a run.
fn resolve_tiles(
    n: u32,
    cap: u32,
    work: ptr<storage, array<u32>, read_write>,
    cuts: ptr<storage, array<u32>, read_write>,
) {
    var count = 0u;
    var carry = 0u;
    (*cuts)[0] = 0u;
    (*cuts)[1] = 0u;
    for(var start = 0u; start < n; start += tile_size) {
        let end = min(n, start + tile_size);
        let header = 3u * n + 2u * (start / tile_size);
        let stop = (*work)[header];
        if stop == start {
            return;
        }
        var first = start;
        if start != 0u {
            var search = sorted_search_begin(start, stop);
            while !sorted_search_done(search) {
                let at = sorted_search_probe(search);
                search = sorted_search_upper_step_u32(search, (*cuts)[2u + at], cap - carry);
            }
            first = sorted_search_result(search);
        }
        (*work)[header] = first;
        (*work)[header + 1u] = count;
        if first == end {
            carry += (*cuts)[end + 1u];
        } else {
            count += (*work)[3u * first + 1u];
            carry = (*work)[3u * first + 2u];
        }
    }
    (*cuts)[0] = count;
    (*cuts)[count + 1u] = n;
}

/// Performs one dispatch of the device-wide split described above.
/// Pass the same item count `n` and weight limit `cap` throughout, the
/// current `phase` (0 summarize, 1 resolve, 2 emit) and the zero-based
/// linear invocation index `i`. Each invocation calls once. Use the module's
/// storage layout with `cuts` as output. Compute only. Requires
/// `unrestricted_pointer_parameters`.
public fn weighted_runs(
    n: u32,
    cap: u32,
    phase: u32,
    i: u32,
    weights: ptr<storage, array<u32>, read>,
    work: ptr<storage, array<u32>, read_write>,
    cuts: ptr<storage, array<u32>, read_write>,
) {
    if phase == 1u {
        if i == 0u {
            resolve_tiles(n, cap, work, cuts);
        }
        return;
    }
    if i >= div_ceil_u32(n, tile_size) {
        return;
    }
    let start = tile_size * i;
    let end = min(n, start + tile_size);
    let header = 3u * n + 2u * i;
    if phase == 0u {
        summarize(start, end, header, cap, weights, work, cuts);
    } else if (*cuts)[0] != 0u {
        var pos = (*work)[header];
        var dst = (*work)[header + 1u] + 1u;
        while pos < end {
            (*cuts)[dst] = pos;
            dst++;
            pos = (*work)[3u * pos];
        }
    }
}
