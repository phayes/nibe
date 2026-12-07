// Generated from src/shaders/collectives/histogram.wesl.j2. Do not edit.
//! Workgroup [histograms](https://en.wikipedia.org/wiki/Histogram): count how many values fall into each of a number of bins.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. A better design may come from WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180), which could size a histogram from its array type, or [module parameters](https://github.com/webgpu-tools/wesl-spec/pull/164), which could make the pool size a constant the linker sets.
//!
//! The caller provides the storage. It declares a `HistogramPool`, a workgroup
//! array of `HISTOGRAM_POOL_SIZE` atomic words, and describes each histogram with
//! a `Histogram`: a range of `bins` words starting at word `first` of the pool.
//! A pool can hold several histograms, of any sizes, at the same time.
//!
//! - `histogram`: every lane contributes one bin and asks about one bin; each
//!   receives a `BinRange`.
//! - `histogram_begin`, `_add`, `_finish` and `_read`: the same count in steps, so
//!   that each lane can add any number of values.
//! - `histogram_claim_start` and `histogram_claim`: hand out the slots of each
//!   bin's range one at a time, to fill per-bin lists after counting.
//! - `BinRange`: the asked-about bin's `count` and `start`, the number of values in
//!   lower bins.
//!
//! These functions take a pointer to the pool, so they need WGSL's
//! `unrestricted_pointer_parameters` language feature. They exist only when the
//! WESL flag `unrestricted_pointer_parameters` is set.
//!
//! The host sets `HISTOGRAM_POOL_SIZE` when it creates the pipeline; it has no
//! default. Re-export it from the entry point with `public import`, as for
//! `WORKGROUP_SIZE` (see `nibe_gpu::workgroup`). Each pool uses
//! `4 * HISTOGRAM_POOL_SIZE` bytes of workgroup storage, rounded up to a multiple
//! of 16. Declare pools with the `HistogramPool` alias, not an `array` type
//! written out: Naga treats the two as different types.
//!
//! This entry point counts the low four bits of each key and stores all 16 counts,
//! as one block of a [radix sort](https://en.wikipedia.org/wiki/Radix_sort) does.
//! The host sets `HISTOGRAM_POOL_SIZE` to at least 16:
//!
//! ```wesl
//! public import nibe_gpu::workgroup::WORKGROUP_SIZE;
//! public import nibe_gpu::collectives::histogram::HISTOGRAM_POOL_SIZE;
//! import nibe_gpu::workgroup::WorkgroupContext;
//! import nibe_gpu::collectives::histogram::{Histogram, HistogramPool, histogram};
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> counts: array<u32, 16>;
//!
//! var<workgroup> pool: HistogramPool;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     let digits = Histogram(0u, 16u);
//!     // Lanes past the end of `keys` pass bin `16`, which is not counted.
//!     var digit = 16u;
//!     if ctx.index < arrayLength(&keys) {
//!         digit = keys[ctx.index] & 15u;
//!     }
//!     // Each lane asks about one bin per call. Workgroups smaller than 16 lanes
//!     // call again for the remaining bins; every lane runs the same rounds.
//!     for (var first = 0u; first < 16u; first += WORKGROUP_SIZE) {
//!         let bin = first + ctx.index;
//!         let range = histogram(&pool, digits, digit, bin, ctx);
//!         if bin < 16u {
//!             counts[bin] = range.count;
//!         }
//!     }
//! }
//! ```
//!
//! - Dispatch one workgroup. Only the first `WORKGROUP_SIZE` keys are counted.
//! - Every lane must call `histogram`, in the same order, passing its entry
//!   point's `ctx`. Lanes with nothing to count pass a bin past the last one.
//! - To place each lane among the others grouped by bin, ask about the lane's own
//!   bin: `histogram(&pool, digits, digit, digit, ctx).start` is where that bin
//!   begins.
//!
//! To count a varying number of values per lane, accumulate in steps. With
//! claims, the same steps group items by bin, as a [counting sort](https://en.wikipedia.org/wiki/Counting_sort) does: count
//! the items in each bin, lay the bins out one after another, then fill each
//! bin's range. This entry point builds a list of neighbours for each vertex
//! below 256, in [compressed sparse row](https://en.wikipedia.org/wiki/Sparse_matrix#Compressed_sparse_row_%28CSR,_CRS_or_Yale_format%29) (CSR) form.
//! The host sets `HISTOGRAM_POOL_SIZE` to at least 512, for the counts and the
//! claim cursors:
//!
//! ```wesl
//! public import nibe_gpu::workgroup::WORKGROUP_SIZE;
//! public import nibe_gpu::collectives::histogram::HISTOGRAM_POOL_SIZE;
//! import nibe_gpu::workgroup::WorkgroupContext;
//! import nibe_gpu::collectives::histogram::{
//!     Histogram,
//!     HistogramPool,
//!     histogram_add,
//!     histogram_begin,
//!     histogram_claim,
//!     histogram_claim_start,
//!     histogram_finish,
//!     histogram_read,
//! };
//!
//! @group(0) @binding(0) var<storage, read> edges: array<vec2<u32>>;
//! @group(0) @binding(1) var<storage, read_write> row_starts: array<u32, 257>;
//! @group(0) @binding(2) var<storage, read_write> neighbours: array<u32>;
//!
//! var<workgroup> pool: HistogramPool;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     // Words 0 to 255 hold the counts; words 256 to 511 the claim cursors.
//!     let degrees = Histogram(0u, 256u);
//!     let cursors = 256u;
//!     // Count: each lane counts both endpoints of every `WORKGROUP_SIZE`th edge.
//!     // Vertices from 256 up are past the last bin and not counted.
//!     histogram_begin(&pool, degrees, ctx);
//!     for (var e = ctx.index; e < arrayLength(&edges); e += WORKGROUP_SIZE) {
//!         histogram_add(&pool, degrees, edges[e].x);
//!         histogram_add(&pool, degrees, edges[e].y);
//!     }
//!     // Plan: give each vertex a row of `neighbours` as long as its count.
//!     histogram_finish(&pool, degrees, ctx);
//!     // Fill: each endpoint claims a slot in its own row for the other endpoint.
//!     histogram_claim_start(&pool, degrees, cursors, ctx);
//!     for (var e = ctx.index; e < arrayLength(&edges); e += WORKGROUP_SIZE) {
//!         let edge = edges[e];
//!         if edge.x < 256u {
//!             neighbours[histogram_claim(&pool, degrees, cursors, edge.x)] = edge.y;
//!         }
//!         if edge.y < 256u {
//!             neighbours[histogram_claim(&pool, degrees, cursors, edge.y)] = edge.x;
//!         }
//!     }
//!     // Vertex `v`'s neighbours are `neighbours[row_starts[v]]` up to
//!     // `neighbours[row_starts[v + 1]]`, in no particular order. Bin 256 is past
//!     // the last, so its start is the total.
//!     for (var v = ctx.index; v <= 256u; v += WORKGROUP_SIZE) {
//!         row_starts[v] = histogram_read(&pool, degrees, v).start;
//!     }
//! }
//! ```
//!
//! - Dispatch exactly one workgroup. Every workgroup handles all the edges and
//!   claims slots in its own order, so with more than one, a row can end up
//!   with one neighbour twice and another missing.
//! - `neighbours` needs at least `row_starts[256]` elements: one for each
//!   endpoint below 256, so at most two per edge.
//!
//! A count runs these steps in order:
//!
//! 1. `histogram_begin` sets every bin to zero.
//! 2. `histogram_add` adds one to a bin. Any lane may call it any number of
//!    times, including none.
//! 3. `histogram_finish` turns the counts into running totals. From here until
//!    the histogram's words are used again, `histogram_read` returns a bin's
//!    `BinRange`. Any lane may call it any number of times.
//! 4. Optionally, `histogram_claim_start`, once. After it, `histogram_claim`
//!    returns the next unclaimed slot of a bin's range. Any lane may call it any
//!    number of times, mixed with reads.
//!
//! Every function takes the pool and the `Histogram` that describes the count:
//!
//! - Pass the same pool and the same `Histogram` values to every step of a count.
//! - `bins` must be at least `1`, and `first` at most `HISTOGRAM_POOL_SIZE - bins`.
//! - Histograms whose counts are in use at the same time must not share words.
//!   Each count is in use from its `histogram_begin` until the workgroup's next
//!   barrier after its last read or claim.
//! - `histogram_begin`, `histogram_finish`, `histogram_claim_start` and
//!   `histogram` are workgroup collectives. Their `Histogram` and cursor offset
//!   must be workgroup-uniform as the WGSL compiler sees it: constants, values
//!   from a uniform buffer, or values read with `workgroupUniformLoad`. A value
//!   loaded from a read-write storage buffer or with an ordinary workgroup load
//!   is not, even when every lane loads the same value.
//! - These collectives include every barrier the steps need, so adds, reads and
//!   claims need none of their own, and one count may follow another directly.
//!   Claiming costs one more barrier, in `histogram_claim_start`.
//! - `histogram_add`, `histogram_read` and `histogram_claim` are invocation-local
//!   and may run in non-uniform control flow.
//! - Other collectives, including counts in other ranges, may run between the
//!   steps.
//! - Before writing a histogram's words with anything other than
//!   `histogram_begin` or `histogram_claim_start`, every lane must pass a
//!   `workgroupBarrier()` after its last read or claim of that count.

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};

/// The number of atomic words in a `HistogramPool`. The host must set it when
/// it creates the pipeline; it has no default.
@if(unrestricted_pointer_parameters)
public override HISTOGRAM_POOL_SIZE: u32;

/// Workgroup storage for histograms: `HISTOGRAM_POOL_SIZE` atomic words. Declare
/// it as `var<workgroup> pool: HistogramPool;`.
@if(unrestricted_pointer_parameters)
public alias HistogramPool = array<atomic<u32>, HISTOGRAM_POOL_SIZE>;

/// A histogram's place in a `HistogramPool`: `bins` words starting at word
/// `first`, one per bin.
@if(unrestricted_pointer_parameters)
public struct Histogram {
    /// The pool word that holds bin `0`.
    first: u32,
    /// The number of bins, at least `1`. Bin numbers from `bins` up are past the
    /// last bin.
    bins: u32,
}

/// The result of a histogram query for one bin.
@if(unrestricted_pointer_parameters)
public struct BinRange {
    /// The number of values counted in smaller bins. Grouping the counted values
    /// by bin in ascending order, the asked-about bin begins here.
    start: u32,
    /// The number of values counted in the asked-about bin.
    count: u32,
}

// The number of lanes in lane `0`'s subgroup, published by `histogram_finish` so
// that every lane reads it as a workgroup-uniform chunk size.
@if(unrestricted_pointer_parameters && subgroups)
var<workgroup> histogram_chunk: u32;

/// Starts a count in histogram `h` of `pool`, with every bin at zero.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow, with the same
///   workgroup-uniform `h`, passing the entry point's `WorkgroupContext`
///   unchanged as `ctx`;
/// - give `h` at least one bin, lying entirely within the pool.
///
/// When it returns, any lane may call `histogram_add` with `h`, and earlier
/// counts in `h`'s words can no longer be read.
@if(unrestricted_pointer_parameters)
public fn histogram_begin(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    // Every lane has finished reading whatever used these words before any bin is
    // cleared. This leading barrier releases the previous count, so reads and the
    // one-shot function end without one.
    workgroupBarrier();
    for(var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        atomicStore(&(*pool)[h.first + b], 0u);
    }
    // Every bin is zero before any lane adds.
    workgroupBarrier();
}

/// Adds one to `bin` of the count in histogram `h` of `pool` started by
/// `histogram_begin`.
/// Invocation-local; compute stage only.
///
/// - Any lane may call it any number of times, in any control flow, until the
///   workgroup calls `histogram_finish`.
/// - A `bin` of `h.bins` or more is ignored.
/// - Adds are atomic; adds from different lanes need no ordering.
@if(unrestricted_pointer_parameters)
public fn histogram_add(pool: ptr<workgroup, HistogramPool>, h: Histogram, bin: u32) {
    require_workgroup_config();
    if bin < h.bins {
        atomicAdd(&(*pool)[h.first + bin], 1u);
    }
}

/// Ends the adds of the count in histogram `h` of `pool`, so that
/// `histogram_read` can return each bin's range.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - call from every lane, in workgroup-uniform control flow, with the same
///   workgroup-uniform `h` as `histogram_begin`, passing the entry point's
///   `WorkgroupContext` unchanged as `ctx`;
/// - call it once per count, after `histogram_begin`.
///
/// When it returns, every lane's adds are counted.
///
/// Cost: 2 workgroup barriers, with one lane walking all `h.bins` bins between
/// them (one subgroup with `subgroups`).
///
/// With `subgroups`, also uses one 4-byte workgroup variable per entry point,
/// which counts as 16 bytes toward the device's workgroup storage limit.
@if(unrestricted_pointer_parameters)
public fn histogram_finish(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    // Lane `0`'s subgroup turns counts into running totals, one chunk of bins
    // per step, each lane handling the bin at its `rank` in the chunk. Each lane
    // reads and writes only its own bin, so chunks need no barriers. Every
    // subgroup runs the subgroup operations; only the writer touches bins.
    @if(subgroups) {
        let rank = subgroupExclusiveAdd(1u);
        let lanes = subgroupAdd(1u);
        let writer = subgroupAny(ctx.index == 0u);
        if ctx.index == 0u {
            histogram_chunk = lanes;
        }
        // Every lane's adds land, and the chunk size is visible, before the totals.
        let chunk = workgroupUniformLoad(&histogram_chunk);
        var carried = 0u;
        for(var base = 0u; base < h.bins; base += chunk) {
            let b = base + rank;
            let owned = writer && b < h.bins;
            var count = 0u;
            if owned {
                count = atomicLoad(&(*pool)[h.first + b]);
            }
            let through = carried + subgroupInclusiveAdd(count);
            if owned {
                atomicStore(&(*pool)[h.first + b], through);
            }
            carried += subgroupAdd(count);
        }
    }
    @if(!subgroups) {
        // Every lane's adds land before lane `0` totals them.
        workgroupBarrier();
        if ctx.index == 0u {
            var running = 0u;
            for(var b = 0u; b < h.bins; b++) {
                running += atomicLoad(&(*pool)[h.first + b]);
                atomicStore(&(*pool)[h.first + b], running);
            }
        }
    }
    // The totals are complete before any lane reads.
    workgroupBarrier();
}

/// Returns the range of bin `query` in the count in histogram `h` of `pool`
/// ended by `histogram_finish`.
/// Invocation-local; compute stage only.
///
/// Any lane may call it any number of times, in any control flow, until `h`'s
/// words are used again. Other collectives may run between reads.
///
/// - Below `h.bins`: `count` is the number of adds to bin `query`, and `start` is
///   the number of adds to smaller bins.
/// - `h.bins` or more: `count` is `0` and `start` is the number of counted adds.
///
/// Both fields wrap modulo 2^32. `count` is exact while its bin receives fewer
/// than 2^32 adds; `start` is exact while the bins it covers receive fewer than
/// 2^32 adds in all.
@if(unrestricted_pointer_parameters)
public fn histogram_read(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    query: u32,
) -> BinRange {
    require_workgroup_config();
    let through = atomicLoad(&(*pool)[h.first + min(query, h.bins - 1u)]);
    var before = through;
    if query < h.bins {
        before = 0u;
        if query > 0u {
            before = atomicLoad(&(*pool)[h.first + query - 1u]);
        }
    }
    return BinRange(before, through - before);
}

/// Prepares to hand out the slots of each bin's range in histogram `h` of `pool`
/// with `histogram_claim`, with no slot claimed yet. The claim cursors are the
/// `h.bins` pool words starting at word `cursors`.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - call from every lane, in workgroup-uniform control flow, with the same
///   workgroup-uniform `h` as `histogram_finish` and the same workgroup-uniform
///   `cursors`, passing the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - call it at most once per count, after `histogram_finish`;
/// - place the cursors entirely within the pool, sharing no words with `h` or
///   with any other count in use.
///
/// Reads may come before it, during it and after it. It costs two workgroup
/// barriers: the first releases whatever last used the cursors' words.
@if(unrestricted_pointer_parameters)
public fn histogram_claim_start(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    cursors: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    // Every lane has finished with whatever used the cursors' words before any
    // is cleared.
    workgroupBarrier();
    for(var b = ctx.index; b < h.bins; b += WORKGROUP_SIZE) {
        atomicStore(&(*pool)[cursors + b], 0u);
    }
    // Every cursor is zero before any lane claims.
    workgroupBarrier();
}

/// Returns the next unclaimed slot of bin `bin`'s range in the count in histogram
/// `h` of `pool`: `start` for the first claim, then `start + 1`, and so on.
/// Invocation-local; compute stage only.
///
/// - Call it only after the workgroup's `histogram_claim_start` for this count,
///   with the same `h` and `cursors`.
/// - Any lane may call it any number of times, in any control flow, until `h`'s
///   or the cursors' words are used again. Claims are atomic and come in no
///   particular order between lanes.
/// - Claiming leaves `histogram_read`'s results unchanged.
/// - The first `count` claims of a bin return each slot from `start` up to
///   `start + count - 1` exactly once. Further claims keep counting up, into the
///   next bins' ranges and past the total, wrapping modulo 2^32.
/// - A `bin` of `h.bins` or more claims nothing and returns the number of counted
///   adds.
@if(unrestricted_pointer_parameters)
public fn histogram_claim(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    cursors: u32,
    bin: u32,
) -> u32 {
    require_workgroup_config();
    if bin >= h.bins {
        return atomicLoad(&(*pool)[h.first + h.bins - 1u]);
    }
    var start = 0u;
    if bin > 0u {
        start = atomicLoad(&(*pool)[h.first + bin - 1u]);
    }
    return start + atomicAdd(&(*pool)[cursors + bin], 1u);
}

/// Counts how many lanes pass each `bin` below `h.bins` into histogram `h` of
/// `pool`, and returns the range of bin `query`.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order,
///   with the same workgroup-uniform `h`;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - give `h` at least one bin, lying entirely within the pool;
/// - pass a `bin` of `h.bins` or more from inactive lanes. Such lanes are not counted.
///
/// Each lane may pass a different `query`:
///
/// - Below `h.bins`: `count` is the number of lanes that passed `query` as `bin`,
///   and `start` is the number that passed a smaller bin.
/// - `h.bins` or more: `count` is `0` and `start` is the number of counted lanes.
///
/// Counts never exceed `WORKGROUP_SIZE`. Each call counts afresh; earlier calls
/// don't contribute. To count several values per lane, use `histogram_begin`
/// and the steps after it. To read every bin when `WORKGROUP_SIZE` is below
/// `h.bins`, call again with other queries, as the first module example does.
///
/// Results may differ between lanes and are not workgroup-uniform. The count
/// stays in `h`'s words: before writing them other than with `histogram_begin`
/// or `histogram_claim_start`, every lane must pass a `workgroupBarrier()`.
///
/// With `subgroups`, also uses the 4-byte workgroup variable of
/// `histogram_finish`, which counts as 16 bytes.
@if(unrestricted_pointer_parameters)
public fn histogram(
    pool: ptr<workgroup, HistogramPool>,
    h: Histogram,
    bin: u32,
    query: u32,
    ctx: WorkgroupContext,
) -> BinRange {
    require_workgroup_config();
    histogram_begin(pool, h, ctx);
    histogram_add(pool, h, bin);
    histogram_finish(pool, h, ctx);
    // No release barrier after the read: every later write to these words through
    // this module starts with a barrier, and the caller documents its own.
    return histogram_read(pool, h, query);
}
