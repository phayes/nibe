// Generated from src/shaders/memory/stride.test.wesl.j2. Do not edit.
import nibe_gpu::memory::stride::{
    border_index_2d,
    border_index_3d,
    clamp_index_2d,
    clamp_index_3d,
    mirror_clamp_index_2d,
    mirror_clamp_index_3d,
    mirror_index_2d,
    mirror_index_3d,
    reflect_index_2d,
    reflect_index_3d,
    strides_2d,
    strides_3d,
    strides_4d,
    wrap_index_2d,
    wrap_index_3d
};

// Each case gives a name, grid sizes (`dims`), and expected `strides`.
// Fixed expected values check axis order, axes of size one, large grids, and
// strides that overflow and wrap modulo 2^32. The `last_ignored` cases show
// that every stride can fit in `u32` even when the total element count does not.
// The `zero` cases check how an axis of size zero affects later strides.

@expects(vec2u(1u, 65536u))
fn test_strides_2d_last_ignored() -> vec2u {
    return strides_2d(vec2u(65536u, 65536u));
}

@expects(vec2u(1u, 0u))
fn test_strides_2d_zero_x() -> vec2u {
    return strides_2d(vec2u(0u, 7u));
}

@expects(vec2u(1u, 7u))
fn test_strides_2d_zero_y() -> vec2u {
    return strides_2d(vec2u(7u, 0u));
}

@expects(vec3u(1u, 65536u, 4294901760u))
fn test_strides_3d_last_ignored() -> vec3u {
    return strides_3d(vec3u(65536u, 65535u, 4294967295u));
}

@expects(vec3u(1u, 0u, 0u))
fn test_strides_3d_zero_x() -> vec3u {
    return strides_3d(vec3u(0u, 3u, 4u));
}

@expects(vec3u(1u, 5u, 0u))
fn test_strides_3d_zero_y() -> vec3u {
    return strides_3d(vec3u(5u, 0u, 4u));
}

@expects(vec3u(1u, 5u, 15u))
fn test_strides_3d_zero_z() -> vec3u {
    return strides_3d(vec3u(5u, 3u, 0u));
}

@expects(vec3u(1u, 65536u, 0u))
fn test_strides_3d_zero_z_wraps() -> vec3u {
    return strides_3d(vec3u(65536u, 65536u, 0u));
}

@expects(vec4u(1u, 256u, 65280u, 16776960u))
fn test_strides_4d_last_ignored() -> vec4u {
    return strides_4d(vec4u(256u, 255u, 257u, 4294967295u));
}

@expects(vec4u(1u, 5u, 0u, 0u))
fn test_strides_4d_zero_y() -> vec4u {
    return strides_4d(vec4u(5u, 0u, 4u, 2u));
}

@expects(vec4u(1u, 5u, 15u, 0u))
fn test_strides_4d_zero_z() -> vec4u {
    return strides_4d(vec4u(5u, 3u, 0u, 2u));
}

@expects(vec4u(1u, 5u, 15u, 60u))
fn test_strides_4d_zero_w() -> vec4u {
    return strides_4d(vec4u(5u, 3u, 4u, 0u));
}

@expects(vec2u(1u, 5u))
fn test_strides_2d_small() -> vec2u {
    return strides_2d(vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_strides_2d_unit_x() -> vec2u {
    return strides_2d(vec2u(1u, 7u));
}

@expects(vec2u(1u, 7u))
fn test_strides_2d_unit_y() -> vec2u {
    return strides_2d(vec2u(7u, 1u));
}

@expects(vec2u(1u, 1u))
fn test_strides_2d_unit_all() -> vec2u {
    return strides_2d(vec2u(1u, 1u));
}

@expects(vec2u(1u, 4294967295u))
fn test_strides_2d_large() -> vec2u {
    return strides_2d(vec2u(4294967295u, 1u));
}

@expects(vec3u(1u, 5u, 15u))
fn test_strides_3d_small() -> vec3u {
    return strides_3d(vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 1u, 6u))
fn test_strides_3d_unit_x() -> vec3u {
    return strides_3d(vec3u(1u, 6u, 7u));
}

@expects(vec3u(1u, 6u, 6u))
fn test_strides_3d_unit_y() -> vec3u {
    return strides_3d(vec3u(6u, 1u, 7u));
}

@expects(vec3u(1u, 6u, 42u))
fn test_strides_3d_unit_z() -> vec3u {
    return strides_3d(vec3u(6u, 7u, 1u));
}

@expects(vec3u(1u, 1u, 1u))
fn test_strides_3d_unit_all() -> vec3u {
    return strides_3d(vec3u(1u, 1u, 1u));
}

@expects(vec3u(1u, 65537u, 16711935u))
fn test_strides_3d_large() -> vec3u {
    return strides_3d(vec3u(65537u, 255u, 257u));
}

@expects(vec3u(1u, 65536u, 65536u))
fn test_strides_3d_wraps() -> vec3u {
    return strides_3d(vec3u(65536u, 65537u, 9u));
}

@expects(vec4u(1u, 5u, 15u, 60u))
fn test_strides_4d_small() -> vec4u {
    return strides_4d(vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(1u, 13u, 143u, 1001u))
fn test_strides_4d_non_pow2() -> vec4u {
    return strides_4d(vec4u(13u, 11u, 7u, 3u));
}

@expects(vec4u(1u, 1u, 6u, 42u))
fn test_strides_4d_unit_x() -> vec4u {
    return strides_4d(vec4u(1u, 6u, 7u, 3u));
}

@expects(vec4u(1u, 6u, 6u, 42u))
fn test_strides_4d_unit_y() -> vec4u {
    return strides_4d(vec4u(6u, 1u, 7u, 3u));
}

@expects(vec4u(1u, 6u, 42u, 42u))
fn test_strides_4d_unit_z() -> vec4u {
    return strides_4d(vec4u(6u, 7u, 1u, 3u));
}

@expects(vec4u(1u, 6u, 42u, 126u))
fn test_strides_4d_unit_w() -> vec4u {
    return strides_4d(vec4u(6u, 7u, 3u, 1u));
}

@expects(vec4u(1u, 1u, 1u, 1u))
fn test_strides_4d_unit_all() -> vec4u {
    return strides_4d(vec4u(1u, 1u, 1u, 1u));
}

@expects(vec4u(1u, 256u, 65280u, 16776960u))
fn test_strides_4d_large() -> vec4u {
    return strides_4d(vec4u(256u, 255u, 257u, 251u));
}

@expects(vec4u(1u, 65536u, 0u, 0u))
fn test_strides_4d_wraps() -> vec4u {
    return strides_4d(vec4u(65536u, 65536u, 3u, 1u));
}

// Cases contain a name, signed `coord`, `dims`, and expected wrapped coordinate.
// They cover both edges, repeated wraps, extreme signed coordinates, and grid
// sizes above the `i32` range (the `huge` cases).

@expects(vec2u(0u, 0u))
fn test_wrap_index_2d_origin() -> vec2u {
    return wrap_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_wrap_index_2d_last() -> vec2u {
    return wrap_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_wrap_index_2d_minus_one() -> vec2u {
    return wrap_index_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_wrap_index_2d_at_extent() -> vec2u {
    return wrap_index_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_wrap_index_2d_minus_extent() -> vec2u {
    return wrap_index_2d(vec2i(-5i, -3i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_wrap_index_2d_below_minus_extent() -> vec2u {
    return wrap_index_2d(vec2i(-6i, -4i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_wrap_index_2d_mixed_sign() -> vec2u {
    return wrap_index_2d(vec2i(-2i, 7i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 2u))
fn test_wrap_index_2d_far() -> vec2u {
    return wrap_index_2d(vec2i(1234567i, -1234567i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 1u))
fn test_wrap_index_2d_i32_limits() -> vec2u {
    return wrap_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(5u, 3u))
fn test_wrap_index_2d_i32_limits_swapped() -> vec2u {
    return wrap_index_2d(vec2i((-2147483647i - 1i), 2147483647i), vec2u(7u, 4u));
}

@expects(vec2u(0u, 0u))
fn test_wrap_index_2d_unit_all() -> vec2u {
    return wrap_index_2d(vec2i(-7i, 9i), vec2u(1u, 1u));
}

@expects(vec2u(0u, 6u))
fn test_wrap_index_2d_unit_x() -> vec2u {
    return wrap_index_2d(vec2i(-1i, -1i), vec2u(1u, 7u));
}

@expects(vec2u(4294967294u, 2147483647u))
fn test_wrap_index_2d_huge() -> vec2u {
    return wrap_index_2d(vec2i(-1i, 2147483647i), vec2u(4294967295u, 4294967295u));
}

@expects(vec2u(852516352u, 2147483647u))
fn test_wrap_index_2d_huge_min() -> vec2u {
    return wrap_index_2d(vec2i((-2147483647i - 1i), -1i), vec2u(3000000000u, 2147483648u));
}

@expects(vec2u(0u, 1u))
fn test_wrap_index_2d_huge_exact() -> vec2u {
    return wrap_index_2d(vec2i((-2147483647i - 1i), -2147483647i), vec2u(2147483648u, 2147483648u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_wrap_index_3d_origin() -> vec3u {
    return wrap_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_wrap_index_3d_last() -> vec3u {
    return wrap_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_wrap_index_3d_minus_one() -> vec3u {
    return wrap_index_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_wrap_index_3d_at_extent() -> vec3u {
    return wrap_index_3d(vec3i(5i, 3i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_wrap_index_3d_minus_extent() -> vec3u {
    return wrap_index_3d(vec3i(-5i, -3i, -4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 2u, 1u))
fn test_wrap_index_3d_mixed_sign() -> vec3u {
    return wrap_index_3d(vec3i(6i, -1i, 9i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(2u, 2u, 1u))
fn test_wrap_index_3d_far() -> vec3u {
    return wrap_index_3d(vec3i(1234567i, -1234567i, -1234567i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(2u, 1u, 0u))
fn test_wrap_index_3d_i32_limits() -> vec3u {
    return wrap_index_3d(
            vec3i(2147483647i, (-2147483647i - 1i), (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(vec3u(1u, 1u, 3u))
fn test_wrap_index_3d_i32_max() -> vec3u {
    return wrap_index_3d(vec3i(-1000000007i, 2147483647i, 2147483647i), vec3u(7u, 7u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_wrap_index_3d_unit_all() -> vec3u {
    return wrap_index_3d(vec3i(-7i, 9i, (-2147483647i - 1i)), vec3u(1u, 1u, 1u));
}

@expects(vec3u(5u, 6u, 0u))
fn test_wrap_index_3d_unit_z() -> vec3u {
    return wrap_index_3d(vec3i(-1i, -1i, -1i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(4294967294u, 2147483647u, 2147483647u))
fn test_wrap_index_3d_huge() -> vec3u {
    return wrap_index_3d(
            vec3i(-1i, (-2147483647i - 1i), 2147483647i),
            vec3u(4294967295u, 4294967295u, 4294967295u),
        );
}

// Each lane tests different coordinates, including values far outside the grid.
// A correct wrapped result lies inside the grid and differs from `coord` by a
// whole multiple of the grid size on each axis. Together, these checks identify
// exactly one valid result.
@expects(vec2<bool>(true))
fn test_wrap_index_lane_sweep(lane: u32) -> vec2<bool> {
    let step = i32(lane);

    let a_coord = vec2i(step - 500i, 300i - 3i * step);
    let a = wrap_index_2d(a_coord, vec2u(7u, 13u));
    let a_ok = all(a < vec2u(7u, 13u)) && all((a_coord - vec2i(a)) % vec2i(7i, 13i) == vec2i(0i));

    let b_coord = vec3i(step - 500i, 300i - 3i * step, 5i * step - 2000i);
    let b = wrap_index_3d(b_coord, vec3u(7u, 13u, 4u));
    let b_ok = all(b < vec3u(7u, 13u, 4u))
        && all((b_coord - vec3i(b)) % vec3i(7i, 13i, 4i) == vec3i(0i));

    return vec2(a_ok, b_ok);
}

// Cases contain a name, signed `coord`, `dims`, and expected clamped coordinate.
// They check that coordinates inside the grid stay unchanged and those outside
// move to the nearest edge, including extreme signed values and grid sizes
// above the `i32` range (the `huge` cases).

@expects(vec2u(0u, 0u))
fn test_clamp_index_2d_origin() -> vec2u {
    return clamp_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_clamp_index_2d_last() -> vec2u {
    return clamp_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_clamp_index_2d_inside() -> vec2u {
    return clamp_index_2d(vec2i(3i, 1i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_clamp_index_2d_minus_one() -> vec2u {
    return clamp_index_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_clamp_index_2d_at_extent() -> vec2u {
    return clamp_index_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 2u))
fn test_clamp_index_2d_mixed() -> vec2u {
    return clamp_index_2d(vec2i(-2i, 7i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 0u))
fn test_clamp_index_2d_mixed_swapped() -> vec2u {
    return clamp_index_2d(vec2i(7i, -2i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 0u))
fn test_clamp_index_2d_far() -> vec2u {
    return clamp_index_2d(vec2i(1234567i, -1234567i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 0u))
fn test_clamp_index_2d_i32_limits() -> vec2u {
    return clamp_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(0u, 2u))
fn test_clamp_index_2d_i32_limits_swapped() -> vec2u {
    return clamp_index_2d(vec2i((-2147483647i - 1i), 2147483647i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_clamp_index_2d_unit_all() -> vec2u {
    return clamp_index_2d(vec2i(-7i, 9i), vec2u(1u, 1u));
}

@expects(vec2u(0u, 3u))
fn test_clamp_index_2d_unit_x() -> vec2u {
    return clamp_index_2d(vec2i(3i, 3i), vec2u(1u, 7u));
}

@expects(vec2u(2147483647u, 0u))
fn test_clamp_index_2d_huge() -> vec2u {
    return clamp_index_2d(vec2i(2147483647i, -1i), vec2u(4294967295u, 3000000000u));
}

@expects(vec2u(2147483647u, 2147483646u))
fn test_clamp_index_2d_huge_edge() -> vec2u {
    return clamp_index_2d(vec2i(2147483647i, 2147483647i), vec2u(2147483648u, 2147483647u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_clamp_index_3d_origin() -> vec3u {
    return clamp_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_clamp_index_3d_last() -> vec3u {
    return clamp_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(3u, 1u, 2u))
fn test_clamp_index_3d_inside() -> vec3u {
    return clamp_index_3d(vec3i(3i, 1i, 2i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_clamp_index_3d_minus_one() -> vec3u {
    return clamp_index_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_clamp_index_3d_at_extent() -> vec3u {
    return clamp_index_3d(vec3i(5i, 3i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 0u, 2u))
fn test_clamp_index_3d_mixed() -> vec3u {
    return clamp_index_3d(vec3i(6i, -1i, 2i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 2u, 3u))
fn test_clamp_index_3d_far() -> vec3u {
    return clamp_index_3d(vec3i(-1234567i, 1234567i, 1234567i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 0u, 3u))
fn test_clamp_index_3d_i32_limits() -> vec3u {
    return clamp_index_3d(vec3i(2147483647i, (-2147483647i - 1i), 2147483647i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_clamp_index_3d_unit_all() -> vec3u {
    return clamp_index_3d(vec3i(-7i, 9i, 2147483647i), vec3u(1u, 1u, 1u));
}

@expects(vec3u(3u, 3u, 0u))
fn test_clamp_index_3d_unit_z() -> vec3u {
    return clamp_index_3d(vec3i(3i, 3i, 3i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(2147483647u, 0u, 5u))
fn test_clamp_index_3d_huge() -> vec3u {
    return clamp_index_3d(
            vec3i(2147483647i, (-2147483647i - 1i), 5i),
            vec3u(4294967295u, 4294967295u, 4294967295u),
        );
}

// Cases contain a name, signed `coord`, `dims`, and expected mirrored
// coordinate, all worked out by hand. With `dims` of 5 and 3, the `x` axis
// repeats every 10 indices and the `y` axis every 6. Cases beyond the first
// edge (`minus_two`, `past_extent`, the `period` cases and `mixed_parity`)
// separate mirroring from clamping and wrapping. The `mixed_parity` cases put
// each axis on a run with a different direction. The `huge` cases use grid
// sizes above the `i32` range and runs next to the `u32` limit.

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_origin() -> vec2u {
    return mirror_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_index_2d_last() -> vec2u {
    return mirror_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_minus_one() -> vec2u {
    return mirror_index_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_mirror_index_2d_minus_two() -> vec2u {
    return mirror_index_2d(vec2i(-2i, -2i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_index_2d_at_extent() -> vec2u {
    return mirror_index_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_mirror_index_2d_past_extent() -> vec2u {
    return mirror_index_2d(vec2i(6i, 4i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_period_end() -> vec2u {
    return mirror_index_2d(vec2i(9i, 5i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_period() -> vec2u {
    return mirror_index_2d(vec2i(10i, 6i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_mirror_index_2d_period_next() -> vec2u {
    return mirror_index_2d(vec2i(11i, 7i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_index_2d_minus_extent() -> vec2u {
    return mirror_index_2d(vec2i(-5i, -3i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_index_2d_below_minus_extent() -> vec2u {
    return mirror_index_2d(vec2i(-6i, -4i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_minus_period() -> vec2u {
    return mirror_index_2d(vec2i(-10i, -6i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_below_minus_period() -> vec2u {
    return mirror_index_2d(vec2i(-11i, -7i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 0u))
fn test_mirror_index_2d_mixed_parity() -> vec2u {
    return mirror_index_2d(vec2i(6i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 1u))
fn test_mirror_index_2d_mixed_parity_swapped() -> vec2u {
    return mirror_index_2d(vec2i(-6i, 4i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 0u))
fn test_mirror_index_2d_far() -> vec2u {
    return mirror_index_2d(vec2i(1234567i, -1234567i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 1u))
fn test_mirror_index_2d_i32_limits() -> vec2u {
    return mirror_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(1u, 0u))
fn test_mirror_index_2d_i32_limits_swapped() -> vec2u {
    return mirror_index_2d(vec2i((-2147483647i - 1i), 2147483647i), vec2u(7u, 4u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_index_2d_unit_all() -> vec2u {
    return mirror_index_2d(vec2i(-7i, 9i), vec2u(1u, 1u));
}

@expects(vec2u(0u, 1u))
fn test_mirror_index_2d_unit_x() -> vec2u {
    return mirror_index_2d(vec2i(-1i, -2i), vec2u(1u, 7u));
}

@expects(vec2u(0u, 2147483647u))
fn test_mirror_index_2d_huge() -> vec2u {
    return mirror_index_2d(vec2i(-1i, (-2147483647i - 1i)), vec2u(4294967295u, 2147483648u));
}

@expects(vec2u(2147483646u, 2147483646u))
fn test_mirror_index_2d_huge_backwards() -> vec2u {
    return mirror_index_2d(
            vec2i(2147483647i, (-2147483647i - 1i)),
            vec2u(2147483647u, 2147483647u),
        );
}

@expects(vec2u(2147483647u, 5u))
fn test_mirror_index_2d_huge_inside() -> vec2u {
    return mirror_index_2d(vec2i(2147483647i, 5i), vec2u(4294967295u, 3000000000u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_index_3d_origin() -> vec3u {
    return mirror_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_index_3d_last() -> vec3u {
    return mirror_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_index_3d_minus_one() -> vec3u {
    return mirror_index_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 1u, 1u))
fn test_mirror_index_3d_minus_two() -> vec3u {
    return mirror_index_3d(vec3i(-2i, -2i, -2i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_index_3d_at_extent() -> vec3u {
    return mirror_index_3d(vec3i(5i, 3i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(3u, 1u, 2u))
fn test_mirror_index_3d_past_extent() -> vec3u {
    return mirror_index_3d(vec3i(6i, 4i, 5i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_index_3d_period_end() -> vec3u {
    return mirror_index_3d(vec3i(9i, 5i, 7i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_index_3d_period() -> vec3u {
    return mirror_index_3d(vec3i(10i, 6i, 8i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_index_3d_minus_extent() -> vec3u {
    return mirror_index_3d(vec3i(-5i, -3i, -4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 1u, 3u))
fn test_mirror_index_3d_mixed_parity() -> vec3u {
    return mirror_index_3d(vec3i(-6i, 7i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(2u, 1u, 0u))
fn test_mirror_index_3d_i32_limits() -> vec3u {
    return mirror_index_3d(
            vec3i(2147483647i, (-2147483647i - 1i), (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_index_3d_unit_all() -> vec3u {
    return mirror_index_3d(vec3i(-7i, 9i, (-2147483647i - 1i)), vec3u(1u, 1u, 1u));
}

@expects(vec3u(1u, 5u, 0u))
fn test_mirror_index_3d_unit_z() -> vec3u {
    return mirror_index_3d(vec3i(-2i, 5i, -1i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(0u, 2147483647u, 2147483646u))
fn test_mirror_index_3d_huge() -> vec3u {
    return mirror_index_3d(
            vec3i(-1i, (-2147483647i - 1i), 2147483647i),
            vec3u(4294967295u, 4294967295u, 2147483647u),
        );
}

// Each lane tests different coordinates, including values far outside the grid.
// Mirror-repeat addressing repeats every `2 * dims` indices, and within one
// repeat index `i` and index `2 * dims - 1 - i` land on the same texel. So a
// correct result `r` lies inside the grid, and either `coord - r` or
// `coord + r + 1` is a whole multiple of `2 * dims` on each axis. Together,
// these checks identify exactly one valid result.
//
// Each result is also compared with the Vulkan specification's mirrored-repeat
// formula, `(size - 1) - mirror((i mod 2 * size) - size)`, where `mod` is
// nonnegative and `mirror(n)` is `n` for `n >= 0` and `-(1 + n)` otherwise.
// The sizes are small, so `2 * size` and every intermediate value fit in `i32`.
@expects(vec4<bool>(true))
fn test_mirror_index_lane_sweep(lane: u32) -> vec4<bool> {
    let step = i32(lane);

    let a_coord = vec2i(step - 500i, 300i - 3i * step);
    let a_dims = vec2i(7i, 13i);
    let a = vec2i(mirror_index_2d(a_coord, vec2u(a_dims)));
    let a_period = 2i * a_dims;
    let a_ok = all(a < a_dims) && all(a >= vec2i(0i)) && all(
            ((a_coord - a) % a_period == vec2i(0i)) | ((a_coord + a + 1i) % a_period == vec2i(0i)),
        );
    let a_vulkan = all(a == vulkan_mirrored_repeat_2d(a_coord, a_dims));

    let b_coord = vec3i(step - 500i, 300i - 3i * step, 5i * step - 2000i);
    let b_dims = vec3i(7i, 13i, 4i);
    let b = vec3i(mirror_index_3d(b_coord, vec3u(b_dims)));
    let b_period = 2i * b_dims;
    let b_ok = all(b < b_dims) && all(b >= vec3i(0i)) && all(
            ((b_coord - b) % b_period == vec3i(0i)) | ((b_coord + b + 1i) % b_period == vec3i(0i)),
        );
    let b_vulkan = all(b == vulkan_mirrored_repeat_3d(b_coord, b_dims));

    return vec4(a_ok, a_vulkan, b_ok, b_vulkan);
}

// Vulkan's mirrored-repeat wrapping for one axis, for `size` up to 2^30.
fn vulkan_mirrored_repeat(i: i32, size: i32) -> i32 {
    // Nonnegative remainder of `i` by `2 * size`.
    let period = 2i * size;
    let m = ((i % period) + period) % period;

    // Vulkan's `mirror` helper applied to `m - size`.
    let n = m - size;
    let mirrored = select(-(1i + n), n, n >= 0i);
    return (size - 1i) - mirrored;
}

fn vulkan_mirrored_repeat_2d(coord: vec2i, size: vec2i) -> vec2i {
    return vec2i(vulkan_mirrored_repeat(coord.x, size.x), vulkan_mirrored_repeat(coord.y, size.y));
}

fn vulkan_mirrored_repeat_3d(coord: vec3i, size: vec3i) -> vec3i {
    return vec3i(
            vulkan_mirrored_repeat(coord.x, size.x),
            vulkan_mirrored_repeat(coord.y, size.y),
            vulkan_mirrored_repeat(coord.z, size.z),
        );
}

// Cases contain a name, signed `coord`, `dims`, and expected reflected
// coordinate, all worked out by hand. With `dims` of 5 and 3, the `x` axis
// repeats every 8 indices and the `y` axis every 4. `minus_one` and
// `at_extent` separate reflect-101 from mirror-repeat, which repeats the edge
// element. The `period` cases separate it from clamping and wrapping, and the
// `mixed_parity` cases put each axis on a run with a different direction. The
// `unit` cases check that an axis of size one gives zero even on odd runs and
// next to a larger axis. The `huge` cases use grid sizes above the `i32`
// range, with `i32` limits landing next to a run boundary.

@expects(vec2u(0u, 0u))
fn test_reflect_index_2d_origin() -> vec2u {
    return reflect_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_reflect_index_2d_last() -> vec2u {
    return reflect_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_reflect_index_2d_minus_one() -> vec2u {
    return reflect_index_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 2u))
fn test_reflect_index_2d_minus_two() -> vec2u {
    return reflect_index_2d(vec2i(-2i, -2i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_reflect_index_2d_at_extent() -> vec2u {
    return reflect_index_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 0u))
fn test_reflect_index_2d_past_extent() -> vec2u {
    return reflect_index_2d(vec2i(6i, 4i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_reflect_index_2d_period() -> vec2u {
    return reflect_index_2d(vec2i(8i, 4i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_reflect_index_2d_period_next() -> vec2u {
    return reflect_index_2d(vec2i(9i, 5i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_reflect_index_2d_minus_extent() -> vec2u {
    return reflect_index_2d(vec2i(-5i, -3i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_reflect_index_2d_minus_period() -> vec2u {
    return reflect_index_2d(vec2i(-8i, -4i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_reflect_index_2d_below_minus_period() -> vec2u {
    return reflect_index_2d(vec2i(-9i, -5i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 1u))
fn test_reflect_index_2d_mixed_parity() -> vec2u {
    return reflect_index_2d(vec2i(6i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(2u, 1u))
fn test_reflect_index_2d_mixed_parity_swapped() -> vec2u {
    return reflect_index_2d(vec2i(-10i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_reflect_index_2d_far() -> vec2u {
    return reflect_index_2d(vec2i(1234567i, -1234567i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 0u))
fn test_reflect_index_2d_i32_limits() -> vec2u {
    return reflect_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(0u, 1u))
fn test_reflect_index_2d_unit_x() -> vec2u {
    return reflect_index_2d(vec2i(7i, -1i), vec2u(1u, 3u));
}

@expects(vec2u(0u, 1u))
fn test_reflect_index_2d_unit_x_limits() -> vec2u {
    return reflect_index_2d(vec2i((-2147483647i - 1i), 2147483647i), vec2u(1u, 5u));
}

@expects(vec2u(0u, 0u))
fn test_reflect_index_2d_unit_all() -> vec2u {
    return reflect_index_2d(vec2i(-7i, 9i), vec2u(1u, 1u));
}

@expects(vec2u(1u, 1u))
fn test_reflect_index_2d_size_two() -> vec2u {
    return reflect_index_2d(vec2i(-1i, 3i), vec2u(2u, 2u));
}

@expects(vec2u(0u, 0u))
fn test_reflect_index_2d_size_two_even() -> vec2u {
    return reflect_index_2d(vec2i(2i, -4i), vec2u(2u, 2u));
}

@expects(vec2u(2147483648u, 2147483646u))
fn test_reflect_index_2d_huge() -> vec2u {
    return reflect_index_2d(
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(2147483649u, 2147483648u),
        );
}

@expects(vec2u(2147483645u, 1u))
fn test_reflect_index_2d_huge_backwards() -> vec2u {
    return reflect_index_2d(vec2i(2147483647i, 2147483647i), vec2u(2147483647u, 1073741825u));
}

@expects(vec2u(2147483647u, 5u))
fn test_reflect_index_2d_huge_inside() -> vec2u {
    return reflect_index_2d(vec2i(2147483647i, 5i), vec2u(4294967295u, 3000000000u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_reflect_index_3d_origin() -> vec3u {
    return reflect_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_reflect_index_3d_last() -> vec3u {
    return reflect_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 1u, 1u))
fn test_reflect_index_3d_minus_one() -> vec3u {
    return reflect_index_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(3u, 1u, 2u))
fn test_reflect_index_3d_at_extent() -> vec3u {
    return reflect_index_3d(vec3i(5i, 3i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_reflect_index_3d_period() -> vec3u {
    return reflect_index_3d(vec3i(8i, 4i, 6i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(2u, 1u, 3u))
fn test_reflect_index_3d_mixed_parity() -> vec3u {
    return reflect_index_3d(vec3i(6i, -1i, 9i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 0u, 2u))
fn test_reflect_index_3d_i32_limits() -> vec3u {
    return reflect_index_3d(
            vec3i(2147483647i, (-2147483647i - 1i), (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(vec3u(2u, 5u, 0u))
fn test_reflect_index_3d_unit_z() -> vec3u {
    return reflect_index_3d(vec3i(-2i, 5i, -7i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_reflect_index_3d_unit_all() -> vec3u {
    return reflect_index_3d(vec3i(-7i, 9i, (-2147483647i - 1i)), vec3u(1u, 1u, 1u));
}

@expects(vec3u(1u, 4u, 1u))
fn test_reflect_index_3d_size_two() -> vec3u {
    return reflect_index_3d(vec3i(-3i, 4i, 1i), vec3u(2u, 5u, 2u));
}

@expects(vec3u(2147483648u, 2147483647u, 2147483646u))
fn test_reflect_index_3d_huge() -> vec3u {
    return reflect_index_3d(
            vec3i((-2147483647i - 1i), 2147483647i, (-2147483647i - 1i)),
            vec3u(2147483649u, 4294967295u, 2147483648u),
        );
}

// Padded sequences published in other libraries' documentation, used as
// expected values that don't come from this library. Each case gives a name,
// the function, the axis size, the first coordinate, and the expected indices
// for consecutive coordinates from there. NumPy's `reflect` and PyTorch's
// reflection padding match `reflect_index`; NumPy's `symmetric` matches
// `mirror_index`. The 2D tests vary `x` and the 3D tests vary `z`, with the
// other axes held inside the grid.

@expects(array<u32, 10>(2u, 1u, 0u, 1u, 2u, 3u, 4u, 3u, 2u, 1u))
fn test_reflect_index_numpy_reflect_2d() -> array<u32, 10> {
    var result: array<u32, 10>;
    for(var i = 0i; i < 10i; i++) {
        let index = reflect_index_2d(vec2i(-2i + i, 1i), vec2u(5u, 3u));
        result[i] = index.x;
    }
    return result;
}

@expects(array<u32, 10>(2u, 1u, 0u, 1u, 2u, 3u, 4u, 3u, 2u, 1u))
fn test_reflect_index_numpy_reflect_3d() -> array<u32, 10> {
    var result: array<u32, 10>;
    for(var i = 0i; i < 10i; i++) {
        let index = reflect_index_3d(vec3i(2i, 1i, -2i + i), vec3u(3u, 3u, 5u));
        result[i] = index.z;
    }
    return result;
}

@expects(array<u32, 8>(2u, 1u, 0u, 1u, 2u, 3u, 2u, 1u))
fn test_reflect_index_pytorch_reflection_pad_2d() -> array<u32, 8> {
    var result: array<u32, 8>;
    for(var i = 0i; i < 8i; i++) {
        let index = reflect_index_2d(vec2i(-2i + i, 1i), vec2u(4u, 3u));
        result[i] = index.x;
    }
    return result;
}

@expects(array<u32, 8>(2u, 1u, 0u, 1u, 2u, 3u, 2u, 1u))
fn test_reflect_index_pytorch_reflection_pad_3d() -> array<u32, 8> {
    var result: array<u32, 8>;
    for(var i = 0i; i < 8i; i++) {
        let index = reflect_index_3d(vec3i(2i, 1i, -2i + i), vec3u(3u, 3u, 4u));
        result[i] = index.z;
    }
    return result;
}

@expects(array<u32, 10>(1u, 0u, 0u, 1u, 2u, 3u, 4u, 4u, 3u, 2u))
fn test_mirror_index_numpy_symmetric_2d() -> array<u32, 10> {
    var result: array<u32, 10>;
    for(var i = 0i; i < 10i; i++) {
        let index = mirror_index_2d(vec2i(-2i + i, 1i), vec2u(5u, 3u));
        result[i] = index.x;
    }
    return result;
}

@expects(array<u32, 10>(1u, 0u, 0u, 1u, 2u, 3u, 4u, 4u, 3u, 2u))
fn test_mirror_index_numpy_symmetric_3d() -> array<u32, 10> {
    var result: array<u32, 10>;
    for(var i = 0i; i < 10i; i++) {
        let index = mirror_index_3d(vec3i(2i, 1i, -2i + i), vec3u(3u, 3u, 5u));
        result[i] = index.z;
    }
    return result;
}

// Each lane tests different coordinates, including values far outside the grid.
// Reflect-101 repeats every `2 * (dims - 1)` indices, and within one repeat
// index `i` and index `-i` land on the same element. So a correct result `r`
// lies inside the grid, and either `coord - r` or `coord + r` is a whole
// multiple of `2 * (dims - 1)` on each axis. Together, these checks identify
// exactly one valid result.
//
// Each result is also compared with a reference that takes the nonnegative
// remainder `m` of the coordinate by the period, then the nearer of `m` and
// `period - m`. The sizes are small, so every intermediate value fits in `i32`.
@expects(vec4<bool>(true))
fn test_reflect_index_lane_sweep(lane: u32) -> vec4<bool> {
    let step = i32(lane);

    let a_coord = vec2i(step - 500i, 300i - 3i * step);
    let a_dims = vec2i(7i, 13i);
    let a = vec2i(reflect_index_2d(a_coord, vec2u(a_dims)));
    let a_period = 2i * (a_dims - 1i);
    let a_ok = all(a < a_dims) && all(a >= vec2i(0i))
        && all(((a_coord - a) % a_period == vec2i(0i)) | ((a_coord + a) % a_period == vec2i(0i)));
    let a_ref = all(a == reflect_101_reference_2d(a_coord, a_dims));

    let b_coord = vec3i(step - 500i, 300i - 3i * step, 5i * step - 2000i);
    let b_dims = vec3i(7i, 13i, 2i);
    let b = vec3i(reflect_index_3d(b_coord, vec3u(b_dims)));
    let b_period = 2i * (b_dims - 1i);
    let b_ok = all(b < b_dims) && all(b >= vec3i(0i))
        && all(((b_coord - b) % b_period == vec3i(0i)) | ((b_coord + b) % b_period == vec3i(0i)));
    let b_ref = all(b == reflect_101_reference_3d(b_coord, b_dims));

    return vec4(a_ok, a_ref, b_ok, b_ref);
}

// Reflect-101 for one axis, for `size` from 2 up to 2^30.
fn reflect_101_reference(i: i32, size: i32) -> i32 {
    let period = 2i * (size - 1i);
    let m = ((i % period) + period) % period;
    return min(m, period - m);
}

fn reflect_101_reference_2d(coord: vec2i, size: vec2i) -> vec2i {
    return vec2i(reflect_101_reference(coord.x, size.x), reflect_101_reference(coord.y, size.y));
}

fn reflect_101_reference_3d(coord: vec3i, size: vec3i) -> vec3i {
    return vec3i(
            reflect_101_reference(coord.x, size.x),
            reflect_101_reference(coord.y, size.y),
            reflect_101_reference(coord.z, size.z),
        );
}

// Cases contain a name, signed `coord`, `dims`, and expected coordinate, all
// worked out by hand. `minus_two` separates mirror-clamp from clamping. The
// `past_extent` and `below_minus_extent_two` cases separate it from
// mirror-repeat, which would turn back into the grid there. The `huge` cases
// use grid sizes above the `i32` range.

@expects(vec2u(0u, 0u))
fn test_mirror_clamp_index_2d_origin() -> vec2u {
    return mirror_clamp_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_last() -> vec2u {
    return mirror_clamp_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_mirror_clamp_index_2d_inside() -> vec2u {
    return mirror_clamp_index_2d(vec2i(3i, 1i), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_clamp_index_2d_minus_one() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-1i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 1u))
fn test_mirror_clamp_index_2d_minus_two() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-2i, -2i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_minus_extent() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-5i, -3i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_below_minus_extent() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-6i, -4i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_below_minus_extent_two() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-7i, -5i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_at_extent() -> vec2u {
    return mirror_clamp_index_2d(vec2i(5i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_past_extent() -> vec2u {
    return mirror_clamp_index_2d(vec2i(6i, 4i), vec2u(5u, 3u));
}

@expects(vec2u(1u, 2u))
fn test_mirror_clamp_index_2d_mixed() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-2i, 7i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_mixed_swapped() -> vec2u {
    return mirror_clamp_index_2d(vec2i(7i, -3i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_far() -> vec2u {
    return mirror_clamp_index_2d(vec2i(1234567i, -1234567i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_mirror_clamp_index_2d_i32_limits() -> vec2u {
    return mirror_clamp_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_mirror_clamp_index_2d_unit_all() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-7i, 9i), vec2u(1u, 1u));
}

@expects(vec2u(0u, 1u))
fn test_mirror_clamp_index_2d_unit_x() -> vec2u {
    return mirror_clamp_index_2d(vec2i(-1i, -2i), vec2u(1u, 7u));
}

@expects(vec2u(2147483647u, 2147483647u))
fn test_mirror_clamp_index_2d_huge() -> vec2u {
    return mirror_clamp_index_2d(
            vec2i((-2147483647i - 1i), 2147483647i),
            vec2u(4294967295u, 3000000000u),
        );
}

@expects(vec2u(2147483647u, 2147483646u))
fn test_mirror_clamp_index_2d_huge_edge() -> vec2u {
    return mirror_clamp_index_2d(
            vec2i((-2147483647i - 1i), (-2147483647i - 1i)),
            vec2u(2147483648u, 2147483647u),
        );
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_clamp_index_3d_origin() -> vec3u {
    return mirror_clamp_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_last() -> vec3u {
    return mirror_clamp_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_clamp_index_3d_minus_one() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-1i, -1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 1u, 1u))
fn test_mirror_clamp_index_3d_minus_two() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-2i, -2i, -2i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_minus_extent() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-5i, -3i, -4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_at_extent() -> vec3u {
    return mirror_clamp_index_3d(vec3i(5i, 3i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_past_extent() -> vec3u {
    return mirror_clamp_index_3d(vec3i(6i, 4i, 5i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_below_minus_extent_two() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-7i, -5i, -6i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(2u, 1u, 3u))
fn test_mirror_clamp_index_3d_mixed() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-3i, 1i, 9i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_mirror_clamp_index_3d_i32_limits() -> vec3u {
    return mirror_clamp_index_3d(
            vec3i(2147483647i, (-2147483647i - 1i), (-2147483647i - 1i)),
            vec3u(5u, 3u, 4u),
        );
}

@expects(vec3u(0u, 0u, 0u))
fn test_mirror_clamp_index_3d_unit_all() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-7i, 9i, (-2147483647i - 1i)), vec3u(1u, 1u, 1u));
}

@expects(vec3u(1u, 5u, 0u))
fn test_mirror_clamp_index_3d_unit_z() -> vec3u {
    return mirror_clamp_index_3d(vec3i(-2i, 5i, -1i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(2147483647u, 2147483647u, 0u))
fn test_mirror_clamp_index_3d_huge() -> vec3u {
    return mirror_clamp_index_3d(
            vec3i((-2147483647i - 1i), 2147483647i, -1i),
            vec3u(4294967295u, 4294967295u, 2147483647u),
        );
}

// Each lane tests a different coordinate. Across the workgroup sizes, the
// coordinates cover all four zones of each axis: below `-dims`, the mirrored
// zone from `-dims` to `-1`, inside the grid, and at or beyond `dims`. Each
// result is compared with a reference that handles the four zones separately.
@expects(vec2<bool>(true))
fn test_mirror_clamp_index_lane_sweep(lane: u32) -> vec2<bool> {
    let step = i32(lane);

    let a_coord = vec2i(step - 40i, 30i - step);
    let a_dims = vec2i(13i, 29i);
    let a = vec2i(mirror_clamp_index_2d(a_coord, vec2u(a_dims)));
    let a_ok = all(a == mirror_clamp_reference_2d(a_coord, a_dims));

    let b_coord = vec3i(step - 40i, 30i - step, 2i * step - 25i);
    let b_dims = vec3i(13i, 29i, 6i);
    let b = vec3i(mirror_clamp_index_3d(b_coord, vec3u(b_dims)));
    let b_ok = all(b == mirror_clamp_reference_3d(b_coord, b_dims));

    return vec2(a_ok, b_ok);
}

// Mirror-clamp-to-edge for one axis, one zone at a time.
fn mirror_clamp_reference(i: i32, size: i32) -> i32 {
    if i >= size {
        return size - 1i;
    }
    if i >= 0i {
        return i;
    }
    if i >= -size {
        return -1i - i;
    }
    return size - 1i;
}

fn mirror_clamp_reference_2d(coord: vec2i, size: vec2i) -> vec2i {
    return vec2i(mirror_clamp_reference(coord.x, size.x), mirror_clamp_reference(coord.y, size.y));
}

fn mirror_clamp_reference_3d(coord: vec3i, size: vec3i) -> vec3i {
    return vec3i(
            mirror_clamp_reference(coord.x, size.x),
            mirror_clamp_reference(coord.y, size.y),
            mirror_clamp_reference(coord.z, size.z),
        );
}

// Cases contain a name, signed `coord`, `dims`, and expected result, all
// worked out by hand. An outside coordinate gives `0xffffffff` in every
// component, written as `4294967295` so the constant's value is checked too.
// Single-axis cases (`minus_one_y`, `at_extent_z`) check that one outside
// component replaces the whole result. The `huge` cases use grid sizes above
// the `i32` range, where a negative component reinterpreted as unsigned would
// fall below `dims` without its own sign test.

@expects(vec2u(0u, 0u))
fn test_border_index_2d_origin() -> vec2u {
    return border_index_2d(vec2i(0i, 0i), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_border_index_2d_last() -> vec2u {
    return border_index_2d(vec2i(4i, 2i), vec2u(5u, 3u));
}

@expects(vec2u(3u, 1u))
fn test_border_index_2d_inside() -> vec2u {
    return border_index_2d(vec2i(3i, 1i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_minus_one_x() -> vec2u {
    return border_index_2d(vec2i(-1i, 1i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_minus_one_y() -> vec2u {
    return border_index_2d(vec2i(2i, -1i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_at_extent_x() -> vec2u {
    return border_index_2d(vec2i(5i, 1i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_at_extent_y() -> vec2u {
    return border_index_2d(vec2i(2i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_both_outside() -> vec2u {
    return border_index_2d(vec2i(-1i, 3i), vec2u(5u, 3u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_i32_limits() -> vec2u {
    return border_index_2d(vec2i(2147483647i, (-2147483647i - 1i)), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_border_index_2d_unit_all() -> vec2u {
    return border_index_2d(vec2i(0i, 0i), vec2u(1u, 1u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_unit_at_extent() -> vec2u {
    return border_index_2d(vec2i(1i, 0i), vec2u(1u, 1u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_unit_minus_one() -> vec2u {
    return border_index_2d(vec2i(0i, -1i), vec2u(1u, 1u));
}

@expects(vec2u(2147483647u, 0u))
fn test_border_index_2d_huge_inside() -> vec2u {
    return border_index_2d(vec2i(2147483647i, 0i), vec2u(4294967295u, 1u));
}

@expects(vec2u(2147483647u, 2147483646u))
fn test_border_index_2d_huge_edge() -> vec2u {
    return border_index_2d(vec2i(2147483647i, 2147483646i), vec2u(2147483648u, 2147483647u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_huge_at_extent() -> vec2u {
    return border_index_2d(vec2i(0i, 2147483647i), vec2u(1u, 2147483647u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_huge_minus_two() -> vec2u {
    return border_index_2d(vec2i(-2i, 0i), vec2u(4294967295u, 1u));
}

@expects(vec2u(4294967295u, 4294967295u))
fn test_border_index_2d_huge_i32_min() -> vec2u {
    return border_index_2d(vec2i(0i, (-2147483647i - 1i)), vec2u(1u, 2147483649u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_border_index_3d_origin() -> vec3u {
    return border_index_3d(vec3i(0i, 0i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_border_index_3d_last() -> vec3u {
    return border_index_3d(vec3i(4i, 2i, 3i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(3u, 1u, 2u))
fn test_border_index_3d_inside() -> vec3u {
    return border_index_3d(vec3i(3i, 1i, 2i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_minus_one_z() -> vec3u {
    return border_index_3d(vec3i(1i, 1i, -1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_at_extent_z() -> vec3u {
    return border_index_3d(vec3i(1i, 1i, 4i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_at_extent_y() -> vec3u {
    return border_index_3d(vec3i(1i, 3i, 1i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_i32_limits() -> vec3u {
    return border_index_3d(vec3i((-2147483647i - 1i), 2147483647i, 0i), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_border_index_3d_unit_all() -> vec3u {
    return border_index_3d(vec3i(0i, 0i, 0i), vec3u(1u, 1u, 1u));
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_unit_z() -> vec3u {
    return border_index_3d(vec3i(5i, 6i, 1i), vec3u(6u, 7u, 1u));
}

@expects(vec3u(2147483647u, 2147483647u, 5u))
fn test_border_index_3d_huge_inside() -> vec3u {
    return border_index_3d(
            vec3i(2147483647i, 2147483647i, 5i),
            vec3u(4294967295u, 4294967295u, 4294967295u),
        );
}

@expects(vec3u(4294967295u, 4294967295u, 4294967295u))
fn test_border_index_3d_huge_minus_two() -> vec3u {
    return border_index_3d(vec3i(0i, 0i, -2i), vec3u(1u, 1u, 4294967295u));
}

// Each lane tests a different coordinate. Each axis cycles from `-1` through
// the grid to `dims`, with cycle lengths 7, 5 and 4: every axis crosses both
// edges within its first 7 lanes. The cycle lengths share no factors, so
// within 35 lanes (2D) and 140 lanes (3D) every combination of inside, below
// and beyond across the axes appears. Each result is compared with a reference
// that tests each axis with signed arithmetic.
@expects(vec2<bool>(true))
fn test_border_index_lane_sweep(lane: u32) -> vec2<bool> {
    let step = i32(lane);

    let a_coord = vec2i(step % 7i - 1i, step % 5i - 1i);
    let a_dims = vec2i(5i, 3i);
    let a = border_index_2d(a_coord, vec2u(a_dims));
    let a_ok = all(a == border_reference_2d(a_coord, a_dims));

    let b_coord = vec3i(step % 7i - 1i, step % 5i - 1i, step % 4i - 1i);
    let b_dims = vec3i(5i, 3i, 2i);
    let b = border_index_3d(b_coord, vec3u(b_dims));
    let b_ok = all(b == border_reference_3d(b_coord, b_dims));

    return vec2(a_ok, b_ok);
}

// True when `i` is a valid index on an axis of `size` elements.
fn border_reference_inside(i: i32, size: i32) -> bool {
    return i >= 0i && i < size;
}

fn border_reference_2d(coord: vec2i, size: vec2i) -> vec2u {
    if border_reference_inside(coord.x, size.x) && border_reference_inside(coord.y, size.y) {
        return vec2u(coord);
    }
    return vec2u(4294967295u);
}

fn border_reference_3d(coord: vec3i, size: vec3i) -> vec3u {
    if border_reference_inside(coord.x, size.x) && border_reference_inside(coord.y, size.y)
        && border_reference_inside(coord.z, size.z) {
        return vec3u(coord);
    }
    return vec3u(4294967295u);
}
