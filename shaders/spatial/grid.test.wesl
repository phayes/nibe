// Generated from src/shaders/spatial/grid.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::grid::{grid_cell_2d, grid_cell_3d};

// Each row gives a test name, `point`, `low`, `high`, `cells_per_axis`, and
// the expected cell, computed by hand from the documented formula. Interior
// points sit at least a quarter of a cell from every boundary, so rounding
// within the documented bound cannot change their cell. For the boxes with
// `1048576` (2^20) and `2097152` (2^21) cells per axis, the chosen interior
// points map exactly to cell positions regardless of evaluation order,
// because the box widths and cell counts are powers of two.

// Box from (0, -8, 2) to (8, 8, 4) with 4 cells per axis: cells are 2 wide on
// x, 4 on y, and 0.5 on z, so each axis needs its own scale.

// The extent-limit rows use very large and very small boxes. With extent 2^107 and
// 2^20 cells, x and y are 12345.5 and 700000.5 cells in. With extent 2^-102,
// x is 1.5 cells in: the small box is used as given.

@expects(vec3u(0u, 0u, 0u))
fn test_grid_cell_3d_low_corner() -> vec3u {
    return grid_cell_3d(vec3f(0.0, -8.0, 2.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(3u, 3u, 3u))
fn test_grid_cell_3d_high_corner_is_last_cell() -> vec3u {
    return grid_cell_3d(vec3f(8.0, 8.0, 4.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(0u, 1u, 3u))
fn test_grid_cell_3d_cell_centres_0_1_3() -> vec3u {
    return grid_cell_3d(vec3f(1.0, -2.0, 3.75), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(2u, 3u, 0u))
fn test_grid_cell_3d_cell_centres_2_3_0() -> vec3u {
    return grid_cell_3d(vec3f(5.0, 6.0, 2.25), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(3u, 0u, 1u))
fn test_grid_cell_3d_cell_centres_3_0_1() -> vec3u {
    return grid_cell_3d(vec3f(7.0, -6.0, 2.75), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(0u, 0u, 0u))
fn test_grid_cell_3d_below_box_clamps_to_first_cell() -> vec3u {
    return grid_cell_3d(vec3f(-1.0, -100.0, 1.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(3u, 3u, 3u))
fn test_grid_cell_3d_above_box_clamps_to_last_cell() -> vec3u {
    return grid_cell_3d(vec3f(9.0, 100.0, 5.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(0u, 3u, 2u))
fn test_grid_cell_3d_outside_on_some_axes() -> vec3u {
    return grid_cell_3d(vec3f(-1.0, 100.0, 3.25), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
}

@expects(vec3u(0u, 3u, 0u))
fn test_grid_cell_3d_far_outside_clamps() -> vec3u {
    return grid_cell_3d(
            vec3f(-3.0e38, 3.0e38, -3.0e38),
            vec3f(0.0, -8.0, 2.0),
            vec3f(8.0, 8.0, 4.0),
            4u,
        );
}

@expects(vec3u(7u, 5u, 3u))
fn test_grid_cell_3d_non_power_of_two_extents() -> vec3u {
    return grid_cell_3d(vec3f(7.5, 1.65, 2.45), vec3f(0.0), vec3f(10.0, 3.0, 7.0), 10u);
}

@expects(vec3u(500u, 999u, 0u))
fn test_grid_cell_3d_non_power_of_two_cell_count() -> vec3u {
    return grid_cell_3d(vec3f(0.5005, 1.0, 0.0), vec3f(0.0), vec3f(1.0), 1000u);
}

@expects(vec3u(3u, 1u, 0u))
fn test_grid_cell_3d_flat_z_axis_is_cell_0() -> vec3u {
    return grid_cell_3d(vec3f(7.0, 3.0, 5.0), vec3f(0.0, 0.0, 5.0), vec3f(8.0, 8.0, 5.0), 4u);
}

@expects(vec3u(3u, 1u, 0u))
fn test_grid_cell_3d_flat_axis_point_above_is_cell_0() -> vec3u {
    return grid_cell_3d(vec3f(7.0, 3.0, 7.0), vec3f(0.0, 0.0, 5.0), vec3f(8.0, 8.0, 5.0), 4u);
}

@expects(vec3u(3u, 1u, 0u))
fn test_grid_cell_3d_flat_axis_point_below_is_cell_0() -> vec3u {
    return grid_cell_3d(vec3f(7.0, 3.0, 3.0), vec3f(0.0, 0.0, 5.0), vec3f(8.0, 8.0, 5.0), 4u);
}

@expects(vec3u(0u, 0u, 0u))
fn test_grid_cell_3d_point_box_is_cell_0() -> vec3u {
    return grid_cell_3d(vec3f(5.0, -5.0, 9.0), vec3f(1.0, 2.0, 3.0), vec3f(1.0, 2.0, 3.0), 4u);
}

@expects(vec3u(0u, 0u, 0u))
fn test_grid_cell_3d_one_cell_at_high() -> vec3u {
    return grid_cell_3d(vec3f(8.0, 8.0, 4.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 1u);
}

@expects(vec3u(0u, 0u, 0u))
fn test_grid_cell_3d_one_cell_inside_and_outside() -> vec3u {
    return grid_cell_3d(vec3f(4.0, 100.0, -100.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 1u);
}

@expects(vec3u(12345u, 0u, 1048575u))
fn test_grid_cell_3d_cells_2_pow_20() -> vec3u {
    return grid_cell_3d(vec3f(12345.25, 0.0, 1048576.0), vec3f(0.0), vec3f(1048576.0), 1048576u);
}

@expects(vec3u(12345u, 2097151u, 2097151u))
fn test_grid_cell_3d_most_cells() -> vec3u {
    return grid_cell_3d(
            vec3f(12345.25, 2097151.5, 2097152.0),
            vec3f(0.0),
            vec3f(2097152.0),
            2097152u,
        );
}

@expects(vec3u(1048574u, 524287u, 0u))
fn test_grid_cell_3d_odd_cell_count() -> vec3u {
    return grid_cell_3d(vec3f(1.0, 0.5, 0.0), vec3f(0.0), vec3f(1.0), 1048575u);
}

@expects(vec3u(12345u, 700000u, 1048575u))
fn test_grid_cell_3d_largest_extent_and_most_cells() -> vec3u {
    return grid_cell_3d(
            vec3f(1.9103736e+30, 1.0831983e+32, 1.6225928e+32),
            vec3f(0.0),
            vec3f(1.6225928e+32),
            1048576u,
        );
}

@expects(vec3u(1u, 0u, 3u))
fn test_grid_cell_3d_smallest_extent() -> vec3u {
    return grid_cell_3d(
            vec3f(7.395571e-32, 0.0, 1.9721523e-31),
            vec3f(0.0),
            vec3f(1.9721523e-31),
            4u,
        );
}

// The x extent is 1 - (-2^24), which rounds to 2^24. The point is just below
// `high`, but its offset from `low` also rounds to 2^24, so the scaled value
// is `cells_per_axis` or just below it. The result must be the last cell.
@expects(vec3u(3u, 0u, 0u))
fn test_grid_cell_3d_offset_rounding_up_to_extent_is_last_cell() -> vec3u {
    return grid_cell_3d(vec3f(0.99999994, 0.0, 0.0), vec3f(-16777216.0, 0.0, 0.0), vec3f(1.0), 4u);
}

// Points on or just below a cell boundary may land on either side of it.
// Each row gives the two allowed cells. "Just below" points are the nearest
// `f32` below the boundary whose offset from `low` is still exact.

@expects(vec3<bool>(true))
fn test_grid_cell_3d_on_first_boundary_is_either_side() -> vec3<bool> {
    let cell = grid_cell_3d(vec3f(2.0, -4.0, 2.5), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
    return (cell == vec3u(0u)) | (cell == vec3u(1u));
}

@expects(vec3<bool>(true))
fn test_grid_cell_3d_just_below_first_boundary_is_either_side() -> vec3<bool> {
    let cell = grid_cell_3d(
            vec3f(1.9999999, -4.0000005, 2.4999998),
            vec3f(0.0, -8.0, 2.0),
            vec3f(8.0, 8.0, 4.0),
            4u,
        );
    return (cell == vec3u(0u)) | (cell == vec3u(1u));
}

@expects(vec3<bool>(true))
fn test_grid_cell_3d_on_centre_boundary_is_either_side() -> vec3<bool> {
    let cell = grid_cell_3d(vec3f(4.0, 0.0, 3.0), vec3f(0.0, -8.0, 2.0), vec3f(8.0, 8.0, 4.0), 4u);
    return (cell == vec3u(1u)) | (cell == vec3u(2u));
}

@expects(vec3<bool>(true))
fn test_grid_cell_3d_just_below_last_boundary_is_either_side() -> vec3<bool> {
    let cell = grid_cell_3d(
            vec3f(5.9999995, 3.999999, 3.4999998),
            vec3f(0.0, -8.0, 2.0),
            vec3f(8.0, 8.0, 4.0),
            4u,
        );
    return (cell == vec3u(2u)) | (cell == vec3u(3u));
}

// Box from (-4, 0) to (4, 2) with 8 cells per axis: cells are 1 wide on x and
// 0.25 on y.

@expects(vec2u(0u, 0u))
fn test_grid_cell_2d_low_corner() -> vec2u {
    return grid_cell_2d(vec2f(-4.0, 0.0), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(7u, 7u))
fn test_grid_cell_2d_high_corner_is_last_cell() -> vec2u {
    return grid_cell_2d(vec2f(4.0, 2.0), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(0u, 0u))
fn test_grid_cell_2d_cell_centres_0_0() -> vec2u {
    return grid_cell_2d(vec2f(-3.5, 0.125), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(4u, 4u))
fn test_grid_cell_2d_cell_centres_4_4() -> vec2u {
    return grid_cell_2d(vec2f(0.5, 1.125), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(7u, 2u))
fn test_grid_cell_2d_cell_centres_7_2() -> vec2u {
    return grid_cell_2d(vec2f(3.5, 0.625), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(0u, 7u))
fn test_grid_cell_2d_outside_on_each_side() -> vec2u {
    return grid_cell_2d(vec2f(-5.0, 3.0), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
}

@expects(vec2u(7u, 5u))
fn test_grid_cell_2d_non_power_of_two_extents() -> vec2u {
    return grid_cell_2d(vec2f(7.5, 1.65), vec2f(0.0), vec2f(10.0, 3.0), 10u);
}

@expects(vec2u(0u, 6u))
fn test_grid_cell_2d_flat_x_axis_is_cell_0() -> vec2u {
    return grid_cell_2d(vec2f(5.0, 1.6), vec2f(2.0, 0.0), vec2f(2.0, 2.0), 8u);
}

@expects(vec2u(0u, 0u))
fn test_grid_cell_2d_one_cell() -> vec2u {
    return grid_cell_2d(vec2f(4.0, 1.0), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 1u);
}

@expects(vec2u(1048575u, 12345u))
fn test_grid_cell_2d_cells_2_pow_20() -> vec2u {
    return grid_cell_2d(vec2f(1048576.0, 12345.25), vec2f(0.0), vec2f(1048576.0), 1048576u);
}

@expects(vec2u(2097151u, 1048576u))
fn test_grid_cell_2d_most_cells() -> vec2u {
    return grid_cell_2d(vec2f(2097152.0, 1048576.5), vec2f(0.0), vec2f(2097152.0), 2097152u);
}

@expects(vec2<bool>(true))
fn test_grid_cell_2d_on_first_boundary_is_either_side() -> vec2<bool> {
    let cell = grid_cell_2d(vec2f(-3.0, 0.25), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
    return (cell == vec2u(0u)) | (cell == vec2u(1u));
}

@expects(vec2<bool>(true))
fn test_grid_cell_2d_just_below_first_boundary_is_either_side() -> vec2<bool> {
    let cell = grid_cell_2d(vec2f(-3.0000002, 0.24999999), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
    return (cell == vec2u(0u)) | (cell == vec2u(1u));
}

@expects(vec2<bool>(true))
fn test_grid_cell_2d_on_centre_boundary_is_either_side() -> vec2<bool> {
    let cell = grid_cell_2d(vec2f(0.0, 1.0), vec2f(-4.0, 0.0), vec2f(4.0, 2.0), 8u);
    return (cell == vec2u(3u)) | (cell == vec2u(4u));
}
