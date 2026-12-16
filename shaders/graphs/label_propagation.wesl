// Generated from src/shaders/graphs/label_propagation.wesl.j2. Do not edit.
//! Run one synchronous round of weighted label propagation under a common
//! part weight cap. A node's label is its part ID. Score a part by the
//! sum of outgoing edge weights to its members, ignoring self-loops.
//! Gain is the destination score minus the current score. Stay unless
//! gain is positive. Among equal positive gains choose the lowest part ID.
//!
//! ### Dispatch sequence
//!
//! For `n` nodes and `p` parts, keep the verified CSR, old labels and node
//! weights immutable. The exact sum of the initial node weights in each
//! part must fit in `u32` and be at most `cap`. An overflowing `atomicAdd`
//! wraps modulo 2^32 and would overstate the free space.
//! Skip empty graphs. Use separate storage bindings with four-byte alignment
//! and stride for scalar arrays. Exclusive ends must fit in `u32` and their
//! bindings. Both kernels require `unrestricted_pointer_parameters`.
//!
//! 1. Clear `loads` to zero. Dispatch [proposal](propose_labels) once per
//!    node. This also totals the initial weights and copies the old labels.
//! 2. Bind the keys read-only and run every dispatch of
//!    [SortPlan](../tutorial/sort.md) with
//!    [radix_sort_indices](nibe_gpu::device::sort::radix_sort_indices).
//!    Generate indices at offset zero for capacity and count `n`. Use
//!    primary key offset zero (part) and secondary offset `n` (complement
//!    of gain), both 32 bits. Stability breaks ties by ascending node ID.
//!    Follow the plan's workspace and scratch requirements. Require a
//!    successful sort before admission.
//! 3. Bind the sorted indices and initial loads read-only. Dispatch
//!    [admission](admit_labels) once per sorted position. Read `next` after
//!    dispatch completion. Swap old and new label bindings to repeat.
//!
//! Gains assume all other labels stay fixed. Simultaneous moves need not
//! improve the cut. Repeated rounds can oscillate, for example when two
//! adjacent nodes keep swapping their labels.
//!
//! For example, use separate compute entry points with `ceil(n / 64)`
//! groups of 64 and pass `global_invocation_id.x` as `i`.
//!
//! ```wesl
//! // Before sorting.
//! propose_labels(n, starts, &csr, &labels, &weights, &table, &loads, &keys, &next, i);
//! // After sorting, with read-only views of the preceding outputs.
//! admit_labels(n, cap, &weights, &initial, &sorted_keys, &order, &next, i);
//! ```

import nibe_gpu::collections::csr::csr_row_from_offsets;
import nibe_gpu::collections::hash_probe::{probe_first, probe_next};

/// Writes node `i`'s destination and complemented gain at `keys[i]` and
/// `keys[n + i]`. A staying node uses its own part and zero gain.
/// Copies `labels[i]` to `next[i]` and adds `weights[i]` to its old part's
/// load. Compute only, once per node as above. Extra indices do nothing.
///
/// Pass the word offsets of the CSR offsets, columns and edge weights in
/// `starts.xyz`. The `n + 1` offsets start at zero and never decrease.
/// The last offset `m` counts both columns and edge weights. Columns are
/// below `n`. Each row's score for each part must fit in `u32`.
///
/// Supply `n` labels below `p`, `n` node weights, `p` zeroed atomic loads,
/// `2 * n` key words and `n` output labels. Reserve `2 * m` temporary
/// `vec2u` entries in `table` with eight-byte alignment and stride.
/// For `m == 0`, bind at least one unused `vec2u` instead.
/// Each invocation owns its row's region. No initialization is needed.
/// Linear probing can take quadratic time in the row length on collisions.
public fn propose_labels(
    n: u32,
    starts: vec3u,
    csr: ptr<storage, array<u32>, read>,
    labels: ptr<storage, array<u32>, read>,
    weights: ptr<storage, array<u32>, read>,
    table: ptr<storage, array<vec2u>, read_write>,
    loads: ptr<storage, array<atomic<u32>>, read_write>,
    keys: ptr<storage, array<u32>, read_write>,
    next: ptr<storage, array<u32>, read_write>,
    i: u32,
) {
    if i >= n {
        return;
    }
    let old = (*labels)[i];
    (*next)[i] = old;
    atomicAdd(&(*loads)[old], (*weights)[i]);

    let base = starts.x + i;
    let row = csr_row_from_offsets(0u, vec2u((*csr)[base], (*csr)[base + 1u]));
    let first = 2u * row.start;
    var capacity = 1u;
    while capacity < row.end - row.start {
        capacity *= 2u;
    }
    if row.start < row.end {
        for(var j = 0u; j < capacity; j++) {
            (*table)[first + j] = vec2u(0xffffffffu, 0u);
        }
    }

    // A new part always has a free slot since capacity covers every edge.
    var current = 0u;
    var best = 0u;
    var dest = old;
    for(var e = row.start; e < row.end; e++) {
        let node = (*csr)[starts.y + e];
        if node == i {
            continue;
        }
        let part = (*labels)[node];
        var slot = probe_first(part, capacity);
        loop {
            let entry = (*table)[first + slot];
            if entry.x == 0xffffffffu || entry.x == part {
                let score = entry.y + (*csr)[starts.z + e];
                (*table)[first + slot] = vec2u(part, score);
                if part == old {
                    current = score;
                }
                if score > best || (score == best && part < dest) {
                    best = score;
                    dest = part;
                }
                break;
            }
            slot = probe_next(slot, capacity);
        }
    }
    (*keys)[i] = select(old, dest, best > current);
    (*keys)[n + i] = ~(best - current);
}

/// Moves the longest fitting prefix of proposals for each destination.
/// Only the first position of each part walks its run. Stop at the first
/// overweight node even if later nodes would fit. Staying nodes sort last
/// and consume no space. Departures never increase this round's budget.
///
/// Admission needs only sorted proposals with their node weights and
/// initial part budgets. It reads no edges. The run leader may examine
/// up to `n` proposals serially. A segmented prefix sum that wraps in
/// `u32` could make an overweight prefix appear to fit again.
///
/// Compute only. Call once per sorted position `i` with the same `n`,
/// node weights, `2 * n` proposal keys, `p` initial loads, sorted permutation
/// `order` of `n` nodes and initialized `next` from the module sequence.
/// Extra indices do nothing. Each node has at most one writer.
public fn admit_labels(
    n: u32,
    cap: u32,
    weights: ptr<storage, array<u32>, read>,
    initial: ptr<storage, array<u32>, read>,
    keys: ptr<storage, array<u32>, read>,
    order: ptr<storage, array<u32>, read>,
    next: ptr<storage, array<u32>, read_write>,
    i: u32,
) {
    if i >= n {
        return;
    }
    let part = (*keys)[(*order)[i]];
    if i > 0u && (*keys)[(*order)[i - 1u]] == part {
        return;
    }
    var remaining = cap - (*initial)[part];
    for(var j = i; j < n; j++) {
        let node = (*order)[j];
        if (*keys)[node] != part || (*keys)[n + node] == 0xffffffffu {
            break;
        }
        let weight = (*weights)[node];
        if weight > remaining {
            break;
        }
        remaining -= weight;
        (*next)[node] = part;
    }
}
