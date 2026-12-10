// Generated from src/shaders/math/integer/unsigned_abs.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::arith::unsigned_abs_i32;

import nibe_gpu::math::integer::arith::unsigned_abs_vec2i;

import nibe_gpu::math::integer::arith::unsigned_abs_vec3i;

import nibe_gpu::math::integer::arith::unsigned_abs_vec4i;

@expects(true)
fn test_unsigned_abs_zero_i32() -> bool {
    return unsigned_abs_i32(0i) == 0u;
}

@expects(true)
fn test_unsigned_abs_one_i32() -> bool {
    return unsigned_abs_i32(1i) == 1u;
}

@expects(true)
fn test_unsigned_abs_minus_one_i32() -> bool {
    return unsigned_abs_i32(-1i) == 1u;
}

@expects(true)
fn test_unsigned_abs_minus_five_i32() -> bool {
    return unsigned_abs_i32(-5i) == 5u;
}

@expects(true)
fn test_unsigned_abs_max_i32() -> bool {
    return unsigned_abs_i32(2147483647i) == 2147483647u;
}

@expects(true)
fn test_unsigned_abs_min_plus_one_i32() -> bool {
    return unsigned_abs_i32(-2147483647i) == 2147483647u;
}

@expects(true)
fn test_unsigned_abs_min_i32() -> bool {
    return unsigned_abs_i32((-2147483647i - 1i)) == 2147483648u;
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_zero_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(0i)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_one_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(1i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_minus_one_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(-1i)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_minus_five_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(-5i)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_max_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(2147483647i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_min_plus_one_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i(-2147483647i)) == vec2u(2147483647u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_min_vec2i() -> vec2<bool> {
    return unsigned_abs_vec2i(vec2i((-2147483647i - 1i))) == vec2u(2147483648u);
}

@expects(vec2<bool>(true))
fn test_unsigned_abs_each_component_vec2i() -> vec2<bool> {
    let value = vec2i((-2147483647i - 1i), 7i);
    return unsigned_abs_vec2i(value) == vec2u(2147483648u, 7u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_zero_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(0i)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_one_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(1i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_minus_one_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(-1i)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_minus_five_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(-5i)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_max_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(2147483647i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_min_plus_one_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i(-2147483647i)) == vec3u(2147483647u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_min_vec3i() -> vec3<bool> {
    return unsigned_abs_vec3i(vec3i((-2147483647i - 1i))) == vec3u(2147483648u);
}

@expects(vec3<bool>(true))
fn test_unsigned_abs_each_component_vec3i() -> vec3<bool> {
    let value = vec3i((-2147483647i - 1i), 7i, -7i);
    return unsigned_abs_vec3i(value) == vec3u(2147483648u, 7u, 7u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_zero_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(0i)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_one_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(1i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_minus_one_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(-1i)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_minus_five_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(-5i)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_max_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(2147483647i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_min_plus_one_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i(-2147483647i)) == vec4u(2147483647u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_min_vec4i() -> vec4<bool> {
    return unsigned_abs_vec4i(vec4i((-2147483647i - 1i))) == vec4u(2147483648u);
}

@expects(vec4<bool>(true))
fn test_unsigned_abs_each_component_vec4i() -> vec4<bool> {
    let value = vec4i((-2147483647i - 1i), 7i, -7i, 2147483647i);
    return unsigned_abs_vec4i(value) == vec4u(2147483648u, 7u, 7u, 2147483647u);
}
