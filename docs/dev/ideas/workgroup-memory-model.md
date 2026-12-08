# Workgroup Memory Model

## Status

Implemented, except the sort memory variants:

- **Double-ended arenas.** Both scratch buffers, `scratch` and `atomic_scratch`, are double-ended. The pool end hands out contiguous runs of fixed-size blocks, tracked by a 64-bit used bitmap held in the arena state. There is no intrusive free list, so the arena never touches the backing buffer. `ATOMIC_SCRATCH_SIZE` now defaults to one word per lane, and never less than 32.
- **Device and workgroup collections.** `collections` is split by scope:
  - `collections::device` holds the storage-buffer collections;
  - `collections::workgroup::raw` holds workgroup collections that take your buffers;
  - `collections::workgroup` holds the default layer, which runs on Nibe's scratch buffers.

  The histogram follows the same split, as `collectives::raw::histogram` and the default `collectives::histogram`. The default wrappers are written by hand.
- **Workgroup hash map.** It keeps atomic keys in `atomic_scratch` and plain values in `scratch`, and probes by double hashing. Measurements are on the `claude/spike-nonatomic-hash-map-c245a8` branch.

The sort rework is next on the roadmap.

## Motivation

WGSL has no slices and no pointers to arrays. Collections such as the hash map therefore cannot own their storage: a collection is a small handle (offset and length) into a workgroup buffer, and the buffer is passed in separately. This keeps memory use extremely low, but it makes the API verbose. A second issue is lifetime: the current arena is a single stack, which suits short-lived scratch work but sits awkwardly with long-lived structures like hash maps.

## Two API layers: default and `raw`

Each collection is offered in two modules:

- **Default** (for example `collections::hash_map`): operates on Nibe's built-in scratch buffers, so most callers pass only the handle and the operation's arguments.
- **Raw** (for example `collections::raw::hash_map`): the explicit core API, where the caller brings their own buffer and passes the backing buffer(s).

The default layer is a thin wrapper over `raw`, ideally emitted by `nibe generate` rather than hand-written. The same rule applies across the library (bitset, id_counter, and future collections): the plain name uses scratch, and `raw` takes your own buffers. The name follows the familiar Rust convention (for example hashbrown's `RawTable` beneath `HashMap`) rather than introducing a new term.

## Double-ended arena: stack and pool

The arena becomes a double-ended allocator over one workgroup buffer, with each end managed differently:

- **Stack end**: fast bump allocation for short-lived, temporary work (sorts, scans, intermediate results). Freed in LIFO order.
- **Pool end**: fixed-size blocks for long-lived, rarely allocated data that must be freed in any order (for example hash map storage).

The two ends grow toward each other; allocation fails only when they meet. Callers choose which end to allocate from, with sensible defaults: collections default to the pool, temporary algorithms default to the stack. Because workgroup memory lives only for a single dispatch, "long-lived" is always bounded by the dispatch.

Prior art: the double-ended stack allocator (Jason Gregory, *Game Engine Architecture*) and the slab/pool allocator (Jeff Bonwick, Solaris).

The layout mirrors a Unix process image, with a heap and a stack growing toward each other, except that the heap side is a fixed-block pool rather than a general malloc. There is no standard name for this exact combination; working name: **stack-pool arena**.

## Pool design

- The pool region is carved into equal-sized blocks. Multiple size classes may each keep their own free list.
- Each free block stores the index of the next free block in its first word, forming an intrusive free list. A free bitmap, one bit per block, also records which blocks are free.
- Allocate pops the head of the list; free pushes the block back onto the head. Both are O(1) and order-independent.
- Concurrency: allocation and release happen cooperatively between workgroup barriers, with a single invocation performing claims on behalf of the workgroup, rather than relying on lock-free atomics (which carry ABA and contention costs).

## Default arena size

Keep the default at 4 words per invocation. At a workgroup size of 256 that is 4 KiB, a quarter of WebGPU's default 16 KiB workgroup storage limit; hosts can override it.

- Double-ending needs no extra space on its own: both ends share the middle, and a program that never uses the pool loses nothing.
- The workgroup radix sort currently needs the full 4 words per invocation, leaving no room for a pool allocation alongside it. Rather than raising the default, rework the sort to need less (see [Sort memory variants](#sort-memory-variants)).
- The 16 KiB budget is shared with other scratch buffers and the caller's own workgroup variables, so the default stays modest.
- Running out must be easy to diagnose: each collective documents its exact requirement in words per invocation.

## Sort memory variants

Offer sorts at more than one point on the speed–memory trade-off rather than one sort that consumes the whole arena.

- **Default sort (low memory):** the plain `sort` uses the smaller footprint, even if it is somewhat slower.
- **Fast sort (high memory):** a separately named variant for callers with workgroup memory to spare.

The current workgroup sort is the workgroup level of a kernel-level LSD radix sort, so every variant must stay stable; bitonic sort cannot replace it, though it has its own uses (below). Options to investigate for the low-memory version:

1. **Two words per invocation (register-resident, proposed default).** Each invocation keeps its key and value in registers across all digit passes. Workgroup memory holds one key buffer and one value buffer, used only as an exchange: after computing its destination for the pass, each invocation scatters key and value together, hits a barrier, then reads its new key and value back. Same number of passes as today; double-buffering is dropped.
2. **Extension: one word per invocation.** Same scheme, but keys and values take turns through a single buffer: scatter keys, barrier, read back, barrier, then scatter values, barrier, read back. Worth measuring to find the real cost.
3. **Keys-only variant:** no values carried, so the two-word scheme fits in one word.

Cost model: the extra barriers are close to free, because the sort runs in uniform control flow, where barriers are cheap. The real cost of the leaner variants is the extra round trips through workgroup memory per pass, which should also be small. Every variant also needs the digit histogram on top; 4-bit digits keep it to 16 counters per subgroup or workgroup.

### Bitonic sort (separate use)

Add a workgroup bitonic sort as its own collective, not as a radix sort variant. It is not stable, so it cannot serve as a pass of the kernel-level LSD radix sort, but it suits other jobs:

- **Any comparator:** floats, signed or packed keys, and custom orderings, with no digit encoding needed.
- **Low memory, no histogram:** sorts in place, about 1 word per invocation for keys only, or 2 with values.
- **Fixed, data-independent schedule:** predictable cost, and a natural fit for top-k and merging already-sorted runs.

Trade-off: O(n log² n) compare-exchange steps versus radix's fixed passes, so it is likely slower for large workgroups with integer keys. The many barriers are cheap in uniform control flow, so the gap may be smaller than expected; worth benchmarking against the radix variants.

The current key-value version (about 4 words per invocation: keys and values, each double-buffered) remains available as the fast variant.

## Caveats and open questions

- **Pool frontier retreat.** When the block at the pool's edge is freed, the edge retreats, and keeps retreating while the bitmap shows the next block inward is also free; reclaimed space returns to the stack. Retreating blocks must be unlinked from the free list, which is O(n) for a singly linked list; options are a doubly linked list or lazily skipping reclaimed blocks on allocation. Free blocks behind a live block still cannot be reclaimed. Extend the arena exhaustion tests to cover this.
- Choice of block size(s) and how many size classes to support.
- How the default layer selects an arena end, and whether that selection should be overridable per call.
- Naming of the pool API (`pool` over `heap`, to avoid implying general-purpose malloc semantics).
