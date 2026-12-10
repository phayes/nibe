// Generated from src/shaders/rand/distribution.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::rand::distribution::{
    exponential_cdf_f32,
    exponential_cdf_vec2f,
    exponential_cdf_vec3f,
    exponential_cdf_vec4f,
    exponential_f32,
    exponential_pdf_f32,
    exponential_pdf_vec2f,
    exponential_pdf_vec3f,
    exponential_pdf_vec4f,
    exponential_vec2f,
    exponential_vec3f,
    exponential_vec4f,
    normal_pair_vec2f,
    truncated_exponential_cdf_f32,
    truncated_exponential_cdf_vec2f,
    truncated_exponential_cdf_vec3f,
    truncated_exponential_cdf_vec4f,
    truncated_exponential_f32,
    truncated_exponential_pdf_f32,
    truncated_exponential_pdf_vec2f,
    truncated_exponential_pdf_vec3f,
    truncated_exponential_pdf_vec4f,
    truncated_exponential_vec2f,
    truncated_exponential_vec3f,
    truncated_exponential_vec4f,
    uniform_range_f32,
    uniform_range_vec2f,
    uniform_range_vec3f,
    uniform_range_vec4f
};

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// Returns whether the bits of `value` are between `lowest` and `highest`,
// including both bounds. The bounds must represent values with the same sign.
// Order them by bit pattern.
fn bits_within(value: f32, lowest: u32, highest: u32) -> bool {
    let bits = bitcast<u32>(value);
    return bits >= lowest && bits <= highest;
}

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

// Accepts either sign of `value` when its magnitude is at most the `f32` encoded
// by `highest`.
fn magnitude_within(value: f32, highest: u32) -> bool {
    return bitcast<u32>(abs(value)) <= highest;
}

// Tests for mapping bits to a range with `uniform_range`.

// Zero top 24 bits must produce exactly `low`, regardless of the remaining bits.
@expects(vec2f(-3.5, -3.5))
fn test_uniform_range_zero_bits_give_low_f32() -> vec2f {
    return vec2f(uniform_range_f32(0u, -3.5, 2.0), uniform_range_f32(255u, -3.5, 2.0));
}

// Mapping `0.5` into [-1, 3) gives exactly `1.0`; mapping `0.25` into [2, 6)
// gives exactly `3.0`.
@expects(vec2f(1.0, 3.0))
fn test_uniform_range_exact_interior_f32() -> vec2f {
    return vec2f(
            uniform_range_f32(0x80000000u, -1.0, 3.0),
            uniform_range_f32(0x40000000u, 2.0, 6.0),
        );
}

// In [1, 2), the largest unit value, 1 - 2^-24, maps to 2 - 2^-24 before
// rounding. This is halfway between the value with bits `0x3fffffff` (about
// 1.99999988) and `2.0`. Either rounding is allowed, but nothing above `2.0`.
@expects(true)
fn test_uniform_range_rounds_at_most_to_high_f32() -> bool {
    return bits_within(uniform_range_f32(0xffffffffu, 1.0, 2.0), 0x3fffffffu, 0x40000000u);
}

// Adjacent `f32` endpoints leave no representable value between them: each
// result must equal either `low` or `high`.
@expects(vec3<bool>(true))
fn test_uniform_range_adjacent_endpoints_f32() -> vec3<bool> {
    let low = f32_from_bits(0x3f800000u);
    let high = f32_from_bits(0x3f800001u);
    return vec3(
            bits_within(uniform_range_f32(0x00000100u, low, high), 0x3f800000u, 0x3f800001u),
            bits_within(uniform_range_f32(0x80000000u, low, high), 0x3f800000u, 0x3f800001u),
            bits_within(uniform_range_f32(0xffffffffu, low, high), 0x3f800000u, 0x3f800001u),
        );
}

// Equal endpoints must return that endpoint.
@expects(5.0)
fn test_uniform_range_empty_range_f32() -> f32 {
    return uniform_range_f32(0x9e3779b9u, 5.0, 5.0);
}

// Checks whether `value` is the subnormal with bits `subnormal` or a zero of either
// sign, the outcomes permitted when an implementation may flush subnormals.
fn subnormal_or_zero(value: f32, subnormal: u32) -> bool {
    let bits = bitcast<u32>(value);
    return bits == subnormal || bits == 0u || bits == 0x80000000u;
}

// With the smallest subnormal as both endpoints, or as `low` with zero bits, the
// result is that subnormal or, if the implementation flushes it, a zero.
@expects(vec2<bool>(true))
fn test_uniform_range_subnormal_low_f32() -> vec2<bool> {
    let tiny = f32_from_bits(1u);
    return vec2(
            subnormal_or_zero(uniform_range_f32(0u, tiny, tiny), 1u),
            subnormal_or_zero(uniform_range_f32(0u, tiny, 1.0), 1u),
        );
}

// Negative subnormal endpoints may likewise come back as the subnormal or a zero.
@expects(vec2<bool>(true))
fn test_uniform_range_subnormal_low_vec2f() -> vec2<bool> {
    let tiny = vec2f(f32_from_bits(1u), f32_from_bits(0x80000003u));
    let result = uniform_range_vec2f(vec2u(0u), tiny, tiny);
    return vec2(subnormal_or_zero(result.x, 1u), subnormal_or_zero(result.y, 0x80000003u));
}

// Components use their own bits and endpoints, sampling fractions `0`, `0.5`
// and `0.75` of their respective ranges.
@expects(vec2f(-8.0, 20.0))
fn test_uniform_range_components_vec2f() -> vec2f {
    return uniform_range_vec2f(vec2u(0u, 0x80000000u), vec2f(-8.0, 10.0), vec2f(8.0, 30.0));
}

@expects(vec3f(-8.0, 20.0, 7.0))
fn test_uniform_range_components_vec3f() -> vec3f {
    return uniform_range_vec3f(
            vec3u(0u, 0x80000000u, 0xc0000000u),
            vec3f(-8.0, 10.0, 4.0),
            vec3f(8.0, 30.0, 8.0),
        );
}

@expects(vec4f(-8.0, 20.0, 7.0, -0.5))
fn test_uniform_range_components_vec4f() -> vec4f {
    return uniform_range_vec4f(
            vec4u(0u, 0x80000000u, 0xc0000000u, 0x40000000u),
            vec4f(-8.0, 10.0, 4.0, -1.0),
            vec4f(8.0, 30.0, 8.0, 1.0),
        );
}

// Tests for the Box–Muller transform in `normal_pair`.
//
// Accepted ranges use 200-bit reference arithmetic and WGSL's accuracy
// rules: `log` within 2^-21 absolute on [0.5, 2] and 3 ULP elsewhere, the square
// root within 2^-20 relative (more than WGSL requires), `cos` and `sin` within
// 2^-11 absolute plus the rounding of the angle, and one rounding for each product.
// The comments below give approximate reference values for the same input bits.

// For `u = 0.5` and angle `0`, the reference pair is about (1.17741002, 0).
@expects(vec2<bool>(true))
fn test_normal_pair_half_unit_zero_angle() -> vec2<bool> {
    let z = normal_pair_vec2f(vec2u(0x80000000u, 0x80000000u));
    return vec2(bits_within(z.x, 0x3f96a27au, 0x3f96c844u), magnitude_within(z.y, 0x3a16b56eu));
}

// For `u = 0.25` and an angle just below pi / 2, the reference pair is about
// (1.3e-7, 1.66510922).
@expects(vec2<bool>(true))
fn test_normal_pair_quarter_unit_quarter_turn() -> vec2<bool> {
    let z = normal_pair_vec2f(vec2u(0xc0000000u, 0xc0000000u));
    return vec2(magnitude_within(z.x, 0x3a553fbau), bits_within(z.y, 0x3fd50794u, 0x3fd53d05u));
}

// All-ones `bits.x` gives the smallest `u`, 2^-24, and the largest distance,
// sqrt(48 * ln 2). With zero `bits.y`, the angle is just above -pi and the
// reference pair is about (-5.76810755, -8.7e-7). Check for finite values near
// the cutoff.
@expects(vec2<bool>(true))
fn test_normal_pair_largest_distance() -> vec2<bool> {
    let z = normal_pair_vec2f(vec2u(0xffffffffu, 0u));
    return vec2(bits_within(z.x, 0xc0b87d30u, 0xc0b8ab7du), magnitude_within(z.y, 0x3b38c741u));
}

// Zero `bits.x` gives `u = 1.0` and an ideal distance of zero. Allow components
// up to about 0.000977 because `log(1.0)` may have an error of 2^-21.
@expects(vec2<bool>(true))
fn test_normal_pair_unit_one_gives_near_zero() -> vec2<bool> {
    let z = normal_pair_vec2f(vec2u(0u, 0x40000000u));
    return vec2(magnitude_within(z.x, 0x3a80100bu), magnitude_within(z.y, 0x3a80100bu));
}

// Tests for the exponential distribution in `exponential`.
//
// Expected values come from 50-digit `mpmath` evaluation of
// $`-\ln(1 - p) / \mathit{rate}`$ with $`p = (bits + 0.5) / 2^{32}`$ on the exact
// bits. Every rate is exact in `f32` and most are not powers of two, so dividing
// by the rate differs from multiplying by it.

// Checks `actual` against `expected` within the documented relative error,
// 2^-19 of `expected`. The bounds come from the expected value alone and are
// compared with `within`, so a NaN or infinite `actual` fails. Computing results
// near zero as `-log(1.0 - p)` would be wrong by orders of magnitude.
fn exponential_close(actual: f32, expected: f32) -> bool {
    return within(
            actual,
            expected * (1.0 - 1.9073486328125e-6),
            expected * (1.0 + 1.9073486328125e-6),
        );
}

// Zero and all-ones bits give the smallest and largest results, about 2^-33 and
// 33 ln 2. Small bits check that `0.5` is added before scaling; For `167`,
// computing `-log(1.0 - p)` in `f32` would be about 50% too large. Larger values cover each half
// of the bit range, including upper-half bits with low bits set.
@expects(array<bool, 7>(true, true, true, true, true, true, true))
fn test_exponential_unit_rate_values_f32() -> array<bool, 7> {
    return array<bool, 7>(
            exponential_close(exponential_f32(0u, 1.0), 1.1641532183371108e-10),
            exponential_close(exponential_f32(167u, 1.0), 3.8999133572489363e-8),
            exponential_close(exponential_f32(0x12345678u, 1.0), 0.073766150213429606),
            exponential_close(exponential_f32(0xc0000001u, 1.0), 1.3862943625168745),
            exponential_close(exponential_f32(0x9e3779b9u, 1.0), 0.96242365012089519),
            exponential_close(exponential_f32(0xffffff3au, 1.0), 16.894971193577073),
            exponential_close(exponential_f32(0xffffffffu, 1.0), 22.873856958478195),
        );
}

// The two bit patterns on either side of one half, where the computation
// changes method, both give about ln 2.
@expects(vec2<bool>(true))
fn test_exponential_half_seam_f32() -> vec2<bool> {
    return vec2(
            exponential_close(exponential_f32(0x7fffffffu, 1.0), 0.69314718032711467),
            exponential_close(exponential_f32(0x80000000u, 1.0), 0.69314718079277595),
        );
}

// Rates other than one divide the unit-rate value, from the smallest results
// up to the largest, `33 ln 2 / 0.375`.
@expects(vec4<bool>(true))
fn test_exponential_rates_f32() -> vec4<bool> {
    return vec4(
            exponential_close(exponential_f32(167u, 3.75), 1.039976895266383e-8),
            exponential_close(exponential_f32(0xffffff3au, 3.75), 4.5053256516205529),
            exponential_close(exponential_f32(0x9e3779b9u, 0.375), 2.5664630669890538),
            exponential_close(exponential_f32(0xffffffffu, 0.375), 60.996951889275187),
        );
}

// Components use their own bits and rates, with lanes on both sides of one
// half in the same vector.
@expects(vec2<bool>(true))
fn test_exponential_components_vec2f() -> vec2<bool> {
    let z = exponential_vec2f(vec2u(0x00000400u, 0xfffffc00u), vec2f(2.5, 0.75));
    return vec2(
            exponential_close(z.x, 9.5414009149146296e-8),
            exponential_close(z.y, 20.332968497089208),
        );
}

@expects(vec3<bool>(true))
fn test_exponential_components_vec3f() -> vec3<bool> {
    let z = exponential_vec3f(vec3u(0x80000000u, 0x7fffffffu, 0x00000001u), vec3f(1.25, 6.0, 0.5));
    return vec3(
            exponential_close(z.x, 0.55451774463422076),
            exponential_close(z.y, 0.11552453005451911),
            exponential_close(z.z, 6.9849193108358163e-10),
        );
}

@expects(vec4<bool>(true))
fn test_exponential_components_vec4f() -> vec4<bool> {
    let z = exponential_vec4f(
            vec4u(0xc0000000u, 0x40000000u, 0xfffffffeu, 167u),
            vec4f(3.0, 0.25, 1.5, 3.75),
        );
    return vec4(
            exponential_close(z.x, 0.4620981205285173),
            exponential_close(z.y, 1.1507282904280054),
            exponential_close(z.z, 14.51682977987339),
            exponential_close(z.w, 1.039976895266383e-8),
        );
}

// The mean of 4096 draws at evenly spaced bits, `i * 2^20 + 2^19`, matches the
// reference mean of the same draws, 0.99991539 (a true exponential's mean is
// `1`). Each draw is within 2^-19 relative, and summing 64 groups of 64 positive
// values adds at most about 126 roundings of 2^-24 relative, so the total error
// is below 1e-5 relative.
@expects(true)
fn test_exponential_stratified_mean_f32() -> bool {
    var total = 0.0;
    for(var group = 0u; group < 64u; group++) {
        var partial = 0.0;
        for(var i = 0u; i < 64u; i++) {
            let index = group * 64u + i;
            partial += exponential_f32(index * 0x100000u + 0x80000u, 1.0);
        }
        total += partial;
    }
    let mean = total / 4096.0;
    return within(mean, 0.99991539098748562 - 1e-5, 0.99991539098748562 + 1e-5);
}

// At the ends of the supported rates, the smallest and largest results stay
// normal and finite: zero bits at rate 2^92 give about 2^-125, and all-ones bits
// at rate 2^-122 give about 1.2e38.
@expects(vec2<bool>(true))
fn test_exponential_rate_limits_f32() -> vec2<bool> {
    return vec2(
            exponential_close(
                exponential_f32(0u, f32_from_bits(0x6d800000u)),
                2.3509887017814206e-38,
            ),
            exponential_close(
                exponential_f32(0xffffffffu, f32_from_bits(0x02800000u)),
                1.2161828416315529e38,
            ),
        );
}

// Tests for the exponential density and distribution functions, and for the
// truncated exponential in `truncated_exponential` and its density.
//
// Expected values come from 50-digit `mpmath` evaluation of the closed forms
// on the exact inputs, with $`p = (bits + 0.5) / 2^{32}`$ for the sampler.
// Tolerances are the documented relative error bounds.

// Checks `actual` against `expected` within `tolerance` relative to `expected`.
// The bounds come from the expected value alone and are compared with `within`,
// so a NaN or infinite `actual` fails.
fn relative_close(actual: f32, expected: f32, tolerance: f32) -> bool {
    return within(actual, expected * (1.0 - tolerance), expected * (1.0 + tolerance));
}

// Checks an `exponential_pdf` result against its documented bound,
// $`(1 + y) \cdot 2^{-21}`$ with $`y = \mathit{rate} \cdot x`$.
fn pdf_close(actual: f32, expected: f32, y: f32) -> bool {
    return relative_close(actual, expected, (1.0 + y) * 4.76837158203125e-7);
}

// Checks an `exponential_cdf` result within its documented 2^-19.
fn cdf_close(actual: f32, expected: f32) -> bool {
    return relative_close(actual, expected, 1.9073486328125e-6);
}

// Checks a `truncated_exponential` result within its documented 2^-18.
fn truncated_close(actual: f32, expected: f32) -> bool {
    return relative_close(actual, expected, 3.814697265625e-6);
}

// Checks a `truncated_exponential_pdf` result against its documented bound,
// $`(4 + y) \cdot 2^{-21}`$ with $`y = \mathit{rate} \cdot x`$.
fn truncated_pdf_close(actual: f32, expected: f32, y: f32) -> bool {
    return relative_close(actual, expected, (4.0 + y) * 4.76837158203125e-7);
}

// The density at zero is the rate. Small, moderate and large `rate * x`
// follow $`\mathit{rate} \cdot e^{-\mathit{rate} \cdot x}`$, up to `rate * x = 80`,
// where the result is about 2.3e-35 and the allowed error is widest.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_exponential_pdf_values_f32() -> array<bool, 6> {
    return array<bool, 6>(
            pdf_close(exponential_pdf_f32(0.0, 3.75), 3.75, 0.0),
            pdf_close(exponential_pdf_f32(0.0009765625, 3.0), 2.99122379953962, 0.0029296875),
            pdf_close(exponential_pdf_f32(1.0, 0.375), 0.25773347954661457, 0.375),
            pdf_close(exponential_pdf_f32(0.5, 2.5), 0.71626199215047525, 1.25),
            pdf_close(exponential_pdf_f32(10.0, 1.5), 4.5885348075273868e-7, 15.0),
            pdf_close(exponential_pdf_f32(64.0, 1.25), 2.256064234806769e-35, 80.0),
        );
}

// Components use their own `x` and rate.
@expects(vec2<bool>(true))
fn test_exponential_pdf_components_vec2f() -> vec2<bool> {
    let z = exponential_pdf_vec2f(vec2f(0.75, 12.0), vec2f(3.5, 0.625));
    return vec2(
            pdf_close(z.x, 0.25353914961988012, 2.625),
            pdf_close(z.y, 0.00034567773134239599, 7.5),
        );
}

@expects(vec3<bool>(true))
fn test_exponential_pdf_components_vec3f() -> vec3<bool> {
    let z = exponential_pdf_vec3f(vec3f(1.0, 0.0, 10.0), vec3f(0.375, 3.75, 1.5));
    return vec3(
            pdf_close(z.x, 0.25773347954661457, 0.375),
            pdf_close(z.y, 3.75, 0.0),
            pdf_close(z.z, 4.5885348075273868e-7, 15.0),
        );
}

@expects(vec4<bool>(true))
fn test_exponential_pdf_components_vec4f() -> vec4<bool> {
    let z = exponential_pdf_vec4f(
            vec4f(0.5, 12.0, 0.0009765625, 64.0),
            vec4f(2.5, 0.625, 3.0, 1.25),
        );
    return vec4(
            pdf_close(z.x, 0.71626199215047525, 1.25),
            pdf_close(z.y, 0.00034567773134239599, 7.5),
            pdf_close(z.z, 2.99122379953962, 0.0029296875),
            pdf_close(z.w, 2.256064234806769e-35, 80.0),
        );
}

// Tiny `rate * x` keeps its relative accuracy: for `x = 2^-30`, computing
// `1.0 - exp(-rate * x)` in `f32` would give `0.0` or about 6e-8. The other
// values cover both sides of `rate * x = 0.5`.
@expects(array<bool, 7>(true, true, true, true, true, true, true))
fn test_exponential_cdf_values_f32() -> array<bool, 7> {
    return array<bool, 7>(
            cdf_close(exponential_cdf_f32(f32_from_bits(0x30800000u), 3.75), 3.4924596487094072e-9),
            cdf_close(exponential_cdf_f32(0.00000095367431640625, 0.375), 3.5762780470350515e-7),
            cdf_close(exponential_cdf_f32(0.15625, 1.25), 0.17742243760133541),
            cdf_close(exponential_cdf_f32(0.25, 2.0), 0.39346934028736658),
            cdf_close(exponential_cdf_f32(0.5, 1.5), 0.52763344725898529),
            cdf_close(exponential_cdf_f32(3.0, 0.75), 0.89460077543813566),
            cdf_close(exponential_cdf_f32(6.0, 2.5), 0.9999996940976795),
        );
}

// Zero `x` gives exactly zero, and `rate * x` of 18 or more gives one or the
// `f32` just below it, since WGSL lets the final subtraction round either way.
@expects(vec3<bool>(true))
fn test_exponential_cdf_ends_f32() -> vec3<bool> {
    return vec3(
            exponential_cdf_f32(0.0, 3.75) == 0.0,
            bits_within(exponential_cdf_f32(4.0, 4.5), 0x3f7fffffu, 0x3f800000u),
            bits_within(exponential_cdf_f32(64.0, 1.25), 0x3f7fffffu, 0x3f800000u),
        );
}

// Components use their own `x` and rate.
@expects(vec2<bool>(true))
fn test_exponential_cdf_components_vec2f() -> vec2<bool> {
    let z = exponential_cdf_vec2f(vec2f(f32_from_bits(0x30800000u), 0.75), vec2f(3.75, 3.5));
    return vec2(cdf_close(z.x, 3.4924596487094072e-9), cdf_close(z.y, 0.92756024296574854));
}

@expects(vec3<bool>(true))
fn test_exponential_cdf_components_vec3f() -> vec3<bool> {
    let z = exponential_cdf_vec3f(vec3f(12.0, 0.15625, 0.5), vec3f(0.625, 1.25, 1.5));
    return vec3(
            cdf_close(z.x, 0.99944691562985217),
            cdf_close(z.y, 0.17742243760133541),
            cdf_close(z.z, 0.52763344725898529),
        );
}

@expects(vec4<bool>(true))
fn test_exponential_cdf_components_vec4f() -> vec4<bool> {
    let z = exponential_cdf_vec4f(
            vec4f(0.00000095367431640625, 0.25, 3.0, 0.75),
            vec4f(0.375, 2.0, 0.75, 3.5),
        );
    return vec4(
            cdf_close(z.x, 3.5762780470350515e-7),
            cdf_close(z.y, 0.39346934028736658),
            cdf_close(z.z, 0.89460077543813566),
            cdf_close(z.w, 0.92756024296574854),
        );
}

// With `rate = 1.25` and `limit = 2.0`, about 92% of an untruncated draw's
// probability lies in range, so the truncation changes every result. The
// values cover zero and small bits, interior bits, and bits on either side of
// $`p \cdot (1 - e^{-2.5}) = 0.5`$, near `0x8b724b60`, where the computation
// changes method.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_truncated_exponential_moderate_f32() -> array<bool, 6> {
    return array<bool, 6>(
            truncated_close(truncated_exponential_f32(0u, 1.25, 2.0), 8.5487496240543678e-11),
            truncated_close(
                truncated_exponential_f32(0x12345678u, 1.25, 2.0),
                0.054001434641197416,
            ),
            truncated_close(truncated_exponential_f32(0x40000000u, 1.25, 2.0), 0.20855043655488565),
            truncated_close(truncated_exponential_f32(0x8b700000u, 1.25, 2.0), 0.5544663275486533),
            truncated_close(truncated_exponential_f32(0x8b750000u, 1.25, 2.0), 0.55457837836511025),
            truncated_close(truncated_exponential_f32(0xffffffffu, 1.25, 2.0), 1.9999999989585491),
        );
}

// With `rate * limit = 30`, $`e^{-30}`$ is about 9e-14, which still moves
// the largest result about 3.5e-5 relative below the untruncated value, nine
// times the tolerance. Small bits keep their relative accuracy near zero.
@expects(array<bool, 4>(true, true, true, true))
fn test_truncated_exponential_large_depth_f32() -> array<bool, 4> {
    return array<bool, 4>(
            truncated_close(truncated_exponential_f32(167u, 1.5, 20.0), 2.5999422381657142e-8),
            truncated_close(
                truncated_exponential_f32(0x00000400u, 1.5, 20.0),
                1.5902334858189561e-7,
            ),
            truncated_close(truncated_exponential_f32(0xfffff000u, 1.5, 20.0), 9.2420437272192825),
            truncated_close(truncated_exponential_f32(0xffffffffu, 1.5, 20.0), 15.24870231178074),
        );
}

// With `rate * limit = 150`, the truncation is negligible, and the results
// match the untruncated values for the same bits and rate.
@expects(vec3<bool>(true))
fn test_truncated_exponential_huge_depth_f32() -> vec3<bool> {
    return vec3(
            truncated_close(truncated_exponential_f32(0u, 3.75, 40.0), 3.1044085822322954e-11),
            truncated_close(
                truncated_exponential_f32(0x9e3779b9u, 3.75, 40.0),
                0.25664630669890538,
            ),
            truncated_close(truncated_exponential_f32(0xffffffffu, 3.75, 40.0), 6.0996951889275187),
        );
}

// With `rate * limit` below `ln 2`, every result comes from the same method.
// With `rate * limit` about 3.3e-15, the result is nearly `p * limit`, from
// about 2^-83 for zero bits up to `limit` itself.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_truncated_exponential_shallow_f32() -> array<bool, 6> {
    let limit = f32_from_bits(0x26800000u);
    return array<bool, 6>(
            truncated_close(
                truncated_exponential_f32(0x80000000u, 0.375, 1.5),
                0.64589306407634743,
            ),
            truncated_close(truncated_exponential_f32(0xc0000001u, 0.375, 1.5), 1.0388964554174723),
            truncated_close(truncated_exponential_f32(0xffffffffu, 0.375, 1.5), 1.4999999997656002),
            truncated_close(truncated_exponential_f32(0u, 3.75, limit), 1.0339757656912829e-25),
            truncated_close(
                truncated_exponential_f32(0x9e3779b9u, 3.75, limit),
                5.4892445144941899e-16,
            ),
            truncated_close(
                truncated_exponential_f32(0xffffffffu, 3.75, limit),
                8.8817841959672766e-16,
            ),
        );
}

// Checks a `truncated_exponential` result within its documented 2^-18 below
// `expected`, and no higher than `limit`.
fn truncated_at_most_limit(actual: f32, expected: f32, limit: f32) -> bool {
    return within(actual, expected * (1.0 - 3.814697265625e-6), limit);
}

// All-ones bits give results just below `limit`, within the error bound of
// it, but never above it.
@expects(vec3<bool>(true))
fn test_truncated_exponential_never_above_limit_f32() -> vec3<bool> {
    let tiny_limit = f32_from_bits(0x26800000u);
    return vec3(
            truncated_at_most_limit(
                truncated_exponential_f32(0xffffffffu, 1.25, 2.0),
                1.9999999989585491,
                2.0,
            ),
            truncated_at_most_limit(
                truncated_exponential_f32(0xffffffffu, 0.375, 1.5),
                1.4999999997656002,
                1.5,
            ),
            truncated_at_most_limit(
                truncated_exponential_f32(0xffffffffu, 3.75, tiny_limit),
                8.8817841959672766e-16,
                tiny_limit,
            ),
        );
}

// Components use their own bits, rates and limits.
@expects(vec2<bool>(true))
fn test_truncated_exponential_components_vec2f() -> vec2<bool> {
    let z = truncated_exponential_vec2f(
            vec2u(0x00000001u, 0xfffffffeu),
            vec2f(2.5, 0.5),
            vec2f(0.75, 6.0),
        );
    return vec2(
            truncated_close(z.x, 1.1827494482699446e-10),
            truncated_close(z.y, 5.9999999866689065),
        );
}

@expects(vec3<bool>(true))
fn test_truncated_exponential_components_vec3f() -> vec3<bool> {
    let z = truncated_exponential_vec3f(
            vec3u(0x7fffffffu, 0x55555555u, 0xfffff000u),
            vec3f(6.0, 0.25, 1.5),
            vec3f(0.125, 4.0, 20.0),
        );
    return vec3(
            truncated_close(z.x, 0.05104602906026813),
            truncated_close(z.y, 0.9464699385637457),
            truncated_close(z.z, 9.2420437272192825),
        );
}

@expects(vec4<bool>(true))
fn test_truncated_exponential_components_vec4f() -> vec4<bool> {
    let z = truncated_exponential_vec4f(
            vec4u(0x8b750000u, 0x00000001u, 0x80000000u, 0x9e3779b9u),
            vec4f(1.25, 2.5, 0.375, 3.75),
            vec4f(2.0, 0.75, 1.5, 40.0),
        );
    return vec4(
            truncated_close(z.x, 0.55457837836511025),
            truncated_close(z.y, 1.1827494482699446e-10),
            truncated_close(z.z, 0.64589306407634743),
            truncated_close(z.w, 0.25664630669890538),
        );
}

// The mean of 4096 draws at evenly spaced bits, `i * 2^20 + 2^19`, with
// `rate = 1.25` and `limit = 2.0`, matches the distribution's exact mean
// $`(1 - (b + 1) e^{-b}) / (\mathit{rate} (1 - e^{-b}))`$ with $`b = 2.5`$,
// about 0.62114902, well below the untruncated `0.8`. The exact mean of these
// evenly spaced draws differs from it by about 3e-8 relative. Each draw is
// within 2^-18 relative, and summing 64 groups of 64 positive values adds at
// most about 126 roundings of 2^-24 relative, so the total is below 1.5e-5
// relative.
@expects(true)
fn test_truncated_exponential_stratified_mean_f32() -> bool {
    var total = 0.0;
    for(var group = 0u; group < 64u; group++) {
        var partial = 0.0;
        for(var i = 0u; i < 64u; i++) {
            let index = group * 64u + i;
            partial += truncated_exponential_f32(index * 0x100000u + 0x80000u, 1.25, 2.0);
        }
        total += partial;
    }
    let mean = total / 4096.0;
    return relative_close(mean, 0.62114902033229597, 1.5e-5);
}

// The density is largest at zero and falls by $`e^{-\mathit{rate} \cdot x}`$
// toward `limit`. With `rate * limit` about 3.3e-15, it is nearly the uniform
// density `1 / limit = 2^50`. With `rate * limit = 150`, it is the untruncated
// density.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_truncated_exponential_pdf_values_f32() -> array<bool, 8> {
    return array<bool, 8>(
            truncated_pdf_close(
                truncated_exponential_pdf_f32(0.0, 1.25, 2.0),
                1.361781862292315,
                0.0,
            ),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(1.0, 1.25, 2.0),
                0.39015703582395108,
                1.25,
            ),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(2.0, 1.25, 2.0),
                0.11178186229231502,
                2.5,
            ),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(0.125, 2.0, 0.25),
                3.9586351633020004,
                0.25,
            ),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(20.0, 1.5, 20.0),
                1.4036434453261575e-13,
                30.0,
            ),
            truncated_pdf_close(truncated_exponential_pdf_f32(0.0, 3.75, 40.0), 3.75, 0.0),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(
                    f32_from_bits(0x26000000u),
                    3.75,
                    f32_from_bits(0x26800000u),
                ),
                1125899906842624.0,
                1.6653345369377348e-15,
            ),
            truncated_pdf_close(
                truncated_exponential_pdf_f32(0.75, 0.375, 1.5),
                0.65795804309494706,
                0.28125,
            ),
        );
}

// Components use their own `x`, rates and limits.
@expects(vec2<bool>(true))
fn test_truncated_exponential_pdf_components_vec2f() -> vec2<bool> {
    let z = truncated_exponential_pdf_vec2f(vec2f(0.375, 5.0), vec2f(2.5, 0.5), vec2f(0.75, 6.0));
    return vec2(
            truncated_pdf_close(z.x, 1.1563453730350784, 0.9375),
            truncated_pdf_close(z.y, 0.043192949649140879, 2.5),
        );
}

@expects(vec3<bool>(true))
fn test_truncated_exponential_pdf_components_vec3f() -> vec3<bool> {
    let z = truncated_exponential_pdf_vec3f(
            vec3f(0.0625, 3.5, 20.0),
            vec3f(6.0, 0.25, 1.5),
            vec3f(0.125, 4.0, 20.0),
        );
    return vec3(
            truncated_pdf_close(z.x, 7.8155312066896425, 0.375),
            truncated_pdf_close(z.y, 0.16486650127747577, 0.875),
            truncated_pdf_close(z.z, 1.4036434453261575e-13, 30.0),
        );
}

@expects(vec4<bool>(true))
fn test_truncated_exponential_pdf_components_vec4f() -> vec4<bool> {
    let z = truncated_exponential_pdf_vec4f(
            vec4f(1.0, 0.375, 0.0, 0.125),
            vec4f(1.25, 2.5, 3.75, 2.0),
            vec4f(2.0, 0.75, 40.0, 0.25),
        );
    return vec4(
            truncated_pdf_close(z.x, 0.39015703582395108, 1.25),
            truncated_pdf_close(z.y, 1.1563453730350784, 0.9375),
            truncated_pdf_close(z.z, 3.75, 0.0),
            truncated_pdf_close(z.w, 3.9586351633020004, 0.25),
        );
}

// Checks a `truncated_exponential_cdf` result within its documented 2^-18.
fn truncated_cdf_close(actual: f32, expected: f32) -> bool {
    return relative_close(actual, expected, 3.814697265625e-6);
}

// Tiny `x` keeps its relative accuracy, and nearly uniform, moderate and deep
// ranges follow $`(1 - e^{-\mathit{rate} \cdot x}) / (1 - e^{-\mathit{rate} \cdot \mathit{limit}})`$.
@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_truncated_exponential_cdf_values_f32() -> array<bool, 6> {
    return array<bool, 6>(
            truncated_cdf_close(
                truncated_exponential_cdf_f32(f32_from_bits(0x30800000u), 3.75, 2.0),
                3.4943923424972067e-9,
            ),
            truncated_cdf_close(
                truncated_exponential_cdf_f32(0.25, 1.25, 2.0),
                0.29238477489855506,
            ),
            truncated_cdf_close(truncated_exponential_cdf_f32(1.0, 1.25, 2.0), 0.77729986117469115),
            truncated_cdf_close(
                truncated_exponential_cdf_f32(0.125, 2.0, 0.25),
                0.5621765008857981,
            ),
            truncated_cdf_close(
                truncated_exponential_cdf_f32(10.0, 1.5, 20.0),
                0.99999969409777307,
            ),
            truncated_cdf_close(
                truncated_exponential_cdf_f32(
                    f32_from_bits(0x26000000u),
                    3.75,
                    f32_from_bits(0x26800000u),
                ),
                0.50000000000000042,
            ),
        );
}

// Zero `x` gives exactly zero, and `x = limit` gives one within the error
// bound but never above it.
@expects(vec3<bool>(true))
fn test_truncated_exponential_cdf_ends_f32() -> vec3<bool> {
    return vec3(
            truncated_exponential_cdf_f32(0.0, 1.25, 2.0) == 0.0,
            within(truncated_exponential_cdf_f32(2.0, 1.25, 2.0), 1.0 - 3.814697265625e-6, 1.0),
            within(truncated_exponential_cdf_f32(1.5, 0.375, 1.5), 1.0 - 3.814697265625e-6, 1.0),
        );
}

// Components use their own `x`, rates and limits.
@expects(vec2<bool>(true))
fn test_truncated_exponential_cdf_components_vec2f() -> vec2<bool> {
    let z = truncated_exponential_cdf_vec2f(vec2f(0.375, 5.0), vec2f(2.5, 0.5), vec2f(0.75, 6.0));
    return vec2(
            truncated_cdf_close(z.x, 0.71859439257085616),
            truncated_cdf_close(z.y, 0.96600979719297419),
        );
}

@expects(vec3<bool>(true))
fn test_truncated_exponential_cdf_components_vec3f() -> vec3<bool> {
    let z = truncated_exponential_cdf_vec3f(
            vec3f(0.0625, 3.5, 1.0),
            vec3f(6.0, 0.25, 1.25),
            vec3f(0.125, 4.0, 2.0),
        );
    return vec3(
            truncated_cdf_close(z.x, 0.59266659995406976),
            truncated_cdf_close(z.y, 0.92251070175942335),
            truncated_cdf_close(z.z, 0.77729986117469115),
        );
}

@expects(vec4<bool>(true))
fn test_truncated_exponential_cdf_components_vec4f() -> vec4<bool> {
    let z = truncated_exponential_cdf_vec4f(
            vec4f(10.0, 0.125, f32_from_bits(0x30800000u), 0.25),
            vec4f(1.5, 2.0, 3.75, 1.25),
            vec4f(20.0, 0.25, 2.0, 2.0),
        );
    return vec4(
            truncated_cdf_close(z.x, 0.99999969409777307),
            truncated_cdf_close(z.y, 0.5621765008857981),
            truncated_cdf_close(z.z, 3.4943923424972067e-9),
            truncated_cdf_close(z.w, 0.29238477489855506),
        );
}

// Checks that `truncated_exponential_cdf` maps a `truncated_exponential` result
// back to $`p = (bits + 0.5) / 2^{32}`$, given here from `mpmath`. The sampler is
// within 2^-18 relative, and the CDF's relative change is at most the relative
// change in `x` (the CDF is concave and starts at zero), so that error carries
// through at most once. Adding the CDF's own 2^-18 gives 2^-17, plus a margin of
// 2^-22 for second-order terms.
fn round_trip(bits: u32, rate: f32, limit: f32, expected_p: f32) -> bool {
    let p = truncated_exponential_cdf_f32(
            truncated_exponential_f32(bits, rate, limit),
            rate,
            limit,
        );
    return relative_close(p, expected_p, 7.867813110351562e-6);
}

// Round trips cover small, interior and seam bits with moderate depth, a deep
// range, and a nearly uniform one.
@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_truncated_exponential_cdf_round_trip_f32() -> array<bool, 8> {
    let tiny_limit = f32_from_bits(0x26800000u);
    return array<bool, 8>(
            round_trip(0u, 1.25, 2.0, 1.1641532182693481e-10),
            round_trip(0x12345678u, 1.25, 2.0, 0.071111111086793244),
            round_trip(0x8b700000u, 1.25, 2.0, 0.54467773449141532),
            round_trip(0x8b750000u, 1.25, 2.0, 0.54475402843672782),
            round_trip(0xfffff000u, 1.25, 2.0, 0.99999904644209892),
            round_trip(167u, 1.5, 20.0, 3.8999132812023163e-8),
            round_trip(0xfffff000u, 1.5, 20.0, 0.99999904644209892),
            round_trip(0x9e3779b9u, 3.75, tiny_limit, 0.61803398875053972),
        );
}
