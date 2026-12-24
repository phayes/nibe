// Generated from src/shaders/light/metallic_roughness_sample.test.wesl.j2. Do not edit.
import nibe_gpu::hash::float::hash_to_unit_vec3f;
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::light::metallic_roughness::{
    MetallicRoughness,
    MetallicRoughnessSample,
    metallic_roughness_pdf,
    metallic_roughness_sample
};
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};
import nibe_gpu::transforms::frame::orthonormal_basis;

// References come from the NumPy 2.4.4 calculation described in
// `metallic_roughness_brdf.test`. The density is
// $`p D G_1 / (4 v_z) + (1 - p) \max(l_z, 0) / \pi`$, where $`p`$ is the
// highlight's share of a smooth surface's reflected light.

const plastic = MetallicRoughness(0.0, 0.5, 0.04, vec3f(0.8, 0.4, 0.1));
const metal = MetallicRoughness(1.0, 0.5, 0.04, vec3f(0.9, 0.6, 0.3));
const blend = MetallicRoughness(0.5, 0.7, 0.08, vec3f(0.8, 0.4, 0.1));

const ez = vec3f(0.0, 0.0, 1.0);
const oblique = vec3f(0.48, -0.64, 0.6);
const shallow = vec3f(0.59699246, -0.79598995, 0.1);

@expects(vec4<bool>(true))
fn test_metallic_roughness_pdf_of_nonmetal() -> vec4<bool> {
    let pdf = vec4f(
            metallic_roughness_pdf(plastic, oblique, vec3f(-0.48, 0.64, 0.6)),
            metallic_roughness_pdf(plastic, oblique, ez),
            metallic_roughness_pdf(plastic, oblique, vec3f(0.64, 0.48, 0.6)),
            // Only the highlight can choose this direction below the surface.
            metallic_roughness_pdf(plastic, oblique, vec3f(0.96, 0.0, -0.28)),
        );
    return approx_eq_each_vec4f(
            pdf,
            vec4f(0.393429166, 0.297887033, 0.173802049, 0.00093982867),
            0.0,
            1e-5,
        );
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_pdf_of_metal_and_blend() -> vec4<bool> {
    let pdf = vec4f(
            metallic_roughness_pdf(metal, oblique, ez),
            metallic_roughness_pdf(metal, oblique, vec3f(0.96, 0.0, -0.28)),
            metallic_roughness_pdf(blend, oblique, vec3f(-0.48, 0.64, 0.6)),
            metallic_roughness_pdf(blend, oblique, vec3f(0.64, 0.48, 0.6)),
        );
    return approx_eq_each_vec4f(
            pdf,
            vec4f(0.129136459, 0.0087054739, 0.36988054, 0.128148129),
            0.0,
            1e-5,
        );
}

@expects(vec2<bool>(true))
fn test_metallic_roughness_pdf_at_limits() -> vec2<bool> {
    // At roughness 0, the head-on peak is $`1 / (4 \pi 2^{-20})`$.
    var mirror = metal;
    mirror.roughness = 0.0;
    return vec2(
            approx_eq_f32(metallic_roughness_pdf(mirror, ez, ez), 83443.0268, 0.0, 1e-5),
            // At a grazing view the matte base reflects nothing and is never drawn.
            approx_eq_f32(
                metallic_roughness_pdf(plastic, vec3f(1.0, 0.0, 0.0), ez),
                0.140981541,
                0.0,
                1e-5,
            ),
        );
}

@expects(true)
fn test_metallic_roughness_pdf_integrates_to_one() -> bool {
    // Cover the full sphere, since highlight samples can point below the
    // surface. Midpoints in height and azimuth give equal areas.
    var sum = 0.0;
    for(var i = 0u; i < 16384u; i++) {
        let z = 1.0 - (f32(i / 128u) + 0.5) / 64.0;
        let angle = tau * (f32(i % 128u) + 0.5) / 128.0;
        let direction = vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
        sum += metallic_roughness_pdf(blend, oblique, direction);
    }
    return approx_eq_abs_f32(sum * (2.0 * tau / 16384.0), 1.0, 0.002);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_sample_of_highlight() -> vec3<bool> {
    // At roughness 1 and `u.x = 0`, the facet lies halfway between the view and
    // the normal, so it reflects the view along the normal.
    var rough = metal;
    rough.roughness = 1.0;
    let drawn = metallic_roughness_sample(rough, oblique, vec3f(0.0, 0.3, 0.9));
    return vec3(
            approx_eq_abs_vec3f(drawn.to_light, ez, 1e-6),
            approx_eq_abs_vec3f(drawn.weight, vec3f(0.90000131, 0.60000525, 0.30000918), 1e-5),
            approx_eq_f32(drawn.pdf, 0.099471839, 0.0, 1e-5),
        );
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_sample_of_matte_base() -> vec3<bool> {
    // The highlight takes 10.8% of the draws, so 0.2 selects the matte base.
    // `u.x = 0.36` gives a height of 0.8 and `u.y = 0.5` points towards +x.
    let drawn = metallic_roughness_sample(plastic, oblique, vec3f(0.36, 0.5, 0.2));
    return vec3(
            approx_eq_abs_vec3f(drawn.to_light, vec3f(0.6, 0.0, 0.8), 1e-5),
            approx_eq_abs_vec3f(drawn.weight, vec3f(0.88583175, 0.44591991, 0.11598604), 2e-5),
            approx_eq_f32(drawn.pdf, 0.230932944, 0.0, 2e-5),
        );
}

@expects(vec2<bool>(true))
fn test_metallic_roughness_sample_below_surface_has_no_weight() -> vec2<bool> {
    // The most tilted facets at roughness 1 send light into the surface.
    var rough = metal;
    rough.roughness = 1.0;
    let drawn = metallic_roughness_sample(rough, oblique, vec3f(0.95, 0.3, 0.0));
    return vec2(drawn.to_light.z < 0.0 && drawn.pdf > 0.0, all(drawn.weight == vec3f(0.0)));
}

@expects(vec2<bool>(true))
fn test_metallic_roughness_sample_of_black_surface() -> vec2<bool> {
    // This surface reflects nothing head-on, so neither part has any
    // brightness to choose between. The highlight is drawn: at roughness 1,
    // `u = (0, 0.5)` looks straight back along the normal, with density
    // $`1/(4\pi)`$.
    let black = MetallicRoughness(0.0, 1.0, 0.0, vec3f(0.0));
    let drawn = metallic_roughness_sample(black, ez, vec3f(0.0, 0.5, 0.5));
    return vec2(
            approx_eq_f32(drawn.pdf, 0.07957747, 0.0, 1e-5),
            approx_eq_abs_vec3f(drawn.weight, vec3f(0.0), 1e-6),
        );
}

// Returns three numbers for sample `i` of a grid with `rows * 64` cells. The
// third steps by the golden ratio, which spreads it evenly over any run.
fn grid_sample(i: u32, rows: u32) -> vec3f {
    let cell = (vec2f(f32(i / 64u), f32(i % 64u)) + 0.5) / vec2f(f32(rows), 64.0);
    // 2654435769 is 2^32 divided by the golden ratio.
    let spread = f32((i * 2654435769u + 0x80000000u) >> 8u) / 16777216.0;
    return vec3f(cell, spread);
}

// Averages the weights of 4096 samples. The result holds all three channels of
// the reflected light, then its red channel weighted by the light's height.
fn reflected_by_sampling(material: MetallicRoughness, view: vec3f) -> vec4f {
    var sum = vec4f(0.0);
    for(var i = 0u; i < 4096u; i++) {
        let drawn = metallic_roughness_sample(material, view, grid_sample(i, 64u));
        sum += vec4f(drawn.weight, drawn.weight.r * drawn.to_light.z);
    }
    return sum / 4096.0;
}

// The integrals below use quadrature on the BRDF, not the sampler. In double
// precision, averages over this grid differ from them by at most 0.0006.

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_nonmetal_oblique() -> vec4<bool> {
    let expected = vec4f(0.805519803, 0.425451963, 0.140401083, 0.548265733);
    return approx_eq_each_vec4f(reflected_by_sampling(plastic, oblique), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_nonmetal_shallow() -> vec4<bool> {
    let expected = vec4f(0.484273327, 0.327021487, 0.209082607, 0.276073725);
    return approx_eq_each_vec4f(reflected_by_sampling(plastic, shallow), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_metal_oblique() -> vec4<bool> {
    let expected = vec4f(0.785643803, 0.527413682, 0.269183561, 0.491242536);
    return approx_eq_each_vec4f(reflected_by_sampling(metal, oblique), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_metal_shallow() -> vec4<bool> {
    let expected = vec4f(0.816429362, 0.590850391, 0.365271421, 0.423596184);
    return approx_eq_each_vec4f(reflected_by_sampling(metal, shallow), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_blend_oblique() -> vec4<bool> {
    let expected = vec4f(0.673081403, 0.353214239, 0.113313866, 0.448910675);
    return approx_eq_each_vec4f(reflected_by_sampling(blend, oblique), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_metallic_roughness_samples_match_integral_blend_shallow() -> vec4<bool> {
    let expected = vec4f(0.565253263, 0.330132072, 0.153791178, 0.342753190);
    return approx_eq_each_vec4f(reflected_by_sampling(blend, shallow), expected, 0.002, 0.0);
}

// Each lane tests one white material and view. Lanes step through 16 view
// cosines, then 8 roughnesses, then nonmetals and metals.
@expects(vec3<bool>(true))
fn test_metallic_roughness_white_furnace_never_gains_light(lane: u32) -> vec3<bool> {
    let z = (f32(lane % 16u) + 0.5) / 16.0;
    let roughness = f32((lane / 16u) % 8u) / 7.0;
    let kind = (lane / 128u) % 4u;
    let white = MetallicRoughness(
            f32(kind / 2u),
            roughness,
            select(0.0, 0.04, kind % 2u == 1u),
            vec3f(1.0),
        );
    let view = vec3f(sqrt(1.0 - z * z), 0.0, z);

    var sum = 0.0;
    var largest = 0.0;
    for(var i = 0u; i < 1024u; i++) {
        let weight = metallic_roughness_sample(white, view, grid_sample(i, 16u)).weight.r;
        sum += weight;
        largest = max(largest, weight);
    }

    // The exact maximum is 1.0025, and in double precision this coarse grid
    // gives 1.006. The least light, 0.18, comes from a rough nonmetal at a
    // shallow angle. The largest single weight is 2.08.
    let reflected = sum / 1024.0;
    return vec3(reflected <= 1.008, reflected >= 0.17, largest <= 2.2);
}

// Returns the weight of random sample `i` of `stream` for a random view. Views
// are drawn in proportion to the cosine of their angle, so the average weight
// is the fraction of light reflected under even light from all directions.
fn weight_for_random_view(material: MetallicRoughness, i: u32, stream: u32) -> f32 {
    let u_view = hash_to_unit_vec3f(pcg3d(vec3u(i, stream, 1u)));
    let u_light = hash_to_unit_vec3f(pcg3d(vec3u(i, stream, 2u)));
    let view = vec3f(sqrt(u_view.x), 0.0, sqrt(1.0 - u_view.x));
    return metallic_roughness_sample(material, view, u_light).weight.r;
}

@expects(true)
fn test_metallic_roughness_average_view_matches_integral() -> bool {
    let white = MetallicRoughness(0.0, 0.5, 0.04, vec3f(1.0));
    var sum = 0.0;
    for(var i = 0u; i < 16384u; i++) {
        sum += weight_for_random_view(white, i, 0u);
    }

    // Quadrature gives 0.96751. In double precision, one weight has a standard
    // deviation of 0.161. Allow 5 standard errors, $`5 \cdot 0.161 / 128`$.
    return approx_eq_abs_f32(sum / 16384.0, 0.96751, 0.0063);
}

// Lanes step through 8 roughnesses, then nonmetals with a head-on reflectance
// of 0 or 0.04, then metals.
@expects(true)
fn test_metallic_roughness_average_view_never_gains_light(lane: u32) -> bool {
    let kind = (lane / 8u) % 3u;
    let white = MetallicRoughness(
            f32(kind / 2u),
            f32(lane % 8u) / 7.0,
            select(0.0, 0.04, kind == 1u),
            vec3f(1.0),
        );
    var sum = 0.0;
    for(var i = 0u; i < 16384u; i++) {
        sum += weight_for_random_view(white, i, lane % 24u);
    }

    // Among these materials, one weight has a standard deviation of at most 0.4
    // in double precision. Allow 5 standard errors, $`5 \cdot 0.4 / 128`$.
    return sum / 16384.0 <= 1.0 + 0.0157;
}

// Each lane compares one of 64 equal parts of the sphere with the density: 8
// steps in height by 8 in azimuth.
@expects(true)
fn test_metallic_roughness_sample_directions_follow_pdf(lane: u32) -> bool {
    let row = lane % 8u;
    let column = (lane / 8u) % 8u;
    var hits = 0.0;
    var density = 0.0;
    for(var i = 0u; i < 32768u; i++) {
        // Count a sample that lands in this part.
        let u = hash_to_unit_vec3f(pcg3d(vec3u(i, 3u, 4u)));
        let drawn = metallic_roughness_sample(blend, oblique, u).to_light;
        let turn = fract(atan2(drawn.y, drawn.x) / tau + 1.0);
        let at = min(vec2u(vec2f((drawn.z + 1.0) * 4.0, turn * 8.0)), vec2u(7u));
        hits += f32(all(at == vec2u(row, column)));

        // Add the density at one midpoint of a 128 by 256 grid over this part.
        let inside = (vec2f(f32(i / 256u), f32(i % 256u)) + 0.5) / vec2f(128.0, 256.0);
        let z = (f32(row) + inside.x) / 4.0 - 1.0;
        let angle = tau * (f32(column) + inside.y) / 8.0;
        let direction = vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
        density += metallic_roughness_pdf(blend, oblique, direction);
    }

    // Each part spans $`4\pi/64`$ steradians, so the summed densities times
    // that angle give the expected count. Allow 5 standard deviations of a
    // binomial count, plus $`5^2/3`$ for the long tail of small counts.
    let expected = density * (2.0 * tau / 64.0);
    let spread = sqrt(expected * (1.0 - expected / 32768.0));
    return abs(hits - expected) <= 5.0 * spread + 25.0 / 3.0;
}

// Lanes step through 8 metallic values up to 1, then 4 roughnesses, then 4
// view cosines, then 2 head-on reflectances.
@expects(vec2<bool>(true))
fn test_metallic_roughness_saturated_colour_weights_are_bounded(lane: u32) -> vec2<bool> {
    let metallic = 1.0 - exp2(-f32(lane % 8u + 3u)) * f32(lane % 8u != 7u);
    let roughness = 0.05 * f32(1u << ((lane / 8u) % 4u));
    let z = vec4f(0.01, 0.05, 0.2, 0.7)[(lane / 32u) % 4u];
    let f0 = select(0.04, 0.9, (lane / 128u) % 2u == 1u);
    let red = MetallicRoughness(metallic, roughness, f0, vec3f(1.0, 0.0, 0.0));
    let view = vec3f(sqrt(1.0 - z * z), 0.0, z);

    var largest = 0.0;
    var smallest = 1.0;
    for(var i = 0u; i < 1024u; i++) {
        let weight = metallic_roughness_sample(red, view, grid_sample(i, 16u)).weight;
        largest = max(largest, max(weight.r, max(weight.g, weight.b)));
        smallest = min(smallest, min(weight.r, min(weight.g, weight.b)));
    }

    // The largest found in double precision is 3.08, over a wider grid of
    // materials, views and light directions.
    return vec2(largest <= 3.2 && largest > 0.0, smallest >= 0.0);
}

@expects(vec3<bool>(true))
fn test_metallic_roughness_metal_never_draws_matte_base() -> vec3<bool> {
    // At `u.z = 1`, a metal must still draw its highlight. At roughness 0 that
    // is almost the mirror direction, with the head-on reflectance as weight.
    // The matte base would give (0.6, 0, 0.8).
    var mirror = metal;
    mirror.roughness = 0.0;
    let drawn = metallic_roughness_sample(mirror, ez, vec3f(0.36, 0.5, 1.0));
    return vec3(
            drawn.to_light.z > 0.99999,
            approx_eq_abs_vec3f(drawn.weight, vec3f(0.9, 0.6, 0.3), 1e-5),
            // Far from the highlight, the density is tiny but still accurate.
            approx_eq_f32(
                metallic_roughness_pdf(mirror, ez, vec3f(0.6, 0.0, 0.8)),
                7.58896880e-6,
                0.0,
                1e-5,
            ),
        );
}

// Copied from the module's introduction.
fn bounce(
    material: MetallicRoughness,
    ray: vec3f,
    normal: vec3f,
    u: vec3f,
) -> MetallicRoughnessSample {
    let frame = orthonormal_basis(normal);
    var next = metallic_roughness_sample(material, -ray * frame, u);
    next.to_light = frame * next.to_light;
    return next;
}

@expects(vec2<bool>(true))
fn test_metallic_roughness_bounce_example() -> vec2<bool> {
    // Place the normal along +x. With `u.x = 0` at roughness 1, the ray leaves
    // along the normal, with the weight found for the same view above.
    var rough = metal;
    rough.roughness = 1.0;
    let next = bounce(rough, vec3f(-0.6, -0.48, 0.64), vec3f(1.0, 0.0, 0.0), vec3f(0.0, 0.3, 0.9));
    return vec2(
            approx_eq_abs_vec3f(next.to_light, vec3f(1.0, 0.0, 0.0), 1e-6),
            approx_eq_abs_vec3f(next.weight, vec3f(0.90000131, 0.60000525, 0.30000918), 1e-5),
        );
}
