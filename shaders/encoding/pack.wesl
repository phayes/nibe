// Generated from src/shaders/encoding/pack.wesl.j2. Do not edit.
//! Pack values into one `u32` word for two storage patterns: keeping the longest
//! of many vectors with `atomicMax`, and storing a value together with an earlier
//! value of the same quantity.
//!
//! ### Keeping the longest vector
//!
//! [`pack_magnitude_ordered`] stores a vector's length in the high field of the word
//! and its direction in the fields below, so a word with a longer stored length is
//! always the larger integer. Many invocations can then write vectors to one
//! `atomic<u32>` with `atomicMax`, and the location ends up holding a vector with
//! the greatest stored length. Lengths are clamped to `1.0`; divide by your largest
//! expected length first.
//!
//! The word `0u` means the zero vector, so storage cleared to `0u` is a valid
//! starting value. `atomicMax` returns the previous word and publishes nothing
//! else: if other data must accompany the winning vector, synchronize it
//! separately.
//!
//! This example lets every invocation push a cell in a field of pushes, keeping
//! the strongest:
//!
//! ```wesl
//! import nibe_gpu::encoding::pack::{
//!     pack_magnitude_ordered_vec2f, unpack_magnitude_ordered_vec2f,
//! };
//!
//! // Cleared to 0u before the pass: no push.
//! @group(0) @binding(0) var<storage, read_write> pushes: array<atomic<u32>>;
//!
//! // `push` has length at most 1.0. Uses 10 bits for the length and 16 for
//! // the direction.
//! fn add_push(cell: u32, push: vec2f) {
//!     atomicMax(&pushes[cell], pack_magnitude_ordered_vec2f(push, 10u, 16u));
//! }
//!
//! // In a later pass: the strongest push written to `cell`.
//! fn strongest_push(cell: u32) -> vec2f {
//!     return unpack_magnitude_ordered_vec2f(atomicLoad(&pushes[cell]), 10u, 16u);
//! }
//! ```
//!
//! ### Storing a value with its earlier value
//!
//! [`pack_delta_pair_unorm`] and [`pack_delta_pair_snorm`] store a normalized value
//! and a second, nearby value, such as the same quantity one frame earlier for
//! motion vectors. The second value is stored as a small signed number of
//! `step`s away from the first, which takes fewer bits than storing it in full.
//!
//! ```wesl
//! import nibe_gpu::encoding::pack::{pack_delta_pair_snorm_f32, unpack_delta_pair_snorm_f32};
//!
//! fn bend_round_trip(bend: f32, previous_bend: f32) -> vec2f {
//!     // A bend of 0.25 with an earlier bend of 0.2734375 is stored in 16 bits
//!     // as 0x3200u. It reads back as about vec2f(0.25012, 0.27356).
//!     let packed = pack_delta_pair_snorm_f32(bend, previous_bend, 12u, 4u, 1.0 / 128.0);
//!     return unpack_delta_pair_snorm_f32(packed, 12u, 4u, 1.0 / 128.0);
//! }
//! ```
//!
//! To store two independent values in one word, use
//! [`pack_unorm_vec2f`](nibe_gpu::encoding::quantize::pack_unorm_vec2f) or
//! [`pack_snorm_vec2f`](nibe_gpu::encoding::quantize::pack_snorm_vec2f) from
//! `nibe_gpu::encoding::quantize`.

import nibe_gpu::encoding::quantize::{dequantize_unorm_f32, quantize_unorm_f32};
import nibe_gpu::encoding::quantize::{dequantize_snorm_f32, quantize_snorm_f32};
import nibe_gpu::encoding::octahedral::{octahedral_pack, octahedral_unpack};

// Returns the code of `value`'s direction around the diamond `|x| + |y| = 1`,
// in `direction_bits` bits. Code 0 is +x; codes increase counterclockwise
// through +y (a quarter of the codes), -x (half) and -y (three quarters), and
// wrap back to 0. `value` must be nonzero.
fn diamond_code(value: vec2f, direction_bits: u32) -> u32 {
    // Position along the diamond in [0, 4]: upper half from +x, lower half
    // continuing from -x.
    let x = value.x / (abs(value.x) + abs(value.y));
    let position = select(3.0 + x, 1.0 - x, value.y >= 0.0);

    // Scale by a power of two, round, and wrap position 4 to code 0.
    let scaled = position * f32(1u << (direction_bits - 2u));
    return u32(round(scaled)) & ((1u << direction_bits) - 1u);
}

// Returns the unit direction for a `diamond_code` result.
fn diamond_direction(code: u32, direction_bits: u32) -> vec2f {
    let position = f32(code) / f32(1u << (direction_bits - 2u));
    let x = select(position - 3.0, 1.0 - position, position <= 2.0);
    let y = 1.0 - abs(x);
    return normalize(vec2f(x, select(-y, y, position <= 2.0)));
}

/// Returns a `u32` word holding `value`, whose unsigned integer order follows
/// the stored length of `value`.
///
/// - `magnitude_bits` is the width of the length field, in `1..=16`.
/// - `direction_bits` is the width of the direction field, in `2..=16`.
/// - Other widths give unspecified results. Pass the same widths to
///   [`unpack_magnitude_ordered_vec2f`].
///
/// The length is clamped to `1.0` and stored as
/// [`quantize_unorm`](nibe_gpu::encoding::quantize::quantize_unorm) does, with ties
/// rounding up. If one vector's stored length is greater than another's, its word
/// is greater too, so `atomicMax` keeps a vector with the greatest stored length.
/// Vectors with equal stored lengths differ only in the direction field, so the
/// one with the larger direction code wins. The word `atomicMax` leaves behind
/// therefore doesn't depend on the order of the writes.
///
/// Vectors whose length rounds to code `0`, including the zero vector, give `0u`.
///
/// The direction is stored at even steps around the diamond `|x| + |y| = 1`; it
/// is recovered within about `4 / 2^direction_bits` radians, 6.1e-5 at
/// `direction_bits = 16`. The direction field occupies bits `0` to
/// `direction_bits - 1`, the length field sits directly above it, and higher bits
/// are zero. For example, `vec2f(1.0, 0.0)` with 8 and 16 bits gives
/// `0x00FF0000u`.
///
/// @family pack_magnitude_ordered
/// @variant type=vec2f
@must_use
public fn pack_magnitude_ordered_vec2f(
    value: vec2f,
    magnitude_bits: u32,
    direction_bits: u32,
) -> u32 {
    let magnitude = quantize_unorm_f32(length(value), magnitude_bits);
    if magnitude == 0u {
        return 0u;
    }
    let direction = diamond_code(value, direction_bits);
    return insertBits(direction, magnitude, direction_bits, magnitude_bits);
}

/// Returns the vector stored in `packed` by [`pack_magnitude_ordered_vec2f`].
///
/// Pass the same `magnitude_bits` and `direction_bits` as when packing; other
/// widths give unspecified results. Bits above the two fields are ignored.
///
/// The length is decoded as
/// [`dequantize_unorm`](nibe_gpu::encoding::quantize::dequantize_unorm) does. A
/// length code of `0`, including the word `0u`, gives exactly `vec2f(0.0)`.
/// Otherwise the result has the stored length, up to rounding, in the stored
/// direction.
///
/// @family unpack_magnitude_ordered
/// @variant type=vec2f
@must_use
public fn unpack_magnitude_ordered_vec2f(
    packed: u32,
    magnitude_bits: u32,
    direction_bits: u32,
) -> vec2f {
    let magnitude = dequantize_unorm_f32(
            extractBits(packed, direction_bits, magnitude_bits),
            magnitude_bits,
        );
    let direction = diamond_direction(extractBits(packed, 0u, direction_bits), direction_bits);
    return magnitude * direction;
}

/// Returns a `u32` word holding `value`, whose unsigned integer order follows
/// the stored length of `value`.
///
/// - `magnitude_bits` is the width of the length field, in `1..=16`.
/// - `direction_bits` is the width of each of the two direction fields, in
///   `2..=16`, with `magnitude_bits + 2 * direction_bits` at most `32`.
/// - Other widths give unspecified results. Pass the same widths to
///   [`unpack_magnitude_ordered_vec3f`].
///
/// The length is clamped to `1.0` and stored as
/// [`quantize_unorm`](nibe_gpu::encoding::quantize::quantize_unorm) does, with ties
/// rounding up. If one vector's stored length is greater than another's, its word
/// is greater too, so `atomicMax` keeps a vector with the greatest stored length.
/// Vectors with equal stored lengths differ only in the direction field, so the
/// one with the larger direction code wins. The word `atomicMax` leaves behind
/// therefore doesn't depend on the order of the writes.
///
/// Vectors whose length rounds to code `0`, including the zero vector, give `0u`.
///
/// The direction is stored as
/// [`nibe_gpu::encoding::octahedral::octahedral_pack`](nibe_gpu::encoding::octahedral::octahedral_pack)
/// stores it, in bits `0` to `2 * direction_bits - 1`, with its accuracy. The
/// length field sits directly above, and higher bits are zero. For example,
/// `vec3f(0.0, 0.0, 1.0)` with 8 and 12 bits gives `0xFF000000u`.
///
/// Known issue: on Metal through wgpu, fast math can change the stored direction
/// when two candidate codes decode to nearly equally accurate directions. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family pack_magnitude_ordered
/// @variant type=vec3f
@must_use
public fn pack_magnitude_ordered_vec3f(
    value: vec3f,
    magnitude_bits: u32,
    direction_bits: u32,
) -> u32 {
    let magnitude = quantize_unorm_f32(length(value), magnitude_bits);
    if magnitude == 0u {
        return 0u;
    }
    let direction = octahedral_pack(value, direction_bits);
    return insertBits(direction, magnitude, 2u * direction_bits, magnitude_bits);
}

/// Returns the vector stored in `packed` by [`pack_magnitude_ordered_vec3f`].
///
/// Pass the same `magnitude_bits` and `direction_bits` as when packing; other
/// widths give unspecified results. Bits above the three fields are ignored.
///
/// The length is decoded as
/// [`dequantize_unorm`](nibe_gpu::encoding::quantize::dequantize_unorm) does, and
/// the direction as
/// [`octahedral_unpack`](nibe_gpu::encoding::octahedral::octahedral_unpack) does.
/// A length code of `0`, including the word `0u`, gives exactly `vec3f(0.0)`.
/// Otherwise the result has the stored length, up to rounding, in the stored
/// direction.
///
/// @family unpack_magnitude_ordered
/// @variant type=vec3f
@must_use
public fn unpack_magnitude_ordered_vec3f(
    packed: u32,
    magnitude_bits: u32,
    direction_bits: u32,
) -> vec3f {
    let magnitude = dequantize_unorm_f32(
            extractBits(packed, 2u * direction_bits, magnitude_bits),
            magnitude_bits,
        );
    return magnitude * octahedral_unpack(packed, direction_bits);
}

/// Returns `value` and a nearby `previous` value packed into the low bits of one
/// `u32`, with `previous` stored as a signed number of `step`s from `value`.
///
/// - `value_bits` is the width of `value`'s code, in `1..=16`.
/// - `delta_bits` is the width of the step count, in `2..=16`.
/// - `step` is the size of one step, in the same units as `value`; it must be
///   positive.
/// - Other widths give unspecified results. Pass the same widths and `step` to
///   [`unpack_delta_pair_unorm_f32`].
///
/// `value` is stored as
/// [`quantize_unorm`](nibe_gpu::encoding::quantize::quantize_unorm)
/// stores it, including clamping to [0, 1].
///
/// `previous` is clamped to [0, 1] and stored as the nearest whole number of
/// `step`s from the decoded value, so its error doesn't
/// add to the value's. A near-tie may round either way. Counts beyond the field's
/// range, `-2^(delta_bits - 1)` to `2^(delta_bits - 1) - 1`, saturate at its ends.
///
/// The value's code occupies bits `0` to `value_bits - 1`; the step count sits
/// directly above it as a `delta_bits`-bit two's complement field, and higher
/// bits are zero. The word fits in the low `value_bits + delta_bits` bits, so two
/// 16-bit pairs can share one `u32`.
///
/// @family pack_delta_pair_unorm
/// @variant type=f32
@must_use
public fn pack_delta_pair_unorm_f32(
    value: f32,
    previous: f32,
    value_bits: u32,
    delta_bits: u32,
    step: f32,
) -> u32 {
    // Quantize `value` and decode it again, as the unpacking side will.
    let code = quantize_unorm_f32(value, value_bits);
    let decoded = dequantize_unorm_f32(code, value_bits);

    // Count steps from the decoded value, saturating at the field's range.
    let limit = f32(1u << (delta_bits - 1u));
    let steps = clamp(round((clamp(previous, 0.0, 1.0) - decoded) / step), -limit, limit - 1.0);
    return insertBits(
            bitcast<u32>(code) & ((1u << value_bits) - 1u),
            bitcast<u32>(i32(steps)),
            value_bits,
            delta_bits,
        );
}

/// Returns `vec2f(value, previous)` from a word packed by
/// [`pack_delta_pair_unorm_f32`].
///
/// Pass the same `value_bits`, `delta_bits` and `step` as when packing; other
/// arguments give unspecified results. Bits above the two fields are ignored.
///
/// `value` is decoded as
/// [`dequantize_unorm`](nibe_gpu::encoding::quantize::dequantize_unorm)
/// does. `previous` is the decoded value plus the stored number of steps, clamped
/// to [0, 1]. Unless the step count saturated, it is within about half a
/// step of the `previous` that was packed, after clamping.
///
/// The value's code occupies bits `0` to `value_bits - 1`; the step count sits
/// directly above it as a `delta_bits`-bit two's complement field, and higher
/// bits are zero. The word fits in the low `value_bits + delta_bits` bits, so two
/// 16-bit pairs can share one `u32`.
///
/// @family unpack_delta_pair_unorm
/// @variant type=f32
@must_use
public fn unpack_delta_pair_unorm_f32(
    packed: u32,
    value_bits: u32,
    delta_bits: u32,
    step: f32,
) -> vec2f {
    let code = extractBits(packed, 0u, value_bits);

    let value = dequantize_unorm_f32(code, value_bits);
    let steps = extractBits(bitcast<i32>(packed), value_bits, delta_bits);
    return vec2f(value, clamp(value + f32(steps) * step, 0.0, 1.0));
}

/// Returns `value` and a nearby `previous` value packed into the low bits of one
/// `u32`, with `previous` stored as a signed number of `step`s from `value`.
///
/// - `value_bits` is the width of `value`'s code, in `2..=16`.
/// - `delta_bits` is the width of the step count, in `2..=16`.
/// - `step` is the size of one step, in the same units as `value`; it must be
///   positive.
/// - Other widths give unspecified results. Pass the same widths and `step` to
///   [`unpack_delta_pair_snorm_f32`].
///
/// `value` is stored as
/// [`quantize_snorm`](nibe_gpu::encoding::quantize::quantize_snorm)
/// stores it, including clamping to [-1, 1].
///
/// `previous` is clamped to [-1, 1] and stored as the nearest whole number of
/// `step`s from the decoded value, so its error doesn't
/// add to the value's. A near-tie may round either way. Counts beyond the field's
/// range, `-2^(delta_bits - 1)` to `2^(delta_bits - 1) - 1`, saturate at its ends.
///
/// The value's code occupies bits `0` to `value_bits - 1`; the step count sits
/// directly above it as a `delta_bits`-bit two's complement field, and higher
/// bits are zero. The word fits in the low `value_bits + delta_bits` bits, so two
/// 16-bit pairs can share one `u32`.
///
/// @family pack_delta_pair_snorm
/// @variant type=f32
@must_use
public fn pack_delta_pair_snorm_f32(
    value: f32,
    previous: f32,
    value_bits: u32,
    delta_bits: u32,
    step: f32,
) -> u32 {
    // Quantize `value` and decode it again, as the unpacking side will.
    let code = quantize_snorm_f32(value, value_bits);
    let decoded = dequantize_snorm_f32(code, value_bits);

    // Count steps from the decoded value, saturating at the field's range.
    let limit = f32(1u << (delta_bits - 1u));
    let steps = clamp(round((clamp(previous, -1.0, 1.0) - decoded) / step), -limit, limit - 1.0);
    return insertBits(
            bitcast<u32>(code) & ((1u << value_bits) - 1u),
            bitcast<u32>(i32(steps)),
            value_bits,
            delta_bits,
        );
}

/// Returns `vec2f(value, previous)` from a word packed by
/// [`pack_delta_pair_snorm_f32`].
///
/// Pass the same `value_bits`, `delta_bits` and `step` as when packing; other
/// arguments give unspecified results. Bits above the two fields are ignored.
///
/// `value` is decoded as
/// [`dequantize_snorm`](nibe_gpu::encoding::quantize::dequantize_snorm)
/// does. `previous` is the decoded value plus the stored number of steps, clamped
/// to [-1, 1]. Unless the step count saturated, it is within about half a
/// step of the `previous` that was packed, after clamping.
///
/// The value's code occupies bits `0` to `value_bits - 1`; the step count sits
/// directly above it as a `delta_bits`-bit two's complement field, and higher
/// bits are zero. The word fits in the low `value_bits + delta_bits` bits, so two
/// 16-bit pairs can share one `u32`.
///
/// @family unpack_delta_pair_snorm
/// @variant type=f32
@must_use
public fn unpack_delta_pair_snorm_f32(
    packed: u32,
    value_bits: u32,
    delta_bits: u32,
    step: f32,
) -> vec2f {
    let code = extractBits(bitcast<i32>(packed), 0u, value_bits);

    let value = dequantize_snorm_f32(code, value_bits);
    let steps = extractBits(bitcast<i32>(packed), value_bits, delta_bits);
    return vec2f(value, clamp(value + f32(steps) * step, -1.0, 1.0));
}
