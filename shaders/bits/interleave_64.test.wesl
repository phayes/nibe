// Generated from src/shaders/bits/interleave_64.test.wesl.j2. Do not edit.
import nibe_gpu::bits::interleave::{
    compact_bits_2d_64,
    compact_bits_3d_64,
    spread_bits_2d_64,
    spread_bits_3d_64
};
import nibe_gpu::bits::interleave::{
    deinterleave_2d_64,
    deinterleave_3d_64,
    interleave_2d_64,
    interleave_3d_64
};
import nibe_gpu::math::integer::wide::{U64, cmp_u64};

// Expected results come from the documented bit positions, independently of
// the functions under test. Each 64-bit value is written as its `U64` words,
// `vec2u(low word, high word)`: the low word holds bits `0` to `31`, and the
// high word holds bits `32` to `63`.

@expects(vec2u(1u, 0u))
fn test_spread_bits_2d_64_bit_0() -> vec2u {
    return spread_bits_2d_64(1u).words;
}

@expects(1u)
fn test_compact_bits_2d_64_bit_0() -> u32 {
    return compact_bits_2d_64(U64(vec2u(1u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_1() -> u32 {
    return compact_bits_2d_64(U64(vec2u(2u, 0u)));
}

@expects(vec2u(4u, 0u))
fn test_spread_bits_2d_64_bit_1() -> vec2u {
    return spread_bits_2d_64(2u).words;
}

@expects(2u)
fn test_compact_bits_2d_64_bit_2() -> u32 {
    return compact_bits_2d_64(U64(vec2u(4u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_3() -> u32 {
    return compact_bits_2d_64(U64(vec2u(8u, 0u)));
}

@expects(vec2u(16u, 0u))
fn test_spread_bits_2d_64_bit_2() -> vec2u {
    return spread_bits_2d_64(4u).words;
}

@expects(4u)
fn test_compact_bits_2d_64_bit_4() -> u32 {
    return compact_bits_2d_64(U64(vec2u(16u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_5() -> u32 {
    return compact_bits_2d_64(U64(vec2u(32u, 0u)));
}

@expects(vec2u(64u, 0u))
fn test_spread_bits_2d_64_bit_3() -> vec2u {
    return spread_bits_2d_64(8u).words;
}

@expects(8u)
fn test_compact_bits_2d_64_bit_6() -> u32 {
    return compact_bits_2d_64(U64(vec2u(64u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_7() -> u32 {
    return compact_bits_2d_64(U64(vec2u(128u, 0u)));
}

@expects(vec2u(256u, 0u))
fn test_spread_bits_2d_64_bit_4() -> vec2u {
    return spread_bits_2d_64(16u).words;
}

@expects(16u)
fn test_compact_bits_2d_64_bit_8() -> u32 {
    return compact_bits_2d_64(U64(vec2u(256u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_9() -> u32 {
    return compact_bits_2d_64(U64(vec2u(512u, 0u)));
}

@expects(vec2u(1024u, 0u))
fn test_spread_bits_2d_64_bit_5() -> vec2u {
    return spread_bits_2d_64(32u).words;
}

@expects(32u)
fn test_compact_bits_2d_64_bit_10() -> u32 {
    return compact_bits_2d_64(U64(vec2u(1024u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_11() -> u32 {
    return compact_bits_2d_64(U64(vec2u(2048u, 0u)));
}

@expects(vec2u(4096u, 0u))
fn test_spread_bits_2d_64_bit_6() -> vec2u {
    return spread_bits_2d_64(64u).words;
}

@expects(64u)
fn test_compact_bits_2d_64_bit_12() -> u32 {
    return compact_bits_2d_64(U64(vec2u(4096u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_13() -> u32 {
    return compact_bits_2d_64(U64(vec2u(8192u, 0u)));
}

@expects(vec2u(16384u, 0u))
fn test_spread_bits_2d_64_bit_7() -> vec2u {
    return spread_bits_2d_64(128u).words;
}

@expects(128u)
fn test_compact_bits_2d_64_bit_14() -> u32 {
    return compact_bits_2d_64(U64(vec2u(16384u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_15() -> u32 {
    return compact_bits_2d_64(U64(vec2u(32768u, 0u)));
}

@expects(vec2u(65536u, 0u))
fn test_spread_bits_2d_64_bit_8() -> vec2u {
    return spread_bits_2d_64(256u).words;
}

@expects(256u)
fn test_compact_bits_2d_64_bit_16() -> u32 {
    return compact_bits_2d_64(U64(vec2u(65536u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_17() -> u32 {
    return compact_bits_2d_64(U64(vec2u(131072u, 0u)));
}

@expects(vec2u(262144u, 0u))
fn test_spread_bits_2d_64_bit_9() -> vec2u {
    return spread_bits_2d_64(512u).words;
}

@expects(512u)
fn test_compact_bits_2d_64_bit_18() -> u32 {
    return compact_bits_2d_64(U64(vec2u(262144u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_19() -> u32 {
    return compact_bits_2d_64(U64(vec2u(524288u, 0u)));
}

@expects(vec2u(1048576u, 0u))
fn test_spread_bits_2d_64_bit_10() -> vec2u {
    return spread_bits_2d_64(1024u).words;
}

@expects(1024u)
fn test_compact_bits_2d_64_bit_20() -> u32 {
    return compact_bits_2d_64(U64(vec2u(1048576u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_21() -> u32 {
    return compact_bits_2d_64(U64(vec2u(2097152u, 0u)));
}

@expects(vec2u(4194304u, 0u))
fn test_spread_bits_2d_64_bit_11() -> vec2u {
    return spread_bits_2d_64(2048u).words;
}

@expects(2048u)
fn test_compact_bits_2d_64_bit_22() -> u32 {
    return compact_bits_2d_64(U64(vec2u(4194304u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_23() -> u32 {
    return compact_bits_2d_64(U64(vec2u(8388608u, 0u)));
}

@expects(vec2u(16777216u, 0u))
fn test_spread_bits_2d_64_bit_12() -> vec2u {
    return spread_bits_2d_64(4096u).words;
}

@expects(4096u)
fn test_compact_bits_2d_64_bit_24() -> u32 {
    return compact_bits_2d_64(U64(vec2u(16777216u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_25() -> u32 {
    return compact_bits_2d_64(U64(vec2u(33554432u, 0u)));
}

@expects(vec2u(67108864u, 0u))
fn test_spread_bits_2d_64_bit_13() -> vec2u {
    return spread_bits_2d_64(8192u).words;
}

@expects(8192u)
fn test_compact_bits_2d_64_bit_26() -> u32 {
    return compact_bits_2d_64(U64(vec2u(67108864u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_27() -> u32 {
    return compact_bits_2d_64(U64(vec2u(134217728u, 0u)));
}

@expects(vec2u(268435456u, 0u))
fn test_spread_bits_2d_64_bit_14() -> vec2u {
    return spread_bits_2d_64(16384u).words;
}

@expects(16384u)
fn test_compact_bits_2d_64_bit_28() -> u32 {
    return compact_bits_2d_64(U64(vec2u(268435456u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_29() -> u32 {
    return compact_bits_2d_64(U64(vec2u(536870912u, 0u)));
}

@expects(vec2u(1073741824u, 0u))
fn test_spread_bits_2d_64_bit_15() -> vec2u {
    return spread_bits_2d_64(32768u).words;
}

@expects(32768u)
fn test_compact_bits_2d_64_bit_30() -> u32 {
    return compact_bits_2d_64(U64(vec2u(1073741824u, 0u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_31() -> u32 {
    return compact_bits_2d_64(U64(vec2u(2147483648u, 0u)));
}

@expects(vec2u(0u, 1u))
fn test_spread_bits_2d_64_bit_16() -> vec2u {
    return spread_bits_2d_64(65536u).words;
}

@expects(65536u)
fn test_compact_bits_2d_64_bit_32() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 1u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_33() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 2u)));
}

@expects(vec2u(0u, 4u))
fn test_spread_bits_2d_64_bit_17() -> vec2u {
    return spread_bits_2d_64(131072u).words;
}

@expects(131072u)
fn test_compact_bits_2d_64_bit_34() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 4u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_35() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 8u)));
}

@expects(vec2u(0u, 16u))
fn test_spread_bits_2d_64_bit_18() -> vec2u {
    return spread_bits_2d_64(262144u).words;
}

@expects(262144u)
fn test_compact_bits_2d_64_bit_36() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 16u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_37() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 32u)));
}

@expects(vec2u(0u, 64u))
fn test_spread_bits_2d_64_bit_19() -> vec2u {
    return spread_bits_2d_64(524288u).words;
}

@expects(524288u)
fn test_compact_bits_2d_64_bit_38() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 64u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_39() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 128u)));
}

@expects(vec2u(0u, 256u))
fn test_spread_bits_2d_64_bit_20() -> vec2u {
    return spread_bits_2d_64(1048576u).words;
}

@expects(1048576u)
fn test_compact_bits_2d_64_bit_40() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 256u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_41() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 512u)));
}

@expects(vec2u(0u, 1024u))
fn test_spread_bits_2d_64_bit_21() -> vec2u {
    return spread_bits_2d_64(2097152u).words;
}

@expects(2097152u)
fn test_compact_bits_2d_64_bit_42() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 1024u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_43() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 2048u)));
}

@expects(vec2u(0u, 4096u))
fn test_spread_bits_2d_64_bit_22() -> vec2u {
    return spread_bits_2d_64(4194304u).words;
}

@expects(4194304u)
fn test_compact_bits_2d_64_bit_44() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 4096u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_45() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 8192u)));
}

@expects(vec2u(0u, 16384u))
fn test_spread_bits_2d_64_bit_23() -> vec2u {
    return spread_bits_2d_64(8388608u).words;
}

@expects(8388608u)
fn test_compact_bits_2d_64_bit_46() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 16384u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_47() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 32768u)));
}

@expects(vec2u(0u, 65536u))
fn test_spread_bits_2d_64_bit_24() -> vec2u {
    return spread_bits_2d_64(16777216u).words;
}

@expects(16777216u)
fn test_compact_bits_2d_64_bit_48() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 65536u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_49() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 131072u)));
}

@expects(vec2u(0u, 262144u))
fn test_spread_bits_2d_64_bit_25() -> vec2u {
    return spread_bits_2d_64(33554432u).words;
}

@expects(33554432u)
fn test_compact_bits_2d_64_bit_50() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 262144u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_51() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 524288u)));
}

@expects(vec2u(0u, 1048576u))
fn test_spread_bits_2d_64_bit_26() -> vec2u {
    return spread_bits_2d_64(67108864u).words;
}

@expects(67108864u)
fn test_compact_bits_2d_64_bit_52() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 1048576u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_53() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 2097152u)));
}

@expects(vec2u(0u, 4194304u))
fn test_spread_bits_2d_64_bit_27() -> vec2u {
    return spread_bits_2d_64(134217728u).words;
}

@expects(134217728u)
fn test_compact_bits_2d_64_bit_54() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 4194304u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_55() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 8388608u)));
}

@expects(vec2u(0u, 16777216u))
fn test_spread_bits_2d_64_bit_28() -> vec2u {
    return spread_bits_2d_64(268435456u).words;
}

@expects(268435456u)
fn test_compact_bits_2d_64_bit_56() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 16777216u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_57() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 33554432u)));
}

@expects(vec2u(0u, 67108864u))
fn test_spread_bits_2d_64_bit_29() -> vec2u {
    return spread_bits_2d_64(536870912u).words;
}

@expects(536870912u)
fn test_compact_bits_2d_64_bit_58() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 67108864u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_59() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 134217728u)));
}

@expects(vec2u(0u, 268435456u))
fn test_spread_bits_2d_64_bit_30() -> vec2u {
    return spread_bits_2d_64(1073741824u).words;
}

@expects(1073741824u)
fn test_compact_bits_2d_64_bit_60() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 268435456u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_61() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 536870912u)));
}

@expects(vec2u(0u, 1073741824u))
fn test_spread_bits_2d_64_bit_31() -> vec2u {
    return spread_bits_2d_64(2147483648u).words;
}

@expects(2147483648u)
fn test_compact_bits_2d_64_bit_62() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 1073741824u)));
}

// Compacting discards odd bits, so this input must produce zero.
@expects(0u)
fn test_compact_bits_2d_64_ignores_bit_63() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0u, 2147483648u)));
}

@expects(vec2u(1u, 0u))
fn test_spread_bits_3d_64_bit_0() -> vec2u {
    return spread_bits_3d_64(1u).words;
}

@expects(1u)
fn test_compact_bits_3d_64_bit_0() -> u32 {
    return compact_bits_3d_64(U64(vec2u(1u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_1_2() -> vec2u {
    return vec2u(compact_bits_3d_64(U64(vec2u(2u, 0u))), compact_bits_3d_64(U64(vec2u(4u, 0u))));
}

@expects(vec2u(8u, 0u))
fn test_spread_bits_3d_64_bit_1() -> vec2u {
    return spread_bits_3d_64(2u).words;
}

@expects(2u)
fn test_compact_bits_3d_64_bit_3() -> u32 {
    return compact_bits_3d_64(U64(vec2u(8u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_4_5() -> vec2u {
    return vec2u(compact_bits_3d_64(U64(vec2u(16u, 0u))), compact_bits_3d_64(U64(vec2u(32u, 0u))));
}

@expects(vec2u(64u, 0u))
fn test_spread_bits_3d_64_bit_2() -> vec2u {
    return spread_bits_3d_64(4u).words;
}

@expects(4u)
fn test_compact_bits_3d_64_bit_6() -> u32 {
    return compact_bits_3d_64(U64(vec2u(64u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_7_8() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(128u, 0u))),
            compact_bits_3d_64(U64(vec2u(256u, 0u))),
        );
}

@expects(vec2u(512u, 0u))
fn test_spread_bits_3d_64_bit_3() -> vec2u {
    return spread_bits_3d_64(8u).words;
}

@expects(8u)
fn test_compact_bits_3d_64_bit_9() -> u32 {
    return compact_bits_3d_64(U64(vec2u(512u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_10_11() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(1024u, 0u))),
            compact_bits_3d_64(U64(vec2u(2048u, 0u))),
        );
}

@expects(vec2u(4096u, 0u))
fn test_spread_bits_3d_64_bit_4() -> vec2u {
    return spread_bits_3d_64(16u).words;
}

@expects(16u)
fn test_compact_bits_3d_64_bit_12() -> u32 {
    return compact_bits_3d_64(U64(vec2u(4096u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_13_14() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(8192u, 0u))),
            compact_bits_3d_64(U64(vec2u(16384u, 0u))),
        );
}

@expects(vec2u(32768u, 0u))
fn test_spread_bits_3d_64_bit_5() -> vec2u {
    return spread_bits_3d_64(32u).words;
}

@expects(32u)
fn test_compact_bits_3d_64_bit_15() -> u32 {
    return compact_bits_3d_64(U64(vec2u(32768u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_16_17() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(65536u, 0u))),
            compact_bits_3d_64(U64(vec2u(131072u, 0u))),
        );
}

@expects(vec2u(262144u, 0u))
fn test_spread_bits_3d_64_bit_6() -> vec2u {
    return spread_bits_3d_64(64u).words;
}

@expects(64u)
fn test_compact_bits_3d_64_bit_18() -> u32 {
    return compact_bits_3d_64(U64(vec2u(262144u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_19_20() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(524288u, 0u))),
            compact_bits_3d_64(U64(vec2u(1048576u, 0u))),
        );
}

@expects(vec2u(2097152u, 0u))
fn test_spread_bits_3d_64_bit_7() -> vec2u {
    return spread_bits_3d_64(128u).words;
}

@expects(128u)
fn test_compact_bits_3d_64_bit_21() -> u32 {
    return compact_bits_3d_64(U64(vec2u(2097152u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_22_23() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(4194304u, 0u))),
            compact_bits_3d_64(U64(vec2u(8388608u, 0u))),
        );
}

@expects(vec2u(16777216u, 0u))
fn test_spread_bits_3d_64_bit_8() -> vec2u {
    return spread_bits_3d_64(256u).words;
}

@expects(256u)
fn test_compact_bits_3d_64_bit_24() -> u32 {
    return compact_bits_3d_64(U64(vec2u(16777216u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_25_26() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(33554432u, 0u))),
            compact_bits_3d_64(U64(vec2u(67108864u, 0u))),
        );
}

@expects(vec2u(134217728u, 0u))
fn test_spread_bits_3d_64_bit_9() -> vec2u {
    return spread_bits_3d_64(512u).words;
}

@expects(512u)
fn test_compact_bits_3d_64_bit_27() -> u32 {
    return compact_bits_3d_64(U64(vec2u(134217728u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_28_29() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(268435456u, 0u))),
            compact_bits_3d_64(U64(vec2u(536870912u, 0u))),
        );
}

@expects(vec2u(1073741824u, 0u))
fn test_spread_bits_3d_64_bit_10() -> vec2u {
    return spread_bits_3d_64(1024u).words;
}

@expects(1024u)
fn test_compact_bits_3d_64_bit_30() -> u32 {
    return compact_bits_3d_64(U64(vec2u(1073741824u, 0u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_31_32() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(2147483648u, 0u))),
            compact_bits_3d_64(U64(vec2u(0u, 1u))),
        );
}

@expects(vec2u(0u, 2u))
fn test_spread_bits_3d_64_bit_11() -> vec2u {
    return spread_bits_3d_64(2048u).words;
}

@expects(2048u)
fn test_compact_bits_3d_64_bit_33() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 2u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_34_35() -> vec2u {
    return vec2u(compact_bits_3d_64(U64(vec2u(0u, 4u))), compact_bits_3d_64(U64(vec2u(0u, 8u))));
}

@expects(vec2u(0u, 16u))
fn test_spread_bits_3d_64_bit_12() -> vec2u {
    return spread_bits_3d_64(4096u).words;
}

@expects(4096u)
fn test_compact_bits_3d_64_bit_36() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 16u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_37_38() -> vec2u {
    return vec2u(compact_bits_3d_64(U64(vec2u(0u, 32u))), compact_bits_3d_64(U64(vec2u(0u, 64u))));
}

@expects(vec2u(0u, 128u))
fn test_spread_bits_3d_64_bit_13() -> vec2u {
    return spread_bits_3d_64(8192u).words;
}

@expects(8192u)
fn test_compact_bits_3d_64_bit_39() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 128u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_40_41() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 256u))),
            compact_bits_3d_64(U64(vec2u(0u, 512u))),
        );
}

@expects(vec2u(0u, 1024u))
fn test_spread_bits_3d_64_bit_14() -> vec2u {
    return spread_bits_3d_64(16384u).words;
}

@expects(16384u)
fn test_compact_bits_3d_64_bit_42() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 1024u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_43_44() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 2048u))),
            compact_bits_3d_64(U64(vec2u(0u, 4096u))),
        );
}

@expects(vec2u(0u, 8192u))
fn test_spread_bits_3d_64_bit_15() -> vec2u {
    return spread_bits_3d_64(32768u).words;
}

@expects(32768u)
fn test_compact_bits_3d_64_bit_45() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 8192u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_46_47() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 16384u))),
            compact_bits_3d_64(U64(vec2u(0u, 32768u))),
        );
}

@expects(vec2u(0u, 65536u))
fn test_spread_bits_3d_64_bit_16() -> vec2u {
    return spread_bits_3d_64(65536u).words;
}

@expects(65536u)
fn test_compact_bits_3d_64_bit_48() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 65536u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_49_50() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 131072u))),
            compact_bits_3d_64(U64(vec2u(0u, 262144u))),
        );
}

@expects(vec2u(0u, 524288u))
fn test_spread_bits_3d_64_bit_17() -> vec2u {
    return spread_bits_3d_64(131072u).words;
}

@expects(131072u)
fn test_compact_bits_3d_64_bit_51() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 524288u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_52_53() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 1048576u))),
            compact_bits_3d_64(U64(vec2u(0u, 2097152u))),
        );
}

@expects(vec2u(0u, 4194304u))
fn test_spread_bits_3d_64_bit_18() -> vec2u {
    return spread_bits_3d_64(262144u).words;
}

@expects(262144u)
fn test_compact_bits_3d_64_bit_54() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 4194304u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_55_56() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 8388608u))),
            compact_bits_3d_64(U64(vec2u(0u, 16777216u))),
        );
}

@expects(vec2u(0u, 33554432u))
fn test_spread_bits_3d_64_bit_19() -> vec2u {
    return spread_bits_3d_64(524288u).words;
}

@expects(524288u)
fn test_compact_bits_3d_64_bit_57() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 33554432u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_58_59() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 67108864u))),
            compact_bits_3d_64(U64(vec2u(0u, 134217728u))),
        );
}

@expects(vec2u(0u, 268435456u))
fn test_spread_bits_3d_64_bit_20() -> vec2u {
    return spread_bits_3d_64(1048576u).words;
}

@expects(1048576u)
fn test_compact_bits_3d_64_bit_60() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 268435456u)));
}

// Each bit in the two-position gap must be ignored on its own.
@expects(vec2u(0u))
fn test_compact_bits_3d_64_ignores_bits_61_62() -> vec2u {
    return vec2u(
            compact_bits_3d_64(U64(vec2u(0u, 536870912u))),
            compact_bits_3d_64(U64(vec2u(0u, 1073741824u))),
        );
}

// Compacting uses bits only through `60`; bit `63` must also be ignored.
@expects(0u)
fn test_compact_bits_3d_64_ignores_bit_63() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0u, 2147483648u)));
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_21() -> vec2u {
    return spread_bits_3d_64(2097152u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_22() -> vec2u {
    return spread_bits_3d_64(4194304u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_23() -> vec2u {
    return spread_bits_3d_64(8388608u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_24() -> vec2u {
    return spread_bits_3d_64(16777216u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_25() -> vec2u {
    return spread_bits_3d_64(33554432u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_26() -> vec2u {
    return spread_bits_3d_64(67108864u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_27() -> vec2u {
    return spread_bits_3d_64(134217728u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_28() -> vec2u {
    return spread_bits_3d_64(268435456u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_29() -> vec2u {
    return spread_bits_3d_64(536870912u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_30() -> vec2u {
    return spread_bits_3d_64(1073741824u).words;
}

@expects(vec2u(0u))
fn test_spread_bits_3d_64_ignores_bit_31() -> vec2u {
    return spread_bits_3d_64(2147483648u).words;
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_spread_bits_2d_64_zero() -> vec2u {
    return spread_bits_2d_64(0x00000000u).words;
}

@expects(vec2u(0x55555555u, 0x55555555u))
fn test_spread_bits_2d_64_all_ones() -> vec2u {
    return spread_bits_2d_64(0xFFFFFFFFu).words;
}

@expects(vec2u(0x55555555u, 0x00000000u))
fn test_spread_bits_2d_64_low_half() -> vec2u {
    return spread_bits_2d_64(0x0000FFFFu).words;
}

@expects(vec2u(0x00000000u, 0x55555555u))
fn test_spread_bits_2d_64_high_half() -> vec2u {
    return spread_bits_2d_64(0xFFFF0000u).words;
}

@expects(vec2u(0x44444444u, 0x44444444u))
fn test_spread_bits_2d_64_alternating() -> vec2u {
    return spread_bits_2d_64(0xAAAAAAAAu).words;
}

@expects(vec2u(0x50515455u, 0x40414445u))
fn test_spread_bits_2d_64_irregular() -> vec2u {
    return spread_bits_2d_64(0x89ABCDEFu).words;
}

@expects(0x00000000u)
fn test_compact_bits_2d_64_zero() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x00000000u, 0x00000000u)));
}

@expects(0xFFFFFFFFu)
fn test_compact_bits_2d_64_all_used() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x55555555u, 0x55555555u)));
}

@expects(0xFFFFFFFFu)
fn test_compact_bits_2d_64_all_ones() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu)));
}

@expects(0x00000000u)
fn test_compact_bits_2d_64_only_unused() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0xAAAAAAAAu, 0xAAAAAAAAu)));
}

@expects(0x0000FFFFu)
fn test_compact_bits_2d_64_low_word() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x55555555u, 0x00000000u)));
}

@expects(0xFFFF0000u)
fn test_compact_bits_2d_64_high_word() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x00000000u, 0x55555555u)));
}

@expects(0x89ABCDEFu)
fn test_compact_bits_2d_64_irregular() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x50515455u, 0x40414445u)));
}

@expects(0xEE44EE44u)
fn test_compact_bits_2d_64_dense() -> u32 {
    return compact_bits_2d_64(U64(vec2u(0x76543210u, 0xFEDCBA98u)));
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_spread_bits_3d_64_zero() -> vec2u {
    return spread_bits_3d_64(0x00000000u).words;
}

@expects(vec2u(0x49249249u, 0x12492492u))
fn test_spread_bits_3d_64_all_used() -> vec2u {
    return spread_bits_3d_64(0x001FFFFFu).words;
}

@expects(vec2u(0x49249249u, 0x12492492u))
fn test_spread_bits_3d_64_all_ones() -> vec2u {
    return spread_bits_3d_64(0xFFFFFFFFu).words;
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_spread_bits_3d_64_only_unused() -> vec2u {
    return spread_bits_3d_64(0xFFE00000u).words;
}

@expects(vec2u(0x41041041u, 0x10410410u))
fn test_spread_bits_3d_64_alternating_low() -> vec2u {
    return spread_bits_3d_64(0x00155555u).words;
}

@expects(vec2u(0x08208208u, 0x02082082u))
fn test_spread_bits_3d_64_alternating_high() -> vec2u {
    return spread_bits_3d_64(0x000AAAAAu).words;
}

@expects(vec2u(0x40241248u, 0x02082092u))
fn test_spread_bits_3d_64_irregular() -> vec2u {
    return spread_bits_3d_64(0x000ABCDEu).words;
}

@expects(vec2u(0x40241248u, 0x02082092u))
fn test_spread_bits_3d_64_irregular_with_unused() -> vec2u {
    return spread_bits_3d_64(0xABCABCDEu).words;
}

@expects(0x00000000u)
fn test_compact_bits_3d_64_zero() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x00000000u, 0x00000000u)));
}

@expects(0x001FFFFFu)
fn test_compact_bits_3d_64_all_used() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x49249249u, 0x12492492u)));
}

@expects(0x001FFFFFu)
fn test_compact_bits_3d_64_all_ones() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu)));
}

@expects(0x00000000u)
fn test_compact_bits_3d_64_second_of_three() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x92492492u, 0x24924924u)));
}

@expects(0x00000000u)
fn test_compact_bits_3d_64_third_of_three() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x24924924u, 0x49249249u)));
}

@expects(0x00155555u)
fn test_compact_bits_3d_64_alternating_low() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x41041041u, 0x10410410u)));
}

@expects(0x000AAAAAu)
fn test_compact_bits_3d_64_alternating_high() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x08208208u, 0x02082082u)));
}

@expects(0x001EB458u)
fn test_compact_bits_3d_64_dense() -> u32 {
    return compact_bits_3d_64(U64(vec2u(0x76543210u, 0xFEDCBA98u)));
}

@expects(vec2u(1u, 0u))
fn test_interleave_2d_64_x_bit_0() -> vec2u {
    return interleave_2d_64(vec2u(1u, 0u)).words;
}

@expects(vec2u(1u, 0u))
fn test_deinterleave_2d_64_bit_0() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(1u, 0u)));
}

@expects(vec2u(2u, 0u))
fn test_interleave_2d_64_y_bit_0() -> vec2u {
    return interleave_2d_64(vec2u(0u, 1u)).words;
}

@expects(vec2u(0u, 1u))
fn test_deinterleave_2d_64_bit_1() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(2u, 0u)));
}

@expects(vec2u(4u, 0u))
fn test_interleave_2d_64_x_bit_1() -> vec2u {
    return interleave_2d_64(vec2u(2u, 0u)).words;
}

@expects(vec2u(2u, 0u))
fn test_deinterleave_2d_64_bit_2() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(4u, 0u)));
}

@expects(vec2u(8u, 0u))
fn test_interleave_2d_64_y_bit_1() -> vec2u {
    return interleave_2d_64(vec2u(0u, 2u)).words;
}

@expects(vec2u(0u, 2u))
fn test_deinterleave_2d_64_bit_3() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(8u, 0u)));
}

@expects(vec2u(16u, 0u))
fn test_interleave_2d_64_x_bit_2() -> vec2u {
    return interleave_2d_64(vec2u(4u, 0u)).words;
}

@expects(vec2u(4u, 0u))
fn test_deinterleave_2d_64_bit_4() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(16u, 0u)));
}

@expects(vec2u(32u, 0u))
fn test_interleave_2d_64_y_bit_2() -> vec2u {
    return interleave_2d_64(vec2u(0u, 4u)).words;
}

@expects(vec2u(0u, 4u))
fn test_deinterleave_2d_64_bit_5() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(32u, 0u)));
}

@expects(vec2u(64u, 0u))
fn test_interleave_2d_64_x_bit_3() -> vec2u {
    return interleave_2d_64(vec2u(8u, 0u)).words;
}

@expects(vec2u(8u, 0u))
fn test_deinterleave_2d_64_bit_6() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(64u, 0u)));
}

@expects(vec2u(128u, 0u))
fn test_interleave_2d_64_y_bit_3() -> vec2u {
    return interleave_2d_64(vec2u(0u, 8u)).words;
}

@expects(vec2u(0u, 8u))
fn test_deinterleave_2d_64_bit_7() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(128u, 0u)));
}

@expects(vec2u(256u, 0u))
fn test_interleave_2d_64_x_bit_4() -> vec2u {
    return interleave_2d_64(vec2u(16u, 0u)).words;
}

@expects(vec2u(16u, 0u))
fn test_deinterleave_2d_64_bit_8() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(256u, 0u)));
}

@expects(vec2u(512u, 0u))
fn test_interleave_2d_64_y_bit_4() -> vec2u {
    return interleave_2d_64(vec2u(0u, 16u)).words;
}

@expects(vec2u(0u, 16u))
fn test_deinterleave_2d_64_bit_9() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(512u, 0u)));
}

@expects(vec2u(1024u, 0u))
fn test_interleave_2d_64_x_bit_5() -> vec2u {
    return interleave_2d_64(vec2u(32u, 0u)).words;
}

@expects(vec2u(32u, 0u))
fn test_deinterleave_2d_64_bit_10() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(1024u, 0u)));
}

@expects(vec2u(2048u, 0u))
fn test_interleave_2d_64_y_bit_5() -> vec2u {
    return interleave_2d_64(vec2u(0u, 32u)).words;
}

@expects(vec2u(0u, 32u))
fn test_deinterleave_2d_64_bit_11() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(2048u, 0u)));
}

@expects(vec2u(4096u, 0u))
fn test_interleave_2d_64_x_bit_6() -> vec2u {
    return interleave_2d_64(vec2u(64u, 0u)).words;
}

@expects(vec2u(64u, 0u))
fn test_deinterleave_2d_64_bit_12() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(4096u, 0u)));
}

@expects(vec2u(8192u, 0u))
fn test_interleave_2d_64_y_bit_6() -> vec2u {
    return interleave_2d_64(vec2u(0u, 64u)).words;
}

@expects(vec2u(0u, 64u))
fn test_deinterleave_2d_64_bit_13() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(8192u, 0u)));
}

@expects(vec2u(16384u, 0u))
fn test_interleave_2d_64_x_bit_7() -> vec2u {
    return interleave_2d_64(vec2u(128u, 0u)).words;
}

@expects(vec2u(128u, 0u))
fn test_deinterleave_2d_64_bit_14() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(16384u, 0u)));
}

@expects(vec2u(32768u, 0u))
fn test_interleave_2d_64_y_bit_7() -> vec2u {
    return interleave_2d_64(vec2u(0u, 128u)).words;
}

@expects(vec2u(0u, 128u))
fn test_deinterleave_2d_64_bit_15() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(32768u, 0u)));
}

@expects(vec2u(65536u, 0u))
fn test_interleave_2d_64_x_bit_8() -> vec2u {
    return interleave_2d_64(vec2u(256u, 0u)).words;
}

@expects(vec2u(256u, 0u))
fn test_deinterleave_2d_64_bit_16() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(65536u, 0u)));
}

@expects(vec2u(131072u, 0u))
fn test_interleave_2d_64_y_bit_8() -> vec2u {
    return interleave_2d_64(vec2u(0u, 256u)).words;
}

@expects(vec2u(0u, 256u))
fn test_deinterleave_2d_64_bit_17() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(131072u, 0u)));
}

@expects(vec2u(262144u, 0u))
fn test_interleave_2d_64_x_bit_9() -> vec2u {
    return interleave_2d_64(vec2u(512u, 0u)).words;
}

@expects(vec2u(512u, 0u))
fn test_deinterleave_2d_64_bit_18() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(262144u, 0u)));
}

@expects(vec2u(524288u, 0u))
fn test_interleave_2d_64_y_bit_9() -> vec2u {
    return interleave_2d_64(vec2u(0u, 512u)).words;
}

@expects(vec2u(0u, 512u))
fn test_deinterleave_2d_64_bit_19() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(524288u, 0u)));
}

@expects(vec2u(1048576u, 0u))
fn test_interleave_2d_64_x_bit_10() -> vec2u {
    return interleave_2d_64(vec2u(1024u, 0u)).words;
}

@expects(vec2u(1024u, 0u))
fn test_deinterleave_2d_64_bit_20() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(1048576u, 0u)));
}

@expects(vec2u(2097152u, 0u))
fn test_interleave_2d_64_y_bit_10() -> vec2u {
    return interleave_2d_64(vec2u(0u, 1024u)).words;
}

@expects(vec2u(0u, 1024u))
fn test_deinterleave_2d_64_bit_21() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(2097152u, 0u)));
}

@expects(vec2u(4194304u, 0u))
fn test_interleave_2d_64_x_bit_11() -> vec2u {
    return interleave_2d_64(vec2u(2048u, 0u)).words;
}

@expects(vec2u(2048u, 0u))
fn test_deinterleave_2d_64_bit_22() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(4194304u, 0u)));
}

@expects(vec2u(8388608u, 0u))
fn test_interleave_2d_64_y_bit_11() -> vec2u {
    return interleave_2d_64(vec2u(0u, 2048u)).words;
}

@expects(vec2u(0u, 2048u))
fn test_deinterleave_2d_64_bit_23() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(8388608u, 0u)));
}

@expects(vec2u(16777216u, 0u))
fn test_interleave_2d_64_x_bit_12() -> vec2u {
    return interleave_2d_64(vec2u(4096u, 0u)).words;
}

@expects(vec2u(4096u, 0u))
fn test_deinterleave_2d_64_bit_24() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(16777216u, 0u)));
}

@expects(vec2u(33554432u, 0u))
fn test_interleave_2d_64_y_bit_12() -> vec2u {
    return interleave_2d_64(vec2u(0u, 4096u)).words;
}

@expects(vec2u(0u, 4096u))
fn test_deinterleave_2d_64_bit_25() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(33554432u, 0u)));
}

@expects(vec2u(67108864u, 0u))
fn test_interleave_2d_64_x_bit_13() -> vec2u {
    return interleave_2d_64(vec2u(8192u, 0u)).words;
}

@expects(vec2u(8192u, 0u))
fn test_deinterleave_2d_64_bit_26() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(67108864u, 0u)));
}

@expects(vec2u(134217728u, 0u))
fn test_interleave_2d_64_y_bit_13() -> vec2u {
    return interleave_2d_64(vec2u(0u, 8192u)).words;
}

@expects(vec2u(0u, 8192u))
fn test_deinterleave_2d_64_bit_27() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(134217728u, 0u)));
}

@expects(vec2u(268435456u, 0u))
fn test_interleave_2d_64_x_bit_14() -> vec2u {
    return interleave_2d_64(vec2u(16384u, 0u)).words;
}

@expects(vec2u(16384u, 0u))
fn test_deinterleave_2d_64_bit_28() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(268435456u, 0u)));
}

@expects(vec2u(536870912u, 0u))
fn test_interleave_2d_64_y_bit_14() -> vec2u {
    return interleave_2d_64(vec2u(0u, 16384u)).words;
}

@expects(vec2u(0u, 16384u))
fn test_deinterleave_2d_64_bit_29() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(536870912u, 0u)));
}

@expects(vec2u(1073741824u, 0u))
fn test_interleave_2d_64_x_bit_15() -> vec2u {
    return interleave_2d_64(vec2u(32768u, 0u)).words;
}

@expects(vec2u(32768u, 0u))
fn test_deinterleave_2d_64_bit_30() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(1073741824u, 0u)));
}

@expects(vec2u(2147483648u, 0u))
fn test_interleave_2d_64_y_bit_15() -> vec2u {
    return interleave_2d_64(vec2u(0u, 32768u)).words;
}

@expects(vec2u(0u, 32768u))
fn test_deinterleave_2d_64_bit_31() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(2147483648u, 0u)));
}

@expects(vec2u(0u, 1u))
fn test_interleave_2d_64_x_bit_16() -> vec2u {
    return interleave_2d_64(vec2u(65536u, 0u)).words;
}

@expects(vec2u(65536u, 0u))
fn test_deinterleave_2d_64_bit_32() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 1u)));
}

@expects(vec2u(0u, 2u))
fn test_interleave_2d_64_y_bit_16() -> vec2u {
    return interleave_2d_64(vec2u(0u, 65536u)).words;
}

@expects(vec2u(0u, 65536u))
fn test_deinterleave_2d_64_bit_33() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 2u)));
}

@expects(vec2u(0u, 4u))
fn test_interleave_2d_64_x_bit_17() -> vec2u {
    return interleave_2d_64(vec2u(131072u, 0u)).words;
}

@expects(vec2u(131072u, 0u))
fn test_deinterleave_2d_64_bit_34() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 4u)));
}

@expects(vec2u(0u, 8u))
fn test_interleave_2d_64_y_bit_17() -> vec2u {
    return interleave_2d_64(vec2u(0u, 131072u)).words;
}

@expects(vec2u(0u, 131072u))
fn test_deinterleave_2d_64_bit_35() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 8u)));
}

@expects(vec2u(0u, 16u))
fn test_interleave_2d_64_x_bit_18() -> vec2u {
    return interleave_2d_64(vec2u(262144u, 0u)).words;
}

@expects(vec2u(262144u, 0u))
fn test_deinterleave_2d_64_bit_36() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 16u)));
}

@expects(vec2u(0u, 32u))
fn test_interleave_2d_64_y_bit_18() -> vec2u {
    return interleave_2d_64(vec2u(0u, 262144u)).words;
}

@expects(vec2u(0u, 262144u))
fn test_deinterleave_2d_64_bit_37() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 32u)));
}

@expects(vec2u(0u, 64u))
fn test_interleave_2d_64_x_bit_19() -> vec2u {
    return interleave_2d_64(vec2u(524288u, 0u)).words;
}

@expects(vec2u(524288u, 0u))
fn test_deinterleave_2d_64_bit_38() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 64u)));
}

@expects(vec2u(0u, 128u))
fn test_interleave_2d_64_y_bit_19() -> vec2u {
    return interleave_2d_64(vec2u(0u, 524288u)).words;
}

@expects(vec2u(0u, 524288u))
fn test_deinterleave_2d_64_bit_39() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 128u)));
}

@expects(vec2u(0u, 256u))
fn test_interleave_2d_64_x_bit_20() -> vec2u {
    return interleave_2d_64(vec2u(1048576u, 0u)).words;
}

@expects(vec2u(1048576u, 0u))
fn test_deinterleave_2d_64_bit_40() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 256u)));
}

@expects(vec2u(0u, 512u))
fn test_interleave_2d_64_y_bit_20() -> vec2u {
    return interleave_2d_64(vec2u(0u, 1048576u)).words;
}

@expects(vec2u(0u, 1048576u))
fn test_deinterleave_2d_64_bit_41() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 512u)));
}

@expects(vec2u(0u, 1024u))
fn test_interleave_2d_64_x_bit_21() -> vec2u {
    return interleave_2d_64(vec2u(2097152u, 0u)).words;
}

@expects(vec2u(2097152u, 0u))
fn test_deinterleave_2d_64_bit_42() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 1024u)));
}

@expects(vec2u(0u, 2048u))
fn test_interleave_2d_64_y_bit_21() -> vec2u {
    return interleave_2d_64(vec2u(0u, 2097152u)).words;
}

@expects(vec2u(0u, 2097152u))
fn test_deinterleave_2d_64_bit_43() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 2048u)));
}

@expects(vec2u(0u, 4096u))
fn test_interleave_2d_64_x_bit_22() -> vec2u {
    return interleave_2d_64(vec2u(4194304u, 0u)).words;
}

@expects(vec2u(4194304u, 0u))
fn test_deinterleave_2d_64_bit_44() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 4096u)));
}

@expects(vec2u(0u, 8192u))
fn test_interleave_2d_64_y_bit_22() -> vec2u {
    return interleave_2d_64(vec2u(0u, 4194304u)).words;
}

@expects(vec2u(0u, 4194304u))
fn test_deinterleave_2d_64_bit_45() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 8192u)));
}

@expects(vec2u(0u, 16384u))
fn test_interleave_2d_64_x_bit_23() -> vec2u {
    return interleave_2d_64(vec2u(8388608u, 0u)).words;
}

@expects(vec2u(8388608u, 0u))
fn test_deinterleave_2d_64_bit_46() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 16384u)));
}

@expects(vec2u(0u, 32768u))
fn test_interleave_2d_64_y_bit_23() -> vec2u {
    return interleave_2d_64(vec2u(0u, 8388608u)).words;
}

@expects(vec2u(0u, 8388608u))
fn test_deinterleave_2d_64_bit_47() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 32768u)));
}

@expects(vec2u(0u, 65536u))
fn test_interleave_2d_64_x_bit_24() -> vec2u {
    return interleave_2d_64(vec2u(16777216u, 0u)).words;
}

@expects(vec2u(16777216u, 0u))
fn test_deinterleave_2d_64_bit_48() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 65536u)));
}

@expects(vec2u(0u, 131072u))
fn test_interleave_2d_64_y_bit_24() -> vec2u {
    return interleave_2d_64(vec2u(0u, 16777216u)).words;
}

@expects(vec2u(0u, 16777216u))
fn test_deinterleave_2d_64_bit_49() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 131072u)));
}

@expects(vec2u(0u, 262144u))
fn test_interleave_2d_64_x_bit_25() -> vec2u {
    return interleave_2d_64(vec2u(33554432u, 0u)).words;
}

@expects(vec2u(33554432u, 0u))
fn test_deinterleave_2d_64_bit_50() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 262144u)));
}

@expects(vec2u(0u, 524288u))
fn test_interleave_2d_64_y_bit_25() -> vec2u {
    return interleave_2d_64(vec2u(0u, 33554432u)).words;
}

@expects(vec2u(0u, 33554432u))
fn test_deinterleave_2d_64_bit_51() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 524288u)));
}

@expects(vec2u(0u, 1048576u))
fn test_interleave_2d_64_x_bit_26() -> vec2u {
    return interleave_2d_64(vec2u(67108864u, 0u)).words;
}

@expects(vec2u(67108864u, 0u))
fn test_deinterleave_2d_64_bit_52() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 1048576u)));
}

@expects(vec2u(0u, 2097152u))
fn test_interleave_2d_64_y_bit_26() -> vec2u {
    return interleave_2d_64(vec2u(0u, 67108864u)).words;
}

@expects(vec2u(0u, 67108864u))
fn test_deinterleave_2d_64_bit_53() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 2097152u)));
}

@expects(vec2u(0u, 4194304u))
fn test_interleave_2d_64_x_bit_27() -> vec2u {
    return interleave_2d_64(vec2u(134217728u, 0u)).words;
}

@expects(vec2u(134217728u, 0u))
fn test_deinterleave_2d_64_bit_54() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 4194304u)));
}

@expects(vec2u(0u, 8388608u))
fn test_interleave_2d_64_y_bit_27() -> vec2u {
    return interleave_2d_64(vec2u(0u, 134217728u)).words;
}

@expects(vec2u(0u, 134217728u))
fn test_deinterleave_2d_64_bit_55() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 8388608u)));
}

@expects(vec2u(0u, 16777216u))
fn test_interleave_2d_64_x_bit_28() -> vec2u {
    return interleave_2d_64(vec2u(268435456u, 0u)).words;
}

@expects(vec2u(268435456u, 0u))
fn test_deinterleave_2d_64_bit_56() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 16777216u)));
}

@expects(vec2u(0u, 33554432u))
fn test_interleave_2d_64_y_bit_28() -> vec2u {
    return interleave_2d_64(vec2u(0u, 268435456u)).words;
}

@expects(vec2u(0u, 268435456u))
fn test_deinterleave_2d_64_bit_57() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 33554432u)));
}

@expects(vec2u(0u, 67108864u))
fn test_interleave_2d_64_x_bit_29() -> vec2u {
    return interleave_2d_64(vec2u(536870912u, 0u)).words;
}

@expects(vec2u(536870912u, 0u))
fn test_deinterleave_2d_64_bit_58() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 67108864u)));
}

@expects(vec2u(0u, 134217728u))
fn test_interleave_2d_64_y_bit_29() -> vec2u {
    return interleave_2d_64(vec2u(0u, 536870912u)).words;
}

@expects(vec2u(0u, 536870912u))
fn test_deinterleave_2d_64_bit_59() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 134217728u)));
}

@expects(vec2u(0u, 268435456u))
fn test_interleave_2d_64_x_bit_30() -> vec2u {
    return interleave_2d_64(vec2u(1073741824u, 0u)).words;
}

@expects(vec2u(1073741824u, 0u))
fn test_deinterleave_2d_64_bit_60() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 268435456u)));
}

@expects(vec2u(0u, 536870912u))
fn test_interleave_2d_64_y_bit_30() -> vec2u {
    return interleave_2d_64(vec2u(0u, 1073741824u)).words;
}

@expects(vec2u(0u, 1073741824u))
fn test_deinterleave_2d_64_bit_61() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 536870912u)));
}

@expects(vec2u(0u, 1073741824u))
fn test_interleave_2d_64_x_bit_31() -> vec2u {
    return interleave_2d_64(vec2u(2147483648u, 0u)).words;
}

@expects(vec2u(2147483648u, 0u))
fn test_deinterleave_2d_64_bit_62() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 1073741824u)));
}

@expects(vec2u(0u, 2147483648u))
fn test_interleave_2d_64_y_bit_31() -> vec2u {
    return interleave_2d_64(vec2u(0u, 2147483648u)).words;
}

@expects(vec2u(0u, 2147483648u))
fn test_deinterleave_2d_64_bit_63() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0u, 2147483648u)));
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_interleave_2d_64_zero() -> vec2u {
    return interleave_2d_64(vec2u(0x00000000u, 0x00000000u)).words;
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_deinterleave_2d_64_zero() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0x00000000u, 0x00000000u)));
}

@expects(vec2u(0x00000027u, 0x00000000u))
fn test_interleave_2d_64_small() -> vec2u {
    return interleave_2d_64(vec2u(3u, 5u)).words;
}

@expects(vec2u(3u, 5u))
fn test_deinterleave_2d_64_small() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0x00000027u, 0x00000000u)));
}

@expects(vec2u(0x55555555u, 0x55555555u))
fn test_interleave_2d_64_x_all() -> vec2u {
    return interleave_2d_64(vec2u(0xFFFFFFFFu, 0x00000000u)).words;
}

@expects(vec2u(0xFFFFFFFFu, 0x00000000u))
fn test_deinterleave_2d_64_x_all() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0x55555555u, 0x55555555u)));
}

@expects(vec2u(0xAAAAAAAAu, 0xAAAAAAAAu))
fn test_interleave_2d_64_y_all() -> vec2u {
    return interleave_2d_64(vec2u(0x00000000u, 0xFFFFFFFFu)).words;
}

@expects(vec2u(0x00000000u, 0xFFFFFFFFu))
fn test_deinterleave_2d_64_y_all() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0xAAAAAAAAu, 0xAAAAAAAAu)));
}

@expects(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_interleave_2d_64_both_all() -> vec2u {
    return interleave_2d_64(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu)).words;
}

@expects(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu))
fn test_deinterleave_2d_64_both_all() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0xFFFFFFFFu, 0xFFFFFFFFu)));
}

@expects(vec2u(0xB3BCBF40u, 0x838C8FB0u))
fn test_interleave_2d_64_irregular() -> vec2u {
    return interleave_2d_64(vec2u(0x12345678u, 0x9ABCDEF0u)).words;
}

@expects(vec2u(0x12345678u, 0x9ABCDEF0u))
fn test_deinterleave_2d_64_irregular() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0xB3BCBF40u, 0x838C8FB0u)));
}

@expects(vec2u(0x65767C7Fu, 0x51564C5Bu))
fn test_interleave_2d_64_irregular_other() -> vec2u {
    return interleave_2d_64(vec2u(0xDEADBEEFu, 0x01234567u)).words;
}

@expects(vec2u(0xDEADBEEFu, 0x01234567u))
fn test_deinterleave_2d_64_irregular_other() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0x65767C7Fu, 0x51564C5Bu)));
}

// Check both recovered components against fixed values for a mixed bit pattern.
@expects(vec2u(0xEE44EE44u, 0xFAFA5050u))
fn test_deinterleave_2d_64_dense() -> vec2u {
    return deinterleave_2d_64(U64(vec2u(0x76543210u, 0xFEDCBA98u)));
}

@expects(vec2u(1u, 0u))
fn test_interleave_3d_64_x_bit_0() -> vec2u {
    return interleave_3d_64(vec3u(1u, 0u, 0u)).words;
}

@expects(vec3u(1u, 0u, 0u))
fn test_deinterleave_3d_64_bit_0() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(1u, 0u)));
}

@expects(vec2u(2u, 0u))
fn test_interleave_3d_64_y_bit_0() -> vec2u {
    return interleave_3d_64(vec3u(0u, 1u, 0u)).words;
}

@expects(vec3u(0u, 1u, 0u))
fn test_deinterleave_3d_64_bit_1() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(2u, 0u)));
}

@expects(vec2u(4u, 0u))
fn test_interleave_3d_64_z_bit_0() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 1u)).words;
}

@expects(vec3u(0u, 0u, 1u))
fn test_deinterleave_3d_64_bit_2() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(4u, 0u)));
}

@expects(vec2u(8u, 0u))
fn test_interleave_3d_64_x_bit_1() -> vec2u {
    return interleave_3d_64(vec3u(2u, 0u, 0u)).words;
}

@expects(vec3u(2u, 0u, 0u))
fn test_deinterleave_3d_64_bit_3() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(8u, 0u)));
}

@expects(vec2u(16u, 0u))
fn test_interleave_3d_64_y_bit_1() -> vec2u {
    return interleave_3d_64(vec3u(0u, 2u, 0u)).words;
}

@expects(vec3u(0u, 2u, 0u))
fn test_deinterleave_3d_64_bit_4() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(16u, 0u)));
}

@expects(vec2u(32u, 0u))
fn test_interleave_3d_64_z_bit_1() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 2u)).words;
}

@expects(vec3u(0u, 0u, 2u))
fn test_deinterleave_3d_64_bit_5() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(32u, 0u)));
}

@expects(vec2u(64u, 0u))
fn test_interleave_3d_64_x_bit_2() -> vec2u {
    return interleave_3d_64(vec3u(4u, 0u, 0u)).words;
}

@expects(vec3u(4u, 0u, 0u))
fn test_deinterleave_3d_64_bit_6() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(64u, 0u)));
}

@expects(vec2u(128u, 0u))
fn test_interleave_3d_64_y_bit_2() -> vec2u {
    return interleave_3d_64(vec3u(0u, 4u, 0u)).words;
}

@expects(vec3u(0u, 4u, 0u))
fn test_deinterleave_3d_64_bit_7() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(128u, 0u)));
}

@expects(vec2u(256u, 0u))
fn test_interleave_3d_64_z_bit_2() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 4u)).words;
}

@expects(vec3u(0u, 0u, 4u))
fn test_deinterleave_3d_64_bit_8() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(256u, 0u)));
}

@expects(vec2u(512u, 0u))
fn test_interleave_3d_64_x_bit_3() -> vec2u {
    return interleave_3d_64(vec3u(8u, 0u, 0u)).words;
}

@expects(vec3u(8u, 0u, 0u))
fn test_deinterleave_3d_64_bit_9() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(512u, 0u)));
}

@expects(vec2u(1024u, 0u))
fn test_interleave_3d_64_y_bit_3() -> vec2u {
    return interleave_3d_64(vec3u(0u, 8u, 0u)).words;
}

@expects(vec3u(0u, 8u, 0u))
fn test_deinterleave_3d_64_bit_10() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(1024u, 0u)));
}

@expects(vec2u(2048u, 0u))
fn test_interleave_3d_64_z_bit_3() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 8u)).words;
}

@expects(vec3u(0u, 0u, 8u))
fn test_deinterleave_3d_64_bit_11() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(2048u, 0u)));
}

@expects(vec2u(4096u, 0u))
fn test_interleave_3d_64_x_bit_4() -> vec2u {
    return interleave_3d_64(vec3u(16u, 0u, 0u)).words;
}

@expects(vec3u(16u, 0u, 0u))
fn test_deinterleave_3d_64_bit_12() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(4096u, 0u)));
}

@expects(vec2u(8192u, 0u))
fn test_interleave_3d_64_y_bit_4() -> vec2u {
    return interleave_3d_64(vec3u(0u, 16u, 0u)).words;
}

@expects(vec3u(0u, 16u, 0u))
fn test_deinterleave_3d_64_bit_13() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(8192u, 0u)));
}

@expects(vec2u(16384u, 0u))
fn test_interleave_3d_64_z_bit_4() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 16u)).words;
}

@expects(vec3u(0u, 0u, 16u))
fn test_deinterleave_3d_64_bit_14() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(16384u, 0u)));
}

@expects(vec2u(32768u, 0u))
fn test_interleave_3d_64_x_bit_5() -> vec2u {
    return interleave_3d_64(vec3u(32u, 0u, 0u)).words;
}

@expects(vec3u(32u, 0u, 0u))
fn test_deinterleave_3d_64_bit_15() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(32768u, 0u)));
}

@expects(vec2u(65536u, 0u))
fn test_interleave_3d_64_y_bit_5() -> vec2u {
    return interleave_3d_64(vec3u(0u, 32u, 0u)).words;
}

@expects(vec3u(0u, 32u, 0u))
fn test_deinterleave_3d_64_bit_16() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(65536u, 0u)));
}

@expects(vec2u(131072u, 0u))
fn test_interleave_3d_64_z_bit_5() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 32u)).words;
}

@expects(vec3u(0u, 0u, 32u))
fn test_deinterleave_3d_64_bit_17() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(131072u, 0u)));
}

@expects(vec2u(262144u, 0u))
fn test_interleave_3d_64_x_bit_6() -> vec2u {
    return interleave_3d_64(vec3u(64u, 0u, 0u)).words;
}

@expects(vec3u(64u, 0u, 0u))
fn test_deinterleave_3d_64_bit_18() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(262144u, 0u)));
}

@expects(vec2u(524288u, 0u))
fn test_interleave_3d_64_y_bit_6() -> vec2u {
    return interleave_3d_64(vec3u(0u, 64u, 0u)).words;
}

@expects(vec3u(0u, 64u, 0u))
fn test_deinterleave_3d_64_bit_19() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(524288u, 0u)));
}

@expects(vec2u(1048576u, 0u))
fn test_interleave_3d_64_z_bit_6() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 64u)).words;
}

@expects(vec3u(0u, 0u, 64u))
fn test_deinterleave_3d_64_bit_20() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(1048576u, 0u)));
}

@expects(vec2u(2097152u, 0u))
fn test_interleave_3d_64_x_bit_7() -> vec2u {
    return interleave_3d_64(vec3u(128u, 0u, 0u)).words;
}

@expects(vec3u(128u, 0u, 0u))
fn test_deinterleave_3d_64_bit_21() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(2097152u, 0u)));
}

@expects(vec2u(4194304u, 0u))
fn test_interleave_3d_64_y_bit_7() -> vec2u {
    return interleave_3d_64(vec3u(0u, 128u, 0u)).words;
}

@expects(vec3u(0u, 128u, 0u))
fn test_deinterleave_3d_64_bit_22() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(4194304u, 0u)));
}

@expects(vec2u(8388608u, 0u))
fn test_interleave_3d_64_z_bit_7() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 128u)).words;
}

@expects(vec3u(0u, 0u, 128u))
fn test_deinterleave_3d_64_bit_23() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(8388608u, 0u)));
}

@expects(vec2u(16777216u, 0u))
fn test_interleave_3d_64_x_bit_8() -> vec2u {
    return interleave_3d_64(vec3u(256u, 0u, 0u)).words;
}

@expects(vec3u(256u, 0u, 0u))
fn test_deinterleave_3d_64_bit_24() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(16777216u, 0u)));
}

@expects(vec2u(33554432u, 0u))
fn test_interleave_3d_64_y_bit_8() -> vec2u {
    return interleave_3d_64(vec3u(0u, 256u, 0u)).words;
}

@expects(vec3u(0u, 256u, 0u))
fn test_deinterleave_3d_64_bit_25() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(33554432u, 0u)));
}

@expects(vec2u(67108864u, 0u))
fn test_interleave_3d_64_z_bit_8() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 256u)).words;
}

@expects(vec3u(0u, 0u, 256u))
fn test_deinterleave_3d_64_bit_26() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(67108864u, 0u)));
}

@expects(vec2u(134217728u, 0u))
fn test_interleave_3d_64_x_bit_9() -> vec2u {
    return interleave_3d_64(vec3u(512u, 0u, 0u)).words;
}

@expects(vec3u(512u, 0u, 0u))
fn test_deinterleave_3d_64_bit_27() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(134217728u, 0u)));
}

@expects(vec2u(268435456u, 0u))
fn test_interleave_3d_64_y_bit_9() -> vec2u {
    return interleave_3d_64(vec3u(0u, 512u, 0u)).words;
}

@expects(vec3u(0u, 512u, 0u))
fn test_deinterleave_3d_64_bit_28() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(268435456u, 0u)));
}

@expects(vec2u(536870912u, 0u))
fn test_interleave_3d_64_z_bit_9() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 512u)).words;
}

@expects(vec3u(0u, 0u, 512u))
fn test_deinterleave_3d_64_bit_29() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(536870912u, 0u)));
}

@expects(vec2u(1073741824u, 0u))
fn test_interleave_3d_64_x_bit_10() -> vec2u {
    return interleave_3d_64(vec3u(1024u, 0u, 0u)).words;
}

@expects(vec3u(1024u, 0u, 0u))
fn test_deinterleave_3d_64_bit_30() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(1073741824u, 0u)));
}

@expects(vec2u(2147483648u, 0u))
fn test_interleave_3d_64_y_bit_10() -> vec2u {
    return interleave_3d_64(vec3u(0u, 1024u, 0u)).words;
}

@expects(vec3u(0u, 1024u, 0u))
fn test_deinterleave_3d_64_bit_31() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(2147483648u, 0u)));
}

@expects(vec2u(0u, 1u))
fn test_interleave_3d_64_z_bit_10() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 1024u)).words;
}

@expects(vec3u(0u, 0u, 1024u))
fn test_deinterleave_3d_64_bit_32() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 1u)));
}

@expects(vec2u(0u, 2u))
fn test_interleave_3d_64_x_bit_11() -> vec2u {
    return interleave_3d_64(vec3u(2048u, 0u, 0u)).words;
}

@expects(vec3u(2048u, 0u, 0u))
fn test_deinterleave_3d_64_bit_33() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 2u)));
}

@expects(vec2u(0u, 4u))
fn test_interleave_3d_64_y_bit_11() -> vec2u {
    return interleave_3d_64(vec3u(0u, 2048u, 0u)).words;
}

@expects(vec3u(0u, 2048u, 0u))
fn test_deinterleave_3d_64_bit_34() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 4u)));
}

@expects(vec2u(0u, 8u))
fn test_interleave_3d_64_z_bit_11() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 2048u)).words;
}

@expects(vec3u(0u, 0u, 2048u))
fn test_deinterleave_3d_64_bit_35() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 8u)));
}

@expects(vec2u(0u, 16u))
fn test_interleave_3d_64_x_bit_12() -> vec2u {
    return interleave_3d_64(vec3u(4096u, 0u, 0u)).words;
}

@expects(vec3u(4096u, 0u, 0u))
fn test_deinterleave_3d_64_bit_36() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 16u)));
}

@expects(vec2u(0u, 32u))
fn test_interleave_3d_64_y_bit_12() -> vec2u {
    return interleave_3d_64(vec3u(0u, 4096u, 0u)).words;
}

@expects(vec3u(0u, 4096u, 0u))
fn test_deinterleave_3d_64_bit_37() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 32u)));
}

@expects(vec2u(0u, 64u))
fn test_interleave_3d_64_z_bit_12() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 4096u)).words;
}

@expects(vec3u(0u, 0u, 4096u))
fn test_deinterleave_3d_64_bit_38() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 64u)));
}

@expects(vec2u(0u, 128u))
fn test_interleave_3d_64_x_bit_13() -> vec2u {
    return interleave_3d_64(vec3u(8192u, 0u, 0u)).words;
}

@expects(vec3u(8192u, 0u, 0u))
fn test_deinterleave_3d_64_bit_39() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 128u)));
}

@expects(vec2u(0u, 256u))
fn test_interleave_3d_64_y_bit_13() -> vec2u {
    return interleave_3d_64(vec3u(0u, 8192u, 0u)).words;
}

@expects(vec3u(0u, 8192u, 0u))
fn test_deinterleave_3d_64_bit_40() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 256u)));
}

@expects(vec2u(0u, 512u))
fn test_interleave_3d_64_z_bit_13() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 8192u)).words;
}

@expects(vec3u(0u, 0u, 8192u))
fn test_deinterleave_3d_64_bit_41() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 512u)));
}

@expects(vec2u(0u, 1024u))
fn test_interleave_3d_64_x_bit_14() -> vec2u {
    return interleave_3d_64(vec3u(16384u, 0u, 0u)).words;
}

@expects(vec3u(16384u, 0u, 0u))
fn test_deinterleave_3d_64_bit_42() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 1024u)));
}

@expects(vec2u(0u, 2048u))
fn test_interleave_3d_64_y_bit_14() -> vec2u {
    return interleave_3d_64(vec3u(0u, 16384u, 0u)).words;
}

@expects(vec3u(0u, 16384u, 0u))
fn test_deinterleave_3d_64_bit_43() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 2048u)));
}

@expects(vec2u(0u, 4096u))
fn test_interleave_3d_64_z_bit_14() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 16384u)).words;
}

@expects(vec3u(0u, 0u, 16384u))
fn test_deinterleave_3d_64_bit_44() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 4096u)));
}

@expects(vec2u(0u, 8192u))
fn test_interleave_3d_64_x_bit_15() -> vec2u {
    return interleave_3d_64(vec3u(32768u, 0u, 0u)).words;
}

@expects(vec3u(32768u, 0u, 0u))
fn test_deinterleave_3d_64_bit_45() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 8192u)));
}

@expects(vec2u(0u, 16384u))
fn test_interleave_3d_64_y_bit_15() -> vec2u {
    return interleave_3d_64(vec3u(0u, 32768u, 0u)).words;
}

@expects(vec3u(0u, 32768u, 0u))
fn test_deinterleave_3d_64_bit_46() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 16384u)));
}

@expects(vec2u(0u, 32768u))
fn test_interleave_3d_64_z_bit_15() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 32768u)).words;
}

@expects(vec3u(0u, 0u, 32768u))
fn test_deinterleave_3d_64_bit_47() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 32768u)));
}

@expects(vec2u(0u, 65536u))
fn test_interleave_3d_64_x_bit_16() -> vec2u {
    return interleave_3d_64(vec3u(65536u, 0u, 0u)).words;
}

@expects(vec3u(65536u, 0u, 0u))
fn test_deinterleave_3d_64_bit_48() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 65536u)));
}

@expects(vec2u(0u, 131072u))
fn test_interleave_3d_64_y_bit_16() -> vec2u {
    return interleave_3d_64(vec3u(0u, 65536u, 0u)).words;
}

@expects(vec3u(0u, 65536u, 0u))
fn test_deinterleave_3d_64_bit_49() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 131072u)));
}

@expects(vec2u(0u, 262144u))
fn test_interleave_3d_64_z_bit_16() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 65536u)).words;
}

@expects(vec3u(0u, 0u, 65536u))
fn test_deinterleave_3d_64_bit_50() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 262144u)));
}

@expects(vec2u(0u, 524288u))
fn test_interleave_3d_64_x_bit_17() -> vec2u {
    return interleave_3d_64(vec3u(131072u, 0u, 0u)).words;
}

@expects(vec3u(131072u, 0u, 0u))
fn test_deinterleave_3d_64_bit_51() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 524288u)));
}

@expects(vec2u(0u, 1048576u))
fn test_interleave_3d_64_y_bit_17() -> vec2u {
    return interleave_3d_64(vec3u(0u, 131072u, 0u)).words;
}

@expects(vec3u(0u, 131072u, 0u))
fn test_deinterleave_3d_64_bit_52() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 1048576u)));
}

@expects(vec2u(0u, 2097152u))
fn test_interleave_3d_64_z_bit_17() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 131072u)).words;
}

@expects(vec3u(0u, 0u, 131072u))
fn test_deinterleave_3d_64_bit_53() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 2097152u)));
}

@expects(vec2u(0u, 4194304u))
fn test_interleave_3d_64_x_bit_18() -> vec2u {
    return interleave_3d_64(vec3u(262144u, 0u, 0u)).words;
}

@expects(vec3u(262144u, 0u, 0u))
fn test_deinterleave_3d_64_bit_54() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 4194304u)));
}

@expects(vec2u(0u, 8388608u))
fn test_interleave_3d_64_y_bit_18() -> vec2u {
    return interleave_3d_64(vec3u(0u, 262144u, 0u)).words;
}

@expects(vec3u(0u, 262144u, 0u))
fn test_deinterleave_3d_64_bit_55() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 8388608u)));
}

@expects(vec2u(0u, 16777216u))
fn test_interleave_3d_64_z_bit_18() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 262144u)).words;
}

@expects(vec3u(0u, 0u, 262144u))
fn test_deinterleave_3d_64_bit_56() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 16777216u)));
}

@expects(vec2u(0u, 33554432u))
fn test_interleave_3d_64_x_bit_19() -> vec2u {
    return interleave_3d_64(vec3u(524288u, 0u, 0u)).words;
}

@expects(vec3u(524288u, 0u, 0u))
fn test_deinterleave_3d_64_bit_57() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 33554432u)));
}

@expects(vec2u(0u, 67108864u))
fn test_interleave_3d_64_y_bit_19() -> vec2u {
    return interleave_3d_64(vec3u(0u, 524288u, 0u)).words;
}

@expects(vec3u(0u, 524288u, 0u))
fn test_deinterleave_3d_64_bit_58() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 67108864u)));
}

@expects(vec2u(0u, 134217728u))
fn test_interleave_3d_64_z_bit_19() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 524288u)).words;
}

@expects(vec3u(0u, 0u, 524288u))
fn test_deinterleave_3d_64_bit_59() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 134217728u)));
}

@expects(vec2u(0u, 268435456u))
fn test_interleave_3d_64_x_bit_20() -> vec2u {
    return interleave_3d_64(vec3u(1048576u, 0u, 0u)).words;
}

@expects(vec3u(1048576u, 0u, 0u))
fn test_deinterleave_3d_64_bit_60() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 268435456u)));
}

@expects(vec2u(0u, 536870912u))
fn test_interleave_3d_64_y_bit_20() -> vec2u {
    return interleave_3d_64(vec3u(0u, 1048576u, 0u)).words;
}

@expects(vec3u(0u, 1048576u, 0u))
fn test_deinterleave_3d_64_bit_61() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 536870912u)));
}

@expects(vec2u(0u, 1073741824u))
fn test_interleave_3d_64_z_bit_20() -> vec2u {
    return interleave_3d_64(vec3u(0u, 0u, 1048576u)).words;
}

@expects(vec3u(0u, 0u, 1048576u))
fn test_deinterleave_3d_64_bit_62() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0u, 1073741824u)));
}

@expects(vec2u(0x00000000u, 0x00000000u))
fn test_interleave_3d_64_zero() -> vec2u {
    return interleave_3d_64(vec3u(0x000000u, 0x000000u, 0x000000u)).words;
}

@expects(vec3u(0x000000u, 0x000000u, 0x000000u))
fn test_deinterleave_3d_64_zero() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x00000000u, 0x00000000u)));
}

@expects(vec2u(0x000001ABu, 0x00000000u))
fn test_interleave_3d_64_small() -> vec2u {
    return interleave_3d_64(vec3u(3u, 5u, 6u)).words;
}

@expects(vec3u(3u, 5u, 6u))
fn test_deinterleave_3d_64_small() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x000001ABu, 0x00000000u)));
}

@expects(vec2u(0x49249249u, 0x12492492u))
fn test_interleave_3d_64_x_all() -> vec2u {
    return interleave_3d_64(vec3u(0x1FFFFFu, 0x000000u, 0x000000u)).words;
}

@expects(vec3u(0x1FFFFFu, 0x000000u, 0x000000u))
fn test_deinterleave_3d_64_x_all() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x49249249u, 0x12492492u)));
}

@expects(vec2u(0x92492492u, 0x24924924u))
fn test_interleave_3d_64_y_all() -> vec2u {
    return interleave_3d_64(vec3u(0x000000u, 0x1FFFFFu, 0x000000u)).words;
}

@expects(vec3u(0x000000u, 0x1FFFFFu, 0x000000u))
fn test_deinterleave_3d_64_y_all() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x92492492u, 0x24924924u)));
}

@expects(vec2u(0x24924924u, 0x49249249u))
fn test_interleave_3d_64_z_all() -> vec2u {
    return interleave_3d_64(vec3u(0x000000u, 0x000000u, 0x1FFFFFu)).words;
}

@expects(vec3u(0x000000u, 0x000000u, 0x1FFFFFu))
fn test_deinterleave_3d_64_z_all() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x24924924u, 0x49249249u)));
}

@expects(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu))
fn test_interleave_3d_64_all() -> vec2u {
    return interleave_3d_64(vec3u(0x1FFFFFu, 0x1FFFFFu, 0x1FFFFFu)).words;
}

@expects(vec3u(0x1FFFFFu, 0x1FFFFFu, 0x1FFFFFu))
fn test_deinterleave_3d_64_all() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu)));
}

@expects(vec2u(0x1B4C0DE7u, 0x0005D3C4u))
fn test_interleave_3d_64_irregular() -> vec2u {
    return interleave_3d_64(vec3u(0x012345u, 0x00ABCDu, 0x01F00Fu)).words;
}

@expects(vec3u(0x012345u, 0x00ABCDu, 0x01F00Fu))
fn test_deinterleave_3d_64_irregular() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x1B4C0DE7u, 0x0005D3C4u)));
}

@expects(vec2u(0xCB434BCBu, 0x2BCB434Bu))
fn test_interleave_3d_64_irregular_other() -> vec2u {
    return interleave_3d_64(vec3u(0x0F0F0Fu, 0x15A5A5u, 0x0C3C3Cu)).words;
}

@expects(vec3u(0x0F0F0Fu, 0x15A5A5u, 0x0C3C3Cu))
fn test_deinterleave_3d_64_irregular_other() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0xCB434BCBu, 0x2BCB434Bu)));
}

@expects(vec2u(0x76543210u, 0x7EDCBA98u))
fn test_interleave_3d_64_dense() -> vec2u {
    return interleave_3d_64(vec3u(0x1EB458u, 0x1E4392u, 0x19EB40u)).words;
}

@expects(vec3u(0x1EB458u, 0x1E4392u, 0x19EB40u))
fn test_deinterleave_3d_64_dense() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x76543210u, 0x7EDCBA98u)));
}

// Higher component bits must be ignored, both alone and alongside retained bits.
@expects(vec4u(0x00000000u, 0x00000000u, 0x1B4C0DE7u, 0x0005D3C4u))
fn test_interleave_3d_64_ignores_high_bits() -> vec4u {
    let unused = interleave_3d_64(vec3u(0xFFE00000u, 0xFFE00000u, 0xFFE00000u));
    let irregular = interleave_3d_64(vec3u(0xABC12345u, 0x1220ABCDu, 0xFFE1F00Fu));
    return vec4u(unused.words, irregular.words);
}

// Even with every input bit set, output bit `63` must be zero.
@expects(vec2u(0xFFFFFFFFu, 0x7FFFFFFFu))
fn test_interleave_3d_64_all_ones() -> vec2u {
    return interleave_3d_64(vec3u(0xFFFFFFFFu)).words;
}

// Bit `63` must not affect the three recovered components.
@expects(vec3u(0x1EB458u, 0x1E4392u, 0x19EB40u))
fn test_deinterleave_3d_64_dense_with_bit_63() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0x76543210u, 0xFEDCBA98u)));
}

@expects(vec3u(0x1FFFFFu))
fn test_deinterleave_3d_64_all_ones() -> vec3u {
    return deinterleave_3d_64(U64(vec2u(0xFFFFFFFFu)));
}

// A value with only bit `32` set is greater than one with bits `0` to `31`
// set. Check both comparison directions to verify that the high word takes
// priority, even though it is stored second.
@expects(vec2i(1i, -1i))
fn test_interleave_3d_64_orders_with_cmp_u64() -> vec2i {
    let high = interleave_3d_64(vec3u(0u, 0u, 0x400u));
    let low = interleave_3d_64(vec3u(0x7FFu, 0x7FFu, 0x3FFu));
    return vec2i(cmp_u64(high, low), cmp_u64(low, high));
}
