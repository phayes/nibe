// Generated from src/shaders/device/segments.wesl.j2. Do not edit.
//! Operations over half-open ranges in an immutable offset array.
//! With offsets `[1,4,4,6]`, the first segment includes indices 1, 2
//! and 3, the second is empty and the last contains indices 4 and 5.
//! Workgroups own segments in x-fastest order. Padding groups do no work.
//!
//! Use [SegmentPlan](../tutorial/segments.md) and a 16-byte dynamic uniform.
//! Bind the offsets and scalar input read-only. A reduction writes two
//! u32 words per segment in the same format as a [device reduction](device.md#module-devicereduce).
//! Scans write prefixes to a separate array of the input type.
//! Requires `unrestricted_pointer_parameters`.
//! Supply one dummy element for an otherwise empty binding.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::collectives::broadcast::broadcast_u32;

import nibe_gpu::collectives::scan::{
    inclusive_scan_max_f32,
    inclusive_scan_min_f32,
    inclusive_scan_sum_f32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_f32,
    reduce_argmin_f32,
    reduce_min_max_f32,
    reduce_sum_f32
};

import nibe_gpu::collectives::scan::{
    inclusive_scan_max_i32,
    inclusive_scan_min_i32,
    inclusive_scan_sum_i32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_i32,
    reduce_argmin_i32,
    reduce_min_max_i32,
    reduce_sum_i32
};

import nibe_gpu::collectives::scan::{
    inclusive_scan_max_u32,
    inclusive_scan_min_u32,
    inclusive_scan_sum_u32
};
import nibe_gpu::collectives::reduce::{
    reduce_argmax_u32,
    reduce_argmin_u32,
    reduce_min_max_u32,
    reduce_sum_u32
};

/// A contiguous batch of segments for one dispatch.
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
/// size and backend. Subnormals may count as zero and affect tie breaking.
///
/// Compute only. Every lane calls uniformly with the same uniform `step`
/// and unchanged builtins and context. Dispatch one group per segment.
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
    let segment = linear_invocation_index(group, groups, 0u, 1u);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = min(step.capacity, (*offsets)[step.first + segment + 1u]);
    let op = step.operation;
    var lo = bitcast<f32>(0x7f7fffffu);
    var hi = -bitcast<f32>(0x7f7fffffu);
    var at = 0xffffffffu;
    var sum = 0.0;
    let n = end - min(first, end);
    for(var j = ctx.index; j < n;) {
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
/// and unchanged builtins and context. Dispatch one group per segment.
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
    let segment = linear_invocation_index(group, groups, 0u, 1u);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = min(step.capacity, (*offsets)[step.first + segment + 1u]);
    let op = step.operation;
    var lo = 2147483647i;
    var hi = (-2147483647i - 1i);
    var at = 0xffffffffu;
    var sum = 0i;
    let n = end - min(first, end);
    for(var j = ctx.index; j < n;) {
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
/// and unchanged builtins and context. Dispatch one group per segment.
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
    let segment = linear_invocation_index(group, groups, 0u, 1u);
    if segment >= step.segments {
        return;
    }
    let first = (*offsets)[step.first + segment];
    let end = min(step.capacity, (*offsets)[step.first + segment + 1u]);
    let op = step.operation;
    var lo = 4294967295u;
    var hi = 0u;
    var at = 0xffffffffu;
    var sum = 0u;
    let n = end - min(first, end);
    for(var j = ctx.index; j < n;) {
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

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows process one tile at a time within one group.
/// Output indices match the input. No writes occur outside the rows.
/// Keep all intermediate sums finite. Results depend on the workgroup
/// size, backend and subgroup setting. Subnormals may flush to zero.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. Use one workgroup per row, a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// for broadcast and 16 more with subgroups. Discard on scratch exhaustion.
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
    let row = linear_invocation_index(group, groups, 0u, 1u);
    if row >= step.segments {
        return;
    }
    let start = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    let op = step.operation % 3u;
    var identity = 0.0;
    if op == 1u {
        identity = bitcast<f32>(0x7f7fffffu);
    }
    if op == 2u {
        identity = -bitcast<f32>(0x7f7fffffu);
    }
    var carry = identity;
    var base = start;
    while base < end {
        let width = min(end - base, WORKGROUP_SIZE);
        var item = identity;
        if ctx.index < width {
            item = (*values)[base + ctx.index];
        }
        var prefix: f32;
        if op == 0u {
            prefix = carry + inclusive_scan_sum_f32(item, ctx);
        } else if op == 1u {
            prefix = min(carry, inclusive_scan_min_f32(item, ctx));
        } else {
            prefix = max(carry, inclusive_scan_max_f32(item, ctx));
        }
        // Shift writes within each tile. Its last inclusive prefix seeds
        // the next tile even when the workgroup has only one lane.
        if step.operation >= 3u {
            if ctx.index == 0u {
                (*output)[base] = carry;
            }
            if ctx.index + 1u < width {
                (*output)[base + ctx.index + 1u] = prefix;
            }
        } else if ctx.index < width {
            (*output)[base + ctx.index] = prefix;
        }
        base += width;
        if base < end {
            carry = bitcast<f32>(broadcast_u32(bitcast<u32>(prefix), WORKGROUP_SIZE - 1u, ctx));
        }
    }
}

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows process one tile at a time within one group.
/// Output indices match the input. No writes occur outside the rows.
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. Use one workgroup per row, a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// for broadcast and 16 more with subgroups. Discard on scratch exhaustion.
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
    let row = linear_invocation_index(group, groups, 0u, 1u);
    if row >= step.segments {
        return;
    }
    let start = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    let op = step.operation % 3u;
    var identity = 0i;
    if op == 1u {
        identity = 2147483647i;
    }
    if op == 2u {
        identity = -2147483647i - 1i;
    }
    var carry = identity;
    var base = start;
    while base < end {
        let width = min(end - base, WORKGROUP_SIZE);
        var item = identity;
        if ctx.index < width {
            item = (*values)[base + ctx.index];
        }
        var prefix: i32;
        if op == 0u {
            prefix = carry + inclusive_scan_sum_i32(item, ctx);
        } else if op == 1u {
            prefix = min(carry, inclusive_scan_min_i32(item, ctx));
        } else {
            prefix = max(carry, inclusive_scan_max_i32(item, ctx));
        }
        // Shift writes within each tile. Its last inclusive prefix seeds
        // the next tile even when the workgroup has only one lane.
        if step.operation >= 3u {
            if ctx.index == 0u {
                (*output)[base] = carry;
            }
            if ctx.index + 1u < width {
                (*output)[base + ctx.index + 1u] = prefix;
            }
        } else if ctx.index < width {
            (*output)[base + ctx.index] = prefix;
        }
        base += width;
        if base < end {
            carry = bitcast<i32>(broadcast_u32(bitcast<u32>(prefix), WORKGROUP_SIZE - 1u, ctx));
        }
    }
}

/// Scans each row independently in increasing index order. Operations
/// 0, 1 and 2 give inclusive sum, min and max. Add 3 for exclusive
/// prefixes starting with zero, the upper finite bound or the lower
/// finite bound respectively. Repeated offsets write nothing.
/// Long rows process one tile at a time within one group.
/// Output indices match the input. No writes occur outside the rows.
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes pass the same uniform step, unchanged
/// builtins and context. Use one workgroup per row, a read-only table
/// of `segments + 1` nondecreasing offsets from `step.first` bounded by
/// capacity and separate input and output arrays of at least capacity.
/// Reserve one ordinary scratch word per lane plus 16 workgroup bytes
/// for broadcast and 16 more with subgroups. Discard on scratch exhaustion.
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
    let row = linear_invocation_index(group, groups, 0u, 1u);
    if row >= step.segments {
        return;
    }
    let start = (*offsets)[step.first + row];
    let end = (*offsets)[step.first + row + 1u];
    let op = step.operation % 3u;
    var identity = 0u;
    if op == 1u {
        identity = 4294967295u;
    }
    if op == 2u {
        identity = 0u;
    }
    var carry = identity;
    var base = start;
    while base < end {
        let width = min(end - base, WORKGROUP_SIZE);
        var item = identity;
        if ctx.index < width {
            item = (*values)[base + ctx.index];
        }
        var prefix: u32;
        if op == 0u {
            prefix = carry + inclusive_scan_sum_u32(item, ctx);
        } else if op == 1u {
            prefix = min(carry, inclusive_scan_min_u32(item, ctx));
        } else {
            prefix = max(carry, inclusive_scan_max_u32(item, ctx));
        }
        // Shift writes within each tile. Its last inclusive prefix seeds
        // the next tile even when the workgroup has only one lane.
        if step.operation >= 3u {
            if ctx.index == 0u {
                (*output)[base] = carry;
            }
            if ctx.index + 1u < width {
                (*output)[base + ctx.index + 1u] = prefix;
            }
        } else if ctx.index < width {
            (*output)[base + ctx.index] = prefix;
        }
        base += width;
        if base < end {
            carry = bitcast<u32>(broadcast_u32(bitcast<u32>(prefix), WORKGROUP_SIZE - 1u, ctx));
        }
    }
}
