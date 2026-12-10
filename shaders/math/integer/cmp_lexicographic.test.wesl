// Generated from src/shaders/math/integer/cmp_lexicographic.test.wesl.j2. Do not edit.
// Check vector ordering against independently chosen results. The first
// differing component determines the order, regardless of later components.

import nibe_gpu::math::integer::order::cmp_lexicographic_vec2i;

import nibe_gpu::math::integer::order::cmp_lexicographic_vec2u;

import nibe_gpu::math::integer::order::cmp_lexicographic_vec3i;

import nibe_gpu::math::integer::order::cmp_lexicographic_vec3u;

import nibe_gpu::math::integer::order::cmp_lexicographic_vec4i;

import nibe_gpu::math::integer::order::cmp_lexicographic_vec4u;

import nibe_gpu::hash::integer::hash_combine_xor_u32;

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec2i() -> vec4i {
    let base = vec2i(3i, 5i);
    let later_x = vec2i(4i, 0i);
    let last_up = vec2i(3i, 10i);
    return vec4i(
            cmp_lexicographic_vec2i(base, base),
            cmp_lexicographic_vec2i(base, later_x),
            cmp_lexicographic_vec2i(last_up, base),
            cmp_lexicographic_vec2i(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec2i() -> vec4i {
    let low = vec2i((-2147483647i - 1i));
    let high = vec2i(2147483647i);
    var low_y = high;
    low_y.y = -2147483647i - 1i;
    return vec4i(
            cmp_lexicographic_vec2i(low, high),
            cmp_lexicographic_vec2i(high, low),
            cmp_lexicographic_vec2i(low_y, high),
            cmp_lexicographic_vec2i(high, low_y),
        );
}

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec2u() -> vec4i {
    let base = vec2u(3u, 5u);
    let later_x = vec2u(4u, 0u);
    let last_up = vec2u(3u, 10u);
    return vec4i(
            cmp_lexicographic_vec2u(base, base),
            cmp_lexicographic_vec2u(base, later_x),
            cmp_lexicographic_vec2u(last_up, base),
            cmp_lexicographic_vec2u(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec2u() -> vec4i {
    let low = vec2u(0u);
    let high = vec2u(4294967295u);
    var low_y = high;
    low_y.y = 0u;
    return vec4i(
            cmp_lexicographic_vec2u(low, high),
            cmp_lexicographic_vec2u(high, low),
            cmp_lexicographic_vec2u(low_y, high),
            cmp_lexicographic_vec2u(high, low_y),
        );
}

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec3i() -> vec4i {
    let base = vec3i(3i, 5i, 7i);
    let later_x = vec3i(4i, 0i, 0i);
    let last_up = vec3i(3i, 5i, 10i);
    return vec4i(
            cmp_lexicographic_vec3i(base, base),
            cmp_lexicographic_vec3i(base, later_x),
            cmp_lexicographic_vec3i(last_up, base),
            cmp_lexicographic_vec3i(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec3i() -> vec4i {
    let low = vec3i((-2147483647i - 1i));
    let high = vec3i(2147483647i);
    var low_y = high;
    low_y.y = -2147483647i - 1i;
    return vec4i(
            cmp_lexicographic_vec3i(low, high),
            cmp_lexicographic_vec3i(high, low),
            cmp_lexicographic_vec3i(low_y, high),
            cmp_lexicographic_vec3i(high, low_y),
        );
}

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec3u() -> vec4i {
    let base = vec3u(3u, 5u, 7u);
    let later_x = vec3u(4u, 0u, 0u);
    let last_up = vec3u(3u, 5u, 10u);
    return vec4i(
            cmp_lexicographic_vec3u(base, base),
            cmp_lexicographic_vec3u(base, later_x),
            cmp_lexicographic_vec3u(last_up, base),
            cmp_lexicographic_vec3u(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec3u() -> vec4i {
    let low = vec3u(0u);
    let high = vec3u(4294967295u);
    var low_y = high;
    low_y.y = 0u;
    return vec4i(
            cmp_lexicographic_vec3u(low, high),
            cmp_lexicographic_vec3u(high, low),
            cmp_lexicographic_vec3u(low_y, high),
            cmp_lexicographic_vec3u(high, low_y),
        );
}

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec4i() -> vec4i {
    let base = vec4i(3i, 5i, 7i, 9i);
    let later_x = vec4i(4i, 0i, 0i, 0i);
    let last_up = vec4i(3i, 5i, 7i, 10i);
    return vec4i(
            cmp_lexicographic_vec4i(base, base),
            cmp_lexicographic_vec4i(base, later_x),
            cmp_lexicographic_vec4i(last_up, base),
            cmp_lexicographic_vec4i(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec4i() -> vec4i {
    let low = vec4i((-2147483647i - 1i));
    let high = vec4i(2147483647i);
    var low_y = high;
    low_y.y = -2147483647i - 1i;
    return vec4i(
            cmp_lexicographic_vec4i(low, high),
            cmp_lexicographic_vec4i(high, low),
            cmp_lexicographic_vec4i(low_y, high),
            cmp_lexicographic_vec4i(high, low_y),
        );
}

// Results: equal vectors; smaller `x` with larger later components; equal
// components until the last; and the second comparison with arguments swapped.
@expects(vec4i(0i, -1i, 1i, 1i))
fn test_cmp_lexicographic_vec4u() -> vec4i {
    let base = vec4u(3u, 5u, 7u, 9u);
    let later_x = vec4u(4u, 0u, 0u, 0u);
    let last_up = vec4u(3u, 5u, 7u, 10u);
    return vec4i(
            cmp_lexicographic_vec4u(base, base),
            cmp_lexicographic_vec4u(base, later_x),
            cmp_lexicographic_vec4u(last_up, base),
            cmp_lexicographic_vec4u(later_x, base),
        );
}

// Compare the smallest and largest values in both argument orders. First
// `x` determines the result; then equal `x` values make `y` determine it.
@expects(vec4i(-1i, 1i, -1i, 1i))
fn test_cmp_lexicographic_extremes_vec4u() -> vec4i {
    let low = vec4u(0u);
    let high = vec4u(4294967295u);
    var low_y = high;
    low_y.y = 0u;
    return vec4i(
            cmp_lexicographic_vec4u(low, high),
            cmp_lexicographic_vec4u(high, low),
            cmp_lexicographic_vec4u(low_y, high),
            cmp_lexicographic_vec4u(high, low_y),
        );
}

// Signed `-1` sorts before `0`. The same bit pattern interpreted as `u32`
// sorts after `0`, so the comparison must respect the component type.
@expects(vec2i(-1i, 1i))
fn test_cmp_lexicographic_signed_vec2i() -> vec2i {
    return vec2i(
            cmp_lexicographic_vec2i(vec2i(-1i, 5i), vec2i(0i, -5i)),
            cmp_lexicographic_vec2u(vec2u(0xffffffffu, 5u), vec2u(0u, 5u)),
        );
}

// Use different vectors per invocation, with components from 0 to 3 to make
// ties common. Swapping arguments must reverse the sign. Also check against
// a direct comparison that gives priority to `x`, then `y`, then `z`.
@expects(vec2<bool>(true))
fn test_cmp_lexicographic_properties_vec3i(lane: u32) -> vec2<bool> {
    let a = vec3i(
            vec3u(
                hash_combine_xor_u32(1u, lane),
                hash_combine_xor_u32(2u, lane),
                hash_combine_xor_u32(3u, lane),
            ) & vec3u(3u),
        );
    let b = vec3i(
            vec3u(
                hash_combine_xor_u32(4u, lane),
                hash_combine_xor_u32(5u, lane),
                hash_combine_xor_u32(6u, lane),
            ) & vec3u(3u),
        );
    let order = cmp_lexicographic_vec3i(a, b);
    var expected = sign(a.z - b.z);
    if a.y != b.y {
        expected = sign(a.y - b.y);
    }
    if a.x != b.x {
        expected = sign(a.x - b.x);
    }
    return vec2(order == -cmp_lexicographic_vec3i(b, a), order == expected);
}
