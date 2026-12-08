// Generated from src/shaders/collections/workgroup/raw/id_counter.wesl.j2. Do not edit.
//! Allocate unique IDs within one workgroup from a counter in workgroup memory.
//! Invocations reserve consecutive ranges of `u32` IDs, up to a capacity you
//! choose, when the number each needs is only known while the shader runs.
//!
//! This is the raw layer: each function takes the atomic workgroup array that
//! holds the counter's words. For a counter that Nibe places in its own scratch
//! memory, use `nibe_gpu::collections::workgroup::id_counter`. For IDs unique
//! across a whole dispatch, use `nibe_gpu::collections::device::id_counter`,
//! which has the same operations and explains them in more detail. To give
//! each lane a range in one collective call, without a counter that persists
//! between calls, use `allocate_ranges` in `nibe_gpu::collectives::allocate`.
//!
//! ### Set up a counter
//!
//! Enable the WESL flag `unrestricted_pointer_parameters` and use a compiler
//! that supports the WGSL feature of the same name. The functions run in
//! compute shaders only, and take a pointer to an
//! `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>`, where `ATOMIC_SCRATCH_SIZE` comes
//! from `nibe_gpu::workgroup::scratch`: usually `atomic_scratch` itself, or
//! your own array of exactly that type.
//!
//! `IdCounter(next_word, refused_word, capacity)` names two distinct words of
//! that array and the number of IDs:
//!
//! - `next_word` holds the next ID to hand out. Initialize it to `0`, or to the
//!   number of existing items when appending.
//! - `refused_word` adds up requested IDs that were not granted. Initialize it
//!   to `0`.
//! - Every ID handed out is below `capacity`, at most `0xffffffff`.
//!
//! Initialize the words before any invocation takes IDs: write them from one
//! invocation, then have every invocation reach `workgroupBarrier()`. Workgroup
//! memory starts uninitialized in each workgroup.
//!
//! ### Take IDs from several counters at once
//!
//! `IdCounterSet_vec2u`, `_vec3u` and `_vec4u` describe two to four counters
//! that hand out IDs together, for example one vertex and two edge IDs per
//! unit. Each counter uses three words: the two of an `IdCounter`, and a
//! `reserved_words` word initialized to the same value as its next word. The
//! `id_counter_set_take` functions take the same number of units from every
//! counter, or none. While calls are in progress, take from these counters only
//! through those functions.
//!
//! ### Read results and reuse the counter
//!
//! Taking IDs does not make the data you then write visible to other
//! invocations. Separate writing from reading with a `workgroupBarrier()` that
//! every invocation reaches. Read the next and refused words after such a
//! barrier too: while calls are in progress they change separately.
//!
//! IDs stay unique until you reset the counter. Reset its words only between
//! uses, after every invocation has finished with the earlier IDs and has
//! reached a barrier. For a counter in a set, set its reserved word to its new
//! next word too.
//!
//! The counter never advances past `capacity` and never wraps;
//! `id_counter_none` is never a valid ID. The refused word saturates at
//! `0xffffffff`. Which invocation gets lower IDs is unspecified. Concurrent
//! requests retry atomic compare-exchanges, so retries have no fixed bound;
//! no function waits on another invocation.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. It takes workgroup storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::WorkgroupContext;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::allocate::allocate_ranges;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::broadcast::{
    broadcast_u32,
    broadcast_vec2u,
    broadcast_vec3u,
    broadcast_vec4u
};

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
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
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
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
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
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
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

/// Buffer indices of the state words of 2 ID counters that hand out IDs
/// together, and their ID capacities. Component `k` of each field belongs to
/// counter `k`.
///
/// Each counter uses three distinct words: the two words of an `IdCounter`
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family IdCounterSet
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public struct IdCounterSet_vec2u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in `IdCounter`.
    next_words: vec2u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec2u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in `IdCounter`.
    refused_words: vec2u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec2u,
}

/// IDs granted by the `id_counter_set_take` functions.
/// @family IdCounterSetGrant
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public struct IdCounterSetGrant_vec2u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. `id_counter_none`
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec2u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
/// is as for `id_counter_set_take`. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec2u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
/// The workgroup is granted as for `id_counter_set_take_up_to` with `total`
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
/// the `id_counter_set_take` functions. Requires the setup described in "Take
/// IDs from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec2u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec2u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
// count, not a range of IDs, so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
@if(unrestricted_pointer_parameters)
fn take_set_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
            first[k] = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
        }
        if granted < units {
            let counter = IdCounter(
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
@if(unrestricted_pointer_parameters)
fn take_set_batch_vec2u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec2u,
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
/// Each counter uses three distinct words: the two words of an `IdCounter`
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family IdCounterSet
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public struct IdCounterSet_vec3u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in `IdCounter`.
    next_words: vec3u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec3u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in `IdCounter`.
    refused_words: vec3u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec3u,
}

/// IDs granted by the `id_counter_set_take` functions.
/// @family IdCounterSetGrant
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public struct IdCounterSetGrant_vec3u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. `id_counter_none`
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec3u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
/// is as for `id_counter_set_take`. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec3u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
/// The workgroup is granted as for `id_counter_set_take_up_to` with `total`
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
/// the `id_counter_set_take` functions. Requires the setup described in "Take
/// IDs from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec3u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec3u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
// count, not a range of IDs, so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
@if(unrestricted_pointer_parameters)
fn take_set_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
            first[k] = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
        }
        if granted < units {
            let counter = IdCounter(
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
@if(unrestricted_pointer_parameters)
fn take_set_batch_vec3u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec3u,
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
/// Each counter uses three distinct words: the two words of an `IdCounter`
/// and a `reserved_words` word. All the words of all the counters must be
/// different words inside the buffer. See the module's "Take IDs from several
/// counters at once" section.
/// @family IdCounterSet
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public struct IdCounterSet_vec4u {
    /// Buffer index of each counter's word holding the lowest ID not yet
    /// handed out, as in `IdCounter`.
    next_words: vec4u,

    /// Buffer index of each counter's word holding the IDs handed out plus
    /// those held for calls still in progress. Initialize it to the same
    /// value as the next word, which must be at most `capacity`.
    reserved_words: vec4u,

    /// Buffer index of each counter's word that adds up refused IDs,
    /// saturating at `0xffffffff`, as in `IdCounter`.
    refused_words: vec4u,

    /// Each counter's number of IDs: every ID it hands out is below it. At
    /// most `0xffffffff`.
    capacity: vec4u,
}

/// IDs granted by the `id_counter_set_take` functions.
/// @family IdCounterSetGrant
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public struct IdCounterSetGrant_vec4u {
    /// Each counter's first ID. Counter `k`'s IDs are `first[k]` up to, but
    /// not including, `first[k] + units * per_unit[k]`. `id_counter_none`
    /// for a counter whose `per_unit` is `0`, and for every counter when
    /// `units` is `0`.
    first: vec4u,

    /// Number of units granted, from `0` up to the number asked for.
    units: u32,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
/// granted, with every `first` set to `id_counter_none`.
///
/// Requires `units * per_unit[k]` to be at most `0xffffffff` for every
/// counter.
///
/// Any invocation may call this independently, in any control flow. While
/// calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
/// @family id_counter_set_take_up_to
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
/// is as for `id_counter_set_take`. The result may differ between lanes.
/// While calls are in progress, take from these counters only through the
/// `id_counter_set_take` functions. Requires the setup described in "Take IDs
/// from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec4u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_batch
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_batch_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
/// The workgroup is granted as for `id_counter_set_take_up_to` with `total`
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
/// the `id_counter_set_take` functions. Requires the setup described in "Take
/// IDs from several counters at once" and the WESL flag
/// `unrestricted_pointer_parameters`. That section also states what is
/// guaranteed when calls run at the same time.
///
/// Needs no scratch. Uses the workgroup variables of `allocate_ranges`,
/// `broadcast_u32` and `broadcast_vec4u` from `nibe_gpu::collectives`, shared
/// with other calls to them: a 4-byte one (16 bytes toward the device's
/// workgroup storage limit) and a 16-byte one used by both broadcasts.
/// @family id_counter_set_take_up_to_batch
/// @variant type=vec4u
@if(unrestricted_pointer_parameters)
public fn id_counter_set_take_up_to_batch_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
// count, not a range of IDs, so reserving more than the final grant can be
// undone exactly with `atomicSub`, whatever other calls did meanwhile. Only
// once every counter holds room for the grant does each next word advance,
// and those `atomicAdd`s cannot exceed capacity: a next word never passes its
// reserved word.
//
// Counters are reserved in order of the units they had room for when first
// read, fewest first. The counter most likely to lower the grant is then
// reserved before the others, so they rarely hold room they must give back.
@if(unrestricted_pointer_parameters)
fn take_set_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
            first[k] = atomicAdd(&(*buffer)[counters.next_words[k]], granted * per_unit[k]);
        }
        if granted < units {
            let counter = IdCounter(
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
@if(unrestricted_pointer_parameters)
fn take_set_batch_vec4u(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    counters: IdCounterSet_vec4u,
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
@if(unrestricted_pointer_parameters)
fn add_refused(
    buffer: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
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
