// Generated from src/shaders/core/arena.wesl.j2. Do not edit.
//! Share workgroup buffer space between cooperating functions using a stack of
//! temporary regions. Acquire a region, use it, then release it in reverse
//! acquisition order. Nested calls can acquire their own space while preserving
//! their caller's live regions.
//!
//! ### Storage and ownership
//!
//! The application declares an `Arena` in workgroup memory and supplies its
//! capacity to `arena_init`. The arena manages offsets only: it neither owns nor
//! clears the backing buffer. Use the offsets with a separate workgroup array
//! of `u32`, `atomic<u32>`, or another element type. Capacity and lengths are in
//! elements of that array; allocation adds no alignment padding. Use separate
//! arenas for separate buffers, and keep the metadata outside the managed space.
//! An `Arena` occupies 12 bytes, counted as 16 toward the workgroup storage limit.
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
//! ### Use a region
//!
//! This entry point exchanges one value per invocation through a temporary
//! region. Dispatch one workgroup and provide `WORKGROUP_SIZE` output elements.
//! The host sets `WORKGROUP_SIZE`; no arena-specific override is needed.
//!
//! ```wesl
//! public import nibe_gpu::workgroup::WORKGROUP_SIZE;
//! import nibe_gpu::workgroup::WorkgroupContext;
//! import nibe_gpu::core::arena::{
//!     Arena, ARENA_EXHAUSTED, arena_init, arena_acquire, arena_release,
//! };
//!
//! var<workgroup> arena: Arena;
//! var<workgroup> buffer: array<u32, WORKGROUP_SIZE>;
//! @group(0) @binding(0) var<storage, read_write> output: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     arena_init(&arena, WORKGROUP_SIZE, ctx);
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
//! ### Share one buffer with library functions
//!
//! Library functions that take workgroup storage, such as
//! `nibe_gpu::collectives::histogram`, take a pointer to one buffer type:
//! `array<atomic<u32>, ARENA_WORDS>`. Declare one buffer of that type and
//! manage it with an arena, so those functions and your own code can take
//! regions of the same storage:
//!
//! ```wesl
//! public import nibe_gpu::core::arena::ARENA_WORDS;
//! var<workgroup> arena: Arena;
//! var<workgroup> words: array<atomic<u32>, ARENA_WORDS>;
//! ```
//!
//! Then call `arena_init(&arena, ARENA_WORDS, ctx)`. The host sets
//! `ARENA_WORDS` when it creates the pipeline; it has no default. The buffer
//! uses `4 * ARENA_WORDS` bytes of workgroup storage, rounded up to a multiple
//! of 16 for the device limit. Write the array type out in full, not through an
//! alias: Naga treats an alias as a different type when it is passed by pointer.
//!
//! In your own regions, read and write the words with `atomicLoad` and
//! `atomicStore`. They need no atomic read-modify-write unless lanes update the
//! same word, and still need barriers between one lane's write and another's
//! read. Store other 32-bit types with `bitcast`, and vectors one component
//! per word.

@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::{WorkgroupContext, require_workgroup_config};

/// The number of words in the shared workgroup buffer,
/// `array<atomic<u32>, ARENA_WORDS>`, that library functions taking workgroup
/// storage use. The host must set it when it creates the pipeline; it has no
/// default.
public override ARENA_WORDS: u32;

/// A contiguous region of a caller-owned buffer, measured in elements.
/// This descriptor holds no buffer reference and performs no bounds checks.
public struct BufferSlice {
    /// Index of the first element in the backing buffer.
    first: u32,
    /// Number of elements in the region.
    length: u32,
}

/// Returned by `arena_acquire` when the requested length is zero or does not fit.
/// Never a successful allocation offset, even at capacity `0xffffffffu`.
public const ARENA_EXHAUSTED: u32 = 0xffffffffu;

/// Caller-owned workgroup allocation state. Declare `var<workgroup> arena: Arena;`
/// and initialize with `arena_init`. Do not read or modify its fields directly.
public struct Arena {
    /// Internal capacity in backing-buffer elements.
    capacity: u32,
    /// Internal end of the most recently acquired region.
    top: u32,
    /// Internal publication slot for the collective acquisition result.
    result: u32,
}

/// Initializes an empty arena of `capacity` elements, which may be zero.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same arena and
/// capacity, passing the entry point's `ctx` unchanged. Set `WORKGROUP_SIZE` to
/// the entry point's total invocations. Any backing array accessed through these
/// claims must contain at least `capacity` elements and must not overlap the
/// arena metadata.
///
/// May reinitialize an arena only after all its successful claims have been
/// released. Does not initialize the backing array. Uses two workgroup barriers.
@if(unrestricted_pointer_parameters)
public fn arena_init(arena: ptr<workgroup, Arena>, capacity: u32, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    if ctx.index == 0u {
        (*arena).capacity = capacity;
        (*arena).top = 0u;
        (*arena).result = ARENA_EXHAUSTED;
    }
    workgroupBarrier();
}

/// Reserves `length` contiguous elements and returns their first index, or
/// `ARENA_EXHAUSTED` if `length` is zero or exceeds the remaining capacity.
/// Failure leaves all existing claims and the allocation cursor unchanged.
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
        // Subtract first so oversized requests cannot wrap into the arena.
        if length > 0u && length <= (*arena).capacity - (*arena).top {
            (*arena).result = (*arena).top;
            (*arena).top += length;
        }
    }
    return workgroupUniformLoad(&(*arena).result);
}

/// Releases the most recently acquired live region, identified by `first`.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same initialized
/// arena and first index, passing the entry point's `ctx` unchanged. `first`
/// must be a successful, unreleased result from that arena, and all later
/// successful claims must already have been released. These conditions are
/// caller preconditions, not runtime checks. Never release `ARENA_EXHAUSTED`.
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
