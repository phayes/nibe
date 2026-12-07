// Prototype: a workgroup histogram over plain `u32` storage, with no atomics.
//
// Counts and claim cursors use the same layout as
// `nibe_gpu::collectives::histogram`, but in an `array<u32, ATOMIC_SCRATCH_SIZE>`
// that could come from an arena. Adds and claims are workgroup collectives: each
// call stages at most one item per lane (a bin of `h.bins` or more means "no
// item"), and every lane must make every call, in workgroup-uniform control flow.
//
// Two ways to count a round:
//
// - `pairs`: every lane compares its bin with every staged bin. Any bin count.
// - `chunks`: a table of per-chunk counts. Requires `h.bins <= WORKGROUP_SIZE`.
//
// Claims hand out each bin's slots in (round, `ctx.index`) order.

import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::histogram::{Histogram, BinRange};

// One word per lane: a round's staged bins, then (for `chunks`) its count table.
var<workgroup> plain_stage: array<u32, WORKGROUP_SIZE>;

// Starts a count in `h` with every bin at zero. Workgroup collective.
fn plain_begin(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, ctx: WorkgroupContext) {
    // Every lane has finished with these words before any is cleared.
    workgroupBarrier();
    for (var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        (*pool)[h.first + b] = 0u;
    }
    workgroupBarrier();
}

// Turns `h`'s counts into running totals, as the atomic module's non-subgroup
// path does. Workgroup collective.
fn plain_finish(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, ctx: WorkgroupContext) {
    // Every lane's last count has landed before lane 0 totals them.
    workgroupBarrier();
    if ctx.index == 0u {
        var running = 0u;
        for (var b = 0u; b < h.bins; b++) {
            running += (*pool)[h.first + b];
            (*pool)[h.first + b] = running;
        }
    }
    workgroupBarrier();
}

// Returns bin `query`'s range after `plain_finish`. Invocation-local.
fn plain_read(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, query: u32) -> BinRange {
    let through = (*pool)[h.first + min(query, h.bins - 1u)];
    var before = through;
    if query < h.bins {
        before = 0u;
        if query > 0u {
            before = (*pool)[h.first + query - 1u];
        }
    }
    return BinRange(before, through - before);
}

// Zeroes the `h.bins` claim cursors starting at word `cursors`. Cursors count
// claims relative to each bin's start. Workgroup collective.
fn plain_claim_start(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, cursors: u32, ctx: WorkgroupContext) {
    workgroupBarrier();
    for (var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        (*pool)[cursors + b] = 0u;
    }
    workgroupBarrier();
}

// ---------------------------------------------------------------------------
// Pairs: any bin count.

// Stages `bin` and returns how many lanes staged the same bin below this lane
// (`x`) and above it (`y`). Leaves `plain_stage` to be released by the caller.
fn plain_pairs(bin: u32, ctx: WorkgroupContext) -> vec2u {
    let lane = ctx.index;
    plain_stage[lane] = bin;
    workgroupBarrier();
    var below = 0u;
    for (var other = 0u; other < lane; other++) {
        below += select(0u, 1u, plain_stage[other] == bin);
    }
    var above = 0u;
    for (var other = lane + 1u; other < WORKGROUP_SIZE; other++) {
        above += select(0u, 1u, plain_stage[other] == bin);
    }
    return vec2u(below, above);
}

// Adds one item per lane to `h`. Workgroup collective; 2 barriers.
fn plain_add_pairs(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, bin: u32, ctx: WorkgroupContext) {
    let pairs = plain_pairs(bin, ctx);
    // Releases `plain_stage`.
    workgroupBarrier();
    // The last lane with each bin is that bin's only writer this round.
    if bin < h.bins && pairs.y == 0u {
        (*pool)[h.first + bin] += pairs.x + 1u;
    }
}

// Claims one slot per lane in `h`; a bin of `h.bins` or more gets the total.
// Workgroup collective; 2 barriers.
fn plain_claim_pairs(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, cursors: u32, bin: u32, ctx: WorkgroupContext) -> u32 {
    let pairs = plain_pairs(bin, ctx);
    let range = plain_read(pool, h, bin);
    var slot = range.start;
    if bin < h.bins {
        slot += (*pool)[cursors + bin] + pairs.x;
    }
    // Releases `plain_stage`, and every cursor read precedes the updates.
    workgroupBarrier();
    if bin < h.bins && pairs.y == 0u {
        (*pool)[cursors + bin] += pairs.x + 1u;
    }
    return slot;
}

// ---------------------------------------------------------------------------
// Chunks: `h.bins <= WORKGROUP_SIZE`.
//
// The lanes form `rows = WORKGROUP_SIZE / h.bins` chunks of `span` consecutive
// lanes. Table entry `c * h.bins + b`, computed by the lane of that index,
// counts bin `b` in chunk `c`, so the table fits in `plain_stage`.

// Stages `bin`, then leaves the count table in `plain_stage`, visible to every
// lane. With `ranked`, returns the number of lanes earlier in this lane's chunk
// with the same bin; otherwise returns 0. 3 barriers.
fn plain_table(h: Histogram, bin: u32, ranked: bool, ctx: WorkgroupContext) -> u32 {
    let lane = ctx.index;
    let rows = WORKGROUP_SIZE / h.bins;
    let span = (WORKGROUP_SIZE + rows - 1u) / rows;
    plain_stage[lane] = bin;
    workgroupBarrier();

    // This lane's table entry, if it has one.
    var count = 0u;
    if lane < rows * h.bins {
        let chunk = lane / h.bins;
        let wanted = lane - chunk * h.bins;
        let end = min(chunk * span + span, WORKGROUP_SIZE);
        for (var other = chunk * span; other < end; other++) {
            count += select(0u, 1u, plain_stage[other] == wanted);
        }
    }

    // This lane's rank within its own chunk.
    var rank = 0u;
    if ranked {
        for (var other = (lane / span) * span; other < lane; other++) {
            rank += select(0u, 1u, plain_stage[other] == bin);
        }
    }

    // The staged bins are dead; the table replaces them.
    workgroupBarrier();
    plain_stage[lane] = count;
    workgroupBarrier();
    return rank;
}

// Adds one item per lane to `h`. Workgroup collective; 4 barriers.
fn plain_add_chunks(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, bin: u32, ctx: WorkgroupContext) {
    _ = plain_table(h, bin, false, ctx);
    // Lane `b` sums bin `b`'s column.
    if ctx.index < h.bins {
        let rows = WORKGROUP_SIZE / h.bins;
        var sum = 0u;
        for (var chunk = 0u; chunk < rows; chunk++) {
            sum += plain_stage[chunk * h.bins + ctx.index];
        }
        (*pool)[h.first + ctx.index] += sum;
    }
    // Releases `plain_stage`.
    workgroupBarrier();
}

// Claims one slot per lane in `h`; a bin of `h.bins` or more gets the total.
// Workgroup collective; 5 barriers.
fn plain_claim_chunks(pool: ptr<workgroup, array<u32, ATOMIC_SCRATCH_SIZE>>, h: Histogram, cursors: u32, bin: u32, ctx: WorkgroupContext) -> u32 {
    let rank = plain_table(h, bin, true, ctx);
    let rows = WORKGROUP_SIZE / h.bins;
    let span = (WORKGROUP_SIZE + rows - 1u) / rows;

    // Lane `b` turns bin `b`'s column into each chunk's first cursor.
    if ctx.index < h.bins {
        var running = (*pool)[cursors + ctx.index];
        for (var chunk = 0u; chunk < rows; chunk++) {
            let entry = chunk * h.bins + ctx.index;
            let count = plain_stage[entry];
            plain_stage[entry] = running;
            running += count;
        }
        (*pool)[cursors + ctx.index] = running;
    }
    workgroupBarrier();

    let range = plain_read(pool, h, bin);
    var slot = range.start;
    if bin < h.bins {
        slot += plain_stage[(ctx.index / span) * h.bins + bin] + rank;
    }
    // Releases `plain_stage`.
    workgroupBarrier();
    return slot;
}
