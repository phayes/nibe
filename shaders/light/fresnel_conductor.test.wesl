// Generated from src/shaders/light/fresnel_conductor.test.wesl.j2. Do not edit.
import nibe_gpu::light::fresnel::{fresnel_conductor_f32, fresnel_conductor_vec3f};
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

// Expected values that are not closed forms come from a double-precision
// evaluation of Fresnel's equations with a complex index of refraction, using
// Python's `cmath`. The tolerances allow a few rounding steps in the square
// roots and divisions, including the less accurate division of fast math.

@expects(vec4<bool>(true))
fn test_fresnel_conductor_angles_f32() -> vec4<bool> {
    let got = vec4f(
            // At normal incidence, (0.8^2 + 3^2) / (1.2^2 + 3^2) = 9.64 / 10.44.
            fresnel_conductor_f32(1.0, 0.2, 3.0),
            fresnel_conductor_f32(0.5, 0.2, 3.0),
            // A weakly absorbing material, nearer a dielectric.
            fresnel_conductor_f32(0.3, 1.5, 0.5),
            // At grazing incidence everything reflects.
            fresnel_conductor_f32(0.0, 0.2, 3.0),
        );
    return approx_eq_each_vec4f(got, vec4f(0.923371648, 0.918411085, 0.273226548, 1.0), 1e-6, 1e-5);
}

// Approximate indices of gold for red, green and blue, which reflect red
// strongly and blue weakly.
const gold_eta = vec3f(0.18, 0.42, 1.37);
const gold_k = vec3f(3.42, 2.35, 1.77);

@expects(vec3<bool>(true))
fn test_fresnel_conductor_gold_normal_incidence_vec3f() -> vec3<bool> {
    return approx_eq_each_vec3f(
            fresnel_conductor_vec3f(1.0, gold_eta, gold_k),
            vec3f(0.944991137, 0.777155818, 0.373699970),
            1e-6,
            1e-5,
        );
}

@expects(vec3<bool>(true))
fn test_fresnel_conductor_gold_oblique_vec3f() -> vec3<bool> {
    return approx_eq_each_vec3f(
            fresnel_conductor_vec3f(0.5, gold_eta, gold_k),
            vec3f(0.939539841, 0.781202507, 0.413367831),
            1e-6,
            1e-5,
        );
}

@expects(vec3<bool>(true))
fn test_fresnel_conductor_gold_near_grazing_vec3f() -> vec3<bool> {
    return approx_eq_each_vec3f(
            fresnel_conductor_vec3f(0.1, gold_eta, gold_k),
            vec3f(0.964760156, 0.910203837, 0.735714261),
            1e-6,
            1e-5,
        );
}

@expects(vec3<bool>(true))
fn test_fresnel_conductor_grazing_vec3f() -> vec3<bool> {
    return approx_eq_each_vec3f(
            fresnel_conductor_vec3f(0.0, gold_eta, gold_k),
            vec3f(1.0),
            1e-6,
            0.0,
        );
}

// $`2^{-30}`$ and $`2^{30}`$, the documented bounds on `eta` and `k`.
const two_m30 = 9.31322574615478515625e-10;
const two_p30 = 1073741824.0;

@expects(vec2<bool>(true))
fn test_fresnel_conductor_index_near_one_near_grazing_f32() -> vec2<bool> {
    // With `eta = 1` and almost no extinction the reflectance near grazing
    // incidence depends on cosines too small to survive $`1 - \cos^2\theta`$.
    // The references come from the complex-arithmetic evaluation at 50
    // digits, with the inputs rounded to `f32`. The relative tolerance allows
    // a few rounding steps in the square roots and divisions.
    return vec2(
            approx_eq_f32(fresnel_conductor_f32(1e-4, 1.0, two_m30), 0.00214072108, 0.0, 1e-4),
            approx_eq_f32(fresnel_conductor_f32(1e-3, 1.0, two_m30), 2.16839678e-7, 0.0, 1e-4),
        );
}

@expects(vec3<bool>(true))
fn test_fresnel_conductor_near_grazing_vec3f() -> vec3<bool> {
    return approx_eq_each_vec3f(
            fresnel_conductor_vec3f(1e-4, vec3f(1.0, 1.5, 0.2), vec3f(two_m30, 0.5, 3.0)),
            vec3f(0.00214072108, 0.999500730, 0.999954480),
            1e-6,
            1e-4,
        );
}

@expects(vec4<bool>(true))
fn test_fresnel_conductor_index_bounds_f32() -> vec4<bool> {
    // At the documented bounds the results are close to 1 but must stay
    // finite. Head-on with both parts at the lower bound, a narrower bound
    // would leave zero over zero.
    let got = vec4f(
            fresnel_conductor_f32(1.0, two_m30, two_m30),
            fresnel_conductor_f32(0.5, two_m30, two_p30),
            fresnel_conductor_f32(1.0, two_p30, two_p30),
            fresnel_conductor_f32(0.5, two_p30, two_m30),
        );
    return approx_eq_each_vec4f(got, vec4f(0.999999996, 1.0, 0.999999998, 0.999999995), 1e-6, 0.0);
}

@expects(vec3<bool>(true))
fn test_fresnel_conductor_index_bounds_vec3f() -> vec3<bool> {
    // A tiny extinction coefficient leaves a dielectric of index 4, whose
    // head-on reflectance is (3 / 5)^2.
    let got = fresnel_conductor_vec3f(
            1.0,
            vec3f(two_m30, two_p30, 4.0),
            vec3f(two_m30, two_p30, two_m30),
        );
    return approx_eq_each_vec3f(got, vec3f(0.999999996, 0.999999998, 0.36), 1e-6, 1e-5);
}

@expects(true)
fn test_fresnel_conductor_tiny_extinction_oblique_f32() -> bool {
    return approx_eq_f32(fresnel_conductor_f32(0.5, 4.0, two_m30), 0.357911973, 1e-6, 1e-5);
}

@expects(vec2<bool>(true))
fn test_fresnel_conductor_cancellation_cases_f32() -> vec2<bool> {
    // Two cases where a direct closed form loses accuracy, from a search of
    // the documented domain against the 50-digit complex-arithmetic
    // reference, with inputs written as their exact `f32` values.
    //
    // - An index just above 1 with a little extinction reflects almost
    //   nothing, so the result is a small difference of nearly equal terms.
    // - An index well below 1 with a little extinction, beyond the critical
    //   angle, reflects almost everything: the result falls short of 1 by
    //   about `6e-4`, which the tolerance of `1e-5` must resolve.
    return vec2(
            approx_eq_f32(
                fresnel_conductor_f32(
                    0.8282266855239868,
                    1.0007871389389038,
                    0.0012803522404283285,
                ),
                6.82274640e-7,
                0.0,
                1e-4,
            ),
            approx_eq_f32(
                fresnel_conductor_f32(
                    0.6971952319145203,
                    0.06770431250333786,
                    0.0015293743927031755,
                ),
                0.999390541,
                0.0,
                1e-5,
            ),
        );
}
