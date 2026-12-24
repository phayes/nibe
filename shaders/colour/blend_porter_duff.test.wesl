// Generated from src/shaders/colour/blend_porter_duff.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{plus_lighter, source_atop, source_in, source_out, source_xor};

// Unless noted, inputs are binary fractions whose products and sums are exact
// in `f32`. The main case for each operator uses alphas 0.75 and 0.375. These
// and their complements, 0.25 and 0.625, all differ, so using the wrong weight
// for either layer changes the result.

@expects(vec4f(0.09375, 0.28125, 0.1875, 0.28125))
fn test_source_in() -> vec4f {
    // (0.25, 0.75, 0.5, 0.75) * 0.375.
    return source_in(vec4f(0.25, 0.75, 0.5, 0.75), vec4f(0.125, 0.0, 0.25, 0.375));
}

@expects(vec4f(0.3, 0.6, 0.7, 0.8))
fn test_source_in_opaque_backdrop() -> vec4f {
    // An opaque backdrop keeps the source exactly, even when it needs rounding.
    return source_in(vec4f(0.3, 0.6, 0.7, 0.8), vec4f(0.1, 0.2, 0.9, 1.0));
}

@expects(vec4f(0.15625, 0.46875, 0.3125, 0.46875))
fn test_source_out() -> vec4f {
    // (0.25, 0.75, 0.5, 0.75) * (1 - 0.375).
    return source_out(vec4f(0.25, 0.75, 0.5, 0.75), vec4f(0.125, 0.0, 0.25, 0.375));
}

@expects(vec4f(0.3, 0.6, 0.7, 0.8))
fn test_source_out_transparent_backdrop() -> vec4f {
    return source_out(vec4f(0.3, 0.6, 0.7, 0.8), vec4f(0.0));
}

@expects(vec4f(0.0))
fn test_source_out_opaque_backdrop() -> vec4f {
    return source_out(vec4f(0.3, 0.6, 0.7, 0.8), vec4f(0.1, 0.2, 0.9, 1.0));
}

@expects(vec4f(0.125, 0.28125, 0.25, 0.375))
fn test_source_atop() -> vec4f {
    // Red: 0.25 * 0.375 + 0.125 * (1 - 0.75). Green: 0.75 * 0.375 + 0.
    // Blue: 0.5 * 0.375 + 0.25 * 0.25. Alpha stays 0.375.
    return source_atop(vec4f(0.25, 0.75, 0.5, 0.75), vec4f(0.125, 0.0, 0.25, 0.375));
}

@expects(0.9)
fn test_source_atop_keeps_backdrop_alpha() -> f32 {
    // Applying the formula to alpha, 0.1 * 0.9 + 0.9 * (1 - 0.1), rounds to
    // 0.8999999 in `f32`. The backdrop's alpha must come back exactly.
    return source_atop(vec4f(0.05, 0.02, 0.1, 0.1), vec4f(0.1, 0.2, 0.8, 0.9)).a;
}

@expects(vec4f(0.7, 0.2, 0.4, 0.8))
fn test_source_atop_transparent_source() -> vec4f {
    return source_atop(vec4f(0.0), vec4f(0.7, 0.2, 0.4, 0.8));
}

@expects(vec4f(0.0))
fn test_source_atop_transparent_backdrop() -> vec4f {
    return source_atop(vec4f(0.3, 0.6, 0.7, 0.8), vec4f(0.0));
}

@expects(vec4f(0.1875, 0.46875, 0.375, 0.5625))
fn test_source_xor() -> vec4f {
    // Red: 0.25 * 0.625 + 0.125 * 0.25. Green: 0.75 * 0.625 + 0.
    // Blue: 0.5 * 0.625 + 0.25 * 0.25. Alpha: 0.75 * 0.625 + 0.375 * 0.25.
    return source_xor(vec4f(0.25, 0.75, 0.5, 0.75), vec4f(0.125, 0.0, 0.25, 0.375));
}

@expects(vec4f(0.0))
fn test_source_xor_opaque_layers() -> vec4f {
    return source_xor(vec4f(0.3, 0.6, 0.7, 1.0), vec4f(0.1, 0.2, 0.9, 1.0));
}

@expects(vec4f(0.3, 0.6, 0.7, 0.8))
fn test_source_xor_transparent_backdrop() -> vec4f {
    return source_xor(vec4f(0.3, 0.6, 0.7, 0.8), vec4f(0.0));
}

@expects(vec4f(0.375, 0.75, 0.75, 1.0))
fn test_plus_lighter() -> vec4f {
    // No component exceeds 1, so this is the plain sum.
    return plus_lighter(vec4f(0.25, 0.75, 0.5, 0.75), vec4f(0.125, 0.0, 0.25, 0.25));
}

@expects(vec4f(1.0, 0.75, 1.0, 1.0))
fn test_plus_lighter_limits_each_component() -> vec4f {
    // The sums are 1.25, 0.75, 1.5 and 1.75. Green stays below the limit.
    return plus_lighter(vec4f(0.75, 0.25, 0.75, 0.75), vec4f(0.5, 0.5, 0.75, 1.0));
}

@expects(vec4f(0.5, 0.75, 0.625, 0.5))
fn test_plus_lighter_zero_alpha_adds_light() -> vec4f {
    return plus_lighter(vec4f(0.25, 0.5, 0.125, 0.0), vec4f(0.25, 0.25, 0.5, 0.5));
}
