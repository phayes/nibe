// Generated from src/shaders/sampling/texel_mip.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::texel::{
    mip_count_1d,
    mip_count_2d,
    mip_count_3d,
    mip_level_dims_1d,
    mip_level_dims_2d,
    mip_level_dims_3d
};

// Each level halves the size, rounding down, and stops at one texel. Level
// 31, the largest allowed, still gives a valid size.
@expects(array<u32, 7>(5u, 2u, 1u, 1u, 1u, 1u, 3u))
fn test_mip_level_dims_1d_cases() -> array<u32, 7> {
    return array<u32, 7>(
            mip_level_dims_1d(5u, 0u),
            mip_level_dims_1d(5u, 1u),
            mip_level_dims_1d(5u, 2u),
            mip_level_dims_1d(5u, 3u),
            mip_level_dims_1d(0x80000000u, 31u),
            mip_level_dims_1d(0xffffffffu, 31u),
            mip_level_dims_1d(0xffffffffu, 30u),
        );
}

// Each axis stops at one texel on its own, so a non-square size keeps
// halving its longer axis after the shorter one reaches one.
@expects(vec3<bool>(true))
fn test_mip_level_dims_2d_non_square() -> vec3<bool> {
    let dims = vec2u(300u, 7u);
    return vec3(
            all(mip_level_dims_2d(dims, 0u) == vec2u(300u, 7u)),
            all(mip_level_dims_2d(dims, 2u) == vec2u(75u, 1u)),
            all(mip_level_dims_2d(vec2u(1u, 0x80000000u), 31u) == vec2u(1u, 1u)),
        );
}

@expects(vec2<bool>(true))
fn test_mip_level_dims_3d_non_cube() -> vec2<bool> {
    let dims = vec3u(64u, 17u, 1u);
    return vec2(
            all(mip_level_dims_3d(dims, 3u) == vec3u(8u, 2u, 1u)),
            all(mip_level_dims_3d(dims, 6u) == vec3u(1u, 1u, 1u)),
        );
}

@expects(array<u32, 6>(1u, 2u, 3u, 4u, 32u, 32u))
fn test_mip_count_1d_cases() -> array<u32, 6> {
    return array<u32, 6>(
            mip_count_1d(1u),
            mip_count_1d(2u),
            mip_count_1d(5u),
            mip_count_1d(8u),
            mip_count_1d(0x80000000u),
            mip_count_1d(0xffffffffu),
        );
}

// The largest axis sets the count, whichever axis it is.
@expects(vec3u(9u, 9u, 1u))
fn test_mip_count_2d_cases() -> vec3u {
    return vec3u(
            mip_count_2d(vec2u(7u, 300u)),
            mip_count_2d(vec2u(300u, 7u)),
            mip_count_2d(vec2u(1u, 1u)),
        );
}

@expects(vec4u(11u, 11u, 11u, 1u))
fn test_mip_count_3d_cases() -> vec4u {
    return vec4u(
            mip_count_3d(vec3u(1024u, 5u, 3u)),
            mip_count_3d(vec3u(3u, 1024u, 5u)),
            mip_count_3d(vec3u(5u, 3u, 1024u)),
            mip_count_3d(vec3u(1u, 1u, 1u)),
        );
}
