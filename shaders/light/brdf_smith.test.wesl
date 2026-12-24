// Generated from src/shaders/light/brdf_smith.test.wesl.j2. Do not edit.
import nibe_gpu::light::brdf::{
    masking_shadowing_smith_ggx,
    masking_smith_ggx,
    visibility_smith_ggx
};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec4f, approx_eq_f32};

// For each direction, use Smith's formula
// $`\Lambda = (\sqrt{1 + \alpha^2 \tan^2\theta} - 1) / 2`$.
// The visible fraction is $`G_1 = 1/(1+\Lambda)`$ for one direction and
// $`G_2 = 1/(1+\Lambda_l+\Lambda_v)`$ for both. With light and view cosines
// $`l`$ and $`v`$ above zero, visibility is $`V = G_2/(4lv)`$.
//
// These angles give simple fractions for the square root and for $`\Lambda`$.
//
// - At width 0.4 and cosine 0.6, $`\alpha\tan\theta = 8/15`$.
//   The root is $`17/15`$, giving $`\Lambda = 1/15`$.
// - At width 0.4 and cosine $`8/17`$, $`\alpha\tan\theta = 3/4`$.
//   The root is $`5/4`$, giving $`\Lambda = 1/8`$.
// - At width 0.3 and cosine 0.8, $`\alpha\tan\theta = 9/40`$.
//   The root is $`41/40`$, giving $`\Lambda = 1/80`$.
// - At width 0.3 and cosine $`9/41`$, $`\alpha\tan\theta = 4/3`$.
//   The root is $`5/3`$, giving $`\Lambda = 1/3`$.
// - At width 2.5 and cosine 0.8, $`\alpha\tan\theta = 2.5 \cdot 3/4 = 15/8`$.
//   The root is $`17/8`$, so $`\Lambda = (17/8 - 1)/2 = 9/16`$.
// - At width 2.5 and cosine $`15/17`$,
//   $`\alpha\tan\theta = 2.5 \cdot 8/15 = 4/3`$.
//   The root is $`5/3`$, so $`\Lambda = (5/3 - 1)/2 = 1/3`$.
//
// Python 3.14.8 evaluated the expected decimal values in double precision.
//
// The relative tolerance of 1e-5 covers rounding of the inputs, square root
// and quotient, including less precise division under fast math.

// A right triangle with sides 8, 15 and 17 gives $`\tan\theta = 15/8`$.
const cos_8_17 = 0.47058823529411764;

// A right triangle with sides 9, 40 and 41 gives $`\tan\theta = 40/9`$.
const cos_9_41 = 0.21951219512195122;

// In an 8–15–17 right triangle, the angle with cosine $`15/17`$
// has tangent $`8/15`$.
const cos_15_17 = 0.8823529411764706;

// Use 2^-60 to test the smallest supported positive cosine and width.
const tiny = 8.673617379884035e-19;

// The largest supported GGX width is 2^60.
const huge = 1152921504606846976.0;

@expects(vec4<bool>(true))
fn test_masking_smith_ggx_angles() -> vec4<bool> {
    let got = vec4f(
            // $`G_1 = 1/(1+1/15) = 15/16`$.
            masking_smith_ggx(0.6, 0.4),
            // $`G_1 = 1/(1+1/8) = 8/9`$.
            masking_smith_ggx(cos_8_17, 0.4),
            // $`G_1 = 1/(1+1/80) = 80/81`$.
            masking_smith_ggx(0.8, 0.3),
            // Here $`\tan^2\theta = 15`$, so $`\Lambda = (\sqrt{4.75}-1)/2`$
            // and $`G_1 = 2/(1+\sqrt{4.75})`$.
            masking_smith_ggx(0.25, 0.5),
        );
    return approx_eq_each_vec4f(got, vec4f(0.9375, 0.88888889, 0.98765432, 0.62903972), 0.0, 1e-5);
}

@expects(vec4<bool>(true))
fn test_masking_smith_ggx_boundaries() -> vec4<bool> {
    let got = vec4f(
            // Along the normal, $`\Lambda = 0`$ gives full visibility.
            masking_smith_ggx(1.0, 0.4),
            // At grazing incidence the visible fraction falls to zero.
            masking_smith_ggx(0.0, 0.4),
            // Unit width gives $`G_1 = 2c/(c+1) = 2/3`$ at cosine 0.5.
            masking_smith_ggx(0.5, 1.0),
            // With both inputs at 2^-60, $`\alpha\tan\theta \approx 1`$,
            // giving $`G_1 \approx 2/(1+\sqrt{2})`$.
            masking_smith_ggx(tiny, tiny),
        );
    return approx_eq_each_vec4f(got, vec4f(1.0, 0.0, 0.66666667, 0.82842712), 0.0, 1e-5);
}

@expects(vec4<bool>(true))
fn test_masking_shadowing_smith_ggx_angles() -> vec4<bool> {
    let got = vec4f(
            // $`G_2 = 1/(1+1/15+1/8) = 120/143`$. Treating the directions
            // as independent would give $`(15/16)(8/9) = 5/6`$, far enough
            // away to fail this check.
            masking_shadowing_smith_ggx(0.6, cos_8_17, 0.4),
            // Exchanging light and viewer leaves the sum unchanged.
            masking_shadowing_smith_ggx(cos_8_17, 0.6, 0.4),
            // The two roots are $`\sqrt{1.140625}`$ and $`\sqrt{13/9}`$.
            // Substituting gives $`G_2 = 2/(\sqrt{1.140625}+\sqrt{13/9})`$.
            masking_shadowing_smith_ggx(0.8, 0.6, 0.5),
            // Unit width gives $`G_2 = 2lv/(l+v) = 0.25/0.75 = 1/3`$.
            masking_shadowing_smith_ggx(0.5, 0.25, 1.0),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(0.83916084, 0.83916084, 0.88111515, 0.33333333),
            0.0,
            1e-5,
        );
}

@expects(vec4<bool>(true))
fn test_masking_shadowing_smith_ggx_boundaries() -> vec4<bool> {
    let got = vec4f(
            // Both directions follow the normal, so both lambdas vanish.
            masking_shadowing_smith_ggx(1.0, 1.0, 0.4),
            // Only the view contributes, giving $`1/(1+1/15) = 15/16`$.
            masking_shadowing_smith_ggx(1.0, 0.6, 0.4),
            // Both roots approach $`\sqrt{2}`$, so $`G_2 \approx 1/\sqrt{2}`$.
            masking_shadowing_smith_ggx(tiny, tiny, tiny),
            // The two fractions give $`G_2 = 1/(1+1/80+1/3) = 240/323`$.
            masking_shadowing_smith_ggx(0.8, cos_9_41, 0.3),
        );
    return approx_eq_each_vec4f(got, vec4f(1.0, 0.9375, 0.70710678, 0.74303406), 0.0, 1e-5);
}

@expects(vec3f(0.0))
fn test_masking_shadowing_smith_ggx_grazing() -> vec3f {
    // A grazing light or view makes the visible, lit fraction exactly
    // zero. This also holds when both directions graze the surface.
    return vec3f(
            masking_shadowing_smith_ggx(0.0, 0.6, 0.4),
            masking_shadowing_smith_ggx(0.6, 0.0, 0.4),
            masking_shadowing_smith_ggx(0.0, 0.0, 0.4),
        );
}

@expects(vec4<bool>(true))
fn test_visibility_smith_ggx_angles() -> vec4<bool> {
    let got = vec4f(
            // Divide the visible fraction by the specular denominator to get
            // $`V = (120/143)/(4 \cdot 0.6 \cdot 8/17) = 425/572`$.
            visibility_smith_ggx(0.6, cos_8_17, 0.4),
            // Exchanging light and viewer preserves both factors.
            visibility_smith_ggx(cos_8_17, 0.6, 0.4),
            // Using the two roots above gives $`G_2 \approx 0.88111515`$,
            // so $`V \approx 0.88111515/(4 \cdot 0.8 \cdot 0.6)`$.
            visibility_smith_ggx(0.8, 0.6, 0.5),
            // At unit width, $`V = 0.5/(l+v) = 0.5/0.75 = 2/3`$.
            visibility_smith_ggx(0.5, 0.25, 1.0),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(0.74300699, 0.74300699, 0.45891414, 0.66666667),
            0.0,
            1e-5,
        );
}

@expects(vec4<bool>(true))
fn test_visibility_smith_ggx_boundaries() -> vec4<bool> {
    let got = vec4f(
            // Along the normal, $`G_2 = 1`$ and $`4lv = 4`$ for any width.
            visibility_smith_ggx(1.0, 1.0, 0.3),
            // For a grazing light the limit is
            // $`0.5/(v\alpha) = 0.5/(0.5 \cdot 0.25) = 4`$.
            visibility_smith_ggx(0.0, 0.5, 0.25),
            // For a grazing view, $`0.5/(l\alpha)`$ gives the same 4.
            visibility_smith_ggx(0.5, 0.0, 0.25),
            // $`V = (240/323)/(4 \cdot 0.8 \cdot 9/41) = 1025/969`$.
            visibility_smith_ggx(0.8, cos_9_41, 0.3),
        );
    return approx_eq_each_vec4f(got, vec4f(0.25, 4.0, 4.0, 1.0577915), 0.0, 1e-5);
}

@expects(true)
fn test_visibility_smith_ggx_smallest_inputs() -> bool {
    // At the smallest inputs, $`G_2 \approx 1/\sqrt{2}`$ and
    // $`4lv = 4 \cdot 2^{-120}`$. Their quotient, about $`2^{118}/\sqrt{2}`$,
    // still fits in `f32`.
    return approx_eq_f32(visibility_smith_ggx(tiny, tiny, tiny), 2.3497653e35, 0.0, 1e-5);
}

@expects(vec2f(0.0))
fn test_visibility_smith_ggx_both_grazing() -> vec2f {
    // When both directions graze the surface, visibility is 0 by convention.
    // Check widths on either side of 1.
    return vec2f(visibility_smith_ggx(0.0, 0.0, 0.4), visibility_smith_ggx(0.0, 0.0, 2.5));
}

@expects(vec4<bool>(true))
fn test_masking_smith_ggx_widths_above_one() -> vec4<bool> {
    let got = vec4f(
            // At cosine 0.8, $`G_1 = 1/(1 + 9/16) = 16/25`$.
            masking_smith_ggx(0.8, 2.5),
            // At cosine $`15/17`$, $`G_1 = 1/(1 + 1/3) = 3/4`$.
            masking_smith_ggx(cos_15_17, 2.5),
            // Looking straight down, $`\Lambda = 0`$ and $`G_1 = 1`$.
            masking_smith_ggx(1.0, 2.5),
            // At cosine 0.5, $`\tan^2\theta = 3`$. At width 2^60 this gives
            // $`G_1 = 2/(1 + \sqrt{1 + 3 \cdot 2^{120}})`$,
            // or about $`1/(2^{60}\sqrt{0.75})`$.
            masking_smith_ggx(0.5, huge),
        );
    return approx_eq_each_vec4f(got, vec4f(0.64, 0.75, 1.0, 1.0015431e-18), 0.0, 1e-5);
}

@expects(vec4<bool>(true))
fn test_masking_shadowing_smith_ggx_widths_above_one() -> vec4<bool> {
    let got = vec4f(
            // Both directions contribute to $`G_2 = 1/(1 + 9/16 + 1/3) = 48/91`$.
            masking_shadowing_smith_ggx(0.8, cos_15_17, 2.5),
            // Swapping the directions reverses the order of the same two terms.
            masking_shadowing_smith_ggx(cos_15_17, 0.8, 2.5),
            // Light along the normal gives $`\Lambda_l = 0`$, so
            // $`G_2 = 1/(1 + 9/16) = 16/25`$.
            masking_shadowing_smith_ggx(1.0, 0.8, 2.5),
            // Both cosines are 0.5, so $`\tan^2\theta = 3`$ in each direction.
            // At width 2^60, $`G_2 = 1/\sqrt{1 + 3 \cdot 2^{120}}`$,
            // or about $`0.5/(2^{60}\sqrt{0.75})`$.
            masking_shadowing_smith_ggx(0.5, 0.5, huge),
        );
    return approx_eq_each_vec4f(got, vec4f(0.52747253, 0.52747253, 0.64, 5.0077153e-19), 0.0, 1e-5);
}

@expects(vec4<bool>(true))
fn test_visibility_smith_ggx_widths_above_one() -> vec4<bool> {
    let got = vec4f(
            // Divide the visible fraction by the specular denominator to get
            // $`V = (48/91)/(4 \cdot 0.8 \cdot 15/17) = 17/91`$.
            visibility_smith_ggx(0.8, cos_15_17, 2.5),
            // Swapping the directions leaves both $`G_2`$ and $`4lv`$ unchanged.
            visibility_smith_ggx(cos_15_17, 0.8, 2.5),
            // As the light approaches grazing, visibility tends to
            // $`0.5/(v\alpha) = 0.5/(0.5 \cdot 2.5) = 0.4`$.
            visibility_smith_ggx(0.0, 0.5, 2.5),
            // Here $`4lv = 4 \cdot 0.5^2 = 1`$, so at width 2^60
            // $`V = G_2 \approx 0.5/(2^{60}\sqrt{0.75})`$.
            visibility_smith_ggx(0.5, 0.5, huge),
        );
    return approx_eq_each_vec4f(got, vec4f(0.18681319, 0.18681319, 0.4, 5.0077153e-19), 0.0, 1e-5);
}
