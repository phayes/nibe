// Generated from src/shaders/collectives/search.wesl.j2. Do not edit.
//! Workgroup collectives that search sorted data together for one shared
//! value: every invocation (lane) of a workgroup loads a different key in each
//! round, and all lanes receive the same insertion position.
//!
//! The functions continue a
//! [`SortedSearch`](nibe_gpu::collections::search::SortedSearch) from
//! `nibe_gpu::collections::search`. Start it with
//! [`sorted_search_begin(start, end)`](nibe_gpu::collections::search::sorted_search_begin),
//! loop until
//! [`sorted_search_done`](nibe_gpu::collections::search::sorted_search_done)
//! returns `true`, and read the index with
//! [`sorted_search_result`](nibe_gpu::collections::search::sorted_search_result),
//! exactly as for a search by one lane. In each round, get this lane's index
//! with [`workgroup_search_probe`], load its key, and pass the key to a
//! workgroup step function. Always save the state that the step returns.
//!
//! This example finds where `value` belongs in a sorted segment of a storage
//! buffer and writes the position once:
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::collections::search::{
//!     sorted_search_begin,
//!     sorted_search_done,
//!     sorted_search_result,
//! };
//! import nibe_gpu::collectives::search::{
//!     workgroup_search_lower_step_u32,
//!     workgroup_search_probe,
//! };
//!
//! struct Query {
//!     start: u32,
//!     end: u32,
//!     value: u32,
//! }
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//! @group(0) @binding(1) var<uniform> query: Query;
//! @group(0) @binding(2) var<storage, read_write> position: u32;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn main(ctx: WorkgroupContext) {
//!     // `query` is a uniform buffer, so every lane sees the same range and the
//!     // loop below is workgroup-uniform.
//!     var search = sorted_search_begin(query.start, query.end);
//!     while (!sorted_search_done(search)) {
//!         let at = workgroup_search_probe(search, ctx);
//!         search = workgroup_search_lower_step_u32(search, keys[at], query.value, ctx);
//!     }
//!     if ctx.index == 0u {
//!         position = sorted_search_result(search);
//!     }
//! }
//! ```
//!
//! ### Results and probes
//!
//! The lower and upper bounds, the custom comparison of [`workgroup_search_step`],
//! and the result range all follow `nibe_gpu::collections::search`. The result
//! is in `[start, end]`, and `end` means no key qualifies. Every probe is in
//! `[start, end)`, so every lane can load its key without a bounds check. Lanes
//! without a key of their own in a round probe a key another lane also loads,
//! and their comparison is ignored.
//!
//! The search state, and so the result, is workgroup-uniform: it can control a
//! branch or loop that contains more collectives, such as the search loop itself.
//!
//! ### Choose between a workgroup search and a search per lane
//!
//! A workgroup search answers one query for the whole workgroup. Each round
//! splits the remaining range at `WORKGROUP_SIZE` evenly spaced keys, one per
//! lane, and keeps the part between the last key that comes before the boundary
//! and the first that does not. A range of $`n`$ keys takes at most
//! $`\lceil \log_{W+1}(n + 1) \rceil`$ rounds, where $`W`$ is `WORKGROUP_SIZE`.
//! For example, 128 lanes search a million keys in at most three rounds, where
//! a binary search takes 21 probes. The exact number of rounds can depend on
//! the keys.
//!
//! A workgroup search reduces the wait for dependent loads. While the range is
//! wider than the workgroup, every lane loads a key in each round, from
//! addresses spread across the range, so the workgroup loads about
//! `WORKGROUP_SIZE` keys per round. Each round also costs a workgroup
//! reduction, with its scratch acquisition and several barriers. In exchange,
//! the result needs only a few rounds of dependent loads. This suits large
//! ranges in storage buffers, where each dependent load
//! waits on memory, or a workgroup that needs the result anyway. It has not been
//! benchmarked against a search by one lane followed by a broadcast.
//!
//! When each lane has its own value to search for, give each lane its own
//! search with `nibe_gpu::collections::search` instead. That search uses no
//! barriers and takes $`\lceil \log_2 n \rceil + 1`$ probes per lane.
//!
//! ### Caller duties
//!
//! - Every lane must call each function, in workgroup-uniform control flow and in
//!   the same order, passing its entry point's `ctx`.
//! - Pass `start` and `end` to
//!   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
//!   as values that are workgroup-uniform as the compiler sees them: constants,
//!   overrides, uniform-buffer values or `workgroupUniformLoad` results. Shader
//!   creation fails for values WGSL can't prove uniform. Naga does not check
//!   this, but other compilers such as Tint do.
//! - Use only the workgroup step functions on the search state, with the same
//!   `value` on every lane throughout the search.
//! - Make every key in the range readable to every lane before starting, and
//!   keep the keys unchanged until the search finishes.

// Provenance: original Nibe implementation of k-ary search.
//
// Each round places `pivots = min(size, WORKGROUP_SIZE)` probes in the window
// `[base, base + size)`. The `size - pivots` other indices fall into the
// `pivots + 1` gaps around the probes: every gap holds `gap` indices, and the
// first `longer` gaps hold one more. Lane `i` probes the index after gap `i`.
// If `count` lanes report `before`, the boundary lies in gap `count`, which
// becomes the next window. A window no wider than the workgroup has empty gaps,
// so it finishes in one round. Every product below stays within `size`.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::collections::search::SortedSearch;
import nibe_gpu::collectives::vote::count_true;

// Where one round's probes sit in a window of `size` keys: the number of
// probes, the length of every gap around them, and how many of the first gaps
// hold one more key.
struct RoundLayout {
    pivots: u32,
    gap: u32,
    longer: u32,
}

// Returns the round layout for an unfinished `search`, shared by the probe and
// the step so that they agree on every probe position.
fn round_layout(search: SortedSearch) -> RoundLayout {
    let pivots = min(search.size, WORKGROUP_SIZE);
    let others = search.size - pivots;
    return RoundLayout(pivots, others / (pivots + 1u), others % (pivots + 1u));
}

/// Returns the index of the key this lane loads for the next round of a
/// workgroup search. The index is at least the original `start` and less than
/// the original `end`.
/// Invocation-local; compute stage only.
///
/// Requires
/// [`sorted_search_done(search)`](nibe_gpu::collections::search::sorted_search_done)
/// to be `false`. Pass the same `search`
/// on every lane and the entry point's `WorkgroupContext` as `ctx`.
///
/// Let $`n`$ be the number of keys left in the range. The first
/// $`p = \min(n, \text{WORKGROUP\_SIZE})`$ lanes receive distinct indices,
/// increasing in `ctx.index` order. They split the other $`n - p`$ keys into
/// $`p + 1`$ runs: before the first probe, between probes, and after the last.
/// The runs differ in length by at most one, and the longer runs come first.
/// For example, 8 lanes searching indices `100` to `129` receive `103`, `107`,
/// `111`, `115`, `118`, `121`, `124` and `127`.
///
/// When the range has fewer keys than the workgroup has lanes, each key is
/// probed once in order, and lanes from `ctx.index` equal to the key count
/// onward receive the last key's index.
///
@must_use public fn workgroup_search_probe(search: SortedSearch, ctx: WorkgroupContext) -> u32 {
    let round = round_layout(search);
    // Lanes without a pivot of their own reuse the last one.
    let pivot = min(ctx.index, round.pivots - 1u);
    // Skip gaps `0` to `pivot` and the `pivot` probes before this one.
    return search.base + (pivot + 1u) * round.gap + min(pivot + 1u, round.longer) + pivot;
}

/// Returns the next state of a workgroup search after every lane compares the
/// key at its
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe).
/// Pass `before = true` to place the boundary after that key, or `false` to
/// place it at or before that key.
/// Workgroup collective; compute stage only.
///
/// Use this for custom comparisons, such as descending order or keys with
/// multiple fields. Across the searched range, the comparison must be `true` for
/// an initial part and `false` for the rest. The completed result is the first
/// `false` index, or `end` if every comparison is `true`. If the keys don't
/// follow the comparison, probes and the result still stay in range, but the
/// result need not be a valid insertion position.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn workgroup_search_step(
    search: SortedSearch,
    before: bool,
    ctx: WorkgroupContext,
) -> SortedSearch {
    require_workgroup_config();
    let round = round_layout(search);
    // The pivots before the boundary are exactly the first `count` lanes' pivots.
    let count = count_true(before && ctx.index < round.pivots, ctx);
    // Keep gap `count`: past `count` gaps and `count` pivots.
    return SortedSearch(
            search.base + count * round.gap + min(count, round.longer) + count,
            round.gap + select(0u, 1u, count < round.longer),
        );
}

/// Returns the next state of a workgroup search for the first key greater than
/// or equal to `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_lower_step
/// @variant type=u32
public fn workgroup_search_lower_step_u32(
    search: SortedSearch,
    key: u32,
    value: u32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key < value, ctx);
}

/// Returns the next state of a workgroup search for the first key greater than
/// `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_upper_step
/// @variant type=u32
public fn workgroup_search_upper_step_u32(
    search: SortedSearch,
    key: u32,
    value: u32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key <= value, ctx);
}

/// Returns the next state of a workgroup search for the first key greater than
/// or equal to `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_lower_step
/// @variant type=i32
public fn workgroup_search_lower_step_i32(
    search: SortedSearch,
    key: i32,
    value: i32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key < value, ctx);
}

/// Returns the next state of a workgroup search for the first key greater than
/// `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_upper_step
/// @variant type=i32
public fn workgroup_search_upper_step_i32(
    search: SortedSearch,
    key: i32,
    value: i32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key <= value, ctx);
}

/// Returns the next state of a workgroup search for the first key greater than
/// or equal to `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// Positive and negative zero compare equal. Very small (subnormal) keys
/// or search values may be treated as zero in comparisons.
///
/// Do not pass NaN (not-a-number) as a key or as `value`. If either is NaN,
/// probes and the result still stay in range, but the result is not a reliable
/// insertion position.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_lower_step
/// @variant type=f32
public fn workgroup_search_lower_step_f32(
    search: SortedSearch,
    key: f32,
    value: f32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key < value, ctx);
}

/// Returns the next state of a workgroup search for the first key greater than
/// `value`. Pass the key loaded at
/// [`workgroup_search_probe(search, ctx)`](nibe_gpu::collectives::search::workgroup_search_probe)
/// as `key`. The completed search returns `end` if no key qualifies.
/// Workgroup collective; compute stage only.
///
/// Requires keys sorted from smallest to largest, with duplicates allowed, and
/// the same `value` on every lane throughout the search.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive size);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass the same, workgroup-uniform `search` on every lane, started by
///   [`sorted_search_begin`](nibe_gpu::collections::search::sorted_search_begin)
///   and continued only by workgroup step functions, and not yet finished.
///
/// Positive and negative zero compare equal. Very small (subnormal) keys
/// or search values may be treated as zero in comparisons.
///
/// Do not pass NaN (not-a-number) as a key or as `value`. If either is NaN,
/// probes and the result still stay in range, but the result is not a reliable
/// insertion position.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// contains more collectives. Each call narrows the range, so a search loop
/// always ends, even if scratch runs out.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Probes stay in range, but discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @family workgroup_search_upper_step
/// @variant type=f32
public fn workgroup_search_upper_step_f32(
    search: SortedSearch,
    key: f32,
    value: f32,
    ctx: WorkgroupContext,
) -> SortedSearch {
    return workgroup_search_step(search, key <= value, ctx);
}
