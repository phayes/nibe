// Generated from src/shaders/collections/id_counter.wesl.j2. Do not edit.
//! Allocate unique IDs for items created by a compute shader, such as particles,
//! mesh elements, or records appended to an output buffer. Use this module when
//! the number of items each invocation produces is only known while the shader
//! runs. A shared counter reserves consecutive ranges of `u32` IDs, up to a
//! capacity you choose.
//!
//! ### Choose the right kind of ID
//!
//! For kernel-wide uniqueness (across all workgroups in a dispatch), use one
//! `IdCounter` backed by the same storage-buffer words for every caller. All
//! three allocation functions in this module draw from that counter, including
//! `id_counter_take_batch`. Separate counters can issue the same numeric IDs.
//!
//! For workgroup-wide allocation, use `allocate_ranges` or
//! `allocate_ranges_ordered` in `nibe_gpu::collectives::allocate`. They give each
//! lane a separate range within one collective call. Offsets start at zero again
//! on every call and in every workgroup. The ordered variant assigns ranges in
//! `ctx.index` order. Use these for packing a workgroup's results into a local
//! array or into a region of an output buffer already assigned to that workgroup.
//!
//! If you only need to identify an invocation, use its existing index. Within a
//! workgroup, that is `local_invocation_index` or `WorkgroupContext.index` from
//! `nibe_gpu::workgroup::context`. Across a dispatch, use
//! `linear_invocation_index` in `nibe_gpu::workgroup::dispatch`, within its `u32`
//! index limits. These indices suit one output per invocation; no counter is
//! needed. The dispatch module also explains processing a list or a 2D/3D grid.
//!
//! Other allocation needs have their own APIs:
//!
//! - Reusable slots: `bitset_claim_storage` and `bitset_claim_workgroup` in
//!   `nibe_gpu::collections::bitset`. They claim a free slot across workgroups or
//!   within one workgroup, respectively. Clear its bit to release it once all
//!   uses have finished. A released slot can be issued again.
//! - Temporary workgroup storage: `arena_acquire` in
//!   `nibe_gpu::workgroup::arena`, or `scratch_acquire` in
//!   `nibe_gpu::workgroup::scratch` for Nibe's shared pool. These reserve a region
//!   for the whole workgroup; every lane receives the same region.
//! - Slots grouped by category: `histogram_claim` in
//!   `nibe_gpu::collectives::histogram`. After counting items in each bin, it
//!   assigns slots within those bins' workgroup-local ranges. Keep the number of
//!   claims within the counts established for each bin.
//!
//! ### Set up a counter
//!
//! Enable the WESL flag `unrestricted_pointer_parameters` and use a compiler
//! that supports the WGSL language feature of the same name. This makes the
//! module's declarations available. The allocation functions are for compute
//! shaders.
//!
//! You provide a storage buffer of `atomic<u32>` words. `IdCounter` is a
//! descriptor identifying two words in that buffer and the capacity of the ID
//! space; it does not allocate storage or initialize the counter.
//!
//! For a dedicated counter, allocate two words (8 bytes) and use
//! `IdCounter(0u, 1u, capacity)`:
//!
//! - Word 0, `next_word`, is the next ID to allocate. Initialize it to `0` for
//!   an empty output, or to the number of existing items when appending.
//! - Word 1, `refused_word`, counts requested IDs that were not granted.
//!   Initialize it to `0`.
//! - `capacity` is the exclusive upper bound on IDs, usually the number of
//!   elements in the output buffer. The initial next ID must not exceed it.
//!
//! The descriptor's indices are measured in 4-byte words, so words 0 and 1 are
//! at byte offsets 0 and 4. Both indices must be in bounds and distinct. You can
//! place several counters in one buffer by giving each its own two words.
//! Keep those words reserved for the counter while allocation is in progress,
//! and use the same capacity in every call on that counter.
//!
//! ### Allocate from individual invocations
//!
//! Use `id_counter_take` when one invocation needs a complete range. A request
//! for `count` IDs returns the first ID of that range, or `id_counter_none` if
//! the whole request does not fit. Check for failure before indexing an output
//! buffer. A zero-length request also returns `id_counter_none`.
//!
//! For example, with the next ID at 10 and capacity 20, a request for 3 IDs
//! returns 10 and reserves IDs 10, 11, and 12. The next successful request starts
//! at 13. Concurrent callers can receive ranges in any order.
//!
//! This shader copies nonzero input values into a compact output. Each invocation
//! can decide independently whether to request a slot; no other lanes need to
//! participate.
//!
//! ```wesl
//! import nibe_gpu::collections::id_counter::{IdCounter, id_counter_none, id_counter_take};
//!
//! @group(0) @binding(0) var<storage, read> input: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> output: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> counter: array<atomic<u32>>;
//!
//! @compute @workgroup_size(64)
//! fn main(@builtin(global_invocation_id) id: vec3u) {
//!     if id.x >= arrayLength(&input) {
//!         return;
//!     }
//!     let value = input[id.x];
//!     if value == 0u {
//!         return;
//!     }
//!     let ids = IdCounter(0u, 1u, arrayLength(&output));
//!     let slot = id_counter_take(&counter, ids, 1u);
//!     if slot != id_counter_none {
//!         output[slot] = value;
//!     }
//! }
//! ```
//!
//! Initialize both counter words to zero and bind separate input, output, and
//! counter buffers. Dispatch `(ceil(input_length / 64), 1, 1)` workgroups,
//! within the device's dispatch limits. Allocate enough output elements for all
//! nonzero values, or accept that values will be omitted when it fills. After
//! the dispatch completes, word 0 is the number copied and word 1 is the number
//! omitted. Output order is unspecified.
//!
//! ### Accept a partial allocation
//!
//! Use `id_counter_take_up_to` when you can use fewer IDs than requested. It
//! returns an `IdCounterGrant` with `first` and `count`. Process only the granted
//! count; when it is zero, `first` is `id_counter_none`.
//!
//! With the next ID at 18 and capacity 20, `id_counter_take(..., 5u)` fails and
//! leaves the next ID at 18. Instead, `id_counter_take_up_to(..., 5u)` grants
//! IDs 18 and 19, advances the next ID to 20, and records 3 refused IDs.
//!
//! This helper uses the preceding example's `counter` and `output` bindings to
//! append as many copies of a value as will fit. It returns the number written.
//!
//! ```wesl
//! import nibe_gpu::collections::id_counter::id_counter_take_up_to;
//!
//! fn append_copies(value: u32, requested: u32) -> u32 {
//!     let ids = IdCounter(0u, 1u, arrayLength(&output));
//!     let grant = id_counter_take_up_to(&counter, ids, requested);
//!     for (var i = 0u; i < grant.count; i++) {
//!         output[grant.first + i] = value;
//!     }
//!     return grant.count;
//! }
//! ```
//!
//! ### Combine a workgroup's requests
//!
//! Use `id_counter_take_batch` when all lanes can reach the allocation together.
//! It combines their counts into one request to the shared counter, then gives
//! each lane its own range. The IDs remain unique across every workgroup using
//! that counter. This reduces contention on the storage counter, at the cost of
//! synchronizing the lanes within each workgroup.
//!
//! Every lane must call it in workgroup-uniform control flow, passing the same
//! buffer and counter descriptor. Lanes needing no IDs pass zero and receive
//! `id_counter_none`. The sum of the workgroup's counts must be below 2^32.
//! The whole batch succeeds or fails: if there is room for only some of the
//! lanes' requests, no lane receives IDs.
//!
//! Here is the compaction example using batches. Unlike the independent version,
//! lanes beyond the input must reach the allocation call too.
//!
//! ```wesl
//! public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
//! import nibe_gpu::workgroup::context::WorkgroupContext;
//! import nibe_gpu::collections::id_counter::{IdCounter, id_counter_none, id_counter_take_batch};
//!
//! @group(0) @binding(0) var<storage, read> input: array<u32>;
//! @group(0) @binding(1) var<storage, read_write> output: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> counter: array<atomic<u32>>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext, @builtin(global_invocation_id) id: vec3u) {
//!     var value = 0u;
//!     if id.x < arrayLength(&input) {
//!         value = input[id.x];
//!     }
//!     let keep = value != 0u;
//!     let ids = IdCounter(0u, 1u, arrayLength(&output));
//!     let slot = id_counter_take_batch(&counter, ids, select(0u, 1u, keep), ctx);
//!     if slot != id_counter_none {
//!         output[slot] = value;
//!     }
//! }
//! ```
//!
//! Set `WORKGROUP_SIZE` through `nibe_gpu::workgroup::context` when creating the
//! pipeline and dispatch `(ceil(input_length / WORKGROUP_SIZE), 1, 1)` workgroups.
//! Use the same buffer setup as the independent example. For 1,000 inputs and a
//! workgroup size of 64, dispatch 16 workgroups; the last 24 lanes request zero
//! IDs. Word 0 again counts copied values and word 1 counts omitted values.
//! A refused batch can leave unused capacity: a batch asking for 40 slots fails
//! if only 20 remain. Use independent requests or partial grants when filling
//! that remaining space matters more than batching.
//!
//! ### Read results and reuse the counter
//!
//! An allocation reserves IDs; the invocation still has to write the associated
//! data. Atomic counter updates do not make those later writes visible to other
//! workgroups. Consume the output in a later dispatch ordered after the producer,
//! or read it on the host after GPU completion. Within one workgroup, a
//! `storageBarrier()` reached by every lane after its writes can make those
//! writes available to the other lanes.
//!
//! While producers are running, the next ID is not a bound for safely reading
//! completed items: an earlier ID may still be awaiting its write. The next and
//! refused words are also updated separately, so read their final values after
//! the producing dispatch has finished.
//!
//! Keep the counter's state to continue allocating new IDs in later dispatches.
//! IDs remain unique across calls and dispatches until you reset the counter.
//! Reset only between uses, after earlier allocations and accesses have finished.
//! Set the next ID to zero to start over, or to the end of the retained items to
//! append; clear the refused count for the next attempt. Resetting can issue old
//! IDs again, so callers must no longer rely on their previous ownership.
//!
//! The counter never releases individual IDs. A successful reservation stays
//! allocated even if its caller later abandons the item. If an operation needs
//! IDs from two counters and the second reservation fails, the first remains
//! allocated. Such cases can leave unwritten slots below the next ID; track them
//! in your application or reserve capacity for the whole operation beforehand.
//!
//! ### Handle exhaustion and ordering
//!
//! The counter never advances beyond capacity and never wraps. Valid IDs are
//! below `capacity`, whose maximum is `0xffffffff`; `id_counter_none` has that
//! value and is never a valid ID.
//!
//! The refused word counts IDs, not calls. A failed exact request adds its whole
//! count; a partial grant adds only its ungranted count. Failed retries count
//! again. This word saturates at `0xffffffff`, so that value means the actual
//! refused count may be larger. Zero-length requests do not affect it.
//!
//! To retry only the unfulfilled work after a dispatch, preserve successful
//! output and the next ID, grow the output buffer and capacity as needed, then
//! clear the refused word. Below saturation, `next + refused` gives enough
//! capacity for the recorded unfulfilled requests; compute the sum on the host
//! in 64 bits and check buffer limits and the `u32` capacity limit. The counter
//! does not record which requests failed, so your application must retain that
//! work. Replaying the entire input while preserving successful output would
//! append duplicates. Work exceeding one counter's ID space needs separate
//! output batches or separately identified counters.
//!
//! Allocation order depends on which invocations reach the counter first.
//! Neither individual calls nor batches guarantee input order or reproducible
//! assignment of IDs. `allocate_ranges_ordered` in
//! `nibe_gpu::collectives::allocate` orders lanes within one workgroup only; it
//! does not establish order across a dispatch. For stable output across
//! workgroups, compute output offsets from input order in a separate pass.
//!
//! Concurrent requests retry atomic compare-exchanges as necessary. Retry counts
//! have no fixed bound and can grow under contention. The functions do not wait
//! for another invocation to publish data or release a lock.

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::allocate::allocate_ranges;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::broadcast::broadcast_u32;

/// Buffer indices of an ID counter's state words and its ID capacity.
///
/// The counter uses two distinct words, so it can share a buffer with other
/// counters or data. For a dedicated two-word buffer, use
/// `IdCounter(0u, 1u, capacity)` and initialize both words to zero. Here,
/// `capacity` limits the IDs issued, independently of the counter buffer's
/// length.
///
/// Requires `next_word` and `refused_word` to be different words inside the
/// buffer. See the module's "Set up a counter" section.
@if(unrestricted_pointer_parameters)
public struct IdCounter {
    /// Buffer index of the word that holds the lowest ID not yet handed out.
    next_word: u32,

    /// Buffer index of the word that adds up refused IDs, saturating at
    /// `0xffffffff`.
    refused_word: u32,

    /// Number of IDs: every ID handed out is below it. At most `0xffffffff`.
    capacity: u32,
}

/// IDs granted by `id_counter_take_up_to`.
@if(unrestricted_pointer_parameters)
public struct IdCounterGrant {
    /// The first ID. The grant is `first` up to, but not including,
    /// `first + count`. `id_counter_none` when `count` is `0`.
    first: u32,

    /// Number of IDs granted, from `0` up to the number asked for.
    count: u32,
}

/// The value returned instead of an ID when a request gets none. Never a valid
/// ID, since IDs are below `capacity`, which is at most `0xffffffff`.
@if(unrestricted_pointer_parameters)
public const id_counter_none: u32 = 0xffffffffu;

/// Takes `count` consecutive IDs from the counter `counter` in `buffer`, all
/// or none, and returns the first.
///
/// Returns `id_counter_none` and leaves `next_word` unchanged when fewer than
/// `count` IDs are left; it then adds `count` to `refused_word`. Asking for `0`
/// IDs returns `id_counter_none` and changes nothing.
///
/// Any invocation may call this independently, in any control flow. Requires
/// the setup described in "Set up a counter" and the WESL flag
/// `unrestricted_pointer_parameters`. See "Read results and reuse the counter"
/// for when the allocated items can be read.
@if(unrestricted_pointer_parameters)
public fn id_counter_take(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: IdCounter,
    count: u32,
) -> u32 {
    if count == 0u {
        return id_counter_none;
    }
    // Leaves the loop with `break` and returns after it: Naga rejects a
    // function whose loop is left only by `return`.
    var next = atomicLoad(&(*buffer)[counter.next_word]);
    var first = id_counter_none;
    loop {
        if count > counter.capacity - next {
            add_refused(buffer, counter, count);
            break;
        }
        // On failure, `old_value` is the counter's current value, the same as
        // `next` if the exchange failed spuriously.
        let claim = atomicCompareExchangeWeak(&(*buffer)[counter.next_word], next, next + count);
        if claim.exchanged {
            first = next;
            break;
        }
        next = claim.old_value;
    }
    return first;
}

/// Takes as many as `count` consecutive IDs from the counter `counter` in
/// `buffer` as are left, and returns them.
///
/// Grants all `count` IDs when they fit. Otherwise it grants the IDs that are
/// left, possibly none, and adds the rest of `count` to `refused_word`. Asking
/// for `0` IDs grants none and changes nothing.
///
/// Any invocation may call this independently, in any control flow. Requires
/// the setup described in "Set up a counter" and the WESL flag
/// `unrestricted_pointer_parameters`. See "Read results and reuse the counter"
/// for when the allocated items can be read.
@if(unrestricted_pointer_parameters)
public fn id_counter_take_up_to(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: IdCounter,
    count: u32,
) -> IdCounterGrant {
    if count == 0u {
        return IdCounterGrant(id_counter_none, 0u);
    }
    // Leaves the loop with `break` and returns after it: Naga rejects a
    // function whose loop is left only by `return`.
    var next = atomicLoad(&(*buffer)[counter.next_word]);
    var grant = IdCounterGrant(id_counter_none, 0u);
    loop {
        let granted = min(count, counter.capacity - next);
        if granted == 0u {
            break;
        }
        let claim = atomicCompareExchangeWeak(&(*buffer)[counter.next_word], next, next + granted);
        if claim.exchanged {
            grant = IdCounterGrant(next, granted);
            break;
        }
        next = claim.old_value;
    }
    if grant.count < count {
        add_refused(buffer, counter, count - grant.count);
    }
    return grant;
}

/// Every lane takes `count` IDs from the counter `counter` in `buffer`, in one
/// request for the whole workgroup, and receives its first ID. Either every
/// lane gets its IDs or none does.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer` and `counter` on every lane;
/// - pass a `count` of `0` from lanes that need no IDs;
/// - keep the sum of all `count` values below 2^32.
///
/// The workgroup's IDs are consecutive, and each lane's are consecutive
/// within them, but which lane gets the lower IDs is unspecified. When fewer
/// IDs are left than the lanes ask for in total, every lane gets
/// `id_counter_none`, `next_word` is unchanged, and the total is added to
/// `refused_word`. Lanes that ask for `0` IDs get `id_counter_none`. If the
/// sum reaches 2^32, this is not detected: lanes may get overlapping IDs.
///
/// The result may differ between lanes. Requires the setup described in
/// "Set up a counter" and the WESL flag `unrestricted_pointer_parameters`.
/// See "Read results and reuse the counter" for when the allocated items
/// can be read.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges` and
/// `broadcast_u32` from `nibe_gpu::collectives`, shared with other calls to
/// them: a 4-byte one (16 bytes toward the device's workgroup storage limit)
/// and a 16-byte one.
@if(unrestricted_pointer_parameters)
public fn id_counter_take_batch(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: IdCounter,
    count: u32,
    ctx: WorkgroupContext,
) -> u32 {
    // Share out the workgroup's total, then one lane takes it from the counter.
    let range = allocate_ranges(count, ctx);
    var first = id_counter_none;
    if ctx.index == 0u {
        first = id_counter_take(buffer, counter, range.total);
    }
    let base = broadcast_u32(first, 0u, ctx);
    if base == id_counter_none || count == 0u {
        return id_counter_none;
    }
    return base + range.offset;
}

// Adds `count` to the counter's refused word, stopping at 0xffffffff.
@if(unrestricted_pointer_parameters)
fn add_refused(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: IdCounter,
    count: u32,
) {
    var refused = atomicLoad(&(*buffer)[counter.refused_word]);
    loop {
        let total = refused + min(count, 0xffffffffu - refused);
        if total == refused {
            return;
        }
        let claim = atomicCompareExchangeWeak(&(*buffer)[counter.refused_word], refused, total);
        if claim.exchanged {
            return;
        }
        refused = claim.old_value;
    }
}
