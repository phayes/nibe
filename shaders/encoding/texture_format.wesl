// Generated from src/shaders/encoding/texture_format.wesl.j2. Do not edit.
//! Pack colours and other small vectors into one `u32` word with the bit layout
//! of a WebGPU texture format, and unpack them again.
//!
//! Each function is named after the format whose texels it reads and writes:
//!
//! - `rgb9e5ufloat`: three non-negative floats sharing one 5-bit exponent, each
//!   with a 9-bit mantissa. Good for HDR colour when the channels have similar
//!   sizes.
//! - `rg11b10ufloat`: three non-negative floats, each with its own 5-bit
//!   exponent, and 6, 6 and 5 mantissa bits. Good for HDR colour whose channels
//!   differ widely.
//! - `rgb10a2unorm`: three 10-bit channels and a 2-bit alpha, each in [0, 1].
//!
//! Use them to keep such texels in a storage buffer, in an `r32uint` storage
//! texture, or in data copied to or from a texture of that format.
//!
//! - Where the device supports `texture_formats_tier1`, a shader can write
//!   `rg11b10ufloat` and `rgb10a2unorm` storage textures directly, and the
//!   hardware converts the values.
//! - `rgb9e5ufloat` is never a storage texture format, so packing is the only
//!   way to write it from a shader.
//! - Words copied from a rendered `rg11b10ufloat` texture can hold fields with
//!   exponent 31, the format's infinity and NaN. They unpack to unspecified
//!   values.
//!
//! This example stores HDR colours in a buffer of words:
//!
//! ```wesl
//! import nibe_gpu::encoding::texture_format::{
//!     pack_rg11b10ufloat_vec3f, unpack_rg11b10ufloat_vec3f,
//! };
//!
//! @group(0) @binding(0) var<storage, read_write> radiance: array<u32>;
//!
//! fn store_radiance(index: u32, colour: vec3f) {
//!     // vec3f(1.0, 0.5, 4.0) is stored as 0x881C03C0u and reads back exactly.
//!     radiance[index] = pack_rg11b10ufloat_vec3f(colour);
//! }
//!
//! fn load_radiance(index: u32) -> vec3f {
//!     return unpack_rg11b10ufloat_vec3f(radiance[index]);
//! }
//! ```
//!
//! For other unorm layouts, use
//! [`pack_unorm_vec4f`](nibe_gpu::encoding::quantize::pack_unorm_vec4f) from
//! `nibe_gpu::encoding::quantize`, or WGSL's `pack4x8unorm` for `rgba8unorm`.

import nibe_gpu::encoding::quantize::{pack_unorm_vec4f, unpack_unorm_vec4f};

/// Returns the non-negative `value` as an `rgb9e5ufloat` word: three 9-bit
/// mantissas that share one 5-bit exponent.
///
/// Red occupies bits 0 to 8, green bits 9 to 17, blue bits 18 to 26, and the
/// shared exponent bits 27 to 31. A channel with mantissa `m` and exponent `e`
/// stands for $`m \cdot 2^{e - 24}`$.
///
/// Each channel is first clamped to [0, 65408], the format's largest value.
/// The exponent is the smallest one at which the largest channel fits, and every
/// channel is rounded to the nearest multiple of $`2^{e - 24}`$, with ties
/// rounding up, as
/// [`quantize_unorm`](nibe_gpu::encoding::quantize::quantize_unorm) does.
/// Rounding is exact and doesn't depend on the GPU or compiler settings.
///
/// The channels share one step size, so a channel much smaller than the largest
/// keeps few significant bits. Each stored channel is within
/// $`\max(L / 511, 2^{-25})`$ of its clamped value, where `L` is the
/// largest clamped channel. A channel below half the shared step, $`2^{e - 25}`$,
/// gives `0`, and one exactly half a step gives `1`.
///
/// For example, `vec3f(1.0)` gives `0x84020100u`. Use
/// [`unpack_rgb9e5ufloat_vec3f`] to convert the word back; for channels whose
/// sizes differ widely, [`pack_rg11b10ufloat_vec3f`] keeps more precision.
///
/// @family pack_rgb9e5ufloat
/// @variant type=vec3f
@must_use public fn pack_rgb9e5ufloat_vec3f(value: vec3f) -> u32 {
    let clamped = clamp(value, vec3f(0.0), vec3f(65408.0));

    // Pick the exponent from the largest channel's `floor(log2)`, read from its
    // bits with the sign masked off; zero and tiny channels use exponent 0.
    let largest = max(max(clamped.x, clamped.y), clamped.z);
    let floor_log2 = i32((bitcast<u32>(largest) >> 23u) & 0xFFu) - 127i;
    let lowest = max(floor_log2, -16i) + 16i;

    // If the largest channel rounds up to 512, it needs the next exponent.
    let overflows = ldexp(largest, 24i - lowest) >= 511.5;
    let exponent = lowest + select(0i, 1i, overflows);

    // Scaling by a power of two is exact. Round half up by comparing the exact
    // fraction, since `floor(x + 0.5)` can round the sum itself up.
    let scaled = ldexp(clamped, vec3i(24i - exponent));
    let whole = floor(scaled);
    let mantissas = vec3u(whole) + select(vec3u(0u), vec3u(1u), scaled - whole >= vec3f(0.5));
    return mantissas.x | (mantissas.y << 9u) | (mantissas.z << 18u) | (u32(exponent) << 27u);
}

/// Returns the colour stored in the `rgb9e5ufloat` word `packed`.
///
/// Reads the layout that [`pack_rgb9e5ufloat_vec3f`] writes: red in bits 0 to 8,
/// green in bits 9 to 17, blue in bits 18 to 26, and the shared exponent `e` in
/// bits 27 to 31. Each channel is its mantissa times $`2^{e - 24}`$.
///
/// Every word is valid, and the result is exact: from `0.0` to `65408.0`, with
/// the smallest nonzero channel $`2^{-24}`$.
///
/// @family unpack_rgb9e5ufloat
/// @variant type=vec3f
@must_use public fn unpack_rgb9e5ufloat_vec3f(packed: u32) -> vec3f {
    let mantissas = vec3u(packed, packed >> 9u, packed >> 18u) & vec3u(0x1FFu);
    return ldexp(vec3f(mantissas), vec3i(i32(packed >> 27u) - 24i));
}

// Returns each component of `value` as an unsigned small-float code: a 5-bit
// exponent with bias 15 directly above the matching number of `mantissa_bits`,
// rounded to nearest with ties to even. Components must be in [0, the largest
// finite value of their code]; `-0.0` gives code 0.
fn ufloat_codes(value: vec3f, mantissa_bits: vec3u) -> vec3u {
    let bits = bitcast<vec3u>(value) & vec3u(0x7FFFFFFFu);

    // Normal codes: rebias the exponent from 127 to 15 and round away the low
    // mantissa bits. A carry out of the mantissa moves to the next exponent.
    let shift = vec3u(23u) - mantissa_bits;
    let rebiased = bits - vec3u(112u << 23u);
    let odd = (rebiased >> shift) & vec3u(1u);
    let normal = (rebiased + (vec3u(1u) << (shift - 1u)) - vec3u(1u) + odd) >> shift;

    // Denormal codes, below 2^-14: whole steps of 2^(-14 - mantissa_bits). A
    // value that rounds up to 2^-14 gives the smallest normal code.
    let steps = round(ldexp(value, vec3i(mantissa_bits) + vec3i(14i)));
    return select(normal, vec3u(steps), bits < vec3u(113u << 23u));
}

// Returns the value of each unsigned small-float code in `codes`, as written by
// `ufloat_codes`. Exponent fields of 31 give unspecified results.
fn ufloat_values(codes: vec3u, mantissa_bits: vec3u) -> vec3f {
    let exponent = codes >> mantissa_bits;
    let mantissa = codes & ((vec3u(1u) << mantissa_bits) - vec3u(1u));

    // Normal codes: rebias the exponent from 15 to 127 and widen the mantissa.
    let normal = bitcast<vec3f>(
            ((exponent + vec3u(112u)) << vec3u(23u)) | (mantissa << (vec3u(23u) - mantissa_bits)),
        );

    // Denormal codes: whole steps of 2^(-14 - mantissa_bits).
    let denormal = ldexp(vec3f(mantissa), -vec3i(mantissa_bits) - vec3i(14i));
    return select(normal, denormal, exponent == vec3u(0u));
}

/// Returns the non-negative `value` as an `rg11b10ufloat` word: three unsigned
/// floats, each with its own 5-bit exponent.
///
/// Red occupies bits 0 to 10, green bits 11 to 21, and blue bits 22 to 31. Each
/// channel has a 5-bit exponent with bias 15 above its mantissa: 6 mantissa
/// bits for red and green, 5 for blue. There is no sign bit.
///
/// Each channel is clamped to [0, 65024] for red and green and to [0, 64512] for
/// blue, the largest finite values of those fields, so the word never holds
/// infinity or NaN. It is then rounded to the nearest representable value, ties
/// to even. Rounding is exact and doesn't depend on the GPU or compiler settings.
///
/// - From $`2^{-14}`$ up, red and green are stored within a relative error of
///   $`2^{-7}`$, and blue within $`2^{-6}`$.
/// - Below $`2^{-14}`$ the fields are denormal, with fixed steps of $`2^{-20}`$
///   for red and green and $`2^{-19}`$ for blue. Channels below half a step give
///   `0`.
///
/// For example, `vec3f(1.0)` gives `0x781E03C0u`. Use
/// [`unpack_rg11b10ufloat_vec3f`] to convert the word back, and
/// [`pack_rgb9e5ufloat_vec3f`] for more precision when the channels have similar
/// sizes.
///
/// @family pack_rg11b10ufloat
/// @variant type=vec3f
@must_use public fn pack_rg11b10ufloat_vec3f(value: vec3f) -> u32 {
    let clamped = clamp(value, vec3f(0.0), vec3f(65024.0, 65024.0, 64512.0));
    let codes = ufloat_codes(clamped, vec3u(6u, 6u, 5u));
    return codes.x | (codes.y << 11u) | (codes.z << 22u);
}

/// Returns the colour stored in the `rg11b10ufloat` word `packed`.
///
/// Reads the layout that [`pack_rg11b10ufloat_vec3f`] writes: red in bits 0 to 10,
/// green in bits 11 to 21, and blue in bits 22 to 31, each a 5-bit exponent with
/// bias 15 above its 6, 6 or 5 mantissa bits.
///
/// Channels whose exponent field is below 31 decode exactly, from `0.0` to
/// `65024.0` for red and green and to `64512.0` for blue. An exponent field of
/// 31 stands for infinity or NaN in the format, and gives an unspecified result
/// here; `pack_rg11b10ufloat_vec3f` never writes it. Packing the result of any
/// other word returns that word.
///
/// @family unpack_rg11b10ufloat
/// @variant type=vec3f
@must_use public fn unpack_rg11b10ufloat_vec3f(packed: u32) -> vec3f {
    let codes = vec3u(packed & 0x7FFu, (packed >> 11u) & 0x7FFu, packed >> 22u);
    return ufloat_values(codes, vec3u(6u, 6u, 5u));
}

/// Returns `value` as an `rgb10a2unorm` word: 10-bit red, green and blue codes
/// and a 2-bit alpha code.
///
/// Red occupies bits 0 to 9, green bits 10 to 19, blue bits 20 to 29, and alpha
/// bits 30 and 31.
///
/// Each channel is clamped to [0, 1] and stored as
/// [`quantize_unorm`](nibe_gpu::encoding::quantize::quantize_unorm) stores it,
/// with ties rounding up: red, green and blue in steps of `1 / 1023`, and alpha
/// in steps of `1 / 3`. This is
/// [`pack_unorm_vec4f(value, vec4u(10u, 10u, 10u, 2u))`](nibe_gpu::encoding::quantize::pack_unorm_vec4f)
/// from `nibe_gpu::encoding::quantize`.
///
/// For example, `vec4f(1.0, 0.0, 0.5, 1.0)` gives `0xE00003FFu`. Use
/// [`unpack_rgb10a2unorm_vec4f`] to convert the word back.
///
/// @family pack_rgb10a2unorm
/// @variant type=vec4f
@must_use public fn pack_rgb10a2unorm_vec4f(value: vec4f) -> u32 {
    return pack_unorm_vec4f(value, vec4u(10u, 10u, 10u, 2u));
}

/// Returns the colour stored in the `rgb10a2unorm` word `packed`.
///
/// Reads the layout that [`pack_rgb10a2unorm_vec4f`] writes: red in bits 0 to 9,
/// green in bits 10 to 19, blue in bits 20 to 29, and alpha in bits 30 and 31.
///
/// Red, green and blue codes are divided by 1023 and the alpha code by 3, as
/// [`dequantize_unorm`](nibe_gpu::encoding::quantize::dequantize_unorm) does:
/// code `0` gives exactly `0.0`, the largest code gives exactly `1.0`, and other
/// codes are within 2.5 ULP of the exact quotient.
/// Packing the result returns `packed`.
///
/// @family unpack_rgb10a2unorm
/// @variant type=vec4f
@must_use public fn unpack_rgb10a2unorm_vec4f(packed: u32) -> vec4f {
    return unpack_unorm_vec4f(packed, vec4u(10u, 10u, 10u, 2u));
}
