// Generated from src/shaders/curve/curvature.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::{
    CubicBezier_vec2f,
    cubic_bezier_derivative_vec2f,
    cubic_bezier_second_derivative_vec2f
};
import nibe_gpu::curve::curvature::{curvature_2d, curvature_3d};
import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;

@expects(vec4<bool>(true))
fn test_curvature_2d_circle() -> vec4<bool> {
    // A circle of radius 2 at angle 0, turning at rate 1.5 with angular
    // acceleration 5: velocity (0, 3) and acceleration (-4.5, 10). Then the same
    // circle clockwise, at angle atan2(3, 4), and with a constant rate.
    return approx_eq_each_vec4f(
            vec4f(
                curvature_2d(vec2f(0.0, 3.0), vec2f(-4.5, 10.0)),
                curvature_2d(vec2f(0.0, -3.0), vec2f(-4.5, 10.0)),
                curvature_2d(vec2f(-1.2, 1.6), vec2f(-1.6, -1.2)),
                curvature_2d(vec2f(0.0, 3.0), vec2f(-4.5, 0.0)),
            ),
            vec4f(0.5, -0.5, 0.5, 0.5),
            0.0,
            0.000001,
        );
}

@expects(vec4<bool>(true))
fn test_curvature_3d_helix() -> vec4<bool> {
    // The helix (3 cos s, 3 sin s, 4 s) has curvature 3 / (3² + 4²) = 0.12.
    // Adding a multiple of the velocity to the acceleration, or reversing the
    // curve, does not change it. A straight line has none.
    return approx_eq_each_vec4f(
            vec4f(
                curvature_3d(vec3f(0.0, 3.0, 4.0), vec3f(-3.0, 0.0, 0.0)),
                curvature_3d(vec3f(0.0, 3.0, 4.0), vec3f(-3.0, 21.0, 28.0)),
                curvature_3d(vec3f(0.0, -3.0, -4.0), vec3f(-3.0, 0.0, 0.0)),
                curvature_3d(vec3f(0.0, 3.0, 4.0), vec3f(0.0, 6.0, 8.0)),
            ),
            vec4f(0.12, 0.12, 0.12, 0.0),
            0.0000002,
            0.000001,
        );
}

@expects(vec4<bool>(true))
fn test_curvature_scale() -> vec4<bool> {
    // The circle and helix above scaled by 2^-40 and 2^40. The cubed speed
    // would leave the range of `f32`. Curvature scales by the inverse.
    let tiny = 9.094947017729282e-13;
    let huge = 1099511627776.0;
    return approx_eq_each_vec4f(
            vec4f(
                curvature_2d(vec2f(0.0, 3.0) * tiny, vec2f(-4.5, 10.0) * tiny) * tiny,
                curvature_2d(vec2f(0.0, 3.0) * huge, vec2f(-4.5, 10.0) * huge) * huge,
                curvature_3d(vec3f(0.0, 3.0, 4.0) * tiny, vec3f(-3.0, 0.0, 0.0) * tiny) * tiny,
                curvature_3d(vec3f(0.0, 3.0, 4.0) * huge, vec3f(-3.0, 0.0, 0.0) * huge) * huge,
            ),
            vec4f(0.5, 0.5, 0.12, 0.12),
            0.0,
            0.000001,
        );
}

@expects(vec4f(0.0))
fn test_curvature_zero_derivative() -> vec4f {
    // 2^-52 is below the cutoff of 2^-51.
    let slow = 2.220446049250313e-16;
    return vec4f(
            curvature_2d(vec2f(0.0), vec2f(1.0, 2.0)),
            curvature_3d(vec3f(0.0), vec3f(1.0, 2.0, 3.0)),
            curvature_2d(vec2f(slow, 0.0), vec2f(0.0, 1.0)),
            curvature_3d(vec3f(0.0, slow, 0.0), vec3f(1.0, 0.0, 0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_curvature_above_cutoff() -> vec4<bool> {
    // A derivative of length 2^-50, above the cutoff of 2^-51, with a
    // perpendicular second derivative of length 3 * 2^-50. The curvature is 3 * 2^50.
    let slow = 8.881784197001252e-16;
    let bend = 2.6645352591003757e-15;
    let expected = 3377699720527872.0;
    return approx_eq_each_vec4f(
            vec4f(
                curvature_2d(vec2f(slow, 0.0), vec2f(0.0, bend)),
                curvature_2d(vec2f(0.0, slow), vec2f(bend, 0.0)),
                curvature_3d(vec3f(slow, 0.0, 0.0), vec3f(0.0, 0.0, bend)),
                curvature_3d(vec3f(0.0, 0.0, slow), vec3f(0.0, bend, 0.0)),
            ),
            vec4f(expected, -expected, expected, expected),
            0.0,
            0.000001,
        );
}

@expects(vec4<bool>(true))
fn test_curvature_2d_bezier() -> vec4<bool> {
    // At t = 0 the derivatives are (3, 0) and (-6, 6), giving 18 / 27. At
    // t = 1/2 they are (0, 1.5) and (-6, 0), giving 9 / 3.375. The curve is
    // symmetric, and its mirror image turns the other way.
    let curve = CubicBezier_vec2f(vec2f(0.0), vec2f(1.0, 0.0), vec2f(1.0, 1.0), vec2f(0.0, 1.0));
    let mirrored = CubicBezier_vec2f(
            vec2f(0.0),
            vec2f(-1.0, 0.0),
            vec2f(-1.0, 1.0),
            vec2f(0.0, 1.0),
        );
    return approx_eq_each_vec4f(
            vec4f(
                curvature_2d(
                    cubic_bezier_derivative_vec2f(curve, 0.0),
                    cubic_bezier_second_derivative_vec2f(curve, 0.0),
                ),
                curvature_2d(
                    cubic_bezier_derivative_vec2f(curve, 0.5),
                    cubic_bezier_second_derivative_vec2f(curve, 0.5),
                ),
                curvature_2d(
                    cubic_bezier_derivative_vec2f(curve, 1.0),
                    cubic_bezier_second_derivative_vec2f(curve, 1.0),
                ),
                curvature_2d(
                    cubic_bezier_derivative_vec2f(mirrored, 0.5),
                    cubic_bezier_second_derivative_vec2f(mirrored, 0.5),
                ),
            ),
            vec4f(0.6666666666666666, 2.6666666666666665, 0.6666666666666666, -2.6666666666666665),
            0.0,
            0.000001,
        );
}
