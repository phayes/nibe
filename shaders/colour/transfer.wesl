// Generated from src/shaders/colour/transfer.wesl.j2. Do not edit.
//! Convert between stored sRGB colours and linear-light colours for calculations.
//!
//! Linear-light values measure light intensity: doubling a value doubles the
//! light. Use them for lighting and blending. sRGB encoding gives dark colours
//! more storage precision and is commonly used for images and display output.
//!
//! Use `srgb_decode` before working with sRGB colours and `srgb_encode` to
//! convert the result back. These functions use the standard sRGB curves
//! (IEC 61966-2-1). Negative inputs follow the same curves with a negative
//! result, as extended sRGB (IEC 61966-2-2) and CSS Color 4 define. This lets
//! colours outside the usual display range retain their sign.
//!
//! An `-srgb` texture format decodes colour automatically when sampled, and an
//! `-srgb` render target encodes it when written. Use these functions when that
//! conversion is not automatic. Convert only RGB channels; leave alpha linear.
//! The `vec4f` variants do this for you: they convert red, green, and blue and
//! return alpha unchanged.
//!
//! To store a colour in a single `u32`, such as an element of a storage buffer,
//! use `pack_srgb_rgba8_vec4f`. It encodes red, green, and blue as sRGB, keeps
//! alpha linear, and packs each channel as an 8-bit code in the byte order of
//! `rgba8unorm`. `unpack_srgb_rgba8_vec4f` returns the linear-light colour.
//! For `bgra8unorm`, a common surface format, use `pack_srgb_bgra8_vec4f` and
//! `unpack_srgb_bgra8_vec4f`, which store blue in the low byte and red in the
//! third.
//!
//! The packed functions are for colours stored as words in a buffer, such as
//! data moved with `copyBufferToTexture` or `copyTextureToBuffer`. Texture
//! access already uses red-first order: `textureLoad` and `textureStore` on a
//! `bgra8unorm` texture return and take red first. So unpacking a texture load
//! with `unpack_srgb_bgra8_vec4f` swaps red and blue. To encode a texture
//! value, use `srgb_encode_vec4f`, or an `-srgb` view as described above.
//!
//! This example halves a pixel's light intensity and preserves its alpha.
//! Both textures store sRGB colours in `rgba8unorm`, a format with no automatic
//! sRGB conversion.
//!
//! ```wesl
//! import nibe_gpu::colour::transfer::{srgb_decode_vec3f, srgb_encode_vec3f};
//!
//! @group(0) @binding(0) var source: texture_2d<f32>;
//! @group(0) @binding(1) var target: texture_storage_2d<rgba8unorm, write>;
//!
//! // Work in linear light, then convert back to the stored colour format.
//! fn darken(pixel: vec2u) {
//!     let stored = textureLoad(source, pixel, 0);
//!     let linear = srgb_decode_vec3f(stored.rgb) * 0.5;
//!     textureStore(target, pixel, vec4f(srgb_encode_vec3f(linear), stored.a));
//! }
//! ```

/// Returns the sRGB encoding of the linear-light `value` for storage or display.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.0031308`, returns $`12.92 \cdot value`$.
/// - Above `0.0031308`, returns $`1.055 \cdot value^{1/2.4} - 0.055`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_decode` to convert back to linear light.
/// The result is not limited to [0, 1]. Apply `saturate` to the input first
/// if you need an encoded value in that range.
///
/// The absolute error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1]. Outside that range, the relative error is at most `1e-4`. The
/// standard curve itself has a small discontinuity: its two parts differ by
/// about `3e-8` where they join.
///
/// @family srgb_encode
/// @variant type=f32
@must_use public fn srgb_encode_f32(value: f32) -> f32 {
    // Apply the positive curve to the magnitude; restore the input sign below.
    let magnitude = abs(value);

    // `select` evaluates both choices. Keep the unused power calculation
    // away from zero even when the linear part supplies the result.
    let curve = 1.055 * pow(max(magnitude, 0.0031308), 0.41666666) - 0.055;
    let encoded = select(curve, 12.92 * magnitude, magnitude <= 0.0031308);
    return sign(value) * encoded;
}

/// Returns the sRGB encoding of the linear-light `value` for storage or display.
///
/// Applies the conversion separately to red, green, and blue.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.0031308`, returns $`12.92 \cdot value`$.
/// - Above `0.0031308`, returns $`1.055 \cdot value^{1/2.4} - 0.055`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_decode` to convert back to linear light.
/// The result is not limited to [0, 1]. Apply `saturate` to the input first
/// if you need an encoded value in that range.
///
/// The absolute error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1]. Outside that range, the relative error is at most `1e-4`. The
/// standard curve itself has a small discontinuity: its two parts differ by
/// about `3e-8` where they join.
///
/// @family srgb_encode
/// @variant type=vec3f
@must_use public fn srgb_encode_vec3f(value: vec3f) -> vec3f {
    // Apply the positive curve to the magnitude; restore the input sign below.
    let magnitude = abs(value);

    // `select` evaluates both choices. Keep the unused power calculation
    // away from zero even when the linear part supplies the result.
    let curve = 1.055 * pow(max(magnitude, vec3f(0.0031308)), vec3f(0.41666666)) - 0.055;
    let encoded = select(curve, 12.92 * magnitude, magnitude <= vec3f(0.0031308));
    return sign(value) * encoded;
}

/// Returns the sRGB encoding of the linear-light `value` for storage or display.
///
/// Applies the conversion separately to red, green, and blue.
///
/// Returns alpha unchanged, whatever its value. The error bounds below apply
/// to red, green, and blue.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.0031308`, returns $`12.92 \cdot value`$.
/// - Above `0.0031308`, returns $`1.055 \cdot value^{1/2.4} - 0.055`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_decode` to convert back to linear light.
/// The result is not limited to [0, 1]. Apply `saturate` to the input first
/// if you need an encoded value in that range.
///
/// The absolute error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1]. Outside that range, the relative error is at most `1e-4`. The
/// standard curve itself has a small discontinuity: its two parts differ by
/// about `3e-8` where they join.
///
/// @family srgb_encode
/// @variant type=vec4f
@must_use public fn srgb_encode_vec4f(value: vec4f) -> vec4f {
    // Alpha stays linear; only the colour channels are encoded.
    return vec4f(srgb_encode_vec3f(value.rgb), value.a);
}

/// Returns the linear-light value of the sRGB-encoded `value`, ready for
/// lighting or blending.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.04045`, returns $`value / 12.92`$.
/// - Above `0.04045`, returns $`((value + 0.055) / 1.055)^{2.4}`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_encode` to convert back to sRGB. The result is not limited to [0, 1].
///
/// Keep the input magnitude at or below `1e16`. Above about `1.2e16`, the
/// decoded value is too large for `f32` and overflows.
///
/// The relative error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1], and at most `1e-4` for other supported inputs.
///
/// @family srgb_decode
/// @variant type=f32
@must_use public fn srgb_decode_f32(value: f32) -> f32 {
    // Apply the positive curve to the magnitude; restore the input sign below.
    let magnitude = abs(value);

    // `select` evaluates both choices. Keep the unused power calculation
    // away from zero even when the linear part supplies the result. Use
    // multiplication by precomputed reciprocals to reduce division error.
    let base = max(magnitude, 0.04045) * (1.0 / 1.055) + (0.055 / 1.055);
    let curve = pow(base, 2.4);
    let decoded = select(curve, magnitude * (1.0 / 12.92), magnitude <= 0.04045);
    return sign(value) * decoded;
}

/// Returns the linear-light value of the sRGB-encoded `value`, ready for
/// lighting or blending.
///
/// Applies the conversion separately to red, green, and blue.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.04045`, returns $`value / 12.92`$.
/// - Above `0.04045`, returns $`((value + 0.055) / 1.055)^{2.4}`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_encode` to convert back to sRGB. The result is not limited to [0, 1].
///
/// Keep the input magnitude at or below `1e16`. Above about `1.2e16`, the
/// decoded value is too large for `f32` and overflows.
///
/// The relative error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1], and at most `1e-4` for other supported inputs.
///
/// @family srgb_decode
/// @variant type=vec3f
@must_use public fn srgb_decode_vec3f(value: vec3f) -> vec3f {
    // Apply the positive curve to the magnitude; restore the input sign below.
    let magnitude = abs(value);

    // `select` evaluates both choices. Keep the unused power calculation
    // away from zero even when the linear part supplies the result. Use
    // multiplication by precomputed reciprocals to reduce division error.
    let base = max(magnitude, vec3f(0.04045)) * (1.0 / 1.055) + (0.055 / 1.055);
    let curve = pow(base, vec3f(2.4));
    let decoded = select(curve, magnitude * (1.0 / 12.92), magnitude <= vec3f(0.04045));
    return sign(value) * decoded;
}

/// Returns the linear-light value of the sRGB-encoded `value`, ready for
/// lighting or blending.
///
/// Applies the conversion separately to red, green, and blue.
///
/// Returns alpha unchanged, whatever its value. The input limit and error
/// bounds below apply to red, green, and blue.
///
/// For nonnegative inputs, the curve has two parts:
///
/// - At or below `0.04045`, returns $`value / 12.92`$.
/// - Above `0.04045`, returns $`((value + 0.055) / 1.055)^{2.4}`$.
///   Values above `1` remain above `1` after conversion.
///
/// Negative inputs mirror the positive curve: convert the magnitude, then
/// negate the result. This follows extended sRGB (IEC 61966-2-2). Use
/// `srgb_encode` to convert back to sRGB. The result is not limited to [0, 1].
///
/// Keep the input magnitude at or below `1e16`. Above about `1.2e16`, the
/// decoded value is too large for `f32` and overflows.
///
/// The relative error from the exact curve is at most `1e-5` for inputs in
/// [-1, 1], and at most `1e-4` for other supported inputs.
///
/// @family srgb_decode
/// @variant type=vec4f
@must_use public fn srgb_decode_vec4f(value: vec4f) -> vec4f {
    // Alpha stays linear; only the colour channels are decoded.
    return vec4f(srgb_decode_vec3f(value.rgb), value.a);
}

/// Returns the linear-light `value` as an sRGB-encoded RGBA8 word, with alpha
/// stored linearly.
///
/// Red occupies bits 0 to 7, green bits 8 to 15, blue bits 16 to 23, and alpha
/// bits 24 to 31. This is the byte order of an `rgba8unorm` texel, so the word
/// can be copied to or from such a texture. Use `unpack_srgb_rgba8_vec4f` to
/// convert it back.
///
/// Every channel is clamped to [0, 1] before it is stored: negative values
/// give code `0` and values above `1` give code `255`. Unlike `srgb_encode`,
/// packing does not keep colours outside the usual display range.
///
/// Red, green, and blue are encoded as `srgb_encode` does and stored as 8-bit
/// codes. Each code is within `0.503` of 255 times the exact sRGB encoding of
/// the channel, clamped to [0, 1]. So it is the nearest code, except that an
/// encoding within `0.003` of a code from halfway between two codes may round
/// either way. Alpha is stored as the code nearest to 255 times its clamped
/// value.
///
/// Packing the result of `unpack_srgb_rgba8_vec4f` returns the original word.
///
/// @family pack_srgb_rgba8
/// @variant type=vec4f
@must_use public fn pack_srgb_rgba8_vec4f(value: vec4f) -> u32 {
    // `pack4x8unorm` clamps each channel to [0, 1] and rounds to the nearest code.
    return pack4x8unorm(srgb_encode_vec4f(value));
}

/// Returns the linear-light colour stored in the sRGB-encoded RGBA8 word
/// `packed`, with alpha stored linearly.
///
/// Reads the layout that `pack_srgb_rgba8_vec4f` writes: red in bits 0 to 7,
/// green in bits 8 to 15, blue in bits 16 to 23, and alpha in bits 24 to 31.
///
/// Each 8-bit code is divided by 255. Red, green, and blue are then decoded
/// as `srgb_decode` does, within its error bounds; alpha is returned as it is.
/// Code `0` gives exactly `0`, and code `255` gives `1` up to that error.
///
/// @family unpack_srgb_rgba8
/// @variant type=vec4f
@must_use public fn unpack_srgb_rgba8_vec4f(packed: u32) -> vec4f {
    return srgb_decode_vec4f(unpack4x8unorm(packed));
}

/// Returns the linear-light `value` as an sRGB-encoded BGRA8 word, with alpha
/// stored linearly.
///
/// Blue occupies bits 0 to 7, green bits 8 to 15, red bits 16 to 23, and alpha
/// bits 24 to 31. This is the byte order of a `bgra8unorm` texel, so the word
/// can be copied to or from such a texture. `value` is still given in the
/// usual red, green, blue, alpha order. Use `unpack_srgb_bgra8_vec4f` to
/// convert the word back, and `pack_srgb_rgba8_vec4f` for `rgba8unorm`.
///
/// Every channel is clamped to [0, 1] before it is stored: negative values
/// give code `0` and values above `1` give code `255`. Unlike `srgb_encode`,
/// packing does not keep colours outside the usual display range.
///
/// Red, green, and blue are encoded as `srgb_encode` does and stored as 8-bit
/// codes. Each code is within `0.503` of 255 times the exact sRGB encoding of
/// the channel, clamped to [0, 1]. So it is the nearest code, except that an
/// encoding within `0.003` of a code from halfway between two codes may round
/// either way. Alpha is stored as the code nearest to 255 times its clamped
/// value.
///
/// Packing the result of `unpack_srgb_bgra8_vec4f` returns the original word.
///
/// @family pack_srgb_bgra8
/// @variant type=vec4f
@must_use public fn pack_srgb_bgra8_vec4f(value: vec4f) -> u32 {
    // Swap red and blue so that blue lands in the low byte.
    return pack4x8unorm(srgb_encode_vec4f(value).bgra);
}

/// Returns the linear-light colour stored in the sRGB-encoded BGRA8 word
/// `packed`, with alpha stored linearly.
///
/// Reads the layout that `pack_srgb_bgra8_vec4f` writes: blue in bits 0 to 7,
/// green in bits 8 to 15, red in bits 16 to 23, and alpha in bits 24 to 31.
/// The result is in the usual red, green, blue, alpha order.
///
/// Each 8-bit code is divided by 255. Red, green, and blue are then decoded
/// as `srgb_decode` does, within its error bounds; alpha is returned as it is.
/// Code `0` gives exactly `0`, and code `255` gives `1` up to that error.
///
/// @family unpack_srgb_bgra8
/// @variant type=vec4f
@must_use public fn unpack_srgb_bgra8_vec4f(packed: u32) -> vec4f {
    // The low byte holds blue; swap it back into the third component.
    return srgb_decode_vec4f(unpack4x8unorm(packed).bgra);
}
