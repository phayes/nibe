// Generated from src/shaders/colour/luminance.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::colour::luminance::luminance_vec3f;

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}

@expects(vec3f(0.2126, 0.7152, 0.0722))
fn test_luminance_channel_weights_vec3f() -> vec3f {
    // Pure red, green, and blue each reveal that channel's brightness weight.
    return vec3f(
            luminance_vec3f(vec3f(1.0, 0.0, 0.0)),
            luminance_vec3f(vec3f(0.0, 1.0, 0.0)),
            luminance_vec3f(vec3f(0.0, 0.0, 1.0)),
        );
}

@expects(vec2<bool>(true))
fn test_luminance_mixed_colours_vec3f() -> vec2<bool> {
    // White has luminance `1`. The mixed colour has luminance
    // 0.2126 * 0.5 + 0.7152 * 0.25 + 0.0722 = 0.3573.
    // Both ranges allow a few representable `f32` steps for rounding.
    return vec2(
            within(luminance_vec3f(vec3f(1.0)), 0.9999996, 1.0000004),
            within(luminance_vec3f(vec3f(0.5, 0.25, 1.0)), 0.3572998, 0.3573002),
        );
}
