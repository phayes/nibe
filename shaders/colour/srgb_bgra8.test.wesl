// Generated from src/shaders/colour/srgb_bgra8.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::transfer::{pack_srgb_bgra8_vec4f, unpack_srgb_bgra8_vec4f};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Expected codes and values were calculated at 50-digit precision from the
// sRGB curves. Inputs are chosen so that 255 times each exact encoding lies at
// least 0.04 of a code from halfway between two codes, far more than the
// documented 1e-5 encoding error allows for. The tests that check literal
// words or codes give red and blue different codes, so storing red in the low
// byte changes their result.

@expects(0x995908e7u)
fn test_pack_srgb_bgra8_channels_vec4f() -> u32 {
    // Each channel gets a different code, so swapped channels or a different
    // byte order change the word. Expected codes, low byte first:
    // - Blue 0.8 encodes to 0.906332 and code 231 (0xe7); linear packing gives 204.
    // - Green 0.0025, in the linear part of the curve, encodes to 0.0323 and
    //   code 8 (0x08); linear packing gives 1.
    // - Red 0.1 encodes to 0.349190 and code 89 (0x59); linear packing gives 26.
    // - Alpha 0.6 stays linear: code 153 (0x99). Encoding it would give 203.
    return pack_srgb_bgra8_vec4f(vec4f(0.1, 0.0025, 0.8, 0.6));
}

@expects(vec2u(0x0000ffffu, 0xffff0000u))
fn test_pack_srgb_bgra8_clamps_vec4f() -> vec2u {
    // Negative values give code 0 and values above 1 give code 255, in every
    // channel including alpha. Exactly 0 and 1 give the end codes too.
    // - First word: red 0, green 255, blue 255, alpha 0.
    // - Second word: red 255, green 0, blue 0, alpha 255.
    return vec2u(
            pack_srgb_bgra8_vec4f(vec4f(-0.5, 2.0, 1.0, -0.25)),
            pack_srgb_bgra8_vec4f(vec4f(2.0, -1.0, 0.0, 1.5)),
        );
}

@expects(vec4u(3u, 4u, 100u, 101u))
fn test_pack_srgb_bgra8_rounds_to_nearest_vec4f() -> vec4u {
    // Each input encodes to 0.1 of a code below or above halfway between two
    // codes: 3.4 and 3.6 in the linear part of the curve, and 100.4 and 100.6
    // in the power part. Red takes the lower input and blue the higher one.
    // Incorrectly rounding down returns 3 and 100 for both.
    let low = pack_srgb_bgra8_vec4f(vec4f(0.0010319917928427458, 0.0, 0.00109269714448601, 0.0));
    let high = pack_srgb_bgra8_vec4f(vec4f(0.12851324677467346, 0.0, 0.129052996635437, 0.0));
    return vec4u(
            extractBits(low, 16u, 8u),
            extractBits(low, 0u, 8u),
            extractBits(high, 16u, 8u),
            extractBits(high, 0u, 8u),
        );
}

@expects(vec4<bool>(true))
fn test_unpack_srgb_bgra8_channels_vec4f() -> vec4<bool> {
    // Codes, low byte first: 0xe0 (blue), 0x10 (green), 0x80 (red) and 0x40
    // (alpha). The accepted ranges allow the documented relative decoding
    // error of 1e-5.
    // - Red 128 decodes to about 0.215861; reading it linearly gives 0.502.
    // - Green 16 decodes to about 0.00518152; reading it linearly gives 0.0627.
    // - Blue 224 decodes to about 0.745404.
    // - Alpha 64 stays linear: 64 / 255 = 0.250980. Decoding it would give 0.0513.
    let colour = unpack_srgb_bgra8_vec4f(0x408010e0u);
    return vec4(
            within(colour.x, 0.2158583402633667, 0.21586266160011292),
            within(colour.y, 0.005181464832276106, 0.0051815686747431755),
            within(colour.z, 0.7453967332839966, 0.7454116344451904),
            within(colour.w, 0.25097939372062683, 0.25098139047622681),
        );
}

@expects(vec4<bool>(true))
fn test_unpack_srgb_bgra8_linear_part_vec4f() -> vec4<bool> {
    // Red code 5 (bits 16 to 23) and green code 10 are 0.0196 and 0.0392 when
    // divided by 255, at or below the 0.04045 switch, so they decode by the
    // linear part of the curve: 5 / 255 / 12.92 = 0.00151763 and
    // 10 / 255 / 12.92 = 0.00303527. The power part would give about 0.00173
    // and 0.00303452, both outside the accepted ranges, and gamma 2.2 about
    // 0.00018 and 0.00080. The accepted ranges allow the relative decoding
    // error of 1e-5.
    let colour = unpack_srgb_bgra8_vec4f(0x00050a00u);
    return vec4(
            within(colour.x, 0.0015176197048276663, 0.0015176500892266631),
            within(colour.y, 0.0030352394096553326, 0.0030353001784533262),
            colour.z == 0.0,
            colour.w == 0.0,
        );
}

@expects(vec4<bool>(true))
fn test_unpack_srgb_bgra8_end_codes_vec4f() -> vec4<bool> {
    // Code 0 gives exactly 0 and code 255 gives 1, within the decoding error
    // for colour channels. The last word sets only red (bits 16 to 23) and
    // alpha.
    let low = unpack_srgb_bgra8_vec4f(0x00000000u);
    let high = unpack_srgb_bgra8_vec4f(0xffffffffu);
    let red = unpack_srgb_bgra8_vec4f(0xffff0000u);
    return vec4(
            all(low == vec4f(0.0)),
            within(high.x, 0.99999, 1.00001) && within(high.y, 0.99999, 1.00001)
            && within(high.z, 0.99999, 1.00001),
            high.w == 1.0,
            within(red.x, 0.99999, 1.00001) && red.y == 0.0 && red.z == 0.0 && red.w == 1.0,
        );
}

// Unpack and repack words that cover every code in every channel, and count
// the words that come back changed. This checks that packing and unpacking
// agree; the other tests check the byte layout itself. Each channel uses a
// different code in each word, so a channel mix-up in only one of the two
// functions changes the word.
@expects(0u)
fn test_srgb_bgra8_round_trip_every_code_vec4f() -> u32 {
    var failures = 0u;
    for(var code = 0u; code < 256u; code++) {
        let blue = code;
        let green = 255u - code;
        let red = (code * 37u + 11u) & 0xffu;
        let alpha = (code * 101u + 7u) & 0xffu;
        let word = blue | (green << 8u) | (red << 16u) | (alpha << 24u);
        if pack_srgb_bgra8_vec4f(unpack_srgb_bgra8_vec4f(word)) != word {
            failures++;
        }
    }
    return failures;
}

// For every code k from 0 to 254, pack linear inputs whose exact encodings are
// a quarter of a code below and above halfway between k and k + 1, and count
// the channels that don't get the nearest code.
//
// The inputs are computed when the test is rendered, by the template, from
// the sRGB decoding formula in double precision, then rounded to f32. No
// library function produces them, so a fault in the encoding, the rounding,
// or the channel layout makes the test fail. Rounding to f32 moves an encoding
// by less than 1e-4 of a code, and the documented packing error leaves the
// code at most 0.503 from the exact encoding, so the quarter-code margin is
// ample.
//
// Each pack also stores alpha a quarter of a code below or above halfway, in
// linear terms. Red always gets the opposite input to blue, so storing red in
// the low byte gives the wrong code there.
@expects(0u)
fn test_pack_srgb_bgra8_rounds_every_code_vec4f() -> u32 {
    // Entry k decodes the encoding (k + 0.25) / 255 or (k + 0.75) / 255.
    var below = array<f32, 255>(
            0.00007588175,
            0.00037940874,
            0.0006829357,
            0.0009864627,
            0.0012899897,
            0.0015935167,
            0.0018970437,
            0.0022005707,
            0.0025040975,
            0.0028076246,
            0.0031111515,
            0.0034273341,
            0.003761839,
            0.0041146516,
            0.004486048,
            0.004876298,
            0.005285665,
            0.0057144077,
            0.00616278,
            0.0066310302,
            0.0071194028,
            0.0076281377,
            0.008157469,
            0.008707631,
            0.00927885,
            0.00987135,
            0.010485351,
            0.011121072,
            0.011778726,
            0.012458526,
            0.013160677,
            0.013885386,
            0.014632856,
            0.015403285,
            0.016196871,
            0.01701381,
            0.017854292,
            0.018718509,
            0.019606648,
            0.020518895,
            0.021455431,
            0.02241644,
            0.023402102,
            0.024412593,
            0.025448088,
            0.02650876,
            0.027594784,
            0.028706327,
            0.02984356,
            0.03100665,
            0.032195758,
            0.033411056,
            0.034652695,
            0.035920847,
            0.037215665,
            0.038537305,
            0.03988593,
            0.041261688,
            0.04266474,
            0.044095233,
            0.045553323,
            0.047039155,
            0.04855288,
            0.050094645,
            0.0516646,
            0.053262882,
            0.054889645,
            0.056545027,
            0.05822917,
            0.059942216,
            0.061684307,
            0.06345558,
            0.06525617,
            0.06708622,
            0.06894586,
            0.07083523,
            0.072754465,
            0.07470369,
            0.07668305,
            0.07869267,
            0.08073268,
            0.082803205,
            0.08490439,
            0.08703634,
            0.08919921,
            0.0913931,
            0.093618155,
            0.09587449,
            0.098162234,
            0.10048151,
            0.10283244,
            0.10521515,
            0.10762975,
            0.110076375,
            0.11255514,
            0.11506616,
            0.11760956,
            0.12018546,
            0.122793965,
            0.1254352,
            0.12810929,
            0.13081634,
            0.13355646,
            0.13632977,
            0.1391364,
            0.14197645,
            0.14485002,
            0.14775723,
            0.1506982,
            0.15367304,
            0.15668187,
            0.15972476,
            0.16280186,
            0.16591327,
            0.16905908,
            0.17223942,
            0.1754544,
            0.1787041,
            0.18198866,
            0.18530816,
            0.18866271,
            0.19205241,
            0.19547738,
            0.19893773,
            0.20243354,
            0.20596492,
            0.209532,
            0.21313483,
            0.21677355,
            0.22044826,
            0.22415905,
            0.22790602,
            0.23168927,
            0.2355089,
            0.23936503,
            0.24325773,
            0.24718712,
            0.2511533,
            0.2551563,
            0.25919634,
            0.26327342,
            0.26738766,
            0.27153918,
            0.27572805,
            0.27995437,
            0.28421822,
            0.28851974,
            0.29285902,
            0.29723608,
            0.30165112,
            0.30610415,
            0.31059527,
            0.31512463,
            0.31969228,
            0.32429832,
            0.32894284,
            0.33362594,
            0.33834767,
            0.34310818,
            0.34790754,
            0.35274583,
            0.35762313,
            0.36253956,
            0.36749518,
            0.3724901,
            0.3775244,
            0.38259816,
            0.38771147,
            0.39286444,
            0.39805713,
            0.40328965,
            0.40856206,
            0.41387448,
            0.41922694,
            0.42461962,
            0.4300525,
            0.43552572,
            0.44103938,
            0.44659352,
            0.45218828,
            0.4578237,
            0.46349987,
            0.46921688,
            0.4749748,
            0.48077378,
            0.4866138,
            0.49249503,
            0.4984175,
            0.5043813,
            0.5103865,
            0.51643324,
            0.52252156,
            0.52865154,
            0.53482324,
            0.5410368,
            0.54729223,
            0.5535897,
            0.5599292,
            0.5663109,
            0.5727348,
            0.579201,
            0.5857095,
            0.5922606,
            0.5988542,
            0.6054904,
            0.6121693,
            0.618891,
            0.62565553,
            0.63246304,
            0.6393135,
            0.6462071,
            0.6531439,
            0.6601239,
            0.6671472,
            0.6742139,
            0.6813241,
            0.6884778,
            0.6956752,
            0.70291626,
            0.7102011,
            0.7175298,
            0.7249024,
            0.732319,
            0.7397797,
            0.7472846,
            0.75483364,
            0.76242703,
            0.7700648,
            0.7777469,
            0.78547364,
            0.79324496,
            0.8010609,
            0.80892164,
            0.8168272,
            0.82477754,
            0.8327729,
            0.84081334,
            0.8488988,
            0.8570295,
            0.86520547,
            0.8734267,
            0.8816933,
            0.8900054,
            0.89836305,
            0.90676624,
            0.91521513,
            0.9237098,
            0.93225026,
            0.9408366,
            0.9494689,
            0.9581472,
            0.9668717,
            0.97564226,
            0.9844591,
            0.99332225,
        );
    var above = array<f32, 255>(
            0.00022764524,
            0.0005311722,
            0.0008346992,
            0.0011382262,
            0.0014417531,
            0.0017452801,
            0.0020488072,
            0.002352334,
            0.0026558612,
            0.002959388,
            0.0032668596,
            0.0035923156,
            0.0039359396,
            0.00429801,
            0.0046788,
            0.0050785756,
            0.0054975986,
            0.0059361244,
            0.006394405,
            0.006872686,
            0.00737121,
            0.007890214,
            0.008429932,
            0.008990594,
            0.009572426,
            0.010175649,
            0.010800484,
            0.011447145,
            0.0121158445,
            0.012806795,
            0.013520199,
            0.014256263,
            0.015015188,
            0.015797172,
            0.01660241,
            0.017431097,
            0.018283423,
            0.019159578,
            0.020059748,
            0.020984115,
            0.021932866,
            0.022906179,
            0.023904232,
            0.024927203,
            0.025975265,
            0.027048592,
            0.028147355,
            0.029271722,
            0.030421862,
            0.031597942,
            0.032800123,
            0.03402857,
            0.035283446,
            0.036564913,
            0.037873123,
            0.039208233,
            0.040570408,
            0.041959792,
            0.043376546,
            0.04482082,
            0.04629276,
            0.04779252,
            0.049320247,
            0.05087609,
            0.05246019,
            0.054072697,
            0.05571375,
            0.057383493,
            0.059082072,
            0.060809623,
            0.06256629,
            0.0643522,
            0.0661675,
            0.068012334,
            0.069886826,
            0.071791105,
            0.07372532,
            0.0756896,
            0.07768407,
            0.07970887,
            0.08176412,
            0.08384996,
            0.08596651,
            0.088113904,
            0.09029227,
            0.09250172,
            0.0947424,
            0.09701443,
            0.09931792,
            0.10165301,
            0.10401981,
            0.10641845,
            0.108849056,
            0.11131173,
            0.11380661,
            0.116333805,
            0.11889344,
            0.12148563,
            0.12411048,
            0.12676813,
            0.12945868,
            0.13218226,
            0.13493896,
            0.13772891,
            0.14055224,
            0.14340903,
            0.1462994,
            0.14922349,
            0.15218139,
            0.1551732,
            0.15819904,
            0.16125903,
            0.16435327,
            0.16748187,
            0.17064494,
            0.17384258,
            0.17707491,
            0.18034202,
            0.18364403,
            0.18698104,
            0.19035316,
            0.19376048,
            0.19720313,
            0.2006812,
            0.20419478,
            0.20774399,
            0.21132892,
            0.2149497,
            0.2186064,
            0.22229913,
            0.226028,
            0.2297931,
            0.23359454,
            0.2374324,
            0.2413068,
            0.24521783,
            0.2491656,
            0.2531502,
            0.2571717,
            0.26123023,
            0.26532587,
            0.26945874,
            0.27362892,
            0.2778365,
            0.2820816,
            0.2863643,
            0.29068467,
            0.2950428,
            0.29943886,
            0.30387285,
            0.30834493,
            0.31285518,
            0.31740367,
            0.3219905,
            0.32661575,
            0.33127955,
            0.33598197,
            0.3407231,
            0.345503,
            0.3503218,
            0.3551796,
            0.36007646,
            0.36501247,
            0.36998773,
            0.37500232,
            0.38005632,
            0.38514987,
            0.390283,
            0.3954558,
            0.4006684,
            0.40592086,
            0.41121325,
            0.4165457,
            0.42191824,
            0.427331,
            0.43278408,
            0.43827748,
            0.4438114,
            0.44938582,
            0.4550009,
            0.46065667,
            0.46635327,
            0.47209072,
            0.47786915,
            0.48368865,
            0.48954925,
            0.4954511,
            0.5013942,
            0.5073787,
            0.51340467,
            0.5194722,
            0.5255813,
            0.53173214,
            0.53792477,
            0.5441593,
            0.5504357,
            0.5567542,
            0.56311476,
            0.56951755,
            0.57596254,
            0.58245,
            0.5889798,
            0.5955521,
            0.60216695,
            0.6088245,
            0.6155248,
            0.6222679,
            0.62905395,
            0.6358829,
            0.6427549,
            0.6496701,
            0.6566285,
            0.6636301,
            0.6706751,
            0.6777636,
            0.6848955,
            0.6920711,
            0.6992903,
            0.7065532,
            0.71386,
            0.7212106,
            0.7286052,
            0.7360439,
            0.74352664,
            0.7510536,
            0.7586248,
            0.7662403,
            0.7739003,
            0.7816047,
            0.7893537,
            0.79714733,
            0.8049857,
            0.8128688,
            0.8207967,
            0.8287696,
            0.8367875,
            0.8448504,
            0.8529585,
            0.8611118,
            0.8693104,
            0.8775543,
            0.8858437,
            0.8941785,
            0.9025589,
            0.910985,
            0.9194568,
            0.9279743,
            0.9365377,
            0.94514704,
            0.95380235,
            0.9625037,
            0.9712512,
            0.9800449,
            0.98888487,
            0.9977712,
        );
    var failures = 0u;
    for(var k = 0u; k < 255u; k++) {
        let low_alpha = (f32(k) + 0.25) / 255.0;
        let high_alpha = (f32(k) + 0.75) / 255.0;
        let first = pack_srgb_bgra8_vec4f(vec4f(below[k], above[k], above[k], low_alpha));
        let second = pack_srgb_bgra8_vec4f(vec4f(above[k], below[k], below[k], high_alpha));
        // Expected codes by byte, low byte first: blue, green, red, alpha.
        let first_expected = vec4u(k + 1u, k + 1u, k, k);
        let second_expected = vec4u(k, k, k + 1u, k + 1u);
        for(var byte = 0u; byte < 4u; byte++) {
            if extractBits(first, byte * 8u, 8u) != first_expected[byte] {
                failures++;
            }
            if extractBits(second, byte * 8u, 8u) != second_expected[byte] {
                failures++;
            }
        }
    }
    return failures;
}
