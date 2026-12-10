// Generated from src/shaders/collectives/allocate_ordered.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::allocate::{allocate_ranges, allocate_ranges_ordered};
import nibe_gpu::collectives::scan::exclusive_scan_sum_u32;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

// Returns `n * (n - 1) / 2` modulo 2^32, the sum of `0` up to `n - 1`, without
// losing the high bit of the product. Returns `0` for `n` of `0` or `1`.
fn triangle(n: u32) -> u32 {
    if n % 2u == 0u {
        return (n / 2u) * (n - 1u);
    }
    return n * ((n - 1u) / 2u);
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_ascending_counts(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` asks for `j + 1` slots, so lane `j` starts after `1 + 2 + ... + j`.
    let lane = ctx.index;
    let range = allocate_ranges_ordered(lane + 1u, ctx);
    return vec2(range.offset == triangle(lane + 1u), range.total == triangle(WORKGROUP_SIZE + 1u));
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_compaction(ctx: WorkgroupContext) -> vec2<bool> {
    // Lanes whose index is `1` more than a multiple of three drop out; the others
    // keep one value each. A kept lane's slot is its rank among the kept lanes, and a
    // dropped lane's empty range sits where the next kept lane starts.
    let lane = ctx.index;
    let keep = lane % 3u != 1u;
    let range = allocate_ranges_ordered(select(0u, 1u, keep), ctx);
    let dropped_before = (lane + 1u) / 3u;
    return vec2(
            range.offset == lane - dropped_before,
            range.total == WORKGROUP_SIZE - (WORKGROUP_SIZE + 1u) / 3u,
        );
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_inactive_tail(ctx: WorkgroupContext) -> vec2<bool> {
    // The last three lanes are inactive. Active lanes ask for two slots each;
    // inactive lanes get empty ranges at the end.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let range = allocate_ranges_ordered(select(0u, 2u, lane < live), ctx);
    return vec2(range.offset == 2u * min(lane, live), range.total == 2u * live);
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_all_zero(ctx: WorkgroupContext) -> vec2<bool> {
    let range = allocate_ranges_ordered(0u, ctx);
    return vec2(range.offset == 0u, range.total == 0u);
}

@expects(vec4<bool>(true))
fn test_allocate_ordered_single_lane(ctx: WorkgroupContext) -> vec4<bool> {
    // Only lane `0` asks for slots: every later lane starts after them. Then only
    // the last lane asks: every lane starts at zero.
    let lane = ctx.index;
    let first = allocate_ranges_ordered(select(0u, 5u, lane == 0u), ctx);
    let last = allocate_ranges_ordered(select(0u, 9u, lane == WORKGROUP_SIZE - 1u), ctx);
    return vec4(
            first.offset == select(5u, 0u, lane == 0u),
            first.total == 5u,
            last.offset == 0u,
            last.total == 9u,
        );
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_near_u32_limit(ctx: WorkgroupContext) -> vec2<bool> {
    // Equal counts whose sum is the largest multiple of `WORKGROUP_SIZE` that fits in `u32`.
    let count = 4294967295u / WORKGROUP_SIZE;
    let range = allocate_ranges_ordered(count, ctx);
    return vec2(range.offset == ctx.index * count, range.total == count * WORKGROUP_SIZE);
}

@expects(vec2<bool>(true))
fn test_allocate_ordered_overflow_wraps(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane asks for 2^31 slots, so sums wrap modulo 2^32 to 0 or 2^31.
    let lane = ctx.index;
    let range = allocate_ranges_ordered(2147483648u, ctx);
    return vec2(
            range.offset == (lane % 2u) * 2147483648u,
            range.total == (WORKGROUP_SIZE % 2u) * 2147483648u,
        );
}

@expects(vec4<bool>(true))
fn test_allocate_ordered_back_to_back(ctx: WorkgroupContext) -> vec4<bool> {
    // Mix with the unordered allocator, a reduction and a scan sharing `ordinary scratch`,
    // then repeat with different counts.
    let lane = ctx.index;
    let first = allocate_ranges_ordered(1u, ctx);
    let unordered = allocate_ranges(1u, ctx);
    let lanes = reduce_sum_u32(1u, ctx);
    let scanned = exclusive_scan_sum_u32(2u, ctx);
    let second = allocate_ranges_ordered(3u, ctx);
    return vec4(
            (first.offset == lane) & (first.total == WORKGROUP_SIZE),
            (unordered.total == WORKGROUP_SIZE) & (lanes == WORKGROUP_SIZE),
            scanned == 2u * lane,
            (second.offset == 3u * lane) & (second.total == 3u * WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
fn test_allocate_ordered_preserves_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    // A parent keeps per-lane state in `parent_region` across two calls and reads it back
    // from the neighbouring lane each time.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[parent.first + lane] = 7u * lane + 3u;
    let first = allocate_ranges_ordered(lane, ctx);
    let first_kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[parent.first + lane] = 11u * lane + 5u;
    let second = allocate_ranges_ordered(2u, ctx);
    let second_kept = scratch[parent.first + neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    let result = vec4(
            first.offset == triangle(lane),
            first_kept,
            second.offset == 2u * lane,
            second_kept,
        );
    scratch_release(parent, ctx);
    return result;
}
