// Generated from src/shaders/spatial/morton.test.wesl.j2. Do not edit.
import nibe_gpu::bits::interleave::{deinterleave_2d, deinterleave_3d};
import nibe_gpu::spatial::morton::{
    morton_cell_range_2d,
    morton_cell_range_3d,
    morton_code_2d,
    morton_code_3d,
    morton_code_shifted_2d,
    morton_code_shifted_3d,
    morton_code_shifted_cell_2d,
    morton_code_shifted_cell_3d,
    morton_common_level_2d,
    morton_common_level_3d
};

// Each row gives a test name, `point`, `low`, `high`, and the expected code.
// Expected codes were computed outside Nibe: the cell from the documented
// `f32` formula, then the code one bit at a time from the documented bit
// positions (bit `i` of x, y, z goes to bit `3i`, `3i + 1`, `3i + 2` in 3D,
// and bit `i` of x, y goes to bit `2i`, `2i + 1` in 2D). Most test names give
// the cell. Every point other than a box corner or a clamped coordinate
// sits at least 0.05 of a cell away from a cell boundary, well beyond the
// rounding error at these cell counts.

// In the box from 0 to 1024, the cell is the point's integer part. A box
// 2^-102 wide is used as given: its point is
// 100.5, 700.5, and 5.5 cells in.

@expects(0x0u)
fn test_morton_code_3d_low_corner_is_zero() -> u32 {
    return morton_code_3d(vec3f(0.0), vec3f(0.0), vec3f(1024.0));
}

@expects(0x3FFFFFFFu)
fn test_morton_code_3d_high_corner_sets_bits_0_to_29() -> u32 {
    return morton_code_3d(vec3f(1024.0), vec3f(0.0), vec3f(1024.0));
}

@expects(0x29249249u)
fn test_morton_code_3d_cell_1023_0_512() -> u32 {
    return morton_code_3d(vec3f(1023.5, 0.25, 512.5), vec3f(0.0), vec3f(1024.0));
}

@expects(0x111u)
fn test_morton_code_3d_cell_1_2_4() -> u32 {
    return morton_code_3d(vec3f(1.5, 2.5, 4.5), vec3f(0.0), vec3f(1024.0));
}

@expects(0x38000000u)
fn test_morton_code_3d_just_above_centre_of_signed_box() -> u32 {
    return morton_code_3d(vec3f(0.001), vec3f(-1.0), vec3f(1.0));
}

@expects(0x37924924u)
fn test_morton_code_3d_cell_256_768_1023() -> u32 {
    return morton_code_3d(vec3f(-0.499, 0.501, 0.999), vec3f(-1.0), vec3f(1.0));
}

@expects(0x32C92492u)
fn test_morton_code_3d_outside_clamps_to_cell_0_1023_640() -> u32 {
    return morton_code_3d(vec3f(-5.0, 7.0, 0.251), vec3f(-1.0), vec3f(1.0));
}

@expects(0x0A000000u)
fn test_morton_code_3d_flat_z_axis_cell_512_256_0() -> u32 {
    return morton_code_3d(vec3f(4.002, 2.002, 7.0), vec3f(0.0, 0.0, 5.0), vec3f(8.0, 8.0, 5.0));
}

@expects(0x0E52E2A2u)
fn test_morton_code_3d_uneven_box_cell_552_405_370() -> u32 {
    return morton_code_3d(
            vec3f(3.7, -12.25, 101.3),
            vec3f(-2.5, -40.0, 17.0),
            vec3f(9.0, 30.0, 250.0),
        );
}

@expects(0x00FB191Au)
fn test_morton_code_3d_uneven_box_cell_146_227_236() -> u32 {
    return morton_code_3d(vec3f(0.1, 0.2, 0.3), vec3f(0.0), vec3f(0.7, 0.9, 1.3));
}

@expects(0x1045A5C4u)
fn test_morton_code_3d_smallest_box_cell_100_700_5() -> u32 {
    return morton_code_3d(
            vec3f(1.9355596e-32, 1.3491139e-31, 1.0592615e-33),
            vec3f(0.0),
            vec3f(1.9721523e-31),
        );
}

// In the box from 0 to 65536, the cell is the point's integer part.

@expects(0x0u)
fn test_morton_code_2d_low_corner_is_zero() -> u32 {
    return morton_code_2d(vec2f(0.0), vec2f(0.0), vec2f(65536.0));
}

@expects(0xFFFFFFFFu)
fn test_morton_code_2d_high_corner_sets_every_bit() -> u32 {
    return morton_code_2d(vec2f(65536.0), vec2f(0.0), vec2f(65536.0));
}

@expects(0x55555555u)
fn test_morton_code_2d_last_x_cell_sets_even_bits() -> u32 {
    return morton_code_2d(vec2f(65535.5, 0.0), vec2f(0.0), vec2f(65536.0));
}

@expects(0xAAAAAAAAu)
fn test_morton_code_2d_last_y_cell_sets_odd_bits() -> u32 {
    return morton_code_2d(vec2f(0.0, 65535.5), vec2f(0.0), vec2f(65536.0));
}

@expects(0x27u)
fn test_morton_code_2d_cell_3_5() -> u32 {
    return morton_code_2d(vec2f(3.5, 5.5), vec2f(0.0), vec2f(65536.0));
}

@expects(0xC0000000u)
fn test_morton_code_2d_just_above_centre_of_signed_box() -> u32 {
    return morton_code_2d(vec2f(0.00001), vec2f(-1.0), vec2f(1.0));
}

@expects(0xAAAAAAAAu)
fn test_morton_code_2d_outside_clamps_to_cell_0_65535() -> u32 {
    return morton_code_2d(vec2f(-9.0, 9.0), vec2f(-1.0), vec2f(1.0));
}

@expects(0x8A0A0A0Au)
fn test_morton_code_2d_flat_x_axis_cell_0_45875() -> u32 {
    return morton_code_2d(vec2f(5.0, 7.0), vec2f(-3.0, 0.0), vec2f(-3.0, 10.0));
}

@expects(0x68662AB0u)
fn test_morton_code_2d_uneven_box_cell_35332_25980() -> u32 {
    return morton_code_2d(vec2f(3.7, -12.25), vec2f(-2.5, -40.0), vec2f(9.0, 30.0));
}

// Each row gives a name, two codes, and the expected level of their smallest
// shared cell. The expected levels are calculated by hand: count matching
// bits from the high end in complete groups of two (2D) or three (3D).
// Cases within and across group boundaries check that partial groups do not
// count as a shared level.

@expects(16u)
fn test_morton_common_level_2d_equal_codes_share_finest_cell() -> u32 {
    return morton_common_level_2d(0x12345678u, 0x12345678u);
}

@expects(15u)
fn test_morton_common_level_2d_differ_in_bit_0() -> u32 {
    return morton_common_level_2d(0x0u, 0x1u);
}

@expects(15u)
fn test_morton_common_level_2d_differ_in_bit_1_rounds_to_level() -> u32 {
    return morton_common_level_2d(0x0u, 0x2u);
}

@expects(14u)
fn test_morton_common_level_2d_differ_in_bit_2() -> u32 {
    return morton_common_level_2d(0x0u, 0x4u);
}

@expects(1u)
fn test_morton_common_level_2d_differ_in_bit_28() -> u32 {
    return morton_common_level_2d(0x0u, 0x10000000u);
}

@expects(0u)
fn test_morton_common_level_2d_differ_in_bit_30_share_root_only() -> u32 {
    return morton_common_level_2d(0x0u, 0x40000000u);
}

@expects(0u)
fn test_morton_common_level_2d_differ_in_bit_31_share_root_only() -> u32 {
    return morton_common_level_2d(0x7FFFFFFFu, 0x80000000u);
}

@expects(0u)
fn test_morton_common_level_2d_first_and_last_share_root_only() -> u32 {
    return morton_common_level_2d(0x0u, 0xFFFFFFFFu);
}

@expects(8u)
fn test_morton_common_level_2d_shared_high_bits() -> u32 {
    return morton_common_level_2d(0xABCD1234u, 0xABCD9234u);
}

@expects(10u)
fn test_morton_common_level_3d_equal_codes_share_finest_cell() -> u32 {
    return morton_common_level_3d(0x12345678u, 0x12345678u);
}

@expects(9u)
fn test_morton_common_level_3d_differ_in_bit_0() -> u32 {
    return morton_common_level_3d(0x0u, 0x1u);
}

@expects(9u)
fn test_morton_common_level_3d_differ_in_bit_2_rounds_to_level() -> u32 {
    return morton_common_level_3d(0x0u, 0x4u);
}

@expects(8u)
fn test_morton_common_level_3d_differ_in_bit_3() -> u32 {
    return morton_common_level_3d(0x0u, 0x8u);
}

@expects(1u)
fn test_morton_common_level_3d_differ_in_bit_26() -> u32 {
    return morton_common_level_3d(0x0u, 0x04000000u);
}

@expects(0u)
fn test_morton_common_level_3d_differ_in_bit_29_share_root_only() -> u32 {
    return morton_common_level_3d(0x0u, 0x20000000u);
}

@expects(0u)
fn test_morton_common_level_3d_first_and_last_share_root_only() -> u32 {
    return morton_common_level_3d(0x0u, 0x3FFFFFFFu);
}

@expects(10u)
fn test_morton_common_level_3d_ignores_bits_30_and_31() -> u32 {
    return morton_common_level_3d(0x12345678u, 0xD2345678u);
}

@expects(8u)
fn test_morton_common_level_3d_ignores_bits_30_and_31_when_low_bits_differ() -> u32 {
    return morton_common_level_3d(0xC0000000u, 0x00000010u);
}

// Each row gives a name, a code, a level, and the expected inclusive endpoints.
// The endpoints are calculated by hand by clearing or setting the bits below
// that level: two bits per remaining level in 2D, or three in 3D. The cases
// also cover level clamping and the two unused high bits of 3D codes.

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_2d_finest_cell_is_the_code() -> vec2u {
    return morton_cell_range_2d(0x12345678u, 16u);
}

@expects(vec2u(0x12345678u, 0x1234567Bu))
fn test_morton_cell_range_2d_level_15_spans_4_codes() -> vec2u {
    return morton_cell_range_2d(0x12345679u, 15u);
}

@expects(vec2u(0x12345670u, 0x1234567Fu))
fn test_morton_cell_range_2d_level_14_spans_16_codes() -> vec2u {
    return morton_cell_range_2d(0x12345679u, 14u);
}

@expects(vec2u(0xABCD0000u, 0xABCDFFFFu))
fn test_morton_cell_range_2d_level_8() -> vec2u {
    return morton_cell_range_2d(0xABCDEF01u, 8u);
}

@expects(vec2u(0xC0000000u, 0xFFFFFFFFu))
fn test_morton_cell_range_2d_level_1_is_a_quadrant() -> vec2u {
    return morton_cell_range_2d(0xD2345678u, 1u);
}

@expects(vec2u(0x0u, 0xFFFFFFFFu))
fn test_morton_cell_range_2d_root_is_every_code() -> vec2u {
    return morton_cell_range_2d(0x12345678u, 0u);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_2d_level_above_16_is_finest() -> vec2u {
    return morton_cell_range_2d(0x12345678u, 17u);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_2d_largest_level_is_finest() -> vec2u {
    return morton_cell_range_2d(0x12345678u, 0xFFFFFFFFu);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_3d_finest_cell_is_the_code() -> vec2u {
    return morton_cell_range_3d(0x12345678u, 10u);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_3d_finest_cell_clears_bits_30_and_31() -> vec2u {
    return morton_cell_range_3d(0xD2345678u, 10u);
}

@expects(vec2u(0x12345678u, 0x1234567Fu))
fn test_morton_cell_range_3d_level_9_spans_8_codes() -> vec2u {
    return morton_cell_range_3d(0x1234567Bu, 9u);
}

@expects(vec2u(0x2BCD8000u, 0x2BCDFFFFu))
fn test_morton_cell_range_3d_level_5() -> vec2u {
    return morton_cell_range_3d(0xEBCDEF01u, 5u);
}

@expects(vec2u(0x28000000u, 0x2FFFFFFFu))
fn test_morton_cell_range_3d_level_1_is_an_octant() -> vec2u {
    return morton_cell_range_3d(0x2BCDEF01u, 1u);
}

@expects(vec2u(0x0u, 0x3FFFFFFFu))
fn test_morton_cell_range_3d_root_is_every_code() -> vec2u {
    return morton_cell_range_3d(0x12345678u, 0u);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_3d_level_above_10_is_finest() -> vec2u {
    return morton_cell_range_3d(0x12345678u, 11u);
}

@expects(vec2u(0x12345678u))
fn test_morton_cell_range_3d_largest_level_is_finest() -> vec2u {
    return morton_cell_range_3d(0xD2345678u, 0xFFFFFFFFu);
}

// Check that the reported shared cell, found from the first code, also
// contains the second. The next smaller
// cell containing the first code must exclude the second, unless already at
// the finest level. These pairs differ from those in the tables above.

@expects(vec2<bool>(true))
fn test_morton_common_level_2d_cell_holds_both_codes_1() -> vec2<bool> {
    let level = morton_common_level_2d(0x0C3A5F00u, 0x0C3A6100u);
    let range = morton_cell_range_2d(0x0C3A5F00u, level);
    let deeper = morton_cell_range_2d(0x0C3A5F00u, level + 1u);
    return vec2(
            range.x <= 0x0C3A6100u && 0x0C3A6100u <= range.y,
            level == 16u || 0x0C3A6100u < deeper.x || deeper.y < 0x0C3A6100u,
        );
}

@expects(vec2<bool>(true))
fn test_morton_common_level_2d_cell_holds_both_codes_2() -> vec2<bool> {
    let level = morton_common_level_2d(0x9E3779B9u, 0x7F4A7C15u);
    let range = morton_cell_range_2d(0x9E3779B9u, level);
    let deeper = morton_cell_range_2d(0x9E3779B9u, level + 1u);
    return vec2(
            range.x <= 0x7F4A7C15u && 0x7F4A7C15u <= range.y,
            level == 16u || 0x7F4A7C15u < deeper.x || deeper.y < 0x7F4A7C15u,
        );
}

@expects(vec2<bool>(true))
fn test_morton_common_level_2d_cell_holds_both_codes_3() -> vec2<bool> {
    let level = morton_common_level_2d(0x00000002u, 0x00000001u);
    let range = morton_cell_range_2d(0x00000002u, level);
    let deeper = morton_cell_range_2d(0x00000002u, level + 1u);
    return vec2(
            range.x <= 0x00000001u && 0x00000001u <= range.y,
            level == 16u || 0x00000001u < deeper.x || deeper.y < 0x00000001u,
        );
}

@expects(vec2<bool>(true))
fn test_morton_common_level_3d_cell_holds_both_codes_1() -> vec2<bool> {
    let level = morton_common_level_3d(0x0C3A5F00u, 0x0C3A6100u);
    let range = morton_cell_range_3d(0x0C3A5F00u, level);
    let deeper = morton_cell_range_3d(0x0C3A5F00u, level + 1u);
    return vec2(
            range.x <= 0x0C3A6100u && 0x0C3A6100u <= range.y,
            level == 10u || 0x0C3A6100u < deeper.x || deeper.y < 0x0C3A6100u,
        );
}

@expects(vec2<bool>(true))
fn test_morton_common_level_3d_cell_holds_both_codes_2() -> vec2<bool> {
    let level = morton_common_level_3d(0x1E3779B9u, 0x3F4A7C15u);
    let range = morton_cell_range_3d(0x1E3779B9u, level);
    let deeper = morton_cell_range_3d(0x1E3779B9u, level + 1u);
    return vec2(
            range.x <= 0x3F4A7C15u && 0x3F4A7C15u <= range.y,
            level == 10u || 0x3F4A7C15u < deeper.x || deeper.y < 0x3F4A7C15u,
        );
}

@expects(vec2<bool>(true))
fn test_morton_common_level_3d_cell_holds_both_codes_3() -> vec2<bool> {
    let level = morton_common_level_3d(0x00000004u, 0x00000003u);
    let range = morton_cell_range_3d(0x00000004u, level);
    let deeper = morton_cell_range_3d(0x00000004u, level + 1u);
    return vec2(
            range.x <= 0x00000003u && 0x00000003u <= range.y,
            level == 10u || 0x00000003u < deeper.x || deeper.y < 0x00000003u,
        );
}

// Each row gives a name, a cell, `shift`, `shift_count`, and the expected code.
// Expected values were computed independently: add the rounded-down offset
// `shift * cells / shift_count` to each coordinate, then interleave one bit
// at a time. Here `cells` is `32768` in 2D and `512` in 3D.

@expects(0x27u)
fn test_morton_code_shifted_cell_2d_shift_0_leaves_cell_in_place() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(3u, 5u), 0u, 3u);
}

@expects(0x0u)
fn test_morton_code_shifted_cell_2d_shift_0_of_origin_is_zero() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(0u), 0u, 3u);
}

@expects(0x0CCCCCCCu)
fn test_morton_code_shifted_cell_2d_shift_1_of_3_moves_origin_10922() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(0u), 1u, 3u);
}

@expects(0x0CCCCCCDu)
fn test_morton_code_shifted_cell_2d_shift_1_of_3_moves_each_axis() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(1u, 0u), 1u, 3u);
}

@expects(0x30000000u)
fn test_morton_code_shifted_cell_2d_shift_1_of_2_moves_origin_16384() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(0u), 1u, 2u);
}

@expects(0xF3333330u)
fn test_morton_code_shifted_cell_2d_largest_shift_of_last_cell_is_54612() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(32767u), 2u, 3u);
}

@expects(0xB3333331u)
fn test_morton_code_shifted_cell_2d_largest_shift_of_mixed_cell() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(0u, 32767u), 2u, 3u);
}

@expects(0x3FFFFFFFu)
fn test_morton_code_shifted_cell_2d_largest_shift_count_moves_origin_32767() -> u32 {
    return morton_code_shifted_cell_2d(vec2u(0u), 65535u, 65536u);
}

@expects(0x111u)
fn test_morton_code_shifted_cell_3d_shift_0_leaves_cell_in_place() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(1u, 2u, 4u), 0u, 5u);
}

@expects(0x0u)
fn test_morton_code_shifted_cell_3d_shift_0_of_origin_is_zero() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(0u), 0u, 5u);
}

@expects(0x1F81F8u)
fn test_morton_code_shifted_cell_3d_shift_1_of_5_moves_origin_102() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(0u), 1u, 5u);
}

@expects(0xFC46D1u)
fn test_morton_code_shifted_cell_3d_shift_2_of_5_moves_each_axis() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(1u, 2u, 4u), 2u, 5u);
}

@expects(0x3FE07E00u)
fn test_morton_code_shifted_cell_3d_largest_shift_of_last_cell_is_920() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(511u), 4u, 5u);
}

@expects(0x1703F839u)
fn test_morton_code_shifted_cell_3d_shift_3_of_mixed_cell() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(0u, 511u, 7u), 3u, 5u);
}

@expects(0x07FFFFFFu)
fn test_morton_code_shifted_cell_3d_largest_shift_count_moves_origin_511() -> u32 {
    return morton_code_shifted_cell_3d(vec3u(0u), 65535u, 65536u);
}

// Each row gives a name, `point`, `low`, `high`, `shift`, `shift_count`, and
// the expected code. In boxes from `0` to `32768` (2D) or `512` (3D), interior
// points have cell coordinates equal to their integer parts. Interior points
// are at cell centres; separate cases check the high corner and clamping
// outside the box. The signed-box coordinates are also exact cell centres
// in `f32`. Expected codes use the independent calculation described above.

@expects(0x0CCF2A5Cu)
fn test_morton_code_shifted_2d_cell_100_200_shift_1_of_3() -> u32 {
    return morton_code_shifted_2d(vec2f(100.5, 200.5), vec2f(0.0), vec2f(32768.0), 1u, 3u);
}

@expects(0xF3333330u)
fn test_morton_code_shifted_2d_high_corner_largest_shift() -> u32 {
    return morton_code_shifted_2d(vec2f(32768.0), vec2f(0.0), vec2f(32768.0), 2u, 3u);
}

@expects(0xB3333331u)
fn test_morton_code_shifted_2d_outside_clamps_to_cell_0_32767() -> u32 {
    return morton_code_shifted_2d(vec2f(-5.0, 40000.0), vec2f(0.0), vec2f(32768.0), 2u, 3u);
}

@expects(0x27u)
fn test_morton_code_shifted_2d_signed_box_cell_3_5() -> u32 {
    return morton_code_shifted_2d(
            vec2f(-0.999786376953125, -0.999664306640625),
            vec2f(-1.0),
            vec2f(1.0),
            0u,
            3u,
        );
}

@expects(0xFC46D1u)
fn test_morton_code_shifted_3d_cell_1_2_4_shift_2_of_5() -> u32 {
    return morton_code_shifted_3d(vec3f(1.5, 2.5, 4.5), vec3f(0.0), vec3f(512.0), 2u, 5u);
}

@expects(0x3FE07E00u)
fn test_morton_code_shifted_3d_high_corner_largest_shift() -> u32 {
    return morton_code_shifted_3d(vec3f(512.0), vec3f(0.0), vec3f(512.0), 4u, 5u);
}

@expects(0x1703F839u)
fn test_morton_code_shifted_3d_outside_clamps_to_cell_0_511_7() -> u32 {
    return morton_code_shifted_3d(vec3f(-3.0, 600.0, 7.5), vec3f(0.0), vec3f(512.0), 3u, 5u);
}

// Each row gives a test name, a code, a level, and the per-axis cell
// coordinates of the range's first and last code. Expected values were
// computed outside Nibe by deinterleaving the hand-worked endpoints one bit at
// a time: the first is the cell's low corner, a multiple of the cell width
// 2^(16 - level) in 2D or 2^(10 - level) in 3D, and the last is that corner
// plus the width minus one.

@expects(vec4u(18156u, 5140u, 18159u, 5143u))
fn test_morton_cell_range_2d_corners_level_14_width_4() -> vec4u {
    let range = morton_cell_range_2d(0x12345679u, 14u);
    return vec4u(deinterleave_2d(range.x), deinterleave_2d(range.y));
}

@expects(vec4u(6912u, 64000u, 7167u, 64255u))
fn test_morton_cell_range_2d_corners_level_8_width_256() -> vec4u {
    let range = morton_cell_range_2d(0xABCDEF01u, 8u);
    return vec4u(deinterleave_2d(range.x), deinterleave_2d(range.y));
}

@expects(vec3u(222u, 778u, 82u))
fn test_morton_cell_range_3d_first_corner_level_9_width_2() -> vec3u {
    return deinterleave_3d(morton_cell_range_3d(0x1234567Bu, 9u).x);
}

@expects(vec3u(223u, 779u, 83u))
fn test_morton_cell_range_3d_last_corner_level_9_width_2() -> vec3u {
    return deinterleave_3d(morton_cell_range_3d(0x1234567Bu, 9u).y);
}

@expects(vec3u(864u, 480u, 640u))
fn test_morton_cell_range_3d_first_corner_level_5_width_32() -> vec3u {
    return deinterleave_3d(morton_cell_range_3d(0xEBCDEF01u, 5u).x);
}

@expects(vec3u(895u, 511u, 671u))
fn test_morton_cell_range_3d_last_corner_level_5_width_32() -> vec3u {
    return deinterleave_3d(morton_cell_range_3d(0xEBCDEF01u, 5u).y);
}

// Common level of a query's corner codes in each shifted copy. Expected levels
// were computed outside Nibe from the cell coordinates alone: add each copy's
// offset floor(shift * cells / shift_count), then find the deepest level whose
// cell width puts both corners in one cell on every axis.
//
// In 2D with 3 copies, the query spans 10 cells per axis. At level 10 the
// cells are 64 wide and floor(64 / 3) = 21 > 10, so some copy must reach
// level 10. The x range crosses copy 0's boundary at 16384 and the y range
// crosses copy 1's level-10 boundary at 16406, so only copy 2 does.
@expects(vec3u(1u, 9u, 12u))
fn test_morton_shifted_copies_2d_one_copy_holds_query() -> vec3u {
    let low = vec2u(16380u, 16400u);
    let high = vec2u(16390u, 16410u);
    var levels = vec3u(0u);
    for(var shift = 0u; shift < 3u; shift++) {
        let a = morton_code_shifted_cell_2d(low, shift, 3u);
        let b = morton_code_shifted_cell_2d(high, shift, 3u);
        levels[shift] = morton_common_level_2d(a, b);
    }
    return levels;
}

// In 3D with 5 copies, the query spans 10 cells per axis. At level 4 the
// cells are 64 wide and floor(64 / 5) = 12 > 10, so some copy must reach
// level 4. The x, y, and z ranges each cross a level-4 boundary of copies 0,
// 1, and 2 in turn, so only copies 3 and 4 do.
@expects(vec4<bool>(true))
fn test_morton_shifted_copies_3d_two_copies_hold_query() -> vec4<bool> {
    let low = vec3u(250u, 278u, 303u);
    let high = vec3u(260u, 288u, 313u);
    var levels = array<u32, 5>();
    for(var shift = 0u; shift < 5u; shift++) {
        let a = morton_code_shifted_cell_3d(low, shift, 5u);
        let b = morton_code_shifted_cell_3d(high, shift, 5u);
        levels[shift] = morton_common_level_3d(a, b);
    }
    return vec4(
            levels[0] == 1u,
            levels[1] == 2u && levels[2] == 0u,
            levels[3] == 5u,
            levels[4] == 5u,
        );
}
