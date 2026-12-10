// Generated from src/shaders/geom/circle_shapes.test.wesl.j2. Do not edit.
// Checks the circle functions with floating-point coordinates, box overlap,
// bounding boxes, and ray intersections against results calculated by hand.
// `circle.test` covers 2D integer edge cases in more detail.
// `sphere.test` covers the corresponding functions for 3D spheres.

import nibe_gpu::geom::circle::{
    circle_bounds_vec2f,
    circle_contains_point_vec2f,
    circle_overlaps_box_vec2f,
    circles_overlap_vec2f
};
import nibe_gpu::geom::box::{Box_vec2f, box_empty_vec2f};

import nibe_gpu::geom::circle::{
    circle_bounds_vec2i,
    circle_contains_point_vec2i,
    circle_overlaps_box_vec2i,
    circles_overlap_vec2i
};
import nibe_gpu::geom::box::{Box_vec2i, box_empty_vec2i};

import nibe_gpu::geom::circle::circle_ray_interval_vec2f;
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

// Centres 5 apart, along `(3, 4)`: radius sums of 5, 6, and 4 touch, overlap,
// and leave a gap. Touching is not overlap.
@expects(vec3<bool>(false, true, false))
fn test_circles_overlap_vec2f() -> vec3<bool> {
    let a = vec2f(1.0, -1.0);
    let b = vec2f(4.0, 3.0);
    return vec3(
            circles_overlap_vec2f(a, 2.0, b, 3.0),
            circles_overlap_vec2f(b, 3.0, a, 3.0),
            circles_overlap_vec2f(a, 2.0, b, 2.0),
        );
}

// With radius 5, offset `(3, 4)` is on the edge and `(3, 3)` is inside. A
// radius of 0 contains no point.
@expects(vec3<bool>(false, true, false))
fn test_circle_contains_point_vec2f() -> vec3<bool> {
    let centre = vec2f(-2.0, 1.0);
    return vec3(
            circle_contains_point_vec2f(centre, 5.0, centre + vec2f(3.0, 4.0)),
            circle_contains_point_vec2f(centre, 5.0, centre + vec2f(3.0, 3.0)),
            circle_contains_point_vec2f(centre, 0.0, centre),
        );
}

// A box from 0 to 4 on every axis. Its nearest point to the centre `(7, 8)`
// is `(4, 4)`, 5 away: radius 5 only touches the box and radius 6 overlaps
// it. A centre inside the box overlaps with every positive radius. Radius 0
// gives no overlap. A box that is empty because it is inverted on one axis
// overlaps
// nothing, even with the centre between its bounds and within reach of both.
@expects(vec4<bool>(false, true, true, false))
fn test_circle_overlaps_box_vec2f() -> vec4<bool> {
    let box = Box_vec2f(vec2f(0.0), vec2f(4.0));
    let outside = vec2f(7.0, 8.0);
    let inside = vec2f(2.0);
    let inverted = Box_vec2f(vec2f(6.0, 0.0), vec2f(2.0, 4.0));
    return vec4(
            circle_overlaps_box_vec2f(outside, 5.0, box),
            circle_overlaps_box_vec2f(outside, 6.0, box),
            circle_overlaps_box_vec2f(inside, 1.0, box)
            && !circle_overlaps_box_vec2f(inside, 0.0, box),
            circle_overlaps_box_vec2f(vec2f(4.0, 2.0), 3.0, inverted)
            || circle_overlaps_box_vec2f(inside, 1000.0, box_empty_vec2f()),
        );
}

// The box spans `radius` either side of the centre on every axis; radius 0
// gives the single-point box at the centre.
@expects(vec4<bool>(true))
fn test_circle_bounds_vec2f() -> vec4<bool> {
    let centre = vec2f(5.0, -5.0);
    let box = circle_bounds_vec2f(centre, 3.0);
    let point = circle_bounds_vec2f(centre, 0.0);
    return vec4(
            all(box.low == vec2f(2.0, -8.0)),
            all(box.high == vec2f(8.0, -2.0)),
            all(point.low == centre),
            all(point.high == centre),
        );
}

// Centres 5 apart, along `(3, 4)`: radius sums of 5, 6, and 4 touch, overlap,
// and leave a gap. Touching is not overlap.
@expects(vec3<bool>(false, true, false))
fn test_circles_overlap_vec2i() -> vec3<bool> {
    let a = vec2i(1i, -1i);
    let b = vec2i(4i, 3i);
    return vec3(
            circles_overlap_vec2i(a, 2u, b, 3u),
            circles_overlap_vec2i(b, 3u, a, 3u),
            circles_overlap_vec2i(a, 2u, b, 2u),
        );
}

// With radius 5, offset `(3, 4)` is on the edge and `(3, 3)` is inside. A
// radius of 0 contains no point.
@expects(vec3<bool>(false, true, false))
fn test_circle_contains_point_vec2i() -> vec3<bool> {
    let centre = vec2i(-2i, 1i);
    return vec3(
            circle_contains_point_vec2i(centre, 5u, centre + vec2i(3i, 4i)),
            circle_contains_point_vec2i(centre, 5u, centre + vec2i(3i, 3i)),
            circle_contains_point_vec2i(centre, 0u, centre),
        );
}

// A box from 0 to 4 on every axis. Its nearest point to the centre `(7, 8)`
// is `(4, 4)`, 5 away: radius 5 only touches the box and radius 6 overlaps
// it. A centre inside the box overlaps with every positive radius. Radius 0
// gives no overlap. A box that is empty because it is inverted on one axis
// overlaps
// nothing, even with the centre between its bounds and within reach of both.
@expects(vec4<bool>(false, true, true, false))
fn test_circle_overlaps_box_vec2i() -> vec4<bool> {
    let box = Box_vec2i(vec2i(0i), vec2i(4i));
    let outside = vec2i(7i, 8i);
    let inside = vec2i(2i);
    let inverted = Box_vec2i(vec2i(6i, 0i), vec2i(2i, 4i));
    return vec4(
            circle_overlaps_box_vec2i(outside, 5u, box),
            circle_overlaps_box_vec2i(outside, 6u, box),
            circle_overlaps_box_vec2i(inside, 1u, box)
            && !circle_overlaps_box_vec2i(inside, 0u, box),
            circle_overlaps_box_vec2i(vec2i(4i, 2i), 3u, inverted)
            || circle_overlaps_box_vec2i(inside, 1000u, box_empty_vec2i()),
        );
}

// The box spans `radius` either side of the centre on every axis; radius 0
// gives the single-point box at the centre.
@expects(vec4<bool>(true))
fn test_circle_bounds_vec2i() -> vec4<bool> {
    let centre = vec2i(5i, -5i);
    let box = circle_bounds_vec2i(centre, 3u);
    let point = circle_bounds_vec2i(centre, 0u);
    return vec4(
            all(box.low == vec2i(2i, -8i)),
            all(box.high == vec2i(8i, -2i)),
            all(point.low == centre),
            all(point.high == centre),
        );
}

// Exact at the ends of the `i32` range: a radius of 2^32 - 1 from the
// smallest `x` only touches a single-point box at the largest `x`, and
// overlaps one a unit closer.
@expects(vec2<bool>(false, true))
fn test_circle_overlaps_box_vec2i_range_extremes() -> vec2<bool> {
    let centre = vec2i(-2147483647i - 1i, 0i);
    let far = vec2i(2147483647i, 0i);
    let closer = vec2i(2147483646i, 0i);
    return vec2(
            circle_overlaps_box_vec2i(centre, 0xffffffffu, Box_vec2i(far, far)),
            circle_overlaps_box_vec2i(centre, 0xffffffffu, Box_vec2i(closer, closer)),
        );
}

// Bounding box coordinates outside the `i32` range stop at its limits.
// Here, only the upper limit is reached.
@expects(vec2<bool>(true))
fn test_circle_bounds_vec2i_clamps_to_range() -> vec2<bool> {
    let near_top = circle_bounds_vec2i(vec2i(2147483645i, -7i), 5u);
    return vec2(
            all(near_top.low == vec2i(2147483640i, -12i)),
            all(near_top.high == vec2i(2147483647i, -2i)),
        );
}

// Checks where a ray from far away enters and leaves the shape through its
// centre. The radius is 4096, about 2^-12 of the distance to the centre,
// safely above the documented accuracy limit. The ray starts 5 * 2^22
// away and travels along `(3, 4)`. It enters and leaves at ray parameter
// `t = 2^22 ± 4096 / 5`.
@expects(true)
fn test_circle_ray_interval_vec2f_distant_origin() -> bool {
    let flat = circle_ray_interval_vec2f(
            vec2f(0.0),
            4096.0,
            vec2f(-12582912.0, -16777216.0),
            vec2f(3.0, 4.0),
            0.0,
            1e7,
        );
    return approx_eq_vec2f(flat, vec2f(4193484.8, 4195123.2), 0.0, 1e-6);
}

// A circle at `(1, 2)` with radius 5, crossed along a chord 3 from the
// centre, and missed by a ray beside it.
@expects(vec2<bool>(true))
fn test_circle_ray_interval_vec2f() -> vec2<bool> {
    let chord = circle_ray_interval_vec2f(
            vec2f(1.0, 2.0),
            5.0,
            vec2f(-9.0, 5.0),
            vec2f(2.0, 0.0),
            0.0,
            100.0,
        );
    let miss = circle_ray_interval_vec2f(
            vec2f(1.0, 2.0),
            5.0,
            vec2f(-9.0, 8.0),
            vec2f(1.0, 0.0),
            0.0,
            100.0,
        );
    return vec2(approx_eq_vec2f(chord, vec2f(3.0, 7.0), 0.0, 1e-6), all(miss == vec2f(1.0, 0.0)));
}
