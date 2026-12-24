// Generated from src/shaders/geom/box_fit.test.wesl.j2. Do not edit.
import nibe_gpu::geom::box::{
    Box_2d_f32,
    Box_3d_f32,
    box_contains_point_2d_f32,
    box_contains_point_3d_f32,
    box_empty_2d_f32,
    box_empty_3d_f32,
    box_expand_2d_f32,
    box_expand_3d_f32,
    box_is_empty_2d_f32,
    box_is_empty_3d_f32,
    box_overlaps_3d_f32
};
import nibe_gpu::geom::box_fit::{
    BoxFrame_2d,
    BoxFrame_3d,
    box_frame_identity_2d,
    box_frame_identity_3d,
    box_frame_local_2d,
    box_frame_local_3d,
    box_frame_pad_2d,
    box_frame_pad_3d,
    extreme_points_init_2d,
    extreme_points_init_3d,
    extreme_points_merge_2d,
    extreme_points_merge_3d,
    extreme_points_push_2d,
    extreme_points_push_3d,
    min_area_frame,
    min_perimeter_frame,
    min_surface_area_frame,
    min_volume_frame
};
import nibe_gpu::geom::frustum::{frustum_from_matrix, frustum_overlaps_oriented_box_sat};
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::linalg::matrix::{inverse_mat2x2f, inverse_mat3x3f};
import nibe_gpu::transforms::quaternion::quat_to_mat3;
import nibe_gpu::math::float::comparison::{
    approx_eq_abs_vec2f,
    approx_eq_abs_vec3f,
    approx_eq_rel_vec2f,
    approx_eq_rel_vec3f
};

// Exact rotations with rational entries, up to rounding.
fn turned_2d(p: vec2f) -> vec2f {
    return vec2f(3.0 * p.x - 4.0 * p.y, 4.0 * p.x + 3.0 * p.y) / 5.0;
}

fn turned_3d(p: vec3f) -> vec3f {
    return vec3f(
            2.0 * p.x - p.y + 2.0 * p.z,
            2.0 * p.x + 2.0 * p.y - p.z,
            2.0 * p.y + 2.0 * p.z - p.x,
        ) / 3.0;
}

// Corner `i` of a box with one corner at zero.
fn corner_2d(i: u32, size: vec2f) -> vec2f {
    return size * vec2f(f32(i & 1u), f32((i >> 1u) & 1u));
}

fn corner_3d(i: u32, size: vec3f) -> vec3f {
    return size * vec3f(f32(i & 1u), f32((i >> 1u) & 1u), f32((i >> 2u) & 1u));
}

fn sorted_2d(v: vec2f) -> vec2f {
    return vec2f(min(v.x, v.y), max(v.x, v.y));
}

fn sorted_3d(v: vec3f) -> vec3f {
    let low = min(v.x, min(v.y, v.z));
    let high = max(v.x, max(v.y, v.z));
    return vec3f(low, max(min(v.x, v.y), min(max(v.x, v.y), v.z)), high);
}

// A fitted box, before and after padding, and its frame.
struct Fitted_2d {
    frame: BoxFrame_2d,
    measured: Box_2d_f32,
    box: Box_2d_f32,
}

// Fits a box with the given number of passes to choose its orientation.
// `second_goal` picks the surface area or the perimeter.
fn fit_2d(points: array<vec2f, 8>, passes: u32, second_goal: bool) -> Fitted_2d {
    var p = points;
    var frame = box_frame_identity_2d();
    for(var turn = 0u; turn < passes; turn++) {
        var extremes = extreme_points_init_2d(frame);
        for(var i = 0u; i < 8u; i++) {
            extreme_points_push_2d(&extremes, p[i]);
        }
        if second_goal {
            frame = min_perimeter_frame(&extremes);
        } else {
            frame = min_area_frame(&extremes);
        }
    }
    var box = box_empty_2d_f32();
    for(var i = 0u; i < 8u; i++) {
        box = box_expand_2d_f32(box, box_frame_local_2d(frame, p[i]));
    }
    return Fitted_2d(frame, box, box_frame_pad_2d(box));
}

// Sizes of the box before padding, in ascending order.
fn extents_2d(fitted: Fitted_2d) -> vec2f {
    return sorted_2d(fitted.measured.high - fitted.measured.low);
}

// Whether the box holds `p`. The matrix inverse checks `linear` without relying
// on it being a rotation, as `box_frame_local` does.
fn holds_2d(fitted: Fitted_2d, p: vec2f) -> bool {
    let local = inverse_mat2x2f(fitted.frame.linear) * (p - fitted.frame.translation);
    return box_contains_point_2d_f32(fitted.box, local);
}

// A fitted box, before and after padding, and its frame.
struct Fitted_3d {
    frame: BoxFrame_3d,
    measured: Box_3d_f32,
    box: Box_3d_f32,
}

// Fits a box with the given number of passes to choose its orientation.
// `second_goal` picks the surface area or the perimeter.
fn fit_3d(points: array<vec3f, 8>, passes: u32, second_goal: bool) -> Fitted_3d {
    var p = points;
    var frame = box_frame_identity_3d();
    for(var turn = 0u; turn < passes; turn++) {
        var extremes = extreme_points_init_3d(frame);
        for(var i = 0u; i < 8u; i++) {
            extreme_points_push_3d(&extremes, p[i]);
        }
        if second_goal {
            frame = min_surface_area_frame(&extremes);
        } else {
            frame = min_volume_frame(&extremes);
        }
    }
    var box = box_empty_3d_f32();
    for(var i = 0u; i < 8u; i++) {
        box = box_expand_3d_f32(box, box_frame_local_3d(frame, p[i]));
    }
    return Fitted_3d(frame, box, box_frame_pad_3d(box));
}

// Sizes of the box before padding, in ascending order.
fn extents_3d(fitted: Fitted_3d) -> vec3f {
    return sorted_3d(fitted.measured.high - fitted.measured.low);
}

// Whether the box holds `p`. The matrix inverse checks `linear` without relying
// on it being a rotation, as `box_frame_local` does.
fn holds_3d(fitted: Fitted_3d, p: vec3f) -> bool {
    let local = inverse_mat3x3f(fitted.frame.linear) * (p - fitted.frame.translation);
    return box_contains_point_3d_f32(fitted.box, local);
}

// One pass recovers a box from its corners. Allow for rounding: the points are
// not exactly on a box, and the axes are off by up to about 26 * 2^-23.

// The same, for a different rotation in each of the first 64 lanes.
@expects(true)
fn test_any_rotation_false(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    let random = vec3f(pcg3d(vec3u(lane, 3u, 8u)) >> vec3u(8u)) / 8388608.0 - 1.0;
    let turn = quat_to_mat3(normalize(vec4f(random, 0.5)));
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turn * corner_3d(i, vec3f(2.0, 6.0, 3.0));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 1u, false)), vec3f(2.0, 3.0, 6.0), 4e-5);
}

// A thin tetrahedron with two crossed ends, from Barequet and Har-Peled (2001).
// Its best box is 2 by sqrt(0.02) by sqrt(0.02). No side of that box is
// perpendicular to an edge of the tetrahedron, and boxes chosen that way are
// twice as large.
@expects(true)
fn test_thin_tetrahedron_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let side = f32(i & 1u) * 0.2 - 0.1;
        points[i] =
            turned_3d(select(vec3f(-1.0, side, 0.0), vec3f(1.0, 0.0, side), (i & 2u) != 0u));
    }
    return approx_eq_abs_vec3f(
            extents_3d(fit_3d(points, 3u, false)),
            vec3f(0.14142136, 0.14142136, 2.0),
            1e-5,
        );
}

@expects(true)
fn test_rotated_box_3d_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0))) + vec3f(5.0, -7.0, 1.0);
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 1u, false)), vec3f(2.0, 3.0, 6.0), 4e-5);
}

@expects(true)
fn test_rotated_box_2d_false() -> bool {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_2d(corner_2d(i, vec2f(12.0, 5.0))) + vec2f(-30.0, 8.0);
    }
    return approx_eq_abs_vec2f(extents_2d(fit_2d(points, 1u, false)), vec2f(5.0, 12.0), 6e-5);
}

// The smallest box around a regular tetrahedron is the cube whose corners it
// uses. The first pass alone may not find it.
@expects(true)
fn test_tetrahedron_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(array<u32, 4>(0u, 3u, 5u, 6u)[i & 3u], vec3f(2.0)));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, false)), vec3f(2.0), 2e-5);
}

// A slanted segment of length 9: the box follows it and is otherwise flat.
@expects(true)
fn test_line_3d_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec3f(1.0, 2.0, 2.0) * f32((i * 3u) % 8u) * 3.0 / 7.0 + vec3f(4.0, 0.0, -1.0);
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, false)), vec3f(0.0, 0.0, 9.0), 4e-5);
}

@expects(true)
fn test_line_2d_false() -> bool {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec2f(3.0, 4.0) * f32((i * 3u) % 8u) / 7.0 + vec2f(1.0, -2.0);
    }
    return approx_eq_abs_vec2f(extents_2d(fit_2d(points, 2u, false)), vec2f(0.0, 5.0), 4e-5);
}

// A slanted 4 by 1 rectangle: every box around it has almost no volume, but the
// result must still follow its sides.
@expects(true)
fn test_flat_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.0, 4.0, 1.0)));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, false)), vec3f(0.0, 1.0, 4.0), 3e-5);
}

// Sizes near the ends of the supported range, where the volume itself would
// overflow or underflow.

@expects(true)
fn test_huge_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.5, 0.25, 0.75))) * 1.15292150460684698e18;
    }
    let extents = extents_3d(fit_3d(points, 2u, false)) / 1.15292150460684698e18;
    return approx_eq_abs_vec3f(extents, vec3f(0.25, 0.5, 0.75), 1e-5);
}

@expects(true)
fn test_tiny_false() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.5, 0.25, 0.75))) * 8.67361737988403547e-19;
    }
    let extents = extents_3d(fit_3d(points, 2u, false)) / 8.67361737988403547e-19;
    return approx_eq_abs_vec3f(extents, vec3f(0.25, 0.5, 0.75), 1e-5);
}

// A single point gives a box around it that is tiny compared with its position.

@expects(vec2<bool>(true))
fn test_one_point_2d_false() -> vec2<bool> {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec2f(300.0, -0.7);
    }
    let fitted = fit_2d(points, 2u, false);
    return vec2<bool>(
            approx_eq_abs_vec2f(extents_2d(fitted), vec2f(0.0), 1e-4),
            holds_2d(fitted, vec2f(300.0, -0.7)),
        );
}

// With no points the frame is unchanged and the padded box stays empty. The frame
// is turned by a quarter, or a third about (1, 1, 1), so no column is the
// identity's.

@expects(vec3<bool>(true))
fn test_no_points_2d_false() -> vec3<bool> {
    let start = BoxFrame_2d(
            mat2x2f(
                vec2f(0.0, 1.0),
                vec2f(-1.0, 0.0),
            ),
            vec2f(4.0),
            vec2f(3.0),
        );
    var extremes = extreme_points_init_2d(start);
    let frame = min_area_frame(&extremes);
    return vec3<bool>(
            all(frame.translation == vec2f(4.0)) && all(frame.scale == vec2f(3.0)),
            all(frame.linear[0] == vec2f(0.0, 1.0)) && all(frame.linear[1] == vec2f(-1.0, 0.0)),
            box_is_empty_2d_f32(box_frame_pad_2d(box_empty_2d_f32())),
        );
}

// Merging gives the box of both halves. Each half alone is flat, and an empty
// collection on either side changes nothing.
@expects(true)
fn test_merge_2d_false() -> bool {
    let empty = extreme_points_init_2d(box_frame_identity_2d());
    var a = empty;
    var b = empty;
    for(var i = 0u; i < 2u; i++) {
        extreme_points_push_2d(&a, turned_2d(corner_2d(i, vec2f(12.0, 5.0))));
        extreme_points_push_2d(&b, turned_2d(corner_2d(i + 2u, vec2f(12.0, 5.0))));
    }
    var merged = extreme_points_merge_2d(
            extreme_points_merge_2d(empty, a),
            extreme_points_merge_2d(b, empty),
        );
    let frame = min_area_frame(&merged);
    var box = box_empty_2d_f32();
    for(var i = 0u; i < 4u; i++) {
        box = box_expand_2d_f32(
                box,
                box_frame_local_2d(frame, turned_2d(corner_2d(i, vec2f(12.0, 5.0)))),
            );
    }
    return approx_eq_abs_vec2f(sorted_2d(box.high - box.low), vec2f(5.0, 12.0), 2e-5);
}

@expects(vec2<bool>(true))
fn test_one_point_3d_false() -> vec2<bool> {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec3f(300.0, -0.7, 11.3);
    }
    let fitted = fit_3d(points, 2u, false);
    return vec2<bool>(
            approx_eq_abs_vec3f(extents_3d(fitted), vec3f(0.0), 1e-4),
            holds_3d(fitted, vec3f(300.0, -0.7, 11.3)),
        );
}

// With no points the frame is unchanged and the padded box stays empty. The frame
// is turned by a quarter, or a third about (1, 1, 1), so no column is the
// identity's.

@expects(vec3<bool>(true))
fn test_no_points_3d_false() -> vec3<bool> {
    let start = BoxFrame_3d(
            mat3x3f(
                vec3f(0.0, 1.0, 0.0),
                vec3f(0.0, 0.0, 1.0),
                vec3f(1.0, 0.0, 0.0),
            ),
            vec3f(4.0),
            vec3f(3.0),
        );
    var extremes = extreme_points_init_3d(start);
    let frame = min_volume_frame(&extremes);
    return vec3<bool>(
            all(frame.translation == vec3f(4.0)) && all(frame.scale == vec3f(3.0)),
            all(frame.linear[0] == vec3f(0.0, 1.0, 0.0))
            && all(frame.linear[1] == vec3f(0.0, 0.0, 1.0))
            && all(frame.linear[2] == vec3f(1.0, 0.0, 0.0)),
            box_is_empty_3d_f32(box_frame_pad_3d(box_empty_3d_f32())),
        );
}

// Merging gives the box of both halves. Each half alone is flat, and an empty
// collection on either side changes nothing.
@expects(true)
fn test_merge_3d_false() -> bool {
    let empty = extreme_points_init_3d(box_frame_identity_3d());
    var a = empty;
    var b = empty;
    for(var i = 0u; i < 4u; i++) {
        extreme_points_push_3d(&a, turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0))));
        extreme_points_push_3d(&b, turned_3d(corner_3d(i + 4u, vec3f(2.0, 6.0, 3.0))));
    }
    var merged = extreme_points_merge_3d(
            extreme_points_merge_3d(empty, a),
            extreme_points_merge_3d(b, empty),
        );
    let frame = min_volume_frame(&merged);
    var box = box_empty_3d_f32();
    for(var i = 0u; i < 8u; i++) {
        box = box_expand_3d_f32(
                box,
                box_frame_local_3d(frame, turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0)))),
            );
    }
    return approx_eq_abs_vec3f(sorted_3d(box.high - box.low), vec3f(2.0, 3.0, 6.0), 2e-5);
}

// The same, for a different rotation in each of the first 64 lanes.
@expects(true)
fn test_any_rotation_true(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    let random = vec3f(pcg3d(vec3u(lane, 3u, 8u)) >> vec3u(8u)) / 8388608.0 - 1.0;
    let turn = quat_to_mat3(normalize(vec4f(random, 0.5)));
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turn * corner_3d(i, vec3f(2.0, 6.0, 3.0));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 1u, true)), vec3f(2.0, 3.0, 6.0), 4e-5);
}

// A thin tetrahedron with two crossed ends, from Barequet and Har-Peled (2001).
// Its best box is 2 by sqrt(0.02) by sqrt(0.02). No side of that box is
// perpendicular to an edge of the tetrahedron, and boxes chosen that way are
// twice as large.
@expects(true)
fn test_thin_tetrahedron_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let side = f32(i & 1u) * 0.2 - 0.1;
        points[i] =
            turned_3d(select(vec3f(-1.0, side, 0.0), vec3f(1.0, 0.0, side), (i & 2u) != 0u));
    }
    return approx_eq_abs_vec3f(
            extents_3d(fit_3d(points, 3u, true)),
            vec3f(0.14142136, 0.14142136, 2.0),
            1e-5,
        );
}

@expects(true)
fn test_rotated_box_3d_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0))) + vec3f(5.0, -7.0, 1.0);
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 1u, true)), vec3f(2.0, 3.0, 6.0), 4e-5);
}

@expects(true)
fn test_rotated_box_2d_true() -> bool {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_2d(corner_2d(i, vec2f(12.0, 5.0))) + vec2f(-30.0, 8.0);
    }
    return approx_eq_abs_vec2f(extents_2d(fit_2d(points, 1u, true)), vec2f(5.0, 12.0), 6e-5);
}

// The smallest box around a regular tetrahedron is the cube whose corners it
// uses. The first pass alone may not find it.
@expects(true)
fn test_tetrahedron_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(array<u32, 4>(0u, 3u, 5u, 6u)[i & 3u], vec3f(2.0)));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, true)), vec3f(2.0), 2e-5);
}

// A slanted segment of length 9: the box follows it and is otherwise flat.
@expects(true)
fn test_line_3d_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec3f(1.0, 2.0, 2.0) * f32((i * 3u) % 8u) * 3.0 / 7.0 + vec3f(4.0, 0.0, -1.0);
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, true)), vec3f(0.0, 0.0, 9.0), 4e-5);
}

@expects(true)
fn test_line_2d_true() -> bool {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec2f(3.0, 4.0) * f32((i * 3u) % 8u) / 7.0 + vec2f(1.0, -2.0);
    }
    return approx_eq_abs_vec2f(extents_2d(fit_2d(points, 2u, true)), vec2f(0.0, 5.0), 4e-5);
}

// A slanted 4 by 1 rectangle: every box around it has almost no volume, but the
// result must still follow its sides.
@expects(true)
fn test_flat_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.0, 4.0, 1.0)));
    }
    return approx_eq_abs_vec3f(extents_3d(fit_3d(points, 2u, true)), vec3f(0.0, 1.0, 4.0), 3e-5);
}

// Sizes near the ends of the supported range, where the volume itself would
// overflow or underflow.

@expects(true)
fn test_huge_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.5, 0.25, 0.75))) * 1.15292150460684698e18;
    }
    let extents = extents_3d(fit_3d(points, 2u, true)) / 1.15292150460684698e18;
    return approx_eq_abs_vec3f(extents, vec3f(0.25, 0.5, 0.75), 1e-5);
}

@expects(true)
fn test_tiny_true() -> bool {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = turned_3d(corner_3d(i, vec3f(0.5, 0.25, 0.75))) * 8.67361737988403547e-19;
    }
    let extents = extents_3d(fit_3d(points, 2u, true)) / 8.67361737988403547e-19;
    return approx_eq_abs_vec3f(extents, vec3f(0.25, 0.5, 0.75), 1e-5);
}

// A single point gives a box around it that is tiny compared with its position.

@expects(vec2<bool>(true))
fn test_one_point_2d_true() -> vec2<bool> {
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec2f(300.0, -0.7);
    }
    let fitted = fit_2d(points, 2u, true);
    return vec2<bool>(
            approx_eq_abs_vec2f(extents_2d(fitted), vec2f(0.0), 1e-4),
            holds_2d(fitted, vec2f(300.0, -0.7)),
        );
}

// With no points the frame is unchanged and the padded box stays empty. The frame
// is turned by a quarter, or a third about (1, 1, 1), so no column is the
// identity's.

@expects(vec3<bool>(true))
fn test_no_points_2d_true() -> vec3<bool> {
    let start = BoxFrame_2d(
            mat2x2f(
                vec2f(0.0, 1.0),
                vec2f(-1.0, 0.0),
            ),
            vec2f(4.0),
            vec2f(3.0),
        );
    var extremes = extreme_points_init_2d(start);
    let frame = min_perimeter_frame(&extremes);
    return vec3<bool>(
            all(frame.translation == vec2f(4.0)) && all(frame.scale == vec2f(3.0)),
            all(frame.linear[0] == vec2f(0.0, 1.0)) && all(frame.linear[1] == vec2f(-1.0, 0.0)),
            box_is_empty_2d_f32(box_frame_pad_2d(box_empty_2d_f32())),
        );
}

// Merging gives the box of both halves. Each half alone is flat, and an empty
// collection on either side changes nothing.
@expects(true)
fn test_merge_2d_true() -> bool {
    let empty = extreme_points_init_2d(box_frame_identity_2d());
    var a = empty;
    var b = empty;
    for(var i = 0u; i < 2u; i++) {
        extreme_points_push_2d(&a, turned_2d(corner_2d(i, vec2f(12.0, 5.0))));
        extreme_points_push_2d(&b, turned_2d(corner_2d(i + 2u, vec2f(12.0, 5.0))));
    }
    var merged = extreme_points_merge_2d(
            extreme_points_merge_2d(empty, a),
            extreme_points_merge_2d(b, empty),
        );
    let frame = min_perimeter_frame(&merged);
    var box = box_empty_2d_f32();
    for(var i = 0u; i < 4u; i++) {
        box = box_expand_2d_f32(
                box,
                box_frame_local_2d(frame, turned_2d(corner_2d(i, vec2f(12.0, 5.0)))),
            );
    }
    return approx_eq_abs_vec2f(sorted_2d(box.high - box.low), vec2f(5.0, 12.0), 2e-5);
}

@expects(vec2<bool>(true))
fn test_one_point_3d_true() -> vec2<bool> {
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        points[i] = vec3f(300.0, -0.7, 11.3);
    }
    let fitted = fit_3d(points, 2u, true);
    return vec2<bool>(
            approx_eq_abs_vec3f(extents_3d(fitted), vec3f(0.0), 1e-4),
            holds_3d(fitted, vec3f(300.0, -0.7, 11.3)),
        );
}

// With no points the frame is unchanged and the padded box stays empty. The frame
// is turned by a quarter, or a third about (1, 1, 1), so no column is the
// identity's.

@expects(vec3<bool>(true))
fn test_no_points_3d_true() -> vec3<bool> {
    let start = BoxFrame_3d(
            mat3x3f(
                vec3f(0.0, 1.0, 0.0),
                vec3f(0.0, 0.0, 1.0),
                vec3f(1.0, 0.0, 0.0),
            ),
            vec3f(4.0),
            vec3f(3.0),
        );
    var extremes = extreme_points_init_3d(start);
    let frame = min_surface_area_frame(&extremes);
    return vec3<bool>(
            all(frame.translation == vec3f(4.0)) && all(frame.scale == vec3f(3.0)),
            all(frame.linear[0] == vec3f(0.0, 1.0, 0.0))
            && all(frame.linear[1] == vec3f(0.0, 0.0, 1.0))
            && all(frame.linear[2] == vec3f(1.0, 0.0, 0.0)),
            box_is_empty_3d_f32(box_frame_pad_3d(box_empty_3d_f32())),
        );
}

// Merging gives the box of both halves. Each half alone is flat, and an empty
// collection on either side changes nothing.
@expects(true)
fn test_merge_3d_true() -> bool {
    let empty = extreme_points_init_3d(box_frame_identity_3d());
    var a = empty;
    var b = empty;
    for(var i = 0u; i < 4u; i++) {
        extreme_points_push_3d(&a, turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0))));
        extreme_points_push_3d(&b, turned_3d(corner_3d(i + 4u, vec3f(2.0, 6.0, 3.0))));
    }
    var merged = extreme_points_merge_3d(
            extreme_points_merge_3d(empty, a),
            extreme_points_merge_3d(b, empty),
        );
    let frame = min_surface_area_frame(&merged);
    var box = box_empty_3d_f32();
    for(var i = 0u; i < 8u; i++) {
        box = box_expand_3d_f32(
                box,
                box_frame_local_3d(frame, turned_3d(corner_3d(i, vec3f(2.0, 6.0, 3.0)))),
            );
    }
    return approx_eq_abs_vec3f(sorted_3d(box.high - box.low), vec3f(2.0, 3.0, 6.0), 2e-5);
}

// The padded box holds every point, checked with a separately computed inverse.
// Each of the first 64 lanes fits its own cloud, far from zero compared with its
// size. The others stay idle, to keep the largest dispatches short.

@expects(true)
fn test_holds_points_2d_false(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let random = vec3f(pcg3d(vec3u(lane, i, 5u)) >> vec3u(8u)) / 16777216.0;
        points[i] = random.xy * vec2f(1.0, 0.1) + 20.0;
    }
    let fitted = fit_2d(points, 2u, false);
    var held = true;
    for(var i = 0u; i < 8u; i++) {
        held = held && holds_2d(fitted, points[i]);
    }
    return held;
}

@expects(true)
fn test_holds_points_2d_true(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    var points = array<vec2f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let random = vec3f(pcg3d(vec3u(lane, i, 5u)) >> vec3u(8u)) / 16777216.0;
        points[i] = random.xy * vec2f(1.0, 0.1) + 20.0;
    }
    let fitted = fit_2d(points, 2u, true);
    var held = true;
    for(var i = 0u; i < 8u; i++) {
        held = held && holds_2d(fitted, points[i]);
    }
    return held;
}

@expects(true)
fn test_holds_points_3d_false(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let random = vec3f(pcg3d(vec3u(lane, i, 5u)) >> vec3u(8u)) / 16777216.0;
        points[i] = random.xyz * vec3f(1.0, 0.1, 0.4) + 20.0;
    }
    let fitted = fit_3d(points, 2u, false);
    var held = true;
    for(var i = 0u; i < 8u; i++) {
        held = held && holds_3d(fitted, points[i]);
    }
    return held;
}

@expects(true)
fn test_holds_points_3d_true(lane: u32) -> bool {
    if lane >= 64u {
        return true;
    }
    var points = array<vec3f, 8>();
    for(var i = 0u; i < 8u; i++) {
        let random = vec3f(pcg3d(vec3u(lane, i, 5u)) >> vec3u(8u)) / 16777216.0;
        points[i] = random.xyz * vec3f(1.0, 0.1, 0.4) + 20.0;
    }
    let fitted = fit_3d(points, 2u, true);
    var held = true;
    for(var i = 0u; i < 8u; i++) {
        held = held && holds_3d(fitted, points[i]);
    }
    return held;
}

// Sets whose two goals give different boxes: each fit must be better than the
// other at its own goal.
//
// The best extents come from box_fit_sweep.py --extents, in
// misc/tools/references/geom. In general a fit only comes close to them. Here the
// first pass keeps every point as an extreme point, so nothing is lost before the
// search. That makes the 2D fit exact, since it tries every side. The 3D search
// can still stop early, but for these six points one of its starts leads to the
// best box.
@expects(vec4<bool>(true))
fn test_goals_differ_3d() -> vec4<bool> {
    let points = array<vec3f, 8>(
            vec3f(-2.0, 1.0, 1.0),
            vec3f(-2.0, 3.0, 1.0),
            vec3f(-3.0, 1.0, -3.0),
            vec3f(-1.0, 4.0, 0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(4.0, 2.0, 1.0),
            vec3f(4.0, 2.0, 1.0),
            vec3f(4.0, 2.0, 1.0),
        );
    let small_volume = extents_3d(fit_3d(points, 1u, false));
    let small_area = extents_3d(fit_3d(points, 1u, true));
    return vec4<bool>(
            small_volume.x * small_volume.y * small_volume.z
            < small_area.x * small_area.y * small_area.z,
            dot(small_area, small_area.yzx) < dot(small_volume, small_volume.yzx),
            approx_eq_rel_vec3f(small_volume, vec3f(2.71052987, 3.72423486, 7.94298676), 2e-5),
            approx_eq_rel_vec3f(small_area, vec3f(3.23479048, 4.192323, 6.16121404), 2e-5),
        );
}

// The best area is 5 * 10, with a side along (8, 6). The best perimeter has a
// side along (1, 7), and extents 50 / sqrt(50) and 52 / sqrt(50).
@expects(vec4<bool>(true))
fn test_goals_differ_2d() -> vec4<bool> {
    let points = array<vec2f, 8>(
            vec2f(5.0, 1.0),
            vec2f(7.0, 1.0),
            vec2f(8.0, 8.0),
            vec2f(0.0, 2.0),
            vec2f(5.0, 1.0),
            vec2f(7.0, 1.0),
            vec2f(8.0, 8.0),
            vec2f(0.0, 2.0),
        );
    let small_area = extents_2d(fit_2d(points, 1u, false));
    let small_perimeter = extents_2d(fit_2d(points, 1u, true));
    return vec4<bool>(
            small_area.x * small_area.y < small_perimeter.x * small_perimeter.y,
            small_perimeter.x + small_perimeter.y < small_area.x + small_area.y,
            approx_eq_rel_vec2f(small_area, vec2f(5.0, 10.0), 2e-5),
            approx_eq_rel_vec2f(small_perimeter, vec2f(7.0710678, 7.3539105), 2e-5),
        );
}

// The farthest corner is at (2, 3, 6), a distance of 7. The margin is 7 * 2^-17.
@expects(vec2<bool>(true))
fn test_pad_3d() -> vec2<bool> {
    let padded = box_frame_pad_3d(Box_3d_f32(vec3f(-2.0, 1.0, -6.0), vec3f(0.0, 3.0, 5.0)));
    let margin = vec3f(5.340576171875e-5);
    return vec2<bool>(
            approx_eq_abs_vec3f((vec3f(-2.0, 1.0, -6.0) - padded.low), margin, 5e-7),
            approx_eq_abs_vec3f((padded.high - vec3f(0.0, 3.0, 5.0)), margin, 5e-7),
        );
}

// The farthest corner is at (3, 4), a distance of 5. The margin is 5 * 2^-17.
@expects(vec2<bool>(true))
fn test_pad_2d() -> vec2<bool> {
    let padded = box_frame_pad_2d(Box_2d_f32(vec2f(-3.0, 1.0), vec2f(0.0, 4.0)));
    let margin = vec2f(3.814697265625e-5);
    return vec2<bool>(
            approx_eq_abs_vec2f((vec2f(-3.0, 1.0) - padded.low), margin, 5e-7),
            approx_eq_abs_vec2f((padded.high - vec2f(0.0, 4.0)), margin, 5e-7),
        );
}

// A quarter turn about z: the box's x axis is +y, and its y axis is -x.
@expects(vec3f(5.0, -2.0, 7.0))
fn test_local_3d() -> vec3f {
    let linear = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    return box_frame_local_3d(
            BoxFrame_3d(linear, vec3f(1.0, 2.0, 3.0), vec3f(9.0)),
            vec3f(3.0, 7.0, 10.0),
        );
}

@expects(vec2f(5.0, -2.0))
fn test_local_2d() -> vec2f {
    let linear = mat2x2f(
            vec2f(0.0, 1.0),
            vec2f(-1.0, 0.0),
        );
    return box_frame_local_2d(BoxFrame_2d(linear, vec2f(1.0, 2.0), vec2f(9.0)), vec2f(3.0, 7.0));
}

// A rod from (3, 0) to (0, 3) passes the corner (1, 1) of the visible region, a
// box from -1 to 1. Its axis-aligned bounds overlap that region, but its fitted
// box does not. A parallel rod through (0.5, 0.5) does.
@expects(vec3<bool>(true, false, true))
fn test_frustum() -> vec3<bool> {
    let frustum = frustum_from_matrix(
            mat4x4f(
                vec4f(1.0, 0.0, 0.0, 0.0),
                vec4f(0.0, 1.0, 0.0, 0.0),
                vec4f(0.0, 0.0, 1.0, 0.0),
                vec4f(0.0, 0.0, 0.0, 1.0),
            ),
        );
    var overlaps = array<bool, 2>();
    var bounds = box_empty_3d_f32();
    for(var rod = 0u; rod < 2u; rod++) {
        var points = array<vec3f, 8>();
        for(var i = 0u; i < 8u; i++) {
            let along = f32(i & 1u) * 3.0;
            points[i] = vec3f(3.0 - along, along, 0.5) + corner_3d(i >> 1u, vec3f(0.1, 0.1, 0.0))
                - f32(rod) * vec3f(1.0, 1.0, 0.0);
            if rod == 0u {
                bounds = box_expand_3d_f32(bounds, points[i]);
            }
        }
        let fitted = fit_3d(points, 2u, true);
        overlaps[rod] = frustum_overlaps_oriented_box_sat(
                frustum,
                fitted.box,
                fitted.frame.linear,
                fitted.frame.translation,
            );
    }
    let visible = Box_3d_f32(vec3f(-1.0, -1.0, 0.0), vec3f(1.0));
    return vec3<bool>(box_overlaps_3d_f32(bounds, visible), overlaps[0], overlaps[1]);
}
