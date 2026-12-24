// Generated from src/shaders/colour/blend_source_over_blended.test.wesl.j2. Do not edit.
import nibe_gpu::colour::blend::{
    blend_multiply_vec3f,
    plus_lighter,
    source_over_blended,
    unpremultiply
};
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec4f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};

// Unless noted, inputs are binary fractions whose products and sums are exact
// in `f32`.

@expects(vec4f(0.328125, 0.5390625, 0.5859375, 0.84375))
fn test_source_over_blended_translucent_layers() -> vec4f {
    // The source has weight 1 - 0.375, the backdrop 1 - 0.75, and `blended`
    // 0.75 * 0.375 = 0.28125.
    // Red: 0.25 * 0.625 + 0.125 * 0.25 + 0.5 * 0.28125.
    // Green: 0.75 * 0.625 + 0 + 0.25 * 0.28125.
    // Blue: 0.5 * 0.625 + 0.25 * 0.25 + 0.75 * 0.28125.
    // Alpha: 0.75 + 0.375 - 0.28125.
    return source_over_blended(
            vec4f(0.25, 0.75, 0.5, 0.75),
            vec4f(0.125, 0.0, 0.25, 0.375),
            vec3f(0.5, 0.25, 0.75),
        );
}

@expects(vec4<bool>(true))
fn test_source_over_blended_faint_layers() -> vec4<bool> {
    // Both layers have alpha k = 1/255, the smallest nonzero 8-bit alpha. Their
    // straight colours are (1, 0, 1) and (0, 1, 1), whose product is (0, 0, 1).
    // Red and green: k - k^2. Blue and alpha: 2k - k^2.
    // The relative tolerance covers the rounding of each step.
    let source = vec4f(0.00392156862745098, 0.0, 0.00392156862745098, 0.00392156862745098);
    let backdrop = vec4f(0.0, 0.00392156862745098, 0.00392156862745098, 0.00392156862745098);
    let blended = blend_multiply_vec3f(
            saturate(unpremultiply(source).rgb),
            saturate(unpremultiply(backdrop).rgb),
        );
    let expected = vec4f(
            0.0039061899269511725,
            0.0039061899269511725,
            0.007827758554402153,
            0.007827758554402153,
        );
    return approx_eq_each_vec4f(
            source_over_blended(source, backdrop, blended),
            expected,
            0.0,
            1e-6,
        );
}

@expects(vec4<bool>(true))
fn test_plus_lighter_cross_fade() -> vec4<bool> {
    // The example from the definition of `plus-lighter` in Compositing and
    // Blending Level 2: half-transparent red fades halfway into blue of the same
    // alpha. The straight result is halfway between them at the same alpha.
    let faded = plus_lighter(vec4f(0.25, 0.0, 0.0, 0.25), vec4f(0.0, 0.0, 0.25, 0.25));
    return approx_eq_each_vec4f(unpremultiply(faded), vec4f(0.5, 0.0, 0.5, 0.5), 0.0, 3.6e-7);
}

@expects(vec4f(0.5, 0.625, 0.125, 0.75))
fn test_source_over_blended_with_source_colour() -> vec4f {
    // Passing the source's straight colour (0.5, 1, 0.25) as `blended` gives
    // plain source-over: (0.25, 0.5, 0.125, 0.5) + (0.5, 0.25, 0, 0.5) * 0.5.
    return source_over_blended(
            vec4f(0.25, 0.5, 0.125, 0.5),
            vec4f(0.5, 0.25, 0.0, 0.5),
            vec3f(0.5, 1.0, 0.25),
        );
}

@expects(vec4f(0.3, 0.6, 0.9, 1.0))
fn test_source_over_blended_opaque_layers() -> vec4f {
    return source_over_blended(
            vec4f(0.7, 0.2, 0.4, 1.0),
            vec4f(0.1, 0.8, 0.5, 1.0),
            vec3f(0.3, 0.6, 0.9),
        );
}

@expects(vec4f(0.7, 0.2, 0.4, 0.8))
fn test_source_over_blended_transparent_source() -> vec4f {
    return source_over_blended(vec4f(0.0), vec4f(0.7, 0.2, 0.4, 0.8), vec3f(0.3, 0.6, 0.9));
}

@expects(vec4f(0.7, 0.2, 0.4, 0.8))
fn test_source_over_blended_transparent_backdrop() -> vec4f {
    return source_over_blended(vec4f(0.7, 0.2, 0.4, 0.8), vec4f(0.0), vec3f(0.3, 0.6, 0.9));
}

@expects(vec4f(0.625, 0.5, 0.5625, 0.5))
fn test_source_over_blended_zero_alpha_light() -> vec4f {
    // A source with alpha 0 adds its light at weight 1 - 0.5.
    // (0.25, 0.5, 0.125) * 0.5 + (0.5, 0.25, 0.5).
    return source_over_blended(
            vec4f(0.25, 0.5, 0.125, 0.0),
            vec4f(0.5, 0.25, 0.5, 0.5),
            vec3f(1.0),
        );
}

@expects(true)
fn test_source_over_blended_multiply_from_premultiplied() -> bool {
    // The straight colours are (0.5, 1, 0.25) and (1, 0, 0.5), whose product
    // is (0.5, 0, 0.125). The overlap has weight 0.5 * 0.25 = 0.125.
    // Red: 0.25 * 0.75 + 0.25 * 0.5 + 0.5 * 0.125 = 0.375.
    // Green: 0.5 * 0.75 = 0.375.
    // Blue: 0.125 * 0.75 + 0.125 * 0.5 + 0.125 * 0.125 = 0.171875.
    // `unpremultiply` may round, so allow the documented 5e-7 plus its error.
    let source = vec4f(0.25, 0.5, 0.125, 0.5);
    let backdrop = vec4f(0.25, 0.0, 0.125, 0.25);
    let blended = blend_multiply_vec3f(unpremultiply(source).rgb, unpremultiply(backdrop).rgb);
    return approx_eq_abs_vec4f(
            source_over_blended(source, backdrop, blended),
            vec4f(0.375, 0.375, 0.171875, 0.625),
            1e-6,
        );
}

@expects(vec4<bool>(true))
fn test_unpremultiply() -> vec4<bool> {
    // The tolerance is the documented relative error of 3e-7 plus 6e-8 for
    // rounding the expected values to `f32`.
    let result = unpremultiply(vec4f(0.25, 0.5, 1.5, 0.75));
    return approx_eq_each_vec4f(result, vec4f(0.3333333333, 0.6666666667, 2.0, 0.75), 0.0, 3.6e-7);
}

@expects(vec3<bool>(true))
fn test_unpremultiply_tiny_alpha() -> vec3<bool> {
    // (2^-41, 2^-42, 0) / 2^-40. A larger floor on the divisor would darken it.
    let tiny = vec4f(4.547473508864641e-13, 2.2737367544323206e-13, 0.0, 9.094947017729282e-13);
    return approx_eq_each_vec3f(unpremultiply(tiny).rgb, vec3f(0.5, 0.25, 0.0), 0.0, 3.6e-7);
}

@expects(vec4f(0.25, 0.5, 0.125, 0.0))
fn test_unpremultiply_zero_alpha() -> vec4f {
    return unpremultiply(vec4f(0.25, 0.5, 0.125, 0.0));
}
