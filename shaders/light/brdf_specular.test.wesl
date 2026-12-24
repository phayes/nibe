// Generated from src/shaders/light/brdf_specular.test.wesl.j2. Do not edit.
import nibe_gpu::light::brdf::specular_ggx;
import nibe_gpu::math::float::comparison::{approx_eq_each_vec4f, approx_eq_f32};

// Multiply the GGX density by the Smith visibility factor to get each
// expected value. For half vector cosine $`h`$, light cosine $`l`$ and
// view cosine $`v`$, use
//
// - $`t = \alpha^2 h^2 + (1-h^2)`$ and $`D = \alpha^2/(\pi t^2)`$.
// - $`\Lambda = (\sqrt{1+\alpha^2\tan^2\theta}-1)/2`$ for each direction,
//   where $`\theta`$ is the angle to the surface normal.
// - $`G_2 = 1/(1+\Lambda_l+\Lambda_v)`$ and, for positive cosines,
//   $`V = G_2/(4lv)`$.
//
// Python 3.14.8 evaluated the expected decimal values in double precision.
//
// The relative tolerance of 1e-5 allows for rounding in both factors,
// including less precise division under fast math.

@expects(vec4<bool>(true))
fn test_specular_ggx_values() -> vec4<bool> {
    let got = vec4f(
            // At width 0.4, $`t = 0.16 \cdot 0.64 + 0.36 = 0.4624`$, so
            // $`D = 0.16/(0.21381376\pi)`$. The cosines 0.6 and $`8/17`$
            // give $`\Lambda_l = 1/15`$ and $`\Lambda_v = 1/8`$. This gives
            // $`G_2 = 120/143`$ and $`V = 425/572`$.
            specular_ggx(0.8, 0.6, 0.47058823529411764, 0.4),
            // Exchanging light and viewer leaves both factors unchanged.
            specular_ggx(0.8, 0.47058823529411764, 0.6, 0.4),
            // Along the normal, $`D = 1/(0.25\pi)`$ and $`V = 1/4`$,
            // so the product is $`1/\pi`$.
            specular_ggx(1.0, 1.0, 1.0, 0.5),
            // Unit width gives $`D = 1/\pi`$ for any half vector and
            // $`V = 0.5/(0.5+0.25) = 2/3`$.
            specular_ggx(0.3, 0.5, 0.25, 1.0),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(0.17698129, 0.17698129, 0.31830989, 0.21220659),
            0.0,
            1e-5,
        );
}

@expects(true)
fn test_specular_ggx_grazing_light() -> bool {
    // At width 0.25 and half vector cosine 0.6, $`t = 0.6625`$ and
    // $`D = 0.0625/(0.43890625\pi)`$. For a grazing light, visibility
    // has the finite limit $`V = 0.5/(0.5 \cdot 0.25) = 4`$.
    return approx_eq_f32(specular_ggx(0.6, 0.0, 0.5, 0.25), 0.18130859, 0.0, 1e-5);
}

@expects(vec2<bool>(true))
fn test_specular_ggx_smallest_width() -> vec2<bool> {
    // The minimum width of 2^-20 gives a peak density of $`2^{40}/\pi`$.
    // The largest products come from the smallest supported cosine, 2^-60.
    let tiny = 8.673617379884035e-19;
    let alpha = 9.5367431640625e-7;
    return vec2(
            // With both cosines at 2^-60, visibility is approximately 2^78 since
            // $`V \approx 0.5/(2 \cdot 2^{-60} \cdot 2^{-20}) = 2^{78}`$.
            // The product, about $`2^{118}/\pi`$, still fits in `f32`.
            approx_eq_f32(specular_ggx(1.0, tiny, tiny, alpha), 1.057766e35, 0.0, 1e-5),
            // With a grazing light, the limit $`V = 0.5/(v\alpha)`$ is 2^79.
            // The product, $`2^{119}/\pi`$, is the largest and still fits.
            approx_eq_f32(specular_ggx(1.0, 0.0, tiny, alpha), 2.1155321e35, 0.0, 1e-5),
        );
}

@expects(vec2<bool>(true))
fn test_specular_ggx_widths_above_one() -> vec2<bool> {
    return vec2(
            // At width 2.5, the half vector gives
            // $`t = 6.25 \cdot 0.64 + 0.36 = 4.36`$ and $`D = 6.25/(19.0096\pi)`$.
            // The light and view cosines give $`\Lambda_l = 9/16`$ and
            // $`\Lambda_v = 1/3`$, so $`G_2 = 1/(1 + 9/16 + 1/3) = 48/91`$.
            // Multiply $`D`$ by $`V = (48/91)/(4 \cdot 0.8 \cdot 15/17) = 17/91`$.
            approx_eq_f32(specular_ggx(0.8, 0.8, 0.8823529411764706, 2.5), 0.019550807, 0.0, 1e-5),
            // At width 2^60, a grazing half vector gives the peak density
            // $`D = \alpha^2/\pi = 2^{120}/\pi`$. Both light and view cosines
            // are 0.5, so $`4lv = 1`$ and $`V \approx 0.5/(2^{60}\sqrt{0.75})`$.
            // The product still fits in a normal `f32`.
            approx_eq_f32(
                specular_ggx(0.0, 0.5, 0.5, 1152921504606846976.0),
                2.1187965e17,
                0.0,
                1e-5,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_specular_ggx_zero_results() -> vec2<bool> {
    let underflow = specular_ggx(1.0, 0.5, 0.5, 1152921504606846976.0);
    return vec2(
            // When both directions graze the surface, $`V = 0`$ by convention.
            // The density is finite, so $`D V = 0`$.
            specular_ggx(0.8, 0.0, 0.0, 0.4) == 0.0,
            // At width 2^60, a half vector along the normal gives
            // $`D = 1/(\pi\alpha^2) = 2^{-120}/\pi`$. With both cosines at 0.5,
            // $`V \approx 0.5/(2^{60}\sqrt{0.75})`$. The product is about
            // 1.2e-55, between 0 and the smallest positive `f32`, 2^-149. WGSL
            // allows rounding to either one, so accept 0 or the bits of 2^-149.
            underflow == 0.0 || bitcast<u32>(underflow) == 1u,
        );
}
