// Generated from src/shaders/geom/box_intersection.test.wesl.j2. Do not edit.
// Test the shared bounds of overlapping, touching, separated and empty boxes
// for every supported box type, including coordinates at the type limits.

import nibe_gpu::geom::box::{
    Box_2d_f32,
    box_empty_2d_f32,
    box_intersection_2d_f32,
    box_is_empty_2d_f32
};

import nibe_gpu::geom::box::{
    Box_2d_i32,
    box_empty_2d_i32,
    box_intersection_2d_i32,
    box_is_empty_2d_i32
};

import nibe_gpu::geom::box::{
    Box_2d_u32,
    box_empty_2d_u32,
    box_intersection_2d_u32,
    box_is_empty_2d_u32
};

import nibe_gpu::geom::box::{
    Box_3d_f32,
    box_empty_3d_f32,
    box_intersection_3d_f32,
    box_is_empty_3d_f32
};

import nibe_gpu::geom::box::{
    Box_3d_i32,
    box_empty_3d_i32,
    box_intersection_3d_i32,
    box_is_empty_3d_i32
};

import nibe_gpu::geom::box::{
    Box_3d_u32,
    box_empty_3d_u32,
    box_intersection_3d_u32,
    box_is_empty_3d_u32
};

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2f() -> Box_2d_f32 {
    return Box_2d_f32(vec2f(0.0, 3.0), vec2f(4.0, 8.0));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_2d_f32() -> vec4<bool> {
    let other = Box_2d_f32(vec2f(2.0, 1.0), vec2f(7.0, 5.0));
    let overlap = box_intersection_2d_f32(sample_vec2f(), other);
    let face = Box_2d_f32(vec2f(4.0, 0.0), vec2f(6.0, 20.0));
    let flat = box_intersection_2d_f32(face, sample_vec2f());
    return vec4(
            all(overlap.low == vec2f(2.0, 3.0)),
            all(overlap.high == vec2f(4.0, 5.0)),
            all(flat.low == vec2f(4.0, 3.0)),
            all(flat.high == vec2f(4.0, 8.0)) && !box_is_empty_2d_f32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_2d_f32() -> vec4<bool> {
    let everything = Box_2d_f32(
            vec2f(-bitcast<f32>(0x7f7fffffu)),
            vec2f(bitcast<f32>(0x7f7fffffu)),
        );
    let apart = Box_2d_f32(vec2f(5.0, 0.0), vec2f(6.0, 20.0));
    let inverted = Box_2d_f32(vec2f(1.0, 9.0), vec2f(5.0, 2.0));
    return vec4(
            box_is_empty_2d_f32(box_intersection_2d_f32(sample_vec2f(), apart)),
            box_is_empty_2d_f32(box_intersection_2d_f32(apart, sample_vec2f())),
            box_is_empty_2d_f32(box_intersection_2d_f32(box_empty_2d_f32(), everything)),
            box_is_empty_2d_f32(box_intersection_2d_f32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_2d_f32() -> vec4<bool> {
    let everything = Box_2d_f32(
            vec2f(-bitcast<f32>(0x7f7fffffu)),
            vec2f(bitcast<f32>(0x7f7fffffu)),
        );
    let same = box_intersection_2d_f32(everything, everything);
    let clipped = box_intersection_2d_f32(everything, sample_vec2f());
    return vec4(
            all(same.low == vec2f(-bitcast<f32>(0x7f7fffffu))),
            all(same.high == vec2f(bitcast<f32>(0x7f7fffffu))),
            all(clipped.low == vec2f(0.0, 3.0)),
            all(clipped.high == vec2f(4.0, 8.0)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2i() -> Box_2d_i32 {
    return Box_2d_i32(vec2i(0i, 3i), vec2i(4i, 8i));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_2d_i32() -> vec4<bool> {
    let other = Box_2d_i32(vec2i(2i, 1i), vec2i(7i, 5i));
    let overlap = box_intersection_2d_i32(sample_vec2i(), other);
    let face = Box_2d_i32(vec2i(4i, 0i), vec2i(6i, 20i));
    let flat = box_intersection_2d_i32(face, sample_vec2i());
    return vec4(
            all(overlap.low == vec2i(2i, 3i)),
            all(overlap.high == vec2i(4i, 5i)),
            all(flat.low == vec2i(4i, 3i)),
            all(flat.high == vec2i(4i, 8i)) && !box_is_empty_2d_i32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_2d_i32() -> vec4<bool> {
    let everything = Box_2d_i32(vec2i((-2147483647i - 1i)), vec2i(2147483647i));
    let apart = Box_2d_i32(vec2i(5i, 0i), vec2i(6i, 20i));
    let inverted = Box_2d_i32(vec2i(1i, 9i), vec2i(5i, 2i));
    return vec4(
            box_is_empty_2d_i32(box_intersection_2d_i32(sample_vec2i(), apart)),
            box_is_empty_2d_i32(box_intersection_2d_i32(apart, sample_vec2i())),
            box_is_empty_2d_i32(box_intersection_2d_i32(box_empty_2d_i32(), everything)),
            box_is_empty_2d_i32(box_intersection_2d_i32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_2d_i32() -> vec4<bool> {
    let everything = Box_2d_i32(vec2i((-2147483647i - 1i)), vec2i(2147483647i));
    let same = box_intersection_2d_i32(everything, everything);
    let clipped = box_intersection_2d_i32(everything, sample_vec2i());
    return vec4(
            all(same.low == vec2i((-2147483647i - 1i))),
            all(same.high == vec2i(2147483647i)),
            all(clipped.low == vec2i(0i, 3i)),
            all(clipped.high == vec2i(4i, 8i)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2u() -> Box_2d_u32 {
    return Box_2d_u32(vec2u(0u, 3u), vec2u(4u, 8u));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_2d_u32() -> vec4<bool> {
    let other = Box_2d_u32(vec2u(2u, 1u), vec2u(7u, 5u));
    let overlap = box_intersection_2d_u32(sample_vec2u(), other);
    let face = Box_2d_u32(vec2u(4u, 0u), vec2u(6u, 20u));
    let flat = box_intersection_2d_u32(face, sample_vec2u());
    return vec4(
            all(overlap.low == vec2u(2u, 3u)),
            all(overlap.high == vec2u(4u, 5u)),
            all(flat.low == vec2u(4u, 3u)),
            all(flat.high == vec2u(4u, 8u)) && !box_is_empty_2d_u32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_2d_u32() -> vec4<bool> {
    let everything = Box_2d_u32(vec2u(0u), vec2u(4294967295u));
    let apart = Box_2d_u32(vec2u(5u, 0u), vec2u(6u, 20u));
    let inverted = Box_2d_u32(vec2u(1u, 9u), vec2u(5u, 2u));
    return vec4(
            box_is_empty_2d_u32(box_intersection_2d_u32(sample_vec2u(), apart)),
            box_is_empty_2d_u32(box_intersection_2d_u32(apart, sample_vec2u())),
            box_is_empty_2d_u32(box_intersection_2d_u32(box_empty_2d_u32(), everything)),
            box_is_empty_2d_u32(box_intersection_2d_u32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_2d_u32() -> vec4<bool> {
    let everything = Box_2d_u32(vec2u(0u), vec2u(4294967295u));
    let same = box_intersection_2d_u32(everything, everything);
    let clipped = box_intersection_2d_u32(everything, sample_vec2u());
    return vec4(
            all(same.low == vec2u(0u)),
            all(same.high == vec2u(4294967295u)),
            all(clipped.low == vec2u(0u, 3u)),
            all(clipped.high == vec2u(4u, 8u)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3f() -> Box_3d_f32 {
    return Box_3d_f32(vec3f(0.0, 3.0, 5.0), vec3f(4.0, 8.0, 9.0));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_3d_f32() -> vec4<bool> {
    let other = Box_3d_f32(vec3f(2.0, 1.0, 6.0), vec3f(7.0, 5.0, 12.0));
    let overlap = box_intersection_3d_f32(sample_vec3f(), other);
    let face = Box_3d_f32(vec3f(4.0, 0.0, 0.0), vec3f(6.0, 20.0, 20.0));
    let flat = box_intersection_3d_f32(face, sample_vec3f());
    return vec4(
            all(overlap.low == vec3f(2.0, 3.0, 6.0)),
            all(overlap.high == vec3f(4.0, 5.0, 9.0)),
            all(flat.low == vec3f(4.0, 3.0, 5.0)),
            all(flat.high == vec3f(4.0, 8.0, 9.0)) && !box_is_empty_3d_f32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_3d_f32() -> vec4<bool> {
    let everything = Box_3d_f32(
            vec3f(-bitcast<f32>(0x7f7fffffu)),
            vec3f(bitcast<f32>(0x7f7fffffu)),
        );
    let apart = Box_3d_f32(vec3f(5.0, 0.0, 0.0), vec3f(6.0, 20.0, 20.0));
    let inverted = Box_3d_f32(vec3f(1.0, 9.0, 1.0), vec3f(5.0, 2.0, 5.0));
    return vec4(
            box_is_empty_3d_f32(box_intersection_3d_f32(sample_vec3f(), apart)),
            box_is_empty_3d_f32(box_intersection_3d_f32(apart, sample_vec3f())),
            box_is_empty_3d_f32(box_intersection_3d_f32(box_empty_3d_f32(), everything)),
            box_is_empty_3d_f32(box_intersection_3d_f32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_3d_f32() -> vec4<bool> {
    let everything = Box_3d_f32(
            vec3f(-bitcast<f32>(0x7f7fffffu)),
            vec3f(bitcast<f32>(0x7f7fffffu)),
        );
    let same = box_intersection_3d_f32(everything, everything);
    let clipped = box_intersection_3d_f32(everything, sample_vec3f());
    return vec4(
            all(same.low == vec3f(-bitcast<f32>(0x7f7fffffu))),
            all(same.high == vec3f(bitcast<f32>(0x7f7fffffu))),
            all(clipped.low == vec3f(0.0, 3.0, 5.0)),
            all(clipped.high == vec3f(4.0, 8.0, 9.0)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3i() -> Box_3d_i32 {
    return Box_3d_i32(vec3i(0i, 3i, 5i), vec3i(4i, 8i, 9i));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_3d_i32() -> vec4<bool> {
    let other = Box_3d_i32(vec3i(2i, 1i, 6i), vec3i(7i, 5i, 12i));
    let overlap = box_intersection_3d_i32(sample_vec3i(), other);
    let face = Box_3d_i32(vec3i(4i, 0i, 0i), vec3i(6i, 20i, 20i));
    let flat = box_intersection_3d_i32(face, sample_vec3i());
    return vec4(
            all(overlap.low == vec3i(2i, 3i, 6i)),
            all(overlap.high == vec3i(4i, 5i, 9i)),
            all(flat.low == vec3i(4i, 3i, 5i)),
            all(flat.high == vec3i(4i, 8i, 9i)) && !box_is_empty_3d_i32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_3d_i32() -> vec4<bool> {
    let everything = Box_3d_i32(vec3i((-2147483647i - 1i)), vec3i(2147483647i));
    let apart = Box_3d_i32(vec3i(5i, 0i, 0i), vec3i(6i, 20i, 20i));
    let inverted = Box_3d_i32(vec3i(1i, 9i, 1i), vec3i(5i, 2i, 5i));
    return vec4(
            box_is_empty_3d_i32(box_intersection_3d_i32(sample_vec3i(), apart)),
            box_is_empty_3d_i32(box_intersection_3d_i32(apart, sample_vec3i())),
            box_is_empty_3d_i32(box_intersection_3d_i32(box_empty_3d_i32(), everything)),
            box_is_empty_3d_i32(box_intersection_3d_i32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_3d_i32() -> vec4<bool> {
    let everything = Box_3d_i32(vec3i((-2147483647i - 1i)), vec3i(2147483647i));
    let same = box_intersection_3d_i32(everything, everything);
    let clipped = box_intersection_3d_i32(everything, sample_vec3i());
    return vec4(
            all(same.low == vec3i((-2147483647i - 1i))),
            all(same.high == vec3i(2147483647i)),
            all(clipped.low == vec3i(0i, 3i, 5i)),
            all(clipped.high == vec3i(4i, 8i, 9i)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3u() -> Box_3d_u32 {
    return Box_3d_u32(vec3u(0u, 3u, 5u), vec3u(4u, 8u, 9u));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_3d_u32() -> vec4<bool> {
    let other = Box_3d_u32(vec3u(2u, 1u, 6u), vec3u(7u, 5u, 12u));
    let overlap = box_intersection_3d_u32(sample_vec3u(), other);
    let face = Box_3d_u32(vec3u(4u, 0u, 0u), vec3u(6u, 20u, 20u));
    let flat = box_intersection_3d_u32(face, sample_vec3u());
    return vec4(
            all(overlap.low == vec3u(2u, 3u, 6u)),
            all(overlap.high == vec3u(4u, 5u, 9u)),
            all(flat.low == vec3u(4u, 3u, 5u)),
            all(flat.high == vec3u(4u, 8u, 9u)) && !box_is_empty_3d_u32(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_3d_u32() -> vec4<bool> {
    let everything = Box_3d_u32(vec3u(0u), vec3u(4294967295u));
    let apart = Box_3d_u32(vec3u(5u, 0u, 0u), vec3u(6u, 20u, 20u));
    let inverted = Box_3d_u32(vec3u(1u, 9u, 1u), vec3u(5u, 2u, 5u));
    return vec4(
            box_is_empty_3d_u32(box_intersection_3d_u32(sample_vec3u(), apart)),
            box_is_empty_3d_u32(box_intersection_3d_u32(apart, sample_vec3u())),
            box_is_empty_3d_u32(box_intersection_3d_u32(box_empty_3d_u32(), everything)),
            box_is_empty_3d_u32(box_intersection_3d_u32(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_3d_u32() -> vec4<bool> {
    let everything = Box_3d_u32(vec3u(0u), vec3u(4294967295u));
    let same = box_intersection_3d_u32(everything, everything);
    let clipped = box_intersection_3d_u32(everything, sample_vec3u());
    return vec4(
            all(same.low == vec3u(0u)),
            all(same.high == vec3u(4294967295u)),
            all(clipped.low == vec3u(0u, 3u, 5u)),
            all(clipped.high == vec3u(4u, 8u, 9u)),
        );
}
