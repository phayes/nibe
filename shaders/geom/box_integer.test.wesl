// Generated from src/shaders/geom/box_integer.test.wesl.j2. Do not edit.
// Check `i32` and `u32` boxes against independently chosen bounds and
// containment results, including empty boxes and the ends of each type’s range.

import nibe_gpu::geom::box::Box_vec2i;

import nibe_gpu::geom::box::box_empty_vec2i;

import nibe_gpu::geom::box::box_from_point_vec2i;

import nibe_gpu::geom::box::box_expand_vec2i;

import nibe_gpu::geom::box::box_union_vec2i;

import nibe_gpu::geom::box::box_is_empty_vec2i;

import nibe_gpu::geom::box::box_contains_point_vec2i;

import nibe_gpu::geom::box::box_overlaps_vec2i;

import nibe_gpu::geom::box::Box_vec2u;

import nibe_gpu::geom::box::box_empty_vec2u;

import nibe_gpu::geom::box::box_from_point_vec2u;

import nibe_gpu::geom::box::box_expand_vec2u;

import nibe_gpu::geom::box::box_union_vec2u;

import nibe_gpu::geom::box::box_is_empty_vec2u;

import nibe_gpu::geom::box::box_contains_point_vec2u;

import nibe_gpu::geom::box::box_overlaps_vec2u;

import nibe_gpu::geom::box::Box_vec3i;

import nibe_gpu::geom::box::box_empty_vec3i;

import nibe_gpu::geom::box::box_from_point_vec3i;

import nibe_gpu::geom::box::box_expand_vec3i;

import nibe_gpu::geom::box::box_union_vec3i;

import nibe_gpu::geom::box::box_is_empty_vec3i;

import nibe_gpu::geom::box::box_contains_point_vec3i;

import nibe_gpu::geom::box::box_overlaps_vec3i;

import nibe_gpu::geom::box::Box_vec3u;

import nibe_gpu::geom::box::box_empty_vec3u;

import nibe_gpu::geom::box::box_from_point_vec3u;

import nibe_gpu::geom::box::box_expand_vec3u;

import nibe_gpu::geom::box::box_union_vec3u;

import nibe_gpu::geom::box::box_is_empty_vec3u;

import nibe_gpu::geom::box::box_contains_point_vec3u;

import nibe_gpu::geom::box::box_overlaps_vec3u;

// An empty box contains no points and overlaps no box. Adding a point or
// another box must produce exactly the bounds of what was added.
@expects(vec4<bool>(true))
fn test_box_empty_vec2i() -> vec4<bool> {
    let empty = box_empty_vec2i();
    let everything = Box_vec2i(vec2i((-2147483647i - 1i)), vec2i(2147483647i));
    let grown = box_expand_vec2i(empty, vec2i(7i, 3i));
    let united = box_union_vec2i(empty, Box_vec2i(vec2i(1i), vec2i(5i)));
    return vec4(
            box_is_empty_vec2i(empty) && !box_contains_point_vec2i(empty, vec2i(0i)),
            !box_overlaps_vec2i(empty, everything) && !box_overlaps_vec2i(everything, empty),
            all(grown.low == vec2i(7i, 3i)) && all(grown.high == vec2i(7i, 3i)),
            all(united.low == vec2i(1i)) && all(united.high == vec2i(5i)),
        );
}

// Check the bounds after adding points that extend different axes, and after
// combining two separated boxes. The union must include both boxes and the gap.
@expects(vec4<bool>(true))
fn test_box_expand_and_union_vec2i() -> vec4<bool> {
    var box = box_from_point_vec2i(vec2i(4i, 8i));
    box = box_expand_vec2i(box, vec2i(9i, 1i));
    let united = box_union_vec2i(
            Box_vec2i(vec2i(0i, 3i), vec2i(2i, 4i)),
            Box_vec2i(vec2i(1i, 0i), vec2i(8i, 2i)),
        );
    return vec4(
            all(box.low == vec2i(4i, 1i)),
            all(box.high == vec2i(9i, 8i)),
            all(united.low == vec2i(0i, 0i)),
            all(united.high == vec2i(8i, 4i)),
        );
}

// Boxes spanning 2 to 5 and 5 to 9 on every axis share a corner and overlap.
// A box starting at 6 on one axis and ending at 9 is separate. Boundary
// points are contained; points beyond the boundary are not.
@expects(vec4<bool>(true, true, false, false))
fn test_box_overlaps_and_contains_vec2i() -> vec4<bool> {
    let a = Box_vec2i(vec2i(2i), vec2i(5i));
    return vec4(
            box_overlaps_vec2i(a, Box_vec2i(vec2i(5i), vec2i(9i))),
            box_contains_point_vec2i(a, vec2i(5i, 2i)),
            box_overlaps_vec2i(a, Box_vec2i(vec2i(6i, 2i), vec2i(9i))),
            box_contains_point_vec2i(a, vec2i(6i, 2i)),
        );
}

// Alternate the largest and smallest coordinates on successive axes. Adding
// this point to an empty box must produce a non-empty, single-point box, even
// though these values also appear in the empty box’s bounds.
@expects(vec3<bool>(true))
fn test_box_expand_at_extremes_vec2i() -> vec3<bool> {
    let corner = vec2i(2147483647i, (-2147483647i - 1i));
    let box = box_expand_vec2i(box_empty_vec2i(), corner);
    return vec3(
            !box_is_empty_vec2i(box),
            box_contains_point_vec2i(box, corner),
            all(box.low == corner) && all(box.high == corner),
        );
}

// An empty box contains no points and overlaps no box. Adding a point or
// another box must produce exactly the bounds of what was added.
@expects(vec4<bool>(true))
fn test_box_empty_vec2u() -> vec4<bool> {
    let empty = box_empty_vec2u();
    let everything = Box_vec2u(vec2u(0u), vec2u(4294967295u));
    let grown = box_expand_vec2u(empty, vec2u(7u, 3u));
    let united = box_union_vec2u(empty, Box_vec2u(vec2u(1u), vec2u(5u)));
    return vec4(
            box_is_empty_vec2u(empty) && !box_contains_point_vec2u(empty, vec2u(0u)),
            !box_overlaps_vec2u(empty, everything) && !box_overlaps_vec2u(everything, empty),
            all(grown.low == vec2u(7u, 3u)) && all(grown.high == vec2u(7u, 3u)),
            all(united.low == vec2u(1u)) && all(united.high == vec2u(5u)),
        );
}

// Check the bounds after adding points that extend different axes, and after
// combining two separated boxes. The union must include both boxes and the gap.
@expects(vec4<bool>(true))
fn test_box_expand_and_union_vec2u() -> vec4<bool> {
    var box = box_from_point_vec2u(vec2u(4u, 8u));
    box = box_expand_vec2u(box, vec2u(9u, 1u));
    let united = box_union_vec2u(
            Box_vec2u(vec2u(0u, 3u), vec2u(2u, 4u)),
            Box_vec2u(vec2u(1u, 0u), vec2u(8u, 2u)),
        );
    return vec4(
            all(box.low == vec2u(4u, 1u)),
            all(box.high == vec2u(9u, 8u)),
            all(united.low == vec2u(0u, 0u)),
            all(united.high == vec2u(8u, 4u)),
        );
}

// Boxes spanning 2 to 5 and 5 to 9 on every axis share a corner and overlap.
// A box starting at 6 on one axis and ending at 9 is separate. Boundary
// points are contained; points beyond the boundary are not.
@expects(vec4<bool>(true, true, false, false))
fn test_box_overlaps_and_contains_vec2u() -> vec4<bool> {
    let a = Box_vec2u(vec2u(2u), vec2u(5u));
    return vec4(
            box_overlaps_vec2u(a, Box_vec2u(vec2u(5u), vec2u(9u))),
            box_contains_point_vec2u(a, vec2u(5u, 2u)),
            box_overlaps_vec2u(a, Box_vec2u(vec2u(6u, 2u), vec2u(9u))),
            box_contains_point_vec2u(a, vec2u(6u, 2u)),
        );
}

// Alternate the largest and smallest coordinates on successive axes. Adding
// this point to an empty box must produce a non-empty, single-point box, even
// though these values also appear in the empty box’s bounds.
@expects(vec3<bool>(true))
fn test_box_expand_at_extremes_vec2u() -> vec3<bool> {
    let corner = vec2u(4294967295u, 0u);
    let box = box_expand_vec2u(box_empty_vec2u(), corner);
    return vec3(
            !box_is_empty_vec2u(box),
            box_contains_point_vec2u(box, corner),
            all(box.low == corner) && all(box.high == corner),
        );
}

// An empty box contains no points and overlaps no box. Adding a point or
// another box must produce exactly the bounds of what was added.
@expects(vec4<bool>(true))
fn test_box_empty_vec3i() -> vec4<bool> {
    let empty = box_empty_vec3i();
    let everything = Box_vec3i(vec3i((-2147483647i - 1i)), vec3i(2147483647i));
    let grown = box_expand_vec3i(empty, vec3i(7i, 3i, 9i));
    let united = box_union_vec3i(empty, Box_vec3i(vec3i(1i), vec3i(5i)));
    return vec4(
            box_is_empty_vec3i(empty) && !box_contains_point_vec3i(empty, vec3i(0i)),
            !box_overlaps_vec3i(empty, everything) && !box_overlaps_vec3i(everything, empty),
            all(grown.low == vec3i(7i, 3i, 9i)) && all(grown.high == vec3i(7i, 3i, 9i)),
            all(united.low == vec3i(1i)) && all(united.high == vec3i(5i)),
        );
}

// Check the bounds after adding points that extend different axes, and after
// combining two separated boxes. The union must include both boxes and the gap.
@expects(vec4<bool>(true))
fn test_box_expand_and_union_vec3i() -> vec4<bool> {
    var box = box_from_point_vec3i(vec3i(4i, 8i, 2i));
    box = box_expand_vec3i(box, vec3i(9i, 1i, 2i));
    let united = box_union_vec3i(
            Box_vec3i(vec3i(0i, 3i, 5i), vec3i(2i, 4i, 6i)),
            Box_vec3i(vec3i(1i, 0i, 2i), vec3i(8i, 2i, 3i)),
        );
    return vec4(
            all(box.low == vec3i(4i, 1i, 2i)),
            all(box.high == vec3i(9i, 8i, 2i)),
            all(united.low == vec3i(0i, 0i, 2i)),
            all(united.high == vec3i(8i, 4i, 6i)),
        );
}

// Boxes spanning 2 to 5 and 5 to 9 on every axis share a corner and overlap.
// A box starting at 6 on one axis and ending at 9 is separate. Boundary
// points are contained; points beyond the boundary are not.
@expects(vec4<bool>(true, true, false, false))
fn test_box_overlaps_and_contains_vec3i() -> vec4<bool> {
    let a = Box_vec3i(vec3i(2i), vec3i(5i));
    return vec4(
            box_overlaps_vec3i(a, Box_vec3i(vec3i(5i), vec3i(9i))),
            box_contains_point_vec3i(a, vec3i(5i, 2i, 3i)),
            box_overlaps_vec3i(a, Box_vec3i(vec3i(6i, 2i, 2i), vec3i(9i))),
            box_contains_point_vec3i(a, vec3i(6i, 2i, 3i)),
        );
}

// Alternate the largest and smallest coordinates on successive axes. Adding
// this point to an empty box must produce a non-empty, single-point box, even
// though these values also appear in the empty box’s bounds.
@expects(vec3<bool>(true))
fn test_box_expand_at_extremes_vec3i() -> vec3<bool> {
    let corner = vec3i(2147483647i, (-2147483647i - 1i), 2147483647i);
    let box = box_expand_vec3i(box_empty_vec3i(), corner);
    return vec3(
            !box_is_empty_vec3i(box),
            box_contains_point_vec3i(box, corner),
            all(box.low == corner) && all(box.high == corner),
        );
}

// An empty box contains no points and overlaps no box. Adding a point or
// another box must produce exactly the bounds of what was added.
@expects(vec4<bool>(true))
fn test_box_empty_vec3u() -> vec4<bool> {
    let empty = box_empty_vec3u();
    let everything = Box_vec3u(vec3u(0u), vec3u(4294967295u));
    let grown = box_expand_vec3u(empty, vec3u(7u, 3u, 9u));
    let united = box_union_vec3u(empty, Box_vec3u(vec3u(1u), vec3u(5u)));
    return vec4(
            box_is_empty_vec3u(empty) && !box_contains_point_vec3u(empty, vec3u(0u)),
            !box_overlaps_vec3u(empty, everything) && !box_overlaps_vec3u(everything, empty),
            all(grown.low == vec3u(7u, 3u, 9u)) && all(grown.high == vec3u(7u, 3u, 9u)),
            all(united.low == vec3u(1u)) && all(united.high == vec3u(5u)),
        );
}

// Check the bounds after adding points that extend different axes, and after
// combining two separated boxes. The union must include both boxes and the gap.
@expects(vec4<bool>(true))
fn test_box_expand_and_union_vec3u() -> vec4<bool> {
    var box = box_from_point_vec3u(vec3u(4u, 8u, 2u));
    box = box_expand_vec3u(box, vec3u(9u, 1u, 2u));
    let united = box_union_vec3u(
            Box_vec3u(vec3u(0u, 3u, 5u), vec3u(2u, 4u, 6u)),
            Box_vec3u(vec3u(1u, 0u, 2u), vec3u(8u, 2u, 3u)),
        );
    return vec4(
            all(box.low == vec3u(4u, 1u, 2u)),
            all(box.high == vec3u(9u, 8u, 2u)),
            all(united.low == vec3u(0u, 0u, 2u)),
            all(united.high == vec3u(8u, 4u, 6u)),
        );
}

// Boxes spanning 2 to 5 and 5 to 9 on every axis share a corner and overlap.
// A box starting at 6 on one axis and ending at 9 is separate. Boundary
// points are contained; points beyond the boundary are not.
@expects(vec4<bool>(true, true, false, false))
fn test_box_overlaps_and_contains_vec3u() -> vec4<bool> {
    let a = Box_vec3u(vec3u(2u), vec3u(5u));
    return vec4(
            box_overlaps_vec3u(a, Box_vec3u(vec3u(5u), vec3u(9u))),
            box_contains_point_vec3u(a, vec3u(5u, 2u, 3u)),
            box_overlaps_vec3u(a, Box_vec3u(vec3u(6u, 2u, 2u), vec3u(9u))),
            box_contains_point_vec3u(a, vec3u(6u, 2u, 3u)),
        );
}

// Alternate the largest and smallest coordinates on successive axes. Adding
// this point to an empty box must produce a non-empty, single-point box, even
// though these values also appear in the empty box’s bounds.
@expects(vec3<bool>(true))
fn test_box_expand_at_extremes_vec3u() -> vec3<bool> {
    let corner = vec3u(4294967295u, 0u, 4294967295u);
    let box = box_expand_vec3u(box_empty_vec3u(), corner);
    return vec3(
            !box_is_empty_vec3u(box),
            box_contains_point_vec3u(box, corner),
            all(box.low == corner) && all(box.high == corner),
        );
}
