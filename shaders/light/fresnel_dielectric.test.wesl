// Generated from src/shaders/light/fresnel_dielectric.test.wesl.j2. Do not edit.
import nibe_gpu::light::fresnel::{fresnel_conductor_f32, fresnel_dielectric_f32};
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

// Expected values that are not closed forms come from a double-precision
// evaluation of Fresnel's equations with complex arithmetic, using Python's
// `cmath`. The tolerances allow a few rounding steps in a handful of
// divisions and one square root, including the less accurate division of
// fast math.

@expects(vec4<bool>(true))
fn test_fresnel_dielectric_entering_glass() -> vec4<bool> {
    let got = vec4f(
            // At normal incidence, ((1.5 - 1) / (1.5 + 1))^2.
            fresnel_dielectric_f32(1.0, 1.5),
            fresnel_dielectric_f32(0.5, 1.5),
            fresnel_dielectric_f32(0.2, 1.5),
            // At grazing incidence everything reflects.
            fresnel_dielectric_f32(0.0, 1.5),
        );
    return approx_eq_each_vec4f(got, vec4f(0.04, 0.0891867128, 0.338894391, 1.0), 1e-6, 1e-5);
}

@expects(vec4<bool>(true))
fn test_fresnel_dielectric_leaving_glass() -> vec4<bool> {
    let eta = 1.0 / 1.5;
    let got = vec4f(
            // Head-on, both directions reflect alike.
            fresnel_dielectric_f32(1.0, eta),
            // Inside the critical angle, whose cosine is about 0.745.
            fresnel_dielectric_f32(0.8, eta),
            // Beyond the critical angle the reflection is total.
            fresnel_dielectric_f32(0.5, eta),
            fresnel_dielectric_f32(0.1, eta),
        );
    return approx_eq_each_vec4f(got, vec4f(0.04, 0.114141100, 1.0, 1.0), 1e-6, 1e-5);
}

@expects(true)
fn test_fresnel_dielectric_brewster_angle() -> bool {
    // At Brewster's angle, where $`\tan\theta = \eta`$, the p-polarized part
    // vanishes. For `eta = 2` the cosine is $`1/\sqrt{5}`$, the refracted
    // cosine is $`2/\sqrt{5}`$, and the s-polarized amplitude is -3/5, so the
    // reflectance is 0.36 / 2.
    return approx_eq_f32(fresnel_dielectric_f32(inverseSqrt(5.0), 2.0), 0.18, 1e-6, 1e-5);
}

@expects(vec3<bool>(true))
fn test_fresnel_dielectric_reciprocity() -> vec3<bool> {
    // Light following the same path in either direction reflects equally. For
    // each angle of incidence into glass, compute the refracted cosine from
    // Snell's law and send the light back out along it.
    let eta = 1.5;
    let cos_i = vec3f(0.9, 0.6, 0.3);
    let cos_t = sqrt(1.0 - (1.0 - cos_i * cos_i) / (eta * eta));
    let forward = vec3f(
            fresnel_dielectric_f32(cos_i.x, eta),
            fresnel_dielectric_f32(cos_i.y, eta),
            fresnel_dielectric_f32(cos_i.z, eta),
        );
    let backward = vec3f(
            fresnel_dielectric_f32(cos_t.x, 1.0 / eta),
            fresnel_dielectric_f32(cos_t.y, 1.0 / eta),
            fresnel_dielectric_f32(cos_t.z, 1.0 / eta),
        );
    return approx_eq_each_vec3f(forward, backward, 1e-6, 1e-5);
}

@expects(vec4<bool>(true))
fn test_fresnel_dielectric_without_boundary() -> vec4<bool> {
    // Equal indices reflect nothing at any angle but grazing, including
    // cosines small enough that $`1 - \cos^2\theta`$ rounds to 1.
    let got = vec4f(
            fresnel_dielectric_f32(1.0, 1.0),
            fresnel_dielectric_f32(0.5, 1.0),
            fresnel_dielectric_f32(1e-3, 1.0),
            fresnel_dielectric_f32(1e-4, 1.0),
        );
    return approx_eq_each_vec4f(got, vec4f(0.0), 1e-6, 0.0);
}

@expects(vec3<bool>(true))
fn test_fresnel_dielectric_index_near_one_at_small_cosines() -> vec3<bool> {
    // A boundary with nearly equal indices reflects strongly only very close
    // to grazing incidence. Reference values come from the complex-arithmetic
    // evaluation at 50 digits, with the inputs rounded to `f32`.
    let got = vec3f(
            fresnel_dielectric_f32(1e-3, 1.001),
            fresnel_dielectric_f32(0.01, 1.001),
            fresnel_dielectric_f32(0.1, 1.001),
        );
    return approx_eq_each_vec3f(got, vec3f(0.914387972, 0.411554273, 0.00203180827), 1e-6, 1e-5);
}

@expects(vec2<bool>(true))
fn test_fresnel_dielectric_rises_to_total_reflection() -> vec2<bool> {
    // Leaving glass, the reflectance climbs steeply towards 1 as the cosine
    // falls to the critical cosine, about 0.7453560, beyond which the
    // reflection is total. Near that cosine the result is sensitive to the
    // last bit of `eta`, which fast math may round differently, so the second
    // check allows `1e-3`.
    let eta = 0.6666666865348816;
    return vec2(
            approx_eq_f32(fresnel_dielectric_f32(0.7463559508323669, eta), 0.719611602, 1e-5, 1e-5),
            approx_eq_f32(fresnel_dielectric_f32(0.7453659772872925, eta), 0.966966436, 1e-3, 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_fresnel_dielectric_matches_conductor_without_extinction() -> vec3<bool> {
    // The conductor formula with a tiny extinction coefficient is another
    // derivation of the same reflectance; the difference from `k` is of order
    // $`k^2`$, far below the tolerance.
    let k = 1e-6;
    let cos_theta = vec3f(0.9, 0.5, 0.2);
    let dielectric = vec3f(
            fresnel_dielectric_f32(cos_theta.x, 2.4),
            fresnel_dielectric_f32(cos_theta.y, 2.4),
            fresnel_dielectric_f32(cos_theta.z, 2.4),
        );
    let conductor = vec3f(
            fresnel_conductor_f32(cos_theta.x, 2.4, k),
            fresnel_conductor_f32(cos_theta.y, 2.4, k),
            fresnel_conductor_f32(cos_theta.z, 2.4, k),
        );
    return approx_eq_each_vec3f(dielectric, conductor, 1e-6, 1e-5);
}
