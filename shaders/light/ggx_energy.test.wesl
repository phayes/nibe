// Generated from src/shaders/light/ggx_energy.test.wesl.j2. Do not edit.
import nibe_gpu::light::brdf::{diffuse_lambert_f32, specular_ggx};
import nibe_gpu::light::fresnel::fresnel_schlick_vec3f;
import nibe_gpu::light::ggx_energy::{
    ggx_albedo,
    ggx_albedo_average,
    ggx_albedo_schlick_f32,
    ggx_albedo_schlick_vec3f,
    ggx_base_weight_f32,
    ggx_base_weight_vec3f,
    ggx_multiscatter_brdf_f32,
    ggx_multiscatter_brdf_vec3f,
    ggx_multiscatter_scale_f32,
    ggx_multiscatter_scale_vec3f
};
import nibe_gpu::light::ggx_sampling::{ggx_reflection_weight, ggx_sample_reflection};
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};
import nibe_gpu::rand::sequence::halton_2d;

// Literal expected values come from `misc/tools/references/light/ggx_energy.py`
// (NumPy 2.4.4). It integrates the highlight in double precision and uses none
// of the fitted formulas. Tolerances are the errors stated in the documentation
// or smaller.
//
// Other tests integrate `specular_ggx` here, with the added light, and compare
// the total with the light received.

@expects(vec4<bool>(true))
fn test_ggx_albedo_values() -> vec4<bool> {
    let albedo = vec4f(
            ggx_albedo(1.0, 0.25),
            ggx_albedo(0.6, 0.25),
            ggx_albedo(0.1, 0.25),
            ggx_albedo(0.6, 0.64),
        );
    return approx_eq_each_vec4f(
            albedo,
            vec4f(0.91581243, 0.87172051, 0.89162235, 0.59877911),
            0.004,
            0.0,
        );
}

@expects(vec3<bool>(true))
fn test_ggx_albedo_values_near_narrow_and_shallow() -> vec3<bool> {
    let albedo = vec3f(ggx_albedo(0.02, 0.01), ggx_albedo(0.2, 0.64), ggx_albedo(0.3, 0.09));
    return approx_eq_each_vec3f(albedo, vec3f(0.91353279, 0.74890128, 0.94587488), 0.004, 0.0);
}

@expects(true)
fn test_ggx_albedo_at_full_width() -> bool {
    // At width 1 the integral has the closed form $`1 - \mu \ln(1 + 1/\mu)`$.
    var close = 0u;
    for(var i = 1u; i <= 256u; i++) {
        let mu = f32(i) / 256.0;
        close += u32(approx_eq_abs_f32(ggx_albedo(mu, 1.0), 1.0 - mu * log(1.0 + 1.0 / mu), 0.004));
    }
    return close == 256u;
}

@expects(vec4<bool>(true))
fn test_ggx_albedo_average_values() -> vec4<bool> {
    let average = vec4f(
            ggx_albedo_average(0.01),
            ggx_albedo_average(0.09),
            ggx_albedo_average(0.25),
            ggx_albedo_average(0.64),
        );
    return approx_eq_each_vec4f(
            average,
            vec4f(0.99949055, 0.97650672, 0.88232338, 0.60421238),
            0.003,
            0.0,
        );
}

@expects(true)
fn test_ggx_albedo_average_at_full_width() -> bool {
    // Integrating the closed form at width 1 gives $`\frac{4}{3} - \frac{4}{3} \ln 2`$.
    return approx_eq_abs_f32(ggx_albedo_average(1.0), 0.40913709, 0.003);
}

@expects(vec4f(1.0))
fn test_ggx_albedo_of_mirror_and_grazing_view() -> vec4f {
    // A perfect mirror loses nothing, and neither does a view along the surface.
    return vec4f(
            ggx_albedo(0.5, 0.0),
            ggx_albedo(0.0, 0.0),
            ggx_albedo(0.0, 0.5),
            ggx_albedo_average(0.0),
        );
}

@expects(vec3<bool>(true))
fn test_ggx_albedo_schlick_values_oblique() -> vec3<bool> {
    // View cosine 0.6 at width 0.25.
    let albedo = ggx_albedo_schlick_vec3f(0.6, 0.25, vec3f(0.0, 0.04, 0.8));
    return approx_eq_each_vec3f(albedo, vec3f(0.01095344, 0.04538412, 0.69956710), 0.007, 0.0);
}

@expects(vec3<bool>(true))
fn test_ggx_albedo_schlick_values_shallow() -> vec3<bool> {
    // View cosine 0.1 at width 0.25, where the Fresnel term varies most.
    let albedo = ggx_albedo_schlick_vec3f(0.1, 0.25, vec3f(0.0, 0.04, 0.8));
    return approx_eq_each_vec3f(albedo, vec3f(0.13969245, 0.16976965, 0.74123637), 0.007, 0.0);
}

@expects(vec3<bool>(true))
fn test_ggx_albedo_schlick_scalar_values() -> vec3<bool> {
    let albedo = vec3f(
            ggx_albedo_schlick_f32(0.02, 0.01, 0.04),
            ggx_albedo_schlick_f32(0.2, 0.64, 0.04),
            ggx_albedo_schlick_f32(0.3, 0.09, 0.5),
        );
    return approx_eq_each_vec3f(albedo, vec3f(0.78020113, 0.05734163, 0.54091013), 0.007, 0.0);
}

@expects(vec3<bool>(true))
fn test_ggx_albedo_schlick_of_mirror() -> vec3<bool> {
    // On a perfect mirror every facet faces the normal, so this is Schlick's
    // reflectance at the view angle. The cosine 0.5 has weight $`1/32`$.
    let f0 = vec3f(0.0, 0.04, 0.8);
    return approx_eq_each_vec3f(
            ggx_albedo_schlick_vec3f(0.5, 0.0, f0),
            f0 + (1.0 - f0) / 32.0,
            0.007,
            0.0,
        );
}

@expects(vec3<bool>(true))
fn test_ggx_multiscatter_brdf_values() -> vec3<bool> {
    let lobe = ggx_multiscatter_brdf_vec3f(0.6, 0.2, 0.64, vec3f(1.0, 0.5, 0.04));
    return approx_eq_each_vec3f(lobe, vec3f(0.08102443, 0.01898993, 0.00044835), 0.0, 0.04);
}

@expects(true)
fn test_ggx_multiscatter_brdf_scalar_value() -> bool {
    return approx_eq_abs_f32(
            ggx_multiscatter_brdf_f32(0.6, 0.2, 0.25, 0.5),
            0.01389288,
            0.04 * 0.01389288,
        );
}

@expects(vec3<bool>(true))
fn test_ggx_multiscatter_scale_values() -> vec3<bool> {
    let scale = ggx_multiscatter_scale_vec3f(0.2, 0.64, vec3f(1.0, 0.5, 0.04));
    return approx_eq_each_vec3f(scale, vec3f(1.33528948, 1.15002167, 1.02164559), 0.01, 0.0);
}

@expects(true)
fn test_ggx_multiscatter_scale_scalar_value() -> bool {
    return approx_eq_abs_f32(ggx_multiscatter_scale_f32(0.2, 0.25, 0.5), 1.0901206, 0.01);
}

@expects(vec3<bool>(true))
fn test_ggx_base_weight_values() -> vec3<bool> {
    // With a head-on reflectance of 1, no light reaches the base.
    let weight = ggx_base_weight_vec3f(0.6, 0.2, 0.64, vec3f(1.0, 0.5, 0.04));
    return approx_eq_each_vec3f(weight, vec3f(0.0, 0.55463515, 0.94323368), 0.007, 0.0);
}

@expects(true)
fn test_ggx_base_weight_scalar_value() -> bool {
    return approx_eq_abs_f32(ggx_base_weight_f32(0.6, 0.2, 0.25, 0.04), 0.87785418, 0.007);
}

@expects(vec3<bool>(true))
fn test_ggx_base_weight_of_smooth_surface() -> vec3<bool> {
    // On a perfect mirror 1 - R is $`(1 - F_0)(1 - (1 - \mu)^5)`$ and its average
    // is $`\frac{20}{21}(1 - F_0)`$. The cosine 0.5 gives $`31/32`$.
    let f0 = vec3f(0.0, 0.04, 0.8);
    let expected = (1.0 - f0) * 1.05 * (31.0 / 32.0) * (31.0 / 32.0);
    return approx_eq_each_vec3f(ggx_base_weight_vec3f(0.5, 0.5, 0.0, f0), expected, 0.007, 0.0);
}

@expects(vec4<bool>(true))
fn test_ggx_energy_limits_are_finite() -> vec4<bool> {
    // Zero cosines and widths could give 0/0.
    return vec4(
            ggx_multiscatter_brdf_f32(0.0, 0.0, 0.0, 0.5) == 0.0,
            ggx_multiscatter_brdf_f32(0.0, 0.7, 0.5, 0.5) == 0.0,
            approx_eq_abs_f32(ggx_multiscatter_scale_f32(0.0, 0.0, 0.5), 1.0, 1e-6),
            ggx_base_weight_f32(0.3, 0.7, 0.5, 1.0) == 0.0,
        );
}

// Each pair gives the cosine of a grazing angle and the highlight width.
// Storing the pairs prevents the compiler from evaluating the calls in advance.
// The pairs are `(2^-11, 2^-17)`, `(2^-20, 2^-20)`, `(2^-14, 2^-20)` and
// `(2^-24, 2^-20)`.
@group(1) @binding(0)
var<storage, read> grazing: array<vec2f>;

// Light nearly parallel to the surface gives very small cosines. Products can
// underflow even though all four results fit in `f32`. The expected values come
// from evaluating the fitted formula in double precision with `f0 = 1`. Only
// the third case uses different cosines for the two directions, 2^-14 and
// 2^-20.
@buffer(
    grazing,
    array(
        0x3a000000u,
        0x37000000u,
        0x35800000u,
        0x35800000u,
        0x38800000u,
        0x35800000u,
        0x33800000u,
        0x35800000u,
    ),
)
@expects(vec4<bool>(true))
fn test_ggx_multiscatter_brdf_of_narrow_highlight_at_grazing_angles() -> vec4<bool> {
    let lobe = vec4f(
            ggx_multiscatter_brdf_f32(grazing[0].x, grazing[0].x, grazing[0].y, 1.0),
            ggx_multiscatter_brdf_f32(grazing[1].x, grazing[1].x, grazing[1].y, 1.0),
            ggx_multiscatter_brdf_f32(grazing[2].x, grazing[1].x, grazing[2].y, 1.0),
            ggx_multiscatter_brdf_f32(grazing[3].x, grazing[3].x, grazing[3].y, 1.0),
        );
    return approx_eq_each_vec4f(
            lobe,
            vec4f(7.65166004, 249863305.0, 321080.786, 4193317.48),
            0.0,
            1e-5,
        );
}

@expects(true)
fn test_ggx_energy_is_reciprocal() -> bool {
    var close = 0u;
    for(var i = 1u; i <= 512u; i++) {
        let cosines = halton_2d(i);
        let shape = halton_2d(i + 9000u);

        // Both functions multiply about ten rounded terms.
        let lobe = ggx_multiscatter_brdf_f32(cosines.x, cosines.y, shape.x, shape.y);
        let lobe_swapped = ggx_multiscatter_brdf_f32(cosines.y, cosines.x, shape.x, shape.y);
        let base = ggx_base_weight_f32(cosines.x, cosines.y, shape.x, shape.y);
        let base_swapped = ggx_base_weight_f32(cosines.y, cosines.x, shape.x, shape.y);
        close += u32(
                lobe > 0.0 && base > 0.0 && abs(lobe - lobe_swapped) <= 1e-5 * lobe
                && abs(base - base_swapped) <= 1e-5 * base,
            );
    }
    return close == 512u;
}

// Returns the fraction of light a surface with a white matte base reflects
// towards a view, by quadrature over light directions.
//
// Squared midpoints in height place more nodes near the horizon, where the BRDF
// changes fastest. For the views and widths below, the error is under 0.001.
fn reflected_by_quadrature(n_dot_v: f32, alpha: f32, f0: vec3f) -> vec3f {
    let view = vec3f(sqrt(1.0 - n_dot_v * n_dot_v), 0.0, n_dot_v);
    var sum = vec3f(0.0);
    for(var i = 0u; i < 8192u; i++) {
        let t = (f32(i / 128u) + 0.5) / 64.0;
        let angle = tau * (f32(i % 128u) + 0.5) / 128.0;
        let z = t * t;
        let to_light = vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
        let half_vector = normalize(view + to_light);

        // Add the first bounce, the later bounces and the base.
        let fresnel = fresnel_schlick_vec3f(saturate(dot(view, half_vector)), f0);
        let first = fresnel * specular_ggx(saturate(half_vector.z), z, n_dot_v, alpha);
        let later = ggx_multiscatter_brdf_vec3f(z, n_dot_v, alpha, f0);
        let base = ggx_base_weight_vec3f(z, n_dot_v, alpha, f0) * diffuse_lambert_f32(1.0);
        sum += (first + later + base) * (z * t);
    }
    return sum * (2.0 * tau / 8192.0);
}

// The first channel is a white metal, which has no base. The others are a
// tinted and an ordinary nonmetal.

@expects(true)
fn test_ggx_energy_white_furnace_rough_head_on() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(1.0, 1.0, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

@expects(true)
fn test_ggx_energy_white_furnace_rough_oblique() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(0.6, 1.0, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

@expects(true)
fn test_ggx_energy_white_furnace_rough_shallow() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(0.1, 1.0, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

@expects(true)
fn test_ggx_energy_white_furnace_medium_oblique() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(0.6, 0.5, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

@expects(true)
fn test_ggx_energy_white_furnace_medium_shallow() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(0.2, 0.5, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

@expects(true)
fn test_ggx_energy_white_furnace_glossy_oblique() -> bool {
    // Allow 0.007 for the fit and 0.001 for the quadrature.
    let reflected = reflected_by_quadrature(0.6, 0.25, vec3f(1.0, 0.5, 0.04));
    return approx_eq_abs_vec3f(reflected, vec3f(1.0), 0.008);
}

// Returns the fraction of light that sampled rays carry away from a white
// surface after one bounce. This is the single-bounce albedo.
fn reflected_by_sampling(n_dot_v: f32, alpha: f32) -> f32 {
    let view = vec3f(sqrt((1.0 - n_dot_v) * (1.0 + n_dot_v)), 0.0, n_dot_v);
    var sum = 0.0;
    for(var i = 0u; i < 16384u; i++) {
        let u = (vec2f(f32(i / 128u), f32(i % 128u)) + 0.5) / 128.0;
        let to_light = ggx_sample_reflection(view, alpha, u);
        sum += ggx_reflection_weight(to_light.z, n_dot_v, alpha);
    }
    return sum / 16384.0;
}

// Returns the fraction of light that the added highlight of a white surface
// reflects. It depends on the light's cosine alone. Exponential spacing
// resolves the ring that narrow highlights leave at the horizon.
fn added_by_quadrature(n_dot_v: f32, alpha: f32) -> f32 {
    var sum = 0.0;
    for(var i = 0u; i < 512u; i++) {
        let n_dot_l = exp(-18.0 * (f32(i) + 0.5) / 512.0);
        sum += ggx_multiscatter_brdf_f32(n_dot_l, n_dot_v, alpha, 1.0) * n_dot_l * n_dot_l;
    }
    return sum * tau * 18.0 / 512.0;
}

@expects(true)
fn test_ggx_energy_narrow_white_furnace_at_horizon() -> bool {
    // Allow 0.005 for the fit and 0.0005 for the sample grid and rounding.
    let reflected = reflected_by_sampling(0.01, 0.01) + added_by_quadrature(0.01, 0.01);
    return approx_eq_abs_f32(reflected, 1.0, 0.0055);
}

@expects(true)
fn test_ggx_energy_narrow_white_furnace_near_horizon() -> bool {
    // Allow 0.005 for the fit and 0.0005 for the sample grid and rounding.
    let reflected = reflected_by_sampling(0.03, 0.01) + added_by_quadrature(0.03, 0.01);
    return approx_eq_abs_f32(reflected, 1.0, 0.0055);
}

@expects(true)
fn test_ggx_energy_narrow_white_furnace_very_narrow() -> bool {
    // Allow 0.005 for the fit and 0.0005 for the sample grid and rounding.
    let reflected = reflected_by_sampling(0.001, 0.001) + added_by_quadrature(0.001, 0.001);
    return approx_eq_abs_f32(reflected, 1.0, 0.0055);
}

@expects(true)
fn test_ggx_energy_narrow_white_furnace_smooth() -> bool {
    // Allow 0.005 for the fit and 0.0005 for the sample grid and rounding.
    let reflected = reflected_by_sampling(0.5, 0.001) + added_by_quadrature(0.5, 0.001);
    return approx_eq_abs_f32(reflected, 1.0, 0.0055);
}

@expects(vec4<bool>(true))
fn test_ggx_multiscatter_scale_of_sampled_rays() -> vec4<bool> {
    // Allow 0.008 for the fit and 0.0005 for the sample grid and rounding.
    let reflected = vec4f(
            reflected_by_sampling(1.0, 1.0) * ggx_multiscatter_scale_f32(1.0, 1.0, 1.0),
            reflected_by_sampling(0.6, 0.5) * ggx_multiscatter_scale_f32(0.6, 0.5, 1.0),
            reflected_by_sampling(0.1, 0.25) * ggx_multiscatter_scale_f32(0.1, 0.25, 1.0),
            reflected_by_sampling(0.01, 0.01) * ggx_multiscatter_scale_f32(0.01, 0.01, 1.0),
        );
    return approx_eq_each_vec4f(reflected, vec4f(1.0), 0.0085, 0.0);
}

@expects(true)
fn test_ggx_multiscatter_scale_restores_white_metal() -> bool {
    // At width 1 the closed form gives the light in the unscaled highlight.
    var close = 0u;
    for(var i = 1u; i <= 256u; i++) {
        let mu = f32(i) / 256.0;
        let single = 1.0 - mu * log(1.0 + 1.0 / mu);
        close += u32(
                approx_eq_abs_f32(single * ggx_multiscatter_scale_f32(mu, 1.0, 1.0), 1.0, 0.008),
            );
    }
    return close == 256u;
}
