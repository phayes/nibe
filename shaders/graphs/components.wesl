// Generated from src/shaders/graphs/components.wesl.j2. Do not edit.
//! Label each node of an undirected graph with the smallest node index
//! in its connected component. Isolated nodes keep their own indices.
//!
//! Use the completed [CSR layout](nibe_gpu::graphs::csr::CsrLayout) from
//! [assembly](nibe_gpu::graphs::csr::assemble_csr). Include both directions
//! of each edge. Self-loops are allowed. Weights are ignored, so even a
//! zero-weight entry connects its endpoints.
//!
//! ### Dispatch sequence
//!
//! For `n = graph.rows`, allocate separate storage arrays `labels` and
//! `hooks` of `n` words each and a one-word storage array `changed` of `atomic<u32>`.
//! Use four-byte alignment and stride throughout. Keep all bindings disjoint
//! from one another and the read-only CSR. Skip all work for an empty graph.
//!
//! Run each step as a separate compute dispatch with one invocation per
//! node `i` in `[0, n)`. For example, dispatch `ceil(n / 64)` groups of 64
//! along X and pass `global_invocation_id.x`. Extra invocations do nothing.
//! These calls belong in three different entry points and require
//! `unrestricted_pointer_parameters`.
//!
//! ```wesl
//! // Once, before the first round.
//! component_init(graph.rows, &labels, i);
//! // First dispatch of each round.
//! component_hook(graph, &csr, &labels_in, &hooks, i);
//! // Second dispatch of each round.
//! component_jump(graph.rows, &hooks_in, &labels, &changed, i);
//! ```
//!
//! Bind `labels_in` and `hooks_in` as read-only views of the respective
//! outputs from the preceding dispatch. Preserve `labels` between rounds.
//! Dispatch boundaries make writes visible across workgroups. The flag
//! alone provides no ordering.
//!
//! ### When to stop
//!
//! Clear `changed` to zero before a batch of one or more rounds. Read it
//! after the last jump completes. Zero means the labels are final. One
//! means some label decreased during the batch, even if later rounds were
//! stable. Clear and repeat to confirm convergence.
//!
//! Alternatively, run `n - 1` rounds for a nonempty graph without readback.
//! Labels only decrease and stay within their component. Each round
//! spreads the component minimum at least one edge farther, so this bound
//! suffices even on a path. A smaller budget can leave partial labels.
//!
//! With batches of `k` rounds, stop after a completely stable batch or
//! at `n - 1` total rounds, whichever comes first. Shorten the last batch
//! to fit that limit and skip its readback when the limit is reached.
//! Larger batches can save readbacks at the cost of extra stable rounds.
//!
//! For 257 nodes, the fixed schedule takes 256 rounds and no flag reads.
//! These are operation counts for the batched schedule, independent of
//! GPU timing. Each pair gives total rounds and flag reads.
//!
//! | Graph | Changing rounds | `k = 1` | `k = 4` |
//! | --- | ---: | ---: | ---: |
//! | Star with hub 256 | 2 | 3 / 3 | 8 / 2 |
//! | Path `0, 1, ..., 256` | 8 | 9 / 9 | 12 / 3 |
//! | Path `0, 256, ..., 1` | 256 | 256 / 255 | 256 / 63 |
//!
//! For example, the first four rounds on the star leave the flag set.
//! The next four leave it clear. On the descending path, zero advances
//! only one edge per round, so neither batch size saves any rounds.

import nibe_gpu::graphs::csr::CsrLayout;
import nibe_gpu::collections::csr::csr_row_from_offsets;

/// Sets `labels[i]` to `i` for `i < n`. Run once per node before
/// [hooking](component_hook) with the module's dispatch and storage layout.
public fn component_init(n: u32, labels: ptr<storage, array<u32>, read_write>, i: u32) {
    if i < n {
        (*labels)[i] = i;
    }
}

/// Writes the smallest current label among node `i` and its neighbours
/// to `hooks[i]`. Run once per node after [initialization](component_init)
/// or the previous [jump](component_jump) using the module's dispatch layout.
///
/// In `csr`, the `graph.rows + 1` offsets at `graph.offsets` start at zero
/// and never decrease. The last counts the entries at `graph.columns`.
/// Both exclusive ends must fit in `u32` and the binding. Each column must
/// be below `graph.rows`. Keep this symmetric adjacency fixed across rounds.
public fn component_hook(
    graph: CsrLayout,
    csr: ptr<storage, array<u32>, read>,
    labels: ptr<storage, array<u32>, read>,
    hooks: ptr<storage, array<u32>, read_write>,
    i: u32,
) {
    if i >= graph.rows {
        return;
    }
    let base = graph.offsets + i;
    let row = csr_row_from_offsets(graph.columns, vec2u((*csr)[base], (*csr)[base + 1u]));
    var best = (*labels)[i];
    for(var e = row.start; e < row.end; e++) {
        best = min(best, (*labels)[(*csr)[e]]);
    }
    (*hooks)[i] = best;
}

/// Replaces `labels[i]` with `hooks[hooks[i]]`. Run once per node after
/// [hooking](component_hook) with the same `n` and storage as above.
/// Each invocation owns its label and atomically sets bit zero of the
/// shared `changed` flag if that label decreases. Stable nodes leave it alone.
public fn component_jump(
    n: u32,
    hooks: ptr<storage, array<u32>, read>,
    labels: ptr<storage, array<u32>, read_write>,
    changed: ptr<storage, array<atomic<u32>>, read_write>,
    i: u32,
) {
    if i >= n {
        return;
    }
    let next = (*hooks)[(*hooks)[i]];
    if next < (*labels)[i] {
        (*labels)[i] = next;
        atomicOr(&(*changed)[0], 1u);
    }
}
