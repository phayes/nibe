// Generated from src/shaders/math/integer/ilog10.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::numeric::ilog10_i32;

import nibe_gpu::math::integer::numeric::ilog10_u32;

import nibe_gpu::math::integer::numeric::ilog10_vec2i;

import nibe_gpu::math::integer::numeric::ilog10_vec2u;

import nibe_gpu::math::integer::numeric::ilog10_vec3i;

import nibe_gpu::math::integer::numeric::ilog10_vec3u;

import nibe_gpu::math::integer::numeric::ilog10_vec4i;

import nibe_gpu::math::integer::numeric::ilog10_vec4u;

@expects(true)
fn test_ilog10_zero_i32() -> bool {
    return ilog10_i32(0i) == 0i;
}

@expects(true)
fn test_ilog10_one_i32() -> bool {
    return ilog10_i32(1i) == 0i;
}

@expects(true)
fn test_ilog10_9_i32() -> bool {
    return ilog10_i32(9i) == 0i;
}

@expects(true)
fn test_ilog10_10_i32() -> bool {
    return ilog10_i32(10i) == 1i;
}

@expects(true)
fn test_ilog10_11_i32() -> bool {
    return ilog10_i32(11i) == 1i;
}

@expects(true)
fn test_ilog10_99_i32() -> bool {
    return ilog10_i32(99i) == 1i;
}

@expects(true)
fn test_ilog10_100_i32() -> bool {
    return ilog10_i32(100i) == 2i;
}

@expects(true)
fn test_ilog10_999_i32() -> bool {
    return ilog10_i32(999i) == 2i;
}

@expects(true)
fn test_ilog10_1000_i32() -> bool {
    return ilog10_i32(1000i) == 3i;
}

@expects(true)
fn test_ilog10_9999_i32() -> bool {
    return ilog10_i32(9999i) == 3i;
}

@expects(true)
fn test_ilog10_10000_i32() -> bool {
    return ilog10_i32(10000i) == 4i;
}

@expects(true)
fn test_ilog10_99999_i32() -> bool {
    return ilog10_i32(99999i) == 4i;
}

@expects(true)
fn test_ilog10_100000_i32() -> bool {
    return ilog10_i32(100000i) == 5i;
}

@expects(true)
fn test_ilog10_999999_i32() -> bool {
    return ilog10_i32(999999i) == 5i;
}

@expects(true)
fn test_ilog10_1000000_i32() -> bool {
    return ilog10_i32(1000000i) == 6i;
}

@expects(true)
fn test_ilog10_9999999_i32() -> bool {
    return ilog10_i32(9999999i) == 6i;
}

@expects(true)
fn test_ilog10_10000000_i32() -> bool {
    return ilog10_i32(10000000i) == 7i;
}

@expects(true)
fn test_ilog10_99999999_i32() -> bool {
    return ilog10_i32(99999999i) == 7i;
}

@expects(true)
fn test_ilog10_100000000_i32() -> bool {
    return ilog10_i32(100000000i) == 8i;
}

@expects(true)
fn test_ilog10_999999999_i32() -> bool {
    return ilog10_i32(999999999i) == 8i;
}

@expects(true)
fn test_ilog10_1000000000_i32() -> bool {
    return ilog10_i32(1000000000i) == 9i;
}

@expects(true)
fn test_ilog10_1000000001_i32() -> bool {
    return ilog10_i32(1000000001i) == 9i;
}

@expects(true)
fn test_ilog10_signed_max_i32() -> bool {
    return ilog10_i32(2147483647i) == 9i;
}

@expects(true)
fn test_ilog10_minus_one_i32() -> bool {
    return ilog10_i32(-1i) == 0i;
}

@expects(true)
fn test_ilog10_minus_ten_i32() -> bool {
    return ilog10_i32(-10i) == 0i;
}

@expects(true)
fn test_ilog10_minus_billion_i32() -> bool {
    return ilog10_i32(-1000000000i) == 0i;
}

@expects(true)
fn test_ilog10_min_i32() -> bool {
    return ilog10_i32((-2147483647i - 1i)) == 0i;
}

@expects(true)
fn test_ilog10_zero_u32() -> bool {
    return ilog10_u32(0u) == 0u;
}

@expects(true)
fn test_ilog10_one_u32() -> bool {
    return ilog10_u32(1u) == 0u;
}

@expects(true)
fn test_ilog10_9_u32() -> bool {
    return ilog10_u32(9u) == 0u;
}

@expects(true)
fn test_ilog10_10_u32() -> bool {
    return ilog10_u32(10u) == 1u;
}

@expects(true)
fn test_ilog10_11_u32() -> bool {
    return ilog10_u32(11u) == 1u;
}

@expects(true)
fn test_ilog10_99_u32() -> bool {
    return ilog10_u32(99u) == 1u;
}

@expects(true)
fn test_ilog10_100_u32() -> bool {
    return ilog10_u32(100u) == 2u;
}

@expects(true)
fn test_ilog10_999_u32() -> bool {
    return ilog10_u32(999u) == 2u;
}

@expects(true)
fn test_ilog10_1000_u32() -> bool {
    return ilog10_u32(1000u) == 3u;
}

@expects(true)
fn test_ilog10_9999_u32() -> bool {
    return ilog10_u32(9999u) == 3u;
}

@expects(true)
fn test_ilog10_10000_u32() -> bool {
    return ilog10_u32(10000u) == 4u;
}

@expects(true)
fn test_ilog10_99999_u32() -> bool {
    return ilog10_u32(99999u) == 4u;
}

@expects(true)
fn test_ilog10_100000_u32() -> bool {
    return ilog10_u32(100000u) == 5u;
}

@expects(true)
fn test_ilog10_999999_u32() -> bool {
    return ilog10_u32(999999u) == 5u;
}

@expects(true)
fn test_ilog10_1000000_u32() -> bool {
    return ilog10_u32(1000000u) == 6u;
}

@expects(true)
fn test_ilog10_9999999_u32() -> bool {
    return ilog10_u32(9999999u) == 6u;
}

@expects(true)
fn test_ilog10_10000000_u32() -> bool {
    return ilog10_u32(10000000u) == 7u;
}

@expects(true)
fn test_ilog10_99999999_u32() -> bool {
    return ilog10_u32(99999999u) == 7u;
}

@expects(true)
fn test_ilog10_100000000_u32() -> bool {
    return ilog10_u32(100000000u) == 8u;
}

@expects(true)
fn test_ilog10_999999999_u32() -> bool {
    return ilog10_u32(999999999u) == 8u;
}

@expects(true)
fn test_ilog10_1000000000_u32() -> bool {
    return ilog10_u32(1000000000u) == 9u;
}

@expects(true)
fn test_ilog10_1000000001_u32() -> bool {
    return ilog10_u32(1000000001u) == 9u;
}

@expects(true)
fn test_ilog10_signed_max_u32() -> bool {
    return ilog10_u32(2147483647u) == 9u;
}

@expects(true)
fn test_ilog10_high_bit_u32() -> bool {
    return ilog10_u32(2147483648u) == 9u;
}

@expects(true)
fn test_ilog10_four_billion_u32() -> bool {
    return ilog10_u32(4000000000u) == 9u;
}

@expects(true)
fn test_ilog10_max_u32() -> bool {
    return ilog10_u32(4294967295u) == 9u;
}

@expects(vec2<bool>(true))
fn test_ilog10_zero_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_one_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(1i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_9_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(9i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_10_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(10i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ilog10_11_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(11i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ilog10_99_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(99i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_ilog10_100_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(100i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_ilog10_999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(999i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(1000i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_ilog10_9999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(9999i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_ilog10_10000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(10000i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_ilog10_99999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(99999i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_ilog10_100000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(100000i)) == vec2i(5i);
}

@expects(vec2<bool>(true))
fn test_ilog10_999999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(999999i)) == vec2i(5i);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(1000000i)) == vec2i(6i);
}

@expects(vec2<bool>(true))
fn test_ilog10_9999999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(9999999i)) == vec2i(6i);
}

@expects(vec2<bool>(true))
fn test_ilog10_10000000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(10000000i)) == vec2i(7i);
}

@expects(vec2<bool>(true))
fn test_ilog10_99999999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(99999999i)) == vec2i(7i);
}

@expects(vec2<bool>(true))
fn test_ilog10_100000000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(100000000i)) == vec2i(8i);
}

@expects(vec2<bool>(true))
fn test_ilog10_999999999_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(999999999i)) == vec2i(8i);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000000_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(1000000000i)) == vec2i(9i);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000001_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(1000000001i)) == vec2i(9i);
}

@expects(vec2<bool>(true))
fn test_ilog10_signed_max_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(2147483647i)) == vec2i(9i);
}

@expects(vec2<bool>(true))
fn test_ilog10_minus_one_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(-1i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_minus_ten_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(-10i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_minus_billion_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i(-1000000000i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_min_vec2i() -> vec2<bool> {
    return ilog10_vec2i(vec2i((-2147483647i - 1i))) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_ilog10_each_component_vec2i() -> vec2<bool> {
    let n = vec2i(-100i, 1000i);
    return ilog10_vec2i(n) == vec2i(0i, 3i);
}

@expects(vec2<bool>(true))
fn test_ilog10_zero_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ilog10_one_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(1u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ilog10_9_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(9u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_ilog10_10_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(10u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ilog10_11_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(11u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ilog10_99_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(99u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_ilog10_100_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(100u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_ilog10_999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(999u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(1000u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_ilog10_9999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(9999u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_ilog10_10000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(10000u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_ilog10_99999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(99999u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_ilog10_100000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(100000u)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_ilog10_999999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(999999u)) == vec2u(5u);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(1000000u)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_ilog10_9999999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(9999999u)) == vec2u(6u);
}

@expects(vec2<bool>(true))
fn test_ilog10_10000000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(10000000u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_ilog10_99999999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(99999999u)) == vec2u(7u);
}

@expects(vec2<bool>(true))
fn test_ilog10_100000000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(100000000u)) == vec2u(8u);
}

@expects(vec2<bool>(true))
fn test_ilog10_999999999_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(999999999u)) == vec2u(8u);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000000_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(1000000000u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_1000000001_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(1000000001u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_signed_max_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(2147483647u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_high_bit_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(2147483648u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_four_billion_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(4000000000u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_max_vec2u() -> vec2<bool> {
    return ilog10_vec2u(vec2u(4294967295u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_ilog10_each_component_vec2u() -> vec2<bool> {
    let n = vec2u(9u, 10u);
    return ilog10_vec2u(n) == vec2u(0u, 1u);
}

@expects(vec3<bool>(true))
fn test_ilog10_zero_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_one_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(1i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_9_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(9i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_10_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(10i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ilog10_11_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(11i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ilog10_99_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(99i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_ilog10_100_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(100i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_ilog10_999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(999i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(1000i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_ilog10_9999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(9999i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_ilog10_10000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(10000i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_ilog10_99999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(99999i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_ilog10_100000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(100000i)) == vec3i(5i);
}

@expects(vec3<bool>(true))
fn test_ilog10_999999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(999999i)) == vec3i(5i);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(1000000i)) == vec3i(6i);
}

@expects(vec3<bool>(true))
fn test_ilog10_9999999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(9999999i)) == vec3i(6i);
}

@expects(vec3<bool>(true))
fn test_ilog10_10000000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(10000000i)) == vec3i(7i);
}

@expects(vec3<bool>(true))
fn test_ilog10_99999999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(99999999i)) == vec3i(7i);
}

@expects(vec3<bool>(true))
fn test_ilog10_100000000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(100000000i)) == vec3i(8i);
}

@expects(vec3<bool>(true))
fn test_ilog10_999999999_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(999999999i)) == vec3i(8i);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000000_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(1000000000i)) == vec3i(9i);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000001_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(1000000001i)) == vec3i(9i);
}

@expects(vec3<bool>(true))
fn test_ilog10_signed_max_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(2147483647i)) == vec3i(9i);
}

@expects(vec3<bool>(true))
fn test_ilog10_minus_one_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(-1i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_minus_ten_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(-10i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_minus_billion_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i(-1000000000i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_min_vec3i() -> vec3<bool> {
    return ilog10_vec3i(vec3i((-2147483647i - 1i))) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_ilog10_each_component_vec3i() -> vec3<bool> {
    let n = vec3i(-100i, 1000i, 2147483647i);
    return ilog10_vec3i(n) == vec3i(0i, 3i, 9i);
}

@expects(vec3<bool>(true))
fn test_ilog10_zero_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ilog10_one_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(1u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ilog10_9_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(9u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_ilog10_10_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(10u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ilog10_11_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(11u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ilog10_99_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(99u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_ilog10_100_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(100u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_ilog10_999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(999u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(1000u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_ilog10_9999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(9999u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_ilog10_10000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(10000u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_ilog10_99999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(99999u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_ilog10_100000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(100000u)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_ilog10_999999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(999999u)) == vec3u(5u);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(1000000u)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_ilog10_9999999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(9999999u)) == vec3u(6u);
}

@expects(vec3<bool>(true))
fn test_ilog10_10000000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(10000000u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_ilog10_99999999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(99999999u)) == vec3u(7u);
}

@expects(vec3<bool>(true))
fn test_ilog10_100000000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(100000000u)) == vec3u(8u);
}

@expects(vec3<bool>(true))
fn test_ilog10_999999999_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(999999999u)) == vec3u(8u);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000000_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(1000000000u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_1000000001_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(1000000001u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_signed_max_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(2147483647u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_high_bit_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(2147483648u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_four_billion_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(4000000000u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_max_vec3u() -> vec3<bool> {
    return ilog10_vec3u(vec3u(4294967295u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_ilog10_each_component_vec3u() -> vec3<bool> {
    let n = vec3u(9u, 10u, 4294967295u);
    return ilog10_vec3u(n) == vec3u(0u, 1u, 9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_zero_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_one_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(1i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_9_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(9i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_10_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(10i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ilog10_11_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(11i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ilog10_99_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(99i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_ilog10_100_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(100i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_ilog10_999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(999i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(1000i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_ilog10_9999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(9999i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_ilog10_10000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(10000i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_ilog10_99999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(99999i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_ilog10_100000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(100000i)) == vec4i(5i);
}

@expects(vec4<bool>(true))
fn test_ilog10_999999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(999999i)) == vec4i(5i);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(1000000i)) == vec4i(6i);
}

@expects(vec4<bool>(true))
fn test_ilog10_9999999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(9999999i)) == vec4i(6i);
}

@expects(vec4<bool>(true))
fn test_ilog10_10000000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(10000000i)) == vec4i(7i);
}

@expects(vec4<bool>(true))
fn test_ilog10_99999999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(99999999i)) == vec4i(7i);
}

@expects(vec4<bool>(true))
fn test_ilog10_100000000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(100000000i)) == vec4i(8i);
}

@expects(vec4<bool>(true))
fn test_ilog10_999999999_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(999999999i)) == vec4i(8i);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000000_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(1000000000i)) == vec4i(9i);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000001_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(1000000001i)) == vec4i(9i);
}

@expects(vec4<bool>(true))
fn test_ilog10_signed_max_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(2147483647i)) == vec4i(9i);
}

@expects(vec4<bool>(true))
fn test_ilog10_minus_one_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(-1i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_minus_ten_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(-10i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_minus_billion_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i(-1000000000i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_min_vec4i() -> vec4<bool> {
    return ilog10_vec4i(vec4i((-2147483647i - 1i))) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_ilog10_each_component_vec4i() -> vec4<bool> {
    let n = vec4i(-100i, 1000i, 2147483647i, 99i);
    return ilog10_vec4i(n) == vec4i(0i, 3i, 9i, 1i);
}

@expects(vec4<bool>(true))
fn test_ilog10_zero_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ilog10_one_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(1u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ilog10_9_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(9u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_ilog10_10_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(10u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ilog10_11_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(11u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ilog10_99_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(99u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_ilog10_100_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(100u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_ilog10_999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(999u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(1000u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_ilog10_9999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(9999u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_ilog10_10000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(10000u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_ilog10_99999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(99999u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_ilog10_100000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(100000u)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_ilog10_999999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(999999u)) == vec4u(5u);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(1000000u)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_ilog10_9999999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(9999999u)) == vec4u(6u);
}

@expects(vec4<bool>(true))
fn test_ilog10_10000000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(10000000u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_ilog10_99999999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(99999999u)) == vec4u(7u);
}

@expects(vec4<bool>(true))
fn test_ilog10_100000000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(100000000u)) == vec4u(8u);
}

@expects(vec4<bool>(true))
fn test_ilog10_999999999_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(999999999u)) == vec4u(8u);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000000_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(1000000000u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_1000000001_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(1000000001u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_signed_max_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(2147483647u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_high_bit_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(2147483648u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_four_billion_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(4000000000u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_max_vec4u() -> vec4<bool> {
    return ilog10_vec4u(vec4u(4294967295u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_ilog10_each_component_vec4u() -> vec4<bool> {
    let n = vec4u(9u, 10u, 4294967295u, 12345u);
    return ilog10_vec4u(n) == vec4u(0u, 1u, 9u, 4u);
}
