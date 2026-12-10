// Generated from src/shaders/spatial/morton_box.test.wesl.j2. Do not edit.
import nibe_gpu::bits::interleave::{deinterleave_2d, deinterleave_3d, interleave_2d, interleave_3d};
import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_lower_step_u32,
    sorted_search_probe,
    sorted_search_result
};
import nibe_gpu::spatial::morton::{
    morton_add_2d,
    morton_add_3d,
    morton_in_box_2d,
    morton_in_box_3d,
    morton_next_in_box_2d,
    morton_next_in_box_3d,
    morton_prev_in_box_2d,
    morton_prev_in_box_3d,
    morton_sub_2d,
    morton_sub_3d
};

// Rows contain a test name, a cell's code, the two corner codes, and the
// expected membership result. The codes were computed independently of Nibe
// by alternating coordinate bits. Expected results compare the original
// coordinates against the box bounds, including the boundary.

@expects(false)
fn test_morton_in_box_2d_61_4_outside_60_5_row() -> bool {
    return morton_in_box_2d(0x00000571u, 0x00000026u, 0x00000572u);
}

@expects(true)
fn test_morton_in_box_2d_high_corner_60_5_is_inside() -> bool {
    return morton_in_box_2d(0x00000572u, 0x00000026u, 0x00000572u);
}

@expects(true)
fn test_morton_in_box_2d_low_corner_2_5_is_inside() -> bool {
    return morton_in_box_2d(0x00000026u, 0x00000026u, 0x00000572u);
}

@expects(false)
fn test_morton_in_box_2d_30_6_between_corner_codes_is_outside() -> bool {
    return morton_in_box_2d(0x0000017Cu, 0x00000026u, 0x00000572u);
}

@expects(true)
fn test_morton_in_box_2d_65535_0_in_whole_grid() -> bool {
    return morton_in_box_2d(0x55555555u, 0x0u, 0xFFFFFFFFu);
}

@expects(false)
fn test_morton_in_box_2d_99_65535_left_of_100_0_to_200_65535() -> bool {
    return morton_in_box_2d(0xAAAABEAFu, 0x00001410u, 0xAAAAFAEAu);
}

@expects(false)
fn test_morton_in_box_2d_low_above_high_on_x_is_empty() -> bool {
    return morton_in_box_2d(0x00000026u, 0x00000027u, 0x00000026u);
}

@expects(true)
fn test_morton_in_box_3d_3_3_500_in_thin_z_column() -> bool {
    return morton_in_box_3d(0x0492411Bu, 0x0000001Bu, 0x2492493Fu);
}

@expects(false)
fn test_morton_in_box_3d_4_3_500_beside_thin_z_column() -> bool {
    return morton_in_box_3d(0x04924152u, 0x0000001Bu, 0x2492493Fu);
}

@expects(true)
fn test_morton_in_box_3d_last_cell_in_whole_grid() -> bool {
    return morton_in_box_3d(0x3FFFFFFFu, 0x0u, 0x3FFFFFFFu);
}

@expects(false)
fn test_morton_in_box_3d_40_50_61_above_z_face() -> bool {
    return morton_in_box_3d(0x0003EB14u, 0x00006BA8u, 0x0003EB10u);
}

@expects(true)
fn test_morton_in_box_3d_ignores_bits_30_and_31() -> bool {
    return morton_in_box_3d(0xC492411Bu, 0x4000001Bu, 0x8492493Fu);
}

// Rows contain a test name, a starting code, the two corner codes, and the
// expected next and previous codes. Expected values come from an independent
// list of every cell in the box, encoded bit by bit and sorted. Choose the
// nearest strictly greater or smaller code; if none exists, return the
// starting code. In 3D, clear bits `30` and `31` in either case.

@expects(vec2u(0x00000572u, 0x00000567u))
fn test_morton_next_prev_in_box_2d_just_below_high_corner() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x00000571u, 0x00000026u, 0x00000572u),
            morton_prev_in_box_2d(0x00000571u, 0x00000026u, 0x00000572u),
        );
}

@expects(vec2u(0x00000026u, 0x0u))
fn test_morton_next_prev_in_box_2d_below_box_jumps_to_low() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x0u, 0x00000026u, 0x00000572u),
            morton_prev_in_box_2d(0x0u, 0x00000026u, 0x00000572u),
        );
}

@expects(vec2u(0x00000062u, 0x00000036u))
fn test_morton_next_prev_in_box_2d_inside_box_skips_to_neighbour() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x00000037u, 0x00000026u, 0x00000572u),
            morton_prev_in_box_2d(0x00000037u, 0x00000026u, 0x00000572u),
        );
}

@expects(vec2u(0x40002822u, 0x40002820u))
fn test_morton_next_prev_in_box_2d_tall_box_across_quadrants() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x40002821u, 0x15557D75u, 0xC2A02000u),
            morton_prev_in_box_2d(0x40002821u, 0x15557D75u, 0xC2A02000u),
        );
}

@expects(vec2u(0xFFFFFFECu, 0xFFFFFFE7u))
fn test_morton_next_prev_in_box_2d_box_using_bit_31() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0xFFFFFFEBu, 0xFFFFFF44u, 0xFFFFFFFFu),
            morton_prev_in_box_2d(0xFFFFFFEBu, 0xFFFFFF44u, 0xFFFFFFFFu),
        );
}

@expects(vec2u(0x00000330u, 0x00000325u))
fn test_morton_next_prev_in_box_2d_at_high_has_no_next() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x00000330u, 0x000000CCu, 0x00000330u),
            morton_prev_in_box_2d(0x00000330u, 0x000000CCu, 0x00000330u),
        );
}

@expects(vec2u(0x00000331u, 0x00000330u))
fn test_morton_next_prev_in_box_2d_above_high_has_no_next() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x00000331u, 0x000000CCu, 0x00000330u),
            morton_prev_in_box_2d(0x00000331u, 0x000000CCu, 0x00000330u),
        );
}

@expects(vec2u(0x002FF640u, 0x002FF615u))
fn test_morton_next_prev_in_box_2d_single_cell_box() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x002FF615u, 0x002FF640u, 0x002FF640u),
            morton_prev_in_box_2d(0x002FF615u, 0x002FF640u, 0x002FF640u),
        );
}

@expects(vec2u(0xFFFFFFFFu, 0x00000572u))
fn test_morton_next_prev_in_box_2d_last_code_above_box() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0xFFFFFFFFu, 0x00000026u, 0x00000572u),
            morton_prev_in_box_2d(0xFFFFFFFFu, 0x00000026u, 0x00000572u),
        );
}

@expects(vec2u(0x00000032u, 0x00000027u))
fn test_morton_next_prev_in_box_2d_thin_row_back_to_previous() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x00000029u, 0x00000026u, 0x00000572u),
            morton_prev_in_box_2d(0x00000029u, 0x00000026u, 0x00000572u),
        );
}

@expects(vec2u(0x000000CDu, 0x000000CCu))
fn test_morton_next_prev_in_box_2d_at_low_has_no_previous() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x000000CCu, 0x000000CCu, 0x00000330u),
            morton_prev_in_box_2d(0x000000CCu, 0x000000CCu, 0x00000330u),
        );
}

@expects(vec2u(0x82A03410u, 0x0000003Bu))
fn test_morton_next_prev_in_box_2d_below_box_in_top_y_half_skips_through_bit_31() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x0000003Bu, 0x82A03410u, 0x82A12458u),
            morton_prev_in_box_2d(0x0000003Bu, 0x82A03410u, 0x82A12458u),
        );
}

@expects(vec2u(0x40000082u, 0x155555D7u))
fn test_morton_next_prev_in_box_2d_gap_beside_row_crossing_x_32768() -> vec2u {
    return vec2u(
            morton_next_in_box_2d(0x155555DDu, 0x155555C2u, 0x400000D2u),
            morton_prev_in_box_2d(0x155555DDu, 0x155555C2u, 0x400000D2u),
        );
}

// The worked example in Wikipedia's "Z-order curve" article, which uses the
// same layout with `x` in the lowest bit. In the box from cell (2, 2) to
// cell (3, 6), the next code after 19, cell (5, 1), is 36, cell (2, 4).
@expects(36u)
fn test_morton_next_in_box_2d_published_example() -> u32 {
    let low = interleave_2d(vec2u(2u, 2u));
    let high = interleave_2d(vec2u(3u, 6u));
    return morton_next_in_box_2d(19u, low, high);
}

@expects(vec2u(0x0000081Bu, 0x0000013Fu))
fn test_morton_next_prev_in_box_3d_thin_z_column() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x00000176u, 0x0000001Bu, 0x2492493Fu),
            morton_prev_in_box_3d(0x00000176u, 0x0000001Bu, 0x2492493Fu),
        );
}

@expects(vec2u(0x044E8D40u, 0x0u))
fn test_morton_next_prev_in_box_3d_below_box_jumps_to_low() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x0u, 0x044E8D40u, 0x044E8FCAu),
            morton_prev_in_box_3d(0x0u, 0x044E8D40u, 0x044E8FCAu),
        );
}

@expects(vec2u(0x044E8F12u, 0x044E8F10u))
fn test_morton_next_prev_in_box_3d_inside_box_steps_to_neighbour() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x044E8F11u, 0x044E8D40u, 0x044E8FCAu),
            morton_prev_in_box_3d(0x044E8F11u, 0x044E8D40u, 0x044E8FCAu),
        );
}

@expects(vec2u(0x28000002u, 0x28000000u))
fn test_morton_next_prev_in_box_3d_wide_y_box_using_bit_29() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x28000001u, 0x21249249u, 0x3A492496u),
            morton_prev_in_box_3d(0x28000001u, 0x21249249u, 0x3A492496u),
        );
}

@expects(vec2u(0x3FFFFFE4u, 0x3FFFFF7Fu))
fn test_morton_next_prev_in_box_3d_box_at_last_cell() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x3FFFFFBFu, 0x3FFFDF64u, 0x3FFFFFFFu),
            morton_prev_in_box_3d(0x3FFFFFBFu, 0x3FFFDF64u, 0x3FFFFFFFu),
        );
}

@expects(vec2u(0x000071C0u, 0x00007189u))
fn test_morton_next_prev_in_box_3d_at_high_has_no_next() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x000071C0u, 0x00000E38u, 0x000071C0u),
            morton_prev_in_box_3d(0x000071C0u, 0x00000E38u, 0x000071C0u),
        );
}

@expects(vec2u(0x000071C1u, 0x000071C0u))
fn test_morton_next_prev_in_box_3d_above_high_has_no_next() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x000071C1u, 0x00000E38u, 0x000071C0u),
            morton_prev_in_box_3d(0x000071C1u, 0x00000E38u, 0x000071C0u),
        );
}

@expects(vec2u(0x3FFFFFFFu, 0x044E8FCAu))
fn test_morton_next_prev_in_box_3d_last_code_above_box() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x3FFFFFFFu, 0x044E8D40u, 0x044E8FCAu),
            morton_prev_in_box_3d(0x3FFFFFFFu, 0x044E8D40u, 0x044E8FCAu),
        );
}

@expects(vec2u(0x2082491Bu, 0x2082483Fu))
fn test_morton_next_prev_in_box_3d_thin_z_column_back() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x2082491Au, 0x0000001Bu, 0x2492493Fu),
            morton_prev_in_box_3d(0x2082491Au, 0x0000001Bu, 0x2492493Fu),
        );
}

@expects(vec2u(0x00000E39u, 0x00000E38u))
fn test_morton_next_prev_in_box_3d_at_low_has_no_previous() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x00000E38u, 0x00000E38u, 0x000071C0u),
            morton_prev_in_box_3d(0x00000E38u, 0x00000E38u, 0x000071C0u),
        );
}

@expects(vec2u(0x0000081Bu, 0x0000013Fu))
fn test_morton_next_prev_in_box_3d_ignores_bits_30_and_31() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0xC0000176u, 0x8000001Bu, 0x6492493Fu),
            morton_prev_in_box_3d(0xC0000176u, 0x8000001Bu, 0x6492493Fu),
        );
}

@expects(vec2u(0x000071C0u, 0x00007189u))
fn test_morton_next_prev_in_box_3d_result_clears_bits_30_and_31_at_high() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0xC00071C0u, 0x00000E38u, 0x000071C0u),
            morton_prev_in_box_3d(0xC00071C0u, 0x00000E38u, 0x000071C0u),
        );
}

@expects(vec2u(0x20106A88u, 0x000008D7u))
fn test_morton_next_prev_in_box_3d_below_box_in_top_z_half_skips_through_bit_29() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x000008D7u, 0x20106A88u, 0x20107ADCu),
            morton_prev_in_box_3d(0x000008D7u, 0x20106A88u, 0x20107ADCu),
        );
}

@expects(vec2u(0x08000C06u, 0x01249E4Fu))
fn test_morton_next_prev_in_box_3d_gap_beside_row_crossing_x_512() -> vec2u {
    return vec2u(
            morton_next_in_box_3d(0x01249E5Du, 0x01249C46u, 0x08000E06u),
            morton_prev_in_box_3d(0x01249E5Du, 0x01249C46u, 0x08000E06u),
        );
}

// Check all 64 codes in an 8-by-8 block (2D) or a 4-by-4-by-4 block (3D).
// The reference decodes each code and compares coordinates with the box bounds.
// Each block starts on a multiple of its side length, so its codes are
// consecutive. Every test box lies entirely within the block: searching all
// 64 codes therefore finds every possible match.
// Blocks at both ends of the grid exercise low and high code values.
// Return mismatch counts for membership, next-code, and previous-code queries.

fn block_in_box_2d(code: u32, low: vec2u, high: vec2u) -> bool {
    let cell = deinterleave_2d(code);
    return all(cell >= low) && all(cell <= high);
}

@expects(vec3u(0u))
fn test_morton_box_2d_block_matches_decoded_reference_first() -> vec3u {
    let corner = vec2u(0u);
    let start = interleave_2d(corner);
    var mismatches = vec3u(0u);
    var lows = array<vec2u, 6>(
            vec2u(1u, 2u),
            vec2u(0u),
            vec2u(3u, 1u),
            vec2u(6u, 0u),
            vec2u(2u, 3u),
            vec2u(1u, 5u),
        );
    var highs = array<vec2u, 6>(
            vec2u(5u, 2u),
            vec2u(7u),
            vec2u(4u, 6u),
            vec2u(6u, 7u),
            vec2u(2u, 3u),
            vec2u(7u, 6u),
        );
    for(var box_index = 0u; box_index < 6u; box_index++) {
        let low_cell = corner + lows[box_index];
        let high_cell = corner + highs[box_index];
        let low = interleave_2d(low_cell);
        let high = interleave_2d(high_cell);
        for(var i = 0u; i < 64u; i++) {
            let code = start + i;

            // Check codes one by one in each direction to find the expected
            // next and previous matches. Keep `code` if there is no match.
            var next = code;
            for(var j = i + 1u; j < 64u; j++) {
                if block_in_box_2d(start + j, low_cell, high_cell) {
                    next = start + j;
                    break;
                }
            }
            var prev = code;
            for(var j = i; j > 0u; j--) {
                if block_in_box_2d(start + j - 1u, low_cell, high_cell) {
                    prev = start + j - 1u;
                    break;
                }
            }

            let inside = block_in_box_2d(code, low_cell, high_cell);
            mismatches += vec3u(
                    select(0u, 1u, morton_in_box_2d(code, low, high) != inside),
                    select(0u, 1u, morton_next_in_box_2d(code, low, high) != next),
                    select(0u, 1u, morton_prev_in_box_2d(code, low, high) != prev),
                );
        }
    }
    return mismatches;
}

@expects(vec3u(0u))
fn test_morton_box_2d_block_matches_decoded_reference_last() -> vec3u {
    let corner = vec2u(65528u);
    let start = interleave_2d(corner);
    var mismatches = vec3u(0u);
    var lows = array<vec2u, 6>(
            vec2u(1u, 2u),
            vec2u(0u),
            vec2u(3u, 1u),
            vec2u(6u, 0u),
            vec2u(2u, 3u),
            vec2u(1u, 5u),
        );
    var highs = array<vec2u, 6>(
            vec2u(5u, 2u),
            vec2u(7u),
            vec2u(4u, 6u),
            vec2u(6u, 7u),
            vec2u(2u, 3u),
            vec2u(7u, 6u),
        );
    for(var box_index = 0u; box_index < 6u; box_index++) {
        let low_cell = corner + lows[box_index];
        let high_cell = corner + highs[box_index];
        let low = interleave_2d(low_cell);
        let high = interleave_2d(high_cell);
        for(var i = 0u; i < 64u; i++) {
            let code = start + i;

            // Check codes one by one in each direction to find the expected
            // next and previous matches. Keep `code` if there is no match.
            var next = code;
            for(var j = i + 1u; j < 64u; j++) {
                if block_in_box_2d(start + j, low_cell, high_cell) {
                    next = start + j;
                    break;
                }
            }
            var prev = code;
            for(var j = i; j > 0u; j--) {
                if block_in_box_2d(start + j - 1u, low_cell, high_cell) {
                    prev = start + j - 1u;
                    break;
                }
            }

            let inside = block_in_box_2d(code, low_cell, high_cell);
            mismatches += vec3u(
                    select(0u, 1u, morton_in_box_2d(code, low, high) != inside),
                    select(0u, 1u, morton_next_in_box_2d(code, low, high) != next),
                    select(0u, 1u, morton_prev_in_box_2d(code, low, high) != prev),
                );
        }
    }
    return mismatches;
}

fn block_in_box_3d(code: u32, low: vec3u, high: vec3u) -> bool {
    let cell = deinterleave_3d(code);
    return all(cell >= low) && all(cell <= high);
}

@expects(vec3u(0u))
fn test_morton_box_3d_block_matches_decoded_reference_first() -> vec3u {
    let corner = vec3u(0u);
    let start = interleave_3d(corner);
    var mismatches = vec3u(0u);
    var lows = array<vec3u, 5>(
            vec3u(1u, 2u, 0u),
            vec3u(0u),
            vec3u(3u, 0u, 1u),
            vec3u(1u),
            vec3u(0u, 1u, 2u),
        );
    var highs = array<vec3u, 5>(
            vec3u(2u, 2u, 3u),
            vec3u(3u),
            vec3u(3u, 3u, 1u),
            vec3u(1u),
            vec3u(2u, 3u, 2u),
        );
    for(var box_index = 0u; box_index < 5u; box_index++) {
        let low_cell = corner + lows[box_index];
        let high_cell = corner + highs[box_index];
        let low = interleave_3d(low_cell);
        let high = interleave_3d(high_cell);
        for(var i = 0u; i < 64u; i++) {
            let code = start + i;

            // Check codes one by one in each direction to find the expected
            // next and previous matches. Keep `code` if there is no match.
            var next = code;
            for(var j = i + 1u; j < 64u; j++) {
                if block_in_box_3d(start + j, low_cell, high_cell) {
                    next = start + j;
                    break;
                }
            }
            var prev = code;
            for(var j = i; j > 0u; j--) {
                if block_in_box_3d(start + j - 1u, low_cell, high_cell) {
                    prev = start + j - 1u;
                    break;
                }
            }

            let inside = block_in_box_3d(code, low_cell, high_cell);
            mismatches += vec3u(
                    select(0u, 1u, morton_in_box_3d(code, low, high) != inside),
                    select(0u, 1u, morton_next_in_box_3d(code, low, high) != next),
                    select(0u, 1u, morton_prev_in_box_3d(code, low, high) != prev),
                );
        }
    }
    return mismatches;
}

@expects(vec3u(0u))
fn test_morton_box_3d_block_matches_decoded_reference_last() -> vec3u {
    let corner = vec3u(1020u);
    let start = interleave_3d(corner);
    var mismatches = vec3u(0u);
    var lows = array<vec3u, 5>(
            vec3u(1u, 2u, 0u),
            vec3u(0u),
            vec3u(3u, 0u, 1u),
            vec3u(1u),
            vec3u(0u, 1u, 2u),
        );
    var highs = array<vec3u, 5>(
            vec3u(2u, 2u, 3u),
            vec3u(3u),
            vec3u(3u, 3u, 1u),
            vec3u(1u),
            vec3u(2u, 3u, 2u),
        );
    for(var box_index = 0u; box_index < 5u; box_index++) {
        let low_cell = corner + lows[box_index];
        let high_cell = corner + highs[box_index];
        let low = interleave_3d(low_cell);
        let high = interleave_3d(high_cell);
        for(var i = 0u; i < 64u; i++) {
            let code = start + i;

            // Check codes one by one in each direction to find the expected
            // next and previous matches. Keep `code` if there is no match.
            var next = code;
            for(var j = i + 1u; j < 64u; j++) {
                if block_in_box_3d(start + j, low_cell, high_cell) {
                    next = start + j;
                    break;
                }
            }
            var prev = code;
            for(var j = i; j > 0u; j--) {
                if block_in_box_3d(start + j - 1u, low_cell, high_cell) {
                    prev = start + j - 1u;
                    break;
                }
            }

            let inside = block_in_box_3d(code, low_cell, high_cell);
            mismatches += vec3u(
                    select(0u, 1u, morton_in_box_3d(code, low, high) != inside),
                    select(0u, 1u, morton_next_in_box_3d(code, low, high) != next),
                    select(0u, 1u, morton_prev_in_box_3d(code, low, high) != prev),
                );
        }
    }
    return mismatches;
}

// Exercise the module's sorted scan example with 40 randomly chosen cells
// from a 16-by-16 grid, encoded and sorted independently of Nibe.
// The query includes x coordinates 1 through 14 and y coordinates 6 through 7;
// its corner codes are `0x29` and `0x7E`. Array indices 9 through 21 fall
// between those codes, but only indices 9, 10, and 11 are inside the box.
// Skipping gaps should visit five entries in the scan loop. This count
// excludes binary-search probes. Return a bit mask of matching indices and
// the number of scan-loop visits.
const scan_keys = array<u32, 40>(
        0x06u,
        0x06u,
        0x0Cu,
        0x0Eu,
        0x16u,
        0x1Au,
        0x1Du,
        0x1Du,
        0x21u,
        0x2Bu,
        0x2Du,
        0x2Fu,
        0x37u,
        0x47u,
        0x49u,
        0x4Fu,
        0x52u,
        0x53u,
        0x53u,
        0x59u,
        0x63u,
        0x64u,
        0x8Cu,
        0x99u,
        0xA1u,
        0xA6u,
        0xA7u,
        0xBAu,
        0xBEu,
        0xC7u,
        0xCEu,
        0xD9u,
        0xE1u,
        0xE3u,
        0xE9u,
        0xEAu,
        0xEBu,
        0xECu,
        0xFCu,
        0xFDu,
    );

fn scan_first_not_below(start: u32, value: u32) -> u32 {
    var search = sorted_search_begin(start, 40u);
    while !sorted_search_done(search) {
        let at = sorted_search_probe(search);
        search = sorted_search_lower_step_u32(search, scan_keys[at], value);
    }
    return sorted_search_result(search);
}

@expects(vec2u(0xE00u, 5u))
fn test_morton_next_in_box_2d_scan_skips_keys_outside_box() -> vec2u {
    let first = interleave_2d(vec2u(1u, 6u));
    let last = interleave_2d(vec2u(14u, 7u));
    var found = 0u;
    var loads = 0u;
    var i = scan_first_not_below(0u, first);
    while i < 40u && scan_keys[i] <= last {
        loads++;
        if morton_in_box_2d(scan_keys[i], first, last) {
            found |= 1u << i;
            i++;
        } else {
            let next = morton_next_in_box_2d(scan_keys[i], first, last);
            i = scan_first_not_below(i + 1u, next);
        }
    }
    return vec2u(found, loads);
}

// Rows contain a test name, a cell's code, an encoded offset, and the expected
// sum and difference codes. Expected values were computed independently of
// Nibe by adding or subtracting coordinates, wrapping each modulo 65536 (2D)
// or 1024 (3D), then encoding them bit by bit. Wrapping one coordinate must
// leave the other coordinates unchanged.

@expects(vec2u(0x0000002Au, 0x5555557Eu))
fn test_morton_add_sub_2d_x_65535_7_plus_1_0_wraps_x_only() -> vec2u {
    return vec2u(morton_add_2d(0x5555557Fu, 0x00000001u), morton_sub_2d(0x5555557Fu, 0x00000001u));
}

@expects(vec2u(0x00000015u, 0xAAAAAABDu))
fn test_morton_add_sub_2d_y_7_65535_plus_0_1_wraps_y_only() -> vec2u {
    return vec2u(morton_add_2d(0xAAAAAABFu, 0x00000002u), morton_sub_2d(0xAAAAAABFu, 0x00000002u));
}

@expects(vec2u(0x03033F00u, 0xA695AB00u))
fn test_morton_add_sub_2d_40000_30000_and_30000_40000_wrap_both() -> vec2u {
    return vec2u(morton_add_2d(0x6B721A00u, 0x97B12500u), morton_sub_2d(0x6B721A00u, 0x97B12500u));
}

@expects(vec2u(0x00000039u, 0x00000021u))
fn test_morton_add_sub_2d_3_5_and_2_1() -> vec2u {
    return vec2u(morton_add_2d(0x00000027u, 0x00000006u), morton_sub_2d(0x00000027u, 0x00000006u));
}

@expects(vec2u(0x00000896u, 0x09249ADEu))
fn test_morton_add_sub_3d_x_1023_7_9_plus_1_0_0_wraps_x_only() -> vec2u {
    return vec2u(morton_add_3d(0x09249ADFu, 0x00000001u), morton_sub_3d(0x09249ADFu, 0x00000001u));
}

@expects(vec2u(0x0000084Du, 0x12492CDDu))
fn test_morton_add_sub_3d_y_7_1023_9_plus_0_1_0_wraps_y_only() -> vec2u {
    return vec2u(morton_add_3d(0x12492CDFu, 0x00000002u), morton_sub_3d(0x12492CDFu, 0x00000002u));
}

@expects(vec2u(0x0000044Bu, 0x24924D6Bu))
fn test_morton_add_sub_3d_z_7_9_1023_plus_0_0_1_wraps_z_only() -> vec2u {
    return vec2u(morton_add_3d(0x24924D6Fu, 0x00000004u), morton_sub_3d(0x24924D6Fu, 0x00000004u));
}

@expects(vec2u(0x001C0FC0u, 0x32D4E5C0u))
fn test_morton_add_sub_3d_600_500_400_and_500_600_700_wrap_each() -> vec2u {
    return vec2u(morton_add_3d(0x0ECD7280u, 0x31AEFD40u), morton_sub_3d(0x0ECD7280u, 0x31AEFD40u));
}

@expects(vec2u(0x000008D7u, 0x3FFFFFC7u))
fn test_morton_add_sub_3d_1_2_3_minus_4_5_6_borrows_each() -> vec2u {
    return vec2u(morton_add_3d(0x00000035u, 0x000001E2u), morton_sub_3d(0x00000035u, 0x000001E2u));
}

@expects(vec2u(0x000008D7u, 0x3FFFFFC7u))
fn test_morton_add_sub_3d_ignores_bits_30_and_31() -> vec2u {
    return vec2u(morton_add_3d(0xC0000035u, 0x400001E2u), morton_sub_3d(0xC0000035u, 0x400001E2u));
}
