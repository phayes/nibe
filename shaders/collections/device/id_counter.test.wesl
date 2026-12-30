// Generated from src/shaders/collections/device/id_counter.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::id_counter::{
    RawDeviceIdCounter,
    id_counter_none,
    id_counter_take,
    id_counter_take_batch,
    id_counter_take_up_to
};

import nibe_gpu::collections::device::id_counter::{
    IdCounterSetGrant_vec2u,
    RawDeviceIdCounterSet_vec2u,
    id_counter_set_take_batch_vec2u,
    id_counter_set_take_up_to_batch_vec2u,
    id_counter_set_take_up_to_vec2u,
    id_counter_set_take_vec2u
};

import nibe_gpu::collections::device::id_counter::{
    IdCounterSetGrant_vec3u,
    RawDeviceIdCounterSet_vec3u,
    id_counter_set_take_batch_vec3u,
    id_counter_set_take_up_to_batch_vec3u,
    id_counter_set_take_up_to_vec3u,
    id_counter_set_take_vec3u
};

import nibe_gpu::collections::device::id_counter::{
    IdCounterSetGrant_vec4u,
    RawDeviceIdCounterSet_vec4u,
    id_counter_set_take_batch_vec4u,
    id_counter_set_take_up_to_batch_vec4u,
    id_counter_set_take_up_to_vec4u,
    id_counter_set_take_vec4u
};

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};

// `ids` holds the counter's words: `next` at word 1 and `refused` at word 2,
// between guard words 0 and 3. Tests set the counter words themselves, since
// the buffer's fill is the guard value.
//
// `records` holds one result per lane from word 0, a second from word 1024,
// one mark word per ID from word 2048, and a tally at word 5120.
@group(1) @binding(0)
var<storage, read_write> ids: array<atomic<u32>>;
@group(1) @binding(1)
var<storage, read_write> records: array<atomic<u32>>;

const guard = 0x5a5a5a5au;
const none = 0xffffffffu;
const second_result = 1024u;
const marks = 2048u;
const max_marked_ids = 3072u;
const tally = 5120u;

fn counter_of(capacity: u32) -> RawDeviceIdCounter {
    return RawDeviceIdCounter(1u, 2u, capacity);
}

fn next() -> u32 {
    return atomicLoad(&ids[1u]);
}

fn refused() -> u32 {
    return atomicLoad(&ids[2u]);
}

fn set_counter(start: u32, refused_count: u32) {
    atomicStore(&ids[1u], start);
    atomicStore(&ids[2u], refused_count);
}

fn guards_intact() -> bool {
    return atomicLoad(&ids[0u]) == guard && atomicLoad(&ids[3u]) == guard;
}

// Adds 1 to the mark of each ID from `first` up to `first + count`.
fn mark(first: u32, count: u32) {
    for(var id = first; id < first + count; id++) {
        atomicAdd(&records[marks + id], 1u);
    }
}

// True if, among IDs `lane`, `lane + WORKGROUP_SIZE`, ... below
// `max_marked_ids`, every ID from `start` up to `end` was marked once and
// every other ID not at all.
fn marked_once_between(start: u32, end: u32, lane: u32) -> bool {
    var ok = true;
    for(var id = lane; id < max_marked_ids; id += WORKGROUP_SIZE) {
        ok &= atomicLoad(&records[marks + id]) == select(0u, 1u, id >= start && id < end);
    }
    return ok;
}

// The number of IDs lane `lane` asks for in the uneven tests: 1, 2 or 3.
fn uneven_count(lane: u32) -> u32 {
    return lane % 3u + 1u;
}

// The sum of `uneven_count` over every lane.
fn uneven_total() -> u32 {
    var total = 0u;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        total += uneven_count(lane);
    }
    return total;
}

// Lanes `lane % 4 == 0` ask for nothing; the rest ask for `uneven_count`.
fn sparse_count(lane: u32) -> u32 {
    return select(uneven_count(lane), 0u, lane % 4u == 0u);
}

fn sparse_total() -> u32 {
    var total = 0u;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        total += sparse_count(lane);
    }
    return total;
}

// Setup step: lane 0 sets the counter to start at 0, or at 7.
fn start_at_zero(lane: u32) {
    if lane == 0u {
        set_counter(0u, 0u);
    }
}

fn start_at_seven(lane: u32) {
    if lane == 0u {
        set_counter(7u, 0u);
    }
}

// ---------------------------------------------------------------------------
// One invocation

// Ten IDs: 3 and 4 fit, the next 4 don't (3 are left), 3 fit exactly, then
// nothing is left. Ends with `next` and `refused`.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(array<u32, 7>(0u, 3u, 0xffffffffu, 7u, 0xffffffffu, 10u, 5u))
fn test_take_hands_out_consecutive_ids() -> array<u32, 7> {
    set_counter(0u, 0u);
    let counter = counter_of(10u);
    let a = id_counter_take(&ids, counter, 3u);
    let b = id_counter_take(&ids, counter, 4u);
    let c = id_counter_take(&ids, counter, 4u);
    let d = id_counter_take(&ids, counter, 3u);
    let e = id_counter_take(&ids, counter, 1u);
    return array(a, b, c, d, e, next(), refused());
}

// A refused take leaves `next` alone and adds its count to `refused`.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec4u(7u, 4u, 0xffffffffu, 5u))
fn test_take_refusal_changes_only_refused() -> vec4u {
    set_counter(0u, 0u);
    let counter = counter_of(10u);
    _ = id_counter_take(&ids, counter, 7u);
    _ = id_counter_take(&ids, counter, 4u);
    let after_refusal = vec2u(next(), refused());
    _ = id_counter_take(&ids, counter, 3u);
    let full = id_counter_take(&ids, counter, 1u);
    return vec4u(after_refusal, full, refused());
}

@buffer(ids, 4u, 0x5a5a5a5au)
@expects(true)
fn test_take_leaves_guards() -> bool {
    set_counter(0u, 0u);
    let counter = counter_of(10u);
    _ = id_counter_take(&ids, counter, 10u);
    _ = id_counter_take(&ids, counter, 1u);
    _ = id_counter_take_up_to(&ids, counter, 1u);
    return guards_intact();
}

// The counter may start above zero; the IDs below it are never handed out.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec3u(5u, 8u, 9u))
fn test_take_starts_at_initial_next() -> vec3u {
    set_counter(5u, 0u);
    let counter = counter_of(9u);
    return vec3u(id_counter_take(&ids, counter, 3u), id_counter_take(&ids, counter, 1u), next());
}

@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec4u(0xffffffffu, 0xffffffffu, 0u, 4u))
fn test_take_zero_returns_none() -> vec4u {
    set_counter(4u, 7u);
    let counter = counter_of(10u);
    let all = id_counter_take(&ids, counter, 0u);
    let grant = id_counter_take_up_to(&ids, counter, 0u);
    return vec4u(all, grant.first, grant.count, next());
}

@buffer(ids, 4u, 0x5a5a5a5au)
@expects(7u)
fn test_take_zero_refuses_nothing() -> u32 {
    set_counter(10u, 7u);
    let counter = counter_of(10u);
    _ = id_counter_take(&ids, counter, 0u);
    _ = id_counter_take_up_to(&ids, counter, 0u);
    return refused();
}

@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec4u(0xffffffffu, 0xffffffffu, 0u, 3u))
fn test_take_from_zero_capacity() -> vec4u {
    set_counter(0u, 0u);
    let counter = counter_of(0u);
    let all = id_counter_take(&ids, counter, 1u);
    let grant = id_counter_take_up_to(&ids, counter, 2u);
    return vec4u(all, grant.first, next(), refused());
}

// At the largest capacity the last ID is 0xfffffffe. Asking past it must not
// wrap around to small IDs.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(array<u32, 5>(0xffffffffu, 0xfffffffdu, 0xffffffffu, 0xffffffffu, 4u))
fn test_take_at_largest_capacity() -> array<u32, 5> {
    set_counter(0xfffffffdu, 0u);
    let counter = counter_of(0xffffffffu);
    let a = id_counter_take(&ids, counter, 3u);
    let b = id_counter_take(&ids, counter, 2u);
    let c = id_counter_take(&ids, counter, 1u);
    return array(a, b, c, next(), refused());
}

// Every ID of the largest counter in one request.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec3u(0u, 0xffffffffu, 0u))
fn test_take_every_id_at_once() -> vec3u {
    set_counter(0u, 0u);
    return vec3u(id_counter_take(&ids, counter_of(0xffffffffu), 0xffffffffu), next(), refused());
}

// Ten IDs: 6 fit, then 4 of the next 6, then none of 3. `refused` counts the
// 2 and the 3 not granted.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(array<u32, 8>(0u, 6u, 6u, 4u, 0xffffffffu, 0u, 10u, 5u))
fn test_take_up_to_grants_what_is_left() -> array<u32, 8> {
    set_counter(0u, 0u);
    let counter = counter_of(10u);
    let a = id_counter_take_up_to(&ids, counter, 6u);
    let b = id_counter_take_up_to(&ids, counter, 6u);
    let c = id_counter_take_up_to(&ids, counter, 3u);
    return array(a.first, a.count, b.first, b.count, c.first, c.count, next(), refused());
}

@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec4u(0xfffffffeu, 1u, 0xffffffffu, 0xfffffffeu))
fn test_take_up_to_at_largest_capacity() -> vec4u {
    set_counter(0xfffffffeu, 0u);
    let grant = id_counter_take_up_to(&ids, counter_of(0xffffffffu), 0xffffffffu);
    return vec4u(grant.first, grant.count, next(), refused());
}

// `refused` saturates at 0xffffffff.
@buffer(ids, 4u, 0x5a5a5a5au)
@expects(vec3u(0xfffffff8u, 0xffffffffu, 0xffffffffu))
fn test_refused_saturates() -> vec3u {
    set_counter(0u, 0xfffffff0u);
    let counter = counter_of(0u);
    _ = id_counter_take(&ids, counter, 8u);
    let below = refused();
    _ = id_counter_take(&ids, counter, 0x20u);
    let saturated = refused();
    _ = id_counter_take_up_to(&ids, counter, 1u);
    return vec3u(below, saturated, refused());
}

// Two counters in one buffer: words 1 and 2, and words 5 and 6, with guards
// at 0, 3, 4 and 7. The second has one ID left, 100.
fn set_two_counters() {
    set_counter(0u, 0u);
    atomicStore(&ids[5u], 100u);
    atomicStore(&ids[6u], 0u);
}

const first_counter = RawDeviceIdCounter(1u, 2u, 10u);
const second_counter = RawDeviceIdCounter(5u, 6u, 101u);

// The takes' results, then all eight words of the buffer.
@buffer(ids, 8u, 0x5a5a5a5au)
@expects(
    array<u32, 11>(
        0u,
        100u,
        0xffffffffu,
        0x5a5a5a5au,
        2u,
        0u,
        0x5a5a5a5au,
        0x5a5a5a5au,
        101u,
        1u,
        0x5a5a5a5au,
    ),
)
fn test_counters_are_independent() -> array<u32, 11> {
    set_two_counters();
    let a = id_counter_take(&ids, first_counter, 2u);
    let b = id_counter_take(&ids, second_counter, 1u);
    let c = id_counter_take(&ids, second_counter, 1u);
    var words = array<u32, 11>();
    words[0] = a;
    words[1] = b;
    words[2] = c;
    for(var i = 0u; i < 8u; i++) {
        words[3u + i] = atomicLoad(&ids[i]);
    }
    return words;
}

// ---------------------------------------------------------------------------
// Lanes taking IDs at once with `id_counter_take`

fn take_uneven(lane: u32) {
    let first = id_counter_take(&ids, counter_of(4096u), uneven_count(lane));
    atomicStore(&records[lane], first);
    if first != none {
        mark(first, uneven_count(lane));
    }
}

// With room for everyone, every lane gets its IDs, and together they cover
// `0` up to the total exactly once.
@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_uneven)
fn test_take_concurrent_with_room(lane: u32) -> vec4<bool> {
    let total = uneven_total();
    return vec4(
            atomicLoad(&records[lane]) != none,
            next() == total && refused() == 0u,
            marked_once_between(0u, total, lane),
            guards_intact(),
        );
}

// Room for half the lanes, rounded up, when each asks for one ID.
fn half_capacity() -> u32 {
    return (WORKGROUP_SIZE + 1u) / 2u;
}

fn take_one_of_half(lane: u32) {
    let first = id_counter_take(&ids, counter_of(half_capacity()), 1u);
    atomicStore(&records[lane], first);
    if first != none {
        mark(first, 1u);
        atomicAdd(&records[tally], 1u);
    }
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_one_of_half)
fn test_take_concurrent_fills_capacity(lane: u32) -> vec4<bool> {
    let capacity = half_capacity();
    let first = atomicLoad(&records[lane]);
    return vec4(
            first == none || first < capacity,
            next() == capacity && atomicLoad(&records[tally]) == capacity,
            refused() == WORKGROUP_SIZE - capacity,
            marked_once_between(0u, capacity, lane),
        );
}

// Each lane asks for two IDs from an odd capacity. A take that granted the
// last ID alone would be partial, so the last ID must stay unused.
fn pair_capacity() -> u32 {
    return WORKGROUP_SIZE | 1u;
}

fn take_pairs(lane: u32) {
    let first = id_counter_take(&ids, counter_of(pair_capacity()), 2u);
    atomicStore(&records[lane], first);
    if first != none {
        mark(first, 2u);
    }
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_pairs)
fn test_take_concurrent_is_all_or_nothing(lane: u32) -> vec4<bool> {
    let used = pair_capacity() - 1u;
    let first = atomicLoad(&records[lane]);
    return vec4(
            first == none || first % 2u == 0u,
            next() == used,
            refused() == 2u * (WORKGROUP_SIZE - used / 2u),
            marked_once_between(0u, used, lane),
        );
}

// ---------------------------------------------------------------------------
// Lanes taking IDs at once with `id_counter_take_up_to`

// Every lane asks for 3 IDs; there are WORKGROUP_SIZE + 1.
fn take_up_to_three(lane: u32) {
    let grant = id_counter_take_up_to(&ids, counter_of(WORKGROUP_SIZE + 1u), 3u);
    atomicStore(&records[lane], grant.first);
    atomicStore(&records[second_result + lane], grant.count);
    if grant.count != 0u {
        mark(grant.first, grant.count);
    }
    if grant.count != 0u && grant.count < 3u {
        atomicAdd(&records[tally], 1u);
    }
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_up_to_three)
fn test_take_up_to_concurrent_fills_capacity(lane: u32) -> vec4<bool> {
    let capacity = WORKGROUP_SIZE + 1u;
    let first = atomicLoad(&records[lane]);
    let count = atomicLoad(&records[second_result + lane]);
    return vec4(
            count <= 3u && (count == 0u) == (first == none),
            next() == capacity && refused() == 3u * WORKGROUP_SIZE - capacity,
            // At most one grant is partial: the one that took the last IDs.
            atomicLoad(&records[tally]) <= 1u,
            marked_once_between(0u, capacity, lane),
        );
}

// ---------------------------------------------------------------------------
// `id_counter_take_batch`

fn take_sparse_batch(ctx: WorkgroupContext) {
    let first = id_counter_take_batch(&ids, counter_of(4096u), sparse_count(ctx.index), ctx);
    atomicStore(&records[ctx.index], first);
    if first != none {
        mark(first, sparse_count(ctx.index));
    }
}

// Every asking lane gets its IDs; lanes that ask for none get `none`.
@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_sparse_batch)
fn test_take_batch_with_room(lane: u32) -> vec4<bool> {
    let first = atomicLoad(&records[lane]);
    let total = sparse_total();
    return vec4(
            (first == none) == (sparse_count(lane) == 0u),
            next() == total && refused() == 0u,
            marked_once_between(0u, total, lane),
            guards_intact(),
        );
}

// The counter starts at 7, with room for exactly the workgroup's total.
fn take_exact_batch(ctx: WorkgroupContext) {
    let first = id_counter_take_batch(
            &ids,
            counter_of(7u + uneven_total()),
            uneven_count(ctx.index),
            ctx,
        );
    atomicStore(&records[ctx.index], first);
    if first != none {
        mark(first, uneven_count(ctx.index));
    }
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_seven)
@setup(take_exact_batch)
fn test_take_batch_exact_fit(lane: u32) -> vec4<bool> {
    let end = 7u + uneven_total();
    let first = atomicLoad(&records[lane]);
    return vec4(
            first >= 7u && first < end,
            next() == end,
            refused() == 0u,
            marked_once_between(7u, end, lane),
        );
}

// One ID short of the workgroup's total: nobody gets any.
fn take_short_batch(ctx: WorkgroupContext) {
    let first = id_counter_take_batch(
            &ids,
            counter_of(6u + uneven_total()),
            uneven_count(ctx.index),
            ctx,
        );
    atomicStore(&records[ctx.index], first);
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_seven)
@setup(take_short_batch)
fn test_take_batch_refuses_whole_workgroup(lane: u32) -> vec4<bool> {
    return vec4(
            atomicLoad(&records[lane]) == none,
            next() == 7u,
            refused() == uneven_total(),
            guards_intact(),
        );
}

// Two batches in a row: the second continues where the first ended, and
// lanes that asked for nothing in the first ask in the second.
fn take_two_batches(ctx: WorkgroupContext) {
    let counter = counter_of(4096u);
    let a = id_counter_take_batch(&ids, counter, sparse_count(ctx.index), ctx);
    let b = id_counter_take_batch(&ids, counter, 1u, ctx);
    atomicStore(&records[second_result + ctx.index], b);
    if a != none {
        mark(a, sparse_count(ctx.index));
    }
    if b != none {
        mark(b, 1u);
    }
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec4<bool>(true))
@setup(start_at_zero)
@setup(take_two_batches)
fn test_take_batch_twice(lane: u32) -> vec4<bool> {
    let first_total = sparse_total();
    let end = first_total + WORKGROUP_SIZE;
    let b = atomicLoad(&records[second_result + lane]);
    return vec4(
            b >= first_total && b < end,
            next() == end,
            refused() == 0u,
            marked_once_between(0u, end, lane),
        );
}

// A workgroup where nobody asks gets nothing and changes nothing, even with
// no room left.
fn take_empty_batch(ctx: WorkgroupContext) {
    let first = id_counter_take_batch(&ids, counter_of(0u), 0u, ctx);
    atomicStore(&records[ctx.index], first);
}

@buffer(ids, 4u, 0x5a5a5a5au)
@buffer(records, 5124u, 0u)
@expects(vec3u(0xffffffffu, 0u, 0u))
@setup(start_at_zero)
@setup(take_empty_batch)
fn test_take_batch_of_nothing(lane: u32) -> vec3u {
    return vec3u(atomicLoad(&records[lane]), next(), refused());
}

// ---------------------------------------------------------------------------
// Counter sets
//
// In `ids`, counter `k` of a set has its next word at `1 + k`, its reserved
// word at `5 + k` and its refused word at `9 + k`. The other words of the
// 16-word buffer are guards.
//
// `set_records` holds 8 words per lane: a grant's first IDs from word 0 and
// its units at word 4. Tallies follow from word 8192: units granted, a
// second units tally or a count of partial grants, then from word 8196 the
// IDs granted by each counter and from word 8200 the IDs asked of each.
// `set_marks` holds one mark word per ID of counter `k` from word
// `k * set_mark_stride`.
@group(1) @binding(2)
var<storage, read_write> set_records: array<atomic<u32>>;
@group(1) @binding(3)
var<storage, read_write> set_marks: array<atomic<u32>>;

const set_mark_stride = 8192u;
const set_units_tally = 8192u;
const set_partial_tally = 8193u;
const set_second_units_tally = 8193u;
const set_granted_ids = 8196u;
const set_asked_ids = 8200u;
const large_capacity = 8000u;

// Adds 1 to the mark of each ID of counter `k` from `first` up to
// `first + count`.
fn mark_ids(k: u32, first: u32, count: u32) {
    for(var id = first; id < first + count; id++) {
        atomicAdd(&set_marks[k * set_mark_stride + id], 1u);
    }
}

// Sets counter `k` to start at `start`, with nothing reserved or refused.
fn start_counter(k: u32, start: u32) {
    atomicStore(&ids[1u + k], start);
    atomicStore(&ids[5u + k], start);
    atomicStore(&ids[9u + k], 0u);
}

// True if every word of `ids` that the first `n` counters don't use still
// holds the guard.
fn set_guards_intact(n: u32) -> bool {
    var ok = true;
    for(var i = 0u; i < 16u; i++) {
        let used = i >= 1u && i < 13u && (i - 1u) % 4u < n;
        ok &= used || atomicLoad(&ids[i]) == guard;
    }
    return ok;
}

// The units lane `lane` asks for: 1 on even lanes and 2 on odd ones.
fn set_ask(lane: u32) -> u32 {
    return lane % 2u + 1u;
}

// The sum of `set_ask` over every lane.
fn set_ask_total() -> u32 {
    return WORKGROUP_SIZE + WORKGROUP_SIZE / 2u;
}

// Lanes `lane % 4 == 0` ask for nothing; the rest ask for `set_ask`.
fn set_sparse_ask(lane: u32) -> u32 {
    return select(set_ask(lane), 0u, lane % 4u == 0u);
}

// Half of `set_ask_total`, rounded down.
fn set_half_units() -> u32 {
    return set_ask_total() / 2u;
}

fn set_sparse_total() -> u32 {
    var total = 0u;
    for(var lane = 0u; lane < WORKGROUP_SIZE; lane++) {
        total += set_sparse_ask(lane);
    }
    return total;
}

// --- 2 counters

// IDs per unit: 1 vertex, 3 edges, 2 faces, 4 of a fourth kind.
const set_per_unit_vec2u = vec2u(1u, 3u);

// Words 5, 0, 10 and 20 onward in the single-invocation tests.
const set_start_vec2u = vec2u(5u, 0u);

fn set_of_vec2u(capacity: vec2u) -> RawDeviceIdCounterSet_vec2u {
    return RawDeviceIdCounterSet_vec2u(vec2u(1u, 2u), vec2u(5u, 6u), vec2u(9u, 10u), capacity);
}

fn start_set_vec2u(start: vec2u) {
    for(var k = 0u; k < 2u; k++) {
        start_counter(k, start[k]);
    }
}

// The next, reserved or refused words of every counter: `role` 0, 1 or 2.
fn set_words_vec2u(role: u32) -> vec2u {
    var words = vec2u(0u);
    for(var k = 0u; k < 2u; k++) {
        words[k] = atomicLoad(&ids[1u + 4u * role + k]);
    }
    return words;
}

fn set_nexts_vec2u() -> vec2u {
    return set_words_vec2u(0u);
}

fn set_reserveds_vec2u() -> vec2u {
    return set_words_vec2u(1u);
}

fn set_refuseds_vec2u() -> vec2u {
    return set_words_vec2u(2u);
}

// Two grants, then the next, refused and reserved words, then 1 if the
// guards are intact.
fn set_results_vec2u(a: IdCounterSetGrant_vec2u, b: IdCounterSetGrant_vec2u) -> array<u32, 13> {
    var r = array<u32, 13>();
    let next = set_nexts_vec2u();
    let refused = set_refuseds_vec2u();
    let reserved = set_reserveds_vec2u();
    for(var k = 0u; k < 2u; k++) {
        r[k] = a.first[k];
        r[3u + k] = b.first[k];
        r[6u + k] = next[k];
        r[8u + k] = refused[k];
        r[10u + k] = reserved[k];
    }
    r[2u] = a.units;
    r[5u] = b.units;
    r[12u] = select(0u, 1u, set_guards_intact(2u));
    return r;
}

// Records lane `lane`'s grant in `set_records`, adds its units to the tally
// and marks its IDs.
fn record_set_vec2u(lane: u32, grant: IdCounterSetGrant_vec2u) {
    for(var k = 0u; k < 2u; k++) {
        atomicStore(&set_records[lane * 8u + k], grant.first[k]);
    }
    atomicStore(&set_records[lane * 8u + 4u], grant.units);
    atomicAdd(&set_records[set_units_tally], grant.units);
    if grant.units == 0u {
        return;
    }
    for(var k = 0u; k < 2u; k++) {
        let end = grant.first[k] + grant.units * set_per_unit_vec2u[k];
        for(var id = grant.first[k]; id < end; id++) {
            atomicAdd(&set_marks[k * set_mark_stride + id], 1u);
        }
    }
}

fn recorded_set_vec2u(lane: u32) -> IdCounterSetGrant_vec2u {
    var first = vec2u(0u);
    for(var k = 0u; k < 2u; k++) {
        first[k] = atomicLoad(&set_records[lane * 8u + k]);
    }
    return IdCounterSetGrant_vec2u(first, atomicLoad(&set_records[lane * 8u + 4u]));
}

// True if, for every counter `k`, among IDs `lane`, `lane + WORKGROUP_SIZE`,
// ... below `set_mark_stride`, every ID from `start[k]` up to `end[k]` was
// marked once and every other ID not at all.
fn set_marked_once_between_vec2u(start: vec2u, end: vec2u, lane: u32) -> bool {
    var ok = true;
    for(var k = 0u; k < 2u; k++) {
        for(var id = lane; id < set_mark_stride; id += WORKGROUP_SIZE) {
            let inside = id >= start[k] && id < end[k];
            ok &= atomicLoad(&set_marks[k * set_mark_stride + id]) == select(0u, 1u, inside);
        }
    }
    return ok;
}

// True if a nonzero grant's IDs start the same number of whole units past
// `start` in every counter, and a grant of nothing has no IDs.
fn set_grant_aligned_vec2u(grant: IdCounterSetGrant_vec2u, start: vec2u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec2u(none));
    }
    let offset = grant.first - start;
    let units_in = offset / set_per_unit_vec2u;
    return all(offset % set_per_unit_vec2u == vec2u(0u)) && all(units_in == vec2u(units_in.x));
}

// A grant of nothing has no IDs; a nonzero one has every first ID.
fn set_grant_well_formed_vec2u(grant: IdCounterSetGrant_vec2u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec2u(none));
    }
    return all(grant.first != vec2u(none));
}

// Counter 1 has room for 2 units; the next take of 1 unit is refused, and
// adds one unit's IDs to every counter's refused word.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(array<u32, 13>(5u, 0u, 2u, 0xffffffffu, 0xffffffffu, 0u, 7u, 6u, 1u, 3u, 7u, 6u, 1u))
fn test_set_take_is_all_or_nothing_vec2u() -> array<u32, 13> {
    start_set_vec2u(set_start_vec2u);
    let counters = set_of_vec2u(vec2u(100u, 6u));
    let a = id_counter_set_take_vec2u(&ids, counters, set_per_unit_vec2u, 2u);
    let b = id_counter_set_take_vec2u(&ids, counters, set_per_unit_vec2u, 1u);
    return set_results_vec2u(a, b);
}

// The last counter has room for 2 units and part of a third. Asking for 5
// grants 2; asking for 1 more grants none. Every counter refuses 4 units.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(array<u32, 13>(5u, 0u, 2u, 0xffffffffu, 0xffffffffu, 0u, 7u, 6u, 4u, 12u, 7u, 6u, 1u))
fn test_set_take_up_to_grants_what_fits_everywhere_vec2u() -> array<u32, 13> {
    start_set_vec2u(set_start_vec2u);
    let counters = set_of_vec2u(vec2u(100u, 8u));
    let a = id_counter_set_take_up_to_vec2u(&ids, counters, set_per_unit_vec2u, 5u);
    let b = id_counter_set_take_up_to_vec2u(&ids, counters, set_per_unit_vec2u, 1u);
    return set_results_vec2u(a, b);
}

// Setup steps for the lane tests.
fn start_set_at_zero_vec2u(lane: u32) {
    if lane == 0u {
        start_set_vec2u(vec2u(0u));
    }
}

fn start_set_at_start_vec2u(lane: u32) {
    if lane == 0u {
        start_set_vec2u(set_start_vec2u);
    }
}

// Lanes taking IDs at once with `id_counter_set_take` and room for all.
fn take_set_with_room_vec2u(lane: u32) {
    let counters = set_of_vec2u(vec2u(large_capacity));
    record_set_vec2u(
        lane,
        id_counter_set_take_vec2u(&ids, counters, set_per_unit_vec2u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec2u)
@setup(take_set_with_room_vec2u)
fn test_set_take_concurrent_with_room_vec2u(lane: u32) -> vec4<bool> {
    let end = set_ask_total() * set_per_unit_vec2u;
    let grant = recorded_set_vec2u(lane);
    return vec4(
            grant.units == set_ask(lane) && set_grant_well_formed_vec2u(grant),
            all(set_nexts_vec2u() == end) && all(set_reserveds_vec2u() == end)
            && all(set_refuseds_vec2u() == vec2u(0u)),
            set_marked_once_between_vec2u(vec2u(0u), end, lane),
            set_guards_intact(2u),
        );
}

// Counter 1 has room for about half the units the lanes ask for, plus one
// ID too few for another unit. Each lane takes all or nothing; the other
// counters must hand out exactly as many units as counter 1.
fn set_tight_capacity_vec2u() -> vec2u {
    var capacity = vec2u(large_capacity);
    capacity[1] = 3u * (set_ask_total() / 2u) + 1u;
    return capacity;
}

fn take_set_tight_vec2u(lane: u32) {
    let counters = set_of_vec2u(set_tight_capacity_vec2u());
    record_set_vec2u(
        lane,
        id_counter_set_take_vec2u(&ids, counters, set_per_unit_vec2u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec2u)
@setup(take_set_tight_vec2u)
fn test_set_take_concurrent_leaves_no_unused_ids_vec2u(lane: u32) -> vec4<bool> {
    let granted = atomicLoad(&set_records[set_units_tally]);
    let end = granted * set_per_unit_vec2u;
    let grant = recorded_set_vec2u(lane);
    let next = set_nexts_vec2u();
    return vec4(
            (grant.units == 0u || grant.units == set_ask(lane))
            && set_grant_well_formed_vec2u(grant),
            all(next == end) && all(set_reserveds_vec2u() == end)
            && next[1] <= set_tight_capacity_vec2u()[1],
            all(set_refuseds_vec2u() == (set_ask_total() - granted) * set_per_unit_vec2u),
            set_marked_once_between_vec2u(vec2u(0u), end, lane),
        );
}

// Every lane asks for up to 3 units. The last counter has room for
// WORKGROUP_SIZE units and part of another, and the others have no limit, so
// the lanes must get exactly WORKGROUP_SIZE units between them.
fn set_last_capacity_vec2u() -> vec2u {
    var capacity = vec2u(0xffffffffu);
    let per_unit = set_per_unit_vec2u[1];
    capacity[1] = per_unit * WORKGROUP_SIZE + per_unit - 1u;
    return capacity;
}

fn take_set_up_to_three_vec2u(lane: u32) {
    let counters = set_of_vec2u(set_last_capacity_vec2u());
    record_set_vec2u(lane, id_counter_set_take_up_to_vec2u(&ids, counters, set_per_unit_vec2u, 3u));
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec2u)
@setup(take_set_up_to_three_vec2u)
fn test_set_take_up_to_concurrent_fills_capacity_vec2u(lane: u32) -> vec4<bool> {
    let end = WORKGROUP_SIZE * set_per_unit_vec2u;
    let grant = recorded_set_vec2u(lane);
    return vec4(
            grant.units <= 3u && set_grant_well_formed_vec2u(grant),
            atomicLoad(&set_records[set_units_tally]) == WORKGROUP_SIZE
            && all(set_nexts_vec2u() == end) && all(set_reserveds_vec2u() == end),
            all(set_refuseds_vec2u() == 2u * end),
            set_marked_once_between_vec2u(vec2u(0u), end, lane),
        );
}

// Check bounds before marking. A missing record fails validation because
// its zero-filled first IDs do not encode a refusal.
fn fits_set_vec2u(
    grant: IdCounterSetGrant_vec2u,
    per_unit: vec2u,
    asked: u32,
    capacity: vec2u,
) -> bool {
    if grant.units > asked {
        return false;
    }
    let count = grant.units * per_unit;
    return grant.units == 0u || (all(count <= capacity) && all(grant.first <= capacity - count));
}

// One caller per workgroup asks for three units. Only counter 1 can
// run short, even if all 16 callers hold room on the others at once.
// Its 52 IDs fit five whole requests and two units of a sixth.

fn take_across_groups_vec2u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec2u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec2u(capacity);
        let grant = id_counter_set_take_vec2u(&ids, counters, set_per_unit_vec2u, 3u);
        if !fits_set_vec2u(grant, set_per_unit_vec2u, 3u, capacity) {
            return;
        }

        record_set_vec2u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec2u)
@setup(take_across_groups_vec2u, 16, 1, 1)
fn test_set_take_across_groups_vec2u(lane: u32, @builtin(workgroup_id) group: vec3u) -> vec4<bool> {
    let grant = recorded_set_vec2u(group.x);

    let valid = grant.units == 0u || grant.units == 3u;

    let end = 15u * set_per_unit_vec2u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec2u(grant),
            atomicLoad(&set_records[set_units_tally]) == 15u && all(set_nexts_vec2u() == end)
            && all(set_reserveds_vec2u() == end),
            all(set_refuseds_vec2u() == 33u * set_per_unit_vec2u) && set_guards_intact(2u),
            group.x != 0u || set_marked_once_between_vec2u(vec2u(0u), end, lane),
        );
}

fn take_up_to_across_groups_vec2u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec2u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec2u(capacity);
        let grant = id_counter_set_take_up_to_vec2u(&ids, counters, set_per_unit_vec2u, 3u);
        if !fits_set_vec2u(grant, set_per_unit_vec2u, 3u, capacity) {
            return;
        }

        if grant.units == 2u {
            atomicAdd(&set_records[set_partial_tally], 1u);
        }

        record_set_vec2u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec2u)
@setup(take_up_to_across_groups_vec2u, 16, 1, 1)
fn test_set_take_up_to_across_groups_vec2u(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
) -> vec4<bool> {
    let grant = recorded_set_vec2u(group.x);

    // With 17 units granted, one pair leaves five triples and ten refusals.
    let valid = (grant.units == 0u || grant.units == 2u || grant.units == 3u)
        && atomicLoad(&set_records[set_partial_tally]) == 1u;

    let end = 17u * set_per_unit_vec2u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec2u(grant),
            atomicLoad(&set_records[set_units_tally]) == 17u && all(set_nexts_vec2u() == end)
            && all(set_reserveds_vec2u() == end),
            all(set_refuseds_vec2u() == 31u * set_per_unit_vec2u) && set_guards_intact(2u),
            group.x != 0u || set_marked_once_between_vec2u(vec2u(0u), end, lane),
        );
}

// A batch with room: every asking lane gets its units, at the same place in
// every counter.
fn take_set_batch_with_room_vec2u(ctx: WorkgroupContext) {
    let counters = set_of_vec2u(vec2u(large_capacity));
    let grant = id_counter_set_take_batch_vec2u(
            &ids,
            counters,
            set_per_unit_vec2u,
            set_sparse_ask(ctx.index),
            ctx,
        );
    record_set_vec2u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec2u)
@setup(take_set_batch_with_room_vec2u)
fn test_set_take_batch_with_room_vec2u(lane: u32) -> vec4<bool> {
    let start = set_start_vec2u;
    let end = start + set_sparse_total() * set_per_unit_vec2u;
    let grant = recorded_set_vec2u(lane);
    return vec4(
            grant.units == set_sparse_ask(lane) && set_grant_aligned_vec2u(grant, start),
            all(set_nexts_vec2u() == end) && all(set_reserveds_vec2u() == end)
            && all(set_refuseds_vec2u() == vec2u(0u)),
            set_marked_once_between_vec2u(start, end, lane),
            set_guards_intact(2u),
        );
}

// Counter 1 is one ID short of the workgroup's total: nobody gets any.
fn take_set_batch_short_vec2u(ctx: WorkgroupContext) {
    var capacity = vec2u(large_capacity);
    capacity[1] = 3u * set_ask_total() - 1u;
    let grant = id_counter_set_take_batch_vec2u(
            &ids,
            set_of_vec2u(capacity),
            set_per_unit_vec2u,
            set_ask(ctx.index),
            ctx,
        );
    record_set_vec2u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec2u)
@setup(take_set_batch_short_vec2u)
fn test_set_take_batch_refuses_whole_workgroup_vec2u(lane: u32) -> vec4<bool> {
    let start = set_start_vec2u;
    let grant = recorded_set_vec2u(lane);
    return vec4(
            grant.units == 0u && all(grant.first == vec2u(none)),
            all(set_nexts_vec2u() == start) && all(set_reserveds_vec2u() == start),
            all(set_refuseds_vec2u() == set_ask_total() * set_per_unit_vec2u),
            set_guards_intact(2u),
        );
}

// Counter 1 has room for half the workgroup's units, rounded down, and part
// of another. The grant is shared out: at most one lane gets part of its
// request.
fn take_set_up_to_batch_vec2u(ctx: WorkgroupContext) {
    var capacity = vec2u(large_capacity);
    capacity[1] = 3u * set_half_units() + 2u;
    let ask = set_ask(ctx.index);
    let grant = id_counter_set_take_up_to_batch_vec2u(
            &ids,
            set_of_vec2u(capacity),
            set_per_unit_vec2u,
            ask,
            ctx,
        );
    record_set_vec2u(ctx.index, grant);
    if grant.units != 0u && grant.units < ask {
        atomicAdd(&set_records[set_partial_tally], 1u);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec2u)
@setup(take_set_up_to_batch_vec2u)
fn test_set_take_up_to_batch_shares_grant_vec2u(lane: u32) -> vec4<bool> {
    let start = set_start_vec2u;
    let granted = set_half_units();
    let end = start + granted * set_per_unit_vec2u;
    let grant = recorded_set_vec2u(lane);
    return vec4(
            grant.units <= set_ask(lane) && set_grant_aligned_vec2u(grant, start),
            atomicLoad(&set_records[set_units_tally]) == granted
            && atomicLoad(&set_records[set_partial_tally]) <= 1u && all(set_nexts_vec2u() == end)
            && all(set_reserveds_vec2u() == end),
            all(set_refuseds_vec2u() == (set_ask_total() - granted) * set_per_unit_vec2u),
            set_marked_once_between_vec2u(start, end, lane),
        );
}

// --- 3 counters

// IDs per unit: 1 vertex, 3 edges, 2 faces, 4 of a fourth kind.
const set_per_unit_vec3u = vec3u(1u, 3u, 2u);

// Words 5, 0, 10 and 20 onward in the single-invocation tests.
const set_start_vec3u = vec3u(5u, 0u, 10u);

fn set_of_vec3u(capacity: vec3u) -> RawDeviceIdCounterSet_vec3u {
    return RawDeviceIdCounterSet_vec3u(
            vec3u(1u, 2u, 3u),
            vec3u(5u, 6u, 7u),
            vec3u(9u, 10u, 11u),
            capacity,
        );
}

fn start_set_vec3u(start: vec3u) {
    for(var k = 0u; k < 3u; k++) {
        start_counter(k, start[k]);
    }
}

// The next, reserved or refused words of every counter: `role` 0, 1 or 2.
fn set_words_vec3u(role: u32) -> vec3u {
    var words = vec3u(0u);
    for(var k = 0u; k < 3u; k++) {
        words[k] = atomicLoad(&ids[1u + 4u * role + k]);
    }
    return words;
}

fn set_nexts_vec3u() -> vec3u {
    return set_words_vec3u(0u);
}

fn set_reserveds_vec3u() -> vec3u {
    return set_words_vec3u(1u);
}

fn set_refuseds_vec3u() -> vec3u {
    return set_words_vec3u(2u);
}

// Two grants, then the next, refused and reserved words, then 1 if the
// guards are intact.
fn set_results_vec3u(a: IdCounterSetGrant_vec3u, b: IdCounterSetGrant_vec3u) -> array<u32, 18> {
    var r = array<u32, 18>();
    let next = set_nexts_vec3u();
    let refused = set_refuseds_vec3u();
    let reserved = set_reserveds_vec3u();
    for(var k = 0u; k < 3u; k++) {
        r[k] = a.first[k];
        r[4u + k] = b.first[k];
        r[8u + k] = next[k];
        r[11u + k] = refused[k];
        r[14u + k] = reserved[k];
    }
    r[3u] = a.units;
    r[7u] = b.units;
    r[17u] = select(0u, 1u, set_guards_intact(3u));
    return r;
}

// Records lane `lane`'s grant in `set_records`, adds its units to the tally
// and marks its IDs.
fn record_set_vec3u(lane: u32, grant: IdCounterSetGrant_vec3u) {
    for(var k = 0u; k < 3u; k++) {
        atomicStore(&set_records[lane * 8u + k], grant.first[k]);
    }
    atomicStore(&set_records[lane * 8u + 4u], grant.units);
    atomicAdd(&set_records[set_units_tally], grant.units);
    if grant.units == 0u {
        return;
    }
    for(var k = 0u; k < 3u; k++) {
        let end = grant.first[k] + grant.units * set_per_unit_vec3u[k];
        for(var id = grant.first[k]; id < end; id++) {
            atomicAdd(&set_marks[k * set_mark_stride + id], 1u);
        }
    }
}

fn recorded_set_vec3u(lane: u32) -> IdCounterSetGrant_vec3u {
    var first = vec3u(0u);
    for(var k = 0u; k < 3u; k++) {
        first[k] = atomicLoad(&set_records[lane * 8u + k]);
    }
    return IdCounterSetGrant_vec3u(first, atomicLoad(&set_records[lane * 8u + 4u]));
}

// True if, for every counter `k`, among IDs `lane`, `lane + WORKGROUP_SIZE`,
// ... below `set_mark_stride`, every ID from `start[k]` up to `end[k]` was
// marked once and every other ID not at all.
fn set_marked_once_between_vec3u(start: vec3u, end: vec3u, lane: u32) -> bool {
    var ok = true;
    for(var k = 0u; k < 3u; k++) {
        for(var id = lane; id < set_mark_stride; id += WORKGROUP_SIZE) {
            let inside = id >= start[k] && id < end[k];
            ok &= atomicLoad(&set_marks[k * set_mark_stride + id]) == select(0u, 1u, inside);
        }
    }
    return ok;
}

// True if a nonzero grant's IDs start the same number of whole units past
// `start` in every counter, and a grant of nothing has no IDs.
fn set_grant_aligned_vec3u(grant: IdCounterSetGrant_vec3u, start: vec3u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec3u(none));
    }
    let offset = grant.first - start;
    let units_in = offset / set_per_unit_vec3u;
    return all(offset % set_per_unit_vec3u == vec3u(0u)) && all(units_in == vec3u(units_in.x));
}

// A grant of nothing has no IDs; a nonzero one has every first ID.
fn set_grant_well_formed_vec3u(grant: IdCounterSetGrant_vec3u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec3u(none));
    }
    return all(grant.first != vec3u(none));
}

// Counter 1 has room for 2 units; the next take of 1 unit is refused, and
// adds one unit's IDs to every counter's refused word.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 18>(
        5u,
        0u,
        10u,
        2u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        7u,
        6u,
        14u,
        1u,
        3u,
        2u,
        7u,
        6u,
        14u,
        1u,
    ),
)
fn test_set_take_is_all_or_nothing_vec3u() -> array<u32, 18> {
    start_set_vec3u(set_start_vec3u);
    let counters = set_of_vec3u(vec3u(100u, 6u, 100u));
    let a = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 2u);
    let b = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 1u);
    return set_results_vec3u(a, b);
}

// The last counter has room for 2 units and part of a third. Asking for 5
// grants 2; asking for 1 more grants none. Every counter refuses 4 units.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 18>(
        5u,
        0u,
        10u,
        2u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        7u,
        6u,
        14u,
        4u,
        12u,
        8u,
        7u,
        6u,
        14u,
        1u,
    ),
)
fn test_set_take_up_to_grants_what_fits_everywhere_vec3u() -> array<u32, 18> {
    start_set_vec3u(set_start_vec3u);
    let counters = set_of_vec3u(vec3u(100u, 100u, 15u));
    let a = id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 5u);
    let b = id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 1u);
    return set_results_vec3u(a, b);
}

// Setup steps for the lane tests.
fn start_set_at_zero_vec3u(lane: u32) {
    if lane == 0u {
        start_set_vec3u(vec3u(0u));
    }
}

fn start_set_at_start_vec3u(lane: u32) {
    if lane == 0u {
        start_set_vec3u(set_start_vec3u);
    }
}

// Lanes taking IDs at once with `id_counter_set_take` and room for all.
fn take_set_with_room_vec3u(lane: u32) {
    let counters = set_of_vec3u(vec3u(large_capacity));
    record_set_vec3u(
        lane,
        id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_set_with_room_vec3u)
fn test_set_take_concurrent_with_room_vec3u(lane: u32) -> vec4<bool> {
    let end = set_ask_total() * set_per_unit_vec3u;
    let grant = recorded_set_vec3u(lane);
    return vec4(
            grant.units == set_ask(lane) && set_grant_well_formed_vec3u(grant),
            all(set_nexts_vec3u() == end) && all(set_reserveds_vec3u() == end)
            && all(set_refuseds_vec3u() == vec3u(0u)),
            set_marked_once_between_vec3u(vec3u(0u), end, lane),
            set_guards_intact(3u),
        );
}

// Counter 1 has room for about half the units the lanes ask for, plus one
// ID too few for another unit. Each lane takes all or nothing; the other
// counters must hand out exactly as many units as counter 1.
fn set_tight_capacity_vec3u() -> vec3u {
    var capacity = vec3u(large_capacity);
    capacity[1] = 3u * (set_ask_total() / 2u) + 1u;
    return capacity;
}

fn take_set_tight_vec3u(lane: u32) {
    let counters = set_of_vec3u(set_tight_capacity_vec3u());
    record_set_vec3u(
        lane,
        id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_set_tight_vec3u)
fn test_set_take_concurrent_leaves_no_unused_ids_vec3u(lane: u32) -> vec4<bool> {
    let granted = atomicLoad(&set_records[set_units_tally]);
    let end = granted * set_per_unit_vec3u;
    let grant = recorded_set_vec3u(lane);
    let next = set_nexts_vec3u();
    return vec4(
            (grant.units == 0u || grant.units == set_ask(lane))
            && set_grant_well_formed_vec3u(grant),
            all(next == end) && all(set_reserveds_vec3u() == end)
            && next[1] <= set_tight_capacity_vec3u()[1],
            all(set_refuseds_vec3u() == (set_ask_total() - granted) * set_per_unit_vec3u),
            set_marked_once_between_vec3u(vec3u(0u), end, lane),
        );
}

// Every lane asks for up to 3 units. The last counter has room for
// WORKGROUP_SIZE units and part of another, and the others have no limit, so
// the lanes must get exactly WORKGROUP_SIZE units between them.
fn set_last_capacity_vec3u() -> vec3u {
    var capacity = vec3u(0xffffffffu);
    let per_unit = set_per_unit_vec3u[2];
    capacity[2] = per_unit * WORKGROUP_SIZE + per_unit - 1u;
    return capacity;
}

fn take_set_up_to_three_vec3u(lane: u32) {
    let counters = set_of_vec3u(set_last_capacity_vec3u());
    record_set_vec3u(lane, id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 3u));
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_set_up_to_three_vec3u)
fn test_set_take_up_to_concurrent_fills_capacity_vec3u(lane: u32) -> vec4<bool> {
    let end = WORKGROUP_SIZE * set_per_unit_vec3u;
    let grant = recorded_set_vec3u(lane);
    return vec4(
            grant.units <= 3u && set_grant_well_formed_vec3u(grant),
            atomicLoad(&set_records[set_units_tally]) == WORKGROUP_SIZE
            && all(set_nexts_vec3u() == end) && all(set_reserveds_vec3u() == end),
            all(set_refuseds_vec3u() == 2u * end),
            set_marked_once_between_vec3u(vec3u(0u), end, lane),
        );
}

// Check bounds before marking. A missing record fails validation because
// its zero-filled first IDs do not encode a refusal.
fn fits_set_vec3u(
    grant: IdCounterSetGrant_vec3u,
    per_unit: vec3u,
    asked: u32,
    capacity: vec3u,
) -> bool {
    if grant.units > asked {
        return false;
    }
    let count = grant.units * per_unit;
    return grant.units == 0u || (all(count <= capacity) && all(grant.first <= capacity - count));
}

// One caller per workgroup asks for three units. Only counter 1 can
// run short, even if all 16 callers hold room on the others at once.
// Its 52 IDs fit five whole requests and two units of a sixth.

fn take_across_groups_vec3u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec3u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec3u(capacity);
        let grant = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 3u);
        if !fits_set_vec3u(grant, set_per_unit_vec3u, 3u, capacity) {
            return;
        }

        record_set_vec3u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_across_groups_vec3u, 16, 1, 1)
fn test_set_take_across_groups_vec3u(lane: u32, @builtin(workgroup_id) group: vec3u) -> vec4<bool> {
    let grant = recorded_set_vec3u(group.x);

    let valid = grant.units == 0u || grant.units == 3u;

    let end = 15u * set_per_unit_vec3u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec3u(grant),
            atomicLoad(&set_records[set_units_tally]) == 15u && all(set_nexts_vec3u() == end)
            && all(set_reserveds_vec3u() == end),
            all(set_refuseds_vec3u() == 33u * set_per_unit_vec3u) && set_guards_intact(3u),
            group.x != 0u || set_marked_once_between_vec3u(vec3u(0u), end, lane),
        );
}

fn take_up_to_across_groups_vec3u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec3u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec3u(capacity);
        let grant = id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 3u);
        if !fits_set_vec3u(grant, set_per_unit_vec3u, 3u, capacity) {
            return;
        }

        if grant.units == 2u {
            atomicAdd(&set_records[set_partial_tally], 1u);
        }

        record_set_vec3u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_up_to_across_groups_vec3u, 16, 1, 1)
fn test_set_take_up_to_across_groups_vec3u(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
) -> vec4<bool> {
    let grant = recorded_set_vec3u(group.x);

    // With 17 units granted, one pair leaves five triples and ten refusals.
    let valid = (grant.units == 0u || grant.units == 2u || grant.units == 3u)
        && atomicLoad(&set_records[set_partial_tally]) == 1u;

    let end = 17u * set_per_unit_vec3u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec3u(grant),
            atomicLoad(&set_records[set_units_tally]) == 17u && all(set_nexts_vec3u() == end)
            && all(set_reserveds_vec3u() == end),
            all(set_refuseds_vec3u() == 31u * set_per_unit_vec3u) && set_guards_intact(3u),
            group.x != 0u || set_marked_once_between_vec3u(vec3u(0u), end, lane),
        );
}

// A batch with room: every asking lane gets its units, at the same place in
// every counter.
fn take_set_batch_with_room_vec3u(ctx: WorkgroupContext) {
    let counters = set_of_vec3u(vec3u(large_capacity));
    let grant = id_counter_set_take_batch_vec3u(
            &ids,
            counters,
            set_per_unit_vec3u,
            set_sparse_ask(ctx.index),
            ctx,
        );
    record_set_vec3u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec3u)
@setup(take_set_batch_with_room_vec3u)
fn test_set_take_batch_with_room_vec3u(lane: u32) -> vec4<bool> {
    let start = set_start_vec3u;
    let end = start + set_sparse_total() * set_per_unit_vec3u;
    let grant = recorded_set_vec3u(lane);
    return vec4(
            grant.units == set_sparse_ask(lane) && set_grant_aligned_vec3u(grant, start),
            all(set_nexts_vec3u() == end) && all(set_reserveds_vec3u() == end)
            && all(set_refuseds_vec3u() == vec3u(0u)),
            set_marked_once_between_vec3u(start, end, lane),
            set_guards_intact(3u),
        );
}

// Counter 1 is one ID short of the workgroup's total: nobody gets any.
fn take_set_batch_short_vec3u(ctx: WorkgroupContext) {
    var capacity = vec3u(large_capacity);
    capacity[1] = 3u * set_ask_total() - 1u;
    let grant = id_counter_set_take_batch_vec3u(
            &ids,
            set_of_vec3u(capacity),
            set_per_unit_vec3u,
            set_ask(ctx.index),
            ctx,
        );
    record_set_vec3u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec3u)
@setup(take_set_batch_short_vec3u)
fn test_set_take_batch_refuses_whole_workgroup_vec3u(lane: u32) -> vec4<bool> {
    let start = set_start_vec3u;
    let grant = recorded_set_vec3u(lane);
    return vec4(
            grant.units == 0u && all(grant.first == vec3u(none)),
            all(set_nexts_vec3u() == start) && all(set_reserveds_vec3u() == start),
            all(set_refuseds_vec3u() == set_ask_total() * set_per_unit_vec3u),
            set_guards_intact(3u),
        );
}

// Counter 1 has room for half the workgroup's units, rounded down, and part
// of another. The grant is shared out: at most one lane gets part of its
// request.
fn take_set_up_to_batch_vec3u(ctx: WorkgroupContext) {
    var capacity = vec3u(large_capacity);
    capacity[1] = 3u * set_half_units() + 2u;
    let ask = set_ask(ctx.index);
    let grant = id_counter_set_take_up_to_batch_vec3u(
            &ids,
            set_of_vec3u(capacity),
            set_per_unit_vec3u,
            ask,
            ctx,
        );
    record_set_vec3u(ctx.index, grant);
    if grant.units != 0u && grant.units < ask {
        atomicAdd(&set_records[set_partial_tally], 1u);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec3u)
@setup(take_set_up_to_batch_vec3u)
fn test_set_take_up_to_batch_shares_grant_vec3u(lane: u32) -> vec4<bool> {
    let start = set_start_vec3u;
    let granted = set_half_units();
    let end = start + granted * set_per_unit_vec3u;
    let grant = recorded_set_vec3u(lane);
    return vec4(
            grant.units <= set_ask(lane) && set_grant_aligned_vec3u(grant, start),
            atomicLoad(&set_records[set_units_tally]) == granted
            && atomicLoad(&set_records[set_partial_tally]) <= 1u && all(set_nexts_vec3u() == end)
            && all(set_reserveds_vec3u() == end),
            all(set_refuseds_vec3u() == (set_ask_total() - granted) * set_per_unit_vec3u),
            set_marked_once_between_vec3u(start, end, lane),
        );
}

// --- 4 counters

// IDs per unit: 1 vertex, 3 edges, 2 faces, 4 of a fourth kind.
const set_per_unit_vec4u = vec4u(1u, 3u, 2u, 4u);

// Words 5, 0, 10 and 20 onward in the single-invocation tests.
const set_start_vec4u = vec4u(5u, 0u, 10u, 20u);

fn set_of_vec4u(capacity: vec4u) -> RawDeviceIdCounterSet_vec4u {
    return RawDeviceIdCounterSet_vec4u(
            vec4u(1u, 2u, 3u, 4u),
            vec4u(5u, 6u, 7u, 8u),
            vec4u(9u, 10u, 11u, 12u),
            capacity,
        );
}

fn start_set_vec4u(start: vec4u) {
    for(var k = 0u; k < 4u; k++) {
        start_counter(k, start[k]);
    }
}

// The next, reserved or refused words of every counter: `role` 0, 1 or 2.
fn set_words_vec4u(role: u32) -> vec4u {
    var words = vec4u(0u);
    for(var k = 0u; k < 4u; k++) {
        words[k] = atomicLoad(&ids[1u + 4u * role + k]);
    }
    return words;
}

fn set_nexts_vec4u() -> vec4u {
    return set_words_vec4u(0u);
}

fn set_reserveds_vec4u() -> vec4u {
    return set_words_vec4u(1u);
}

fn set_refuseds_vec4u() -> vec4u {
    return set_words_vec4u(2u);
}

// Two grants, then the next, refused and reserved words, then 1 if the
// guards are intact.
fn set_results_vec4u(a: IdCounterSetGrant_vec4u, b: IdCounterSetGrant_vec4u) -> array<u32, 23> {
    var r = array<u32, 23>();
    let next = set_nexts_vec4u();
    let refused = set_refuseds_vec4u();
    let reserved = set_reserveds_vec4u();
    for(var k = 0u; k < 4u; k++) {
        r[k] = a.first[k];
        r[5u + k] = b.first[k];
        r[10u + k] = next[k];
        r[14u + k] = refused[k];
        r[18u + k] = reserved[k];
    }
    r[4u] = a.units;
    r[9u] = b.units;
    r[22u] = select(0u, 1u, set_guards_intact(4u));
    return r;
}

// Records lane `lane`'s grant in `set_records`, adds its units to the tally
// and marks its IDs.
fn record_set_vec4u(lane: u32, grant: IdCounterSetGrant_vec4u) {
    for(var k = 0u; k < 4u; k++) {
        atomicStore(&set_records[lane * 8u + k], grant.first[k]);
    }
    atomicStore(&set_records[lane * 8u + 4u], grant.units);
    atomicAdd(&set_records[set_units_tally], grant.units);
    if grant.units == 0u {
        return;
    }
    for(var k = 0u; k < 4u; k++) {
        let end = grant.first[k] + grant.units * set_per_unit_vec4u[k];
        for(var id = grant.first[k]; id < end; id++) {
            atomicAdd(&set_marks[k * set_mark_stride + id], 1u);
        }
    }
}

fn recorded_set_vec4u(lane: u32) -> IdCounterSetGrant_vec4u {
    var first = vec4u(0u);
    for(var k = 0u; k < 4u; k++) {
        first[k] = atomicLoad(&set_records[lane * 8u + k]);
    }
    return IdCounterSetGrant_vec4u(first, atomicLoad(&set_records[lane * 8u + 4u]));
}

// True if, for every counter `k`, among IDs `lane`, `lane + WORKGROUP_SIZE`,
// ... below `set_mark_stride`, every ID from `start[k]` up to `end[k]` was
// marked once and every other ID not at all.
fn set_marked_once_between_vec4u(start: vec4u, end: vec4u, lane: u32) -> bool {
    var ok = true;
    for(var k = 0u; k < 4u; k++) {
        for(var id = lane; id < set_mark_stride; id += WORKGROUP_SIZE) {
            let inside = id >= start[k] && id < end[k];
            ok &= atomicLoad(&set_marks[k * set_mark_stride + id]) == select(0u, 1u, inside);
        }
    }
    return ok;
}

// True if a nonzero grant's IDs start the same number of whole units past
// `start` in every counter, and a grant of nothing has no IDs.
fn set_grant_aligned_vec4u(grant: IdCounterSetGrant_vec4u, start: vec4u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec4u(none));
    }
    let offset = grant.first - start;
    let units_in = offset / set_per_unit_vec4u;
    return all(offset % set_per_unit_vec4u == vec4u(0u)) && all(units_in == vec4u(units_in.x));
}

// A grant of nothing has no IDs; a nonzero one has every first ID.
fn set_grant_well_formed_vec4u(grant: IdCounterSetGrant_vec4u) -> bool {
    if grant.units == 0u {
        return all(grant.first == vec4u(none));
    }
    return all(grant.first != vec4u(none));
}

// Counter 1 has room for 2 units; the next take of 1 unit is refused, and
// adds one unit's IDs to every counter's refused word.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 23>(
        5u,
        0u,
        10u,
        20u,
        2u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        7u,
        6u,
        14u,
        28u,
        1u,
        3u,
        2u,
        4u,
        7u,
        6u,
        14u,
        28u,
        1u,
    ),
)
fn test_set_take_is_all_or_nothing_vec4u() -> array<u32, 23> {
    start_set_vec4u(set_start_vec4u);
    let counters = set_of_vec4u(vec4u(100u, 6u, 100u, 100u));
    let a = id_counter_set_take_vec4u(&ids, counters, set_per_unit_vec4u, 2u);
    let b = id_counter_set_take_vec4u(&ids, counters, set_per_unit_vec4u, 1u);
    return set_results_vec4u(a, b);
}

// The last counter has room for 2 units and part of a third. Asking for 5
// grants 2; asking for 1 more grants none. Every counter refuses 4 units.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 23>(
        5u,
        0u,
        10u,
        20u,
        2u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        7u,
        6u,
        14u,
        28u,
        4u,
        12u,
        8u,
        16u,
        7u,
        6u,
        14u,
        28u,
        1u,
    ),
)
fn test_set_take_up_to_grants_what_fits_everywhere_vec4u() -> array<u32, 23> {
    start_set_vec4u(set_start_vec4u);
    let counters = set_of_vec4u(vec4u(100u, 100u, 100u, 31u));
    let a = id_counter_set_take_up_to_vec4u(&ids, counters, set_per_unit_vec4u, 5u);
    let b = id_counter_set_take_up_to_vec4u(&ids, counters, set_per_unit_vec4u, 1u);
    return set_results_vec4u(a, b);
}

// Setup steps for the lane tests.
fn start_set_at_zero_vec4u(lane: u32) {
    if lane == 0u {
        start_set_vec4u(vec4u(0u));
    }
}

fn start_set_at_start_vec4u(lane: u32) {
    if lane == 0u {
        start_set_vec4u(set_start_vec4u);
    }
}

// Lanes taking IDs at once with `id_counter_set_take` and room for all.
fn take_set_with_room_vec4u(lane: u32) {
    let counters = set_of_vec4u(vec4u(large_capacity));
    record_set_vec4u(
        lane,
        id_counter_set_take_vec4u(&ids, counters, set_per_unit_vec4u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec4u)
@setup(take_set_with_room_vec4u)
fn test_set_take_concurrent_with_room_vec4u(lane: u32) -> vec4<bool> {
    let end = set_ask_total() * set_per_unit_vec4u;
    let grant = recorded_set_vec4u(lane);
    return vec4(
            grant.units == set_ask(lane) && set_grant_well_formed_vec4u(grant),
            all(set_nexts_vec4u() == end) && all(set_reserveds_vec4u() == end)
            && all(set_refuseds_vec4u() == vec4u(0u)),
            set_marked_once_between_vec4u(vec4u(0u), end, lane),
            set_guards_intact(4u),
        );
}

// Counter 1 has room for about half the units the lanes ask for, plus one
// ID too few for another unit. Each lane takes all or nothing; the other
// counters must hand out exactly as many units as counter 1.
fn set_tight_capacity_vec4u() -> vec4u {
    var capacity = vec4u(large_capacity);
    capacity[1] = 3u * (set_ask_total() / 2u) + 1u;
    return capacity;
}

fn take_set_tight_vec4u(lane: u32) {
    let counters = set_of_vec4u(set_tight_capacity_vec4u());
    record_set_vec4u(
        lane,
        id_counter_set_take_vec4u(&ids, counters, set_per_unit_vec4u, set_ask(lane)),
    );
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec4u)
@setup(take_set_tight_vec4u)
fn test_set_take_concurrent_leaves_no_unused_ids_vec4u(lane: u32) -> vec4<bool> {
    let granted = atomicLoad(&set_records[set_units_tally]);
    let end = granted * set_per_unit_vec4u;
    let grant = recorded_set_vec4u(lane);
    let next = set_nexts_vec4u();
    return vec4(
            (grant.units == 0u || grant.units == set_ask(lane))
            && set_grant_well_formed_vec4u(grant),
            all(next == end) && all(set_reserveds_vec4u() == end)
            && next[1] <= set_tight_capacity_vec4u()[1],
            all(set_refuseds_vec4u() == (set_ask_total() - granted) * set_per_unit_vec4u),
            set_marked_once_between_vec4u(vec4u(0u), end, lane),
        );
}

// Every lane asks for up to 3 units. The last counter has room for
// WORKGROUP_SIZE units and part of another, and the others have no limit, so
// the lanes must get exactly WORKGROUP_SIZE units between them.
fn set_last_capacity_vec4u() -> vec4u {
    var capacity = vec4u(0xffffffffu);
    let per_unit = set_per_unit_vec4u[3];
    capacity[3] = per_unit * WORKGROUP_SIZE + per_unit - 1u;
    return capacity;
}

fn take_set_up_to_three_vec4u(lane: u32) {
    let counters = set_of_vec4u(set_last_capacity_vec4u());
    record_set_vec4u(lane, id_counter_set_take_up_to_vec4u(&ids, counters, set_per_unit_vec4u, 3u));
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec4u)
@setup(take_set_up_to_three_vec4u)
fn test_set_take_up_to_concurrent_fills_capacity_vec4u(lane: u32) -> vec4<bool> {
    let end = WORKGROUP_SIZE * set_per_unit_vec4u;
    let grant = recorded_set_vec4u(lane);
    return vec4(
            grant.units <= 3u && set_grant_well_formed_vec4u(grant),
            atomicLoad(&set_records[set_units_tally]) == WORKGROUP_SIZE
            && all(set_nexts_vec4u() == end) && all(set_reserveds_vec4u() == end),
            all(set_refuseds_vec4u() == 2u * end),
            set_marked_once_between_vec4u(vec4u(0u), end, lane),
        );
}

// Check bounds before marking. A missing record fails validation because
// its zero-filled first IDs do not encode a refusal.
fn fits_set_vec4u(
    grant: IdCounterSetGrant_vec4u,
    per_unit: vec4u,
    asked: u32,
    capacity: vec4u,
) -> bool {
    if grant.units > asked {
        return false;
    }
    let count = grant.units * per_unit;
    return grant.units == 0u || (all(count <= capacity) && all(grant.first <= capacity - count));
}

// One caller per workgroup asks for three units. Only counter 1 can
// run short, even if all 16 callers hold room on the others at once.
// Its 52 IDs fit five whole requests and two units of a sixth.

fn take_across_groups_vec4u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec4u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec4u(capacity);
        let grant = id_counter_set_take_vec4u(&ids, counters, set_per_unit_vec4u, 3u);
        if !fits_set_vec4u(grant, set_per_unit_vec4u, 3u, capacity) {
            return;
        }

        record_set_vec4u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec4u)
@setup(take_across_groups_vec4u, 16, 1, 1)
fn test_set_take_across_groups_vec4u(lane: u32, @builtin(workgroup_id) group: vec3u) -> vec4<bool> {
    let grant = recorded_set_vec4u(group.x);

    let valid = grant.units == 0u || grant.units == 3u;

    let end = 15u * set_per_unit_vec4u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec4u(grant),
            atomicLoad(&set_records[set_units_tally]) == 15u && all(set_nexts_vec4u() == end)
            && all(set_reserveds_vec4u() == end),
            all(set_refuseds_vec4u() == 33u * set_per_unit_vec4u) && set_guards_intact(4u),
            group.x != 0u || set_marked_once_between_vec4u(vec4u(0u), end, lane),
        );
}

fn take_up_to_across_groups_vec4u(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane == 0u {
        var capacity = vec4u(large_capacity);
        capacity.y = 52u;
        let counters = set_of_vec4u(capacity);
        let grant = id_counter_set_take_up_to_vec4u(&ids, counters, set_per_unit_vec4u, 3u);
        if !fits_set_vec4u(grant, set_per_unit_vec4u, 3u, capacity) {
            return;
        }

        if grant.units == 2u {
            atomicAdd(&set_records[set_partial_tally], 1u);
        }

        record_set_vec4u(group.x, grant);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec4u)
@setup(take_up_to_across_groups_vec4u, 16, 1, 1)
fn test_set_take_up_to_across_groups_vec4u(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
) -> vec4<bool> {
    let grant = recorded_set_vec4u(group.x);

    // With 17 units granted, one pair leaves five triples and ten refusals.
    let valid = (grant.units == 0u || grant.units == 2u || grant.units == 3u)
        && atomicLoad(&set_records[set_partial_tally]) == 1u;

    let end = 17u * set_per_unit_vec4u;
    // Counters may issue their ranges in different orders.
    return vec4(
            valid && set_grant_well_formed_vec4u(grant),
            atomicLoad(&set_records[set_units_tally]) == 17u && all(set_nexts_vec4u() == end)
            && all(set_reserveds_vec4u() == end),
            all(set_refuseds_vec4u() == 31u * set_per_unit_vec4u) && set_guards_intact(4u),
            group.x != 0u || set_marked_once_between_vec4u(vec4u(0u), end, lane),
        );
}

// A batch with room: every asking lane gets its units, at the same place in
// every counter.
fn take_set_batch_with_room_vec4u(ctx: WorkgroupContext) {
    let counters = set_of_vec4u(vec4u(large_capacity));
    let grant = id_counter_set_take_batch_vec4u(
            &ids,
            counters,
            set_per_unit_vec4u,
            set_sparse_ask(ctx.index),
            ctx,
        );
    record_set_vec4u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec4u)
@setup(take_set_batch_with_room_vec4u)
fn test_set_take_batch_with_room_vec4u(lane: u32) -> vec4<bool> {
    let start = set_start_vec4u;
    let end = start + set_sparse_total() * set_per_unit_vec4u;
    let grant = recorded_set_vec4u(lane);
    return vec4(
            grant.units == set_sparse_ask(lane) && set_grant_aligned_vec4u(grant, start),
            all(set_nexts_vec4u() == end) && all(set_reserveds_vec4u() == end)
            && all(set_refuseds_vec4u() == vec4u(0u)),
            set_marked_once_between_vec4u(start, end, lane),
            set_guards_intact(4u),
        );
}

// Counter 1 is one ID short of the workgroup's total: nobody gets any.
fn take_set_batch_short_vec4u(ctx: WorkgroupContext) {
    var capacity = vec4u(large_capacity);
    capacity[1] = 3u * set_ask_total() - 1u;
    let grant = id_counter_set_take_batch_vec4u(
            &ids,
            set_of_vec4u(capacity),
            set_per_unit_vec4u,
            set_ask(ctx.index),
            ctx,
        );
    record_set_vec4u(ctx.index, grant);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec4u)
@setup(take_set_batch_short_vec4u)
fn test_set_take_batch_refuses_whole_workgroup_vec4u(lane: u32) -> vec4<bool> {
    let start = set_start_vec4u;
    let grant = recorded_set_vec4u(lane);
    return vec4(
            grant.units == 0u && all(grant.first == vec4u(none)),
            all(set_nexts_vec4u() == start) && all(set_reserveds_vec4u() == start),
            all(set_refuseds_vec4u() == set_ask_total() * set_per_unit_vec4u),
            set_guards_intact(4u),
        );
}

// Counter 1 has room for half the workgroup's units, rounded down, and part
// of another. The grant is shared out: at most one lane gets part of its
// request.
fn take_set_up_to_batch_vec4u(ctx: WorkgroupContext) {
    var capacity = vec4u(large_capacity);
    capacity[1] = 3u * set_half_units() + 2u;
    let ask = set_ask(ctx.index);
    let grant = id_counter_set_take_up_to_batch_vec4u(
            &ids,
            set_of_vec4u(capacity),
            set_per_unit_vec4u,
            ask,
            ctx,
        );
    record_set_vec4u(ctx.index, grant);
    if grant.units != 0u && grant.units < ask {
        atomicAdd(&set_records[set_partial_tally], 1u);
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8196u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_set_at_start_vec4u)
@setup(take_set_up_to_batch_vec4u)
fn test_set_take_up_to_batch_shares_grant_vec4u(lane: u32) -> vec4<bool> {
    let start = set_start_vec4u;
    let granted = set_half_units();
    let end = start + granted * set_per_unit_vec4u;
    let grant = recorded_set_vec4u(lane);
    return vec4(
            grant.units <= set_ask(lane) && set_grant_aligned_vec4u(grant, start),
            atomicLoad(&set_records[set_units_tally]) == granted
            && atomicLoad(&set_records[set_partial_tally]) <= 1u && all(set_nexts_vec4u() == end)
            && all(set_reserveds_vec4u() == end),
            all(set_refuseds_vec4u() == (set_ask_total() - granted) * set_per_unit_vec4u),
            set_marked_once_between_vec4u(start, end, lane),
        );
}

// ---------------------------------------------------------------------------
// Counter set edge cases, with three counters

// Asking for no units changes nothing, even with no room left.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 18>(
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        4u,
        5u,
        6u,
        7u,
        7u,
        7u,
        4u,
        5u,
        6u,
        1u,
    ),
)
fn test_set_take_zero_units() -> array<u32, 18> {
    start_set_vec3u(vec3u(4u, 5u, 6u));
    for(var k = 0u; k < 3u; k++) {
        atomicStore(&ids[9u + k], 7u);
    }
    let counters = set_of_vec3u(vec3u(4u, 5u, 6u));
    let a = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 0u);
    let b = id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 0u);
    return set_results_vec3u(a, b);
}

// Counter 1 asks for no IDs per unit, so its words, left as guards, are
// never read or written and its first ID is `none`. Asking for 200 units
// then grants the 43 that fit in counter 2.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 18>(
        5u,
        0xffffffffu,
        10u,
        2u,
        7u,
        0xffffffffu,
        14u,
        43u,
        50u,
        0x5a5a5a5au,
        100u,
        157u,
        0x5a5a5a5au,
        314u,
        50u,
        0x5a5a5a5au,
        100u,
        1u,
    ),
)
fn test_set_take_skips_counters_with_no_ids_per_unit() -> array<u32, 18> {
    start_counter(0u, 5u);
    start_counter(2u, 10u);
    let counters = set_of_vec3u(vec3u(100u, 0u, 100u));
    let per_unit = vec3u(1u, 0u, 2u);
    let a = id_counter_set_take_vec3u(&ids, counters, per_unit, 2u);
    let b = id_counter_set_take_up_to_vec3u(&ids, counters, per_unit, 200u);
    return set_results_vec3u(a, b);
}

// At the largest capacity, counter 1 has room for 5 units of 3. Asking past
// the end must not wrap around to small IDs.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(
    array<u32, 18>(
        0xfffffff0u,
        0xfffffff0u,
        0xfffffff0u,
        5u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0u,
        0xfffffff5u,
        0xffffffffu,
        0xfffffff5u,
        6u,
        18u,
        6u,
        0xfffffff5u,
        0xffffffffu,
        0xfffffff5u,
        1u,
    ),
)
fn test_set_take_at_largest_capacity() -> array<u32, 18> {
    start_set_vec3u(vec3u(0xfffffff0u));
    let counters = set_of_vec3u(vec3u(0xffffffffu));
    let per_unit = vec3u(1u, 3u, 1u);
    let a = id_counter_set_take_up_to_vec3u(&ids, counters, per_unit, 10u);
    let b = id_counter_set_take_vec3u(&ids, counters, per_unit, 1u);
    return set_results_vec3u(a, b);
}

// Every ID of the largest counters in one request. Ends with whether every
// next word reached the end and every reserved word equals it.
//
// Only counter 1's first ID is read. NVIDIA's DX12 driver dropped the
// `atomicAdd` of the other counters when nothing used their results.

@buffer(ids, 16u, 0x5a5a5a5au)
@expects(vec4u(0xffffffffu, 0u, 0xffffffffu, 1u))
fn test_set_take_every_id_at_once_vec2u() -> vec4u {
    start_set_vec2u(vec2u(0u));
    let grant = id_counter_set_take_vec2u(
            &ids,
            set_of_vec2u(vec2u(0xffffffffu)),
            vec2u(1u),
            0xffffffffu,
        );
    let next = set_nexts_vec2u();
    let settled = all(next == vec2u(0xffffffffu)) && all(set_reserveds_vec2u() == next);
    return vec4u(grant.units, grant.first.y, next.x, select(0u, 1u, settled));
}

@buffer(ids, 16u, 0x5a5a5a5au)
@expects(vec4u(0xffffffffu, 0u, 0xffffffffu, 1u))
fn test_set_take_every_id_at_once_vec3u() -> vec4u {
    start_set_vec3u(vec3u(0u));
    let grant = id_counter_set_take_vec3u(
            &ids,
            set_of_vec3u(vec3u(0xffffffffu)),
            vec3u(1u),
            0xffffffffu,
        );
    let next = set_nexts_vec3u();
    let settled = all(next == vec3u(0xffffffffu)) && all(set_reserveds_vec3u() == next);
    return vec4u(grant.units, grant.first.y, next.x, select(0u, 1u, settled));
}

@buffer(ids, 16u, 0x5a5a5a5au)
@expects(vec4u(0xffffffffu, 0u, 0xffffffffu, 1u))
fn test_set_take_every_id_at_once_vec4u() -> vec4u {
    start_set_vec4u(vec4u(0u));
    let grant = id_counter_set_take_vec4u(
            &ids,
            set_of_vec4u(vec4u(0xffffffffu)),
            vec4u(1u),
            0xffffffffu,
        );
    let next = set_nexts_vec4u();
    let settled = all(next == vec4u(0xffffffffu)) && all(set_reserveds_vec4u() == next);
    return vec4u(grant.units, grant.first.y, next.x, select(0u, 1u, settled));
}

// Each counter's refused word saturates at 0xffffffff.
// Refusals reserve nothing: the reserved and next words stay at 0.
@buffer(ids, 16u, 0x5a5a5a5au)
@expects(array<u32, 7>(0xfffffff8u, 24u, 0xffffffffu, 0xffffffffu, 120u, 0xffffffffu, 1u))
fn test_set_refused_saturates() -> array<u32, 7> {
    start_set_vec3u(vec3u(0u));
    atomicStore(&ids[9u], 0xfffffff0u);
    atomicStore(&ids[11u], 0xfffffffeu);
    let counters = set_of_vec3u(vec3u(0u));
    _ = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 8u);
    let below = set_refuseds_vec3u();
    _ = id_counter_set_take_up_to_vec3u(&ids, counters, set_per_unit_vec3u, 0x20u);
    let after = set_refuseds_vec3u();
    let settled = all(set_nexts_vec3u() == vec3u(0u)) && all(set_reserveds_vec3u() == vec3u(0u));
    return array(below.x, below.y, below.z, after.x, after.y, after.z, select(0u, 1u, settled));
}

// ---------------------------------------------------------------------------
// Counter sets taken from at once in different ways

// A grant from a set whose IDs per unit are `per_unit` is well formed: a
// counter with no IDs per unit, or a grant of nothing, has no first ID, and
// every other counter has one.
fn shaped_grant_ok_vec3u(grant: IdCounterSetGrant_vec3u, per_unit: vec3u) -> bool {
    let expect_none = (per_unit == vec3u(0u)) | vec3<bool>(grant.units == 0u);
    return all((grant.first == vec3u(none)) == expect_none);
}

// Records a lane's grant from a set whose counters are `which` in `ids`:
// whether it is well formed, its units in `tally`, the IDs each counter
// granted and was asked for, and marks for its IDs.
fn record_shaped_vec3u(
    lane: u32,
    grant: IdCounterSetGrant_vec3u,
    which: vec3u,
    per_unit: vec3u,
    asked: u32,
    ok: bool,
    tally: u32,
) {
    atomicStore(&set_records[lane * 8u], select(0u, 1u, ok));
    atomicAdd(&set_records[tally], grant.units);
    for(var k = 0u; k < 3u; k++) {
        if per_unit[k] == 0u {
            continue;
        }
        atomicAdd(&set_records[set_granted_ids + which[k]], grant.units * per_unit[k]);
        atomicAdd(&set_records[set_asked_ids + which[k]], asked * per_unit[k]);
        if grant.units != 0u {
            mark_ids(which[k], grant.first[k], grant.units * per_unit[k]);
        }
    }
}

// The IDs each of the four counters granted, or was asked for.
fn tallied_ids(word: u32) -> vec4u {
    return vec4u(
            atomicLoad(&set_records[word]),
            atomicLoad(&set_records[word + 1u]),
            atomicLoad(&set_records[word + 2u]),
            atomicLoad(&set_records[word + 3u]),
        );
}

// In the next two tests, even lanes ask counter 0 for 1 ID and odd lanes
// for 4. Its capacity is half of the total, rounded down.
fn counter_zero_capacity() -> u32 {
    return ((WORKGROUP_SIZE + 1u) / 2u + 4u * (WORKGROUP_SIZE / 2u)) / 2u;
}

fn start_four_counters_at_zero(lane: u32) {
    if lane == 0u {
        start_set_vec4u(vec4u(0u));
    }
}

// True if each lane's grant was well formed, every counter's next and
// reserved words equal the IDs it granted, the refused words equal the IDs
// asked for but not granted, and every granted ID was marked once.
fn counters_settled(lane: u32) -> vec4<bool> {
    let granted = tallied_ids(set_granted_ids);
    let next = set_nexts_vec4u();
    return vec4(
            atomicLoad(&set_records[lane * 8u]) == 1u,
            all(next == granted) && all(set_reserveds_vec4u() == granted),
            all(set_refuseds_vec4u() == tallied_ids(set_asked_ids) - granted),
            set_marked_once_between_vec4u(vec4u(0u), next, lane),
        );
}

// Two sets share counter 0, with different IDs per unit: even lanes take 1
// unit of (1, 3, 2) from counters 0, 1 and 2, all or nothing; odd lanes take
// up to 2 units of (2, 1) from counters 0 and 3. Counter 0 has room for
// about half of what is asked of it.
fn take_from_sets_sharing_a_counter(lane: u32) {
    let capacity = counter_zero_capacity();
    if lane % 2u == 0u {
        let counters = set_of_vec3u(vec3u(capacity, large_capacity, large_capacity));
        let grant = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 1u);
        let ok = grant.units <= 1u && shaped_grant_ok_vec3u(grant, set_per_unit_vec3u);
        record_shaped_vec3u(
            lane,
            grant,
            vec3u(0u, 1u, 2u),
            set_per_unit_vec3u,
            1u,
            ok,
            set_units_tally,
        );
    } else {
        let counters = RawDeviceIdCounterSet_vec2u(
                vec2u(1u, 4u),
                vec2u(5u, 8u),
                vec2u(9u, 12u),
                vec2u(capacity, large_capacity),
            );
        let grant = id_counter_set_take_up_to_vec2u(&ids, counters, vec2u(2u, 1u), 2u);
        // Record it as a three-counter grant whose third counter takes no IDs.
        let as_three = IdCounterSetGrant_vec3u(vec3u(grant.first, none), grant.units);
        let ok = grant.units <= 2u && shaped_grant_ok_vec3u(as_three, vec3u(2u, 1u, 0u));
        record_shaped_vec3u(
            lane,
            as_three,
            vec3u(0u, 3u, 0u),
            vec3u(2u, 1u, 0u),
            2u,
            ok,
            set_second_units_tally,
        );
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8204u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_four_counters_at_zero)
@setup(take_from_sets_sharing_a_counter)
fn test_set_take_sets_sharing_a_counter(lane: u32) -> vec4<bool> {
    // The tallies must also agree with the units each set granted.
    let a = atomicLoad(&set_records[set_units_tally]);
    let b = atomicLoad(&set_records[set_second_units_tally]);
    let units_agree = all(tallied_ids(set_granted_ids) == vec4u(a + 2u * b, 3u * a, 2u * a, b));
    var settled = counters_settled(lane);
    settled.y &= units_agree && set_nexts_vec4u().x <= counter_zero_capacity();
    return settled;
}

// One set taken from with different IDs per unit at once: even lanes take 1
// unit of (1, 3, 2), all or nothing; odd lanes take up to 2 units of
// (2, 0, 1), which takes nothing from counter 1. Counter 0 has room for
// about half of what is asked of it.
fn take_mixed_shapes(lane: u32) {
    let counters = set_of_vec3u(vec3u(counter_zero_capacity(), large_capacity, large_capacity));
    if lane % 2u == 0u {
        let grant = id_counter_set_take_vec3u(&ids, counters, set_per_unit_vec3u, 1u);
        let ok = grant.units <= 1u && shaped_grant_ok_vec3u(grant, set_per_unit_vec3u);
        record_shaped_vec3u(
            lane,
            grant,
            vec3u(0u, 1u, 2u),
            set_per_unit_vec3u,
            1u,
            ok,
            set_units_tally,
        );
    } else {
        let per_unit = vec3u(2u, 0u, 1u);
        let grant = id_counter_set_take_up_to_vec3u(&ids, counters, per_unit, 2u);
        let ok = grant.units <= 2u && shaped_grant_ok_vec3u(grant, per_unit);
        record_shaped_vec3u(
            lane,
            grant,
            vec3u(0u, 1u, 2u),
            per_unit,
            2u,
            ok,
            set_second_units_tally,
        );
    }
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8204u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_four_counters_at_zero)
@setup(take_mixed_shapes)
fn test_set_take_mixed_ids_per_unit(lane: u32) -> vec4<bool> {
    let a = atomicLoad(&set_records[set_units_tally]);
    let b = atomicLoad(&set_records[set_second_units_tally]);
    let units_agree =
        all(tallied_ids(set_granted_ids) == vec4u(a + 2u * b, 3u * a, 2u * a + b, 0u));
    var settled = counters_settled(lane);
    settled.y &= units_agree && set_nexts_vec4u().x <= counter_zero_capacity();
    return settled;
}

// Lanes that find different counters scarce: even lanes take 1 unit of
// (4, 1, 0) and odd lanes 1 unit of (1, 4, 0), all or nothing. Counters 0
// and 1 each have room for half of what is asked of them, so a lane can hold
// room on its first counter and then find its second full, and must give
// the first back.
fn crossed_capacity() -> vec3u {
    let even_lanes = (WORKGROUP_SIZE + 1u) / 2u;
    let odd_lanes = WORKGROUP_SIZE / 2u;
    return vec3u((4u * even_lanes + odd_lanes) / 2u, (even_lanes + 4u * odd_lanes) / 2u, 0u);
}

fn take_crossed_shapes(lane: u32) {
    let counters = set_of_vec3u(crossed_capacity());
    let per_unit = select(vec3u(1u, 4u, 0u), vec3u(4u, 1u, 0u), lane % 2u == 0u);
    let grant = id_counter_set_take_vec3u(&ids, counters, per_unit, 1u);
    let ok = grant.units <= 1u && shaped_grant_ok_vec3u(grant, per_unit);
    let tally = select(set_second_units_tally, set_units_tally, lane % 2u == 0u);
    record_shaped_vec3u(lane, grant, vec3u(0u, 1u, 2u), per_unit, 1u, ok, tally);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8204u, 0u)
@buffer(set_marks, 32768u, 0u)
@expects(vec4<bool>(true))
@setup(start_four_counters_at_zero)
@setup(take_crossed_shapes)
fn test_set_take_crossed_scarcity(lane: u32) -> vec4<bool> {
    let a = atomicLoad(&set_records[set_units_tally]);
    let b = atomicLoad(&set_records[set_second_units_tally]);
    let units_agree = all(tallied_ids(set_granted_ids) == vec4u(4u * a + b, a + 4u * b, 0u, 0u));
    let next = set_nexts_vec4u();
    let capacity = crossed_capacity();
    var settled = counters_settled(lane);
    settled.y &= units_agree && next.x <= capacity.x && next.y <= capacity.y;
    return settled;
}

// Each of 16 workgroups asks for two units. Even groups need more of
// counter 0, odd groups more of counter 1. A caller can hold room on one
// counter and have to give it back when the other runs short.
fn take_crossed_groups(lane: u32, @builtin(workgroup_id) group: vec3u) {
    if lane != 0u {
        return;
    }
    let counters = set_of_vec3u(vec3u(40u, 40u, 64u));
    let exact = group.x % 2u == 0u;
    let per_unit = select(vec3u(1u, 4u, 2u), vec3u(4u, 1u, 1u), exact);
    var grant: IdCounterSetGrant_vec3u;
    if exact {
        grant = id_counter_set_take_vec3u(&ids, counters, per_unit, 2u);
    } else {
        grant = id_counter_set_take_up_to_vec3u(&ids, counters, per_unit, 2u);
    }
    // A missing record leaves this group's success flag clear.
    if !fits_set_vec3u(grant, per_unit, 2u, counters.capacity) {
        return;
    }
    let valid = (!exact || grant.units != 1u) && shaped_grant_ok_vec3u(grant, per_unit);
    let tally = select(set_second_units_tally, set_units_tally, exact);
    record_shaped_vec3u(group.x, grant, vec3u(0u, 1u, 2u), per_unit, 2u, valid, tally);
}

@buffer(ids, 16u, 0x5a5a5a5au)
@buffer(set_records, 8204u, 0u)
@buffer(set_marks, 32768u, 0u)
@dispatch(16, 1, 1)
@expects(vec4<bool>(true))
@setup(start_set_at_zero_vec3u)
@setup(take_crossed_groups, 16, 1, 1)
fn test_set_crossed_groups_release_reservations(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
) -> vec4<bool> {
    // Temporary holds can leave capacity unused. Account for each shape
    // separately after all callers have finished.
    let a = atomicLoad(&set_records[set_units_tally]);
    let b = atomicLoad(&set_records[set_second_units_tally]);
    let used = vec3u(4u * a + b, a + 4u * b, a + 2u * b);
    return vec4(
            atomicLoad(&set_records[group.x * 8u]) == 1u && all(used <= vec3u(40u, 40u, 64u)),
            all(set_nexts_vec3u() == used) && all(set_reserveds_vec3u() == used),
            all(set_refuseds_vec3u() == vec3u(80u, 80u, 48u) - used) && set_guards_intact(3u),
            group.x != 0u || set_marked_once_between_vec3u(vec3u(0u), used, lane),
        );
}
