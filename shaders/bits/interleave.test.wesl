// Generated from src/shaders/bits/interleave.test.wesl.j2. Do not edit.
import nibe_gpu::bits::interleave::{
    compact_bits_2d,
    compact_bits_3d,
    spread_bits_2d,
    spread_bits_3d
};
import nibe_gpu::bits::interleave::{deinterleave_2d, deinterleave_3d, interleave_2d, interleave_3d};

// Expected values follow the documented bit positions, calculated one bit at a
// time without using the library functions or their shift-and-mask sequences.

@expects(1u)
fn test_spread_bits_2d_bit_0() -> u32 {
    return spread_bits_2d(1u);
}

@expects(1u)
fn test_compact_bits_2d_bit_0() -> u32 {
    return compact_bits_2d(1u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_1() -> u32 {
    return compact_bits_2d(2u);
}

@expects(4u)
fn test_spread_bits_2d_bit_1() -> u32 {
    return spread_bits_2d(2u);
}

@expects(2u)
fn test_compact_bits_2d_bit_2() -> u32 {
    return compact_bits_2d(4u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_3() -> u32 {
    return compact_bits_2d(8u);
}

@expects(16u)
fn test_spread_bits_2d_bit_2() -> u32 {
    return spread_bits_2d(4u);
}

@expects(4u)
fn test_compact_bits_2d_bit_4() -> u32 {
    return compact_bits_2d(16u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_5() -> u32 {
    return compact_bits_2d(32u);
}

@expects(64u)
fn test_spread_bits_2d_bit_3() -> u32 {
    return spread_bits_2d(8u);
}

@expects(8u)
fn test_compact_bits_2d_bit_6() -> u32 {
    return compact_bits_2d(64u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_7() -> u32 {
    return compact_bits_2d(128u);
}

@expects(256u)
fn test_spread_bits_2d_bit_4() -> u32 {
    return spread_bits_2d(16u);
}

@expects(16u)
fn test_compact_bits_2d_bit_8() -> u32 {
    return compact_bits_2d(256u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_9() -> u32 {
    return compact_bits_2d(512u);
}

@expects(1024u)
fn test_spread_bits_2d_bit_5() -> u32 {
    return spread_bits_2d(32u);
}

@expects(32u)
fn test_compact_bits_2d_bit_10() -> u32 {
    return compact_bits_2d(1024u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_11() -> u32 {
    return compact_bits_2d(2048u);
}

@expects(4096u)
fn test_spread_bits_2d_bit_6() -> u32 {
    return spread_bits_2d(64u);
}

@expects(64u)
fn test_compact_bits_2d_bit_12() -> u32 {
    return compact_bits_2d(4096u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_13() -> u32 {
    return compact_bits_2d(8192u);
}

@expects(16384u)
fn test_spread_bits_2d_bit_7() -> u32 {
    return spread_bits_2d(128u);
}

@expects(128u)
fn test_compact_bits_2d_bit_14() -> u32 {
    return compact_bits_2d(16384u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_15() -> u32 {
    return compact_bits_2d(32768u);
}

@expects(65536u)
fn test_spread_bits_2d_bit_8() -> u32 {
    return spread_bits_2d(256u);
}

@expects(256u)
fn test_compact_bits_2d_bit_16() -> u32 {
    return compact_bits_2d(65536u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_17() -> u32 {
    return compact_bits_2d(131072u);
}

@expects(262144u)
fn test_spread_bits_2d_bit_9() -> u32 {
    return spread_bits_2d(512u);
}

@expects(512u)
fn test_compact_bits_2d_bit_18() -> u32 {
    return compact_bits_2d(262144u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_19() -> u32 {
    return compact_bits_2d(524288u);
}

@expects(1048576u)
fn test_spread_bits_2d_bit_10() -> u32 {
    return spread_bits_2d(1024u);
}

@expects(1024u)
fn test_compact_bits_2d_bit_20() -> u32 {
    return compact_bits_2d(1048576u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_21() -> u32 {
    return compact_bits_2d(2097152u);
}

@expects(4194304u)
fn test_spread_bits_2d_bit_11() -> u32 {
    return spread_bits_2d(2048u);
}

@expects(2048u)
fn test_compact_bits_2d_bit_22() -> u32 {
    return compact_bits_2d(4194304u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_23() -> u32 {
    return compact_bits_2d(8388608u);
}

@expects(16777216u)
fn test_spread_bits_2d_bit_12() -> u32 {
    return spread_bits_2d(4096u);
}

@expects(4096u)
fn test_compact_bits_2d_bit_24() -> u32 {
    return compact_bits_2d(16777216u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_25() -> u32 {
    return compact_bits_2d(33554432u);
}

@expects(67108864u)
fn test_spread_bits_2d_bit_13() -> u32 {
    return spread_bits_2d(8192u);
}

@expects(8192u)
fn test_compact_bits_2d_bit_26() -> u32 {
    return compact_bits_2d(67108864u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_27() -> u32 {
    return compact_bits_2d(134217728u);
}

@expects(268435456u)
fn test_spread_bits_2d_bit_14() -> u32 {
    return spread_bits_2d(16384u);
}

@expects(16384u)
fn test_compact_bits_2d_bit_28() -> u32 {
    return compact_bits_2d(268435456u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_29() -> u32 {
    return compact_bits_2d(536870912u);
}

@expects(1073741824u)
fn test_spread_bits_2d_bit_15() -> u32 {
    return spread_bits_2d(32768u);
}

@expects(32768u)
fn test_compact_bits_2d_bit_30() -> u32 {
    return compact_bits_2d(1073741824u);
}

// An input with only an odd bit set must produce zero.
@expects(0u)
fn test_compact_bits_2d_ignores_bit_31() -> u32 {
    return compact_bits_2d(2147483648u);
}

@expects(1u)
fn test_spread_bits_3d_bit_0() -> u32 {
    return spread_bits_3d(1u);
}

@expects(1u)
fn test_compact_bits_3d_bit_0() -> u32 {
    return compact_bits_3d(1u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_1_2() -> vec2u {
    return vec2u(compact_bits_3d(2u), compact_bits_3d(4u));
}

@expects(8u)
fn test_spread_bits_3d_bit_1() -> u32 {
    return spread_bits_3d(2u);
}

@expects(2u)
fn test_compact_bits_3d_bit_3() -> u32 {
    return compact_bits_3d(8u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_4_5() -> vec2u {
    return vec2u(compact_bits_3d(16u), compact_bits_3d(32u));
}

@expects(64u)
fn test_spread_bits_3d_bit_2() -> u32 {
    return spread_bits_3d(4u);
}

@expects(4u)
fn test_compact_bits_3d_bit_6() -> u32 {
    return compact_bits_3d(64u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_7_8() -> vec2u {
    return vec2u(compact_bits_3d(128u), compact_bits_3d(256u));
}

@expects(512u)
fn test_spread_bits_3d_bit_3() -> u32 {
    return spread_bits_3d(8u);
}

@expects(8u)
fn test_compact_bits_3d_bit_9() -> u32 {
    return compact_bits_3d(512u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_10_11() -> vec2u {
    return vec2u(compact_bits_3d(1024u), compact_bits_3d(2048u));
}

@expects(4096u)
fn test_spread_bits_3d_bit_4() -> u32 {
    return spread_bits_3d(16u);
}

@expects(16u)
fn test_compact_bits_3d_bit_12() -> u32 {
    return compact_bits_3d(4096u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_13_14() -> vec2u {
    return vec2u(compact_bits_3d(8192u), compact_bits_3d(16384u));
}

@expects(32768u)
fn test_spread_bits_3d_bit_5() -> u32 {
    return spread_bits_3d(32u);
}

@expects(32u)
fn test_compact_bits_3d_bit_15() -> u32 {
    return compact_bits_3d(32768u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_16_17() -> vec2u {
    return vec2u(compact_bits_3d(65536u), compact_bits_3d(131072u));
}

@expects(262144u)
fn test_spread_bits_3d_bit_6() -> u32 {
    return spread_bits_3d(64u);
}

@expects(64u)
fn test_compact_bits_3d_bit_18() -> u32 {
    return compact_bits_3d(262144u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_19_20() -> vec2u {
    return vec2u(compact_bits_3d(524288u), compact_bits_3d(1048576u));
}

@expects(2097152u)
fn test_spread_bits_3d_bit_7() -> u32 {
    return spread_bits_3d(128u);
}

@expects(128u)
fn test_compact_bits_3d_bit_21() -> u32 {
    return compact_bits_3d(2097152u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_22_23() -> vec2u {
    return vec2u(compact_bits_3d(4194304u), compact_bits_3d(8388608u));
}

@expects(16777216u)
fn test_spread_bits_3d_bit_8() -> u32 {
    return spread_bits_3d(256u);
}

@expects(256u)
fn test_compact_bits_3d_bit_24() -> u32 {
    return compact_bits_3d(16777216u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_25_26() -> vec2u {
    return vec2u(compact_bits_3d(33554432u), compact_bits_3d(67108864u));
}

@expects(134217728u)
fn test_spread_bits_3d_bit_9() -> u32 {
    return spread_bits_3d(512u);
}

@expects(512u)
fn test_compact_bits_3d_bit_27() -> u32 {
    return compact_bits_3d(134217728u);
}

// Check each of the two ignored positions between used bits separately.
@expects(vec2u(0u))
fn test_compact_bits_3d_ignores_bits_28_29() -> vec2u {
    return vec2u(compact_bits_3d(268435456u), compact_bits_3d(536870912u));
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_16() -> u32 {
    return spread_bits_2d(65536u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_17() -> u32 {
    return spread_bits_2d(131072u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_18() -> u32 {
    return spread_bits_2d(262144u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_19() -> u32 {
    return spread_bits_2d(524288u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_20() -> u32 {
    return spread_bits_2d(1048576u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_21() -> u32 {
    return spread_bits_2d(2097152u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_22() -> u32 {
    return spread_bits_2d(4194304u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_23() -> u32 {
    return spread_bits_2d(8388608u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_24() -> u32 {
    return spread_bits_2d(16777216u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_25() -> u32 {
    return spread_bits_2d(33554432u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_26() -> u32 {
    return spread_bits_2d(67108864u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_27() -> u32 {
    return spread_bits_2d(134217728u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_28() -> u32 {
    return spread_bits_2d(268435456u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_29() -> u32 {
    return spread_bits_2d(536870912u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_30() -> u32 {
    return spread_bits_2d(1073741824u);
}

@expects(0u)
fn test_spread_bits_2d_ignores_bit_31() -> u32 {
    return spread_bits_2d(2147483648u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_10() -> u32 {
    return spread_bits_3d(1024u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_11() -> u32 {
    return spread_bits_3d(2048u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_12() -> u32 {
    return spread_bits_3d(4096u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_13() -> u32 {
    return spread_bits_3d(8192u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_14() -> u32 {
    return spread_bits_3d(16384u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_15() -> u32 {
    return spread_bits_3d(32768u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_16() -> u32 {
    return spread_bits_3d(65536u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_17() -> u32 {
    return spread_bits_3d(131072u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_18() -> u32 {
    return spread_bits_3d(262144u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_19() -> u32 {
    return spread_bits_3d(524288u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_20() -> u32 {
    return spread_bits_3d(1048576u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_21() -> u32 {
    return spread_bits_3d(2097152u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_22() -> u32 {
    return spread_bits_3d(4194304u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_23() -> u32 {
    return spread_bits_3d(8388608u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_24() -> u32 {
    return spread_bits_3d(16777216u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_25() -> u32 {
    return spread_bits_3d(33554432u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_26() -> u32 {
    return spread_bits_3d(67108864u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_27() -> u32 {
    return spread_bits_3d(134217728u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_28() -> u32 {
    return spread_bits_3d(268435456u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_29() -> u32 {
    return spread_bits_3d(536870912u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_30() -> u32 {
    return spread_bits_3d(1073741824u);
}

@expects(0u)
fn test_spread_bits_3d_ignores_bit_31() -> u32 {
    return spread_bits_3d(2147483648u);
}

@expects(0x00000000u)
fn test_spread_bits_2d_zero() -> u32 {
    return spread_bits_2d(0x00000000u);
}

@expects(0x55555555u)
fn test_spread_bits_2d_all_used() -> u32 {
    return spread_bits_2d(0x0000FFFFu);
}

@expects(0x55555555u)
fn test_spread_bits_2d_all_ones() -> u32 {
    return spread_bits_2d(0xFFFFFFFFu);
}

@expects(0x00000000u)
fn test_spread_bits_2d_only_unused() -> u32 {
    return spread_bits_2d(0xFFFF0000u);
}

@expects(0x11111111u)
fn test_spread_bits_2d_alternating_low() -> u32 {
    return spread_bits_2d(0x00005555u);
}

@expects(0x44444444u)
fn test_spread_bits_2d_alternating_high() -> u32 {
    return spread_bits_2d(0x0000AAAAu);
}

@expects(0x00005555u)
fn test_spread_bits_2d_low_byte() -> u32 {
    return spread_bits_2d(0x000000FFu);
}

@expects(0x55550000u)
fn test_spread_bits_2d_high_byte() -> u32 {
    return spread_bits_2d(0x0000FF00u);
}

@expects(0x01040510u)
fn test_spread_bits_2d_irregular() -> u32 {
    return spread_bits_2d(0x00001234u);
}

@expects(0x01040510u)
fn test_spread_bits_2d_irregular_with_unused() -> u32 {
    return spread_bits_2d(0xABCD1234u);
}

@expects(0x00000000u)
fn test_compact_bits_2d_zero() -> u32 {
    return compact_bits_2d(0x00000000u);
}

@expects(0x0000FFFFu)
fn test_compact_bits_2d_all_used() -> u32 {
    return compact_bits_2d(0x55555555u);
}

@expects(0x0000FFFFu)
fn test_compact_bits_2d_all_ones() -> u32 {
    return compact_bits_2d(0xFFFFFFFFu);
}

@expects(0x00000000u)
fn test_compact_bits_2d_only_unused() -> u32 {
    return compact_bits_2d(0xAAAAAAAAu);
}

@expects(0x00005555u)
fn test_compact_bits_2d_alternating_low() -> u32 {
    return compact_bits_2d(0x11111111u);
}

@expects(0x0000AAAAu)
fn test_compact_bits_2d_alternating_high() -> u32 {
    return compact_bits_2d(0x44444444u);
}

@expects(0x00000001u)
fn test_compact_bits_2d_top_and_bottom() -> u32 {
    return compact_bits_2d(0x80000001u);
}

@expects(0x00001234u)
fn test_compact_bits_2d_irregular() -> u32 {
    return compact_bits_2d(0x01040510u);
}

@expects(0x00001B34u)
fn test_compact_bits_2d_irregular_with_unused() -> u32 {
    return compact_bits_2d(0xABEFAFBAu);
}

@expects(0x000046ECu)
fn test_compact_bits_2d_dense() -> u32 {
    return compact_bits_2d(0x12345678u);
}

@expects(0x00000000u)
fn test_spread_bits_3d_zero() -> u32 {
    return spread_bits_3d(0x00000000u);
}

@expects(0x09249249u)
fn test_spread_bits_3d_all_used() -> u32 {
    return spread_bits_3d(0x000003FFu);
}

@expects(0x09249249u)
fn test_spread_bits_3d_all_ones() -> u32 {
    return spread_bits_3d(0xFFFFFFFFu);
}

@expects(0x00000000u)
fn test_spread_bits_3d_only_unused() -> u32 {
    return spread_bits_3d(0xFFFFFC00u);
}

@expects(0x01041041u)
fn test_spread_bits_3d_alternating_low() -> u32 {
    return spread_bits_3d(0x00000155u);
}

@expects(0x08208208u)
fn test_spread_bits_3d_alternating_high() -> u32 {
    return spread_bits_3d(0x000002AAu);
}

@expects(0x00001249u)
fn test_spread_bits_3d_low_half() -> u32 {
    return spread_bits_3d(0x0000001Fu);
}

@expects(0x09248000u)
fn test_spread_bits_3d_high_half() -> u32 {
    return spread_bits_3d(0x000003E0u);
}

@expects(0x01008009u)
fn test_spread_bits_3d_irregular() -> u32 {
    return spread_bits_3d(0x00000123u);
}

@expects(0x01008009u)
fn test_spread_bits_3d_irregular_with_unused() -> u32 {
    return spread_bits_3d(0xABCDE923u);
}

@expects(0x00000000u)
fn test_compact_bits_3d_zero() -> u32 {
    return compact_bits_3d(0x00000000u);
}

@expects(0x000003FFu)
fn test_compact_bits_3d_all_used() -> u32 {
    return compact_bits_3d(0x09249249u);
}

@expects(0x000003FFu)
fn test_compact_bits_3d_all_ones() -> u32 {
    return compact_bits_3d(0xFFFFFFFFu);
}

@expects(0x000003FFu)
fn test_compact_bits_3d_low_30_bits() -> u32 {
    return compact_bits_3d(0x3FFFFFFFu);
}

@expects(0x00000000u)
fn test_compact_bits_3d_only_unused() -> u32 {
    return compact_bits_3d(0x36DB6DB6u);
}

@expects(0x00000000u)
fn test_compact_bits_3d_second_of_three() -> u32 {
    return compact_bits_3d(0x12492492u);
}

@expects(0x00000000u)
fn test_compact_bits_3d_third_of_three() -> u32 {
    return compact_bits_3d(0x24924924u);
}

@expects(0x00000000u)
fn test_compact_bits_3d_top_two_bits() -> u32 {
    return compact_bits_3d(0xC0000000u);
}

@expects(0x00000155u)
fn test_compact_bits_3d_alternating_low() -> u32 {
    return compact_bits_3d(0x01041041u);
}

@expects(0x000002AAu)
fn test_compact_bits_3d_alternating_high() -> u32 {
    return compact_bits_3d(0x08208208u);
}

@expects(0x000000DEu)
fn test_compact_bits_3d_dense() -> u32 {
    return compact_bits_3d(0x12345678u);
}

@expects(0x00000000u)
fn test_interleave_2d_zero() -> u32 {
    return interleave_2d(vec2u(0x0000u, 0x0000u));
}

@expects(vec2u(0x0000u, 0x0000u))
fn test_deinterleave_2d_zero() -> vec2u {
    return deinterleave_2d(0x00000000u);
}

@expects(0x00000001u)
fn test_interleave_2d_x_bit_0() -> u32 {
    return interleave_2d(vec2u(0x0001u, 0x0000u));
}

@expects(vec2u(0x0001u, 0x0000u))
fn test_deinterleave_2d_x_bit_0() -> vec2u {
    return deinterleave_2d(0x00000001u);
}

@expects(0x00000002u)
fn test_interleave_2d_y_bit_0() -> u32 {
    return interleave_2d(vec2u(0x0000u, 0x0001u));
}

@expects(vec2u(0x0000u, 0x0001u))
fn test_deinterleave_2d_y_bit_0() -> vec2u {
    return deinterleave_2d(0x00000002u);
}

@expects(0x40000000u)
fn test_interleave_2d_x_bit_15() -> u32 {
    return interleave_2d(vec2u(0x8000u, 0x0000u));
}

@expects(vec2u(0x8000u, 0x0000u))
fn test_deinterleave_2d_x_bit_15() -> vec2u {
    return deinterleave_2d(0x40000000u);
}

@expects(0x80000000u)
fn test_interleave_2d_y_bit_15() -> u32 {
    return interleave_2d(vec2u(0x0000u, 0x8000u));
}

@expects(vec2u(0x0000u, 0x8000u))
fn test_deinterleave_2d_y_bit_15() -> vec2u {
    return deinterleave_2d(0x80000000u);
}

@expects(0x55555555u)
fn test_interleave_2d_x_all() -> u32 {
    return interleave_2d(vec2u(0xFFFFu, 0x0000u));
}

@expects(vec2u(0xFFFFu, 0x0000u))
fn test_deinterleave_2d_x_all() -> vec2u {
    return deinterleave_2d(0x55555555u);
}

@expects(0xAAAAAAAAu)
fn test_interleave_2d_y_all() -> u32 {
    return interleave_2d(vec2u(0x0000u, 0xFFFFu));
}

@expects(vec2u(0x0000u, 0xFFFFu))
fn test_deinterleave_2d_y_all() -> vec2u {
    return deinterleave_2d(0xAAAAAAAAu);
}

@expects(0xFFFFFFFFu)
fn test_interleave_2d_both_all() -> u32 {
    return interleave_2d(vec2u(0xFFFFu, 0xFFFFu));
}

@expects(vec2u(0xFFFFu, 0xFFFFu))
fn test_deinterleave_2d_both_all() -> vec2u {
    return deinterleave_2d(0xFFFFFFFFu);
}

@expects(0x00000027u)
fn test_interleave_2d_small() -> u32 {
    return interleave_2d(vec2u(3u, 5u));
}

@expects(vec2u(3u, 5u))
fn test_deinterleave_2d_small() -> vec2u {
    return deinterleave_2d(0x00000027u);
}

@expects(0x898EA5B2u)
fn test_interleave_2d_irregular() -> u32 {
    return interleave_2d(vec2u(0x1234u, 0xABCDu));
}

@expects(vec2u(0x1234u, 0xABCDu))
fn test_deinterleave_2d_irregular() -> vec2u {
    return deinterleave_2d(0x898EA5B2u);
}

@expects(0x464D5A71u)
fn test_interleave_2d_irregular_swapped() -> u32 {
    return interleave_2d(vec2u(0xABCDu, 0x1234u));
}

@expects(vec2u(0xABCDu, 0x1234u))
fn test_deinterleave_2d_irregular_swapped() -> vec2u {
    return deinterleave_2d(0x464D5A71u);
}

// Setting bits `16` to `31` of either component must not change the result.
@expects(vec3u(0x00000000u, 0x898EA5B2u, 0xFFFFFFFFu))
fn test_interleave_2d_ignores_high_bits() -> vec3u {
    return vec3u(
            interleave_2d(vec2u(0xFFFF0000u, 0xFFFF0000u)),
            interleave_2d(vec2u(0xDEAD1234u, 0xBEEFABCDu)),
            interleave_2d(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu)),
        );
}

// Separate an irregular bit pattern into two distinct expected components.
@expects(vec2u(0x152Au, 0xBB34u))
fn test_deinterleave_2d_dense() -> vec2u {
    return deinterleave_2d(0x8B9B0E64u);
}

@expects(0x00000000u)
fn test_interleave_3d_zero() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x000u, 0x000u));
}

@expects(vec3u(0x000u, 0x000u, 0x000u))
fn test_deinterleave_3d_zero() -> vec3u {
    return deinterleave_3d(0x00000000u);
}

@expects(0x00000001u)
fn test_interleave_3d_x_bit_0() -> u32 {
    return interleave_3d(vec3u(0x001u, 0x000u, 0x000u));
}

@expects(vec3u(0x001u, 0x000u, 0x000u))
fn test_deinterleave_3d_x_bit_0() -> vec3u {
    return deinterleave_3d(0x00000001u);
}

@expects(0x00000002u)
fn test_interleave_3d_y_bit_0() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x001u, 0x000u));
}

@expects(vec3u(0x000u, 0x001u, 0x000u))
fn test_deinterleave_3d_y_bit_0() -> vec3u {
    return deinterleave_3d(0x00000002u);
}

@expects(0x00000004u)
fn test_interleave_3d_z_bit_0() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x000u, 0x001u));
}

@expects(vec3u(0x000u, 0x000u, 0x001u))
fn test_deinterleave_3d_z_bit_0() -> vec3u {
    return deinterleave_3d(0x00000004u);
}

@expects(0x08000000u)
fn test_interleave_3d_x_bit_9() -> u32 {
    return interleave_3d(vec3u(0x200u, 0x000u, 0x000u));
}

@expects(vec3u(0x200u, 0x000u, 0x000u))
fn test_deinterleave_3d_x_bit_9() -> vec3u {
    return deinterleave_3d(0x08000000u);
}

@expects(0x10000000u)
fn test_interleave_3d_y_bit_9() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x200u, 0x000u));
}

@expects(vec3u(0x000u, 0x200u, 0x000u))
fn test_deinterleave_3d_y_bit_9() -> vec3u {
    return deinterleave_3d(0x10000000u);
}

@expects(0x20000000u)
fn test_interleave_3d_z_bit_9() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x000u, 0x200u));
}

@expects(vec3u(0x000u, 0x000u, 0x200u))
fn test_deinterleave_3d_z_bit_9() -> vec3u {
    return deinterleave_3d(0x20000000u);
}

@expects(0x09249249u)
fn test_interleave_3d_x_all() -> u32 {
    return interleave_3d(vec3u(0x3FFu, 0x000u, 0x000u));
}

@expects(vec3u(0x3FFu, 0x000u, 0x000u))
fn test_deinterleave_3d_x_all() -> vec3u {
    return deinterleave_3d(0x09249249u);
}

@expects(0x12492492u)
fn test_interleave_3d_y_all() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x3FFu, 0x000u));
}

@expects(vec3u(0x000u, 0x3FFu, 0x000u))
fn test_deinterleave_3d_y_all() -> vec3u {
    return deinterleave_3d(0x12492492u);
}

@expects(0x24924924u)
fn test_interleave_3d_z_all() -> u32 {
    return interleave_3d(vec3u(0x000u, 0x000u, 0x3FFu));
}

@expects(vec3u(0x000u, 0x000u, 0x3FFu))
fn test_deinterleave_3d_z_all() -> vec3u {
    return deinterleave_3d(0x24924924u);
}

@expects(0x3FFFFFFFu)
fn test_interleave_3d_all() -> u32 {
    return interleave_3d(vec3u(0x3FFu, 0x3FFu, 0x3FFu));
}

@expects(vec3u(0x3FFu, 0x3FFu, 0x3FFu))
fn test_deinterleave_3d_all() -> vec3u {
    return deinterleave_3d(0x3FFFFFFFu);
}

@expects(0x000001ABu)
fn test_interleave_3d_small() -> u32 {
    return interleave_3d(vec3u(3u, 5u, 6u));
}

@expects(vec3u(3u, 5u, 6u))
fn test_deinterleave_3d_small() -> vec3u {
    return deinterleave_3d(0x000001ABu);
}

@expects(0x15CAC5ABu)
fn test_interleave_3d_irregular() -> u32 {
    return interleave_3d(vec3u(0x123u, 0x2CDu, 0x1B6u));
}

@expects(vec3u(0x123u, 0x2CDu, 0x1B6u))
fn test_deinterleave_3d_irregular() -> vec3u {
    return deinterleave_3d(0x15CAC5ABu);
}

@expects(0x12345678u)
fn test_interleave_3d_dense() -> u32 {
    return interleave_3d(vec3u(0x0DEu, 0x30Au, 0x052u));
}

@expects(vec3u(0x0DEu, 0x30Au, 0x052u))
fn test_deinterleave_3d_dense() -> vec3u {
    return deinterleave_3d(0x12345678u);
}

// Setting bits `10` to `31` of any component must not change the result.
// Output bits `30` and `31` must remain zero, even when all input bits are set.
@expects(vec3u(0x00000000u, 0x15CAC5ABu, 0x3FFFFFFFu))
fn test_interleave_3d_ignores_high_bits() -> vec3u {
    return vec3u(
            interleave_3d(vec3u(0xFFFFFC00u, 0xFFFFFC00u, 0xFFFFFC00u)),
            interleave_3d(vec3u(0xABCDE523u, 0x12345ECDu, 0xFFFFFDB6u)),
            interleave_3d(vec3u(0xFFFFFFFFu, 0xFFFFFFFFu, 0xFFFFFFFFu)),
        );
}

// An input with only bits `30` and `31` set must produce three zero components.
@expects(vec3u(0u))
fn test_deinterleave_3d_ignores_top_two_bits() -> vec3u {
    return deinterleave_3d(0xC0000000u);
}

@expects(vec3u(0x3FFu))
fn test_deinterleave_3d_all_ones() -> vec3u {
    return deinterleave_3d(0xFFFFFFFFu);
}

@expects(vec3u(0x0DEu, 0x30Au, 0x052u))
fn test_deinterleave_3d_dense_with_top_two_bits() -> vec3u {
    return deinterleave_3d(0xD2345678u);
}
