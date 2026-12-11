// Generated from src/shaders/collectives/histogram.wesl.j2. Do not edit.
//! Count items by bin within a compute workgroup, then use the counts to
//! reserve a contiguous output range for each bin, with the histogram kept in
//! the shared workgroup scratch memory of `workgroup::scratch`. Create a histogram, count and claim, then
//! release it. You pass only the histogram's handle.
//!
//! [`histogram_create`] takes the histogram's counts and claim cursors from the
//! stack end of `atomic_scratch` (see `workgroup::scratch`): release
//! histograms in reverse creation order, after any stack regions acquired
//! since. The handle is a [`WorkgroupHistogram`], which records the histogram's
//! `atomic_scratch` allocation. To place a histogram in your own array, use
//! `nibe_gpu::collectives::raw::histogram`, which explains bins, ranges and
//! each step's rules; they apply here too.
//!
//! A histogram of `bins` bins uses `2 * bins` atomic words: `bins` counts,
//! then `bins` claim cursors. Check [`histogram_ok`] before using one: creation
//! fails when the buffer lacks room, and records the shortfall that
//! `atomic_scratch_max_missing` reports.
//!
//! ```wesl
//! import nibe_gpu::collectives::histogram::{
//!     histogram, histogram_create, histogram_ok, histogram_release,
//! };
//! import workgroup::context::WorkgroupContext;
//!
//! // Returns how many invocations share this invocation's low four bits, or 0
//! // if the histogram can't be created.
//! fn digit_count(key: u32, ctx: WorkgroupContext) -> u32 {
//!     let h = histogram_create(16u, ctx);
//!     var count = 0u;
//!     if histogram_ok(h) {
//!         let digit = key & 15u;
//!         count = histogram(h, digit, digit, ctx).count;
//!         histogram_release(h, ctx);
//!     }
//!     return count;
//! }
//! ```
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in the scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

import nibe_gpu::collectives::raw::histogram::{
    RawWorkgroupHistogram,
    histogram as raw_histogram,
    histogram_add as raw_add,
    histogram_begin as raw_begin,
    histogram_claim as raw_claim,
    histogram_claim_start as raw_claim_start,
    histogram_finish as raw_finish,
    histogram_read as raw_read
};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::context::WorkgroupContext;
import workgroup::scratch::{atomic_scratch, atomic_scratch_acquire, atomic_scratch_release};

/// The result of a histogram query for one bin.
public struct BinRange {
    /// The number of values counted in smaller bins. Grouping the counted values
    /// by bin in ascending order, the asked-about bin begins here.
    start: u32,
    /// The number of values counted in the asked-about bin.
    count: u32,
}

/// A histogram in `atomic_scratch`. Create one with [`histogram_create`].
public struct WorkgroupHistogram {
    /// The `atomic_scratch` words holding the `bins` counts, then the `bins`
    /// claim cursors. A failed allocation for a histogram that could not be
    /// created.
    region: Allocation,
    /// The number of bins, at least `1`.
    bins: u32,
}

// Returns the raw layer's view of `h`'s counts.
fn counts(h: WorkgroupHistogram) -> RawWorkgroupHistogram {
    return RawWorkgroupHistogram(h.region.first, h.bins);
}

/// Creates a histogram of `bins` bins, with room for its claim cursors, and
/// returns its handle. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `bins`,
/// at least `1`, passing the entry point's `ctx` unchanged. Requires `2 * bins`
/// to fit in `u32`. The result is workgroup-uniform. The counts are not yet
/// zero: start counting with [`histogram_begin`], or count once with
/// [`histogram`]. Check the result with [`histogram_ok`]; on failure nothing is
/// allocated and the shortfall is recorded. Uses two workgroup barriers.
public fn histogram_create(bins: u32, ctx: WorkgroupContext) -> WorkgroupHistogram {
    return WorkgroupHistogram(atomic_scratch_acquire(2u * bins, ctx), bins);
}

/// Returns true if `h` is a histogram [`histogram_create`] succeeded in creating.
@must_use public fn histogram_ok(h: WorkgroupHistogram) -> bool {
    return allocation_ok(h.region);
}

/// Frees the histogram `h` and returns true, or returns false and frees
/// nothing if `atomic_scratch_release` rejects its region. Workgroup
/// collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `h`, the
/// most recently created histogram or stack region of `atomic_scratch` still
/// live, passing the entry point's `ctx` unchanged, after finishing with it.
/// Never pass a failed handle. Uses two workgroup barriers. The result is
/// workgroup-uniform.
public fn histogram_release(h: WorkgroupHistogram, ctx: WorkgroupContext) -> bool {
    return atomic_scratch_release(h.region, ctx);
}

/// Starts a count with every bin at zero; as the raw module's
/// [`histogram_begin`](nibe_gpu::collectives::raw::histogram::histogram_begin).
/// Workgroup collective; compute stage only.
public fn histogram_begin(h: WorkgroupHistogram, ctx: WorkgroupContext) {
    raw_begin(&atomic_scratch, counts(h), ctx);
}

/// Counts one item in bin `bin`; as the raw module's
/// [`histogram_add`](nibe_gpu::collectives::raw::histogram::histogram_add).
/// Invocation-local.
public fn histogram_add(h: WorkgroupHistogram, bin: u32) {
    raw_add(&atomic_scratch, counts(h), bin);
}

/// Finishes a count so bins can be read; as the raw module's
/// [`histogram_finish`](nibe_gpu::collectives::raw::histogram::histogram_finish).
/// Workgroup collective; compute stage only.
public fn histogram_finish(h: WorkgroupHistogram, ctx: WorkgroupContext) {
    raw_finish(&atomic_scratch, counts(h), ctx);
}

/// Returns bin `query`'s range; as the raw module's
/// [`histogram_read`](nibe_gpu::collectives::raw::histogram::histogram_read).
/// Invocation-local.
@must_use public fn histogram_read(h: WorkgroupHistogram, query: u32) -> BinRange {
    return raw_read(&atomic_scratch, counts(h), query);
}

/// Starts claiming output slots, using the cursors [`histogram_create`] set
/// aside; as the raw module's
/// [`histogram_claim_start`](nibe_gpu::collectives::raw::histogram::histogram_claim_start).
/// Workgroup collective; compute stage only.
public fn histogram_claim_start(h: WorkgroupHistogram, ctx: WorkgroupContext) {
    raw_claim_start(&atomic_scratch, counts(h), h.region.first + h.bins, ctx);
}

/// Claims the next output slot in bin `bin`'s range; as the raw module's
/// [`histogram_claim`](nibe_gpu::collectives::raw::histogram::histogram_claim).
/// Invocation-local.
public fn histogram_claim(h: WorkgroupHistogram, bin: u32) -> u32 {
    return raw_claim(&atomic_scratch, counts(h), h.region.first + h.bins, bin);
}

/// Counts one item per invocation in bin `bin` and returns bin `query`'s range;
/// as the raw module's
/// [`histogram`](nibe_gpu::collectives::raw::histogram::histogram).
/// Workgroup collective; compute stage only.
public fn histogram(
    h: WorkgroupHistogram,
    bin: u32,
    query: u32,
    ctx: WorkgroupContext,
) -> BinRange {
    return raw_histogram(&atomic_scratch, counts(h), bin, query, ctx);
}
