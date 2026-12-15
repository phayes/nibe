// Generated from src/shaders/device/runs.wesl.j2. Do not edit.
//! Group adjacent equal keys, including runs that cross workgroup boundaries.
//! For `[2, 2, 5, 2]` the run keys are `[2, 5, 2]`. Sort first to
//! collect every occurrence of a key into one run.
//!
//! Use [RunLengthPlan](../tutorial/runs.md) in Rust or TypeScript.
//! Input columns and optional unique columns have stride `capacity`.
//! The output is one word array. Word zero holds the number of runs.
//! Read the live offsets including the end sentinel, then the optional
//! lengths and keys at the plan's word offsets. With IDs enabled,
//! words 1 through the live input length map positions to zero-based runs.
//!
//! Dispatch in plan order with a 48-byte uniform. Phase 1 marks starts
//! at word 1. Phase 0 performs a raw inclusive scan there with temporary
//! storage starting at `capacity + 1`. Phase 2 writes offsets and keys.
//! Phase 3 converts the scan to IDs and differences offsets into lengths.
//! The last phase is optional when neither output is needed.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::raw::scan::{RawScanStep, inclusive_scan_sum_u32};
import nibe_gpu::dispatch::linear_invocation_index;

/// One uniform in a `RunLengthPlan`. All positions count u32 words.
public struct RunLengthStep {
    /// Embedded raw record, used only in phase zero.
    scan: RawScanStep,
    /// Upper bound on input length and stride of each key column.
    capacity: u32,
    /// Number of full u32 columns, from one to four.
    columns: u32,
    /// One to read keys through the index list, zero for direct input.
    indexed: u32,
    /// Scan (0), mark (1), scatter (2) or finish (3).
    phase: u32,
    /// First of capacity + 1 run offsets.
    offsets: u32,
    /// Unique columns start here, or zero to omit them.
    unique: u32,
    /// Lengths start here, or zero to omit them.
    lengths: u32,
    /// One to return zero-based IDs at word 1.
    ids: u32,
}

fn row(step: RunLengthStep, order: ptr<storage, array<u32>, read>, i: u32) -> u32 {
    if step.indexed != 0u {
        return (*order)[i];
    }
    return i;
}

/// Encodes adjacent equal rows of `keys`. Pass the live input `count`
/// or the plan capacity. Larger counts clamp to capacity. An empty
/// prefix writes zero runs and a single zero offset. Run IDs refer to
/// positions in traversal order, including when `order` is a permutation.
///
/// Compute only. All lanes call in uniform control flow with the same
/// uniform `step`, immutable count and inputs, and unchanged entry-point
/// builtins and context. Supply `capacity * columns` key words. When
/// indexed, supply one index below capacity per live position. Otherwise
/// use [`run_length_encode`] directly. Bind a disjoint read-write
/// `data` array of `RunLengthPlan` workspace size. No clearing is needed.
/// Bind at least one key word for empty inputs. Even an empty plan needs
/// three data words. Ignore temporary words beyond the live ID prefix.
/// Use a compiler with `unrestricted_pointer_parameters`.
/// Reserve `WORKGROUP_SIZE` ordinary scratch words and the scan's subgroup
/// storage. Discard the result if any group reports scratch exhaustion.
public fn run_length_encode_indexed(
    step: RunLengthStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    order: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    if step.phase == 0u {
        inclusive_scan_sum_u32(step.scan, data, group, groups, ctx);
        return;
    }
    let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    if i >= max(1u, step.capacity) {
        return;
    }
    let n = min(step.capacity, count);
    if step.phase == 1u {
        if i >= step.capacity {
            return;
        }
        var head = i == 0u && n != 0u;
        if i > 0u && i < n {
            let a = row(step, order, i - 1u);
            let b = row(step, order, i);
            for(var k = 0u; k < step.columns; k++) {
                let base = k * step.capacity;
                head = head || (*keys)[base + a] != (*keys)[base + b];
            }
        }
        (*data)[1u + i] = u32(head);
        return;
    }
    let runs = min(n, (*data)[1u + step.capacity]);
    if step.phase == 2u {
        if i == 0u {
            (*data)[0] = runs;
            (*data)[step.offsets + runs] = n;
        }
        if i >= n {
            return;
        }
        let id = (*data)[1u + i] - 1u;
        if id >= runs || (i > 0u && (*data)[i] != id) {
            return;
        }
        (*data)[step.offsets + id] = i;
        if step.unique != 0u {
            let source = row(step, order, i);
            for(var k = 0u; k < step.columns; k++) {
                let base = k * step.capacity;
                (*data)[step.unique + base + id] = (*keys)[base + source];
            }
        }
    } else {
        if step.ids != 0u && i < n {
            (*data)[1u + i] -= 1u;
        }
        if step.lengths != 0u && i < runs {
            let a = step.offsets + i;
            (*data)[step.lengths + i] = (*data)[a + 1u] - (*data)[a];
        }
    }
}

/// Encodes adjacent equal keys in input order. Use a non-indexed plan.
/// For a permutation use [`run_length_encode_indexed`] instead.
///
/// Compute only. Follow the module schedule and the same storage, scratch
/// and uniform participation contract as `run_length_encode_indexed`.
/// All lanes call on every step. `count` clamps to capacity. Empty input
/// yields zero runs and a zero end offset.
public fn run_length_encode(
    step: RunLengthStep,
    count: u32,
    keys: ptr<storage, array<u32>, read>,
    data: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    run_length_encode_indexed(step, count, keys, keys, data, group, groups, ctx);
}
