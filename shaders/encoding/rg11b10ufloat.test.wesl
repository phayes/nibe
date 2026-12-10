// Generated from src/shaders/encoding/rg11b10ufloat.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::texture_format::{pack_rg11b10ufloat_vec3f, unpack_rg11b10ufloat_vec3f};

// Expected words are worked out by hand. Each field is a 5-bit exponent with bias
// 15 above 6 mantissa bits (red, green) or 5 (blue); exponent 0 is denormal, with
// steps of 2^-20 or 2^-19. Rounding is to nearest, ties to even. Red is bits 0 to
// 10, green 11 to 21, blue 22 to 31.

// One channel at a time: 1.0 is exponent 15, mantissa 0: 0x3C0 or 0x1E0.
@expects(vec4u(0x3C0u, 0x1E0000u, 0x78000000u, 0x781E03C0u))
fn test_pack_rg11b10ufloat_channels() -> vec4u {
    return vec4u(
            pack_rg11b10ufloat_vec3f(vec3f(1.0, 0.0, 0.0)),
            pack_rg11b10ufloat_vec3f(vec3f(0.0, 1.0, 0.0)),
            pack_rg11b10ufloat_vec3f(vec3f(0.0, 0.0, 1.0)),
            pack_rg11b10ufloat_vec3f(vec3f(1.0)),
        );
}

// - 0.5 and 4.0 are exponents 14 and 17.
// - Negative values and negative zero give 0.
// - The largest finite values, 65024 and 64512, are exponent 30 with a full
//   mantissa. Larger values clamp to them, including blue's 65024.
@expects(vec4u(0x881C03C0u, 0u, 0xF7FDFFBFu, 0xF7FDFFBFu))
fn test_pack_rg11b10ufloat_range() -> vec4u {
    return vec4u(
            pack_rg11b10ufloat_vec3f(vec3f(1.0, 0.5, 4.0)),
            pack_rg11b10ufloat_vec3f(vec3f(-1.0, -0.0, -65024.0)),
            pack_rg11b10ufloat_vec3f(vec3f(65024.0, 65024.0, 64512.0)),
            pack_rg11b10ufloat_vec3f(vec3f(1000000.0, 1000000.0, 65024.0)),
        );
}

// Near 1.0, red and green steps are 1/64 and blue steps 1/32.
// - Ties go to the even mantissa: 1 + 3/128 gives mantissa 2, 1 + 1/128 gives 0,
//   and blue 1 + 3/64 gives 2.
// - 1 + 3/256 is 0.75 of a step and gives mantissa 1; so does blue 1 + 3/128.
// - Green 1 - 1/256 is 63.5 steps above 0.5, a tie that rounds up into
//   exponent 15.
@expects(vec2u(0x789E03C2u, 0x785E03C1u))
fn test_pack_rg11b10ufloat_rounding() -> vec2u {
    return vec2u(
            pack_rg11b10ufloat_vec3f(vec3f(1.0234375, 1.0078125, 1.046875)),
            pack_rg11b10ufloat_vec3f(vec3f(1.01171875, 0.99609375, 1.0234375)),
        );
}

// Denormal fields, with steps of 2^-20 (red, green) and 2^-19 (blue):
// - The smallest steps give code 1 in each field.
// - 255 * 2^-22 is 63.75 steps and rounds up to 2^-14, the smallest normal,
//   code 0x40. Green 2^-21 is half a step and goes to the even 0. Blue
//   1.5 * 2^-20 is 0.75 of a step and gives 1.
// - 2^-14 itself is code 0x40.
// - 1.5 steps round to the even 2 in red and blue.
// - Just above half a step, 2^-21 + 2^-40 in red and 2^-20 + 2^-39 in blue,
//   rounds up to code 1: the bits far below the step still count.
@expects(array<u32, 5>(0x00400801u, 0x00400040u, 0x40u, 0x00800002u, 0x00400001u))
fn test_pack_rg11b10ufloat_denormal() -> array<u32, 5> {
    return array<u32, 5>(
            pack_rg11b10ufloat_vec3f(
                vec3f(9.5367431640625e-7, 9.5367431640625e-7, 1.9073486328125e-6),
            ),
            pack_rg11b10ufloat_vec3f(
                vec3f(6.07967376708984375e-5, 4.76837158203125e-7, 1.430511474609375e-6),
            ),
            pack_rg11b10ufloat_vec3f(vec3f(6.103515625e-5, 0.0, 0.0)),
            pack_rg11b10ufloat_vec3f(vec3f(1.430511474609375e-6, 0.0, 2.86102294921875e-6)),
            pack_rg11b10ufloat_vec3f(
                vec3f(
                    4.768380676978267729282379150390625e-7,
                    0.0,
                    9.53676135395653545856475830078125e-7,
                ),
            ),
        );
}

@expects(
    array<f32, 12>(
        1.0,
        0.5,
        4.0,
        65024.0,
        65024.0,
        64512.0,
        9.5367431640625e-7,
        9.5367431640625e-7,
        1.9073486328125e-6,
        6.008148193359375e-5,
        6.103515625e-5,
        0.0,
    ),
)
fn test_unpack_rg11b10ufloat_words() -> array<f32, 12> {
    let mixed = unpack_rg11b10ufloat_vec3f(0x881C03C0u);
    let largest = unpack_rg11b10ufloat_vec3f(0xF7FDFFBFu);
    let smallest = unpack_rg11b10ufloat_vec3f(0x00400801u);
    // The largest denormal red, 63 * 2^-20, and the smallest normal green.
    let boundary = unpack_rg11b10ufloat_vec3f(0x3Fu | (0x40u << 11u));
    return array<f32, 12>(
            mixed.x,
            mixed.y,
            mixed.z,
            largest.x,
            largest.y,
            largest.z,
            smallest.x,
            smallest.y,
            smallest.z,
            boundary.x,
            boundary.y,
            boundary.z,
        );
}

// Unpacking and packing again returns every word whose exponent fields are below
// 31, covering every red and green code and every blue code. Returns the number
// of words that came back different.
@expects(0u)
fn test_rg11b10ufloat_round_trip() -> u32 {
    var mismatches = 0u;
    for(var code = 0u; code < 1984u; code++) {
        let word = code | ((1983u - code) << 11u) | ((code % 992u) << 22u);
        mismatches += select(
                0u,
                1u,
                pack_rg11b10ufloat_vec3f(unpack_rg11b10ufloat_vec3f(word)) != word,
            );
    }
    return mismatches;
}
