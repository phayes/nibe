// Generated from src/shaders/workgroup/arena.wesl.j2. Do not edit.
//! Share workgroup buffer space between cooperating functions. An arena manages
//! one buffer from both ends:
//!
//! - The **stack end** starts at element `0` and grows upward. Acquire a
//!   temporary region, use it, then release it in reverse acquisition order.
//!   Nested calls can acquire their own space while preserving their caller's
//!   live regions. Sorts, scans and other short-lived work use this end.
//! - The **pool end** starts at the last element and grows downward. It hands
//!   out runs of equal-sized blocks that you may release in any order, for data
//!   that lives longer, such as a hash map kept across several algorithm steps.
//!
//! The two ends share the space between them: an acquisition fails only when
//! it would overlap the other end. Space at the pool's edge returns to the
//! stack when its blocks are released. An arena that never uses its pool gives
//! the whole buffer to the stack.
//!
//! ### Storage and ownership
//!
//! The application declares an `Arena` in workgroup memory and supplies its
//! capacity and pool block size to `arena_init`. The arena manages offsets
//! only: it neither owns nor clears the backing buffer. Use the offsets with a
//! separate workgroup array of `u32`, `atomic<u32>`, or another element type.
//! Capacity and lengths are in elements of that array; stack allocation adds no
//! alignment padding. Use separate arenas for separate buffers, and keep the
//! metadata outside the managed space. An `Arena` occupies 32 bytes, including
//! exhaustion tracking.
//!
//! All invocations must call initialization, acquisition, and release in the
//! same order, in workgroup-uniform control flow. Each call receives the same
//! arena pointer and arguments, with the entry point's `WorkgroupContext` passed
//! unchanged. Enable the WESL `unrestricted_pointer_parameters` flag and use a
//! compiler supporting that WGSL language feature.
//!
//! `arena_acquire` returns the first element of a region. Zero-length requests
//! and requests exceeding the remaining capacity return `ARENA_EXHAUSTED`
//! without changing the allocation cursor. The returned scalar is
//! workgroup-uniform, including for WGSL's uniformity analysis, so it can guard
//! a branch containing more collective calls. A successful claim of `length`
//! elements owns indices from `first` up to, but excluding, `first + length`.
//! `BufferSlice(first, length)` can describe that region when passing it to helpers.
//!
//! Release each successful claim exactly once, most recent first. A release
//! waits for all invocations to finish accessing the region before making it
//! available again. Helpers may borrow a region, but must finish before its
//! owner releases it. Copies of offsets and slices become invalid on release.
//! The allocator does not check ownership, release order, or accesses to the
//! backing buffer. It does not allocate independently for individual lanes.
//!
//! ### Pool claims
//!
//! `arena_pool_acquire` rounds a request up to whole blocks of the size given
//! to `arena_init`, and returns the first element of a contiguous run of free
//! blocks, or `ARENA_EXHAUSTED`. Block `0` holds the arena's last
//! `block_words` elements, block `1` the ones before it, and so on; the pool
//! uses the lowest run of free blocks that fits, and at most
//! `ARENA_POOL_MAX_BLOCKS` blocks in all. Choose a block size that suits your
//! claims: a claim smaller than a block still uses a whole block, and an arena
//! with more than 64 blocks' worth of capacity leaves the rest to the stack.
//!
//! Release a pool claim with `arena_pool_release`, passing the offset and the
//! same length you acquired, at any time and in any order relative to other
//! pool claims and to stack claims. The same synchronization rules apply as for
//! the stack: every invocation must finish using the region before releasing.
//! A block size of `0` disables the pool; every nonzero pool request then fails.
//!
//! ### Exhaustion reporting
//!
//! Each arena retains the largest shortfall from a failed nonzero acquisition
//! at either end, in backing-array elements. For the stack, it is the number of
//! elements the request lacked. For the pool, it is the number of elements by
//! which the longest reachable run of free blocks fell short, in whole blocks,
//! or the whole request when the pool is disabled. Free pool blocks separated
//! by claims, or the 64-block limit, can make a pool request fail even after
//! capacity grows by that amount. `arena_max_missing` reads it collectively;
//! `arena_report_exhaustion` merges it into a caller-owned storage atomic for
//! host readback. Zero means no exhaustion since initialization. Releases and
//! reporting do not clear it; `arena_init` does. Report before reinitializing.
//! Zero-length requests return `ARENA_EXHAUSTED` without recording exhaustion.
//!
//! Give each independently sized arena its own report slot, initialized to zero
//! before dispatch. Reports from workgroups using the same capacity and element
//! units may share a slot. Read it after GPU completion. It measures the largest
//! observed shortfall, not allocations skipped because of a previous failure.
//!
//! ### Use a region
//!
//! This entry point exchanges one value per invocation through a temporary
//! region. Dispatch one workgroup and provide `WORKGROUP_SIZE` output elements.
//! The host sets `WORKGROUP_SIZE`; no arena-specific override is needed.
//!
//! ```wesl
//! public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
//! import nibe_gpu::workgroup::context::WorkgroupContext;
//! import nibe_gpu::workgroup::arena::{
//!     Arena, ARENA_EXHAUSTED, arena_init, arena_acquire, arena_release,
//! };
//!
//! var<workgroup> arena: Arena;
//! var<workgroup> buffer: array<u32, WORKGROUP_SIZE>;
//! @group(0) @binding(0) var<storage, read_write> output: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     arena_init(&arena, WORKGROUP_SIZE, 0u, ctx);
//!     let first = arena_acquire(&arena, WORKGROUP_SIZE, ctx);
//!     if first != ARENA_EXHAUSTED {
//!         buffer[first + ctx.index] = 10u + ctx.index;
//!         workgroupBarrier();
//!         output[ctx.index] = buffer[first + (ctx.index + 1u) % WORKGROUP_SIZE];
//!         arena_release(&arena, first, ctx);
//!     }
//! }
//! ```
//!
//! Acquisition leaves the region's contents unspecified; initialize elements
//! before reading them. Synchronization within a claim is the algorithm's job:
//! the example needs a barrier between writes and cross-invocation reads.
//! Release synchronizes workgroup memory, not storage-buffer writes. Arenas do
//! not coordinate different workgroups or manage device-wide storage lifetimes.
//!
import nibe_gpu::workgroup::context::{WorkgroupContext, require_workgroup_config};

/// A contiguous region of a caller-owned buffer, measured in elements.
/// This descriptor holds no buffer reference and performs no bounds checks.
public struct BufferSlice {
    /// Index of the first element in the backing buffer.
    first: u32,
    /// Number of elements in the region.
    length: u32,
}

/// Returned by `arena_acquire` and `arena_pool_acquire` when the requested
/// length is zero or does not fit. Never a successful allocation offset, even
/// at capacity `0xffffffffu`.
public const ARENA_EXHAUSTED: u32 = 0xffffffffu;

/// The most blocks a pool can hand out at once, whatever the arena's capacity.
public const ARENA_POOL_MAX_BLOCKS: u32 = 64u;

/// Caller-owned workgroup allocation state. Declare `var<workgroup> arena: Arena;`
/// and initialize with `arena_init`. Do not read or modify its fields directly.
public struct Arena {
    /// Internal capacity in backing-buffer elements.
    capacity: u32,
    /// Internal end of the most recently acquired stack region.
    top: u32,
    /// Internal publication slot for the collective acquisition result.
    result: u32,
    /// Largest failed nonzero request's shortfall, in backing-buffer elements.
    max_missing: u32,
    /// Internal pool block size in backing-buffer elements; zero disables the pool.
    block_words: u32,
    /// Internal number of blocks from the top up to the highest used block.
    pool_blocks: u32,
    /// Internal used flags of pool blocks `0` to `31`, one bit per block.
    used_lo: u32,
    /// Internal used flags of pool blocks `32` to `63`, one bit per block.
    used_hi: u32,
}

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

/// Initializes an empty arena of `capacity` elements, which may be zero, whose
/// pool hands out blocks of `block_words` elements. Pass `0u` as `block_words`
/// for an arena used only as a stack. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same arena,
/// capacity and block size, passing the entry point's `ctx` unchanged. Set
/// `WORKGROUP_SIZE` to the entry point's total invocations. Any backing array
/// accessed through these claims must contain at least `capacity` elements and
/// must not overlap the arena metadata.
///
/// May reinitialize an arena only after all its successful claims have been
/// released. Does not initialize the backing array. Uses two workgroup barriers.
@if(unrestricted_pointer_parameters)
public fn arena_init(
    arena: ptr<workgroup, Arena>,
    capacity: u32,
    block_words: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        (*arena).capacity = capacity;
        (*arena).top = 0u;
        (*arena).result = ARENA_EXHAUSTED;
        (*arena).max_missing = 0u;
        (*arena).block_words = block_words;
        (*arena).pool_blocks = 0u;
        (*arena).used_lo = 0u;
        (*arena).used_hi = 0u;
    }
    workgroupBarrier();
}

/// Reserves `length` contiguous elements at the stack end and returns their
/// first index, or `ARENA_EXHAUSTED` if `length` is zero or exceeds the space
/// between the stack and the pool.
/// Failure leaves all existing claims and the allocation cursor unchanged.
/// Records the largest nonzero request's shortfall for exhaustion reporting;
/// zero-length requests do not change that report.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same initialized
/// arena and length, passing the entry point's `ctx` unchanged. The result is
/// workgroup-uniform and may control a branch containing collectives.
///
/// The region is uninitialized and remains owned until `arena_release`. New
/// claims do not overlap live claims. Arithmetic does not wrap, including at
/// capacity `0xffffffffu`. Uses two workgroup barriers, one through
/// `workgroupUniformLoad`; subsequent arena operations synchronize reuse of
/// the result slot.
@if(unrestricted_pointer_parameters)
public fn arena_acquire(arena: ptr<workgroup, Arena>, length: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        (*arena).result = ARENA_EXHAUSTED;
        // The stack may grow up to the lowest word of the pool's highest block.
        let limit = (*arena).capacity - (*arena).pool_blocks * (*arena).block_words;
        // Subtract first so oversized requests cannot wrap into the arena.
        let remaining = limit - (*arena).top;
        if length > remaining {
            (*arena).max_missing = max((*arena).max_missing, length - remaining);
        } else if length > 0u {
            (*arena).result = (*arena).top;
            (*arena).top += length;
        }
    }
    return workgroupUniformLoad(&(*arena).result);
}

/// Releases the most recently acquired live stack region, identified by `first`.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same initialized
/// arena and first index, passing the entry point's `ctx` unchanged. `first`
/// must be a successful, unreleased result of `arena_acquire` on that arena,
/// and all later successful stack claims must already have been released. Pool
/// claims may stay live. These conditions are caller preconditions, not
/// runtime checks. Never release `ARENA_EXHAUSTED`.
///
/// Every invocation must finish using the region before calling. Two workgroup
/// barriers protect its last accesses and publish the restored allocation
/// cursor. Earlier live regions remain intact. Does not clear the backing array
/// or synchronize storage-buffer accesses.
@if(unrestricted_pointer_parameters)
public fn arena_release(arena: ptr<workgroup, Arena>, first: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        (*arena).top = first;
    }
    workgroupBarrier();
}

/// Reserves a run of whole pool blocks holding at least `length` elements, and
/// returns the run's first index, or `ARENA_EXHAUSTED` if `length` is zero, the
/// pool is disabled, or no run of free blocks fits above the stack.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same initialized
/// arena and length, passing the entry point's `ctx` unchanged. The result is
/// workgroup-uniform and may control a branch containing collectives.
///
/// The claim owns every element of its blocks, from the returned index up to
/// the end of its last block: `length` rounded up to a multiple of the block
/// size. It is uninitialized and stays owned until `arena_pool_release`, which
/// may happen in any order. New claims do not overlap live claims at either
/// end. Failure leaves all claims unchanged and records the shortfall described
/// in the module's "Exhaustion reporting" section; zero-length requests record
/// nothing. Uses two workgroup barriers, one through `workgroupUniformLoad`.
@if(unrestricted_pointer_parameters)
public fn arena_pool_acquire(
    arena: ptr<workgroup, Arena>,
    length: u32,
    ctx: WorkgroupContext,
) -> u32 {
    require_workgroup_config();
    // Finish earlier result reads before publishing another claim.
    workgroupBarrier();
    if ctx.index == 0u {
        (*arena).result = ARENA_EXHAUSTED;
        let block = (*arena).block_words;
        if length > 0u && block == 0u {
            // A disabled pool can hold nothing.
            (*arena).max_missing = max((*arena).max_missing, length);
        } else if length > 0u {
            let needed = arena_pool_blocks_for(length, block);
            // Blocks whose words lie wholly above the stack.
            let reachable = min(ARENA_POOL_MAX_BLOCKS, ((*arena).capacity - (*arena).top) / block);
            var used = vec2u((*arena).used_lo, (*arena).used_hi);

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
                (*arena).max_missing = max((*arena).max_missing, missing);
            } else {
                for(var b = found; b < found + needed; b++) {
                    used = arena_pool_mark(used, b, true);
                }
                (*arena).used_lo = used.x;
                (*arena).used_hi = used.y;
                (*arena).pool_blocks = max((*arena).pool_blocks, found + needed);
                (*arena).result = (*arena).capacity - (found + needed) * block;
            }
        }
    }
    return workgroupUniformLoad(&(*arena).result);
}

/// Releases the live pool claim that starts at `first` and was acquired with
/// `length`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same initialized
/// arena, first index and length, passing the entry point's `ctx` unchanged.
/// `first` must be a successful, unreleased result of `arena_pool_acquire` on
/// that arena, and `length` the length passed to it. Other claims at either end
/// may stay live. These conditions are caller preconditions, not runtime
/// checks. Never release `ARENA_EXHAUSTED`.
///
/// Every invocation must finish using the region before calling. Uses two
/// workgroup barriers. If the claim was at the pool's edge, the space it and
/// any free blocks below it held returns to the stack. Does not clear the
/// backing array or synchronize storage-buffer accesses.
@if(unrestricted_pointer_parameters)
public fn arena_pool_release(
    arena: ptr<workgroup, Arena>,
    first: u32,
    length: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        let block = (*arena).block_words;
        let count = arena_pool_blocks_for(length, block);
        // The returned word is the low end of the run's highest block.
        let low = ((*arena).capacity - first) / block - count;
        var used = vec2u((*arena).used_lo, (*arena).used_hi);
        for(var b = low; b < low + count; b++) {
            used = arena_pool_mark(used, b, false);
        }
        (*arena).used_lo = used.x;
        (*arena).used_hi = used.y;
        // Free blocks at the edge return to the stack.
        (*arena).pool_blocks = arena_pool_extent(used);
    }
    workgroupBarrier();
}

/// Returns the largest allocation shortfall since `arena_init`, or zero when
/// no nonzero request has failed. Measured in backing-buffer elements.
/// Workgroup collective; compute stage only. Every lane passes the same
/// initialized arena and entry-point `ctx`, in uniform control flow.
/// Uses one workgroup barrier; the result is workgroup-uniform. Does not clear it.
@if(unrestricted_pointer_parameters)
public fn arena_max_missing(arena: ptr<workgroup, Arena>, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    return workgroupUniformLoad(&(*arena).max_missing);
}

/// Merges this arena's largest shortfall into `destination` with `atomicMax`.
/// Workgroup collective; compute stage only. Every lane passes the same
/// initialized arena, storage atomic and entry-point `ctx` in uniform control
/// flow. Uses one workgroup barrier and at most one storage atomic operation.
/// Initialize the destination to zero before dispatch and read it after GPU
/// completion. Concurrent reporters must use the same capacity and element
/// units. Reporting is repeatable and clears neither value. It does not publish
/// other storage writes or signal dispatch completion.
@if(unrestricted_pointer_parameters)
public fn arena_report_exhaustion(
    arena: ptr<workgroup, Arena>,
    destination: ptr<storage, atomic<u32>, read_write>,
    ctx: WorkgroupContext,
) {
    let missing = arena_max_missing(arena, ctx);
    if ctx.index == 0u && missing != 0u {
        atomicMax(destination, missing);
    }
}
