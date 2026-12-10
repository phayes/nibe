// Generated from src/shaders/geom/box_intersection.test.wesl.j2. Do not edit.
// Test the shared bounds of overlapping, touching, separated and empty boxes
// for every supported box type, including coordinates at the type limits.

import nibe_gpu::geom::box::{
    Box_vec2f,
    box_empty_vec2f,
    box_intersection_vec2f,
    box_is_empty_vec2f
};

import nibe_gpu::geom::box::{
    Box_vec2i,
    box_empty_vec2i,
    box_intersection_vec2i,
    box_is_empty_vec2i
};

import nibe_gpu::geom::box::{
    Box_vec2u,
    box_empty_vec2u,
    box_intersection_vec2u,
    box_is_empty_vec2u
};

import nibe_gpu::geom::box::{
    Box_vec3f,
    box_empty_vec3f,
    box_intersection_vec3f,
    box_is_empty_vec3f
};

import nibe_gpu::geom::box::{
    Box_vec3i,
    box_empty_vec3i,
    box_intersection_vec3i,
    box_is_empty_vec3i
};

import nibe_gpu::geom::box::{
    Box_vec3u,
    box_empty_vec3u,
    box_intersection_vec3u,
    box_is_empty_vec3u
};

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2f() -> Box_vec2f {
    return Box_vec2f(vec2f(0.0, 3.0), vec2f(4.0, 8.0));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec2f() -> vec4<bool> {
    let other = Box_vec2f(vec2f(2.0, 1.0), vec2f(7.0, 5.0));
    let overlap = box_intersection_vec2f(sample_vec2f(), other);
    let face = Box_vec2f(vec2f(4.0, 0.0), vec2f(6.0, 20.0));
    let flat = box_intersection_vec2f(face, sample_vec2f());
    return vec4(
            all(overlap.low == vec2f(2.0, 3.0)),
            all(overlap.high == vec2f(4.0, 5.0)),
            all(flat.low == vec2f(4.0, 3.0)),
            all(flat.high == vec2f(4.0, 8.0)) && !box_is_empty_vec2f(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec2f() -> vec4<bool> {
    let everything = Box_vec2f(vec2f(-bitcast<f32>(0x7f7fffffu)), vec2f(bitcast<f32>(0x7f7fffffu)));
    let apart = Box_vec2f(vec2f(5.0, 0.0), vec2f(6.0, 20.0));
    let inverted = Box_vec2f(vec2f(1.0, 9.0), vec2f(5.0, 2.0));
    return vec4(
            box_is_empty_vec2f(box_intersection_vec2f(sample_vec2f(), apart)),
            box_is_empty_vec2f(box_intersection_vec2f(apart, sample_vec2f())),
            box_is_empty_vec2f(box_intersection_vec2f(box_empty_vec2f(), everything)),
            box_is_empty_vec2f(box_intersection_vec2f(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec2f() -> vec4<bool> {
    let everything = Box_vec2f(vec2f(-bitcast<f32>(0x7f7fffffu)), vec2f(bitcast<f32>(0x7f7fffffu)));
    let same = box_intersection_vec2f(everything, everything);
    let clipped = box_intersection_vec2f(everything, sample_vec2f());
    return vec4(
            all(same.low == vec2f(-bitcast<f32>(0x7f7fffffu))),
            all(same.high == vec2f(bitcast<f32>(0x7f7fffffu))),
            all(clipped.low == vec2f(0.0, 3.0)),
            all(clipped.high == vec2f(4.0, 8.0)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2i() -> Box_vec2i {
    return Box_vec2i(vec2i(0i, 3i), vec2i(4i, 8i));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec2i() -> vec4<bool> {
    let other = Box_vec2i(vec2i(2i, 1i), vec2i(7i, 5i));
    let overlap = box_intersection_vec2i(sample_vec2i(), other);
    let face = Box_vec2i(vec2i(4i, 0i), vec2i(6i, 20i));
    let flat = box_intersection_vec2i(face, sample_vec2i());
    return vec4(
            all(overlap.low == vec2i(2i, 3i)),
            all(overlap.high == vec2i(4i, 5i)),
            all(flat.low == vec2i(4i, 3i)),
            all(flat.high == vec2i(4i, 8i)) && !box_is_empty_vec2i(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec2i() -> vec4<bool> {
    let everything = Box_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i));
    let apart = Box_vec2i(vec2i(5i, 0i), vec2i(6i, 20i));
    let inverted = Box_vec2i(vec2i(1i, 9i), vec2i(5i, 2i));
    return vec4(
            box_is_empty_vec2i(box_intersection_vec2i(sample_vec2i(), apart)),
            box_is_empty_vec2i(box_intersection_vec2i(apart, sample_vec2i())),
            box_is_empty_vec2i(box_intersection_vec2i(box_empty_vec2i(), everything)),
            box_is_empty_vec2i(box_intersection_vec2i(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec2i() -> vec4<bool> {
    let everything = Box_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i));
    let same = box_intersection_vec2i(everything, everything);
    let clipped = box_intersection_vec2i(everything, sample_vec2i());
    return vec4(
            all(same.low == vec2i((-2147483647i - 1i))),
            all(same.high == vec2i(2147483647i)),
            all(clipped.low == vec2i(0i, 3i)),
            all(clipped.high == vec2i(4i, 8i)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec2u() -> Box_vec2u {
    return Box_vec2u(vec2u(0u, 3u), vec2u(4u, 8u));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec2u() -> vec4<bool> {
    let other = Box_vec2u(vec2u(2u, 1u), vec2u(7u, 5u));
    let overlap = box_intersection_vec2u(sample_vec2u(), other);
    let face = Box_vec2u(vec2u(4u, 0u), vec2u(6u, 20u));
    let flat = box_intersection_vec2u(face, sample_vec2u());
    return vec4(
            all(overlap.low == vec2u(2u, 3u)),
            all(overlap.high == vec2u(4u, 5u)),
            all(flat.low == vec2u(4u, 3u)),
            all(flat.high == vec2u(4u, 8u)) && !box_is_empty_vec2u(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec2u() -> vec4<bool> {
    let everything = Box_vec2u(vec2u(0u), vec2u(4294967295u));
    let apart = Box_vec2u(vec2u(5u, 0u), vec2u(6u, 20u));
    let inverted = Box_vec2u(vec2u(1u, 9u), vec2u(5u, 2u));
    return vec4(
            box_is_empty_vec2u(box_intersection_vec2u(sample_vec2u(), apart)),
            box_is_empty_vec2u(box_intersection_vec2u(apart, sample_vec2u())),
            box_is_empty_vec2u(box_intersection_vec2u(box_empty_vec2u(), everything)),
            box_is_empty_vec2u(box_intersection_vec2u(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec2u() -> vec4<bool> {
    let everything = Box_vec2u(vec2u(0u), vec2u(4294967295u));
    let same = box_intersection_vec2u(everything, everything);
    let clipped = box_intersection_vec2u(everything, sample_vec2u());
    return vec4(
            all(same.low == vec2u(0u)),
            all(same.high == vec2u(4294967295u)),
            all(clipped.low == vec2u(0u, 3u)),
            all(clipped.high == vec2u(4u, 8u)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3f() -> Box_vec3f {
    return Box_vec3f(vec3f(0.0, 3.0, 5.0), vec3f(4.0, 8.0, 9.0));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec3f() -> vec4<bool> {
    let other = Box_vec3f(vec3f(2.0, 1.0, 6.0), vec3f(7.0, 5.0, 12.0));
    let overlap = box_intersection_vec3f(sample_vec3f(), other);
    let face = Box_vec3f(vec3f(4.0, 0.0, 0.0), vec3f(6.0, 20.0, 20.0));
    let flat = box_intersection_vec3f(face, sample_vec3f());
    return vec4(
            all(overlap.low == vec3f(2.0, 3.0, 6.0)),
            all(overlap.high == vec3f(4.0, 5.0, 9.0)),
            all(flat.low == vec3f(4.0, 3.0, 5.0)),
            all(flat.high == vec3f(4.0, 8.0, 9.0)) && !box_is_empty_vec3f(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec3f() -> vec4<bool> {
    let everything = Box_vec3f(vec3f(-bitcast<f32>(0x7f7fffffu)), vec3f(bitcast<f32>(0x7f7fffffu)));
    let apart = Box_vec3f(vec3f(5.0, 0.0, 0.0), vec3f(6.0, 20.0, 20.0));
    let inverted = Box_vec3f(vec3f(1.0, 9.0, 1.0), vec3f(5.0, 2.0, 5.0));
    return vec4(
            box_is_empty_vec3f(box_intersection_vec3f(sample_vec3f(), apart)),
            box_is_empty_vec3f(box_intersection_vec3f(apart, sample_vec3f())),
            box_is_empty_vec3f(box_intersection_vec3f(box_empty_vec3f(), everything)),
            box_is_empty_vec3f(box_intersection_vec3f(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec3f() -> vec4<bool> {
    let everything = Box_vec3f(vec3f(-bitcast<f32>(0x7f7fffffu)), vec3f(bitcast<f32>(0x7f7fffffu)));
    let same = box_intersection_vec3f(everything, everything);
    let clipped = box_intersection_vec3f(everything, sample_vec3f());
    return vec4(
            all(same.low == vec3f(-bitcast<f32>(0x7f7fffffu))),
            all(same.high == vec3f(bitcast<f32>(0x7f7fffffu))),
            all(clipped.low == vec3f(0.0, 3.0, 5.0)),
            all(clipped.high == vec3f(4.0, 8.0, 9.0)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3i() -> Box_vec3i {
    return Box_vec3i(vec3i(0i, 3i, 5i), vec3i(4i, 8i, 9i));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec3i() -> vec4<bool> {
    let other = Box_vec3i(vec3i(2i, 1i, 6i), vec3i(7i, 5i, 12i));
    let overlap = box_intersection_vec3i(sample_vec3i(), other);
    let face = Box_vec3i(vec3i(4i, 0i, 0i), vec3i(6i, 20i, 20i));
    let flat = box_intersection_vec3i(face, sample_vec3i());
    return vec4(
            all(overlap.low == vec3i(2i, 3i, 6i)),
            all(overlap.high == vec3i(4i, 5i, 9i)),
            all(flat.low == vec3i(4i, 3i, 5i)),
            all(flat.high == vec3i(4i, 8i, 9i)) && !box_is_empty_vec3i(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec3i() -> vec4<bool> {
    let everything = Box_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i));
    let apart = Box_vec3i(vec3i(5i, 0i, 0i), vec3i(6i, 20i, 20i));
    let inverted = Box_vec3i(vec3i(1i, 9i, 1i), vec3i(5i, 2i, 5i));
    return vec4(
            box_is_empty_vec3i(box_intersection_vec3i(sample_vec3i(), apart)),
            box_is_empty_vec3i(box_intersection_vec3i(apart, sample_vec3i())),
            box_is_empty_vec3i(box_intersection_vec3i(box_empty_vec3i(), everything)),
            box_is_empty_vec3i(box_intersection_vec3i(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec3i() -> vec4<bool> {
    let everything = Box_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i));
    let same = box_intersection_vec3i(everything, everything);
    let clipped = box_intersection_vec3i(everything, sample_vec3i());
    return vec4(
            all(same.low == vec3i((-2147483647i - 1i))),
            all(same.high == vec3i(2147483647i)),
            all(clipped.low == vec3i(0i, 3i, 5i)),
            all(clipped.high == vec3i(4i, 8i, 9i)),
        );
}

// Returns a sample box from (0, 3) to (4, 8) in 2D, or from
// (0, 3, 5) to (4, 8, 9) in 3D.
fn sample_vec3u() -> Box_vec3u {
    return Box_vec3u(vec3u(0u, 3u, 5u), vec3u(4u, 8u, 9u));
}

// Check the shared region and the case where one box's high coordinate
// equals the other's low coordinate. That intersection has zero thickness
// for float boxes and one cell of thickness for integer boxes.
@expects(vec4<bool>(true))
fn test_box_intersection_overlap_and_touch_vec3u() -> vec4<bool> {
    let other = Box_vec3u(vec3u(2u, 1u, 6u), vec3u(7u, 5u, 12u));
    let overlap = box_intersection_vec3u(sample_vec3u(), other);
    let face = Box_vec3u(vec3u(4u, 0u, 0u), vec3u(6u, 20u, 20u));
    let flat = box_intersection_vec3u(face, sample_vec3u());
    return vec4(
            all(overlap.low == vec3u(2u, 3u, 6u)),
            all(overlap.high == vec3u(4u, 5u, 9u)),
            all(flat.low == vec3u(4u, 3u, 5u)),
            all(flat.high == vec3u(4u, 8u, 9u)) && !box_is_empty_vec3u(flat),
        );
}

// Boxes with no shared points or cells have an empty intersection in either
// argument order. An empty input also makes the result empty, even when only
// one axis has `low` greater than `high`.
@expects(vec4<bool>(true))
fn test_box_intersection_empty_vec3u() -> vec4<bool> {
    let everything = Box_vec3u(vec3u(0u), vec3u(4294967295u));
    let apart = Box_vec3u(vec3u(5u, 0u, 0u), vec3u(6u, 20u, 20u));
    let inverted = Box_vec3u(vec3u(1u, 9u, 1u), vec3u(5u, 2u, 5u));
    return vec4(
            box_is_empty_vec3u(box_intersection_vec3u(sample_vec3u(), apart)),
            box_is_empty_vec3u(box_intersection_vec3u(apart, sample_vec3u())),
            box_is_empty_vec3u(box_intersection_vec3u(box_empty_vec3u(), everything)),
            box_is_empty_vec3u(box_intersection_vec3u(everything, inverted)),
        );
}

// Intersecting with a box that spans the type's coordinate range preserves
// the other box, including when both boxes span that full range.
@expects(vec4<bool>(true))
fn test_box_intersection_full_range_vec3u() -> vec4<bool> {
    let everything = Box_vec3u(vec3u(0u), vec3u(4294967295u));
    let same = box_intersection_vec3u(everything, everything);
    let clipped = box_intersection_vec3u(everything, sample_vec3u());
    return vec4(
            all(same.low == vec3u(0u)),
            all(same.high == vec3u(4294967295u)),
            all(clipped.low == vec3u(0u, 3u, 5u)),
            all(clipped.high == vec3u(4u, 8u, 9u)),
        );
}
