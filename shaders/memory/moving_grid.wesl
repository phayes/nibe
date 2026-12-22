// Generated from src/shaders/memory/moving_grid.wesl.j2. Do not edit.
//! Store a moving region of a 2D or 3D grid in a fixed-size buffer.
//! For example, you can keep snow tracks around a player as they move.
//!
//! The region is called a window. Its lowest cell is `window`, and `dims`
//! gives the number of cells along each axis. Allocate one buffer element
//! per cell and fill the buffer with default values before the first write.
//!
//! In this toroidal grid, [`moving_grid_slot`] gives each cell a buffer index
//! called a slot. Cells that stay in the window keep their slots as it moves.
//! New cells can reuse the slots of cells that left.
//!
//! To find the cell that contains a position, pass the position and cell size
//! to [`unbounded_grid_cell`](nibe_gpu::spatial::grid::unbounded_grid_cell).
//! It rounds down, so with cells one unit wide, a position at -0.5 falls
//! in cell -1. Converting -0.5 directly to `i32` rounds towards zero and
//! gives 0.
//!
//! ### Check every read
//!
//! Save the window position with each buffer. Before every read, call
//! [`moving_grid_contains`] with the window used to write that buffer. Check
//! each neighbour separately, even if the centre cell is inside. If the
//! check fails, use a default value. Reading the slot could give you data
//! from a cell that left the window.
//!
//! Near either end of the `i32` range, adding a neighbour offset can wrap
//! a coordinate to the other end. The result may look like a cell in the
//! old window. Check for wrapping before calling `moving_grid_contains`.
//! If any axis wraps, skip the read and use the default value.
//!
//! ```wesl
//! let neighbour = cell + offset;
//! let wrapped = any((neighbour < cell) != (offset < vec2i(0)));
//! ```
//!
//! Use the same `dims` for reads and writes. Changing `dims` changes how
//! cells map to slots, so reinitialize the buffer if you resize the window.
//!
//! ### Move with two buffers
//!
//! Read from the old buffer using the old window. Write every cell of the
//! new window to the other buffer. This example keeps the snow depth where
//! the windows overlap and sets it to zero everywhere else in the new window.
//!
//! ```wesl
//! import nibe_gpu::memory::moving_grid::{moving_grid_contains_2d, moving_grid_slot_2d};
//!
//! const dims = vec2u(256u, 256u);
//!
//! struct Windows {
//!     previous: vec2i,
//!     current: vec2i,
//! }
//!
//! @group(0) @binding(0) var<uniform> windows: Windows;
//! @group(0) @binding(1) var<storage, read> old_depth: array<f32>;
//! @group(0) @binding(2) var<storage, read_write> new_depth: array<f32>;
//!
//! fn read_old(cell: vec2i) -> f32 {
//!     if (moving_grid_contains_2d(cell, windows.previous, dims)) {
//!         return old_depth[moving_grid_slot_2d(cell, dims)];
//!     }
//!     return 0.0;
//! }
//!
//! @compute @workgroup_size(8, 8)
//! fn move_window(@builtin(global_invocation_id) id: vec3u) {
//!     let cell = windows.current + vec2i(id.xy);
//!     if (all(id.xy < dims) && moving_grid_contains_2d(cell, windows.current, dims)) {
//!         new_depth[moving_grid_slot_2d(cell, dims)] = read_old(cell);
//!     }
//! }
//! ```
//!
//! ### Move with one buffer
//!
//! Finish all reads from the old window. Leave cells in the overlap alone.
//! Write a default value to each cell in the new window that was outside
//! the old one. Finish all these writes before anyone reads the new window.
//! You only need to visit the newly exposed cells.
//!
//! ### Shift the world origin
//!
//! Shifting the world origin keeps coordinates small but changes each
//! cell's coordinates. To keep the data in its current slots, shift the
//! coordinates by a multiple of `dims` on each axis and apply the same
//! shift to the saved `window`. Otherwise, reinitialize the buffer.
//!
//! ### Coordinate limits
//!
//! The window stops at the largest `i32` coordinate on each axis. It does
//! not continue at the smallest coordinate. A window cut off this way has
//! fewer cells and leaves some slots unused.

import nibe_gpu::memory::index::{flatten_2d, flatten_3d};
import nibe_gpu::memory::stride::{wrap_index_2d, wrap_index_3d};

/// Returns whether `cell` lies inside the window.
///
/// On each axis, the window starts at `window` and spans `dims` cells,
/// including the starting cell. If any dimension is zero, the window is
/// empty and the result is `false`. The check is exact for all inputs.
/// A window that extends beyond the largest `i32` ends there without
/// wrapping to the smallest `i32`.
///
/// Check every cell you read, including each neighbour, using the `window`
/// and `dims` used to write the buffer. If the result is `false`, use a
/// default value because the slot may belong to another cell.
///
/// Pass `cell` first and `window` second. Swapping them still compiles
/// because both have the same type.
///
/// Near the limits of `i32`, adding an offset to the centre cell can wrap
/// a coordinate to the other end of the range. A wrapped neighbour is
/// guaranteed to fall outside `window` only if both conditions hold.
///
/// - The centre cell is inside the same `window` you're checking.
/// - On each axis, the window size plus the absolute value of the offset
///   is at most 2^32.
///
/// During a move, the centre cell may be in the new window but outside the
/// old one. If either condition fails, check for wrapping before calling
/// this function. If any axis wraps, use the default value.
///
/// @family moving_grid_contains
/// @variant dim=2d
@must_use public fn moving_grid_contains_2d(cell: vec2i, window: vec2i, dims: vec2u) -> bool {
    // The upper bound can overflow. For cells at or above the lower bound,
    // unsigned subtraction gives the exact distance even across zero.
    let distance = bitcast<vec2u>(cell) - bitcast<vec2u>(window);
    return all(cell >= window) && all(distance < dims);
}

/// Returns whether `cell` lies inside the window.
///
/// On each axis, the window starts at `window` and spans `dims` cells,
/// including the starting cell. If any dimension is zero, the window is
/// empty and the result is `false`. The check is exact for all inputs.
/// A window that extends beyond the largest `i32` ends there without
/// wrapping to the smallest `i32`.
///
/// Check every cell you read, including each neighbour, using the `window`
/// and `dims` used to write the buffer. If the result is `false`, use a
/// default value because the slot may belong to another cell.
///
/// Pass `cell` first and `window` second. Swapping them still compiles
/// because both have the same type.
///
/// Near the limits of `i32`, adding an offset to the centre cell can wrap
/// a coordinate to the other end of the range. A wrapped neighbour is
/// guaranteed to fall outside `window` only if both conditions hold.
///
/// - The centre cell is inside the same `window` you're checking.
/// - On each axis, the window size plus the absolute value of the offset
///   is at most 2^32.
///
/// During a move, the centre cell may be in the new window but outside the
/// old one. If either condition fails, check for wrapping before calling
/// this function. If any axis wraps, use the default value.
///
/// @family moving_grid_contains
/// @variant dim=3d
@must_use public fn moving_grid_contains_3d(cell: vec3i, window: vec3i, dims: vec3u) -> bool {
    // The upper bound can overflow. For cells at or above the lower bound,
    // unsigned subtraction gives the exact distance even across zero.
    let distance = bitcast<vec3u>(cell) - bitcast<vec3u>(window);
    return all(cell >= window) && all(distance < dims);
}

/// Returns the zero-based buffer index (slot) for `cell`.
///
/// Each component of `dims` gives the number of cells along one axis and
/// must be positive. Their product must fit in `u32`. Allocate that many
/// elements. The index is less than the product for every `i32` coordinate.
///
/// Each cell in a window has a distinct slot. Moving the window preserves
/// a cell's index as long as `dims` stays the same. Two cells share a slot
/// when their coordinates differ by a multiple of the dimension on each
/// axis. Before reading a slot, call [`moving_grid_contains`] with the
/// window and dimensions used to write the buffer.
///
/// @family moving_grid_slot
/// @variant dim=2d
@must_use public fn moving_grid_slot_2d(cell: vec2i, dims: vec2u) -> u32 {
    return flatten_2d(wrap_index_2d(cell, dims), dims);
}

/// Returns the zero-based buffer index (slot) for `cell`.
///
/// Each component of `dims` gives the number of cells along one axis and
/// must be positive. Their product must fit in `u32`. Allocate that many
/// elements. The index is less than the product for every `i32` coordinate.
///
/// Each cell in a window has a distinct slot. Moving the window preserves
/// a cell's index as long as `dims` stays the same. Two cells share a slot
/// when their coordinates differ by a multiple of the dimension on each
/// axis. Before reading a slot, call [`moving_grid_contains`] with the
/// window and dimensions used to write the buffer.
///
/// @family moving_grid_slot
/// @variant dim=3d
@must_use public fn moving_grid_slot_3d(cell: vec3i, dims: vec3u) -> u32 {
    return flatten_3d(wrap_index_3d(cell, dims), dims);
}
