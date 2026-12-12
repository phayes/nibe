// Generated from src/shaders/collectives/raw/histogram_accumulate.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram,
    histogram_add,
    histogram_begin,
    histogram_finish,
    histogram_read
};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

// The histogram that the `histogram_16` tests count in.
fn histogram_16_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 16u);
}

// A 16-bin histogram after `histogram_16_histogram`, for other counts.
fn histogram_16_other() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u + 16u, 16u);
}

// The bin of lane `lane`'s add number `i` in `test_histogram_16_varying_adds`.
// Adds `0` and `1` share a bin and add `2` uses another; bins `n` and `n + 1` are
// past the end.
fn histogram_16_varying_bin(lane: u32, i: u32) -> u32 {
    return (lane + (i / 2u) * 5u) % (16u + 2u);
}

// The expected `(start, count)` of bin `query` in `test_histogram_16_varying_adds`,
// found by replaying every lane's adds.
fn histogram_16_varying_expected(query: u32) -> vec2<u32> {
    var below = 0u;
    var at = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 4u; i++) {
            let b = histogram_16_varying_bin(j, i);
            if b < 16u {
                if b < query {
                    below++;
                } else if b == query {
                    at++;
                }
            }
        }
    }
    return vec2(below, at);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_varying_adds(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds `j % 4` times, so some lanes add nothing; each lane also adds
    // one far bin past the end. Lane `j` then reads bins `j`, `j + WORKGROUP_SIZE`,
    // ... up to the two bins past the end, each twice.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < lane % 4u; i++) {
        histogram_add(&pool, h, histogram_16_varying_bin(lane, i));
    }
    histogram_add(&pool, h, 4294967295u);
    histogram_finish(&pool, h, ctx);
    var first_ok = true;
    var again_ok = true;
    for(var query = lane; query < 16u + 2u; query += WORKGROUP_SIZE) {
        let expected = histogram_16_varying_expected(query);
        let range = histogram_read(&pool, h, query);
        let again = histogram_read(&pool, h, query);
        first_ok &= (range.start == expected.x) & (range.count == expected.y);
        again_ok &= (again.start == expected.x) & (again.count == expected.y);
    }
    return vec2(first_ok, again_ok);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_totals_above_lanes(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds bin `j % n` five times and bin `n` once. Bin `b` then holds
    // five adds per lane that maps to it.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let rounds = WORKGROUP_SIZE / 16u;
    let rest = WORKGROUP_SIZE % 16u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 5u; i++) {
        histogram_add(&pool, h, lane % 16u);
    }
    histogram_add(&pool, h, 16u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 5u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 5u * (query * rounds + min(query, rest));
    }
    let past = histogram_read(&pool, h, 16u);
    return vec2(bins_ok, (past.count == 0u) & (past.start == 5u * WORKGROUP_SIZE));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_begin_clears_earlier_count(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count leaves nonzero running totals in every bin. A second count
    // with no adds must then read zero everywhere.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let filled = histogram_read(&pool, h, 15u);
    histogram_begin(&pool, h, ctx);
    histogram_finish(&pool, h, ctx);
    var empty = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        empty &= (range.count == 0u) & (range.start == 0u);
    }
    let past = histogram_read(&pool, h, 16u);
    // With one bin, the last bin is bin `0`.
    let one_bin = 15u == 0u;
    return vec4(
            filled.count == select(0u, 2u * WORKGROUP_SIZE, one_bin),
            filled.start == select(2u * WORKGROUP_SIZE, 0u, one_bin),
            empty,
            (past.count == 0u) & (past.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_counts_in_sequence(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count adds the last bin three times per lane. The second adds bin
    // `0` once from each even lane and must not see the first count's adds.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 3u; i++) {
        histogram_add(&pool, h, 15u);
    }
    histogram_finish(&pool, h, ctx);
    let first = histogram_read(&pool, h, 15u);
    histogram_begin(&pool, h, ctx);
    if lane % 2u == 0u {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let bottom = histogram_read(&pool, h, 0u);
    let top = histogram_read(&pool, h, 15u);
    // There are `(WORKGROUP_SIZE + 1) / 2` even lanes. With one bin, the last bin
    // is bin `0`. Writing out the even-lane count in each `select` avoids a
    // Naga rejection of a `let` binding here; see
    // docs/dev/issues/naga-select-override-let/README.md.
    let one_bin = 15u == 0u;
    return vec4(
            (first.count == 3u * WORKGROUP_SIZE) & (first.start == 0u),
            (bottom.count == (WORKGROUP_SIZE + 1u) / 2u) & (bottom.start == 0u),
            top.count == select(0u, (WORKGROUP_SIZE + 1u) / 2u, one_bin),
            top.start == select((WORKGROUP_SIZE + 1u) / 2u, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_mixed_with_collectives(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds bin `j % n` before and after a reduction and a one-shot count in
    // another range. Straight after the last read, a one-shot count in the same
    // range must start empty.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let rounds = WORKGROUP_SIZE / 16u;
    let rest = WORKGROUP_SIZE % 16u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, lane % 16u);
    let lanes = reduce_sum_u32(1u, ctx);
    let other = histogram(&pool, histogram_16_other(), 0u, 0u, ctx);
    histogram_add(&pool, h, lane % 16u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 2u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 2u * (query * rounds + min(query, rest));
    }
    // A reduction between reads leaves the totals in place.
    let lanes_again = reduce_sum_u32(1u, ctx);
    let past = histogram_read(&pool, h, 16u);
    bins_ok &= (lanes_again == WORKGROUP_SIZE) & (past.count == 0u)
        & (past.start == 2u * WORKGROUP_SIZE);
    let one_shot = histogram(&pool, h, 15u, 0u, ctx);
    let one_bin = 15u == 0u;
    return vec4(
            bins_ok,
            lanes == WORKGROUP_SIZE,
            (other.count == WORKGROUP_SIZE) & (other.start == 0u),
            (one_shot.count == select(0u, WORKGROUP_SIZE, one_bin)) & (one_shot.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_steps_preserve_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` through every step and reads it
    // back from the neighbouring lane after adding and after reading.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let after_add = scratch[neighbour] == 7u * neighbour + 3u;
    let range = histogram_read(&pool, h, 0u);
    let after_read = scratch[neighbour] == 7u * neighbour + 3u;
    // Release `ordinary scratch` for any later collective.
    workgroupBarrier();
    return vec4(range.count == WORKGROUP_SIZE, range.start == 0u, after_add, after_read);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_two_counts_live_at_once(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts in adjacent ranges run side by side: both begin, lanes add to each
    // in turn, and they finish in the opposite order. Lane `j` adds bin `j % n` of
    // the first twice and bin `j % 16` of the second, 16-bin one, three times.
    let lane = ctx.index;
    let a = histogram_16_histogram();
    let b = histogram_16_other();
    histogram_begin(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    for(var i = 0u; i < 3u; i++) {
        if i < 2u {
            histogram_add(&pool, a, lane % 16u);
        }
        histogram_add(&pool, b, lane % 16u);
    }
    histogram_finish(&pool, b, ctx);
    histogram_finish(&pool, a, ctx);
    let a_rounds = WORKGROUP_SIZE / 16u;
    let a_rest = WORKGROUP_SIZE % 16u;
    let b_rounds = WORKGROUP_SIZE / 16u;
    let b_rest = WORKGROUP_SIZE % 16u;
    var a_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, a, query);
        a_ok &= range.count == 2u * (a_rounds + select(0u, 1u, query < a_rest));
        a_ok &= range.start == 2u * (query * a_rounds + min(query, a_rest));
    }
    var b_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, b, query);
        b_ok &= range.count == 3u * (b_rounds + select(0u, 1u, query < b_rest));
        b_ok &= range.start == 3u * (query * b_rounds + min(query, b_rest));
    }
    let a_past = histogram_read(&pool, a, 16u);
    let b_past = histogram_read(&pool, b, 16u);
    return vec4(
            a_ok,
            b_ok,
            a_past.start == 2u * WORKGROUP_SIZE,
            b_past.start == 3u * WORKGROUP_SIZE,
        );
}

// The histogram that the `histogram_257` tests count in.
fn histogram_257_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(5u, 257u);
}

// A 16-bin histogram after `histogram_257_histogram`, for other counts.
fn histogram_257_other() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(5u + 257u, 16u);
}

// The bin of lane `lane`'s add number `i` in `test_histogram_257_varying_adds`.
// Adds `0` and `1` share a bin and add `2` uses another; bins `n` and `n + 1` are
// past the end.
fn histogram_257_varying_bin(lane: u32, i: u32) -> u32 {
    return (lane + (i / 2u) * 5u) % (257u + 2u);
}

// The expected `(start, count)` of bin `query` in `test_histogram_257_varying_adds`,
// found by replaying every lane's adds.
fn histogram_257_varying_expected(query: u32) -> vec2<u32> {
    var below = 0u;
    var at = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 4u; i++) {
            let b = histogram_257_varying_bin(j, i);
            if b < 257u {
                if b < query {
                    below++;
                } else if b == query {
                    at++;
                }
            }
        }
    }
    return vec2(below, at);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_varying_adds(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds `j % 4` times, so some lanes add nothing; each lane also adds
    // one far bin past the end. Lane `j` then reads bins `j`, `j + WORKGROUP_SIZE`,
    // ... up to the two bins past the end, each twice.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < lane % 4u; i++) {
        histogram_add(&pool, h, histogram_257_varying_bin(lane, i));
    }
    histogram_add(&pool, h, 4294967295u);
    histogram_finish(&pool, h, ctx);
    var first_ok = true;
    var again_ok = true;
    for(var query = lane; query < 257u + 2u; query += WORKGROUP_SIZE) {
        let expected = histogram_257_varying_expected(query);
        let range = histogram_read(&pool, h, query);
        let again = histogram_read(&pool, h, query);
        first_ok &= (range.start == expected.x) & (range.count == expected.y);
        again_ok &= (again.start == expected.x) & (again.count == expected.y);
    }
    return vec2(first_ok, again_ok);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_totals_above_lanes(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds bin `j % n` five times and bin `n` once. Bin `b` then holds
    // five adds per lane that maps to it.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let rounds = WORKGROUP_SIZE / 257u;
    let rest = WORKGROUP_SIZE % 257u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 5u; i++) {
        histogram_add(&pool, h, lane % 257u);
    }
    histogram_add(&pool, h, 257u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 257u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 5u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 5u * (query * rounds + min(query, rest));
    }
    let past = histogram_read(&pool, h, 257u);
    return vec2(bins_ok, (past.count == 0u) & (past.start == 5u * WORKGROUP_SIZE));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_begin_clears_earlier_count(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count leaves nonzero running totals in every bin. A second count
    // with no adds must then read zero everywhere.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let filled = histogram_read(&pool, h, 256u);
    histogram_begin(&pool, h, ctx);
    histogram_finish(&pool, h, ctx);
    var empty = true;
    for(var query = lane; query < 257u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        empty &= (range.count == 0u) & (range.start == 0u);
    }
    let past = histogram_read(&pool, h, 257u);
    // With one bin, the last bin is bin `0`.
    let one_bin = 256u == 0u;
    return vec4(
            filled.count == select(0u, 2u * WORKGROUP_SIZE, one_bin),
            filled.start == select(2u * WORKGROUP_SIZE, 0u, one_bin),
            empty,
            (past.count == 0u) & (past.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_counts_in_sequence(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count adds the last bin three times per lane. The second adds bin
    // `0` once from each even lane and must not see the first count's adds.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 3u; i++) {
        histogram_add(&pool, h, 256u);
    }
    histogram_finish(&pool, h, ctx);
    let first = histogram_read(&pool, h, 256u);
    histogram_begin(&pool, h, ctx);
    if lane % 2u == 0u {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let bottom = histogram_read(&pool, h, 0u);
    let top = histogram_read(&pool, h, 256u);
    // There are `(WORKGROUP_SIZE + 1) / 2` even lanes. With one bin, the last bin
    // is bin `0`. Writing out the even-lane count in each `select` avoids a
    // Naga rejection of a `let` binding here; see
    // docs/dev/issues/naga-select-override-let/README.md.
    let one_bin = 256u == 0u;
    return vec4(
            (first.count == 3u * WORKGROUP_SIZE) & (first.start == 0u),
            (bottom.count == (WORKGROUP_SIZE + 1u) / 2u) & (bottom.start == 0u),
            top.count == select(0u, (WORKGROUP_SIZE + 1u) / 2u, one_bin),
            top.start == select((WORKGROUP_SIZE + 1u) / 2u, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_mixed_with_collectives(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds bin `j % n` before and after a reduction and a one-shot count in
    // another range. Straight after the last read, a one-shot count in the same
    // range must start empty.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let rounds = WORKGROUP_SIZE / 257u;
    let rest = WORKGROUP_SIZE % 257u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, lane % 257u);
    let lanes = reduce_sum_u32(1u, ctx);
    let other = histogram(&pool, histogram_257_other(), 0u, 0u, ctx);
    histogram_add(&pool, h, lane % 257u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 257u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 2u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 2u * (query * rounds + min(query, rest));
    }
    // A reduction between reads leaves the totals in place.
    let lanes_again = reduce_sum_u32(1u, ctx);
    let past = histogram_read(&pool, h, 257u);
    bins_ok &= (lanes_again == WORKGROUP_SIZE) & (past.count == 0u)
        & (past.start == 2u * WORKGROUP_SIZE);
    let one_shot = histogram(&pool, h, 256u, 0u, ctx);
    let one_bin = 256u == 0u;
    return vec4(
            bins_ok,
            lanes == WORKGROUP_SIZE,
            (other.count == WORKGROUP_SIZE) & (other.start == 0u),
            (one_shot.count == select(0u, WORKGROUP_SIZE, one_bin)) & (one_shot.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_steps_preserve_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` through every step and reads it
    // back from the neighbouring lane after adding and after reading.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let after_add = scratch[neighbour] == 7u * neighbour + 3u;
    let range = histogram_read(&pool, h, 0u);
    let after_read = scratch[neighbour] == 7u * neighbour + 3u;
    // Release `ordinary scratch` for any later collective.
    workgroupBarrier();
    return vec4(range.count == WORKGROUP_SIZE, range.start == 0u, after_add, after_read);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 278u)
fn test_histogram_257_two_counts_live_at_once(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts in adjacent ranges run side by side: both begin, lanes add to each
    // in turn, and they finish in the opposite order. Lane `j` adds bin `j % n` of
    // the first twice and bin `j % 16` of the second, 16-bin one, three times.
    let lane = ctx.index;
    let a = histogram_257_histogram();
    let b = histogram_257_other();
    histogram_begin(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    for(var i = 0u; i < 3u; i++) {
        if i < 2u {
            histogram_add(&pool, a, lane % 257u);
        }
        histogram_add(&pool, b, lane % 16u);
    }
    histogram_finish(&pool, b, ctx);
    histogram_finish(&pool, a, ctx);
    let a_rounds = WORKGROUP_SIZE / 257u;
    let a_rest = WORKGROUP_SIZE % 257u;
    let b_rounds = WORKGROUP_SIZE / 16u;
    let b_rest = WORKGROUP_SIZE % 16u;
    var a_ok = true;
    for(var query = lane; query < 257u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, a, query);
        a_ok &= range.count == 2u * (a_rounds + select(0u, 1u, query < a_rest));
        a_ok &= range.start == 2u * (query * a_rounds + min(query, a_rest));
    }
    var b_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, b, query);
        b_ok &= range.count == 3u * (b_rounds + select(0u, 1u, query < b_rest));
        b_ok &= range.start == 3u * (query * b_rounds + min(query, b_rest));
    }
    let a_past = histogram_read(&pool, a, 257u);
    let b_past = histogram_read(&pool, b, 16u);
    return vec4(
            a_ok,
            b_ok,
            a_past.start == 2u * WORKGROUP_SIZE,
            b_past.start == 3u * WORKGROUP_SIZE,
        );
}

// The histogram that the `histogram_33` tests count in.
fn histogram_33_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(2u, 33u);
}

// A 16-bin histogram after `histogram_33_histogram`, for other counts.
fn histogram_33_other() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(2u + 33u, 16u);
}

// The bin of lane `lane`'s add number `i` in `test_histogram_33_varying_adds`.
// Adds `0` and `1` share a bin and add `2` uses another; bins `n` and `n + 1` are
// past the end.
fn histogram_33_varying_bin(lane: u32, i: u32) -> u32 {
    return (lane + (i / 2u) * 5u) % (33u + 2u);
}

// The expected `(start, count)` of bin `query` in `test_histogram_33_varying_adds`,
// found by replaying every lane's adds.
fn histogram_33_varying_expected(query: u32) -> vec2<u32> {
    var below = 0u;
    var at = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 4u; i++) {
            let b = histogram_33_varying_bin(j, i);
            if b < 33u {
                if b < query {
                    below++;
                } else if b == query {
                    at++;
                }
            }
        }
    }
    return vec2(below, at);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_varying_adds(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds `j % 4` times, so some lanes add nothing; each lane also adds
    // one far bin past the end. Lane `j` then reads bins `j`, `j + WORKGROUP_SIZE`,
    // ... up to the two bins past the end, each twice.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < lane % 4u; i++) {
        histogram_add(&pool, h, histogram_33_varying_bin(lane, i));
    }
    histogram_add(&pool, h, 4294967295u);
    histogram_finish(&pool, h, ctx);
    var first_ok = true;
    var again_ok = true;
    for(var query = lane; query < 33u + 2u; query += WORKGROUP_SIZE) {
        let expected = histogram_33_varying_expected(query);
        let range = histogram_read(&pool, h, query);
        let again = histogram_read(&pool, h, query);
        first_ok &= (range.start == expected.x) & (range.count == expected.y);
        again_ok &= (again.start == expected.x) & (again.count == expected.y);
    }
    return vec2(first_ok, again_ok);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_totals_above_lanes(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds bin `j % n` five times and bin `n` once. Bin `b` then holds
    // five adds per lane that maps to it.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let rounds = WORKGROUP_SIZE / 33u;
    let rest = WORKGROUP_SIZE % 33u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 5u; i++) {
        histogram_add(&pool, h, lane % 33u);
    }
    histogram_add(&pool, h, 33u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 33u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 5u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 5u * (query * rounds + min(query, rest));
    }
    let past = histogram_read(&pool, h, 33u);
    return vec2(bins_ok, (past.count == 0u) & (past.start == 5u * WORKGROUP_SIZE));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_begin_clears_earlier_count(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count leaves nonzero running totals in every bin. A second count
    // with no adds must then read zero everywhere.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let filled = histogram_read(&pool, h, 32u);
    histogram_begin(&pool, h, ctx);
    histogram_finish(&pool, h, ctx);
    var empty = true;
    for(var query = lane; query < 33u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        empty &= (range.count == 0u) & (range.start == 0u);
    }
    let past = histogram_read(&pool, h, 33u);
    // With one bin, the last bin is bin `0`.
    let one_bin = 32u == 0u;
    return vec4(
            filled.count == select(0u, 2u * WORKGROUP_SIZE, one_bin),
            filled.start == select(2u * WORKGROUP_SIZE, 0u, one_bin),
            empty,
            (past.count == 0u) & (past.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_counts_in_sequence(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count adds the last bin three times per lane. The second adds bin
    // `0` once from each even lane and must not see the first count's adds.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 3u; i++) {
        histogram_add(&pool, h, 32u);
    }
    histogram_finish(&pool, h, ctx);
    let first = histogram_read(&pool, h, 32u);
    histogram_begin(&pool, h, ctx);
    if lane % 2u == 0u {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let bottom = histogram_read(&pool, h, 0u);
    let top = histogram_read(&pool, h, 32u);
    // There are `(WORKGROUP_SIZE + 1) / 2` even lanes. With one bin, the last bin
    // is bin `0`. Writing out the even-lane count in each `select` avoids a
    // Naga rejection of a `let` binding here; see
    // docs/dev/issues/naga-select-override-let/README.md.
    let one_bin = 32u == 0u;
    return vec4(
            (first.count == 3u * WORKGROUP_SIZE) & (first.start == 0u),
            (bottom.count == (WORKGROUP_SIZE + 1u) / 2u) & (bottom.start == 0u),
            top.count == select(0u, (WORKGROUP_SIZE + 1u) / 2u, one_bin),
            top.start == select((WORKGROUP_SIZE + 1u) / 2u, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_mixed_with_collectives(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds bin `j % n` before and after a reduction and a one-shot count in
    // another range. Straight after the last read, a one-shot count in the same
    // range must start empty.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let rounds = WORKGROUP_SIZE / 33u;
    let rest = WORKGROUP_SIZE % 33u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, lane % 33u);
    let lanes = reduce_sum_u32(1u, ctx);
    let other = histogram(&pool, histogram_33_other(), 0u, 0u, ctx);
    histogram_add(&pool, h, lane % 33u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 33u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 2u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 2u * (query * rounds + min(query, rest));
    }
    // A reduction between reads leaves the totals in place.
    let lanes_again = reduce_sum_u32(1u, ctx);
    let past = histogram_read(&pool, h, 33u);
    bins_ok &= (lanes_again == WORKGROUP_SIZE) & (past.count == 0u)
        & (past.start == 2u * WORKGROUP_SIZE);
    let one_shot = histogram(&pool, h, 32u, 0u, ctx);
    let one_bin = 32u == 0u;
    return vec4(
            bins_ok,
            lanes == WORKGROUP_SIZE,
            (other.count == WORKGROUP_SIZE) & (other.start == 0u),
            (one_shot.count == select(0u, WORKGROUP_SIZE, one_bin)) & (one_shot.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_steps_preserve_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` through every step and reads it
    // back from the neighbouring lane after adding and after reading.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let after_add = scratch[neighbour] == 7u * neighbour + 3u;
    let range = histogram_read(&pool, h, 0u);
    let after_read = scratch[neighbour] == 7u * neighbour + 3u;
    // Release `ordinary scratch` for any later collective.
    workgroupBarrier();
    return vec4(range.count == WORKGROUP_SIZE, range.start == 0u, after_add, after_read);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 51u)
fn test_histogram_33_two_counts_live_at_once(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts in adjacent ranges run side by side: both begin, lanes add to each
    // in turn, and they finish in the opposite order. Lane `j` adds bin `j % n` of
    // the first twice and bin `j % 16` of the second, 16-bin one, three times.
    let lane = ctx.index;
    let a = histogram_33_histogram();
    let b = histogram_33_other();
    histogram_begin(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    for(var i = 0u; i < 3u; i++) {
        if i < 2u {
            histogram_add(&pool, a, lane % 33u);
        }
        histogram_add(&pool, b, lane % 16u);
    }
    histogram_finish(&pool, b, ctx);
    histogram_finish(&pool, a, ctx);
    let a_rounds = WORKGROUP_SIZE / 33u;
    let a_rest = WORKGROUP_SIZE % 33u;
    let b_rounds = WORKGROUP_SIZE / 16u;
    let b_rest = WORKGROUP_SIZE % 16u;
    var a_ok = true;
    for(var query = lane; query < 33u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, a, query);
        a_ok &= range.count == 2u * (a_rounds + select(0u, 1u, query < a_rest));
        a_ok &= range.start == 2u * (query * a_rounds + min(query, a_rest));
    }
    var b_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, b, query);
        b_ok &= range.count == 3u * (b_rounds + select(0u, 1u, query < b_rest));
        b_ok &= range.start == 3u * (query * b_rounds + min(query, b_rest));
    }
    let a_past = histogram_read(&pool, a, 33u);
    let b_past = histogram_read(&pool, b, 16u);
    return vec4(
            a_ok,
            b_ok,
            a_past.start == 2u * WORKGROUP_SIZE,
            b_past.start == 3u * WORKGROUP_SIZE,
        );
}

// The histogram that the `histogram_1` tests count in.
fn histogram_1_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 1u);
}

// A 16-bin histogram after `histogram_1_histogram`, for other counts.
fn histogram_1_other() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u + 1u, 16u);
}

// The bin of lane `lane`'s add number `i` in `test_histogram_1_varying_adds`.
// Adds `0` and `1` share a bin and add `2` uses another; bins `n` and `n + 1` are
// past the end.
fn histogram_1_varying_bin(lane: u32, i: u32) -> u32 {
    return (lane + (i / 2u) * 5u) % (1u + 2u);
}

// The expected `(start, count)` of bin `query` in `test_histogram_1_varying_adds`,
// found by replaying every lane's adds.
fn histogram_1_varying_expected(query: u32) -> vec2<u32> {
    var below = 0u;
    var at = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 4u; i++) {
            let b = histogram_1_varying_bin(j, i);
            if b < 1u {
                if b < query {
                    below++;
                } else if b == query {
                    at++;
                }
            }
        }
    }
    return vec2(below, at);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_varying_adds(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds `j % 4` times, so some lanes add nothing; each lane also adds
    // one far bin past the end. Lane `j` then reads bins `j`, `j + WORKGROUP_SIZE`,
    // ... up to the two bins past the end, each twice.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < lane % 4u; i++) {
        histogram_add(&pool, h, histogram_1_varying_bin(lane, i));
    }
    histogram_add(&pool, h, 4294967295u);
    histogram_finish(&pool, h, ctx);
    var first_ok = true;
    var again_ok = true;
    for(var query = lane; query < 1u + 2u; query += WORKGROUP_SIZE) {
        let expected = histogram_1_varying_expected(query);
        let range = histogram_read(&pool, h, query);
        let again = histogram_read(&pool, h, query);
        first_ok &= (range.start == expected.x) & (range.count == expected.y);
        again_ok &= (again.start == expected.x) & (again.count == expected.y);
    }
    return vec2(first_ok, again_ok);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_totals_above_lanes(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds bin `j % n` five times and bin `n` once. Bin `b` then holds
    // five adds per lane that maps to it.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let rounds = WORKGROUP_SIZE / 1u;
    let rest = WORKGROUP_SIZE % 1u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 5u; i++) {
        histogram_add(&pool, h, lane % 1u);
    }
    histogram_add(&pool, h, 1u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 1u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 5u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 5u * (query * rounds + min(query, rest));
    }
    let past = histogram_read(&pool, h, 1u);
    return vec2(bins_ok, (past.count == 0u) & (past.start == 5u * WORKGROUP_SIZE));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_begin_clears_earlier_count(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count leaves nonzero running totals in every bin. A second count
    // with no adds must then read zero everywhere.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let filled = histogram_read(&pool, h, 0u);
    histogram_begin(&pool, h, ctx);
    histogram_finish(&pool, h, ctx);
    var empty = true;
    for(var query = lane; query < 1u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        empty &= (range.count == 0u) & (range.start == 0u);
    }
    let past = histogram_read(&pool, h, 1u);
    // With one bin, the last bin is bin `0`.
    let one_bin = 0u == 0u;
    return vec4(
            filled.count == select(0u, 2u * WORKGROUP_SIZE, one_bin),
            filled.start == select(2u * WORKGROUP_SIZE, 0u, one_bin),
            empty,
            (past.count == 0u) & (past.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_counts_in_sequence(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count adds the last bin three times per lane. The second adds bin
    // `0` once from each even lane and must not see the first count's adds.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 3u; i++) {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let first = histogram_read(&pool, h, 0u);
    histogram_begin(&pool, h, ctx);
    if lane % 2u == 0u {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let bottom = histogram_read(&pool, h, 0u);
    let top = histogram_read(&pool, h, 0u);
    // There are `(WORKGROUP_SIZE + 1) / 2` even lanes. With one bin, the last bin
    // is bin `0`. Writing out the even-lane count in each `select` avoids a
    // Naga rejection of a `let` binding here; see
    // docs/dev/issues/naga-select-override-let/README.md.
    let one_bin = 0u == 0u;
    return vec4(
            (first.count == 3u * WORKGROUP_SIZE) & (first.start == 0u),
            (bottom.count == (WORKGROUP_SIZE + 1u) / 2u) & (bottom.start == 0u),
            top.count == select(0u, (WORKGROUP_SIZE + 1u) / 2u, one_bin),
            top.start == select((WORKGROUP_SIZE + 1u) / 2u, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_mixed_with_collectives(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds bin `j % n` before and after a reduction and a one-shot count in
    // another range. Straight after the last read, a one-shot count in the same
    // range must start empty.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let rounds = WORKGROUP_SIZE / 1u;
    let rest = WORKGROUP_SIZE % 1u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, lane % 1u);
    let lanes = reduce_sum_u32(1u, ctx);
    let other = histogram(&pool, histogram_1_other(), 0u, 0u, ctx);
    histogram_add(&pool, h, lane % 1u);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < 1u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 2u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 2u * (query * rounds + min(query, rest));
    }
    // A reduction between reads leaves the totals in place.
    let lanes_again = reduce_sum_u32(1u, ctx);
    let past = histogram_read(&pool, h, 1u);
    bins_ok &= (lanes_again == WORKGROUP_SIZE) & (past.count == 0u)
        & (past.start == 2u * WORKGROUP_SIZE);
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    let one_bin = 0u == 0u;
    return vec4(
            bins_ok,
            lanes == WORKGROUP_SIZE,
            (other.count == WORKGROUP_SIZE) & (other.start == 0u),
            (one_shot.count == select(0u, WORKGROUP_SIZE, one_bin)) & (one_shot.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_steps_preserve_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` through every step and reads it
    // back from the neighbouring lane after adding and after reading.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let after_add = scratch[neighbour] == 7u * neighbour + 3u;
    let range = histogram_read(&pool, h, 0u);
    let after_read = scratch[neighbour] == 7u * neighbour + 3u;
    // Release `ordinary scratch` for any later collective.
    workgroupBarrier();
    return vec4(range.count == WORKGROUP_SIZE, range.start == 0u, after_add, after_read);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 17u)
fn test_histogram_1_two_counts_live_at_once(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts in adjacent ranges run side by side: both begin, lanes add to each
    // in turn, and they finish in the opposite order. Lane `j` adds bin `j % n` of
    // the first twice and bin `j % 16` of the second, 16-bin one, three times.
    let lane = ctx.index;
    let a = histogram_1_histogram();
    let b = histogram_1_other();
    histogram_begin(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    for(var i = 0u; i < 3u; i++) {
        if i < 2u {
            histogram_add(&pool, a, lane % 1u);
        }
        histogram_add(&pool, b, lane % 16u);
    }
    histogram_finish(&pool, b, ctx);
    histogram_finish(&pool, a, ctx);
    let a_rounds = WORKGROUP_SIZE / 1u;
    let a_rest = WORKGROUP_SIZE % 1u;
    let b_rounds = WORKGROUP_SIZE / 16u;
    let b_rest = WORKGROUP_SIZE % 16u;
    var a_ok = true;
    for(var query = lane; query < 1u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, a, query);
        a_ok &= range.count == 2u * (a_rounds + select(0u, 1u, query < a_rest));
        a_ok &= range.start == 2u * (query * a_rounds + min(query, a_rest));
    }
    var b_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, b, query);
        b_ok &= range.count == 3u * (b_rounds + select(0u, 1u, query < b_rest));
        b_ok &= range.start == 3u * (query * b_rounds + min(query, b_rest));
    }
    let a_past = histogram_read(&pool, a, 1u);
    let b_past = histogram_read(&pool, b, 16u);
    return vec4(
            a_ok,
            b_ok,
            a_past.start == 2u * WORKGROUP_SIZE,
            b_past.start == 3u * WORKGROUP_SIZE,
        );
}

// The histogram that the `histogram_lanes` tests count in.
fn histogram_lanes_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(3u, WORKGROUP_SIZE);
}

// A 16-bin histogram after `histogram_lanes_histogram`, for other counts.
fn histogram_lanes_other() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(3u + WORKGROUP_SIZE, 16u);
}

// The bin of lane `lane`'s add number `i` in `test_histogram_lanes_varying_adds`.
// Adds `0` and `1` share a bin and add `2` uses another; bins `n` and `n + 1` are
// past the end.
fn histogram_lanes_varying_bin(lane: u32, i: u32) -> u32 {
    return (lane + (i / 2u) * 5u) % (WORKGROUP_SIZE + 2u);
}

// The expected `(start, count)` of bin `query` in `test_histogram_lanes_varying_adds`,
// found by replaying every lane's adds.
fn histogram_lanes_varying_expected(query: u32) -> vec2<u32> {
    var below = 0u;
    var at = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 4u; i++) {
            let b = histogram_lanes_varying_bin(j, i);
            if b < WORKGROUP_SIZE {
                if b < query {
                    below++;
                } else if b == query {
                    at++;
                }
            }
        }
    }
    return vec2(below, at);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_varying_adds(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds `j % 4` times, so some lanes add nothing; each lane also adds
    // one far bin past the end. Lane `j` then reads bins `j`, `j + WORKGROUP_SIZE`,
    // ... up to the two bins past the end, each twice.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < lane % 4u; i++) {
        histogram_add(&pool, h, histogram_lanes_varying_bin(lane, i));
    }
    histogram_add(&pool, h, 4294967295u);
    histogram_finish(&pool, h, ctx);
    var first_ok = true;
    var again_ok = true;
    for(var query = lane; query < WORKGROUP_SIZE + 2u; query += WORKGROUP_SIZE) {
        let expected = histogram_lanes_varying_expected(query);
        let range = histogram_read(&pool, h, query);
        let again = histogram_read(&pool, h, query);
        first_ok &= (range.start == expected.x) & (range.count == expected.y);
        again_ok &= (again.start == expected.x) & (again.count == expected.y);
    }
    return vec2(first_ok, again_ok);
}

@expects(vec2<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_totals_above_lanes(ctx: WorkgroupContext) -> vec2<bool> {
    // Lane `j` adds bin `j % n` five times and bin `n` once. Bin `b` then holds
    // five adds per lane that maps to it.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 5u; i++) {
        histogram_add(&pool, h, lane % WORKGROUP_SIZE);
    }
    histogram_add(&pool, h, WORKGROUP_SIZE);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < WORKGROUP_SIZE; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 5u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 5u * (query * rounds + min(query, rest));
    }
    let past = histogram_read(&pool, h, WORKGROUP_SIZE);
    return vec2(bins_ok, (past.count == 0u) & (past.start == 5u * WORKGROUP_SIZE));
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_begin_clears_earlier_count(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count leaves nonzero running totals in every bin. A second count
    // with no adds must then read zero everywhere.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let filled = histogram_read(&pool, h, (WORKGROUP_SIZE - 1u));
    histogram_begin(&pool, h, ctx);
    histogram_finish(&pool, h, ctx);
    var empty = true;
    for(var query = lane; query < WORKGROUP_SIZE; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        empty &= (range.count == 0u) & (range.start == 0u);
    }
    let past = histogram_read(&pool, h, WORKGROUP_SIZE);
    // With one bin, the last bin is bin `0`.
    let one_bin = (WORKGROUP_SIZE - 1u) == 0u;
    return vec4(
            filled.count == select(0u, 2u * WORKGROUP_SIZE, one_bin),
            filled.start == select(2u * WORKGROUP_SIZE, 0u, one_bin),
            empty,
            (past.count == 0u) & (past.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_counts_in_sequence(ctx: WorkgroupContext) -> vec4<bool> {
    // The first count adds the last bin three times per lane. The second adds bin
    // `0` once from each even lane and must not see the first count's adds.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < 3u; i++) {
        histogram_add(&pool, h, (WORKGROUP_SIZE - 1u));
    }
    histogram_finish(&pool, h, ctx);
    let first = histogram_read(&pool, h, (WORKGROUP_SIZE - 1u));
    histogram_begin(&pool, h, ctx);
    if lane % 2u == 0u {
        histogram_add(&pool, h, 0u);
    }
    histogram_finish(&pool, h, ctx);
    let bottom = histogram_read(&pool, h, 0u);
    let top = histogram_read(&pool, h, (WORKGROUP_SIZE - 1u));
    // There are `(WORKGROUP_SIZE + 1) / 2` even lanes. With one bin, the last bin
    // is bin `0`. Writing out the even-lane count in each `select` avoids a
    // Naga rejection of a `let` binding here; see
    // docs/dev/issues/naga-select-override-let/README.md.
    let one_bin = (WORKGROUP_SIZE - 1u) == 0u;
    return vec4(
            (first.count == 3u * WORKGROUP_SIZE) & (first.start == 0u),
            (bottom.count == (WORKGROUP_SIZE + 1u) / 2u) & (bottom.start == 0u),
            top.count == select(0u, (WORKGROUP_SIZE + 1u) / 2u, one_bin),
            top.start == select((WORKGROUP_SIZE + 1u) / 2u, 0u, one_bin),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_mixed_with_collectives(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds bin `j % n` before and after a reduction and a one-shot count in
    // another range. Straight after the last read, a one-shot count in the same
    // range must start empty.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, lane % WORKGROUP_SIZE);
    let lanes = reduce_sum_u32(1u, ctx);
    let other = histogram(&pool, histogram_lanes_other(), 0u, 0u, ctx);
    histogram_add(&pool, h, lane % WORKGROUP_SIZE);
    histogram_finish(&pool, h, ctx);
    var bins_ok = true;
    for(var query = lane; query < WORKGROUP_SIZE; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, query);
        bins_ok &= range.count == 2u * (rounds + select(0u, 1u, query < rest));
        bins_ok &= range.start == 2u * (query * rounds + min(query, rest));
    }
    // A reduction between reads leaves the totals in place.
    let lanes_again = reduce_sum_u32(1u, ctx);
    let past = histogram_read(&pool, h, WORKGROUP_SIZE);
    bins_ok &= (lanes_again == WORKGROUP_SIZE) & (past.count == 0u)
        & (past.start == 2u * WORKGROUP_SIZE);
    let one_shot = histogram(&pool, h, (WORKGROUP_SIZE - 1u), 0u, ctx);
    let one_bin = (WORKGROUP_SIZE - 1u) == 0u;
    return vec4(
            bins_ok,
            lanes == WORKGROUP_SIZE,
            (other.count == WORKGROUP_SIZE) & (other.start == 0u),
            (one_shot.count == select(0u, WORKGROUP_SIZE, one_bin)) & (one_shot.start == 0u),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_steps_preserve_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent keeps per-lane state in `ordinary scratch` through every step and reads it
    // back from the neighbouring lane after adding and after reading.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    scratch[lane] = 7u * lane + 3u;
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    let after_add = scratch[neighbour] == 7u * neighbour + 3u;
    let range = histogram_read(&pool, h, 0u);
    let after_read = scratch[neighbour] == 7u * neighbour + 3u;
    // Release `ordinary scratch` for any later collective.
    workgroupBarrier();
    return vec4(range.count == WORKGROUP_SIZE, range.start == 0u, after_add, after_read);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 1043u)
fn test_histogram_lanes_two_counts_live_at_once(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts in adjacent ranges run side by side: both begin, lanes add to each
    // in turn, and they finish in the opposite order. Lane `j` adds bin `j % n` of
    // the first twice and bin `j % 16` of the second, 16-bin one, three times.
    let lane = ctx.index;
    let a = histogram_lanes_histogram();
    let b = histogram_lanes_other();
    histogram_begin(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    for(var i = 0u; i < 3u; i++) {
        if i < 2u {
            histogram_add(&pool, a, lane % WORKGROUP_SIZE);
        }
        histogram_add(&pool, b, lane % 16u);
    }
    histogram_finish(&pool, b, ctx);
    histogram_finish(&pool, a, ctx);
    let a_rounds = WORKGROUP_SIZE / WORKGROUP_SIZE;
    let a_rest = WORKGROUP_SIZE % WORKGROUP_SIZE;
    let b_rounds = WORKGROUP_SIZE / 16u;
    let b_rest = WORKGROUP_SIZE % 16u;
    var a_ok = true;
    for(var query = lane; query < WORKGROUP_SIZE; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, a, query);
        a_ok &= range.count == 2u * (a_rounds + select(0u, 1u, query < a_rest));
        a_ok &= range.start == 2u * (query * a_rounds + min(query, a_rest));
    }
    var b_ok = true;
    for(var query = lane; query < 16u; query += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, b, query);
        b_ok &= range.count == 3u * (b_rounds + select(0u, 1u, query < b_rest));
        b_ok &= range.start == 3u * (query * b_rounds + min(query, b_rest));
    }
    let a_past = histogram_read(&pool, a, WORKGROUP_SIZE);
    let b_past = histogram_read(&pool, b, 16u);
    return vec4(
            a_ok,
            b_ok,
            a_past.start == 2u * WORKGROUP_SIZE,
            b_past.start == 3u * WORKGROUP_SIZE,
        );
}

// Two full tiles even with 128 active lanes, then seven bins left over.
// Repeating counts 1, 2, 3 shift the pattern between tiles.
// Leave a guard on each side of the histogram in the shared pool.
@expects(true)
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2061u)
fn test_histogram_chunk_carries(ctx: WorkgroupContext) -> bool {
    let h = RawWorkgroupHistogram(5u, 2055u);
    if ctx.index == 0u {
        atomicStore(&pool[4], 71u);
        atomicStore(&pool[2060], 97u);
    }
    histogram_begin(&pool, h, ctx);
    for(var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        for(var i = 0u; i <= b % 3u; i++) {
            histogram_add(&pool, h, b);
        }
    }
    histogram_finish(&pool, h, ctx);
    for(var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        let range = histogram_read(&pool, h, b);
        let r = b % 3u;
        let before = 6u * (b / 3u) + r * (r + 1u) / 2u;
        if range.start != before || range.count != r + 1u {
            return false;
        }
    }
    return atomicLoad(&pool[4]) == 71u && atomicLoad(&pool[2060]) == 97u;
}
