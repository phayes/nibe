// Generated from src/shaders/transforms/coordinates.test.wesl.j2. Do not edit.
import nibe_gpu::transforms::coordinates::{
    cartesian_to_cylindrical,
    cartesian_to_spherical,
    cylindrical_to_cartesian,
    spherical_to_cartesian
};
import nibe_gpu::transforms::rotation::rotate_axis_angle;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec3f,
    approx_eq_rel_f32
};

const pi = 3.141592653589793;

// The angles come from `complex_arg`: within 4096 ULP of an angle of at most
// π/4 plus a few multiples of 2^-24, which is below 2.5e-4.
const arg_tol = 0.00025;

// Near an axis the angle bound tightens: 4096 ULP of 1e-3 is below 5e-7, and
// rounding near π adds a few 2^-24. 1e-6 covers both.
const near_axis_tol = 0.000001;

// A radius from `length` is within a few ULP; 1e-6 relative allows about 8.
const radius_tol = 0.000001;

// `sin` and `cos` are within 2^-11 by WGSL's bound. A spherical component
// multiplies two of them, so it is within about 2^-10 per unit of radius; a
// cylindrical one within 2^-11. These round those up.
const sph_tol = 0.001;
const cyl_tol = 0.0005;

// Returns true when `s` has the given radius and angles, the radius to a
// relative `radius_tol` and the angles to `angle_tol`.
fn spherical_matches(s: vec3f, radius: f32, polar: f32, azimuth: f32, angle_tol: f32) -> bool {
    return approx_eq_rel_f32(s.x, radius, radius_tol) && approx_eq_abs_f32(s.y, polar, angle_tol)
        && approx_eq_abs_f32(s.z, azimuth, angle_tol);
}

// `cartesian_to_spherical`.

@expects(vec4<bool>(true))
fn test_cartesian_to_spherical_horizontal_axes() -> vec4<bool> {
    // Azimuth 0 at +x and π/2 at -z, counter-clockwise seen from +y. On -x the
    // azimuth may be π or -π.
    let neg_x = cartesian_to_spherical(vec3f(-2.0, 0.0, 0.0));
    return vec4(
            spherical_matches(
                cartesian_to_spherical(vec3f(2.0, 0.0, 0.0)),
                2.0,
                0.5 * pi,
                0.0,
                arg_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(vec3f(0.0, 0.0, -2.0)),
                2.0,
                0.5 * pi,
                0.5 * pi,
                arg_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(vec3f(0.0, 0.0, 2.0)),
                2.0,
                0.5 * pi,
                -0.5 * pi,
                arg_tol,
            ),
            spherical_matches(vec3f(neg_x.x, neg_x.y, abs(neg_x.z)), 2.0, 0.5 * pi, pi, arg_tol),
        );
}

@expects(vec3<bool>(true))
fn test_cartesian_to_spherical_poles_and_origin() -> vec3<bool> {
    // On the y axis the azimuth is 0; at the origin every coordinate is 0.
    return vec3(
            spherical_matches(cartesian_to_spherical(vec3f(0.0, 3.0, 0.0)), 3.0, 0.0, 0.0, arg_tol),
            spherical_matches(cartesian_to_spherical(vec3f(0.0, -3.0, 0.0)), 3.0, pi, 0.0, arg_tol),
            all(cartesian_to_spherical(vec3f(0.0)) == vec3f(0.0)),
        );
}

@expects(vec2<bool>(true))
fn test_cartesian_to_spherical_off_axis() -> vec2<bool> {
    // Horizontal components of different sizes and signs, so swapping x and z
    // or mirroring the azimuth fails. Expected values are
    // (sqrt(x² + y² + z²), atan2(sqrt(x² + z²), y), atan2(-z, x)).
    return vec2(
            spherical_matches(
                cartesian_to_spherical(vec3f(1.0, 2.0, -3.0)),
                3.7416573867739413,
                1.0068536854342678,
                1.2490457723982544,
                arg_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(vec3f(-4.0, -1.0, 3.0)),
                5.0990195135927845,
                1.7681918866447774,
                -2.498091544796509,
                arg_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cartesian_to_spherical_near_poles() -> vec2<bool> {
    // A polar angle of about 1e-3 from either pole, where `acos(y / radius)`
    // would lose most of its digits.
    return vec2(
            spherical_matches(
                cartesian_to_spherical(vec3f(0.001, 1.0, 0.0)),
                1.000000499999875,
                0.0009999996666668668,
                0.0,
                near_axis_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(vec3f(0.0, -2.0, 0.001)),
                2.0000002499999843,
                3.14109265363146,
                -0.5 * pi,
                near_axis_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cartesian_to_spherical_extreme_magnitudes() -> vec2<bool> {
    // (2, -4, 1) scaled by 2^58 and 2^-58: the angles don't change, and the
    // radius is sqrt(21) times the scale.
    return vec2(
            spherical_matches(
                cartesian_to_spherical(
                    vec3f(576460752303423488.0, -1152921504606846976.0, 288230376151711744.0),
                ),
                1.3208375163008136e18,
                2.6318529747582864,
                -0.4636476090008061,
                arg_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(
                    vec3f(6.938893903907228e-18, -1.3877787807814457e-17, 3.469446951953614e-18),
                ),
                1.5899003276961254e-17,
                2.6318529747582864,
                -0.4636476090008061,
                arg_tol,
            ),
        );
}

@expects(vec2<bool>(true))
fn test_cartesian_to_spherical_largest_components() -> vec2<bool> {
    // Components at the 2^63 bound: the squares sum to 3 * 2^126, just below
    // the largest f32. (1, -1, 1) has polar atan2(sqrt(2), -1) and azimuth -π/4.
    let big = 9223372036854775808.0;
    return vec2(
            spherical_matches(
                cartesian_to_spherical(vec3f(big, -big, big)),
                1.5975348984942514e19,
                2.186276035465284,
                -0.25 * pi,
                arg_tol,
            ),
            spherical_matches(
                cartesian_to_spherical(vec3f(-big, big, -big)),
                1.5975348984942514e19,
                0.9553166181245093,
                0.75 * pi,
                arg_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cartesian_to_spherical_tiny_horizontal() -> vec4<bool> {
    // x and z of 2^-70 have squares below 2^-126, which may be flushed to
    // zero. The polar angle is then 0 or π as on the y axis, or else the exact
    // value for (1, ±1, 1), atan2(sqrt(2), ±1). The azimuth, from x and z
    // directly, stays -π/4.
    let tiny = 8.470329472543003e-22;
    let up = cartesian_to_spherical(vec3f(tiny, tiny, tiny));
    let down = cartesian_to_spherical(vec3f(tiny, -tiny, tiny));
    return vec4(
            approx_eq_abs_f32(up.y, 0.0, arg_tol)
            || approx_eq_abs_f32(up.y, 0.9553166181245093, arg_tol),
            approx_eq_abs_f32(down.y, pi, arg_tol)
            || approx_eq_abs_f32(down.y, 2.186276035465284, arg_tol),
            approx_eq_abs_f32(up.z, -0.25 * pi, arg_tol),
            approx_eq_abs_f32(down.z, -0.25 * pi, arg_tol),
        );
}

// `spherical_to_cartesian`.

@expects(vec4<bool>(true))
fn test_spherical_to_cartesian() -> vec4<bool> {
    // The tolerances scale with the radius. (2, π/3, 3π/4) is
    // (2 sin(π/3) cos(3π/4), 2 cos(π/3), -2 sin(π/3) sin(3π/4)).
    return vec4(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(2.0, 0.5 * pi, 0.5 * pi)),
                vec3f(0.0, 0.0, -2.0),
                2.0 * sph_tol,
            ),
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(3.0, 0.75 * pi, 0.0)),
                vec3f(2.1213203435596424, -2.1213203435596424, 0.0),
                3.0 * sph_tol,
            ),
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(2.0, pi / 3.0, 0.75 * pi)),
                vec3f(-1.224744871391589, 1.0, -1.2247448713915892),
                2.0 * sph_tol,
            ),
            approx_eq_abs_vec3f(
                spherical_to_cartesian(
                    vec3f(3.7416573867739413, 1.0068536854342678, 1.2490457723982544),
                ),
                vec3f(1.0, 2.0, -3.0),
                4.0 * sph_tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_spherical_to_cartesian_matches_rotation() -> vec3<bool> {
    // A point on the equator at azimuth `a` is +x rotated by `a` about +y.
    // `rotate_axis_angle` is within about 2^-9, so allow both errors.
    let up = vec3f(0.0, 1.0, 0.0);
    let x = vec3f(1.0, 0.0, 0.0);
    let tol = sph_tol + 0.002;
    return vec3(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(1.0, 0.5 * pi, 0.5)),
                rotate_axis_angle(x, up, 0.5),
                tol,
            ),
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(1.0, 0.5 * pi, 2.0)),
                rotate_axis_angle(x, up, 2.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                spherical_to_cartesian(vec3f(1.0, 0.5 * pi, -2.8)),
                rotate_axis_angle(x, up, -2.8),
                tol,
            ),
        );
}

@expects(true)
fn test_spherical_to_cartesian_negative_radius() -> bool {
    // A negative radius reflects the point through the origin.
    return approx_eq_abs_vec3f(
            spherical_to_cartesian(vec3f(-2.0, pi / 3.0, 0.75 * pi)),
            vec3f(1.224744871391589, -1.0, 1.2247448713915892),
            2.0 * sph_tol,
        );
}

// `cartesian_to_cylindrical`.

@expects(vec4<bool>(true))
fn test_cartesian_to_cylindrical() -> vec4<bool> {
    // Expected values are (sqrt(x² + z²), atan2(-z, x), y). The height must be
    // exact.
    let a = cartesian_to_cylindrical(vec3f(1.0, 2.0, -3.0));
    let b = cartesian_to_cylindrical(vec3f(-4.0, -1.0, 3.0));
    let c = cartesian_to_cylindrical(vec3f(0.0, 0.0, -2.0));
    return vec4(
            approx_eq_rel_f32(a.x, 3.1622776601683795, radius_tol)
            && approx_eq_abs_f32(a.y, 1.2490457723982544, arg_tol) && a.z == 2.0,
            approx_eq_rel_f32(b.x, 5.0, radius_tol)
            && approx_eq_abs_f32(b.y, -2.498091544796509, arg_tol) && b.z == -1.0,
            approx_eq_rel_f32(c.x, 2.0, radius_tol) && approx_eq_abs_f32(c.y, 0.5 * pi, arg_tol)
            && c.z == 0.0,
            all(cartesian_to_cylindrical(vec3f(0.0, 7.0, 0.0)) == vec3f(0.0, 0.0, 7.0)),
        );
}

@expects(true)
fn test_cartesian_to_cylindrical_seam() -> bool {
    // On -x the azimuth may be π or -π.
    let c = cartesian_to_cylindrical(vec3f(-2.0, 0.5, 0.0));
    return approx_eq_rel_f32(c.x, 2.0, radius_tol) && approx_eq_abs_f32(abs(c.y), pi, arg_tol)
        && c.z == 0.5;
}

@expects(vec2<bool>(true))
fn test_cartesian_to_cylindrical_extreme_magnitudes() -> vec2<bool> {
    // x and z at the 2^63 bound, and x and z of 2^-70, whose squares may be
    // flushed so the radius may be 0. The azimuth of (x, z) = (1, 1) is -π/4
    // either way, and the height is exact.
    let big = 9223372036854775808.0;
    let tiny = 8.470329472543003e-22;
    let a = cartesian_to_cylindrical(vec3f(big, -big, big));
    let b = cartesian_to_cylindrical(vec3f(tiny, 3.0, tiny));
    return vec2(
            approx_eq_rel_f32(a.x, 1.3043817825332783e19, radius_tol)
            && approx_eq_abs_f32(a.y, -0.25 * pi, arg_tol) && a.z == -big,
            approx_eq_abs_f32(b.y, -0.25 * pi, arg_tol) && b.z == 3.0,
        );
}

// `cylindrical_to_cartesian`.

@expects(vec4<bool>(true))
fn test_cylindrical_to_cartesian() -> vec4<bool> {
    // (3, -π/6, -1.5) is (3 cos(-π/6), -1.5, -3 sin(-π/6)). The height must be
    // exact.
    let a = cylindrical_to_cartesian(vec3f(3.0, -pi / 6.0, -1.5));
    let b = cylindrical_to_cartesian(vec3f(5.0, -2.498091544796509, -1.0));
    return vec4(
            approx_eq_abs_vec3f(a, vec3f(2.598076211353316, -1.5, 1.5), 3.0 * cyl_tol)
            && a.y == -1.5,
            approx_eq_abs_vec3f(b, vec3f(-4.0, -1.0, 3.0), 5.0 * cyl_tol) && b.y == -1.0,
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(vec3f(2.0, 0.5 * pi, 4.0)),
                vec3f(0.0, 4.0, -2.0),
                2.0 * cyl_tol,
            ),
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(vec3f(-2.0, 0.5 * pi, 4.0)),
                vec3f(0.0, 4.0, 2.0),
                2.0 * cyl_tol,
            ),
        );
}

// Round trips, one in each quadrant of the azimuth; `d` lies just beside the
// seam at π.

@expects(vec2<bool>(true))
fn test_round_trip_a() -> vec2<bool> {
    // An angle error of 2.5e-4 moves the point by that much per unit of
    // radius, on top of the trigonometric error; radii here are below 4.
    let p = vec3f(0.25, -0.5, 2.0);
    return vec2(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(cartesian_to_spherical(p)),
                p,
                4.0 * (sph_tol + 2.0 * arg_tol),
            ),
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(cartesian_to_cylindrical(p)),
                p,
                4.0 * (cyl_tol + arg_tol),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_round_trip_b() -> vec2<bool> {
    // An angle error of 2.5e-4 moves the point by that much per unit of
    // radius, on top of the trigonometric error; radii here are below 4.
    let p = vec3f(-1.5, 0.75, 0.5);
    return vec2(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(cartesian_to_spherical(p)),
                p,
                4.0 * (sph_tol + 2.0 * arg_tol),
            ),
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(cartesian_to_cylindrical(p)),
                p,
                4.0 * (cyl_tol + arg_tol),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_round_trip_c() -> vec2<bool> {
    // An angle error of 2.5e-4 moves the point by that much per unit of
    // radius, on top of the trigonometric error; radii here are below 4.
    let p = vec3f(3.0, 1.0, -0.125);
    return vec2(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(cartesian_to_spherical(p)),
                p,
                4.0 * (sph_tol + 2.0 * arg_tol),
            ),
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(cartesian_to_cylindrical(p)),
                p,
                4.0 * (cyl_tol + arg_tol),
            ),
        );
}

@expects(vec2<bool>(true))
fn test_round_trip_d() -> vec2<bool> {
    // An angle error of 2.5e-4 moves the point by that much per unit of
    // radius, on top of the trigonometric error; radii here are below 4.
    let p = vec3f(-0.5, -2.0, -0.01);
    return vec2(
            approx_eq_abs_vec3f(
                spherical_to_cartesian(cartesian_to_spherical(p)),
                p,
                4.0 * (sph_tol + 2.0 * arg_tol),
            ),
            approx_eq_abs_vec3f(
                cylindrical_to_cartesian(cartesian_to_cylindrical(p)),
                p,
                4.0 * (cyl_tol + arg_tol),
            ),
        );
}
