// Generated from src/shaders/filtering/gaussian_kernel.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::filtering::gaussian::{gaussian_kernel, gaussian_weight};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

// Each test calls `gaussian_kernel` once, because repeated calls to a looping
// function in one shader can fail on Apple Silicon. See "Repeated calls to a
// looping function on Apple Silicon" in `docs/known_issues.md`.

// Relative error allowed in a weight. Adding up to 97 terms contributes at most
// 5.8e-6. `exp` contributes at most 2.3e-6 and rounding of its argument about
// 2e-6, for the exponents down to -8 used here.
const tol = 1.2e-5;

// Returns the kernel weights at offsets -4 to 4.
fn weights_near_centre(sigma: f32) -> array<f32, 9> {
    let kernel = gaussian_kernel(sigma);
    var weights: array<f32, 9>;
    for(var i = 0i; i < 9i; i++) {
        weights[i] = gaussian_weight(kernel, i - 4i);
    }
    return weights;
}

// At a standard deviation of 1 / sqrt(2 ln 2), the weight halves one step from
// the centre and is 2^-(d * d) at distance d. The radius is 3, so the weights
// are 512, 256, 32 and 1 out of 512 + 2 * (256 + 32 + 1) = 1090.
@expects(array<bool, 9>(true, true, true, true, true, true, true, true, true))
fn test_gaussian_kernel_powers_of_two() -> array<bool, 9> {
    var weights = weights_near_centre(0.84932180);
    var expected = array<f32, 9>(0.0, 1.0, 32.0, 256.0, 512.0, 256.0, 32.0, 1.0, 0.0);
    var result: array<bool, 9>;
    for(var i = 0i; i < 9i; i++) {
        result[i] = near(weights[i], expected[i] / 1090.0, expected[i] / 1090.0 * tol);
    }
    return result;
}

@expects(0i)
fn test_gaussian_kernel_radius_zero() -> i32 {
    return gaussian_kernel(0.0).radius;
}

@expects(0i)
fn test_gaussian_kernel_radius_negative() -> i32 {
    return gaussian_kernel(-2.0).radius;
}

@expects(0i)
fn test_gaussian_kernel_radius_largest_without_blur() -> i32 {
    return gaussian_kernel(0.16).radius;
}

@expects(1i)
fn test_gaussian_kernel_radius_smallest_blur() -> i32 {
    return gaussian_kernel(0.17).radius;
}

@expects(1i)
fn test_gaussian_kernel_radius_under_one_third() -> i32 {
    return gaussian_kernel(0.33).radius;
}

@expects(2i)
fn test_gaussian_kernel_radius_over_one_third() -> i32 {
    return gaussian_kernel(0.34).radius;
}

@expects(2i)
fn test_gaussian_kernel_radius_one_half() -> i32 {
    return gaussian_kernel(0.5).radius;
}

@expects(8i)
fn test_gaussian_kernel_radius_under_whole_radius() -> i32 {
    return gaussian_kernel(2.66).radius;
}

@expects(9i)
fn test_gaussian_kernel_radius_over_whole_radius() -> i32 {
    return gaussian_kernel(2.67).radius;
}

@expects(95i)
fn test_gaussian_kernel_radius_under_max() -> i32 {
    return gaussian_kernel(31.5).radius;
}

@expects(96i)
fn test_gaussian_kernel_radius_max() -> i32 {
    return gaussian_kernel(32.0).radius;
}

@expects(96i)
fn test_gaussian_kernel_radius_over_max() -> i32 {
    return gaussian_kernel(33.0).radius;
}

@expects(96i)
fn test_gaussian_kernel_radius_far_over_max() -> i32 {
    return gaussian_kernel(1e18).radius;
}

// Without a blur, the centre has all the weight.
@expects(vec3f(0.0, 1.0, 0.0))
fn test_gaussian_weight_without_blur_zero() -> vec3f {
    let kernel = gaussian_kernel(0.0);
    return vec3f(
            gaussian_weight(kernel, -1i),
            gaussian_weight(kernel, 0i),
            gaussian_weight(kernel, 1i),
        );
}

// Without a blur, the centre has all the weight.
@expects(vec3f(0.0, 1.0, 0.0))
fn test_gaussian_weight_without_blur_negative() -> vec3f {
    let kernel = gaussian_kernel(-2.0);
    return vec3f(
            gaussian_weight(kernel, -1i),
            gaussian_weight(kernel, 0i),
            gaussian_weight(kernel, 1i),
        );
}

// Without a blur, the centre has all the weight.
@expects(vec3f(0.0, 1.0, 0.0))
fn test_gaussian_weight_without_blur_tiny() -> vec3f {
    let kernel = gaussian_kernel(1e-18);
    return vec3f(
            gaussian_weight(kernel, -1i),
            gaussian_weight(kernel, 0i),
            gaussian_weight(kernel, 1i),
        );
}

// The expected weights below come from adding exp(-d * d / (2 sigma^2)) in
// double precision over offsets up to the radius on both sides.

@expects(array<bool, 2>(true, true))
fn test_gaussian_weight_matches_reference_0_25() -> array<bool, 2> {
    let kernel = gaussian_kernel(0.25);
    return array<bool, 2>(
            near(gaussian_weight(kernel, -0i), 0.999329525, 0.999329525 * tol),
            near(gaussian_weight(kernel, -1i), 0.000335237708, 0.000335237708 * tol),
        );
}

@expects(array<bool, 3>(true, true, true))
fn test_gaussian_weight_matches_reference_0_6() -> array<bool, 3> {
    let kernel = gaussian_kernel(0.6);
    return array<bool, 3>(
            near(gaussian_weight(kernel, -0i), 0.663818329, 0.663818329 * tol),
            near(gaussian_weight(kernel, -1i), 0.165524567, 0.165524567 * tol),
            near(gaussian_weight(kernel, -2i), 0.00256626865, 0.00256626865 * tol),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_gaussian_weight_matches_reference_1() -> array<bool, 4> {
    let kernel = gaussian_kernel(1.0);
    return array<bool, 4>(
            near(gaussian_weight(kernel, -0i), 0.39905028, 0.39905028 * tol),
            near(gaussian_weight(kernel, -1i), 0.242036229, 0.242036229 * tol),
            near(gaussian_weight(kernel, -2i), 0.0540055826, 0.0540055826 * tol),
            near(gaussian_weight(kernel, -3i), 0.00443304818, 0.00443304818 * tol),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_gaussian_weight_matches_reference_2_5() -> array<bool, 4> {
    let kernel = gaussian_kernel(2.5);
    return array<bool, 4>(
            near(gaussian_weight(kernel, -0i), 0.159675942, 0.159675942 * tol),
            near(gaussian_weight(kernel, -1i), 0.147399472, 0.147399472 * tol),
            near(gaussian_weight(kernel, -4i), 0.0443958679, 0.0443958679 * tol),
            near(gaussian_weight(kernel, -8i), 0.000954227085, 0.000954227085 * tol),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_gaussian_weight_matches_reference_7_3() -> array<bool, 4> {
    let kernel = gaussian_kernel(7.3);
    return array<bool, 4>(
            near(gaussian_weight(kernel, -0i), 0.0547612444, 0.0547612444 * tol),
            near(gaussian_weight(kernel, -5i), 0.0433114546, 0.0433114546 * tol),
            near(gaussian_weight(kernel, -13i), 0.0112157537, 0.0112157537 * tol),
            near(gaussian_weight(kernel, -22i), 0.000583794062, 0.000583794062 * tol),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_gaussian_weight_matches_reference_max() -> array<bool, 4> {
    let kernel = gaussian_kernel(32.0);
    return array<bool, 4>(
            near(gaussian_weight(kernel, -0i), 0.012498987, 0.012498987 * tol),
            near(gaussian_weight(kernel, -1i), 0.0124928854, 0.0124928854 * tol),
            near(gaussian_weight(kernel, -48i), 0.00405782696, 0.00405782696 * tol),
            near(gaussian_weight(kernel, -96i), 0.000138851203, 0.000138851203 * tol),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_gaussian_weight_matches_reference_over_max() -> array<bool, 4> {
    let kernel = gaussian_kernel(500.0);
    return array<bool, 4>(
            near(gaussian_weight(kernel, -0i), 0.012498987, 0.012498987 * tol),
            near(gaussian_weight(kernel, -1i), 0.0124928854, 0.0124928854 * tol),
            near(gaussian_weight(kernel, -48i), 0.00405782696, 0.00405782696 * tol),
            near(gaussian_weight(kernel, -96i), 0.000138851203, 0.000138851203 * tol),
        );
}

// The actual standard deviation of the weights is below `sigma`, because the
// kernel samples the curve at whole steps and stops at the radius. The expected
// values come from a separate double-precision sum over the documented radius.

@expects(true)
fn test_gaussian_kernel_standard_deviation_one_half() -> bool {
    let kernel = gaussian_kernel(0.5);
    var variance = 0.0;
    for(var i = -12i; i <= 12i; i++) {
        variance += gaussian_weight(kernel, i) * f32(i * i);
    }

    // The square root halves the relative error of the weights, which leaves
    // room for the rounding of this sum.
    return near(sqrt(variance), 0.463694366, 0.463694366 * tol);
}

@expects(true)
fn test_gaussian_kernel_standard_deviation_1() -> bool {
    let kernel = gaussian_kernel(1.0);
    var variance = 0.0;
    for(var i = -12i; i <= 12i; i++) {
        variance += gaussian_weight(kernel, i) * f32(i * i);
    }

    // The square root halves the relative error of the weights, which leaves
    // room for the rounding of this sum.
    return near(sqrt(variance), 0.9979539, 0.9979539 * tol);
}

@expects(true)
fn test_gaussian_kernel_standard_deviation_3() -> bool {
    let kernel = gaussian_kernel(3.0);
    var variance = 0.0;
    for(var i = -12i; i <= 12i; i++) {
        variance += gaussian_weight(kernel, i) * f32(i * i);
    }

    // The square root halves the relative error of the weights, which leaves
    // room for the rounding of this sum.
    return near(sqrt(variance), 2.975493302, 2.975493302 * tol);
}

// At a standard deviation of 1 the curve is still 1.3e-4 four steps out, so
// these are zero only because they lie beyond the radius.
@expects(vec4<bool>(true))
fn test_gaussian_weight_is_zero_beyond_radius() -> vec4<bool> {
    let kernel = gaussian_kernel(1.0);
    return vec4<bool>(
            gaussian_weight(kernel, 4i) == 0.0,
            gaussian_weight(kernel, -4i) == 0.0,
            gaussian_weight(kernel, 2147483647i) == 0.0,
            gaussian_weight(kernel, -2147483647i - 1i) == 0.0,
        );
}

// The weights sum to one within 2^-16, and adding up to 193 of them can round
// by a further 193 * 2^-24, or 1.2e-5.
@expects(true)
fn test_gaussian_weights_sum_to_one_one_half() -> bool {
    let kernel = gaussian_kernel(0.5);
    var sum = 0.0;
    for(var i = -100i; i <= 100i; i++) {
        sum += gaussian_weight(kernel, i);
    }
    return near(sum, 1.0, 2.7e-5);
}

// The weights sum to one within 2^-16, and adding up to 193 of them can round
// by a further 193 * 2^-24, or 1.2e-5.
@expects(true)
fn test_gaussian_weights_sum_to_one_7_3() -> bool {
    let kernel = gaussian_kernel(7.3);
    var sum = 0.0;
    for(var i = -100i; i <= 100i; i++) {
        sum += gaussian_weight(kernel, i);
    }
    return near(sum, 1.0, 2.7e-5);
}

// The weights sum to one within 2^-16, and adding up to 193 of them can round
// by a further 193 * 2^-24, or 1.2e-5.
@expects(true)
fn test_gaussian_weights_sum_to_one_max() -> bool {
    let kernel = gaussian_kernel(32.0);
    var sum = 0.0;
    for(var i = -100i; i <= 100i; i++) {
        sum += gaussian_weight(kernel, i);
    }
    return near(sum, 1.0, 2.7e-5);
}
