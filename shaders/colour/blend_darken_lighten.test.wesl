// Generated from src/shaders/colour/blend_darken_lighten.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_darken_f32,
    blend_darken_vec3f,
    blend_lighten_f32,
    blend_lighten_vec3f
};

// Both modes copy an input value for each channel. No rounding occurs
// when choosing between the stored values, so equality is exact.

@expects(vec4f(0.25, 0.25, 0.5, -1.0))
fn test_blend_darken_f32() -> vec4f {
    return vec4(
            // Swapping the inputs keeps the minimum at 0.25. A tie keeps 0.5.
            blend_darken_f32(0.25, 0.75),
            blend_darken_f32(0.75, 0.25),
            blend_darken_f32(0.5, 0.5),
            // The minimum stays at -1 without clamping.
            blend_darken_f32(-1.0, 2.0),
        );
}

@expects(vec3f(0.2, 0.3, 0.5))
fn test_blend_darken_vec3f() -> vec3f {
    // Red comes from the source (0.2), green from below (0.3). Blue ties at 0.5.
    return blend_darken_vec3f(vec3f(0.2, 0.9, 0.5), vec3f(0.6, 0.3, 0.5));
}

@expects(vec4f(0.75, 0.75, 0.5, 2.0))
fn test_blend_lighten_f32() -> vec4f {
    return vec4(
            // Swapping the inputs keeps the maximum at 0.75. A tie keeps 0.5.
            blend_lighten_f32(0.25, 0.75),
            blend_lighten_f32(0.75, 0.25),
            blend_lighten_f32(0.5, 0.5),
            // The maximum stays at 2 without clamping.
            blend_lighten_f32(-1.0, 2.0),
        );
}

@expects(vec3f(0.6, 0.9, 0.5))
fn test_blend_lighten_vec3f() -> vec3f {
    // Red comes from below (0.6), green from the source (0.9). Blue ties at 0.5.
    return blend_lighten_vec3f(vec3f(0.2, 0.9, 0.5), vec3f(0.6, 0.3, 0.5));
}
