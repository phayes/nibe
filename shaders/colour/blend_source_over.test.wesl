// Generated from src/shaders/colour/blend_source_over.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::source_over;

// The partial-opacity cases use binary fractions whose products and sums
// are exact in `f32`. An all-zero source and an opaque source each copy one
// input exactly, even for values such as 0.3 that round when stored.

@expects(vec4f(0.625, 0.5, 0.625, 1.0))
fn test_source_over_opaque_backdrop() -> vec4f {
    // Source alpha 0.5 leaves half the opaque backdrop visible.
    // (0.5, 0.25, 0.125, 0.5) + (0.25, 0.5, 1, 1) * 0.5 gives alpha 1.
    return source_over(vec4f(0.5, 0.25, 0.125, 0.5), vec4f(0.25, 0.5, 1.0, 1.0));
}

@expects(vec4f(0.5, 0.1875, 0.25, 0.625))
fn test_source_over_translucent_backdrop() -> vec4f {
    // Source alpha 0.25 leaves a backdrop weight of 0.75.
    // (0.125, 0, 0.25, 0.25) + (0.5, 0.25, 0, 0.5) * 0.75 gives combined
    // alpha 0.25 + 0.5 * 0.75 = 0.625. Swapping layers changes the RGB values.
    return source_over(vec4f(0.125, 0.0, 0.25, 0.25), vec4f(0.5, 0.25, 0.0, 0.5));
}

@expects(vec4f(0.3, 0.6, 0.9, 1.0))
fn test_source_over_opaque_source() -> vec4f {
    // Alpha 1 hides the backdrop and preserves the source exactly.
    return source_over(vec4f(0.3, 0.6, 0.9, 1.0), vec4f(0.7, 0.2, 0.4, 0.8));
}

@expects(vec4f(0.7, 0.2, 0.4, 0.8))
fn test_source_over_transparent_source() -> vec4f {
    // An all-zero source adds nothing and leaves the full backdrop unchanged.
    return source_over(vec4f(0.0), vec4f(0.7, 0.2, 0.4, 0.8));
}

@expects(vec4f(0.75, 0.75, 0.875, 1.0))
fn test_source_over_zero_alpha_adds_light() -> vec4f {
    // Zero source alpha keeps the full backdrop and adds the source colour.
    // (0.25, 0.5, 0.125, 0) + (0.5, 0.25, 0.75, 1) * 1 = (0.75, 0.75, 0.875, 1).
    return source_over(vec4f(0.25, 0.5, 0.125, 0.0), vec4f(0.5, 0.25, 0.75, 1.0));
}

@expects(vec4f(4.0, 4.5, 0.5, 1.0))
fn test_source_over_hdr() -> vec4f {
    // HDR channels keep values above 1 without clamping.
    // (2, 0.5, 0, 0.5) + (4, 8, 1, 1) * 0.5 = (4, 4.5, 0.5, 1).
    return source_over(vec4f(2.0, 0.5, 0.0, 0.5), vec4f(4.0, 8.0, 1.0, 1.0));
}
