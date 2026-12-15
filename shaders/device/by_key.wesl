// Generated from src/shaders/device/by_key.wesl.j2. Do not edit.
//! Combine scalar values for adjacent equal keys. For `[2, 2, 5, 2]`,
//! the output keys are `[2, 5, 2]`. Sort first for one result per distinct key.
//! See [ReduceByKeyPlan](../tutorial/by_key.md) for bindings and examples.
//!
//! Use a 64-byte uniform for all steps. The first steps build a run
//! table using [run-length encoding](device.md#module-deviceruns).
//! The last step reduces the runs without a CPU readback. In the result
//! array, word 0 holds the run count. Use the plan's word offsets for the
//! table of starts with an end sentinel, unique columns and result pairs.
//! Only the live prefix of each column is defined.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::runs::{RunLengthStep, run_length_encode_indexed};
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::collectives::broadcast::broadcast_u32;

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

/// Parameters for one step of `ReduceByKeyPlan`.
public struct ReduceByKeyStep {
    /// Embedded run encoder and layout.
    runs: RunLengthStep,
    /// First result pair in words.
    results: u32,
    /// Sum (0), min (1), max (2), bounds (3), argmin (4) or argmax (5).
    operation: u32,
    /// Distance in runs between iterations of the same workgroup.
    stride: u32,
    /// Zero to encode runs, one for the final reduction.
    aggregate: u32,
}

/// Reduces values in `order`, grouping adjacent equal key rows. Supply
/// one index below capacity per live item. Both keys and values follow
/// that index. Arg operations break ties by the **lowest source index**,
/// independent of the order list. Each result is two u32 words, the
/// value bits then the maximum bits for bounds, the source index for
/// arg operations or zero. Empty input produces zero runs.
///
/// Intermediate sums must stay finite. Rounding depends on workgroup
/// size, backend and subgroup settings.
///
/// Compute only. All lanes call uniformly with the same uniform step,
/// original builtins and context. Bind one to four read-only key columns
/// at stride capacity, capacity scalar values and the immutable order list.
/// Pass the same live `count` at every step. It clamps to capacity.
/// Use dummy words for empty arrays, a separate `data` buffer sized by
/// the plan and `unrestricted_pointer_parameters`. Reserve two ordinary
/// scratch words per lane, 16 bytes for broadcast and 64 additional bytes of subgroup
/// storage. Discard results on scratch exhaustion.
/// @family reduce_by_key_indexed
/// @variant type=f32
public fn reduce_by_key_indexed_f32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    order: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<f32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    if step.aggregate == 0u {
        run_length_encode_indexed(step.runs, count, keys, order, data, group, groups, ctx);
        return;
    }
    let block = linear_invocation_index(group, groups, 0u, 1u);
    if block >= step.stride {
        return;
    }
    let runs = broadcast_u32(min((*data)[0], step.runs.capacity), 0u, ctx);
    let op = step.operation;
    for(var r = block; r < runs; r += step.stride) {
        let start = (*data)[step.runs.offsets + r];
        let end = (*data)[step.runs.offsets + r + 1u];
        var lo = bitcast<f32>(0x7f7fffffu);
        var hi = -bitcast<f32>(0x7f7fffffu);
        var at = 0xffffffffu;
        var sum = 0.0;
        for(var j = start + ctx.index; j < end; j += WORKGROUP_SIZE) {
            var index = j;
            if step.runs.indexed != 0u {
                index = (*order)[j];
            }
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
            (*data)[step.results + 2u * r] = pair.x;
            (*data)[step.results + 2u * r + 1u] = pair.y;
        }
    }
}

/// Reduces adjacent equal keys in input order with a direct plan.
/// The same compute, uniform participation, storage, arithmetic and
/// scratch requirements as `reduce_by_key_indexed_f32` apply,
/// with no order list. Arg operations return the first source index on ties.
/// @family reduce_by_key
/// @variant type=f32
public fn reduce_by_key_f32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<f32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    reduce_by_key_indexed_f32(step, count, keys, keys, values, data, group, groups, ctx);
}

/// Reduces values in `order`, grouping adjacent equal key rows. Supply
/// one index below capacity per live item. Both keys and values follow
/// that index. Arg operations break ties by the **lowest source index**,
/// independent of the order list. Each result is two u32 words, the
/// value bits then the maximum bits for bounds, the source index for
/// arg operations or zero. Empty input produces zero runs.
///
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes call uniformly with the same uniform step,
/// original builtins and context. Bind one to four read-only key columns
/// at stride capacity, capacity scalar values and the immutable order list.
/// Pass the same live `count` at every step. It clamps to capacity.
/// Use dummy words for empty arrays, a separate `data` buffer sized by
/// the plan and `unrestricted_pointer_parameters`. Reserve two ordinary
/// scratch words per lane, 16 bytes for broadcast and 64 additional bytes of subgroup
/// storage. Discard results on scratch exhaustion.
/// @family reduce_by_key_indexed
/// @variant type=i32
public fn reduce_by_key_indexed_i32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    order: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<i32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    if step.aggregate == 0u {
        run_length_encode_indexed(step.runs, count, keys, order, data, group, groups, ctx);
        return;
    }
    let block = linear_invocation_index(group, groups, 0u, 1u);
    if block >= step.stride {
        return;
    }
    let runs = broadcast_u32(min((*data)[0], step.runs.capacity), 0u, ctx);
    let op = step.operation;
    for(var r = block; r < runs; r += step.stride) {
        let start = (*data)[step.runs.offsets + r];
        let end = (*data)[step.runs.offsets + r + 1u];
        var lo = 2147483647i;
        var hi = (-2147483647i - 1i);
        var at = 0xffffffffu;
        var sum = 0i;
        for(var j = start + ctx.index; j < end; j += WORKGROUP_SIZE) {
            var index = j;
            if step.runs.indexed != 0u {
                index = (*order)[j];
            }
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
            (*data)[step.results + 2u * r] = pair.x;
            (*data)[step.results + 2u * r + 1u] = pair.y;
        }
    }
}

/// Reduces adjacent equal keys in input order with a direct plan.
/// The same compute, uniform participation, storage, arithmetic and
/// scratch requirements as `reduce_by_key_indexed_i32` apply,
/// with no order list. Arg operations return the first source index on ties.
/// @family reduce_by_key
/// @variant type=i32
public fn reduce_by_key_i32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<i32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    reduce_by_key_indexed_i32(step, count, keys, keys, values, data, group, groups, ctx);
}

/// Reduces values in `order`, grouping adjacent equal key rows. Supply
/// one index below capacity per live item. Both keys and values follow
/// that index. Arg operations break ties by the **lowest source index**,
/// independent of the order list. Each result is two u32 words, the
/// value bits then the maximum bits for bounds, the source index for
/// arg operations or zero. Empty input produces zero runs.
///
/// Sums wrap modulo 2^32.
///
/// Compute only. All lanes call uniformly with the same uniform step,
/// original builtins and context. Bind one to four read-only key columns
/// at stride capacity, capacity scalar values and the immutable order list.
/// Pass the same live `count` at every step. It clamps to capacity.
/// Use dummy words for empty arrays, a separate `data` buffer sized by
/// the plan and `unrestricted_pointer_parameters`. Reserve two ordinary
/// scratch words per lane, 16 bytes for broadcast and 64 additional bytes of subgroup
/// storage. Discard results on scratch exhaustion.
/// @family reduce_by_key_indexed
/// @variant type=u32
public fn reduce_by_key_indexed_u32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    order: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    if step.aggregate == 0u {
        run_length_encode_indexed(step.runs, count, keys, order, data, group, groups, ctx);
        return;
    }
    let block = linear_invocation_index(group, groups, 0u, 1u);
    if block >= step.stride {
        return;
    }
    let runs = broadcast_u32(min((*data)[0], step.runs.capacity), 0u, ctx);
    let op = step.operation;
    for(var r = block; r < runs; r += step.stride) {
        let start = (*data)[step.runs.offsets + r];
        let end = (*data)[step.runs.offsets + r + 1u];
        var lo = 4294967295u;
        var hi = 0u;
        var at = 0xffffffffu;
        var sum = 0u;
        for(var j = start + ctx.index; j < end; j += WORKGROUP_SIZE) {
            var index = j;
            if step.runs.indexed != 0u {
                index = (*order)[j];
            }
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
            (*data)[step.results + 2u * r] = pair.x;
            (*data)[step.results + 2u * r + 1u] = pair.y;
        }
    }
}

/// Reduces adjacent equal keys in input order with a direct plan.
/// The same compute, uniform participation, storage, arithmetic and
/// scratch requirements as `reduce_by_key_indexed_u32` apply,
/// with no order list. Arg operations return the first source index on ties.
/// @family reduce_by_key
/// @variant type=u32
public fn reduce_by_key_u32(
    step: ReduceByKeyStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    values: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    reduce_by_key_indexed_u32(step, count, keys, keys, values, data, group, groups, ctx);
}
