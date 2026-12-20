// Generated from src/shaders/light/sggx.test.wesl.j2. Do not edit.
import nibe_gpu::light::sggx::{
    sggx_distribution,
    sggx_fiber,
    sggx_phase_specular,
    sggx_projected_area,
    sggx_sample_visible_normal,
    sggx_surface,
    sggx_visible_normal_pdf
};
import nibe_gpu::math::consts::tau;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_mat3x3f,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f,
    approx_eq_f32
};

const ex = vec3f(1.0, 0.0, 0.0);
const ey = vec3f(0.0, 1.0, 0.0);
const ez = vec3f(0.0, 0.0, 1.0);
const sphere = mat3x3f(
        ex,
        ey,
        ez,
    );

// A full matrix with unequal diagonals and both signs off the diagonal.
// Reference values use Eqs. 11, 12, 21 and 24 of Heitz et al. (2015), with
// det(S) = 1/4 and inverse rows (9/4,-3/2,2), (-3/2,2,-2), (2,-2,4).
// NumPy 2.4.4 evaluated the quadratic forms in double precision.
// Allow 2e-5 relative error for rounding in the factorization, solves,
// normalization and the square in the density.
const tilted = mat3x3f(
        vec3f(1.0, 0.5, -0.25),
        vec3f(0.5, 1.25, 0.375),
        vec3f(-0.25, 0.375, 0.5625),
    );
const view = vec3f(2.0, -1.0, 2.0) / 3.0;

@expects(vec2<bool>(true))
fn test_sggx_surface_and_fiber() -> vec2<bool> {
    // Principal direction (1,2,-2)/3. Twelve times each matrix has
    // integer entries. Allow a few ULP when forming the outer product.
    let axis = vec3f(1.0, 2.0, -2.0) / 3.0;
    let surface = mat3x3f(
            vec3f(4, 2, -2),
            vec3f(2, 7, -4),
            vec3f(-2, -4, 7),
        );
    let fiber = mat3x3f(
            vec3f(11, -2, 2),
            vec3f(-2, 8, 4),
            vec3f(2, 4, 8),
        );
    return vec2(
            approx_eq_abs_mat3x3f(sggx_surface(axis, 0.5), surface * (1.0 / 12.0), 3e-7),
            approx_eq_abs_mat3x3f(sggx_fiber(axis, 0.5), fiber * (1.0 / 12.0), 3e-7),
        );
}

@expects(vec2<bool>(true))
fn test_sggx_unit_width_is_isotropic() -> vec2<bool> {
    return vec2(
            approx_eq_abs_mat3x3f(sggx_surface(view, 1.0), sphere, 2e-7),
            approx_eq_abs_mat3x3f(sggx_fiber(-view, 1.0), sphere, 2e-7),
        );
}

@expects(vec4<bool>(true))
fn test_sggx_zero_width_projected_areas() -> vec4<bool> {
    let surface = sggx_surface(ez, 0.0);
    let fiber = sggx_fiber(ez, 0.0);
    // The two areas are |cos(theta)| and |sin(theta)|. The zero
    // components are exact, the others allow for sqrt and squaring.
    let w = vec3f(0.6, 0.0, -0.8);
    let areas = vec4f(
            sggx_projected_area(surface, w),
            sggx_projected_area(fiber, w),
            sggx_projected_area(surface, ex),
            sggx_projected_area(fiber, ez),
        );
    return approx_eq_each_vec4f(areas, vec4f(0.8, 0.6, 0.0, 0.0), 0.0, 2e-6);
}

@expects(vec3<bool>(true))
fn test_sggx_oblique_projected_area() -> vec3<bool> {
    // Squared projected areas 2/9, 2/9 and 9/16.
    let areas = vec3f(
            sggx_projected_area(tilted, view),
            sggx_projected_area(tilted, -view),
            sggx_projected_area(tilted, ez),
        );
    return approx_eq_each_vec3f(areas, vec3f(0.47140452, 0.47140452, 0.75), 0.0, 2e-6);
}

@expects(vec4<bool>(true))
fn test_sggx_density_along_principal_axes() -> vec4<bool> {
    // For width a, the surface densities times pi are 1/a² and a².
    // The fibre gives a³ and 1/a.
    let surface = sggx_surface(ez, 0.25);
    let fiber = sggx_fiber(ez, 0.25);
    let d = vec4f(
            sggx_distribution(surface, ez),
            sggx_distribution(surface, ex),
            sggx_distribution(fiber, ez),
            sggx_distribution(fiber, ex),
        );
    return approx_eq_each_vec4f(
            d,
            vec4f(5.0929582, 0.019894368, 0.004973592, 1.2732395),
            0.0,
            2e-5,
        );
}

@expects(vec2<bool>(true))
fn test_sggx_density_is_two_sided() -> vec2<bool> {
    let d = vec2f(sggx_distribution(tilted, view), sggx_distribution(tilted, -view));
    return approx_eq_each_vec2f(d, vec2f(0.015871407), 0.0, 2e-5);
}

@expects(vec2<bool>(true))
fn test_sggx_narrow_peaks() -> vec2<bool> {
    // 1/(pi * width²) at the peak. For the tilted case the two small
    // eigenvalues are 2^-14 and det(S) is only 2^-28. Allow 1% for
    // cancellation in the pivots. The axis-aligned case at the condition
    // limit (2^16) only needs the ordinary rounding allowance.
    let oblique = sggx_surface(view, 0.0078125);
    let aligned = sggx_surface(ex, 0.00390625);
    return vec2(
            approx_eq_f32(sggx_distribution(oblique, view), 5215.1892, 0.0, 0.01),
            approx_eq_f32(sggx_distribution(aligned, ex), 20860.757, 0.0, 2e-5),
        );
}

@expects(vec4<bool>(true))
fn test_sggx_scale_limits() -> vec4<bool> {
    // For S = k² I, D is k/pi but the visible density remains cos(theta)/pi.
    let small = sphere * 8.673617379884035e-19;
    let large = sphere * 1152921504606846976.0;
    let m = vec3f(0.6, 0.0, 0.8);
    let densities = vec4f(
            sggx_distribution(small, m),
            sggx_distribution(large, m),
            sggx_visible_normal_pdf(small, ez, m),
            sggx_visible_normal_pdf(large, ez, m),
        );
    return approx_eq_each_vec4f(
            densities,
            vec4f(2.9644918e-10, 341782638.0, 0.25464791, 0.25464791),
            0.0,
            2e-5,
        );
}

@expects(vec4<bool>(true))
fn test_sggx_visible_density() -> vec4<bool> {
    let pdf = vec4f(
            sggx_visible_normal_pdf(tilted, view, ex),
            sggx_visible_normal_pdf(tilted, view, ez),
            sggx_visible_normal_pdf(tilted, view, ey),
            sggx_visible_normal_pdf(tilted, ex, ez),
        );
    return approx_eq_each_vec4f(pdf, vec4f(0.17784026, 0.05626977, 0.0, 0.0), 0.0, 2e-5);
}

@expects(true)
fn test_sggx_visible_density_integrates_to_one() -> bool {
    // Around the surface axis all azimuths have the same density.
    // Integrate over cos(theta) by midpoint quadrature. At 512 steps the
    // exact-arithmetic error is below 2e-5. Allow 1e-4 including rounding.
    let s = sggx_surface(ez, 0.5);
    var sum = 0.0;
    for(var i = 0u; i < 512u; i++) {
        let c = (f32(i) + 0.5) / 512.0;
        sum += sggx_visible_normal_pdf(s, ez, vec3f(sqrt(1.0 - c * c), 0.0, c));
    }
    return approx_eq_f32(sum * (tau / 512.0), 1.0, 0.0001, 0.0);
}

@expects(vec3<bool>(true))
fn test_sggx_visible_normal_at_pole() -> vec3<bool> {
    // S * view = (4, 2, 1) / 12. At u.x = 0 the result lies on this axis.
    let m = sggx_sample_visible_normal(tilted, view, vec2f(0.0, 0.25));
    return approx_eq_each_vec3f(m, vec3f(0.87287156, 0.43643578, 0.21821789), 2e-5, 0.0);
}

@expects(vec3<bool>(true))
fn test_sggx_visible_normal_away_from_pole() -> vec3<bool> {
    // The radius sqrt(3)/2 shrinks by half. Normalizing gives
    // (sqrt(3/7), 0, 2/sqrt(7)). Allow for WGSL trigonometric error.
    let s = sggx_surface(ez, 0.5);
    let m = sggx_sample_visible_normal(s, ez, vec2f(0.75, 0.5));
    return approx_eq_each_vec3f(m, vec3f(0.65465367, 0.0, 0.75592895), 0.001, 0.0);
}

@expects(vec3<bool>(true))
fn test_sggx_horizon_sample() -> vec3<bool> {
    // For -z the second tangent points along -y. A quarter turn gives
    // -y at the rim, within the error of the sine and cosine.
    let m = sggx_sample_visible_normal(sphere, -ez, vec2f(1.0, 0.75));
    return approx_eq_each_vec3f(m, -ey, 0.001, 0.0);
}

@expects(vec4<bool>(true))
fn test_sggx_visible_normal_frequencies() -> vec4<bool> {
    // A cosine-weighted hemisphere has fraction (1 + cos(theta)) / 2
    // above a plane with normal at angle theta to the pole. For axis i
    // in the stretched distribution the cosine is
    // (S view)[i] / sqrt(S[i,i] * view^T S view).
    // A 32 by 64 midpoint grid gives errors below 0.002 in double
    // precision. Allow 0.005 for samples near coordinate planes.
    var counts = vec3u(0u);
    var valid = true;
    for(var i = 0u; i < 2048u; i++) {
        let u = (vec2f(f32(i / 64u), f32(i % 64u)) + 0.5) / vec2f(32.0, 64.0);
        let m = sggx_sample_visible_normal(tilted, view, u);
        counts += select(vec3u(0u), vec3u(1u), m > vec3f(0.0));
        // The grid excludes the horizon. Allow a few ULP for normalization.
        valid = valid && dot(view, m) > 0.0 && approx_eq_f32(dot(m, m), 1.0, 2e-6, 0.0);
    }
    let expected = vec3f(0.85355339, 0.65811388, 0.61785113);
    return vec4(approx_eq_each_vec3f(vec3f(counts) / 2048.0, expected, 0.005, 0.0), valid);
}

@expects(vec3<bool>(true))
fn test_sggx_reflected_mean() -> vec3<bool> {
    // The skewed matrix from Mitsuba 3's test03_chi2_skewed. Integrate
    // outgoing * Eq. 24 independently in NumPy, using 128 Gauss-Legendre
    // nodes in polar angle about view and 256 equally spaced azimuths.
    // The 32 by 64 sample grid differs by less than 0.0004 in double
    // precision. Allow 0.002 including rounding and trigonometric error.
    let s = mat3x3f(
            vec3f(1, 0.52, 0.44),
            vec3f(0.52, 0.35, 0.2),
            vec3f(0.44, 0.2, 0.32),
        );
    var sum = vec3f(0.0);
    for(var i = 0u; i < 2048u; i++) {
        let u = (vec2f(f32(i / 64u), f32(i % 64u)) + 0.5) / vec2f(32.0, 64.0);
        let m = sggx_sample_visible_normal(s, view, u);
        sum += reflect(-view, m);
    }
    let expected = vec3f(0.31744095, 0.67554926, -0.008039688);
    return approx_eq_each_vec3f(sum / 2048.0, expected, 0.002, 0.0);
}

@expects(vec3<bool>(true))
fn test_sggx_phase_specular() -> vec3<bool> {
    // The spherical phase is uniform over 4 pi. Swapping directions in
    // the anisotropic case changes which projected area normalizes it.
    let p = vec3f(
            sggx_phase_specular(sphere, ex, ey),
            sggx_phase_specular(tilted, view, ez),
            sggx_phase_specular(tilted, ez, view),
        );
    return approx_eq_each_vec3f(p, vec3f(0.079577472, 0.0096988974, 0.0060961388), 0.0, 2e-5);
}

@expects(0.0)
fn test_sggx_phase_opposite_directions() -> f32 {
    return sggx_phase_specular(tilted, view, -view);
}

@expects(true)
fn test_sggx_phase_nearly_opposite_directions() -> bool {
    // The sum points along -y and is about 1e-21 long. Its square can
    // flush to zero, but the half vector is defined. D(-y) = 1/(2 pi)
    // and the projected area along the incident direction rounds to 1.
    let incident = vec3f(1.0, 1e-14, 0.0);
    let outgoing = vec3f(-1.0, -1.0000001e-14, 0.0);
    let p = sggx_phase_specular(tilted, incident, outgoing);
    return approx_eq_f32(p, 0.039788736, 0.0, 2e-5);
}
