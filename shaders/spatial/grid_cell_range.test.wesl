// Generated from src/shaders/spatial/grid_cell_range.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::grid::{
    grid_cell_range_2d,
    grid_cell_range_3d,
    unbounded_grid_cell_range_2d,
    unbounded_grid_cell_range_3d
};

// Bounded grid from 0 to 8 with 8 cells per axis, so each cell is 1 wide and
// a coordinate's cell is its integer part. Rows give a test name, the query
// corners, and the expected lowest and highest cells, computed by hand.
//
// Edges at least a quarter cell from a boundary have one correct cell. Edges
// just inside a cell, nearer a boundary than the rounding allowance, must
// include the neighbour across it, because `grid_cell` may round points there
// into that neighbour.

@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_inside() -> vec2<bool> {
    let range = grid_cell_range_3d(
            vec3f(2.5, 3.5, 4.5),
            vec3f(4.5, 4.5, 6.5),
            vec3f(0.0),
            vec3f(8.0),
            8u,
        );
    return vec2(all(range.low == vec3u(2u, 3u, 4u)), all(range.high == vec3u(4u, 4u, 6u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_clamped_to_grid() -> vec2<bool> {
    let range = grid_cell_range_3d(
            vec3f(-3.0, 6.5, 7.5),
            vec3f(0.5, 20.0, 8.0),
            vec3f(0.0),
            vec3f(8.0),
            8u,
        );
    return vec2(all(range.low == vec3u(0u, 6u, 7u)), all(range.high == vec3u(0u, 7u, 7u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_outside_below() -> vec2<bool> {
    let range = grid_cell_range_3d(vec3f(-5.0), vec3f(-1.0), vec3f(0.0), vec3f(8.0), 8u);
    return vec2(all(range.low == vec3u(0u)), all(range.high == vec3u(0u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_single_point() -> vec2<bool> {
    let range = grid_cell_range_3d(
            vec3f(5.5, 0.5, 7.5),
            vec3f(5.5, 0.5, 7.5),
            vec3f(0.0),
            vec3f(8.0),
            8u,
        );
    return vec2(all(range.low == vec3u(5u, 0u, 7u)), all(range.high == vec3u(5u, 0u, 7u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_edges_just_inside_boundaries() -> vec2<bool> {
    let range = grid_cell_range_3d(
            vec3f(2.0000002, 3.0000002, 0.5),
            vec3f(4.9999995, 5.9999995, 0.5),
            vec3f(0.0),
            vec3f(8.0),
            8u,
        );
    return vec2(all(range.low == vec3u(1u, 2u, 0u)), all(range.high == vec3u(5u, 6u, 0u)));
}

// A query reaching `high` must include the last cell, and a flat axis gives
// cell 0 even for a query beyond it.
@expects(vec2<bool>(true))
fn test_grid_cell_range_3d_high_and_flat_axis() -> vec2<bool> {
    let range = grid_cell_range_3d(
            vec3f(7.5, 1.5, 6.0),
            vec3f(8.0, 2.5, 9.0),
            vec3f(0.0, 0.0, 5.0),
            vec3f(8.0, 8.0, 5.0),
            8u,
        );
    return vec2(all(range.low == vec3u(7u, 1u, 0u)), all(range.high == vec3u(7u, 2u, 0u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_2d_inside() -> vec2<bool> {
    let range = grid_cell_range_2d(vec2f(2.5, 3.5), vec2f(4.5, 4.5), vec2f(0.0), vec2f(8.0), 8u);
    return vec2(all(range.low == vec2u(2u, 3u)), all(range.high == vec2u(4u, 4u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_2d_clamped_to_grid() -> vec2<bool> {
    let range = grid_cell_range_2d(vec2f(-3.0, 6.5), vec2f(0.5, 20.0), vec2f(0.0), vec2f(8.0), 8u);
    return vec2(all(range.low == vec2u(0u, 6u)), all(range.high == vec2u(0u, 7u)));
}

@expects(vec2<bool>(true))
fn test_grid_cell_range_2d_edges_just_inside_boundaries() -> vec2<bool> {
    let range = grid_cell_range_2d(
            vec2f(2.0000002, 0.5),
            vec2f(4.9999995, 0.5),
            vec2f(0.0),
            vec2f(8.0),
            8u,
        );
    return vec2(all(range.low == vec2u(1u, 0u)), all(range.high == vec2u(5u, 0u)));
}

// These grids span `0` to `1` with different cell counts. The query starts
// just above a cell boundary on `x` and ends just below one on `y`, using
// the nearest `f32` values. Rounding can place a point across either boundary,
// so the range must include those neighbouring cells.
// Each row gives the cell count, query start on `x`, query end on `y`,
// maximum `low.x`, and minimum `high.y`. Extra cells are allowed on each side:
// up to one, up to three beyond cell `524288` (2^19), or up to six beyond
// cell `1048576` (2^20).

@expects(vec4<bool>(true))
fn test_grid_cell_range_2d_10_cells_includes_cells_across_boundaries() -> vec4<bool> {
    let range = grid_cell_range_2d(
            vec2f(0.3, 0.05),
            vec2f(0.95, 0.29999998),
            vec2f(0.0),
            vec2f(1.0),
            10u,
        );
    return vec4(range.low.x <= 2u, range.low.x >= 1u, range.high.y >= 3u, range.high.y <= 4u);
}

@expects(vec4<bool>(true))
fn test_grid_cell_range_2d_1000_cells_includes_cells_across_boundaries() -> vec4<bool> {
    let range = grid_cell_range_2d(
            vec2f(0.70000005, 0.05),
            vec2f(0.95, 0.7),
            vec2f(0.0),
            vec2f(1.0),
            1000u,
        );
    return vec4(
            range.low.x <= 699u,
            range.low.x >= 698u,
            range.high.y >= 700u,
            range.high.y <= 701u,
        );
}

@expects(vec4<bool>(true))
fn test_grid_cell_range_2d_1000000_cells_includes_cells_across_boundaries() -> vec4<bool> {
    let range = grid_cell_range_2d(
            vec2f(0.6, 0.05),
            vec2f(0.95, 0.59999996),
            vec2f(0.0),
            vec2f(1.0),
            1000000u,
        );
    return vec4(
            range.low.x <= 599999u,
            range.low.x >= 599996u,
            range.high.y >= 600000u,
            range.high.y <= 600003u,
        );
}

@expects(vec4<bool>(true))
fn test_grid_cell_range_2d_2000000_cells_includes_cells_across_boundaries() -> vec4<bool> {
    let range = grid_cell_range_2d(
            vec2f(0.6, 0.05),
            vec2f(0.95, 0.59999996),
            vec2f(0.0),
            vec2f(1.0),
            2000000u,
        );
    return vec4(
            range.low.x <= 1199999u,
            range.low.x >= 1199993u,
            range.high.y >= 1200000u,
            range.high.y <= 1200006u,
        );
}

// Unbounded grid with cells of size 1 (2 on z), so a coordinate's cell is
// the floor of its quotient. The same rules as above set the expected cells.

@expects(vec2<bool>(true))
fn test_unbounded_grid_cell_range_3d_both_signs() -> vec2<bool> {
    let range = unbounded_grid_cell_range_3d(
            vec3f(-2.5, -0.5, 1.5),
            vec3f(1.5, 0.5, 7.5),
            vec3f(1.0, 1.0, 2.0),
        );
    return vec2(all(range.low == vec3i(-3i, -1i, 0i)), all(range.high == vec3i(1i, 0i, 3i)));
}

@expects(vec2<bool>(true))
fn test_unbounded_grid_cell_range_3d_edges_just_inside_boundaries() -> vec2<bool> {
    let range = unbounded_grid_cell_range_3d(
            vec3f(-1.9999999, 2.0000002, -0.5),
            vec3f(2.9999998, 2.0000002, -0.5),
            vec3f(1.0, 1.0, 2.0),
        );
    return vec2(all(range.low == vec3i(-3i, 1i, -1i)), all(range.high == vec3i(3i, 2i, -1i)));
}

@expects(vec2<bool>(true))
fn test_unbounded_grid_cell_range_2d_both_signs() -> vec2<bool> {
    let range = unbounded_grid_cell_range_2d(vec2f(-2.5, -1.9999999), vec2f(1.5, 0.5), vec2f(1.0));
    return vec2(all(range.low == vec2i(-3i, -3i)), all(range.high == vec2i(1i, 0i)));
}

// At the domain limits the allowance is about two cells. The range must
// contain the edge cells and may add up to three more on each side.
@expects(vec4<bool>(true))
fn test_unbounded_grid_cell_range_2d_domain_limits() -> vec4<bool> {
    let range = unbounded_grid_cell_range_2d(vec2f(-2097151.5), vec2f(2097151.5), vec2f(1.0));
    return vec4(
            all(range.low <= vec2i(-2097152i)),
            all(range.low >= vec2i(-2097155i)),
            all(range.high >= vec2i(2097151i)),
            all(range.high <= vec2i(2097154i)),
        );
}
