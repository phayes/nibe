// Generated from src/shaders/graphs/csr.wesl.j2. Do not edit.
//! Assemble compressed sparse rows (CSR) from weighted directed pairs.
//! Each distinct pair gets one entry, including self-loops and pairs
//! whose weights sum to zero. Columns increase strictly within each row.
//!
//! ### Dispatch sequence
//!
//! 1. Store `capacity` row IDs followed by `capacity` column IDs in
//!    `keys`. Keep the weights in a separate array in the same input
//!    order. For each live pair in a graph both IDs are below `rows`.
//!    For a rectangular matrix only the row ID has this bound.
//! 2. Run every [SortPlan](../tutorial/sort.md) dispatch with
//!    [`nibe_gpu::device::sort::radix_sort_indices`]. Generate indices
//!    starting at word zero. List the primary row key at offset zero
//!    and the column key at offset `capacity`, using all significant
//!    bits of each. The stable passes sort columns first, then rows.
//! 3. Bind the sorted indices read-only as `order`. Run every
//!    [ReduceByKeyPlan](../tutorial/by_key.md) dispatch with
//!    [`nibe_gpu::device::by_key::reduce_by_key_indexed_u32`], two key
//!    columns, indexed input and sum. Use the same capacity and live
//!    count for both plans. Keep the original keys and weights in place.
//!    Follow each plan's storage and scratch requirements.
//! 4. Bind the reduction workspace read-only and reuse the last reduction
//!    uniform. This example packs the three arrays consecutively.
//!    It uses only `id.x`. Dispatch [`assemble_csr`] on a one-dimensional
//!    grid of `(ceil(max(rows + 1, capacity) / 64), 1, 1)` workgroups.
//!
//! ```wesl
//! import nibe_gpu::device::by_key::ReduceByKeyStep;
//! import nibe_gpu::graphs::csr::{CsrLayout, assemble_csr};
//!
//! @group(0) @binding(0) var<uniform> step: ReduceByKeyStep;
//! @group(0) @binding(1) var<uniform> rows: u32;
//! @group(0) @binding(2) var<storage, read> data: array<u32>;
//! @group(0) @binding(3) var<storage, read_write> csr: array<u32>;
//!
//! @compute @workgroup_size(64)
//! fn finish(@builtin(global_invocation_id) id: vec3u) {
//!     let columns = rows + 1u;
//!     let dest = CsrLayout(rows, 0u, columns, columns + step.runs.capacity);
//!     assemble_csr(step, &data, dest, &csr, id.x);
//! }
//! ```

import nibe_gpu::device::by_key::ReduceByKeyStep;
import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_lower_step_u32,
    sorted_search_probe,
    sorted_search_result
};

/// Locations in one output buffer, measured in `u32` words.
public struct CsrLayout {
    /// Number of rows, including empty rows.
    rows: u32,
    /// Start of `rows + 1` offsets relative to each entry array.
    offsets: u32,
    /// Start of the column IDs, one word per distinct pair.
    columns: u32,
    /// Start of the summed weights, one word per distinct pair.
    weights: u32,
}

/// Writes row offset `i` and entry `i` when each exists. The final offset
/// equals the distinct pair count. Empty rows have equal adjacent offsets.
/// Pass adjacent offsets and either entry array's start to
/// [`nibe_gpu::collections::csr::csr_row_from_offsets`] to address that row.
///
/// Compute only. After the module's sort and reduction dispatches, pass
/// their final reduction `step` and completed read-only `data` unchanged.
/// Word zero gives the entry count. The two unique key columns start at
/// `step.runs.unique` with stride `step.runs.capacity`. Each weight is
/// the first word of a result pair at `step.results`. Unsigned sums
/// wrap modulo 2^32. Signed and floating sums from the corresponding
/// indexed reductions can also be copied as bits with their own rounding
/// and overflow rules.
///
/// Every live row ID must be below `dest.rows`. Use a separate read-write
/// storage array `csr`. Both buffers have four-byte alignment and stride.
/// Reserve `dest.rows + 1` words for offsets and `step.runs.capacity` words
/// each for columns and weights. Keep all three regions disjoint, including
/// their unused tails, with exclusive ends fitting the binding and `u32`.
/// Unused words stay unchanged.
///
/// The entry count clamps to capacity to bound accesses if assembly is
/// already queued when reduction fails. This does not validate the table.
/// Discard the entire pipeline's output on any scratch exhaustion. Size
/// the two entry arrays to just the live count only if the reduction
/// succeeded and that count is known before dispatch.
///
/// Call once per index in `[0, max(dest.rows + 1, count))` with the same
/// layout. Higher indices are harmless. Read the output in a later
/// dispatch. Requires `unrestricted_pointer_parameters`.
public fn assemble_csr(
    step: ReduceByKeyStep,
    data: ptr<storage, array<u32>, read>,
    dest: CsrLayout,
    csr: ptr<storage, array<u32>, read_write>,
    i: u32,
) {
    let count = min((*data)[0], step.runs.capacity);
    let first = step.runs.unique;
    if i <= dest.rows {
        var search = sorted_search_begin(0u, count);
        while !sorted_search_done(search) {
            let row = (*data)[first + sorted_search_probe(search)];
            search = sorted_search_lower_step_u32(search, row, i);
        }
        (*csr)[dest.offsets + i] = sorted_search_result(search);
    }
    if i < count {
        (*csr)[dest.columns + i] = (*data)[first + step.runs.capacity + i];
        (*csr)[dest.weights + i] = (*data)[step.results + 2u * i];
    }
}
