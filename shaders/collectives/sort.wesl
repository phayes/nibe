// Generated from src/shaders/collectives/sort.wesl.j2. Do not edit.
//! Workgroup collectives that place each lane's key in [stable](https://en.wikipedia.org/wiki/Sorting_algorithm#Stability) sorted order.
//!
//! Two families compute the same kinds of rank at different costs.
//!
//! Radix functions sort one key bit per round:
//!
//! - `sort_rank_u32`: the lane's position when every lane's `u32` key is sorted.
//! - `sort_rank_bits_u32`: the same, comparing only a key's low bits, for keys known
//!   to be small.
//! - `bucket_rank`: for keys below a bucket count, where the key's bucket starts
//!   and the lane's rank among lanes with the same key, as a `BucketRank`. It
//!   counts the buckets in a histogram whose storage the caller provides (see
//!   `nibe_gpu::collectives::raw::histogram`), so it exists only when the WESL flag
//!   `unrestricted_pointer_parameters` is set.
//!
//! Counting functions compare every pair of keys:
//!
//! - `count_sort_rank_u32`: the same position as `sort_rank_u32`.
//! - `count_bucket_rank_u32`: a `BucketRank` for any `u32` key, with each distinct
//!   key as its own bucket.
//!
//! To sort more keys than the workgroup has lanes, `sort_segment_u32` sorts a
//! segment of a storage buffer into another buffer. It takes pointers to the
//! caller's buffers, so it exists only when the WESL flag
//! `unrestricted_pointer_parameters` is set.
//!
//! `BucketRank` holds a lane's bucket `start` and its `rank` within the bucket.
//! Ranks are stable: lanes with equal keys keep their `ctx.index` order.
//!
//! Counting compares every pair of keys, with quadratic work in the number of
//! lanes. Radix work grows with the number of key bits and uses repeated scans
//! and exchanges. Both borrow ordinary scratch regions; benchmark the workload
//! and device when choosing between them.
//!
//! This entry point is the scatter step of one [radix-sort](https://en.wikipedia.org/wiki/Radix_sort) pass over 4-bit digits.
//! Another pass has already stored in `digit_offsets` where each digit's keys
//! begin in `sorted`. The host sets `ATOMIC_SCRATCH_SIZE` to at least 16:
//!
//! ```wesl
//! public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
//! public import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
//! import nibe_gpu::workgroup::context::WorkgroupContext;
//! import nibe_gpu::collectives::raw::histogram::Histogram;
//! import nibe_gpu::collectives::sort::bucket_rank;
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//! @group(0) @binding(1) var<storage, read> digit_offsets: array<u32, 16>;
//! @group(0) @binding(2) var<storage, read_write> sorted: array<u32>;
//!
//! var<workgroup> pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     // Lanes past the end of `keys` pass digit `16`, which ranks after every digit.
//!     let in_range = ctx.index < arrayLength(&keys);
//!     var key = 0u;
//!     var digit = 16u;
//!     if in_range {
//!         key = keys[ctx.index];
//!         digit = key & 15u;
//!     }
//!     // Every lane calls `bucket_rank`; only lanes with a key write one.
//!     let placed = bucket_rank(&pool, Histogram(0u, 16u), digit, ctx);
//!     if in_range {
//!         sorted[digit_offsets[digit] + placed.rank] = key;
//!     }
//! }
//! ```
//!
//! - Dispatch one workgroup. Only the first `WORKGROUP_SIZE` keys are ranked.
//! - Every lane must call each function, in the same order, passing its entry
//!   point's `ctx`.
//! - `start + rank` is the lane's position when the workgroup's keys are sorted.
//! - To sort a workgroup's keys, write each to its rank:
//!   `sorted[sort_rank_u32(key, ctx)] = key`. Lanes without a key pass
//!   `4294967295u` and skip the write. When they come after every lane with a
//!   key, as at the end of the input, they rank last.

import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::collectives::allocate::allocate_ranges_ordered;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collectives::raw::histogram::{Histogram, histogram};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_probe,
    sorted_search_result,
    sorted_search_step
};

/// Bucket start offset and rank within the bucket for a lane's key.
///
/// Add `start` and `rank` to obtain the key's position in the workgroup's
/// sorted output. Lanes in the same bucket retain their `ctx.index` order,
/// so each lane has a distinct destination even when keys repeat.
public struct BucketRank {
    /// The number of lanes whose key is in a lower bucket: where this lane's bucket
    /// starts in sorted order.
    start: u32,
    /// The number of lanes before this one in `ctx.index` order with a key in the
    /// same bucket.
    rank: u32,
}

// Returns this lane's position after a stable sort of every lane's `value`,
// comparing only its low `passes` bits. Pass the same `passes` on every lane,
// from workgroup-uniform values.
//
// Cost per pass: one `allocate_ranges_ordered` and two one-word exchanges.
// The last pass returns destinations with one exchange instead. With no passes,
// only that exchange runs.
//
// Each pass splits on one bit, lowest first: lanes whose bit is clear keep their
// order at the front, the rest follow in order. Lanes hold the key and its origin
// lane for the position equal to `ctx.index`, moving them between passes; the
// last pass sends each destination back to the lane it came from. All exchanges
// go through the borrowed region, which `allocate_ranges_ordered` has released, and each
// ends with a barrier after its last read.
fn split_sort_destination(value: u32, passes: u32, ctx: WorkgroupContext) -> u32 {
    let position = ctx.index;
    var key = value;
    var origin = position;
    var destination = position;
    for(var bit = 0u; bit < passes; bit++) {
        // Lanes with the bit set go after every lane with it clear.
        let one = (key >> bit) & 1u;
        let ones = allocate_ranges_ordered(one, ctx);
        let zeros_total = WORKGROUP_SIZE - ones.total;
        destination = select(position - ones.offset, zeros_total + ones.offset, one == 1u);

        // Move the key and its origin to their new position for the next pass.
        if bit + 1u < passes {
            key = exchange(key, destination, position, ctx);
            origin = exchange(origin, destination, position, ctx);
        }
    }

    // Return each destination to the lane that passed its value.
    return exchange(destination, origin, position, ctx);
}

// Sends `word` to slot `destination` and returns the word sent to slot
// `position`. Every lane must call it with distinct destinations covering every
// position. Uses the borrowed region and ends with a barrier after its read.
//
// Key and origin use separate scalar exchanges. A combined exchange is a
// separate optimization to validate against the Apple Silicon reproductions.
fn exchange(word: u32, destination: u32, position: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return 0u;
    }
    let result = exchange_scratch(word, destination, position, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn exchange_scratch(
    word: u32,
    destination: u32,
    position: u32,
    ctx: WorkgroupContext,
    first: u32,
) -> u32 {
    scratch[first + destination] = word;
    workgroupBarrier();
    let received = scratch[first + position];
    workgroupBarrier();
    return received;
}

/// Returns where this lane's `key` falls when the workgroup's keys are sorted
/// into buckets `0` to `h.bins - 1`, keeping lanes with equal keys in `ctx.index`
/// order. Counts the buckets in histogram `h` of `pool`; see
/// `nibe_gpu::collectives::raw::histogram` for the pool and its rules.
/// Workgroup collective; compute stage only.
///
/// @unstable
///
/// **Unstable API:** may change incompatibly in any release. It takes its storage the way `nibe_gpu::collectives::raw::histogram` does, which may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180) or [module parameters](https://github.com/webgpu-tools/wesl-spec/pull/164).
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order,
///   with the same workgroup-uniform `h`;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - give `h` at least one bin, lying entirely within the pool and sharing no
///   words with any count in use.
///
/// When it returns, `h`'s words hold the bucket counts' running totals, and every
/// lane has passed a barrier since reading them, so the caller may reuse them.
///
/// Keys of `h.bins` or more share one overflow bucket after every other bucket:
///
/// - Its `start` is the number of lanes with a key below `h.bins`.
/// - Its lanes rank in `ctx.index` order, whatever their key. For example, keys
///   `h.bins` and `4294967295u` share the bucket.
/// - Pass such a key from inactive lanes and skip their writes, as the module
///   example does.
///
/// Results may differ between lanes and are not workgroup-uniform.
///
/// With `subgroups`, also uses the variables of the workgroup scans and of
/// `histogram_finish`, which count as 16 bytes each toward the device's
/// workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
@if(unrestricted_pointer_parameters)
public fn bucket_rank(
    pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>,
    h: Histogram,
    key: u32,
    ctx: WorkgroupContext,
) -> BucketRank {
    require_workgroup_config();
    // The bucket starts where the histogram's range for the key starts; keys past
    // the last bucket get the number of counted lanes. The histogram's lane `0`
    // walks every bucket once to turn counts into starts.
    let start = histogram(pool, h, key, key, ctx).start;
    // Sorting with every overflow key clamped to `h.bins` gives each lane its
    // position; the rank is how far it lies past the bucket's start. Sorting the
    // bits that hold every value up to `h.bins` keeps the overflow bucket last.
    let passes = 32u - countLeadingZeros(h.bins);
    let position = split_sort_destination(min(key, h.bins), passes, ctx);
    return BucketRank(start, position - start);
}

/// Returns this lane's position when every lane's `key` is sorted in ascending
/// order, keeping lanes with equal keys in `ctx.index` order.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Inactive lanes still call it. Pass `4294967295u` from them and skip their
/// writes; when they follow every active lane, they rank last.
///
/// Every lane gets a different position from `0` to `WORKGROUP_SIZE - 1`.
/// Results are not workgroup-uniform.
///
/// With `subgroups`, also uses the workgroup scans' 4-byte workgroup variable,
/// which counts as 16 bytes toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn sort_rank_u32(key: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    return split_sort_destination(key, 32u, ctx);
}

/// Returns this lane's position when every lane's `key` is sorted in ascending
/// order of its low `bits` bits, keeping lanes with equal low bits in `ctx.index`
/// order. Use it in place of `sort_rank_u32` when keys are known to fit in fewer
/// bits; its cost grows with `bits`.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same `bits` on every lane, as a workgroup-uniform value such as a
///   constant, an override or a `workgroupUniformLoad` result. Shader creation
///   fails for a value WGSL can't prove uniform.
///
/// Bits of `key` at position `bits` and above are ignored: keys that differ only
/// there count as equal and keep `ctx.index` order. A `bits` of `0` returns
/// `ctx.index`; a `bits` above `32` sorts on all 32.
///
/// Inactive lanes still call it. Pass a key with every low bit set from them and
/// skip their writes; when they follow every active lane, they rank last.
///
/// Every lane gets a different position from `0` to `WORKGROUP_SIZE - 1`.
/// Results are not workgroup-uniform.
///
/// With `subgroups`, also uses the workgroup scans' 4-byte workgroup variable,
/// which counts as 16 bytes toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn sort_rank_bits_u32(key: u32, bits: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    // Shift amounts wrap at 32 in WGSL, so stop at the key's width.
    return split_sort_destination(key, min(bits, 32u), ctx);
}

// Returns, for this lane's `key`, the number of lanes with a smaller key as
// `start` and the number of lanes before this one with an equal key as `rank`.
// With `distinct_keys`, skips the equal keys and returns a `rank` of `0`.
//
// Each lane stores its key in the borrowed region, then reads every slot. Neither loop
// has an early exit or a barrier, so `distinct_keys` may differ between lanes and
// the release barrier stays in uniform control flow. The branch sits outside the
// loops so the distinct-keys loop does only one comparison per slot.
fn count_lanes_before(key: u32, distinct_keys: bool, ctx: WorkgroupContext) -> BucketRank {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return BucketRank(0u, 0u);
    }
    let result = count_lanes_before_scratch(key, distinct_keys, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn count_lanes_before_scratch(
    key: u32,
    distinct_keys: bool,
    ctx: WorkgroupContext,
    first: u32,
) -> BucketRank {
    let lane = ctx.index;
    scratch[first + lane] = key;
    workgroupBarrier();

    var smaller = 0u;
    var equal_before = 0u;
    if distinct_keys {
        // Count the smaller keys only.
        for(var other = 0u; other < WORKGROUP_SIZE; other++) {
            smaller += select(0u, 1u, scratch[first + other] < key);
        }
    } else {
        // Count the smaller keys, and the equal keys in lower lanes.
        for(var other = 0u; other < WORKGROUP_SIZE; other++) {
            let other_key = scratch[first + other];
            smaller += select(0u, 1u, other_key < key);
            equal_before += select(0u, 1u, other_key == key && other < lane);
        }
    }
    workgroupBarrier();
    return BucketRank(smaller, equal_before);
}

/// Returns this lane's position when every lane's `key` is sorted in ascending
/// order, keeping lanes with equal keys in `ctx.index` order. Gives the same
/// result as `sort_rank_u32`, at a cost that suits small workgroups. For large
/// workgroups use `sort_rank_u32`, or `sort_rank_bits_u32` for keys that fit in a
/// few bits; see the module introduction.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Pass `distinct_keys` as `true` only when no two lanes pass the same key; with
/// `true` and equal keys, the result is undefined. Pass the same value on every
/// lane.
///
/// Every lane gets a different position from `0` to `WORKGROUP_SIZE - 1`.
/// Results are not workgroup-uniform.
///
/// Inactive lanes still call it. Pass `4294967295u` from them and skip their
/// writes; when they follow every active lane, they rank last. With
/// `distinct_keys` as `true`, give them distinct keys above every active key
/// instead, such as `4294967295u - ctx.index`.
///
/// Compares `WORKGROUP_SIZE` keys per lane.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn count_sort_rank_u32(key: u32, distinct_keys: bool, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    let counted = count_lanes_before(key, distinct_keys, ctx);
    return counted.start + counted.rank;
}

/// Returns where this lane's `key` falls when the workgroup's keys are sorted,
/// with every distinct key as its own bucket and lanes with equal keys in
/// `ctx.index` order.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// The result's fields:
///
/// - `start` is the number of lanes with a smaller key.
/// - `rank` is the number of lanes before this one in `ctx.index` order with an
///   equal key.
/// - `start + rank` is the position `count_sort_rank_u32` returns with
///   `distinct_keys` as `false`.
///
/// Any `u32` key works. `bucket_rank` returns the same result for keys below its
/// bucket count, but pools larger keys
/// into one overflow bucket ranked in lane order. Here those keys stay apart: keys
/// `16` and `4294967295u` get different starts.
///
/// Inactive lanes still call it. Pass `4294967295u` from them and skip their
/// writes. They share a bucket with any active lane holding that key; when they
/// follow every active lane, they rank after it.
///
/// Results may differ between lanes and are not workgroup-uniform.
///
/// Compares `WORKGROUP_SIZE` keys per lane.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn count_bucket_rank_u32(key: u32, ctx: WorkgroupContext) -> BucketRank {
    require_workgroup_config();
    return count_lanes_before(key, false, ctx);
}

// Returns how many of the `length` sorted keys starting at `first` come before
// `value`: keys below it, plus equal keys when `after_equal` is true. A binary
// search with no barriers.
@if(unrestricted_pointer_parameters)
fn count_tile_before(
    keys: ptr<storage, array<u32>, read_write>,
    first: u32,
    length: u32,
    value: u32,
    after_equal: bool,
) -> u32 {
    var search = sorted_search_begin(first, first + length);
    while !sorted_search_done(search) {
        let key = (*keys)[sorted_search_probe(search)];
        search = sorted_search_step(search, key < value || (after_equal && key == value));
    }
    return sorted_search_result(search) - first;
}

/// Writes the `length` keys of `src` starting at `src_first` to `dst` starting at
/// `dst_first`, sorted in ascending order. Use it for rows longer than the
/// workgroup; for one key per lane, `sort_rank_u32` and `count_sort_rank_u32`
/// return each lane's position instead.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same pointers, offsets and `length` on every lane, with `length`
///   workgroup-uniform as the compiler sees it: a constant, an override, a
///   uniform-buffer value or a `workgroupUniformLoad` result. Shader creation
///   fails for a value WGSL can't prove uniform;
/// - pass `src` and `dst` pointing to different buffers;
/// - keep both segments inside their buffers, counted in `u32` elements:
///   `length <= arrayLength(src)` and `src_first <= arrayLength(src) - length`,
///   and the same for `dst` with `dst_first`;
/// - give each workgroup segments that no other invocation accesses during the
///   call.
///
/// Any `u32` keys work, including duplicates and `4294967295u`. A `length` of
/// `0` writes nothing. The order of equal keys is unobservable, since only
/// keys are sorted, and is not specified.
///
/// When it returns:
///
/// - `dst[dst_first]` to `dst[dst_first + length - 1u]` hold the sorted keys,
///   visible to every lane of the workgroup;
/// - the `src` segment holds the same keys in an unspecified order;
/// - words outside both segments are unchanged.
///
/// To count its cost, let $`r = \lceil \text{length} / \text{WORKGROUP\_SIZE} \rceil`$ be the number
/// of runs: consecutive groups of `WORKGROUP_SIZE` keys, the last one shorter.
///
/// - For each run, each lane reads at most one key of `src`, compares
///   `WORKGROUP_SIZE` keys in scratch, and writes at most one key.
/// - With one run, that write goes to `dst` and nothing more is read.
/// - With several runs, each lane then places the keys at its index in each
///   run. For each key it reads the key once, plus
///   `sorted_search_probe_count(m)` keys of every other run of `m` keys: that is
///   $`\lceil \log_2 m \rceil + 1`$. It then writes the key once to `dst`.
/// - It uses $`2r + 4`$ workgroup barriers and $`r + 3`$ storage barriers.
///
/// The work per key therefore grows with $`r`$. Measured on an Apple M1 Max:
///
/// - 64 lanes suited rows of up to about 1,000 keys;
/// - 128 lanes was faster from about 2,000 keys;
/// - a workgroup wider than the row wasted lanes: 128 lanes on rows of 64 keys
///   took 3.4 times as long as 64 lanes.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall and returns without accessing either
/// segment. Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
@if(unrestricted_pointer_parameters)
public fn sort_segment_u32(
    src: ptr<storage, array<u32>, read_write>,
    src_first: u32,
    dst: ptr<storage, array<u32>, read_write>,
    dst_first: u32,
    length: u32,
    ctx: WorkgroupContext,
) {
    require_workgroup_config();
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return;
    }
    let lane = ctx.index;
    let tiles = length / WORKGROUP_SIZE + select(0u, 1u, length % WORKGROUP_SIZE != 0u);

    // Make the caller's earlier writes to `src` visible before reading it.
    storageBarrier();

    // Sort each tile of `src` in place. Lanes past a tile's end rank last with
    // the largest key and write nothing. A single tile is already in its final
    // order, so it goes straight to `dst`.
    for(var tile = 0u; tile < tiles; tile++) {
        let base = tile * WORKGROUP_SIZE;
        let in_tile = lane < length - base;
        var key = 4294967295u;
        if in_tile {
            key = (*src)[src_first + base + lane];
        }
        let counted = count_lanes_before_scratch(key, false, ctx, first);
        // Every lane has read the tile before any lane overwrites it.
        storageBarrier();
        if in_tile {
            let position = counted.start + counted.rank;
            if tiles == 1u {
                (*dst)[dst_first + position] = key;
            } else {
                (*src)[src_first + base + position] = key;
            }
        }
    }
    scratch_release(first, ctx);
    storageBarrier();

    // Place each key at its position in its own sorted tile plus the number of
    // keys before it in every other tile. Equal keys in earlier tiles count as
    // before, so equal keys land in distinct slots in input-tile order.
    for(var tile = 0u; tile < select(tiles, 0u, tiles == 1u); tile++) {
        let base = tile * WORKGROUP_SIZE;
        if lane < length - base {
            let key = (*src)[src_first + base + lane];
            var destination = lane;
            for(var other = 0u; other < tiles; other++) {
                if other != tile {
                    let other_base = other * WORKGROUP_SIZE;
                    let other_length = min(WORKGROUP_SIZE, length - other_base);
                    destination += count_tile_before(
                            src,
                            src_first + other_base,
                            other_length,
                            key,
                            other < tile,
                        );
                }
            }
            (*dst)[dst_first + destination] = key;
        }
    }

    // Make `dst` visible to every lane.
    storageBarrier();
}
