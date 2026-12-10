// Generated from src/shaders/bits/float/ordered.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::{decode_ordered_f32, encode_ordered_f32};

import nibe_gpu::bits::float::ordered::{decode_ordered_vec2f, encode_ordered_vec2f};

import nibe_gpu::bits::float::ordered::{decode_ordered_vec3f, encode_ordered_vec3f};

import nibe_gpu::bits::float::ordered::{decode_ordered_vec4f, encode_ordered_vec4f};

// Reinterprets `bits` as `f32`. Taking `bits` as a parameter keeps the `bitcast` a
// runtime expression.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

@expects(true)
fn test_encode_ordered_keys_f32_0() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0xff7fffffu));
    return (key == 0x00800000u) | (key == 0x00800000u) | (key == 0x00800000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_0() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x00800000u));
    return (bits == 0xff7fffffu) | (bits == 0xff7fffffu) | (bits == 0xff7fffffu);
}

@expects(true)
fn test_ordered_round_trip_f32_0() -> bool {
    let value = f32_from_bits(0xff7fffffu);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0xff7fffffu) | (bits == 0xff7fffffu) | (bits == 0xff7fffffu);
}

@expects(true)
fn test_encode_ordered_keys_f32_1() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0xc2f6e979u));
    return (key == 0x3d091686u) | (key == 0x3d091686u) | (key == 0x3d091686u);
}

@expects(true)
fn test_decode_ordered_keys_f32_1() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x3d091686u));
    return (bits == 0xc2f6e979u) | (bits == 0xc2f6e979u) | (bits == 0xc2f6e979u);
}

@expects(true)
fn test_ordered_round_trip_f32_1() -> bool {
    let value = f32_from_bits(0xc2f6e979u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0xc2f6e979u) | (bits == 0xc2f6e979u) | (bits == 0xc2f6e979u);
}

@expects(true)
fn test_encode_ordered_keys_f32_2() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0xbf800000u));
    return (key == 0x407fffffu) | (key == 0x407fffffu) | (key == 0x407fffffu);
}

@expects(true)
fn test_decode_ordered_keys_f32_2() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x407fffffu));
    return (bits == 0xbf800000u) | (bits == 0xbf800000u) | (bits == 0xbf800000u);
}

@expects(true)
fn test_ordered_round_trip_f32_2() -> bool {
    let value = f32_from_bits(0xbf800000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0xbf800000u) | (bits == 0xbf800000u) | (bits == 0xbf800000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_3() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x80800000u));
    return (key == 0x7f7fffffu) | (key == 0x7f7fffffu) | (key == 0x7f7fffffu);
}

@expects(true)
fn test_decode_ordered_keys_f32_3() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x7f7fffffu));
    return (bits == 0x80800000u) | (bits == 0x80800000u) | (bits == 0x80800000u);
}

@expects(true)
fn test_ordered_round_trip_f32_3() -> bool {
    let value = f32_from_bits(0x80800000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x80800000u) | (bits == 0x80800000u) | (bits == 0x80800000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_4() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x807fffffu));
    return (key == 0x7f800000u) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_4() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x7f800000u));
    return (bits == 0x807fffffu) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_4() -> bool {
    let value = f32_from_bits(0x807fffffu);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x807fffffu) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_5() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x80000001u));
    return (key == 0x7ffffffeu) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_5() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x7ffffffeu));
    return (bits == 0x80000001u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_5() -> bool {
    let value = f32_from_bits(0x80000001u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x80000001u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_6() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x80000000u));
    return (key == 0x7fffffffu) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_6() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x7fffffffu));
    return (bits == 0x80000000u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_6() -> bool {
    let value = f32_from_bits(0x80000000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x80000000u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_7() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x00000000u));
    return (key == 0x80000000u) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_7() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x80000000u));
    return (bits == 0x00000000u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_7() -> bool {
    let value = f32_from_bits(0x00000000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x00000000u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_8() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x00000001u));
    return (key == 0x80000001u) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_8() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x80000001u));
    return (bits == 0x00000001u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_8() -> bool {
    let value = f32_from_bits(0x00000001u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x00000001u) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_9() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x007fffffu));
    return (key == 0x807fffffu) | (key == 0x7fffffffu) | (key == 0x80000000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_9() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x807fffffu));
    return (bits == 0x007fffffu) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_ordered_round_trip_f32_9() -> bool {
    let value = f32_from_bits(0x007fffffu);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x007fffffu) | (bits == 0x80000000u) | (bits == 0x00000000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_10() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x00800000u));
    return (key == 0x80800000u) | (key == 0x80800000u) | (key == 0x80800000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_10() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0x80800000u));
    return (bits == 0x00800000u) | (bits == 0x00800000u) | (bits == 0x00800000u);
}

@expects(true)
fn test_ordered_round_trip_f32_10() -> bool {
    let value = f32_from_bits(0x00800000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x00800000u) | (bits == 0x00800000u) | (bits == 0x00800000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_11() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x3f800000u));
    return (key == 0xbf800000u) | (key == 0xbf800000u) | (key == 0xbf800000u);
}

@expects(true)
fn test_decode_ordered_keys_f32_11() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0xbf800000u));
    return (bits == 0x3f800000u) | (bits == 0x3f800000u) | (bits == 0x3f800000u);
}

@expects(true)
fn test_ordered_round_trip_f32_11() -> bool {
    let value = f32_from_bits(0x3f800000u);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x3f800000u) | (bits == 0x3f800000u) | (bits == 0x3f800000u);
}

@expects(true)
fn test_encode_ordered_keys_f32_12() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x40490fdbu));
    return (key == 0xc0490fdbu) | (key == 0xc0490fdbu) | (key == 0xc0490fdbu);
}

@expects(true)
fn test_decode_ordered_keys_f32_12() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0xc0490fdbu));
    return (bits == 0x40490fdbu) | (bits == 0x40490fdbu) | (bits == 0x40490fdbu);
}

@expects(true)
fn test_ordered_round_trip_f32_12() -> bool {
    let value = f32_from_bits(0x40490fdbu);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x40490fdbu) | (bits == 0x40490fdbu) | (bits == 0x40490fdbu);
}

@expects(true)
fn test_encode_ordered_keys_f32_13() -> bool {
    let key = encode_ordered_f32(f32_from_bits(0x7f7fffffu));
    return (key == 0xff7fffffu) | (key == 0xff7fffffu) | (key == 0xff7fffffu);
}

@expects(true)
fn test_decode_ordered_keys_f32_13() -> bool {
    let bits = bitcast<u32>(decode_ordered_f32(0xff7fffffu));
    return (bits == 0x7f7fffffu) | (bits == 0x7f7fffffu) | (bits == 0x7f7fffffu);
}

@expects(true)
fn test_ordered_round_trip_f32_13() -> bool {
    let value = f32_from_bits(0x7f7fffffu);
    let bits = bitcast<u32>(decode_ordered_f32(encode_ordered_f32(value)));
    return (bits == 0x7f7fffffu) | (bits == 0x7f7fffffu) | (bits == 0x7f7fffffu);
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_0() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0xff7fffffu));
    let higher = encode_ordered_f32(f32_from_bits(0xc2f6e979u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_1() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0xc2f6e979u));
    let higher = encode_ordered_f32(f32_from_bits(0xbf800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_2() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0xbf800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x80800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_3() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x807fffffu));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_4() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x007fffffu));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_5() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x00800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x3f800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_6() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x3f800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x40490fdbu));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_7() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x40490fdbu));
    let higher = encode_ordered_f32(f32_from_bits(0x7f7fffffu));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_8() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x807fffffu));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_9() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x807fffffu));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_10() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x80000001u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_11() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80000001u));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_12() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x80000000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_13() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80000000u));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_14() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x00000000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_15() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x00000000u));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_16() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x00000001u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_17() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x00000001u));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_18() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x80800000u));
    let higher = encode_ordered_f32(f32_from_bits(0x007fffffu));
    return lower < higher;
}

@expects(true)
fn test_encode_ordered_strictly_increasing_f32_19() -> bool {
    let lower = encode_ordered_f32(f32_from_bits(0x007fffffu));
    let higher = encode_ordered_f32(f32_from_bits(0x00800000u));
    return lower < higher;
}

// Reinterprets `bits` as `vec2f`. Taking `bits` as a parameter keeps the `bitcast` a
// runtime expression.
fn vec2f_from_bits(bits: vec2u) -> vec2f {
    return bitcast<vec2f>(bits);
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_0() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0xff7fffffu, 0xc2f6e979u)));
    return (key == vec2u(0x00800000u, 0x3d091686u)) | (key == vec2u(0x00800000u, 0x3d091686u))
        | (key == vec2u(0x00800000u, 0x3d091686u));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_0() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x00800000u, 0x3d091686u)));
    return (bits == vec2u(0xff7fffffu, 0xc2f6e979u)) | (bits == vec2u(0xff7fffffu, 0xc2f6e979u))
        | (bits == vec2u(0xff7fffffu, 0xc2f6e979u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_0() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0xff7fffffu, 0xc2f6e979u));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0xff7fffffu, 0xc2f6e979u)) | (bits == vec2u(0xff7fffffu, 0xc2f6e979u))
        | (bits == vec2u(0xff7fffffu, 0xc2f6e979u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_2() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0xbf800000u, 0x80800000u)));
    return (key == vec2u(0x407fffffu, 0x7f7fffffu)) | (key == vec2u(0x407fffffu, 0x7f7fffffu))
        | (key == vec2u(0x407fffffu, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_2() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x407fffffu, 0x7f7fffffu)));
    return (bits == vec2u(0xbf800000u, 0x80800000u)) | (bits == vec2u(0xbf800000u, 0x80800000u))
        | (bits == vec2u(0xbf800000u, 0x80800000u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_2() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0xbf800000u, 0x80800000u));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0xbf800000u, 0x80800000u)) | (bits == vec2u(0xbf800000u, 0x80800000u))
        | (bits == vec2u(0xbf800000u, 0x80800000u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_4() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x807fffffu, 0x80000001u)));
    return (key == vec2u(0x7f800000u, 0x7ffffffeu)) | (key == vec2u(0x7fffffffu, 0x7fffffffu))
        | (key == vec2u(0x80000000u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_4() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x7f800000u, 0x7ffffffeu)));
    return (bits == vec2u(0x807fffffu, 0x80000001u)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_4() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x807fffffu, 0x80000001u));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0x807fffffu, 0x80000001u)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_6() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80000000u, 0x00000000u)));
    return (key == vec2u(0x7fffffffu, 0x80000000u)) | (key == vec2u(0x7fffffffu, 0x7fffffffu))
        | (key == vec2u(0x80000000u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_6() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x7fffffffu, 0x80000000u)));
    return (bits == vec2u(0x80000000u, 0x00000000u)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_6() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x80000000u, 0x00000000u));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0x80000000u, 0x00000000u)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_8() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x00000001u, 0x007fffffu)));
    return (key == vec2u(0x80000001u, 0x807fffffu)) | (key == vec2u(0x7fffffffu, 0x7fffffffu))
        | (key == vec2u(0x80000000u, 0x80000000u));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_8() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x80000001u, 0x807fffffu)));
    return (bits == vec2u(0x00000001u, 0x007fffffu)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_8() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x00000001u, 0x007fffffu));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0x00000001u, 0x007fffffu)) | (bits == vec2u(0x80000000u, 0x80000000u))
        | (bits == vec2u(0x00000000u, 0x00000000u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_10() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x00800000u, 0x3f800000u)));
    return (key == vec2u(0x80800000u, 0xbf800000u)) | (key == vec2u(0x80800000u, 0xbf800000u))
        | (key == vec2u(0x80800000u, 0xbf800000u));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_10() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0x80800000u, 0xbf800000u)));
    return (bits == vec2u(0x00800000u, 0x3f800000u)) | (bits == vec2u(0x00800000u, 0x3f800000u))
        | (bits == vec2u(0x00800000u, 0x3f800000u));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_10() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x00800000u, 0x3f800000u));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0x00800000u, 0x3f800000u)) | (bits == vec2u(0x00800000u, 0x3f800000u))
        | (bits == vec2u(0x00800000u, 0x3f800000u));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_keys_vec2f_12() -> vec2<bool> {
    let key = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x40490fdbu, 0x7f7fffffu)));
    return (key == vec2u(0xc0490fdbu, 0xff7fffffu)) | (key == vec2u(0xc0490fdbu, 0xff7fffffu))
        | (key == vec2u(0xc0490fdbu, 0xff7fffffu));
}

@expects(vec2<bool>(true))
fn test_decode_ordered_keys_vec2f_12() -> vec2<bool> {
    let bits = bitcast<vec2u>(decode_ordered_vec2f(vec2u(0xc0490fdbu, 0xff7fffffu)));
    return (bits == vec2u(0x40490fdbu, 0x7f7fffffu)) | (bits == vec2u(0x40490fdbu, 0x7f7fffffu))
        | (bits == vec2u(0x40490fdbu, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_ordered_round_trip_vec2f_12() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x40490fdbu, 0x7f7fffffu));
    let bits = bitcast<vec2u>(decode_ordered_vec2f(encode_ordered_vec2f(value)));
    return (bits == vec2u(0x40490fdbu, 0x7f7fffffu)) | (bits == vec2u(0x40490fdbu, 0x7f7fffffu))
        | (bits == vec2u(0x40490fdbu, 0x7f7fffffu));
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_0() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0xff7fffffu, 0xc2f6e979u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0xc2f6e979u, 0xbf800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_2() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0xbf800000u, 0x80800000u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x807fffffu)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_4() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x007fffffu, 0x00800000u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x00800000u, 0x3f800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_6() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x3f800000u, 0x40490fdbu)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x40490fdbu, 0x7f7fffffu)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_8() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x807fffffu)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x807fffffu, 0x00800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_10() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x80000001u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80000001u, 0x00800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_12() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x80000000u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80000000u, 0x00800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_14() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x00000000u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x00000000u, 0x00800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_16() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x00000001u)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x00000001u, 0x00800000u)));
    return lower < higher;
}

@expects(vec2<bool>(true))
fn test_encode_ordered_strictly_increasing_vec2f_18() -> vec2<bool> {
    let lower = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x80800000u, 0x007fffffu)));
    let higher = encode_ordered_vec2f(vec2f_from_bits(vec2u(0x007fffffu, 0x00800000u)));
    return lower < higher;
}

// Reinterprets `bits` as `vec3f`. Taking `bits` as a parameter keeps the `bitcast` a
// runtime expression.
fn vec3f_from_bits(bits: vec3u) -> vec3f {
    return bitcast<vec3f>(bits);
}

@expects(vec3<bool>(true))
fn test_encode_ordered_keys_vec3f_0() -> vec3<bool> {
    let key = encode_ordered_vec3f(vec3f_from_bits(vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u)));
    return (key == vec3u(0x00800000u, 0x3d091686u, 0x407fffffu))
        | (key == vec3u(0x00800000u, 0x3d091686u, 0x407fffffu))
        | (key == vec3u(0x00800000u, 0x3d091686u, 0x407fffffu));
}

@expects(vec3<bool>(true))
fn test_decode_ordered_keys_vec3f_0() -> vec3<bool> {
    let bits = bitcast<vec3u>(decode_ordered_vec3f(vec3u(0x00800000u, 0x3d091686u, 0x407fffffu)));
    return (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u))
        | (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u))
        | (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u));
}

@expects(vec3<bool>(true))
fn test_ordered_round_trip_vec3f_0() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u));
    let bits = bitcast<vec3u>(decode_ordered_vec3f(encode_ordered_vec3f(value)));
    return (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u))
        | (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u))
        | (bits == vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u));
}

@expects(vec3<bool>(true))
fn test_encode_ordered_keys_vec3f_3() -> vec3<bool> {
    let key = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80800000u, 0x807fffffu, 0x80000001u)));
    return (key == vec3u(0x7f7fffffu, 0x7f800000u, 0x7ffffffeu))
        | (key == vec3u(0x7f7fffffu, 0x7fffffffu, 0x7fffffffu))
        | (key == vec3u(0x7f7fffffu, 0x80000000u, 0x80000000u));
}

@expects(vec3<bool>(true))
fn test_decode_ordered_keys_vec3f_3() -> vec3<bool> {
    let bits = bitcast<vec3u>(decode_ordered_vec3f(vec3u(0x7f7fffffu, 0x7f800000u, 0x7ffffffeu)));
    return (bits == vec3u(0x80800000u, 0x807fffffu, 0x80000001u))
        | (bits == vec3u(0x80800000u, 0x80000000u, 0x80000000u))
        | (bits == vec3u(0x80800000u, 0x00000000u, 0x00000000u));
}

@expects(vec3<bool>(true))
fn test_ordered_round_trip_vec3f_3() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0x80800000u, 0x807fffffu, 0x80000001u));
    let bits = bitcast<vec3u>(decode_ordered_vec3f(encode_ordered_vec3f(value)));
    return (bits == vec3u(0x80800000u, 0x807fffffu, 0x80000001u))
        | (bits == vec3u(0x80800000u, 0x80000000u, 0x80000000u))
        | (bits == vec3u(0x80800000u, 0x00000000u, 0x00000000u));
}

@expects(vec3<bool>(true))
fn test_encode_ordered_keys_vec3f_6() -> vec3<bool> {
    let key = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80000000u, 0x00000000u, 0x00000001u)));
    return (key == vec3u(0x7fffffffu, 0x80000000u, 0x80000001u))
        | (key == vec3u(0x7fffffffu, 0x7fffffffu, 0x7fffffffu))
        | (key == vec3u(0x80000000u, 0x80000000u, 0x80000000u));
}

@expects(vec3<bool>(true))
fn test_decode_ordered_keys_vec3f_6() -> vec3<bool> {
    let bits = bitcast<vec3u>(decode_ordered_vec3f(vec3u(0x7fffffffu, 0x80000000u, 0x80000001u)));
    return (bits == vec3u(0x80000000u, 0x00000000u, 0x00000001u))
        | (bits == vec3u(0x80000000u, 0x80000000u, 0x80000000u))
        | (bits == vec3u(0x00000000u, 0x00000000u, 0x00000000u));
}

@expects(vec3<bool>(true))
fn test_ordered_round_trip_vec3f_6() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0x80000000u, 0x00000000u, 0x00000001u));
    let bits = bitcast<vec3u>(decode_ordered_vec3f(encode_ordered_vec3f(value)));
    return (bits == vec3u(0x80000000u, 0x00000000u, 0x00000001u))
        | (bits == vec3u(0x80000000u, 0x80000000u, 0x80000000u))
        | (bits == vec3u(0x00000000u, 0x00000000u, 0x00000000u));
}

@expects(vec3<bool>(true))
fn test_encode_ordered_keys_vec3f_9() -> vec3<bool> {
    let key = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x007fffffu, 0x00800000u, 0x3f800000u)));
    return (key == vec3u(0x807fffffu, 0x80800000u, 0xbf800000u))
        | (key == vec3u(0x7fffffffu, 0x80800000u, 0xbf800000u))
        | (key == vec3u(0x80000000u, 0x80800000u, 0xbf800000u));
}

@expects(vec3<bool>(true))
fn test_decode_ordered_keys_vec3f_9() -> vec3<bool> {
    let bits = bitcast<vec3u>(decode_ordered_vec3f(vec3u(0x807fffffu, 0x80800000u, 0xbf800000u)));
    return (bits == vec3u(0x007fffffu, 0x00800000u, 0x3f800000u))
        | (bits == vec3u(0x80000000u, 0x00800000u, 0x3f800000u))
        | (bits == vec3u(0x00000000u, 0x00800000u, 0x3f800000u));
}

@expects(vec3<bool>(true))
fn test_ordered_round_trip_vec3f_9() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0x007fffffu, 0x00800000u, 0x3f800000u));
    let bits = bitcast<vec3u>(decode_ordered_vec3f(encode_ordered_vec3f(value)));
    return (bits == vec3u(0x007fffffu, 0x00800000u, 0x3f800000u))
        | (bits == vec3u(0x80000000u, 0x00800000u, 0x3f800000u))
        | (bits == vec3u(0x00000000u, 0x00800000u, 0x3f800000u));
}

@expects(vec3<bool>(true))
fn test_encode_ordered_keys_vec3f_12() -> vec3<bool> {
    let key = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu)));
    return (key == vec3u(0xc0490fdbu, 0xff7fffffu, 0x00800000u))
        | (key == vec3u(0xc0490fdbu, 0xff7fffffu, 0x00800000u))
        | (key == vec3u(0xc0490fdbu, 0xff7fffffu, 0x00800000u));
}

@expects(vec3<bool>(true))
fn test_decode_ordered_keys_vec3f_12() -> vec3<bool> {
    let bits = bitcast<vec3u>(decode_ordered_vec3f(vec3u(0xc0490fdbu, 0xff7fffffu, 0x00800000u)));
    return (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu))
        | (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu))
        | (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu));
}

@expects(vec3<bool>(true))
fn test_ordered_round_trip_vec3f_12() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu));
    let bits = bitcast<vec3u>(decode_ordered_vec3f(encode_ordered_vec3f(value)));
    return (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu))
        | (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu))
        | (bits == vec3u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu));
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_0() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0xc2f6e979u, 0xbf800000u, 0x80800000u)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_3() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80800000u, 0x007fffffu, 0x00800000u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x807fffffu, 0x00800000u, 0x3f800000u)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_6() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x3f800000u, 0x40490fdbu, 0x80800000u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x40490fdbu, 0x7f7fffffu, 0x807fffffu)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_9() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x807fffffu, 0x80800000u, 0x80000001u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x00800000u, 0x80000001u, 0x00800000u)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_12() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80800000u, 0x80000000u, 0x80800000u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80000000u, 0x00800000u, 0x00000000u)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_15() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x00000000u, 0x80800000u, 0x00000001u)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x00800000u, 0x00000001u, 0x00800000u)));
    return lower < higher;
}

@expects(vec3<bool>(true))
fn test_encode_ordered_strictly_increasing_vec3f_18() -> vec3<bool> {
    let lower = encode_ordered_vec3f(vec3f_from_bits(vec3u(0x80800000u, 0x007fffffu, 0xff7fffffu)));
    let higher =
        encode_ordered_vec3f(vec3f_from_bits(vec3u(0x007fffffu, 0x00800000u, 0xc2f6e979u)));
    return lower < higher;
}

// Reinterprets `bits` as `vec4f`. Taking `bits` as a parameter keeps the `bitcast` a
// runtime expression.
fn vec4f_from_bits(bits: vec4u) -> vec4f {
    return bitcast<vec4f>(bits);
}

@expects(vec4<bool>(true))
fn test_encode_ordered_keys_vec4f_0() -> vec4<bool> {
    let key = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u)),
        );
    return (key == vec4u(0x00800000u, 0x3d091686u, 0x407fffffu, 0x7f7fffffu))
        | (key == vec4u(0x00800000u, 0x3d091686u, 0x407fffffu, 0x7f7fffffu))
        | (key == vec4u(0x00800000u, 0x3d091686u, 0x407fffffu, 0x7f7fffffu));
}

@expects(vec4<bool>(true))
fn test_decode_ordered_keys_vec4f_0() -> vec4<bool> {
    let bits = bitcast<vec4u>(
            decode_ordered_vec4f(vec4u(0x00800000u, 0x3d091686u, 0x407fffffu, 0x7f7fffffu)),
        );
    return (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u))
        | (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u))
        | (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u));
}

@expects(vec4<bool>(true))
fn test_ordered_round_trip_vec4f_0() -> vec4<bool> {
    let value = vec4f_from_bits(vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u));
    let bits = bitcast<vec4u>(decode_ordered_vec4f(encode_ordered_vec4f(value)));
    return (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u))
        | (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u))
        | (bits == vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u));
}

@expects(vec4<bool>(true))
fn test_encode_ordered_keys_vec4f_4() -> vec4<bool> {
    let key = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x807fffffu, 0x80000001u, 0x80000000u, 0x00000000u)),
        );
    return (key == vec4u(0x7f800000u, 0x7ffffffeu, 0x7fffffffu, 0x80000000u))
        | (key == vec4u(0x7fffffffu, 0x7fffffffu, 0x7fffffffu, 0x7fffffffu))
        | (key == vec4u(0x80000000u, 0x80000000u, 0x80000000u, 0x80000000u));
}

@expects(vec4<bool>(true))
fn test_decode_ordered_keys_vec4f_4() -> vec4<bool> {
    let bits = bitcast<vec4u>(
            decode_ordered_vec4f(vec4u(0x7f800000u, 0x7ffffffeu, 0x7fffffffu, 0x80000000u)),
        );
    return (bits == vec4u(0x807fffffu, 0x80000001u, 0x80000000u, 0x00000000u))
        | (bits == vec4u(0x80000000u, 0x80000000u, 0x80000000u, 0x80000000u))
        | (bits == vec4u(0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u));
}

@expects(vec4<bool>(true))
fn test_ordered_round_trip_vec4f_4() -> vec4<bool> {
    let value = vec4f_from_bits(vec4u(0x807fffffu, 0x80000001u, 0x80000000u, 0x00000000u));
    let bits = bitcast<vec4u>(decode_ordered_vec4f(encode_ordered_vec4f(value)));
    return (bits == vec4u(0x807fffffu, 0x80000001u, 0x80000000u, 0x00000000u))
        | (bits == vec4u(0x80000000u, 0x80000000u, 0x80000000u, 0x80000000u))
        | (bits == vec4u(0x00000000u, 0x00000000u, 0x00000000u, 0x00000000u));
}

@expects(vec4<bool>(true))
fn test_encode_ordered_keys_vec4f_8() -> vec4<bool> {
    let key = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x00000001u, 0x007fffffu, 0x00800000u, 0x3f800000u)),
        );
    return (key == vec4u(0x80000001u, 0x807fffffu, 0x80800000u, 0xbf800000u))
        | (key == vec4u(0x7fffffffu, 0x7fffffffu, 0x80800000u, 0xbf800000u))
        | (key == vec4u(0x80000000u, 0x80000000u, 0x80800000u, 0xbf800000u));
}

@expects(vec4<bool>(true))
fn test_decode_ordered_keys_vec4f_8() -> vec4<bool> {
    let bits = bitcast<vec4u>(
            decode_ordered_vec4f(vec4u(0x80000001u, 0x807fffffu, 0x80800000u, 0xbf800000u)),
        );
    return (bits == vec4u(0x00000001u, 0x007fffffu, 0x00800000u, 0x3f800000u))
        | (bits == vec4u(0x80000000u, 0x80000000u, 0x00800000u, 0x3f800000u))
        | (bits == vec4u(0x00000000u, 0x00000000u, 0x00800000u, 0x3f800000u));
}

@expects(vec4<bool>(true))
fn test_ordered_round_trip_vec4f_8() -> vec4<bool> {
    let value = vec4f_from_bits(vec4u(0x00000001u, 0x007fffffu, 0x00800000u, 0x3f800000u));
    let bits = bitcast<vec4u>(decode_ordered_vec4f(encode_ordered_vec4f(value)));
    return (bits == vec4u(0x00000001u, 0x007fffffu, 0x00800000u, 0x3f800000u))
        | (bits == vec4u(0x80000000u, 0x80000000u, 0x00800000u, 0x3f800000u))
        | (bits == vec4u(0x00000000u, 0x00000000u, 0x00800000u, 0x3f800000u));
}

@expects(vec4<bool>(true))
fn test_encode_ordered_keys_vec4f_12() -> vec4<bool> {
    let key = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u)),
        );
    return (key == vec4u(0xc0490fdbu, 0xff7fffffu, 0x00800000u, 0x3d091686u))
        | (key == vec4u(0xc0490fdbu, 0xff7fffffu, 0x00800000u, 0x3d091686u))
        | (key == vec4u(0xc0490fdbu, 0xff7fffffu, 0x00800000u, 0x3d091686u));
}

@expects(vec4<bool>(true))
fn test_decode_ordered_keys_vec4f_12() -> vec4<bool> {
    let bits = bitcast<vec4u>(
            decode_ordered_vec4f(vec4u(0xc0490fdbu, 0xff7fffffu, 0x00800000u, 0x3d091686u)),
        );
    return (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u))
        | (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u))
        | (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u));
}

@expects(vec4<bool>(true))
fn test_ordered_round_trip_vec4f_12() -> vec4<bool> {
    let value = vec4f_from_bits(vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u));
    let bits = bitcast<vec4u>(decode_ordered_vec4f(encode_ordered_vec4f(value)));
    return (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u))
        | (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u))
        | (bits == vec4u(0x40490fdbu, 0x7f7fffffu, 0xff7fffffu, 0xc2f6e979u));
}

@expects(vec4<bool>(true))
fn test_encode_ordered_strictly_increasing_vec4f_0() -> vec4<bool> {
    let lower = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0xff7fffffu, 0xc2f6e979u, 0xbf800000u, 0x80800000u)),
        );
    let higher = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0xc2f6e979u, 0xbf800000u, 0x80800000u, 0x807fffffu)),
        );
    return lower < higher;
}

@expects(vec4<bool>(true))
fn test_encode_ordered_strictly_increasing_vec4f_4() -> vec4<bool> {
    let lower = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x007fffffu, 0x00800000u, 0x3f800000u, 0x40490fdbu)),
        );
    let higher = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x00800000u, 0x3f800000u, 0x40490fdbu, 0x7f7fffffu)),
        );
    return lower < higher;
}

@expects(vec4<bool>(true))
fn test_encode_ordered_strictly_increasing_vec4f_8() -> vec4<bool> {
    let lower = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x80800000u, 0x807fffffu, 0x80800000u, 0x80000001u)),
        );
    let higher = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x807fffffu, 0x00800000u, 0x80000001u, 0x00800000u)),
        );
    return lower < higher;
}

@expects(vec4<bool>(true))
fn test_encode_ordered_strictly_increasing_vec4f_12() -> vec4<bool> {
    let lower = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x80800000u, 0x80000000u, 0x80800000u, 0x00000000u)),
        );
    let higher = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x80000000u, 0x00800000u, 0x00000000u, 0x00800000u)),
        );
    return lower < higher;
}

@expects(vec4<bool>(true))
fn test_encode_ordered_strictly_increasing_vec4f_16() -> vec4<bool> {
    let lower = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x80800000u, 0x00000001u, 0x80800000u, 0x007fffffu)),
        );
    let higher = encode_ordered_vec4f(
            vec4f_from_bits(vec4u(0x00000001u, 0x00800000u, 0x007fffffu, 0x00800000u)),
        );
    return lower < higher;
}
