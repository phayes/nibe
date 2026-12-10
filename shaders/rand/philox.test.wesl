// Generated from src/shaders/rand/philox.test.wesl.j2. Do not edit.
import nibe_gpu::hash::float::hash_to_unit_vec4f;
import nibe_gpu::rand::philox::{philox4x32_10_vec4u, philox4x32_7_vec4u};

// Sources of the expected values.
//
// The known-answer cases are the `philox4x32 7` and `philox4x32 10` rows of the
// Random123 test vectors,
// https://raw.githubusercontent.com/DEShawResearch/random123/main/tests/kat_vectors:
// a zero counter and key, all-ones counter and key, and counter and key taken
// from the hexadecimal digits of pi. Counter, key and output words appear in the
// file's order, first word as `x`. The same values were reproduced independently
// with Python's arbitrary-precision integers. The pi case catches swapped words
// or multipliers that the zero and all-ones cases cannot.
//
// The module example's expected values were computed with the same Python code.

// Evaluates both generators. Parameters ensure that the rounds run at runtime.
fn run_10(counter: vec4u, key: vec2u) -> vec4u {
    return philox4x32_10_vec4u(counter, key);
}

fn run_7(counter: vec4u, key: vec2u) -> vec4u {
    return philox4x32_7_vec4u(counter, key);
}

@expects(vec4u(0x6627e8d5u, 0xe169c58du, 0xbc57ac4cu, 0x9b00dbd8u))
fn test_philox4x32_10_vec4u_kat_zero() -> vec4u {
    return run_10(vec4u(0u), vec2u(0u));
}

@expects(vec4u(0x408f276du, 0x41c83b0eu, 0xa20bc7c6u, 0x6d5451fdu))
fn test_philox4x32_10_vec4u_kat_ones() -> vec4u {
    return run_10(vec4u(0xffffffffu), vec2u(0xffffffffu));
}

@expects(vec4u(0xd16cfe09u, 0x94fdccebu, 0x5001e420u, 0x24126ea1u))
fn test_philox4x32_10_vec4u_kat_pi() -> vec4u {
    return run_10(
            vec4u(0x243f6a88u, 0x85a308d3u, 0x13198a2eu, 0x03707344u),
            vec2u(0xa4093822u, 0x299f31d0u),
        );
}

@expects(vec4u(0x5f6fb709u, 0x0d893f64u, 0x4f121f81u, 0x4f730a48u))
fn test_philox4x32_7_vec4u_kat_zero() -> vec4u {
    return run_7(vec4u(0u), vec2u(0u));
}

@expects(vec4u(0x5207ddc2u, 0x45165e59u, 0x4d8ee751u, 0x8c52f662u))
fn test_philox4x32_7_vec4u_kat_ones() -> vec4u {
    return run_7(vec4u(0xffffffffu), vec2u(0xffffffffu));
}

@expects(vec4u(0x4dfccabau, 0x190a87f0u, 0xc47362bau, 0xb6b5242au))
fn test_philox4x32_7_vec4u_kat_pi() -> vec4u {
    return run_7(
            vec4u(0x243f6a88u, 0x85a308d3u, 0x13198a2eu, 0x03707344u),
            vec2u(0xa4093822u, 0x299f31d0u),
        );
}

// The example in the `nibe_gpu::rand::philox` module documentation, copied
// exactly. Keep the two in step. For pixel (3, 5), frame `7`, sample `2` and seed
// `12345`, the bits are `0x8ce75ad1`, `0x6b51f07d`, `0xe3e75ec5` and `0xc48a217f`.
// Each float is the top 24 bits times 2^-24, exact in `f32`.
fn pixel_sample(pixel: vec2u, frame: u32, sample: u32, seed: u32) -> vec4f {
    let bits = philox4x32_10_vec4u(vec4u(pixel, frame, sample), vec2u(seed, 0u));
    return hash_to_unit_vec4f(bits);
}

@expects(
    vec4f(
        0.55040514469146728515625,
        0.41921901702880859375,
        0.89024913311004638671875,
        0.767732679843902587890625,
    ),
)
fn test_module_example() -> vec4f {
    return pixel_sample(vec2u(3u, 5u), 7u, 2u, 12345u);
}
