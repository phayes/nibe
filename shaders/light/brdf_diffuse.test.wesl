// Generated from src/shaders/light/brdf_diffuse.test.wesl.j2. Do not edit.
import nibe_gpu::light::brdf::{diffuse_lambert_f32, diffuse_lambert_vec3f};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec3f, approx_eq_each_vec4f};

// For each channel, the expected Lambertian BRDF is $`\mathrm{albedo}/\pi`$.
// Python 3.14.8 evaluated the expected decimal values in double precision.
//
// The relative tolerance of 1e-6 allows for rounding when computing
// $`1/\pi`$ and multiplying it by the albedo, including under fast math.

@expects(vec4<bool>(true))
fn test_diffuse_lambert_f32() -> vec4<bool> {
    let got = vec4f(
            // White reflects all the light, giving $`1/\pi`$.
            diffuse_lambert_f32(1.0),
            // Half the light is reflected, giving $`0.5/\pi`$.
            diffuse_lambert_f32(0.5),
            // Middle grey reflects 18%, giving $`0.18/\pi`$.
            diffuse_lambert_f32(0.18),
            // Black absorbs all the light, so the BRDF is zero.
            diffuse_lambert_f32(0.0),
        );
    return approx_eq_each_vec4f(got, vec4f(0.31830989, 0.15915494, 0.05729578, 0.0), 0.0, 1e-6);
}

@expects(vec3<bool>(true))
fn test_diffuse_lambert_channels_vec3f() -> vec3<bool> {
    // Distinct reflectances make a channel mix-up visible. In RGB order
    // the expected values are $`0.8/\pi`$, $`0.5/\pi`$ and $`0.18/\pi`$.
    let got = diffuse_lambert_vec3f(vec3f(0.8, 0.5, 0.18));
    return approx_eq_each_vec3f(got, vec3f(0.25464791, 0.15915494, 0.05729578), 0.0, 1e-6);
}
