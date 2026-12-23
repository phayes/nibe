// Generated from src/shaders/curve/bezier_patch_curvature.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::CubicBezier_vec3f;
import nibe_gpu::curve::bezier_patch::{
    BicubicBezierPatch_vec3f,
    bicubic_bezier_patch_gaussian_curvature,
    bicubic_bezier_patch_mean_curvature
};
import nibe_gpu::geom::heightfield::{heightfield_gaussian_curvature, heightfield_mean_curvature};
import nibe_gpu::math::float::comparison::{approx_eq_each_vec2f, approx_eq_each_vec4f};

// Expected values marked "reference" come from the fundamental forms in exact
// rationals, computed by misc/tools/references/curve/curve.py.

fn height_field(scale: f32) -> BicubicBezierPatch_vec3f {
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 1.0) * scale,
                vec3f(1.0, 0.0, 5.0) * scale,
                vec3f(2.0, 0.0, -3.0) * scale,
                vec3f(3.0, 0.0, 2.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 1.0, 0.0) * scale,
                vec3f(1.0, 1.0, 2.0) * scale,
                vec3f(2.0, 1.0, 4.0) * scale,
                vec3f(3.0, 1.0, 6.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 2.0, 3.0) * scale,
                vec3f(1.0, 2.0, -1.0) * scale,
                vec3f(2.0, 2.0, 0.0) * scale,
                vec3f(3.0, 2.0, 8.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 3.0, 2.0) * scale,
                vec3f(1.0, 3.0, 2.0) * scale,
                vec3f(2.0, 3.0, 2.0) * scale,
                vec3f(3.0, 3.0, 2.0) * scale,
            ),
        );
}

// `height_field` sheared, with uneven control points in x and y.
fn skewed(scale: f32) -> BicubicBezierPatch_vec3f {
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 1.0) * scale,
                vec3f(1.0, 0.0, 5.0) * scale,
                vec3f(2.0, 0.0, -3.0) * scale,
                vec3f(3.0, 0.0, 2.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(1.0, 2.0, 0.0) * scale,
                vec3f(2.0, 1.0, 2.0) * scale,
                vec3f(3.0, 0.0, 4.0) * scale,
                vec3f(4.0, 2.0, 6.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(2.0, 4.0, 3.0) * scale,
                vec3f(4.0, 2.0, -1.0) * scale,
                vec3f(4.0, 3.0, 0.0) * scale,
                vec3f(5.0, 4.0, 8.0) * scale,
            ),
            CubicBezier_vec3f(
                vec3f(3.0, 6.0, 2.0) * scale,
                vec3f(4.0, 6.0, 2.0) * scale,
                vec3f(5.0, 6.0, 2.0) * scale,
                vec3f(6.0, 6.0, 2.0) * scale,
            ),
        );
}

fn mean_and_gaussian(surface: BicubicBezierPatch_vec3f, uv: vec2f) -> vec2f {
    return vec2f(
            bicubic_bezier_patch_mean_curvature(surface, uv),
            bicubic_bezier_patch_gaussian_curvature(surface, uv),
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_height_field_0() -> vec2<bool> {
    let actual = mean_and_gaussian(height_field(1.0), vec2f(0.25, 0.5));
    return approx_eq_each_vec2f(
            actual,
            vec2f(0.6647968410744118, -0.03562507541500682),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_height_field_1() -> vec2<bool> {
    let actual = mean_and_gaussian(height_field(1.0), vec2f(0.5, 0.25));
    return approx_eq_each_vec2f(
            actual,
            vec2f(-0.4402163272634814, -2.854142288088734),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_height_field_2() -> vec2<bool> {
    let actual = mean_and_gaussian(height_field(1.0), vec2f(0.0, 0.0));
    return approx_eq_each_vec2f(
            actual,
            vec2f(0.08729713347982068, -0.07818930041152264),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_height_field_3() -> vec2<bool> {
    let actual = mean_and_gaussian(height_field(1.0), vec2f(1.0, 0.75));
    return approx_eq_each_vec2f(
            actual,
            vec2f(-0.5033432280931492, -0.03553512524750109),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_skewed_0() -> vec2<bool> {
    let actual = mean_and_gaussian(skewed(1.0), vec2f(0.25, 0.5));
    return approx_eq_each_vec2f(
            actual,
            vec2f(0.4113083399033731, 0.017066861282873394),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_skewed_1() -> vec2<bool> {
    let actual = mean_and_gaussian(skewed(1.0), vec2f(0.5, 0.25));
    return approx_eq_each_vec2f(
            actual,
            vec2f(-0.6163341224764993, -1.7018408249535208),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_skewed_2() -> vec2<bool> {
    let actual = mean_and_gaussian(skewed(1.0), vec2f(0.0, 0.0));
    return approx_eq_each_vec2f(
            actual,
            vec2f(-0.03307838739462647, -0.019231510386557214),
            0.000004,
            0.000004,
        );
}

// Reference. The second derivatives cancel in part, so allow an absolute error of
// a few ULP of their size.
@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_skewed_3() -> vec2<bool> {
    let actual = mean_and_gaussian(skewed(1.0), vec2f(1.0, 0.75));
    return approx_eq_each_vec2f(
            actual,
            vec2f(-0.06334688258457108, -0.005100278663732892),
            0.000004,
            0.000004,
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_curvature_scale() -> vec4<bool> {
    // Reference, scaled by 2^-40 and 2^40. Mean curvature scales by the inverse
    // and Gaussian curvature by its square.
    let tiny = 9.094947017729282e-13;
    let huge = 1099511627776.0;
    let uv = vec2f(0.5, 0.25);
    let small = mean_and_gaussian(height_field(tiny), uv);
    let large = mean_and_gaussian(height_field(huge), uv);
    return approx_eq_each_vec4f(
            vec4f(small.x * tiny, (small.y * tiny) * tiny, large.x * huge, (large.y * huge) * huge),
            vec4f(-0.4402163272634814, -2.854142288088734, -0.4402163272634814, -2.854142288088734),
            0.0,
            0.000004,
        );
}

// The surface y = `bend` (x² + z²) over x from 0 to 1 and z from 0 to -1, with x = u
// and z = -v, so the normal points up. The control values of u² are 0, 0, 1/3, 1.
fn paraboloid(bend: f32) -> BicubicBezierPatch_vec3f {
    let third = 1.0 / 3.0;
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0 * third, bend * (0.0 + 0.0), -0.0 * third),
                vec3f(1.0 * third, bend * (0.0 + 0.0), -0.0 * third),
                vec3f(2.0 * third, bend * (third + 0.0), -0.0 * third),
                vec3f(3.0 * third, bend * (1.0 + 0.0), -0.0 * third),
            ),
            CubicBezier_vec3f(
                vec3f(0.0 * third, bend * (0.0 + 0.0), -1.0 * third),
                vec3f(1.0 * third, bend * (0.0 + 0.0), -1.0 * third),
                vec3f(2.0 * third, bend * (third + 0.0), -1.0 * third),
                vec3f(3.0 * third, bend * (1.0 + 0.0), -1.0 * third),
            ),
            CubicBezier_vec3f(
                vec3f(0.0 * third, bend * (0.0 + third), -2.0 * third),
                vec3f(1.0 * third, bend * (0.0 + third), -2.0 * third),
                vec3f(2.0 * third, bend * (third + third), -2.0 * third),
                vec3f(3.0 * third, bend * (1.0 + third), -2.0 * third),
            ),
            CubicBezier_vec3f(
                vec3f(0.0 * third, bend * (0.0 + 1.0), -3.0 * third),
                vec3f(1.0 * third, bend * (0.0 + 1.0), -3.0 * third),
                vec3f(2.0 * third, bend * (third + 1.0), -3.0 * third),
                vec3f(3.0 * third, bend * (1.0 + 1.0), -3.0 * third),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_curvature_bowl_and_dome() -> vec4<bool> {
    // At the bottom of the bowl both principal curvatures are 2, bending toward
    // the upward normal.
    return approx_eq_each_vec4f(
            vec4f(
                mean_and_gaussian(paraboloid(1.0), vec2f(0.0)),
                mean_and_gaussian(paraboloid(-1.0), vec2f(0.0)),
            ),
            vec4f(2.0, 4.0, -2.0, 4.0),
            0.0,
            0.000002,
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_curvature_matches_heightfield() -> vec4<bool> {
    // At x = 1/2 and z = -1/4 the bowl has gradient (1, -1/2) and Hessian
    // (2, 0, 2). Its curvatures are 6.5 / (2 * 2.25^1.5) and 4 / 2.25².
    let gradient = vec2f(1.0, -0.5);
    let hessian = vec3f(2.0, 0.0, 2.0);
    let bowl = mean_and_gaussian(paraboloid(1.0), vec2f(0.5, 0.25));
    return approx_eq_each_vec4f(
            vec4f(bowl, bowl),
            vec4f(
                heightfield_mean_curvature(gradient, hessian),
                heightfield_gaussian_curvature(gradient, hessian),
                0.9629629629629629,
                0.7901234567901234,
            ),
            0.0,
            0.000002,
        );
}

// At (0, 0), a patch with partial derivatives (3, 0, 0) and (3, 3 s, 0), second
// derivatives (0, 0, 9) along both parameters, and a mixed derivative of zero. The
// other control points don't matter there.
fn nearly_parallel(s: f32) -> BicubicBezierPatch_vec3f {
    let zero = vec3f(0.0);
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(zero, vec3f(1.0, 0.0, 0.0), vec3f(2.0, 0.0, 1.5), zero),
            CubicBezier_vec3f(vec3f(1.0, s, 0.0), vec3f(2.0, s, 0.0), zero, zero),
            CubicBezier_vec3f(vec3f(2.0, 2.0 * s, 1.5), zero, zero, zero),
            CubicBezier_vec3f(zero, zero, zero, zero),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_curvature_near_cutoff() -> vec4<bool> {
    // The fundamental forms give a mean curvature of 1 / s² + 1/2 and a Gaussian
    // curvature of 1 / s². The sine of the angle is close to `s`, first 2^-11 and
    // then 2^-13, on either side of the cutoff of 2^-12.
    let above = mean_and_gaussian(nearly_parallel(0.00048828125), vec2f(0.0));
    let below = mean_and_gaussian(nearly_parallel(0.0001220703125), vec2f(0.0));
    return approx_eq_each_vec4f(
            vec4f(above, below),
            vec4f(4194304.5, 4194304.0, 0.0, 0.0),
            0.0,
            0.000004,
        );
}

@expects(vec2<bool>(true))
fn test_bicubic_bezier_patch_curvature_at_small_angle() -> vec2<bool> {
    // Reference, with partial derivatives 0.8 degrees apart. The sine is 0.014 and
    // the scaled second derivatives are at most 1.2. The tolerance is four times
    // 2^-24 * 1.2 / 0.014³, and the same with 1.2² for the Gaussian curvature.
    let surface = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 0.0),
                vec3f(1.0, 0.0, 0.5),
                vec3f(2.0, 1.0, -1.0),
                vec3f(3.0, 0.0, 2.0),
            ),
            CubicBezier_vec3f(
                vec3f(1.0, 0.015625, 0.5),
                vec3f(2.0, 1.0, 1.0),
                vec3f(3.0, 1.0, 0.0),
                vec3f(4.0, 1.0, 2.0),
            ),
            CubicBezier_vec3f(
                vec3f(2.0, 1.0, 3.0),
                vec3f(3.0, 2.0, 0.0),
                vec3f(4.0, 2.0, 1.0),
                vec3f(5.0, 2.0, 0.0),
            ),
            CubicBezier_vec3f(
                vec3f(3.0, 1.0, 1.0),
                vec3f(4.0, 2.0, 1.0),
                vec3f(5.0, 3.0, 2.0),
                vec3f(6.0, 3.0, 1.0),
            ),
        );
    let difference = abs(
            mean_and_gaussian(surface, vec2f(0.0)) - vec2f(-0.4770278351999551, -4660.337777777778),
        );
    return difference < vec2f(0.1, 0.125);
}

@expects(vec4f(0.0))
fn test_bicubic_bezier_patch_curvature_degenerate() -> vec4f {
    // An edge at v = 0 that collapses to a point, and a patch whose partial
    // derivatives are parallel at (0, 0) but not elsewhere.
    var pole = paraboloid(1.0);
    pole.row0 = CubicBezier_vec3f(vec3f(0.0), vec3f(0.0), vec3f(0.0), vec3f(0.0));
    var parallel = paraboloid(1.0);
    parallel.row1.p0 = 2.0 * parallel.row0.p1;
    return vec4f(mean_and_gaussian(pole, vec2f(0.5, 0.0)), mean_and_gaussian(parallel, vec2f(0.0)));
}
