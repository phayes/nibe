// Generated from src/shaders/sampling/texel_address.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::texel::{
    clamp_to_edge_uv_1d,
    clamp_to_edge_uv_2d,
    clamp_to_edge_uv_3d,
    mirror_repeat_uv_1d,
    mirror_repeat_uv_2d,
    mirror_repeat_uv_3d,
    nearest_texel_1d,
    nearest_texel_2d,
    repeat_uv_1d,
    repeat_uv_2d,
    repeat_uv_3d
};
import nibe_gpu::memory::stride::{mirror_index_2d, wrap_index_2d};

// Whole steps in either direction land on the same fraction; whole numbers
// give zero.
@expects(array<f32, 6>(0.25, 0.25, 0.0, 0.5, 0.0, 0.0))
fn test_repeat_uv_1d_cases() -> array<f32, 6> {
    return array<f32, 6>(
            repeat_uv_1d(1.25),
            repeat_uv_1d(-0.75),
            repeat_uv_1d(3.0),
            repeat_uv_1d(0.5),
            repeat_uv_1d(-2.0),
            repeat_uv_1d(16777216.0),
        );
}

// `-2^-30 + 1` rounds to one; the result must still stay below one.
@expects(0.99999994)
fn test_repeat_uv_small_negative() -> f32 {
    var uv = -9.313225746154785e-10;
    return repeat_uv_1d(uv);
}

// Just below zero wraps to the last texel, and mirroring at one stays on it.
// Power-of-two sizes keep the products
// exact.
@expects(vec2i(3i, 7i))
fn test_repeat_and_mirror_nearest_texel_inside() -> vec2i {
    var below_zero = -9.313225746154785e-10;
    var one = 1.0;
    return vec2i(
            nearest_texel_1d(repeat_uv_1d(below_zero), 4u),
            nearest_texel_1d(mirror_repeat_uv_1d(one), 8u),
        );
}

// The fraction survives a large negative UV, with no limit on how many
// periods away it is.
@expects(0.75)
fn test_repeat_uv_large_negative() -> f32 {
    var uv = -1000000.25;
    return repeat_uv_1d(uv);
}

// Checks every size up to 2^20 with the largest results `repeat_uv` and
// `mirror_repeat_uv` can return: the nearest texel must stay inside. Inputs
// come from runtime variables so the compiler can't fold the products.
@expects(true)
fn test_wrapped_nearest_texel_inside_all_sizes() -> bool {
    var largest = 1048576u;
    var below_zero = -9.313225746154785e-10;
    var one = 1.0;
    var two_below_zero = -1.1920928955078125e-7;
    let near_ones = vec3f(
            repeat_uv_1d(below_zero),
            mirror_repeat_uv_1d(one),
            repeat_uv_1d(two_below_zero),
        );
    var inside = true;
    for(var dims = 1u; dims <= largest; dims++) {
        let texels = vec3i(floor(near_ones * f32(dims)));
        inside = inside && all(texels < vec3i(i32(dims)));
    }
    return inside;
}

// UVs exactly on texel edges in a flipped copy map to the texel after the
// mirrored edge, one more than integer mirror addressing of the same texel.
@expects(vec4i(3i, 2i, 1i, 0i))
fn test_mirror_repeat_uv_texel_edges() -> vec4i {
    let dims = vec2u(4u, 4u);
    var uv = vec2f(1.25, -0.25);
    let mirrored = nearest_texel_2d(mirror_repeat_uv_2d(uv), dims);
    let integer = mirror_index_2d(nearest_texel_2d(uv, dims), dims);
    return vec4i(mirrored.x, i32(integer.x), mirrored.y, i32(integer.y));
}

@expects(vec2f(0.125, 0.625))
fn test_repeat_uv_2d() -> vec2f {
    return repeat_uv_2d(vec2f(2.125, -0.375));
}

@expects(vec3f(0.5, 0.75, 0.0625))
fn test_repeat_uv_3d() -> vec3f {
    return repeat_uv_3d(vec3f(-1.5, 0.75, 7.0625));
}

// Odd whole numbers, where the mirrored result would be one, give the largest
// `f32` below one; even whole numbers give zero.
@expects(array<f32, 8>(0.75, 0.25, 0.25, 0.75, 0.99999994, 0.99999994, 0.99999994, 0.0))
fn test_mirror_repeat_uv_1d_cases() -> array<f32, 8> {
    return array<f32, 8>(
            mirror_repeat_uv_1d(1.25),
            mirror_repeat_uv_1d(-0.25),
            mirror_repeat_uv_1d(2.25),
            mirror_repeat_uv_1d(-1.25),
            mirror_repeat_uv_1d(1.0),
            mirror_repeat_uv_1d(-1.0),
            mirror_repeat_uv_1d(3.0),
            mirror_repeat_uv_1d(-2.0),
        );
}

@expects(vec2f(0.875, 0.375))
fn test_mirror_repeat_uv_2d() -> vec2f {
    return mirror_repeat_uv_2d(vec2f(1.125, -2.375));
}

@expects(vec3f(0.5, 0.25, 0.9375))
fn test_mirror_repeat_uv_3d() -> vec3f {
    return mirror_repeat_uv_3d(vec3f(0.5, 4.25, -3.0625));
}

// Away from texel edges, the texel containing a wrapped UV matches the
// integer address modes of `memory::stride` applied to the unwrapped texel.
@expects(vec4<bool>(true))
fn test_address_modes_match_integer_modes() -> vec4<bool> {
    let dims = vec2u(4u, 6u);
    let uv_a = vec2f(-0.3, 1.7);
    let uv_b = vec2f(2.6, -1.1);
    let texel_a = vec2i(floor(uv_a * vec2f(dims)));
    let texel_b = vec2i(floor(uv_b * vec2f(dims)));
    return vec4(
            all(vec2u(floor(repeat_uv_2d(uv_a) * vec2f(dims))) == wrap_index_2d(texel_a, dims)),
            all(vec2u(floor(repeat_uv_2d(uv_b) * vec2f(dims))) == wrap_index_2d(texel_b, dims)),
            all(
                vec2u(floor(mirror_repeat_uv_2d(uv_a) * vec2f(dims)))
                == mirror_index_2d(texel_a, dims),
            ),
            all(
                vec2u(floor(mirror_repeat_uv_2d(uv_b) * vec2f(dims)))
                == mirror_index_2d(texel_b, dims),
            ),
        );
}

// UVs inside the edge-texel centres stay unchanged; others move to the
// nearest edge-texel centre. A one-texel axis always gives its centre.
@expects(array<f32, 6>(0.125, 0.875, 0.5, 0.125, 0.5, 0.5))
fn test_clamp_to_edge_uv_1d_cases() -> array<f32, 6> {
    return array<f32, 6>(
            clamp_to_edge_uv_1d(-3.0, 4u),
            clamp_to_edge_uv_1d(5.0, 4u),
            clamp_to_edge_uv_1d(0.5, 4u),
            clamp_to_edge_uv_1d(0.125, 4u),
            clamp_to_edge_uv_1d(0.3, 1u),
            clamp_to_edge_uv_1d(-1.0, 1u),
        );
}

@expects(vec2f(0.0625, 0.75))
fn test_clamp_to_edge_uv_2d() -> vec2f {
    return clamp_to_edge_uv_2d(vec2f(-1.0, 2.0), vec2u(8u, 2u));
}

@expects(vec3f(0.25, 0.96875, 0.015625))
fn test_clamp_to_edge_uv_3d() -> vec3f {
    return clamp_to_edge_uv_3d(vec3f(0.25, 9.0, -9.0), vec3u(4u, 16u, 32u));
}

// Sizes that are not powers of two round the half-texel margin; up to the
// documented 2^20 texels, the nearest texel of a clamped UV stays inside.
@expects(array<i32, 6>(0i, 2i, 0i, 6i, 0i, 1048574i))
fn test_clamp_to_edge_uv_stays_inside() -> array<i32, 6> {
    let large = 1048575u;
    return array<i32, 6>(
            nearest_texel_1d(clamp_to_edge_uv_1d(-5.0, 3u), 3u),
            nearest_texel_1d(clamp_to_edge_uv_1d(5.0, 3u), 3u),
            nearest_texel_1d(clamp_to_edge_uv_1d(-0.0001, 7u), 7u),
            nearest_texel_1d(clamp_to_edge_uv_1d(1.0, 7u), 7u),
            nearest_texel_1d(clamp_to_edge_uv_1d(-5.0, large), large),
            nearest_texel_1d(clamp_to_edge_uv_1d(1.0, large), large),
        );
}
