// Generated from src/shaders/rand/permutation.test.wesl.j2. Do not edit.
import nibe_gpu::rand::permutation::permute_pow2;

@expects(array<u32, 8>(2u, 5u, 0u, 3u, 6u, 1u, 4u, 7u))
fn test_permute_pow2_bijection() -> array<u32, 8> {
    var outputs: array<u32, 8>;
    for(var i = 0u; i < 8u; i++) {
        outputs[i] = permute_pow2(i, 8u, 3u, 2u);
    }
    return outputs;
}

@expects(vec4u(0u, 0x7fffffffu, 0x7ffffffdu, 0u))
fn test_permute_pow2_count_limits() -> vec4u {
    return vec4u(
            permute_pow2(0u, 1u, 1u, 0xffffffffu),
            permute_pow2(0x7fffffffu, 0x80000000u, 1u, 0u),
            permute_pow2(0x7fffffffu, 0x80000000u, 3u, 0u),
            permute_pow2(0x7fffffffu, 0x80000000u, 1u, 1u),
        );
}

@expects(vec4u(2u, 5u, 0u, 1u))
fn test_permute_pow2_wrapping() -> vec4u {
    return vec4u(
            permute_pow2(8u, 8u, 3u, 10u),
            permute_pow2(9u, 8u, 3u, 10u),
            permute_pow2(1u, 16u, 1u, 0xffffffffu),
            permute_pow2(0xffffffffu, 16u, 0xffffffffu, 0u),
        );
}
