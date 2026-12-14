// Generated from src/shaders/device/scan.wesl.j2. Do not edit.
//! Turn counts into offsets across a whole storage array. An exclusive
//! scan replaces each count with the sum before it. An inclusive scan
//! includes the count itself. Both put the total in `workspace[0]`.
//!
//! For `[3, 0, 2, 4]`, exclusive offsets are `[0, 3, 3, 5]` and inclusive
//! ends are `[3, 3, 5, 9]`. The total is `9`.
//!
//! ### Run a scan
//!
//! Bind separate read-write arrays for data and workspace. To put both
//! regions in one array use `device::raw::scan` instead.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::device::scan::{ScanStep, exclusive_scan_sum_u32};
//!
//! @group(0) @binding(0) var<uniform> params: ScanStep;
//! @group(0) @binding(1) var<storage, read_write> counts: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> workspace: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn scan(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
//!         @builtin(num_workgroups) groups: vec3u) {
//!     exclusive_scan_sum_u32(params, &counts, &workspace, group, groups, ctx);
//! }
//! ```
//!
//! Each dispatch performs **one step**. Record all steps in order with
//! distinct uniform records and the same buffers. The [scan tutorial](../tutorial/scan.md)
//! shows how to use `ScanPlan` from `nibe_gpu` in Rust and TypeScript.
//!
//! ### Size the workspace and plan the steps
//!
//! Use `W = WORKGROUP_SIZE` of at least 1. Count elements throughout.
//! A `u32` element uses 4 bytes and a `vec2u` uses 8. Reserve element
//! zero of the workspace for the total. No initialization is needed.
//!
//! 1. Start at `first = 0` with `count` input elements. Each lane handles
//!    up to eight consecutive elements. Use flags `0` for the input and
//!    `4` for levels in the workspace.
//! 2. When a level needs more than one group, reserve `ceil(count / (8 * W))`
//!    consecutive workspace elements at `other`, starting at 1. Record a
//!    reduction with one group per reserved element. Use the new region
//!    as the next level's input and repeat.
//! 3. Scan the last level with one group, `other = 0` and 1 added to its
//!    flags. Even for empty input run this step to write zero. Bind at
//!    least one data element.
//! 4. Revisit the reductions in reverse order with the same regions and
//!    group counts, adding 2 to their flags for scan with offsets.
//!
//! Extra groups in a rectangular grid do nothing. Use the same scan
//! function for every step. Read the results in a later dispatch.
//! All element ranges must fit their bindings and `u32` indices.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;

import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collectives::scan::inclusive_scan_sum_u32 as local_scan_u32;

import nibe_gpu::collectives::reduce::reduce_sum_vec2u;
import nibe_gpu::collectives::scan::inclusive_scan_sum_vec2u as local_scan_vec2u;

/// The 16-byte uniform for one dispatch. All offsets count elements.
public struct ScanStep {
    /// Length of this level, including zero for an empty root.
    count: u32,
    /// Start of this level's data.
    first: u32,
    /// Start of block totals, block offsets or the root's total.
    other: u32,
    /// Use 0 for reduction, 1 for the root or 2 for scan with offsets.
    /// Add 4 on every level above the original data.
    flags: u32,
}

fn scan_step_u32(
    params: ScanStep,
    data: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
    inclusive: bool,
) {
    let phase = params.flags & 3u;
    let upper = (params.flags & 4u) != 0u;
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let lane = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    // A padded grid can put a lane beyond the u32 range after scaling.
    // Reject wrapped starts before using them to access either array.
    let start = lane * 8u;
    let active_count = select(
            0u,
            min(8u, params.count - start),
            lane <= 0xffffffffu / 8u && start < params.count,
        );

    // Form consecutive prefixes in registers. Only one total per lane
    // needs to participate in the workgroup collective.
    var sum = 0u;

    var prefix_0 = 0u;

    var prefix_1 = 0u;

    var prefix_2 = 0u;

    var prefix_3 = 0u;

    var prefix_4 = 0u;

    var prefix_5 = 0u;

    var prefix_6 = 0u;

    var prefix_7 = 0u;

    // Keep eight contiguous loads and stores together in the common
    // path. Per-element guards are needed only in the partial tile.
    let origin = params.first + start;

    if upper {
        if active_count == 8u {
            sum += (*workspace)[origin + 0u];
            prefix_0 = sum;

            sum += (*workspace)[origin + 1u];
            prefix_1 = sum;

            sum += (*workspace)[origin + 2u];
            prefix_2 = sum;

            sum += (*workspace)[origin + 3u];
            prefix_3 = sum;

            sum += (*workspace)[origin + 4u];
            prefix_4 = sum;

            sum += (*workspace)[origin + 5u];
            prefix_5 = sum;

            sum += (*workspace)[origin + 6u];
            prefix_6 = sum;

            sum += (*workspace)[origin + 7u];
            prefix_7 = sum;
        } else {
            if active_count > 0u {
                sum += (*workspace)[origin + 0u];
                prefix_0 = sum;
            }

            if active_count > 1u {
                sum += (*workspace)[origin + 1u];
                prefix_1 = sum;
            }

            if active_count > 2u {
                sum += (*workspace)[origin + 2u];
                prefix_2 = sum;
            }

            if active_count > 3u {
                sum += (*workspace)[origin + 3u];
                prefix_3 = sum;
            }

            if active_count > 4u {
                sum += (*workspace)[origin + 4u];
                prefix_4 = sum;
            }

            if active_count > 5u {
                sum += (*workspace)[origin + 5u];
                prefix_5 = sum;
            }

            if active_count > 6u {
                sum += (*workspace)[origin + 6u];
                prefix_6 = sum;
            }
        }
    } else {
        if active_count == 8u {
            sum += (*data)[origin + 0u];
            prefix_0 = sum;

            sum += (*data)[origin + 1u];
            prefix_1 = sum;

            sum += (*data)[origin + 2u];
            prefix_2 = sum;

            sum += (*data)[origin + 3u];
            prefix_3 = sum;

            sum += (*data)[origin + 4u];
            prefix_4 = sum;

            sum += (*data)[origin + 5u];
            prefix_5 = sum;

            sum += (*data)[origin + 6u];
            prefix_6 = sum;

            sum += (*data)[origin + 7u];
            prefix_7 = sum;
        } else {
            if active_count > 0u {
                sum += (*data)[origin + 0u];
                prefix_0 = sum;
            }

            if active_count > 1u {
                sum += (*data)[origin + 1u];
                prefix_1 = sum;
            }

            if active_count > 2u {
                sum += (*data)[origin + 2u];
                prefix_2 = sum;
            }

            if active_count > 3u {
                sum += (*data)[origin + 3u];
                prefix_3 = sum;
            }

            if active_count > 4u {
                sum += (*data)[origin + 4u];
                prefix_4 = sum;
            }

            if active_count > 5u {
                sum += (*data)[origin + 5u];
                prefix_5 = sum;
            }

            if active_count > 6u {
                sum += (*data)[origin + 6u];
                prefix_6 = sum;
            }
        }
    }
    if phase == 0u {
        let total = reduce_sum_u32(sum, ctx);
        if ctx.index == 0u && active_count > 0u {
            (*workspace)[params.other + block] = total;
        }
        return;
    }

    let through = local_scan_u32(sum, ctx);
    if phase == 1u && ctx.index == WORKGROUP_SIZE - 1u && block == 0u {
        (*workspace)[params.other] = through;
    }
    var base = through - sum;
    if phase == 2u && active_count > 0u {
        base += (*workspace)[params.other + block];
    }
    // Higher levels always produce exclusive offsets for the next step.
    let emit_ends = inclusive && !upper;

    let result_0 = base + select(0u, prefix_0, emit_ends);

    let result_1 = base + select(prefix_0, prefix_1, emit_ends);

    let result_2 = base + select(prefix_1, prefix_2, emit_ends);

    let result_3 = base + select(prefix_2, prefix_3, emit_ends);

    let result_4 = base + select(prefix_3, prefix_4, emit_ends);

    let result_5 = base + select(prefix_4, prefix_5, emit_ends);

    let result_6 = base + select(prefix_5, prefix_6, emit_ends);

    let result_7 = base + select(prefix_6, prefix_7, emit_ends);

    if upper {
        if active_count == 8u {
            (*workspace)[origin + 0u] = result_0;

            (*workspace)[origin + 1u] = result_1;

            (*workspace)[origin + 2u] = result_2;

            (*workspace)[origin + 3u] = result_3;

            (*workspace)[origin + 4u] = result_4;

            (*workspace)[origin + 5u] = result_5;

            (*workspace)[origin + 6u] = result_6;

            (*workspace)[origin + 7u] = result_7;
        } else {
            if active_count > 0u {
                (*workspace)[origin + 0u] = result_0;
            }

            if active_count > 1u {
                (*workspace)[origin + 1u] = result_1;
            }

            if active_count > 2u {
                (*workspace)[origin + 2u] = result_2;
            }

            if active_count > 3u {
                (*workspace)[origin + 3u] = result_3;
            }

            if active_count > 4u {
                (*workspace)[origin + 4u] = result_4;
            }

            if active_count > 5u {
                (*workspace)[origin + 5u] = result_5;
            }

            if active_count > 6u {
                (*workspace)[origin + 6u] = result_6;
            }
        }
    } else {
        if active_count == 8u {
            (*data)[origin + 0u] = result_0;

            (*data)[origin + 1u] = result_1;

            (*data)[origin + 2u] = result_2;

            (*data)[origin + 3u] = result_3;

            (*data)[origin + 4u] = result_4;

            (*data)[origin + 5u] = result_5;

            (*data)[origin + 6u] = result_6;

            (*data)[origin + 7u] = result_7;
        } else {
            if active_count > 0u {
                (*data)[origin + 0u] = result_0;
            }

            if active_count > 1u {
                (*data)[origin + 1u] = result_1;
            }

            if active_count > 2u {
                (*data)[origin + 2u] = result_2;
            }

            if active_count > 3u {
                (*data)[origin + 3u] = result_3;
            }

            if active_count > 4u {
                (*data)[origin + 4u] = result_4;
            }

            if active_count > 5u {
                (*data)[origin + 5u] = result_5;
            }

            if active_count > 6u {
                (*data)[origin + 6u] = result_6;
            }
        }
    }
}

/// Runs one step of an exclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs before that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`ScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep `data` and `workspace` in distinct bindings until completion.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family exclusive_scan_sum
/// @variant type=u32
public fn exclusive_scan_sum_u32(
    params: ScanStep,
    data: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_u32(params, data, workspace, group, groups, ctx, false);
}

/// Runs one step of an inclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs through that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`ScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep `data` and `workspace` in distinct bindings until completion.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family inclusive_scan_sum
/// @variant type=u32
public fn inclusive_scan_sum_u32(
    params: ScanStep,
    data: ptr<storage, array<u32>, read_write>,
    workspace: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_u32(params, data, workspace, group, groups, ctx, true);
}

fn scan_step_vec2u(
    params: ScanStep,
    data: ptr<storage, array<vec2u>, read_write>,
    workspace: ptr<storage, array<vec2u>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
    inclusive: bool,
) {
    let phase = params.flags & 3u;
    let upper = (params.flags & 4u) != 0u;
    let block = linear_invocation_index(group, groups, 0u, 1u);
    let lane = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    // A padded grid can put a lane beyond the u32 range after scaling.
    // Reject wrapped starts before using them to access either array.
    let start = lane * 8u;
    let active_count = select(
            0u,
            min(8u, params.count - start),
            lane <= 0xffffffffu / 8u && start < params.count,
        );

    // Form consecutive prefixes in registers. Only one total per lane
    // needs to participate in the workgroup collective.
    var sum = vec2u(0u);

    var prefix_0 = vec2u(0u);

    var prefix_1 = vec2u(0u);

    var prefix_2 = vec2u(0u);

    var prefix_3 = vec2u(0u);

    var prefix_4 = vec2u(0u);

    var prefix_5 = vec2u(0u);

    var prefix_6 = vec2u(0u);

    var prefix_7 = vec2u(0u);

    // Keep eight contiguous loads and stores together in the common
    // path. Per-element guards are needed only in the partial tile.
    let origin = params.first + start;

    if upper {
        if active_count == 8u {
            sum += (*workspace)[origin + 0u];
            prefix_0 = sum;

            sum += (*workspace)[origin + 1u];
            prefix_1 = sum;

            sum += (*workspace)[origin + 2u];
            prefix_2 = sum;

            sum += (*workspace)[origin + 3u];
            prefix_3 = sum;

            sum += (*workspace)[origin + 4u];
            prefix_4 = sum;

            sum += (*workspace)[origin + 5u];
            prefix_5 = sum;

            sum += (*workspace)[origin + 6u];
            prefix_6 = sum;

            sum += (*workspace)[origin + 7u];
            prefix_7 = sum;
        } else {
            if active_count > 0u {
                sum += (*workspace)[origin + 0u];
                prefix_0 = sum;
            }

            if active_count > 1u {
                sum += (*workspace)[origin + 1u];
                prefix_1 = sum;
            }

            if active_count > 2u {
                sum += (*workspace)[origin + 2u];
                prefix_2 = sum;
            }

            if active_count > 3u {
                sum += (*workspace)[origin + 3u];
                prefix_3 = sum;
            }

            if active_count > 4u {
                sum += (*workspace)[origin + 4u];
                prefix_4 = sum;
            }

            if active_count > 5u {
                sum += (*workspace)[origin + 5u];
                prefix_5 = sum;
            }

            if active_count > 6u {
                sum += (*workspace)[origin + 6u];
                prefix_6 = sum;
            }
        }
    } else {
        if active_count == 8u {
            sum += (*data)[origin + 0u];
            prefix_0 = sum;

            sum += (*data)[origin + 1u];
            prefix_1 = sum;

            sum += (*data)[origin + 2u];
            prefix_2 = sum;

            sum += (*data)[origin + 3u];
            prefix_3 = sum;

            sum += (*data)[origin + 4u];
            prefix_4 = sum;

            sum += (*data)[origin + 5u];
            prefix_5 = sum;

            sum += (*data)[origin + 6u];
            prefix_6 = sum;

            sum += (*data)[origin + 7u];
            prefix_7 = sum;
        } else {
            if active_count > 0u {
                sum += (*data)[origin + 0u];
                prefix_0 = sum;
            }

            if active_count > 1u {
                sum += (*data)[origin + 1u];
                prefix_1 = sum;
            }

            if active_count > 2u {
                sum += (*data)[origin + 2u];
                prefix_2 = sum;
            }

            if active_count > 3u {
                sum += (*data)[origin + 3u];
                prefix_3 = sum;
            }

            if active_count > 4u {
                sum += (*data)[origin + 4u];
                prefix_4 = sum;
            }

            if active_count > 5u {
                sum += (*data)[origin + 5u];
                prefix_5 = sum;
            }

            if active_count > 6u {
                sum += (*data)[origin + 6u];
                prefix_6 = sum;
            }
        }
    }
    if phase == 0u {
        let total = reduce_sum_vec2u(sum, ctx);
        if ctx.index == 0u && active_count > 0u {
            (*workspace)[params.other + block] = total;
        }
        return;
    }

    let through = local_scan_vec2u(sum, ctx);
    if phase == 1u && ctx.index == WORKGROUP_SIZE - 1u && block == 0u {
        (*workspace)[params.other] = through;
    }
    var base = through - sum;
    if phase == 2u && active_count > 0u {
        base += (*workspace)[params.other + block];
    }
    // Higher levels always produce exclusive offsets for the next step.
    let emit_ends = inclusive && !upper;

    let result_0 = base + select(vec2u(0u), prefix_0, emit_ends);

    let result_1 = base + select(prefix_0, prefix_1, emit_ends);

    let result_2 = base + select(prefix_1, prefix_2, emit_ends);

    let result_3 = base + select(prefix_2, prefix_3, emit_ends);

    let result_4 = base + select(prefix_3, prefix_4, emit_ends);

    let result_5 = base + select(prefix_4, prefix_5, emit_ends);

    let result_6 = base + select(prefix_5, prefix_6, emit_ends);

    let result_7 = base + select(prefix_6, prefix_7, emit_ends);

    if upper {
        if active_count == 8u {
            (*workspace)[origin + 0u] = result_0;

            (*workspace)[origin + 1u] = result_1;

            (*workspace)[origin + 2u] = result_2;

            (*workspace)[origin + 3u] = result_3;

            (*workspace)[origin + 4u] = result_4;

            (*workspace)[origin + 5u] = result_5;

            (*workspace)[origin + 6u] = result_6;

            (*workspace)[origin + 7u] = result_7;
        } else {
            if active_count > 0u {
                (*workspace)[origin + 0u] = result_0;
            }

            if active_count > 1u {
                (*workspace)[origin + 1u] = result_1;
            }

            if active_count > 2u {
                (*workspace)[origin + 2u] = result_2;
            }

            if active_count > 3u {
                (*workspace)[origin + 3u] = result_3;
            }

            if active_count > 4u {
                (*workspace)[origin + 4u] = result_4;
            }

            if active_count > 5u {
                (*workspace)[origin + 5u] = result_5;
            }

            if active_count > 6u {
                (*workspace)[origin + 6u] = result_6;
            }
        }
    } else {
        if active_count == 8u {
            (*data)[origin + 0u] = result_0;

            (*data)[origin + 1u] = result_1;

            (*data)[origin + 2u] = result_2;

            (*data)[origin + 3u] = result_3;

            (*data)[origin + 4u] = result_4;

            (*data)[origin + 5u] = result_5;

            (*data)[origin + 6u] = result_6;

            (*data)[origin + 7u] = result_7;
        } else {
            if active_count > 0u {
                (*data)[origin + 0u] = result_0;
            }

            if active_count > 1u {
                (*data)[origin + 1u] = result_1;
            }

            if active_count > 2u {
                (*data)[origin + 2u] = result_2;
            }

            if active_count > 3u {
                (*data)[origin + 3u] = result_3;
            }

            if active_count > 4u {
                (*data)[origin + 4u] = result_4;
            }

            if active_count > 5u {
                (*data)[origin + 5u] = result_5;
            }

            if active_count > 6u {
                (*data)[origin + 6u] = result_6;
            }
        }
    }
}

/// Runs one step of an exclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs before that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`ScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep `data` and `workspace` in distinct bindings until completion.
/// Requires 4 × `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family exclusive_scan_sum
/// @variant type=vec2u
public fn exclusive_scan_sum_vec2u(
    params: ScanStep,
    data: ptr<storage, array<vec2u>, read_write>,
    workspace: ptr<storage, array<vec2u>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_vec2u(params, data, workspace, group, groups, ctx, false);
}

/// Runs one step of an inclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs through that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`ScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep `data` and `workspace` in distinct bindings until completion.
/// Requires 4 × `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family inclusive_scan_sum
/// @variant type=vec2u
public fn inclusive_scan_sum_vec2u(
    params: ScanStep,
    data: ptr<storage, array<vec2u>, read_write>,
    workspace: ptr<storage, array<vec2u>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_vec2u(params, data, workspace, group, groups, ctx, true);
}
