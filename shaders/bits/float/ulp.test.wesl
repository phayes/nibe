// Generated from src/shaders/bits/float/ulp.test.wesl.j2. Do not edit.
// Check exact steps against independently specified result bits. Subnormal
// inputs may become zero, and zeros may change sign; these cases have the
// same expected numerical result regardless of what the device preserves.

import nibe_gpu::bits::float::ulp::ulp_step_f32;

import nibe_gpu::bits::float::ulp::ulp_step_vec2f;

import nibe_gpu::bits::float::ulp::ulp_step_vec3f;

import nibe_gpu::bits::float::ulp::ulp_step_vec4f;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

@expects(true)
fn test_ulp_step_one_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x3f800000u), 1i);
    return bitcast<u32>(stepped) == 0x3f800001u;
}

@expects(true)
fn test_ulp_step_one_up_three_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x3f800000u), 3i);
    return bitcast<u32>(stepped) == 0x3f800003u;
}

@expects(true)
fn test_ulp_step_one_down_across_power_of_two_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x3f800000u), -1i);
    return bitcast<u32>(stepped) == 0x3f7fffffu;
}

@expects(true)
fn test_ulp_step_two_down_across_power_of_two_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x40000000u), -1i);
    return bitcast<u32>(stepped) == 0x3fffffffu;
}

@expects(true)
fn test_ulp_step_below_two_up_across_power_of_two_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x3fffffffu), 1i);
    return bitcast<u32>(stepped) == 0x40000000u;
}

@expects(true)
fn test_ulp_step_neg_one_toward_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0xbf800000u), 1i);
    return bitcast<u32>(stepped) == 0xbf7fffffu;
}

@expects(true)
fn test_ulp_step_neg_one_away_from_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0xbf800000u), -1i);
    return bitcast<u32>(stepped) == 0xbf800001u;
}

@expects(true)
fn test_ulp_step_pi_zero_steps_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x40490fdbu), 0i);
    return bitcast<u32>(stepped) == 0x40490fdbu;
}

@expects(true)
fn test_ulp_step_pos_zero_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000000u), 1i);
    return bitcast<u32>(stepped) == 0x00800000u;
}

@expects(true)
fn test_ulp_step_pos_zero_down_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000000u), -1i);
    return bitcast<u32>(stepped) == 0x80800000u;
}

@expects(true)
fn test_ulp_step_neg_zero_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x80000000u), 1i);
    return bitcast<u32>(stepped) == 0x00800000u;
}

@expects(true)
fn test_ulp_step_neg_zero_down_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x80000000u), -1i);
    return bitcast<u32>(stepped) == 0x80800000u;
}

@expects(true)
fn test_ulp_step_zero_up_two_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000000u), 2i);
    return bitcast<u32>(stepped) == 0x00800001u;
}

@expects(true)
fn test_ulp_step_subnormal_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000005u), 1i);
    return bitcast<u32>(stepped) == 0x00800000u;
}

@expects(true)
fn test_ulp_step_subnormal_down_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000005u), -1i);
    return bitcast<u32>(stepped) == 0x80800000u;
}

@expects(true)
fn test_ulp_step_neg_subnormal_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x807fffffu), 1i);
    return bitcast<u32>(stepped) == 0x00800000u;
}

@expects(true)
fn test_ulp_step_subnormal_zero_steps_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x007fffffu), 0i);
    return stepped == 0.0;
}

@expects(true)
fn test_ulp_step_min_normal_to_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00800000u), -1i);
    return stepped == 0.0;
}

@expects(true)
fn test_ulp_step_neg_min_normal_to_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x80800000u), 1i);
    return stepped == 0.0;
}

@expects(true)
fn test_ulp_step_neg_min_normal_across_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x80800000u), 2i);
    return bitcast<u32>(stepped) == 0x00800000u;
}

@expects(true)
fn test_ulp_step_min_normal_across_zero_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00800000u), -3i);
    return bitcast<u32>(stepped) == 0x80800001u;
}

@expects(true)
fn test_ulp_step_max_down_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x7f7fffffu), -1i);
    return bitcast<u32>(stepped) == 0x7f7ffffeu;
}

@expects(true)
fn test_ulp_step_max_zero_steps_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x7f7fffffu), 0i);
    return bitcast<u32>(stepped) == 0x7f7fffffu;
}

@expects(true)
fn test_ulp_step_neg_max_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0xff7fffffu), 1i);
    return bitcast<u32>(stepped) == 0xff7ffffeu;
}

@expects(true)
fn test_ulp_step_one_up_whole_binade_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x3f800000u), 8388608i);
    return bitcast<u32>(stepped) == 0x40000000u;
}

@expects(true)
fn test_ulp_step_million_up_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x49742400u), 1i);
    return bitcast<u32>(stepped) == 0x49742401u;
}

@expects(true)
fn test_ulp_step_zero_up_to_max_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000000u), 0x7f000000i);
    return bitcast<u32>(stepped) == 0x7f7fffffu;
}

@expects(true)
fn test_ulp_step_zero_down_to_neg_max_f32() -> bool {
    let stepped = ulp_step_f32(f32_from_bits(0x00000000u), -0x7f000000i);
    return bitcast<u32>(stepped) == 0xff7fffffu;
}

// Reinterprets each component of `bits` as a float during test execution.
fn vec2f_from_bits(bits: vec2u) -> vec2f {
    return bitcast<vec2f>(bits);
}

// Check that each component uses its own signed step count.
@expects(vec2<bool>(true))
fn test_ulp_step_per_component_vec2f() -> vec2<bool> {
    let value = vec2f_from_bits(vec2u(0x3f800000u, 0x40000000u));
    let stepped = ulp_step_vec2f(value, vec2i(2i, -1i));
    return bitcast<vec2u>(stepped) == vec2u(0x3f800002u, 0x3fffffffu);
}

// Reinterprets each component of `bits` as a float during test execution.
fn vec3f_from_bits(bits: vec3u) -> vec3f {
    return bitcast<vec3f>(bits);
}

// Check that each component uses its own signed step count.
@expects(vec3<bool>(true))
fn test_ulp_step_per_component_vec3f() -> vec3<bool> {
    let value = vec3f_from_bits(vec3u(0x3f800000u, 0x40000000u, 0x80000000u));
    let stepped = ulp_step_vec3f(value, vec3i(2i, -1i, 1i));
    return bitcast<vec3u>(stepped) == vec3u(0x3f800002u, 0x3fffffffu, 0x00800000u);
}

// Reinterprets each component of `bits` as a float during test execution.
fn vec4f_from_bits(bits: vec4u) -> vec4f {
    return bitcast<vec4f>(bits);
}

// Check that each component uses its own signed step count.
@expects(vec4<bool>(true))
fn test_ulp_step_per_component_vec4f() -> vec4<bool> {
    let value = vec4f_from_bits(vec4u(0x3f800000u, 0x40000000u, 0x80000000u, 0xc0490fdbu));
    let stepped = ulp_step_vec4f(value, vec4i(2i, -1i, 1i, -4i));
    return bitcast<vec4u>(stepped) == vec4u(0x3f800002u, 0x3fffffffu, 0x00800000u, 0xc0490fdfu);
}
