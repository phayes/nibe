// Generated from src/shaders/noise/curl.test.wesl.j2. Do not edit.
// The expected velocities come from `misc/tools/references/noise/curl.py`.
// This independent Python calculation uses double precision (`f64`). It
// hashes the seeds for the 3D components, adds each corner's contribution
// to the noise gradient and computes the curl.
//
// The gradient tests in `gradient.test.wesl.j2` allow 2e-5 per component.
// Each 2D velocity component uses one such value, possibly negated. Each
// 3D component subtracts two, so we allow an absolute error of 4e-5.

import nibe_gpu::math::float::comparison::{approx_eq_abs_vec2f, approx_eq_abs_vec3f};
import nibe_gpu::noise::curl::{curl_noise_periodic_2d, curl_noise_periodic_3d};

const tol = 0.00004;

@expects(vec2<bool>(true))
fn test_curl_noise_periodic_2d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec2f(
                curl_noise_periodic_2d(vec2f(-3.25, -0.875), vec2i(5i, 3i), 1234u),
                vec2f(0.519073572, -0.502473097),
                tol,
            ),
            approx_eq_abs_vec2f(
                curl_noise_periodic_2d(vec2f(4.3125, 2.6875), vec2i(5i, 3i), 7u),
                vec2f(0.0755364714, 1.25425278),
                tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_curl_noise_periodic_3d() -> vec2<bool> {
    return vec2(
            approx_eq_abs_vec3f(
                curl_noise_periodic_3d(vec3f(2.25, -2.375, 5.875), vec3i(3i, 4i, 6i), 9u),
                vec3f(-0.444137813, 0.643067882, 0.21066665),
                tol,
            ),
            approx_eq_abs_vec3f(
                curl_noise_periodic_3d(vec3f(-6.5, 0.125, 3.375), vec3i(7i, 1i, 9i), 42u),
                vec3f(-0.0364431366, 0.66717708, 0.165894283),
                tol,
            ),
        );
}

// Shift by (-3, 10) periods in 2D and (-1, -10, 2) periods in 3D. All
// coordinates are exact in `f32`, so both samples should give the same velocity.

@expects(true)
fn test_curl_noise_periodic_tiles_2d() -> bool {
    let period = vec2i(5i, 3i);
    let here = curl_noise_periodic_2d(vec2f(4.3125, 2.6875), period, 7u);
    return approx_eq_abs_vec2f(
            curl_noise_periodic_2d(vec2f(-10.6875, 32.6875), period, 7u),
            here,
            tol,
        );
}

@expects(true)
fn test_curl_noise_periodic_tiles_3d() -> bool {
    let period = vec3i(3i, 4i, 6i);
    let here = curl_noise_periodic_3d(vec3f(2.25, 1.625, 5.875), period, 9u);
    return approx_eq_abs_vec3f(
            curl_noise_periodic_3d(vec3f(-0.75, -38.375, 17.875), period, 9u),
            here,
            tol,
        );
}

// Estimate divergence by adding the slope of each velocity component
// along its own axis. The slopes should cancel. At least one should have
// magnitude 0.5 or more (`spread`), so a constant field fails the test.
//
// The central difference step h = 1/32 is exact in `f32`. The leading error
// is h^2 / 6 times the sum of the corresponding third derivatives where
// the flow is smooth enough. Rounding adds about 1e-6 / h. At these points
// the individual slopes are of order 1, but the error in their sum stays
// well below 0.05.
const h = 0.03125;

@expects(vec2<bool>(true))
fn test_curl_noise_periodic_divergence_2d() -> vec2<bool> {
    var worst = 0.0;
    var spread = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let p = vec2f(0.375, 0.625) + vec2f(1.25, 0.75) * f32(i);
        let x = curl_noise_periodic_2d(p + vec2f(h, 0.0), vec2i(8i), 5u).x
            - curl_noise_periodic_2d(p - vec2f(h, 0.0), vec2i(8i), 5u).x;
        let y = curl_noise_periodic_2d(p + vec2f(0.0, h), vec2i(8i), 5u).y
            - curl_noise_periodic_2d(p - vec2f(0.0, h), vec2i(8i), 5u).y;
        worst = max(worst, abs(x + y) / (2.0 * h));
        spread = max(spread, abs(x) / (2.0 * h));
    }
    return vec2(worst <= 0.05, spread >= 0.5);
}

@expects(vec2<bool>(true))
fn test_curl_noise_periodic_divergence_3d() -> vec2<bool> {
    var worst = 0.0;
    var spread = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let p = vec3f(0.375, 0.625, 0.25) + vec3f(1.25, 0.75, 1.625) * f32(i);
        var sum = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let slope =
                (curl_noise_periodic_3d(p + e, vec3i(8i), 5u)[k]
                    - curl_noise_periodic_3d(p - e, vec3i(8i), 5u)[k]) / (2.0 * h);
            sum += slope;
            spread = max(spread, abs(slope));
        }
        worst = max(worst, abs(sum));
    }
    return vec2(worst <= 0.05, spread >= 0.5);
}
