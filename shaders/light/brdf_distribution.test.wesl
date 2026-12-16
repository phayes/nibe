// Generated from src/shaders/light/brdf_distribution.test.wesl.j2. Do not edit.
import nibe_gpu::light::brdf::distribution_ggx;
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec2f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

// For a half vector with cosine $`c`$, calculate the expected density from
// $`t = \alpha^2 c^2 + (1-c^2)`$ and $`D = \alpha^2 / (\pi t^2)`$.
// Python 3.14.8 evaluated the expected decimal values in double precision.
//
// Squaring the ratio magnifies rounding errors. The relative tolerance of
// 1e-5 also allows for less precise division under fast math.

@expects(vec4<bool>(true))
fn test_distribution_ggx_angles() -> vec4<bool> {
    // Hold the width at 0.5 so each angle uses $`\alpha^2 = 0.25`$.
    let got = vec4f(
            // Along the normal, $`D = 1/(0.25\pi)`$.
            distribution_ggx(1.0, 0.5),
            // At $`c = 0.8`$, $`t = 0.25 \cdot 0.64 + 0.36 = 0.52`$.
            distribution_ggx(0.8, 0.5),
            // At $`c = 0.6`$, $`t = 0.25 \cdot 0.36 + 0.64 = 0.73`$.
            distribution_ggx(0.6, 0.5),
            // At grazing incidence, $`t = 1`$ gives $`D = 0.25/\pi`$.
            distribution_ggx(0.0, 0.5),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(1.2732395, 0.29429538, 0.14932909, 0.07957747),
            0.0,
            1e-5,
        );
}

@expects(vec4<bool>(true))
fn test_distribution_ggx_widths() -> vec4<bool> {
    let got = vec4f(
            // $`t = 0.0625 \cdot 0.36 + 0.64 = 0.6625`$, giving
            // $`D = 0.0625/(0.43890625\pi)`$.
            distribution_ggx(0.6, 0.25),
            // $`t = 0.16 \cdot 0.64 + 0.36 = 0.4624`$, giving
            // $`D = 0.16/(0.21381376\pi)`$.
            distribution_ggx(0.8, 0.4),
            // At unit width, $`t = 1`$ and $`D = 1/\pi`$ for any cosine.
            distribution_ggx(0.3, 1.0),
            // Widths above 1 are valid. Here $`t = 4 \cdot 0.25 + 0.75 = 1.75`$,
            // giving $`D = 4/(3.0625\pi)`$.
            distribution_ggx(0.5, 2.0),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(0.045327146, 0.238196, 0.31830989, 0.41575169),
            0.0,
            1e-5,
        );
}

@expects(vec2<bool>(true))
fn test_distribution_ggx_narrow_highlight() -> vec2<bool> {
    // At a width of 2^-13, the squared width is 2^-26. Subtracting it
    // from 1 rounds back to 1 in `f32`, which can erase the peak.
    let got = vec2f(
            // At the peak, $`D = 1/(\pi\alpha^2) = 2^{26}/\pi`$.
            distribution_ggx(1.0, 0.0001220703125),
            // One `f32` step below 1, $`c = 1-2^{-24}`$. The squared sine is
            // about 2^-23, so $`t \approx 2^{-26}+2^{-23}`$ to within one
            // part in 2^23. The density drops to about $`1/81`$ of the peak.
            distribution_ggx(0.99999994, 0.0001220703125),
        );
    return approx_eq_each_vec2f(got, vec2f(21361414.0, 263721.19), 0.0, 1e-5);
}

@expects(vec2<bool>(true))
fn test_distribution_ggx_smallest_width() -> vec2<bool> {
    // At the smallest supported width, 2^-60, the peak is $`2^{120}/\pi`$
    // and the grazing value is $`2^{-120}/\pi`$. Both are normal `f32` values
    // even though computing $`\alpha^4`$ at the peak would underflow.
    let got = vec2f(
            distribution_ggx(1.0, 8.673617379884035e-19),
            distribution_ggx(0.0, 8.673617379884035e-19),
        );
    return approx_eq_each_vec2f(got, vec2f(4.2310641e35, 2.3946974e-37), 0.0, 1e-5);
}

@expects(vec4<bool>(true))
fn test_distribution_ggx_widths_above_one() -> vec4<bool> {
    // For widths above 1, the density falls as the half vector turns
    // from grazing the surface to pointing along the normal.
    let got = vec4f(
            // At width 2.5, $`t = 6.25 \cdot 0.64 + 0.36 = 4.36`$.
            // Squaring $`t`$ gives $`D = 6.25/(19.0096\pi)`$.
            distribution_ggx(0.8, 2.5),
            // Along the normal, $`t = 6.25`$, so $`D = 1/(6.25\pi)`$.
            distribution_ggx(1.0, 2.5),
            // At width 2^60, the largest supported, the peak occurs at
            // $`c = 0`$, where $`t = 1`$ and $`D = \alpha^2/\pi = 2^{120}/\pi`$.
            distribution_ggx(0.0, 1152921504606846976.0),
            // At $`c = 1`$, the minimum density
            // $`D = 1/(\pi\alpha^2) = 2^{-120}/\pi`$ still fits in a normal `f32`.
            distribution_ggx(1.0, 1152921504606846976.0),
        );
    return approx_eq_each_vec4f(
            got,
            vec4f(0.10465432, 0.050929582, 4.2310641e35, 2.3946974e-37),
            0.0,
            1e-5,
        );
}

// Estimate the projected area of the microfacets over a unit surface.
// Weight each density by its cosine and use the midpoint of each of
// `steps` equal intervals to estimate $`2\pi \int_0^1 D(c)\,c\,dc`$.
fn projected_area(alpha: f32, steps: u32) -> f32 {
    let h = 1.0 / f32(steps);
    var sum = 0.0;
    for(var i = 0u; i < steps; i++) {
        let c = (f32(i) + 0.5) * h;
        sum += distribution_ggx(c, alpha) * c;
    }
    return sum * h * tau;
}

@expects(vec2<bool>(true))
fn test_distribution_ggx_integrates_to_one() -> vec2<bool> {
    // The projected areas should add up to 1, the area of the surface.
    // At these step counts the midpoint estimates are within 1e-5 of 1
    // before rounding. The absolute tolerance of 1e-4 also allows for
    // rounding when adding thousands of samples.
    return vec2(
            approx_eq_f32(projected_area(0.5, 1024u), 1.0, 1e-4, 0.0),
            approx_eq_f32(projected_area(0.25, 4096u), 1.0, 1e-4, 0.0),
        );
}
