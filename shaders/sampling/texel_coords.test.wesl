// Generated from src/shaders/sampling/texel_coords.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::texel::{
    nearest_texel_1d,
    nearest_texel_2d,
    nearest_texel_3d,
    texel_centre_uv_1d,
    texel_centre_uv_2d,
    texel_centre_uv_3d,
    texel_to_uv_1d,
    texel_to_uv_2d,
    texel_to_uv_3d,
    uv_to_texel_1d,
    uv_to_texel_2d,
    uv_to_texel_3d
};
import nibe_gpu::math::float::comparison::{approx_eq_rel_f32, approx_eq_rel_vec3f};

// Dyadic UVs and sizes keep every product exact. Distinct sizes per axis
// catch swapped components.
@expects(vec3<bool>(true))
fn test_uv_to_texel_exact() -> vec3<bool> {
    return vec3(
            uv_to_texel_1d(0.375, 8u) == 3.0,
            all(uv_to_texel_2d(vec2f(0.25, 0.75), vec2u(4u, 16u)) == vec2f(1.0, 12.0)),
            all(uv_to_texel_3d(vec3f(0.5, -0.25, 1.5), vec3u(2u, 8u, 4u)) == vec3f(1.0, -2.0, 6.0)),
        );
}

// A size that is not a power of two still scales exactly when the product is
// representable.
@expects(2.5)
fn test_uv_to_texel_odd_size() -> f32 {
    return uv_to_texel_1d(0.5, 5u);
}

@expects(vec3<bool>(true))
fn test_texel_to_uv_exact() -> vec3<bool> {
    return vec3(
            texel_to_uv_1d(3.0, 8u) == 0.375,
            all(texel_to_uv_2d(vec2f(1.0, 12.0), vec2u(4u, 16u)) == vec2f(0.25, 0.75)),
            all(texel_to_uv_3d(vec3f(1.0, -2.0, 6.0), vec3u(2u, 8u, 4u)) == vec3f(0.5, -0.25, 1.5)),
        );
}

// Division may be off by 2.5 ULP, under 3e-7 relative.
@expects(vec2<bool>(true))
fn test_texel_to_uv_odd_size() -> vec2<bool> {
    return vec2(
            approx_eq_rel_f32(texel_to_uv_1d(1.0, 3u), 0.33333334, 3e-7),
            approx_eq_rel_vec3f(
                texel_to_uv_3d(vec3f(2.0, 5.0, 1.0), vec3u(3u, 7u, 1000u)),
                vec3f(0.6666667, 0.71428573, 0.001),
                3e-7,
            ),
        );
}

// The first and last texel centres sit half a texel inside each edge.
@expects(vec4<bool>(true))
fn test_texel_centre_uv_exact() -> vec4<bool> {
    return vec4(
            texel_centre_uv_1d(0u, 4u) == 0.125,
            texel_centre_uv_1d(3u, 4u) == 0.875,
            all(texel_centre_uv_2d(vec2u(0u, 3u), vec2u(2u, 8u)) == vec2f(0.25, 0.4375)),
            all(
                texel_centre_uv_3d(vec3u(1u, 0u, 7u), vec3u(4u, 1u, 8u))
                == vec3f(0.375, 0.5, 0.9375),
            ),
        );
}

// Division may be off by 2.5 ULP, under 3e-7 relative.
@expects(vec2<bool>(true))
fn test_texel_centre_uv_odd_size() -> vec2<bool> {
    return vec2(
            approx_eq_rel_f32(texel_centre_uv_1d(1u, 3u), 0.5, 3e-7),
            approx_eq_rel_vec3f(
                texel_centre_uv_3d(vec3u(0u, 6u, 2u), vec3u(3u, 7u, 5u)),
                vec3f(0.16666667, 0.9285714, 0.5),
                3e-7,
            ),
        );
}

@expects(vec4i(1i, -1i, 4i, 0i))
fn test_nearest_texel_1d_cases() -> vec4i {
    return vec4i(
            nearest_texel_1d(0.4, 4u),
            nearest_texel_1d(-0.1, 4u),
            nearest_texel_1d(1.0, 4u),
            nearest_texel_1d(0.0, 4u),
        );
}

// UVs outside the texture give indices outside it, including negative ones.
@expects(vec2i(9i, -13i))
fn test_nearest_texel_2d_outside() -> vec2i {
    return nearest_texel_2d(vec2f(0.99, -1.25), vec2u(10u, 10u));
}

@expects(vec3i(1i, 0i, 999i))
fn test_nearest_texel_3d_inside() -> vec3i {
    return nearest_texel_3d(vec3f(0.5, 0.0, 0.9995), vec3u(3u, 5u, 1000u));
}

// Each texel centre maps back to its own index, up to the documented 2^20
// texels, including the first and last texels. The large size is odd, so the
// centres are not exact in `f32`.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_texel_centre_round_trip() -> array<bool, 6> {
    let large = 1048575u;
    let dims = vec3u(7u, 1u, 1000u);
    return array<bool, 6>(
            nearest_texel_1d(texel_centre_uv_1d(0u, large), large) == 0i,
            nearest_texel_1d(texel_centre_uv_1d(524287u, large), large) == 524287i,
            nearest_texel_1d(texel_centre_uv_1d(large - 1u, large), large) == i32(large - 1u),
            all(
                nearest_texel_2d(texel_centre_uv_2d(vec2u(6u, 0u), vec2u(7u, 3u)), vec2u(7u, 3u))
                == vec2i(6i, 0i),
            ),
            all(
                nearest_texel_3d(texel_centre_uv_3d(vec3u(3u, 0u, 999u), dims), dims)
                == vec3i(3i, 0i, 999i),
            ),
            all(
                nearest_texel_3d(texel_centre_uv_3d(vec3u(0u, 0u, 1u), dims), dims)
                == vec3i(0i, 0i, 1i),
            ),
        );
}
