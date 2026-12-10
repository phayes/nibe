// Generated from src/shaders/math/integer/isqrt.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::numeric::isqrt_i32;

import nibe_gpu::math::integer::numeric::isqrt_u32;

import nibe_gpu::math::integer::numeric::isqrt_vec2i;

import nibe_gpu::math::integer::numeric::isqrt_vec2u;

import nibe_gpu::math::integer::numeric::isqrt_vec3i;

import nibe_gpu::math::integer::numeric::isqrt_vec3u;

import nibe_gpu::math::integer::numeric::isqrt_vec4i;

import nibe_gpu::math::integer::numeric::isqrt_vec4u;

@expects(true)
fn test_isqrt_0_i32() -> bool {
    return isqrt_i32(0i) == 0i;
}

@expects(true)
fn test_isqrt_1_i32() -> bool {
    return isqrt_i32(1i) == 1i;
}

@expects(true)
fn test_isqrt_2_i32() -> bool {
    return isqrt_i32(2i) == 1i;
}

@expects(true)
fn test_isqrt_3_i32() -> bool {
    return isqrt_i32(3i) == 1i;
}

@expects(true)
fn test_isqrt_4_i32() -> bool {
    return isqrt_i32(4i) == 2i;
}

@expects(true)
fn test_isqrt_8_i32() -> bool {
    return isqrt_i32(8i) == 2i;
}

@expects(true)
fn test_isqrt_9_i32() -> bool {
    return isqrt_i32(9i) == 3i;
}

@expects(true)
fn test_isqrt_10_i32() -> bool {
    return isqrt_i32(10i) == 3i;
}

@expects(true)
fn test_isqrt_15_i32() -> bool {
    return isqrt_i32(15i) == 3i;
}

@expects(true)
fn test_isqrt_16_i32() -> bool {
    return isqrt_i32(16i) == 4i;
}

@expects(true)
fn test_isqrt_17_i32() -> bool {
    return isqrt_i32(17i) == 4i;
}

@expects(true)
fn test_isqrt_99_i32() -> bool {
    return isqrt_i32(99i) == 9i;
}

@expects(true)
fn test_isqrt_100_i32() -> bool {
    return isqrt_i32(100i) == 10i;
}

@expects(true)
fn test_isqrt_101_i32() -> bool {
    return isqrt_i32(101i) == 10i;
}

@expects(true)
fn test_isqrt_999999_i32() -> bool {
    return isqrt_i32(999999i) == 999i;
}

@expects(true)
fn test_isqrt_1000000_i32() -> bool {
    return isqrt_i32(1000000i) == 1000i;
}

@expects(true)
fn test_isqrt_1000001_i32() -> bool {
    return isqrt_i32(1000001i) == 1000i;
}

@expects(true)
fn test_isqrt_16777215_i32() -> bool {
    return isqrt_i32(16777215i) == 4095i;
}

@expects(true)
fn test_isqrt_16777216_i32() -> bool {
    return isqrt_i32(16777216i) == 4096i;
}

@expects(true)
fn test_isqrt_16777217_i32() -> bool {
    return isqrt_i32(16777217i) == 4096i;
}

@expects(true)
fn test_isqrt_2147395599_i32() -> bool {
    return isqrt_i32(2147395599i) == 46339i;
}

@expects(true)
fn test_isqrt_2147395600_i32() -> bool {
    return isqrt_i32(2147395600i) == 46340i;
}

@expects(true)
fn test_isqrt_2147395601_i32() -> bool {
    return isqrt_i32(2147395601i) == 46340i;
}

@expects(true)
fn test_isqrt_2147483647_i32() -> bool {
    return isqrt_i32(2147483647i) == 46340i;
}

@expects(true)
fn test_isqrt_0_u32() -> bool {
    return isqrt_u32(0u) == 0u;
}

@expects(true)
fn test_isqrt_1_u32() -> bool {
    return isqrt_u32(1u) == 1u;
}

@expects(true)
fn test_isqrt_2_u32() -> bool {
    return isqrt_u32(2u) == 1u;
}

@expects(true)
fn test_isqrt_3_u32() -> bool {
    return isqrt_u32(3u) == 1u;
}

@expects(true)
fn test_isqrt_4_u32() -> bool {
    return isqrt_u32(4u) == 2u;
}

@expects(true)
fn test_isqrt_8_u32() -> bool {
    return isqrt_u32(8u) == 2u;
}

@expects(true)
fn test_isqrt_9_u32() -> bool {
    return isqrt_u32(9u) == 3u;
}

@expects(true)
fn test_isqrt_10_u32() -> bool {
    return isqrt_u32(10u) == 3u;
}

@expects(true)
fn test_isqrt_15_u32() -> bool {
    return isqrt_u32(15u) == 3u;
}

@expects(true)
fn test_isqrt_16_u32() -> bool {
    return isqrt_u32(16u) == 4u;
}

@expects(true)
fn test_isqrt_17_u32() -> bool {
    return isqrt_u32(17u) == 4u;
}

@expects(true)
fn test_isqrt_99_u32() -> bool {
    return isqrt_u32(99u) == 9u;
}

@expects(true)
fn test_isqrt_100_u32() -> bool {
    return isqrt_u32(100u) == 10u;
}

@expects(true)
fn test_isqrt_101_u32() -> bool {
    return isqrt_u32(101u) == 10u;
}

@expects(true)
fn test_isqrt_999999_u32() -> bool {
    return isqrt_u32(999999u) == 999u;
}

@expects(true)
fn test_isqrt_1000000_u32() -> bool {
    return isqrt_u32(1000000u) == 1000u;
}

@expects(true)
fn test_isqrt_1000001_u32() -> bool {
    return isqrt_u32(1000001u) == 1000u;
}

@expects(true)
fn test_isqrt_16777215_u32() -> bool {
    return isqrt_u32(16777215u) == 4095u;
}

@expects(true)
fn test_isqrt_16777216_u32() -> bool {
    return isqrt_u32(16777216u) == 4096u;
}

@expects(true)
fn test_isqrt_16777217_u32() -> bool {
    return isqrt_u32(16777217u) == 4096u;
}

@expects(true)
fn test_isqrt_2147395599_u32() -> bool {
    return isqrt_u32(2147395599u) == 46339u;
}

@expects(true)
fn test_isqrt_2147395600_u32() -> bool {
    return isqrt_u32(2147395600u) == 46340u;
}

@expects(true)
fn test_isqrt_2147395601_u32() -> bool {
    return isqrt_u32(2147395601u) == 46340u;
}

@expects(true)
fn test_isqrt_2147483647_u32() -> bool {
    return isqrt_u32(2147483647u) == 46340u;
}

@expects(true)
fn test_isqrt_2147483648_u32() -> bool {
    return isqrt_u32(2147483648u) == 46340u;
}

@expects(true)
fn test_isqrt_2147488280_u32() -> bool {
    return isqrt_u32(2147488280u) == 46340u;
}

@expects(true)
fn test_isqrt_2147488281_u32() -> bool {
    return isqrt_u32(2147488281u) == 46341u;
}

@expects(true)
fn test_isqrt_4294705155_u32() -> bool {
    return isqrt_u32(4294705155u) == 65533u;
}

@expects(true)
fn test_isqrt_4294705156_u32() -> bool {
    return isqrt_u32(4294705156u) == 65534u;
}

@expects(true)
fn test_isqrt_4294836224_u32() -> bool {
    return isqrt_u32(4294836224u) == 65534u;
}

@expects(true)
fn test_isqrt_4294836225_u32() -> bool {
    return isqrt_u32(4294836225u) == 65535u;
}

@expects(true)
fn test_isqrt_4294836226_u32() -> bool {
    return isqrt_u32(4294836226u) == 65535u;
}

@expects(true)
fn test_isqrt_4294967295_u32() -> bool {
    return isqrt_u32(4294967295u) == 65535u;
}

@expects(vec2<bool>(true))
fn test_isqrt_0_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(0i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_isqrt_1_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(1i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_isqrt_2_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(2i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_isqrt_3_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(3i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_isqrt_4_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(4i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_isqrt_8_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(8i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_isqrt_9_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(9i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_isqrt_10_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(10i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_isqrt_15_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(15i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_isqrt_16_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(16i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_isqrt_17_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(17i)) == vec2i(4i);
}

@expects(vec2<bool>(true))
fn test_isqrt_99_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(99i)) == vec2i(9i);
}

@expects(vec2<bool>(true))
fn test_isqrt_100_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(100i)) == vec2i(10i);
}

@expects(vec2<bool>(true))
fn test_isqrt_101_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(101i)) == vec2i(10i);
}

@expects(vec2<bool>(true))
fn test_isqrt_999999_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(999999i)) == vec2i(999i);
}

@expects(vec2<bool>(true))
fn test_isqrt_1000000_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(1000000i)) == vec2i(1000i);
}

@expects(vec2<bool>(true))
fn test_isqrt_1000001_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(1000001i)) == vec2i(1000i);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777215_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(16777215i)) == vec2i(4095i);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777216_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(16777216i)) == vec2i(4096i);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777217_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(16777217i)) == vec2i(4096i);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395599_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(2147395599i)) == vec2i(46339i);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395600_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(2147395600i)) == vec2i(46340i);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395601_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(2147395601i)) == vec2i(46340i);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147483647_vec2i() -> vec2<bool> {
    return isqrt_vec2i(vec2i(2147483647i)) == vec2i(46340i);
}

@expects(vec2<bool>(true))
fn test_isqrt_each_component_vec2i() -> vec2<bool> {
    let n = vec2i(2147483647i, 25i);
    return isqrt_vec2i(n) == vec2i(46340i, 5i);
}

@expects(vec2<bool>(true))
fn test_isqrt_0_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(0u)) == vec2u(0u);
}

@expects(vec2<bool>(true))
fn test_isqrt_1_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(1u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_isqrt_3_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(3u)) == vec2u(1u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_isqrt_8_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(8u)) == vec2u(2u);
}

@expects(vec2<bool>(true))
fn test_isqrt_9_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(9u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_isqrt_10_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(10u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_isqrt_15_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(15u)) == vec2u(3u);
}

@expects(vec2<bool>(true))
fn test_isqrt_16_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(16u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_isqrt_17_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(17u)) == vec2u(4u);
}

@expects(vec2<bool>(true))
fn test_isqrt_99_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(99u)) == vec2u(9u);
}

@expects(vec2<bool>(true))
fn test_isqrt_100_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(100u)) == vec2u(10u);
}

@expects(vec2<bool>(true))
fn test_isqrt_101_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(101u)) == vec2u(10u);
}

@expects(vec2<bool>(true))
fn test_isqrt_999999_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(999999u)) == vec2u(999u);
}

@expects(vec2<bool>(true))
fn test_isqrt_1000000_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(1000000u)) == vec2u(1000u);
}

@expects(vec2<bool>(true))
fn test_isqrt_1000001_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(1000001u)) == vec2u(1000u);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777215_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(16777215u)) == vec2u(4095u);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777216_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(16777216u)) == vec2u(4096u);
}

@expects(vec2<bool>(true))
fn test_isqrt_16777217_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(16777217u)) == vec2u(4096u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395599_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147395599u)) == vec2u(46339u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395600_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147395600u)) == vec2u(46340u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147395601_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147395601u)) == vec2u(46340u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147483647_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147483647u)) == vec2u(46340u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147483648_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147483648u)) == vec2u(46340u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147488280_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147488280u)) == vec2u(46340u);
}

@expects(vec2<bool>(true))
fn test_isqrt_2147488281_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(2147488281u)) == vec2u(46341u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294705155_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294705155u)) == vec2u(65533u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294705156_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294705156u)) == vec2u(65534u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294836224_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294836224u)) == vec2u(65534u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294836225_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294836225u)) == vec2u(65535u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294836226_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294836226u)) == vec2u(65535u);
}

@expects(vec2<bool>(true))
fn test_isqrt_4294967295_vec2u() -> vec2<bool> {
    return isqrt_vec2u(vec2u(4294967295u)) == vec2u(65535u);
}

@expects(vec2<bool>(true))
fn test_isqrt_each_component_vec2u() -> vec2<bool> {
    let n = vec2u(4294967295u, 16u);
    return isqrt_vec2u(n) == vec2u(65535u, 4u);
}

@expects(vec3<bool>(true))
fn test_isqrt_0_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(0i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_isqrt_1_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(1i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_isqrt_2_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(2i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_isqrt_3_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(3i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_isqrt_4_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(4i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_isqrt_8_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(8i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_isqrt_9_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(9i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_isqrt_10_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(10i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_isqrt_15_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(15i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_isqrt_16_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(16i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_isqrt_17_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(17i)) == vec3i(4i);
}

@expects(vec3<bool>(true))
fn test_isqrt_99_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(99i)) == vec3i(9i);
}

@expects(vec3<bool>(true))
fn test_isqrt_100_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(100i)) == vec3i(10i);
}

@expects(vec3<bool>(true))
fn test_isqrt_101_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(101i)) == vec3i(10i);
}

@expects(vec3<bool>(true))
fn test_isqrt_999999_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(999999i)) == vec3i(999i);
}

@expects(vec3<bool>(true))
fn test_isqrt_1000000_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(1000000i)) == vec3i(1000i);
}

@expects(vec3<bool>(true))
fn test_isqrt_1000001_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(1000001i)) == vec3i(1000i);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777215_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(16777215i)) == vec3i(4095i);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777216_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(16777216i)) == vec3i(4096i);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777217_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(16777217i)) == vec3i(4096i);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395599_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(2147395599i)) == vec3i(46339i);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395600_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(2147395600i)) == vec3i(46340i);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395601_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(2147395601i)) == vec3i(46340i);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147483647_vec3i() -> vec3<bool> {
    return isqrt_vec3i(vec3i(2147483647i)) == vec3i(46340i);
}

@expects(vec3<bool>(true))
fn test_isqrt_each_component_vec3i() -> vec3<bool> {
    let n = vec3i(2147483647i, 25i, 24i);
    return isqrt_vec3i(n) == vec3i(46340i, 5i, 4i);
}

@expects(vec3<bool>(true))
fn test_isqrt_0_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(0u)) == vec3u(0u);
}

@expects(vec3<bool>(true))
fn test_isqrt_1_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(1u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_isqrt_3_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(3u)) == vec3u(1u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_isqrt_8_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(8u)) == vec3u(2u);
}

@expects(vec3<bool>(true))
fn test_isqrt_9_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(9u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_isqrt_10_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(10u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_isqrt_15_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(15u)) == vec3u(3u);
}

@expects(vec3<bool>(true))
fn test_isqrt_16_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(16u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_isqrt_17_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(17u)) == vec3u(4u);
}

@expects(vec3<bool>(true))
fn test_isqrt_99_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(99u)) == vec3u(9u);
}

@expects(vec3<bool>(true))
fn test_isqrt_100_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(100u)) == vec3u(10u);
}

@expects(vec3<bool>(true))
fn test_isqrt_101_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(101u)) == vec3u(10u);
}

@expects(vec3<bool>(true))
fn test_isqrt_999999_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(999999u)) == vec3u(999u);
}

@expects(vec3<bool>(true))
fn test_isqrt_1000000_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(1000000u)) == vec3u(1000u);
}

@expects(vec3<bool>(true))
fn test_isqrt_1000001_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(1000001u)) == vec3u(1000u);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777215_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(16777215u)) == vec3u(4095u);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777216_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(16777216u)) == vec3u(4096u);
}

@expects(vec3<bool>(true))
fn test_isqrt_16777217_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(16777217u)) == vec3u(4096u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395599_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147395599u)) == vec3u(46339u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395600_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147395600u)) == vec3u(46340u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147395601_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147395601u)) == vec3u(46340u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147483647_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147483647u)) == vec3u(46340u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147483648_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147483648u)) == vec3u(46340u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147488280_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147488280u)) == vec3u(46340u);
}

@expects(vec3<bool>(true))
fn test_isqrt_2147488281_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(2147488281u)) == vec3u(46341u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294705155_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294705155u)) == vec3u(65533u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294705156_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294705156u)) == vec3u(65534u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294836224_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294836224u)) == vec3u(65534u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294836225_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294836225u)) == vec3u(65535u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294836226_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294836226u)) == vec3u(65535u);
}

@expects(vec3<bool>(true))
fn test_isqrt_4294967295_vec3u() -> vec3<bool> {
    return isqrt_vec3u(vec3u(4294967295u)) == vec3u(65535u);
}

@expects(vec3<bool>(true))
fn test_isqrt_each_component_vec3u() -> vec3<bool> {
    let n = vec3u(4294967295u, 16u, 15u);
    return isqrt_vec3u(n) == vec3u(65535u, 4u, 3u);
}

@expects(vec4<bool>(true))
fn test_isqrt_0_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(0i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_isqrt_1_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(1i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_isqrt_2_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(2i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_isqrt_3_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(3i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_isqrt_4_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(4i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_isqrt_8_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(8i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_isqrt_9_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(9i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_isqrt_10_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(10i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_isqrt_15_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(15i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_isqrt_16_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(16i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_isqrt_17_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(17i)) == vec4i(4i);
}

@expects(vec4<bool>(true))
fn test_isqrt_99_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(99i)) == vec4i(9i);
}

@expects(vec4<bool>(true))
fn test_isqrt_100_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(100i)) == vec4i(10i);
}

@expects(vec4<bool>(true))
fn test_isqrt_101_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(101i)) == vec4i(10i);
}

@expects(vec4<bool>(true))
fn test_isqrt_999999_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(999999i)) == vec4i(999i);
}

@expects(vec4<bool>(true))
fn test_isqrt_1000000_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(1000000i)) == vec4i(1000i);
}

@expects(vec4<bool>(true))
fn test_isqrt_1000001_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(1000001i)) == vec4i(1000i);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777215_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(16777215i)) == vec4i(4095i);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777216_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(16777216i)) == vec4i(4096i);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777217_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(16777217i)) == vec4i(4096i);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395599_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(2147395599i)) == vec4i(46339i);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395600_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(2147395600i)) == vec4i(46340i);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395601_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(2147395601i)) == vec4i(46340i);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147483647_vec4i() -> vec4<bool> {
    return isqrt_vec4i(vec4i(2147483647i)) == vec4i(46340i);
}

@expects(vec4<bool>(true))
fn test_isqrt_each_component_vec4i() -> vec4<bool> {
    let n = vec4i(2147483647i, 25i, 24i, 0i);
    return isqrt_vec4i(n) == vec4i(46340i, 5i, 4i, 0i);
}

@expects(vec4<bool>(true))
fn test_isqrt_0_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(0u)) == vec4u(0u);
}

@expects(vec4<bool>(true))
fn test_isqrt_1_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(1u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_isqrt_3_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(3u)) == vec4u(1u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_isqrt_8_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(8u)) == vec4u(2u);
}

@expects(vec4<bool>(true))
fn test_isqrt_9_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(9u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_isqrt_10_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(10u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_isqrt_15_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(15u)) == vec4u(3u);
}

@expects(vec4<bool>(true))
fn test_isqrt_16_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(16u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_isqrt_17_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(17u)) == vec4u(4u);
}

@expects(vec4<bool>(true))
fn test_isqrt_99_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(99u)) == vec4u(9u);
}

@expects(vec4<bool>(true))
fn test_isqrt_100_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(100u)) == vec4u(10u);
}

@expects(vec4<bool>(true))
fn test_isqrt_101_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(101u)) == vec4u(10u);
}

@expects(vec4<bool>(true))
fn test_isqrt_999999_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(999999u)) == vec4u(999u);
}

@expects(vec4<bool>(true))
fn test_isqrt_1000000_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(1000000u)) == vec4u(1000u);
}

@expects(vec4<bool>(true))
fn test_isqrt_1000001_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(1000001u)) == vec4u(1000u);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777215_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(16777215u)) == vec4u(4095u);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777216_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(16777216u)) == vec4u(4096u);
}

@expects(vec4<bool>(true))
fn test_isqrt_16777217_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(16777217u)) == vec4u(4096u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395599_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147395599u)) == vec4u(46339u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395600_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147395600u)) == vec4u(46340u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147395601_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147395601u)) == vec4u(46340u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147483647_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147483647u)) == vec4u(46340u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147483648_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147483648u)) == vec4u(46340u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147488280_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147488280u)) == vec4u(46340u);
}

@expects(vec4<bool>(true))
fn test_isqrt_2147488281_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(2147488281u)) == vec4u(46341u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294705155_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294705155u)) == vec4u(65533u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294705156_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294705156u)) == vec4u(65534u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294836224_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294836224u)) == vec4u(65534u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294836225_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294836225u)) == vec4u(65535u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294836226_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294836226u)) == vec4u(65535u);
}

@expects(vec4<bool>(true))
fn test_isqrt_4294967295_vec4u() -> vec4<bool> {
    return isqrt_vec4u(vec4u(4294967295u)) == vec4u(65535u);
}

@expects(vec4<bool>(true))
fn test_isqrt_each_component_vec4u() -> vec4<bool> {
    let n = vec4u(4294967295u, 16u, 15u, 1000000u);
    return isqrt_vec4u(n) == vec4u(65535u, 4u, 3u, 1000u);
}
