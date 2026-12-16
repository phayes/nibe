// Generated from src/shaders/collections/device/queue.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::queue::{
    RawDeviceQueue,
    queue_none,
    queue_pop,
    queue_push,
    queue_reclaim,
    queue_slot
};
import workgroup::context::WORKGROUP_SIZE;

@group(1) @binding(0)
var<storage, read_write> words: array<atomic<u32>>;
@group(1) @binding(1)
var<storage, read_write> log_words: array<atomic<u32>>;

fn word(i: u32) -> u32 {
    return atomicLoad(&words[i]);
}

@expects(vec4u(0xfffffffeu, 0u, 1u, 0xfffffffdu))
fn test_slot_near_u32_limit() -> vec4u {
    return vec4u(
            queue_slot(0xfffffffdu, 1u, 0xffffffffu),
            queue_slot(0xfffffffdu, 2u, 0xffffffffu),
            queue_slot(0xfffffffdu, 3u, 0xffffffffu),
            queue_slot(0xfffffffdu, 0xffffffffu, 0xffffffffu),
        );
}

const empty_ring = RawDeviceQueue(1u, 0u);

fn push_zero_capacity() {
    atomicStore(&log_words[0], queue_push(&words, empty_ring, 42u));
}

fn pop_zero_capacity() {
    let item = queue_pop(&words, empty_ring);
    atomicStore(&log_words[1], item.position);
    atomicStore(&log_words[2], item.value);
}

@buffer(words, array(77u, 0u, 0u, 0u, 0xfffffffeu, 0xfffffffeu, 88u))
@buffer(log_words, 3u, 99u)
@expects(
    array<u32, 12>(
        0xffffffffu,
        0xffffffffu,
        0u,
        77u,
        0u,
        0u,
        0u,
        0xffffffffu,
        0xffffffffu,
        88u,
        0u,
        0u,
    ),
)
@setup(push_zero_capacity)
@setup(push_zero_capacity)
@setup(pop_zero_capacity)
@setup(pop_zero_capacity)
fn test_zero_capacity_and_saturated_failures() -> array<u32, 12> {
    let full = word(4u);
    let empty = word(5u);
    queue_reclaim(&words, empty_ring);
    return array(
            atomicLoad(&log_words[0]),
            atomicLoad(&log_words[1]),
            atomicLoad(&log_words[2]),
            word(0u),
            word(1u),
            word(2u),
            word(3u),
            full,
            empty,
            word(6u),
            word(4u),
            word(5u),
        );
}

const ring = RawDeviceQueue(1u, 3u);

fn remove_two() {
    let a = queue_pop(&words, ring);
    let b = queue_pop(&words, ring);
    atomicStore(&log_words[0], a.value);
    atomicStore(&log_words[1], b.value);
}

fn reclaim() {
    queue_reclaim(&words, ring);
}

fn refill() {
    atomicStore(&log_words[2], queue_push(&words, ring, 0xffffffffu));
    atomicStore(&log_words[3], queue_push(&words, ring, 0u));
    atomicStore(&log_words[4], queue_push(&words, ring, 99u));
}

// The survivor stays in physical slot 2. Only slots 0 and 1 can be reused.
@buffer(words, array(77u, 0u, 3u, 0u, 0u, 0u, 11u, 22u, 33u, 88u))
@buffer(log_words, 5u, 55u)
@expects(
    array<u32, 15>(
        11u,
        22u,
        1u,
        2u,
        0xffffffffu,
        77u,
        2u,
        3u,
        0u,
        1u,
        0u,
        0xffffffffu,
        0u,
        33u,
        88u,
    ),
)
@setup(remove_two)
@setup(reclaim)
@setup(refill)
fn test_partial_reclaim_then_wrap() -> array<u32, 15> {
    var result: array<u32, 15>;
    for(var i = 0u; i < 5u; i++) {
        result[i] = atomicLoad(&log_words[i]);
    }
    for(var i = 0u; i < 10u; i++) {
        result[5u + i] = word(i);
    }
    return result;
}

@buffer(words, array(77u, 2u, 3u, 0u, 1u, 0u, 0xffffffffu, 0u, 33u, 88u))
@expects(array<u32, 12>(0u, 33u, 1u, 0xffffffffu, 2u, 0u, 0xffffffffu, 0u, 3u, 3u, 1u, 1u))
fn test_pop_across_wrap_then_empty() -> array<u32, 12> {
    let a = queue_pop(&words, ring);
    let b = queue_pop(&words, ring);
    let c = queue_pop(&words, ring);
    let d = queue_pop(&words, ring);
    return array(
            a.position,
            a.value,
            b.position,
            b.value,
            c.position,
            c.value,
            d.position,
            d.value,
            word(2u),
            word(3u),
            word(4u),
            word(5u),
        );
}

fn drain_two() {
    remove_two();
    let miss = queue_pop(&words, ring);
    atomicStore(&log_words[2], miss.position);
    atomicStore(&log_words[3], miss.value);
    atomicStore(&log_words[4], word(3u));
    atomicStore(&log_words[5], word(5u));
}

// Slots 2 and 0 are live. The third pop must leave the sentinel in slot 1 alone.
@buffer(words, array(77u, 2u, 2u, 0u, 0u, 0u, 22u, 123u, 11u, 88u))
@buffer(log_words, 6u, 55u)
@expects(
    array<u32, 16>(11u, 22u, 0xffffffffu, 0u, 2u, 1u, 77u, 1u, 0u, 0u, 0u, 0u, 22u, 123u, 11u, 88u),
)
@setup(drain_two)
@setup(reclaim)
fn test_underfilled_wrap_and_reclaim() -> array<u32, 16> {
    var result: array<u32, 16>;
    for(var i = 0u; i < 6u; i++) {
        result[i] = atomicLoad(&log_words[i]);
    }
    for(var i = 0u; i < 10u; i++) {
        result[6u + i] = word(i);
    }
    return result;
}

fn append_pair() {
    _ = queue_push(&words, ring, 44u);
    _ = queue_push(&words, ring, 55u);
}

// Two partial drains move the head from 0 to 2 to 1. The second drain
// removes 33 and 44, leaving 55 ahead of the next two pushes.
@buffer(words, array(77u, 0u, 3u, 0u, 0u, 0u, 11u, 22u, 33u, 88u))
@buffer(log_words, 5u, 55u)
@expects(array<u32, 9>(33u, 44u, 77u, 1u, 55u, 0xffffffffu, 0u, 1u, 88u))
@setup(remove_two)
@setup(reclaim)
@setup(append_pair)
@setup(remove_two)
@setup(reclaim)
@setup(refill)
fn test_repeated_reuse() -> array<u32, 9> {
    let a = queue_pop(&words, ring);
    let b = queue_pop(&words, ring);
    let c = queue_pop(&words, ring);
    return array(
            atomicLoad(&log_words[0]),
            atomicLoad(&log_words[1]),
            word(0u),
            word(1u),
            a.value,
            b.value,
            c.value,
            word(4u),
            word(9u),
        );
}

const single = RawDeviceQueue(0u, 1u);

fn reclaim_one() {
    queue_reclaim(&words, single);
}

fn push_one() {
    _ = queue_push(&words, single, 19u);
}

@buffer(words, array(0u, 1u, 1u, 7u, 8u, 13u, 88u))
@expects(array<u32, 8>(0u, 19u, 0u, 1u, 1u, 0u, 0u, 88u))
@setup(reclaim_one)
@setup(push_one)
fn test_full_reuse_at_capacity_one() -> array<u32, 8> {
    let item = queue_pop(&words, single);
    return array(
            item.position,
            item.value,
            word(0u),
            word(1u),
            word(2u),
            word(3u),
            word(4u),
            word(6u),
        );
}

// Four workgroups compete for three workgroups' worth of slots.
// Each position has four log words: push count, producer ID, pop count,
// and received value. The last two words count explicit failures.
fn shared_ring() -> RawDeviceQueue {
    return RawDeviceQueue(1u, 3u * WORKGROUP_SIZE);
}

fn initialize(lane: u32) {
    if lane == 0u {
        atomicStore(&words[1], 1u);
        atomicStore(&words[2], 0u);
        atomicStore(&words[3], 0u);
        atomicStore(&words[4], 0u);
        atomicStore(&words[5], 0u);
    }
}

fn produce(lane: u32, @builtin(global_invocation_id) id: vec3u) {
    let q = shared_ring();
    let pos = queue_push(&words, q, id.x + 1u);
    if pos == queue_none {
        atomicAdd(&log_words[12288], 1u);
    } else if pos < q.capacity {
        atomicAdd(&log_words[4u * pos], 1u);
        atomicStore(&log_words[4u * pos + 1u], id.x + 1u);
    }
}

fn consume(lane: u32) {
    let q = shared_ring();
    let item = queue_pop(&words, q);
    if item.position == queue_none && item.value == 0u {
        atomicAdd(&log_words[12289], 1u);
    } else if item.position < q.capacity {
        atomicAdd(&log_words[4u * item.position + 2u], 1u);
        atomicStore(&log_words[4u * item.position + 3u], item.value);
    }
}

@buffer(words, 3079u, 0x55555555u)
@buffer(log_words, 12290u, 0u)
@expects(vec4<bool>(true))
@setup(initialize)
@setup(produce, 4, 1, 1)
@setup(consume, 4, 1, 1)
fn test_many_workgroups_fifo(lane: u32) -> vec4<bool> {
    let n = 3u * WORKGROUP_SIZE;
    var once = true;
    var fifo = true;
    for(var i = lane; i < n; i += WORKGROUP_SIZE) {
        let at = i * 4u;
        once &= atomicLoad(&log_words[at]) == 1u && atomicLoad(&log_words[at + 2u]) == 1u;
        let sent = atomicLoad(&log_words[at + 1u]);
        fifo &= atomicLoad(&log_words[at + 3u]) == sent && word(6u + (i + 1u) % n) == sent;
    }
    return vec4(
            once,
            fifo,
            atomicLoad(&log_words[12288]) == WORKGROUP_SIZE
            && atomicLoad(&log_words[12289]) == WORKGROUP_SIZE,
            word(0u) == 0x55555555u && word(1u) == 1u && word(2u) == n && word(3u) == n
            && word(4u) == WORKGROUP_SIZE && word(5u) == WORKGROUP_SIZE
            && word(6u + n) == 0x55555555u,
        );
}
