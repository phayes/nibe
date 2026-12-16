// Generated from src/shaders/geom/sphere_merge.test.wesl.j2. Do not edit.
import nibe_gpu::geom::sphere::sphere_merge;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_f32,
    approx_eq_abs_vec4f,
    approx_eq_rel_vec4f
};

// Allow a few rounding steps for scaling, length and interpolation.
// The centres are 14 apart along (2, -3, 6). The outer endpoints are
// 20 apart and their midpoint is 7 + 1 units from the first centre.
@expects(vec2<bool>(true))
fn test_oblique_pair() -> vec2<bool> {
    let a = vec3f(1.0, 2.0, -3.0);
    let b = vec3f(5.0, -4.0, 9.0);
    let expected = vec4f(23.0 / 7.0, -10.0 / 7.0, 27.0 / 7.0, 10.0);
    return vec2(
            approx_eq_rel_vec4f(sphere_merge(a, 2.0, b, 4.0), expected, 2e-6),
            approx_eq_rel_vec4f(sphere_merge(b, 4.0, a, 2.0), expected, 2e-6),
        );
}

@expects(vec4f(1.0, -2.0, 3.0, 8.0))
fn test_contained() -> vec4f {
    return sphere_merge(vec3f(1.0, -2.0, 3.0), 8.0, vec3f(2.0, -1.0, 4.0), 4.0);
}

@expects(vec4f(2.0, 2.0, 2.0, 5.0))
fn test_coincident_centres() -> vec4f {
    return sphere_merge(vec3f(2.0), 2.0, vec3f(2.0), 5.0);
}

@expects(vec4f(-3.0, -3.0, -3.0, 0.0))
fn test_same_point() -> vec4f {
    return sphere_merge(vec3f(-3.0), 0.0, vec3f(-3.0), 0.0);
}

// The intervals on x are [-3, 3] and [1, 3].
// Allow four ulps at distance two for length rounding and the resulting shift.
@expects(true)
fn test_internal_tangency() -> bool {
    let result = sphere_merge(vec3f(2.0, 0.0, 0.0), 1.0, vec3f(0.0), 3.0);
    return approx_eq_abs_vec4f(result, vec4f(0.0, 0.0, 0.0, 3.0), 9.5367431640625e-7);
}

// The intervals on x are [-3, 3] and [3, 5]. Allow four ulps at
// distance four for length rounding in the centre and radius.
@expects(true)
fn test_external_tangency() -> bool {
    let result = sphere_merge(vec3f(0.0), 3.0, vec3f(4.0, 0.0, 0.0), 1.0);
    return all(result.yz == vec2f(0.0))
        && approx_eq_abs_vec4f(result, vec4f(1.0, 0.0, 0.0, 4.0), 1.9073486328125e-6);
}

// The point extends the interval [-8, 8] by two units.
@expects(vec2<bool>(true))
fn test_point_outside() -> vec2<bool> {
    let point = vec3f(0.0, -10.0, 0.0);
    let expected = vec4f(0.0, -1.0, 0.0, 9.0);
    return vec2(
            approx_eq_rel_vec4f(sphere_merge(vec3f(0.0), 8.0, point, 0.0), expected, 2e-6),
            approx_eq_rel_vec4f(sphere_merge(point, 0.0, vec3f(0.0), 8.0), expected, 2e-6),
        );
}

// A protrusion of 2^-18 moves the centre by 2^-19. Four ulps at
// distance two allow for length rounding but reject a missed shift.
@expects(vec2<bool>(true))
fn test_just_outside_internal_tangency() -> vec2<bool> {
    let b = vec3f(2.000003814697265625, 0.0, 0.0);
    let expected = vec4f(1.9073486328125e-6, 0.0, 0.0, 3.0000019073486328125);
    let tolerance = 9.5367431640625e-7;
    return vec2(
            approx_eq_abs_vec4f(sphere_merge(vec3f(0.0), 3.0, b, 1.0), expected, tolerance),
            approx_eq_abs_vec4f(sphere_merge(b, 1.0, vec3f(0.0), 3.0), expected, tolerance),
        );
}

// At 2^24 the midpoint rounds to an endpoint. Both endpoints require
// radius two about either representable centre. Allow four ulps for length.
@expects(true)
fn test_adjacent_points() -> bool {
    let result = sphere_merge(vec3f(16777216.0, 0.0, 0.0), 0.0, vec3f(16777218.0, 0.0, 0.0), 0.0);
    return (result.x == 16777216.0 || result.x == 16777218.0) && all(result.yz == vec2f(0.0))
        && approx_eq_abs_f32(result.w, 2.0, 9.5367431640625e-7);
}

// Squaring the separation overflows. The radii shift the midpoint by
// one unit even though their contribution to the radius rounds away.
@expects(true)
fn test_opposite_large_centres() -> bool {
    let x = 2.1267647932558654e37; // 2^124
    let result = sphere_merge(vec3f(-x, 0.0, 0.0), 1.0, vec3f(x, 0.0, 0.0), 3.0);
    return approx_eq_rel_vec4f(vec4f(result.xyz, result.w / x), vec4f(1.0, 0.0, 0.0, 1.0), 2e-6);
}

@expects(true)
fn test_close_points() -> bool {
    let d = 8.673617379884035e-19; // 2^-60
    let result = sphere_merge(vec3f(0.0), 0.0, vec3f(0.0, 0.0, d), 0.0);
    return approx_eq_rel_vec4f(result / d, vec4f(0.0, 0.0, 0.5, 0.5), 2e-6);
}

// The intervals [-5, 5] and [2, 8] overlap without containment.
@expects(true)
fn test_partial_overlap() -> bool {
    let result = sphere_merge(vec3f(0.0), 5.0, vec3f(5.0, 0.0, 0.0), 3.0);
    return approx_eq_rel_vec4f(result, vec4f(1.5, 0.0, 0.0, 6.5), 2e-6);
}

// Equal radii leave the centre halfway between the inputs even when
// adding the centre separation to either radius rounds away.
@expects(vec4f(1.0, 2.0, 3.0, 1.152921504606847e18))
fn test_large_equal_radii() -> vec4f {
    let r = 1.152921504606847e18; // 2^60
    return sphere_merge(vec3f(0.0), r, vec3f(2.0, 4.0, 6.0), r);
}

// The midpoint moves a quarter of the way to b. Its y component is
// 2^-42 even though the unit direction's y component rounds to zero.
@expects(true)
fn test_mixed_scale_shift() -> bool {
    let x = 2.1267647932558654e37; // 2^124
    let y = 9.094947017729282e-13; // 2^-40
    let b = vec3f(x, y, 0.0);
    let result = sphere_merge(-b, 0.0, b, 0.5 * x);
    let scaled = result / vec4f(x, y, 1.0, x);
    return approx_eq_rel_vec4f(scaled, vec4f(0.25, 0.25, 0.0, 1.25), 2e-6);
}

// The centre is the origin. Each input adds its radius to the distance
// from the origin to a corner of the cube.
@expects(true)
fn test_largest_diagonal() -> bool {
    let x = 2.1267647932558654e37; // 2^124
    let result = sphere_merge(vec3f(-x), x, vec3f(x), x);
    let expected = vec4f(0.0, 0.0, 0.0, 1.0 + sqrt(3.0));
    return approx_eq_rel_vec4f(result / x, expected, 2e-6);
}

// The outer endpoints are eight units apart. Their midpoint lies
// three units along the (3, 4, 0) direction from the origin.
@expects(vec2<bool>(true))
fn test_small_radius_difference() -> vec2<bool> {
    let b = vec3f(3.0, 4.0, 0.0);
    let expected = vec4f(1.8, 2.4, 0.0, 4.0);
    return vec2(
            approx_eq_rel_vec4f(sphere_merge(vec3f(0.0), 1.0, b, 2.0), expected, 2e-6),
            approx_eq_rel_vec4f(sphere_merge(b, 2.0, vec3f(0.0), 1.0), expected, 2e-6),
        );
}

// Dividing the shift by the separation first would give 2^-128,
// which may flush to zero. The shift itself is one eighth.
@expects(true)
fn test_small_shift_at_large_separation() -> bool {
    let x = 2.1267647932558654e37; // 2^124
    let result = sphere_merge(vec3f(-x, 0.0, 0.0), 1.0, vec3f(x, 0.0, 0.0), 1.25);
    return approx_eq_rel_vec4f(vec4f(result.xyz, result.w / x), vec4f(0.125, 0.0, 0.0, 1.0), 2e-6);
}
