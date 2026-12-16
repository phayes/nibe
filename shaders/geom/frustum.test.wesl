// Generated from src/shaders/geom/frustum.test.wesl.j2. Do not edit.
// Checks camera-matrix extraction, corners and bounds, and sphere, box and
// oriented-box visibility, including which planes a mask selects and which
// boundaries each object crosses.
import nibe_gpu::geom::box::{Box_3d_f32, box_empty_3d_f32, box_overlaps_3d_f32, box_transform_3d};
import nibe_gpu::geom::frustum::{
    Frustum,
    frustum_all_planes,
    frustum_bounds,
    frustum_classify_box,
    frustum_classify_oriented_box,
    frustum_classify_sphere,
    frustum_corners,
    frustum_corners_overlap_oriented_box,
    frustum_from_matrix,
    frustum_outside,
    frustum_overlaps_box,
    frustum_overlaps_oriented_box,
    frustum_overlaps_oriented_box_sat,
    frustum_overlaps_sphere
};
import nibe_gpu::geom::plane::{Plane, plane_signed_distance};
import nibe_gpu::math::consts::pi;
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec3f};
import nibe_gpu::transforms::projection::{
    orthographic_matrix,
    orthographic_matrix_reversed,
    perspective_matrix,
    perspective_matrix_infinite_reversed,
    perspective_matrix_reversed
};

// Absolute tolerance for a few rounding steps in unit normals and offsets
// with magnitudes up to 10.
const tol = 0.000004;

// Allow for `sin` and `cos` error in the perspective side planes. At a 90°
// field of view, these builtins can contribute about 0.14% error to x/y scales.
const trig_tol = 0.002;

// Builds the expected world-space frustum from `(6, 0, -1)` to `(10, 2, 3)`.
// The plane order matches extraction from
// `orthographic_matrix(-1.0, 3.0, 0.0, 2.0, 1.0, 5.0) * view_from_world()`.
fn box_frustum() -> Frustum {
    return Frustum(
            array<Plane, 6>(
                Plane(vec3f(0.0, 0.0, 1.0), 1.0),
                Plane(vec3f(0.0, 0.0, -1.0), 3.0),
                Plane(vec3f(0.0, 1.0, 0.0), 0.0),
                Plane(vec3f(0.0, -1.0, 0.0), 2.0),
                Plane(vec3f(1.0, 0.0, 0.0), -6.0),
                Plane(vec3f(-1.0, 0.0, 0.0), 10.0),
            ),
        );
}

// Places a camera at `(5, 0, 0)`, looking along world +x with +y up.
// World z becomes view x, world y stays view y, and world `x - 5`
// becomes view depth `-z`.
fn view_from_world() -> mat4x4f {
    return mat4x4f(
            vec4f(0.0, 0.0, -1.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 5.0, 1.0),
        );
}

// Builds an exact perspective matrix without trigonometry: 90° vertical
// field of view, aspect ratio 2, near distance 1, and far distance 3.
// The x/y scales are 0.5 and 1. Depth is `(-1.5 * z - 1.5) / -z`,
// so `z = -1` maps to 0 and `z = -3` maps to 1.
fn exact_perspective() -> mat4x4f {
    return mat4x4f(
            vec4f(0.5, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, -1.5, -1.0),
            vec4f(0.0, 0.0, -1.5, 0.0),
        );
}

// Sets bit `i` when selected plane `i` matches the expected normal and
// offset within the absolute `tolerance`. Unselected bits stay clear.
fn planes_near(frustum: Frustum, expected: Frustum, tolerance: f32, mask: u32) -> u32 {
    var actual = frustum.planes;
    var wanted = expected.planes;
    var matched = 0u;
    for(var i = 0u; i < 6u; i++) {
        let same_normal = approx_eq_abs_vec3f(actual[i].normal, wanted[i].normal, tolerance);
        let same_offset = approx_eq_abs_f32(actual[i].offset, wanted[i].offset, tolerance);
        if (mask & (1u << i)) != 0u && same_normal && same_offset {
            matched |= 1u << i;
        }
    }
    return matched;
}

// Supplies independent expected planes for `exact_perspective` in view space.
// The side normals are normalized `(±0.5, 0, -1)` and `(0, ±1, -1)`;
// the depth boundaries are `-z = 1` and `-z = 3`.
fn perspective_planes() -> Frustum {
    return Frustum(
            array<Plane, 6>(
                Plane(vec3f(0.4472136, 0.0, -0.8944272), 0.0),
                Plane(vec3f(-0.4472136, 0.0, -0.8944272), 0.0),
                Plane(vec3f(0.0, 0.70710678, -0.70710678), 0.0),
                Plane(vec3f(0.0, -0.70710678, -0.70710678), 0.0),
                Plane(vec3f(0.0, 0.0, -1.0), -1.0),
                Plane(vec3f(0.0, 0.0, 1.0), 3.0),
            ),
        );
}

// Checks whether `point` is inside or on all six frustum planes.
fn inside_all(frustum: Frustum, point: vec3f) -> bool {
    var planes = frustum.planes;
    var inside = true;
    for(var i = 0u; i < 6u; i++) {
        inside = inside && plane_signed_distance(planes[i], point) >= 0.0;
    }
    return inside;
}

// Builds an axis-aligned cube extending `half_size` from `centre` each way.
fn cube(centre: vec3f, half_size: f32) -> Box_3d_f32 {
    return Box_3d_f32(centre - half_size, centre + half_size);
}

// Extract all six expected planes from the exact matrix. The near plane
// must be at depth 1; using OpenGL's -1 to 1 depth bounds would place it at 0.6.
@expects(0x3fu)
fn test_frustum_from_matrix_perspective() -> u32 {
    let frustum = frustum_from_matrix(exact_perspective());
    return planes_near(frustum, perspective_planes(), tol, frustum_all_planes);
}

// The projection helper produces the expected planes, allowing extra
// trigonometric error for the side planes only.
@expects(vec2u(0x0fu, 0x30u))
fn test_frustum_from_matrix_projection_perspective() -> vec2u {
    let frustum = frustum_from_matrix(perspective_matrix(0.5 * pi, 2.0, 1.0, 3.0));
    return vec2u(
            planes_near(frustum, perspective_planes(), trig_tol, 0x0fu),
            planes_near(frustum, perspective_planes(), tol, 0x30u),
        );
}

// Reversing perspective depth puts the far boundary in slot 4 and the
// near boundary in slot 5.
@expects(vec2<bool>(true))
fn test_frustum_from_matrix_perspective_reversed() -> vec2<bool> {
    let frustum = frustum_from_matrix(perspective_matrix_reversed(0.5 * pi, 2.0, 1.0, 3.0));
    var planes = frustum.planes;
    return vec2(
            approx_eq_abs_vec3f(planes[4].normal, vec3f(0.0, 0.0, 1.0), tol)
            && approx_eq_abs_f32(planes[4].offset, 3.0, tol),
            approx_eq_abs_vec3f(planes[5].normal, vec3f(0.0, 0.0, -1.0), tol)
            && approx_eq_abs_f32(planes[5].offset, -1.0, tol),
        );
}

// An infinite reversed projection leaves slot 4 with zero normal and offset
// 1. A distant sphere passes, while a sphere before the near boundary in
// slot 5 is rejected.
@expects(vec4<bool>(true))
fn test_frustum_from_matrix_infinite_reversed() -> vec4<bool> {
    let frustum = frustum_from_matrix(perspective_matrix_infinite_reversed(0.5 * pi, 2.0, 1.0));
    var planes = frustum.planes;
    return vec4(
            all(planes[4].normal == vec3f(0.0)) && planes[4].offset == 1.0,
            approx_eq_abs_vec3f(planes[5].normal, vec3f(0.0, 0.0, -1.0), tol)
            && approx_eq_abs_f32(planes[5].offset, -1.0, tol),
            frustum_overlaps_sphere(frustum, vec3f(0.0, 0.0, -1e15), 1.0, frustum_all_planes),
            !frustum_overlaps_sphere(frustum, vec3f(0.0, 0.0, -0.5), 0.25, frustum_all_planes),
        );
}

// Combining an off-centre orthographic projection with a rotated and
// translated camera gives the expected world-space normals and offsets.
@expects(0x3fu)
fn test_frustum_from_matrix_orthographic_world() -> u32 {
    let clip_from_world = orthographic_matrix(-1.0, 3.0, 0.0, 2.0, 1.0, 5.0) * view_from_world();
    return planes_near(
            frustum_from_matrix(clip_from_world),
            box_frustum(),
            tol,
            frustum_all_planes,
        );
}

// Reversing orthographic depth exchanges the near and far plane slots.
@expects(0x3fu)
fn test_frustum_from_matrix_orthographic_reversed() -> u32 {
    let expected = Frustum(
            array<Plane, 6>(
                Plane(vec3f(1.0, 0.0, 0.0), 1.0),
                Plane(vec3f(-1.0, 0.0, 0.0), 3.0),
                Plane(vec3f(0.0, 1.0, 0.0), 0.0),
                Plane(vec3f(0.0, -1.0, 0.0), 2.0),
                Plane(vec3f(0.0, 0.0, 1.0), 5.0),
                Plane(vec3f(0.0, 0.0, -1.0), -1.0),
            ),
        );
    let frustum = frustum_from_matrix(orthographic_matrix_reversed(-1.0, 3.0, 0.0, 2.0, 1.0, 5.0));
    return planes_near(frustum, expected, tol, frustum_all_planes);
}

// Check world-space points after rotating and translating the camera.
// At view depth 2, the bounds are `|view x| <= 4` and `|view y| <= 2`;
// allowed depths run from 1 to 3. Outside points exceed these bounds.
@expects(vec4<bool>(true))
fn test_frustum_from_matrix_perspective_world_points() -> vec4<bool> {
    let frustum = frustum_from_matrix(exact_perspective() * view_from_world());
    let inside = vec4(
            inside_all(frustum, vec3f(7.0, 0.0, 0.0)),
            inside_all(frustum, vec3f(7.0, 0.0, 3.5)),
            inside_all(frustum, vec3f(7.0, 1.8, 0.0)),
            inside_all(frustum, vec3f(7.9, 0.0, 0.0)),
        );
    let outside = vec4(
            inside_all(frustum, vec3f(7.0, 0.0, 4.5)),
            inside_all(frustum, vec3f(7.0, -2.2, 0.0)),
            inside_all(frustum, vec3f(5.9, 0.0, 0.0)),
            inside_all(frustum, vec3f(8.1, 0.0, 0.0)),
        );
    return inside & !outside;
}

// A sphere beyond `planes[0]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_0() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 0u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(8.0, 1.0, -2.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(8.0, 1.0, -2.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, -2.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, -2.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[0]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_0() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 0u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(8.0, 1.0, -2.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// A sphere beyond `planes[1]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_1() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 1u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(8.0, 1.0, 4.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(8.0, 1.0, 4.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, 4.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, 4.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[1]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_1() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 1u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(8.0, 1.0, 4.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// A sphere beyond `planes[2]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_2() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 2u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(8.0, -1.0, 1.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(8.0, -1.0, 1.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(8.0, -1.0, 1.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(8.0, -1.0, 1.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[2]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_2() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 2u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(8.0, -1.0, 1.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// A sphere beyond `planes[3]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_3() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 3u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(8.0, 3.0, 1.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(8.0, 3.0, 1.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(8.0, 3.0, 1.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(8.0, 3.0, 1.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[3]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_3() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 3u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(8.0, 3.0, 1.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// A sphere beyond `planes[4]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_4() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 4u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(5.0, 1.0, 1.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(5.0, 1.0, 1.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(5.0, 1.0, 1.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(5.0, 1.0, 1.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[4]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_4() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 4u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(5.0, 1.0, 1.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// A sphere beyond `planes[5]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_sphere_plane_5() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 5u;
    let others = frustum_all_planes ^ only;
    return vec4(
            !frustum_overlaps_sphere(frustum, vec3f(11.0, 1.0, 1.0), 0.5, only),
            frustum_overlaps_sphere(frustum, vec3f(11.0, 1.0, 1.0), 0.5, others),
            frustum_classify_sphere(frustum, vec3f(11.0, 1.0, 1.0), 0.5, only) == frustum_outside,
            frustum_classify_sphere(frustum, vec3f(11.0, 1.0, 1.0), 0.5, others) == 0u,
        );
}

// A box beyond `planes[5]` fails when that plane alone is selected.
// It is fully inside the other five planes, so their classification is zero.
@expects(vec4<bool>(true))
fn test_frustum_box_plane_5() -> vec4<bool> {
    let frustum = box_frustum();
    let only = 1u << 5u;
    let others = frustum_all_planes ^ only;
    let box = cube(vec3f(11.0, 1.0, 1.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, box, only),
            frustum_overlaps_box(frustum, box, others),
            frustum_classify_box(frustum, box, only) == frustum_outside,
            frustum_classify_box(frustum, box, others) == 0u,
        );
}

// Sphere masks distinguish containment, one crossed face, two crossed faces,
// and all six crossed faces. Bits above 5 do not appear in the result.
@expects(vec4u(0u, 0x10u, 0x14u, 0x3fu))
fn test_frustum_classify_sphere_crossings() -> vec4u {
    let frustum = box_frustum();
    return vec4u(
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, 1.0), 0.5, frustum_all_planes),
            frustum_classify_sphere(frustum, vec3f(6.0, 1.0, 1.0), 0.5, frustum_all_planes),
            frustum_classify_sphere(frustum, vec3f(6.0, 0.0, 1.0), 0.5, frustum_all_planes),
            frustum_classify_sphere(frustum, vec3f(8.0, 1.0, 1.0), 100.0, 0xffffffffu),
        );
}

// At plane 4, outside contact counts as crossing and inside contact counts
// as containment. A separated sphere is rejected; a point on the plane is inside.
@expects(vec4<bool>(true))
fn test_frustum_sphere_touching() -> vec4<bool> {
    let frustum = box_frustum();
    let from_outside = vec3f(5.5, 1.0, 1.0);
    return vec4(
            frustum_overlaps_sphere(frustum, from_outside, 0.5, frustum_all_planes)
            && frustum_classify_sphere(frustum, from_outside, 0.5, frustum_all_planes) == 0x10u,
            frustum_classify_sphere(frustum, vec3f(6.5, 1.0, 1.0), 0.5, frustum_all_planes) == 0u,
            !frustum_overlaps_sphere(frustum, vec3f(5.4, 1.0, 1.0), 0.5, frustum_all_planes)
            && frustum_classify_sphere(frustum, vec3f(5.4, 1.0, 1.0), 0.5, frustum_all_planes)
            == frustum_outside,
            frustum_overlaps_sphere(frustum, vec3f(6.0, 1.0, 1.0), 0.0, frustum_all_planes)
            && frustum_classify_sphere(frustum, vec3f(6.0, 1.0, 1.0), 0.0, frustum_all_planes)
            == 0u,
        );
}

// Masks containing only bits above 5 select no planes. Like mask 0, they
// accept this sphere even though it lies outside the full frustum.
@expects(vec4<bool>(true))
fn test_frustum_sphere_unused_mask_bits() -> vec4<bool> {
    let frustum = box_frustum();
    let centre = vec3f(5.0, 1.0, 1.0);
    return vec4(
            frustum_overlaps_sphere(frustum, centre, 0.5, 0xffffffc0u),
            frustum_classify_sphere(frustum, centre, 0.5, 0xffffffc0u) == 0u,
            frustum_overlaps_sphere(frustum, centre, 0.5, 0u),
            frustum_classify_sphere(frustum, centre, 0.5, 0u) == 0u,
        );
}

// A sphere can pass both face tests yet miss their shared edge. Here its
// centre is about 0.28 from the edge, beyond radius 0.25; the conservative
// result nevertheless marks planes 2 and 4 as crossed.
@expects(vec2<bool>(true))
fn test_frustum_sphere_conservative_edge() -> vec2<bool> {
    let frustum = box_frustum();
    let centre = vec3f(5.8, -0.2, 1.0);
    return vec2(
            frustum_overlaps_sphere(frustum, centre, 0.25, frustum_all_planes),
            frustum_classify_sphere(frustum, centre, 0.25, frustum_all_planes) == 0x14u,
        );
}

// A plane with a zero normal and offset 1, like the plane at infinity, never
// rejects a sphere, wherever its centre is. Its bit stays clear for a radius
// below the offset and is set for a larger one.
@expects(vec4<bool>(true))
fn test_frustum_sphere_zero_normal_plane() -> vec4<bool> {
    var frustum = box_frustum();
    let centre = vec3f(-100.0, 1.0, 1.0);
    frustum.planes[4] = Plane(vec3f(0.0), 1.0);
    return vec4(
            frustum_overlaps_sphere(frustum, centre, 0.5, 0x10u),
            frustum_classify_sphere(frustum, centre, 0.5, 0x10u) == 0u,
            frustum_overlaps_sphere(frustum, centre, 2.0, 0x10u),
            frustum_classify_sphere(frustum, centre, 2.0, 0x10u) == 0x10u,
        );
}

// Box masks distinguish containment, one crossed face, two crossed faces,
// and all six crossed faces, ignoring input bits above 5.
@expects(vec4u(0u, 0x10u, 0x14u, 0x3fu))
fn test_frustum_classify_box_crossings() -> vec4u {
    let frustum = box_frustum();
    return vec4u(
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(7.0, 0.5, 0.5), vec3f(9.0, 1.5, 1.5)),
                frustum_all_planes,
            ),
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(5.5, 0.5, 0.5), vec3f(6.5, 1.5, 1.5)),
                frustum_all_planes,
            ),
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(5.5, -0.5, 0.5), vec3f(6.5, 0.5, 1.5)),
                frustum_all_planes,
            ),
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(0.0, -5.0, -5.0), vec3f(20.0, 5.0, 5.0)),
                0xffffffffu,
            ),
        );
}

// At plane 4, a box touching from outside counts as crossing, one touching
// from inside is contained, and a box separated from the plane is rejected.
@expects(vec4<bool>(true))
fn test_frustum_box_touching() -> vec4<bool> {
    let frustum = box_frustum();
    let from_outside = Box_3d_f32(vec3f(5.0, 0.5, 0.5), vec3f(6.0, 1.5, 1.5));
    let beyond = Box_3d_f32(vec3f(5.0, 0.5, 0.5), vec3f(5.9, 1.5, 1.5));
    return vec4(
            frustum_overlaps_box(frustum, from_outside, frustum_all_planes),
            frustum_classify_box(frustum, from_outside, frustum_all_planes) == 0x10u,
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(6.0, 0.5, 0.5), vec3f(7.0, 1.5, 1.5)),
                frustum_all_planes,
            ) == 0u,
            !frustum_overlaps_box(frustum, beyond, frustum_all_planes)
            && frustum_classify_box(frustum, beyond, frustum_all_planes) == frustum_outside,
        );
}

// Empty boxes are rejected even with no planes selected. A reversed bound
// also makes a box empty. Ignored mask bits let a nonempty outside box pass.
@expects(vec4<bool>(true))
fn test_frustum_box_empty_and_unused_mask_bits() -> vec4<bool> {
    let frustum = box_frustum();
    let empty = box_empty_3d_f32();
    let inverted = Box_3d_f32(vec3f(8.0, 1.0, 1.0), vec3f(7.0, 1.5, 1.5));
    let away = cube(vec3f(5.0, 1.0, 1.0), 0.25);
    return vec4(
            !frustum_overlaps_box(frustum, empty, frustum_all_planes)
            && !frustum_overlaps_box(frustum, empty, 0u),
            frustum_classify_box(frustum, empty, frustum_all_planes) == frustum_outside
            && frustum_classify_box(frustum, empty, 0u) == frustum_outside,
            !frustum_overlaps_box(frustum, inverted, frustum_all_planes),
            frustum_overlaps_box(frustum, away, 0xffffffc0u)
            && frustum_classify_box(frustum, away, 0xffffffc0u) == 0u,
        );
}

// Corner selection must handle mixed normal signs and nonunit lengths.
// The tested inside regions are `x + y >= 2` and `y >= x`, with normal
// lengths about 1.41 and 4.24.
@expects(vec4u(0xffffffffu, 0x1u, 0x0u, 0xffffffffu))
fn test_frustum_box_corner_choice() -> vec4u {
    var frustum = box_frustum();
    frustum.planes[0] = Plane(vec3f(1.0, 1.0, 0.0), -2.0);
    frustum.planes[1] = Plane(vec3f(-3.0, 3.0, 0.0), 0.0);
    return vec4u(
            frustum_classify_box(frustum, Box_3d_f32(vec3f(0.0), vec3f(1.5, 0.4, 1.0)), 0x1u),
            frustum_classify_box(frustum, Box_3d_f32(vec3f(0.0), vec3f(1.5, 0.6, 1.0)), 0x1u),
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(0.0, 1.0, 0.0), vec3f(0.5, 2.0, 1.0)),
                0x2u,
            ),
            frustum_classify_box(
                frustum,
                Box_3d_f32(vec3f(0.6, 0.0, 0.0), vec3f(1.0, 0.5, 1.0)),
                0x2u,
            ),
        );
}

// Multiplying all normals and offsets by 3 preserves the expected box
// crossing mask and rejection results.
@expects(vec4<bool>(true))
fn test_frustum_box_scaled_planes() -> vec4<bool> {
    var frustum = box_frustum();
    for(var i = 0u; i < 6u; i++) {
        frustum.planes[i] = Plane(frustum.planes[i].normal * 3.0, frustum.planes[i].offset * 3.0);
    }
    let crossing = Box_3d_f32(vec3f(5.5, 0.5, 0.5), vec3f(6.5, 1.5, 1.5));
    let outside = Box_3d_f32(vec3f(5.0, 0.5, 0.5), vec3f(5.9, 1.5, 1.5));
    return vec4(
            frustum_classify_box(frustum, crossing, frustum_all_planes) == 0x10u,
            frustum_overlaps_box(frustum, crossing, frustum_all_planes),
            frustum_classify_box(frustum, outside, frustum_all_planes) == frustum_outside,
            !frustum_overlaps_box(frustum, outside, frustum_all_planes),
        );
}

// The box frustum's corners are exact: bit 0 picks z = 3 over z = -1, bit 1
// picks y = 2 over y = 0, and bit 2 picks x = 10 over x = 6. Scaling planes
// by powers of two, as nonunit normals, leaves the corners unchanged. This
// includes mixing normals as long as 2^50 or 2^60 with ones as short as
// 2^-50 or 2^-60, whose triple products would overflow or underflow.
@expects(vec4u(0xffu))
fn test_frustum_corners_box() -> vec4u {
    var small = box_frustum();
    var large = box_frustum();
    var extreme = box_frustum();
    for(var i = 0u; i < 6u; i++) {
        let small_scale = f32(1u << (i % 3u));
        let large_scale = select(8.881784197001252e-16, 1125899906842624.0, (i & 1u) == 0u);
        let extreme_scale = select(1152921504606846976.0, 8.673617379884035e-19, (i % 3u) == 1u);
        small.planes[i] = Plane(
                small.planes[i].normal * small_scale,
                small.planes[i].offset * small_scale,
            );
        large.planes[i] = Plane(
                large.planes[i].normal * large_scale,
                large.planes[i].offset * large_scale,
            );
        extreme.planes[i] = Plane(
                extreme.planes[i].normal * extreme_scale,
                extreme.planes[i].offset * extreme_scale,
            );
    }
    var corners = frustum_corners(box_frustum());
    var small_corners = frustum_corners(small);
    var large_corners = frustum_corners(large);
    var extreme_corners = frustum_corners(extreme);
    var matched = vec4u(0u);
    for(var i = 0u; i < 8u; i++) {
        let expected = vec3f(
                select(6.0, 10.0, (i & 4u) != 0u),
                select(0.0, 2.0, (i & 2u) != 0u),
                select(-1.0, 3.0, (i & 1u) != 0u),
            );
        let same = vec4(
                all(corners[i] == expected),
                all(small_corners[i] == expected),
                all(large_corners[i] == expected),
                all(extreme_corners[i] == expected),
            );
        matched |= select(vec4u(0u), vec4u(1u << i), same);
    }
    return matched;
}

// Bounds of the box frustum stay exact with every plane scaled by 2^50, or
// every plane by 2^-50. Then every corner meets three planes whose triple
// product of normals, 2^150 or 2^-150, would overflow or underflow.
@expects(vec4<bool>(true))
fn test_frustum_bounds_scaled_planes() -> vec4<bool> {
    var large = box_frustum();
    var small = box_frustum();
    for(var i = 0u; i < 6u; i++) {
        large.planes[i] = Plane(
                large.planes[i].normal * 1125899906842624.0,
                large.planes[i].offset * 1125899906842624.0,
            );
        small.planes[i] = Plane(
                small.planes[i].normal * 8.881784197001252e-16,
                small.planes[i].offset * 8.881784197001252e-16,
            );
    }
    let large_bounds = frustum_bounds(large);
    let small_bounds = frustum_bounds(small);
    return vec4(
            all(large_bounds.low == vec3f(6.0, 0.0, -1.0)),
            all(large_bounds.high == vec3f(10.0, 2.0, 3.0)),
            all(small_bounds.low == vec3f(6.0, 0.0, -1.0)),
            all(small_bounds.high == vec3f(10.0, 2.0, 3.0)),
        );
}

// A large box containing the near plane, and one containing the whole
// frustum, have all eight of their corners outside the frustum, yet both
// overlap it. The plane test and the bounds test must both keep them.
@expects(vec4<bool>(true))
fn test_frustum_bounds_keep_enclosing_boxes() -> vec4<bool> {
    let frustum = frustum_from_matrix(exact_perspective());
    let bounds = frustum_bounds(frustum);
    let near_inside = Box_3d_f32(vec3f(-50.0, -50.0, -2.0), vec3f(50.0, 50.0, 0.5));
    let around = Box_3d_f32(vec3f(-50.0, -50.0, -50.0), vec3f(50.0, 50.0, 50.0));
    return vec4(
            frustum_overlaps_box(frustum, near_inside, frustum_all_planes),
            box_overlaps_3d_f32(bounds, near_inside),
            frustum_overlaps_box(frustum, around, frustum_all_planes),
            box_overlaps_3d_f32(bounds, around),
        );
}

// `exact_perspective` has `|x| <= 2 * depth` and `|y| <= depth` for depths 1
// to 3 along -z. Corner 0 is near bottom left and corner 7 far top right.
@expects(0xffu)
fn test_frustum_corners_perspective() -> u32 {
    let corner_tol = 0.00002;
    var corners = frustum_corners(frustum_from_matrix(exact_perspective()));
    var matched = 0u;
    for(var i = 0u; i < 8u; i++) {
        let depth = select(1.0, 3.0, (i & 4u) != 0u);
        let x = select(-2.0, 2.0, (i & 1u) != 0u) * depth;
        let y = select(-1.0, 1.0, (i & 2u) != 0u) * depth;
        if approx_eq_abs_vec3f(corners[i], vec3f(x, y, -depth), corner_tol) {
            matched |= 1u << i;
        }
    }
    return matched;
}

// The bounds of `exact_perspective` span its far corners in x and y and its
// two depth planes in z.
@expects(vec2<bool>(true))
fn test_frustum_bounds_perspective() -> vec2<bool> {
    let corner_tol = 0.00002;
    let bounds = frustum_bounds(frustum_from_matrix(exact_perspective()));
    return vec2(
            approx_eq_abs_vec3f(bounds.low, vec3f(-6.0, -3.0, -3.0), corner_tol),
            approx_eq_abs_vec3f(bounds.high, vec3f(6.0, 3.0, -1.0), corner_tol),
        );
}

// A large box beside the far right edge of `exact_perspective` reaches inside
// every plane, so the plane test keeps it. Within depths 1 to 3 the frustum
// has `x <= 6`, and the box starts at `x = 6.5`, so the bounds reject it.
// Starting at `x = 5.5` instead, the box contains `(5.5, 0, -2.9)` inside the
// frustum, and both tests keep it.
@expects(vec4<bool>(true))
fn test_frustum_bounds_reject_beside_corner() -> vec4<bool> {
    let frustum = frustum_from_matrix(exact_perspective());
    let bounds = frustum_bounds(frustum);
    let beside = Box_3d_f32(vec3f(6.5, -1.0, -10.0), vec3f(30.0, 1.0, -2.6));
    let reaching = Box_3d_f32(vec3f(5.5, -1.0, -10.0), vec3f(30.0, 1.0, -2.6));
    return vec4(
            frustum_overlaps_box(frustum, beside, frustum_all_planes),
            !box_overlaps_3d_f32(bounds, beside),
            frustum_overlaps_box(frustum, reaching, frustum_all_planes),
            box_overlaps_3d_f32(bounds, reaching),
        );
}

// Rotations by -45° and +45° about z, turning the box's x axis toward
// `(1, -1, 0)` and `(1, 1, 0)` respectively.
const c45 = 0.70710678;

fn turn_down() -> mat3x3f {
    return mat3x3f(
            vec3f(c45, -c45, 0.0),
            vec3f(c45, c45, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
}

fn turn_up() -> mat3x3f {
    return mat3x3f(
            vec3f(c45, c45, 0.0),
            vec3f(-c45, c45, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
}

// Plane 0 becomes `x + y >= 2`. A thin slab centred at `(0.5, 0.5, 0.5)`,
// where `x + y = 1`, reaches only `x + y = 1.14` when lying along
// `(1, -1, 0)`, so it is rejected, although its axis-aligned bounds reach
// `x + y = 2.56` and pass. Lying along `(1, 1, 0)`, it reaches
// `x + y = 2.56` and crosses the plane.
@expects(vec4<bool>(true))
fn test_frustum_oriented_box_tilted() -> vec4<bool> {
    var frustum = box_frustum();
    frustum.planes[0] = Plane(vec3f(1.0, 1.0, 0.0), -2.0);
    let slab = Box_3d_f32(vec3f(-1.0, -0.1, -0.1), vec3f(1.0, 0.1, 0.1));
    let centre = vec3f(0.5);
    let across = !frustum_overlaps_oriented_box(frustum, slab, turn_down(), centre, 0x1u)
        && frustum_classify_oriented_box(frustum, slab, turn_down(), centre, 0x1u)
        == frustum_outside;
    let along = frustum_overlaps_oriented_box(frustum, slab, turn_up(), centre, 0x1u)
        && frustum_classify_oriented_box(frustum, slab, turn_up(), centre, 0x1u) == 0x1u;
    return vec4(
            across,
            frustum_overlaps_box(frustum, box_transform_3d(slab, turn_down(), centre), 0x1u),
            along,
            // Other planes: the box lies outside plane 4, `x >= 6`, either way.
            frustum_classify_oriented_box(frustum, slab, turn_up(), centre, 0x10u)
            == frustum_outside,
        );
}

// Scaling x by 2 and moving by `(5.5, 1, 1)` puts local x from 0.2 to 0.4 at
// world x from 5.9 to 6.3, crossing plane 4 (`x >= 6`). Local x from 0 to 0.2
// lands at 5.9 at most, outside. Without the scale, both would be outside.
@expects(vec4<bool>(true))
fn test_frustum_oriented_box_scale_translation() -> vec4<bool> {
    let frustum = box_frustum();
    let linear = mat3x3f(
            vec3f(2.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let translation = vec3f(5.5, 1.0, 1.0);
    let crossing = Box_3d_f32(vec3f(0.2, -0.4, -0.4), vec3f(0.4, 0.4, 0.4));
    let outside = Box_3d_f32(vec3f(0.0, -0.4, -0.4), vec3f(0.2, 0.4, 0.4));
    return vec4(
            frustum_overlaps_oriented_box(
                frustum,
                crossing,
                linear,
                translation,
                frustum_all_planes,
            ),
            frustum_classify_oriented_box(
                frustum,
                crossing,
                linear,
                translation,
                frustum_all_planes,
            ) == 0x10u,
            !frustum_overlaps_oriented_box(
                frustum,
                outside,
                linear,
                translation,
                frustum_all_planes,
            ),
            frustum_classify_oriented_box(frustum, outside, linear, translation, frustum_all_planes)
            == frustum_outside,
        );
}

// Mirroring x and moving by 13 puts local x from 3.5 to 4.5 at world x from
// 8.5 to 9.5, inside the frustum. A singular matrix that drops z flattens a
// box spanning local z from -100 to 100 onto world `z = 1` (inside) or
// `z = 5` (beyond plane 1, `z <= 3`).
@expects(vec4<bool>(true))
fn test_frustum_oriented_box_mirror_and_flatten() -> vec4<bool> {
    let frustum = box_frustum();
    let mirror = mat3x3f(
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let mirrored = Box_3d_f32(vec3f(3.5, 0.5, 0.5), vec3f(4.5, 1.5, 1.5));
    let flatten = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0),
        );
    let tall = Box_3d_f32(vec3f(-0.5, -0.5, -100.0), vec3f(0.5, 0.5, 100.0));
    return vec4(
            frustum_classify_oriented_box(
                frustum,
                mirrored,
                mirror,
                vec3f(13.0, 0.0, 0.0),
                frustum_all_planes,
            ) == 0u,
            frustum_overlaps_oriented_box(
                frustum,
                mirrored,
                mirror,
                vec3f(13.0, 0.0, 0.0),
                frustum_all_planes,
            ),
            frustum_classify_oriented_box(
                frustum,
                tall,
                flatten,
                vec3f(8.0, 1.0, 1.0),
                frustum_all_planes,
            ) == 0u,
            frustum_classify_oriented_box(
                frustum,
                tall,
                flatten,
                vec3f(8.0, 1.0, 5.0),
                frustum_all_planes,
            ) == frustum_outside,
        );
}

// Empty boxes are rejected even with no planes selected. Ignored mask bits
// let a nonempty box outside the frustum pass, with no crossed planes.
@expects(vec4<bool>(true))
fn test_frustum_oriented_box_empty_and_unused_mask_bits() -> vec4<bool> {
    let frustum = box_frustum();
    let empty = box_empty_3d_f32();
    let away = cube(vec3f(0.0), 0.25);
    let translation = vec3f(5.0, 1.0, 1.0);
    return vec4(
            !frustum_overlaps_oriented_box(
                frustum,
                empty,
                turn_up(),
                translation,
                frustum_all_planes,
            ) && !frustum_overlaps_oriented_box(frustum, empty, turn_up(), translation, 0u),
            frustum_classify_oriented_box(frustum, empty, turn_up(), translation, 0u)
            == frustum_outside,
            frustum_overlaps_oriented_box(frustum, away, turn_up(), translation, 0xffffffc0u),
            frustum_classify_oriented_box(frustum, away, turn_up(), translation, 0xffffffc0u) == 0u,
        );
}

// The square at depth d has x and y in [-d, d], for 1 <= d <= 3.
fn square_frustum() -> Frustum {
    return Frustum(
            array<Plane, 6>(
                Plane(vec3f(1.0, 0.0, -1.0), 0.0),
                Plane(vec3f(-1.0, 0.0, -1.0), 0.0),
                Plane(vec3f(0.0, 1.0, -1.0), 0.0),
                Plane(vec3f(0.0, -1.0, -1.0), 0.0),
                Plane(vec3f(0.0, 0.0, -1.0), -1.0),
                Plane(vec3f(0.0, 0.0, 1.0), 3.0),
            ),
        );
}

// The reflected shear maps (u,v,w) to (u-v,-u,w). The translated
// box reaches both side planes separately, but x+y = 8-v is at least
// 6.5, beyond the far corner. Moving left by 0.5 puts (3,3,-3) on it.
@expects(vec4<bool>(true, false, false, true))
fn test_frustum_sheared_box_face_gap() -> vec4<bool> {
    let f = square_frustum();
    let box = Box_3d_f32(vec3f(-2.0, 1.0, -1.0), vec3f(2.0, 1.5, 1.0));
    let linear = mat3x3f(
            vec3f(1.0, -1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let t = vec3f(4.0, 4.0, -3.0);
    return vec4<bool>(
            frustum_overlaps_oriented_box(f, box, linear, t, frustum_all_planes),
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, vec3f(3.5, 4.0, -3.0)),
        );
}

// The rod spans both side planes and its x+y interval lies within [0,6].
// Yet x+y+2z <= 0 throughout the frustum and the rod's minimum is
// 5 - 0.25 - 4.25 = 0.5. This normal is perpendicular to the sloping
// top-right edge and the rod. At x=y=2.25 the rod touches that edge
// at (2.125,2.125,-2.125). Reflecting x and y gives the same gap
// and contact at the bottom-left edge, even with rescaled planes.

@expects(vec4<bool>(true, true, false, true))
fn test_frustum_sloping_edge_gap() -> vec4<bool> {
    var f = square_frustum();

    let sign_xy = 1.0;
    let h = vec3f(1.0, 0.125, 0.125);
    let box = Box_3d_f32(-h, h);
    let linear = mat3x3f(
            vec3f(1.0, -1.0, 0.0),
            vec3f(1.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let t = vec3f(vec2f(2.5 * sign_xy), -2.0);
    return vec4<bool>(
            frustum_overlaps_oriented_box(f, box, linear, t, frustum_all_planes),
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, vec3f(vec2f(2.25 * sign_xy), -2.0)),
        );
}

@expects(vec4<bool>(true, true, false, true))
fn test_frustum_sloping_edge_gap_mirrored() -> vec4<bool> {
    var f = square_frustum();

    f.planes[0] = Plane(vec3f(8.0, 0.0, -8.0), 0.0);
    f.planes[2] = Plane(vec3f(0.0, 0.25, -0.25), 0.0);
    f.planes[5] = Plane(vec3f(0.0, 0.0, 2.0), 6.0);

    let sign_xy = -1.0;
    let h = vec3f(1.0, 0.125, 0.125);
    let box = Box_3d_f32(-h, h);
    let linear = mat3x3f(
            vec3f(1.0, -1.0, 0.0),
            vec3f(1.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let t = vec3f(vec2f(2.5 * sign_xy), -2.0);
    return vec4<bool>(
            frustum_overlaps_oriented_box(f, box, linear, t, frustum_all_planes),
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, t),
            frustum_overlaps_oriented_box_sat(f, box, linear, vec3f(vec2f(2.25 * sign_xy), -2.0)),
        );
}

// A rectangle in the plane x+y=7 misses the far corner despite
// reaching both side planes. At x+y=6 it touches (3,3,-3).
@expects(vec4<bool>(true, false, false, true))
fn test_frustum_rank_two_box() -> vec4<bool> {
    let f = square_frustum();
    let box = cube(vec3f(0.0), 1.0);
    let sheet = mat3x3f(
            vec3f(1.0, -1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
            vec3f(0.0),
        );
    let t = vec3f(3.5, 3.5, -3.0);
    return vec4<bool>(
            frustum_overlaps_oriented_box(f, box, sheet, t, frustum_all_planes),
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, sheet, t),
            frustum_overlaps_oriented_box_sat(f, box, sheet, t),
            frustum_overlaps_oriented_box_sat(f, box, sheet, vec3f(3.0, 3.0, -3.0)),
        );
}

// Only the segment's direction survives. Its x+y is constant at 5,
// missing the depth-2 square. At depth 3 its midpoint is inside.
@expects(vec4<bool>(true, false, true, false))
fn test_frustum_collapsed_box() -> vec4<bool> {
    let f = square_frustum();
    let box = cube(vec3f(0.0), 1.0);
    let line = mat3x3f(
            vec3f(0.0),
            vec3f(0.0),
            vec3f(1.0, -1.0, 0.0),
        );
    let t = vec3f(2.5, 2.5, -2.0);
    return vec4<bool>(
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, line, t),
            frustum_overlaps_oriented_box_sat(f, box, line, t),
            frustum_overlaps_oriented_box_sat(f, box, line, vec3f(2.5, 2.5, -3.0)),
            frustum_overlaps_oriented_box_sat(f, box, mat3x3f(), t),
        );
}

@expects(vec4<bool>(false, false, true, true))
fn test_frustum_empty_and_point_box() -> vec4<bool> {
    let f = box_frustum();
    let t = vec3f(6.0, 0.0, -1.0);
    let point = cube(vec3f(0.0), 0.0);
    let linear = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    return vec4<bool>(
            frustum_corners_overlap_oriented_box(frustum_corners(f), box_empty_3d_f32(), linear, t),
            frustum_overlaps_oriented_box_sat(f, box_empty_3d_f32(), linear, t),
            frustum_corners_overlap_oriented_box(frustum_corners(f), point, linear, t),
            frustum_overlaps_oriented_box_sat(f, point, linear, t),
        );
}

// Unscaled face axes would give products of magnitude 2^160.
// The huge box contains the frustum, then starts at z=0 and misses it.
@expects(vec4<bool>(true, true, false, false))
fn test_frustum_large_box_projection() -> vec4<bool> {
    let f = square_frustum();
    let s = 1099511627776.0f;
    let linear = mat3x3f(
            vec3f(s, 0.0, 0.0),
            vec3f(0.0, s, 0.0),
            vec3f(0.0, 0.0, s),
        );
    let box = cube(vec3f(0.0), s);
    let behind = Box_3d_f32(vec3f(-s, -s, 0.0), vec3f(s));
    return vec4<bool>(
            frustum_corners_overlap_oriented_box(frustum_corners(f), box, linear, vec3f(0.0)),
            frustum_overlaps_oriented_box_sat(f, box, linear, vec3f(0.0)),
            frustum_corners_overlap_oriented_box(frustum_corners(f), behind, linear, vec3f(0.0)),
            frustum_overlaps_oriented_box_sat(f, behind, linear, vec3f(0.0)),
        );
}

// Both sheets lie at z=0, beyond every corner. Their only candidate
// normals have z components 2^-141 and 2^-126. Skip the former whether
// it survives or flushes to zero. The smallest normal must still reject.
@expects(vec2<bool>(true, false))
fn test_frustum_face_axis_underflow() -> vec2<bool> {
    let corners = frustum_corners(square_frustum());
    let box = cube(vec3f(0.0), 1.0);
    let s = 8.673617379884035e-19f; // 2^-60
    let a = vec3f(s, 2.0 * s, 0.0);
    let tiny = mat3x3f(
            a,
            vec3f(3.0 * s, 6.000000476837158 * s, 0.0),
            vec3f(0.0),
        );
    let small = mat3x3f(
            a,
            vec3f(3.0 * s, 6.015625 * s, 0.0),
            vec3f(0.0),
        );
    return vec2<bool>(
            frustum_corners_overlap_oriented_box(corners, box, tiny, vec3f(0.0)),
            frustum_corners_overlap_oriented_box(corners, box, small, vec3f(0.0)),
        );
}

// In local coordinates the frustum lies near x=1024, between two
// point boxes. Without axis rescaling the projected x coordinates
// and both point projections would exceed the finite f32 range.
@expects(vec4<bool>(false))
fn test_frustum_large_point_projections() -> vec4<bool> {
    let f = square_frustum();
    let s = 1099511627776.0f;
    let linear = mat3x3f(
            vec3f(s, 0.0, 0.0),
            vec3f(0.0, s, 0.0),
            vec3f(0.0, 0.0, s),
        );
    let t = vec3f(-1024.0 * s, 0.0, -2.0);
    let left = cube(vec3f(512.0, 0.0, 0.0), 0.0);
    let right = cube(vec3f(2048.0, 0.0, 0.0), 0.0);
    return vec4<bool>(
            frustum_corners_overlap_oriented_box(frustum_corners(f), left, linear, t),
            frustum_corners_overlap_oriented_box(frustum_corners(f), right, linear, t),
            frustum_overlaps_oriented_box_sat(f, left, linear, t),
            frustum_overlaps_oriented_box_sat(f, right, linear, t),
        );
}
