// Generated from src/shaders/collectives/histogram.wesl.j2. Do not edit.
//! Count items by bin within a compute workgroup, then use the counts to
//! reserve a contiguous output range for each bin, with the histogram kept in
//! Nibe's workgroup scratch memory. Create a histogram, count and claim, then
//! release it. You pass only the histogram's handle.
//!
//! `histogram_create` takes the histogram's counts and claim cursors from the
//! stack end of `atomic_scratch` (see `nibe_gpu::workgroup::scratch`): release
//! histograms in reverse creation order, after any stack regions acquired
//! since. To place a histogram in your own array, use
//! `nibe_gpu::collectives::raw::histogram`, which declares the `Histogram` and
//! `BinRange` types and explains bins, ranges, and each step's rules; they
//! apply here too.
//!
//! A histogram of `bins` bins uses `2 * bins` atomic words: `bins` counts,
//! then `bins` claim cursors. Check `histogram_ok` before using one: creation
//! fails when the buffer lacks room, and records the shortfall that
//! `atomic_scratch_max_missing` reports.
//!
//! ```wesl
//! import nibe_gpu::collectives::histogram::{
//!     histogram, histogram_create, histogram_ok, histogram_release,
//! };
//! import nibe_gpu::workgroup::context::WorkgroupContext;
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
//! **Unstable API:** may change incompatibly in any release. Its layout in Nibe's scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::raw::histogram::{
    BinRange,
    Histogram,
    histogram as raw_histogram,
    histogram_add as raw_add,
    histogram_begin as raw_begin,
    histogram_claim as raw_claim,
    histogram_claim_start as raw_claim_start,
    histogram_finish as raw_finish,
    histogram_read as raw_read
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_release
};

/// Creates a histogram of `bins` bins, with room for its claim cursors, and
/// returns its handle. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `bins`,
/// at least `1`, passing the entry point's `ctx` unchanged. Requires `2 * bins`
/// to fit in `u32`. The result is workgroup-uniform. The counts are not yet
/// zero: start counting with `histogram_begin`, or count once with
/// `histogram`. Check the result with `histogram_ok`; on failure nothing is
/// allocated and the shortfall is recorded. Uses two workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_create(bins: u32, ctx: WorkgroupContext) -> Histogram {
    return Histogram(atomic_scratch_acquire(2u * bins, ctx), bins);
}

/// Returns true if `h` is a histogram `histogram_create` succeeded in creating.
@if(unrestricted_pointer_parameters)
@must_use public fn histogram_ok(h: Histogram) -> bool {
    return h.first != ARENA_EXHAUSTED;
}

/// Frees the histogram `h`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `h`, the
/// most recently created histogram or stack region of `atomic_scratch` still
/// live, passing the entry point's `ctx` unchanged, after finishing with it.
/// Never pass a failed handle. Uses two workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_release(h: Histogram, ctx: WorkgroupContext) {
    atomic_scratch_release(h.first, ctx);
}

/// Starts a count with every bin at zero; as the raw module's
/// `histogram_begin`. Workgroup collective; compute stage only.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_begin(h: Histogram, ctx: WorkgroupContext) {
    raw_begin(&atomic_scratch, h, ctx);
}

/// Counts one item in bin `bin`; as the raw module's `histogram_add`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_add(h: Histogram, bin: u32) {
    raw_add(&atomic_scratch, h, bin);
}

/// Finishes a count so bins can be read; as the raw module's
/// `histogram_finish`. Workgroup collective; compute stage only.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_finish(h: Histogram, ctx: WorkgroupContext) {
    raw_finish(&atomic_scratch, h, ctx);
}

/// Returns bin `query`'s range; as the raw module's `histogram_read`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn histogram_read(h: Histogram, query: u32) -> BinRange {
    return raw_read(&atomic_scratch, h, query);
}

/// Starts claiming output slots, using the cursors `histogram_create` set
/// aside; as the raw module's `histogram_claim_start`. Workgroup collective;
/// compute stage only.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_claim_start(h: Histogram, ctx: WorkgroupContext) {
    raw_claim_start(&atomic_scratch, h, h.first + h.bins, ctx);
}

/// Claims the next output slot in bin `bin`'s range; as the raw module's
/// `histogram_claim`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram_claim(h: Histogram, bin: u32) -> u32 {
    return raw_claim(&atomic_scratch, h, h.first + h.bins, bin);
}

/// Counts one item per invocation in bin `bin` and returns bin `query`'s range;
/// as the raw module's `histogram`. Workgroup collective; compute stage only.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn histogram(h: Histogram, bin: u32, query: u32, ctx: WorkgroupContext) -> BinRange {
    return raw_histogram(&atomic_scratch, h, bin, query, ctx);
}
