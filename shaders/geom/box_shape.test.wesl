// Generated from src/shaders/geom/box_shape.test.wesl.j2. Do not edit.
// Check box centres, half-extents, construction, padding and transformed
// bounds against hand-calculated values. The expected calculations are exact
// in `f32`, so these tests need no rounding tolerance.

import nibe_gpu::geom::box::{
    Box_vec2f,
    box_centre_vec2f,
    box_contains_point_vec2f,
    box_empty_vec2f,
    box_from_centre_half_extents_vec2f,
    box_half_extents_vec2f,
    box_is_empty_vec2f,
    box_pad_ulp_vec2f,
    box_pad_vec2f,
    box_transform_vec2f
};

import nibe_gpu::geom::box::{
    Box_vec3f,
    box_centre_vec3f,
    box_contains_point_vec3f,
    box_empty_vec3f,
    box_from_centre_half_extents_vec3f,
    box_half_extents_vec3f,
    box_is_empty_vec3f,
    box_pad_ulp_vec3f,
    box_pad_vec3f,
    box_transform_vec3f
};

// Check centres and half-sizes for unequal side lengths, negative coordinates
// and a box containing a single point.
@expects(vec4<bool>(true))
fn test_box_centre_and_half_extents_vec2f() -> vec4<bool> {
    let wide = Box_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 8.0));
    let negative = Box_vec2f(vec2f(-6.0, -1.0), vec2f(-2.0, 7.0));
    let point = Box_vec2f(vec2f(2.0, -4.0), vec2f(2.0, -4.0));
    return vec4(
            all(box_centre_vec2f(wide) == vec2f(3.0, 5.0))
            && all(box_half_extents_vec2f(wide) == vec2f(2.0, 3.0)),
            all(box_centre_vec2f(negative) == vec2f(-4.0, 3.0)),
            all(box_half_extents_vec2f(negative) == vec2f(2.0, 4.0)),
            all(box_centre_vec2f(point) == vec2f(2.0, -4.0))
            && all(box_half_extents_vec2f(point) == vec2f(0.0)),
        );
}

// Check the corners built from a centre and half-extents. A zero half-extent
// makes the box flat along that axis without making it empty.
@expects(vec4<bool>(true))
fn test_box_from_centre_half_extents_vec2f() -> vec4<bool> {
    let box = box_from_centre_half_extents_vec2f(vec2f(3.0, 5.0), vec2f(2.0, 3.0));
    let flat = box_from_centre_half_extents_vec2f(vec2f(-4.0, 3.0), vec2f(0.0, 4.0));
    return vec4(
            all(box.low == vec2f(1.0, 2.0)),
            all(box.high == vec2f(5.0, 8.0)),
            all(flat.low == vec2f(-4.0, -1.0)) && all(flat.high == vec2f(-4.0, 7.0)),
            !box_is_empty_vec2f(flat),
        );
}

// Positive padding expands both sides of each axis by the specified margin.
@expects(vec2<bool>(true))
fn test_box_pad_grows_vec2f() -> vec2<bool> {
    let box = Box_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 8.0));
    let padded = box_pad_vec2f(box, vec2f(1.0, 0.5));
    return vec2(all(padded.low == vec2f(0.0, 1.5)), all(padded.high == vec2f(6.0, 8.5)));
}

// Negative padding shrinks the box. Removing more than its full size on
// any axis makes it empty.
@expects(vec3<bool>(true))
fn test_box_pad_shrinks_vec2f() -> vec3<bool> {
    let box = Box_vec2f(vec2f(1.0, 2.0), vec2f(5.0, 8.0));
    let shrunk = box_pad_vec2f(box, vec2f(-1.0, -2.0));
    let gone = box_pad_vec2f(box, vec2f(-1.0, -3.5));
    return vec3(
            all(shrunk.low == vec2f(2.0, 4.0)),
            all(shrunk.high == vec2f(4.0, 6.0)),
            box_is_empty_vec2f(gone),
        );
}

// Padding preserves empty boxes, even when the margin would otherwise move
// their corners far enough apart to enclose points.
@expects(vec2<bool>(true))
fn test_box_pad_keeps_empty_vec2f() -> vec2<bool> {
    let inverted = Box_vec2f(vec2f(5.0, 0.0), vec2f(4.0, 1.0));
    return vec2(
            box_is_empty_vec2f(box_pad_vec2f(inverted, vec2f(1.0))),
            box_is_empty_vec2f(box_pad_vec2f(box_empty_vec2f(), vec2f(100.0))),
        );
}

// Reinterprets each component of `bits` as a float during test execution.
fn vec2f_from_bits(bits: vec2u) -> vec2f {
    return bitcast<vec2f>(bits);
}

// Check one outward step on each side, including where spacing changes at
// a power of two. In 3D, the flat bounds at zero expand to the smallest
// negative and positive normal values.
@expects(vec2<bool>(true))
fn test_box_pad_ulp_one_step_vec2f() -> vec2<bool> {
    let box = Box_vec2f(vec2f(1.0, -2.0), vec2f(2.0, 4.0));
    let padded = box_pad_ulp_vec2f(box, 1u);
    return vec2(
            all(bitcast<vec2u>(padded.low) == vec2u(0x3f7fffffu, 0xc0000001u)),
            all(bitcast<vec2u>(padded.high) == vec2u(0x40000001u, 0x40800001u)),
        );
}

// Check three outward steps against known result bits, and check that zero
// steps preserve these normal coordinates.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_counts_vec2f() -> vec3<bool> {
    let box = Box_vec2f(vec2f(1.0, -2.0), vec2f(2.0, 4.0));
    let padded = box_pad_ulp_vec2f(box, 3u);
    let same = box_pad_ulp_vec2f(box, 0u);
    return vec3(
            all(bitcast<vec2u>(padded.low) == vec2u(0x3f7ffffdu, 0xc0000003u)),
            all(bitcast<vec2u>(padded.high) == vec2u(0x40000003u, 0x40800003u)),
            all(same.low == box.low) && all(same.high == box.high),
        );
}

// One step of padding includes a previously excluded point one step beyond
// the box. A point two steps beyond it must still be excluded.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_encloses_vec2f() -> vec3<bool> {
    let box = Box_vec2f(vec2f(1.0, -2.0), vec2f(2.0, 4.0));
    let one_out = vec2f_from_bits(vec2u(0x40000001u, 0x40800000u));
    let two_out = vec2f_from_bits(vec2u(0x40000002u, 0x40800000u));
    let padded = box_pad_ulp_vec2f(box, 1u);
    return vec3(
            !box_contains_point_vec2f(box, one_out),
            box_contains_point_vec2f(padded, one_out),
            !box_contains_point_vec2f(padded, two_out),
        );
}

// Check that empty boxes are returned unchanged, including reversed bounds
// only one step apart that would enclose points if their sides were moved
// outward.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_keeps_empty_vec2f() -> vec3<bool> {
    let inverted = Box_vec2f(
            vec2f_from_bits(vec2u(0x3f800000u)),
            vec2f_from_bits(vec2u(0x3f7fffffu)),
        );
    let empty = box_pad_ulp_vec2f(box_empty_vec2f(), 3u);
    return vec3(
            box_is_empty_vec2f(box_pad_ulp_vec2f(inverted, 1u)),
            all(bitcast<vec2u>(empty.low) == vec2u(0x7f7fffffu)),
            all(bitcast<vec2u>(empty.high) == vec2u(0xff7fffffu)),
        );
}

// Check centres and half-sizes for unequal side lengths, negative coordinates
// and a box containing a single point.
@expects(vec4<bool>(true))
fn test_box_centre_and_half_extents_vec3f() -> vec4<bool> {
    let wide = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let negative = Box_vec3f(vec3f(-6.0, -1.0, -3.0), vec3f(-2.0, 7.0, -3.0));
    let point = Box_vec3f(vec3f(2.0, -4.0, 7.0), vec3f(2.0, -4.0, 7.0));
    return vec4(
            all(box_centre_vec3f(wide) == vec3f(3.0, 5.0, 3.5))
            && all(box_half_extents_vec3f(wide) == vec3f(2.0, 3.0, 0.5)),
            all(box_centre_vec3f(negative) == vec3f(-4.0, 3.0, -3.0)),
            all(box_half_extents_vec3f(negative) == vec3f(2.0, 4.0, 0.0)),
            all(box_centre_vec3f(point) == vec3f(2.0, -4.0, 7.0))
            && all(box_half_extents_vec3f(point) == vec3f(0.0)),
        );
}

// Check the corners built from a centre and half-extents. A zero half-extent
// makes the box flat along that axis without making it empty.
@expects(vec4<bool>(true))
fn test_box_from_centre_half_extents_vec3f() -> vec4<bool> {
    let box = box_from_centre_half_extents_vec3f(vec3f(3.0, 5.0, 3.5), vec3f(2.0, 3.0, 0.5));
    let flat = box_from_centre_half_extents_vec3f(vec3f(-4.0, 3.0, -3.0), vec3f(0.0, 4.0, 0.0));
    return vec4(
            all(box.low == vec3f(1.0, 2.0, 3.0)),
            all(box.high == vec3f(5.0, 8.0, 4.0)),
            all(flat.low == vec3f(-4.0, -1.0, -3.0)) && all(flat.high == vec3f(-4.0, 7.0, -3.0)),
            !box_is_empty_vec3f(flat),
        );
}

// Positive padding expands both sides of each axis by the specified margin.
@expects(vec2<bool>(true))
fn test_box_pad_grows_vec3f() -> vec2<bool> {
    let box = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let padded = box_pad_vec3f(box, vec3f(1.0, 0.5, 2.0));
    return vec2(all(padded.low == vec3f(0.0, 1.5, 1.0)), all(padded.high == vec3f(6.0, 8.5, 6.0)));
}

// Negative padding shrinks the box. Removing more than its full size on
// any axis makes it empty.
@expects(vec3<bool>(true))
fn test_box_pad_shrinks_vec3f() -> vec3<bool> {
    let box = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let shrunk = box_pad_vec3f(box, vec3f(-1.0, -2.0, 0.0));
    let gone = box_pad_vec3f(box, vec3f(-1.0, -3.5, -1.0));
    return vec3(
            all(shrunk.low == vec3f(2.0, 4.0, 3.0)),
            all(shrunk.high == vec3f(4.0, 6.0, 4.0)),
            box_is_empty_vec3f(gone),
        );
}

// Padding preserves empty boxes, even when the margin would otherwise move
// their corners far enough apart to enclose points.
@expects(vec2<bool>(true))
fn test_box_pad_keeps_empty_vec3f() -> vec2<bool> {
    let inverted = Box_vec3f(vec3f(5.0, 0.0, 0.0), vec3f(4.0, 1.0, 1.0));
    return vec2(
            box_is_empty_vec3f(box_pad_vec3f(inverted, vec3f(1.0))),
            box_is_empty_vec3f(box_pad_vec3f(box_empty_vec3f(), vec3f(100.0))),
        );
}

// Reinterprets each component of `bits` as a float during test execution.
fn vec3f_from_bits(bits: vec3u) -> vec3f {
    return bitcast<vec3f>(bits);
}

// Check one outward step on each side, including where spacing changes at
// a power of two. In 3D, the flat bounds at zero expand to the smallest
// negative and positive normal values.
@expects(vec2<bool>(true))
fn test_box_pad_ulp_one_step_vec3f() -> vec2<bool> {
    let box = Box_vec3f(vec3f(1.0, -2.0, 0.0), vec3f(2.0, 4.0, 0.0));
    let padded = box_pad_ulp_vec3f(box, 1u);
    return vec2(
            all(bitcast<vec3u>(padded.low) == vec3u(0x3f7fffffu, 0xc0000001u, 0x80800000u)),
            all(bitcast<vec3u>(padded.high) == vec3u(0x40000001u, 0x40800001u, 0x00800000u)),
        );
}

// Check three outward steps against known result bits, and check that zero
// steps preserve these normal coordinates.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_counts_vec3f() -> vec3<bool> {
    let box = Box_vec3f(vec3f(1.0, -2.0, 3.0), vec3f(2.0, 4.0, 5.0));
    let padded = box_pad_ulp_vec3f(box, 3u);
    let same = box_pad_ulp_vec3f(box, 0u);
    return vec3(
            all(bitcast<vec3u>(padded.low) == vec3u(0x3f7ffffdu, 0xc0000003u, 0x403ffffdu)),
            all(bitcast<vec3u>(padded.high) == vec3u(0x40000003u, 0x40800003u, 0x40a00003u)),
            all(same.low == box.low) && all(same.high == box.high),
        );
}

// One step of padding includes a previously excluded point one step beyond
// the box. A point two steps beyond it must still be excluded.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_encloses_vec3f() -> vec3<bool> {
    let box = Box_vec3f(vec3f(1.0, -2.0, 3.0), vec3f(2.0, 4.0, 5.0));
    let one_out = vec3f_from_bits(vec3u(0x40000001u, 0x40800000u, 0x40a00000u));
    let two_out = vec3f_from_bits(vec3u(0x40000002u, 0x40800000u, 0x40a00000u));
    let padded = box_pad_ulp_vec3f(box, 1u);
    return vec3(
            !box_contains_point_vec3f(box, one_out),
            box_contains_point_vec3f(padded, one_out),
            !box_contains_point_vec3f(padded, two_out),
        );
}

// Check that empty boxes are returned unchanged, including reversed bounds
// only one step apart that would enclose points if their sides were moved
// outward.
@expects(vec3<bool>(true))
fn test_box_pad_ulp_keeps_empty_vec3f() -> vec3<bool> {
    let inverted = Box_vec3f(
            vec3f_from_bits(vec3u(0x3f800000u)),
            vec3f_from_bits(vec3u(0x3f7fffffu)),
        );
    let empty = box_pad_ulp_vec3f(box_empty_vec3f(), 3u);
    return vec3(
            box_is_empty_vec3f(box_pad_ulp_vec3f(inverted, 1u)),
            all(bitcast<vec3u>(empty.low) == vec3u(0x7f7fffffu)),
            all(bitcast<vec3u>(empty.high) == vec3u(0xff7fffffu)),
        );
}

// Check the bounds after slanting, scaling and moving a 3D box. The expected
// corners also catch a mix-up between matrix rows and columns.
@expects(vec2<bool>(true))
fn test_box_transform_shear_vec3f() -> vec2<bool> {
    let box = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let linear = mat3x3f(
            vec3f(2.0, 0.0, 1.0),
            vec3f(-1.0, 3.0, 0.0),
            vec3f(0.0, 0.0, -2.0),
        );
    let mapped = box_transform_vec3f(box, linear, vec3f(10.0, 20.0, 30.0));
    return vec2(
            all(mapped.low == vec3f(4.0, 26.0, 23.0)),
            all(mapped.high == vec3f(18.0, 44.0, 29.0)),
        );
}

@expects(vec2<bool>(true))
fn test_box_transform_shear_vec2f() -> vec2<bool> {
    let box = Box_vec2f(vec2f(1.0, -2.0), vec2f(3.0, 4.0));
    let linear = mat2x2f(
            vec2f(1.0, 2.0),
            vec2f(-3.0, 0.5),
        );
    let mapped = box_transform_vec2f(box, linear, vec2f(-1.0, 5.0));
    return vec2(all(mapped.low == vec2f(-12.0, 6.0)), all(mapped.high == vec2f(8.0, 13.0)));
}

// An identity transform leaves the corners unchanged, even near `1e7`,
// where `f32` represents these corners exactly and rounds their midpoint.
@expects(vec2<bool>(true))
fn test_box_transform_identity_exact_vec3f() -> vec2<bool> {
    let box = Box_vec3f(vec3f(10000001.0, -10000003.0, 5.0), vec3f(10000002.0, -10000000.0, 5.0));
    let identity = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let mapped = box_transform_vec3f(box, identity, vec3f(0.0));
    return vec2(
            all(mapped.low == vec3f(10000001.0, -10000003.0, 5.0)),
            all(mapped.high == vec3f(10000002.0, -10000000.0, 5.0)),
        );
}

@expects(vec2<bool>(true))
fn test_box_transform_identity_exact_vec2f() -> vec2<bool> {
    let box = Box_vec2f(vec2f(10000001.0, -10000003.0), vec2f(10000002.0, -10000000.0));
    let identity = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );
    let mapped = box_transform_vec2f(box, identity, vec2f(0.0));
    return vec2(
            all(mapped.low == vec2f(10000001.0, -10000003.0)),
            all(mapped.high == vec2f(10000002.0, -10000000.0)),
        );
}

// Translation moves both corners by the given offset in 2D and 3D.
@expects(vec4<bool>(true))
fn test_box_transform_translation_only() -> vec4<bool> {
    let box3 = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let identity3 = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let moved3 = box_transform_vec3f(box3, identity3, vec3f(0.5, -2.0, 3.0));
    let box2 = Box_vec2f(vec2f(1.0, -2.0), vec2f(3.0, 4.0));
    let moved2 = box_transform_vec2f(
            box2,
            mat2x2f(
                vec2f(1.0, 0.0),
                vec2f(0.0, 1.0),
            ),
            vec2f(-1.5, 2.0),
        );
    return vec4(
            all(moved3.low == vec3f(1.5, 0.0, 6.0)),
            all(moved3.high == vec3f(5.5, 6.0, 7.0)),
            all(moved2.low == vec2f(-0.5, 0.0)),
            all(moved2.high == vec2f(1.5, 6.0)),
        );
}

// Mirroring reverses the bounds along an axis while keeping low <= high.
// Check a 2D mirror and a 3D mirror combined with an axis swap and translation.
@expects(vec4<bool>(true))
fn test_box_transform_mirror() -> vec4<bool> {
    let box3 = Box_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(5.0, 8.0, 4.0));
    let mirror_swap = mat3x3f(
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            vec3f(0.0, 1.0, 0.0),
        );
    let mapped3 = box_transform_vec3f(box3, mirror_swap, vec3f(100.0, 0.0, -10.0));
    let box2 = Box_vec2f(vec2f(1.0, -2.0), vec2f(3.0, 4.0));
    let mapped2 = box_transform_vec2f(
            box2,
            mat2x2f(
                vec2f(1.0, 0.0),
                vec2f(0.0, -1.0),
            ),
            vec2f(0.0),
        );
    return vec4(
            all(mapped3.low == vec3f(95.0, 3.0, -8.0)),
            all(mapped3.high == vec3f(99.0, 4.0, -2.0)),
            all(mapped2.low == vec2f(1.0, -4.0)),
            all(mapped2.high == vec2f(3.0, 2.0)),
        );
}

// A quarter turn makes a box of width 6 and height 2 into one of width 2
// and height 6. Translation places its centre at (5, 5).
@expects(vec2<bool>(true))
fn test_box_transform_rotated_box_vec2f() -> vec2<bool> {
    let local = box_from_centre_half_extents_vec2f(vec2f(0.0), vec2f(3.0, 1.0));
    let quarter_turn = mat2x2f(
            vec2f(0.0, 1.0),
            vec2f(-1.0, 0.0),
        );
    let mapped = box_transform_vec2f(local, quarter_turn, vec2f(5.0, 5.0));
    return vec2(all(mapped.low == vec2f(4.0, 2.0)), all(mapped.high == vec2f(6.0, 8.0)));
}

// Transforming an empty box keeps it empty, even with a zero matrix that
// would collapse a non-empty box to the translation point.
@expects(vec4<bool>(true))
fn test_box_transform_keeps_empty() -> vec4<bool> {
    let inverted3 = Box_vec3f(vec3f(1.0, 5.0, 1.0), vec3f(2.0, 4.0, 2.0));
    let inverted2 = Box_vec2f(vec2f(1.0, 5.0), vec2f(2.0, 4.0));
    let shear3 = mat3x3f(
            vec3f(2.0, 0.0, 1.0),
            vec3f(-1.0, 3.0, 0.0),
            vec3f(0.0, 0.0, -2.0),
        );
    let shear2 = mat2x2f(
            vec2f(1.0, 2.0),
            vec2f(-3.0, 0.5),
        );
    return vec4(
            box_is_empty_vec3f(box_transform_vec3f(inverted3, mat3x3f(), vec3f(1.0))),
            box_is_empty_vec3f(box_transform_vec3f(box_empty_vec3f(), shear3, vec3f(0.0))),
            box_is_empty_vec2f(box_transform_vec2f(inverted2, mat2x2f(), vec2f(1.0))),
            box_is_empty_vec2f(box_transform_vec2f(box_empty_vec2f(), shear2, vec2f(0.0))),
        );
}
