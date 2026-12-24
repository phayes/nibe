// Generated from src/shaders/light/ggx_sampling.test.wesl.j2. Do not edit.
import nibe_gpu::light::ggx_sampling::{
    ggx_reflection_pdf,
    ggx_reflection_weight,
    ggx_sample_reflection,
    ggx_sample_visible_normal,
    ggx_visible_normal_pdf
};
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec3f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

// Compute reference densities directly from these equations.
//
// - $`D(m) = \alpha^2 / (\pi (\alpha^2 m_z^2 + m_x^2 + m_y^2)^2)`$.
// - $`\Lambda = (\sqrt{1+\alpha^2\tan^2\theta}-1)/2`$, $`G_1 = 1/(1+\Lambda_v)`$
//   and $`G_2 = 1/(1+\Lambda_l+\Lambda_v)`$.
//
// NumPy 2.4.4 evaluated densities and averages in double precision
// independently of the sampler. The averages integrate over directions using
// 1500 Gauss-Legendre nodes in polar angle and 1600 equally spaced azimuths.
//
// Allow 1e-5 relative error for rounding, including reduced division precision
// under fast math.

const ex = vec3f(1.0, 0.0, 0.0);
const ez = vec3f(0.0, 0.0, 1.0);

// Use a view cosine of 0.6 with distinct x and y magnitudes and opposite signs.
// At width 0.4, $`\alpha\tan\theta = 8/15`$ gives $`G_1 = 15/16`$.
const oblique = vec3f(0.48, -0.64, 0.6);

// View the surface at a shallow angle with cosine 0.1 and xy direction (0.6,
// -0.8).
const shallow = vec3f(0.59699246, -0.79598995, 0.1);

// Place sample `i` at one of 2048 cell centres in a 32 by 64 grid.
fn grid_sample(i: u32) -> vec2f {
    return (vec2f(f32(i / 64u), f32(i % 64u)) + 0.5) / vec2f(32.0, 64.0);
}

@expects(vec4<bool>(true))
fn test_ggx_visible_normal_pdf_values() -> vec4<bool> {
    let pdf = vec4f(
            // Looking along the surface normal gives density
            // $`G_1/(\pi\alpha^2) = (15/16)/(0.16\pi)`$.
            ggx_visible_normal_pdf(oblique, ez, 0.4),
            ggx_visible_normal_pdf(oblique, vec3f(0.6, 0.0, 0.8), 0.4),
            ggx_visible_normal_pdf(oblique, vec3f(0.0, -0.6, 0.8), 0.4),
            // Width 2.5 and cosine 0.8 give $`G_1 = 16/25`$.
            ggx_visible_normal_pdf(vec3f(0.6, 0.0, 0.8), ez, 2.5),
        );
    return approx_eq_each_vec4f(pdf, vec4f(1.865097, 0.2858352, 0.3215646, 0.032594932), 0.0, 1e-5);
}

@expects(vec3<bool>(true))
fn test_ggx_visible_normal_pdf_zero_outside_support() -> vec3<bool> {
    return vec3(
            // This upward normal points away from the viewer.
            ggx_visible_normal_pdf(vec3f(0.96, 0.0, 0.28), vec3f(-0.8, 0.0, 0.6), 0.4) == 0.0,
            // These normals face the viewer but have no positive outward component.
            ggx_visible_normal_pdf(oblique, ex, 0.4) == 0.0,
            ggx_visible_normal_pdf(oblique, vec3f(0.8, 0.0, -0.6), 0.4) == 0.0,
        );
}

@expects(vec4<bool>(true))
fn test_ggx_reflection_pdf_values() -> vec4<bool> {
    let pdf = vec4f(
            // For mirror reflection the half vector coincides with the surface
            // normal, so the density is $`(15/16)/(0.16\pi \cdot 4 \cdot 0.6)`$.
            ggx_reflection_pdf(oblique, vec3f(-0.48, 0.64, 0.6), 0.4),
            ggx_reflection_pdf(oblique, ez, 0.4),
            ggx_reflection_pdf(oblique, vec3f(0.64, 0.48, 0.6), 0.4),
            // The reflected ray points below the surface while its half vector
            // points above.
            ggx_reflection_pdf(oblique, vec3f(0.96, 0.0, -0.28), 0.4),
        );
    return approx_eq_each_vec4f(
            pdf,
            vec4f(0.77712375, 0.18491939, 0.064518461, 0.021287142),
            0.0,
            1e-5,
        );
}

@expects(vec2<bool>(true))
fn test_ggx_pdfs_at_grazing_view() -> vec2<bool> {
    // At the grazing limit as the view cosine approaches 0, $`G_1/(n \cdot v)`$
    // tends to $`2/\alpha = 5`$. The half vector of +x and +z has
    // $`h_z^2 = 1/2`$.
    return vec2(
            approx_eq_f32(
                ggx_visible_normal_pdf(ex, vec3f(0.6, 0.0, 0.8), 0.4),
                0.71458799,
                0.0,
                1e-5,
            ),
            approx_eq_f32(ggx_reflection_pdf(ex, ez, 0.4), 0.18924488, 0.0, 1e-5),
        );
}

@expects(vec3<bool>(true))
fn test_ggx_reflection_pdf_opposite_directions() -> vec3<bool> {
    // Adding these almost opposite directions gives (0, 0, 2e-21). Squaring
    // that length underflows. Its half vector is +z, giving
    // $`5/(4 \cdot 0.16\pi)`$.
    let near = ggx_reflection_pdf(vec3f(1.0, 0.0, 1e-21), vec3f(-1.0, 0.0, 1e-21), 0.4);
    return vec3(
            ggx_reflection_pdf(oblique, -oblique, 0.4) == 0.0,
            ggx_reflection_pdf(oblique, vec3f(0.6, 0.0, -0.8), 0.4) == 0.0,
            approx_eq_f32(near, 2.4867960, 0.0, 1e-5),
        );
}

@expects(vec3<bool>(true))
fn test_ggx_pdfs_of_narrow_lobes() -> vec3<bool> {
    // The tilt tangent is 1.1 times the width 2^-11. The cosine falls 2.42
    // `f32` steps below 1 but rounds to just 2 steps below. Using that cosine
    // alone overestimates density by 22%.
    let normal = vec3f(0.0005371092975, 0.0, 0.9999998558);
    let to_light = vec3f(0.00107421844, 0.0, 0.999999423);
    return vec3(
            approx_eq_f32(ggx_visible_normal_pdf(ez, normal, 0.00048828125), 273354.15, 0.0, 1e-5),
            approx_eq_f32(ggx_reflection_pdf(ez, to_light, 0.00048828125), 68338.547, 0.0, 1e-5),
            // At minimum width the peak density reaches $`2^{40}/(4\pi)`$.
            approx_eq_f32(ggx_reflection_pdf(ez, ez, 9.5367431640625e-7), 8.7496355e10, 0.0, 1e-5),
        );
}

@expects(vec3<bool>(true))
fn test_ggx_pdfs_integrate_to_one() -> vec3<bool> {
    // Integrate the whole sphere at the midpoints of 128 heights and 64
    // azimuths. Double precision gives 0.9974, 0.9994 and 0.8681. Allow 0.004
    // for sampling error along the highlight edges.
    var normals = 0.0;
    var reflections = 0.0;
    var above = 0.0;
    for(var i = 0u; i < 8192u; i++) {
        let z = (f32(i / 64u) + 0.5) / 64.0 - 1.0;
        let angle = (f32(i % 64u) + 0.5) * (tau / 64.0);
        let w = vec3f(sqrt(1.0 - z * z) * vec2f(cos(angle), sin(angle)), z);
        normals += ggx_visible_normal_pdf(oblique, w, 0.4);
        let density = ggx_reflection_pdf(oblique, w, 0.4);
        reflections += density;
        above += select(0.0, density, z > 0.0);
    }
    let totals = vec3f(normals, reflections, above) * (tau / 4096.0);
    // About 13% of reflected directions point below the surface.
    return approx_eq_each_vec3f(totals, vec3f(1.0, 1.0, 0.86803718), 0.004, 0.0);
}

@expects(vec4<bool>(true))
fn test_ggx_sample_visible_normal_points() -> vec4<bool> {
    // Allow 0.001 because sine and cosine can each err by 2^-11.
    return vec4(
            // Stretch the view (0, -0.8, 0.6) by 0.5625 to get (0, -0.6, 0.8).
            // Adding +z gives (0, -0.6, 1.8). Undoing the stretch gives (0,
            // -0.3375, 1.8) before normalization.
            approx_eq_abs_vec3f(
                ggx_sample_visible_normal(vec3f(0.0, -0.8, 0.6), 0.5625, vec2f(0.0, 0.3)),
                vec3f(0.0, -0.18428854, 0.98287219),
                1e-6,
            ),
            // Looking straight down gives a cosine-weighted hemisphere. At
            // $`u_x = 3/4`$ it gives a radius of $`\sqrt{3}/2`$ and height 1/2, and
            // the radius then scales by the width.
            approx_eq_abs_vec3f(
                ggx_sample_visible_normal(ez, 0.5, vec2f(0.75, 0.5)),
                vec3f(0.65465367, 0.0, 0.75592895),
                0.001,
            ),
            approx_eq_abs_vec3f(
                ggx_sample_visible_normal(ez, 2.0, vec2f(0.75, 0.75)),
                vec3f(0.0, 0.96076892, 0.2773501),
                0.001,
            ),
            // The first normal reflects +z into $`(2 m_x m_z, 0, 2 m_z^2 - 1)`$.
            approx_eq_abs_vec3f(
                ggx_sample_reflection(ez, 0.5, vec2f(0.75, 0.5)),
                vec3f(0.98974332, 0.0, 0.14285714),
                0.002,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_ggx_sample_visible_normal_extreme_inputs() -> vec2<bool> {
    // At $`u_x = 1`$ and a view along the normal, the half vector nearly
    // vanishes. The normal should lie within 0.001 of the horizon.
    let rim = ggx_sample_visible_normal(ez, 1.0, vec2f(1.0, 0.5));

    // At minimum width, equal radius and height give a tilt whose tangent
    // equals the width.
    let narrow = ggx_sample_visible_normal(ez, 9.5367431640625e-7, vec2f(0.5, 0.5));
    return vec2(
            approx_eq_abs_vec3f(rim, ex, 0.001),
            approx_eq_f32(narrow.x, 9.5367431640625e-7, 0.0, 0.001),
        );
}

@expects(vec2<bool>(true))
fn test_ggx_sample_visible_normal_rim_at_smallest_width() -> vec2<bool> {
    // The largest `f32` below 1 is $`1 - 2^{-24}`$. For a head-on view this
    // leaves a height of 2^-23 and a radius of 2^-11. Scaling the radius by the
    // width of 2^-20 gives a tangent of 2^-8. The cosine at angle 0 may be off
    // by 2^-11, so allow a relative error of 0.001 in x.
    let normal = ggx_sample_visible_normal(ez, 9.5367431640625e-7, vec2f(1.0, 0.5));
    return vec2(
            approx_eq_f32(normal.x, 0.0039062202, 0.0, 0.001),
            approx_eq_f32(normal.z, 0.99999237, 2e-7, 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_ggx_largest_width() -> vec4<bool> {
    // Choose opposite grazing directions, -x for the view and +x for the sample
    // azimuth. For height h, the unnormalized half vector is
    // $`(-(1 - \sqrt{1-h^2}), 0, h)`$, whose x component loses digits as h
    // shrinks. The width of 4 then multiplies the error in x.
    let half_way = ggx_sample_visible_normal(-ex, 4.0, vec2f(0.5, 0.5));
    let near_rim = ggx_sample_visible_normal(-ex, 4.0, vec2f(0.9921875, 0.5));

    // As the viewing angle approaches grazing, $`G_1/(n \cdot v)`$ tends to
    // $`2/\alpha = 1/2`$ and every direction above the surface has a weight of
    // 1.
    let to_light = ggx_sample_reflection(-ex, 4.0, vec2f(0.5, 0.5));
    let densities =
        approx_eq_f32(ggx_visible_normal_pdf(ex, vec3f(0.6, 0.0, 0.8), 4.0), 0.013598144, 0.0, 1e-5)
        && approx_eq_f32(ggx_reflection_pdf(ex, ez, 4.0), 0.0088113463, 0.0, 1e-5);
    return vec4(
            // Width 4 amplifies the possible cosine error of 2^-11 fourfold.
            approx_eq_abs_vec3f(half_way, vec3f(-0.7311722, 0.0, 0.68219295), 0.003),
            // At h = 2^-7 the tested devices give the exact cosine at angle 0.
            // Allow 1e-4 for roughly 3e-5 of rounding error.
            approx_eq_abs_vec3f(near_rim, vec3f(-0.01562333, 0.0, 0.99987795), 1e-4),
            approx_eq_f32(ggx_reflection_weight(to_light.z, 0.0, 4.0), 1.0, 0.0, 1e-5),
            densities,
        );
}

@expects(vec2<bool>(true))
fn test_ggx_samples_are_valid_at_edges() -> vec2<bool> {
    // Test the endpoints of `u` for grazing, shallow, oblique and head-on
    // views, and widths across the supported range. At $`u_x = 1`$ with the
    // azimuth opposite the view, the half vector nearly cancels.
    var views = array(ex, shallow, oblique, ez);
    var widths = array(9.5367431640625e-7, 0.001953125, 0.4, 4.0);
    var upward = true;
    var unit_length = true;
    for(var i = 0u; i < 256u; i++) {
        let view = views[i / 64u];
        let alpha = widths[(i / 16u) % 4u];
        let u = vec2f(f32((i / 4u) % 4u), f32(i % 4u)) / 3.0;
        let normal = ggx_sample_visible_normal(view, alpha, u);
        let to_light = ggx_sample_reflection(view, alpha, u);
        upward = upward && normal.z > 0.0;
        unit_length = unit_length && approx_eq_f32(dot(normal, normal), 1.0, 2e-6, 0.0)
            && approx_eq_f32(dot(to_light, to_light), 1.0, 4e-6, 0.0);
    }
    return vec2(upward, unit_length);
}

// Compare observed normal fractions with `expected` in 12 cells. Use `edges` to
// split heights into three bands from top to bottom. Within each band, order xy
// quadrants as (+x, +y), (-x, +y), (+x, -y) and (-x, -y).
fn normals_match_cells(view: vec3f, alpha: f32, edges: vec2f, expected: array<f32, 12>) -> bool {
    var counts = array<u32, 12>();
    for(var i = 0u; i < 2048u; i++) {
        let normal = ggx_sample_visible_normal(view, alpha, grid_sample(i));
        let band = select(0u, 1u, normal.z <= edges.x) + select(0u, 1u, normal.z <= edges.y);
        let quadrant = select(0u, 1u, normal.x < 0.0) + select(0u, 2u, normal.y < 0.0);
        counts[4u * band + quadrant]++;
    }

    // In double precision the grid agrees with the integrals to within 0.002.
    // Allow 0.005 because rounding can move samples across cell boundaries.
    var cells = expected;
    var matches = true;
    for(var i = 0u; i < 12u; i++) {
        matches = matches && approx_eq_f32(f32(counts[i]) / 2048.0, cells[i], 0.005, 0.0);
    }
    return matches;
}

// Integrate the visible normal density in each cell using 400 Gauss-Legendre
// nodes per band and 1600 azimuths to get the expected fractions.

@expects(true)
fn test_ggx_visible_normal_cells_narrow_shallow() -> bool {
    return normals_match_cells(
            shallow,
            0.125,
            vec2f(0.99, 0.95),
            array(
                0.098046905,
                0.036612177,
                0.18463494,
                0.11967464,
                0.049994875,
                0.00003234198,
                0.17048931,
                0.076565164,
                0.032732304,
                0.0,
                0.17286919,
                0.058348155,
            ),
        );
}

@expects(true)
fn test_ggx_visible_normal_cells_wide_oblique() -> bool {
    return normals_match_cells(
            oblique,
            2.0,
            vec2f(0.7, 0.35),
            array(
                0.023880321,
                0.0071943649,
                0.047495522,
                0.029781548,
                0.048498494,
                0.000031200196,
                0.17471269,
                0.075564481,
                0.071066156,
                0.0,
                0.39283002,
                0.12894521,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_ggx_visible_normal_mean_oblique() -> vec3<bool> {
    // Compare the mean normal with the integral of m times its density. The
    // double-precision grid error is below 0.0006. Allow 0.002 for rounding and
    // trigonometric errors as well.
    var sum = vec3f(0.0);
    for(var i = 0u; i < 2048u; i++) {
        sum += ggx_sample_visible_normal(oblique, 0.4, grid_sample(i));
    }
    return approx_eq_each_vec3f(
            sum / 2048.0,
            vec3f(0.12402723, -0.16536964, 0.83001038),
            0.002,
            0.0,
        );
}

@expects(vec3<bool>(true))
fn test_ggx_visible_normal_mean_shallow() -> vec3<bool> {
    // A shallow view of a rough surface gives the most asymmetric visible
    // normals. The grid error stays below 0.0003.
    var sum = vec3f(0.0);
    for(var i = 0u; i < 2048u; i++) {
        sum += ggx_sample_visible_normal(shallow, 0.8, grid_sample(i));
    }
    return approx_eq_each_vec3f(
            sum / 2048.0,
            vec3f(0.3614286, -0.48190479, 0.51150486),
            0.002,
            0.0,
        );
}

@expects(vec3<bool>(true))
fn test_ggx_reflection_mean() -> vec3<bool> {
    // Integrate direction times reflection density over the full sphere. The
    // grid average differs by less than 0.0004.
    var sum = vec3f(0.0);
    for(var i = 0u; i < 2048u; i++) {
        sum += ggx_sample_reflection(oblique, 0.4, grid_sample(i));
    }
    return approx_eq_each_vec3f(
            sum / 2048.0,
            vec3f(-0.24986528, 0.3331537, 0.48363271),
            0.002,
            0.0,
        );
}

@expects(vec4<bool>(true))
fn test_ggx_reflection_weight_values() -> vec4<bool> {
    // Compute the expected weight as
    // $`G_2/G_1(v) = (1+\Lambda_v)/(1+\Lambda_l+\Lambda_v)`$.
    let weight = vec4f(
            // At width 0.4 the cosines 0.6 and $`8/17`$ give $`\Lambda`$ of
            // $`1/15`$ and $`1/8`$. Swapping light and view changes the weight.
            ggx_reflection_weight(0.6, 0.47058823529411764, 0.4),
            ggx_reflection_weight(0.47058823529411764, 0.6, 0.4),
            // At width 1 the expression simplifies to $`\Lambda = (1/c - 1)/2`$.
            ggx_reflection_weight(0.5, 0.25, 1.0),
            // Check the limiting weight as the view becomes tangent to the surface.
            ggx_reflection_weight(0.3, 0.0, 0.4),
        );
    return approx_eq_each_vec4f(weight, vec4f(0.94405594, 0.8951049, 0.83333333, 1.0), 0.0, 1e-5);
}

@expects(vec4f(0.0))
fn test_ggx_reflection_weight_zero_at_and_below_horizon() -> vec4f {
    return vec4f(
            ggx_reflection_weight(0.0, 0.5, 0.4),
            ggx_reflection_weight(-0.3, 0.5, 0.4),
            ggx_reflection_weight(0.0, 0.0, 0.4),
            ggx_reflection_weight(-0.3, 0.0, 0.4),
        );
}

// Average (weight * direction, weight) across the grid to estimate the integral
// of (direction, 1) * BRDF * n·l over light directions.
fn estimate_reflected(view: vec3f, alpha: f32) -> vec4f {
    var sum = vec4f(0.0);
    for(var i = 0u; i < 2048u; i++) {
        let to_light = ggx_sample_reflection(view, alpha, grid_sample(i));
        sum += ggx_reflection_weight(to_light.z, view.z, alpha) * vec4f(to_light, 1.0);
    }
    return sum / 2048.0;
}

@expects(vec4<bool>(true))
fn test_ggx_weighted_samples_estimate_specular_integral_oblique() -> vec4<bool> {
    // Double-precision grid error stays below 0.0003. Allow 0.002 to include
    // rounding and trigonometric errors.
    let expected = vec4f(-0.1847644, 0.24635254, 0.48690454, 0.75735318);
    return approx_eq_each_vec4f(estimate_reflected(oblique, 0.4), expected, 0.002, 0.0);
}

@expects(vec4<bool>(true))
fn test_ggx_weighted_samples_estimate_specular_integral_shallow() -> vec4<bool> {
    // The grid average agrees with the integral to within 0.0001.
    let expected = vec4f(-0.04393484, 0.05857979, 0.46671405, 0.80049526);
    return approx_eq_each_vec4f(estimate_reflected(shallow, 0.8), expected, 0.002, 0.0);
}
