// Generated from src/shaders/collections/device/id_counter.wesl.j2. Do not edit.
//! Allocate unique IDs for items created by a compute shader, such as particles,
//! mesh elements, or records appended to an output buffer. Use this module when
//! the number of items each invocation produces is only known while the shader
//! runs. A shared counter reserves consecutive ranges of `u32` IDs, up to a
//! capacity you choose.
//!
//! ### Choose the right kind of ID
//!
//! For kernel-wide uniqueness (across all workgroups in a dispatch), use one
//! [`RawDeviceIdCounter`] backed by the same storage-buffer words for every caller. All
//! three `RawDeviceIdCounter` functions in this module draw from that counter, including
//! [`id_counter_take_batch`]. Separate counters can issue the same numeric IDs.
//! To take IDs from several counters together, such as a vertex, an edge and a
//! face counter, see "Take IDs from several counters at once".
//!
//! For workgroup-wide allocation, use
//! [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges) or
//! [`allocate_ranges_ordered`](nibe_gpu::collectives::allocate::allocate_ranges_ordered)
//! in `nibe_gpu::collectives::allocate`. They give each lane a separate range within one collective call. Offsets start at zero again
//! on every call and in every workgroup. The ordered variant assigns ranges in
//! `ctx.index` order. Use these for packing a workgroup's results into a local
//! array or into a region of an output buffer already assigned to that workgroup.
//!
//! If you only need to identify an invocation, use its existing index. Within a
//! workgroup, that is `local_invocation_index` or `WorkgroupContext.index` from
//! `workgroup::context`. Across a dispatch, use
//! [`linear_invocation_index`](nibe_gpu::dispatch::linear_invocation_index) in
//! `nibe_gpu::dispatch`, within its `u32`
//! index limits. These indices suit one output per invocation; no counter is
//! needed. The dispatch module also explains processing a list or a 2D/3D grid.
//!
//! Other allocation needs have their own APIs:
//!
//! - Reusable slots: `bitset_claim` in `nibe_gpu::collections::device::bitset`
//!   or `nibe_gpu::collections::workgroup::raw::bitset`. They claim a free
//!   slot across workgroups or within one workgroup, respectively. Clear its
//!   bit to release it once all uses have finished. A released slot can be
//!   issued again.
//! - Temporary workgroup storage: `arena_acquire` in
//!   `workgroup::arena`, or `scratch_acquire` in
//!   `workgroup::scratch` for the shared scratch buffers. These reserve a region
//!   for the whole workgroup; every lane receives the same region.
//! - Slots grouped by category:
//!   [`histogram_claim`](nibe_gpu::collectives::histogram::histogram_claim) in
//!   `nibe_gpu::collectives::histogram`. After counting items in each bin, it
//!   assigns slots within those bins' workgroup-local ranges. Keep the number of
//!   claims within the counts established for each bin.
//!
//! ### Set up a counter
//!
//! Use a compiler that supports WGSL's `unrestricted_pointer_parameters`
//! language feature. The allocation functions are for compute shaders.
//!
//! You provide a storage buffer of `atomic<u32>` words. [`RawDeviceIdCounter`] is a
//! descriptor identifying two words in that buffer and the capacity of the ID
//! space. The caller allocates storage and initializes the counter.
//!
//! For a dedicated counter, allocate two words (8 bytes) and use
//! [`RawDeviceIdCounter(0u, 1u, capacity)`](nibe_gpu::collections::device::id_counter::RawDeviceIdCounter):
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
//! Use [`id_counter_take`] when one invocation needs a complete range. A request
//! for `count` IDs returns the first ID of that range, or [`id_counter_none`] if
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
//! import nibe_gpu::collections::device::id_counter::{RawDeviceIdCounter, id_counter_none, id_counter_take};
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
//!     let ids = RawDeviceIdCounter(0u, 1u, arrayLength(&output));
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
//! Use [`id_counter_take_up_to`] when you can use fewer IDs than requested. It
//! returns an [`IdCounterGrant`] with `first` and `count`. Process only the granted
//! count; when it is zero, `first` is [`id_counter_none`].
//!
//! With the next ID at 18 and capacity 20,
//! [`id_counter_take(..., 5u)`](nibe_gpu::collections::device::id_counter::id_counter_take)
//! fails and leaves the next ID at 18. Instead,
//! [`id_counter_take_up_to(..., 5u)`](nibe_gpu::collections::device::id_counter::id_counter_take_up_to)
//! grants IDs 18 and 19, advances the next ID to 20, and records 3 refused IDs.
//!
//! This helper uses the preceding example's `counter` and `output` bindings to
//! append as many copies of a value as will fit. It returns the number written.
//!
//! ```wesl
//! import nibe_gpu::collections::device::id_counter::id_counter_take_up_to;
//!
//! fn append_copies(value: u32, requested: u32) -> u32 {
//!     let ids = RawDeviceIdCounter(0u, 1u, arrayLength(&output));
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
//! Use [`id_counter_take_batch`] when all lanes can reach the allocation together.
//! It combines their counts into one request to the shared counter, then gives
//! each lane its own range. The IDs remain unique across every workgroup using
//! that counter. This reduces contention on the storage counter, at the cost of
//! synchronizing the lanes within each workgroup.
//!
//! Every lane must call it in workgroup-uniform control flow, passing the same
//! buffer and counter descriptor. Lanes needing no IDs pass zero and receive
//! [`id_counter_none`]. The sum of the workgroup's counts must be below 2^32.
//! The whole batch succeeds or fails: if there is room for only some of the
//! lanes' requests, no lane receives IDs.
//!
//! Here is the compaction example using batches. All lanes, including those
//! beyond the input, must reach the allocation call.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collections::device::id_counter::{RawDeviceIdCounter, id_counter_none, id_counter_take_batch};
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
//!     let ids = RawDeviceIdCounter(0u, 1u, arrayLength(&output));
//!     let slot = id_counter_take_batch(&counter, ids, select(0u, 1u, keep), ctx);
//!     if slot != id_counter_none {
//!         output[slot] = value;
//!     }
//! }
//! ```
//!
//! Set `WORKGROUP_SIZE` through `workgroup::context` when creating the
//! pipeline and dispatch `(ceil(input_length / WORKGROUP_SIZE), 1, 1)` workgroups.
//! Use the same buffer setup as the independent example. For 1,000 inputs and a
//! workgroup size of 64, dispatch 16 workgroups; the last 24 lanes request zero
//! IDs. Word 0 again counts copied values and word 1 counts omitted values.
//! A refused batch can leave unused capacity: a batch asking for 40 slots fails
//! if only 20 remain. Use independent requests or partial grants when filling
//! that remaining space matters more than batching.
//!
//! ### Take IDs from several counters at once
//!
//! Some operations need IDs from several counters, all or nothing. Splitting a
//! mesh edge, for example, might need 1 new vertex, 3 new edges and 2 new
//! faces, each numbered by its own counter. Taking from each counter in turn
//! can fail partway, leaving the IDs already taken unused. The
//! [`id_counter_set_take`] functions avoid this: they decide how much every
//! counter can hand out before any counter hands out IDs.
//!
//! Describe the counters with [`RawDeviceIdCounterSet_vec2u`],
//! [`RawDeviceIdCounterSet_vec3u`] or [`RawDeviceIdCounterSet_vec4u`], for 2, 3
//! or 4 counters. Component `k` of each field belongs to counter `k`. Each
//! counter needs a third word besides the two of a [`RawDeviceIdCounter`]:
//!
//! - The next word and refused word work as for `RawDeviceIdCounter`.
//! - The reserved word counts the IDs handed out plus room held for calls in
//!   progress. Initialize it to the same value as the next word, which must be
//!   at most the counter's capacity.
//!
//! A request is a number of units, each of `per_unit[k]` consecutive IDs from
//! counter `k`. A grant gives the number of units granted and each counter's
//! first ID. Use [`id_counter_set_take`] for all or nothing, and
//! [`id_counter_set_take_up_to`] to accept as many units as fit in every
//! counter. The batch forms combine a workgroup's requests, as
//! [`id_counter_take_batch`] does.
//!
//! This helper takes IDs for as many edge splits as fit. Its nine-word
//! `counters` buffer holds the next words in words 0 to 2, the reserved words
//! in words 3 to 5, and the refused words in words 6 to 8. Initialize words 3
//! to 5 to the same values as words 0 to 2.
//!
//! ```wesl
//! import nibe_gpu::collections::device::id_counter::{RawDeviceIdCounterSet_vec3u, IdCounterSetGrant_vec3u, id_counter_set_take_up_to_vec3u};
//!
//! @group(0) @binding(0) var<storage, read_write> counters: array<atomic<u32>>;
//!
//! // Vertex, edge and face capacities.
//! const element_capacity = vec3u(4096u, 12288u, 8192u);
//!
//! fn take_split_ids(splits: u32) -> IdCounterSetGrant_vec3u {
//!     let split_ids = RawDeviceIdCounterSet_vec3u(vec3u(0u, 1u, 2u), vec3u(3u, 4u, 5u), vec3u(6u, 7u, 8u), element_capacity);
//!     return id_counter_set_take_up_to_vec3u(&counters, split_ids, vec3u(1u, 3u, 2u), splits);
//! }
//! ```
//!
//! Split `i`, below `grant.units`, uses vertex `grant.first.x + i`, edges from
//! `grant.first.y + 3 * i` and faces from `grant.first.z + 2 * i`. Splits from
//! `grant.units` on were refused; each counter's refused word counts its IDs for
//! them.
//!
//! When calls run at the same time, these functions guarantee:
//!
//! - No IDs are left unused. A counter hands out IDs only to calls that every
//!   counter has room for, and a call that is granted units gets its IDs from
//!   every counter. Every ID below a counter's next word belongs to a grant.
//! - The counters never pass their capacities.
//! - Once all calls have finished, each reserved word equals its next word.
//! - A call can be refused, or granted fewer units, because of room that
//!   another call holds for a moment and then gives back. Counters can then
//!   finish with room left even though a call was refused.
//!
//! A take is not one atomic step across the counters. While calls are in
//! progress, another invocation can see one counter's next word advanced and
//! another's not yet, or a reserved word above its next word. Read the words
//! after the producing dispatch has finished.
//!
//! Refusals are counted in IDs for each counter, as for [`RawDeviceIdCounter`]. To retry
//! the refused work after a dispatch, give each counter a capacity of at least
//! its next value plus its refused count, computed on the host in 64 bits,
//! and clear the refused words. The "Handle exhaustion and ordering" section
//! describes the rest of the retry.
//!
//! While any call is in progress, take from these counters only through the
//! [`id_counter_set_take`] functions. A counter may belong to several sets at
//! once, such as a vertex counter shared by two sets, as long as every set uses
//! the same three words and capacity for it. Between dispatches, you can also
//! use a counter's next and refused words as a [`RawDeviceIdCounter`]. Afterwards, set
//! its reserved word to its next word before using the set functions again.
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
//!
//! To reset a counter:
//!
//! 1. Wait until all earlier allocations and accesses have finished.
//! 2. Set the next ID to zero to start over, or to the end of the retained
//!    items to append.
//! 3. Clear the refused count for the next attempt.
//! 4. For a counter in a [`RawDeviceIdCounterSet`], set its reserved word to the new
//!    next ID too.
//!
//! Resetting can issue old IDs again, so callers must no longer rely on their
//! previous ownership.
//!
//! The counter never releases individual IDs. A successful reservation stays
//! allocated even if its caller later abandons the item. If an operation takes
//! IDs from two counters with [`id_counter_take`] and the second take fails, the
//! first remains allocated. Such cases can leave unwritten slots below the next
//! ID. Take from both with the [`id_counter_set_take`] functions instead, or track
//! the unused IDs in your application.
//!
//! ### Handle exhaustion and ordering
//!
//! The counter never advances beyond capacity and never wraps. Valid IDs are
//! below `capacity`, whose maximum is `0xffffffff`; [`id_counter_none`] has that
//! value and is never a valid ID.
//!
//! The refused word counts IDs. A failed exact request adds its whole
//! count; a partial grant adds only its ungranted count. Failed retries count
//! again. This word saturates at `0xffffffff`, so that value means the actual
//! refused count may be larger. Zero-length requests do not affect it.
//!
//! To retry unfulfilled work after a dispatch:
//!
//! 1. Preserve successful output and the next ID.
//! 2. Retain the unfulfilled work in your application, including the remainder
//!    of partial grants; the counter does not record which requests failed.
//! 3. Grow the output buffer and capacity as needed. Below saturation,
//!    `next + refused` provides enough capacity for the recorded unfulfilled
//!    requests. Compute the sum on the host in 64 bits and check buffer limits
//!    and the `u32` capacity limit.
//! 4. Clear the refused word, then retry only the unfulfilled work.
//!
//! Replaying the entire input while preserving successful output would append
//! duplicates. Work exceeding one counter's ID space needs separate output
//! batches or separately identified counters.
//!
//! Allocation order depends on which invocations reach the counter first.
//! Neither individual calls nor batches guarantee input order or reproducible
//! assignment of IDs.
//! [`allocate_ranges_ordered`](nibe_gpu::collectives::allocate::allocate_ranges_ordered)
//! in `nibe_gpu::collectives::allocate` orders lanes within one workgroup. For
//! stable output across
//! workgroups, compute output offsets from input order in a separate pass.
//!
//! Concurrent requests retry atomic compare-exchanges as necessary. Retry counts
//! have no fixed bound and can grow under contention. The functions do not wait
//! for another invocation to publish data or release a lock.

import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::allocate::allocate_ranges;
import nibe_gpu::collectives::broadcast::{
    broadcast_u32,
    broadcast_vec2u,
    broadcast_vec3u,
    broadcast_vec4u
};

/// IDs granted by [`id_counter_take_up_to`].
public struct IdCounterGrant {
    /// The first ID. The grant is `first` up to, but not including,
    /// `first + count`. [`id_counter_none`] when `count` is `0`.
    first: u32,

    /// Number of IDs granted, from `0` up to the number asked for.
    count: u32,
}

/// The sentinel returned when a request receives no IDs. Never a valid
/// ID, since IDs are below `capacity`, which is at most `0xffffffff`.
public const id_counter_none: u32 = 0xffffffffu;

/// IDs granted by the [`id_counter_set_take`] functions.
/// @family IdCounterSetGrant
/// @variant type=vec2u
public struct IdCounterSetGrant_vec2u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. [`id_counter_none`]
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec2u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
}

/// IDs granted by the [`id_counter_set_take`] functions.
/// @family IdCounterSetGrant
/// @variant type=vec3u
public struct IdCounterSetGrant_vec3u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. [`id_counter_none`]
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec3u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
}

/// IDs granted by the [`id_counter_set_take`] functions.
/// @family IdCounterSetGrant
/// @variant type=vec4u
public struct IdCounterSetGrant_vec4u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. [`id_counter_none`]
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec4u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
}

/// Buffer indices of an ID counter's state words and its ID capacity.
///
/// The counter uses two distinct words, so it can share a buffer with other
/// counters or data. For a dedicated two-word buffer, use
/// `RawDeviceIdCounter(0u, 1u, capacity)` and initialize both words to zero. Here,
/// `capacity` limits the IDs issued, independently of the counter buffer's
/// length.
///
/// Requires `next_word` and `refused_word` to be different words inside the
/// buffer. See the module's "Set up a counter" section.
public struct RawDeviceIdCounter {
    /// Buffer index of the word that holds the lowest ID not yet handed out.
    next_word: u32,

    /// Buffer index of the word that adds up refused IDs, saturating at
    /// `0xffffffff`.
    refused_word: u32,

    /// Number of IDs: every ID handed out is below it. At most `0xffffffff`.
    capacity: u32,
}

/// Takes `count` consecutive IDs from the counter `counter` in `buffer`, all
/// or none, and returns the first.
///
/// Returns
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none)
/// and leaves `next_word` unchanged when fewer than `count` IDs are left; it then adds `count` to `refused_word`. Asking for `0`
/// IDs returns `id_counter_none` and changes nothing.
///
/// Any invocation may call this independently, in any control flow. Requires
/// the setup described in "Set up a counter". See "Read results and reuse the counter"
/// for when the allocated items can be read.
public fn id_counter_take(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: RawDeviceIdCounter,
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
/// the setup described in "Set up a counter". See "Read results and reuse the counter"
/// for when the allocated items can be read.
public fn id_counter_take_up_to(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: RawDeviceIdCounter,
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
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none),
/// `next_word` is unchanged, and the total is added to
/// `refused_word`. Lanes that ask for `0` IDs get `id_counter_none`. If the
/// sum reaches 2^32, this is not detected: lanes may get overlapping IDs.
///
/// The result may differ between lanes. Requires the setup described in
/// "Set up a counter".
/// See "Read results and reuse the counter" for when the allocated items
/// can be read.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges) and
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) from
/// `nibe_gpu::collectives`, shared with other calls to
/// them: a 4-byte one (16 bytes toward the device's workgroup storage limit)
/// and a 16-byte one.
public fn id_counter_take_batch(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: RawDeviceIdCounter,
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

/// Buffer indices of the state words of 2 ID counters that hand out IDs
/// together, and their ID capacities. Component `k` of each field belongs to
/// counter `k`.
///
/// Each counter uses three distinct words: the two words of a [`RawDeviceIdCounter`]
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family RawDeviceIdCounterSet
/// @variant type=vec2u
public struct RawDeviceIdCounterSet_vec2u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in [`RawDeviceIdCounter`].
    next_words: vec2u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec2u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in [`RawDeviceIdCounter`].
    refused_words: vec2u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec2u,
}

/// Takes `units` units from the counters `counters` in `buffer`, all or none,
/// where each unit is `per_unit[k]` consecutive IDs from counter `k`.
///
/// Either every counter hands out its share, or none does: a refusal leaves
/// no IDs taken. A grant's `units` is `units` on success and `0` on refusal.
/// On refusal, every counter's `next_words` word is unchanged, and
/// `units * per_unit[k]` is added to counter `k`'s refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec2u
public fn id_counter_set_take_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return take_set_vec2u(buffer, counters, per_unit, units, true);
}

/// Takes as many as `units` units from the counters `counters` in `buffer` as
/// fit in all of them, where each unit is `per_unit[k]` consecutive IDs from
/// counter `k`.
///
/// Every counter hands out the same number of units, possibly none, so no
/// counter is left with IDs that the others could not match. For each
/// counter, the ungranted `(units - granted) * per_unit[k]` IDs are added to
/// its refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// [`id_counter_set_take`] functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec2u
public fn id_counter_set_take_up_to_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
) -> IdCounterSetGrant_vec2u {
    return take_set_vec2u(buffer, counters, per_unit, units, false);
}

/// Every lane takes `units` units from the counters `counters` in `buffer`,
/// in one request for the whole workgroup, where each unit is `per_unit[k]`
/// consecutive IDs from counter `k`. Either every lane gets its units or none
/// does.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter. Which lane gets the
/// lower IDs is unspecified. When the counters can't hand out every lane's
/// units, every lane gets a grant of `0` units, every `next_words` word is
/// unchanged, and `total * per_unit[k]` is added to counter `k`'s refused
/// word.
///
/// Lanes that ask for `0` units get `0` units. Otherwise each lane's result
/// is as for [`id_counter_set_take`]. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec2u`](nibe_gpu::collectives::broadcast::broadcast_vec2u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec2u
public fn id_counter_set_take_batch_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return take_set_batch_vec2u(buffer, counters, per_unit, units, true, ctx);
}

/// Every lane takes up to `units` units from the counters `counters` in
/// `buffer`, in one request for the whole workgroup, where each unit is
/// `per_unit[k]` consecutive IDs from counter `k`. The workgroup gets as many
/// units as fit in all the counters, shared out among the lanes.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup is granted as for [`id_counter_set_take_up_to`] with `total`
/// units, and refused units are recorded the same way. The granted units are
/// shared out among the asking lanes: some lanes get all of their units, at
/// most one lane gets only part of them, and the other lanes get `0`. Which
/// lanes those are is unspecified.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter.
///
/// Lanes that ask for `0` units get `0` units. The result may differ between
/// lanes. While calls are in progress, take from these counters only through
/// the [`id_counter_set_take`] functions. Requires the setup described in "Take
/// IDs from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec2u`](nibe_gpu::collectives::broadcast::broadcast_vec2u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec2u
public fn id_counter_set_take_up_to_batch_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    return take_set_batch_vec2u(buffer, counters, per_unit, units, false, ctx);
}

// Takes `units` units, or with `exact` false as many as fit, from every
// counter of `counters`.
//
// Room is reserved on each counter's reserved word first. Reserved room is a
// count so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
fn take_set_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    exact: bool,
) -> IdCounterSetGrant_vec2u {
    // Estimate the grant from the room every counter has now, so that a
    // counter with little room doesn't make the others over-reserve.
    var granted = units;
    var room = vec2u(0u);
    for(var k = 0u; k < 2u; k++) {
        if per_unit[k] != 0u {
            let reserved = atomicLoad(&(*buffer)[counters.reserved_words[k]]);
            room[k] = (counters.capacity[k] - reserved) / per_unit[k];
            granted = min(granted, room[k]);
        }
    }
    if exact && granted < units {
        granted = 0u;
    }

    // Reserve room counter by counter, the one with the least room first. A
    // counter with less room than the grant so far lowers it for the
    // counters after it.
    var held = vec2u(0u);
    var done = per_unit == vec2u(0u);
    for(var step = 0u; step < 2u && granted != 0u; step++) {
        // Pick the counter not yet reserved with the least room.
        var k = 2u;
        for(var j = 0u; j < 2u; j++) {
            if !done[j] && (k == 2u || room[j] < room[k]) {
                k = j;
            }
        }
        if k == 2u {
            break;
        }
        done[k] = true;
        let word = counters.reserved_words[k];
        var reserved = atomicLoad(&(*buffer)[word]);
        loop {
            var fit = min(granted, (counters.capacity[k] - reserved) / per_unit[k]);
            if exact && fit < granted {
                fit = 0u;
            }
            if fit == 0u {
                granted = 0u;
                break;
            }
            let claim = atomicCompareExchangeWeak(
                    &(*buffer)[word],
                    reserved,
                    reserved + fit * per_unit[k],
                );
            if claim.exchanged {
                granted = fit;
                held[k] = fit;
                break;
            }
            reserved = claim.old_value;
        }
    }

    // Give back room reserved beyond the final grant.
    for(var k = 0u; k < 2u; k++) {
        if held[k] > granted {
            atomicSub(&(*buffer)[counters.reserved_words[k]], (held[k] - granted) * per_unit[k]);
        }
    }

    // Hand out the IDs and record what was refused.
    var first = vec2u(id_counter_none);
    for(var k = 0u; k < 2u; k++) {
        if per_unit[k] == 0u {
            continue;
        }
        if granted != 0u {
            // A granted ID is below `capacity`, so it never equals
            // `id_counter_none` and this never breaks. Checking it stops
            // NVIDIA's DX12 driver from dropping the `atomicAdd` when the caller
            // ignores this counter's first ID and asks for a constant
            // `0xffffffff` units.
            let base = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
            if base == id_counter_none {
                break;
            }
            first[k] = base;
        }
        if granted < units {
            let counter = RawDeviceIdCounter(
                    counters.next_words[k],
                    counters.refused_words[k],
                    counters.capacity[k],
                );
            add_refused(buffer, counter, (units - granted) * per_unit[k]);
        }
    }
    if granted == 0u {
        return IdCounterSetGrant_vec2u(vec2u(id_counter_none), 0u);
    }
    return IdCounterSetGrant_vec2u(first, granted);
}

// The workgroup collective behind both batch forms.
fn take_set_batch_vec2u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec2u,
    per_unit: vec2u,
    units: u32,
    exact: bool,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec2u {
    // Share out the workgroup's total, then one lane takes it from the counters.
    let range = allocate_ranges(units, ctx);
    var grant = IdCounterSetGrant_vec2u(vec2u(id_counter_none), 0u);
    if ctx.index == 0u {
        grant = take_set_vec2u(buffer, counters, per_unit, range.total, exact);
    }
    let base = broadcast_vec2u(grant.first, 0u, ctx);
    let granted = broadcast_u32(grant.units, 0u, ctx);

    // This lane's units are those of its range that fall within the grant.
    let lane_units = min(units, granted - min(range.offset, granted));
    if lane_units == 0u {
        return IdCounterSetGrant_vec2u(vec2u(id_counter_none), 0u);
    }
    // Counters with no IDs per unit have `id_counter_none` as their base and
    // add nothing to it.
    return IdCounterSetGrant_vec2u(base + range.offset * per_unit, lane_units);
}

/// Buffer indices of the state words of 3 ID counters that hand out IDs
/// together, and their ID capacities. Component `k` of each field belongs to
/// counter `k`.
///
/// Each counter uses three distinct words: the two words of a [`RawDeviceIdCounter`]
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family RawDeviceIdCounterSet
/// @variant type=vec3u
public struct RawDeviceIdCounterSet_vec3u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in [`RawDeviceIdCounter`].
    next_words: vec3u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec3u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in [`RawDeviceIdCounter`].
    refused_words: vec3u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec3u,
}

/// Takes `units` units from the counters `counters` in `buffer`, all or none,
/// where each unit is `per_unit[k]` consecutive IDs from counter `k`.
///
/// Either every counter hands out its share, or none does: a refusal leaves
/// no IDs taken. A grant's `units` is `units` on success and `0` on refusal.
/// On refusal, every counter's `next_words` word is unchanged, and
/// `units * per_unit[k]` is added to counter `k`'s refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec3u
public fn id_counter_set_take_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return take_set_vec3u(buffer, counters, per_unit, units, true);
}

/// Takes as many as `units` units from the counters `counters` in `buffer` as
/// fit in all of them, where each unit is `per_unit[k]` consecutive IDs from
/// counter `k`.
///
/// Every counter hands out the same number of units, possibly none, so no
/// counter is left with IDs that the others could not match. For each
/// counter, the ungranted `(units - granted) * per_unit[k]` IDs are added to
/// its refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// [`id_counter_set_take`] functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec3u
public fn id_counter_set_take_up_to_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
) -> IdCounterSetGrant_vec3u {
    return take_set_vec3u(buffer, counters, per_unit, units, false);
}

/// Every lane takes `units` units from the counters `counters` in `buffer`,
/// in one request for the whole workgroup, where each unit is `per_unit[k]`
/// consecutive IDs from counter `k`. Either every lane gets its units or none
/// does.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter. Which lane gets the
/// lower IDs is unspecified. When the counters can't hand out every lane's
/// units, every lane gets a grant of `0` units, every `next_words` word is
/// unchanged, and `total * per_unit[k]` is added to counter `k`'s refused
/// word.
///
/// Lanes that ask for `0` units get `0` units. Otherwise each lane's result
/// is as for [`id_counter_set_take`]. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec3u`](nibe_gpu::collectives::broadcast::broadcast_vec3u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec3u
public fn id_counter_set_take_batch_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return take_set_batch_vec3u(buffer, counters, per_unit, units, true, ctx);
}

/// Every lane takes up to `units` units from the counters `counters` in
/// `buffer`, in one request for the whole workgroup, where each unit is
/// `per_unit[k]` consecutive IDs from counter `k`. The workgroup gets as many
/// units as fit in all the counters, shared out among the lanes.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup is granted as for [`id_counter_set_take_up_to`] with `total`
/// units, and refused units are recorded the same way. The granted units are
/// shared out among the asking lanes: some lanes get all of their units, at
/// most one lane gets only part of them, and the other lanes get `0`. Which
/// lanes those are is unspecified.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter.
///
/// Lanes that ask for `0` units get `0` units. The result may differ between
/// lanes. While calls are in progress, take from these counters only through
/// the [`id_counter_set_take`] functions. Requires the setup described in "Take
/// IDs from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec3u`](nibe_gpu::collectives::broadcast::broadcast_vec3u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec3u
public fn id_counter_set_take_up_to_batch_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    return take_set_batch_vec3u(buffer, counters, per_unit, units, false, ctx);
}

// Takes `units` units, or with `exact` false as many as fit, from every
// counter of `counters`.
//
// Room is reserved on each counter's reserved word first. Reserved room is a
// count so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
fn take_set_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    exact: bool,
) -> IdCounterSetGrant_vec3u {
    // Estimate the grant from the room every counter has now, so that a
    // counter with little room doesn't make the others over-reserve.
    var granted = units;
    var room = vec3u(0u);
    for(var k = 0u; k < 3u; k++) {
        if per_unit[k] != 0u {
            let reserved = atomicLoad(&(*buffer)[counters.reserved_words[k]]);
            room[k] = (counters.capacity[k] - reserved) / per_unit[k];
            granted = min(granted, room[k]);
        }
    }
    if exact && granted < units {
        granted = 0u;
    }

    // Reserve room counter by counter, the one with the least room first. A
    // counter with less room than the grant so far lowers it for the
    // counters after it.
    var held = vec3u(0u);
    var done = per_unit == vec3u(0u);
    for(var step = 0u; step < 3u && granted != 0u; step++) {
        // Pick the counter not yet reserved with the least room.
        var k = 3u;
        for(var j = 0u; j < 3u; j++) {
            if !done[j] && (k == 3u || room[j] < room[k]) {
                k = j;
            }
        }
        if k == 3u {
            break;
        }
        done[k] = true;
        let word = counters.reserved_words[k];
        var reserved = atomicLoad(&(*buffer)[word]);
        loop {
            var fit = min(granted, (counters.capacity[k] - reserved) / per_unit[k]);
            if exact && fit < granted {
                fit = 0u;
            }
            if fit == 0u {
                granted = 0u;
                break;
            }
            let claim = atomicCompareExchangeWeak(
                    &(*buffer)[word],
                    reserved,
                    reserved + fit * per_unit[k],
                );
            if claim.exchanged {
                granted = fit;
                held[k] = fit;
                break;
            }
            reserved = claim.old_value;
        }
    }

    // Give back room reserved beyond the final grant.
    for(var k = 0u; k < 3u; k++) {
        if held[k] > granted {
            atomicSub(&(*buffer)[counters.reserved_words[k]], (held[k] - granted) * per_unit[k]);
        }
    }

    // Hand out the IDs and record what was refused.
    var first = vec3u(id_counter_none);
    for(var k = 0u; k < 3u; k++) {
        if per_unit[k] == 0u {
            continue;
        }
        if granted != 0u {
            // A granted ID is below `capacity`, so it never equals
            // `id_counter_none` and this never breaks. Checking it stops
            // NVIDIA's DX12 driver from dropping the `atomicAdd` when the caller
            // ignores this counter's first ID and asks for a constant
            // `0xffffffff` units.
            let base = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
            if base == id_counter_none {
                break;
            }
            first[k] = base;
        }
        if granted < units {
            let counter = RawDeviceIdCounter(
                    counters.next_words[k],
                    counters.refused_words[k],
                    counters.capacity[k],
                );
            add_refused(buffer, counter, (units - granted) * per_unit[k]);
        }
    }
    if granted == 0u {
        return IdCounterSetGrant_vec3u(vec3u(id_counter_none), 0u);
    }
    return IdCounterSetGrant_vec3u(first, granted);
}

// The workgroup collective behind both batch forms.
fn take_set_batch_vec3u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec3u,
    per_unit: vec3u,
    units: u32,
    exact: bool,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec3u {
    // Share out the workgroup's total, then one lane takes it from the counters.
    let range = allocate_ranges(units, ctx);
    var grant = IdCounterSetGrant_vec3u(vec3u(id_counter_none), 0u);
    if ctx.index == 0u {
        grant = take_set_vec3u(buffer, counters, per_unit, range.total, exact);
    }
    let base = broadcast_vec3u(grant.first, 0u, ctx);
    let granted = broadcast_u32(grant.units, 0u, ctx);

    // This lane's units are those of its range that fall within the grant.
    let lane_units = min(units, granted - min(range.offset, granted));
    if lane_units == 0u {
        return IdCounterSetGrant_vec3u(vec3u(id_counter_none), 0u);
    }
    // Counters with no IDs per unit have `id_counter_none` as their base and
    // add nothing to it.
    return IdCounterSetGrant_vec3u(base + range.offset * per_unit, lane_units);
}

/// Buffer indices of the state words of 4 ID counters that hand out IDs
/// together, and their ID capacities. Component `k` of each field belongs to
/// counter `k`.
///
/// Each counter uses three distinct words: the two words of a [`RawDeviceIdCounter`]
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family RawDeviceIdCounterSet
/// @variant type=vec4u
public struct RawDeviceIdCounterSet_vec4u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in [`RawDeviceIdCounter`].
    next_words: vec4u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec4u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in [`RawDeviceIdCounter`].
    refused_words: vec4u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec4u,
}

/// Takes `units` units from the counters `counters` in `buffer`, all or none,
/// where each unit is `per_unit[k]` consecutive IDs from counter `k`.
///
/// Either every counter hands out its share, or none does: a refusal leaves
/// no IDs taken. A grant's `units` is `units` on success and `0` on refusal.
/// On refusal, every counter's `next_words` word is unchanged, and
/// `units * per_unit[k]` is added to counter `k`'s refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec4u
public fn id_counter_set_take_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return take_set_vec4u(buffer, counters, per_unit, units, true);
}

/// Takes as many as `units` units from the counters `counters` in `buffer` as
/// fit in all of them, where each unit is `per_unit[k]` consecutive IDs from
/// counter `k`.
///
/// Every counter hands out the same number of units, possibly none, so no
/// counter is left with IDs that the others could not match. For each
/// counter, the ungranted `(units - granted) * per_unit[k]` IDs are added to
/// its refused word.
///
/// Counters whose `per_unit` is `0` are not accessed. Asking for `0` units
/// grants none and changes nothing. If every `per_unit` is `0`, every unit is
/// granted, with every `first` set to
/// [`id_counter_none`](nibe_gpu::collections::device::id_counter::id_counter_none).
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// [`id_counter_set_take`] functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec4u
public fn id_counter_set_take_up_to_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
) -> IdCounterSetGrant_vec4u {
    return take_set_vec4u(buffer, counters, per_unit, units, false);
}

/// Every lane takes `units` units from the counters `counters` in `buffer`,
/// in one request for the whole workgroup, where each unit is `per_unit[k]`
/// consecutive IDs from counter `k`. Either every lane gets its units or none
/// does.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter. Which lane gets the
/// lower IDs is unspecified. When the counters can't hand out every lane's
/// units, every lane gets a grant of `0` units, every `next_words` word is
/// unchanged, and `total * per_unit[k]` is added to counter `k`'s refused
/// word.
///
/// Lanes that ask for `0` units get `0` units. Otherwise each lane's result
/// is as for [`id_counter_set_take`]. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec4u`](nibe_gpu::collectives::broadcast::broadcast_vec4u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec4u
public fn id_counter_set_take_batch_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return take_set_batch_vec4u(buffer, counters, per_unit, units, true, ctx);
}

/// Every lane takes up to `units` units from the counters `counters` in
/// `buffer`, in one request for the whole workgroup, where each unit is
/// `per_unit[k]` consecutive IDs from counter `k`. The workgroup gets as many
/// units as fit in all the counters, shared out among the lanes.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `buffer`, `counters` and `per_unit` on every lane;
/// - pass `units` of `0` from lanes that need no IDs;
/// - keep the sum `total` of all lanes' `units` below 2^32, and
///   `total * per_unit[k]` at most `0xffffffff` for every counter.
///
/// The workgroup is granted as for [`id_counter_set_take_up_to`] with `total`
/// units, and refused units are recorded the same way. The granted units are
/// shared out among the asking lanes: some lanes get all of their units, at
/// most one lane gets only part of them, and the other lanes get `0`. Which
/// lanes those are is unspecified.
///
/// The workgroup's IDs from each counter are consecutive, and each lane's are
/// consecutive within them. Lanes take their units in the same order from
/// every counter: the lane whose IDs come `j` units into the workgroup's IDs
/// of one counter starts `j` units in for every counter.
///
/// Lanes that ask for `0` units get `0` units. The result may differ between
/// lanes. While calls are in progress, take from these counters only through
/// the [`id_counter_set_take`] functions. Requires the setup described in "Take
/// IDs from several counters at once". That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of
/// [`allocate_ranges`](nibe_gpu::collectives::allocate::allocate_ranges),
/// [`broadcast_u32`](nibe_gpu::collectives::broadcast::broadcast_u32) and
/// [`broadcast_vec4u`](nibe_gpu::collectives::broadcast::broadcast_vec4u)
/// from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec4u
public fn id_counter_set_take_up_to_batch_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    return take_set_batch_vec4u(buffer, counters, per_unit, units, false, ctx);
}

// Takes `units` units, or with `exact` false as many as fit, from every
// counter of `counters`.
//
// Room is reserved on each counter's reserved word first. Reserved room is a
// count so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
fn take_set_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    exact: bool,
) -> IdCounterSetGrant_vec4u {
    // Estimate the grant from the room every counter has now, so that a
    // counter with little room doesn't make the others over-reserve.
    var granted = units;
    var room = vec4u(0u);
    for(var k = 0u; k < 4u; k++) {
        if per_unit[k] != 0u {
            let reserved = atomicLoad(&(*buffer)[counters.reserved_words[k]]);
            room[k] = (counters.capacity[k] - reserved) / per_unit[k];
            granted = min(granted, room[k]);
        }
    }
    if exact && granted < units {
        granted = 0u;
    }

    // Reserve room counter by counter, the one with the least room first. A
    // counter with less room than the grant so far lowers it for the
    // counters after it.
    var held = vec4u(0u);
    var done = per_unit == vec4u(0u);
    for(var step = 0u; step < 4u && granted != 0u; step++) {
        // Pick the counter not yet reserved with the least room.
        var k = 4u;
        for(var j = 0u; j < 4u; j++) {
            if !done[j] && (k == 4u || room[j] < room[k]) {
                k = j;
            }
        }
        if k == 4u {
            break;
        }
        done[k] = true;
        let word = counters.reserved_words[k];
        var reserved = atomicLoad(&(*buffer)[word]);
        loop {
            var fit = min(granted, (counters.capacity[k] - reserved) / per_unit[k]);
            if exact && fit < granted {
                fit = 0u;
            }
            if fit == 0u {
                granted = 0u;
                break;
            }
            let claim = atomicCompareExchangeWeak(
                    &(*buffer)[word],
                    reserved,
                    reserved + fit * per_unit[k],
                );
            if claim.exchanged {
                granted = fit;
                held[k] = fit;
                break;
            }
            reserved = claim.old_value;
        }
    }

    // Give back room reserved beyond the final grant.
    for(var k = 0u; k < 4u; k++) {
        if held[k] > granted {
            atomicSub(&(*buffer)[counters.reserved_words[k]], (held[k] - granted) * per_unit[k]);
        }
    }

    // Hand out the IDs and record what was refused.
    var first = vec4u(id_counter_none);
    for(var k = 0u; k < 4u; k++) {
        if per_unit[k] == 0u {
            continue;
        }
        if granted != 0u {
            // A granted ID is below `capacity`, so it never equals
            // `id_counter_none` and this never breaks. Checking it stops
            // NVIDIA's DX12 driver from dropping the `atomicAdd` when the caller
            // ignores this counter's first ID and asks for a constant
            // `0xffffffff` units.
            let base = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
            if base == id_counter_none {
                break;
            }
            first[k] = base;
        }
        if granted < units {
            let counter = RawDeviceIdCounter(
                    counters.next_words[k],
                    counters.refused_words[k],
                    counters.capacity[k],
                );
            add_refused(buffer, counter, (units - granted) * per_unit[k]);
        }
    }
    if granted == 0u {
        return IdCounterSetGrant_vec4u(vec4u(id_counter_none), 0u);
    }
    return IdCounterSetGrant_vec4u(first, granted);
}

// The workgroup collective behind both batch forms.
fn take_set_batch_vec4u(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counters: RawDeviceIdCounterSet_vec4u,
    per_unit: vec4u,
    units: u32,
    exact: bool,
    ctx: WorkgroupContext,
) -> IdCounterSetGrant_vec4u {
    // Share out the workgroup's total, then one lane takes it from the counters.
    let range = allocate_ranges(units, ctx);
    var grant = IdCounterSetGrant_vec4u(vec4u(id_counter_none), 0u);
    if ctx.index == 0u {
        grant = take_set_vec4u(buffer, counters, per_unit, range.total, exact);
    }
    let base = broadcast_vec4u(grant.first, 0u, ctx);
    let granted = broadcast_u32(grant.units, 0u, ctx);

    // This lane's units are those of its range that fall within the grant.
    let lane_units = min(units, granted - min(range.offset, granted));
    if lane_units == 0u {
        return IdCounterSetGrant_vec4u(vec4u(id_counter_none), 0u);
    }
    // Counters with no IDs per unit have `id_counter_none` as their base and
    // add nothing to it.
    return IdCounterSetGrant_vec4u(base + range.offset * per_unit, lane_units);
}

// Adds `count` to the counter's refused word, stopping at 0xffffffff.
fn add_refused(
    buffer: ptr<storage, array<atomic<u32>>, read_write>,
    counter: RawDeviceIdCounter,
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
