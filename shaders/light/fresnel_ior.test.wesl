// Generated from src/shaders/light/fresnel_ior.test.wesl.j2. Do not edit.
import nibe_gpu::light::fresnel::{
    f0_from_ior_f32,
    f0_from_ior_vec3f,
    ior_from_f0_f32,
    ior_from_f0_vec3f
};
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

// The tolerances allow a few rounding steps in one division, a square root
// and a square, including the less accurate division of fast math.

@expects(vec4<bool>(true))
fn test_f0_from_ior_f32() -> vec4<bool> {
    let got = vec4f(
            // Glass in air.
            f0_from_ior_f32(1.5),
            // Light inside the glass sees the same reflectance.
            f0_from_ior_f32(1.0 / 1.5),
            // (2 / 4)^2.
            f0_from_ior_f32(3.0),
            // No change of index, no reflection.
            f0_from_ior_f32(1.0),
        );
    return approx_eq_each_vec4f(got, vec4f(0.04, 0.04, 0.25, 0.0), 1e-7, 1e-6);
}

@expects(vec3<bool>(true))
fn test_f0_from_ior_channels_vec3f() -> vec3<bool> {
    // (0.33 / 2.33)^2 for water's index of about 1.33.
    let got = f0_from_ior_vec3f(vec3f(3.0, 1.5, 1.33));
    return approx_eq_each_vec3f(got, vec3f(0.25, 0.04, 0.020059312), 1e-7, 1e-6);
}

@expects(vec4<bool>(true))
fn test_ior_from_f0_f32() -> vec4<bool> {
    let got = vec4f(
            ior_from_f0_f32(0.04),
            // (1 + 0.5) / (1 - 0.5).
            ior_from_f0_f32(0.25),
            ior_from_f0_f32(0.0),
            // (1 + 0.9) / (1 - 0.9), near the singularity at 1.
            ior_from_f0_f32(0.81),
        );
    return approx_eq_each_vec4f(got, vec4f(1.5, 3.0, 1.0, 19.0), 1e-7, 1e-5);
}

@expects(vec3<bool>(true))
fn test_ior_from_f0_channels_vec3f() -> vec3<bool> {
    let got = ior_from_f0_vec3f(vec3f(0.25, 0.04, 0.0));
    return approx_eq_each_vec3f(got, vec3f(3.0, 1.5, 1.0), 1e-7, 1e-6);
}

@expects(vec3<bool>(true))
fn test_ior_round_trip_vec3f() -> vec3<bool> {
    // Indices of diamond, glass and water survive conversion to `f0` and back.
    let ior = vec3f(2.42, 1.5, 1.33);
    return approx_eq_each_vec3f(ior_from_f0_vec3f(f0_from_ior_vec3f(ior)), ior, 0.0, 1e-5);
}

@expects(vec2<bool>(true))
fn test_ior_from_f0_near_one_f32() -> vec2<bool> {
    // For $`F_0 = 1 - \epsilon`$ the index is about $`4/\epsilon - 2`$. The
    // inputs are $`1 - 2^{-24}`$, the largest `f32` below 1, and
    // $`1 - 2^{-20}`$, and the expected values come from a 50-digit
    // evaluation.
    return vec2(
            approx_eq_f32(ior_from_f0_f32(0.999999940395355224609375), 67108862.0, 0.0, 1e-6),
            approx_eq_f32(ior_from_f0_f32(0.99999904632568359375), 4194302.0, 0.0, 1e-6),
        );
}

@expects(vec3<bool>(true))
fn test_ior_from_f0_near_one_vec3f() -> vec3<bool> {
    let got = ior_from_f0_vec3f(vec3f(0.999999940395355224609375, 0.99999904632568359375, 0.25));
    return approx_eq_each_vec3f(got, vec3f(67108862.0, 4194302.0, 3.0), 0.0, 1e-6);
}
