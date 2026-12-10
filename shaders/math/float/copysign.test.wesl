// Generated from src/shaders/math/float/copysign.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::sign::copysign_f32;

import nibe_gpu::math::float::sign::copysign_vec2f;

import nibe_gpu::math::float::sign::copysign_vec3f;

import nibe_gpu::math::float::sign::copysign_vec4f;

// Each case is a lane: (`magnitude` bits, `sign_from` bits, expected result bits).
// Inputs are built from bit patterns so negative zero survives constant
// handling, and results are compared as bits so the sign of zero is checked.
//
// Mixed signs: `1.5` with `-1`, `-2.25` with `-0`, `0.75` with `+0`, `-3.5` with `7`.
// The `-0` lane fails for an implementation that tests `sign_from < 0`.

// Zero magnitudes: `+0` with `-2`, `-0` with `3`, `-0` with `-0`, `+0` with `+0`.

// `1.0` with `-0` in every lane gives `-1.0`.

@expects(vec4u(0xbfc00000u, 0xc0100000u, 0x3f400000u, 0x40600000u))
fn test_copysign_mixed_f32() -> vec4u {
    return vec4u(
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3fc00000u), bitcast<f32>(0xbf800000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0xc0100000u), bitcast<f32>(0x80000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3f400000u), bitcast<f32>(0x00000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0xc0600000u), bitcast<f32>(0x40e00000u))),
        );
}

@expects(vec2u(0xbfc00000u, 0xc0100000u))
fn test_copysign_mixed_vec2f() -> vec2u {
    let magnitude = bitcast<vec2f>(vec2u(0x3fc00000u, 0xc0100000u));
    let sign_from = bitcast<vec2f>(vec2u(0xbf800000u, 0x80000000u));
    return bitcast<vec2u>(copysign_vec2f(magnitude, sign_from));
}

@expects(vec3u(0xbfc00000u, 0xc0100000u, 0x3f400000u))
fn test_copysign_mixed_vec3f() -> vec3u {
    let magnitude = bitcast<vec3f>(vec3u(0x3fc00000u, 0xc0100000u, 0x3f400000u));
    let sign_from = bitcast<vec3f>(vec3u(0xbf800000u, 0x80000000u, 0x00000000u));
    return bitcast<vec3u>(copysign_vec3f(magnitude, sign_from));
}

@expects(vec4u(0xbfc00000u, 0xc0100000u, 0x3f400000u, 0x40600000u))
fn test_copysign_mixed_vec4f() -> vec4u {
    let magnitude = bitcast<vec4f>(vec4u(0x3fc00000u, 0xc0100000u, 0x3f400000u, 0xc0600000u));
    let sign_from = bitcast<vec4f>(vec4u(0xbf800000u, 0x80000000u, 0x00000000u, 0x40e00000u));
    return bitcast<vec4u>(copysign_vec4f(magnitude, sign_from));
}

@expects(vec4u(0xbf800000u, 0xbf800000u, 0xbf800000u, 0xbf800000u))
fn test_copysign_one_negative_zero_f32() -> vec4u {
    return vec4u(
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3f800000u), bitcast<f32>(0x80000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3f800000u), bitcast<f32>(0x80000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3f800000u), bitcast<f32>(0x80000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x3f800000u), bitcast<f32>(0x80000000u))),
        );
}

@expects(vec2u(0xbf800000u, 0xbf800000u))
fn test_copysign_one_negative_zero_vec2f() -> vec2u {
    let magnitude = bitcast<vec2f>(vec2u(0x3f800000u, 0x3f800000u));
    let sign_from = bitcast<vec2f>(vec2u(0x80000000u, 0x80000000u));
    return bitcast<vec2u>(copysign_vec2f(magnitude, sign_from));
}

@expects(vec3u(0xbf800000u, 0xbf800000u, 0xbf800000u))
fn test_copysign_one_negative_zero_vec3f() -> vec3u {
    let magnitude = bitcast<vec3f>(vec3u(0x3f800000u, 0x3f800000u, 0x3f800000u));
    let sign_from = bitcast<vec3f>(vec3u(0x80000000u, 0x80000000u, 0x80000000u));
    return bitcast<vec3u>(copysign_vec3f(magnitude, sign_from));
}

@expects(vec4u(0xbf800000u, 0xbf800000u, 0xbf800000u, 0xbf800000u))
fn test_copysign_one_negative_zero_vec4f() -> vec4u {
    let magnitude = bitcast<vec4f>(vec4u(0x3f800000u, 0x3f800000u, 0x3f800000u, 0x3f800000u));
    let sign_from = bitcast<vec4f>(vec4u(0x80000000u, 0x80000000u, 0x80000000u, 0x80000000u));
    return bitcast<vec4u>(copysign_vec4f(magnitude, sign_from));
}

@expects(vec4u(0x80000000u, 0x00000000u, 0x80000000u, 0x00000000u))
fn test_copysign_zeros_f32() -> vec4u {
    return vec4u(
            bitcast<u32>(copysign_f32(bitcast<f32>(0x00000000u), bitcast<f32>(0xc0000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x80000000u), bitcast<f32>(0x40400000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x80000000u), bitcast<f32>(0x80000000u))),
            bitcast<u32>(copysign_f32(bitcast<f32>(0x00000000u), bitcast<f32>(0x00000000u))),
        );
}

@expects(vec2u(0x80000000u, 0x00000000u))
fn test_copysign_zeros_vec2f() -> vec2u {
    let magnitude = bitcast<vec2f>(vec2u(0x00000000u, 0x80000000u));
    let sign_from = bitcast<vec2f>(vec2u(0xc0000000u, 0x40400000u));
    return bitcast<vec2u>(copysign_vec2f(magnitude, sign_from));
}

@expects(vec3u(0x80000000u, 0x00000000u, 0x80000000u))
fn test_copysign_zeros_vec3f() -> vec3u {
    let magnitude = bitcast<vec3f>(vec3u(0x00000000u, 0x80000000u, 0x80000000u));
    let sign_from = bitcast<vec3f>(vec3u(0xc0000000u, 0x40400000u, 0x80000000u));
    return bitcast<vec3u>(copysign_vec3f(magnitude, sign_from));
}

@expects(vec4u(0x80000000u, 0x00000000u, 0x80000000u, 0x00000000u))
fn test_copysign_zeros_vec4f() -> vec4u {
    let magnitude = bitcast<vec4f>(vec4u(0x00000000u, 0x80000000u, 0x80000000u, 0x00000000u));
    let sign_from = bitcast<vec4f>(vec4u(0xc0000000u, 0x40400000u, 0x80000000u, 0x00000000u));
    return bitcast<vec4u>(copysign_vec4f(magnitude, sign_from));
}
