// Generated from src/shaders/geom/box.test.wesl.j2. Do not edit.
import nibe_gpu::geom::box::Box_vec2f;

import nibe_gpu::geom::box::box_empty_vec2f;

import nibe_gpu::geom::box::box_from_point_vec2f;

import nibe_gpu::geom::box::box_expand_vec2f;

import nibe_gpu::geom::box::box_union_vec2f;

import nibe_gpu::geom::box::box_is_empty_vec2f;

import nibe_gpu::geom::box::box_contains_point_vec2f;

import nibe_gpu::geom::box::box_overlaps_vec2f;

import nibe_gpu::geom::box::box_distance_squared_vec2f;

import nibe_gpu::geom::box::box_ray_interval_vec2f;

import nibe_gpu::geom::box::Box_vec3f;

import nibe_gpu::geom::box::box_empty_vec3f;

import nibe_gpu::geom::box::box_from_point_vec3f;

import nibe_gpu::geom::box::box_expand_vec3f;

import nibe_gpu::geom::box::box_union_vec3f;

import nibe_gpu::geom::box::box_is_empty_vec3f;

import nibe_gpu::geom::box::box_contains_point_vec3f;

import nibe_gpu::geom::box::box_overlaps_vec3f;

import nibe_gpu::geom::box::box_distance_squared_vec3f;

import nibe_gpu::geom::box::box_ray_interval_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_vec2f;

// Every expected value is a literal computed by hand. Box arithmetic uses
// small integers, so it is exact under any evaluation order. Ray intervals
// come from a division, which WGSL only promises to 2.5 ULP, so they are
// compared with a tolerance of 1e-6, a few ULP at these magnitudes; misses
// return the fixed pair (1, 0), which that tolerance can't mistake for any
// hit interval in these tests.

// 3D box from (1, 2, 3) to (5, 6, 7).
fn box_3d() -> Box_vec3f {
    return Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 6.0, 7.0));
}

// 2D box from (1, 2) to (5, 6).
fn box_2d() -> Box_vec2f {
    return Box_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 6.0));
}

@expects(vec4<bool>(true))
fn test_box_empty_vec3f_is_empty_and_contains_nothing() -> vec4<bool> {
    let empty = box_empty_vec3f();
    let largest = bitcast<f32>(0x7f7fffffu);
    let everything = Box_vec3f(vec3f(-largest), vec3f(largest));
    return vec4(
            box_is_empty_vec3f(empty),
            !box_contains_point_vec3f(empty, vec3f(0.0)),
            !box_overlaps_vec3f(empty, everything),
            !box_overlaps_vec3f(everything, empty),
        );
}

@expects(vec4<bool>(true))
fn test_box_empty_vec3f_is_identity_for_expand_and_union() -> vec4<bool> {
    let from_empty = box_expand_vec3f(box_empty_vec3f(), vec3f(1.0, -2.0, 3.0));
    let united = box_union_vec3f(box_empty_vec3f(), box_3d());
    return vec4(
            all(from_empty.low == vec3f(1.0, -2.0, 3.0)),
            all(from_empty.high == vec3f(1.0, -2.0, 3.0)),
            all(united.low == vec3f(1.0, 2.0, 3.0)),
            all(united.high == vec3f(5.0, 6.0, 7.0)),
        );
}

// A box inverted on only one axis is empty too, and must add nothing.
@expects(vec4<bool>(true))
fn test_box_union_and_expand_vec3f_any_empty_box() -> vec4<bool> {
    let inverted = Box_vec3f(vec3f(0.0, 5.0, 0.0), vec3f(100.0, 4.0, 100.0));
    let united = box_union_vec3f(inverted, box_3d());
    let united_other_order = box_union_vec3f(box_3d(), inverted);
    let grown = box_expand_vec3f(inverted, vec3f(-1.0, 2.0, 3.0));
    return vec4(
            all(united.low == vec3f(1.0, 2.0, 3.0)) && all(united.high == vec3f(5.0, 6.0, 7.0)),
            all(united_other_order.low == vec3f(1.0, 2.0, 3.0))
            && all(united_other_order.high == vec3f(5.0, 6.0, 7.0)),
            all(grown.low == vec3f(-1.0, 2.0, 3.0)) && all(grown.high == vec3f(-1.0, 2.0, 3.0)),
            box_is_empty_vec3f(box_union_vec3f(inverted, box_empty_vec3f())),
        );
}

@expects(vec2<bool>(true))
fn test_box_union_and_expand_vec2f_any_empty_box() -> vec2<bool> {
    let inverted = Box_vec2f(vec2f(5.0, 0.0), vec2f(4.0, 100.0));
    let united = box_union_vec2f(inverted, Box_vec2f(vec2f(0.0), vec2f(1.0)));
    let grown = box_expand_vec2f(inverted, vec2f(0.0));
    return vec2(
            all(united.low == vec2f(0.0)) && all(united.high == vec2f(1.0)),
            all(grown.low == vec2f(0.0)) && all(grown.high == vec2f(0.0)),
        );
}

@expects(vec3<bool>(true))
fn test_box_from_point_vec3f() -> vec3<bool> {
    let box = box_from_point_vec3f(vec3f(4.0, -1.0, 2.0));
    return vec3(
            all(box.low == vec3f(4.0, -1.0, 2.0)) && all(box.high == vec3f(4.0, -1.0, 2.0)),
            !box_is_empty_vec3f(box),
            box_contains_point_vec3f(box, vec3f(4.0, -1.0, 2.0)),
        );
}

@expects(vec2<bool>(true))
fn test_box_expand_vec3f_grows_each_side() -> vec2<bool> {
    let box = box_expand_vec3f(box_3d(), vec3f(8.0, 0.0, 5.0));
    return vec2(all(box.low == vec3f(1.0, 0.0, 3.0)), all(box.high == vec3f(8.0, 6.0, 7.0)));
}

@expects(vec2<bool>(true))
fn test_box_union_vec3f() -> vec2<bool> {
    let other = Box_vec3f(vec3f(-2.0, 3.0, 4.0), vec3f(2.0, 9.0, 5.0));
    let box = box_union_vec3f(box_3d(), other);
    return vec2(all(box.low == vec3f(-2.0, 2.0, 3.0)), all(box.high == vec3f(5.0, 9.0, 7.0)));
}

@expects(vec4<bool>(true))
fn test_box_contains_point_vec3f() -> vec4<bool> {
    let box = box_3d();
    return vec4(
            box_contains_point_vec3f(box, vec3f(3.0, 4.0, 5.0)),
            box_contains_point_vec3f(box, vec3f(1.0, 6.0, 7.0)),
            !box_contains_point_vec3f(box, vec3f(3.0, 4.0, 7.5)),
            !box_contains_point_vec3f(box, vec3f(0.5, 4.0, 5.0)),
        );
}

@expects(vec4<bool>(true))
fn test_box_overlaps_vec3f() -> vec4<bool> {
    let box = box_3d();
    let touching = Box_vec3f(vec3f(5.0, 0.0, 0.0), vec3f(9.0, 2.0, 3.0));
    let apart_on_z = Box_vec3f(vec3f(2.0, 3.0, 7.5), vec3f(4.0, 5.0, 9.0));
    let inside = Box_vec3f(vec3f(2.0, 3.0, 4.0), vec3f(3.0, 4.0, 5.0));
    return vec4(
            box_overlaps_vec3f(box, touching),
            !box_overlaps_vec3f(box, apart_on_z),
            box_overlaps_vec3f(box, inside) && box_overlaps_vec3f(inside, box),
            !box_overlaps_vec3f(apart_on_z, box),
        );
}

// Inside, outside on one axis (gap 3), and outside past a corner (gaps 2, 3, 4).
@expects(vec3f(0.0, 9.0, 29.0))
fn test_box_distance_squared_vec3f() -> vec3f {
    let box = box_3d();
    return vec3f(
            box_distance_squared_vec3f(box, vec3f(2.0, 6.0, 3.0)),
            box_distance_squared_vec3f(box, vec3f(3.0, 4.0, 10.0)),
            box_distance_squared_vec3f(box, vec3f(-1.0, 9.0, 11.0)),
        );
}

// Rays against `box_3d`. Rows give a test name, origin, direction, t_min,
// t_max, and the expected interval.

@expects(true)
fn test_box_ray_interval_vec3f_along_x() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 3.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_negative_direction() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(10.0, 4.0, 5.0),
            vec3f(-1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(5.0, 9.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_starting_inside() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 1.0, 1.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(0.0, 2.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_starting_inside_negative_t_min() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 1.0, 1.0),
            -100.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(-2.0, 2.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_diagonal() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 1.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(3.0, 5.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_clipped_by_t_max() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            2.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 2.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_tiny_direction_counts_as_zero() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(1.0, 1e-21, -1e-21),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(2.0, 6.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_beside_box() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(0.0, 0.0, 5.0),
            vec3f(1.0, -1.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_parallel_outside_slab() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 7.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_tiny_direction_outside_slab() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 7.0, 5.0),
            vec3f(1.0, -1e-21, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_tiny_direction_that_would_reach_box() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(3.0, 7.0, 5.0),
            vec3f(0.0, -1e-21, 0.0),
            0.0,
            1e30,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_behind_origin() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(10.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_after_t_max() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            0.5,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec3f_miss_inverted_t_range() -> bool {
    let span = box_ray_interval_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            1.0,
            0.0,
        );
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_vec3f_empty_box_misses() -> vec2f {
    return box_ray_interval_vec3f(
            box_empty_vec3f(),
            vec3f(0.0),
            vec3f(1.0, 0.0, 0.0),
            -100.0,
            100.0,
        );
}

// 2D versions of the same operations, against `box_2d`.
@expects(vec4<bool>(true))
fn test_box_empty_expand_union_vec2f() -> vec4<bool> {
    let grown = box_expand_vec2f(box_from_point_vec2f(vec2f(3.0, 4.0)), vec2f(-1.0, 8.0));
    let united = box_union_vec2f(box_empty_vec2f(), box_2d());
    return vec4(
            box_is_empty_vec2f(box_empty_vec2f()),
            all(grown.low == vec2f(-1.0, 4.0)) && all(grown.high == vec2f(3.0, 8.0)),
            all(united.low == vec2f(1.0, 2.0)) && all(united.high == vec2f(5.0, 6.0)),
            !box_is_empty_vec2f(grown),
        );
}

@expects(vec4<bool>(true))
fn test_box_contains_and_overlaps_vec2f() -> vec4<bool> {
    let box = box_2d();
    let touching = Box_vec2f(vec2f(5.0, 6.0), vec2f(7.0, 9.0));
    let apart = Box_vec2f(vec2f(5.5, 2.0), vec2f(7.0, 6.0));
    return vec4(
            box_contains_point_vec2f(box, vec2f(5.0, 2.0)),
            !box_contains_point_vec2f(box, vec2f(5.0, 6.5)),
            box_overlaps_vec2f(box, touching),
            !box_overlaps_vec2f(box, apart) && !box_overlaps_vec2f(box, box_empty_vec2f()),
        );
}

@expects(vec2f(0.0, 13.0))
fn test_box_distance_squared_vec2f() -> vec2f {
    return vec2f(
            box_distance_squared_vec2f(box_2d(), vec2f(1.0, 2.0)),
            box_distance_squared_vec2f(box_2d(), vec2f(7.0, -1.0)),
        );
}

// The x faces are 2^-120 and 2^-119 from the origin, so their `t` values,
// 2^-130 and 2^-129, are subnormal. Exactly, the ray at t = 0 is outside the
// box and misses; if both `t` values flush to zero it gets the hit (0, 0).
// Those are the only permitted outcomes.
@expects(true)
fn test_box_ray_interval_vec2f_subnormal_t_is_hit_or_miss() -> bool {
    let box = Box_vec2f(vec2f(7.523164e-37, -1.0), vec2f(1.5046328e-36, 1.0));
    let span = box_ray_interval_vec2f(box, vec2f(0.0), vec2f(1024.0, 0.0), 0.0, 0.0);
    return all(span == vec2f(1.0, 0.0)) || all(span == vec2f(0.0));
}

@expects(true)
fn test_box_ray_interval_vec2f_along_y() -> bool {
    let span = box_ray_interval_vec2f(box_2d(), vec2f(3.0, 0.0), vec2f(0.0, 4.0), 0.0, 100.0);
    return approx_eq_vec2f(span, vec2f(0.5, 1.5), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec2f_starting_inside() -> bool {
    let span = box_ray_interval_vec2f(box_2d(), vec2f(3.0, 4.0), vec2f(-1.0, 1.0), 0.0, 100.0);
    return approx_eq_vec2f(span, vec2f(0.0, 2.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec2f_miss_parallel_outside_slab() -> bool {
    let span = box_ray_interval_vec2f(box_2d(), vec2f(6.0, 0.0), vec2f(0.0, 1.0), 0.0, 100.0);
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}

@expects(true)
fn test_box_ray_interval_vec2f_miss_beside_box() -> bool {
    let span = box_ray_interval_vec2f(box_2d(), vec2f(0.0, 0.0), vec2f(-1.0, 1.0), 0.0, 100.0);
    return approx_eq_vec2f(span, vec2f(1.0, 0.0), 1e-6, 1e-6);
}
