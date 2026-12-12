// Generated from src/shaders/math/fixed.test.wesl.j2. Do not edit.
import nibe_gpu::math::fixed::bilinear_byte;

@expects(vec4u(0u, 17u, 93u, 255u))
fn test_bilinear_byte_corners() -> vec4u {
    return vec4u(
            bilinear_byte(0u, 17u, 93u, 255u, vec2u(0u, 0u), false),
            bilinear_byte(0u, 17u, 93u, 255u, vec2u(256u, 0u), true),
            bilinear_byte(0u, 17u, 93u, 255u, vec2u(0u, 256u), false),
            bilinear_byte(0u, 17u, 93u, 255u, vec2u(256u, 256u), true),
        );
}

// At (1/4, 3/4) the corner weights are (3, 1, 9, 3) / 16.
// The blend is 65/16. Truncating the rows first would give 3.
@expects(4u)
fn test_bilinear_byte_keeps_fractional_rows() -> u32 {
    return bilinear_byte(0u, 2u, 5u, 6u, vec2u(64u, 192u), false);
}

@expects(255u)
fn test_bilinear_byte_maximum_biased_numerator() -> u32 {
    return bilinear_byte(255u, 255u, 255u, 255u, vec2u(255u, 255u), true);
}

// At (1/256, 1/256) the blend is 1/2 plus (c11 - 128) / 65536.
@expects(vec3u(0u, 1u, 1u))
fn test_bilinear_byte_nearest_half() -> vec3u {
    return vec3u(
            bilinear_byte(0u, 128u, 0u, 127u, vec2u(1u), true),
            bilinear_byte(0u, 128u, 0u, 128u, vec2u(1u), true),
            bilinear_byte(0u, 128u, 0u, 129u, vec2u(1u), true),
        );
}

// The plane 128(x + y) equals 1 here. Reducing c11 from
// 256 to 255 puts the blend exactly 1/65536 below 1.
@expects(vec3u(0u, 1u, 1u))
fn test_bilinear_byte_floor_boundary() -> vec3u {
    return vec3u(
            bilinear_byte(0u, 128u, 128u, 255u, vec2u(1u), false),
            bilinear_byte(1u, 1u, 1u, 1u, vec2u(1u), false),
            bilinear_byte(1u, 1u, 1u, 2u, vec2u(1u), false),
        );
}
