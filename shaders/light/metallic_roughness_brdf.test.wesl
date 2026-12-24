// Generated from src/shaders/light/metallic_roughness_brdf.test.wesl.j2. Do not edit.
import nibe_gpu::light::metallic_roughness::{MetallicRoughness, metallic_roughness_brdf};
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec3f, approx_eq_each_vec3f};
import nibe_gpu::rand::sequence::halton_2d;
import nibe_gpu::transforms::frame::orthonormal_basis;

// NumPy 2.4.4 evaluated every reference in double precision directly from the
// published equations, without the library's code:
//
// - $`D = \alpha^2 / (\pi (\alpha^2 h_z^2 + h_x^2 + h_y^2)^2)`$ and
//   $`G_2 = 1/(1+\Lambda_l+\Lambda_v)`$, with
//   $`\Lambda = (\sqrt{1+\alpha^2\tan^2\theta}-1)/2`$.
// - Schlick's reflectance $`F_0 + (1-F_0)(1-c)^5`$.
// - The matte base $`\frac{21}{20\pi} c (1-m)(1-F_0)(1-(1-l_z)^5)(1-(1-v_z)^5)`$.
//
// Integrals use at least 400 Gauss-Legendre nodes in height and 800 azimuths.

const plastic = MetallicRoughness(0.0, 0.5, 0.04, vec3f(0.8, 0.4, 0.1));
const metal = MetallicRoughness(1.0, 0.5, 0.04, vec3f(0.9, 0.6, 0.3));
const blend = MetallicRoughness(0.5, 0.7, 0.08, vec3f(0.8, 0.4, 0.1));

const ez = vec3f(0.0, 0.0, 1.0);
const oblique = vec3f(0.48, -0.64, 0.6);

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_of_nonmetal_in_highlight() -> vec3<bool> {
    let brdf = metallic_roughness_brdf(plastic, oblique, vec3f(-0.48, 0.64, 0.6));
    return approx_eq_each_vec3f(brdf, vec3f(0.418650082, 0.292922533, 0.198626872), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_of_nonmetal_beside_highlight() -> vec3<bool> {
    let brdf = metallic_roughness_brdf(plastic, oblique, vec3f(0.64, 0.48, 0.6));
    return approx_eq_each_vec3f(brdf, vec3f(0.253529874, 0.127802326, 0.033506664), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_of_metal() -> vec3<bool> {
    let brdf = metallic_roughness_brdf(metal, oblique, ez);
    return approx_eq_each_vec3f(brdf, vec3f(0.116222982, 0.077482553, 0.038742123), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_of_blend() -> vec3<bool> {
    let brdf = metallic_roughness_brdf(blend, oblique, vec3f(0.64, 0.48, 0.6));
    return approx_eq_each_vec3f(brdf, vec3f(0.175224433, 0.090109575, 0.026273431), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_peak_at_zero_roughness() -> vec3<bool> {
    // The narrowest width is 2^-10. Seen head-on, the peak is
    // $`F_0 / (4 \pi \alpha^2)`$.
    var mirror = metal;
    mirror.roughness = 0.0;
    let brdf = metallic_roughness_brdf(mirror, ez, ez);
    return approx_eq_each_vec3f(brdf, vec3f(75098.7241, 50065.8161, 25032.9080), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_at_grazing_view() -> vec3<bool> {
    // The matte base vanishes, leaving a colourless highlight at its limit.
    let brdf = metallic_roughness_brdf(plastic, vec3f(1.0, 0.0, 0.0), ez);
    return approx_eq_each_vec3f(brdf, vec3f(0.005930992), 0.0, 1e-5);
}

@expects(vec3f(0.0))
fn test_metallic_roughness_brdf_zero_below_surface() -> vec3f {
    // The half vector still points out of the surface, so the highlight's
    // density alone would not give zero.
    return metallic_roughness_brdf(plastic, oblique, vec3f(0.96, 0.0, -0.28));
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_brdf_fully_reflective_nonmetal() -> vec3<bool> {
    // With a head-on reflectance of 1, no light reaches the matte base. At
    // roughness 1, the head-on highlight is $`1/(4\pi)`$ whatever the colour.
    let material = MetallicRoughness(0.0, 1.0, 1.0, vec3f(0.8, 0.4, 0.1));
    let brdf = metallic_roughness_brdf(material, ez, ez);
    return approx_eq_each_vec3f(brdf, vec3f(0.07957747), 0.0, 1e-5);
}

// Returns a direction in the upper hemisphere, at least 0.02 above the horizon.
fn upper_direction(u: vec2f) -> vec3f {
    let z = mix(0.02, 1.0, u.x);
    let angle = tau * u.y;
    return vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
}

@expects(true)
fn test_metallic_roughness_brdf_is_reciprocal() -> bool {
    var close = 0u;
    for(var i = 1u; i <= 1024u; i++) {
        // Pair each direction with one from a distant part of the sequence.
        let view = upper_direction(halton_2d(i));
        let to_light = upper_direction(halton_2d(5000u - 3u * i));

        // Cover nonmetals, metals and blends from roughness 0.3 to 1.
        let shape = halton_2d(i + 9000u);
        let material = MetallicRoughness(
                shape.x,
                mix(0.3, 1.0, shape.y),
                0.04,
                vec3f(0.8, 0.4, 0.1),
            );

        // Rounding in the half vector adds about 2^-20 / 0.09 at the narrowest.
        let forward = metallic_roughness_brdf(material, view, to_light);
        let backward = metallic_roughness_brdf(material, to_light, view);
        close += u32(all(abs(forward - backward) <= 4e-5 * forward) && all(forward > vec3f(0.0)));
    }
    return close == 1024u;
}

// Integrates the BRDF times (n·l) over the hemisphere. Squared midpoints in
// height place more nodes near the horizon, where the BRDF changes fastest.
fn reflected_by_quadrature(material: MetallicRoughness, view: vec3f) -> vec3f {
    var sum = vec3f(0.0);
    for(var i = 0u; i < 8192u; i++) {
        let t = (f32(i / 128u) + 0.5) / 64.0;
        let angle = tau * (f32(i % 128u) + 0.5) / 128.0;
        let z = t * t;
        let to_light = vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
        sum += metallic_roughness_brdf(material, view, to_light) * (z * t);
    }
    return sum * (2.0 * tau / 8192.0);
}

@expects(true)
fn test_metallic_roughness_white_furnace_rough_metal_head_on() -> bool {
    // A white metal at roughness 1 loses 69.3% of the light, all of it to
    // reflections between facets that the model leaves out.
    let white = MetallicRoughness(1.0, 1.0, 0.04, vec3f(1.0));
    return approx_eq_abs_vec3f(reflected_by_quadrature(white, ez), vec3f(0.30685), 0.001);
}

@expects(true)
fn test_metallic_roughness_white_furnace_metal_oblique() -> bool {
    let white = MetallicRoughness(1.0, 0.5, 0.04, vec3f(1.0));
    return approx_eq_abs_vec3f(reflected_by_quadrature(white, oblique), vec3f(0.87172), 0.001);
}

@expects(true)
fn test_metallic_roughness_white_furnace_nonmetal_oblique() -> bool {
    let white = MetallicRoughness(0.0, 0.5, 0.04, vec3f(1.0));
    return approx_eq_abs_vec3f(reflected_by_quadrature(white, oblique), vec3f(0.99555), 0.001);
}

@expects(true)
fn test_metallic_roughness_white_furnace_nonmetal_shallow() -> bool {
    let white = MetallicRoughness(0.0, 1.0, 0.04, vec3f(1.0));
    let shallow = vec3f(0.59699246, -0.79598995, 0.1);
    return approx_eq_abs_vec3f(reflected_by_quadrature(white, shallow), vec3f(0.44645), 0.001);
}

@expects(true)
fn test_metallic_roughness_coloured_blend_reflects_reference_albedo() -> bool {
    let albedo = reflected_by_quadrature(blend, oblique);
    return approx_eq_abs_vec3f(albedo, vec3f(0.673081403, 0.353214239, 0.113313866), 0.001);
}

// Copied from the module's introduction.
fn shade(
    material: MetallicRoughness,
    normal: vec3f,
    view: vec3f,
    to_light: vec3f,
    radiance: vec3f,
) -> vec3f {
    let frame = orthonormal_basis(normal);
    let local_light = to_light * frame;
    var visible = material;
    visible.roughness = max(material.roughness, 0.045);
    let brdf = metallic_roughness_brdf(visible, view * frame, local_light);
    return brdf * radiance * max(local_light.z, 0.0);
}

@expects(true)
fn test_metallic_roughness_shade_example() -> bool {
    // Place the surface normal along +x. The view keeps its cosine of 0.6 and
    // the light lies along the normal. Doubling the light doubles the result.
    let view = vec3f(0.6, 0.48, -0.64);
    let normal = vec3f(1.0, 0.0, 0.0);
    let shaded = shade(metal, normal, view, normal, vec3f(2.0));
    let expected = vec3f(0.232445964, 0.154965106, 0.077484246);
    return approx_eq_abs_vec3f(shaded, expected, 1e-5);
}
