// Generated from src/shaders/geom/sphere.test.wesl.j2. Do not edit.
// Checks the sphere functions with integer and floating-point coordinates,
// box overlap, bounding boxes, and ray intersections against results
// calculated by hand.

import nibe_gpu::geom::sphere::{
    sphere_bounds_vec3f,
    sphere_contains_point_vec3f,
    sphere_overlaps_box_vec3f,
    spheres_overlap_vec3f
};
import nibe_gpu::geom::box::{Box_vec3f, box_empty_vec3f};

import nibe_gpu::geom::sphere::{
    sphere_bounds_vec3i,
    sphere_contains_point_vec3i,
    sphere_overlaps_box_vec3i,
    spheres_overlap_vec3i
};
import nibe_gpu::geom::box::{Box_vec3i, box_empty_vec3i};

import nibe_gpu::geom::sphere::{
    sphere_point_side_vec3i,
    sphere_ray_interval_vec3f,
    spheres_gap_sign_vec3i
};
import nibe_gpu::hash::integer::hash_combine_xor_u32;
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

// Centres `(0, 0, 0)` and `(2, 3, 6)` are exactly 7 apart. Radius sums of 8,
// 7, and 6 overlap, touch, and leave a gap, in both argument orders.
@expects(vec3<bool>(true))
fn test_spheres_gap_sign_vec3i_2_3_6_7() -> vec3<bool> {
    let a = vec3i(0i);
    let b = vec3i(2i, 3i, 6i);
    return vec3(
            spheres_gap_sign_vec3i(a, 3u, b, 5u) == -1i
            && spheres_gap_sign_vec3i(b, 5u, a, 3u) == -1i,
            spheres_gap_sign_vec3i(a, 3u, b, 4u) == 0i
            && spheres_gap_sign_vec3i(b, 4u, a, 3u) == 0i,
            spheres_gap_sign_vec3i(a, 3u, b, 3u) == 1i
            && spheres_gap_sign_vec3i(b, 3u, a, 3u) == 1i,
        );
}

// Opposite corners of the `i32` range are about 7439101571.6 apart, with a
// squared distance of 55340232195358851075, which needs 66 bits. Radius sums
// of 7439101571 and 7439101572 leave a gap and overlap.
@expects(vec2i(1i, -1i))
fn test_spheres_gap_sign_vec3i_opposite_corners() -> vec2i {
    let low = vec3i(-2147483647i - 1i);
    let high = vec3i(2147483647i);
    return vec2i(
            spheres_gap_sign_vec3i(low, 0xffffffffu, high, 3144134276u),
            spheres_gap_sign_vec3i(low, 0xffffffffu, high, 3144134277u),
        );
}

// With radius 7, offsets `(2, 3, 6)`, `(2, 3, 5)` and `(2, 3, 7)` from the
// centre are on the edge, inside, and outside. The edge is not contained.
@expects(vec4i(0i, -1i, 1i, 0i))
fn test_sphere_point_side_vec3i() -> vec4i {
    let centre = vec3i(1i, -2i, 3i);
    return vec4i(
            sphere_point_side_vec3i(centre, 7u, centre + vec3i(2i, 3i, 6i)),
            sphere_point_side_vec3i(centre, 7u, centre + vec3i(2i, 3i, 5i)),
            sphere_point_side_vec3i(centre, 7u, centre + vec3i(2i, 3i, 7i)),
            select(0i, 1i, sphere_contains_point_vec3i(centre, 7u, centre + vec3i(2i, 3i, 6i))),
        );
}

// Swapping the spheres or moving both by the same offset keeps the gap sign.
@expects(vec2<bool>(true))
fn test_spheres_gap_sign_vec3i_properties(lane: u32) -> vec2<bool> {
    let a = bitcast<vec3i>(
            vec3u(
                hash_combine_xor_u32(1u, lane),
                hash_combine_xor_u32(2u, lane),
                hash_combine_xor_u32(3u, lane),
            ),
        ) >> vec3u(2u);
    let b = bitcast<vec3i>(
            vec3u(
                hash_combine_xor_u32(4u, lane),
                hash_combine_xor_u32(5u, lane),
                hash_combine_xor_u32(6u, lane),
            ),
        ) >> vec3u(2u);
    let shift = bitcast<vec3i>(
            vec3u(
                hash_combine_xor_u32(7u, lane),
                hash_combine_xor_u32(8u, lane),
                hash_combine_xor_u32(9u, lane),
            ),
        ) >> vec3u(2u);
    let radius_a = hash_combine_xor_u32(10u, lane) >> 2u;
    let radius_b = hash_combine_xor_u32(11u, lane) >> 2u;
    let gap = spheres_gap_sign_vec3i(a, radius_a, b, radius_b);
    return vec2(
            spheres_gap_sign_vec3i(b, radius_b, a, radius_a) == gap,
            spheres_gap_sign_vec3i(a + shift, radius_a, b + shift, radius_b) == gap,
        );
}

// Centres 5 apart, along `(3, 4, 0)`: radius sums of 5, 6, and 4 touch,
// overlap, and leave a gap. Touching is not overlap.
@expects(vec3<bool>(false, true, false))
fn test_spheres_overlap_vec3f() -> vec3<bool> {
    let a = vec3f(1.0, -1.0, 2.0);
    let b = vec3f(4.0, 3.0, 2.0);
    return vec3(
            spheres_overlap_vec3f(a, 2.0, b, 3.0),
            spheres_overlap_vec3f(b, 3.0, a, 3.0),
            spheres_overlap_vec3f(a, 2.0, b, 2.0),
        );
}

// With radius 5, offset `(3, 4, 0)` is on the edge and `(3, 3, 0)` is inside.
// A radius of 0 contains no point.
@expects(vec3<bool>(false, true, false))
fn test_sphere_contains_point_vec3f() -> vec3<bool> {
    let centre = vec3f(-2.0, 1.0, 3.0);
    return vec3(
            sphere_contains_point_vec3f(centre, 5.0, centre + vec3f(3.0, 4.0, 0.0)),
            sphere_contains_point_vec3f(centre, 5.0, centre + vec3f(3.0, 3.0, 0.0)),
            sphere_contains_point_vec3f(centre, 0.0, centre),
        );
}

// A box from 0 to 4 on every axis. Its nearest point to the centre
// `(7, 8, 2)` is `(4, 4, 2)`, 5 away: radius 5 only touches the box and
// radius 6 overlaps it. A centre inside the box overlaps with every positive
// radius. Radius 0 gives no overlap. A box that is empty because it is inverted
// on one axis overlaps nothing, even with the centre between its bounds and
// within reach of both.
@expects(vec4<bool>(false, true, true, false))
fn test_sphere_overlaps_box_vec3f() -> vec4<bool> {
    let box = Box_vec3f(vec3f(0.0), vec3f(4.0));
    let outside = vec3f(7.0, 8.0, 2.0);
    let inside = vec3f(2.0);
    let inverted = Box_vec3f(vec3f(6.0, 0.0, 0.0), vec3f(2.0, 4.0, 4.0));
    return vec4(
            sphere_overlaps_box_vec3f(outside, 5.0, box),
            sphere_overlaps_box_vec3f(outside, 6.0, box),
            sphere_overlaps_box_vec3f(inside, 1.0, box)
            && !sphere_overlaps_box_vec3f(inside, 0.0, box),
            sphere_overlaps_box_vec3f(vec3f(4.0, 2.0, 2.0), 3.0, inverted)
            || sphere_overlaps_box_vec3f(inside, 1000.0, box_empty_vec3f()),
        );
}

// The box spans `radius` either side of the centre on every axis; radius 0
// gives the single-point box at the centre.
@expects(vec4<bool>(true))
fn test_sphere_bounds_vec3f() -> vec4<bool> {
    let centre = vec3f(5.0, -5.0, 0.0);
    let box = sphere_bounds_vec3f(centre, 3.0);
    let point = sphere_bounds_vec3f(centre, 0.0);
    return vec4(
            all(box.low == vec3f(2.0, -8.0, -3.0)),
            all(box.high == vec3f(8.0, -2.0, 3.0)),
            all(point.low == centre),
            all(point.high == centre),
        );
}

// Centres 5 apart, along `(3, 4, 0)`: radius sums of 5, 6, and 4 touch,
// overlap, and leave a gap. Touching is not overlap.
@expects(vec3<bool>(false, true, false))
fn test_spheres_overlap_vec3i() -> vec3<bool> {
    let a = vec3i(1i, -1i, 2i);
    let b = vec3i(4i, 3i, 2i);
    return vec3(
            spheres_overlap_vec3i(a, 2u, b, 3u),
            spheres_overlap_vec3i(b, 3u, a, 3u),
            spheres_overlap_vec3i(a, 2u, b, 2u),
        );
}

// With radius 5, offset `(3, 4, 0)` is on the edge and `(3, 3, 0)` is inside.
// A radius of 0 contains no point.
@expects(vec3<bool>(false, true, false))
fn test_sphere_contains_point_vec3i() -> vec3<bool> {
    let centre = vec3i(-2i, 1i, 3i);
    return vec3(
            sphere_contains_point_vec3i(centre, 5u, centre + vec3i(3i, 4i, 0i)),
            sphere_contains_point_vec3i(centre, 5u, centre + vec3i(3i, 3i, 0i)),
            sphere_contains_point_vec3i(centre, 0u, centre),
        );
}

// A box from 0 to 4 on every axis. Its nearest point to the centre
// `(7, 8, 2)` is `(4, 4, 2)`, 5 away: radius 5 only touches the box and
// radius 6 overlaps it. A centre inside the box overlaps with every positive
// radius. Radius 0 gives no overlap. A box that is empty because it is inverted
// on one axis overlaps nothing, even with the centre between its bounds and
// within reach of both.
@expects(vec4<bool>(false, true, true, false))
fn test_sphere_overlaps_box_vec3i() -> vec4<bool> {
    let box = Box_vec3i(vec3i(0i), vec3i(4i));
    let outside = vec3i(7i, 8i, 2i);
    let inside = vec3i(2i);
    let inverted = Box_vec3i(vec3i(6i, 0i, 0i), vec3i(2i, 4i, 4i));
    return vec4(
            sphere_overlaps_box_vec3i(outside, 5u, box),
            sphere_overlaps_box_vec3i(outside, 6u, box),
            sphere_overlaps_box_vec3i(inside, 1u, box)
            && !sphere_overlaps_box_vec3i(inside, 0u, box),
            sphere_overlaps_box_vec3i(vec3i(4i, 2i, 2i), 3u, inverted)
            || sphere_overlaps_box_vec3i(inside, 1000u, box_empty_vec3i()),
        );
}

// The box spans `radius` either side of the centre on every axis; radius 0
// gives the single-point box at the centre.
@expects(vec4<bool>(true))
fn test_sphere_bounds_vec3i() -> vec4<bool> {
    let centre = vec3i(5i, -5i, 0i);
    let box = sphere_bounds_vec3i(centre, 3u);
    let point = sphere_bounds_vec3i(centre, 0u);
    return vec4(
            all(box.low == vec3i(2i, -8i, -3i)),
            all(box.high == vec3i(8i, -2i, 3i)),
            all(point.low == centre),
            all(point.high == centre),
        );
}

// Bounding box coordinates outside the `i32` range stop at its limits.
// Checks the lower and upper limits separately.
@expects(vec2<bool>(true))
fn test_sphere_bounds_vec3i_clamps_to_range() -> vec2<bool> {
    let all_range = sphere_bounds_vec3i(vec3i(2147483646i, -2147483647i, 0i), 0xffffffffu);
    return vec2(
            all(all_range.low == vec3i(-2147483647i - 1i)),
            all(all_range.high == vec3i(2147483647i)),
        );
}

// Rays against the sphere at `(1, 2, 3)` with radius 5. Rows give a test name,
// origin, direction, t_min, t_max, and the expected interval; misses return
// `(1, 0)`. Intervals come from a square root and divisions, so they are
// compared with a relative tolerance of 1e-6.

@expects(true)
fn test_sphere_ray_interval_vec3f_through_centre() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(5.0, 15.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_off_centre_chord() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 5.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(6.0, 14.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_scaled_direction() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 5.0, 3.0),
            vec3f(4.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.5, 3.5), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_along_z() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 5.0, 3.0),
            vec3f(0.0, 0.0, 1024.0),
            -100.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_diagonal_from_inside() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(1.0, 2.0, 3.0),
            vec3f(0.0, 3.0, 4.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(0.0, 1.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_inside_negative_t_min() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(1.0, 2.0, 3.0),
            vec3f(0.0, 3.0, 4.0),
            -100.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(-1.0, 1.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_clipped_by_t_max() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            8.0,
        );
    return approx_eq_vec2f(span, vec2f(5.0, 8.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_zero_direction_inside() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(2.0, 2.0, 3.0),
            vec3f(0.0),
            -1.0,
            4.0,
        );
    return approx_eq_vec2f(span, vec2f(-1.0, 4.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_zero_direction_outside() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(9.0, 2.0, 3.0),
            vec3f(0.0),
            -1.0,
            4.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_origin_on_edge_heading_in() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(6.0, 2.0, 3.0),
            vec3f(-1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(0.0, 10.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_origin_on_edge_heading_out() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(6.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            -100.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(-10.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_origin_on_edge_tangent() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(6.0, 2.0, 3.0),
            vec3f(0.0, 1.0, 0.0),
            -1.0,
            1.0,
        );
    return approx_eq_vec2f(span, vec2f(0.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_beside() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 8.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_behind_origin() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(9.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_before_t_min() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(-9.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            16.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

@expects(true)
fn test_sphere_ray_interval_vec3f_miss_inverted_t_range() -> bool {
    let span = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            5.0,
            vec3f(1.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            1.0,
            0.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 0.0, 1e-6);
}

// Large and small magnitudes: a sphere of radius 2^39 centred 2^40 along x,
// hit from the origin with a direction of length 2^-50 and of length 2^50.
// Solving the quadratic without normalizing the direction would overflow
// `f32`.
@expects(vec2<bool>(true))
fn test_sphere_ray_interval_vec3f_extreme_scales() -> vec2<bool> {
    let centre = vec3f(1099511627776.0, 0.0, 0.0);
    let radius = 549755813888.0;
    let small = sphere_ray_interval_vec3f(
            centre,
            radius,
            vec3f(0.0),
            vec3f(8.881784197001252e-16, 0.0, 0.0),
            0.0,
            1e38,
        );
    let large = sphere_ray_interval_vec3f(
            centre,
            radius,
            vec3f(0.0),
            vec3f(1125899906842624.0, 0.0, 0.0),
            0.0,
            1.0,
        );
    return vec2(
            approx_eq_vec2f(small, vec2f(6.1897001964269e26, 1.8569100589280700e27), 0.0, 1e-6),
            approx_eq_vec2f(large, vec2f(0.00048828125, 0.00146484375), 0.0, 1e-6),
        );
}

// Checks where a ray from far away enters and leaves the shape through its
// centre. The radius is 4096, about 2^-12 of the distance to the centre,
// safely above the documented accuracy limit. The ray starts 7 * 2^21
// away and travels along `(2, 3, 6)`. It enters and leaves at ray parameter
// `t = 2^21 ± 4096 / 7`.
@expects(true)
fn test_sphere_ray_interval_vec3f_distant_origin() -> bool {
    let deep = sphere_ray_interval_vec3f(
            vec3f(0.0),
            4096.0,
            vec3f(-4194304.0, -6291456.0, -12582912.0),
            vec3f(2.0, 3.0, 6.0),
            0.0,
            1e7,
        );
    return approx_eq_vec2f(deep, vec2f(2096566.857142857, 2097737.142857143), 0.0, 1e-6);
}

// A sphere of radius 0 is hit only by a ray through its centre, at a single
// `t`. A ray one unit to the side misses.
@expects(vec2<bool>(true))
fn test_sphere_ray_interval_vec3f_zero_radius() -> vec2<bool> {
    let through = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            0.0,
            vec3f(-9.0, 2.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    let beside = sphere_ray_interval_vec3f(
            vec3f(1.0, 2.0, 3.0),
            0.0,
            vec3f(-9.0, 3.0, 3.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return vec2(approx_eq_vec2f(through, vec2f(10.0), 0.0, 1e-6), all(beside == vec2f(1.0, 0.0)));
}
