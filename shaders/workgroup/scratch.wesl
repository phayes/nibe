// Generated from src/shaders/workgroup/scratch.wesl.j2. Do not edit.
//! Share general-purpose workgroup storage across applications and libraries.
//!
//! Applications, downstream libraries, and Nibe collectives and collections
//! cooperatively acquire and release regions of the same buffers to minimize
//! workgroup memory pressure.
//!
//! `scratch` holds ordinary 4-byte words; `atomic_scratch` holds atomic 4-byte
//! words. Their capacities are independent pipeline overrides, measured in
//! words. Each buffer has its own allocator with two ends, as in
//! `nibe_gpu::workgroup::arena`:
//!
//! - The **stack end** grows up from word `0`. Release its regions in reverse
//!   acquisition order. Use it for temporary work; Nibe collectives such as
//!   scans, reductions, sorts and histograms use it.
//! - The **pool end** grows down from the buffer's last word, in blocks of
//!   `SCRATCH_POOL_BLOCK_WORDS` or `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words.
//!   Release its regions in any order. Use it for data that outlives several
//!   steps; Nibe's workgroup collections use it.
//!
//! The ends share each buffer's free space between them. Both allocators start
//! empty automatically for each workgroup; no initialization call is needed.
//!
//! Acquire a region collectively, initialize its contents, then release it
//! after every lane has finished using it. Pass the same length and offset on
//! every lane, in workgroup-uniform control flow, with the entry point's `ctx`
//! unchanged. Acquisition returns `ARENA_EXHAUSTED` for zero length or
//! insufficient space without changing existing claims. Regions are
//! uninitialized. Synchronization within a region is the caller's job.
//!
//! The `*_try_acquire` functions reserve a region while preserving the
//! shortfall record on failure. Use them to take a larger region when there
//! is room and fall back to a smaller one otherwise.
//!
//! Callers can retain regions across nested library calls, leaving each callee's
//! required capacity free. On exhaustion, Nibe collectives skip accesses to the
//! failed region and record the shortfall; their results must be discarded.
//! Check `scratch_max_missing` before using those results for indexing,
//! controlling execution or another operation's preconditions. Histograms can
//! borrow regions of `atomic_scratch` through `collectives::raw::histogram`,
//! keeping counts and claim cursors live across calls. Small algorithm-local
//! variables are separate from these buffers.
//!
//! Each allocator retains its largest shortfall, from either end, for the
//! workgroup's lifetime. Read it collectively with `scratch_max_missing` or
//! `atomic_scratch_max_missing`. The matching `*_report_exhaustion` helpers
//! merge it into caller-owned storage atomics for host readback. Use separate
//! zero-initialized slots for the two buffers; reporting and release never
//! clear them. All lanes must reach reporting, including on failure paths. No
//! storage bindings are declared by this module.
//!
//! ```wesl
//! import nibe_gpu::workgroup::scratch::{scratch, scratch_acquire, scratch_release};
//! import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
//! // Inside an entry point, with every lane participating:
//! let first = scratch_acquire(WORKGROUP_SIZE, ctx);
//! if first != ARENA_EXHAUSTED {
//!     scratch[first + ctx.index] = ctx.index;
//!     // Use the region, with barriers for cross-lane reads.
//!     scratch_release(first, ctx);
//! }
//! ```
//!
//! Each retained buffer costs four bytes per word, rounded up to 16 bytes for
//! the device limit, plus 32 bytes for its allocator state. Only statically
//! used buffers and state are retained. With the defaults at 256 lanes, the
//! ordinary buffer is 4 KiB and the atomic buffer 1 KiB; the atomic buffer
//! never defaults below 32 words. At 1024 lanes the
//! ordinary buffer alone is 16 KiB: raise the device's workgroup-storage limit
//! or override the capacities. Account separately for algorithm-local and
//! application storage.

import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::workgroup::arena::{ARENA_EXHAUSTED, ARENA_POOL_MAX_BLOCKS, Arena};

/// Ordinary scratch capacity in 4-byte words. Defaults to four words per lane.
public override SCRATCH_SIZE: u32 = 4u * WORKGROUP_SIZE;

/// Atomic scratch capacity in 4-byte words. Defaults to one word per lane, and
/// at least 32 words: room for 16 histogram bins and their 16 claim cursors.
public override ATOMIC_SCRATCH_SIZE: u32 = max(32u, WORKGROUP_SIZE);

/// Words in each block of the ordinary buffer's pool end. Defaults to
/// `SCRATCH_SIZE / 64`, rounded up, so the pool can reach the whole buffer.
/// Pool claims round up to whole blocks. `0` disables the pool end.
public override SCRATCH_POOL_BLOCK_WORDS: u32 = SCRATCH_SIZE / 64u
    + select(0u, 1u, SCRATCH_SIZE % 64u != 0u);

/// Words in each block of the atomic buffer's pool end. Defaults to
/// `ATOMIC_SCRATCH_SIZE / 64`, rounded up, so the pool can reach the whole
/// buffer. Pool claims round up to whole blocks. `0` disables the pool end.
public override ATOMIC_SCRATCH_POOL_BLOCK_WORDS: u32 = ATOMIC_SCRATCH_SIZE / 64u
    + select(0u, 1u, ATOMIC_SCRATCH_SIZE % 64u != 0u);

/// Ordinary workgroup words. Access only inside a live acquired region.
public var<workgroup> scratch: array<u32, SCRATCH_SIZE>;

/// Atomic workgroup words. Access only inside a live acquired region, using atomic operations.
public var<workgroup> atomic_scratch: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;

var<workgroup> scratch_arena: Arena;
var<workgroup> atomic_scratch_arena: Arena;

// Whether block `b` (below 64) is marked used in the bitmap `used`.
fn arena_pool_block_used(used: vec2u, b: u32) -> bool {
    let word = select(used.x, used.y, b >= 32u);
    return (word & (1u << (b & 31u))) != 0u;
}

// Returns `used` with block `b` (below 64) set to `value`.
fn arena_pool_mark(used: vec2u, b: u32, value: bool) -> vec2u {
    let bit = 1u << (b & 31u);
    var result = used;
    if b < 32u {
        result.x = select(used.x & ~bit, used.x | bit, value);
    } else {
        result.y = select(used.y & ~bit, used.y | bit, value);
    }
    return result;
}

// The number of blocks up to and including the highest used block, or zero.
fn arena_pool_extent(used: vec2u) -> u32 {
    if used.y != 0u {
        return 33u + firstLeadingBit(used.y);
    }
    if used.x != 0u {
        return 1u + firstLeadingBit(used.x);
    }
    return 0u;
}

// The number of `block`-element blocks needed to hold `length` elements.
// Requires `block > 0`; does not overflow.
fn arena_pool_blocks_for(length: u32, block: u32) -> u32 {
    return length / block + select(0u, 1u, length % block != 0u);
}

/// Reserves `length` contiguous 4-byte words at the stack end, returning
/// the first offset or `ARENA_EXHAUSTED`. Workgroup collective; compute stage only.
/// All lanes pass the same length and entry-point `ctx`. Zero length or
/// exhaustion leaves existing regions unchanged. Contents are uninitialized.
/// Nonzero failures retain the largest shortfall. Zero requests preserve the record.
/// Uses two workgroup barriers. Release successful claims in reverse order.
/// @scratch bits
public fn scratch_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        scratch_arena.result = ARENA_EXHAUSTED;
        // The stack may grow up to the lowest word of the pool's highest block.
        let limit = SCRATCH_SIZE - scratch_arena.pool_blocks * SCRATCH_POOL_BLOCK_WORDS;
        // Subtract first so oversized requests cannot wrap into the arena.
        let remaining = limit - scratch_arena.top;
        if length > remaining {
            scratch_arena.max_missing = max(scratch_arena.max_missing, length - remaining);
        } else if length > 0u {
            scratch_arena.result = scratch_arena.top;
            scratch_arena.top += length;
        }
    }
    return workgroupUniformLoad(&scratch_arena.result);
}

/// Reserves `length` contiguous 4-byte words at the stack end when they
/// are free, returning the first offset or `ARENA_EXHAUSTED`. Workgroup
/// collective; compute stage only. Behaves as `scratch_acquire`, except that a
/// request that does not fit retains no shortfall, so
/// `scratch_max_missing` is unchanged. Use it to take a larger region when
/// there is room and fall back to a smaller one otherwise.
/// All lanes pass the same length and entry-point `ctx`. Zero length or
/// insufficient space leaves existing regions unchanged. Contents are
/// uninitialized. Uses two workgroup barriers. Release successful claims with
/// `scratch_release`, in reverse order.
/// @scratch bits
public fn scratch_try_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        scratch_arena.result = ARENA_EXHAUSTED;
        // The stack may grow up to the lowest word of the pool's highest block.
        let limit = SCRATCH_SIZE - scratch_arena.pool_blocks * SCRATCH_POOL_BLOCK_WORDS;
        // Subtract first so oversized requests cannot wrap into the arena.
        let remaining = limit - scratch_arena.top;
        if length > 0u && length <= remaining {
            scratch_arena.result = scratch_arena.top;
            scratch_arena.top += length;
        }
    }
    return workgroupUniformLoad(&scratch_arena.result);
}

/// Releases the most recently acquired stack region at `first`.
/// Workgroup collective; compute stage only. All lanes pass the same successful,
/// unreleased offset and entry-point `ctx`, after finishing their accesses.
/// Pool regions may stay live. Uses two workgroup barriers. Preserves storage
/// contents. The caller must enforce ownership.
/// @scratch bits
public fn scratch_release(first: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        scratch_arena.top = first;
    }
    workgroupBarrier();
}

/// Reserves whole blocks of `SCRATCH_POOL_BLOCK_WORDS` words at the pool end,
/// holding at least `length` words, and returns the first offset or
/// `ARENA_EXHAUSTED`. Workgroup collective; compute stage only.
/// All lanes pass the same length and entry-point `ctx`. Zero length,
/// a disabled pool, or exhaustion leaves existing regions unchanged. The claim
/// owns `length` rounded up to whole blocks; contents are uninitialized.
/// Nonzero failures retain the largest shortfall, as `workgroup::arena`
/// describes. Zero requests preserve the record. Uses two workgroup barriers.
/// Release with
/// `scratch_pool_release`, in any order.
/// @scratch bits
public fn scratch_pool_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        scratch_arena.result = ARENA_EXHAUSTED;
        let block = SCRATCH_POOL_BLOCK_WORDS;
        if length > 0u && block == 0u {
            // A disabled pool can hold nothing.
            scratch_arena.max_missing = max(scratch_arena.max_missing, length);
        } else if length > 0u {
            let needed = arena_pool_blocks_for(length, block);
            // Blocks whose words lie wholly above the stack.
            let reachable = min(ARENA_POOL_MAX_BLOCKS, (SCRATCH_SIZE - scratch_arena.top) / block);
            var used = vec2u(scratch_arena.used_lo, scratch_arena.used_hi);

            // Find the lowest run of `needed` clear blocks, and the longest run.
            var run = 0u;
            var longest = 0u;
            var found = ARENA_EXHAUSTED;
            for(var b = 0u; b < reachable && found == ARENA_EXHAUSTED; b++) {
                if arena_pool_block_used(used, b) {
                    run = 0u;
                } else {
                    run += 1u;
                    longest = max(longest, run);
                    if run == needed {
                        found = b + 1u - needed;
                    }
                }
            }

            if found == ARENA_EXHAUSTED {
                // Words still missing from the longest run, saturating at u32.
                let short_blocks = needed - longest;
                let missing = select(
                        short_blocks * block,
                        0xffffffffu,
                        short_blocks > 0xffffffffu / block,
                    );
                scratch_arena.max_missing = max(scratch_arena.max_missing, missing);
            } else {
                for(var b = found; b < found + needed; b++) {
                    used = arena_pool_mark(used, b, true);
                }
                scratch_arena.used_lo = used.x;
                scratch_arena.used_hi = used.y;
                scratch_arena.pool_blocks = max(scratch_arena.pool_blocks, found + needed);
                scratch_arena.result = SCRATCH_SIZE - (found + needed) * block;
            }
        }
    }
    return workgroupUniformLoad(&scratch_arena.result);
}

/// Reserves whole blocks of `SCRATCH_POOL_BLOCK_WORDS` words at the pool end
/// when a run of them is free, holding at least `length` words, and returns
/// the first offset or `ARENA_EXHAUSTED`. Workgroup collective; compute stage
/// only. Behaves as `scratch_pool_acquire`, except that a request that does
/// not fit retains no shortfall, so `scratch_max_missing` is unchanged.
/// All lanes pass the same length and entry-point `ctx`. Zero length,
/// a disabled pool, or insufficient space leaves existing regions unchanged.
/// The claim owns `length` rounded up to whole blocks; contents are
/// uninitialized. Uses two workgroup barriers. Release with
/// `scratch_pool_release`, in any order.
/// @scratch bits
public fn scratch_pool_try_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        scratch_arena.result = ARENA_EXHAUSTED;
        let block = SCRATCH_POOL_BLOCK_WORDS;
        // A disabled pool can hold nothing.
        if length > 0u && block != 0u {
            let needed = arena_pool_blocks_for(length, block);
            // Blocks whose words lie wholly above the stack.
            let reachable = min(ARENA_POOL_MAX_BLOCKS, (SCRATCH_SIZE - scratch_arena.top) / block);
            var used = vec2u(scratch_arena.used_lo, scratch_arena.used_hi);

            // Find the lowest run of `needed` clear blocks, and the longest run.
            var run = 0u;
            var longest = 0u;
            var found = ARENA_EXHAUSTED;
            for(var b = 0u; b < reachable && found == ARENA_EXHAUSTED; b++) {
                if arena_pool_block_used(used, b) {
                    run = 0u;
                } else {
                    run += 1u;
                    longest = max(longest, run);
                    if run == needed {
                        found = b + 1u - needed;
                    }
                }
            }

            if found != ARENA_EXHAUSTED {
                for(var b = found; b < found + needed; b++) {
                    used = arena_pool_mark(used, b, true);
                }
                scratch_arena.used_lo = used.x;
                scratch_arena.used_hi = used.y;
                scratch_arena.pool_blocks = max(scratch_arena.pool_blocks, found + needed);
                scratch_arena.result = SCRATCH_SIZE - (found + needed) * block;
            }
        }
    }
    return workgroupUniformLoad(&scratch_arena.result);
}

/// Releases the pool region at `first`, acquired with `length`.
/// Workgroup collective; compute stage only. All lanes pass the same successful,
/// unreleased offset, its acquisition length and entry-point `ctx`, after
/// finishing their accesses. Other regions at either end may stay live. Uses
/// two workgroup barriers. Preserves storage contents. The caller must enforce
/// ownership.
/// @scratch bits
public fn scratch_pool_release(first: u32, length: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        let block = SCRATCH_POOL_BLOCK_WORDS;
        let count = arena_pool_blocks_for(length, block);
        // The returned word is the low end of the run's highest block.
        let low = (SCRATCH_SIZE - first) / block - count;
        var used = vec2u(scratch_arena.used_lo, scratch_arena.used_hi);
        for(var b = low; b < low + count; b++) {
            used = arena_pool_mark(used, b, false);
        }
        scratch_arena.used_lo = used.x;
        scratch_arena.used_hi = used.y;
        // Free blocks at the edge return to the stack.
        scratch_arena.pool_blocks = arena_pool_extent(used);
    }
    workgroupBarrier();
}

/// Returns the largest ordinary allocation shortfall in 4-byte words,
/// from either end, or zero when no nonzero request has failed in this
/// workgroup. Releases preserve it. Workgroup collective; compute stage
/// only. Every lane passes the entry-point `ctx` in uniform control flow. Uses
/// one workgroup barrier; the result is workgroup-uniform and may guard a
/// branch containing collectives.
/// @scratch bits
public fn scratch_max_missing(ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    return workgroupUniformLoad(&scratch_arena.max_missing);
}

/// Merges the ordinary buffer's largest shortfall into `destination` with
/// `atomicMax`. Workgroup collective; compute stage only. All lanes pass the
/// same storage atomic and entry-point `ctx` in uniform control flow. Uses one
/// workgroup barrier and at most one storage atomic operation. Initialize the
/// destination to zero before dispatch; read it after GPU completion. Only
/// reporters using the same buffer capacity may share this slot. Repeated
/// reports preserve both accumulated values. Synchronize other storage writes
/// and track completion separately.
/// @scratch bits
@if(unrestricted_pointer_parameters)
public fn scratch_report_exhaustion(
    destination: ptr<storage, atomic<u32>, read_write>,
    ctx: WorkgroupContext,
) {
    let missing = scratch_max_missing(ctx);
    if ctx.index == 0u && missing != 0u {
        atomicMax(destination, missing);
    }
}

/// Reserves `length` contiguous atomic 4-byte words at the stack end, returning
/// the first offset or `ARENA_EXHAUSTED`. Workgroup collective; compute stage only.
/// All lanes pass the same length and entry-point `ctx`. Zero length or
/// exhaustion leaves existing regions unchanged. Contents are uninitialized.
/// Nonzero failures retain the largest shortfall. Zero requests preserve the record.
/// Uses two workgroup barriers. Release successful claims in reverse order.
/// @scratch atomic
public fn atomic_scratch_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        atomic_scratch_arena.result = ARENA_EXHAUSTED;
        // The stack may grow up to the lowest word of the pool's highest block.
        let limit = ATOMIC_SCRATCH_SIZE
            - atomic_scratch_arena.pool_blocks * ATOMIC_SCRATCH_POOL_BLOCK_WORDS;
        // Subtract first so oversized requests cannot wrap into the arena.
        let remaining = limit - atomic_scratch_arena.top;
        if length > remaining {
            atomic_scratch_arena.max_missing = max(
                    atomic_scratch_arena.max_missing,
                    length - remaining,
                );
        } else if length > 0u {
            atomic_scratch_arena.result = atomic_scratch_arena.top;
            atomic_scratch_arena.top += length;
        }
    }
    return workgroupUniformLoad(&atomic_scratch_arena.result);
}

/// Reserves `length` contiguous atomic 4-byte words at the stack end when they
/// are free, returning the first offset or `ARENA_EXHAUSTED`. Workgroup
/// collective; compute stage only. Behaves as `atomic_scratch_acquire`, except that a
/// request that does not fit retains no shortfall, so
/// `atomic_scratch_max_missing` is unchanged. Use it to take a larger region when
/// there is room and fall back to a smaller one otherwise.
/// All lanes pass the same length and entry-point `ctx`. Zero length or
/// insufficient space leaves existing regions unchanged. Contents are
/// uninitialized. Uses two workgroup barriers. Release successful claims with
/// `atomic_scratch_release`, in reverse order.
/// @scratch atomic
public fn atomic_scratch_try_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        atomic_scratch_arena.result = ARENA_EXHAUSTED;
        // The stack may grow up to the lowest word of the pool's highest block.
        let limit = ATOMIC_SCRATCH_SIZE
            - atomic_scratch_arena.pool_blocks * ATOMIC_SCRATCH_POOL_BLOCK_WORDS;
        // Subtract first so oversized requests cannot wrap into the arena.
        let remaining = limit - atomic_scratch_arena.top;
        if length > 0u && length <= remaining {
            atomic_scratch_arena.result = atomic_scratch_arena.top;
            atomic_scratch_arena.top += length;
        }
    }
    return workgroupUniformLoad(&atomic_scratch_arena.result);
}

/// Releases the most recently acquired atomic stack region at `first`.
/// Workgroup collective; compute stage only. All lanes pass the same successful,
/// unreleased offset and entry-point `ctx`, after finishing their accesses.
/// Pool regions may stay live. Uses two workgroup barriers. Preserves storage
/// contents. The caller must enforce ownership.
/// @scratch atomic
public fn atomic_scratch_release(first: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        atomic_scratch_arena.top = first;
    }
    workgroupBarrier();
}

/// Reserves whole blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` atomic words at the pool end,
/// holding at least `length` words, and returns the first offset or
/// `ARENA_EXHAUSTED`. Workgroup collective; compute stage only.
/// All lanes pass the same length and entry-point `ctx`. Zero length,
/// a disabled pool, or exhaustion leaves existing regions unchanged. The claim
/// owns `length` rounded up to whole blocks; contents are uninitialized.
/// Nonzero failures retain the largest shortfall, as `workgroup::arena`
/// describes. Zero requests preserve the record. Uses two workgroup barriers.
/// Release with
/// `atomic_scratch_pool_release`, in any order.
/// @scratch atomic
public fn atomic_scratch_pool_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        atomic_scratch_arena.result = ARENA_EXHAUSTED;
        let block = ATOMIC_SCRATCH_POOL_BLOCK_WORDS;
        if length > 0u && block == 0u {
            // A disabled pool can hold nothing.
            atomic_scratch_arena.max_missing = max(atomic_scratch_arena.max_missing, length);
        } else if length > 0u {
            let needed = arena_pool_blocks_for(length, block);
            // Blocks whose words lie wholly above the stack.
            let reachable = min(
                    ARENA_POOL_MAX_BLOCKS,
                    (ATOMIC_SCRATCH_SIZE - atomic_scratch_arena.top) / block,
                );
            var used = vec2u(atomic_scratch_arena.used_lo, atomic_scratch_arena.used_hi);

            // Find the lowest run of `needed` clear blocks, and the longest run.
            var run = 0u;
            var longest = 0u;
            var found = ARENA_EXHAUSTED;
            for(var b = 0u; b < reachable && found == ARENA_EXHAUSTED; b++) {
                if arena_pool_block_used(used, b) {
                    run = 0u;
                } else {
                    run += 1u;
                    longest = max(longest, run);
                    if run == needed {
                        found = b + 1u - needed;
                    }
                }
            }

            if found == ARENA_EXHAUSTED {
                // Words still missing from the longest run, saturating at u32.
                let short_blocks = needed - longest;
                let missing = select(
                        short_blocks * block,
                        0xffffffffu,
                        short_blocks > 0xffffffffu / block,
                    );
                atomic_scratch_arena.max_missing = max(atomic_scratch_arena.max_missing, missing);
            } else {
                for(var b = found; b < found + needed; b++) {
                    used = arena_pool_mark(used, b, true);
                }
                atomic_scratch_arena.used_lo = used.x;
                atomic_scratch_arena.used_hi = used.y;
                atomic_scratch_arena.pool_blocks = max(
                        atomic_scratch_arena.pool_blocks,
                        found + needed,
                    );
                atomic_scratch_arena.result = ATOMIC_SCRATCH_SIZE - (found + needed) * block;
            }
        }
    }
    return workgroupUniformLoad(&atomic_scratch_arena.result);
}

/// Reserves whole blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` atomic words at the pool end
/// when a run of them is free, holding at least `length` words, and returns
/// the first offset or `ARENA_EXHAUSTED`. Workgroup collective; compute stage
/// only. Behaves as `atomic_scratch_pool_acquire`, except that a request that does
/// not fit retains no shortfall, so `atomic_scratch_max_missing` is unchanged.
/// All lanes pass the same length and entry-point `ctx`. Zero length,
/// a disabled pool, or insufficient space leaves existing regions unchanged.
/// The claim owns `length` rounded up to whole blocks; contents are
/// uninitialized. Uses two workgroup barriers. Release with
/// `atomic_scratch_pool_release`, in any order.
/// @scratch atomic
public fn atomic_scratch_pool_try_acquire(length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        atomic_scratch_arena.result = ARENA_EXHAUSTED;
        let block = ATOMIC_SCRATCH_POOL_BLOCK_WORDS;
        // A disabled pool can hold nothing.
        if length > 0u && block != 0u {
            let needed = arena_pool_blocks_for(length, block);
            // Blocks whose words lie wholly above the stack.
            let reachable = min(
                    ARENA_POOL_MAX_BLOCKS,
                    (ATOMIC_SCRATCH_SIZE - atomic_scratch_arena.top) / block,
                );
            var used = vec2u(atomic_scratch_arena.used_lo, atomic_scratch_arena.used_hi);

            // Find the lowest run of `needed` clear blocks, and the longest run.
            var run = 0u;
            var longest = 0u;
            var found = ARENA_EXHAUSTED;
            for(var b = 0u; b < reachable && found == ARENA_EXHAUSTED; b++) {
                if arena_pool_block_used(used, b) {
                    run = 0u;
                } else {
                    run += 1u;
                    longest = max(longest, run);
                    if run == needed {
                        found = b + 1u - needed;
                    }
                }
            }

            if found != ARENA_EXHAUSTED {
                for(var b = found; b < found + needed; b++) {
                    used = arena_pool_mark(used, b, true);
                }
                atomic_scratch_arena.used_lo = used.x;
                atomic_scratch_arena.used_hi = used.y;
                atomic_scratch_arena.pool_blocks = max(
                        atomic_scratch_arena.pool_blocks,
                        found + needed,
                    );
                atomic_scratch_arena.result = ATOMIC_SCRATCH_SIZE - (found + needed) * block;
            }
        }
    }
    return workgroupUniformLoad(&atomic_scratch_arena.result);
}

/// Releases the atomic pool region at `first`, acquired with `length`.
/// Workgroup collective; compute stage only. All lanes pass the same successful,
/// unreleased offset, its acquisition length and entry-point `ctx`, after
/// finishing their accesses. Other regions at either end may stay live. Uses
/// two workgroup barriers. Preserves storage contents. The caller must enforce
/// ownership.
/// @scratch atomic
public fn atomic_scratch_pool_release(first: u32, length: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        let block = ATOMIC_SCRATCH_POOL_BLOCK_WORDS;
        let count = arena_pool_blocks_for(length, block);
        // The returned word is the low end of the run's highest block.
        let low = (ATOMIC_SCRATCH_SIZE - first) / block - count;
        var used = vec2u(atomic_scratch_arena.used_lo, atomic_scratch_arena.used_hi);
        for(var b = low; b < low + count; b++) {
            used = arena_pool_mark(used, b, false);
        }
        atomic_scratch_arena.used_lo = used.x;
        atomic_scratch_arena.used_hi = used.y;
        // Free blocks at the edge return to the stack.
        atomic_scratch_arena.pool_blocks = arena_pool_extent(used);
    }
    workgroupBarrier();
}

/// Returns the largest atomic allocation shortfall in 4-byte words,
/// from either end, or zero when no nonzero request has failed in this
/// workgroup. Releases preserve it. Workgroup collective; compute stage
/// only. Every lane passes the entry-point `ctx` in uniform control flow. Uses
/// one workgroup barrier; the result is workgroup-uniform and may guard a
/// branch containing collectives.
/// @scratch atomic
public fn atomic_scratch_max_missing(ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    return workgroupUniformLoad(&atomic_scratch_arena.max_missing);
}

/// Merges the atomic buffer's largest shortfall into `destination` with
/// `atomicMax`. Workgroup collective; compute stage only. All lanes pass the
/// same storage atomic and entry-point `ctx` in uniform control flow. Uses one
/// workgroup barrier and at most one storage atomic operation. Initialize the
/// destination to zero before dispatch; read it after GPU completion. Only
/// reporters using the same buffer capacity may share this slot. Repeated
/// reports preserve both accumulated values. Synchronize other storage writes
/// and track completion separately.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn atomic_scratch_report_exhaustion(
    destination: ptr<storage, atomic<u32>, read_write>,
    ctx: WorkgroupContext,
) {
    let missing = atomic_scratch_max_missing(ctx);
    if ctx.index == 0u && missing != 0u {
        atomicMax(destination, missing);
    }
}
