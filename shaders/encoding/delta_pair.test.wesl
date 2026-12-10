// Generated from src/shaders/encoding/delta_pair.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::pack::{pack_delta_pair_unorm_f32, unpack_delta_pair_unorm_f32};
import nibe_gpu::encoding::pack::{pack_delta_pair_snorm_f32, unpack_delta_pair_snorm_f32};
import nibe_gpu::bits::float::ordered::{encode_ordered_f32, encode_ordered_vec2f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}
// Returns whether every component of `value` is within `tolerance` of the
// matching component of `expected`, inclusive, compared as order-preserving
// integer keys so that a NaN never matches.
fn near_vec2f(value: vec2f, expected: vec2f, tolerance: f32) -> bool {
    return within_vec2f(value, expected - vec2f(tolerance), expected + vec2f(tolerance));
}

// Expected words are worked out by hand. The value's code follows
// `quantize_unorm` or `quantize_snorm`; the step count is
// round((previous - decoded value) / step), saturated to the field. Inputs avoid
// rounding ties.

// 12-bit value, 4-bit steps of 1/128. Value 0.25 is code 1024 = 0x400 and
// decodes to 1024 / 4095 = 0.250061.
// - previous 0.2734375: 2.992 steps, 3.
// - previous 0.2: -6.408 steps, -6 = 0xA.
// - previous 0.5: 31.99 steps, saturates at 7.
// - previous 0.0: -32.01 steps, saturates at -8 = 0x8.
// - previous 2.0 and -1.0 clamp to 1.0 and 0.0 first, then saturate.
@expects(array<u32, 6>(0x3400u, 0xA400u, 0x7400u, 0x8400u, 0x7400u, 0x8400u))
fn test_pack_delta_pair_unorm_words() -> array<u32, 6> {
    let step = 1.0 / 128.0;
    return array<u32, 6>(
            pack_delta_pair_unorm_f32(0.25, 0.2734375, 12u, 4u, step),
            pack_delta_pair_unorm_f32(0.25, 0.2, 12u, 4u, step),
            pack_delta_pair_unorm_f32(0.25, 0.5, 12u, 4u, step),
            pack_delta_pair_unorm_f32(0.25, 0.0, 12u, 4u, step),
            pack_delta_pair_unorm_f32(0.25, 2.0, 12u, 4u, step),
            pack_delta_pair_unorm_f32(0.25, -1.0, 12u, 4u, step),
        );
}

// Widths summing to 32: value 1.0 is code 0xFFFF; previous 0.99 is
// -0.00999999 * 2^20 = -10485.75 steps, -10486 = 0xD70A in 16 bits.
// Smallest widths: value 0.75 in 1 bit is code 1, decoding to 1.0; previous 0.6
// is -1.6 steps of 0.25, -2 = 0b10 in 2 bits: 1 | (2 << 1) = 5.
@expects(vec2u(0xD70AFFFFu, 5u))
fn test_pack_delta_pair_unorm_widths() -> vec2u {
    return vec2u(
            pack_delta_pair_unorm_f32(1.0, 0.99, 16u, 16u, 0.00000095367431640625),
            pack_delta_pair_unorm_f32(0.75, 0.6, 1u, 2u, 0.25),
        );
}

@expects(vec4<bool>(true))
fn test_unpack_delta_pair_unorm_words() -> vec4<bool> {
    let step = 1.0 / 128.0;
    return vec4(
            near_vec2f(
                unpack_delta_pair_unorm_f32(0x3400u, 12u, 4u, step),
                vec2f(0.2500611, 0.2734986),
                0.000001,
            ),
            near_vec2f(
                unpack_delta_pair_unorm_f32(0x8400u, 12u, 4u, step),
                vec2f(0.2500611, 0.1875611),
                0.000001,
            ),
            // Bits above the two fields are ignored.
            near_vec2f(
                unpack_delta_pair_unorm_f32(0xFFFF3400u, 12u, 4u, step),
                vec2f(0.2500611, 0.2734986),
                0.000001,
            ),
            // A negative 16-bit step count sign-extends: 1.0 - 10486 / 2^20.
            near_vec2f(
                unpack_delta_pair_unorm_f32(0xD70AFFFFu, 16u, 16u, 0.00000095367431640625),
                vec2f(1.0, 0.98999977),
                0.0000001,
            ),
        );
}

// The recovered `previous` is clamped to [0, 1]: value 1.0 plus 7 steps, and
// value 0.0 minus 8 steps.
@expects(array<f32, 4>(1.0, 1.0, 0.0, 0.0))
fn test_unpack_delta_pair_unorm_clamps() -> array<f32, 4> {
    let step = 1.0 / 128.0;
    let high = unpack_delta_pair_unorm_f32(0x7FFFu, 12u, 4u, step);
    let low = unpack_delta_pair_unorm_f32(0x8000u, 12u, 4u, step);
    return array<f32, 4>(high.x, high.y, low.x, low.y);
}

// 12-bit value, 4-bit steps of 1/128. Value -0.25 is code -512, field 0xE00, and
// decodes to -512 / 2047 = -0.250122.
// - previous -0.234375: 2.016 steps, 2.
// - previous -0.3: -6.384 steps, -6 = 0xA.
// - previous -1.0: -95.98 steps, saturates at -8.
// - previous 1.0: saturates at 7.
// Value 0.25 is code 512 = 0x200; previous 0.2734375 is 2.984 steps, 3.
@expects(array<u32, 5>(0x2E00u, 0xAE00u, 0x8E00u, 0x7E00u, 0x3200u))
fn test_pack_delta_pair_snorm_words() -> array<u32, 5> {
    let step = 1.0 / 128.0;
    return array<u32, 5>(
            pack_delta_pair_snorm_f32(-0.25, -0.234375, 12u, 4u, step),
            pack_delta_pair_snorm_f32(-0.25, -0.3, 12u, 4u, step),
            pack_delta_pair_snorm_f32(-0.25, -1.0, 12u, 4u, step),
            pack_delta_pair_snorm_f32(-0.25, 1.0, 12u, 4u, step),
            pack_delta_pair_snorm_f32(0.25, 0.2734375, 12u, 4u, step),
        );
}

// Widths summing to 32: value -1.0 is code -32767, field 0x8001; previous -0.99
// is 10485.75 steps of 2^-20, 10486 = 0x28F6.
// Smallest widths: value -1.0 in 2 bits is code -1, field 0b11; previous 0.0 is
// 2 steps of 0.5, saturating at 1: 3 | (1 << 2) = 7.
// Steps count from the decoded value: value 0.4 in 2 bits is
// code 0, decoding to 0.0, so previous 0.45 is 1.8 steps of 0.25, rounded to 2
// (from 0.4 it would be 0.2 steps, rounded to 0): 0 | (2 << 2) = 8.
@expects(vec3u(0x28F68001u, 7u, 8u))
fn test_pack_delta_pair_snorm_widths() -> vec3u {
    return vec3u(
            pack_delta_pair_snorm_f32(-1.0, -0.99, 16u, 16u, 0.00000095367431640625),
            pack_delta_pair_snorm_f32(-1.0, 0.0, 2u, 2u, 0.5),
            pack_delta_pair_snorm_f32(0.4, 0.45, 2u, 4u, 0.25),
        );
}

@expects(vec3<bool>(true))
fn test_unpack_delta_pair_snorm_words() -> vec3<bool> {
    let step = 1.0 / 128.0;
    return vec3(
            near_vec2f(
                unpack_delta_pair_snorm_f32(0x8E00u, 12u, 4u, step),
                vec2f(-0.2501221, -0.3126221),
                0.000001,
            ),
            // Bits above the two fields are ignored.
            near_vec2f(
                unpack_delta_pair_snorm_f32(0xFFFF2E00u, 12u, 4u, step),
                vec2f(-0.2501221, -0.2344971),
                0.000001,
            ),
            near_vec2f(
                unpack_delta_pair_snorm_f32(0x28F68001u, 16u, 16u, 0.00000095367431640625),
                vec2f(-1.0, -0.98999977),
                0.0000001,
            ),
        );
}

// Endpoints decode exactly. Field 0x801 is -2047, which is -1.0:
// - with -8 steps, `previous` clamps to -1.0;
// - with 7 steps, `previous` is -1.0 + 7 / 128 = -0.9453125.
// Field 0x800 is -2048, which also reads as -1.0.
@expects(array<f32, 6>(-1.0, -1.0, -1.0, -0.9453125, -1.0, -1.0))
fn test_unpack_delta_pair_snorm_endpoints() -> array<f32, 6> {
    let step = 1.0 / 128.0;
    let clamped = unpack_delta_pair_snorm_f32(0x8801u, 12u, 4u, step);
    let raised = unpack_delta_pair_snorm_f32(0x7801u, 12u, 4u, step);
    let extra = unpack_delta_pair_snorm_f32(0x0800u, 12u, 4u, step);
    return array<f32, 6>(clamped.x, clamped.y, raised.x, raised.y, extra.x, extra.y);
}

// Round trips without saturation: `value` is within half a code and `previous`
// within half a step, plus rounding.
@expects(vec2<bool>(true))
fn test_delta_pair_round_trip() -> vec2<bool> {
    let step = 1.0 / 128.0;
    var unorm_ok = true;
    var snorm_ok = true;
    for(var i = 0u; i < 100u; i++) {
        for(var k = 0u; k < 27u; k++) {
            let offset = (f32(k) * 0.5 - 6.9) * step;
            let unorm_value = 0.1 + f32(i) * 0.0079;
            let unorm_pair = unpack_delta_pair_unorm_f32(
                    pack_delta_pair_unorm_f32(unorm_value, unorm_value + offset, 12u, 4u, step),
                    12u,
                    4u,
                    step,
                );
            unorm_ok = unorm_ok && near(unorm_pair.x, unorm_value, 0.5 / 4095.0 + 0.0000001);
            unorm_ok = unorm_ok && near(unorm_pair.y, unorm_value + offset, 0.5 * step + 0.000001);

            let snorm_value = -0.8 + f32(i) * 0.0161;
            let snorm_pair = unpack_delta_pair_snorm_f32(
                    pack_delta_pair_snorm_f32(snorm_value, snorm_value + offset, 12u, 4u, step),
                    12u,
                    4u,
                    step,
                );
            snorm_ok = snorm_ok && near(snorm_pair.x, snorm_value, 0.5 / 2047.0 + 0.0000001);
            snorm_ok = snorm_ok && near(snorm_pair.y, snorm_value + offset, 0.5 * step + 0.000001);
        }
    }
    return vec2(unorm_ok, snorm_ok);
}
