// Generated from src/shaders/geom/box_ray_prepared.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::approx_eq_vec2f;

import nibe_gpu::geom::box::{
    Box_2d_f32,
    box_empty_2d_f32,
    box_ray_interval_conservative_prepared_2d,
    box_ray_interval_prepared_2d,
    prepare_box_ray_2d
};

import nibe_gpu::geom::box::{
    Box_3d_f32,
    box_empty_3d_f32,
    box_ray_interval_conservative_prepared_3d,
    box_ray_interval_prepared_3d,
    prepare_box_ray_3d
};

// x = 4 - 3t, y = -2 + 2t. The first box limits entry on x and
// exit on y. The second limits entry on y and exit on x.
@expects(vec4<bool>(true))
fn test_box_ray_interval_prepared_2d_reuse() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(4.0, -2.0), vec2f(-3.0, 2.0));
    let a = Box_2d_f32(vec2f(-8.0, -2.0), vec2f(1.0, 4.0));
    let b = Box_2d_f32(vec2f(7.0, -8.0), vec2f(16.0, -2.0));
    let positive = box_ray_interval_prepared_2d(a, ray, -8.0, 8.0);
    let negative = box_ray_interval_prepared_2d(b, ray, -8.0, 8.0);

    // Allow 2^-20 relative error for reciprocal and product rounding.
    return vec4(
            approx_eq_vec2f(positive, vec2f(1.0, 3.0), 0.0, 9.5367431640625e-7),
            approx_eq_vec2f(negative, vec2f(-3.0, -1.0), 0.0, 9.5367431640625e-7),
            all(box_ray_interval_prepared_2d(a, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(box_ray_interval_prepared_2d(b, ray, -2.5, -1.5) == vec2f(-2.5, -1.5)),
        );
}

// Travel along the last axis on a face, then outside the parallel slab.
@expects(vec4<bool>(true))
fn test_box_ray_interval_prepared_2d_parallel() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(0.0), vec2f(-0.0, 2.0));
    let face = Box_2d_f32(vec2f(0.0, 2.0), vec2f(6.0));
    let outside = Box_2d_f32(vec2f(1.0), vec2f(6.0));
    let span = box_ray_interval_prepared_2d(face, ray, 0.0, 4.0);
    return vec4(
            abs(span.x - 1.0) <= 9.5367431640625e-7,
            abs(span.y - 3.0) <= 2.86102294921875e-6,
            all(box_ray_interval_prepared_2d(face, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(box_ray_interval_prepared_2d(outside, ray, 0.0, 4.0) == vec2f(1.0, 0.0)),
        );
}

@expects(vec4f(-2.0, 4.0, 1.0, 0.0))
fn test_box_ray_interval_prepared_2d_stationary() -> vec4f {
    let ray = prepare_box_ray_2d(vec2f(1.0), vec2f(0.0));
    let point = Box_2d_f32(vec2f(1.0), vec2f(1.0));
    return vec4f(
            box_ray_interval_prepared_2d(point, ray, -2.0, 4.0),
            box_ray_interval_prepared_2d(point, ray, 1.0000001, 1.0),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_box_ray_interval_prepared_2d_miss() -> vec4f {
    let ray = prepare_box_ray_2d(vec2f(0.0), vec2f(1.0));
    let gap = Box_2d_f32(vec2f(0.0, 1.00001), vec2f(1.0, 2.0));
    return vec4f(
            box_ray_interval_prepared_2d(box_empty_2d_f32(), ray, -4.0, 4.0),
            box_ray_interval_prepared_2d(gap, ray, 0.0, 4.0),
        );
}

// x = 4 - 3t, y = -2 + 2t. The first box limits entry on x and
// exit on y. The second limits entry on y and exit on x.
@expects(vec4<bool>(true))
fn test_box_ray_interval_conservative_prepared_2d_reuse() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(4.0, -2.0), vec2f(-3.0, 2.0));
    let a = Box_2d_f32(vec2f(-8.0, -2.0), vec2f(1.0, 4.0));
    let b = Box_2d_f32(vec2f(7.0, -8.0), vec2f(16.0, -2.0));
    let positive = box_ray_interval_conservative_prepared_2d(a, ray, -8.0, 8.0);
    let negative = box_ray_interval_conservative_prepared_2d(b, ray, -8.0, 8.0);

    // Outward bounds within 2^-19 of the exact endpoints.
    return vec4(
            positive.x >= 0.9999980926513672 && positive.x <= 1.0,
            positive.y >= 3.0 && positive.y <= 3.0000057220458984,
            negative.x >= -3.0000057220458984 && negative.x <= -3.0,
            negative.y >= -1.0 && negative.y <= -0.9999980926513672,
        );
}

// Travel along the last axis on a face, then outside the parallel slab.
@expects(vec4<bool>(true))
fn test_box_ray_interval_conservative_prepared_2d_parallel() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(0.0), vec2f(-0.0, 2.0));
    let face = Box_2d_f32(vec2f(0.0, 2.0), vec2f(6.0));
    let outside = Box_2d_f32(vec2f(1.0), vec2f(6.0));
    let span = box_ray_interval_conservative_prepared_2d(face, ray, 0.0, 4.0);
    return vec4(
            span.x >= 0.9999980926513672 && span.x <= 1.0,
            span.y >= 3.0 && span.y <= 3.0000057220458984,
            all(box_ray_interval_conservative_prepared_2d(face, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(
                box_ray_interval_conservative_prepared_2d(outside, ray, 0.0, 4.0)
                == vec2f(1.0, 0.0),
            ),
        );
}

@expects(vec4f(-2.0, 4.0, 1.0, 0.0))
fn test_box_ray_interval_conservative_prepared_2d_stationary() -> vec4f {
    let ray = prepare_box_ray_2d(vec2f(1.0), vec2f(0.0));
    let point = Box_2d_f32(vec2f(1.0), vec2f(1.0));
    return vec4f(
            box_ray_interval_conservative_prepared_2d(point, ray, -2.0, 4.0),
            box_ray_interval_conservative_prepared_2d(point, ray, 1.0000001, 1.0),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_box_ray_interval_conservative_prepared_2d_miss() -> vec4f {
    let ray = prepare_box_ray_2d(vec2f(0.0), vec2f(1.0));
    let gap = Box_2d_f32(vec2f(0.0, 1.00001), vec2f(1.0, 2.0));
    return vec4f(
            box_ray_interval_conservative_prepared_2d(box_empty_2d_f32(), ray, -4.0, 4.0),
            box_ray_interval_conservative_prepared_2d(gap, ray, 0.0, 4.0),
        );
}

// A point at t = 1 with the smallest supported nonzero direction.
// The exact hit must survive clipping at either endpoint.
@expects(vec4<bool>(true))
fn test_prepared_endpoints_2d() -> vec4<bool> {
    let step = vec2f(8.673617379884035e-19);
    let ray = prepare_box_ray_2d(vec2f(0.0), step);
    let point = Box_2d_f32(step, step);
    let before = box_ray_interval_conservative_prepared_2d(point, ray, 0.0, 1.0);
    let after = box_ray_interval_conservative_prepared_2d(point, ray, 1.0, 2.0);
    let miss = box_ray_interval_conservative_prepared_2d(point, ray, 0.0, 0.5);
    return vec4(
            before.y == 1.0,
            after.x == 1.0 && after.y >= 1.0,
            before.x <= 1.0,
            all(miss == vec2f(1.0, 0.0)),
        );
}

// The x exit and y entry coincide at 1 - 5 * 2^-27, between consecutive
// floats 0.99999994 and 1. The z slab in 3D spans the entire crossing.
@expects(vec4<bool>(true))
fn test_prepared_graze_2d() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(0.000000037252903, 0.00000011175871), vec2f(1.0, 3.0));
    let box = Box_2d_f32(vec2f(-1.0, 3.0), vec2f(1.0, 10.0));
    let span = box_ray_interval_conservative_prepared_2d(box, ray, 0.0, 4.0);
    return vec4(span.x <= 0.99999994, span.y >= 1.0, span.x >= 0.9999981, span.y <= 1.0000018);
}

// Reversing the direction puts the same graze at -1 + 5 * 2^-27.
// The adjacent floats bracket the exact hit. Check outward rounding
// before clipping, then clip each endpoint separately to its neighbor.
@expects(vec4<bool>(true))
fn test_prepared_negative_graze_2d() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(0.000000037252903, 0.00000011175871), vec2f(-1.0, -3.0));
    let box = Box_2d_f32(vec2f(-1.0, 3.0), vec2f(1.0, 10.0));
    let span = box_ray_interval_conservative_prepared_2d(box, ray, -4.0, 0.0);
    let lower = box_ray_interval_conservative_prepared_2d(box, ray, -1.0, 0.0);
    let upper = box_ray_interval_conservative_prepared_2d(box, ray, -4.0, -0.99999994);
    return vec4(
            span.x >= -1.0000018 && span.x <= -1.0,
            span.y >= -0.99999994 && span.y <= -0.9999981,
            lower.x == -1.0 && lower.y >= -0.99999994,
            upper.y == -0.99999994 && upper.x <= -1.0,
        );
}

// A face distance of 2^-60 divided by 2^60 gives a point hit at
// 2^-120. Both ends must remain normal and within 2^-19 of that time.
@expects(vec4<bool>(true))
fn test_prepared_small_time_2d() -> vec4<bool> {
    let ray = prepare_box_ray_2d(vec2f(0.0), vec2f(1.152921504606847e18));
    let face = vec2f(8.673617379884035e-19);
    let point = Box_2d_f32(face, face);
    let span = box_ray_interval_conservative_prepared_2d(point, ray, 0.0, 1.0);
    const exact = 7.52316384526264e-37;
    return vec4(
            span.x <= exact,
            span.y >= exact,
            span.x >= exact * 0.9999980926513671875,
            span.y <= exact * 1.0000019073486328125,
        );
}

// x = 4 - 3t, y = -2 + 2t. The first box limits entry on x and
// exit on y. The second limits entry on y and exit on x.
@expects(vec4<bool>(true))
fn test_box_ray_interval_prepared_3d_reuse() -> vec4<bool> {
    let ray = prepare_box_ray_3d(vec3f(4.0, -2.0, 1.0), vec3f(-3.0, 2.0, 0.0));
    let a = Box_3d_f32(vec3f(-8.0, -2.0, 1.0), vec3f(1.0, 4.0, 2.0));
    let b = Box_3d_f32(vec3f(7.0, -8.0, 0.0), vec3f(16.0, -2.0, 1.0));
    let positive = box_ray_interval_prepared_3d(a, ray, -8.0, 8.0);
    let negative = box_ray_interval_prepared_3d(b, ray, -8.0, 8.0);

    // Allow 2^-20 relative error for reciprocal and product rounding.
    return vec4(
            approx_eq_vec2f(positive, vec2f(1.0, 3.0), 0.0, 9.5367431640625e-7),
            approx_eq_vec2f(negative, vec2f(-3.0, -1.0), 0.0, 9.5367431640625e-7),
            all(box_ray_interval_prepared_3d(a, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(box_ray_interval_prepared_3d(b, ray, -2.5, -1.5) == vec2f(-2.5, -1.5)),
        );
}

// Travel along the last axis on a face, then outside the parallel slab.
@expects(vec4<bool>(true))
fn test_box_ray_interval_prepared_3d_parallel() -> vec4<bool> {
    let ray = prepare_box_ray_3d(vec3f(0.0), vec3f(-0.0, 0.0, 2.0));
    let face = Box_3d_f32(vec3f(0.0, 0.0, 2.0), vec3f(6.0));
    let outside = Box_3d_f32(vec3f(1.0), vec3f(6.0));
    let span = box_ray_interval_prepared_3d(face, ray, 0.0, 4.0);
    return vec4(
            abs(span.x - 1.0) <= 9.5367431640625e-7,
            abs(span.y - 3.0) <= 2.86102294921875e-6,
            all(box_ray_interval_prepared_3d(face, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(box_ray_interval_prepared_3d(outside, ray, 0.0, 4.0) == vec2f(1.0, 0.0)),
        );
}

@expects(vec4f(-2.0, 4.0, 1.0, 0.0))
fn test_box_ray_interval_prepared_3d_stationary() -> vec4f {
    let ray = prepare_box_ray_3d(vec3f(1.0), vec3f(0.0));
    let point = Box_3d_f32(vec3f(1.0), vec3f(1.0));
    return vec4f(
            box_ray_interval_prepared_3d(point, ray, -2.0, 4.0),
            box_ray_interval_prepared_3d(point, ray, 1.0000001, 1.0),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_box_ray_interval_prepared_3d_miss() -> vec4f {
    let ray = prepare_box_ray_3d(vec3f(0.0), vec3f(1.0));
    let gap = Box_3d_f32(vec3f(0.0, 1.00001, 0.0), vec3f(1.0, 2.0, 2.0));
    return vec4f(
            box_ray_interval_prepared_3d(box_empty_3d_f32(), ray, -4.0, 4.0),
            box_ray_interval_prepared_3d(gap, ray, 0.0, 4.0),
        );
}

// x = 4 - 3t, y = -2 + 2t. The first box limits entry on x and
// exit on y. The second limits entry on y and exit on x.
@expects(vec4<bool>(true))
fn test_box_ray_interval_conservative_prepared_3d_reuse() -> vec4<bool> {
    let ray = prepare_box_ray_3d(vec3f(4.0, -2.0, 1.0), vec3f(-3.0, 2.0, 0.0));
    let a = Box_3d_f32(vec3f(-8.0, -2.0, 1.0), vec3f(1.0, 4.0, 2.0));
    let b = Box_3d_f32(vec3f(7.0, -8.0, 0.0), vec3f(16.0, -2.0, 1.0));
    let positive = box_ray_interval_conservative_prepared_3d(a, ray, -8.0, 8.0);
    let negative = box_ray_interval_conservative_prepared_3d(b, ray, -8.0, 8.0);

    // Outward bounds within 2^-19 of the exact endpoints.
    return vec4(
            positive.x >= 0.9999980926513672 && positive.x <= 1.0,
            positive.y >= 3.0 && positive.y <= 3.0000057220458984,
            negative.x >= -3.0000057220458984 && negative.x <= -3.0,
            negative.y >= -1.0 && negative.y <= -0.9999980926513672,
        );
}

// Travel along the last axis on a face, then outside the parallel slab.
@expects(vec4<bool>(true))
fn test_box_ray_interval_conservative_prepared_3d_parallel() -> vec4<bool> {
    let ray = prepare_box_ray_3d(vec3f(0.0), vec3f(-0.0, 0.0, 2.0));
    let face = Box_3d_f32(vec3f(0.0, 0.0, 2.0), vec3f(6.0));
    let outside = Box_3d_f32(vec3f(1.0), vec3f(6.0));
    let span = box_ray_interval_conservative_prepared_3d(face, ray, 0.0, 4.0);
    return vec4(
            span.x >= 0.9999980926513672 && span.x <= 1.0,
            span.y >= 3.0 && span.y <= 3.0000057220458984,
            all(box_ray_interval_conservative_prepared_3d(face, ray, 1.5, 2.5) == vec2f(1.5, 2.5)),
            all(
                box_ray_interval_conservative_prepared_3d(outside, ray, 0.0, 4.0)
                == vec2f(1.0, 0.0),
            ),
        );
}

@expects(vec4f(-2.0, 4.0, 1.0, 0.0))
fn test_box_ray_interval_conservative_prepared_3d_stationary() -> vec4f {
    let ray = prepare_box_ray_3d(vec3f(1.0), vec3f(0.0));
    let point = Box_3d_f32(vec3f(1.0), vec3f(1.0));
    return vec4f(
            box_ray_interval_conservative_prepared_3d(point, ray, -2.0, 4.0),
            box_ray_interval_conservative_prepared_3d(point, ray, 1.0000001, 1.0),
        );
}

@expects(vec4f(1.0, 0.0, 1.0, 0.0))
fn test_box_ray_interval_conservative_prepared_3d_miss() -> vec4f {
    let ray = prepare_box_ray_3d(vec3f(0.0), vec3f(1.0));
    let gap = Box_3d_f32(vec3f(0.0, 1.00001, 0.0), vec3f(1.0, 2.0, 2.0));
    return vec4f(
            box_ray_interval_conservative_prepared_3d(box_empty_3d_f32(), ray, -4.0, 4.0),
            box_ray_interval_conservative_prepared_3d(gap, ray, 0.0, 4.0),
        );
}

// A point at t = 1 with the smallest supported nonzero direction.
// The exact hit must survive clipping at either endpoint.
@expects(vec4<bool>(true))
fn test_prepared_endpoints_3d() -> vec4<bool> {
    let step = vec3f(8.673617379884035e-19);
    let ray = prepare_box_ray_3d(vec3f(0.0), step);
    let point = Box_3d_f32(step, step);
    let before = box_ray_interval_conservative_prepared_3d(point, ray, 0.0, 1.0);
    let after = box_ray_interval_conservative_prepared_3d(point, ray, 1.0, 2.0);
    let miss = box_ray_interval_conservative_prepared_3d(point, ray, 0.0, 0.5);
    return vec4(
            before.y == 1.0,
            after.x == 1.0 && after.y >= 1.0,
            before.x <= 1.0,
            all(miss == vec2f(1.0, 0.0)),
        );
}

// The x exit and y entry coincide at 1 - 5 * 2^-27, between consecutive
// floats 0.99999994 and 1. The z slab in 3D spans the entire crossing.
@expects(vec4<bool>(true))
fn test_prepared_graze_3d() -> vec4<bool> {
    let ray = prepare_box_ray_3d(
            vec3f(0.000000037252903, 0.00000011175871, 0.0),
            vec3f(1.0, 3.0, -2.0),
        );
    let box = Box_3d_f32(vec3f(-1.0, 3.0, -8.0), vec3f(1.0, 10.0, 8.0));
    let span = box_ray_interval_conservative_prepared_3d(box, ray, 0.0, 4.0);
    return vec4(span.x <= 0.99999994, span.y >= 1.0, span.x >= 0.9999981, span.y <= 1.0000018);
}

// Reversing the direction puts the same graze at -1 + 5 * 2^-27.
// The adjacent floats bracket the exact hit. Check outward rounding
// before clipping, then clip each endpoint separately to its neighbor.
@expects(vec4<bool>(true))
fn test_prepared_negative_graze_3d() -> vec4<bool> {
    let ray = prepare_box_ray_3d(
            vec3f(0.000000037252903, 0.00000011175871, 0.0),
            vec3f(-1.0, -3.0, 2.0),
        );
    let box = Box_3d_f32(vec3f(-1.0, 3.0, -8.0), vec3f(1.0, 10.0, 8.0));
    let span = box_ray_interval_conservative_prepared_3d(box, ray, -4.0, 0.0);
    let lower = box_ray_interval_conservative_prepared_3d(box, ray, -1.0, 0.0);
    let upper = box_ray_interval_conservative_prepared_3d(box, ray, -4.0, -0.99999994);
    return vec4(
            span.x >= -1.0000018 && span.x <= -1.0,
            span.y >= -0.99999994 && span.y <= -0.9999981,
            lower.x == -1.0 && lower.y >= -0.99999994,
            upper.y == -0.99999994 && upper.x <= -1.0,
        );
}

// A face distance of 2^-60 divided by 2^60 gives a point hit at
// 2^-120. Both ends must remain normal and within 2^-19 of that time.
@expects(vec4<bool>(true))
fn test_prepared_small_time_3d() -> vec4<bool> {
    let ray = prepare_box_ray_3d(vec3f(0.0), vec3f(1.152921504606847e18));
    let face = vec3f(8.673617379884035e-19);
    let point = Box_3d_f32(face, face);
    let span = box_ray_interval_conservative_prepared_3d(point, ray, 0.0, 1.0);
    const exact = 7.52316384526264e-37;
    return vec4(
            span.x <= exact,
            span.y >= exact,
            span.x >= exact * 0.9999980926513671875,
            span.y <= exact * 1.0000019073486328125,
        );
}
