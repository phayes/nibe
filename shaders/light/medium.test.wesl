// Generated from src/shaders/light/medium.test.wesl.j2. Do not edit.
import nibe_gpu::light::medium::{beer_lambert, optical_depth_from_opacity};
import nibe_gpu::math::float::comparison::{approx_eq_rel_f32, approx_eq_rel_vec2f};

// Python 3.14.8 math.exp, math.expm1 and math.log1p in double precision.
// Allow for the stable functions' relative error and reference rounding.
// WGSL exp allows 3 + 2 * abs(x) ULP, so the tolerance grows with depth.

// WGSL can round 1 minus a tiny positive number in either direction.
const below_one: f32 = 0.999999940395355224609375;

@expects(true)
fn test_medium_vacuum() -> bool {
    let weights = beer_lambert(0.0);
    return weights.transmittance == 1.0 && weights.opacity == 0.0;
}

@expects(true)
fn test_medium_thin_segment() -> bool {
    // At 2^-30, subtracting the rounded transmittance from one would
    // give either zero or 2^-24. Both lose the hit probability.
    let weights = beer_lambert(0.000000000931322574615478515625);
    return (weights.transmittance == 1.0 || weights.transmittance == below_one)
        && weights.opacity > 0.0 && approx_eq_rel_f32(weights.opacity, 9.313225741818e-10, 1e-6);
}

@expects(vec2<bool>(true))
fn test_medium_thin_segment_corrections() -> vec2<bool> {
    // At 2^-12 the quadratic terms matter in both directions.
    let x = 0.000244140625;
    return vec2<bool>(
            approx_eq_rel_f32(beer_lambert(x).opacity, 0.0002441108251028, 1.1e-6),
            approx_eq_rel_f32(optical_depth_from_opacity(x), 0.0002441704321739, 1.1e-6),
        );
}

@expects(vec4<bool>(true))
fn test_medium_partial_visibility() -> vec4<bool> {
    let a = beer_lambert(0.25);
    let b = beer_lambert(0.5);
    let c = beer_lambert(0.500000059604644775390625); // Next f32 above 0.5.
    let d = beer_lambert(1.3862943611198906);
    return vec4<bool>(
            approx_eq_rel_vec2f(
                vec2f(a.transmittance, a.opacity),
                vec2f(0.7788007831, 0.2211992169),
                1.1e-6,
            ),
            approx_eq_rel_vec2f(
                vec2f(b.transmittance, b.opacity),
                vec2f(0.6065306597, 0.3934693403),
                1.1e-6,
            ),
            approx_eq_rel_vec2f(
                vec2f(c.transmittance, c.opacity),
                vec2f(0.6065306236, 0.3934693764),
                2e-6,
            ),
            approx_eq_rel_vec2f(vec2f(d.transmittance, d.opacity), vec2f(0.25, 0.75), 2e-6),
        );
}

@expects(true)
fn test_medium_thick_segment() -> bool {
    // Opacity can round to one while the transmitted fraction is still normal.
    let weights = beer_lambert(20.0);
    return (weights.opacity == 1.0 || weights.opacity == below_one)
        && approx_eq_rel_f32(weights.transmittance, 2.0611536224e-9, 6e-6);
}

@expects(true)
fn test_medium_near_underflow() -> bool {
    // exp(-87.25) is still normal. Scale by 2^126 before comparing so
    // the error and the tolerance stay above the subnormal range.
    let weights = beer_lambert(87.25);
    return (weights.opacity == 1.0 || weights.opacity == below_one)
        && approx_eq_rel_f32(ldexp(weights.transmittance, 126), 1.090400162636, 2.2e-5);
}

@expects(true)
fn test_medium_extinction_limit() -> bool {
    let at_cutoff = beer_lambert(88.0);
    let thick = beer_lambert(1152921504606846976.0);
    return at_cutoff.transmittance == 0.0 && at_cutoff.opacity == 1.0 && thick.transmittance == 0.0
        && thick.opacity == 1.0;
}

@expects(vec4<bool>(true))
fn test_medium_optical_depth_from_opacity() -> vec4<bool> {
    // The final input is the largest f32 below 1. Its depth is 24 ln(2).
    return vec4<bool>(
            optical_depth_from_opacity(0.0) == 0.0,
            approx_eq_rel_f32(optical_depth_from_opacity(1e-8), 1e-8, 1e-6),
            approx_eq_rel_f32(optical_depth_from_opacity(0.5), 0.69314718056, 1.1e-6),
            approx_eq_rel_f32(optical_depth_from_opacity(below_one), 16.6355323334, 1e-6),
        );
}
