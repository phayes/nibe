// Generated from src/shaders/geom/box_point_side.test.wesl.j2. Do not edit.
// Check inside, boundary, and outside results for every box type against
// independently chosen expectations. The shared cases use small integer
// coordinates, which are represented exactly even by the float variants.

import nibe_gpu::geom::box::{Box_2d_f32, box_empty_2d_f32, box_point_side_2d_f32};

import nibe_gpu::geom::box::{Box_2d_i32, box_empty_2d_i32, box_point_side_2d_i32};

import nibe_gpu::geom::box::{Box_2d_u32, box_empty_2d_u32, box_point_side_2d_u32};

import nibe_gpu::geom::box::{Box_3d_f32, box_empty_3d_f32, box_point_side_3d_f32};

import nibe_gpu::geom::box::{Box_3d_i32, box_empty_3d_i32, box_point_side_3d_i32};

import nibe_gpu::geom::box::{Box_3d_u32, box_empty_3d_u32, box_point_side_3d_u32};

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_2d_f32() -> vec4i {
    let box = Box_2d_f32(vec2f(2.0), vec2f(6.0));
    return vec4i(
            box_point_side_2d_f32(box, vec2f(4.0)),
            box_point_side_2d_f32(box, vec2f(6.0, 4.0)),
            box_point_side_2d_f32(box, vec2f(2.0)),
            box_point_side_2d_f32(box, vec2f(4.0, 7.0)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_2d_f32() -> vec2i {
    let box = Box_2d_f32(vec2f(2.0), vec2f(6.0));
    return vec2i(
            box_point_side_2d_f32(box, vec2f(9.0)),
            box_point_side_2d_f32(box, vec2f(4.0, 1.0)),
        );
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_2d_f32() -> vec2i {
    let inverted = Box_2d_f32(vec2f(6.0, 2.0), vec2f(2.0, 6.0));
    return vec2i(
            box_point_side_2d_f32(box_empty_2d_f32(), vec2f(4.0)),
            box_point_side_2d_f32(inverted, vec2f(4.0)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_2d_f32() -> vec3i {
    let single = Box_2d_f32(vec2f(3.0), vec2f(3.0));
    let flat = Box_2d_f32(vec2f(3.0, 2.0), vec2f(3.0, 6.0));
    return vec3i(
            box_point_side_2d_f32(single, vec2f(3.0)),
            box_point_side_2d_f32(flat, vec2f(3.0, 4.0)),
            box_point_side_2d_f32(flat, vec2f(4.0, 4.0)),
        );
}

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_2d_i32() -> vec4i {
    let box = Box_2d_i32(vec2i(2i), vec2i(6i));
    return vec4i(
            box_point_side_2d_i32(box, vec2i(4i)),
            box_point_side_2d_i32(box, vec2i(6i, 4i)),
            box_point_side_2d_i32(box, vec2i(2i)),
            box_point_side_2d_i32(box, vec2i(4i, 7i)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_2d_i32() -> vec2i {
    let box = Box_2d_i32(vec2i(2i), vec2i(6i));
    return vec2i(box_point_side_2d_i32(box, vec2i(9i)), box_point_side_2d_i32(box, vec2i(4i, 1i)));
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_2d_i32() -> vec2i {
    let inverted = Box_2d_i32(vec2i(6i, 2i), vec2i(2i, 6i));
    return vec2i(
            box_point_side_2d_i32(box_empty_2d_i32(), vec2i(4i)),
            box_point_side_2d_i32(inverted, vec2i(4i)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_2d_i32() -> vec3i {
    let single = Box_2d_i32(vec2i(3i), vec2i(3i));
    let flat = Box_2d_i32(vec2i(3i, 2i), vec2i(3i, 6i));
    return vec3i(
            box_point_side_2d_i32(single, vec2i(3i)),
            box_point_side_2d_i32(flat, vec2i(3i, 4i)),
            box_point_side_2d_i32(flat, vec2i(4i, 4i)),
        );
}

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_2d_u32() -> vec4i {
    let box = Box_2d_u32(vec2u(2u), vec2u(6u));
    return vec4i(
            box_point_side_2d_u32(box, vec2u(4u)),
            box_point_side_2d_u32(box, vec2u(6u, 4u)),
            box_point_side_2d_u32(box, vec2u(2u)),
            box_point_side_2d_u32(box, vec2u(4u, 7u)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_2d_u32() -> vec2i {
    let box = Box_2d_u32(vec2u(2u), vec2u(6u));
    return vec2i(box_point_side_2d_u32(box, vec2u(9u)), box_point_side_2d_u32(box, vec2u(4u, 1u)));
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_2d_u32() -> vec2i {
    let inverted = Box_2d_u32(vec2u(6u, 2u), vec2u(2u, 6u));
    return vec2i(
            box_point_side_2d_u32(box_empty_2d_u32(), vec2u(4u)),
            box_point_side_2d_u32(inverted, vec2u(4u)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_2d_u32() -> vec3i {
    let single = Box_2d_u32(vec2u(3u), vec2u(3u));
    let flat = Box_2d_u32(vec2u(3u, 2u), vec2u(3u, 6u));
    return vec3i(
            box_point_side_2d_u32(single, vec2u(3u)),
            box_point_side_2d_u32(flat, vec2u(3u, 4u)),
            box_point_side_2d_u32(flat, vec2u(4u, 4u)),
        );
}

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_3d_f32() -> vec4i {
    let box = Box_3d_f32(vec3f(2.0), vec3f(6.0));
    return vec4i(
            box_point_side_3d_f32(box, vec3f(4.0)),
            box_point_side_3d_f32(box, vec3f(6.0, 4.0, 4.0)),
            box_point_side_3d_f32(box, vec3f(2.0)),
            box_point_side_3d_f32(box, vec3f(4.0, 7.0, 4.0)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_3d_f32() -> vec2i {
    let box = Box_3d_f32(vec3f(2.0), vec3f(6.0));
    return vec2i(
            box_point_side_3d_f32(box, vec3f(9.0)),
            box_point_side_3d_f32(box, vec3f(4.0, 1.0, 4.0)),
        );
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_3d_f32() -> vec2i {
    let inverted = Box_3d_f32(vec3f(6.0, 2.0, 2.0), vec3f(2.0, 6.0, 6.0));
    return vec2i(
            box_point_side_3d_f32(box_empty_3d_f32(), vec3f(4.0)),
            box_point_side_3d_f32(inverted, vec3f(4.0)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_3d_f32() -> vec3i {
    let single = Box_3d_f32(vec3f(3.0), vec3f(3.0));
    let flat = Box_3d_f32(vec3f(3.0, 2.0, 2.0), vec3f(3.0, 6.0, 6.0));
    return vec3i(
            box_point_side_3d_f32(single, vec3f(3.0)),
            box_point_side_3d_f32(flat, vec3f(3.0, 4.0, 4.0)),
            box_point_side_3d_f32(flat, vec3f(4.0, 4.0, 4.0)),
        );
}

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_3d_i32() -> vec4i {
    let box = Box_3d_i32(vec3i(2i), vec3i(6i));
    return vec4i(
            box_point_side_3d_i32(box, vec3i(4i)),
            box_point_side_3d_i32(box, vec3i(6i, 4i, 4i)),
            box_point_side_3d_i32(box, vec3i(2i)),
            box_point_side_3d_i32(box, vec3i(4i, 7i, 4i)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_3d_i32() -> vec2i {
    let box = Box_3d_i32(vec3i(2i), vec3i(6i));
    return vec2i(
            box_point_side_3d_i32(box, vec3i(9i)),
            box_point_side_3d_i32(box, vec3i(4i, 1i, 4i)),
        );
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_3d_i32() -> vec2i {
    let inverted = Box_3d_i32(vec3i(6i, 2i, 2i), vec3i(2i, 6i, 6i));
    return vec2i(
            box_point_side_3d_i32(box_empty_3d_i32(), vec3i(4i)),
            box_point_side_3d_i32(inverted, vec3i(4i)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_3d_i32() -> vec3i {
    let single = Box_3d_i32(vec3i(3i), vec3i(3i));
    let flat = Box_3d_i32(vec3i(3i, 2i, 2i), vec3i(3i, 6i, 6i));
    return vec3i(
            box_point_side_3d_i32(single, vec3i(3i)),
            box_point_side_3d_i32(flat, vec3i(3i, 4i, 4i)),
            box_point_side_3d_i32(flat, vec3i(4i, 4i, 4i)),
        );
}

// A box from 2 to 6 on every axis. Results: the centre, a point on one side,
// a corner, and a point beyond one side.
@expects(vec4i(-1i, 0i, 0i, 1i))
fn test_box_point_side_3d_u32() -> vec4i {
    let box = Box_3d_u32(vec3u(2u), vec3u(6u));
    return vec4i(
            box_point_side_3d_u32(box, vec3u(4u)),
            box_point_side_3d_u32(box, vec3u(6u, 4u, 4u)),
            box_point_side_3d_u32(box, vec3u(2u)),
            box_point_side_3d_u32(box, vec3u(4u, 7u, 4u)),
        );
}

// Both points are outside: the first on every axis, the second just below
// the box on one axis while between its bounds on the others.
@expects(vec2i(1i))
fn test_box_point_side_outside_3d_u32() -> vec2i {
    let box = Box_3d_u32(vec3u(2u), vec3u(6u));
    return vec2i(
            box_point_side_3d_u32(box, vec3u(9u)),
            box_point_side_3d_u32(box, vec3u(4u, 1u, 4u)),
        );
}

// Empty boxes return 1 (outside). Check `box_empty` and a box with low above
// high only on the first axis. The point lies between the bounds on the
// remaining axes, which must not make the box count as non-empty.
@expects(vec2i(1i))
fn test_box_point_side_empty_3d_u32() -> vec2i {
    let inverted = Box_3d_u32(vec3u(6u, 2u, 2u), vec3u(2u, 6u, 6u));
    return vec2i(
            box_point_side_3d_u32(box_empty_3d_u32(), vec3u(4u)),
            box_point_side_3d_u32(inverted, vec3u(4u)),
        );
}

// A box with zero width on any axis has no strict interior. Check a
// single-point box at that point, a flat box at its middle, and a point
// beside the flat box.
@expects(vec3i(0i, 0i, 1i))
fn test_box_point_side_flat_3d_u32() -> vec3i {
    let single = Box_3d_u32(vec3u(3u), vec3u(3u));
    let flat = Box_3d_u32(vec3u(3u, 2u, 2u), vec3u(3u, 6u, 6u));
    return vec3i(
            box_point_side_3d_u32(single, vec3u(3u)),
            box_point_side_3d_u32(flat, vec3u(3u, 4u, 4u)),
            box_point_side_3d_u32(flat, vec3u(4u, 4u, 4u)),
        );
}

// Even adjacent float values must stay distinguishable at the boundary 1.
// Check 1 - 2^-24, 1, and 1 + 2^-23: respectively one ULP inside, on the
// boundary, and one ULP outside.
@expects(vec3i(-1i, 0i, 1i))
fn test_box_point_side_one_ulp_2d_f32() -> vec3i {
    let box = Box_2d_f32(vec2f(-1.0), vec2f(1.0));
    return vec3i(
            box_point_side_2d_f32(box, vec2f(0.9999999403953552, 0.0)),
            box_point_side_2d_f32(box, vec2f(1.0, 0.0)),
            box_point_side_2d_f32(box, vec2f(1.0000001192092896, 0.0)),
        );
}

// Boxes span the full `u32` and `i32` ranges on every axis. Check the unsigned
// lower boundary and signed upper boundary, each followed by a point one
// coordinate step inside the bounds.
@expects(vec4i(0i, -1i, 0i, -1i))
fn test_box_point_side_extremes() -> vec4i {
    let all_u = Box_2d_u32(vec2u(0u), vec2u(4294967295u));
    let all_i = Box_3d_i32(vec3i(-2147483647i - 1i), vec3i(2147483647i));
    return vec4i(
            box_point_side_2d_u32(all_u, vec2u(0u, 5u)),
            box_point_side_2d_u32(all_u, vec2u(1u, 4294967294u)),
            box_point_side_3d_i32(all_i, vec3i(0i, 2147483647i, 0i)),
            box_point_side_3d_i32(all_i, vec3i(-2147483647i, 0i, 2147483646i)),
        );
}
