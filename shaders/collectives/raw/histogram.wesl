// Generated from src/shaders/collectives/raw/histogram.wesl.j2. Do not edit.
//! Count items by bin within a compute workgroup, then use the counts to
//! reserve a contiguous output range for each bin. Typical uses include counting
//! radix digits, grouping items by category, and building neighbour lists.
//!
//! You assign each item a `u32` bin number. Choose the interface to match your input:
//!
//! - Use [`histogram`] when each invocation contributes at most one item.
//! - Use [`histogram_begin`], [`histogram_add`], and [`histogram_finish`] when
//!   invocations contribute several items or different numbers of items.
//! - After counting, use [`histogram_read`] to query bins. Add
//!   [`histogram_claim_start`] and [`histogram_claim`] when you also need to place
//!   items in an output array.
//!   This is useful for building a list of items for each bin - for example, the
//!   neighbours of each vertex or the particles in each spatial cell.
//!
//! Each workgroup has its own histogram. Combining counts across workgroups or
//! assigning them disjoint output ranges is the application's responsibility.
//!
//! This is the raw layer: every function takes the atomic workgroup array that
//! holds the counts, and you choose where in it each histogram lives. For a
//! histogram that Nibe places in its own scratch memory, so that you pass only
//! a handle, use `nibe_gpu::collectives::histogram`.
//!
//! ### Bins, counts, and ranges
//!
//! Bins are numbered from zero to `bins - 1`. The module counts bin numbers;
//! you decide how to map input values to them. For example, `key & 15u` maps
//! an integer's low four bits to one of 16 bins.
//!
//! A query returns a [`BinRange`](nibe_gpu::collectives::histogram::BinRange),
//! declared in `nibe_gpu::collectives::histogram`.
//! Its `count` is the number of items in that bin;
//! its `start` is the number in all smaller bins. For input bins `2, 0, 2, 1, 2`,
//! the counts are `1, 1, 3` and the starts are `0, 1, 2`. If you group those five
//! items into an array, bin 2 occupies indices 2 through 4.
//!
//! A range describes the whole bin. Invocations querying the same bin receive
//! the same range; `start` does not give each item a unique output position.
//! Use claims to obtain those positions.
//!
//! Bin numbers at or above `bins` are ignored when counting. This lets an
//! invocation with no item participate without changing the histogram. Querying
//! such a bin returns `count = 0` and `start = total`, where `total` is the number
//! of items counted. An empty histogram returns zero for both fields.
//!
//! ### Set up the pool and pipeline
//!
//! The module requires a compiler that supports WGSL's
//! `unrestricted_pointer_parameters` language feature.
//!
//! - Storage: pass a workgroup `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>` as the pool.
//! - Region:
//!   [`RawWorkgroupHistogram(first, bins)`](nibe_gpu::collectives::raw::histogram::RawWorkgroupHistogram)
//!   selects the starting word and number of bins. Each bin needs one count
//!   word; `RawWorkgroupHistogram(0u, 16u)` selects words 0 through 15.
//! - Allocation: choose a region yourself or use `arena_acquire` and the
//!   returned allocation's `first`. For `workgroup::scratch::atomic_scratch`,
//!   use `atomic_scratch_acquire` and `atomic_scratch_release` from
//!   `workgroup::scratch`.
//! - Initialization: the counting functions initialize storage; declaring a
//!   descriptor does not.
//!
//! Pipeline configuration, exposed by the examples below:
//!
//! - `WORKGROUP_SIZE`: the number of invocations in the workgroup, any positive
//!   size supported by the device.
//! - `ATOMIC_SCRATCH_SIZE`: the number of 4-byte words in the pool, defaulting to
//!   `max(32u, WORKGROUP_SIZE)`.
//!   Allow one word per bin for counting, plus another word per bin for claims,
//!   plus whatever else shares the pool.
//!
//! The pool uses `4 * ATOMIC_SCRATCH_SIZE` bytes of workgroup storage, rounded
//! up to a multiple of 16 for the device limit. With `subgroups` enabled, the module also uses a
//! 4-byte workgroup variable that counts as 16 bytes toward that limit.
//! See `workgroup::context` for workgroup configuration and subgroup setup.
//!
//! ### Count one item per invocation
//!
//! [`histogram(pool, h, bin, query, ctx)`](nibe_gpu::collectives::raw::histogram::histogram)
//! counts each invocation's `bin` and returns the range for its `query`. The
//! two bin numbers can differ. Each call starts a fresh count, and the
//! completed histogram remains available to [`histogram_read`].
//!
//! This entry point counts the low four bits of up to `WORKGROUP_SIZE` keys and
//! writes all 16 counts. Dispatch exactly one workgroup and set
//! `ATOMIC_SCRATCH_SIZE` to at least 16. Keys beyond the first workgroup's worth
//! are not processed.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::raw::histogram::{
//!     RawWorkgroupHistogram, histogram, histogram_read,
//! };
//!
//! import workgroup::scratch::{atomic_scratch, atomic_scratch_acquire, atomic_scratch_release};
//! import workgroup::arena::allocation_ok;
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> counts: array<u32, 16>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     let region = atomic_scratch_acquire(16u, ctx);
//!     if !allocation_ok(region) { return; }
//!     let digits = RawWorkgroupHistogram(region.first, 16u);
//!     var digit = 16u;
//!     if ctx.index < arrayLength(&keys) {
//!         digit = keys[ctx.index] & 15u;
//!     }
//!     let own_bin = histogram(&atomic_scratch, digits, digit, digit, ctx);
//!
//!     // Read every bin, including when there are fewer invocations than bins.
//!     for (var bin = ctx.index; bin < 16u; bin += WORKGROUP_SIZE) {
//!         counts[bin] = histogram_read(&atomic_scratch, digits, bin).count;
//!     }
//!     atomic_scratch_release(region, ctx);
//! }
//! ```
//!
//! Every invocation calls [`histogram`], including those that have no key. The
//! returned `own_bin` describes the invocation's digit; this example only needs
//! the later reads. Those reads can run independently, without recounting the
//! input or requiring every invocation to read the same number of bins.
//!
//! ### Count several items per invocation
//!
//! For an input larger than the workgroup, split counting into three phases:
//!
//! 1. Call [`histogram_begin`] from every invocation to clear the bins.
//! 2. Call [`histogram_add`] once per item. Each invocation may add any number of
//!    items, including none, in its own branches and loops.
//! 3. Call [`histogram_finish`] from every invocation, once all its adds are done.
//!    The histogram is now ready for reads and claims; do not add more items.
//!
//! This entry point counts the low four bits of every key in the buffer and
//! writes all 16 counts. Dispatch exactly one workgroup and set
//! `ATOMIC_SCRATCH_SIZE` to at least 16.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::raw::histogram::{
//!     RawWorkgroupHistogram,
//!     histogram_begin,
//!     histogram_add,
//!     histogram_finish,
//!     histogram_read,
//! };
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> counts: array<u32, 16>;
//! var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     let digits = RawWorkgroupHistogram(0u, 16u);
//!     histogram_begin(&pool, digits, ctx);
//!     for (var i = ctx.index; i < arrayLength(&keys); i += WORKGROUP_SIZE) {
//!         histogram_add(&pool, digits, keys[i] & 15u);
//!     }
//!     histogram_finish(&pool, digits, ctx);
//!
//!     for (var bin = ctx.index; bin < 16u; bin += WORKGROUP_SIZE) {
//!         counts[bin] = histogram_read(&pool, digits, bin).count;
//!     }
//! }
//! ```
//!
//! Each invocation processes every `WORKGROUP_SIZE`th key, so the input is
//! counted once regardless of its length. Keep the input length small enough
//! that incrementing `i` cannot overflow `u32`.
//!
//! Counts and starts wrap modulo 2^32. A bin's count is exact if it receives
//! fewer than 2^32 adds; a start is exact if the total in smaller bins is
//! below that limit. Keep the overall total below that limit when using ranges
//! as output indices.
//!
//! ### Build lists with claims
//!
//! Once counting is complete, [`histogram_claim_start`] initializes a separate set
//! of cursors, one per bin. Call it once from every invocation, then call
//! [`histogram_claim`] for each item you want to write. A claim returns a unique
//! index within that item's bin range, provided you claim no more items than you
//! counted for the bin. Claims do not change the ranges returned by reads.
//!
//! For example, a bin with `start = 2` and `count = 3` hands out indices 2, 3,
//! and 4. The order in which invocations receive them is unspecified, so claims
//! do not preserve input order within a bin. A fourth claim returns 5: there is
//! no capacity check. A claim for a bin at or above `bins` returns the total and
//! claims nothing; do not use that return value as an output slot.
//!
//! The following example builds neighbour lists for vertices 0 through 255.
//! Each edge contributes its opposite endpoint to each endpoint's list. Endpoints
//! above 255 have no list of their own, but can still appear as neighbours.
//! The output uses compressed sparse row (CSR) storage: vertex `v`'s list runs
//! from `row_starts[v]` up to, but excluding, `row_starts[v + 1]`.
//!
//! Dispatch exactly one workgroup. Set `ATOMIC_SCRATCH_SIZE` to at least 512:
//! 256 words for the histogram and 256 for the cursors. Allocate `neighbours`
//! for at least two entries per edge, an upper bound on the number of counted
//! endpoints, and keep that bound below 2^32.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! public import workgroup::scratch::ATOMIC_SCRATCH_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::raw::histogram::{
//!     RawWorkgroupHistogram,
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
//! var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     // Words 0 to 255 hold the counts; words 256 to 511 the claim cursors.
//!     let degrees = RawWorkgroupHistogram(0u, 256u);
//!     let cursors = 256u;
//!     // Count both endpoints of each edge.
//!     histogram_begin(&pool, degrees, ctx);
//!     for (var e = ctx.index; e < arrayLength(&edges); e += WORKGROUP_SIZE) {
//!         histogram_add(&pool, degrees, edges[e].x);
//!         histogram_add(&pool, degrees, edges[e].y);
//!     }
//!     // Finish counting before assigning output slots.
//!     histogram_finish(&pool, degrees, ctx);
//!     // Write each neighbour into a distinct slot in its vertex's row.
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
//!     // The extra row start at index 256 records the total output length.
//!     for (var v = ctx.index; v <= 256u; v += WORKGROUP_SIZE) {
//!         row_starts[v] = histogram_read(&pool, degrees, v).start;
//!     }
//! }
//! ```
//!
//! The count and fill loops visit the same endpoints, so each row receives exactly
//! as many claims as it has entries. Duplicate edges produce duplicate neighbours;
//! a self-edge contributes two entries. Neighbours within a row have no defined
//! order. Dispatching more workgroups with these bindings would make them write
//! overlapping output ranges.
//!
//! ### Participation and storage reuse
//!
//! [`histogram`], [`histogram_begin`], [`histogram_finish`], and
//! [`histogram_claim_start`] are workgroup collectives. Every invocation must
//! reach them in the same order, in workgroup-uniform control flow, passing the
//! entry point's `WorkgroupContext` unchanged. Do not return early from an
//! invocation that has no input.
//!
//! All steps of a count must use the same pool and [`RawWorkgroupHistogram`]. For
//! collective calls, the descriptor and cursor offset must also be
//! workgroup-uniform as the compiler sees it. Constants, uniform-buffer values,
//! and `workgroupUniformLoad` results qualify; ordinary workgroup loads and
//! read-write storage-buffer loads do not. Query results are not guaranteed to
//! be workgroup-uniform and should not control branches or loops containing
//! collectives.
//!
//! [`histogram_add`], [`histogram_read`], and [`histogram_claim`] can run
//! independently in each invocation. The collective calls supply the barriers
//! between phases; you do not need a barrier between individual adds, reads, or
//! claims. Claims reserve indices only: if invocations subsequently read each
//! other's output writes, synchronize those writes for the output's address space.
//!
//! The pool may hold several histograms, and other data, at once. For each
//! descriptor, require
//! `1 <= bins <= ATOMIC_SCRATCH_SIZE` and
//! `first <= ATOMIC_SCRATCH_SIZE - bins`. Claim cursors occupy `bins` words
//! starting at `cursors`, with `cursors <= ATOMIC_SCRATCH_SIZE - bins`.
//! Keep every live histogram and cursor range disjoint. Other collectives can
//! run between phases or reads as long as they preserve these words.
//!
//! Reuse the words only after all invocations have finished reading or claiming:
//!
//! - Starting a new count with [`histogram_begin`], including through
//!   [`histogram`], supplies the barrier before overwriting the previous contents.
//! - Preparing cursors with [`histogram_claim_start`] also supplies that barrier.
//! - Releasing words acquired with `arena_acquire` through `arena_release`
//!   supplies the barrier.
//! - Before overwriting the words directly, every invocation must pass a
//!   `workgroupBarrier()` after its last read or claim.
//!
//! Reusing the storage ends access to the previous histogram.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. A better design may come from WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180), which could size a histogram from its array type, or [module parameters](https://github.com/webgpu-tools/wesl-spec/pull/164), which could make the pool size a constant the linker sets.

import nibe_gpu::collectives::histogram::BinRange;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::scratch::ATOMIC_SCRATCH_SIZE;

/// A histogram's place in the pool: `bins` words starting at word
/// `first`, one per bin.
public struct RawWorkgroupHistogram {
    /// The pool word that holds bin `0`.
    first: u32,
    /// The number of bins, at least `1`. Bin numbers from `bins` up are past the
    /// last bin.
    bins: u32,
}

// The number of lanes in lane `0`'s subgroup, published by `histogram_finish` so
// that every lane reads it as a workgroup-uniform chunk size.
@if(subgroups)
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
/// When it returns, any lane may call [`histogram_add`] with `h`, and earlier
/// counts in `h`'s words can no longer be read.
public fn histogram_begin(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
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
/// [`histogram_begin`].
/// Invocation-local; compute stage only.
///
/// - Any lane may call it any number of times, in any control flow, until the
///   workgroup calls [`histogram_finish`].
/// - A `bin` of `h.bins` or more is ignored.
/// - Adds are atomic; adds from different lanes need no ordering.
public fn histogram_add(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
    bin: u32,
) {
    require_workgroup_config();
    if bin < h.bins {
        atomicAdd(&(*pool)[h.first + bin], 1u);
    }
}

/// Ends the adds of the count in histogram `h` of `pool`, so that
/// [`histogram_read`] can return each bin's range.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - call from every lane, in workgroup-uniform control flow, with the same
///   workgroup-uniform `h` as [`histogram_begin`], passing the entry point's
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
public fn histogram_finish(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();

    // Only lane 0's subgroup touches the bins. All subgroups execute the
    // same scan operations, using the writer's active width for loop bounds.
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

        // Each writer owns consecutive bins. Scan just the lane totals,
        // then add each lane's starting offset to its local prefixes.
        var base = 0u;
        for(; h.bins - base >= chunk * 8u; base += chunk * 8u) {
            let at = h.first + base + rank * 8u;
            var sum = 0u;
            var prefix_0 = 0u;
            var prefix_1 = 0u;
            var prefix_2 = 0u;
            var prefix_3 = 0u;
            var prefix_4 = 0u;
            var prefix_5 = 0u;
            var prefix_6 = 0u;
            var prefix_7 = 0u;
            if writer {
                sum += atomicLoad(&(*pool)[at + 0u]);
                prefix_0 = sum;
                sum += atomicLoad(&(*pool)[at + 1u]);
                prefix_1 = sum;
                sum += atomicLoad(&(*pool)[at + 2u]);
                prefix_2 = sum;
                sum += atomicLoad(&(*pool)[at + 3u]);
                prefix_3 = sum;
                sum += atomicLoad(&(*pool)[at + 4u]);
                prefix_4 = sum;
                sum += atomicLoad(&(*pool)[at + 5u]);
                prefix_5 = sum;
                sum += atomicLoad(&(*pool)[at + 6u]);
                prefix_6 = sum;
                sum += atomicLoad(&(*pool)[at + 7u]);
                prefix_7 = sum;
            }
            let offset = carried + subgroupExclusiveAdd(sum);
            if writer {
                atomicStore(&(*pool)[at + 0u], offset + prefix_0);
                atomicStore(&(*pool)[at + 1u], offset + prefix_1);
                atomicStore(&(*pool)[at + 2u], offset + prefix_2);
                atomicStore(&(*pool)[at + 3u], offset + prefix_3);
                atomicStore(&(*pool)[at + 4u], offset + prefix_4);
                atomicStore(&(*pool)[at + 5u], offset + prefix_5);
                atomicStore(&(*pool)[at + 6u], offset + prefix_6);
                atomicStore(&(*pool)[at + 7u], offset + prefix_7);
            }
            carried += subgroupAdd(sum);
        }

        // Finish short histograms and partial tiles one bin per lane.
        for(; base < h.bins; base += chunk) {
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
            // Load a complete tile before writing any of its prefixes.
            var b = 0u;
            for(; h.bins - b >= 8u; b += 8u) {
                let count_0 = atomicLoad(&(*pool)[h.first + b + 0u]);
                let count_1 = atomicLoad(&(*pool)[h.first + b + 1u]);
                let count_2 = atomicLoad(&(*pool)[h.first + b + 2u]);
                let count_3 = atomicLoad(&(*pool)[h.first + b + 3u]);
                let count_4 = atomicLoad(&(*pool)[h.first + b + 4u]);
                let count_5 = atomicLoad(&(*pool)[h.first + b + 5u]);
                let count_6 = atomicLoad(&(*pool)[h.first + b + 6u]);
                let count_7 = atomicLoad(&(*pool)[h.first + b + 7u]);
                running += count_0;
                atomicStore(&(*pool)[h.first + b + 0u], running);
                running += count_1;
                atomicStore(&(*pool)[h.first + b + 1u], running);
                running += count_2;
                atomicStore(&(*pool)[h.first + b + 2u], running);
                running += count_3;
                atomicStore(&(*pool)[h.first + b + 3u], running);
                running += count_4;
                atomicStore(&(*pool)[h.first + b + 4u], running);
                running += count_5;
                atomicStore(&(*pool)[h.first + b + 5u], running);
                running += count_6;
                atomicStore(&(*pool)[h.first + b + 6u], running);
                running += count_7;
                atomicStore(&(*pool)[h.first + b + 7u], running);
            }
            for(; b < h.bins; b++) {
                running += atomicLoad(&(*pool)[h.first + b]);
                atomicStore(&(*pool)[h.first + b], running);
            }
        }
    }
    // The totals are complete before any lane reads.
    workgroupBarrier();
}

/// Returns the range of bin `query` in the count in histogram `h` of `pool`
/// ended by [`histogram_finish`].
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
public fn histogram_read(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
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
/// with [`histogram_claim`], with no slot claimed yet. The claim cursors are the
/// `h.bins` pool words starting at word `cursors`.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - call from every lane, in workgroup-uniform control flow, with the same
///   workgroup-uniform `h` as [`histogram_finish`] and the same
///   workgroup-uniform `cursors`, passing the entry point's `WorkgroupContext`
///   unchanged as `ctx`;
/// - call it at most once per count, after `histogram_finish`;
/// - place the cursors entirely within the pool, sharing no words with `h` or
///   with any other count in use.
///
/// Reads may come before it, during it and after it. It costs two workgroup
/// barriers: the first releases whatever last used the cursors' words.
public fn histogram_claim_start(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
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
/// - Call it only after the workgroup's [`histogram_claim_start`] for this
///   count, with the same `h` and `cursors`.
/// - Any lane may call it any number of times, in any control flow, until `h`'s
///   or the cursors' words are used again. Claims are atomic and come in no
///   particular order between lanes.
/// - Claiming leaves [`histogram_read`]'s results unchanged.
/// - The first `count` claims of a bin return each slot from `start` up to
///   `start + count - 1` exactly once. Further claims keep counting up, into the
///   next bins' ranges and past the total, wrapping modulo 2^32.
/// - A `bin` of `h.bins` or more claims nothing and returns the number of counted
///   adds.
public fn histogram_claim(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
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
/// don't contribute. To count several values per lane, use [`histogram_begin`]
/// and the steps after it. To read every bin when `WORKGROUP_SIZE` is below
/// `h.bins`, use [`histogram_read`] after counting, as the first module example
/// does.
///
/// Results may differ between lanes and are not workgroup-uniform. The count
/// stays in `h`'s words: before writing them other than with `histogram_begin`
/// or [`histogram_claim_start`], every lane must pass a `workgroupBarrier()`.
///
/// With `subgroups`, also uses the 4-byte workgroup variable of
/// [`histogram_finish`], which counts as 16 bytes.
public fn histogram(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: RawWorkgroupHistogram,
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
