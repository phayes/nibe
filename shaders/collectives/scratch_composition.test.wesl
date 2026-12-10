// Generated from src/shaders/collectives/scratch_composition.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import nibe_gpu::dispatch::grid_stride_next;
import workgroup::scratch::{
    SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_release
};
import nibe_gpu::collectives::reduce::reduce_sum_vec4u;
import nibe_gpu::collectives::scan::{
    exclusive_scan_sum_vec4u,
    inclusive_scan_sum_total_u32,
    inclusive_scan_sum_u32,
    inclusive_scan_sum_vec4u
};
import nibe_gpu::collectives::reduce::reduce_argmin_u32;
import nibe_gpu::collectives::segmented::{
    segmented_inclusive_scan_sum_total_u32,
    segmented_reduce_sum_u32
};
import nibe_gpu::collectives::sort::{count_sort_rank_u32, sort_rank_u32};
import workgroup::scratch::{ATOMIC_SCRATCH_SIZE, atomic_scratch_max_missing, scratch_max_missing};
import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram,
    histogram_claim,
    histogram_claim_start,
    histogram_read
};

// A parent retains a region while its child temporarily acquires another.
fn nested_sum_with_saved_state(value: u32, ctx: WorkgroupContext) -> vec2u {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + ctx.index] = 1000u + ctx.index;
    workgroupBarrier();
    let total = reduce_sum_u32(value, ctx);
    let saved = scratch[parent.first + (ctx.index + 1u) % WORKGROUP_SIZE];
    workgroupBarrier();
    let result = vec2u(total, saved);
    scratch_release(parent, ctx);
    return result;
}

@expects(true)
fn test_nested_reduction_preserves_parent_region(ctx: WorkgroupContext) -> bool {
    let first = nested_sum_with_saved_state(ctx.index, ctx);
    let second = nested_sum_with_saved_state(2u, ctx);
    let saved = 1000u + (ctx.index + 1u) % WORKGROUP_SIZE;
    return all(first == vec2u(WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u, saved))
        & all(second == vec2u(2u * WORKGROUP_SIZE, saved));
}

// N parent words plus 4N child words, for all tested sizes up to 1024.
@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_vector_collectives_borrow_after_live_parent(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(parent) {
        scratch[parent.first + ctx.index] = 701u + 3u * ctx.index;
        let n = WORKGROUP_SIZE;
        let v = vec4u(ctx.index, 2u, 3u * ctx.index + 1u, 7u);
        let sum = reduce_sum_vec4u(v, ctx);
        let count = ctx.index + 1u;
        let prefix = inclusive_scan_sum_vec4u(v, ctx);
        let sum_again = reduce_sum_vec4u(vec4u(11u, 13u, 17u, 19u), ctx);
        let triangle = n * (n - 1u) / 2u;
        let partial = count * (count - 1u) / 2u;
        result.x = all(sum == vec4u(triangle, 2u * n, 3u * triangle + n, 7u * n));
        result.y = all(prefix == vec4u(partial, 2u * count, 3u * partial + count, 7u * count));
        result.z = all(sum_again == vec4u(11u, 13u, 17u, 19u) * n);
        let next = (ctx.index + 1u) % n;
        result.w = scratch[parent.first + next] == 701u + 3u * next;
        scratch_release(parent, ctx);
    }
    return result;
}

@expects(vec4<bool>(true))
fn test_default_atomic_pool_holds_histogram_and_claims(ctx: WorkgroupContext) -> vec4<bool> {
    let bins = atomic_scratch_acquire(16u, ctx);
    let cursors = atomic_scratch_acquire(16u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(bins) && allocation_ok(cursors) {
        let digit = ctx.index % 16u;
        let h = RawWorkgroupHistogram(bins.first, 16u);
        let counted = histogram(&atomic_scratch, h, digit, digit, ctx);
        histogram_claim_start(&atomic_scratch, h, cursors.first, ctx);
        let slot = histogram_claim(&atomic_scratch, h, cursors.first, digit);
        // Keep atomic data live across an ordinary-pool collective. Cursor totals
        // detect missing claims without relying on lane ordering.
        let counts = (WORKGROUP_SIZE - digit + 15u) / 16u;
        let total = reduce_sum_u32(1u, ctx);
        workgroupBarrier();
        let kept = histogram_read(&atomic_scratch, h, digit);
        result.x = bins.first == 0u && cursors.first == 16u;
        result.y = counted.count == counts && kept.count == counts && kept.start == counted.start;
        result.z = slot >= counted.start && slot < counted.start + counts;
        result.w = atomicLoad(&atomic_scratch[cursors.first + digit]) == counts
            && total == WORKGROUP_SIZE;
        atomic_scratch_release(cursors, ctx);
        atomic_scratch_release(bins, ctx);
    }
    return result;
}

// Exercise dispatch/collective composition; a parameter named index in the
// dispatch helper can trigger Naga's MSL workgroup-init name collision.
@expects(true)
fn test_grid_stride_composes_with_scratch_collective(ctx: WorkgroupContext) -> bool {
    let next = grid_stride_next(ctx.index, WORKGROUP_SIZE, 2u * WORKGROUP_SIZE);
    let total = reduce_sum_u32(next, ctx);
    return total == WORKGROUP_SIZE * (3u * WORKGROUP_SIZE - 1u) / 2u;
}

// With almost no scratch, every collective records its own shortfall and
// leaves the caller's live region untouched.
@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 1u)
@pipeline_override(ATOMIC_SCRATCH_SIZE, 3u)
fn test_exhausted_collectives_preserve_parent_and_report_independently(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    let parent = scratch_acquire(1u, ctx);
    var result = vec4<bool>(false);
    if allocation_ok(parent) {
        if ctx.index == 0u {
            scratch[parent.first] = 173u;
        }
        // Keep the results unused: on exhaustion only the report is meaningful.
        let sum = reduce_sum_u32(1u, ctx);
        let scan = inclusive_scan_sum_u32(1u, ctx);
        let total = inclusive_scan_sum_total_u32(1u, ctx);
        let segment = segmented_reduce_sum_u32(1u, false, ctx);
        let segment_total = segmented_inclusive_scan_sum_total_u32(1u, false, ctx);
        let sorted = sort_rank_u32(ctx.index, ctx);
        let counted = count_sort_rank_u32(ctx.index, true, ctx);
        result.x = scratch_max_missing(ctx) == WORKGROUP_SIZE && scratch[parent.first] == 173u;
        // Argmin needs `2 * WORKGROUP_SIZE` words, or `WORKGROUP_SIZE` on its
        // subgroup path above 256 lanes, so check its shortfall on its own.
        var arg_missing = 2u * WORKGROUP_SIZE;
        @if(subgroups) {
            if WORKGROUP_SIZE > 256u {
                arg_missing = WORKGROUP_SIZE;
            }
        }
        let arg = reduce_argmin_u32(ctx.index, ctx.index, ctx);
        result.x = result.x && scratch_max_missing(ctx) == arg_missing
            && scratch[parent.first] == 173u;
        let vector_sum = reduce_sum_vec4u(vec4u(1u), ctx);
        let vector_scan = exclusive_scan_sum_vec4u(vec4u(1u), ctx);
        result.y = scratch_max_missing(ctx) == 4u * WORKGROUP_SIZE && scratch[parent.first] == 173u;
        let atomic_failed = atomic_scratch_acquire(8u, ctx);
        result.z = !allocation_ok(atomic_failed) && atomic_scratch_max_missing(ctx) == 5u;
        scratch_release(parent, ctx);
        // Failed acquisitions must not advance the top or release the parent.
        let reused = scratch_acquire(1u, ctx);
        result.w = allocation_ok(reused) && reused.first == 0u
            && scratch_max_missing(ctx) == 4u * WORKGROUP_SIZE;
        if allocation_ok(reused) {
            scratch_release(reused, ctx);
        }
    }
    return result;
}
