// Generated from src/shaders/collectives/sort.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::allocate::allocate_ranges_ordered;
import nibe_gpu::collectives::raw::histogram::{RawWorkgroupHistogram, histogram};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::scan::exclusive_scan_sum_u32;
import nibe_gpu::collectives::sort::bucket_rank;
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collectives::sort::sort_segment_u32;
import workgroup::scratch::{SCRATCH_SIZE, scratch_max_missing};
import workgroup::arena::allocation_ok;

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

// The histogram that the `bucket_rank_16` tests count their buckets in.
fn bucket_rank_16_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 16u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_lane_modulo_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `j % n` for `n` buckets. Bucket `k` holds every full round
    // of `n` lanes, plus one more if `k` is below the remainder, and lane `j` is the
    // `j / n`-th lane in its bucket.
    let lane = ctx.index;
    let key = lane % 16u;
    let rounds = WORKGROUP_SIZE / 16u;
    let rest = WORKGROUP_SIZE % 16u;
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), key, ctx);
    return vec2(placed.start == key * rounds + min(key, rest), placed.rank == lane / 16u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_descending_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `last - j % n`, so the lowest lanes take the highest buckets.
    let lane = ctx.index;
    let key = 15u - lane % 16u;
    let rounds = WORKGROUP_SIZE / 16u;
    let rest = WORKGROUP_SIZE % 16u;
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), key, ctx);
    // Bucket `k` is filled by the lanes whose remainder is `last - k`.
    var start = 0u;
    for(var k = 0u; k < key; k++) {
        start += rounds + select(0u, 1u, 15u - k < rest);
    }
    return vec2(placed.start == start, placed.rank == lane / 16u);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_equal_keys_keep_lane_order(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bucket `0`, then the last bucket.
    let lane = ctx.index;
    let low = bucket_rank(&pool, bucket_rank_16_histogram(), 0u, ctx);
    let high = bucket_rank(&pool, bucket_rank_16_histogram(), 15u, ctx);
    return vec4(low.start == 0u, low.rank == lane, high.start == 0u, high.rank == lane);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_parity(ctx: WorkgroupContext) -> vec2<bool> {
    // Even lanes pass key `0` and odd lanes key `1`: evens come first, each group
    // in lane order. With one bucket, key `1` is in the overflow bucket instead.
    let lane = ctx.index;
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), lane % 2u, ctx);
    let evens = (WORKGROUP_SIZE + 1u) / 2u;
    return vec2(placed.start == select(0u, evens, lane % 2u == 1u), placed.rank == lane / 2u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_overflow_keys_share_one_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Every third lane from lane `1` passes a key past the last bucket, alternating
    // between `2n + 3` and the largest `u32`. They form one overflow bucket in lane
    // order, after the other lanes, which pass key `0`.
    let lane = ctx.index;
    let overflow = lane % 3u == 1u;
    let big = select(2u * 16u + 3u, 4294967295u, (lane / 3u) % 2u == 1u);
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), select(0u, big, overflow), ctx);
    let overflow_before = (lane + 1u) / 3u;
    let regular_total = WORKGROUP_SIZE - (WORKGROUP_SIZE + 1u) / 3u;
    let start = select(0u, regular_total, overflow);
    let rank = select(lane - overflow_before, overflow_before, overflow);
    return vec2(placed.start == start, placed.rank == rank);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_overflow_after_last_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `0` passes key `n`, just past the last bucket; every other lane passes the
    // last bucket. Lane `0` ranks after all of them.
    let lane = ctx.index;
    let first = lane == 0u;
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), select(15u, 16u, first), ctx);
    return vec2(
            placed.start == select(0u, WORKGROUP_SIZE - 1u, first),
            placed.rank == select(lane - 1u, 0u, first),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_all_overflow(ctx: WorkgroupContext) -> vec2<bool> {
    let placed = bucket_rank(&pool, bucket_rank_16_histogram(), 4294967295u, ctx);
    return vec2(placed.start == 0u, placed.rank == ctx.index);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_bucket_rank_16_preserves_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    // A parent keeps per-lane state in `parent_region` and `parent_pairs` across two calls
    // and reads it back from the neighbouring lane each time.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[parent.first + lane] = 7u * lane + 3u;
    {
        let pair = vec2u(5u * lane + 1u, 9u * lane + 2u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let first = bucket_rank(&pool, bucket_rank_16_histogram(), lane % 2u, ctx);
    let first_kept = (scratch[parent.first + neighbour] == 7u * neighbour + 3u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(5u * neighbour + 1u, 9u * neighbour + 2u),
        );
    workgroupBarrier();
    scratch[parent.first + lane] = 11u * lane + 5u;
    {
        let pair = vec2u(13u * lane + 4u, 3u * lane + 8u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let second = bucket_rank(&pool, bucket_rank_16_histogram(), 0u, ctx);
    let second_kept = (scratch[parent.first + neighbour] == 11u * neighbour + 5u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(13u * neighbour + 4u, 3u * neighbour + 8u),
        );
    workgroupBarrier();
    let result = vec4(first.rank == lane / 2u, first_kept, second.rank == lane, second_kept);
    scratch_release(parent, ctx);
    return result;
}

// The histogram that the `bucket_rank_257` tests count their buckets in.
fn bucket_rank_257_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(5u, 257u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_lane_modulo_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `j % n` for `n` buckets. Bucket `k` holds every full round
    // of `n` lanes, plus one more if `k` is below the remainder, and lane `j` is the
    // `j / n`-th lane in its bucket.
    let lane = ctx.index;
    let key = lane % 257u;
    let rounds = WORKGROUP_SIZE / 257u;
    let rest = WORKGROUP_SIZE % 257u;
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), key, ctx);
    return vec2(placed.start == key * rounds + min(key, rest), placed.rank == lane / 257u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_descending_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `last - j % n`, so the lowest lanes take the highest buckets.
    let lane = ctx.index;
    let key = 256u - lane % 257u;
    let rounds = WORKGROUP_SIZE / 257u;
    let rest = WORKGROUP_SIZE % 257u;
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), key, ctx);
    // Bucket `k` is filled by the lanes whose remainder is `last - k`.
    var start = 0u;
    for(var k = 0u; k < key; k++) {
        start += rounds + select(0u, 1u, 256u - k < rest);
    }
    return vec2(placed.start == start, placed.rank == lane / 257u);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_equal_keys_keep_lane_order(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bucket `0`, then the last bucket.
    let lane = ctx.index;
    let low = bucket_rank(&pool, bucket_rank_257_histogram(), 0u, ctx);
    let high = bucket_rank(&pool, bucket_rank_257_histogram(), 256u, ctx);
    return vec4(low.start == 0u, low.rank == lane, high.start == 0u, high.rank == lane);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_parity(ctx: WorkgroupContext) -> vec2<bool> {
    // Even lanes pass key `0` and odd lanes key `1`: evens come first, each group
    // in lane order. With one bucket, key `1` is in the overflow bucket instead.
    let lane = ctx.index;
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), lane % 2u, ctx);
    let evens = (WORKGROUP_SIZE + 1u) / 2u;
    return vec2(placed.start == select(0u, evens, lane % 2u == 1u), placed.rank == lane / 2u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_overflow_keys_share_one_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Every third lane from lane `1` passes a key past the last bucket, alternating
    // between `2n + 3` and the largest `u32`. They form one overflow bucket in lane
    // order, after the other lanes, which pass key `0`.
    let lane = ctx.index;
    let overflow = lane % 3u == 1u;
    let big = select(2u * 257u + 3u, 4294967295u, (lane / 3u) % 2u == 1u);
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), select(0u, big, overflow), ctx);
    let overflow_before = (lane + 1u) / 3u;
    let regular_total = WORKGROUP_SIZE - (WORKGROUP_SIZE + 1u) / 3u;
    let start = select(0u, regular_total, overflow);
    let rank = select(lane - overflow_before, overflow_before, overflow);
    return vec2(placed.start == start, placed.rank == rank);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_overflow_after_last_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `0` passes key `n`, just past the last bucket; every other lane passes the
    // last bucket. Lane `0` ranks after all of them.
    let lane = ctx.index;
    let first = lane == 0u;
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), select(256u, 257u, first), ctx);
    return vec2(
            placed.start == select(0u, WORKGROUP_SIZE - 1u, first),
            placed.rank == select(lane - 1u, 0u, first),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_all_overflow(ctx: WorkgroupContext) -> vec2<bool> {
    let placed = bucket_rank(&pool, bucket_rank_257_histogram(), 4294967295u, ctx);
    return vec2(placed.start == 0u, placed.rank == ctx.index);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_bucket_rank_257_preserves_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    // A parent keeps per-lane state in `parent_region` and `parent_pairs` across two calls
    // and reads it back from the neighbouring lane each time.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[parent.first + lane] = 7u * lane + 3u;
    {
        let pair = vec2u(5u * lane + 1u, 9u * lane + 2u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let first = bucket_rank(&pool, bucket_rank_257_histogram(), lane % 2u, ctx);
    let first_kept = (scratch[parent.first + neighbour] == 7u * neighbour + 3u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(5u * neighbour + 1u, 9u * neighbour + 2u),
        );
    workgroupBarrier();
    scratch[parent.first + lane] = 11u * lane + 5u;
    {
        let pair = vec2u(13u * lane + 4u, 3u * lane + 8u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let second = bucket_rank(&pool, bucket_rank_257_histogram(), 0u, ctx);
    let second_kept = (scratch[parent.first + neighbour] == 11u * neighbour + 5u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(13u * neighbour + 4u, 3u * neighbour + 8u),
        );
    workgroupBarrier();
    let result = vec4(first.rank == lane / 2u, first_kept, second.rank == lane, second_kept);
    scratch_release(parent, ctx);
    return result;
}

// The histogram that the `bucket_rank_1` tests count their buckets in.
fn bucket_rank_1_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 1u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_lane_modulo_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `j % n` for `n` buckets. Bucket `k` holds every full round
    // of `n` lanes, plus one more if `k` is below the remainder, and lane `j` is the
    // `j / n`-th lane in its bucket.
    let lane = ctx.index;
    let key = lane % 1u;
    let rounds = WORKGROUP_SIZE / 1u;
    let rest = WORKGROUP_SIZE % 1u;
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), key, ctx);
    return vec2(placed.start == key * rounds + min(key, rest), placed.rank == lane / 1u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_descending_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `last - j % n`, so the lowest lanes take the highest buckets.
    let lane = ctx.index;
    let key = 0u - lane % 1u;
    let rounds = WORKGROUP_SIZE / 1u;
    let rest = WORKGROUP_SIZE % 1u;
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), key, ctx);
    // Bucket `k` is filled by the lanes whose remainder is `last - k`.
    var start = 0u;
    for(var k = 0u; k < key; k++) {
        start += rounds + select(0u, 1u, 0u - k < rest);
    }
    return vec2(placed.start == start, placed.rank == lane / 1u);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_equal_keys_keep_lane_order(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bucket `0`, then the last bucket.
    let lane = ctx.index;
    let low = bucket_rank(&pool, bucket_rank_1_histogram(), 0u, ctx);
    let high = bucket_rank(&pool, bucket_rank_1_histogram(), 0u, ctx);
    return vec4(low.start == 0u, low.rank == lane, high.start == 0u, high.rank == lane);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_parity(ctx: WorkgroupContext) -> vec2<bool> {
    // Even lanes pass key `0` and odd lanes key `1`: evens come first, each group
    // in lane order. With one bucket, key `1` is in the overflow bucket instead.
    let lane = ctx.index;
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), lane % 2u, ctx);
    let evens = (WORKGROUP_SIZE + 1u) / 2u;
    return vec2(placed.start == select(0u, evens, lane % 2u == 1u), placed.rank == lane / 2u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_overflow_keys_share_one_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Every third lane from lane `1` passes a key past the last bucket, alternating
    // between `2n + 3` and the largest `u32`. They form one overflow bucket in lane
    // order, after the other lanes, which pass key `0`.
    let lane = ctx.index;
    let overflow = lane % 3u == 1u;
    let big = select(2u * 1u + 3u, 4294967295u, (lane / 3u) % 2u == 1u);
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), select(0u, big, overflow), ctx);
    let overflow_before = (lane + 1u) / 3u;
    let regular_total = WORKGROUP_SIZE - (WORKGROUP_SIZE + 1u) / 3u;
    let start = select(0u, regular_total, overflow);
    let rank = select(lane - overflow_before, overflow_before, overflow);
    return vec2(placed.start == start, placed.rank == rank);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_overflow_after_last_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `0` passes key `n`, just past the last bucket; every other lane passes the
    // last bucket. Lane `0` ranks after all of them.
    let lane = ctx.index;
    let first = lane == 0u;
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), select(0u, 1u, first), ctx);
    return vec2(
            placed.start == select(0u, WORKGROUP_SIZE - 1u, first),
            placed.rank == select(lane - 1u, 0u, first),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_all_overflow(ctx: WorkgroupContext) -> vec2<bool> {
    let placed = bucket_rank(&pool, bucket_rank_1_histogram(), 4294967295u, ctx);
    return vec2(placed.start == 0u, placed.rank == ctx.index);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_bucket_rank_1_preserves_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    // A parent keeps per-lane state in `parent_region` and `parent_pairs` across two calls
    // and reads it back from the neighbouring lane each time.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[parent.first + lane] = 7u * lane + 3u;
    {
        let pair = vec2u(5u * lane + 1u, 9u * lane + 2u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let first = bucket_rank(&pool, bucket_rank_1_histogram(), lane % 2u, ctx);
    let first_kept = (scratch[parent.first + neighbour] == 7u * neighbour + 3u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(5u * neighbour + 1u, 9u * neighbour + 2u),
        );
    workgroupBarrier();
    scratch[parent.first + lane] = 11u * lane + 5u;
    {
        let pair = vec2u(13u * lane + 4u, 3u * lane + 8u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let second = bucket_rank(&pool, bucket_rank_1_histogram(), 0u, ctx);
    let second_kept = (scratch[parent.first + neighbour] == 11u * neighbour + 5u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(13u * neighbour + 4u, 3u * neighbour + 8u),
        );
    workgroupBarrier();
    let result = vec4(first.rank == lane / 2u, first_kept, second.rank == lane, second_kept);
    scratch_release(parent, ctx);
    return result;
}

// The histogram that the `bucket_rank_lanes` tests count their buckets in.
fn bucket_rank_lanes_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(3u, WORKGROUP_SIZE);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_lane_modulo_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `j % n` for `n` buckets. Bucket `k` holds every full round
    // of `n` lanes, plus one more if `k` is below the remainder, and lane `j` is the
    // `j / n`-th lane in its bucket.
    let lane = ctx.index;
    let key = lane % WORKGROUP_SIZE;
    let rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    let placed = bucket_rank(&pool, bucket_rank_lanes_histogram(), key, ctx);
    return vec2(
            placed.start == key * rounds + min(key, rest),
            placed.rank == lane / WORKGROUP_SIZE,
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_descending_buckets(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` passes key `last - j % n`, so the lowest lanes take the highest buckets.
    let lane = ctx.index;
    let key = (WORKGROUP_SIZE - 1u) - lane % WORKGROUP_SIZE;
    let rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    let placed = bucket_rank(&pool, bucket_rank_lanes_histogram(), key, ctx);
    // Bucket `k` is filled by the lanes whose remainder is `last - k`.
    var start = 0u;
    for(var k = 0u; k < key; k++) {
        start += rounds + select(0u, 1u, (WORKGROUP_SIZE - 1u) - k < rest);
    }
    return vec2(placed.start == start, placed.rank == lane / WORKGROUP_SIZE);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_equal_keys_keep_lane_order(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bucket `0`, then the last bucket.
    let lane = ctx.index;
    let low = bucket_rank(&pool, bucket_rank_lanes_histogram(), 0u, ctx);
    let high = bucket_rank(&pool, bucket_rank_lanes_histogram(), (WORKGROUP_SIZE - 1u), ctx);
    return vec4(low.start == 0u, low.rank == lane, high.start == 0u, high.rank == lane);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_parity(ctx: WorkgroupContext) -> vec2<bool> {
    // Even lanes pass key `0` and odd lanes key `1`: evens come first, each group
    // in lane order. With one bucket, key `1` is in the overflow bucket instead.
    let lane = ctx.index;
    let placed = bucket_rank(&pool, bucket_rank_lanes_histogram(), lane % 2u, ctx);
    let evens = (WORKGROUP_SIZE + 1u) / 2u;
    return vec2(placed.start == select(0u, evens, lane % 2u == 1u), placed.rank == lane / 2u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_overflow_keys_share_one_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Every third lane from lane `1` passes a key past the last bucket, alternating
    // between `2n + 3` and the largest `u32`. They form one overflow bucket in lane
    // order, after the other lanes, which pass key `0`.
    let lane = ctx.index;
    let overflow = lane % 3u == 1u;
    let big = select(2u * WORKGROUP_SIZE + 3u, 4294967295u, (lane / 3u) % 2u == 1u);
    let placed = bucket_rank(&pool, bucket_rank_lanes_histogram(), select(0u, big, overflow), ctx);
    let overflow_before = (lane + 1u) / 3u;
    let regular_total = WORKGROUP_SIZE - (WORKGROUP_SIZE + 1u) / 3u;
    let start = select(0u, regular_total, overflow);
    let rank = select(lane - overflow_before, overflow_before, overflow);
    return vec2(placed.start == start, placed.rank == rank);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_overflow_after_last_bucket(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `0` passes key `n`, just past the last bucket; every other lane passes the
    // last bucket. Lane `0` ranks after all of them.
    let lane = ctx.index;
    let first = lane == 0u;
    let placed = bucket_rank(
            &pool,
            bucket_rank_lanes_histogram(),
            select((WORKGROUP_SIZE - 1u), WORKGROUP_SIZE, first),
            ctx,
        );
    return vec2(
            placed.start == select(0u, WORKGROUP_SIZE - 1u, first),
            placed.rank == select(lane - 1u, 0u, first),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_all_overflow(ctx: WorkgroupContext) -> vec2<bool> {
    let placed = bucket_rank(&pool, bucket_rank_lanes_histogram(), 4294967295u, ctx);
    return vec2(placed.start == 0u, placed.rank == ctx.index);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_bucket_rank_lanes_preserves_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let parent = scratch_acquire(3u * WORKGROUP_SIZE, ctx);
    // A parent keeps per-lane state in `parent_region` and `parent_pairs` across two calls
    // and reads it back from the neighbouring lane each time.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[parent.first + lane] = 7u * lane + 3u;
    {
        let pair = vec2u(5u * lane + 1u, 9u * lane + 2u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let first = bucket_rank(&pool, bucket_rank_lanes_histogram(), lane % 2u, ctx);
    let first_kept = (scratch[parent.first + neighbour] == 7u * neighbour + 3u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(5u * neighbour + 1u, 9u * neighbour + 2u),
        );
    workgroupBarrier();
    scratch[parent.first + lane] = 11u * lane + 5u;
    {
        let pair = vec2u(13u * lane + 4u, 3u * lane + 8u);
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane)] = pair.x;
        scratch[parent.first + WORKGROUP_SIZE + 2u * (lane) + 1u] = pair.y;
    }
    let second = bucket_rank(&pool, bucket_rank_lanes_histogram(), 0u, ctx);
    let second_kept = (scratch[parent.first + neighbour] == 11u * neighbour + 5u) & all(
            vec2u(
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour)],
                scratch[parent.first + WORKGROUP_SIZE + 2u * (neighbour) + 1u],
            ) == vec2u(13u * neighbour + 4u, 3u * neighbour + 8u),
        );
    workgroupBarrier();
    let result = vec4(first.rank == lane / 2u, first_kept, second.rank == lane, second_kept);
    scratch_release(parent, ctx);
    return result;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1024u)
fn test_bucket_rank_back_to_back(ctx: WorkgroupContext) -> vec4<bool> {
    // Mix bucket counts and pool ranges with the histogram, allocation, scan and
    // reduction they share storage with. The 256-bucket rank reuses words of the
    // finished one-shot count.
    let lane = ctx.index;
    let small = bucket_rank(&pool, RawWorkgroupHistogram(0u, 16u), lane % 16u, ctx);
    let counted = histogram(&pool, RawWorkgroupHistogram(16u, 256u), 7u, 7u, ctx);
    let placed = allocate_ranges_ordered(2u, ctx);
    let large = bucket_rank(&pool, RawWorkgroupHistogram(20u, 256u), 255u - lane % 256u, ctx);
    let scanned = exclusive_scan_sum_u32(1u, ctx);
    let lanes = reduce_sum_u32(1u, ctx);
    let per_lane = bucket_rank(&pool, RawWorkgroupHistogram(0u, WORKGROUP_SIZE), 0u, ctx);
    return vec4(
            small.rank == lane / 16u,
            (counted.count == WORKGROUP_SIZE) & (placed.offset == 2u * lane),
            (large.rank == lane / 256u) & (scanned == lane) & (lanes == WORKGROUP_SIZE),
            (per_lane.start == 0u) & (per_lane.rank == lane),
        );
}

// `sort_segment_u32` tests. Each sorts segments of `segment_src` into
// `segment_dst`, both filled with a distinct value outside the segments, and
// checks every word of both buffers against closed-form expectations.
//
// Patterns, by number. `p` is a permutation of `0` to `n - 1`, scattered across
// the segment's runs, and `k` is a sorted position:
// - 0: keys `p`, sorted to `k`;
// - 1: keys `p / 3`, sorted to `k / 3`, so most keys have equal keys in other runs;
// - 2: keys `p` shifted so the largest is `0xffffffffu`, sorted to `k` shifted the same;
// - 3: keys `p`, with the upper half replaced by `0xffffffffu`;
// - 4: keys `(3W - i) / 2` for `n = 2W + 1`, in descending order, where `W` is
//   `WORKGROUP_SIZE`. Keys `W - 1` and `W`, the last of run 0 and the first of
//   run 1, are equal. Sorted to `(W + k) / 2`;
// - 5: every key `0xffffffffu`.

@group(1) @binding(0)
var<storage, read_write> segment_src: array<u32>;
@group(1) @binding(1)
var<storage, read_write> segment_dst: array<u32>;

// Buffer size in words: room for a `2 * 1024 + 1` segment and a `1024 + 1` segment
// at 1024 lanes, after the offsets below.
const SEGMENT_WORDS: u32 = 3200u;
const SRC_FILL: u32 = 0x5a5a5a5au;
const DST_FILL: u32 = 0xa5a5a5a5u;
const SRC_FIRST: u32 = 5u;
const DST_FIRST: u32 = 17u;
// Gap between the two segments of a test that sorts twice.
const SEGMENT_GAP: u32 = 3u;

// Returns the position-`i` key of pattern `pattern` for a segment of `n` keys.
fn segment_key(pattern: u32, i: u32, n: u32) -> u32 {
    // 1000003 is prime and so coprime with every length used, so `p` is a permutation.
    let p = (i * 1000003u) % n;
    switch pattern {
        case 0u { return p; }
        case 1u { return p / 3u; }
        case 2u { return p + (0xffffffffu - (n - 1u)); }
        case 3u { return select(p, 0xffffffffu, p >= n / 2u); }
        case 4u { return (3u * WORKGROUP_SIZE - i) / 2u; }
        default { return 0xffffffffu; }
    }
}

// Returns the key that pattern `pattern` puts at sorted position `k`.
fn segment_sorted(pattern: u32, k: u32, n: u32) -> u32 {
    switch pattern {
        case 0u { return k; }
        case 1u { return k / 3u; }
        case 2u { return k + (0xffffffffu - (n - 1u)); }
        case 3u { return select(k, 0xffffffffu, k >= n / 2u); }
        case 4u { return (WORKGROUP_SIZE + k) / 2u; }
        default { return 0xffffffffu; }
    }
}

// Writes the keys of a segment of `n` keys of `pattern` at `first` in `segment_src`.
fn fill_segment(lane: u32, first: u32, n: u32, pattern: u32) {
    for(var i = lane; i < n; i += WORKGROUP_SIZE) {
        segment_src[first + i] = segment_key(pattern, i, n);
    }
}

// Returns whether every word this lane checks in `segment_dst` holds the sorted
// segment `a` (at `DST_FIRST`), the sorted segment `b` (after `a` and a gap),
// or the fill. Lanes check words written by other lanes.
fn dst_holds(lane: u32, n_a: u32, pattern_a: u32, n_b: u32, pattern_b: u32) -> bool {
    let first_b = DST_FIRST + n_a + SEGMENT_GAP;
    var ok = true;
    for(var j = lane; j < SEGMENT_WORDS; j += WORKGROUP_SIZE) {
        var expected = DST_FILL;
        if j >= DST_FIRST && j - DST_FIRST < n_a {
            expected = segment_sorted(pattern_a, j - DST_FIRST, n_a);
        } else if j >= first_b && j - first_b < n_b {
            expected = segment_sorted(pattern_b, j - first_b, n_b);
        }
        ok &= segment_dst[j] == expected;
    }
    return ok;
}

// Returns whether every word this lane checks in `segment_src` outside the
// segments still holds the fill and, when `unread` is true, whether every word
// inside them still holds its unsorted key.
fn src_holds(lane: u32, n_a: u32, pattern_a: u32, n_b: u32, pattern_b: u32, unread: bool) -> bool {
    let first_b = SRC_FIRST + n_a + SEGMENT_GAP;
    var ok = true;
    for(var j = lane; j < SEGMENT_WORDS; j += WORKGROUP_SIZE) {
        if j >= SRC_FIRST && j - SRC_FIRST < n_a {
            ok &= !unread || segment_src[j] == segment_key(pattern_a, j - SRC_FIRST, n_a);
        } else if j >= first_b && j - first_b < n_b {
            ok &= !unread || segment_src[j] == segment_key(pattern_b, j - first_b, n_b);
        } else {
            ok &= segment_src[j] == SRC_FILL;
        }
    }
    return ok;
}

fn fill_segment_empty(lane: u32) {
    fill_segment(lane, SRC_FIRST, 0u, 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_empty)
fn test_sort_segment_u32_empty(ctx: WorkgroupContext) -> vec3<bool> {
    let n = 0u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_one_key(lane: u32) {
    fill_segment(lane, SRC_FIRST, 1u, 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_one_key)
fn test_sort_segment_u32_one_key(ctx: WorkgroupContext) -> vec3<bool> {
    let n = 1u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_one_short_of_a_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, (WORKGROUP_SIZE - 1u), 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_one_short_of_a_run)
fn test_sort_segment_u32_one_short_of_a_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (WORKGROUP_SIZE - 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_one_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, WORKGROUP_SIZE, 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_one_run)
fn test_sort_segment_u32_one_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = WORKGROUP_SIZE;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_one_past_a_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, (WORKGROUP_SIZE + 1u), 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_one_past_a_run)
fn test_sort_segment_u32_one_past_a_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_two_runs_and_one(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_two_runs_and_one)
fn test_sort_segment_u32_two_runs_and_one(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 0u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 0u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_duplicates_one_past_a_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, (WORKGROUP_SIZE + 1u), 1u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_duplicates_one_past_a_run)
fn test_sort_segment_u32_duplicates_one_past_a_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 1u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 1u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_duplicates_two_runs_and_one(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 1u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_duplicates_two_runs_and_one)
fn test_sort_segment_u32_duplicates_two_runs_and_one(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 1u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 1u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_largest_keys_one_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, WORKGROUP_SIZE, 2u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_largest_keys_one_run)
fn test_sort_segment_u32_largest_keys_one_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = WORKGROUP_SIZE;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 2u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 2u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_largest_keys_two_runs_and_one(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 2u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_largest_keys_two_runs_and_one)
fn test_sort_segment_u32_largest_keys_two_runs_and_one(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 2u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 2u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_many_max_keys_one_past_a_run(lane: u32) {
    fill_segment(lane, SRC_FIRST, (WORKGROUP_SIZE + 1u), 3u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_many_max_keys_one_past_a_run)
fn test_sort_segment_u32_many_max_keys_one_past_a_run(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 3u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 3u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_many_max_keys_two_runs_and_one(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 3u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_many_max_keys_two_runs_and_one)
fn test_sort_segment_u32_many_max_keys_two_runs_and_one(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 3u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 3u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_equal_keys_across_a_run_boundary(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 4u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_equal_keys_across_a_run_boundary)
fn test_sort_segment_u32_equal_keys_across_a_run_boundary(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 4u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 4u, 0u, 0u, false), missing == 0u);
}

fn fill_segment_every_key_max_two_runs_and_one(lane: u32) {
    fill_segment(lane, SRC_FIRST, (2u * WORKGROUP_SIZE + 1u), 5u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@setup(fill_segment_every_key_max_two_runs_and_one)
fn test_sort_segment_u32_every_key_max_two_runs_and_one(ctx: WorkgroupContext) -> vec3<bool> {
    let n = (2u * WORKGROUP_SIZE + 1u);
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n, 5u, 0u, 0u);
    let missing = scratch_max_missing(ctx);
    return vec3(sorted, src_holds(ctx.index, n, 5u, 0u, 0u, false), missing == 0u);
}

fn fill_segments_back_to_back(lane: u32) {
    let n_a = WORKGROUP_SIZE + 1u;
    fill_segment(lane, SRC_FIRST, n_a, 0u);
    fill_segment(lane, SRC_FIRST + n_a + SEGMENT_GAP, 2u * WORKGROUP_SIZE + 1u, 1u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec4<bool>(true))
@setup(fill_segments_back_to_back)
fn test_sort_segment_u32_back_to_back(ctx: WorkgroupContext) -> vec4<bool> {
    // Two sorts with a reduction between them, so the second reuses the scratch
    // the first released.
    let n_a = WORKGROUP_SIZE + 1u;
    let n_b = 2u * WORKGROUP_SIZE + 1u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n_a, ctx);
    let lanes = reduce_sum_u32(1u, ctx);
    let gap = n_a + SEGMENT_GAP;
    sort_segment_u32(&segment_src, SRC_FIRST + gap, &segment_dst, DST_FIRST + gap, n_b, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(ctx.index, n_a, 0u, n_b, 1u);
    let missing = scratch_max_missing(ctx);
    // Both sorts released their scratch only if the whole pool is free again.
    let whole = scratch_acquire(SCRATCH_SIZE, ctx);
    let released = allocation_ok(whole);
    if released {
        scratch_release(whole, ctx);
    }
    return vec4(
            sorted & src_holds(ctx.index, n_a, 0u, n_b, 1u, false),
            lanes == WORKGROUP_SIZE,
            missing == 0u,
            released,
        );
}

fn fill_segment_exhausted(lane: u32) {
    fill_segment(lane, SRC_FIRST, 2u * WORKGROUP_SIZE + 1u, 0u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 1u)
@setup(fill_segment_exhausted)
fn test_sort_segment_u32_exhaustion_touches_neither_segment(ctx: WorkgroupContext) -> vec3<bool> {
    // One scratch word is enough only for a single lane. Otherwise the sort
    // returns before reading or writing, and records the missing words.
    let n = 2u * WORKGROUP_SIZE + 1u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    let sorts = WORKGROUP_SIZE == 1u;
    // Read both buffers before any other collective adds synchronization.
    let dst_ok = dst_holds(ctx.index, select(0u, n, sorts), 0u, 0u, 0u);
    let src_ok = src_holds(ctx.index, n, 0u, 0u, 0u, !sorts);
    let missing = scratch_max_missing(ctx);
    return vec3(dst_ok, src_ok, missing == select(WORKGROUP_SIZE - 1u, 0u, sorts));
}

fn fill_segment_exhausted_under_parent(lane: u32) {
    fill_segment(lane, SRC_FIRST, 2u * WORKGROUP_SIZE + 1u, 1u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec4<bool>(true))
@setup(fill_segment_exhausted_under_parent)
fn test_sort_segment_u32_exhaustion_under_a_parent(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves `WORKGROUP_SIZE - 1` of the default
    // `4 * WORKGROUP_SIZE` words free, one short of what the sort needs. The
    // sort must fail without touching the parent or either buffer.
    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < parent_words; slot += WORKGROUP_SIZE) {
        scratch[parent.first + slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    let n = 2u * WORKGROUP_SIZE + 1u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read both buffers before any other collective adds synchronization.
    let buffers_kept = dst_holds(lane, 0u, 0u, 0u, 0u) & src_holds(lane, n, 1u, 0u, 0u, true);
    // Check words written by other lanes.
    var parent_kept = allocation_ok(parent);
    for(var slot = lane; slot < parent_words; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % parent_words;
        parent_kept &= scratch[parent.first + other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    return vec4(buffers_kept, parent_kept, missing == 1u, parent_words == 3u * WORKGROUP_SIZE + 1u);
}

fn fill_segment_under_parent(lane: u32) {
    fill_segment(lane, SRC_FIRST, 2u * WORKGROUP_SIZE + 1u, 1u);
}

@buffer(segment_src, 3200u, 0x5a5a5a5au)
@buffer(segment_dst, 3200u, 0xa5a5a5a5u)
@expects(vec4<bool>(true))
@setup(fill_segment_under_parent)
fn test_sort_segment_u32_keeps_parent_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the sort, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let n = 2u * WORKGROUP_SIZE + 1u;
    sort_segment_u32(&segment_src, SRC_FIRST, &segment_dst, DST_FIRST, n, ctx);
    // Read `dst` before any other collective adds synchronization.
    let sorted = dst_holds(lane, n, 1u, 0u, 0u);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    return vec4(
            sorted & src_holds(lane, n, 1u, 0u, 0u, false),
            kept,
            missing == 0u,
            allocation_ok(parent),
        );
}
