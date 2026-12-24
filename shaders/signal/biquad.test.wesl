// Generated from src/shaders/signal/biquad.test.wesl.j2. Do not edit.
import nibe_gpu::math::complex::{complex_abs_vec2f, complex_mul_vec2f};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_rel_f32
};
import nibe_gpu::signal::biquad::{biquad_response, butterworth_q};

import nibe_gpu::signal::biquad::biquad_low_pass;

import nibe_gpu::signal::biquad::biquad_high_pass;

import nibe_gpu::signal::biquad::biquad_band_pass;

import nibe_gpu::signal::biquad::biquad_notch;

import nibe_gpu::signal::biquad::biquad_all_pass;

import nibe_gpu::signal::biquad::biquad_peaking;

import nibe_gpu::signal::biquad::biquad_low_shelf;

import nibe_gpu::signal::biquad::biquad_high_shelf;

import nibe_gpu::signal::biquad::{BiquadState_f32, biquad_step_f32};

import nibe_gpu::signal::biquad::{BiquadState_vec2f, biquad_step_vec2f};

import nibe_gpu::signal::biquad::{BiquadState_vec3f, biquad_step_vec3f};

import nibe_gpu::signal::biquad::{BiquadState_vec4f, biquad_step_vec4f};

// A gain of 9 dB is accurate to a relative error of about 1e-6, and the shelves
// square it. With outputs up to 5, that allows 1e-5.
const output_tolerance = 1e-5;

// The documented error of `biquad_response`: 1e-6 times the largest magnitude,
// up to 2.82 here, times the `q` of 2.
const response_tolerance = 1e-6 * 2.82 * 2.0;

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_low_pass_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.022716774,
            0.07418628,
            0.117211714,
            0.18884896,
            0.32959753,
            0.4656428,
            0.51714694,
            0.48587638,
        );
    let filter_design = biquad_low_pass(0.05, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_low_pass_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_low_pass(0.05, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(1.0299975, -0.10637267),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.0, -2.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(-0.04924905, -0.00563592),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_high_pass_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.9055692,
            -0.6649551,
            0.08773113,
            1.6300583,
            -0.5928306,
            -0.63188773,
            -1.5134944,
            0.35918832,
        );
    let filter_design = biquad_high_pass(0.05, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_high_pass_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_high_pass(0.05, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(-0.040550545, 0.004187845),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.0, 2.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(1.0363225, 0.11859377),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_band_pass_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.071714036,
            0.0907688,
            0.045057155,
            0.18109271,
            0.26323307,
            0.16624491,
            -0.0036526518,
            -0.09506471,
        );
    let filter_design = biquad_band_pass(0.05, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_band_pass_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_band_pass(0.05, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.010553107, 0.102184825),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.012926571, -0.11295784),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_notch_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.92828596,
            -0.5907688,
            0.20494285,
            1.8189073,
            -0.26323307,
            -0.16624491,
            -0.99634737,
            0.8450647,
        );
    let filter_design = biquad_notch(0.05, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_notch_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_notch(0.05, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.9894469, -0.102184825),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.9870734, 0.11295784),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_all_pass_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.8565719,
            -0.6815376,
            0.15988569,
            1.6378145,
            -0.52646613,
            -0.33248982,
            -0.9926947,
            0.9401294,
        );
    let filter_design = biquad_all_pass(0.05, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_all_pass_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_all_pass(0.05, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.97889376, -0.20436965),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(-1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.97414684, 0.22591569),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_peaking_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            1.0799961,
            -0.39453048,
            0.30883467,
            2.2107875,
            0.30964595,
            0.21083719,
            -0.97900414,
            0.6558901,
        );
    let filter_design = biquad_peaking(0.05, 2.0, 9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_peaking_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_peaking(0.05, 2.0, 9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(1.0068554, 0.11143943),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(2.818383, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(1.0084102, -0.12337835),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_low_shelf_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            1.0638064,
            -0.3645815,
            0.41876945,
            2.335848,
            0.56296855,
            0.7064077,
            -0.26949176,
            1.4586481,
        );
    let filter_design = biquad_low_shelf(0.05, 2.0, 9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_low_shelf_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_low_shelf(0.05, 2.0, 9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(2.818383, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(2.9234917, -0.17131974),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(-0.078315616, -1.6769763),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.9524704, -0.06288236),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_high_shelf_outputs_at_05() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            2.649338,
            -1.7413725,
            0.34729356,
            4.9222627,
            -1.1613007,
            -1.2866054,
            -3.8494499,
            1.4511895,
        );
    let filter_design = biquad_high_shelf(0.05, 2.0, 9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_high_shelf_response_at_05() -> array<bool, 5> {
    let filter_design = biquad_high_shelf(0.05, 2.0, 9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.96074754, 0.056300834),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(-0.078315616, 1.6769763),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(2.9461825, 0.19450776),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(2.818383, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_low_pass_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.7886232,
            0.07039873,
            -0.48870498,
            2.2143185,
            0.5913182,
            -0.9038683,
            0.046693552,
            -0.37938932,
        );
    let filter_design = biquad_low_pass(0.4, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_low_pass_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_low_pass(0.4, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(1.0000782, -0.005106438),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(1.0019884, -0.02585074),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(1.0427244, -0.13034055),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_high_pass_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.08325717,
            -0.32559648,
            0.5847346,
            -0.49948084,
            -0.042483397,
            0.5979413,
            -0.89519465,
            1.0471117,
        );
    let filter_design = biquad_high_pass(0.4, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_high_pass_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_high_pass(0.4, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(-0.000104272935, 0.00000053242167),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(-0.0026536267, 0.000068462075),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(-0.05810904, 0.00726363),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_band_pass_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.1281196,
            -0.24480225,
            0.15397035,
            0.28516242,
            -0.5488348,
            0.305927,
            -0.15149888,
            0.08227753,
        );
    let filter_design = biquad_band_pass(0.4, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_band_pass_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_band_pass(0.4, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.000026070953, 0.0051059057),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.0006651683, 0.025782278),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.015384615, 0.12307692),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(0.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_notch_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.8718804,
            -0.25519776,
            0.096029654,
            1.7148376,
            0.5488348,
            -0.305927,
            -0.84850115,
            0.66772246,
        );
    let filter_design = biquad_notch(0.4, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_notch_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_notch(0.4, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.99997395, -0.0051059057),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.9993348, -0.025782278),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.9846154, -0.12307692),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_all_pass_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.74376076,
            -0.0103955,
            -0.057940695,
            1.4296751,
            1.0976696,
            -0.611854,
            -0.69700223,
            0.5854449,
        );
    let filter_design = biquad_all_pass(0.4, 2.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_all_pass_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_all_pass(0.4, 2.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.99994785, -0.010211811),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.9986697, -0.051564556),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.9692308, -0.24615385),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_peaking_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.8723314,
            -0.27046973,
            0.12499623,
            1.7043738,
            0.49113113,
            -0.20345205,
            -0.90504164,
            0.6539403,
        );
    let filter_design = biquad_peaking(0.4, 2.0, -9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_peaking_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_peaking(0.4, 2.0, -9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.9999526, -0.005530158),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.99879193, -0.027892128),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.9727862, -0.1296819),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_low_shelf_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.4143721,
            -0.36941564,
            0.40232924,
            0.46412054,
            0.005395905,
            0.20264524,
            -0.73825634,
            0.8239834,
        );
    let filter_design = biquad_low_shelf(0.4, 2.0, -9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_low_shelf_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_low_shelf(0.4, 2.0, -9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(0.3548134, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(0.35477707, 0.0009492393),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(0.35388964, 0.0048089596),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(0.33497548, 0.02456332),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

@expects(array<bool, 8>(true, true, true, true, true, true, true, true))
fn test_high_shelf_outputs_at_4() -> array<bool, 8> {
    var samples = array(1.0, -0.5, 0.25, 2.0, 0.0, 0.0, -1.0, 0.75);
    var expected = array(
            0.8562676,
            -0.09289901,
            -0.27200136,
            2.0996425,
            0.5698259,
            -0.7872331,
            -0.31975147,
            0.21919452,
        );
    let filter_design = biquad_high_shelf(0.4, 2.0, -9.0);
    var state = BiquadState_f32();
    var matches: array<bool, 8>;
    for(var i = 0u; i < 8u; i++) {
        let output = biquad_step_f32(filter_design, &state, samples[i]);
        matches[i] = approx_eq_abs_f32(output, expected[i], output_tolerance);
    }
    return matches;
}

@expects(array<bool, 5>(true, true, true, true, true))
fn test_high_shelf_response_at_4() -> array<bool, 5> {
    let filter_design = biquad_high_shelf(0.4, 2.0, -9.0);
    return array(
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.0),
                    vec2f(1.0, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.01),
                    vec2f(1.0000952, -0.0026758488),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.05),
                    vec2f(1.0024252, -0.013621824),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.2),
                    vec2f(1.0535569, -0.077255964),
                    response_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    biquad_response(filter_design, 0.5),
                    vec2f(0.3548134, 0.0),
                    response_tolerance,
                    0.0,
                ),
            ),
        );
}

// Each channel gets a different multiple of the scalar test's first samples,
// so its outputs are the same multiples of the reference.
@expects(vec2<bool>(true))
fn test_biquad_step_vec2f() -> vec2<bool> {
    let scale = vec2f(1.0, -2.0);
    let filter_design = biquad_low_shelf(0.05, 2.0, 9.0);
    var state = BiquadState_vec2f();
    _ = biquad_step_vec2f(filter_design, &state, 1.0 * scale);
    _ = biquad_step_vec2f(filter_design, &state, -0.5 * scale);
    let output = biquad_step_vec2f(filter_design, &state, 0.25 * scale);
    return approx_eq_each_vec2f(output, 0.41876945 * scale, 4.0 * output_tolerance, 0.0);
}

// Each channel gets a different multiple of the scalar test's first samples,
// so its outputs are the same multiples of the reference.
@expects(vec3<bool>(true))
fn test_biquad_step_vec3f() -> vec3<bool> {
    let scale = vec3f(1.0, -2.0, 0.5);
    let filter_design = biquad_low_shelf(0.05, 2.0, 9.0);
    var state = BiquadState_vec3f();
    _ = biquad_step_vec3f(filter_design, &state, 1.0 * scale);
    _ = biquad_step_vec3f(filter_design, &state, -0.5 * scale);
    let output = biquad_step_vec3f(filter_design, &state, 0.25 * scale);
    return approx_eq_each_vec3f(output, 0.41876945 * scale, 4.0 * output_tolerance, 0.0);
}

// Each channel gets a different multiple of the scalar test's first samples,
// so its outputs are the same multiples of the reference.
@expects(vec4<bool>(true))
fn test_biquad_step_vec4f() -> vec4<bool> {
    let scale = vec4f(1.0, -2.0, 0.5, 4.0);
    let filter_design = biquad_low_shelf(0.05, 2.0, 9.0);
    var state = BiquadState_vec4f();
    _ = biquad_step_vec4f(filter_design, &state, 1.0 * scale);
    _ = biquad_step_vec4f(filter_design, &state, -0.5 * scale);
    let output = biquad_step_vec4f(filter_design, &state, 0.25 * scale);
    return approx_eq_each_vec4f(output, 0.41876945 * scale, 4.0 * output_tolerance, 0.0);
}

fn step_response(frequency: f32, count: u32) -> f32 {
    let low_pass = biquad_low_pass(frequency, 0.70710678);
    var state = BiquadState_f32();
    var output = 0.0;
    for(var i = 0u; i < count; i++) {
        output = biquad_step_f32(low_pass, &state, 1.0);
    }
    return output;
}

// A constant signal through very low cutoffs, stopped while the output still
// moves. The tolerances are twice the documented errors for a constant.
@expects(vec3<bool>(true))
fn test_low_cutoff_accuracy() -> vec3<bool> {
    return vec3(
            approx_eq_abs_f32(step_response(0.001, 500u), 0.9790121, 2e-5),
            approx_eq_abs_f32(step_response(0.0001, 5000u), 0.97935635, 2e-4),
            approx_eq_abs_f32(step_response(0.00001, 20000u), 0.42149657, 2e-3),
        );
}

// The response is as accurate at a low cutoff, an octave to each side of it.
@expects(vec4<bool>(true))
fn test_low_cutoff_response() -> vec4<bool> {
    let low_pass = biquad_low_pass(0.00001, 0.70710678);
    let actual = vec4f(biquad_response(low_pass, 0.000005), biquad_response(low_pass, 0.00002));
    return approx_eq_each_vec4f(
            actual,
            vec4f(0.7058824, -0.66551226, -0.1764706, -0.16637807),
            1e-6,
            0.0,
        );
}

// Starting from the settled state of a constant leaves it unchanged.
@expects(vec2f(3.0, 3.0))
fn test_settled_state() -> vec2f {
    let low_pass = biquad_low_pass(0.01, 0.5);
    var state = BiquadState_f32(0.0, 3.0);
    let first = biquad_step_f32(low_pass, &state, 3.0);
    return vec2f(first, biquad_step_f32(low_pass, &state, 3.0));
}

// The same samples with alternate signs, at a frequency as far below 0.5. The
// output of the high pass alternates as it settles.
@expects(vec2<bool>(true))
fn test_high_cutoff_accuracy() -> vec2<bool> {
    var outputs: vec2f;
    var counts = array(500u, 5000u);
    var frequencies = array(0.499, 0.4999);
    for(var j = 0u; j < 2u; j++) {
        let high_pass = biquad_high_pass(frequencies[j], 0.70710678);
        var state = BiquadState_f32();
        for(var i = 0u; i < counts[j]; i++) {
            outputs[j] = biquad_step_f32(high_pass, &state, select(1.0, -1.0, (i & 1u) == 1u));
        }
    }
    return vec2(
            approx_eq_abs_f32(outputs.x, -0.97900707, 2e-5),
            approx_eq_abs_f32(outputs.y, -0.9793057, 2e-4),
        );
}

// A repeatable sequence of 1 and -1 without a pattern that a filter could
// follow.
fn coin(i: u32) -> f32 {
    return select(-1.0, 1.0, (countOneBits(i * 0x9e3779b9u) & 1u) == 1u);
}

// Runs a filter over 300,000 samples of 1 and -1. Returns the largest
// low-pass output, then the largest low-, band- and high-pass outputs over 64
// more samples.
fn long_run(frequency: f32, q: f32) -> vec4f {
    let low_pass = biquad_low_pass(frequency, q);
    let band_pass = biquad_band_pass(frequency, q);
    let high_pass = biquad_high_pass(frequency, q);
    var state = BiquadState_f32();
    var largest = vec4f();
    for(var i = 0u; i < 300000u; i++) {
        largest.x = max(largest.x, abs(biquad_step_f32(low_pass, &state, coin(i))));
    }
    for(var i = 300000u; i < 300064u; i++) {
        // The three filters share a state, so step copies of it.
        var for_band = state;
        var for_high = state;
        let outputs = vec3f(
                biquad_step_f32(low_pass, &state, coin(i)),
                biquad_step_f32(band_pass, &for_band, coin(i)),
                biquad_step_f32(high_pass, &for_high, coin(i)),
            );
        largest = max(largest, vec4f(0.0, abs(outputs)));
    }
    return largest;
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_0() -> vec4<bool> {
    return long_run(0.4999, 0.5) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_1() -> vec4<bool> {
    return long_run(0.49995, 0.8) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_2() -> vec4<bool> {
    return long_run(0.49999, 0.5) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_3() -> vec4<bool> {
    return long_run(0.49999, 0.6) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_4() -> vec4<bool> {
    return long_run(0.49999, 1.0) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_5() -> vec4<bool> {
    return long_run(0.49999, 1000.0) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_6() -> vec4<bool> {
    return long_run(0.4999999, 0.001) < vec4f(4.0);
}

// Rounding must not build up. These filters respond to such samples with at
// most about 2, so 4 leaves room and still catches growth.
@expects(vec4<bool>(true))
fn test_long_run_7() -> vec4<bool> {
    return long_run(0.0000001, 1000.0) < vec4f(4.0);
}

// Three very different filters take turns at every sample, on one state. They
// cross 0.25, where the calculation changes. Exact arithmetic gives a largest
// output of 13.965372, from `misc/tools/references/signal/signal.py`.
@expects(true)
fn test_rapid_changes() -> bool {
    let filters = array(
            biquad_low_pass(0.0001, 0.5),
            biquad_low_pass(0.49999, 2.0),
            biquad_low_pass(0.3, 4.0),
        );
    var state = BiquadState_f32();
    var largest = 0.0;
    var next = 0u;
    for(var i = 0u; i < 300000u; i++) {
        largest = max(largest, abs(biquad_step_f32(filters[next], &state, coin(i))));
        next = select(next + 1u, 0u, next == 2u);
    }
    return approx_eq_abs_f32(largest, 13.965372, 1e-3);
}

// Opposite gains cancel, so an impulse passes unchanged.
@expects(vec4<bool>(true))
fn test_peaking_opposite_gains() -> vec4<bool> {
    let up = biquad_peaking(0.3, 0.8, 12.0);
    let down = biquad_peaking(0.3, 0.8, -12.0);
    var first = BiquadState_f32();
    var second = BiquadState_f32();
    var out: vec4f;
    for(var i = 0u; i < 4u; i++) {
        out[i] = biquad_step_f32(down, &second, biquad_step_f32(up, &first, f32(i == 0u)));
    }
    return approx_eq_each_vec4f(out, vec4f(1.0, 0.0, 0.0, 0.0), output_tolerance, 0.0);
}

// Opposite gains cancel, so an impulse passes unchanged.
@expects(vec4<bool>(true))
fn test_low_shelf_opposite_gains() -> vec4<bool> {
    let up = biquad_low_shelf(0.3, 0.8, 12.0);
    let down = biquad_low_shelf(0.3, 0.8, -12.0);
    var first = BiquadState_f32();
    var second = BiquadState_f32();
    var out: vec4f;
    for(var i = 0u; i < 4u; i++) {
        out[i] = biquad_step_f32(down, &second, biquad_step_f32(up, &first, f32(i == 0u)));
    }
    return approx_eq_each_vec4f(out, vec4f(1.0, 0.0, 0.0, 0.0), output_tolerance, 0.0);
}

// Opposite gains cancel, so an impulse passes unchanged.
@expects(vec4<bool>(true))
fn test_high_shelf_opposite_gains() -> vec4<bool> {
    let up = biquad_high_shelf(0.3, 0.8, 12.0);
    let down = biquad_high_shelf(0.3, 0.8, -12.0);
    var first = BiquadState_f32();
    var second = BiquadState_f32();
    var out: vec4f;
    for(var i = 0u; i < 4u; i++) {
        out[i] = biquad_step_f32(down, &second, biquad_step_f32(up, &first, f32(i == 0u)));
    }
    return approx_eq_each_vec4f(out, vec4f(1.0, 0.0, 0.0, 0.0), output_tolerance, 0.0);
}

// The documented relative error, 2^-19.
const q_tolerance = 1.0 / 524288.0;

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_butterworth_q() -> array<bool, 6> {
    return array(
            approx_eq_rel_f32(butterworth_q(0u, 2u), 0.70710677, q_tolerance),
            approx_eq_rel_f32(butterworth_q(0u, 4u), 0.5411961, q_tolerance),
            approx_eq_rel_f32(butterworth_q(1u, 4u), 1.306563, q_tolerance),
            approx_eq_rel_f32(butterworth_q(0u, 6u), 0.5176381, q_tolerance),
            approx_eq_rel_f32(butterworth_q(1u, 6u), 0.70710677, q_tolerance),
            approx_eq_rel_f32(butterworth_q(2u, 6u), 1.9318516, q_tolerance),
        );
}

// A fourth-order Butterworth low pass has magnitude `1 / sqrt(1 + (T / T0)^8)`
// with `T = tan(π frequency)`. With the cutoff at 0.25, `T0` is 1, and at a
// frequency of 0.375, `T` is `1 + sqrt(2)`. Two responses of magnitude up to
// 1.31, each within 2e-6, give 4e-6.
@expects(vec3<bool>(true))
fn test_butterworth_chain() -> vec3<bool> {
    let first = biquad_low_pass(0.25, butterworth_q(0u, 4u));
    let second = biquad_low_pass(0.25, butterworth_q(1u, 4u));
    var gains: vec3f;
    var at = array(0.125, 0.25, 0.375);
    for(var i = 0u; i < 3u; i++) {
        gains[i] = complex_abs_vec2f(
                complex_mul_vec2f(biquad_response(first, at[i]), biquad_response(second, at[i])),
            );
    }
    return approx_eq_each_vec3f(gains, vec3f(0.9995669, 0.70710677, 0.029424505), 4e-6, 0.0);
}
