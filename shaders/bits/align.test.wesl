// Generated from src/shaders/bits/align.test.wesl.j2. Do not edit.
import nibe_gpu::bits::mask::align_down_pow2_u32;
import nibe_gpu::bits::mask::align_up_pow2_u32;
import nibe_gpu::bits::mask::align_down_u32;
import nibe_gpu::bits::mask::align_up_u32;

import nibe_gpu::bits::mask::align_down_pow2_vec2u;
import nibe_gpu::bits::mask::align_up_pow2_vec2u;
import nibe_gpu::bits::mask::align_down_vec2u;
import nibe_gpu::bits::mask::align_up_vec2u;

import nibe_gpu::bits::mask::align_down_pow2_vec3u;
import nibe_gpu::bits::mask::align_up_pow2_vec3u;
import nibe_gpu::bits::mask::align_down_vec3u;
import nibe_gpu::bits::mask::align_up_vec3u;

import nibe_gpu::bits::mask::align_down_pow2_vec4u;
import nibe_gpu::bits::mask::align_up_pow2_vec4u;
import nibe_gpu::bits::mask::align_down_vec4u;
import nibe_gpu::bits::mask::align_up_vec4u;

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

@expects(0u)
fn test_align_down_pow2_zero_u32() -> u32 {
    return align_down_pow2_u32(0u, 16u);
}

@expects(0u)
fn test_align_up_pow2_zero_u32() -> u32 {
    return align_up_pow2_u32(0u, 16u);
}

@expects(32u)
fn test_align_down_pow2_exact_multiple_u32() -> u32 {
    return align_down_pow2_u32(32u, 16u);
}

@expects(32u)
fn test_align_up_pow2_exact_multiple_u32() -> u32 {
    return align_up_pow2_u32(32u, 16u);
}

@expects(32u)
fn test_align_down_pow2_one_past_multiple_u32() -> u32 {
    return align_down_pow2_u32(33u, 16u);
}

@expects(48u)
fn test_align_up_pow2_one_past_multiple_u32() -> u32 {
    return align_up_pow2_u32(33u, 16u);
}

@expects(16u)
fn test_align_down_pow2_one_below_multiple_u32() -> u32 {
    return align_down_pow2_u32(31u, 16u);
}

@expects(32u)
fn test_align_up_pow2_one_below_multiple_u32() -> u32 {
    return align_up_pow2_u32(31u, 16u);
}

@expects(13u)
fn test_align_down_pow2_alignment_one_u32() -> u32 {
    return align_down_pow2_u32(13u, 1u);
}

@expects(13u)
fn test_align_up_pow2_alignment_one_u32() -> u32 {
    return align_up_pow2_u32(13u, 1u);
}

@expects(0xFFFFFFFFu)
fn test_align_down_pow2_alignment_one_at_max_u32() -> u32 {
    return align_down_pow2_u32(0xFFFFFFFFu, 1u);
}

@expects(0xFFFFFFFFu)
fn test_align_up_pow2_alignment_one_at_max_u32() -> u32 {
    return align_up_pow2_u32(0xFFFFFFFFu, 1u);
}

@expects(0xFFFFFFF0u)
fn test_align_down_pow2_largest_aligned_value_u32() -> u32 {
    return align_down_pow2_u32(0xFFFFFFF0u, 16u);
}

@expects(0xFFFFFFF0u)
fn test_align_up_pow2_largest_aligned_value_u32() -> u32 {
    return align_up_pow2_u32(0xFFFFFFF0u, 16u);
}

@expects(0xFFFFFFF0u)
fn test_align_down_pow2_past_largest_wraps_u32() -> u32 {
    return align_down_pow2_u32(0xFFFFFFF1u, 16u);
}

@expects(0u)
fn test_align_up_pow2_past_largest_wraps_u32() -> u32 {
    return align_up_pow2_u32(0xFFFFFFF1u, 16u);
}

@expects(0xFFFFFFF0u)
fn test_align_down_pow2_max_wraps_u32() -> u32 {
    return align_down_pow2_u32(0xFFFFFFFFu, 16u);
}

@expects(0u)
fn test_align_up_pow2_max_wraps_u32() -> u32 {
    return align_up_pow2_u32(0xFFFFFFFFu, 16u);
}

@expects(0u)
fn test_align_down_pow2_largest_alignment_u32() -> u32 {
    return align_down_pow2_u32(1u, 0x80000000u);
}

@expects(0x80000000u)
fn test_align_up_pow2_largest_alignment_u32() -> u32 {
    return align_up_pow2_u32(1u, 0x80000000u);
}

@expects(0x80000000u)
fn test_align_down_pow2_largest_alignment_wraps_u32() -> u32 {
    return align_down_pow2_u32(0x80000001u, 0x80000000u);
}

@expects(0u)
fn test_align_up_pow2_largest_alignment_wraps_u32() -> u32 {
    return align_up_pow2_u32(0x80000001u, 0x80000000u);
}

@expects(0u)
fn test_align_down_zero_u32() -> u32 {
    return align_down_u32(0u, 12u);
}

@expects(0u)
fn test_align_up_zero_u32() -> u32 {
    return align_up_u32(0u, 12u);
}

@expects(36u)
fn test_align_down_exact_multiple_u32() -> u32 {
    return align_down_u32(36u, 12u);
}

@expects(36u)
fn test_align_up_exact_multiple_u32() -> u32 {
    return align_up_u32(36u, 12u);
}

@expects(36u)
fn test_align_down_one_past_multiple_u32() -> u32 {
    return align_down_u32(37u, 12u);
}

@expects(48u)
fn test_align_up_one_past_multiple_u32() -> u32 {
    return align_up_u32(37u, 12u);
}

@expects(24u)
fn test_align_down_one_below_multiple_u32() -> u32 {
    return align_down_u32(35u, 12u);
}

@expects(36u)
fn test_align_up_one_below_multiple_u32() -> u32 {
    return align_up_u32(35u, 12u);
}

@expects(3u)
fn test_align_down_odd_alignment_u32() -> u32 {
    return align_down_u32(5u, 3u);
}

@expects(6u)
fn test_align_up_odd_alignment_u32() -> u32 {
    return align_up_u32(5u, 3u);
}

@expects(16u)
fn test_align_down_power_of_two_alignment_u32() -> u32 {
    return align_down_u32(17u, 16u);
}

@expects(32u)
fn test_align_up_power_of_two_alignment_u32() -> u32 {
    return align_up_u32(17u, 16u);
}

@expects(13u)
fn test_align_down_alignment_one_u32() -> u32 {
    return align_down_u32(13u, 1u);
}

@expects(13u)
fn test_align_up_alignment_one_u32() -> u32 {
    return align_up_u32(13u, 1u);
}

@expects(4294967292u)
fn test_align_down_largest_multiple_u32() -> u32 {
    return align_down_u32(4294967292u, 12u);
}

@expects(4294967292u)
fn test_align_up_largest_multiple_u32() -> u32 {
    return align_up_u32(4294967292u, 12u);
}

@expects(4294967292u)
fn test_align_down_past_largest_wraps_u32() -> u32 {
    return align_down_u32(4294967293u, 12u);
}

@expects(8u)
fn test_align_up_past_largest_wraps_u32() -> u32 {
    return align_up_u32(4294967293u, 12u);
}

@expects(0xFFFFFFFFu)
fn test_align_down_max_alignment_exact_u32() -> u32 {
    return align_down_u32(0xFFFFFFFFu, 0xFFFFFFFFu);
}

@expects(0xFFFFFFFFu)
fn test_align_up_max_alignment_exact_u32() -> u32 {
    return align_up_u32(0xFFFFFFFFu, 0xFFFFFFFFu);
}

@expects(0u)
fn test_align_down_max_alignment_below_u32() -> u32 {
    return align_down_u32(0xFFFFFFFEu, 0xFFFFFFFFu);
}

@expects(0xFFFFFFFFu)
fn test_align_up_max_alignment_below_u32() -> u32 {
    return align_up_u32(0xFFFFFFFEu, 0xFFFFFFFFu);
}

@expects(0u)
fn test_align_down_max_alignment_small_value_u32() -> u32 {
    return align_down_u32(1u, 0xFFFFFFFFu);
}

@expects(0xFFFFFFFFu)
fn test_align_up_max_alignment_small_value_u32() -> u32 {
    return align_up_u32(1u, 0xFFFFFFFFu);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(true)
fn test_align_constant_2147483649_by_lane_u32(lane: u32) -> bool {
    let alignment = lane + 1u;
    let down = (2147483649u - long_division(2147483649u, alignment).y);
    let up = select(
            2147483649u + alignment - long_division(2147483649u, alignment).y,
            2147483649u,
            long_division(2147483649u, alignment).y == 0u,
        );
    return (align_down_u32(2147483649u, alignment) == down)
        & (align_up_u32(2147483649u, alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(true)
fn test_align_constant_4294967168_by_lane_u32(lane: u32) -> bool {
    let alignment = lane + 1u;
    let down = (4294967168u - long_division(4294967168u, alignment).y);
    let up = select(
            4294967168u + alignment - long_division(4294967168u, alignment).y,
            4294967168u,
            long_division(4294967168u, alignment).y == 0u,
        );
    return (align_down_u32(4294967168u, alignment) == down)
        & (align_up_u32(4294967168u, alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(true)
fn test_align_constant_4294967291_by_lane_u32(lane: u32) -> bool {
    let alignment = lane + 1u;
    let down = (4294967291u - long_division(4294967291u, alignment).y);
    let up = select(
            4294967291u + alignment - long_division(4294967291u, alignment).y,
            4294967291u,
            long_division(4294967291u, alignment).y == 0u,
        );
    return (align_down_u32(4294967291u, alignment) == down)
        & (align_up_u32(4294967291u, alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(true)
fn test_align_constant_4294967295_by_lane_u32(lane: u32) -> bool {
    let alignment = lane + 1u;
    let down = (4294967295u - long_division(4294967295u, alignment).y);
    let up = select(
            4294967295u + alignment - long_division(4294967295u, alignment).y,
            4294967295u,
            long_division(4294967295u, alignment).y == 0u,
        );
    return (align_down_u32(4294967295u, alignment) == down)
        & (align_up_u32(4294967295u, alignment) == up);
}

@expects(vec2u(32u, 12u))
fn test_align_down_pow2_per_lane_vec2u() -> vec2u {
    return align_down_pow2_vec2u(vec2u(37u, 13u), vec2u(16u, 4u));
}

@expects(vec2u(48u, 16u))
fn test_align_up_pow2_per_lane_vec2u() -> vec2u {
    return align_up_pow2_vec2u(vec2u(37u, 13u), vec2u(16u, 4u));
}

@expects(vec2u(36u, 10u))
fn test_align_down_per_lane_vec2u() -> vec2u {
    return align_down_vec2u(vec2u(37u, 13u), vec2u(12u, 5u));
}

@expects(vec2u(48u, 15u))
fn test_align_up_per_lane_vec2u() -> vec2u {
    return align_up_vec2u(vec2u(37u, 13u), vec2u(12u, 5u));
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec2<bool>(true))
fn test_align_constant_2147483649_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let alignment = vec2u(lane + 1u, lane + 2u);
    let down = vec2u(
            (2147483649u - long_division(2147483649u, alignment.x).y),
            (2147483649u - long_division(2147483649u, alignment.y).y),
        );
    let up = vec2u(
            select(
                2147483649u + alignment.x - long_division(2147483649u, alignment.x).y,
                2147483649u,
                long_division(2147483649u, alignment.x).y == 0u,
            ),
            select(
                2147483649u + alignment.y - long_division(2147483649u, alignment.y).y,
                2147483649u,
                long_division(2147483649u, alignment.y).y == 0u,
            ),
        );
    return (align_down_vec2u(vec2u(2147483649u), alignment) == down)
        & (align_up_vec2u(vec2u(2147483649u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec2<bool>(true))
fn test_align_constant_4294967168_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let alignment = vec2u(lane + 1u, lane + 2u);
    let down = vec2u(
            (4294967168u - long_division(4294967168u, alignment.x).y),
            (4294967168u - long_division(4294967168u, alignment.y).y),
        );
    let up = vec2u(
            select(
                4294967168u + alignment.x - long_division(4294967168u, alignment.x).y,
                4294967168u,
                long_division(4294967168u, alignment.x).y == 0u,
            ),
            select(
                4294967168u + alignment.y - long_division(4294967168u, alignment.y).y,
                4294967168u,
                long_division(4294967168u, alignment.y).y == 0u,
            ),
        );
    return (align_down_vec2u(vec2u(4294967168u), alignment) == down)
        & (align_up_vec2u(vec2u(4294967168u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec2<bool>(true))
fn test_align_constant_4294967291_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let alignment = vec2u(lane + 1u, lane + 2u);
    let down = vec2u(
            (4294967291u - long_division(4294967291u, alignment.x).y),
            (4294967291u - long_division(4294967291u, alignment.y).y),
        );
    let up = vec2u(
            select(
                4294967291u + alignment.x - long_division(4294967291u, alignment.x).y,
                4294967291u,
                long_division(4294967291u, alignment.x).y == 0u,
            ),
            select(
                4294967291u + alignment.y - long_division(4294967291u, alignment.y).y,
                4294967291u,
                long_division(4294967291u, alignment.y).y == 0u,
            ),
        );
    return (align_down_vec2u(vec2u(4294967291u), alignment) == down)
        & (align_up_vec2u(vec2u(4294967291u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec2<bool>(true))
fn test_align_constant_4294967295_by_lane_vec2u(lane: u32) -> vec2<bool> {
    let alignment = vec2u(lane + 1u, lane + 2u);
    let down = vec2u(
            (4294967295u - long_division(4294967295u, alignment.x).y),
            (4294967295u - long_division(4294967295u, alignment.y).y),
        );
    let up = vec2u(
            select(
                4294967295u + alignment.x - long_division(4294967295u, alignment.x).y,
                4294967295u,
                long_division(4294967295u, alignment.x).y == 0u,
            ),
            select(
                4294967295u + alignment.y - long_division(4294967295u, alignment.y).y,
                4294967295u,
                long_division(4294967295u, alignment.y).y == 0u,
            ),
        );
    return (align_down_vec2u(vec2u(4294967295u), alignment) == down)
        & (align_up_vec2u(vec2u(4294967295u), alignment) == up);
}

@expects(vec3u(32u, 12u, 0xFFFFFFF0u))
fn test_align_down_pow2_per_lane_vec3u() -> vec3u {
    return align_down_pow2_vec3u(vec3u(37u, 13u, 0xFFFFFFF1u), vec3u(16u, 4u, 16u));
}

@expects(vec3u(48u, 16u, 0u))
fn test_align_up_pow2_per_lane_vec3u() -> vec3u {
    return align_up_pow2_vec3u(vec3u(37u, 13u, 0xFFFFFFF1u), vec3u(16u, 4u, 16u));
}

@expects(vec3u(36u, 10u, 4294967292u))
fn test_align_down_per_lane_vec3u() -> vec3u {
    return align_down_vec3u(vec3u(37u, 13u, 4294967293u), vec3u(12u, 5u, 12u));
}

@expects(vec3u(48u, 15u, 8u))
fn test_align_up_per_lane_vec3u() -> vec3u {
    return align_up_vec3u(vec3u(37u, 13u, 4294967293u), vec3u(12u, 5u, 12u));
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec3<bool>(true))
fn test_align_constant_2147483649_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let alignment = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let down = vec3u(
            (2147483649u - long_division(2147483649u, alignment.x).y),
            (2147483649u - long_division(2147483649u, alignment.y).y),
            (2147483649u - long_division(2147483649u, alignment.z).y),
        );
    let up = vec3u(
            select(
                2147483649u + alignment.x - long_division(2147483649u, alignment.x).y,
                2147483649u,
                long_division(2147483649u, alignment.x).y == 0u,
            ),
            select(
                2147483649u + alignment.y - long_division(2147483649u, alignment.y).y,
                2147483649u,
                long_division(2147483649u, alignment.y).y == 0u,
            ),
            select(
                2147483649u + alignment.z - long_division(2147483649u, alignment.z).y,
                2147483649u,
                long_division(2147483649u, alignment.z).y == 0u,
            ),
        );
    return (align_down_vec3u(vec3u(2147483649u), alignment) == down)
        & (align_up_vec3u(vec3u(2147483649u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec3<bool>(true))
fn test_align_constant_4294967168_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let alignment = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let down = vec3u(
            (4294967168u - long_division(4294967168u, alignment.x).y),
            (4294967168u - long_division(4294967168u, alignment.y).y),
            (4294967168u - long_division(4294967168u, alignment.z).y),
        );
    let up = vec3u(
            select(
                4294967168u + alignment.x - long_division(4294967168u, alignment.x).y,
                4294967168u,
                long_division(4294967168u, alignment.x).y == 0u,
            ),
            select(
                4294967168u + alignment.y - long_division(4294967168u, alignment.y).y,
                4294967168u,
                long_division(4294967168u, alignment.y).y == 0u,
            ),
            select(
                4294967168u + alignment.z - long_division(4294967168u, alignment.z).y,
                4294967168u,
                long_division(4294967168u, alignment.z).y == 0u,
            ),
        );
    return (align_down_vec3u(vec3u(4294967168u), alignment) == down)
        & (align_up_vec3u(vec3u(4294967168u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec3<bool>(true))
fn test_align_constant_4294967291_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let alignment = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let down = vec3u(
            (4294967291u - long_division(4294967291u, alignment.x).y),
            (4294967291u - long_division(4294967291u, alignment.y).y),
            (4294967291u - long_division(4294967291u, alignment.z).y),
        );
    let up = vec3u(
            select(
                4294967291u + alignment.x - long_division(4294967291u, alignment.x).y,
                4294967291u,
                long_division(4294967291u, alignment.x).y == 0u,
            ),
            select(
                4294967291u + alignment.y - long_division(4294967291u, alignment.y).y,
                4294967291u,
                long_division(4294967291u, alignment.y).y == 0u,
            ),
            select(
                4294967291u + alignment.z - long_division(4294967291u, alignment.z).y,
                4294967291u,
                long_division(4294967291u, alignment.z).y == 0u,
            ),
        );
    return (align_down_vec3u(vec3u(4294967291u), alignment) == down)
        & (align_up_vec3u(vec3u(4294967291u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec3<bool>(true))
fn test_align_constant_4294967295_by_lane_vec3u(lane: u32) -> vec3<bool> {
    let alignment = vec3u(lane + 1u, lane + 2u, lane + 3u);
    let down = vec3u(
            (4294967295u - long_division(4294967295u, alignment.x).y),
            (4294967295u - long_division(4294967295u, alignment.y).y),
            (4294967295u - long_division(4294967295u, alignment.z).y),
        );
    let up = vec3u(
            select(
                4294967295u + alignment.x - long_division(4294967295u, alignment.x).y,
                4294967295u,
                long_division(4294967295u, alignment.x).y == 0u,
            ),
            select(
                4294967295u + alignment.y - long_division(4294967295u, alignment.y).y,
                4294967295u,
                long_division(4294967295u, alignment.y).y == 0u,
            ),
            select(
                4294967295u + alignment.z - long_division(4294967295u, alignment.z).y,
                4294967295u,
                long_division(4294967295u, alignment.z).y == 0u,
            ),
        );
    return (align_down_vec3u(vec3u(4294967295u), alignment) == down)
        & (align_up_vec3u(vec3u(4294967295u), alignment) == up);
}

@expects(vec4u(32u, 12u, 0xFFFFFFF0u, 8u))
fn test_align_down_pow2_per_lane_vec4u() -> vec4u {
    return align_down_pow2_vec4u(vec4u(37u, 13u, 0xFFFFFFF1u, 8u), vec4u(16u, 4u, 16u, 8u));
}

@expects(vec4u(48u, 16u, 0u, 8u))
fn test_align_up_pow2_per_lane_vec4u() -> vec4u {
    return align_up_pow2_vec4u(vec4u(37u, 13u, 0xFFFFFFF1u, 8u), vec4u(16u, 4u, 16u, 8u));
}

@expects(vec4u(36u, 10u, 4294967292u, 9u))
fn test_align_down_per_lane_vec4u() -> vec4u {
    return align_down_vec4u(vec4u(37u, 13u, 4294967293u, 9u), vec4u(12u, 5u, 12u, 3u));
}

@expects(vec4u(48u, 15u, 8u, 9u))
fn test_align_up_per_lane_vec4u() -> vec4u {
    return align_up_vec4u(vec4u(37u, 13u, 4294967293u, 9u), vec4u(12u, 5u, 12u, 3u));
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec4<bool>(true))
fn test_align_constant_2147483649_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let alignment = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let down = vec4u(
            (2147483649u - long_division(2147483649u, alignment.x).y),
            (2147483649u - long_division(2147483649u, alignment.y).y),
            (2147483649u - long_division(2147483649u, alignment.z).y),
            (2147483649u - long_division(2147483649u, alignment.w).y),
        );
    let up = vec4u(
            select(
                2147483649u + alignment.x - long_division(2147483649u, alignment.x).y,
                2147483649u,
                long_division(2147483649u, alignment.x).y == 0u,
            ),
            select(
                2147483649u + alignment.y - long_division(2147483649u, alignment.y).y,
                2147483649u,
                long_division(2147483649u, alignment.y).y == 0u,
            ),
            select(
                2147483649u + alignment.z - long_division(2147483649u, alignment.z).y,
                2147483649u,
                long_division(2147483649u, alignment.z).y == 0u,
            ),
            select(
                2147483649u + alignment.w - long_division(2147483649u, alignment.w).y,
                2147483649u,
                long_division(2147483649u, alignment.w).y == 0u,
            ),
        );
    return (align_down_vec4u(vec4u(2147483649u), alignment) == down)
        & (align_up_vec4u(vec4u(2147483649u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec4<bool>(true))
fn test_align_constant_4294967168_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let alignment = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let down = vec4u(
            (4294967168u - long_division(4294967168u, alignment.x).y),
            (4294967168u - long_division(4294967168u, alignment.y).y),
            (4294967168u - long_division(4294967168u, alignment.z).y),
            (4294967168u - long_division(4294967168u, alignment.w).y),
        );
    let up = vec4u(
            select(
                4294967168u + alignment.x - long_division(4294967168u, alignment.x).y,
                4294967168u,
                long_division(4294967168u, alignment.x).y == 0u,
            ),
            select(
                4294967168u + alignment.y - long_division(4294967168u, alignment.y).y,
                4294967168u,
                long_division(4294967168u, alignment.y).y == 0u,
            ),
            select(
                4294967168u + alignment.z - long_division(4294967168u, alignment.z).y,
                4294967168u,
                long_division(4294967168u, alignment.z).y == 0u,
            ),
            select(
                4294967168u + alignment.w - long_division(4294967168u, alignment.w).y,
                4294967168u,
                long_division(4294967168u, alignment.w).y == 0u,
            ),
        );
    return (align_down_vec4u(vec4u(4294967168u), alignment) == down)
        & (align_up_vec4u(vec4u(4294967168u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec4<bool>(true))
fn test_align_constant_4294967291_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let alignment = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let down = vec4u(
            (4294967291u - long_division(4294967291u, alignment.x).y),
            (4294967291u - long_division(4294967291u, alignment.y).y),
            (4294967291u - long_division(4294967291u, alignment.z).y),
            (4294967291u - long_division(4294967291u, alignment.w).y),
        );
    let up = vec4u(
            select(
                4294967291u + alignment.x - long_division(4294967291u, alignment.x).y,
                4294967291u,
                long_division(4294967291u, alignment.x).y == 0u,
            ),
            select(
                4294967291u + alignment.y - long_division(4294967291u, alignment.y).y,
                4294967291u,
                long_division(4294967291u, alignment.y).y == 0u,
            ),
            select(
                4294967291u + alignment.z - long_division(4294967291u, alignment.z).y,
                4294967291u,
                long_division(4294967291u, alignment.z).y == 0u,
            ),
            select(
                4294967291u + alignment.w - long_division(4294967291u, alignment.w).y,
                4294967291u,
                long_division(4294967291u, alignment.w).y == 0u,
            ),
        );
    return (align_down_vec4u(vec4u(4294967291u), alignment) == down)
        & (align_up_vec4u(vec4u(4294967291u), alignment) == up);
}

// A constant `value` with an alignment known only at run time. Rounding up
// wraps modulo 2^32 when the next multiple does not fit.
@expects(vec4<bool>(true))
fn test_align_constant_4294967295_by_lane_vec4u(lane: u32) -> vec4<bool> {
    let alignment = vec4u(lane + 1u, lane + 2u, lane + 3u, lane + 4u);
    let down = vec4u(
            (4294967295u - long_division(4294967295u, alignment.x).y),
            (4294967295u - long_division(4294967295u, alignment.y).y),
            (4294967295u - long_division(4294967295u, alignment.z).y),
            (4294967295u - long_division(4294967295u, alignment.w).y),
        );
    let up = vec4u(
            select(
                4294967295u + alignment.x - long_division(4294967295u, alignment.x).y,
                4294967295u,
                long_division(4294967295u, alignment.x).y == 0u,
            ),
            select(
                4294967295u + alignment.y - long_division(4294967295u, alignment.y).y,
                4294967295u,
                long_division(4294967295u, alignment.y).y == 0u,
            ),
            select(
                4294967295u + alignment.z - long_division(4294967295u, alignment.z).y,
                4294967295u,
                long_division(4294967295u, alignment.z).y == 0u,
            ),
            select(
                4294967295u + alignment.w - long_division(4294967295u, alignment.w).y,
                4294967295u,
                long_division(4294967295u, alignment.w).y == 0u,
            ),
        );
    return (align_down_vec4u(vec4u(4294967295u), alignment) == down)
        & (align_up_vec4u(vec4u(4294967295u), alignment) == up);
}
