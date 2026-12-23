// Generated from src/shaders/curve/hermite.test.wesl.j2. Do not edit.
import nibe_gpu::curve::hermite::cubic_hermite_point_f32;

import nibe_gpu::curve::hermite::cubic_hermite_derivative_f32;

import nibe_gpu::curve::hermite::cubic_hermite_second_derivative_f32;

import nibe_gpu::curve::hermite::cubic_hermite_to_bezier_f32;

import nibe_gpu::curve::hermite::catmull_rom_point_f32;

import nibe_gpu::curve::hermite::catmull_rom_derivative_f32;

import nibe_gpu::curve::hermite::catmull_rom_second_derivative_f32;

import nibe_gpu::curve::hermite::catmull_rom_to_bezier_f32;

import nibe_gpu::curve::bezier::cubic_bezier_point_f32;
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::curve::hermite::cubic_hermite_point_vec2f;

import nibe_gpu::curve::hermite::cubic_hermite_derivative_vec2f;

import nibe_gpu::curve::hermite::cubic_hermite_second_derivative_vec2f;

import nibe_gpu::curve::hermite::cubic_hermite_to_bezier_vec2f;

import nibe_gpu::curve::hermite::catmull_rom_point_vec2f;

import nibe_gpu::curve::hermite::catmull_rom_derivative_vec2f;

import nibe_gpu::curve::hermite::catmull_rom_second_derivative_vec2f;

import nibe_gpu::curve::hermite::catmull_rom_to_bezier_vec2f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec2f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::hermite::cubic_hermite_point_vec3f;

import nibe_gpu::curve::hermite::cubic_hermite_derivative_vec3f;

import nibe_gpu::curve::hermite::cubic_hermite_second_derivative_vec3f;

import nibe_gpu::curve::hermite::cubic_hermite_to_bezier_vec3f;

import nibe_gpu::curve::hermite::catmull_rom_point_vec3f;

import nibe_gpu::curve::hermite::catmull_rom_derivative_vec3f;

import nibe_gpu::curve::hermite::catmull_rom_second_derivative_vec3f;

import nibe_gpu::curve::hermite::catmull_rom_to_bezier_vec3f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec3f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::curve::hermite::cubic_hermite_point_vec4f;

import nibe_gpu::curve::hermite::cubic_hermite_derivative_vec4f;

import nibe_gpu::curve::hermite::cubic_hermite_second_derivative_vec4f;

import nibe_gpu::curve::hermite::cubic_hermite_to_bezier_vec4f;

import nibe_gpu::curve::hermite::catmull_rom_point_vec4f;

import nibe_gpu::curve::hermite::catmull_rom_derivative_vec4f;

import nibe_gpu::curve::hermite::catmull_rom_second_derivative_vec4f;

import nibe_gpu::curve::hermite::catmull_rom_to_bezier_vec4f;

import nibe_gpu::curve::bezier::cubic_bezier_point_vec4f;
import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

// The values below are small integers or dyadic rationals worked out by hand,
// except thirds and sixths in the Bézier control points. 1e-5 allows a few ULP
// of values below 40.
const tol = 0.00001;

// `f32`.

@expects(vec4<bool>(true))
fn test_cubic_hermite_f32() -> vec4<bool> {
    // From 1 with velocity 2 to 3 with velocity -4. At t = 0.5 the basis is
    // (0.5, 0.125, 0.5, -0.125), giving 2.75; its derivatives are
    // (-1.5, -0.25, 1.5, -0.25), giving 3.5.
    let p0 = 1.0;
    let m0 = 2.0;
    let p1 = 3.0;
    let m1 = -4.0;
    return vec4(
            all(cubic_hermite_point_f32(p0, m0, p1, m1, 0.0) == p0)
            && all(cubic_hermite_point_f32(p0, m0, p1, m1, 1.0) == p1),
            approx_eq_abs_f32(cubic_hermite_point_f32(p0, m0, p1, m1, 0.5), 2.75, tol),
            approx_eq_abs_f32(cubic_hermite_derivative_f32(p0, m0, p1, m1, 0.5), 3.5, tol),
            approx_eq_abs_f32(cubic_hermite_derivative_f32(p0, m0, p1, m1, 0.0), m0, tol)
            && approx_eq_abs_f32(cubic_hermite_derivative_f32(p0, m0, p1, m1, 1.0), m1, tol),
        );
}

@expects(vec3<bool>(true))
fn test_cubic_hermite_second_derivative_f32() -> vec3<bool> {
    // The same segment is 1 + 2 t + 6 t² - 6 t³, with second derivative 12 - 36 t.
    let p0 = 1.0;
    let m0 = 2.0;
    let p1 = 3.0;
    let m1 = -4.0;
    return vec3(
            approx_eq_abs_f32(cubic_hermite_second_derivative_f32(p0, m0, p1, m1, 0.0), 12.0, tol),
            approx_eq_abs_f32(cubic_hermite_second_derivative_f32(p0, m0, p1, m1, 0.25), 3.0, tol),
            approx_eq_abs_f32(
                cubic_hermite_second_derivative_f32(p0, m0, p1, m1, 1.0),
                -24.0,
                2.0 * tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_catmull_rom_second_derivative_f32() -> vec3<bool> {
    // For the points 5, 1, 4, 2 the velocities are -1/2 and 1/2. The segment is
    // 1 - t/2 + 19/2 t² - 6 t³, with second derivative 19 - 36 t.
    let p0 = 5.0;
    let p1 = 1.0;
    let p2 = 4.0;
    let p3 = 2.0;
    return vec3(
            approx_eq_abs_f32(
                catmull_rom_second_derivative_f32(p0, p1, p2, p3, 0.0),
                19.0,
                2.0 * tol,
            ),
            approx_eq_abs_f32(catmull_rom_second_derivative_f32(p0, p1, p2, p3, 0.25), 10.0, tol),
            approx_eq_abs_f32(
                catmull_rom_second_derivative_f32(p0, p1, p2, p3, 1.0),
                -17.0,
                2.0 * tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_hermite_to_bezier_f32() -> vec2<bool> {
    // Control points 1, 1 + 2/3, 3 + 4/3, 3. Its midpoint, (1 + 5 + 13 + 3) / 8,
    // is the Hermite midpoint 2.75.
    let b = cubic_hermite_to_bezier_f32(1.0, 2.0, 3.0, -4.0);
    return vec2(
            approx_eq_abs_f32(b.p1, 1.6666666, tol) && approx_eq_abs_f32(b.p2, 4.3333335, tol)
            && all(b.p0 == 1.0) && all(b.p3 == 3.0),
            approx_eq_abs_f32(cubic_bezier_point_f32(b, 0.5), 2.75, tol),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_f32() -> vec4<bool> {
    // The points 0, 1, 4, 9 lie on x^2 at x = 0, 1, 2, 3. Uniform Catmull–Rom
    // reproduces it on the middle segment: 2.25 at x = 1.5, with slope 3, and
    // slopes 2 and 4 at the ends.
    let p0 = 0.0;
    let p1 = 1.0;
    let p2 = 4.0;
    let p3 = 9.0;
    return vec4(
            all(catmull_rom_point_f32(p0, p1, p2, p3, 0.0) == p1)
            && all(catmull_rom_point_f32(p0, p1, p2, p3, 1.0) == p2),
            approx_eq_abs_f32(catmull_rom_point_f32(p0, p1, p2, p3, 0.5), 2.25, tol),
            approx_eq_abs_f32(catmull_rom_derivative_f32(p0, p1, p2, p3, 0.5), 3.0, tol),
            approx_eq_abs_f32(catmull_rom_derivative_f32(p0, p1, p2, p3, 0.0), 2.0, tol)
            && approx_eq_abs_f32(catmull_rom_derivative_f32(p0, p1, p2, p3, 1.0), 4.0, tol),
        );
}

@expects(true)
fn test_catmull_rom_to_bezier_f32() -> bool {
    // Control points 1, 1 + 4/6, 4 - 8/6, 4.
    let b = catmull_rom_to_bezier_f32(0.0, 1.0, 4.0, 9.0);
    return all(b.p0 == 1.0) && approx_eq_abs_f32(b.p1, 1.6666666, tol)
        && approx_eq_abs_f32(b.p2, 2.6666667, tol) && all(b.p3 == 4.0);
}

// `vec2f`.

@expects(vec4<bool>(true))
fn test_cubic_hermite_vec2f() -> vec4<bool> {
    // From 1 with velocity 2 to 3 with velocity -4. At t = 0.5 the basis is
    // (0.5, 0.125, 0.5, -0.125), giving 2.75; its derivatives are
    // (-1.5, -0.25, 1.5, -0.25), giving 3.5.
    let p0 = vec2f(1.0, 2.0);
    let m0 = vec2f(2.0, 4.0);
    let p1 = vec2f(3.0, 6.0);
    let m1 = vec2f(-4.0, -8.0);
    return vec4(
            all(cubic_hermite_point_vec2f(p0, m0, p1, m1, 0.0) == p0)
            && all(cubic_hermite_point_vec2f(p0, m0, p1, m1, 1.0) == p1),
            approx_eq_abs_vec2f(
                cubic_hermite_point_vec2f(p0, m0, p1, m1, 0.5),
                vec2f(2.75, 5.5),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_hermite_derivative_vec2f(p0, m0, p1, m1, 0.5),
                vec2f(3.5, 7.0),
                tol,
            ),
            approx_eq_abs_vec2f(cubic_hermite_derivative_vec2f(p0, m0, p1, m1, 0.0), m0, tol)
            && approx_eq_abs_vec2f(cubic_hermite_derivative_vec2f(p0, m0, p1, m1, 1.0), m1, tol),
        );
}

@expects(vec3<bool>(true))
fn test_cubic_hermite_second_derivative_vec2f() -> vec3<bool> {
    // The same segment is 1 + 2 t + 6 t² - 6 t³, with second derivative 12 - 36 t.
    let p0 = vec2f(1.0, 2.0);
    let m0 = vec2f(2.0, 4.0);
    let p1 = vec2f(3.0, 6.0);
    let m1 = vec2f(-4.0, -8.0);
    return vec3(
            approx_eq_abs_vec2f(
                cubic_hermite_second_derivative_vec2f(p0, m0, p1, m1, 0.0),
                vec2f(12.0, 24.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_hermite_second_derivative_vec2f(p0, m0, p1, m1, 0.25),
                vec2f(3.0, 6.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                cubic_hermite_second_derivative_vec2f(p0, m0, p1, m1, 1.0),
                vec2f(-24.0, -48.0),
                2.0 * tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_catmull_rom_second_derivative_vec2f() -> vec3<bool> {
    // For the points 5, 1, 4, 2 the velocities are -1/2 and 1/2. The segment is
    // 1 - t/2 + 19/2 t² - 6 t³, with second derivative 19 - 36 t.
    let p0 = vec2f(5.0, 10.0);
    let p1 = vec2f(1.0, 2.0);
    let p2 = vec2f(4.0, 8.0);
    let p3 = vec2f(2.0, 4.0);
    return vec3(
            approx_eq_abs_vec2f(
                catmull_rom_second_derivative_vec2f(p0, p1, p2, p3, 0.0),
                vec2f(19.0, 38.0),
                2.0 * tol,
            ),
            approx_eq_abs_vec2f(
                catmull_rom_second_derivative_vec2f(p0, p1, p2, p3, 0.25),
                vec2f(10.0, 20.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                catmull_rom_second_derivative_vec2f(p0, p1, p2, p3, 1.0),
                vec2f(-17.0, -34.0),
                2.0 * tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_hermite_to_bezier_vec2f() -> vec2<bool> {
    // Control points 1, 1 + 2/3, 3 + 4/3, 3. Its midpoint, (1 + 5 + 13 + 3) / 8,
    // is the Hermite midpoint 2.75.
    let b = cubic_hermite_to_bezier_vec2f(
            vec2f(1.0, 2.0),
            vec2f(2.0, 4.0),
            vec2f(3.0, 6.0),
            vec2f(-4.0, -8.0),
        );
    return vec2(
            approx_eq_abs_vec2f(b.p1, vec2f(1.6666666, 3.3333333), tol)
            && approx_eq_abs_vec2f(b.p2, vec2f(4.3333335, 8.666667), tol)
            && all(b.p0 == vec2f(1.0, 2.0)) && all(b.p3 == vec2f(3.0, 6.0)),
            approx_eq_abs_vec2f(cubic_bezier_point_vec2f(b, 0.5), vec2f(2.75, 5.5), tol),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_vec2f() -> vec4<bool> {
    // The points 0, 1, 4, 9 lie on x^2 at x = 0, 1, 2, 3. Uniform Catmull–Rom
    // reproduces it on the middle segment: 2.25 at x = 1.5, with slope 3, and
    // slopes 2 and 4 at the ends.
    let p0 = vec2f(0.0, 0.0);
    let p1 = vec2f(1.0, 2.0);
    let p2 = vec2f(4.0, 8.0);
    let p3 = vec2f(9.0, 18.0);
    return vec4(
            all(catmull_rom_point_vec2f(p0, p1, p2, p3, 0.0) == p1)
            && all(catmull_rom_point_vec2f(p0, p1, p2, p3, 1.0) == p2),
            approx_eq_abs_vec2f(
                catmull_rom_point_vec2f(p0, p1, p2, p3, 0.5),
                vec2f(2.25, 4.5),
                tol,
            ),
            approx_eq_abs_vec2f(
                catmull_rom_derivative_vec2f(p0, p1, p2, p3, 0.5),
                vec2f(3.0, 6.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                catmull_rom_derivative_vec2f(p0, p1, p2, p3, 0.0),
                vec2f(2.0, 4.0),
                tol,
            ) && approx_eq_abs_vec2f(
                catmull_rom_derivative_vec2f(p0, p1, p2, p3, 1.0),
                vec2f(4.0, 8.0),
                tol,
            ),
        );
}

@expects(true)
fn test_catmull_rom_to_bezier_vec2f() -> bool {
    // Control points 1, 1 + 4/6, 4 - 8/6, 4.
    let b = catmull_rom_to_bezier_vec2f(
            vec2f(0.0, 0.0),
            vec2f(1.0, 2.0),
            vec2f(4.0, 8.0),
            vec2f(9.0, 18.0),
        );
    return all(b.p0 == vec2f(1.0, 2.0))
        && approx_eq_abs_vec2f(b.p1, vec2f(1.6666666, 3.3333333), tol)
        && approx_eq_abs_vec2f(b.p2, vec2f(2.6666667, 5.3333335), tol)
        && all(b.p3 == vec2f(4.0, 8.0));
}

// `vec3f`.

@expects(vec4<bool>(true))
fn test_cubic_hermite_vec3f() -> vec4<bool> {
    // From 1 with velocity 2 to 3 with velocity -4. At t = 0.5 the basis is
    // (0.5, 0.125, 0.5, -0.125), giving 2.75; its derivatives are
    // (-1.5, -0.25, 1.5, -0.25), giving 3.5.
    let p0 = vec3f(1.0, 2.0, 3.0);
    let m0 = vec3f(2.0, 4.0, 6.0);
    let p1 = vec3f(3.0, 6.0, 9.0);
    let m1 = vec3f(-4.0, -8.0, -12.0);
    return vec4(
            all(cubic_hermite_point_vec3f(p0, m0, p1, m1, 0.0) == p0)
            && all(cubic_hermite_point_vec3f(p0, m0, p1, m1, 1.0) == p1),
            approx_eq_abs_vec3f(
                cubic_hermite_point_vec3f(p0, m0, p1, m1, 0.5),
                vec3f(2.75, 5.5, 8.25),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_hermite_derivative_vec3f(p0, m0, p1, m1, 0.5),
                vec3f(3.5, 7.0, 10.5),
                tol,
            ),
            approx_eq_abs_vec3f(cubic_hermite_derivative_vec3f(p0, m0, p1, m1, 0.0), m0, tol)
            && approx_eq_abs_vec3f(cubic_hermite_derivative_vec3f(p0, m0, p1, m1, 1.0), m1, tol),
        );
}

@expects(vec3<bool>(true))
fn test_cubic_hermite_second_derivative_vec3f() -> vec3<bool> {
    // The same segment is 1 + 2 t + 6 t² - 6 t³, with second derivative 12 - 36 t.
    let p0 = vec3f(1.0, 2.0, 3.0);
    let m0 = vec3f(2.0, 4.0, 6.0);
    let p1 = vec3f(3.0, 6.0, 9.0);
    let m1 = vec3f(-4.0, -8.0, -12.0);
    return vec3(
            approx_eq_abs_vec3f(
                cubic_hermite_second_derivative_vec3f(p0, m0, p1, m1, 0.0),
                vec3f(12.0, 24.0, 36.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_hermite_second_derivative_vec3f(p0, m0, p1, m1, 0.25),
                vec3f(3.0, 6.0, 9.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                cubic_hermite_second_derivative_vec3f(p0, m0, p1, m1, 1.0),
                vec3f(-24.0, -48.0, -72.0),
                2.0 * tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_catmull_rom_second_derivative_vec3f() -> vec3<bool> {
    // For the points 5, 1, 4, 2 the velocities are -1/2 and 1/2. The segment is
    // 1 - t/2 + 19/2 t² - 6 t³, with second derivative 19 - 36 t.
    let p0 = vec3f(5.0, 10.0, 15.0);
    let p1 = vec3f(1.0, 2.0, 3.0);
    let p2 = vec3f(4.0, 8.0, 12.0);
    let p3 = vec3f(2.0, 4.0, 6.0);
    return vec3(
            approx_eq_abs_vec3f(
                catmull_rom_second_derivative_vec3f(p0, p1, p2, p3, 0.0),
                vec3f(19.0, 38.0, 57.0),
                2.0 * tol,
            ),
            approx_eq_abs_vec3f(
                catmull_rom_second_derivative_vec3f(p0, p1, p2, p3, 0.25),
                vec3f(10.0, 20.0, 30.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                catmull_rom_second_derivative_vec3f(p0, p1, p2, p3, 1.0),
                vec3f(-17.0, -34.0, -51.0),
                2.0 * tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_hermite_to_bezier_vec3f() -> vec2<bool> {
    // Control points 1, 1 + 2/3, 3 + 4/3, 3. Its midpoint, (1 + 5 + 13 + 3) / 8,
    // is the Hermite midpoint 2.75.
    let b = cubic_hermite_to_bezier_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(3.0, 6.0, 9.0),
            vec3f(-4.0, -8.0, -12.0),
        );
    return vec2(
            approx_eq_abs_vec3f(b.p1, vec3f(1.6666666, 3.3333333, 5.0), tol)
            && approx_eq_abs_vec3f(b.p2, vec3f(4.3333335, 8.666667, 13.0), tol)
            && all(b.p0 == vec3f(1.0, 2.0, 3.0)) && all(b.p3 == vec3f(3.0, 6.0, 9.0)),
            approx_eq_abs_vec3f(cubic_bezier_point_vec3f(b, 0.5), vec3f(2.75, 5.5, 8.25), tol),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_vec3f() -> vec4<bool> {
    // The points 0, 1, 4, 9 lie on x^2 at x = 0, 1, 2, 3. Uniform Catmull–Rom
    // reproduces it on the middle segment: 2.25 at x = 1.5, with slope 3, and
    // slopes 2 and 4 at the ends.
    let p0 = vec3f(0.0, 0.0, 0.0);
    let p1 = vec3f(1.0, 2.0, 3.0);
    let p2 = vec3f(4.0, 8.0, 12.0);
    let p3 = vec3f(9.0, 18.0, 27.0);
    return vec4(
            all(catmull_rom_point_vec3f(p0, p1, p2, p3, 0.0) == p1)
            && all(catmull_rom_point_vec3f(p0, p1, p2, p3, 1.0) == p2),
            approx_eq_abs_vec3f(
                catmull_rom_point_vec3f(p0, p1, p2, p3, 0.5),
                vec3f(2.25, 4.5, 6.75),
                tol,
            ),
            approx_eq_abs_vec3f(
                catmull_rom_derivative_vec3f(p0, p1, p2, p3, 0.5),
                vec3f(3.0, 6.0, 9.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                catmull_rom_derivative_vec3f(p0, p1, p2, p3, 0.0),
                vec3f(2.0, 4.0, 6.0),
                tol,
            ) && approx_eq_abs_vec3f(
                catmull_rom_derivative_vec3f(p0, p1, p2, p3, 1.0),
                vec3f(4.0, 8.0, 12.0),
                tol,
            ),
        );
}

@expects(true)
fn test_catmull_rom_to_bezier_vec3f() -> bool {
    // Control points 1, 1 + 4/6, 4 - 8/6, 4.
    let b = catmull_rom_to_bezier_vec3f(
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 2.0, 3.0),
            vec3f(4.0, 8.0, 12.0),
            vec3f(9.0, 18.0, 27.0),
        );
    return all(b.p0 == vec3f(1.0, 2.0, 3.0))
        && approx_eq_abs_vec3f(b.p1, vec3f(1.6666666, 3.3333333, 5.0), tol)
        && approx_eq_abs_vec3f(b.p2, vec3f(2.6666667, 5.3333335, 8.0), tol)
        && all(b.p3 == vec3f(4.0, 8.0, 12.0));
}

// `vec4f`.

@expects(vec4<bool>(true))
fn test_cubic_hermite_vec4f() -> vec4<bool> {
    // From 1 with velocity 2 to 3 with velocity -4. At t = 0.5 the basis is
    // (0.5, 0.125, 0.5, -0.125), giving 2.75; its derivatives are
    // (-1.5, -0.25, 1.5, -0.25), giving 3.5.
    let p0 = vec4f(1.0, 2.0, 3.0, 4.0);
    let m0 = vec4f(2.0, 4.0, 6.0, 8.0);
    let p1 = vec4f(3.0, 6.0, 9.0, 12.0);
    let m1 = vec4f(-4.0, -8.0, -12.0, -16.0);
    return vec4(
            all(cubic_hermite_point_vec4f(p0, m0, p1, m1, 0.0) == p0)
            && all(cubic_hermite_point_vec4f(p0, m0, p1, m1, 1.0) == p1),
            approx_eq_abs_vec4f(
                cubic_hermite_point_vec4f(p0, m0, p1, m1, 0.5),
                vec4f(2.75, 5.5, 8.25, 11.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_hermite_derivative_vec4f(p0, m0, p1, m1, 0.5),
                vec4f(3.5, 7.0, 10.5, 14.0),
                tol,
            ),
            approx_eq_abs_vec4f(cubic_hermite_derivative_vec4f(p0, m0, p1, m1, 0.0), m0, tol)
            && approx_eq_abs_vec4f(cubic_hermite_derivative_vec4f(p0, m0, p1, m1, 1.0), m1, tol),
        );
}

@expects(vec3<bool>(true))
fn test_cubic_hermite_second_derivative_vec4f() -> vec3<bool> {
    // The same segment is 1 + 2 t + 6 t² - 6 t³, with second derivative 12 - 36 t.
    let p0 = vec4f(1.0, 2.0, 3.0, 4.0);
    let m0 = vec4f(2.0, 4.0, 6.0, 8.0);
    let p1 = vec4f(3.0, 6.0, 9.0, 12.0);
    let m1 = vec4f(-4.0, -8.0, -12.0, -16.0);
    return vec3(
            approx_eq_abs_vec4f(
                cubic_hermite_second_derivative_vec4f(p0, m0, p1, m1, 0.0),
                vec4f(12.0, 24.0, 36.0, 48.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_hermite_second_derivative_vec4f(p0, m0, p1, m1, 0.25),
                vec4f(3.0, 6.0, 9.0, 12.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                cubic_hermite_second_derivative_vec4f(p0, m0, p1, m1, 1.0),
                vec4f(-24.0, -48.0, -72.0, -96.0),
                2.0 * tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_catmull_rom_second_derivative_vec4f() -> vec3<bool> {
    // For the points 5, 1, 4, 2 the velocities are -1/2 and 1/2. The segment is
    // 1 - t/2 + 19/2 t² - 6 t³, with second derivative 19 - 36 t.
    let p0 = vec4f(5.0, 10.0, 15.0, 20.0);
    let p1 = vec4f(1.0, 2.0, 3.0, 4.0);
    let p2 = vec4f(4.0, 8.0, 12.0, 16.0);
    let p3 = vec4f(2.0, 4.0, 6.0, 8.0);
    return vec3(
            approx_eq_abs_vec4f(
                catmull_rom_second_derivative_vec4f(p0, p1, p2, p3, 0.0),
                vec4f(19.0, 38.0, 57.0, 76.0),
                2.0 * tol,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_second_derivative_vec4f(p0, p1, p2, p3, 0.25),
                vec4f(10.0, 20.0, 30.0, 40.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_second_derivative_vec4f(p0, p1, p2, p3, 1.0),
                vec4f(-17.0, -34.0, -51.0, -68.0),
                2.0 * tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cubic_hermite_to_bezier_vec4f() -> vec2<bool> {
    // Control points 1, 1 + 2/3, 3 + 4/3, 3. Its midpoint, (1 + 5 + 13 + 3) / 8,
    // is the Hermite midpoint 2.75.
    let b = cubic_hermite_to_bezier_vec4f(
            vec4f(1.0, 2.0, 3.0, 4.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(3.0, 6.0, 9.0, 12.0),
            vec4f(-4.0, -8.0, -12.0, -16.0),
        );
    return vec2(
            approx_eq_abs_vec4f(b.p1, vec4f(1.6666666, 3.3333333, 5.0, 6.6666665), tol)
            && approx_eq_abs_vec4f(b.p2, vec4f(4.3333335, 8.666667, 13.0, 17.333334), tol)
            && all(b.p0 == vec4f(1.0, 2.0, 3.0, 4.0)) && all(b.p3 == vec4f(3.0, 6.0, 9.0, 12.0)),
            approx_eq_abs_vec4f(
                cubic_bezier_point_vec4f(b, 0.5),
                vec4f(2.75, 5.5, 8.25, 11.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_vec4f() -> vec4<bool> {
    // The points 0, 1, 4, 9 lie on x^2 at x = 0, 1, 2, 3. Uniform Catmull–Rom
    // reproduces it on the middle segment: 2.25 at x = 1.5, with slope 3, and
    // slopes 2 and 4 at the ends.
    let p0 = vec4f(0.0, 0.0, 0.0, 0.0);
    let p1 = vec4f(1.0, 2.0, 3.0, 4.0);
    let p2 = vec4f(4.0, 8.0, 12.0, 16.0);
    let p3 = vec4f(9.0, 18.0, 27.0, 36.0);
    return vec4(
            all(catmull_rom_point_vec4f(p0, p1, p2, p3, 0.0) == p1)
            && all(catmull_rom_point_vec4f(p0, p1, p2, p3, 1.0) == p2),
            approx_eq_abs_vec4f(
                catmull_rom_point_vec4f(p0, p1, p2, p3, 0.5),
                vec4f(2.25, 4.5, 6.75, 9.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_vec4f(p0, p1, p2, p3, 0.5),
                vec4f(3.0, 6.0, 9.0, 12.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                catmull_rom_derivative_vec4f(p0, p1, p2, p3, 0.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                tol,
            ) && approx_eq_abs_vec4f(
                catmull_rom_derivative_vec4f(p0, p1, p2, p3, 1.0),
                vec4f(4.0, 8.0, 12.0, 16.0),
                tol,
            ),
        );
}

@expects(true)
fn test_catmull_rom_to_bezier_vec4f() -> bool {
    // Control points 1, 1 + 4/6, 4 - 8/6, 4.
    let b = catmull_rom_to_bezier_vec4f(
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(1.0, 2.0, 3.0, 4.0),
            vec4f(4.0, 8.0, 12.0, 16.0),
            vec4f(9.0, 18.0, 27.0, 36.0),
        );
    return all(b.p0 == vec4f(1.0, 2.0, 3.0, 4.0))
        && approx_eq_abs_vec4f(b.p1, vec4f(1.6666666, 3.3333333, 5.0, 6.6666665), tol)
        && approx_eq_abs_vec4f(b.p2, vec4f(2.6666667, 5.3333335, 8.0, 10.666667), tol)
        && all(b.p3 == vec4f(4.0, 8.0, 12.0, 16.0));
}
