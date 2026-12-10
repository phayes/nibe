// Generated from src/shaders/geom/box_ray_conservative.test.wesl.j2. Do not edit.
// Check that `box_ray_interval_conservative` contains the exact interval, stays
// within 2^-19 of it, and still misses clear misses.
//
// Expected values are exact, worked out by hand. Where an exact end is not an
// `f32`, the test compares with the nearest `f32` on the outer side of it. The
// grazing rays touch a box at a single `t`, chosen so that the rounding of
// the slab arithmetic puts the computed entry after the computed exit, or past
// `t_max` or before `t_min`; only the widening turns those into hits.

import nibe_gpu::geom::box::{Box_vec2f, box_empty_vec2f, box_ray_interval_conservative_vec2f};

import nibe_gpu::geom::box::{Box_vec3f, box_empty_vec3f, box_ray_interval_conservative_vec3f};

import nibe_gpu::math::float::comparison::approx_eq_vec2f;

// Returns whether `span` is a hit that contains `enter` to `exit` and whose
// ends are within 2^-19 of their magnitude of those values.
fn encloses(span: vec2f, enter: f32, exit: f32) -> bool {
    let contains = span.x <= enter && exit <= span.y;
    return contains && approx_eq_vec2f(span, vec2f(enter, exit), 0.0, 1.9073486328125e-06);
}

// 3D box from (1, 2, 3) to (5, 6, 7).
fn box_3d() -> Box_vec3f {
    return Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 6.0, 7.0));
}

// Rays against `box_3d` with exact intervals. Rows give a test name, origin,
// direction, t_min, t_max, and the exact entry and exit.

@expects(true)
fn test_box_ray_interval_conservative_vec3f_along_x() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return encloses(span, 1.0, 3.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_negative_direction() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(10.0, 4.0, 5.0),
            vec3f(-1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return encloses(span, 5.0, 9.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_diagonal() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(0.0, 0.0, 0.0),
            vec3f(1.0, 1.0, 1.0),
            0.0,
            100.0,
        );
    return encloses(span, 3.0, 5.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_both_ends_negative() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(10.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            -100.0,
            100.0,
        );
    return encloses(span, -9.0, -5.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_starting_inside_negative_t_min() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 1.0, 1.0),
            -100.0,
            100.0,
        );
    return encloses(span, -2.0, 2.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_starting_inside_clipped_by_t_min() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 1.0, 1.0),
            0.0,
            100.0,
        );
    return encloses(span, 0.0, 2.0);
}

@expects(true)
fn test_box_ray_interval_conservative_vec3f_clipped_by_t_max() -> bool {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            2.0,
        );
    return encloses(span, 1.0, 2.0);
}

// The ends 1/3 and 5/3 are not `f32` values. The nearest `f32` to 1/3 is above
// it and the nearest to 5/3 is below it, so the result must reach past both.
@expects(vec3<bool>(true))
fn test_box_ray_interval_conservative_vec3f_inexact_ends() -> vec3<bool> {
    let span = box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(0.0, 4.0, 5.0),
            vec3f(3.0, 0.0, 0.0),
            0.0,
            100.0,
        );
    return vec3(
            span.x <= 0.3333333134651184,
            span.y >= 1.6666667461395264,
            approx_eq_vec2f(span, vec2f(0.33333334, 1.6666666), 0.0, 3.814697265625e-06),
        );
}

// The ray touches the box only at its corner (1, 3), at the exact
// t = 1 - 5 * 2^-27, leaving the x slab there as it enters the y slab.
// Rounded to `f32`, the x exit is 1 - 2^-24 and the y entry is 1, so an
// unwidened test misses.
@expects(true)
fn test_box_ray_interval_conservative_vec2f_corner_graze_hits() -> bool {
    let box = Box_vec2f(vec2f(-1.0, 3.0), vec2f(1.0, 10.0));
    let origin = vec2f(3.725290298461914e-08, 1.1175870895385742e-07);
    let span = box_ray_interval_conservative_vec2f(box, origin, vec2f(1.0, 3.0), 0.0, 100.0);
    let contains = span.x <= 0.99999994 && 1.0 <= span.y;
    return contains && approx_eq_vec2f(span, vec2f(1.0), 3.814697265625e-06, 0.0);
}

// The same corner graze in 3D, with the ray inside the z slab throughout.
@expects(true)
fn test_box_ray_interval_conservative_vec3f_edge_graze_hits() -> bool {
    let box = Box_vec3f(vec3f(-1.0, 3.0, -8.0), vec3f(1.0, 10.0, 8.0));
    let origin = vec3f(3.725290298461914e-08, 1.1175870895385742e-07, 0.0);
    let span = box_ray_interval_conservative_vec3f(box, origin, vec3f(1.0, 3.0, 2.0), 0.0, 100.0);
    let contains = span.x <= 0.99999994 && 1.0 <= span.y;
    return contains && approx_eq_vec2f(span, vec2f(1.0), 3.814697265625e-06, 0.0);
}

// Rays that lie in a face plane of `box_3d`: the origin is on the face and
// the direction component across it is zero. The boundary counts as inside,
// so each ray hits along the face, from t = 1 to t = 5.
@expects(vec4<bool>(true))
fn test_box_ray_interval_conservative_vec3f_ray_in_face_plane_hits() -> vec4<bool> {
    let x = vec3f(1.0, 0.0, 0.0);
    return vec4(
            encloses(
                box_ray_interval_conservative_vec3f(box_3d(), vec3f(0.0, 6.0, 5.0), x, 0.0, 100.0),
                1.0,
                5.0,
            ),
            encloses(
                box_ray_interval_conservative_vec3f(box_3d(), vec3f(0.0, 2.0, 5.0), x, 0.0, 100.0),
                1.0,
                5.0,
            ),
            encloses(
                box_ray_interval_conservative_vec3f(box_3d(), vec3f(0.0, 6.0, 7.0), x, 0.0, 100.0),
                1.0,
                5.0,
            ),
            encloses(
                box_ray_interval_conservative_vec3f(box_3d(), vec3f(6.0, 2.0, 3.0), -x, 0.0, 100.0),
                1.0,
                5.0,
            ),
        );
}

// A family of rays that each touch a box at exactly one corner. The ray starts
// at (s, m * s) with s = a * 2^-k and has direction (1, m), so it reaches
// x = 1 and y = m at the same exact t = 1 - s. Every coordinate is an `f32`,
// but 1 - s and m - m * s usually round differently. In `exit_x_first`
// boxes the ray leaves the x slab as it enters the y slab; otherwise it
// enters the x slab as it leaves the y slab. `mirror` flips the axes, which
// keeps the touch exact. Returns the number of rays reported as misses.
fn corner_graze_misses_vec2f(exit_x_first: bool, mirror: vec2f) -> u32 {
    var misses = 0u;
    for(var m = 3.0; m <= 7.0; m += 2.0) {
        for(var k = 20; k <= 30; k++) {
            for(var a = 1.0; a <= 64.0; a += 1.0) {
                let s = ldexp(a, -k);
                let x_slab = select(vec2f(1.0, 8.0), vec2f(-1.0, 1.0), exit_x_first);
                let y_slab = select(vec2f(-1.0, m), vec2f(m, m + 7.0), exit_x_first);
                let low = vec2f(x_slab.x, y_slab.x) * mirror;
                let high = vec2f(x_slab.y, y_slab.y) * mirror;
                let box = Box_vec2f(min(low, high), max(low, high));
                let origin = vec2f(s, m * s) * mirror;
                let direction = vec2f(1.0, m) * mirror;
                let span = box_ray_interval_conservative_vec2f(box, origin, direction, 0.0, 100.0);
                if !(span.x <= span.y) {
                    misses++;
                }
            }
        }
    }
    return misses;
}

@expects(vec4u(0u))
fn test_box_ray_interval_conservative_vec2f_corner_graze_sweep_exit_x_first() -> vec4u {
    return vec4u(
            corner_graze_misses_vec2f(true, vec2f(1.0, 1.0)),
            corner_graze_misses_vec2f(true, vec2f(-1.0, 1.0)),
            corner_graze_misses_vec2f(true, vec2f(1.0, -1.0)),
            corner_graze_misses_vec2f(true, vec2f(-1.0, -1.0)),
        );
}

@expects(vec4u(0u))
fn test_box_ray_interval_conservative_vec2f_corner_graze_sweep_enter_x_last() -> vec4u {
    return vec4u(
            corner_graze_misses_vec2f(false, vec2f(1.0, 1.0)),
            corner_graze_misses_vec2f(false, vec2f(-1.0, 1.0)),
            corner_graze_misses_vec2f(false, vec2f(1.0, -1.0)),
            corner_graze_misses_vec2f(false, vec2f(-1.0, -1.0)),
        );
}

// The same family in 3D, as edge grazes: the ray also moves along z, well
// inside the z slab. Returns the number of misses for each mirroring of x
// and y, with the exit-x-first boxes.
@expects(vec4u(0u))
fn test_box_ray_interval_conservative_vec3f_edge_graze_sweep() -> vec4u {
    var misses = vec4u(0u);
    let mirrors = array(vec2f(1.0, 1.0), vec2f(-1.0, 1.0), vec2f(1.0, -1.0), vec2f(-1.0, -1.0));
    for(var i = 0; i < 4; i++) {
        let mirror = vec3f(mirrors[i], 1.0);
        for(var m = 3.0; m <= 7.0; m += 2.0) {
            for(var k = 20; k <= 30; k++) {
                for(var a = 1.0; a <= 64.0; a += 1.0) {
                    let s = ldexp(a, -k);
                    let low = vec3f(-1.0, m, -8.0) * mirror;
                    let high = vec3f(1.0, m + 7.0, 8.0) * mirror;
                    let box = Box_vec3f(min(low, high), max(low, high));
                    let origin = vec3f(s, m * s, 0.0) * mirror;
                    let direction = vec3f(1.0, m, 2.0) * mirror;
                    let span = box_ray_interval_conservative_vec3f(
                            box,
                            origin,
                            direction,
                            0.0,
                            100.0,
                        );
                    if !(span.x <= span.y) {
                        misses[i]++;
                    }
                }
            }
        }
    }
    return misses;
}

// The ray enters the y slab at exactly t = (5 - 35 * 2^-24) / 5, which is the
// `f32` 0.9999995827674866, and `t_max` is that same value. The rounded entry
// is one ULP later, past `t_max`. The result must be a hit ending at `t_max`.
@expects(vec3<bool>(true))
fn test_box_ray_interval_conservative_vec2f_touch_at_t_max_hits() -> vec3<bool> {
    let box = Box_vec2f(vec2f(0.0, 5.0), vec2f(10.0, 20.0));
    let origin = vec2f(3.0, 2.086162567138672e-06);
    let t_max = 0.9999995827674866;
    let span = box_ray_interval_conservative_vec2f(box, origin, vec2f(0.0, 5.0), 0.0, t_max);
    return vec3(span.x <= t_max, span.y == t_max, span.x >= 0.999997);
}

// The ray leaves the y slab at exactly t = (10 - 5 * 2^-23) / 5, which is the
// `f32` 1.9999998807907104, and `t_min` is that same value. The rounded exit
// is one ULP earlier, before `t_min`. The result must be a hit starting at
// `t_min`.
@expects(vec3<bool>(true))
fn test_box_ray_interval_conservative_vec2f_touch_at_t_min_hits() -> vec3<bool> {
    let box = Box_vec2f(vec2f(0.0, -10.0), vec2f(10.0, 10.0));
    let origin = vec2f(3.0, 5.960464477539063e-07);
    let t_min = 1.9999998807907104;
    let span = box_ray_interval_conservative_vec2f(box, origin, vec2f(0.0, 5.0), t_min, 100.0);
    return vec3(span.x == t_min, span.y >= t_min, span.y <= 2.00001);
}

// Rays that miss `box_3d` by far more than the widening. Rows give a test
// name, origin, direction, t_min and t_max.

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_beside_box() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(0.0, 0.0, 5.0),
            vec3f(1.0, -1.0, 0.0),
            0.0,
            100.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_parallel_outside_slab() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(-1.0, 7.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_behind_origin() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(10.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            0.0,
            100.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_before_t_min() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            3.5,
            100.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_after_t_max() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(-1.0, 4.0, 5.0),
            vec3f(2.0, 0.0, 0.0),
            0.0,
            0.5,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_inverted_t_range() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            1.0,
            0.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_t_min_one_ulp_above_t_max() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_3d(),
            vec3f(3.0, 4.0, 5.0),
            vec3f(1.0, 0.0, 0.0),
            1.0000001,
            1.0,
        );
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec3f_miss_empty_box() -> vec2f {
    return box_ray_interval_conservative_vec3f(
            box_empty_vec3f(),
            vec3f(0.0),
            vec3f(1.0, 0.0, 0.0),
            -100.0,
            100.0,
        );
}

// The ray leaves the x slab at t = 1 and enters the y slab at t = 1.00001, a
// gap of about 10^-5, more than twice the widening of both ends together.
@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec2f_miss_by_more_than_margin() -> vec2f {
    let box = Box_vec2f(vec2f(-1.0, 1.00001), vec2f(1.0, 10.0));
    return box_ray_interval_conservative_vec2f(box, vec2f(0.0), vec2f(1.0), 0.0, 100.0);
}

@expects(vec2f(1.0, 0.0))
fn test_box_ray_interval_conservative_vec2f_miss_empty_box() -> vec2f {
    return box_ray_interval_conservative_vec2f(
            box_empty_vec2f(),
            vec2f(0.0),
            vec2f(1.0, 0.0),
            -100.0,
            100.0,
        );
}
