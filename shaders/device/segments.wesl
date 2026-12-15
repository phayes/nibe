// Generated from src/shaders/device/segments.wesl.j2. Do not edit.
//! Operations over half-open ranges in an immutable offset array.
//! With offsets `[1,4,4,6]`, the first segment includes indices 1, 2
//! and 3, the second is empty and the last contains indices 4 and 5.
//! Use the plan's x-fastest grid. A full grid uses one group per row.
//! In a smaller grid, dispatch `ceil(segments / WORKGROUP_SIZE)` groups
//! for rows shorter than 64 items plus `floor(capacity / 64)` groups to
//! locate long rows. Each long row still gets a dedicated workgroup.
//! No offset readback or temporary row index is required.
//!
//! Use [SegmentPlan](../tutorial/segments.md) and a 16-byte dynamic uniform.
//! Bind the offsets and scalar input read-only. A reduction writes two
//! u32 words per segment in the same format as a [device reduction](device.md#module-devicereduce).
//! Scans write prefixes to a separate array of the input type.
//! Requires `unrestricted_pointer_parameters`.
//! Supply one dummy element for an otherwise empty binding.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_f32,
    exclusive_scan_min_f32,
    exclusive_scan_sum_f32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_f32,
    reduce_argmin_f32,
    reduce_min_max_f32,
    reduce_sum_f32
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_i32,
    exclusive_scan_min_i32,
    exclusive_scan_sum_i32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_i32,
    reduce_argmin_i32,
    reduce_min_max_i32,
    reduce_sum_i32
};

import nibe_gpu::collectives::scan::{
    exclusive_scan_max_u32,
    exclusive_scan_min_u32,
    exclusive_scan_sum_u32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_u32,
    reduce_argmin_u32,
    reduce_min_max_u32,
    reduce_sum_u32
};

import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_probe,
    sorted_search_result,
    sorted_search_upper_step_u32
};

const LONG_ROW: u32 = 64u;

// A full grid preserves the original one-group-per-row interface.
// A smaller grid puts all lane-owned rows before the probe groups.
fn packed_groups(step: SegmentStep, groups: vec3u) -> u32 {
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
    step: SegmentStep,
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

/// A batch of segments for a packed or full grid.
public struct SegmentStep {
    /// Number of addressable input positions.
    capacity: u32,
    /// Number of segments. Supply one more offset than this.
    segments: u32,
    /// First offset word, for example a run table inside another buffer.
    first: u32,
    /// Reduction codes are sum (0), min (1), max (2), bounds (3), argmin (4) or argmax (5).
    /// For scans, use 0..2 for inclusive sum, min and max or add 3 for exclusive.
    operation: u32,
}

/// Reduces each segment to a value and a second word. Bounds return
/// minimum and maximum. Arg operations return the value and the lowest
/// absolute input index among ties. Other operations set word two to zero.
/// Bitcast scalar results to the input type. Empty segments use zero for
/// sum, the largest finite value for min, the lowest finite value for
/// max and `0xffffffffu` for a missing index.
/// All intermediate sums must be finite. Floating sums depend on workgroup
/// size, dispatch schedule and backend. Subnormals may count as zero and affect tie breaking.
///
/// Compute only. Every lane calls uniformly with the same uniform `step`
/// and unchanged builtins and context. Use the module's dispatch schedule.
/// With SegmentPlan, use its exact grid and set WORKGROUP_SIZE to its lane count.
/// Supply nondecreasing offsets bounded by capacity, immutable values
/// and a disjoint output of two words per segment. Use operation 0 to 5.
/// Reserve two free ordinary scratch words per lane and 48 additional
/// workgroup bytes with subgroups. Discard results on scratch exhaustion.
/// @family segmented_reduce
/// @variant type=f32
public fn segmented_reduce_f32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<f32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation;
    if block < tiles {
        let base = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - base {
            let r = base + ctx.index;
            let first = (*offsets)[step.first + r];
            let end = (*offsets)[step.first + r + 1u];
            if end - first < LONG_ROW {
                var lo = bitcast<f32>(0x7f7fffffu);
                var hi = -bitcast<f32>(0x7f7fffffu);
                var at = 0xffffffffu;
                var sum = 0.0;
                for(var index = first; index < end; index++) {
                    let a = (*values)[index];
                    let b = a;
                    if op == 0u {
                        sum += a;
                    }
                    if op == 4u && (a < lo || (a == lo && index < at)) {
                        at = index;
                    }
                    if op == 5u && (b > hi || (b == hi && index < at)) {
                        at = index;
                    }
                    lo = min(lo, a);
                    hi = max(hi, b);
                }
                var value = select(lo, hi, op == 2u || op == 5u);
                if op == 0u {
                    value = sum;
                }
                var second = 0u;
                if op == 3u {
                    second = bitcast<u32>(hi);
                }
                if op >= 4u {
                    second = at;
                }
                (*data)[2u * r] = bitcast<u32>(value);
                (*data)[2u * r + 1u] = second;
            }
        }
        return;
    }
    let segment = long_row(step, offsets, block, tiles);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = (*offsets)[step.first + segment + 1u];
    // Avoid a wrapping loop count even on a decreasing offset pair.
    let n = end - min(first, end);
    var lo = bitcast<f32>(0x7f7fffffu);
    var hi = -bitcast<f32>(0x7f7fffffu);
    var at = 0xffffffffu;
    var sum = 0.0;
    var j = ctx.index;
    // Issue four independent striped loads before consuming their sum.
    if op == 0u {
        while j < n && n - j >= 4u * WORKGROUP_SIZE {
            let i = first + j;
            let a = (*values)[i];
            let b = (*values)[i + WORKGROUP_SIZE];
            let c = (*values)[i + 2u * WORKGROUP_SIZE];
            let d = (*values)[i + 3u * WORKGROUP_SIZE];
            sum += (a + b) + (c + d);
            j += 4u * WORKGROUP_SIZE;
        }
    }
    for(; j < n;) {
        let index = first + j;
        let a = (*values)[index];
        let b = a;
        if op == 0u {
            sum += a;
        }
        if op == 4u && (a < lo || (a == lo && index < at)) {
            at = index;
        }
        if op == 5u && (b > hi || (b == hi && index < at)) {
            at = index;
        }
        lo = min(lo, a);
        hi = max(hi, b);
        if n - j <= WORKGROUP_SIZE {
            break;
        }
        j += WORKGROUP_SIZE;
    }
    var pair: vec2u;
    if op == 0u {
        pair.x = bitcast<u32>(reduce_sum_f32(sum, ctx));
    } else if op == 4u {
        let r = reduce_argmin_f32(lo, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else if op == 5u {
        let r = reduce_argmax_f32(hi, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else {
        let r = reduce_min_max_f32(lo, hi, ctx);
        pair.x = bitcast<u32>(select(r.min, r.max, op == 2u));
        if op == 3u {
            pair.y = bitcast<u32>(r.max);
        }
    }
    if ctx.index == 0u {
        (*data)[2u * segment] = pair.x;
        (*data)[2u * segment + 1u] = pair.y;
    }
}

/// Reduces each segment to a value and a second word. Bounds return
/// minimum and maximum. Arg operations return the value and the lowest
/// absolute input index among ties. Other operations set word two to zero.
/// Bitcast scalar results to the input type. Empty segments use zero for
/// sum, the largest finite value for min, the lowest finite value for
/// max and `0xffffffffu` for a missing index.
/// Sums wrap modulo 2^32.
///
/// Compute only. Every lane calls uniformly with the same uniform `step`
/// and unchanged builtins and context. Use the module's dispatch schedule.
/// With SegmentPlan, use its exact grid and set WORKGROUP_SIZE to its lane count.
/// Supply nondecreasing offsets bounded by capacity, immutable values
/// and a disjoint output of two words per segment. Use operation 0 to 5.
/// Reserve two free ordinary scratch words per lane and 48 additional
/// workgroup bytes with subgroups. Discard results on scratch exhaustion.
/// @family segmented_reduce
/// @variant type=i32
public fn segmented_reduce_i32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<i32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation;
    if block < tiles {
        let base = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - base {
            let r = base + ctx.index;
            let first = (*offsets)[step.first + r];
            let end = (*offsets)[step.first + r + 1u];
            if end - first < LONG_ROW {
                var lo = 2147483647i;
                var hi = (-2147483647i - 1i);
                var at = 0xffffffffu;
                var sum = 0i;
                for(var index = first; index < end; index++) {
                    let a = (*values)[index];
                    let b = a;
                    if op == 0u {
                        sum += a;
                    }
                    if op == 4u && (a < lo || (a == lo && index < at)) {
                        at = index;
                    }
                    if op == 5u && (b > hi || (b == hi && index < at)) {
                        at = index;
                    }
                    lo = min(lo, a);
                    hi = max(hi, b);
                }
                var value = select(lo, hi, op == 2u || op == 5u);
                if op == 0u {
                    value = sum;
                }
                var second = 0u;
                if op == 3u {
                    second = bitcast<u32>(hi);
                }
                if op >= 4u {
                    second = at;
                }
                (*data)[2u * r] = bitcast<u32>(value);
                (*data)[2u * r + 1u] = second;
            }
        }
        return;
    }
    let segment = long_row(step, offsets, block, tiles);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = (*offsets)[step.first + segment + 1u];
    // Avoid a wrapping loop count even on a decreasing offset pair.
    let n = end - min(first, end);
    var lo = 2147483647i;
    var hi = (-2147483647i - 1i);
    var at = 0xffffffffu;
    var sum = 0i;
    var j = ctx.index;
    // Issue four independent striped loads before consuming their sum.
    if op == 0u {
        while j < n && n - j >= 4u * WORKGROUP_SIZE {
            let i = first + j;
            let a = (*values)[i];
            let b = (*values)[i + WORKGROUP_SIZE];
            let c = (*values)[i + 2u * WORKGROUP_SIZE];
            let d = (*values)[i + 3u * WORKGROUP_SIZE];
            sum += (a + b) + (c + d);
            j += 4u * WORKGROUP_SIZE;
        }
    }
    for(; j < n;) {
        let index = first + j;
        let a = (*values)[index];
        let b = a;
        if op == 0u {
            sum += a;
        }
        if op == 4u && (a < lo || (a == lo && index < at)) {
            at = index;
        }
        if op == 5u && (b > hi || (b == hi && index < at)) {
            at = index;
        }
        lo = min(lo, a);
        hi = max(hi, b);
        if n - j <= WORKGROUP_SIZE {
            break;
        }
        j += WORKGROUP_SIZE;
    }
    var pair: vec2u;
    if op == 0u {
        pair.x = bitcast<u32>(reduce_sum_i32(sum, ctx));
    } else if op == 4u {
        let r = reduce_argmin_i32(lo, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else if op == 5u {
        let r = reduce_argmax_i32(hi, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else {
        let r = reduce_min_max_i32(lo, hi, ctx);
        pair.x = bitcast<u32>(select(r.min, r.max, op == 2u));
        if op == 3u {
            pair.y = bitcast<u32>(r.max);
        }
    }
    if ctx.index == 0u {
        (*data)[2u * segment] = pair.x;
        (*data)[2u * segment + 1u] = pair.y;
    }
}

/// Reduces each segment to a value and a second word. Bounds return
/// minimum and maximum. Arg operations return the value and the lowest
/// absolute input index among ties. Other operations set word two to zero.
/// Bitcast scalar results to the input type. Empty segments use zero for
/// sum, the largest finite value for min, the lowest finite value for
/// max and `0xffffffffu` for a missing index.
/// Sums wrap modulo 2^32.
///
/// Compute only. Every lane calls uniformly with the same uniform `step`
/// and unchanged builtins and context. Use the module's dispatch schedule.
/// With SegmentPlan, use its exact grid and set WORKGROUP_SIZE to its lane count.
/// Supply nondecreasing offsets bounded by capacity, immutable values
/// and a disjoint output of two words per segment. Use operation 0 to 5.
/// Reserve two free ordinary scratch words per lane and 48 additional
/// workgroup bytes with subgroups. Discard results on scratch exhaustion.
/// @family segmented_reduce
/// @variant type=u32
public fn segmented_reduce_u32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation;
    if block < tiles {
        let base = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - base {
            let r = base + ctx.index;
            let first = (*offsets)[step.first + r];
            let end = (*offsets)[step.first + r + 1u];
            if end - first < LONG_ROW {
                var lo = 4294967295u;
                var hi = 0u;
                var at = 0xffffffffu;
                var sum = 0u;
                for(var index = first; index < end; index++) {
                    let a = (*values)[index];
                    let b = a;
                    if op == 0u {
                        sum += a;
                    }
                    if op == 4u && (a < lo || (a == lo && index < at)) {
                        at = index;
                    }
                    if op == 5u && (b > hi || (b == hi && index < at)) {
                        at = index;
                    }
                    lo = min(lo, a);
                    hi = max(hi, b);
                }
                var value = select(lo, hi, op == 2u || op == 5u);
                if op == 0u {
                    value = sum;
                }
                var second = 0u;
                if op == 3u {
                    second = bitcast<u32>(hi);
                }
                if op >= 4u {
                    second = at;
                }
                (*data)[2u * r] = bitcast<u32>(value);
                (*data)[2u * r + 1u] = second;
            }
        }
        return;
    }
    let segment = long_row(step, offsets, block, tiles);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = (*offsets)[step.first + segment + 1u];
    // Avoid a wrapping loop count even on a decreasing offset pair.
    let n = end - min(first, end);
    var lo = 4294967295u;
    var hi = 0u;
    var at = 0xffffffffu;
    var sum = 0u;
    var j = ctx.index;
    // Issue four independent striped loads before consuming their sum.
    if op == 0u {
        while j < n && n - j >= 4u * WORKGROUP_SIZE {
            let i = first + j;
            let a = (*values)[i];
            let b = (*values)[i + WORKGROUP_SIZE];
            let c = (*values)[i + 2u * WORKGROUP_SIZE];
            let d = (*values)[i + 3u * WORKGROUP_SIZE];
            sum += (a + b) + (c + d);
            j += 4u * WORKGROUP_SIZE;
        }
    }
    for(; j < n;) {
        let index = first + j;
        let a = (*values)[index];
        let b = a;
        if op == 0u {
            sum += a;
        }
        if op == 4u && (a < lo || (a == lo && index < at)) {
            at = index;
        }
        if op == 5u && (b > hi || (b == hi && index < at)) {
            at = index;
        }
        lo = min(lo, a);
        hi = max(hi, b);
        if n - j <= WORKGROUP_SIZE {
            break;
        }
        j += WORKGROUP_SIZE;
    }
    var pair: vec2u;
    if op == 0u {
        pair.x = bitcast<u32>(reduce_sum_u32(sum, ctx));
    } else if op == 4u {
        let r = reduce_argmin_u32(lo, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else if op == 5u {
        let r = reduce_argmax_u32(hi, at, ctx);
        pair = vec2u(bitcast<u32>(r.value), r.index);
    } else {
        let r = reduce_min_max_u32(lo, hi, ctx);
        pair.x = bitcast<u32>(select(r.min, r.max, op == 2u));
        if op == 3u {
            pair.y = bitcast<u32>(r.max);
        }
    }
    if ctx.index == 0u {
        (*data)[2u * segment] = pair.x;
        (*data)[2u * segment + 1u] = pair.y;
    }
}

fn combine_f32(op: u32, a: f32, b: f32) -> f32 {
    if op == 0u {
        return a + b;
    }
    if op == 1u {
        return min(a, b);
    }
    return max(a, b);
}

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows scan consecutive slices with one scan of their totals.
/// Output indices match the input. No writes occur outside the rows.
/// Keep all intermediate sums finite. Results depend on the workgroup
/// size, dispatch schedule, backend and subgroup setting. Subnormals may flush to zero.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. With SegmentPlan use its exact grid and set
/// WORKGROUP_SIZE to its lane count. Supply a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// with subgroups. Discard on scratch exhaustion.
/// @family segmented_scan
/// @variant type=f32
public fn segmented_scan_f32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<f32>, read>,
    output: ptr<storage, array<f32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation % 3u;
    var identity = 0.0;
    if op == 1u {
        identity = bitcast<f32>(0x7f7fffffu);
    }
    if op == 2u {
        identity = -bitcast<f32>(0x7f7fffffu);
    }
    var prefix = identity;
    var base: u32;
    var size: u32;
    if block < tiles {
        let first = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - first {
            let r = first + ctx.index;
            base = (*offsets)[step.first + r];
            let n = (*offsets)[step.first + r + 1u] - base;
            if n < LONG_ROW {
                size = n;
            }
        }
    } else {
        let row = long_row(step, offsets, block, tiles);
        if row >= step.segments {
            return;
        }
        let start = (*offsets)[step.first + row];
        let end = (*offsets)[step.first + row + 1u];
        let n = end - min(start, end);
        // Divide into contiguous slices whose lengths differ by at most one.
        let q = n / WORKGROUP_SIZE;
        let rem = n % WORKGROUP_SIZE;
        base = start + ctx.index * q + min(ctx.index, rem);
        size = q + u32(ctx.index < rem);
        var total = identity;
        for(var j = 0u; j < size; j++) {
            total = combine_f32(op, total, (*values)[base + j]);
        }
        if op == 0u {
            prefix = exclusive_scan_sum_f32(total, ctx);
        } else if op == 1u {
            prefix = exclusive_scan_min_f32(total, ctx);
        } else {
            prefix = exclusive_scan_max_f32(total, ctx);
        }
    }
    for(var j = 0u; j < size; j++) {
        let before = prefix;
        prefix = combine_f32(op, prefix, (*values)[base + j]);
        (*output)[base + j] = select(prefix, before, step.operation >= 3u);
    }
}

fn combine_i32(op: u32, a: i32, b: i32) -> i32 {
    if op == 0u {
        return a + b;
    }
    if op == 1u {
        return min(a, b);
    }
    return max(a, b);
}

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows scan consecutive slices with one scan of their totals.
/// Output indices match the input. No writes occur outside the rows.
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. With SegmentPlan use its exact grid and set
/// WORKGROUP_SIZE to its lane count. Supply a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// with subgroups. Discard on scratch exhaustion.
/// @family segmented_scan
/// @variant type=i32
public fn segmented_scan_i32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<i32>, read>,
    output: ptr<storage, array<i32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation % 3u;
    var identity = 0i;
    if op == 1u {
        identity = 2147483647i;
    }
    if op == 2u {
        identity = -2147483647i - 1i;
    }
    var prefix = identity;
    var base: u32;
    var size: u32;
    if block < tiles {
        let first = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - first {
            let r = first + ctx.index;
            base = (*offsets)[step.first + r];
            let n = (*offsets)[step.first + r + 1u] - base;
            if n < LONG_ROW {
                size = n;
            }
        }
    } else {
        let row = long_row(step, offsets, block, tiles);
        if row >= step.segments {
            return;
        }
        let start = (*offsets)[step.first + row];
        let end = (*offsets)[step.first + row + 1u];
        let n = end - min(start, end);
        // Divide into contiguous slices whose lengths differ by at most one.
        let q = n / WORKGROUP_SIZE;
        let rem = n % WORKGROUP_SIZE;
        base = start + ctx.index * q + min(ctx.index, rem);
        size = q + u32(ctx.index < rem);
        var total = identity;
        for(var j = 0u; j < size; j++) {
            total = combine_i32(op, total, (*values)[base + j]);
        }
        if op == 0u {
            prefix = exclusive_scan_sum_i32(total, ctx);
        } else if op == 1u {
            prefix = exclusive_scan_min_i32(total, ctx);
        } else {
            prefix = exclusive_scan_max_i32(total, ctx);
        }
    }
    for(var j = 0u; j < size; j++) {
        let before = prefix;
        prefix = combine_i32(op, prefix, (*values)[base + j]);
        (*output)[base + j] = select(prefix, before, step.operation >= 3u);
    }
}

fn combine_u32(op: u32, a: u32, b: u32) -> u32 {
    if op == 0u {
        return a + b;
    }
    if op == 1u {
        return min(a, b);
    }
    return max(a, b);
}

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows scan consecutive slices with one scan of their totals.
/// Output indices match the input. No writes occur outside the rows.
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. With SegmentPlan use its exact grid and set
/// WORKGROUP_SIZE to its lane count. Supply a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// with subgroups. Discard on scratch exhaustion.
/// @family segmented_scan
/// @variant type=u32
public fn segmented_scan_u32(
    step: SegmentStep,
    offsets: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<u32>, read>,
    output: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let tiles = packed_groups(step, groups);
    let op = step.operation % 3u;
    var identity = 0u;
    if op == 1u {
        identity = 4294967295u;
    }
    if op == 2u {
        identity = 0u;
    }
    var prefix = identity;
    var base: u32;
    var size: u32;
    if block < tiles {
        let first = block * WORKGROUP_SIZE;
        if ctx.index < step.segments - first {
            let r = first + ctx.index;
            base = (*offsets)[step.first + r];
            let n = (*offsets)[step.first + r + 1u] - base;
            if n < LONG_ROW {
                size = n;
            }
        }
    } else {
        let row = long_row(step, offsets, block, tiles);
        if row >= step.segments {
            return;
        }
        let start = (*offsets)[step.first + row];
        let end = (*offsets)[step.first + row + 1u];
        let n = end - min(start, end);
        // Divide into contiguous slices whose lengths differ by at most one.
        let q = n / WORKGROUP_SIZE;
        let rem = n % WORKGROUP_SIZE;
        base = start + ctx.index * q + min(ctx.index, rem);
        size = q + u32(ctx.index < rem);
        var total = identity;
        for(var j = 0u; j < size; j++) {
            total = combine_u32(op, total, (*values)[base + j]);
        }
        if op == 0u {
            prefix = exclusive_scan_sum_u32(total, ctx);
        } else if op == 1u {
            prefix = exclusive_scan_min_u32(total, ctx);
        } else {
            prefix = exclusive_scan_max_u32(total, ctx);
        }
    }
    for(var j = 0u; j < size; j++) {
        let before = prefix;
        prefix = combine_u32(op, prefix, (*values)[base + j]);
        (*output)[base + j] = select(prefix, before, step.operation >= 3u);
    }
}
