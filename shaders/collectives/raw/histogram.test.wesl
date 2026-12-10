// Generated from src/shaders/collectives/raw/histogram.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::allocate::allocate_ranges_ordered;
import nibe_gpu::collectives::raw::histogram::{RawWorkgroupHistogram, histogram};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

// A value no count reaches, for pool words outside the histogram under test.
const UNTOUCHED: u32 = 0xdeadbeefu;

// The histogram that the `histogram_16` tests count in.
fn histogram_16_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 16u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_lane_modulo_bins(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` counts toward bin `j % n` for `n` bins. Bin `b` then holds every full
    // round of `n` lanes, plus one more if `b` is below the remainder. Each round
    // asks about up to `WORKGROUP_SIZE` bins, so every bin is checked at every
    // size, including the last.
    let lane = ctx.index;
    let rounds = WORKGROUP_SIZE / 16u;
    let rest = WORKGROUP_SIZE % 16u;
    var counts_ok = true;
    var starts_ok = true;
    for(var first = 0u; first < 16u; first += WORKGROUP_SIZE) {
        let query = first + lane;
        let range = histogram(&pool, histogram_16_histogram(), lane % 16u, query, ctx);
        if query < 16u {
            counts_ok &= range.count == rounds + select(0u, 1u, query < rest);
            starts_ok &= range.start == query * rounds + min(query, rest);
        } else {
            counts_ok &= range.count == 0u;
            starts_ok &= range.start == WORKGROUP_SIZE;
        }
    }
    return vec2(counts_ok, starts_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_inactive_lanes(ctx: WorkgroupContext) -> vec4<bool> {
    // Every third lane from lane `1`, and the last three lanes, pass bins past the
    // end; the rest count toward the top bin.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let counted = (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
    let skip = select(16u, 4294967295u, lane % 2u == 0u);
    let bin = select(skip, 15u, counted);
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let expected = live - (live + 1u) / 3u;
    let top = histogram(&pool, h, bin, 15u, ctx);
    let past = histogram(&pool, h, bin, 16u, ctx);
    let far = histogram(&pool, h, bin, 4294967295u, ctx);
    let bottom = histogram(&pool, h, bin, 0u, ctx);
    // With one bin, the bottom bin is the top bin.
    let bottom_count = select(0u, expected, 15u == 0u);
    return vec4(
            (top.count == expected) & (top.start == 0u),
            (past.count == 0u) & (past.start == expected),
            (far.count == 0u) & (far.start == expected),
            (bottom.count == bottom_count) & (bottom.start == 0u),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_all_inactive(ctx: WorkgroupContext) -> vec2<bool> {
    let first = histogram(&pool, histogram_16_histogram(), 16u, 0u, ctx);
    let last = histogram(&pool, histogram_16_histogram(), 4294967295u, 16u, ctx);
    return vec2((first.count == 0u) & (first.start == 0u), (last.count == 0u) & (last.start == 0u));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_bucket_starts_from_ordered_allocation(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 3`. Lane `b` then turns bin `b`'s count into its start
    // with `allocate_ranges_ordered`, as a radix pass does with its counts.
    let lane = ctx.index;
    let bin = lane / 3u;
    let counted = histogram(&pool, histogram_16_histogram(), bin, lane, ctx);
    let placed = allocate_ranges_ordered(counted.count, ctx);
    let counted_lanes = min(WORKGROUP_SIZE, 3u * 16u);
    let expected_start = min(3u * lane, counted_lanes);
    return vec4(
            counted.start == expected_start,
            placed.offset == expected_start,
            placed.total == counted_lanes,
            counted.count == min(counted_lanes - expected_start, 3u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_preserves_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` across two calls and reads it
    // back from the neighbouring lane each time. The second call's bin `1` is past
    // the end when there is only one bin.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    let first = histogram(&pool, histogram_16_histogram(), 0u, 0u, ctx);
    let first_kept = scratch[neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[lane] = 11u * lane + 5u;
    let second = histogram(&pool, histogram_16_histogram(), 1u, 0u, ctx);
    let second_kept = scratch[neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    return vec4(first.count == WORKGROUP_SIZE, first_kept, second.count == 0u, second_kept);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 19u)
fn test_histogram_16_leaves_other_words_alone(ctx: WorkgroupContext) -> vec2<bool> {
    // Every pool word starts as `UNTOUCHED`. Counting into the histogram, with bins
    // past the end and a read of every bin, must leave the words before `first`
    // and the three after the last bin as they were.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        atomicStore(&pool[w], UNTOUCHED);
    }
    workgroupBarrier();
    var counted_ok = true;
    for(var first = 0u; first <= 16u; first += WORKGROUP_SIZE) {
        let range = histogram(&pool, h, lane % (16u + 2u), first + lane, ctx);
        counted_ok &= range.start <= WORKGROUP_SIZE;
    }
    workgroupBarrier();
    var others_ok = true;
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        if w < h.first || w >= h.first + h.bins {
            others_ok &= atomicLoad(&pool[w]) == UNTOUCHED;
        }
    }
    return vec2(counted_ok, others_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_all_lanes_one_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bin `5` and asks about bins `4`, `5` and `6` in turn.
    let below = histogram(&pool, histogram_16_histogram(), 5u, 4u, ctx);
    let at = histogram(&pool, histogram_16_histogram(), 5u, 5u, ctx);
    let above = histogram(&pool, histogram_16_histogram(), 5u, 6u, ctx);
    return vec4(
            (below.count == 0u) & (below.start == 0u),
            at.count == WORKGROUP_SIZE,
            at.start == 0u,
            (above.count == 0u) & (above.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_later_call_starts_empty(ctx: WorkgroupContext) -> vec4<bool> {
    // The first call fills bin `3`; the second fills the top bin. Bin `3` must
    // read empty in the second call, even with fewer lanes than bins.
    let h = histogram_16_histogram();
    let first = histogram(&pool, h, 3u, 3u, ctx);
    let second_old = histogram(&pool, h, 15u, 3u, ctx);
    let second_new = histogram(&pool, h, 15u, 15u, ctx);
    return vec4(
            first.count == WORKGROUP_SIZE,
            (second_old.count == 0u) & (second_old.start == 0u),
            second_new.count == WORKGROUP_SIZE,
            second_new.start == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 16u)
fn test_histogram_16_own_bin_ranks(ctx: WorkgroupContext) -> vec4<bool> {
    // Even lanes pass bin `2` and odd lanes bin `1`. Each lane asks about its own
    // bin: odd lanes start at zero, even lanes after every odd lane.
    let lane = ctx.index;
    let odd = lane % 2u == 1u;
    let bin = select(2u, 1u, odd);
    let range = histogram(&pool, histogram_16_histogram(), bin, bin, ctx);
    let odd_lanes = WORKGROUP_SIZE / 2u;
    let even_lanes = WORKGROUP_SIZE - odd_lanes;
    return vec4(
            !odd | (range.start == 0u),
            !odd | (range.count == odd_lanes),
            odd | (range.start == odd_lanes),
            odd | (range.count == even_lanes),
        );
}

// The histogram that the `histogram_257` tests count in.
fn histogram_257_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(5u, 257u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_lane_modulo_bins(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` counts toward bin `j % n` for `n` bins. Bin `b` then holds every full
    // round of `n` lanes, plus one more if `b` is below the remainder. Each round
    // asks about up to `WORKGROUP_SIZE` bins, so every bin is checked at every
    // size, including the last.
    let lane = ctx.index;
    let rounds = WORKGROUP_SIZE / 257u;
    let rest = WORKGROUP_SIZE % 257u;
    var counts_ok = true;
    var starts_ok = true;
    for(var first = 0u; first < 257u; first += WORKGROUP_SIZE) {
        let query = first + lane;
        let range = histogram(&pool, histogram_257_histogram(), lane % 257u, query, ctx);
        if query < 257u {
            counts_ok &= range.count == rounds + select(0u, 1u, query < rest);
            starts_ok &= range.start == query * rounds + min(query, rest);
        } else {
            counts_ok &= range.count == 0u;
            starts_ok &= range.start == WORKGROUP_SIZE;
        }
    }
    return vec2(counts_ok, starts_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_inactive_lanes(ctx: WorkgroupContext) -> vec4<bool> {
    // Every third lane from lane `1`, and the last three lanes, pass bins past the
    // end; the rest count toward the top bin.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let counted = (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
    let skip = select(257u, 4294967295u, lane % 2u == 0u);
    let bin = select(skip, 256u, counted);
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let expected = live - (live + 1u) / 3u;
    let top = histogram(&pool, h, bin, 256u, ctx);
    let past = histogram(&pool, h, bin, 257u, ctx);
    let far = histogram(&pool, h, bin, 4294967295u, ctx);
    let bottom = histogram(&pool, h, bin, 0u, ctx);
    // With one bin, the bottom bin is the top bin.
    let bottom_count = select(0u, expected, 256u == 0u);
    return vec4(
            (top.count == expected) & (top.start == 0u),
            (past.count == 0u) & (past.start == expected),
            (far.count == 0u) & (far.start == expected),
            (bottom.count == bottom_count) & (bottom.start == 0u),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_all_inactive(ctx: WorkgroupContext) -> vec2<bool> {
    let first = histogram(&pool, histogram_257_histogram(), 257u, 0u, ctx);
    let last = histogram(&pool, histogram_257_histogram(), 4294967295u, 257u, ctx);
    return vec2((first.count == 0u) & (first.start == 0u), (last.count == 0u) & (last.start == 0u));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_bucket_starts_from_ordered_allocation(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 3`. Lane `b` then turns bin `b`'s count into its start
    // with `allocate_ranges_ordered`, as a radix pass does with its counts.
    let lane = ctx.index;
    let bin = lane / 3u;
    let counted = histogram(&pool, histogram_257_histogram(), bin, lane, ctx);
    let placed = allocate_ranges_ordered(counted.count, ctx);
    let counted_lanes = min(WORKGROUP_SIZE, 3u * 257u);
    let expected_start = min(3u * lane, counted_lanes);
    return vec4(
            counted.start == expected_start,
            placed.offset == expected_start,
            placed.total == counted_lanes,
            counted.count == min(counted_lanes - expected_start, 3u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_preserves_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` across two calls and reads it
    // back from the neighbouring lane each time. The second call's bin `1` is past
    // the end when there is only one bin.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    let first = histogram(&pool, histogram_257_histogram(), 0u, 0u, ctx);
    let first_kept = scratch[neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[lane] = 11u * lane + 5u;
    let second = histogram(&pool, histogram_257_histogram(), 1u, 0u, ctx);
    let second_kept = scratch[neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    return vec4(first.count == WORKGROUP_SIZE, first_kept, second.count == 0u, second_kept);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 265u)
fn test_histogram_257_leaves_other_words_alone(ctx: WorkgroupContext) -> vec2<bool> {
    // Every pool word starts as `UNTOUCHED`. Counting into the histogram, with bins
    // past the end and a read of every bin, must leave the words before `first`
    // and the three after the last bin as they were.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        atomicStore(&pool[w], UNTOUCHED);
    }
    workgroupBarrier();
    var counted_ok = true;
    for(var first = 0u; first <= 257u; first += WORKGROUP_SIZE) {
        let range = histogram(&pool, h, lane % (257u + 2u), first + lane, ctx);
        counted_ok &= range.start <= WORKGROUP_SIZE;
    }
    workgroupBarrier();
    var others_ok = true;
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        if w < h.first || w >= h.first + h.bins {
            others_ok &= atomicLoad(&pool[w]) == UNTOUCHED;
        }
    }
    return vec2(counted_ok, others_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_all_lanes_one_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bin `5` and asks about bins `4`, `5` and `6` in turn.
    let below = histogram(&pool, histogram_257_histogram(), 5u, 4u, ctx);
    let at = histogram(&pool, histogram_257_histogram(), 5u, 5u, ctx);
    let above = histogram(&pool, histogram_257_histogram(), 5u, 6u, ctx);
    return vec4(
            (below.count == 0u) & (below.start == 0u),
            at.count == WORKGROUP_SIZE,
            at.start == 0u,
            (above.count == 0u) & (above.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_later_call_starts_empty(ctx: WorkgroupContext) -> vec4<bool> {
    // The first call fills bin `3`; the second fills the top bin. Bin `3` must
    // read empty in the second call, even with fewer lanes than bins.
    let h = histogram_257_histogram();
    let first = histogram(&pool, h, 3u, 3u, ctx);
    let second_old = histogram(&pool, h, 256u, 3u, ctx);
    let second_new = histogram(&pool, h, 256u, 256u, ctx);
    return vec4(
            first.count == WORKGROUP_SIZE,
            (second_old.count == 0u) & (second_old.start == 0u),
            second_new.count == WORKGROUP_SIZE,
            second_new.start == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 262u)
fn test_histogram_257_own_bin_ranks(ctx: WorkgroupContext) -> vec4<bool> {
    // Even lanes pass bin `2` and odd lanes bin `1`. Each lane asks about its own
    // bin: odd lanes start at zero, even lanes after every odd lane.
    let lane = ctx.index;
    let odd = lane % 2u == 1u;
    let bin = select(2u, 1u, odd);
    let range = histogram(&pool, histogram_257_histogram(), bin, bin, ctx);
    let odd_lanes = WORKGROUP_SIZE / 2u;
    let even_lanes = WORKGROUP_SIZE - odd_lanes;
    return vec4(
            !odd | (range.start == 0u),
            !odd | (range.count == odd_lanes),
            odd | (range.start == odd_lanes),
            odd | (range.count == even_lanes),
        );
}

// The histogram that the `histogram_33` tests count in.
fn histogram_33_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(2u, 33u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_lane_modulo_bins(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` counts toward bin `j % n` for `n` bins. Bin `b` then holds every full
    // round of `n` lanes, plus one more if `b` is below the remainder. Each round
    // asks about up to `WORKGROUP_SIZE` bins, so every bin is checked at every
    // size, including the last.
    let lane = ctx.index;
    let rounds = WORKGROUP_SIZE / 33u;
    let rest = WORKGROUP_SIZE % 33u;
    var counts_ok = true;
    var starts_ok = true;
    for(var first = 0u; first < 33u; first += WORKGROUP_SIZE) {
        let query = first + lane;
        let range = histogram(&pool, histogram_33_histogram(), lane % 33u, query, ctx);
        if query < 33u {
            counts_ok &= range.count == rounds + select(0u, 1u, query < rest);
            starts_ok &= range.start == query * rounds + min(query, rest);
        } else {
            counts_ok &= range.count == 0u;
            starts_ok &= range.start == WORKGROUP_SIZE;
        }
    }
    return vec2(counts_ok, starts_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_inactive_lanes(ctx: WorkgroupContext) -> vec4<bool> {
    // Every third lane from lane `1`, and the last three lanes, pass bins past the
    // end; the rest count toward the top bin.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let counted = (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
    let skip = select(33u, 4294967295u, lane % 2u == 0u);
    let bin = select(skip, 32u, counted);
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let expected = live - (live + 1u) / 3u;
    let top = histogram(&pool, h, bin, 32u, ctx);
    let past = histogram(&pool, h, bin, 33u, ctx);
    let far = histogram(&pool, h, bin, 4294967295u, ctx);
    let bottom = histogram(&pool, h, bin, 0u, ctx);
    // With one bin, the bottom bin is the top bin.
    let bottom_count = select(0u, expected, 32u == 0u);
    return vec4(
            (top.count == expected) & (top.start == 0u),
            (past.count == 0u) & (past.start == expected),
            (far.count == 0u) & (far.start == expected),
            (bottom.count == bottom_count) & (bottom.start == 0u),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_all_inactive(ctx: WorkgroupContext) -> vec2<bool> {
    let first = histogram(&pool, histogram_33_histogram(), 33u, 0u, ctx);
    let last = histogram(&pool, histogram_33_histogram(), 4294967295u, 33u, ctx);
    return vec2((first.count == 0u) & (first.start == 0u), (last.count == 0u) & (last.start == 0u));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_bucket_starts_from_ordered_allocation(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 3`. Lane `b` then turns bin `b`'s count into its start
    // with `allocate_ranges_ordered`, as a radix pass does with its counts.
    let lane = ctx.index;
    let bin = lane / 3u;
    let counted = histogram(&pool, histogram_33_histogram(), bin, lane, ctx);
    let placed = allocate_ranges_ordered(counted.count, ctx);
    let counted_lanes = min(WORKGROUP_SIZE, 3u * 33u);
    let expected_start = min(3u * lane, counted_lanes);
    return vec4(
            counted.start == expected_start,
            placed.offset == expected_start,
            placed.total == counted_lanes,
            counted.count == min(counted_lanes - expected_start, 3u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_preserves_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` across two calls and reads it
    // back from the neighbouring lane each time. The second call's bin `1` is past
    // the end when there is only one bin.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    let first = histogram(&pool, histogram_33_histogram(), 0u, 0u, ctx);
    let first_kept = scratch[neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[lane] = 11u * lane + 5u;
    let second = histogram(&pool, histogram_33_histogram(), 1u, 0u, ctx);
    let second_kept = scratch[neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    return vec4(first.count == WORKGROUP_SIZE, first_kept, second.count == 0u, second_kept);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 38u)
fn test_histogram_33_leaves_other_words_alone(ctx: WorkgroupContext) -> vec2<bool> {
    // Every pool word starts as `UNTOUCHED`. Counting into the histogram, with bins
    // past the end and a read of every bin, must leave the words before `first`
    // and the three after the last bin as they were.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        atomicStore(&pool[w], UNTOUCHED);
    }
    workgroupBarrier();
    var counted_ok = true;
    for(var first = 0u; first <= 33u; first += WORKGROUP_SIZE) {
        let range = histogram(&pool, h, lane % (33u + 2u), first + lane, ctx);
        counted_ok &= range.start <= WORKGROUP_SIZE;
    }
    workgroupBarrier();
    var others_ok = true;
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        if w < h.first || w >= h.first + h.bins {
            others_ok &= atomicLoad(&pool[w]) == UNTOUCHED;
        }
    }
    return vec2(counted_ok, others_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_all_lanes_one_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes bin `5` and asks about bins `4`, `5` and `6` in turn.
    let below = histogram(&pool, histogram_33_histogram(), 5u, 4u, ctx);
    let at = histogram(&pool, histogram_33_histogram(), 5u, 5u, ctx);
    let above = histogram(&pool, histogram_33_histogram(), 5u, 6u, ctx);
    return vec4(
            (below.count == 0u) & (below.start == 0u),
            at.count == WORKGROUP_SIZE,
            at.start == 0u,
            (above.count == 0u) & (above.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_later_call_starts_empty(ctx: WorkgroupContext) -> vec4<bool> {
    // The first call fills bin `3`; the second fills the top bin. Bin `3` must
    // read empty in the second call, even with fewer lanes than bins.
    let h = histogram_33_histogram();
    let first = histogram(&pool, h, 3u, 3u, ctx);
    let second_old = histogram(&pool, h, 32u, 3u, ctx);
    let second_new = histogram(&pool, h, 32u, 32u, ctx);
    return vec4(
            first.count == WORKGROUP_SIZE,
            (second_old.count == 0u) & (second_old.start == 0u),
            second_new.count == WORKGROUP_SIZE,
            second_new.start == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 35u)
fn test_histogram_33_own_bin_ranks(ctx: WorkgroupContext) -> vec4<bool> {
    // Even lanes pass bin `2` and odd lanes bin `1`. Each lane asks about its own
    // bin: odd lanes start at zero, even lanes after every odd lane.
    let lane = ctx.index;
    let odd = lane % 2u == 1u;
    let bin = select(2u, 1u, odd);
    let range = histogram(&pool, histogram_33_histogram(), bin, bin, ctx);
    let odd_lanes = WORKGROUP_SIZE / 2u;
    let even_lanes = WORKGROUP_SIZE - odd_lanes;
    return vec4(
            !odd | (range.start == 0u),
            !odd | (range.count == odd_lanes),
            odd | (range.start == odd_lanes),
            odd | (range.count == even_lanes),
        );
}

// The histogram that the `histogram_1` tests count in.
fn histogram_1_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 1u);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_histogram_1_lane_modulo_bins(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` counts toward bin `j % n` for `n` bins. Bin `b` then holds every full
    // round of `n` lanes, plus one more if `b` is below the remainder. Each round
    // asks about up to `WORKGROUP_SIZE` bins, so every bin is checked at every
    // size, including the last.
    let lane = ctx.index;
    let rounds = WORKGROUP_SIZE / 1u;
    let rest = WORKGROUP_SIZE % 1u;
    var counts_ok = true;
    var starts_ok = true;
    for(var first = 0u; first < 1u; first += WORKGROUP_SIZE) {
        let query = first + lane;
        let range = histogram(&pool, histogram_1_histogram(), lane % 1u, query, ctx);
        if query < 1u {
            counts_ok &= range.count == rounds + select(0u, 1u, query < rest);
            starts_ok &= range.start == query * rounds + min(query, rest);
        } else {
            counts_ok &= range.count == 0u;
            starts_ok &= range.start == WORKGROUP_SIZE;
        }
    }
    return vec2(counts_ok, starts_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_histogram_1_inactive_lanes(ctx: WorkgroupContext) -> vec4<bool> {
    // Every third lane from lane `1`, and the last three lanes, pass bins past the
    // end; the rest count toward the top bin.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let counted = (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
    let skip = select(1u, 4294967295u, lane % 2u == 0u);
    let bin = select(skip, 0u, counted);
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let expected = live - (live + 1u) / 3u;
    let top = histogram(&pool, h, bin, 0u, ctx);
    let past = histogram(&pool, h, bin, 1u, ctx);
    let far = histogram(&pool, h, bin, 4294967295u, ctx);
    let bottom = histogram(&pool, h, bin, 0u, ctx);
    // With one bin, the bottom bin is the top bin.
    let bottom_count = select(0u, expected, 0u == 0u);
    return vec4(
            (top.count == expected) & (top.start == 0u),
            (past.count == 0u) & (past.start == expected),
            (far.count == 0u) & (far.start == expected),
            (bottom.count == bottom_count) & (bottom.start == 0u),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_histogram_1_all_inactive(ctx: WorkgroupContext) -> vec2<bool> {
    let first = histogram(&pool, histogram_1_histogram(), 1u, 0u, ctx);
    let last = histogram(&pool, histogram_1_histogram(), 4294967295u, 1u, ctx);
    return vec2((first.count == 0u) & (first.start == 0u), (last.count == 0u) & (last.start == 0u));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_histogram_1_bucket_starts_from_ordered_allocation(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 3`. Lane `b` then turns bin `b`'s count into its start
    // with `allocate_ranges_ordered`, as a radix pass does with its counts.
    let lane = ctx.index;
    let bin = lane / 3u;
    let counted = histogram(&pool, histogram_1_histogram(), bin, lane, ctx);
    let placed = allocate_ranges_ordered(counted.count, ctx);
    let counted_lanes = min(WORKGROUP_SIZE, 3u * 1u);
    let expected_start = min(3u * lane, counted_lanes);
    return vec4(
            counted.start == expected_start,
            placed.offset == expected_start,
            placed.total == counted_lanes,
            counted.count == min(counted_lanes - expected_start, 3u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1u)
fn test_histogram_1_preserves_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` across two calls and reads it
    // back from the neighbouring lane each time. The second call's bin `1` is past
    // the end when there is only one bin.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    let first = histogram(&pool, histogram_1_histogram(), 0u, 0u, ctx);
    let first_kept = scratch[neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[lane] = 11u * lane + 5u;
    let second = histogram(&pool, histogram_1_histogram(), 1u, 0u, ctx);
    let second_kept = scratch[neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    return vec4(first.count == WORKGROUP_SIZE, first_kept, second.count == 0u, second_kept);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 4u)
fn test_histogram_1_leaves_other_words_alone(ctx: WorkgroupContext) -> vec2<bool> {
    // Every pool word starts as `UNTOUCHED`. Counting into the histogram, with bins
    // past the end and a read of every bin, must leave the words before `first`
    // and the three after the last bin as they were.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        atomicStore(&pool[w], UNTOUCHED);
    }
    workgroupBarrier();
    var counted_ok = true;
    for(var first = 0u; first <= 1u; first += WORKGROUP_SIZE) {
        let range = histogram(&pool, h, lane % (1u + 2u), first + lane, ctx);
        counted_ok &= range.start <= WORKGROUP_SIZE;
    }
    workgroupBarrier();
    var others_ok = true;
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        if w < h.first || w >= h.first + h.bins {
            others_ok &= atomicLoad(&pool[w]) == UNTOUCHED;
        }
    }
    return vec2(counted_ok, others_ok);
}

// The histogram that the `histogram_lanes` tests count in.
fn histogram_lanes_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(3u, WORKGROUP_SIZE);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_histogram_lanes_lane_modulo_bins(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` counts toward bin `j % n` for `n` bins. Bin `b` then holds every full
    // round of `n` lanes, plus one more if `b` is below the remainder. Each round
    // asks about up to `WORKGROUP_SIZE` bins, so every bin is checked at every
    // size, including the last.
    let lane = ctx.index;
    let rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    var counts_ok = true;
    var starts_ok = true;
    for(var first = 0u; first < WORKGROUP_SIZE; first += WORKGROUP_SIZE) {
        let query = first + lane;
        let range = histogram(
                &pool,
                histogram_lanes_histogram(),
                lane % WORKGROUP_SIZE,
                query,
                ctx,
            );
        if query < WORKGROUP_SIZE {
            counts_ok &= range.count == rounds + select(0u, 1u, query < rest);
            starts_ok &= range.start == query * rounds + min(query, rest);
        } else {
            counts_ok &= range.count == 0u;
            starts_ok &= range.start == WORKGROUP_SIZE;
        }
    }
    return vec2(counts_ok, starts_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_histogram_lanes_inactive_lanes(ctx: WorkgroupContext) -> vec4<bool> {
    // Every third lane from lane `1`, and the last three lanes, pass bins past the
    // end; the rest count toward the top bin.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let counted = (lane % 3u != 1u) && (lane + 3u < WORKGROUP_SIZE);
    let skip = select(WORKGROUP_SIZE, 4294967295u, lane % 2u == 0u);
    let bin = select(skip, (WORKGROUP_SIZE - 1u), counted);
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let expected = live - (live + 1u) / 3u;
    let top = histogram(&pool, h, bin, (WORKGROUP_SIZE - 1u), ctx);
    let past = histogram(&pool, h, bin, WORKGROUP_SIZE, ctx);
    let far = histogram(&pool, h, bin, 4294967295u, ctx);
    let bottom = histogram(&pool, h, bin, 0u, ctx);
    // With one bin, the bottom bin is the top bin.
    let bottom_count = select(0u, expected, (WORKGROUP_SIZE - 1u) == 0u);
    return vec4(
            (top.count == expected) & (top.start == 0u),
            (past.count == 0u) & (past.start == expected),
            (far.count == 0u) & (far.start == expected),
            (bottom.count == bottom_count) & (bottom.start == 0u),
        );
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_histogram_lanes_all_inactive(ctx: WorkgroupContext) -> vec2<bool> {
    let first = histogram(&pool, histogram_lanes_histogram(), WORKGROUP_SIZE, 0u, ctx);
    let last = histogram(&pool, histogram_lanes_histogram(), 4294967295u, WORKGROUP_SIZE, ctx);
    return vec2((first.count == 0u) & (first.start == 0u), (last.count == 0u) & (last.start == 0u));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_histogram_lanes_bucket_starts_from_ordered_allocation(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 3`. Lane `b` then turns bin `b`'s count into its start
    // with `allocate_ranges_ordered`, as a radix pass does with its counts.
    let lane = ctx.index;
    let bin = lane / 3u;
    let counted = histogram(&pool, histogram_lanes_histogram(), bin, lane, ctx);
    let placed = allocate_ranges_ordered(counted.count, ctx);
    let counted_lanes = min(WORKGROUP_SIZE, 3u * WORKGROUP_SIZE);
    let expected_start = min(3u * lane, counted_lanes);
    return vec4(
            counted.start == expected_start,
            placed.offset == expected_start,
            placed.total == counted_lanes,
            counted.count == min(counted_lanes - expected_start, 3u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1027u)
fn test_histogram_lanes_preserves_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` across two calls and reads it
    // back from the neighbouring lane each time. The second call's bin `1` is past
    // the end when there is only one bin.
    let lane = ctx.index;
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    let first = histogram(&pool, histogram_lanes_histogram(), 0u, 0u, ctx);
    let first_kept = scratch[neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch[lane] = 11u * lane + 5u;
    let second = histogram(&pool, histogram_lanes_histogram(), 1u, 0u, ctx);
    let second_kept = scratch[neighbour] == 11u * neighbour + 5u;
    workgroupBarrier();
    return vec4(first.count == WORKGROUP_SIZE, first_kept, second.count == 0u, second_kept);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1030u)
fn test_histogram_lanes_leaves_other_words_alone(ctx: WorkgroupContext) -> vec2<bool> {
    // Every pool word starts as `UNTOUCHED`. Counting into the histogram, with bins
    // past the end and a read of every bin, must leave the words before `first`
    // and the three after the last bin as they were.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        atomicStore(&pool[w], UNTOUCHED);
    }
    workgroupBarrier();
    var counted_ok = true;
    for(var first = 0u; first <= WORKGROUP_SIZE; first += WORKGROUP_SIZE) {
        let range = histogram(&pool, h, lane % (WORKGROUP_SIZE + 2u), first + lane, ctx);
        counted_ok &= range.start <= WORKGROUP_SIZE;
    }
    workgroupBarrier();
    var others_ok = true;
    for(var w = lane; w < ATOMIC_SCRATCH_SIZE; w += WORKGROUP_SIZE) {
        if w < h.first || w >= h.first + h.bins {
            others_ok &= atomicLoad(&pool[w]) == UNTOUCHED;
        }
    }
    return vec2(counted_ok, others_ok);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1024u)
fn test_histogram_lanes_pairs(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` passes bin `j / 2`, filling the lower half of the bins with pairs and
    // leaving the upper half empty. Lane `b` asks about bin `b`.
    let lane = ctx.index;
    let h = RawWorkgroupHistogram(0u, WORKGROUP_SIZE);
    let range = histogram(&pool, h, lane / 2u, lane, ctx);
    let start = min(2u * lane, WORKGROUP_SIZE);
    // An odd workgroup's last pair is a single lane.
    let count = min(WORKGROUP_SIZE - start, 2u);
    let top = histogram(&pool, h, lane / 2u, WORKGROUP_SIZE - 1u, ctx);
    let top_count = select(0u, 1u, WORKGROUP_SIZE == 1u);
    return vec4(
            range.start == start,
            range.count == count,
            top.count == top_count,
            top.start == WORKGROUP_SIZE - top_count,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1024u)
fn test_histogram_lanes_top_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane passes the top bin. Each lane asks about its own bin; then the
    // second call moves everything to bin `0`, and the top bin must read empty.
    let lane = ctx.index;
    let h = RawWorkgroupHistogram(0u, WORKGROUP_SIZE);
    let top = WORKGROUP_SIZE - 1u;
    let own = histogram(&pool, h, top, lane, ctx);
    let moved = histogram(&pool, h, 0u, top, ctx);
    let is_top = lane == top;
    let one_bin = WORKGROUP_SIZE == 1u;
    return vec4(
            own.count == select(0u, WORKGROUP_SIZE, is_top),
            own.start == 0u,
            moved.count == select(0u, WORKGROUP_SIZE, one_bin),
            moved.start == select(WORKGROUP_SIZE, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1300u)
fn test_histogram_sizes_back_to_back(ctx: WorkgroupContext) -> vec4<bool> {
    // Alternate bin counts and pool ranges, some overlapping finished counts, with
    // other collectives between calls.
    let lane = ctx.index;
    let small = histogram(&pool, RawWorkgroupHistogram(0u, 16u), lane % 16u, 15u, ctx);
    let large = histogram(&pool, RawWorkgroupHistogram(16u, 256u), 200u, 200u, ctx);
    let lanes = reduce_sum_u32(1u, ctx);
    let per_lane = histogram(&pool, RawWorkgroupHistogram(272u, WORKGROUP_SIZE), lane, lane, ctx);
    let placed = allocate_ranges_ordered(1u, ctx);
    let small_again = histogram(&pool, RawWorkgroupHistogram(8u, 16u), 9u, 9u, ctx);
    return vec4(
            // Bin `15` is the last of each round of 16 lanes, so no partial round reaches it.
            (small.count == WORKGROUP_SIZE / 16u)
            & (small.start == WORKGROUP_SIZE - WORKGROUP_SIZE / 16u),
            (large.count == WORKGROUP_SIZE) & (large.start == 0u),
            (lanes == WORKGROUP_SIZE) & (placed.offset == lane) & (per_lane.count == 1u)
            & (per_lane.start == lane),
            (small_again.count == WORKGROUP_SIZE) & (small_again.start == 0u),
        );
}
