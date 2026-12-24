// Generated from src/shaders/sdf/propagation.wesl.j2. Do not edit.
//! Estimate the distance from each cell in a grid to the nearest source,
//! such as a shape or an exit. You can also mark cells as blocked to
//! measure how far you have to travel around obstacles.
//!
//! Counting steps along the grid axes overestimates diagonal distances.
//! [`distance_from_neighbours`] combines distances from several directions
//! so the estimate grows more evenly in all directions.
//!
//! ### Fill a grid
//!
//! 1. Fill in all known distances. Source cells usually start at zero.
//!    Mark all other cells, including obstacles, as unreached with a large
//!    value such as `1e18`.
//! 2. On every pass, copy known distances and obstacles unchanged to the
//!    output buffer. This keeps obstacles out of every path.
//! 3. For each remaining cell, read its distance and its neighbours' distances
//!    from the input buffer. Write the smaller of the current distance and
//!    the new estimate to the output buffer.
//! 4. Swap the buffers and repeat until a pass changes nothing.
//!
//! With one source and no obstacles, a 2D grid of `w` by `h` cells takes at
//! most `w + h - 2` passes to fill, plus one pass to confirm. With multiple
//! sources or obstacles, keep going until a pass changes nothing.
//!
//! This example updates a 128 by 128 grid in one pass.
//!
//! ```wesl
//! import nibe_gpu::memory::index::flatten_2d;
//! import nibe_gpu::sdf::propagation::distance_from_neighbours_2d;
//!
//! const size = vec2u(128u, 128u);
//! const spacing = 0.25;
//! const unreached = 1e18;
//!
//! @group(0) @binding(0) var<storage> old_distances: array<f32>;
//! @group(0) @binding(1) var<storage, read_write> new_distances: array<f32>;
//! // 1 for sources and obstacles, 0 for cells to fill.
//! @group(0) @binding(2) var<storage> is_fixed: array<u32>;
//!
//! // Cells beyond the edge of the grid count as not reached.
//! fn distance_at(cell: vec2i) -> f32 {
//!     if any(cell < vec2i(0)) || any(cell >= vec2i(size)) {
//!         return unreached;
//!     }
//!     return old_distances[flatten_2d(vec2u(cell), size)];
//! }
//!
//! @compute @workgroup_size(8, 8)
//! fn update_distances(@builtin(global_invocation_id) id: vec3u) {
//!     let cell = vec2i(id.xy);
//!     let index = flatten_2d(id.xy, size);
//!     let current = old_distances[index];
//!     if is_fixed[index] != 0u {
//!         new_distances[index] = current;
//!         return;
//!     }
//!     let estimate = distance_from_neighbours_2d(
//!         distance_at(cell - vec2i(1, 0)),
//!         distance_at(cell + vec2i(1, 0)),
//!         distance_at(cell - vec2i(0, 1)),
//!         distance_at(cell + vec2i(0, 1)),
//!         spacing,
//!     );
//!     new_distances[index] = min(current, estimate);
//! }
//! ```
//!
//! Dispatch `update_distances` with 16 by 16 workgroups for each pass.
//!
//! ### Make some cells cost more to cross
//!
//! Give each cell a positive cost per unit of distance. For example, use 1
//! for a road and 2 for mud if crossing mud takes twice as long. Multiply
//! `spacing` by the cost of the cell you're updating and pass the product as
//! the last argument. Each cell then stores the estimated cost of the
//! cheapest route to a source, which may be longer than the shortest path.
//!
//! Repeat until a pass changes nothing, even with just one source.
//!
//! ### Accuracy
//!
//! For a straight line or flat plane, exact neighbour distances give the exact
//! distance up to rounding when the cell and its neighbours are all on the
//! same side. If the surface passes between cell centres, unsigned distances
//! can make the estimate much too large. Give each cell next to the surface its own starting
//! distance and keep it fixed on every pass.
//!
//! For a point source, the largest relative error occurs close to the source.
//! In 2D, the first diagonal neighbour gets about 1.71 cell widths instead of
//! 1.41. Setting exact starting distances in nearby cells greatly reduces
//! the error across the grid.
//!
//! At about `2^24` times `spacing`, distances stop growing because `f32`
//! rounds away the increase from one more step.

// Provenance: original Nibe code.
//
// Distance grows at unit rate in the direction of steepest increase.
// The first-order upwind approximation to this rule (the eikonal equation
// `|grad d| = 1`) uses the smaller distance `a_i` on each axis. Solve
// `sum(max(d - a_i, 0)^2) = spacing^2` for the cell's distance `d`.
//
// Measure each gap from the smallest neighbour distance. An axis contributes
// nothing if its gap reaches the rise computed without it. At that threshold
// both solutions agree, so clamping the gap there avoids a branch, keeps
// unreached values out of the squares and keeps each square root at least
// `spacing`.

/// Returns an estimate of a cell's distance to the nearest source using
/// the distances of its 4 neighbours along the grid axes.
///
/// For each axis, pass the distance one cell in the negative direction
/// first, then one cell in the positive direction. Use the same positive
/// `spacing` on every axis. It measures the distance between adjacent cell
/// centres in the same units as the neighbour distances.
///
/// For blocked, unreached or out-of-bounds neighbours, pass a large value
/// such as `1e18`. Choose a value at least `spacing` above every real distance.
/// An axis with two such neighbours has no effect when another axis has a
/// known distance. If all neighbours are unreached, the estimate is at least
/// the smallest value passed, so the cell stays unreached.
///
/// The estimate is at most `spacing` above the smallest neighbour distance,
/// up to rounding. It reaches that limit when only one axis contributes.
/// The smallest increase is about `0.707 * spacing`, when both axes
/// contribute equally.
///
/// If a surface or source lies between this cell and a neighbour, the
/// estimate can be much too large. Give the cells on either side their own
/// starting distances.
///
/// Leave cells with known distances and obstacles unchanged on every pass.
/// This function ignores the cell's current distance. Keeping the smaller
/// of that distance and the estimate only sets an upper limit. A later
/// estimate can lower the stored distance.
///
/// For travel costs, pass the cost to reach each neighbour. Multiply
/// `spacing` by this cell's positive cost per unit of distance. The result
/// then estimates the cost to reach this cell rather than its distance.
///
/// Negative inputs are valid. To extend a signed distance field inward
/// where distances become more negative, negate the known neighbour
/// distances before calling and negate the result afterwards.
///
/// @family distance_from_neighbours
/// @variant dim=2d
@must_use
public fn distance_from_neighbours_2d(
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    spacing: f32,
) -> f32 {
    // Use the smaller of the two distances on each axis.
    let x = min(x_minus, x_plus);
    let y = min(y_minus, y_plus);

    // Cap the gap at one cell width, where the farther axis drops out.
    let nearest = min(x, y);
    let gap = min(max(x, y) - nearest, spacing);
    return nearest + 0.5 * (gap + sqrt(2.0 * spacing * spacing - gap * gap));
}

/// Returns an estimate of a cell's distance to the nearest source using
/// the distances of its 6 neighbours along the grid axes.
///
/// For each axis, pass the distance one cell in the negative direction
/// first, then one cell in the positive direction. Use the same positive
/// `spacing` on every axis. It measures the distance between adjacent cell
/// centres in the same units as the neighbour distances.
///
/// For blocked, unreached or out-of-bounds neighbours, pass a large value
/// such as `1e18`. Choose a value at least `spacing` above every real distance.
/// An axis with two such neighbours has no effect when another axis has a
/// known distance. If all neighbours are unreached, the estimate is at least
/// the smallest value passed, so the cell stays unreached.
///
/// The estimate is at most `spacing` above the smallest neighbour distance,
/// up to rounding. It reaches that limit when only one axis contributes.
/// The smallest increase is about `0.577 * spacing`, when all three axes
/// contribute equally.
///
/// If a surface or source lies between this cell and a neighbour, the
/// estimate can be much too large. Give the cells on either side their own
/// starting distances.
///
/// Leave cells with known distances and obstacles unchanged on every pass.
/// This function ignores the cell's current distance. Keeping the smaller
/// of that distance and the estimate only sets an upper limit. A later
/// estimate can lower the stored distance.
///
/// For travel costs, pass the cost to reach each neighbour. Multiply
/// `spacing` by this cell's positive cost per unit of distance. The result
/// then estimates the cost to reach this cell rather than its distance.
///
/// Negative inputs are valid. To extend a signed distance field inward
/// where distances become more negative, negate the known neighbour
/// distances before calling and negate the result afterwards.
///
/// @family distance_from_neighbours
/// @variant dim=3d
@must_use
public fn distance_from_neighbours_3d(
    x_minus: f32,
    x_plus: f32,
    y_minus: f32,
    y_plus: f32,
    z_minus: f32,
    z_plus: f32,
    spacing: f32,
) -> f32 {
    // Use the smaller of the two distances on each axis.
    let x = min(x_minus, x_plus);
    let y = min(y_minus, y_plus);

    let z = min(z_minus, z_plus);

    // Order the distances so the closest neighbour sets the starting value.
    let low = min(x, y);
    let high = max(x, y);
    let nearest = min(low, z);
    let middle = max(low, min(high, z));
    let farthest = max(high, z);

    // Find the rise above `nearest` using the two smallest distances.
    let a = min(middle - nearest, spacing);
    let rise = 0.5 * (a + sqrt(2.0 * spacing * spacing - a * a));
    // The third axis can lower the estimate only if its gap is below `rise`.
    let b = min(farthest - nearest, rise);
    let root = sqrt(3.0 * spacing * spacing - 2.0 * (a * a - a * b + b * b));
    return nearest + (a + b + root) / 3.0;
}
