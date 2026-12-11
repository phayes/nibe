// Generated from src/shaders/collections/search.wesl.j2. Do not edit.
//! Find values and insertion positions in sorted data with binary search.
//! You supply the keys; the module keeps track of which index to examine next.
//! This lets you search an array, a field in a record, or any other data you can
//! load by index.
//!
//! Each invocation runs its own search. When a whole workgroup needs the answer
//! to one query, `nibe_gpu::collectives::search` continues the same search state
//! with every invocation probing a different key in each round.
//!
//! ### Search an array
//!
//! Start with
//! [`sorted_search_begin(start, end)`](nibe_gpu::collections::search::sorted_search_begin),
//! where `start` is the first
//! index to search and `end` is one past the last. Keep the returned state in
//! a local variable. Until [`sorted_search_done`] returns `true`, get the next
//! index with [`sorted_search_probe`], load its key, and pass that key to a
//! step function. Always save the state returned by the step. Once the search
//! is finished, [`sorted_search_result`] gives the result index.
//!
//! This example checks whether a sorted buffer contains a value. It uses a
//! lower-bound search to find the first key greater than or equal to `value`,
//! then checks whether that key is an exact match.
//!
//! ```wesl
//! import nibe_gpu::collections::search::{
//!     sorted_search_begin,
//!     sorted_search_done,
//!     sorted_search_lower_step_u32,
//!     sorted_search_probe,
//!     sorted_search_result,
//! };
//!
//! @group(0) @binding(0) var<storage, read> keys: array<u32>;
//!
//! // Requires keys sorted from smallest to largest and
//! // start <= end <= arrayLength(&keys).
//! fn contains(value: u32, start: u32, end: u32) -> bool {
//!     var search = sorted_search_begin(start, end);
//!     while (!sorted_search_done(search)) {
//!         let at = sorted_search_probe(search);
//!         search = sorted_search_lower_step_u32(search, keys[at], value);
//!     }
//!     let at = sorted_search_result(search);
//!     if (at == end) {
//!         return false;
//!     }
//!     return keys[at] == value;
//! }
//! ```
//!
//! Every probe is in `[start, end)`. The result can also equal `end`, meaning
//! no key in the range qualifies. Check for that before loading a key at the
//! result index. An empty range (`start == end`) finishes without any probes
//! and returns `start`.
//!
//! The helpers perform no memory accesses or synchronization. Make all keys in
//! the range readable before starting, and keep them unchanged until the search
//! finishes. If another dispatch produces the keys, run it before the search
//! dispatch. Indices are in the range you supplied: a search beginning at index
//! `100` returns an index of at least `100`.
//!
//! ### Choose a lower or upper bound
//!
//! For keys sorted from smallest to largest, choose the step function according
//! to where you want equal keys to fall:
//!
//! - [`sorted_search_lower_step_u32`] finds the first key greater than or
//!   equal to the value. Its result is the insertion position before any equal
//!   keys.
//! - [`sorted_search_upper_step_u32`] finds the first key greater than the value.
//!   Its result is the insertion position after any equal keys.
//!
//! Use the same search value and the same kind of step throughout a search.
//! With floating-point keys, positive and negative zero compare equal, and
//! subnormal values may compare as zero.
//!
//! For the array `[1, 3, 3, 3, 7]`, searching the whole array for `3` gives a
//! lower bound of `1` and an upper bound of `4`. Searching for `4` gives `4`
//! for both bounds, because the value is absent. Searching for `0` gives `0`;
//! searching for `8` gives `5`, the end of the array.
//!
//! Use these bounds to answer common queries:
//!
//! - To test membership or find the first match, find the lower bound, check
//!   that it is less than `end`, and compare that key with the search value.
//! - To find all matches, run both searches over the same range. The matches
//!   occupy `[lower, upper)`, and their count is `upper - lower`. Equal bounds
//!   mean there are no matches.
//! - To find the last key less than or equal to a value, find the upper bound.
//!   If it is greater than `start`, subtract one. Otherwise, there is no such
//!   key in the range.
//!
//! ### Find the interval containing a value
//!
//! An upper bound is useful when sorted keys mark interval boundaries. The
//! choice of boundary determines how you use the result.
//!
//! For example, a compressed sparse row (CSR) structure stores each row's
//! entries consecutively. Its offsets array contains each row's starting entry
//! index, followed by the total entry count. To find the row containing an
//! entry, search the row starts for the first offset greater than the entry
//! index, then subtract one. Repeated offsets represent empty rows; the upper
//! bound skips them.
//!
//! ```wesl
//! import nibe_gpu::collections::search::{
//!     sorted_search_begin,
//!     sorted_search_done,
//!     sorted_search_probe,
//!     sorted_search_result,
//!     sorted_search_upper_step_u32,
//! };
//!
//! @group(0) @binding(0) var<storage, read> offsets: array<u32>;
//!
//! // Requires row_count > 0 and at least row_count + 1 offsets,
//! // sorted from smallest to largest with offsets[0] == 0.
//! // entry must be less than offsets[row_count], the total entry count.
//! fn row_of_entry(entry: u32, row_count: u32) -> u32 {
//!     var search = sorted_search_begin(0u, row_count);
//!     while (!sorted_search_done(search)) {
//!         let at = sorted_search_probe(search);
//!         search = sorted_search_upper_step_u32(search, offsets[at], entry);
//!     }
//!     return sorted_search_result(search) - 1u;
//! }
//! ```
//!
//! With offsets `[0, 2, 2, 5]`, row `0` holds entries `0` and `1`, row `1`
//! is empty, and row `2` holds entries `2` through `4`. For entry `2`, the
//! upper bound among the three row starts is `3`, so the function returns row
//! `2`. The final offset supplies the total entry count and is excluded from
//! the search. A valid entry always has a row start at or before it, making
//! the subtraction safe.
//!
//! For weighted sampling, the keys instead mark interval ends: store the
//! cumulative weight through each item. Given weights `[2, 0, 3]`, the keys
//! are `[2, 2, 5]`. Search for a pick in `[0, 5)` with an upper-bound step and
//! use the result directly as the item index. A pick of `2` selects item `2`,
//! skipping the zero-weight item. If floating-point rounding lets a pick reach
//! the total, the result is `end`; handle that before loading the item.
//!
//! ### Supply a custom comparison
//!
//! Use
//! [`sorted_search_step(search, before)`](nibe_gpu::collections::search::sorted_search_step)
//! for descending keys, keys with
//! multiple fields, or another ordering. Set `before` to `true` when the
//! probed key belongs before the boundary you want. Across the searched range,
//! this comparison must be `true` for an initial portion and `false` for the
//! rest. Either portion may be empty. The search returns the first `false`
//! index, or `end` if every comparison is `true`.
//!
//! For keys sorted from largest to smallest, replace the lower-bound step in
//! the first example with the following, and import [`sorted_search_step`]:
//!
//! ```wesl
//! search = sorted_search_step(search, keys[at] > value);
//! ```
//!
//! This finds the first key less than or equal to `value`. In `[9, 7, 7, 2]`,
//! searching for `7` returns index `1`. Use `keys[at] >= value` to find the
//! position after the equal keys instead, which is index `3`.
//!
//! The data must follow the ordering used by the comparison. Unsorted keys
//! still produce probes in `[start, end)` and a result in `[start, end]`, but
//! the result need not be a valid insertion position.
//!
//! ### Plan repeated searches
//!
//! The number of probes depends only on the range length.
//! [`sorted_search_probe_count(end - start)`](nibe_gpu::collections::search::sorted_search_probe_count)
//! gives the exact
//! count: zero for an empty range, otherwise
//! $`\lceil \log_2(end - start) \rceil + 1`$, up to a maximum of `33`.
//! For example, searching eight keys always takes four probes. You can replace
//! the `while` loop with a `for` loop that performs exactly that many steps.
//! Invocations searching equally long ranges take the same number of steps.
//!
//! When searching ascending keys for a sequence of non-decreasing values, you
//! can narrow each search by using the previous result as its `start`. Keep
//! the same `end` and use the same bound throughout, either lower or upper.
//! For example, after finding the lower bound of `3`, the next lower-bound
//! search for `7` can begin there because its result cannot be earlier.

// Provenance: original Nibe implementation of binary search.

/// State for a search over a range of key indices.
/// Create it with [`sorted_search_begin`], save the state returned by each
/// step, and read the completed result with [`sorted_search_result`]. Access
/// the state through these functions.
public struct SortedSearch {
    // Start of the remaining search window; the result when finished.
    base: u32,

    // Number of keys in the remaining window. Zero marks a finished search.
    size: u32,
}

/// Returns the initial state for searching key indices from `start` up to,
/// but not including, `end`.
///
/// Requires `start <= end`. An empty range is already finished and returns
/// `start` as its result.
///
@must_use public fn sorted_search_begin(start: u32, end: u32) -> SortedSearch {
    return SortedSearch(start, end - start);
}

/// Returns the exact number of probes needed to search `count` keys.
/// Pass `end - start` for a range created with [`sorted_search_begin`].
/// The count is `0` for an empty range, otherwise
/// $`\lceil \log_2 \text{count} \rceil + 1`$, and never exceeds `33`.
///
/// After this many steps, [`sorted_search_done`] is `true`, regardless of the
/// keys or comparison results.
///
@must_use public fn sorted_search_probe_count(count: u32) -> u32 {
    return select(33u - countLeadingZeros(count - 1u), 0u, count == 0u);
}

/// Returns `true` when `search` is finished and its result is ready to use.
///
@must_use public fn sorted_search_done(search: SortedSearch) -> bool {
    return search.size == 0u;
}

/// Returns the index of the key to load for the next step. The index is at
/// least the original `start` and less than the original `end`.
///
/// Requires
/// [`sorted_search_done(search)`](nibe_gpu::collections::search::sorted_search_done)
/// to be `false`.
///
@must_use public fn sorted_search_probe(search: SortedSearch) -> u32 {
    return search.base + search.size / 2u;
}

/// Returns the next search state after comparing the key at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe).
/// Pass `before = true` to place the boundary
/// after that key, or `false` to place it at or before that key.
///
/// Use this for custom comparisons, such as descending order or keys with
/// multiple fields. The comparison must be `true` for an initial part of the
/// range and `false` for the rest. The completed result is the first `false`
/// index, or `end` if every comparison is `true`.
///
/// Requires
/// [`sorted_search_done(search)`](nibe_gpu::collections::search::sorted_search_done)
/// to be `false`.
///
@must_use public fn sorted_search_step(search: SortedSearch, before: bool) -> SortedSearch {
    let half = search.size / 2u;
    if search.size > 1u {
        // Move the window right if the boundary is after the probe.
        // Both choices keep `size - half` keys, giving a fixed probe count.
        return SortedSearch(select(search.base, search.base + half, before), search.size - half);
    }
    // With one key left, the comparison chooses its index or the next index.
    return SortedSearch(select(search.base, search.base + 1u, before), 0u);
}

/// Returns the insertion index after the search finishes.
/// The index is between the original `start` and `end`, inclusive. If it is
/// `end`, no key qualifies; do not use that index to load a key.
///
/// To find the last key less than or equal to `value`, use an upper-bound
/// search. If its result is greater than `start`, subtract one to get that
/// key's index. Otherwise, no such key exists in the range.
///
/// Requires
/// [`sorted_search_done(search)`](nibe_gpu::collections::search::sorted_search_done)
/// to be `true`.
///
@must_use public fn sorted_search_result(search: SortedSearch) -> u32 {
    return search.base;
}

/// Returns the next state of a search for the first key greater than or equal
/// to `value`. Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// @family sorted_search_lower_step
/// @variant type=u32
@must_use
public fn sorted_search_lower_step_u32(search: SortedSearch, key: u32, value: u32) -> SortedSearch {
    return sorted_search_step(search, key < value);
}

/// Returns the next state of a search for the first key greater than `value`.
/// Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// @family sorted_search_upper_step
/// @variant type=u32
@must_use
public fn sorted_search_upper_step_u32(search: SortedSearch, key: u32, value: u32) -> SortedSearch {
    return sorted_search_step(search, key <= value);
}

/// Returns the next state of a search for the first key greater than or equal
/// to `value`. Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// @family sorted_search_lower_step
/// @variant type=i32
@must_use
public fn sorted_search_lower_step_i32(search: SortedSearch, key: i32, value: i32) -> SortedSearch {
    return sorted_search_step(search, key < value);
}

/// Returns the next state of a search for the first key greater than `value`.
/// Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// @family sorted_search_upper_step
/// @variant type=i32
@must_use
public fn sorted_search_upper_step_i32(search: SortedSearch, key: i32, value: i32) -> SortedSearch {
    return sorted_search_step(search, key <= value);
}

/// Returns the next state of a search for the first key greater than or equal
/// to `value`. Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// Positive and negative zero compare equal. Very small (subnormal) keys
/// or search values may be treated as zero in comparisons.
///
/// Do not pass NaN (not-a-number) as a key or as `value`. If either is NaN,
/// probes still stay in `[start, end)` and take the same number of steps.
/// The result stays in `[start, end]` and may be an invalid insertion position.
///
/// @family sorted_search_lower_step
/// @variant type=f32
@must_use
public fn sorted_search_lower_step_f32(search: SortedSearch, key: f32, value: f32) -> SortedSearch {
    return sorted_search_step(search, key < value);
}

/// Returns the next state of a search for the first key greater than `value`.
/// Pass the key loaded at
/// [`sorted_search_probe(search)`](nibe_gpu::collections::search::sorted_search_probe)
/// as `key`.
/// The completed search returns `end` if no key qualifies.
///
/// Requires an unfinished search and keys sorted from smallest to largest,
/// with duplicates allowed. Use the same `value` throughout the search.
///
/// Positive and negative zero compare equal. Very small (subnormal) keys
/// or search values may be treated as zero in comparisons.
///
/// Do not pass NaN (not-a-number) as a key or as `value`. If either is NaN,
/// probes still stay in `[start, end)` and take the same number of steps.
/// The result stays in `[start, end]` and may be an invalid insertion position.
///
/// @family sorted_search_upper_step
/// @variant type=f32
@must_use
public fn sorted_search_upper_step_f32(search: SortedSearch, key: f32, value: f32) -> SortedSearch {
    return sorted_search_step(search, key <= value);
}
