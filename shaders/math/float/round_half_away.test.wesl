// Generated from src/shaders/math/float/round_half_away.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::rounding::round_half_away_f32;

import nibe_gpu::math::float::rounding::round_half_away_vec2f;

import nibe_gpu::math::float::rounding::round_half_away_vec3f;

import nibe_gpu::math::float::rounding::round_half_away_vec4f;

// Each row contains (`value`, expected result) for one component. Expected
// results are fixed literals, and zero accepts either sign.
//
// Exact halfway values round away from zero, for positive and negative inputs.

// Values just short of halfway round toward zero. These catch accidental
// rounding up caused by adding `0.5` before rounding down.

// Zero and integers stay unchanged; a fraction beyond halfway rounds away
// from zero.

// Near 2^23, the largest representable half-integers still round away from
// zero. Larger values are already integers and must stay unchanged.

// The largest finite positive and negative values stay unchanged. A tiny
// value rounds to zero, and a large halfway value rounds up.

@expects(vec4f(0.0, 0.0, 1.0, -1.0))
fn test_round_half_away_below_half_f32() -> vec4f {
    return vec4f(
            round_half_away_f32(0.49999997),
            round_half_away_f32(-0.49999997),
            round_half_away_f32(1.4999999),
            round_half_away_f32(-1.4999999),
        );
}

@expects(vec2f(0.0, 0.0))
fn test_round_half_away_below_half_vec2f() -> vec2f {
    return round_half_away_vec2f(vec2f(0.49999997, -0.49999997));
}

@expects(vec3f(0.0, 0.0, 1.0))
fn test_round_half_away_below_half_vec3f() -> vec3f {
    return round_half_away_vec3f(vec3f(0.49999997, -0.49999997, 1.4999999));
}

@expects(vec4f(0.0, 0.0, 1.0, -1.0))
fn test_round_half_away_below_half_vec4f() -> vec4f {
    return round_half_away_vec4f(vec4f(0.49999997, -0.49999997, 1.4999999, -1.4999999));
}

@expects(vec4f(3.4028234e38, -3.4028234e38, 0.0, 4194304.0))
fn test_round_half_away_extremes_f32() -> vec4f {
    return vec4f(
            round_half_away_f32(3.4028234e38),
            round_half_away_f32(-3.4028234e38),
            round_half_away_f32(1.0e-30),
            round_half_away_f32(4194303.5),
        );
}

@expects(vec2f(3.4028234e38, -3.4028234e38))
fn test_round_half_away_extremes_vec2f() -> vec2f {
    return round_half_away_vec2f(vec2f(3.4028234e38, -3.4028234e38));
}

@expects(vec3f(3.4028234e38, -3.4028234e38, 0.0))
fn test_round_half_away_extremes_vec3f() -> vec3f {
    return round_half_away_vec3f(vec3f(3.4028234e38, -3.4028234e38, 1.0e-30));
}

@expects(vec4f(3.4028234e38, -3.4028234e38, 0.0, 4194304.0))
fn test_round_half_away_extremes_vec4f() -> vec4f {
    return round_half_away_vec4f(vec4f(3.4028234e38, -3.4028234e38, 1.0e-30, 4194303.5));
}

@expects(vec4f(1.0, -1.0, 3.0, -3.0))
fn test_round_half_away_halves_f32() -> vec4f {
    return vec4f(
            round_half_away_f32(0.5),
            round_half_away_f32(-0.5),
            round_half_away_f32(2.5),
            round_half_away_f32(-2.5),
        );
}

@expects(vec2f(1.0, -1.0))
fn test_round_half_away_halves_vec2f() -> vec2f {
    return round_half_away_vec2f(vec2f(0.5, -0.5));
}

@expects(vec3f(1.0, -1.0, 3.0))
fn test_round_half_away_halves_vec3f() -> vec3f {
    return round_half_away_vec3f(vec3f(0.5, -0.5, 2.5));
}

@expects(vec4f(1.0, -1.0, 3.0, -3.0))
fn test_round_half_away_halves_vec4f() -> vec4f {
    return round_half_away_vec4f(vec4f(0.5, -0.5, 2.5, -2.5));
}

@expects(vec4f(8388608.0, -8388608.0, 8388609.0, -16777215.0))
fn test_round_half_away_large_f32() -> vec4f {
    return vec4f(
            round_half_away_f32(8388607.5),
            round_half_away_f32(-8388607.5),
            round_half_away_f32(8388609.0),
            round_half_away_f32(-16777215.0),
        );
}

@expects(vec2f(8388608.0, -8388608.0))
fn test_round_half_away_large_vec2f() -> vec2f {
    return round_half_away_vec2f(vec2f(8388607.5, -8388607.5));
}

@expects(vec3f(8388608.0, -8388608.0, 8388609.0))
fn test_round_half_away_large_vec3f() -> vec3f {
    return round_half_away_vec3f(vec3f(8388607.5, -8388607.5, 8388609.0));
}

@expects(vec4f(8388608.0, -8388608.0, 8388609.0, -16777215.0))
fn test_round_half_away_large_vec4f() -> vec4f {
    return round_half_away_vec4f(vec4f(8388607.5, -8388607.5, 8388609.0, -16777215.0));
}

@expects(vec4f(0.0, 2.0, -7.0, -4.0))
fn test_round_half_away_ordinary_f32() -> vec4f {
    return vec4f(
            round_half_away_f32(0.0),
            round_half_away_f32(2.0),
            round_half_away_f32(-7.0),
            round_half_away_f32(-3.7),
        );
}

@expects(vec2f(0.0, 2.0))
fn test_round_half_away_ordinary_vec2f() -> vec2f {
    return round_half_away_vec2f(vec2f(0.0, 2.0));
}

@expects(vec3f(0.0, 2.0, -7.0))
fn test_round_half_away_ordinary_vec3f() -> vec3f {
    return round_half_away_vec3f(vec3f(0.0, 2.0, -7.0));
}

@expects(vec4f(0.0, 2.0, -7.0, -4.0))
fn test_round_half_away_ordinary_vec4f() -> vec4f {
    return round_half_away_vec4f(vec4f(0.0, 2.0, -7.0, -3.7));
}
