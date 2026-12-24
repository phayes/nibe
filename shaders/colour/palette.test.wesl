// Generated from src/shaders/colour/palette.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_vec3f;
import nibe_gpu::colour::palette::{cosine_palette, cosine_palette_filtered};

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}

// Give each channel different settings so channel mix-ups change the colour.
// `a` sets the centre colour.
const a = vec3f(0.5, 0.4, 0.3);
// `b` sets the swing around the centre; negative blue reverses its swing.
const b = vec3f(0.5, 0.25, -0.125);
// `c` sets cycles per unit of `t`.
const c = vec3f(1.0, 2.0, 0.5);
// `d` sets the starting position in each cycle.
const d = vec3f(0.0, 0.25, 0.125);

// Reference colours use 50-digit arithmetic. Each range allows
// |b| * 2^-11 + 1e-6: the documented cosine error plus rounding.
// Endpoints are rounded outward to `f32` to preserve the full allowed range.
// Reference colours use the phase after `c * t + d` rounds to `f32`.
// Integer comparisons keep fast math from combining the range check with
// the palette calculation.

// At `t = 0`, the channel phases are `0`, `0.25`, and `0.125` cycles.
// Their cosines are 1, 0, and 1/√2.
const at_zero_low = vec3f(0.9997548460960388, 0.3998769223690033, 0.21154960989952087);
const at_zero_high = vec3f(1.000245213508606, 0.40012308955192566, 0.21167369186878204);

// At `t = 0.5`, the channel phases are `0.5`, `1.25`, and `0.375` cycles.
// Their cosines are -1, 0, and -1/√2. Adding or subtracting
// whole cycles gives the same reference colour.
const at_half_low = vec3f(-0.00024514063261449337, 0.3998769223690033, 0.3883262872695923);
const at_half_high = vec3f(0.00024514063261449337, 0.40012308955192566, 0.38845038414001465);

@expects(true)
fn test_cosine_palette_at_zero_vec3f() -> bool {
    // Check the starting colour set by the three phase offsets.
    return within_vec3f(cosine_palette(0.0, a, b, c, d), at_zero_low, at_zero_high);
}

@expects(true)
fn test_cosine_palette_at_half_vec3f() -> bool {
    // Check the colour after each channel advances at its own frequency.
    return within_vec3f(cosine_palette(0.5, a, b, c, d), at_half_low, at_half_high);
}

@expects(vec3<bool>(true))
fn test_cosine_palette_periodic_vec3f() -> vec3<bool> {
    // Each input shifts every channel by whole cycles from `t = 0.5`,
    // so each must match its reference colour. The negative input checks
    // cycling backwards; the large inputs check that wrapping keeps the
    // cosine within its guaranteed accuracy range of [-π, π]. Every phase
    // is exactly representable.
    return vec3(
            within_vec3f(cosine_palette(-1.5, a, b, c, d), at_half_low, at_half_high),
            within_vec3f(cosine_palette(1024.5, a, b, c, d), at_half_low, at_half_high),
            within_vec3f(cosine_palette(262144.5, a, b, c, d), at_half_low, at_half_high),
        );
}

@expects(true)
fn test_cosine_palette_whole_cycle_phases_vec3f() -> bool {
    // At t = 2^24, all three phases round to whole cycles. The colour
    // is therefore `a + b`, or `vec3f(1.0, 0.65, 0.175)`, within the
    // documented cosine error and rounding allowance.
    let low = vec3f(0.9997548460960388, 0.6498768925666809, 0.17493796348571777);
    let high = vec3f(1.000245213508606, 0.650123119354248, 0.17506204545497894);
    return within_vec3f(cosine_palette(16777216.0, a, b, c, d), low, high);
}

// The reference colours for `cosine_palette_filtered` come from numerical
// integration over each interval using `mpmath.quad` from the Python
// library mpmath 1.3.0 at 50 decimal digits of precision. For weight `w`,
// the tolerance is |b| * (|w| * 2^-11 + 2^-21) + 1e-6. This covers the
// cosine and weight errors, with 1e-6 for rounding. The lower and upper
// bounds are rounded outward to `f32`.
//
// The reference ranges below are all for `t = 0.125`. With the default
// frequencies `c`, the red, green and blue phases are 0.125, 0.5 and
// 0.1875 cycles. None of the cosines is zero, so each weight affects the
// result.

// At width 0.25, red, green and blue span 0.25, 0.5 and 0.125 cycles.
// The corresponding weights are about 0.9003, 0.6366 and 0.9745.
const quarter_width_low = vec3f(0.8180888295173645, 0.24076621234416962, 0.253324031829834);
const quarter_width_high = vec3f(0.8185309767723083, 0.2409238964319229, 0.2534451484680176);

// At width 0.625, red, green and blue span 0.625, 1.25 and 0.3125 cycles.
// The corresponding weights are about 0.4705, -0.1801 and 0.8469.
const past_one_cycle_low = vec3f(0.6662406325340271, 0.44499269127845764, 0.2594340741634369);
const past_one_cycle_high = vec3f(0.6664729118347168, 0.44503894448280334, 0.2595396041870117);

// At width 1.5, red, green and blue span 1.5, 3 and 0.75 cycles.
// The corresponding weights are about -0.2122, 0 and 0.3001.
const negative_lobe_low = vec3f(0.42492058873176575, 0.39999887347221375, 0.2856249213218689);
const negative_lobe_high = vec3f(0.42502671480178833, 0.4000011384487152, 0.2856637239456177);

// At width 10.5, red, green and blue span 10.5, 21 and 5.25 cycles.
// The corresponding weights are about 0.0303, 0 and -0.0429.
const many_cycles_low = vec3f(0.5107094049453735, 0.39999887347221375, 0.30204713344573975);
const many_cycles_high = vec3f(0.5107267498970032, 0.4000011384487152, 0.3020544946193695);

// Each complete cycle contributes equal swings above and below `a`.
// Both widths in the whole-cycle test therefore give the centre colour `a`.
const whole_cycles_low = vec3f(0.4999987483024597, 0.39999887347221375, 0.299998939037323);
const whole_cycles_high = vec3f(0.5000012516975403, 0.4000011384487152, 0.3000010848045349);

@expects(vec2<bool>(true))
fn test_cosine_palette_filtered_zero_width_vec3f() -> vec2<bool> {
    // Zero width samples a single position. Check against the unfiltered
    // reference colours at `t = 0` and `t = 0.5`.
    return vec2(
            within_vec3f(cosine_palette_filtered(0.0, a, b, c, d, 0.0), at_zero_low, at_zero_high),
            within_vec3f(cosine_palette_filtered(0.5, a, b, c, d, 0.0), at_half_low, at_half_high),
        );
}

@expects(true)
fn test_cosine_palette_filtered_part_cycle_vec3f() -> bool {
    // All three channels span less than one cycle. Green spans the
    // largest fraction, so it has the smallest weight.
    return within_vec3f(
            cosine_palette_filtered(0.125, a, b, c, d, 0.25),
            quarter_width_low,
            quarter_width_high,
        );
}

@expects(true)
fn test_cosine_palette_filtered_past_one_cycle_vec3f() -> bool {
    // Only green spans more than one cycle. Its weight turns negative,
    // so its average lies above its centre while the sample lies below.
    return within_vec3f(
            cosine_palette_filtered(0.125, a, b, c, d, 0.625),
            past_one_cycle_low,
            past_one_cycle_high,
        );
}

@expects(true)
fn test_cosine_palette_filtered_negative_weight_vec3f() -> bool {
    // Over 1.5 cycles, red averages below its centre even though the sample
    // is above it. Green averages to its centre over exactly 3 cycles.
    return within_vec3f(
            cosine_palette_filtered(0.125, a, b, c, d, 1.5),
            negative_lobe_low,
            negative_lobe_high,
        );
}

@expects(true)
fn test_cosine_palette_filtered_many_cycles_vec3f() -> bool {
    // The cosine averages to zero over complete cycles. The extra half
    // cycle in red and quarter cycle in blue shift their averages from `a`.
    return within_vec3f(
            cosine_palette_filtered(0.125, a, b, c, d, 10.5),
            many_cycles_low,
            many_cycles_high,
        );
}

@expects(vec2<bool>(true))
fn test_cosine_palette_filtered_whole_cycles_vec3f() -> vec2<bool> {
    // At width 2, red, green and blue span 2, 4 and 1 cycles. Blue is at
    // the first zero of the weight. At width 2^60, all three counts are
    // whole numbers too large for `f32` to represent fractional cycles.
    return vec2(
            within_vec3f(
                cosine_palette_filtered(0.125, a, b, c, d, 2.0),
                whole_cycles_low,
                whole_cycles_high,
            ),
            within_vec3f(
                cosine_palette_filtered(0.125, a, b, c, d, 1152921504606846976.0),
                whole_cycles_low,
                whole_cycles_high,
            ),
        );
}

@expects(true)
fn test_cosine_palette_filtered_halves_vec3f() -> bool {
    // Averaging the colours of the two equal halves should give the same
    // colour as averaging over the whole interval. The halves are easy to
    // tell apart. Red averages near its peak in the first half and below
    // its centre in the second.
    let whole = cosine_palette_filtered(0.125, a, b, c, d, 0.625);
    let first = cosine_palette_filtered(-0.03125, a, b, c, d, 0.3125);
    let second = cosine_palette_filtered(0.28125, a, b, c, d, 0.3125);
    let halves = 0.5 * (first + second);

    // The two averages can err in opposite directions. For each channel,
    // double the error bound |b| * (2^-11 + 2^-21) + 1e-6 and round up.
    let tolerance = vec3f(0.000491, 0.000247, 0.000125);
    return within_vec3f(whole, halves - tolerance, halves + tolerance);
}

@expects(true)
fn test_cosine_palette_filtered_constant_channel_vec3f() -> bool {
    // Red has zero frequency and zero starting phase, so it stays at
    // `a + b` (about 1.0). At width 0.75, green spans 0.75 cycles and
    // blue spans 1.5 cycles.
    let frequencies = vec3f(0.0, 1.0, 2.0);
    let low = vec3f(0.9997546076774597, 0.34691059589385986, 0.2812293767929077);
    let high = vec3f(1.000245451927185, 0.3469861149787903, 0.2812574505805969);
    return within_vec3f(cosine_palette_filtered(0.125, a, b, frequencies, d, 0.75), low, high);
}

@expects(vec2<bool>(true))
fn test_cosine_palette_filtered_signs_vec3f() -> vec2<bool> {
    // Negating the width leaves all three averages unchanged. Reversing
    // green's frequency changes its phase at `t = 0.125` from 0.5 to 0 cycles.
    // It still spans 1.25 cycles, so its weight stays negative.
    let backwards = vec3f(1.0, -2.0, 0.5);
    let backwards_low = vec3f(0.6662406325340271, 0.3549610674381256, 0.2594340741634369);
    let backwards_high = vec3f(0.6664729118347168, 0.3550072908401489, 0.2595396041870117);
    return vec2(
            within_vec3f(
                cosine_palette_filtered(0.125, a, b, c, d, -0.625),
                past_one_cycle_low,
                past_one_cycle_high,
            ),
            within_vec3f(
                cosine_palette_filtered(0.125, a, b, backwards, d, 0.625),
                backwards_low,
                backwards_high,
            ),
        );
}
