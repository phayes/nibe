// Generated from src/shaders/light/fresnel_schlick.test.wesl.j2. Do not edit.
import nibe_gpu::light::fresnel::{
    fresnel_schlick_f32,
    fresnel_schlick_f90_f32,
    fresnel_schlick_f90_vec3f,
    fresnel_schlick_vec3f
};

// The inputs below are sums of powers of two, so every intermediate value and
// result is exact in `f32`, in any evaluation order, and can be compared
// exactly. At `cos_theta = 0.5` the weight $`(1 - \cos\theta)^5`$ is 1/32, and
// at `0.75` it is 1/1024.

@expects(vec4f(0.04, 0.2734375, 0.50048828125, 1.0))
fn test_fresnel_schlick_angles_f32() -> vec4f {
    return vec4f(
            // Head-on, the reflectance is `f0` itself.
            fresnel_schlick_f32(1.0, 0.04),
            // 0.25 + 0.75 / 32.
            fresnel_schlick_f32(0.5, 0.25),
            // 0.5 + 0.5 / 1024.
            fresnel_schlick_f32(0.75, 0.5),
            // At grazing incidence everything reflects.
            fresnel_schlick_f32(0.0, 0.25),
        );
}

@expects(vec3f(0.2734375, 0.515625, 0.03125))
fn test_fresnel_schlick_channels_vec3f() -> vec3f {
    // Each channel uses its own `f0`: 0.25 + 0.75 / 32, 0.5 + 0.5 / 32, 1 / 32.
    return fresnel_schlick_vec3f(0.5, vec3f(0.25, 0.5, 0.0));
}

@expects(vec3f(1.0))
fn test_fresnel_schlick_grazing_vec3f() -> vec3f {
    return fresnel_schlick_vec3f(0.0, vec3f(0.25, 0.5, 0.75));
}

@expects(vec4f(0.25, 0.2578125, 0.5, 0.125))
fn test_fresnel_schlick_f90_angles_f32() -> vec4f {
    return vec4f(
            // Head-on, the reflectance is `f0`.
            fresnel_schlick_f90_f32(1.0, 0.25, 0.5),
            // 0.25 + (0.5 - 0.25) / 32.
            fresnel_schlick_f90_f32(0.5, 0.25, 0.5),
            // At grazing incidence the reflectance is `f90`.
            fresnel_schlick_f90_f32(0.0, 0.25, 0.5),
            // `f90` below `f0` makes the reflectance fall towards grazing angles.
            fresnel_schlick_f90_f32(0.0, 0.25, 0.125),
        );
}

@expects(vec3f(0.2578125, 0.515625, 0.5))
fn test_fresnel_schlick_f90_channels_vec3f() -> vec3f {
    // Channels: 0.25 + 0.25 / 32, 0.5 + 0.5 / 32, and equal `f0` and `f90`.
    return fresnel_schlick_f90_vec3f(0.5, vec3f(0.25, 0.5, 0.5), vec3f(0.5, 1.0, 0.5));
}

@expects(vec4f(0.2734375, 0.50048828125, 0.50048828125, 0.50048828125))
fn test_fresnel_schlick_f90_of_one_f32_vec3f() -> vec4f {
    // With `f90 = 1` the results equal the plain approximation's values above.
    let v = fresnel_schlick_f90_vec3f(0.75, vec3f(0.5), vec3f(1.0));
    return vec4f(fresnel_schlick_f90_f32(0.5, 0.25, 1.0), v);
}
