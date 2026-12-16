// Generated from src/shaders/collections/device/queue.wesl.j2. Do not edit.
//! Pass `u32` values between compute dispatches through a bounded FIFO ring.
//! Any number of workgroups may push together or pop together. Successful
//! atomic reservations determine FIFO order. Invocation indices and the order
//! in which calls finish have no bearing on it.
//!
//! ### Storage
//!
//! Bind a read-write storage array of `atomic<u32>` with 4-byte alignment
//! and stride. Reserve five header words followed by `capacity` payload
//! words at `queue.first`. Zero the header before first use. Payload words
//! need no initialization. Relative to `first`, the header holds
//!
//! - 0 — the physical slot of logical position zero, initially zero.
//! - 1 — the next push position, at most `capacity`.
//! - 2 — the next pop position, at most the next push position.
//! - 3 — pushes refused because the queue was full.
//! - 4 — pops refused because the queue was empty.
//!
//! Words 1 and 3 form the push counter. Words 2 and 4 form the pop counter.
//! Both refusal counts saturate independently at 2^32 - 1. Read words 3 and 4
//! with `atomicLoad` after all consumers finish and before reclaim clears them.
//! All positions expire at reclaim and may be issued again.
//!
//! Keep the descriptor fixed and the region exclusive to this queue until
//! all dispatches using it finish. Separate queues may occupy disjoint regions.
//! Zero capacity is both empty and full.
//!
//! ### Dispatch order
//!
//! 1. Push in one or more dispatches. Each success advances word 1 by one
//!    and writes its value. All `u32` payloads are valid.
//! 2. Order the consumer dispatches after all producer writes are visible.
//!    Each successful pop advances word 2 by one and reads its value.
//! 3. After all consumer reads finish, dispatch one invocation per queue to
//!    reclaim the consumed prefix. Make its writes visible before pushing
//!    again. Unread values stay ahead of new values.
//!
//! Use device-wide storage dependencies between steps. Relaxed reservations
//! do not publish payloads or release slots. A workgroup barrier cannot
//! synchronize different workgroups. The counter retries weak exchanges on
//! contention or spurious failure and assumes eventual success for an
//! uncontended exchange. No call waits for another workgroup to run.
//!
//! The storage functions require the compute stage and WGSL's
//! `unrestricted_pointer_parameters` language feature.
//! With 69 queue words and a separate output buffer, dispatch each entry
//! point once with one workgroup, in the order shown.
//!
//! ```wesl
//! import nibe_gpu::collections::device::queue::{
//!     RawDeviceQueue, queue_push, queue_pop, queue_reclaim, queue_none,
//! };
//! @group(0) @binding(0) var<storage, read_write> words: array<atomic<u32>>;
//! @group(0) @binding(1) var<storage, read_write> output: array<u32, 64>;
//! const q = RawDeviceQueue(0u, 64u);
//!
//! @compute @workgroup_size(64)
//! fn produce(@builtin(local_invocation_index) i: u32) {
//!     _ = queue_push(&words, q, i);
//! }
//!
//! @compute @workgroup_size(64)
//! fn consume() {
//!     let item = queue_pop(&words, q);
//!     if item.position != queue_none {
//!         output[item.position] = item.value;
//!     }
//! }
//!
//! @compute @workgroup_size(1)
//! fn recycle() {
//!     queue_reclaim(&words, q);
//! }
//! ```
//!
//! Without storage pointer support, use [`queue_slot`] with your own
//! atomics. For example, this producer uses the same binding and descriptor
//! and imports `queue_slot`. It omits failure accounting for a private queue.
//!
//! ```wesl
//! fn try_push(value: u32) -> bool {
//!     var pos = atomicLoad(&words[1]);
//!     while pos < q.capacity {
//!         let claim = atomicCompareExchangeWeak(&words[1], pos, pos + 1u);
//!         if claim.exchanged {
//!             let slot = queue_slot(atomicLoad(&words[0]), pos, q.capacity);
//!             atomicStore(&words[5u + slot], value);
//!             return true;
//!         }
//!         pos = claim.old_value;
//!     }
//!     return false;
//! }
//! ```

import nibe_gpu::collections::device::id_counter::{
    RawDeviceIdCounter,
    id_counter_none,
    id_counter_take
};

/// Describes a ring in caller-owned storage. The mathematical sum
/// `first + 5 + capacity` must fit in `u32` and be at most the array length.
public struct RawDeviceQueue {
    /// Index of the first header word in the bound array.
    first: u32,
    /// Number of values the ring can hold.
    capacity: u32,
}

/// Push position on full or pop position on empty.
public const queue_none: u32 = id_counter_none;

/// Result of one [`queue_pop`].
public struct QueuePop {
    /// Logical position since the last reclaim, or [`queue_none`] on empty.
    position: u32,
    /// Removed value, or zero on empty.
    value: u32,
}

/// Returns the zero-based physical slot at `distance` from `head` in a
/// ring of `capacity` slots, wrapping once without overflowing. Requires
/// `head < capacity` and `distance <= capacity`. For zero capacity both
/// arguments must be zero and the result is zero.
@must_use public fn queue_slot(head: u32, distance: u32, capacity: u32) -> u32 {
    let remaining = capacity - head;
    if distance >= remaining {
        return distance - remaining;
    }
    return head + distance;
}

/// Appends `value` and returns its logical position, or [`queue_none`] on full.
/// Positions start at the unread count after reclaim. Use only in the
/// producer step with `words` laid out for [`RawDeviceQueue`].
public fn queue_push(
    words: ptr<storage, array<atomic<u32>>, read_write>,
    queue: RawDeviceQueue,
    value: u32,
) -> u32 {
    let base = queue.first;
    let counter = RawDeviceIdCounter(base + 1u, base + 3u, queue.capacity);
    let pos = id_counter_take(words, counter, 1u);
    if pos != queue_none {
        let slot = queue_slot(atomicLoad(&(*words)[base]), pos, queue.capacity);
        atomicStore(&(*words)[base + 5u + slot], value);
    }
    return pos;
}

/// Removes the oldest remaining value. Returns position [`queue_none`] and
/// value zero on empty. Use only in the consumer step with `words` laid out
/// for [`RawDeviceQueue`]. Slots remain reserved until [`queue_reclaim`].
public fn queue_pop(
    words: ptr<storage, array<atomic<u32>>, read_write>,
    queue: RawDeviceQueue,
) -> QueuePop {
    let base = queue.first;
    let end = atomicLoad(&(*words)[base + 1u]);
    let counter = RawDeviceIdCounter(base + 2u, base + 4u, end);
    let pos = id_counter_take(words, counter, 1u);
    if pos == queue_none {
        return QueuePop(queue_none, 0u);
    }
    let slot = queue_slot(atomicLoad(&(*words)[base]), pos, queue.capacity);
    return QueuePop(pos, atomicLoad(&(*words)[base + 5u + slot]));
}

/// Frees consumed slots and renumbers unread values from zero without moving
/// them. Clears both refusal counts. One compute invocation must have
/// exclusive access to the [`RawDeviceQueue`] region of `words` in a separate
/// dispatch after popping and before pushing again.
public fn queue_reclaim(
    words: ptr<storage, array<atomic<u32>>, read_write>,
    queue: RawDeviceQueue,
) {
    let base = queue.first;
    let head = atomicLoad(&(*words)[base]);
    let end = atomicLoad(&(*words)[base + 1u]);
    let taken = atomicLoad(&(*words)[base + 2u]);
    atomicStore(&(*words)[base], queue_slot(head, taken, queue.capacity));
    atomicStore(&(*words)[base + 1u], end - taken);
    atomicStore(&(*words)[base + 2u], 0u);
    atomicStore(&(*words)[base + 3u], 0u);
    atomicStore(&(*words)[base + 4u], 0u);
}
