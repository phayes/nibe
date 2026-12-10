// Generated from src/shaders/memory/index.test.wesl.j2. Do not edit.
import nibe_gpu::memory::index::{
    flatten_2d,
    flatten_3d,
    flatten_4d,
    unflatten_2d,
    unflatten_3d,
    unflatten_4d
};

// Returns `vec2u(n / d, n % d)` for a nonzero `d` by binary long division. It
// uses only shifts, comparisons and subtraction, so it does not share any
// arithmetic with the `/` and `%` results it is compared with.
fn long_division(n: u32, d: u32) -> vec2u {
    var quotient = 0u;
    var remainder = 0u;
    for(var bit = 31i; bit >= 0i; bit--) {
        // Bring down the next bit of `n`. A bit shifted out of `remainder`
        // means it already exceeds any 32-bit divisor.
        let carry = remainder >> 31u;
        remainder = (remainder << 1u) | ((n >> u32(bit)) & 1u);
        if carry != 0u || remainder >= d {
            remainder -= d;
            quotient |= 1u << u32(bit);
        }
    }
    return vec2u(quotient, remainder);
}

// A constant `index` with one extent known only at run time, placed first and
// then later in `dims`. The last extent is large enough to hold any index.
@expects(vec4<bool>(true))
fn test_unflatten_constant_2147483649_by_lane(lane: u32) -> vec4<bool> {
    let d = lane + 1u;
    let split = long_division(2147483649u, d);
    let first_2d = all(unflatten_2d(2147483649u, vec2u(d, 4294967295u)) == vec2u(split.y, split.x));
    let first_3d = all(
            unflatten_3d(2147483649u, vec3u(d, 2u, 4294967295u))
            == vec3u(split.y, split.x & 1u, split.x >> 1u),
        );
    let second_3d =
        all(unflatten_3d(2147483649u, vec3u(1u, d, 4294967295u)) == vec3u(0u, split.y, split.x));
    let third_4d = all(
            unflatten_4d(2147483649u, vec4u(1u, 1u, d, 4294967295u))
            == vec4u(0u, 0u, split.y, split.x),
        );
    return vec4(first_2d, first_3d, second_3d, third_4d);
}

// A constant `index` with one extent known only at run time, placed first and
// then later in `dims`. The last extent is large enough to hold any index.
@expects(vec4<bool>(true))
fn test_unflatten_constant_4294967168_by_lane(lane: u32) -> vec4<bool> {
    let d = lane + 1u;
    let split = long_division(4294967168u, d);
    let first_2d = all(unflatten_2d(4294967168u, vec2u(d, 4294967295u)) == vec2u(split.y, split.x));
    let first_3d = all(
            unflatten_3d(4294967168u, vec3u(d, 2u, 4294967295u))
            == vec3u(split.y, split.x & 1u, split.x >> 1u),
        );
    let second_3d =
        all(unflatten_3d(4294967168u, vec3u(1u, d, 4294967295u)) == vec3u(0u, split.y, split.x));
    let third_4d = all(
            unflatten_4d(4294967168u, vec4u(1u, 1u, d, 4294967295u))
            == vec4u(0u, 0u, split.y, split.x),
        );
    return vec4(first_2d, first_3d, second_3d, third_4d);
}

// A constant `index` with one extent known only at run time, placed first and
// then later in `dims`. The last extent is large enough to hold any index.
@expects(vec4<bool>(true))
fn test_unflatten_constant_4294967291_by_lane(lane: u32) -> vec4<bool> {
    let d = lane + 1u;
    let split = long_division(4294967291u, d);
    let first_2d = all(unflatten_2d(4294967291u, vec2u(d, 4294967295u)) == vec2u(split.y, split.x));
    let first_3d = all(
            unflatten_3d(4294967291u, vec3u(d, 2u, 4294967295u))
            == vec3u(split.y, split.x & 1u, split.x >> 1u),
        );
    let second_3d =
        all(unflatten_3d(4294967291u, vec3u(1u, d, 4294967295u)) == vec3u(0u, split.y, split.x));
    let third_4d = all(
            unflatten_4d(4294967291u, vec4u(1u, 1u, d, 4294967295u))
            == vec4u(0u, 0u, split.y, split.x),
        );
    return vec4(first_2d, first_3d, second_3d, third_4d);
}

// A constant `index` with one extent known only at run time, placed first and
// then later in `dims`. The last extent is large enough to hold any index.
@expects(vec4<bool>(true))
fn test_unflatten_constant_4294967295_by_lane(lane: u32) -> vec4<bool> {
    let d = lane + 1u;
    let split = long_division(4294967295u, d);
    let first_2d = all(unflatten_2d(4294967295u, vec2u(d, 4294967295u)) == vec2u(split.y, split.x));
    let first_3d = all(
            unflatten_3d(4294967295u, vec3u(d, 2u, 4294967295u))
            == vec3u(split.y, split.x & 1u, split.x >> 1u),
        );
    let second_3d =
        all(unflatten_3d(4294967295u, vec3u(1u, d, 4294967295u)) == vec3u(0u, split.y, split.x));
    let third_4d = all(
            unflatten_4d(4294967295u, vec4u(1u, 1u, d, 4294967295u))
            == vec4u(0u, 0u, split.y, split.x),
        );
    return vec4(first_2d, first_3d, second_3d, third_4d);
}

// Each case is (name, coordinate, `dims`, linear index). Expected indices are
// hand-computed literals. Every shape has distinct extents per axis so that a
// swapped axis order changes the result.

@expects(0u)
fn test_flatten_2d_origin() -> u32 {
    return flatten_2d(vec2u(0u, 0u), vec2u(5u, 3u));
}

@expects(vec2u(0u, 0u))
fn test_unflatten_2d_origin() -> vec2u {
    return unflatten_2d(0u, vec2u(5u, 3u));
}

@expects(14u)
fn test_flatten_2d_max() -> u32 {
    return flatten_2d(vec2u(4u, 2u), vec2u(5u, 3u));
}

@expects(vec2u(4u, 2u))
fn test_unflatten_2d_max() -> vec2u {
    return unflatten_2d(14u, vec2u(5u, 3u));
}

@expects(1u)
fn test_flatten_2d_x_step() -> u32 {
    return flatten_2d(vec2u(1u, 0u), vec2u(5u, 3u));
}

@expects(vec2u(1u, 0u))
fn test_unflatten_2d_x_step() -> vec2u {
    return unflatten_2d(1u, vec2u(5u, 3u));
}

@expects(5u)
fn test_flatten_2d_y_step() -> u32 {
    return flatten_2d(vec2u(0u, 1u), vec2u(5u, 3u));
}

@expects(vec2u(0u, 1u))
fn test_unflatten_2d_y_step() -> vec2u {
    return unflatten_2d(5u, vec2u(5u, 3u));
}

@expects(4u)
fn test_flatten_2d_row_end() -> u32 {
    return flatten_2d(vec2u(4u, 0u), vec2u(5u, 3u));
}

@expects(vec2u(4u, 0u))
fn test_unflatten_2d_row_end() -> vec2u {
    return unflatten_2d(4u, vec2u(5u, 3u));
}

@expects(6u)
fn test_flatten_2d_unit_x() -> u32 {
    return flatten_2d(vec2u(0u, 6u), vec2u(1u, 7u));
}

@expects(vec2u(0u, 6u))
fn test_unflatten_2d_unit_x() -> vec2u {
    return unflatten_2d(6u, vec2u(1u, 7u));
}

@expects(6u)
fn test_flatten_2d_unit_y() -> u32 {
    return flatten_2d(vec2u(6u, 0u), vec2u(7u, 1u));
}

@expects(vec2u(6u, 0u))
fn test_unflatten_2d_unit_y() -> vec2u {
    return unflatten_2d(6u, vec2u(7u, 1u));
}

@expects(0u)
fn test_flatten_2d_unit_all() -> u32 {
    return flatten_2d(vec2u(0u, 0u), vec2u(1u, 1u));
}

@expects(vec2u(0u, 0u))
fn test_unflatten_2d_unit_all() -> vec2u {
    return unflatten_2d(0u, vec2u(1u, 1u));
}

@expects(124u)
fn test_flatten_2d_non_pow2() -> u32 {
    return flatten_2d(vec2u(7u, 9u), vec2u(13u, 11u));
}

@expects(vec2u(7u, 9u))
fn test_unflatten_2d_non_pow2() -> vec2u {
    return unflatten_2d(124u, vec2u(13u, 11u));
}

@expects(4294901759u)
fn test_flatten_2d_large() -> u32 {
    return flatten_2d(vec2u(65535u, 65534u), vec2u(65536u, 65535u));
}

@expects(vec2u(65535u, 65534u))
fn test_unflatten_2d_large() -> vec2u {
    return unflatten_2d(4294901759u, vec2u(65536u, 65535u));
}

@expects(4294967294u)
fn test_flatten_2d_large_full() -> u32 {
    return flatten_2d(vec2u(65536u, 65534u), vec2u(65537u, 65535u));
}

@expects(vec2u(65536u, 65534u))
fn test_unflatten_2d_large_full() -> vec2u {
    return unflatten_2d(4294967294u, vec2u(65537u, 65535u));
}

@expects(4294967294u)
fn test_flatten_2d_large_x() -> u32 {
    return flatten_2d(vec2u(4294967294u, 0u), vec2u(4294967295u, 1u));
}

@expects(vec2u(4294967294u, 0u))
fn test_unflatten_2d_large_x() -> vec2u {
    return unflatten_2d(4294967294u, vec2u(4294967295u, 1u));
}

@expects(4294967294u)
fn test_flatten_2d_large_y() -> u32 {
    return flatten_2d(vec2u(0u, 4294967294u), vec2u(1u, 4294967295u));
}

@expects(vec2u(0u, 4294967294u))
fn test_unflatten_2d_large_y() -> vec2u {
    return unflatten_2d(4294967294u, vec2u(1u, 4294967295u));
}

@expects(0u)
fn test_flatten_3d_origin() -> u32 {
    return flatten_3d(vec3u(0u, 0u, 0u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_unflatten_3d_origin() -> vec3u {
    return unflatten_3d(0u, vec3u(5u, 3u, 4u));
}

@expects(59u)
fn test_flatten_3d_max() -> u32 {
    return flatten_3d(vec3u(4u, 2u, 3u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 3u))
fn test_unflatten_3d_max() -> vec3u {
    return unflatten_3d(59u, vec3u(5u, 3u, 4u));
}

@expects(1u)
fn test_flatten_3d_x_step() -> u32 {
    return flatten_3d(vec3u(1u, 0u, 0u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(1u, 0u, 0u))
fn test_unflatten_3d_x_step() -> vec3u {
    return unflatten_3d(1u, vec3u(5u, 3u, 4u));
}

@expects(5u)
fn test_flatten_3d_y_step() -> u32 {
    return flatten_3d(vec3u(0u, 1u, 0u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 1u, 0u))
fn test_unflatten_3d_y_step() -> vec3u {
    return unflatten_3d(5u, vec3u(5u, 3u, 4u));
}

@expects(15u)
fn test_flatten_3d_z_step() -> u32 {
    return flatten_3d(vec3u(0u, 0u, 1u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(0u, 0u, 1u))
fn test_unflatten_3d_z_step() -> vec3u {
    return unflatten_3d(15u, vec3u(5u, 3u, 4u));
}

@expects(14u)
fn test_flatten_3d_plane_end() -> u32 {
    return flatten_3d(vec3u(4u, 2u, 0u), vec3u(5u, 3u, 4u));
}

@expects(vec3u(4u, 2u, 0u))
fn test_unflatten_3d_plane_end() -> vec3u {
    return unflatten_3d(14u, vec3u(5u, 3u, 4u));
}

@expects(41u)
fn test_flatten_3d_unit_x() -> u32 {
    return flatten_3d(vec3u(0u, 5u, 6u), vec3u(1u, 6u, 7u));
}

@expects(vec3u(0u, 5u, 6u))
fn test_unflatten_3d_unit_x() -> vec3u {
    return unflatten_3d(41u, vec3u(1u, 6u, 7u));
}

@expects(41u)
fn test_flatten_3d_unit_y() -> u32 {
    return flatten_3d(vec3u(5u, 0u, 6u), vec3u(6u, 1u, 7u));
}

@expects(vec3u(5u, 0u, 6u))
fn test_unflatten_3d_unit_y() -> vec3u {
    return unflatten_3d(41u, vec3u(6u, 1u, 7u));
}

@expects(41u)
fn test_flatten_3d_unit_z() -> u32 {
    return flatten_3d(vec3u(5u, 6u, 0u), vec3u(6u, 7u, 1u));
}

@expects(vec3u(5u, 6u, 0u))
fn test_unflatten_3d_unit_z() -> vec3u {
    return unflatten_3d(41u, vec3u(6u, 7u, 1u));
}

@expects(0u)
fn test_flatten_3d_unit_all() -> u32 {
    return flatten_3d(vec3u(0u, 0u, 0u), vec3u(1u, 1u, 1u));
}

@expects(vec3u(0u, 0u, 0u))
fn test_unflatten_3d_unit_all() -> vec3u {
    return unflatten_3d(0u, vec3u(1u, 1u, 1u));
}

@expects(779u)
fn test_flatten_3d_non_pow2() -> u32 {
    return flatten_3d(vec3u(12u, 4u, 5u), vec3u(13u, 11u, 7u));
}

@expects(vec3u(12u, 4u, 5u))
fn test_unflatten_3d_non_pow2() -> vec3u {
    return unflatten_3d(779u, vec3u(13u, 11u, 7u));
}

@expects(3348940703u)
fn test_flatten_3d_large_inner() -> u32 {
    return flatten_3d(vec3u(3u, 100u, 200u), vec3u(65537u, 255u, 257u));
}

@expects(vec3u(3u, 100u, 200u))
fn test_unflatten_3d_large_inner() -> vec3u {
    return unflatten_3d(3348940703u, vec3u(65537u, 255u, 257u));
}

@expects(4294967294u)
fn test_flatten_3d_large_full() -> u32 {
    return flatten_3d(vec3u(65536u, 254u, 256u), vec3u(65537u, 255u, 257u));
}

@expects(vec3u(65536u, 254u, 256u))
fn test_unflatten_3d_large_full() -> vec3u {
    return unflatten_3d(4294967294u, vec3u(65537u, 255u, 257u));
}

@expects(4294967294u)
fn test_flatten_3d_large_z() -> u32 {
    return flatten_3d(vec3u(0u, 0u, 4294967294u), vec3u(1u, 1u, 4294967295u));
}

@expects(vec3u(0u, 0u, 4294967294u))
fn test_unflatten_3d_large_z() -> vec3u {
    return unflatten_3d(4294967294u, vec3u(1u, 1u, 4294967295u));
}

// Unflatten only requires `index` < product of `dims`, so it also supports grids
// whose product is 2^32 or more. Flatten cannot index those, so these cases
// are separate from the shared ones above.

@expects(vec2u(65535u, 65535u))
fn test_unflatten_2d_wide_product_2_32() -> vec2u {
    return unflatten_2d(4294967295u, vec2u(65536u, 65536u));
}

@expects(vec2u(67295u, 42949u))
fn test_unflatten_2d_wide_non_pow2() -> vec2u {
    return unflatten_2d(4294967295u, vec2u(100000u, 50000u));
}

@expects(vec3u(65535u, 65535u, 0u))
fn test_unflatten_3d_wide_product_2_33() -> vec3u {
    return unflatten_3d(4294967295u, vec3u(65536u, 65536u, 2u));
}

@expects(vec3u(65535u, 255u, 255u))
fn test_unflatten_3d_wide_z_nonzero() -> vec3u {
    return unflatten_3d(4294967295u, vec3u(65536u, 256u, 1000u));
}

@expects(vec3u(123u, 100u, 133u))
fn test_unflatten_3d_wide_non_pow2() -> vec3u {
    return unflatten_3d(4000000123u, vec3u(100000u, 300u, 200u));
}

// Unflattens every lane index for fixed shapes whose products cover the
// largest workgroup size, 1024. A coordinate that lies inside the shape and
// satisfies the row-major formula, written here with literal strides, is the
// unique correct answer. Power-of-two shapes are checked against shifts and
// masks instead.
@expects(vec4<bool>(true))
fn test_unflatten_lane_indices(lane: u32) -> vec4<bool> {
    let a = unflatten_2d(lane, vec2u(37u, 29u));
    let a_ok = all(a < vec2u(37u, 29u)) && a.x + 37u * a.y == lane;

    let b = unflatten_3d(lane, vec3u(7u, 13u, 12u));
    let b_ok = all(b < vec3u(7u, 13u, 12u)) && b.x + 7u * b.y + 91u * b.z == lane;

    let c = unflatten_2d(lane, vec2u(16u, 64u));
    let c_ok = all(c == vec2u(lane & 15u, lane >> 4u));

    let d = unflatten_3d(lane, vec3u(8u, 4u, 32u));
    let d_ok = all(d == vec3u(lane & 7u, (lane >> 3u) & 3u, lane >> 5u));

    return vec4(a_ok, b_ok, c_ok, d_ok);
}

// Cases contain a name, `coord`, `dims`, and expected linear `index`. The same
// literal values check both conversion directions, including steps along each
// axis, grid edges, sizes of one, and large indices.

@expects(0u)
fn test_flatten_4d_origin() -> u32 {
    return flatten_4d(vec4u(0u, 0u, 0u, 0u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(0u, 0u, 0u, 0u))
fn test_unflatten_4d_origin() -> vec4u {
    return unflatten_4d(0u, vec4u(5u, 3u, 4u, 2u));
}

@expects(119u)
fn test_flatten_4d_max() -> u32 {
    return flatten_4d(vec4u(4u, 2u, 3u, 1u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(4u, 2u, 3u, 1u))
fn test_unflatten_4d_max() -> vec4u {
    return unflatten_4d(119u, vec4u(5u, 3u, 4u, 2u));
}

@expects(1u)
fn test_flatten_4d_x_step() -> u32 {
    return flatten_4d(vec4u(1u, 0u, 0u, 0u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(1u, 0u, 0u, 0u))
fn test_unflatten_4d_x_step() -> vec4u {
    return unflatten_4d(1u, vec4u(5u, 3u, 4u, 2u));
}

@expects(5u)
fn test_flatten_4d_y_step() -> u32 {
    return flatten_4d(vec4u(0u, 1u, 0u, 0u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(0u, 1u, 0u, 0u))
fn test_unflatten_4d_y_step() -> vec4u {
    return unflatten_4d(5u, vec4u(5u, 3u, 4u, 2u));
}

@expects(15u)
fn test_flatten_4d_z_step() -> u32 {
    return flatten_4d(vec4u(0u, 0u, 1u, 0u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(0u, 0u, 1u, 0u))
fn test_unflatten_4d_z_step() -> vec4u {
    return unflatten_4d(15u, vec4u(5u, 3u, 4u, 2u));
}

@expects(60u)
fn test_flatten_4d_w_step() -> u32 {
    return flatten_4d(vec4u(0u, 0u, 0u, 1u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(0u, 0u, 0u, 1u))
fn test_unflatten_4d_w_step() -> vec4u {
    return unflatten_4d(60u, vec4u(5u, 3u, 4u, 2u));
}

@expects(59u)
fn test_flatten_4d_volume_end() -> u32 {
    return flatten_4d(vec4u(4u, 2u, 3u, 0u), vec4u(5u, 3u, 4u, 2u));
}

@expects(vec4u(4u, 2u, 3u, 0u))
fn test_unflatten_4d_volume_end() -> vec4u {
    return unflatten_4d(59u, vec4u(5u, 3u, 4u, 2u));
}

@expects(125u)
fn test_flatten_4d_unit_x() -> u32 {
    return flatten_4d(vec4u(0u, 5u, 6u, 2u), vec4u(1u, 6u, 7u, 3u));
}

@expects(vec4u(0u, 5u, 6u, 2u))
fn test_unflatten_4d_unit_x() -> vec4u {
    return unflatten_4d(125u, vec4u(1u, 6u, 7u, 3u));
}

@expects(125u)
fn test_flatten_4d_unit_y() -> u32 {
    return flatten_4d(vec4u(5u, 0u, 6u, 2u), vec4u(6u, 1u, 7u, 3u));
}

@expects(vec4u(5u, 0u, 6u, 2u))
fn test_unflatten_4d_unit_y() -> vec4u {
    return unflatten_4d(125u, vec4u(6u, 1u, 7u, 3u));
}

@expects(125u)
fn test_flatten_4d_unit_z() -> u32 {
    return flatten_4d(vec4u(5u, 6u, 0u, 2u), vec4u(6u, 7u, 1u, 3u));
}

@expects(vec4u(5u, 6u, 0u, 2u))
fn test_unflatten_4d_unit_z() -> vec4u {
    return unflatten_4d(125u, vec4u(6u, 7u, 1u, 3u));
}

@expects(125u)
fn test_flatten_4d_unit_w() -> u32 {
    return flatten_4d(vec4u(5u, 6u, 2u, 0u), vec4u(6u, 7u, 3u, 1u));
}

@expects(vec4u(5u, 6u, 2u, 0u))
fn test_unflatten_4d_unit_w() -> vec4u {
    return unflatten_4d(125u, vec4u(6u, 7u, 3u, 1u));
}

@expects(0u)
fn test_flatten_4d_unit_all() -> u32 {
    return flatten_4d(vec4u(0u, 0u, 0u, 0u), vec4u(1u, 1u, 1u, 1u));
}

@expects(vec4u(0u, 0u, 0u, 0u))
fn test_unflatten_4d_unit_all() -> vec4u {
    return unflatten_4d(0u, vec4u(1u, 1u, 1u, 1u));
}

@expects(2781u)
fn test_flatten_4d_non_pow2() -> u32 {
    return flatten_4d(vec4u(12u, 4u, 5u, 2u), vec4u(13u, 11u, 7u, 3u));
}

@expects(vec4u(12u, 4u, 5u, 2u))
fn test_unflatten_4d_non_pow2() -> vec4u {
    return unflatten_4d(2781u, vec4u(13u, 11u, 7u, 3u));
}

@expects(3348940703u)
fn test_flatten_4d_large_inner() -> u32 {
    return flatten_4d(vec4u(3u, 100u, 200u, 0u), vec4u(65537u, 255u, 257u, 1u));
}

@expects(vec4u(3u, 100u, 200u, 0u))
fn test_unflatten_4d_large_inner() -> vec4u {
    return unflatten_4d(3348940703u, vec4u(65537u, 255u, 257u, 1u));
}

@expects(4211016959u)
fn test_flatten_4d_large_full() -> u32 {
    return flatten_4d(vec4u(255u, 254u, 256u, 250u), vec4u(256u, 255u, 257u, 251u));
}

@expects(vec4u(255u, 254u, 256u, 250u))
fn test_unflatten_4d_large_full() -> vec4u {
    return unflatten_4d(4211016959u, vec4u(256u, 255u, 257u, 251u));
}

@expects(4294967294u)
fn test_flatten_4d_large_w() -> u32 {
    return flatten_4d(vec4u(0u, 0u, 0u, 4294967294u), vec4u(1u, 1u, 1u, 4294967295u));
}

@expects(vec4u(0u, 0u, 0u, 4294967294u))
fn test_unflatten_4d_large_w() -> vec4u {
    return unflatten_4d(4294967294u, vec4u(1u, 1u, 1u, 4294967295u));
}

// Cases contain a name, `index`, `dims`, and expected `coord`. These grids
// have more elements than `u32` can count, but `unflatten_4d` still accepts any
// `u32` index within them. Such grid sizes are outside `flatten_4d`'s contract.

@expects(vec4u(65535u, 65535u, 0u, 0u))
fn test_unflatten_4d_wide_product_2_33() -> vec4u {
    return unflatten_4d(4294967295u, vec4u(65536u, 65536u, 2u, 1u));
}

@expects(vec4u(255u, 255u, 255u, 255u))
fn test_unflatten_4d_wide_product_over_2_32() -> vec4u {
    return unflatten_4d(4294967295u, vec4u(256u, 256u, 256u, 1000u));
}

@expects(vec4u(123u, 100u, 133u, 66u))
fn test_unflatten_4d_wide_non_pow2() -> vec4u {
    return unflatten_4d(4000000123u, vec4u(1000u, 300u, 200u, 100u));
}

@expects(vec4u(67295u, 4u, 135u, 20u))
fn test_unflatten_4d_wide_mixed() -> vec4u {
    return unflatten_4d(4294967295u, vec4u(100000u, 7u, 300u, 90u));
}

// Each invocation converts its lane index to coordinates in two fixed grids.
// Both grids hold at least 1024 elements, covering the largest tested workgroup.
// The first check requires coordinates inside the grid that reconstruct the
// original index using known strides. The second uses shifts and masks to
// compute the expected coordinates independently.
@expects(vec2<bool>(true))
fn test_unflatten_4d_lane_indices(lane: u32) -> vec2<bool> {
    let a = unflatten_4d(lane, vec4u(5u, 3u, 7u, 11u));
    let a_ok = all(a < vec4u(5u, 3u, 7u, 11u)) && a.x + 5u * a.y + 15u * a.z + 105u * a.w == lane;

    let b = unflatten_4d(lane, vec4u(4u, 2u, 8u, 16u));
    let b_ok = all(b == vec4u(lane & 3u, (lane >> 2u) & 1u, (lane >> 3u) & 7u, lane >> 6u));

    return vec2(a_ok, b_ok);
}
