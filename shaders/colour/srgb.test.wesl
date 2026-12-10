// Generated from src/shaders/colour/srgb.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::transfer::{
    srgb_decode_f32,
    srgb_decode_vec3f,
    srgb_decode_vec4f,
    srgb_encode_f32,
    srgb_encode_vec3f,
    srgb_encode_vec4f
};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Compare sRGB conversions with reference values calculated at 50-digit
// precision. The accepted ranges allow the documented error:
// - Encoding: absolute error of 1e-5 for inputs in [-1, 1], and relative
//   error of 1e-4 outside that range.
// - Decoding: relative error of 1e-5 for inputs in [-1, 1], and relative
//   error of 1e-4 outside that range.
// Each reference uses the input literal rounded to f32, matching the value
// passed to the function. Range endpoints round outward to f32 so they allow
// the full error bound. Integer comparisons prevent fast math from merging
// the range check into the calculation under test.
//
// A gamma-2.2 power curve approximates sRGB with measurable error. These
// checks catch that substitution: mid-tone results differ by more than 3e-3,
// and near-black results also fall outside the accepted ranges.

@expects(vec4<bool>(true))
fn test_srgb_encode_unit_range_f32() -> vec4<bool> {
    return vec4(
            // A mid-tone should encode to about 0.470214035.
            within(srgb_encode_f32(0.1875), 0.47020402550697327, 0.4702240526676178),
            // Half the light intensity encodes to about 0.735356983; gamma 2.2 gives 0.7297.
            within(srgb_encode_f32(0.5), 0.7353469729423523, 0.7353670001029968),
            within(srgb_encode_f32(1.0), 0.9999899864196777, 1.0000100135803223),
            srgb_encode_f32(0.0) == 0.0,
        );
}

@expects(vec4<bool>(true))
fn test_srgb_encode_threshold_f32() -> vec4<bool> {
    // Check both sides of the switch at 0.0031308 between the linear and
    // power parts of the curve. Choosing the wrong part changes the result
    // by more than 2e-4 here. A threshold outside (0.0025, 0.0035) therefore
    // fails a check. Also check the near-black value 2^-10 and the value
    // 2^-8, which is still below the threshold used for decoding.
    return vec4(
            // Below the switch, expect 12.92 * 0.0025 = 0.0323; the power part gives 0.03191.
            within(srgb_encode_f32(0.0025), 0.03228999674320221, 0.03231000155210495),
            // Above the switch, expect about 0.0449879084; the linear part gives 0.04522.
            within(srgb_encode_f32(0.0035), 0.044977907091379166, 0.044997911900281906),
            // Near black, expect 12.92 * 2^-10 = 0.0126171875; gamma 2.2 gives 0.0428.
            within(srgb_encode_f32(0.0009765625), 0.012607187032699585, 0.012627188116312027),
            // This value needs the power part: about 0.0496692569.
            within(srgb_encode_f32(0.00390625), 0.049659255892038345, 0.04967925697565079),
        );
}

@expects(vec4<bool>(true))
fn test_srgb_encode_negative_f32() -> vec4<bool> {
    // Extended sRGB mirrors the positive curve: expect sign(x) * f(abs(x)).
    return vec4(
            within(srgb_encode_f32(-0.5), -0.7353670001029968, -0.7353469729423523),
            within(srgb_encode_f32(-0.0009765625), -0.012627188116312027, -0.012607187032699585),
            within(srgb_encode_f32(-2.0), -1.353391408920288, -1.3531206846237183),
            within(srgb_encode_f32(-0.0035), -0.044997911900281906, -0.044977907091379166),
        );
}

@expects(true)
fn test_srgb_encode_above_one_f32() -> bool {
    // Preserve values above 1: an input of 2 encodes to about 1.353256046.
    return within(srgb_encode_f32(2.0), 1.3531206846237183, 1.353391408920288);
}

@expects(vec4<bool>(true))
fn test_srgb_decode_unit_range_f32() -> vec4<bool> {
    return vec4(
            // A mid-tone should decode to about 0.0508760882; gamma 2.2 gives 0.0474.
            within(srgb_decode_f32(0.25), 0.050875578075647354, 0.05087659880518913),
            // Encoded 0.5 represents about 0.214041140 in linear light; gamma 2.2 gives 0.2176.
            within(srgb_decode_f32(0.5), 0.21403899788856506, 0.2140432894229889),
            within(srgb_decode_f32(1.0), 0.9999899864196777, 1.0000100135803223),
            srgb_decode_f32(0.0) == 0.0,
        );
}

@expects(vec3<bool>(true))
fn test_srgb_decode_threshold_f32() -> vec3<bool> {
    // Check both sides of the switch at 0.04045. Choosing the wrong part of
    // the curve changes the result by more than 0.3% here, so a threshold
    // outside (0.035, 0.045) fails a check.
    return vec3(
            // Below the switch, expect 0.035 / 12.92 = 0.00270897834;
            // the power part would give 0.0027188.
            within(srgb_decode_f32(0.035), 0.0027089512441307306, 0.002709005493670702),
            // Above the switch, expect about 0.00350101616; the linear part gives 0.0034830.
            within(srgb_decode_f32(0.045), 0.0035009810235351324, 0.003501051338389516),
            // The linear part gives (5/128) / 12.92 = 0.00302341331; gamma 2.2 gives 0.0008.
            within(srgb_decode_f32(0.0390625), 0.0030233829747885466, 0.0030234437435865402),
        );
}

@expects(vec4<bool>(true))
fn test_srgb_decode_negative_f32() -> vec4<bool> {
    // Extended sRGB mirrors the positive curve: expect sign(x) * f(abs(x)).
    return vec4(
            within(srgb_decode_f32(-0.5), -0.2140432894229889, -0.21403899788856506),
            within(srgb_decode_f32(-0.0390625), -0.0030234437435865402, -0.0030233829747885466),
            within(srgb_decode_f32(-2.0), -4.954341411590576, -4.953350067138672),
            within(srgb_decode_f32(-0.045), -0.003501051338389516, -0.0035009810235351324),
        );
}

@expects(vec2<bool>(true))
fn test_srgb_decode_above_one_f32() -> vec2<bool> {
    return vec2(
            // Preserve values above 1: an input of 2 decodes to about 4.95384575.
            within(srgb_decode_f32(2.0), 4.953350067138672, 4.954341411590576),
            // Check near the input limit of 1e16: 2^53 is just below it and
            // should decode to about 1.71873747e38.
            within(
                srgb_decode_f32(9007199254740992.0),
                1.7185654797028847e+38,
                1.7189094693697626e+38,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_srgb_encode_components_vec3f() -> vec3<bool> {
    // Mix a negative mid-tone with values on both sides of the switch.
    // Each channel must use its own sign and the correct part of the curve.
    let encoded = srgb_encode_vec3f(vec3f(-0.5, 0.0025, 0.0035));
    return vec3(
            within(encoded.x, -0.7353670001029968, -0.7353469729423523),
            within(encoded.y, 0.03228999674320221, 0.03231000155210495),
            within(encoded.z, 0.044977907091379166, 0.044997911900281906),
        );
}

@expects(vec3<bool>(true))
fn test_srgb_decode_components_vec3f() -> vec3<bool> {
    // Mix a negative mid-tone with values on both sides of the switch.
    // Each channel must use its own sign and the correct part of the curve.
    let decoded = srgb_decode_vec3f(vec3f(-0.5, 0.035, 0.045));
    return vec3(
            within(decoded.x, -0.2140432894229889, -0.21403899788856506),
            within(decoded.y, 0.0027089512441307306, 0.002709005493670702),
            within(decoded.z, 0.0035009810235351324, 0.003501051338389516),
        );
}

@expects(vec4<bool>(true))
fn test_srgb_encode_components_vec4f() -> vec4<bool> {
    // Convert red, green, and blue as in the vec3f test. Alpha 0.5 would
    // encode to about 0.7354, so it must come back exactly as 0.5.
    let encoded = srgb_encode_vec4f(vec4f(-0.5, 0.0025, 0.0035, 0.5));
    return vec4(
            within(encoded.x, -0.7353670001029968, -0.7353469729423523),
            within(encoded.y, 0.03228999674320221, 0.03231000155210495),
            within(encoded.z, 0.044977907091379166, 0.044997911900281906),
            encoded.w == 0.5,
        );
}

@expects(vec4<bool>(true))
fn test_srgb_decode_components_vec4f() -> vec4<bool> {
    // Convert red, green, and blue as in the vec3f test. Alpha 0.5 would
    // decode to about 0.2140, so it must come back exactly as 0.5.
    let decoded = srgb_decode_vec4f(vec4f(-0.5, 0.035, 0.045, 0.5));
    return vec4(
            within(decoded.x, -0.2140432894229889, -0.21403899788856506),
            within(decoded.y, 0.0027089512441307306, 0.002709005493670702),
            within(decoded.z, 0.0035009810235351324, 0.003501051338389516),
            decoded.w == 0.5,
        );
}

@expects(vec2<bool>(true))
fn test_srgb_alpha_outside_unit_range_vec4f() -> vec2<bool> {
    // Alpha passes through unchanged even outside [0, 1]; converting it
    // would give about 1.3533 and -4.9538 here.
    return vec2(
            srgb_encode_vec4f(vec4f(0.25, 0.5, 0.75, 2.0)).w == 2.0,
            srgb_decode_vec4f(vec4f(0.25, 0.5, 0.75, -2.0)).w == -2.0,
        );
}

// Sweep every 8-bit code, `code / 255`, and count the codes that break each
// property. Read each code both as a stored sRGB value and as a linear value.
//
// - Order: decoding and encoding the codes in turn must give strictly
//   increasing results.
// - Round trips: converting a code and converting it back must return within
//   the error that the documented bounds allow.
// - Codes: the round-trip result, rounded to 8 bits, must give the same code.
//   The bounds above are far below half an 8-bit step (about 2e-3), so this
//   follows from the round trips; it is counted separately so a failure shows
//   whether stored 8-bit values change.
//
// The result counts, in order: decode order, decode-then-encode round trip,
// decode-then-encode code, encode order, encode-then-decode round trip, and
// encode-then-decode code failures.
//
// The round-trip bounds follow from the documented accuracy:
// - Decode, then encode: decoding adds relative error 1e-5, and encoding
//   scales it by at most 0.44 (the largest value of y * encode'(y) for y in
//   [0, 1]). Encoding adds absolute error 1e-5. Total: 1.44e-5, so allow
//   1.5e-5. A decoded value slightly above 1 falls under the relative 1e-4
//   bound for encoding, so allow 1.1e-4 there.
// - Encode, then decode: encoding adds absolute error 1e-5, and decoding
//   scales it by at most 2.28 (its largest slope on [0, 1]). Decoding adds
//   relative error 1e-5. Total: 3.28e-5, so allow 3.3e-5. An encoded value
//   slightly above 1 falls under the relative 1e-4 bound for decoding, so
//   allow 1.3e-4 there.
@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_srgb_8bit_codes_order_and_round_trip_f32() -> array<u32, 6> {
    var decode_order_failures = 0u;
    var decode_round_trip_failures = 0u;
    var decode_code_failures = 0u;
    var encode_order_failures = 0u;
    var encode_round_trip_failures = 0u;
    var encode_code_failures = 0u;
    var previous_decoded = -1.0;
    var previous_encoded = -1.0;
    for(var code = 0u; code < 256u; code++) {
        let value = f32(code) / 255.0;

        // Read the code as a stored sRGB value.
        let decoded = srgb_decode_f32(value);
        if decoded <= previous_decoded {
            decode_order_failures++;
        }
        previous_decoded = decoded;
        let decode_round_trip = srgb_encode_f32(decoded);
        let decode_tolerance = select(1.5e-5, 1.1e-4, decoded > 1.0);
        if !(abs(decode_round_trip - value) <= decode_tolerance) {
            decode_round_trip_failures++;
        }
        if u32(round(decode_round_trip * 255.0)) != code {
            decode_code_failures++;
        }

        // Read the code as a linear value.
        let encoded = srgb_encode_f32(value);
        if encoded <= previous_encoded {
            encode_order_failures++;
        }
        previous_encoded = encoded;
        let encode_round_trip = srgb_decode_f32(encoded);
        let encode_tolerance = select(3.3e-5, 1.3e-4, encoded > 1.0);
        if !(abs(encode_round_trip - value) <= encode_tolerance) {
            encode_round_trip_failures++;
        }
        if u32(round(encode_round_trip * 255.0)) != code {
            encode_code_failures++;
        }
    }
    return array<u32, 6>(
            decode_order_failures,
            decode_round_trip_failures,
            decode_code_failures,
            encode_order_failures,
            encode_round_trip_failures,
            encode_code_failures,
        );
}

// Step through the 512 f32 values on each side of each point where a curve
// switches from its linear part to its power part: linear 0.0031308 for
// encoding and encoded 0.04045 for decoding. Each result must be at least the
// one before it, so the switch never makes the curve step down.
//
// The result holds, in order: the number of encode decreases, the number of
// decode decreases, and the bits of the first input whose result is below
// the previous one for encode and for decode (0 when there is none).
@expects(vec4u(0u))
fn test_srgb_order_across_curve_joins_f32() -> vec4u {
    var encode_decreases = 0u;
    var decode_decreases = 0u;
    var first_encode_decrease = 0u;
    var first_decode_decrease = 0u;

    // Encode near linear 0.0031308.
    let encode_start = bitcast<u32>(0.0031308) - 512u;
    var previous_encoded = srgb_encode_f32(bitcast<f32>(encode_start));
    for(var step = 1u; step <= 1024u; step++) {
        let bits = encode_start + step;
        let encoded = srgb_encode_f32(bitcast<f32>(bits));
        if encoded < previous_encoded {
            if encode_decreases == 0u {
                first_encode_decrease = bits;
            }
            encode_decreases++;
        }
        previous_encoded = encoded;
    }

    // Decode near encoded 0.04045.
    let decode_start = bitcast<u32>(0.04045) - 512u;
    var previous_decoded = srgb_decode_f32(bitcast<f32>(decode_start));
    for(var step = 1u; step <= 1024u; step++) {
        let bits = decode_start + step;
        let decoded = srgb_decode_f32(bitcast<f32>(bits));
        if decoded < previous_decoded {
            if decode_decreases == 0u {
                first_decode_decrease = bits;
            }
            decode_decreases++;
        }
        previous_decoded = decoded;
    }
    return vec4u(encode_decreases, decode_decreases, first_encode_decrease, first_decode_decrease);
}

// Round-trip powers of two from 2 to 2^13 and their negatives, where the
// documented error bound is relative 1e-4 at every step. Also check that
// negating an input negates the result exactly, for powers of two from 2^-12,
// in the linear part of both curves, up to 2^13.
//
// The round-trip bounds follow from the documented accuracy:
// - Decode, then encode: decoding adds relative error 1e-4, and encoding
//   scales relative error by at most 0.43 here (y * encode'(y) / encode(y)
//   for y of at least 4.95, the decoded value of 2). Encoding adds relative
//   error 1e-4. Total: 1.43e-4, so allow 1.5e-4.
// - Encode, then decode: encoding adds relative error 1e-4, and decoding
//   scales relative error by at most 2.4. Decoding adds relative error 1e-4.
//   Total: 3.4e-4, so allow 3.5e-4.
//
// The result counts, in order: decode-then-encode round-trip, encode-then-
// decode round-trip, encode sign, and decode sign failures.
@expects(vec4u(0u))
fn test_srgb_extended_range_round_trip_and_sign_f32() -> vec4u {
    var decode_round_trip_failures = 0u;
    var encode_round_trip_failures = 0u;
    var encode_sign_failures = 0u;
    var decode_sign_failures = 0u;
    for(var exponent = -12; exponent <= 13; exponent++) {
        let magnitude = ldexp(1.0, exponent);
        for(var side = 0u; side < 2u; side++) {
            let value = select(magnitude, -magnitude, side == 1u);

            // Negating the input must negate the result exactly.
            if srgb_encode_f32(-value) != -srgb_encode_f32(value) {
                encode_sign_failures++;
            }
            if srgb_decode_f32(-value) != -srgb_decode_f32(value) {
                decode_sign_failures++;
            }

            // Round trips use the relative bound, which applies above 1.
            if exponent >= 1 {
                let decode_round_trip = srgb_encode_f32(srgb_decode_f32(value));
                if !(abs(decode_round_trip - value) <= 1.5e-4 * magnitude) {
                    decode_round_trip_failures++;
                }
                let encode_round_trip = srgb_decode_f32(srgb_encode_f32(value));
                if !(abs(encode_round_trip - value) <= 3.5e-4 * magnitude) {
                    encode_round_trip_failures++;
                }
            }
        }
    }
    return vec4u(
            decode_round_trip_failures,
            encode_round_trip_failures,
            encode_sign_failures,
            decode_sign_failures,
        );
}
