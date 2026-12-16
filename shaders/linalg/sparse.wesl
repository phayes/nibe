// Generated from src/shaders/linalg/sparse.wesl.j2. Do not edit.
//! Multiply a sparse matrix by a dense column vector. Use [`csr_matvec`]
//! directly after [`nibe_gpu::graphs::csr::assemble_csr`] with floating-point
//! weights. For [`block_csr_matvec`], supply the same row and column
//! structure in blocks and pack a dense rectangle in place of each weight.
//!
//! To do your own loads, combine [`nibe_gpu::collections::csr::csr_row_from_offsets`]
//! with [`block_csr_matvec_offsets`]. Neither needs storage pointers.
//!
//! ### Storage and execution for the two products
//!
//! Use three separate storage buffers with four-byte alignment and stride.
//! Bind at least one dummy word for an otherwise empty buffer. Buffer
//! base offsets count `u32` words. Store each matrix coefficient and vector
//! element as the bits of one `f32`. Keep `matrix` and `x` read-only
//! throughout the dispatch. No part of `y` may overlap either input.
//!
//! In `matrix`, store `csr.rows + 1` nondecreasing offsets starting at
//! `csr.offsets`. They start at zero and end at the entry count. Store
//! that many zero-based column IDs at `csr.columns` and the corresponding
//! weights at `csr.weights`. Keep the three regions disjoint. Columns
//! may be unsorted and repeated. Every entry contributes.
//!
//! Compute only. Pass the same arguments except for `row` to all calls,
//! once per scalar output row, for example with `global_invocation_id.x`
//! on a one-dimensional grid. Each call overwrites its output element.
//! Extra rows do nothing. Read the result in a
//! later dispatch. All sizes, index calculations and exclusive ends must
//! fit in `u32` and all regions must fit their bindings. Both products
//! require `unrestricted_pointer_parameters`.
//!
//! Each row sums products in storage order in `f32`, starting at zero.
//! Keep products and partial sums finite. Multiply-add contraction and
//! reassociation can change rounding. Error can accumulate in long rows,
//! and cancellation can make relative error large. Empty rows give zero.

import nibe_gpu::collections::csr::csr_row_from_offsets;
import nibe_gpu::graphs::csr::CsrLayout;

/// Returns the word indices of the first coefficient and first input
/// element for one row within a stored block, in that order. Read
/// `shape.y` consecutive words from each index for the dot product.
///
/// Pass the word bases `weights` and `x_offset` of the coefficient and
/// input arrays. For positive `shape = (height, width)`, `entry` is the
/// zero-based entry index across all block rows, `column` is its zero-based
/// block column ID and `local_row < height`. Use the row-major layout of
/// [`block_csr_matvec`]. Both ranges, including exclusive ends, must fit
/// in `u32`.
@must_use
public fn block_csr_matvec_offsets(
    weights: u32,
    x_offset: u32,
    shape: vec2u,
    entry: u32,
    column: u32,
    local_row: u32,
) -> vec2u {
    let first = weights + (entry * shape.x + local_row) * shape.y;
    return vec2u(first, x_offset + column * shape.y);
}

/// Writes row `row` of the CSR matrix-vector product to `y[y_offset + row]`.
///
/// Follow the module's storage and dispatch rules. Reserve one word per
/// entry at `csr.weights`. For every referenced column `c`, provide at
/// least `c + 1` words from `x_offset` in `x`. Reserve `csr.rows`
/// output words at `y_offset`.
public fn csr_matvec(
    csr: CsrLayout,
    matrix: ptr<storage, array<u32>, read>,
    x: ptr<storage, array<u32>, read>,
    x_offset: u32,
    y: ptr<storage, array<u32>, read_write>,
    y_offset: u32,
    row: u32,
) {
    block_csr_matvec(csr, vec2u(1u), matrix, x, x_offset, y, y_offset, row);
}

/// Writes scalar row `row` of the block-CSR matrix-vector product to
/// `y[y_offset + row]`.
///
/// Follow the module's storage and dispatch rules. Pass positive block
/// dimensions `shape = (height, width)`. Count rows in `csr.rows`
/// and column IDs in blocks. Row offsets count blocks. Both matrix
/// dimensions must span whole blocks. At `csr.weights`, reserve
/// `entry_count * height * width` words. Store each block row by row
/// without padding. For every referenced block column `c`, provide at
/// least `(c + 1) * width` words from `x_offset` in `x`. Its input starts
/// at `x_offset + c * width`. Reserve `csr.rows * height`
/// output words at `y_offset`.
public fn block_csr_matvec(
    csr: CsrLayout,
    shape: vec2u,
    matrix: ptr<storage, array<u32>, read>,
    x: ptr<storage, array<u32>, read>,
    x_offset: u32,
    y: ptr<storage, array<u32>, read_write>,
    y_offset: u32,
    row: u32,
) {
    let height = shape.x;
    let width = shape.y;
    if row >= csr.rows * height {
        return;
    }

    let i = csr.offsets + row / height;
    let blocks = csr_row_from_offsets(0u, vec2u((*matrix)[i], (*matrix)[i + 1u]));
    let local_row = row % height;
    var sum = 0.0f;
    for(var b = blocks.start; b < blocks.end; b++) {
        let column = (*matrix)[csr.columns + b];
        let starts = block_csr_matvec_offsets(csr.weights, x_offset, shape, b, column, local_row);
        for(var j = 0u; j < width; j++) {
            sum += bitcast<f32>((*matrix)[starts.x + j]) * bitcast<f32>((*x)[starts.y + j]);
        }
    }
    (*y)[y_offset + row] = bitcast<u32>(sum);
}
