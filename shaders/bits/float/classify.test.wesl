// Generated from src/shaders/bits/float/classify.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::classify::is_nan_bits_f32;

import nibe_gpu::bits::float::classify::is_nan_bits_vec2f;

import nibe_gpu::bits::float::classify::is_nan_bits_vec3f;

import nibe_gpu::bits::float::classify::is_nan_bits_vec4f;

import nibe_gpu::bits::float::classify::is_nan_bits_u32;

import nibe_gpu::bits::float::classify::is_nan_bits_vec2u;

import nibe_gpu::bits::float::classify::is_nan_bits_vec3u;

import nibe_gpu::bits::float::classify::is_nan_bits_vec4u;

import nibe_gpu::bits::float::classify::is_inf_bits_f32;

import nibe_gpu::bits::float::classify::is_inf_bits_vec2f;

import nibe_gpu::bits::float::classify::is_inf_bits_vec3f;

import nibe_gpu::bits::float::classify::is_inf_bits_vec4f;

import nibe_gpu::bits::float::classify::is_inf_bits_u32;

import nibe_gpu::bits::float::classify::is_inf_bits_vec2u;

import nibe_gpu::bits::float::classify::is_inf_bits_vec3u;

import nibe_gpu::bits::float::classify::is_inf_bits_vec4u;

import nibe_gpu::bits::float::classify::is_finite_bits_f32;

import nibe_gpu::bits::float::classify::is_finite_bits_vec2f;

import nibe_gpu::bits::float::classify::is_finite_bits_vec3f;

import nibe_gpu::bits::float::classify::is_finite_bits_vec4f;

import nibe_gpu::bits::float::classify::is_finite_bits_u32;

import nibe_gpu::bits::float::classify::is_finite_bits_vec2u;

import nibe_gpu::bits::float::classify::is_finite_bits_vec3u;

import nibe_gpu::bits::float::classify::is_finite_bits_vec4u;

import nibe_gpu::bits::float::classify::is_subnormal_bits_f32;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec2f;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec3f;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec4f;

import nibe_gpu::bits::float::classify::is_subnormal_bits_u32;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec2u;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec3u;

import nibe_gpu::bits::float::classify::is_subnormal_bits_vec4u;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Each case lists its encoding, its kind, and the expected results of
// `is_nan_bits`, `is_inf_bits`, `is_finite_bits`, and `is_subnormal_bits`, in that
// order. The kind says what an `f32` test may assert portably:
// - `"exact"`: normal values and zeros, whose bits WGSL preserves.
// - `"subnormal"`: the value may be flushed to zero, which is then finite and
//   not subnormal.
// - `"nonfinite"`: WGSL gives no guarantee that the value keeps its bits, so
//   `f32` tests check the class only when the bits survived.
// The `u32` tests check every case exactly.

@expects(vec4<bool>(true, false, false, false))
fn test_classify_quiet_nan_u32() -> vec4<bool> {
    let bits = 0x7fc00000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_quiet_nan_f32() -> vec4<bool> {
    let value = f32_from_bits(0x7fc00000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x7fc00000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == true, survived),
            select(true, is_inf_bits_f32(value) == false, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(true, false, false, false))
fn test_classify_signalling_nan_u32() -> vec4<bool> {
    let bits = 0x7f800001u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_signalling_nan_f32() -> vec4<bool> {
    let value = f32_from_bits(0x7f800001u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x7f800001u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == true, survived),
            select(true, is_inf_bits_f32(value) == false, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(true, false, false, false))
fn test_classify_negative_quiet_nan_u32() -> vec4<bool> {
    let bits = 0xffc00000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_quiet_nan_f32() -> vec4<bool> {
    let value = f32_from_bits(0xffc00000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xffc00000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == true, survived),
            select(true, is_inf_bits_f32(value) == false, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(true, false, false, false))
fn test_classify_negative_signalling_nan_u32() -> vec4<bool> {
    let bits = 0xff800001u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_signalling_nan_f32() -> vec4<bool> {
    let value = f32_from_bits(0xff800001u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xff800001u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == true, survived),
            select(true, is_inf_bits_f32(value) == false, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(true, false, false, false))
fn test_classify_all_ones_nan_u32() -> vec4<bool> {
    let bits = 0xffffffffu;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_all_ones_nan_f32() -> vec4<bool> {
    let value = f32_from_bits(0xffffffffu);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xffffffffu;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == true, survived),
            select(true, is_inf_bits_f32(value) == false, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(false, true, false, false))
fn test_classify_positive_inf_u32() -> vec4<bool> {
    let bits = 0x7f800000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_positive_inf_f32() -> vec4<bool> {
    let value = f32_from_bits(0x7f800000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x7f800000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == false, survived),
            select(true, is_inf_bits_f32(value) == true, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(false, true, false, false))
fn test_classify_negative_inf_u32() -> vec4<bool> {
    let bits = 0xff800000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_inf_f32() -> vec4<bool> {
    let value = f32_from_bits(0xff800000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xff800000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(true, is_nan_bits_f32(value) == false, survived),
            select(true, is_inf_bits_f32(value) == true, survived),
            select(true, is_finite_bits_f32(value) == false, survived),
            select(true, is_subnormal_bits_f32(value) == false, survived),
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_positive_max_u32() -> vec4<bool> {
    let bits = 0x7f7fffffu;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_positive_max_f32() -> vec4<bool> {
    let value = f32_from_bits(0x7f7fffffu);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x7f7fffffu;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_negative_max_u32() -> vec4<bool> {
    let bits = 0xff7fffffu;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_max_f32() -> vec4<bool> {
    let value = f32_from_bits(0xff7fffffu);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xff7fffffu;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_positive_zero_u32() -> vec4<bool> {
    let bits = 0x00000000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_positive_zero_f32() -> vec4<bool> {
    let value = f32_from_bits(0x00000000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x00000000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_negative_zero_u32() -> vec4<bool> {
    let bits = 0x80000000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_zero_f32() -> vec4<bool> {
    let value = f32_from_bits(0x80000000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x80000000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, true))
fn test_classify_smallest_subnormal_u32() -> vec4<bool> {
    let bits = 0x00000001u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_smallest_subnormal_f32() -> vec4<bool> {
    let value = f32_from_bits(0x00000001u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x00000001u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(
                is_nan_bits_f32(value) == false && flushed,
                is_nan_bits_f32(value) == false,
                survived,
            ),
            select(
                is_inf_bits_f32(value) == false && flushed,
                is_inf_bits_f32(value) == false,
                survived,
            ),
            select(
                is_finite_bits_f32(value) == true && flushed,
                is_finite_bits_f32(value) == true,
                survived,
            ),
            select(
                is_subnormal_bits_f32(value) == false && flushed,
                is_subnormal_bits_f32(value) == true,
                survived,
            ),
        );
}

@expects(vec4<bool>(false, false, true, true))
fn test_classify_negative_smallest_subnormal_u32() -> vec4<bool> {
    let bits = 0x80000001u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_smallest_subnormal_f32() -> vec4<bool> {
    let value = f32_from_bits(0x80000001u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x80000001u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(
                is_nan_bits_f32(value) == false && flushed,
                is_nan_bits_f32(value) == false,
                survived,
            ),
            select(
                is_inf_bits_f32(value) == false && flushed,
                is_inf_bits_f32(value) == false,
                survived,
            ),
            select(
                is_finite_bits_f32(value) == true && flushed,
                is_finite_bits_f32(value) == true,
                survived,
            ),
            select(
                is_subnormal_bits_f32(value) == false && flushed,
                is_subnormal_bits_f32(value) == true,
                survived,
            ),
        );
}

@expects(vec4<bool>(false, false, true, true))
fn test_classify_largest_subnormal_u32() -> vec4<bool> {
    let bits = 0x007fffffu;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_largest_subnormal_f32() -> vec4<bool> {
    let value = f32_from_bits(0x007fffffu);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x007fffffu;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(
                is_nan_bits_f32(value) == false && flushed,
                is_nan_bits_f32(value) == false,
                survived,
            ),
            select(
                is_inf_bits_f32(value) == false && flushed,
                is_inf_bits_f32(value) == false,
                survived,
            ),
            select(
                is_finite_bits_f32(value) == true && flushed,
                is_finite_bits_f32(value) == true,
                survived,
            ),
            select(
                is_subnormal_bits_f32(value) == false && flushed,
                is_subnormal_bits_f32(value) == true,
                survived,
            ),
        );
}

@expects(vec4<bool>(false, false, true, true))
fn test_classify_negative_largest_subnormal_u32() -> vec4<bool> {
    let bits = 0x807fffffu;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_largest_subnormal_f32() -> vec4<bool> {
    let value = f32_from_bits(0x807fffffu);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x807fffffu;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            select(
                is_nan_bits_f32(value) == false && flushed,
                is_nan_bits_f32(value) == false,
                survived,
            ),
            select(
                is_inf_bits_f32(value) == false && flushed,
                is_inf_bits_f32(value) == false,
                survived,
            ),
            select(
                is_finite_bits_f32(value) == true && flushed,
                is_finite_bits_f32(value) == true,
                survived,
            ),
            select(
                is_subnormal_bits_f32(value) == false && flushed,
                is_subnormal_bits_f32(value) == true,
                survived,
            ),
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_smallest_normal_u32() -> vec4<bool> {
    let bits = 0x00800000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_smallest_normal_f32() -> vec4<bool> {
    let value = f32_from_bits(0x00800000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x00800000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_negative_one_and_half_u32() -> vec4<bool> {
    let bits = 0xbfc00000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_negative_one_and_half_f32() -> vec4<bool> {
    let value = f32_from_bits(0xbfc00000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0xbfc00000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

@expects(vec4<bool>(false, false, true, false))
fn test_classify_one_u32() -> vec4<bool> {
    let bits = 0x3f800000u;
    return vec4(
            is_nan_bits_u32(bits),
            is_inf_bits_u32(bits),
            is_finite_bits_u32(bits),
            is_subnormal_bits_u32(bits),
        );
}

@expects(vec4<bool>(true))
fn test_classify_one_f32() -> vec4<bool> {
    let value = f32_from_bits(0x3f800000u);
    let stored = bitcast<u32>(value);
    let survived = stored == 0x3f800000u;
    let flushed = (stored & 0x7fffffffu) == 0u;
    return vec4(
            is_nan_bits_f32(value) == false,
            is_inf_bits_f32(value) == false,
            is_finite_bits_f32(value) == true,
            is_subnormal_bits_f32(value) == false,
        );
}

// Vector cases put a different class in each lane, so a mask computed from
// the wrong lane or reduced across lanes fails. Each lane set lists its
// encodings, their kinds for the `f32` tests, and, per family, the expected
// mask over all four lanes.

@expects(vec2<bool>(true))
fn test_is_nan_bits_mixed_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x7fc00000u), f32_from_bits(0xff800000u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x7fc00000u, 0xff800000u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_nan_bits_vec2f(value);
    return vec2(
            select(true, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_nan_bits_mixed_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x7fc00000u, 0xff800000u, 0x00000001u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_nan_bits_vec3f(value);
    return vec3(
            select(true, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == false && flushed.z, mask.z == false, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_nan_bits_mixed_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000000u),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_nan_bits_vec4f(value);
    return vec4(
            select(true, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == false && flushed.z, mask.z == false, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(true, false))
fn test_is_nan_bits_mixed_vec2u() -> vec2<bool> {
    return is_nan_bits_vec2u(vec2u(0x7fc00000u, 0xff800000u));
}

@expects(vec3<bool>(true, false, false))
fn test_is_nan_bits_mixed_vec3u() -> vec3<bool> {
    return is_nan_bits_vec3u(vec3u(0x7fc00000u, 0xff800000u, 0x00000001u));
}

@expects(vec4<bool>(true, false, false, false))
fn test_is_nan_bits_mixed_vec4u() -> vec4<bool> {
    return is_nan_bits_vec4u(vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_is_nan_bits_rotated_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x807fffffu), f32_from_bits(0x7f800001u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x807fffffu, 0x7f800001u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_nan_bits_vec2f(value);
    return vec2(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_nan_bits_rotated_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_nan_bits_vec3f(value);
    return vec3(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
            select(true, mask.z == false, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_nan_bits_rotated_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
            f32_from_bits(0x7f7fffffu),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_nan_bits_vec4f(value);
    return vec4(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
            select(true, mask.z == false, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(false, true))
fn test_is_nan_bits_rotated_vec2u() -> vec2<bool> {
    return is_nan_bits_vec2u(vec2u(0x807fffffu, 0x7f800001u));
}

@expects(vec3<bool>(false, true, false))
fn test_is_nan_bits_rotated_vec3u() -> vec3<bool> {
    return is_nan_bits_vec3u(vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u));
}

@expects(vec4<bool>(false, true, false, false))
fn test_is_nan_bits_rotated_vec4u() -> vec4<bool> {
    return is_nan_bits_vec4u(vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_is_inf_bits_mixed_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x7fc00000u), f32_from_bits(0xff800000u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x7fc00000u, 0xff800000u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_inf_bits_vec2f(value);
    return vec2(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_inf_bits_mixed_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x7fc00000u, 0xff800000u, 0x00000001u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_inf_bits_vec3f(value);
    return vec3(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
            select(mask.z == false && flushed.z, mask.z == false, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_inf_bits_mixed_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000000u),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_inf_bits_vec4f(value);
    return vec4(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == true, survived.y),
            select(mask.z == false && flushed.z, mask.z == false, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(false, true))
fn test_is_inf_bits_mixed_vec2u() -> vec2<bool> {
    return is_inf_bits_vec2u(vec2u(0x7fc00000u, 0xff800000u));
}

@expects(vec3<bool>(false, true, false))
fn test_is_inf_bits_mixed_vec3u() -> vec3<bool> {
    return is_inf_bits_vec3u(vec3u(0x7fc00000u, 0xff800000u, 0x00000001u));
}

@expects(vec4<bool>(false, true, false, false))
fn test_is_inf_bits_mixed_vec4u() -> vec4<bool> {
    return is_inf_bits_vec4u(vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_is_inf_bits_rotated_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x807fffffu), f32_from_bits(0x7f800001u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x807fffffu, 0x7f800001u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_inf_bits_vec2f(value);
    return vec2(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_inf_bits_rotated_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_inf_bits_vec3f(value);
    return vec3(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == true, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_inf_bits_rotated_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
            f32_from_bits(0x7f7fffffu),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_inf_bits_vec4f(value);
    return vec4(
            select(mask.x == false && flushed.x, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == true, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(false, false))
fn test_is_inf_bits_rotated_vec2u() -> vec2<bool> {
    return is_inf_bits_vec2u(vec2u(0x807fffffu, 0x7f800001u));
}

@expects(vec3<bool>(false, false, true))
fn test_is_inf_bits_rotated_vec3u() -> vec3<bool> {
    return is_inf_bits_vec3u(vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u));
}

@expects(vec4<bool>(false, false, true, false))
fn test_is_inf_bits_rotated_vec4u() -> vec4<bool> {
    return is_inf_bits_vec4u(vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_is_finite_bits_mixed_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x7fc00000u), f32_from_bits(0xff800000u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x7fc00000u, 0xff800000u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_finite_bits_vec2f(value);
    return vec2(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_finite_bits_mixed_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x7fc00000u, 0xff800000u, 0x00000001u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_finite_bits_vec3f(value);
    return vec3(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == true && flushed.z, mask.z == true, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_finite_bits_mixed_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000000u),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_finite_bits_vec4f(value);
    return vec4(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == true && flushed.z, mask.z == true, survived.z),
            mask.w == true,
        );
}

@expects(vec2<bool>(false, false))
fn test_is_finite_bits_mixed_vec2u() -> vec2<bool> {
    return is_finite_bits_vec2u(vec2u(0x7fc00000u, 0xff800000u));
}

@expects(vec3<bool>(false, false, true))
fn test_is_finite_bits_mixed_vec3u() -> vec3<bool> {
    return is_finite_bits_vec3u(vec3u(0x7fc00000u, 0xff800000u, 0x00000001u));
}

@expects(vec4<bool>(false, false, true, true))
fn test_is_finite_bits_mixed_vec4u() -> vec4<bool> {
    return is_finite_bits_vec4u(vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_is_finite_bits_rotated_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x807fffffu), f32_from_bits(0x7f800001u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x807fffffu, 0x7f800001u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_finite_bits_vec2f(value);
    return vec2(
            select(mask.x == true && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_finite_bits_rotated_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_finite_bits_vec3f(value);
    return vec3(
            select(mask.x == true && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == false, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_finite_bits_rotated_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
            f32_from_bits(0x7f7fffffu),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_finite_bits_vec4f(value);
    return vec4(
            select(mask.x == true && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == false, survived.z),
            mask.w == true,
        );
}

@expects(vec2<bool>(true, false))
fn test_is_finite_bits_rotated_vec2u() -> vec2<bool> {
    return is_finite_bits_vec2u(vec2u(0x807fffffu, 0x7f800001u));
}

@expects(vec3<bool>(true, false, false))
fn test_is_finite_bits_rotated_vec3u() -> vec3<bool> {
    return is_finite_bits_vec3u(vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u));
}

@expects(vec4<bool>(true, false, false, true))
fn test_is_finite_bits_rotated_vec4u() -> vec4<bool> {
    return is_finite_bits_vec4u(vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_is_subnormal_bits_mixed_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x7fc00000u), f32_from_bits(0xff800000u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x7fc00000u, 0xff800000u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_subnormal_bits_vec2f(value);
    return vec2(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_subnormal_bits_mixed_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x7fc00000u, 0xff800000u, 0x00000001u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_subnormal_bits_vec3f(value);
    return vec3(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == false && flushed.z, mask.z == true, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_subnormal_bits_mixed_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x7fc00000u),
            f32_from_bits(0xff800000u),
            f32_from_bits(0x00000001u),
            f32_from_bits(0x80000000u),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_subnormal_bits_vec4f(value);
    return vec4(
            select(true, mask.x == false, survived.x),
            select(true, mask.y == false, survived.y),
            select(mask.z == false && flushed.z, mask.z == true, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(false, false))
fn test_is_subnormal_bits_mixed_vec2u() -> vec2<bool> {
    return is_subnormal_bits_vec2u(vec2u(0x7fc00000u, 0xff800000u));
}

@expects(vec3<bool>(false, false, true))
fn test_is_subnormal_bits_mixed_vec3u() -> vec3<bool> {
    return is_subnormal_bits_vec3u(vec3u(0x7fc00000u, 0xff800000u, 0x00000001u));
}

@expects(vec4<bool>(false, false, true, false))
fn test_is_subnormal_bits_mixed_vec4u() -> vec4<bool> {
    return is_subnormal_bits_vec4u(vec4u(0x7fc00000u, 0xff800000u, 0x00000001u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_is_subnormal_bits_rotated_vec2f() -> vec2<bool> {
    let value = vec2f(f32_from_bits(0x807fffffu), f32_from_bits(0x7f800001u));
    let stored = bitcast<vec2u>(value);
    let survived = stored == vec2u(0x807fffffu, 0x7f800001u);
    let flushed = (stored & vec2u(0x7fffffffu)) == vec2u(0u);
    let mask = is_subnormal_bits_vec2f(value);
    return vec2(
            select(mask.x == false && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
        );
}

@expects(vec3<bool>(true))
fn test_is_subnormal_bits_rotated_vec3f() -> vec3<bool> {
    let value = vec3f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
        );
    let stored = bitcast<vec3u>(value);
    let survived = stored == vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u);
    let flushed = (stored & vec3u(0x7fffffffu)) == vec3u(0u);
    let mask = is_subnormal_bits_vec3f(value);
    return vec3(
            select(mask.x == false && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == false, survived.z),
        );
}

@expects(vec4<bool>(true))
fn test_is_subnormal_bits_rotated_vec4f() -> vec4<bool> {
    let value = vec4f(
            f32_from_bits(0x807fffffu),
            f32_from_bits(0x7f800001u),
            f32_from_bits(0x7f800000u),
            f32_from_bits(0x7f7fffffu),
        );
    let stored = bitcast<vec4u>(value);
    let survived = stored == vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu);
    let flushed = (stored & vec4u(0x7fffffffu)) == vec4u(0u);
    let mask = is_subnormal_bits_vec4f(value);
    return vec4(
            select(mask.x == false && flushed.x, mask.x == true, survived.x),
            select(true, mask.y == false, survived.y),
            select(true, mask.z == false, survived.z),
            mask.w == false,
        );
}

@expects(vec2<bool>(true, false))
fn test_is_subnormal_bits_rotated_vec2u() -> vec2<bool> {
    return is_subnormal_bits_vec2u(vec2u(0x807fffffu, 0x7f800001u));
}

@expects(vec3<bool>(true, false, false))
fn test_is_subnormal_bits_rotated_vec3u() -> vec3<bool> {
    return is_subnormal_bits_vec3u(vec3u(0x807fffffu, 0x7f800001u, 0x7f800000u));
}

@expects(vec4<bool>(true, false, false, false))
fn test_is_subnormal_bits_rotated_vec4u() -> vec4<bool> {
    return is_subnormal_bits_vec4u(vec4u(0x807fffffu, 0x7f800001u, 0x7f800000u, 0x7f7fffffu));
}
