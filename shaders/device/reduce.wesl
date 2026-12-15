// Generated from src/shaders/device/reduce.wesl.j2. Do not edit.
//! Reduce a whole scalar array to one sum, minimum, maximum, pair of
//! bounds or extremum with its original index. For `[7,2,7]`, argmax
//! gives value 7 and index 0, while min/max gives 2 and 7.
//!
//! Use [ReducePlan](../tutorial/reduce.md). Each workgroup reads a
//! consecutive block of up to `8 * WORKGROUP_SIZE` items and writes
//! two words. Reduce those pairs in fresh regions until one pair
//! remains at word zero. Use one group even for an empty input.
//!
//! Result word 0 holds the scalar bits, or the minimum for bounds.
//! Word 1 holds the maximum bits for bounds, the lowest original
//! index for argmin and argmax, or zero otherwise. Bitcast scalar
//! words back to the input type. No initialization is needed.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;

import nibe_gpu::collectives::reduce::{
    reduce_argmax_f32,
    reduce_argmin_f32,
    reduce_min_max_f32,
    reduce_sum_f32
};

import nibe_gpu::collectives::reduce::{
    reduce_argmax_i32,
    reduce_argmin_i32,
    reduce_min_max_i32,
    reduce_sum_i32
};

import nibe_gpu::collectives::reduce::{
    reduce_argmax_u32,
    reduce_argmin_u32,
    reduce_min_max_u32,
    reduce_sum_u32
};

/// A 16-byte uniform. Offsets count words in the workspace.
public struct ReduceStep {
    /// Number of input elements at this level.
    count: u32,
    /// Zero for the original input. Otherwise the first intermediate pair.
    first: u32,
    /// First output pair. Zero for the last level.
    destination: u32,
    /// Sum (0), min (1), max (2), bounds (3), argmin (4), argmax (5).
    operation: u32,
}

/// Reduces the input in tree order. Empty sums are zero. Empty minimums
/// and maximums use the largest and smallest finite values respectively.
/// Empty arg results have index `0xffffffffu`. Ties use the lowest index.
/// Keep inputs and every intermediate sum finite. Rounding can change
/// with the workgroup size, backend and subgroup implementation. Either
/// sign of zero may be returned for equal zeros. Subnormals may count
/// as zero and change the winning index.
///
/// Compute only. Call in uniform control flow on every lane with the
/// same uniform step and unchanged builtins and context. Follow the
/// module schedule and only operation codes 0 through 5. Compile with
/// `unrestricted_pointer_parameters`. Keep `values` immutable and separate from the
/// plan-sized `data` binding. Bind one dummy input for an empty array.
/// Reserve two free ordinary scratch words per lane and 48 extra bytes
/// with subgroups. Discard all results on any scratch shortfall.
/// @family reduce
/// @variant type=f32
public fn reduce_f32(
    step: ReduceStep,
    values: ptr<storage, array<f32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let op = step.operation;
    var lo = bitcast<f32>(0x7f7fffffu);
    var hi = -bitcast<f32>(0x7f7fffffu);
    var at = 0xffffffffu;
    var sum = 0.0;
    // Striped loads keep adjacent lanes on adjacent inputs.
    for(var j = 0u; j < 8u; j++) {
        if block > (0xffffffffu / 8u) / WORKGROUP_SIZE {
            break;
        }
        let start = block * 8u * WORKGROUP_SIZE;
        if start >= step.count {
            break;
        }
        let rel = j * WORKGROUP_SIZE + ctx.index;
        if rel >= step.count - start {
            break;
        }
        let i = start + rel;
        var a: f32;
        var b: f32;
        var index = i;
        if step.first == 0u {
            a = (*values)[i];
            b = a;
        } else {
            let base = step.first + 2u * i;
            a = bitcast<f32>((*data)[base]);
            b = a;
            if op == 3u {
                b = bitcast<f32>((*data)[base + 1u]);
            }
            if op >= 4u {
                index = (*data)[base + 1u];
            }
        }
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
    let last = (max(1u, step.count) - 1u) / 8u / WORKGROUP_SIZE;
    if ctx.index == 0u && block <= last {
        (*data)[step.destination + 2u * block] = pair.x;
        (*data)[step.destination + 2u * block + 1u] = pair.y;
    }
}

/// Reduces the input in tree order. Empty sums are zero. Empty minimums
/// and maximums use the largest and smallest finite values respectively.
/// Empty arg results have index `0xffffffffu`. Ties use the lowest index.
/// Sums wrap modulo 2^32.
///
/// Compute only. Call in uniform control flow on every lane with the
/// same uniform step and unchanged builtins and context. Follow the
/// module schedule and only operation codes 0 through 5. Compile with
/// `unrestricted_pointer_parameters`. Keep `values` immutable and separate from the
/// plan-sized `data` binding. Bind one dummy input for an empty array.
/// Reserve two free ordinary scratch words per lane and 48 extra bytes
/// with subgroups. Discard all results on any scratch shortfall.
/// @family reduce
/// @variant type=i32
public fn reduce_i32(
    step: ReduceStep,
    values: ptr<storage, array<i32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let op = step.operation;
    var lo = 2147483647i;
    var hi = (-2147483647i - 1i);
    var at = 0xffffffffu;
    var sum = 0i;
    // Striped loads keep adjacent lanes on adjacent inputs.
    for(var j = 0u; j < 8u; j++) {
        if block > (0xffffffffu / 8u) / WORKGROUP_SIZE {
            break;
        }
        let start = block * 8u * WORKGROUP_SIZE;
        if start >= step.count {
            break;
        }
        let rel = j * WORKGROUP_SIZE + ctx.index;
        if rel >= step.count - start {
            break;
        }
        let i = start + rel;
        var a: i32;
        var b: i32;
        var index = i;
        if step.first == 0u {
            a = (*values)[i];
            b = a;
        } else {
            let base = step.first + 2u * i;
            a = bitcast<i32>((*data)[base]);
            b = a;
            if op == 3u {
                b = bitcast<i32>((*data)[base + 1u]);
            }
            if op >= 4u {
                index = (*data)[base + 1u];
            }
        }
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
    let last = (max(1u, step.count) - 1u) / 8u / WORKGROUP_SIZE;
    if ctx.index == 0u && block <= last {
        (*data)[step.destination + 2u * block] = pair.x;
        (*data)[step.destination + 2u * block + 1u] = pair.y;
    }
}

/// Reduces the input in tree order. Empty sums are zero. Empty minimums
/// and maximums use the largest and smallest finite values respectively.
/// Empty arg results have index `0xffffffffu`. Ties use the lowest index.
/// Sums wrap modulo 2^32.
///
/// Compute only. Call in uniform control flow on every lane with the
/// same uniform step and unchanged builtins and context. Follow the
/// module schedule and only operation codes 0 through 5. Compile with
/// `unrestricted_pointer_parameters`. Keep `values` immutable and separate from the
/// plan-sized `data` binding. Bind one dummy input for an empty array.
/// Reserve two free ordinary scratch words per lane and 48 extra bytes
/// with subgroups. Discard all results on any scratch shortfall.
/// @family reduce
/// @variant type=u32
public fn reduce_u32(
    step: ReduceStep,
    values: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let op = step.operation;
    var lo = 4294967295u;
    var hi = 0u;
    var at = 0xffffffffu;
    var sum = 0u;
    // Striped loads keep adjacent lanes on adjacent inputs.
    for(var j = 0u; j < 8u; j++) {
        if block > (0xffffffffu / 8u) / WORKGROUP_SIZE {
            break;
        }
        let start = block * 8u * WORKGROUP_SIZE;
        if start >= step.count {
            break;
        }
        let rel = j * WORKGROUP_SIZE + ctx.index;
        if rel >= step.count - start {
            break;
        }
        let i = start + rel;
        var a: u32;
        var b: u32;
        var index = i;
        if step.first == 0u {
            a = (*values)[i];
            b = a;
        } else {
            let base = step.first + 2u * i;
            a = bitcast<u32>((*data)[base]);
            b = a;
            if op == 3u {
                b = bitcast<u32>((*data)[base + 1u]);
            }
            if op >= 4u {
                index = (*data)[base + 1u];
            }
        }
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
    let last = (max(1u, step.count) - 1u) / 8u / WORKGROUP_SIZE;
    if ctx.index == 0u && block <= last {
        (*data)[step.destination + 2u * block] = pair.x;
        (*data)[step.destination + 2u * block + 1u] = pair.y;
    }
}
