// Generated from src/shaders/memory/moving_grid.test.wesl.j2. Do not edit.
import nibe_gpu::memory::moving_grid::{
    moving_grid_contains_2d,
    moving_grid_contains_3d,
    moving_grid_slot_2d,
    moving_grid_slot_3d
};

// Each case gives the name, cell, window origin, dimensions and expected
// membership. The `max` cases check that the window stops at the largest
// `i32`. The `huge` cases span more cells than a positive `i32` can count.

@expects(true)
fn test_moving_grid_contains_2d_first() -> bool {
    return moving_grid_contains_2d(vec2i(-2i, -1i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(true)
fn test_moving_grid_contains_2d_last() -> bool {
    return moving_grid_contains_2d(vec2i(1i, 1i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_below_x() -> bool {
    return moving_grid_contains_2d(vec2i(-3i, 0i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_past_x() -> bool {
    return moving_grid_contains_2d(vec2i(2i, 0i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_below_y() -> bool {
    return moving_grid_contains_2d(vec2i(0i, -2i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_past_y() -> bool {
    return moving_grid_contains_2d(vec2i(0i, 2i), vec2i(-2i, -1i), vec2u(4u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_empty_x() -> bool {
    return moving_grid_contains_2d(vec2i(0i, 0i), vec2i(0i, 0i), vec2u(0u, 3u));
}

@expects(false)
fn test_moving_grid_contains_2d_empty_y() -> bool {
    return moving_grid_contains_2d(vec2i(0i, 0i), vec2i(0i, 0i), vec2u(4u, 0u));
}

@expects(true)
fn test_moving_grid_contains_2d_max_inside() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483647i, 2147483647i),
            vec2i(2147483645i, 2147483646i),
            vec2u(5u, 3u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_max_below() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483644i, 2147483647i),
            vec2i(2147483645i, 2147483646i),
            vec2u(5u, 3u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_max_wrapped_x() -> bool {
    return moving_grid_contains_2d(
            vec2i((-2147483647i - 1i), 2147483647i),
            vec2i(2147483645i, 2147483646i),
            vec2u(5u, 3u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_max_wrapped_y() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483647i, (-2147483647i - 1i)),
            vec2i(2147483645i, 2147483646i),
            vec2u(5u, 3u),
        );
}

@expects(true)
fn test_moving_grid_contains_2d_min_first() -> bool {
    return moving_grid_contains_2d(
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(5u, 3u),
        );
}

@expects(true)
fn test_moving_grid_contains_2d_min_last() -> bool {
    return moving_grid_contains_2d(
            vec2i(-2147483644i, -2147483646i),
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(5u, 3u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_min_past() -> bool {
    return moving_grid_contains_2d(
            vec2i(-2147483643i, -2147483646i),
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(5u, 3u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_min_wrapped() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483647i, (-2147483647i - 1i)),
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(5u, 3u),
        );
}

@expects(true)
fn test_moving_grid_contains_2d_huge_last() -> bool {
    return moving_grid_contains_2d(
            vec2i(1999999999i, 0i),
            vec2i(-1000000000i, 0i),
            vec2u(3000000000u, 1u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_huge_past() -> bool {
    return moving_grid_contains_2d(
            vec2i(2000000000i, 0i),
            vec2i(-1000000000i, 0i),
            vec2u(3000000000u, 1u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_huge_below() -> bool {
    return moving_grid_contains_2d(
            vec2i(-1000000001i, 0i),
            vec2i(-1000000000i, 0i),
            vec2u(3000000000u, 1u),
        );
}

@expects(true)
fn test_moving_grid_contains_2d_huge_full_last() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483646i, 0i),
            vec2i((-2147483647i - 1i), 0i),
            vec2u(4294967295u, 1u),
        );
}

@expects(false)
fn test_moving_grid_contains_2d_huge_full_past() -> bool {
    return moving_grid_contains_2d(
            vec2i(2147483647i, 0i),
            vec2i((-2147483647i - 1i), 0i),
            vec2u(4294967295u, 1u),
        );
}

@expects(true)
fn test_moving_grid_contains_3d_first() -> bool {
    return moving_grid_contains_3d(vec3i(-2i, -1i, -5i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(true)
fn test_moving_grid_contains_3d_last() -> bool {
    return moving_grid_contains_3d(vec3i(1i, 1i, -4i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_below_x() -> bool {
    return moving_grid_contains_3d(vec3i(-3i, 0i, -5i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_past_x() -> bool {
    return moving_grid_contains_3d(vec3i(2i, 0i, -5i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_below_y() -> bool {
    return moving_grid_contains_3d(vec3i(0i, -2i, -5i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_past_y() -> bool {
    return moving_grid_contains_3d(vec3i(0i, 2i, -5i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_below_z() -> bool {
    return moving_grid_contains_3d(vec3i(0i, 0i, -6i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_past_z() -> bool {
    return moving_grid_contains_3d(vec3i(0i, 0i, -3i), vec3i(-2i, -1i, -5i), vec3u(4u, 3u, 2u));
}

@expects(false)
fn test_moving_grid_contains_3d_empty_z() -> bool {
    return moving_grid_contains_3d(vec3i(0i, 0i, 0i), vec3i(0i, 0i, 0i), vec3u(4u, 3u, 0u));
}

@expects(true)
fn test_moving_grid_contains_3d_max_inside() -> bool {
    return moving_grid_contains_3d(
            vec3i(2147483647i, 0i, 2147483647i),
            vec3i(2147483645i, 0i, 2147483646i),
            vec3u(5u, 3u, 4u),
        );
}

@expects(false)
fn test_moving_grid_contains_3d_max_wrapped_x() -> bool {
    return moving_grid_contains_3d(
            vec3i((-2147483647i - 1i), 0i, 2147483647i),
            vec3i(2147483645i, 0i, 2147483646i),
            vec3u(5u, 3u, 4u),
        );
}

@expects(false)
fn test_moving_grid_contains_3d_max_wrapped_z() -> bool {
    return moving_grid_contains_3d(
            vec3i(2147483647i, 0i, (-2147483647i - 1i)),
            vec3i(2147483645i, 0i, 2147483646i),
            vec3u(5u, 3u, 4u),
        );
}

@expects(true)
fn test_moving_grid_contains_3d_min_first() -> bool {
    return moving_grid_contains_3d(
            vec3i((-2147483647i - 1i), 0i, (-2147483647i - 1i)),
            vec3i((-2147483647i - 1i), 0i, (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(false)
fn test_moving_grid_contains_3d_min_wrapped() -> bool {
    return moving_grid_contains_3d(
            vec3i((-2147483647i - 1i), 0i, 2147483647i),
            vec3i((-2147483647i - 1i), 0i, (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(true)
fn test_moving_grid_contains_3d_huge_last() -> bool {
    return moving_grid_contains_3d(
            vec3i(0i, 0i, 1999999999i),
            vec3i(0i, 0i, -1000000000i),
            vec3u(1u, 1u, 3000000000u),
        );
}

@expects(false)
fn test_moving_grid_contains_3d_huge_past() -> bool {
    return moving_grid_contains_3d(
            vec3i(0i, 0i, 2000000000i),
            vec3i(0i, 0i, -1000000000i),
            vec3u(1u, 1u, 3000000000u),
        );
}

// The first result tells whether the centre cell is in the window.
// The second checks its neighbour after the `i32` addition wraps.
fn contains_neighbour_2d(cell: vec2i, offset: vec2i, window: vec2i, dims: vec2u) -> vec2<bool> {
    return vec2(
            moving_grid_contains_2d(cell, window, dims),
            moving_grid_contains_2d(cell + offset, window, dims),
        );
}

// The first result tells whether the centre cell is in the window.
// The second checks its neighbour after the `i32` addition wraps.
fn contains_neighbour_3d(cell: vec3i, offset: vec3i, window: vec3i, dims: vec3u) -> vec2<bool> {
    return vec2(
            moving_grid_contains_3d(cell, window, dims),
            moving_grid_contains_3d(cell + offset, window, dims),
        );
}

// Each row gives the name, centre cell, offset, window, dimensions and
// expected results for the centre and its wrapped neighbour.
//
// In `limit`, the window size plus the absolute value of the offset on
// the affected axis is 2^32. The neighbour lands just outside the window.
// In `over`, one extra cell brings the neighbour inside.
// In `moved`, the centre is outside the old window, but the neighbour
// wraps into it.

@expects(vec2<bool>(true, false))
fn test_moving_grid_wrapped_neighbour_2d_limit_up() -> vec2<bool> {
    return contains_neighbour_2d(
            vec2i(2147483646i, 0i),
            vec2i(2i, 0i),
            vec2i(-2147483647i, 0i),
            vec2u(4294967294u, 1u),
        );
}

@expects(vec2<bool>(true, true))
fn test_moving_grid_wrapped_neighbour_2d_over_up() -> vec2<bool> {
    return contains_neighbour_2d(
            vec2i(2147483647i, 0i),
            vec2i(2i, 0i),
            vec2i(-2147483647i, 0i),
            vec2u(4294967295u, 1u),
        );
}

@expects(vec2<bool>(true, false))
fn test_moving_grid_wrapped_neighbour_2d_limit_down() -> vec2<bool> {
    return contains_neighbour_2d(
            vec2i(0i, (-2147483647i - 1i)),
            vec2i(0i, -2i),
            vec2i(0i, (-2147483647i - 1i)),
            vec2u(1u, 4294967294u),
        );
}

@expects(vec2<bool>(true, true))
fn test_moving_grid_wrapped_neighbour_2d_over_down() -> vec2<bool> {
    return contains_neighbour_2d(
            vec2i(0i, (-2147483647i - 1i)),
            vec2i(0i, -2i),
            vec2i(0i, (-2147483647i - 1i)),
            vec2u(1u, 4294967295u),
        );
}

@expects(vec2<bool>(false, true))
fn test_moving_grid_wrapped_neighbour_2d_moved() -> vec2<bool> {
    return contains_neighbour_2d(
            vec2i(2147483647i, 0i),
            vec2i(1i, 0i),
            vec2i((-2147483647i - 1i), 0i),
            vec2u(4u, 3u),
        );
}

@expects(vec2<bool>(true, false))
fn test_moving_grid_wrapped_neighbour_3d_limit_up() -> vec2<bool> {
    return contains_neighbour_3d(
            vec3i(0i, 0i, 2147483646i),
            vec3i(0i, 0i, 2i),
            vec3i(0i, 0i, -2147483647i),
            vec3u(1u, 1u, 4294967294u),
        );
}

@expects(vec2<bool>(true, true))
fn test_moving_grid_wrapped_neighbour_3d_over_up() -> vec2<bool> {
    return contains_neighbour_3d(
            vec3i(0i, 0i, 2147483647i),
            vec3i(0i, 0i, 2i),
            vec3i(0i, 0i, -2147483647i),
            vec3u(1u, 1u, 4294967295u),
        );
}

@expects(vec2<bool>(false, true))
fn test_moving_grid_wrapped_neighbour_3d_moved() -> vec2<bool> {
    return contains_neighbour_3d(
            vec3i(0i, 0i, 2147483647i),
            vec3i(0i, 0i, 1i),
            vec3i(0i, 0i, (-2147483647i - 1i)),
            vec3u(4u, 3u, 2u),
        );
}

// Each case pairs a cell and grid dimensions with the expected buffer index.

@expects(0u)
fn test_moving_grid_slot_2d_origin() -> u32 {
    return moving_grid_slot_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(14u)
fn test_moving_grid_slot_2d_last() -> u32 {
    return moving_grid_slot_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(0u)
fn test_moving_grid_slot_2d_at_extent() -> u32 {
    return moving_grid_slot_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(14u)
fn test_moving_grid_slot_2d_minus_one() -> u32 {
    return moving_grid_slot_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(0u)
fn test_moving_grid_slot_2d_minus_extent() -> u32 {
    return moving_grid_slot_2d(vec2i(-5i, -3i), vec2u(5u, 3u));
}

@expects(7u)
fn test_moving_grid_slot_2d_mixed_sign() -> u32 {
    return moving_grid_slot_2d(vec2i(7i, -2i), vec2u(5u, 3u));
}

@expects(9u)
fn test_moving_grid_slot_2d_below_minus_extent() -> u32 {
    return moving_grid_slot_2d(vec2i(-6i, 4i), vec2u(5u, 3u));
}

@expects(7u)
fn test_moving_grid_slot_2d_limits() -> u32 {
    return moving_grid_slot_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(26u)
fn test_moving_grid_slot_2d_limits_swapped() -> u32 {
    return moving_grid_slot_2d(vec2i((-2147483647i - 1i), 2147483647i), vec2u(7u, 4u));
}

@expects(4294901759u)
fn test_moving_grid_slot_2d_large() -> u32 {
    return moving_grid_slot_2d(vec2i(-1i, -1i), vec2u(65536u, 65535u));
}

@expects(0u)
fn test_moving_grid_slot_3d_origin() -> u32 {
    return moving_grid_slot_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(59u)
fn test_moving_grid_slot_3d_minus_one() -> u32 {
    return moving_grid_slot_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(26u)
fn test_moving_grid_slot_3d_mixed_sign() -> u32 {
    return moving_grid_slot_3d(vec3i(6i, -1i, 9i), vec3u(5u, 3u, 4u));
}

@expects(7u)
fn test_moving_grid_slot_3d_limits() -> u32 {
    return moving_grid_slot_3d(
            vec3i(2147483647i, (-2147483647i - 1i), (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(52u)
fn test_moving_grid_slot_3d_limits_swapped() -> u32 {
    return moving_grid_slot_3d(
            vec3i((-2147483647i - 1i), 2147483647i, 2147483647i),
            vec3u(5u, 3u, 4u),
        );
}

@expects(4293918719u)
fn test_moving_grid_slot_3d_large() -> u32 {
    return moving_grid_slot_3d(vec3i(-1i, -1i, -1i), vec3u(1024u, 1024u, 4095u));
}

const dims_2d = vec2u(4u, 3u);
const dims_3d = vec3u(2u, 3u, 2u);

// Visit cells in order of increasing `x` within each row. At the `i32` limit,
// addition wraps to the minimum so the tests can check that those coordinates
// fall outside the window.
fn window_cell_2d(window: vec2i, i: u32) -> vec2i {
    return window + vec2i(vec2u(i % 4u, i / 4u));
}

fn window_cell_3d(window: vec3i, i: u32) -> vec3i {
    return window + vec3i(vec3u(i % 2u, (i / 2u) % 3u, i / 6u));
}

// Give each cell with coordinates from -49 to 49 a unique tag. The tag
// identifies the cell that wrote a slot and leaves zero for missing cells.
fn tag_2d(cell: vec2i) -> u32 {
    return u32((cell.x + 50) * 100 + cell.y + 50);
}

fn tag_3d(cell: vec3i) -> u32 {
    return u32((cell.x + 50) * 10000 + (cell.y + 50) * 100 + cell.z + 50);
}

// Count the cells assigned to each slot, skipping coordinates beyond the
// edge of a cut-off window.
fn slot_uses_2d(window: vec2i) -> array<u32, 12> {
    var uses: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_2d(window, i);
        if moving_grid_contains_2d(cell, window, dims_2d) {
            uses[moving_grid_slot_2d(cell, dims_2d)]++;
        }
    }
    return uses;
}

// Store tags for the old window, then read the new window in cell order.
// Checking against `previous` leaves zero for cells that just entered.
fn read_after_move_2d(previous: vec2i, current: vec2i) -> array<u32, 12> {
    var slots: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_2d(previous, i);
        slots[moving_grid_slot_2d(cell, dims_2d)] = tag_2d(cell);
    }

    var values: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_2d(current, i);
        if moving_grid_contains_2d(cell, previous, dims_2d) {
            values[i] = slots[moving_grid_slot_2d(cell, dims_2d)];
        }
    }
    return values;
}

// Count the cells assigned to each slot, skipping coordinates beyond the
// edge of a cut-off window.
fn slot_uses_3d(window: vec3i) -> array<u32, 12> {
    var uses: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_3d(window, i);
        if moving_grid_contains_3d(cell, window, dims_3d) {
            uses[moving_grid_slot_3d(cell, dims_3d)]++;
        }
    }
    return uses;
}

// Store tags for the old window, then read the new window in cell order.
// Checking against `previous` leaves zero for cells that just entered.
fn read_after_move_3d(previous: vec3i, current: vec3i) -> array<u32, 12> {
    var slots: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_3d(previous, i);
        slots[moving_grid_slot_3d(cell, dims_3d)] = tag_3d(cell);
    }

    var values: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        let cell = window_cell_3d(current, i);
        if moving_grid_contains_3d(cell, previous, dims_3d) {
            values[i] = slots[moving_grid_slot_3d(cell, dims_3d)];
        }
    }
    return values;
}

// A full window should use each slot exactly once at any starting position.

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_2d_origin() -> array<u32, 12> {
    return slot_uses_2d(vec2i(0i, 0i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_2d_across_zero() -> array<u32, 12> {
    return slot_uses_2d(vec2i(-2i, -1i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_2d_negative() -> array<u32, 12> {
    return slot_uses_2d(vec2i(-7i, -11i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_2d_limits() -> array<u32, 12> {
    return slot_uses_2d(vec2i((-2147483647i - 1i), 2147483645i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_2d_limits_swapped() -> array<u32, 12> {
    return slot_uses_2d(vec2i(2147483644i, (-2147483647i - 1i)));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_3d_origin() -> array<u32, 12> {
    return slot_uses_3d(vec3i(0i, 0i, 0i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_3d_across_zero() -> array<u32, 12> {
    return slot_uses_3d(vec3i(-1i, -2i, -1i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_3d_negative() -> array<u32, 12> {
    return slot_uses_3d(vec3i(-7i, -11i, -4i));
}

@expects(array<u32, 12>(1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_uses_each_slot_once_3d_limits() -> array<u32, 12> {
    return slot_uses_3d(vec3i(2147483646i, (-2147483647i - 1i), 2147483646i));
}

// Only two columns fit in the `i32` range. Their `x` coordinates leave
// remainders 2 and 3 when divided by 4, so each row uses its last two slots.
@expects(array<u32, 12>(0u, 0u, 1u, 1u, 0u, 0u, 1u, 1u, 0u, 0u, 1u, 1u))
fn test_moving_grid_cut_off_window_2d() -> array<u32, 12> {
    return slot_uses_2d(vec2i(2147483646, 0));
}

// Only the layer at the largest `i32` fits. Its odd `z` coordinate selects
// the second half of the buffer.
@expects(array<u32, 12>(0u, 0u, 0u, 0u, 0u, 0u, 1u, 1u, 1u, 1u, 1u, 1u))
fn test_moving_grid_cut_off_window_3d() -> array<u32, 12> {
    return slot_uses_3d(vec3i(0, 0, 2147483647));
}

// Expected values follow the new window's cell order. Cells in the overlap
// keep their own tags. New cells must read as zero even though their slots
// still hold tags from cells that left.

@expects(array<u32, 12>(4950u, 5050u, 5150u, 0u, 4951u, 5051u, 5151u, 0u, 0u, 0u, 0u, 0u))
fn test_moving_grid_move_2d_forward() -> array<u32, 12> {
    return read_after_move_2d(vec2i(-2i, -1i), vec2i(-1i, 0i));
}

@expects(array<u32, 12>(0u, 0u, 0u, 0u, 0u, 4950u, 5050u, 5150u, 0u, 4951u, 5051u, 5151u))
fn test_moving_grid_move_2d_back() -> array<u32, 12> {
    return read_after_move_2d(vec2i(-1i, 0i), vec2i(-2i, -1i));
}

@expects(array<u32, 12>(0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u))
fn test_moving_grid_move_2d_no_overlap() -> array<u32, 12> {
    return read_after_move_2d(vec2i(-2i, -1i), vec2i(2i, -1i));
}

@expects(array<u32, 12>(504850u, 0u, 504950u, 0u, 505050u, 0u, 0u, 0u, 0u, 0u, 0u, 0u))
fn test_moving_grid_move_3d_forward() -> array<u32, 12> {
    return read_after_move_3d(vec3i(-1i, -2i, -1i), vec3i(0i, -2i, 0i));
}

@expects(array<u32, 12>(0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 504850u, 0u, 504950u))
fn test_moving_grid_move_3d_back() -> array<u32, 12> {
    return read_after_move_3d(vec3i(0i, -2i, 0i), vec3i(-1i, -3i, -1i));
}

@expects(array<u32, 12>(0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u))
fn test_moving_grid_move_3d_no_overlap() -> array<u32, 12> {
    return read_after_move_3d(vec3i(-1i, -2i, -1i), vec3i(-1i, -2i, 1i));
}

const large_dims = vec2u(7u, 5u);

// Give each cell in the old window a distinct value. Read the new window
// row by row, returning zero for cells outside the overlap.
fn read_after_large_move(previous: vec2i, current: vec2i) -> array<u32, 35> {
    var slots: array<u32, 35>;
    for(var i = 0u; i < 35u; i++) {
        let cell = previous + vec2i(vec2u(i % 7u, i / 7u));
        slots[moving_grid_slot_2d(cell, large_dims)] = tag_2d(cell);
    }

    var values: array<u32, 35>;
    for(var i = 0u; i < 35u; i++) {
        let cell = current + vec2i(vec2u(i % 7u, i / 7u));
        if moving_grid_contains_2d(cell, previous, large_dims) {
            values[i] = slots[moving_grid_slot_2d(cell, large_dims)];
        }
    }
    return values;
}

// Moving three cells forward along `x` and two along `y` exposes the
// last three columns and the last two rows. All must read as zero.
@expects(
    array<u32, 35>(
        4849u,
        4949u,
        5049u,
        5149u,
        0u,
        0u,
        0u,
        4850u,
        4950u,
        5050u,
        5150u,
        0u,
        0u,
        0u,
        4851u,
        4951u,
        5051u,
        5151u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
fn test_moving_grid_large_move_forward() -> array<u32, 35> {
    return read_after_large_move(vec2i(-5, -3), vec2i(-2, -1));
}

// Moving three cells back along `x` and two forward along `y` exposes
// the first three columns and the last two rows. All must read as zero.
@expects(
    array<u32, 35>(
        0u,
        0u,
        0u,
        4849u,
        4949u,
        5049u,
        5149u,
        0u,
        0u,
        0u,
        4850u,
        4950u,
        5050u,
        5150u,
        0u,
        0u,
        0u,
        4851u,
        4951u,
        5051u,
        5151u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
fn test_moving_grid_large_move_mixed() -> array<u32, 35> {
    return read_after_large_move(vec2i(-2, -3), vec2i(-5, -1));
}
