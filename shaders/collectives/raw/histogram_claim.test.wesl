// Generated from src/shaders/collectives/raw/histogram_claim.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram,
    histogram_add,
    histogram_begin,
    histogram_claim,
    histogram_claim_start,
    histogram_finish,
    histogram_read
};

var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

// Per-slot claim counts for tests with at most `WORKGROUP_SIZE` total claims,
// bounded by 1024. Each successful claim increments its slot's count
// atomically. After synchronization, checking that every expected slot has
// count `1` detects both duplicate claims and unclaimed slots.
var<workgroup> marks: array<atomic<u32>, 1024>;

// The histogram that the `histogram_16` tests count in.
fn histogram_16_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 16u);
}

// The pool word where the cursors of `histogram_16_histogram` start, right after it.
fn histogram_16_cursors() -> u32 {
    return 0u + 16u;
}

// The bin of lane `lane`'s add number `i` in `test_histogram_16_claims_fill_each_bin`.
// Bin `n` is past the end.
fn histogram_16_fill_bin(lane: u32, i: u32) -> u32 {
    return (lane + i * 7u) % (16u + 1u);
}

// The number of counted adds in `test_histogram_16_claims_fill_each_bin`, found
// by replaying every lane's adds.
fn histogram_16_fill_total() -> u32 {
    var total = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 3u; i++) {
            if histogram_16_fill_bin(j, i) < 16u {
                total++;
            }
        }
    }
    return total;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_claims_fill_each_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds `j % 3` times, then claims once per add for the same bins,
    // inside a branch that only some lanes take. Every slot below the total must
    // be claimed exactly once, each within its own bin's range.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let cursors = histogram_16_cursors();
    let adds = lane % 3u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < adds; i++) {
        histogram_add(&pool, h, histogram_16_fill_bin(lane, i));
    }
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let total = histogram_16_fill_total();
    var in_range = true;
    var past_ok = true;
    if adds != 0u {
        for(var i = 0u; i < adds; i++) {
            let bin = histogram_16_fill_bin(lane, i);
            let slot = histogram_claim(&pool, h, cursors, bin);
            if bin < 16u {
                let range = histogram_read(&pool, h, bin);
                in_range &= (slot >= range.start) & (slot - range.start < range.count);
                atomicAdd(&marks[min(slot, 1023u)], 1u);
            } else {
                past_ok &= slot == total;
            }
        }
    }
    workgroupBarrier();
    var once = true;
    for(var s = lane; s < total; s += WORKGROUP_SIZE) {
        once &= atomicLoad(&marks[s]) == 1u;
    }
    return vec4(in_range, past_ok, once, histogram_read(&pool, h, 16u).start == total);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_claims_past_the_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane adds bin `0` once. Lane `0` alone then claims bin `0` two more
    // times than its count: the claims run on past the bin's range in order, and
    // the bin's range reads the same afterwards.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let cursors = histogram_16_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    var in_order = true;
    var past = 0u;
    if lane == 0u {
        for(var i = 0u; i < WORKGROUP_SIZE + 2u; i++) {
            in_order &= histogram_claim(&pool, h, cursors, 0u) == i;
        }
        past = histogram_claim(&pool, h, cursors, 16u);
    }
    workgroupBarrier();
    let bottom = histogram_read(&pool, h, 0u);
    let after = histogram_read(&pool, h, 16u);
    return vec4(
            in_order,
            (lane != 0u) | (past == WORKGROUP_SIZE),
            (bottom.count == WORKGROUP_SIZE) & (bottom.start == 0u),
            (after.count == 0u) & (after.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_claims_restart_each_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts each add the last bin once per lane, with a one-shot count in the
    // same range in between. In the first count each lane claims twice, using up
    // the bin and more. The second count's claims must start again at the bin's
    // start, so each slot below `WORKGROUP_SIZE` is claimed exactly once.
    let lane = ctx.index;
    let h = histogram_16_histogram();
    let cursors = histogram_16_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 15u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let first_a = histogram_claim(&pool, h, cursors, 15u);
    let first_b = histogram_claim(&pool, h, cursors, 15u);
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 15u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let second = histogram_claim(&pool, h, cursors, 15u);
    let range = histogram_read(&pool, h, 15u);
    atomicAdd(&marks[min(second, 1023u)], 1u);
    workgroupBarrier();
    let once = atomicLoad(&marks[lane]) == 1u;
    return vec4(
            (first_a < 2u * WORKGROUP_SIZE) & (first_b < 2u * WORKGROUP_SIZE)
            & (first_a != first_b),
            one_shot.count == WORKGROUP_SIZE,
            (range.start == 0u) & (range.count == WORKGROUP_SIZE) & (second < WORKGROUP_SIZE),
            once,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 32u)
fn test_histogram_16_finished_count_becomes_cursors(ctx: WorkgroupContext) -> vec4<bool> {
    // A first count fills every bin of the histogram, and every lane reads it.
    // A second count, in the words after it, adds the last bin once per lane and
    // claims with the first count's words as its cursors, with no barrier between
    // the reads and `histogram_claim_start`. Each slot below `WORKGROUP_SIZE` must
    // be claimed exactly once, and the first count's reads must be its own.
    let lane = ctx.index;
    let a = histogram_16_histogram();
    let b = RawWorkgroupHistogram(histogram_16_cursors(), 16u);
    histogram_begin(&pool, a, ctx);
    for(var i = 0u; i < 4u; i++) {
        histogram_add(&pool, a, 15u);
    }
    histogram_finish(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    histogram_add(&pool, b, 15u);
    histogram_finish(&pool, b, ctx);
    // Read the first count straight before its words become cursors.
    let earlier = histogram_read(&pool, a, 15u);
    histogram_claim_start(&pool, b, a.first, ctx);
    let slot = histogram_claim(&pool, b, a.first, 15u);
    let range = histogram_read(&pool, b, 15u);
    atomicAdd(&marks[min(slot, 1023u)], 1u);
    workgroupBarrier();
    return vec4(
            (earlier.count == 4u * WORKGROUP_SIZE) & (earlier.start == 0u),
            (range.count == WORKGROUP_SIZE) & (range.start == 0u),
            slot < WORKGROUP_SIZE,
            atomicLoad(&marks[lane]) == 1u,
        );
}

// The histogram that the `histogram_257` tests count in.
fn histogram_257_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(5u, 257u);
}

// The pool word where the cursors of `histogram_257_histogram` start, right after it.
fn histogram_257_cursors() -> u32 {
    return 5u + 257u;
}

// The bin of lane `lane`'s add number `i` in `test_histogram_257_claims_fill_each_bin`.
// Bin `n` is past the end.
fn histogram_257_fill_bin(lane: u32, i: u32) -> u32 {
    return (lane + i * 7u) % (257u + 1u);
}

// The number of counted adds in `test_histogram_257_claims_fill_each_bin`, found
// by replaying every lane's adds.
fn histogram_257_fill_total() -> u32 {
    var total = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 3u; i++) {
            if histogram_257_fill_bin(j, i) < 257u {
                total++;
            }
        }
    }
    return total;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 519u)
fn test_histogram_257_claims_fill_each_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds `j % 3` times, then claims once per add for the same bins,
    // inside a branch that only some lanes take. Every slot below the total must
    // be claimed exactly once, each within its own bin's range.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let cursors = histogram_257_cursors();
    let adds = lane % 3u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < adds; i++) {
        histogram_add(&pool, h, histogram_257_fill_bin(lane, i));
    }
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let total = histogram_257_fill_total();
    var in_range = true;
    var past_ok = true;
    if adds != 0u {
        for(var i = 0u; i < adds; i++) {
            let bin = histogram_257_fill_bin(lane, i);
            let slot = histogram_claim(&pool, h, cursors, bin);
            if bin < 257u {
                let range = histogram_read(&pool, h, bin);
                in_range &= (slot >= range.start) & (slot - range.start < range.count);
                atomicAdd(&marks[min(slot, 1023u)], 1u);
            } else {
                past_ok &= slot == total;
            }
        }
    }
    workgroupBarrier();
    var once = true;
    for(var s = lane; s < total; s += WORKGROUP_SIZE) {
        once &= atomicLoad(&marks[s]) == 1u;
    }
    return vec4(in_range, past_ok, once, histogram_read(&pool, h, 257u).start == total);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 519u)
fn test_histogram_257_claims_past_the_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane adds bin `0` once. Lane `0` alone then claims bin `0` two more
    // times than its count: the claims run on past the bin's range in order, and
    // the bin's range reads the same afterwards.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let cursors = histogram_257_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    var in_order = true;
    var past = 0u;
    if lane == 0u {
        for(var i = 0u; i < WORKGROUP_SIZE + 2u; i++) {
            in_order &= histogram_claim(&pool, h, cursors, 0u) == i;
        }
        past = histogram_claim(&pool, h, cursors, 257u);
    }
    workgroupBarrier();
    let bottom = histogram_read(&pool, h, 0u);
    let after = histogram_read(&pool, h, 257u);
    return vec4(
            in_order,
            (lane != 0u) | (past == WORKGROUP_SIZE),
            (bottom.count == WORKGROUP_SIZE) & (bottom.start == 0u),
            (after.count == 0u) & (after.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 519u)
fn test_histogram_257_claims_restart_each_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts each add the last bin once per lane, with a one-shot count in the
    // same range in between. In the first count each lane claims twice, using up
    // the bin and more. The second count's claims must start again at the bin's
    // start, so each slot below `WORKGROUP_SIZE` is claimed exactly once.
    let lane = ctx.index;
    let h = histogram_257_histogram();
    let cursors = histogram_257_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 256u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let first_a = histogram_claim(&pool, h, cursors, 256u);
    let first_b = histogram_claim(&pool, h, cursors, 256u);
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 256u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let second = histogram_claim(&pool, h, cursors, 256u);
    let range = histogram_read(&pool, h, 256u);
    atomicAdd(&marks[min(second, 1023u)], 1u);
    workgroupBarrier();
    let once = atomicLoad(&marks[lane]) == 1u;
    return vec4(
            (first_a < 2u * WORKGROUP_SIZE) & (first_b < 2u * WORKGROUP_SIZE)
            & (first_a != first_b),
            one_shot.count == WORKGROUP_SIZE,
            (range.start == 0u) & (range.count == WORKGROUP_SIZE) & (second < WORKGROUP_SIZE),
            once,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 519u)
fn test_histogram_257_finished_count_becomes_cursors(ctx: WorkgroupContext) -> vec4<bool> {
    // A first count fills every bin of the histogram, and every lane reads it.
    // A second count, in the words after it, adds the last bin once per lane and
    // claims with the first count's words as its cursors, with no barrier between
    // the reads and `histogram_claim_start`. Each slot below `WORKGROUP_SIZE` must
    // be claimed exactly once, and the first count's reads must be its own.
    let lane = ctx.index;
    let a = histogram_257_histogram();
    let b = RawWorkgroupHistogram(histogram_257_cursors(), 257u);
    histogram_begin(&pool, a, ctx);
    for(var i = 0u; i < 4u; i++) {
        histogram_add(&pool, a, 256u);
    }
    histogram_finish(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    histogram_add(&pool, b, 256u);
    histogram_finish(&pool, b, ctx);
    // Read the first count straight before its words become cursors.
    let earlier = histogram_read(&pool, a, 256u);
    histogram_claim_start(&pool, b, a.first, ctx);
    let slot = histogram_claim(&pool, b, a.first, 256u);
    let range = histogram_read(&pool, b, 256u);
    atomicAdd(&marks[min(slot, 1023u)], 1u);
    workgroupBarrier();
    return vec4(
            (earlier.count == 4u * WORKGROUP_SIZE) & (earlier.start == 0u),
            (range.count == WORKGROUP_SIZE) & (range.start == 0u),
            slot < WORKGROUP_SIZE,
            atomicLoad(&marks[lane]) == 1u,
        );
}

// The histogram that the `histogram_33` tests count in.
fn histogram_33_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(2u, 33u);
}

// The pool word where the cursors of `histogram_33_histogram` start, right after it.
fn histogram_33_cursors() -> u32 {
    return 2u + 33u;
}

// The bin of lane `lane`'s add number `i` in `test_histogram_33_claims_fill_each_bin`.
// Bin `n` is past the end.
fn histogram_33_fill_bin(lane: u32, i: u32) -> u32 {
    return (lane + i * 7u) % (33u + 1u);
}

// The number of counted adds in `test_histogram_33_claims_fill_each_bin`, found
// by replaying every lane's adds.
fn histogram_33_fill_total() -> u32 {
    var total = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 3u; i++) {
            if histogram_33_fill_bin(j, i) < 33u {
                total++;
            }
        }
    }
    return total;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 68u)
fn test_histogram_33_claims_fill_each_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds `j % 3` times, then claims once per add for the same bins,
    // inside a branch that only some lanes take. Every slot below the total must
    // be claimed exactly once, each within its own bin's range.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let cursors = histogram_33_cursors();
    let adds = lane % 3u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < adds; i++) {
        histogram_add(&pool, h, histogram_33_fill_bin(lane, i));
    }
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let total = histogram_33_fill_total();
    var in_range = true;
    var past_ok = true;
    if adds != 0u {
        for(var i = 0u; i < adds; i++) {
            let bin = histogram_33_fill_bin(lane, i);
            let slot = histogram_claim(&pool, h, cursors, bin);
            if bin < 33u {
                let range = histogram_read(&pool, h, bin);
                in_range &= (slot >= range.start) & (slot - range.start < range.count);
                atomicAdd(&marks[min(slot, 1023u)], 1u);
            } else {
                past_ok &= slot == total;
            }
        }
    }
    workgroupBarrier();
    var once = true;
    for(var s = lane; s < total; s += WORKGROUP_SIZE) {
        once &= atomicLoad(&marks[s]) == 1u;
    }
    return vec4(in_range, past_ok, once, histogram_read(&pool, h, 33u).start == total);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 68u)
fn test_histogram_33_claims_past_the_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane adds bin `0` once. Lane `0` alone then claims bin `0` two more
    // times than its count: the claims run on past the bin's range in order, and
    // the bin's range reads the same afterwards.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let cursors = histogram_33_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    var in_order = true;
    var past = 0u;
    if lane == 0u {
        for(var i = 0u; i < WORKGROUP_SIZE + 2u; i++) {
            in_order &= histogram_claim(&pool, h, cursors, 0u) == i;
        }
        past = histogram_claim(&pool, h, cursors, 33u);
    }
    workgroupBarrier();
    let bottom = histogram_read(&pool, h, 0u);
    let after = histogram_read(&pool, h, 33u);
    return vec4(
            in_order,
            (lane != 0u) | (past == WORKGROUP_SIZE),
            (bottom.count == WORKGROUP_SIZE) & (bottom.start == 0u),
            (after.count == 0u) & (after.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 68u)
fn test_histogram_33_claims_restart_each_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts each add the last bin once per lane, with a one-shot count in the
    // same range in between. In the first count each lane claims twice, using up
    // the bin and more. The second count's claims must start again at the bin's
    // start, so each slot below `WORKGROUP_SIZE` is claimed exactly once.
    let lane = ctx.index;
    let h = histogram_33_histogram();
    let cursors = histogram_33_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 32u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let first_a = histogram_claim(&pool, h, cursors, 32u);
    let first_b = histogram_claim(&pool, h, cursors, 32u);
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 32u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let second = histogram_claim(&pool, h, cursors, 32u);
    let range = histogram_read(&pool, h, 32u);
    atomicAdd(&marks[min(second, 1023u)], 1u);
    workgroupBarrier();
    let once = atomicLoad(&marks[lane]) == 1u;
    return vec4(
            (first_a < 2u * WORKGROUP_SIZE) & (first_b < 2u * WORKGROUP_SIZE)
            & (first_a != first_b),
            one_shot.count == WORKGROUP_SIZE,
            (range.start == 0u) & (range.count == WORKGROUP_SIZE) & (second < WORKGROUP_SIZE),
            once,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 68u)
fn test_histogram_33_finished_count_becomes_cursors(ctx: WorkgroupContext) -> vec4<bool> {
    // A first count fills every bin of the histogram, and every lane reads it.
    // A second count, in the words after it, adds the last bin once per lane and
    // claims with the first count's words as its cursors, with no barrier between
    // the reads and `histogram_claim_start`. Each slot below `WORKGROUP_SIZE` must
    // be claimed exactly once, and the first count's reads must be its own.
    let lane = ctx.index;
    let a = histogram_33_histogram();
    let b = RawWorkgroupHistogram(histogram_33_cursors(), 33u);
    histogram_begin(&pool, a, ctx);
    for(var i = 0u; i < 4u; i++) {
        histogram_add(&pool, a, 32u);
    }
    histogram_finish(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    histogram_add(&pool, b, 32u);
    histogram_finish(&pool, b, ctx);
    // Read the first count straight before its words become cursors.
    let earlier = histogram_read(&pool, a, 32u);
    histogram_claim_start(&pool, b, a.first, ctx);
    let slot = histogram_claim(&pool, b, a.first, 32u);
    let range = histogram_read(&pool, b, 32u);
    atomicAdd(&marks[min(slot, 1023u)], 1u);
    workgroupBarrier();
    return vec4(
            (earlier.count == 4u * WORKGROUP_SIZE) & (earlier.start == 0u),
            (range.count == WORKGROUP_SIZE) & (range.start == 0u),
            slot < WORKGROUP_SIZE,
            atomicLoad(&marks[lane]) == 1u,
        );
}

// The histogram that the `histogram_1` tests count in.
fn histogram_1_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(0u, 1u);
}

// The pool word where the cursors of `histogram_1_histogram` start, right after it.
fn histogram_1_cursors() -> u32 {
    return 0u + 1u;
}

// The bin of lane `lane`'s add number `i` in `test_histogram_1_claims_fill_each_bin`.
// Bin `n` is past the end.
fn histogram_1_fill_bin(lane: u32, i: u32) -> u32 {
    return (lane + i * 7u) % (1u + 1u);
}

// The number of counted adds in `test_histogram_1_claims_fill_each_bin`, found
// by replaying every lane's adds.
fn histogram_1_fill_total() -> u32 {
    var total = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 3u; i++) {
            if histogram_1_fill_bin(j, i) < 1u {
                total++;
            }
        }
    }
    return total;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2u)
fn test_histogram_1_claims_fill_each_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds `j % 3` times, then claims once per add for the same bins,
    // inside a branch that only some lanes take. Every slot below the total must
    // be claimed exactly once, each within its own bin's range.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let cursors = histogram_1_cursors();
    let adds = lane % 3u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < adds; i++) {
        histogram_add(&pool, h, histogram_1_fill_bin(lane, i));
    }
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let total = histogram_1_fill_total();
    var in_range = true;
    var past_ok = true;
    if adds != 0u {
        for(var i = 0u; i < adds; i++) {
            let bin = histogram_1_fill_bin(lane, i);
            let slot = histogram_claim(&pool, h, cursors, bin);
            if bin < 1u {
                let range = histogram_read(&pool, h, bin);
                in_range &= (slot >= range.start) & (slot - range.start < range.count);
                atomicAdd(&marks[min(slot, 1023u)], 1u);
            } else {
                past_ok &= slot == total;
            }
        }
    }
    workgroupBarrier();
    var once = true;
    for(var s = lane; s < total; s += WORKGROUP_SIZE) {
        once &= atomicLoad(&marks[s]) == 1u;
    }
    return vec4(in_range, past_ok, once, histogram_read(&pool, h, 1u).start == total);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2u)
fn test_histogram_1_claims_past_the_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane adds bin `0` once. Lane `0` alone then claims bin `0` two more
    // times than its count: the claims run on past the bin's range in order, and
    // the bin's range reads the same afterwards.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let cursors = histogram_1_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    var in_order = true;
    var past = 0u;
    if lane == 0u {
        for(var i = 0u; i < WORKGROUP_SIZE + 2u; i++) {
            in_order &= histogram_claim(&pool, h, cursors, 0u) == i;
        }
        past = histogram_claim(&pool, h, cursors, 1u);
    }
    workgroupBarrier();
    let bottom = histogram_read(&pool, h, 0u);
    let after = histogram_read(&pool, h, 1u);
    return vec4(
            in_order,
            (lane != 0u) | (past == WORKGROUP_SIZE),
            (bottom.count == WORKGROUP_SIZE) & (bottom.start == 0u),
            (after.count == 0u) & (after.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2u)
fn test_histogram_1_claims_restart_each_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts each add the last bin once per lane, with a one-shot count in the
    // same range in between. In the first count each lane claims twice, using up
    // the bin and more. The second count's claims must start again at the bin's
    // start, so each slot below `WORKGROUP_SIZE` is claimed exactly once.
    let lane = ctx.index;
    let h = histogram_1_histogram();
    let cursors = histogram_1_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let first_a = histogram_claim(&pool, h, cursors, 0u);
    let first_b = histogram_claim(&pool, h, cursors, 0u);
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let second = histogram_claim(&pool, h, cursors, 0u);
    let range = histogram_read(&pool, h, 0u);
    atomicAdd(&marks[min(second, 1023u)], 1u);
    workgroupBarrier();
    let once = atomicLoad(&marks[lane]) == 1u;
    return vec4(
            (first_a < 2u * WORKGROUP_SIZE) & (first_b < 2u * WORKGROUP_SIZE)
            & (first_a != first_b),
            one_shot.count == WORKGROUP_SIZE,
            (range.start == 0u) & (range.count == WORKGROUP_SIZE) & (second < WORKGROUP_SIZE),
            once,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2u)
fn test_histogram_1_finished_count_becomes_cursors(ctx: WorkgroupContext) -> vec4<bool> {
    // A first count fills every bin of the histogram, and every lane reads it.
    // A second count, in the words after it, adds the last bin once per lane and
    // claims with the first count's words as its cursors, with no barrier between
    // the reads and `histogram_claim_start`. Each slot below `WORKGROUP_SIZE` must
    // be claimed exactly once, and the first count's reads must be its own.
    let lane = ctx.index;
    let a = histogram_1_histogram();
    let b = RawWorkgroupHistogram(histogram_1_cursors(), 1u);
    histogram_begin(&pool, a, ctx);
    for(var i = 0u; i < 4u; i++) {
        histogram_add(&pool, a, 0u);
    }
    histogram_finish(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    histogram_add(&pool, b, 0u);
    histogram_finish(&pool, b, ctx);
    // Read the first count straight before its words become cursors.
    let earlier = histogram_read(&pool, a, 0u);
    histogram_claim_start(&pool, b, a.first, ctx);
    let slot = histogram_claim(&pool, b, a.first, 0u);
    let range = histogram_read(&pool, b, 0u);
    atomicAdd(&marks[min(slot, 1023u)], 1u);
    workgroupBarrier();
    return vec4(
            (earlier.count == 4u * WORKGROUP_SIZE) & (earlier.start == 0u),
            (range.count == WORKGROUP_SIZE) & (range.start == 0u),
            slot < WORKGROUP_SIZE,
            atomicLoad(&marks[lane]) == 1u,
        );
}

// The histogram that the `histogram_lanes` tests count in.
fn histogram_lanes_histogram() -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(3u, WORKGROUP_SIZE);
}

// The pool word where the cursors of `histogram_lanes_histogram` start, right after it.
fn histogram_lanes_cursors() -> u32 {
    return 3u + WORKGROUP_SIZE;
}

// The bin of lane `lane`'s add number `i` in `test_histogram_lanes_claims_fill_each_bin`.
// Bin `n` is past the end.
fn histogram_lanes_fill_bin(lane: u32, i: u32) -> u32 {
    return (lane + i * 7u) % (WORKGROUP_SIZE + 1u);
}

// The number of counted adds in `test_histogram_lanes_claims_fill_each_bin`, found
// by replaying every lane's adds.
fn histogram_lanes_fill_total() -> u32 {
    var total = 0u;
    for(var j = 0u; j < WORKGROUP_SIZE; j++) {
        for(var i = 0u; i < j % 3u; i++) {
            if histogram_lanes_fill_bin(j, i) < WORKGROUP_SIZE {
                total++;
            }
        }
    }
    return total;
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2051u)
fn test_histogram_lanes_claims_fill_each_bin(ctx: WorkgroupContext) -> vec4<bool> {
    // Lane `j` adds `j % 3` times, then claims once per add for the same bins,
    // inside a branch that only some lanes take. Every slot below the total must
    // be claimed exactly once, each within its own bin's range.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let cursors = histogram_lanes_cursors();
    let adds = lane % 3u;
    histogram_begin(&pool, h, ctx);
    for(var i = 0u; i < adds; i++) {
        histogram_add(&pool, h, histogram_lanes_fill_bin(lane, i));
    }
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let total = histogram_lanes_fill_total();
    var in_range = true;
    var past_ok = true;
    if adds != 0u {
        for(var i = 0u; i < adds; i++) {
            let bin = histogram_lanes_fill_bin(lane, i);
            let slot = histogram_claim(&pool, h, cursors, bin);
            if bin < WORKGROUP_SIZE {
                let range = histogram_read(&pool, h, bin);
                in_range &= (slot >= range.start) & (slot - range.start < range.count);
                atomicAdd(&marks[min(slot, 1023u)], 1u);
            } else {
                past_ok &= slot == total;
            }
        }
    }
    workgroupBarrier();
    var once = true;
    for(var s = lane; s < total; s += WORKGROUP_SIZE) {
        once &= atomicLoad(&marks[s]) == 1u;
    }
    return vec4(in_range, past_ok, once, histogram_read(&pool, h, WORKGROUP_SIZE).start == total);
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2051u)
fn test_histogram_lanes_claims_past_the_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane adds bin `0` once. Lane `0` alone then claims bin `0` two more
    // times than its count: the claims run on past the bin's range in order, and
    // the bin's range reads the same afterwards.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let cursors = histogram_lanes_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, 0u);
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    var in_order = true;
    var past = 0u;
    if lane == 0u {
        for(var i = 0u; i < WORKGROUP_SIZE + 2u; i++) {
            in_order &= histogram_claim(&pool, h, cursors, 0u) == i;
        }
        past = histogram_claim(&pool, h, cursors, WORKGROUP_SIZE);
    }
    workgroupBarrier();
    let bottom = histogram_read(&pool, h, 0u);
    let after = histogram_read(&pool, h, WORKGROUP_SIZE);
    return vec4(
            in_order,
            (lane != 0u) | (past == WORKGROUP_SIZE),
            (bottom.count == WORKGROUP_SIZE) & (bottom.start == 0u),
            (after.count == 0u) & (after.start == WORKGROUP_SIZE),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2051u)
fn test_histogram_lanes_claims_restart_each_count(ctx: WorkgroupContext) -> vec4<bool> {
    // Two counts each add the last bin once per lane, with a one-shot count in the
    // same range in between. In the first count each lane claims twice, using up
    // the bin and more. The second count's claims must start again at the bin's
    // start, so each slot below `WORKGROUP_SIZE` is claimed exactly once.
    let lane = ctx.index;
    let h = histogram_lanes_histogram();
    let cursors = histogram_lanes_cursors();
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, (WORKGROUP_SIZE - 1u));
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let first_a = histogram_claim(&pool, h, cursors, (WORKGROUP_SIZE - 1u));
    let first_b = histogram_claim(&pool, h, cursors, (WORKGROUP_SIZE - 1u));
    let one_shot = histogram(&pool, h, 0u, 0u, ctx);
    histogram_begin(&pool, h, ctx);
    histogram_add(&pool, h, (WORKGROUP_SIZE - 1u));
    histogram_finish(&pool, h, ctx);
    histogram_claim_start(&pool, h, cursors, ctx);
    let second = histogram_claim(&pool, h, cursors, (WORKGROUP_SIZE - 1u));
    let range = histogram_read(&pool, h, (WORKGROUP_SIZE - 1u));
    atomicAdd(&marks[min(second, 1023u)], 1u);
    workgroupBarrier();
    let once = atomicLoad(&marks[lane]) == 1u;
    return vec4(
            (first_a < 2u * WORKGROUP_SIZE) & (first_b < 2u * WORKGROUP_SIZE)
            & (first_a != first_b),
            one_shot.count == WORKGROUP_SIZE,
            (range.start == 0u) & (range.count == WORKGROUP_SIZE) & (second < WORKGROUP_SIZE),
            once,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 2051u)
fn test_histogram_lanes_finished_count_becomes_cursors(ctx: WorkgroupContext) -> vec4<bool> {
    // A first count fills every bin of the histogram, and every lane reads it.
    // A second count, in the words after it, adds the last bin once per lane and
    // claims with the first count's words as its cursors, with no barrier between
    // the reads and `histogram_claim_start`. Each slot below `WORKGROUP_SIZE` must
    // be claimed exactly once, and the first count's reads must be its own.
    let lane = ctx.index;
    let a = histogram_lanes_histogram();
    let b = RawWorkgroupHistogram(histogram_lanes_cursors(), WORKGROUP_SIZE);
    histogram_begin(&pool, a, ctx);
    for(var i = 0u; i < 4u; i++) {
        histogram_add(&pool, a, (WORKGROUP_SIZE - 1u));
    }
    histogram_finish(&pool, a, ctx);
    histogram_begin(&pool, b, ctx);
    histogram_add(&pool, b, (WORKGROUP_SIZE - 1u));
    histogram_finish(&pool, b, ctx);
    // Read the first count straight before its words become cursors.
    let earlier = histogram_read(&pool, a, (WORKGROUP_SIZE - 1u));
    histogram_claim_start(&pool, b, a.first, ctx);
    let slot = histogram_claim(&pool, b, a.first, (WORKGROUP_SIZE - 1u));
    let range = histogram_read(&pool, b, (WORKGROUP_SIZE - 1u));
    atomicAdd(&marks[min(slot, 1023u)], 1u);
    workgroupBarrier();
    return vec4(
            (earlier.count == 4u * WORKGROUP_SIZE) & (earlier.start == 0u),
            (range.count == WORKGROUP_SIZE) & (range.start == 0u),
            slot < WORKGROUP_SIZE,
            atomicLoad(&marks[lane]) == 1u,
        );
}
