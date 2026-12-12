// Generated from src/shaders/device/raw/scan.wesl.j2. Do not edit.
//! Scan a region of a single storage array in place. Use this layout
//! when the input and workspace share a binding.
//!
//! Follow the [device scan schedule](device.md#module-devicescan).
//! Add the data base to `first` for the original level and the workspace
//! base for all other levels. Add the workspace base to every `other`.
//! Both regions must be disjoint and fit the array and `u32` indices.
//! Count offsets in elements, including for `vec2u`.
//!
//! For example, with 64 lanes, 600 counts starting at 10 and workspace
//! starting at 700, dispatch 2 groups, then 1, then 2 with these records.
//!
//! ```wesl
//! import nibe_gpu::device::raw::scan::RawScanStep;
//!
//! fn steps() -> array<RawScanStep, 3> {
//!     return array<RawScanStep, 3>(
//!         RawScanStep(600u, 10u, 701u, 0u),
//!         RawScanStep(2u, 701u, 700u, 5u),
//!         RawScanStep(600u, 10u, 701u, 2u),
//!     );
//! }
//! ```
//!
//! The final offsets or ends replace elements 10 through 609. The total
//! is at 700. Elements 701 and 702 can be reused after the last dispatch.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;

import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collectives::scan::inclusive_scan_sum_u32 as local_scan_u32;

import nibe_gpu::collectives::reduce::reduce_sum_vec2u;
import nibe_gpu::collectives::scan::inclusive_scan_sum_vec2u as local_scan_vec2u;

/// The 16-byte uniform for one dispatch. All offsets count elements.
public struct RawScanStep {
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
    params: RawScanStep,
    arena: ptr<storage, array<u32>, read_write>,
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

    if active_count == 8u {
        sum += (*arena)[origin + 0u];
        prefix_0 = sum;

        sum += (*arena)[origin + 1u];
        prefix_1 = sum;

        sum += (*arena)[origin + 2u];
        prefix_2 = sum;

        sum += (*arena)[origin + 3u];
        prefix_3 = sum;

        sum += (*arena)[origin + 4u];
        prefix_4 = sum;

        sum += (*arena)[origin + 5u];
        prefix_5 = sum;

        sum += (*arena)[origin + 6u];
        prefix_6 = sum;

        sum += (*arena)[origin + 7u];
        prefix_7 = sum;
    } else {
        if active_count > 0u {
            sum += (*arena)[origin + 0u];
            prefix_0 = sum;
        }

        if active_count > 1u {
            sum += (*arena)[origin + 1u];
            prefix_1 = sum;
        }

        if active_count > 2u {
            sum += (*arena)[origin + 2u];
            prefix_2 = sum;
        }

        if active_count > 3u {
            sum += (*arena)[origin + 3u];
            prefix_3 = sum;
        }

        if active_count > 4u {
            sum += (*arena)[origin + 4u];
            prefix_4 = sum;
        }

        if active_count > 5u {
            sum += (*arena)[origin + 5u];
            prefix_5 = sum;
        }

        if active_count > 6u {
            sum += (*arena)[origin + 6u];
            prefix_6 = sum;
        }
    }

    if phase == 0u {
        let total = reduce_sum_u32(sum, ctx);
        if ctx.index == 0u && active_count > 0u {
            (*arena)[params.other + block] = total;
        }
        return;
    }

    let through = local_scan_u32(sum, ctx);
    if phase == 1u && ctx.index == WORKGROUP_SIZE - 1u && block == 0u {
        (*arena)[params.other] = through;
    }
    var base = through - sum;
    if phase == 2u && active_count > 0u {
        base += (*arena)[params.other + block];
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

    if active_count == 8u {
        (*arena)[origin + 0u] = result_0;

        (*arena)[origin + 1u] = result_1;

        (*arena)[origin + 2u] = result_2;

        (*arena)[origin + 3u] = result_3;

        (*arena)[origin + 4u] = result_4;

        (*arena)[origin + 5u] = result_5;

        (*arena)[origin + 6u] = result_6;

        (*arena)[origin + 7u] = result_7;
    } else {
        if active_count > 0u {
            (*arena)[origin + 0u] = result_0;
        }

        if active_count > 1u {
            (*arena)[origin + 1u] = result_1;
        }

        if active_count > 2u {
            (*arena)[origin + 2u] = result_2;
        }

        if active_count > 3u {
            (*arena)[origin + 3u] = result_3;
        }

        if active_count > 4u {
            (*arena)[origin + 4u] = result_4;
        }

        if active_count > 5u {
            (*arena)[origin + 5u] = result_5;
        }

        if active_count > 6u {
            (*arena)[origin + 6u] = result_6;
        }
    }
}

/// Runs one step of an exclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs before that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`RawScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep the input and workspace disjoint in `arena` until completion.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family exclusive_scan_sum
/// @variant type=u32
public fn exclusive_scan_sum_u32(
    params: RawScanStep,
    arena: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_u32(params, arena, group, groups, ctx, false);
}

/// Runs one step of an inclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs through that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`RawScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep the input and workspace disjoint in `arena` until completion.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family inclusive_scan_sum
/// @variant type=u32
public fn inclusive_scan_sum_u32(
    params: RawScanStep,
    arena: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_u32(params, arena, group, groups, ctx, true);
}

fn scan_step_vec2u(
    params: RawScanStep,
    arena: ptr<storage, array<vec2u>, read_write>,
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

    if active_count == 8u {
        sum += (*arena)[origin + 0u];
        prefix_0 = sum;

        sum += (*arena)[origin + 1u];
        prefix_1 = sum;

        sum += (*arena)[origin + 2u];
        prefix_2 = sum;

        sum += (*arena)[origin + 3u];
        prefix_3 = sum;

        sum += (*arena)[origin + 4u];
        prefix_4 = sum;

        sum += (*arena)[origin + 5u];
        prefix_5 = sum;

        sum += (*arena)[origin + 6u];
        prefix_6 = sum;

        sum += (*arena)[origin + 7u];
        prefix_7 = sum;
    } else {
        if active_count > 0u {
            sum += (*arena)[origin + 0u];
            prefix_0 = sum;
        }

        if active_count > 1u {
            sum += (*arena)[origin + 1u];
            prefix_1 = sum;
        }

        if active_count > 2u {
            sum += (*arena)[origin + 2u];
            prefix_2 = sum;
        }

        if active_count > 3u {
            sum += (*arena)[origin + 3u];
            prefix_3 = sum;
        }

        if active_count > 4u {
            sum += (*arena)[origin + 4u];
            prefix_4 = sum;
        }

        if active_count > 5u {
            sum += (*arena)[origin + 5u];
            prefix_5 = sum;
        }

        if active_count > 6u {
            sum += (*arena)[origin + 6u];
            prefix_6 = sum;
        }
    }

    if phase == 0u {
        let total = reduce_sum_vec2u(sum, ctx);
        if ctx.index == 0u && active_count > 0u {
            (*arena)[params.other + block] = total;
        }
        return;
    }

    let through = local_scan_vec2u(sum, ctx);
    if phase == 1u && ctx.index == WORKGROUP_SIZE - 1u && block == 0u {
        (*arena)[params.other] = through;
    }
    var base = through - sum;
    if phase == 2u && active_count > 0u {
        base += (*arena)[params.other + block];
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

    if active_count == 8u {
        (*arena)[origin + 0u] = result_0;

        (*arena)[origin + 1u] = result_1;

        (*arena)[origin + 2u] = result_2;

        (*arena)[origin + 3u] = result_3;

        (*arena)[origin + 4u] = result_4;

        (*arena)[origin + 5u] = result_5;

        (*arena)[origin + 6u] = result_6;

        (*arena)[origin + 7u] = result_7;
    } else {
        if active_count > 0u {
            (*arena)[origin + 0u] = result_0;
        }

        if active_count > 1u {
            (*arena)[origin + 1u] = result_1;
        }

        if active_count > 2u {
            (*arena)[origin + 2u] = result_2;
        }

        if active_count > 3u {
            (*arena)[origin + 3u] = result_3;
        }

        if active_count > 4u {
            (*arena)[origin + 4u] = result_4;
        }

        if active_count > 5u {
            (*arena)[origin + 5u] = result_5;
        }

        if active_count > 6u {
            (*arena)[origin + 6u] = result_6;
        }
    }
}

/// Runs one step of an exclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs before that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`RawScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep the input and workspace disjoint in `arena` until completion.
/// Requires 4 × `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family exclusive_scan_sum
/// @variant type=vec2u
public fn exclusive_scan_sum_vec2u(
    params: RawScanStep,
    arena: ptr<storage, array<vec2u>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_vec2u(params, arena, group, groups, ctx, false);
}

/// Runs one step of an inclusive device-wide prefix sum in place.
/// The final value at each index sums the inputs through that index.
/// Sums wrap modulo 2^32, independently per component.
///
/// Compute only. Follow the module's dispatch schedule with uniform
/// [`RawScanStep`] parameters. Pass `workgroup_id`, `num_workgroups`
/// and the entry point's `ctx` unchanged. Every lane must call in
/// workgroup-uniform control flow, including lanes beyond `count`.
///
/// Keep the input and workspace disjoint in `arena` until completion.
/// Requires 4 × `WORKGROUP_SIZE` free ordinary scratch words.
/// With `subgroups`, three shared variables also count toward the
/// workgroup storage limit (48 bytes total for this specialization).
/// Exhaustion records a shortfall. Discard the entire scan if any
/// workgroup reports nonzero `scratch_max_missing(ctx)`. Restore the
/// original counts before retrying because the scan writes in place.
/// @family inclusive_scan_sum
/// @variant type=vec2u
public fn inclusive_scan_sum_vec2u(
    params: RawScanStep,
    arena: ptr<storage, array<vec2u>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    scan_step_vec2u(params, arena, group, groups, ctx, true);
}
