// Generated from src/shaders/geom/plane.test.wesl.j2. Do not edit.
// Tests plane construction, signed distances, point projection,
// normalization, transforms, local frames, and ray intersections.
import nibe_gpu::geom::plane::{
    Plane_vec3f,
    plane_from_point_normal_vec3f,
    plane_from_points_vec3f,
    plane_normalize_vec3f,
    plane_project_point_vec3f,
    plane_ray_interval_vec3f,
    plane_signed_distance_vec3f,
    plane_to_local_vec3f,
    plane_transform_vec3f
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec3f};

// Absolute tolerance for a few rounding steps near 1 from dot products
// and `inverseSqrt`.
const tol = 0.000001;

// Checks the normal components and offset against expected values using `tol`.
fn plane_near(plane: Plane_vec3f, normal: vec3f, offset: f32) -> bool {
    return approx_eq_abs_vec3f(plane.normal, normal, tol)
        && approx_eq_abs_f32(plane.offset, offset, tol);
}

// Constructing `z = 3` with normal `(0, 0, 2)` preserves that normal.
// Distances are doubled, and points below the surface have negative distance.
@expects(vec4<bool>(true))
fn test_plane_from_point_normal_keeps_normal() -> vec4<bool> {
    let plane = plane_from_point_normal_vec3f(vec3f(1.0, 2.0, 3.0), vec3f(0.0, 0.0, 2.0));
    return vec4(
            all(plane.normal == vec3f(0.0, 0.0, 2.0)),
            plane.offset == -6.0,
            plane_signed_distance_vec3f(plane, vec3f(5.0, -7.0, 4.0)) == 2.0,
            plane_signed_distance_vec3f(plane, vec3f(-9.0, 8.0, 1.0)) == -4.0,
        );
}

// The exact plane equation value is 1, but large positive and negative terms can
// lose the small term during addition. The error bound uses their total
// magnitude, 2^31 + 1. At most four roundings, each bounded by 128 (half an
// ULP at 2^31), allow an absolute error of 512.
@expects(true)
fn test_plane_signed_distance_cancelling_terms() -> bool {
    let plane = Plane_vec3f(vec3f(1.0), 0.0);
    let point = vec3f(1073741824.0, 1.0, -1073741824.0);
    return approx_eq_abs_f32(plane_signed_distance_vec3f(plane, point), 1.0, 512.0);
}

// Unit normals project points onto the nearest point of each plane, along
// the normal. Points already on the plane stay unchanged.
@expects(vec4<bool>(true))
fn test_plane_project_point_unit_normal() -> vec4<bool> {
    let flat = Plane_vec3f(vec3f(0.0, 0.0, 1.0), -2.0);
    // The plane 0.6 x + 0.8 y = 5, 5 units from the origin.
    let tilted = Plane_vec3f(vec3f(0.6, 0.8, 0.0), -5.0);
    let projected = plane_project_point_vec3f(tilted, vec3f(0.0, 0.0, 4.0));
    return vec4(
            all(plane_project_point_vec3f(flat, vec3f(3.0, -1.0, 7.0)) == vec3f(3.0, -1.0, 2.0)),
            approx_eq_abs_vec3f(projected, vec3f(3.0, 4.0, 4.0), tol * 4.0),
            approx_eq_abs_f32(plane_signed_distance_vec3f(tilted, projected), 0.0, tol * 4.0),
            approx_eq_abs_vec3f(
                plane_project_point_vec3f(tilted, vec3f(3.0, 4.0, 1.0)),
                vec3f(3.0, 4.0, 1.0),
                tol * 4.0,
            ),
        );
}

// A zero normal leaves the point unchanged. A normal of length 2 scales
// the movement by 2 * 2 = 4: from z = 5 toward the plane z = 2, the point
// incorrectly moves 12 and ends at z = -7; the required movement is 3.
@expects(vec2<bool>(true))
fn test_plane_project_point_other_normals() -> vec2<bool> {
    let zero = Plane_vec3f(vec3f(0.0), 7.0);
    let doubled = Plane_vec3f(vec3f(0.0, 0.0, 2.0), -4.0);
    return vec2(
            all(plane_project_point_vec3f(zero, vec3f(1.0, -2.0, 3.0)) == vec3f(1.0, -2.0, 3.0)),
            all(plane_project_point_vec3f(doubled, vec3f(1.0, 1.0, 5.0)) == vec3f(1.0, 1.0, -7.0)),
        );
}

// The axis points define `x + y + z = 1`, with outward normal `(1, 1, 1) / √3`.
// Swapping two points reverses the normal and the distance signs.
@expects(vec4<bool>(true))
fn test_plane_from_points_unit_normal() -> vec4<bool> {
    let a = vec3f(1.0, 0.0, 0.0);
    let b = vec3f(0.0, 1.0, 0.0);
    let c = vec3f(0.0, 0.0, 1.0);
    let plane = plane_from_points_vec3f(a, b, c);
    let flipped = plane_from_points_vec3f(a, c, b);
    return vec4(
            plane_near(plane, vec3f(0.57735027), -0.57735027),
            plane_near(flipped, vec3f(-0.57735027), 0.57735027),
            approx_eq_abs_f32(plane_signed_distance_vec3f(plane, vec3f(0.0)), -0.57735027, tol),
            approx_eq_abs_f32(
                plane_signed_distance_vec3f(plane, vec3f(1.0, 1.0, 0.0)),
                0.57735027,
                tol,
            ),
        );
}

// Counter-clockwise points on `z = 5`, viewed from positive z, give a
// positive-z normal and offset -5. The other corners remain on the plane.
@expects(vec4<bool>(true))
fn test_plane_from_points_offset() -> vec4<bool> {
    let a = vec3f(-3.0, 4.0, 5.0);
    let b = vec3f(2.0, 4.0, 5.0);
    let c = vec3f(-3.0, 9.0, 5.0);
    let plane = plane_from_points_vec3f(a, b, c);
    return vec4(
            plane_near(plane, vec3f(0.0, 0.0, 1.0), -5.0),
            approx_eq_abs_f32(plane_signed_distance_vec3f(plane, b), 0.0, tol),
            approx_eq_abs_f32(plane_signed_distance_vec3f(plane, c), 0.0, tol),
            approx_eq_abs_f32(plane_signed_distance_vec3f(plane, vec3f(7.0, -2.0, 1.5)), -3.5, tol),
        );
}

// Repeated points and points on one line return a zero normal and offset.
@expects(vec4<bool>(true))
fn test_plane_from_points_degenerate() -> vec4<bool> {
    let point = vec3f(2.0, -1.0, 4.0);
    let same = plane_from_points_vec3f(point, point, point);
    let line = plane_from_points_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(4.0, 8.0, 12.0),
        );
    return vec4(
            all(same.normal == vec3f(0.0)),
            same.offset == 0.0,
            all(line.normal == vec3f(0.0)),
            line.offset == 0.0,
        );
}

// A normal of length 5 requires dividing both the normal and offset by 5.
// Normalization changes the measured distance from 2 to 0.4.
@expects(vec4<bool>(true))
fn test_plane_normalize_scales() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 3.0, -4.0), 10.0);
    let unit = plane_normalize_vec3f(plane);
    let point = vec3f(9.0, 2.0, 3.5);
    return vec4(
            plane_near(unit, vec3f(0.0, 0.6, -0.8), 2.0),
            approx_eq_abs_f32(length(unit.normal), 1.0, tol),
            approx_eq_abs_f32(plane_signed_distance_vec3f(unit, point), 0.4, tol),
            approx_eq_abs_f32(plane_signed_distance_vec3f(plane, point), 2.0, tol),
        );
}

// Zero and short normals stay unchanged below squared length 2^-102.
// A normal above the cutoff is normalized along with its offset.
@expects(vec4<bool>(true))
fn test_plane_normalize_short_normals() -> vec4<bool> {
    let zero = plane_normalize_vec3f(Plane_vec3f(vec3f(0.0), -2.0));
    // This normal's squared length, 1e-40, is below the cutoff.
    let tiny = plane_normalize_vec3f(Plane_vec3f(vec3f(0.0, 1e-20, 0.0), 3.0));
    // This normal's squared length, 1e-30, exceeds the cutoff of about 1.97e-31.
    let small = plane_normalize_vec3f(Plane_vec3f(vec3f(0.0, 0.0, -1e-15), 3e-15));
    return vec4(
            all(zero.normal == vec3f(0.0)) && zero.offset == -2.0,
            all(tiny.normal == vec3f(0.0, 1e-20, 0.0)) && tiny.offset == 3.0,
            approx_eq_abs_vec3f(small.normal, vec3f(0.0, 0.0, -1.0), tol),
            approx_eq_abs_f32(small.offset, 3.0, 0.000004),
        );
}

// The ray reaches `z = 2` at `t = 0.5`, even when the normal is scaled
// and reversed. A crossing exactly at both range endpoints still hits.
@expects(vec4<bool>(true))
fn test_plane_ray_crossing() -> vec4<bool> {
    let up = Plane_vec3f(vec3f(0.0, 0.0, 1.0), -2.0);
    let down = Plane_vec3f(vec3f(0.0, 0.0, -3.0), 6.0);
    let origin = vec3f(1.0, -1.0, 0.0);
    let direction = vec3f(0.5, 2.0, 4.0);
    let from_up = plane_ray_interval_vec3f(up, origin, direction, 0.0, 10.0);
    let from_down = plane_ray_interval_vec3f(down, origin, direction, 0.0, 10.0);
    let at_end = plane_ray_interval_vec3f(up, origin, direction, 0.5, 0.5);
    return vec4(
            all(from_up == vec2f(0.5)),
            all(from_down == vec2f(0.5)),
            all(at_end == vec2f(0.5)),
            all(origin + from_up.x * direction == vec3f(1.25, 0.0, 2.0)),
        );
}

// Crossings must lie within the requested range. A negative lower bound
// can include a hit behind the origin; a reversed range always misses.
@expects(vec4<bool>(true))
fn test_plane_ray_range() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 0.0, 1.0), -2.0);
    let origin = vec3f(0.0, 0.0, 4.0);
    let direction = vec3f(0.0, 0.0, 4.0);
    return vec4(
            all(plane_ray_interval_vec3f(plane, origin, direction, 0.0, 100.0) == vec2f(1.0, 0.0)),
            all(plane_ray_interval_vec3f(plane, origin, direction, -1.0, 100.0) == vec2f(-0.5)),
            all(plane_ray_interval_vec3f(plane, origin, -direction, 0.0, 0.49) == vec2f(1.0, 0.0)),
            all(plane_ray_interval_vec3f(plane, origin, -direction, 0.6, 0.4) == vec2f(1.0, 0.0)),
        );
}

// Parallel rays miss off the plane and return the whole valid range on it.
// This also covers a zero direction and rejection of a reversed range.
@expects(vec4<bool>(true))
fn test_plane_ray_parallel() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 0.0, 1.0), -2.0);
    let along = vec3f(3.0, -1.0, 0.0);
    return vec4(
            all(
                plane_ray_interval_vec3f(plane, vec3f(1.0, 1.0, 3.0), along, 0.0, 10.0)
                == vec2f(1.0, 0.0),
            ),
            all(
                plane_ray_interval_vec3f(plane, vec3f(1.0, 1.0, 2.0), along, -2.0, 10.0)
                == vec2f(-2.0, 10.0),
            ),
            all(
                plane_ray_interval_vec3f(plane, vec3f(1.0, 1.0, 2.0), along, 10.0, -2.0)
                == vec2f(1.0, 0.0),
            ),
            all(
                plane_ray_interval_vec3f(plane, vec3f(1.0, 1.0, 2.0), vec3f(0.0), 0.0, 1.0)
                == vec2f(0.0, 1.0),
            ),
        );
}

// A rate of 2^-60 is small but still nonparallel. Normal and direction
// `(0, 0, 2^-30)` reach `z = 2` at `t = 2^31`, if the range includes it.
@expects(vec2<bool>(true))
fn test_plane_ray_small_rate() -> vec2<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 0.0, 9.313225746154785e-10), -1.862645149230957e-9);
    let direction = vec3f(0.0, 0.0, 9.313225746154785e-10);
    return vec2(
            all(
                plane_ray_interval_vec3f(plane, vec3f(0.0), direction, 0.0, 1e10)
                == vec2f(2147483648.0),
            ),
            all(
                plane_ray_interval_vec3f(plane, vec3f(0.0), direction, 0.0, 1e9) == vec2f(1.0, 0.0),
            ),
        );
}

// Scaling x by 2 moves `x + y = 2` to `x / 2 + y = 2`. The inverse
// transpose gives normal `(1/2, 1, 0)`; times the determinant 2 this is
// `(1, 2, 0)` with offset -4. Transforming the normal by `linear` itself
// would give the wrong `(2, 1, 0)`.
@expects(vec2<bool>(true))
fn test_plane_transform_nonuniform_scale() -> vec2<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 1.0, 0.0), -2.0);
    let linear = mat3x3f(
            vec3f(2.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let moved = plane_transform_vec3f(plane, linear, vec3f(0.0));
    return vec2(
            all(moved.normal == vec3f(1.0, 2.0, 0.0)) && moved.offset == -4.0,
            // `(2, 1, 0)` maps to `(4, 1, 0)`: the value 1 is doubled to 2.
            plane_signed_distance_vec3f(moved, vec3f(4.0, 1.0, 0.0)) == 2.0,
        );
}

// Mirroring x moves `x = 1` to `x = -1`. The point `(2, 0, 0)`, on the
// positive side, maps to `(-2, 0, 0)`, so the normal must flip to `(-1, 0, 0)`.
@expects(vec4<bool>(true))
fn test_plane_transform_mirror_keeps_sides() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 0.0, 0.0), -1.0);
    let linear = mat3x3f(
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let moved = plane_transform_vec3f(plane, linear, vec3f(0.0));
    return vec4(
            all(moved.normal == vec3f(-1.0, 0.0, 0.0)),
            moved.offset == -1.0,
            plane_signed_distance_vec3f(moved, vec3f(-2.0, 0.0, 0.0)) == 1.0,
            plane_signed_distance_vec3f(moved, vec3f(0.0, 0.0, 0.0)) == -1.0,
        );
}

// Mirroring and shrinking by 2^-13 has determinant -2^-39, just above the
// 2^-40 limit. `x = 1` moves to `x = -2^-13` with normal `(-2^-26, 0, 0)` and
// offset `-2^-39`. The image of `(2, 0, 0)`, at value 1 before, is
// `(-2^-12, 0, 0)` at value 2^-39.
@expects(vec4<bool>(true))
fn test_plane_transform_small_mirror() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 0.0, 0.0), -1.0);
    let s = 0.0001220703125;
    let linear = mat3x3f(
            vec3f(-s, 0.0, 0.0),
            vec3f(0.0, s, 0.0),
            vec3f(0.0, 0.0, s),
        );
    let moved = plane_transform_vec3f(plane, linear, vec3f(0.0));
    return vec4(
            all(moved.normal == vec3f(-1.4901161193847656e-8, 0.0, 0.0)),
            moved.offset == -1.8189894035458565e-12,
            plane_signed_distance_vec3f(moved, vec3f(-0.000244140625, 0.0, 0.0))
            == 1.8189894035458565e-12,
            plane_signed_distance_vec3f(moved, vec3f(0.0)) < 0.0,
        );
}

// A 90° turn about z maps normal `(0, 0.6, 0.8)` to `(-0.6, 0, 0.8)`, which
// stays unit length. Moving by `(1, 2, 3)` shifts the offset from -2 to
// `-2 - dot((-0.6, 0, 0.8), (1, 2, 3)) = -3.8`. A rotation keeps distances:
// `(1, 1, 1)`, at distance -0.6, maps to `(0, 3, 4)` at the same distance.
@expects(vec2<bool>(true))
fn test_plane_transform_rotation_translation() -> vec2<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 0.6, 0.8), -2.0);
    let linear = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let moved = plane_transform_vec3f(plane, linear, vec3f(1.0, 2.0, 3.0));
    return vec2(
            plane_near(moved, vec3f(-0.6, 0.0, 0.8), -3.8),
            approx_eq_abs_f32(plane_signed_distance_vec3f(moved, vec3f(0.0, 3.0, 4.0)), -0.6, tol),
        );
}

// Under a shear with determinant 2, the moved plane's value at each moved
// point is twice the original plane's value at that point, and a point on
// the plane stays on it. A matching unit plane comes from three moved points.
@expects(vec4<bool>(true))
fn test_plane_transform_shear() -> vec4<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 2.0, 3.0), -1.0);
    let linear = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.5, 1.0, 0.0),
            vec3f(0.0, 0.25, 2.0),
        );
    let translation = vec3f(-3.0, 1.5, 2.0);
    let moved = plane_transform_vec3f(plane, linear, translation);

    // The original plane's values at `(1, 1, 1)` and `(-2, 0.5, 4)` are 5
    // and 10, so the moved values at their images are 10 and 20.
    let value_tol = 0.00002;
    let first = plane_signed_distance_vec3f(moved, linear * vec3f(1.0, 1.0, 1.0) + translation);
    let second = plane_signed_distance_vec3f(moved, linear * vec3f(-2.0, 0.5, 4.0) + translation);

    // `(1, 0, 0)`, `(0, 0.5, 0)` and `(0, 0, 1/3)` lie on the original plane,
    // counter-clockwise seen from its positive side.
    let a = linear * vec3f(1.0, 0.0, 0.0) + translation;
    let b = linear * vec3f(0.0, 0.5, 0.0) + translation;
    let c = linear * vec3f(0.0, 0.0, 1.0 / 3.0) + translation;
    let unit = plane_normalize_vec3f(moved);
    let expected = plane_from_points_vec3f(a, b, c);
    return vec4(
            approx_eq_abs_f32(first, 10.0, value_tol),
            approx_eq_abs_f32(second, 20.0, value_tol),
            approx_eq_abs_f32(plane_signed_distance_vec3f(moved, a), 0.0, value_tol),
            approx_eq_abs_vec3f(unit.normal, expected.normal, value_tol)
            && approx_eq_abs_f32(unit.offset, expected.offset, value_tol),
        );
}

// With a nonsymmetric `linear`, the local normal is `(dot(n, c0), dot(n, c1),
// dot(n, c2))` for columns `c0`, `c1`, `c2`: `(4, 9,
// -2)`. Omitting the transpose gives `linear * n = (5, 7, -1)`. The offset
// gains
// `dot(n, translation) = 6`. The local point `(1, 1, 1)` sits at world
// `(4, 2, 3)`, where the world plane's value is 13.
@expects(vec3<bool>(true))
fn test_plane_to_local_exact() -> vec3<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 2.0, 3.0), -4.0);
    let linear = mat3x3f(
            vec3f(2.0, 1.0, 0.0),
            vec3f(0.0, 3.0, 1.0),
            vec3f(1.0, 0.0, -1.0),
        );
    let translation = vec3f(1.0, -2.0, 3.0);
    let local = plane_to_local_vec3f(plane, linear, translation);
    return vec3(
            all(local.normal == vec3f(4.0, 9.0, -2.0)) && local.offset == 2.0,
            plane_signed_distance_vec3f(plane, vec3f(4.0, 2.0, 3.0)) == 13.0,
            plane_signed_distance_vec3f(local, vec3f(1.0, 1.0, 1.0)) == 13.0,
        );
}

// A 90° turn about z keeps the unit normal `(0.6, 0.8, 0)` at unit length,
// as `(0.8, -0.6, 0)` locally. Moving by `(1, 2, 3)` adds `0.6 + 1.6` to the
// offset, giving -2.8. The local point `(4, -1, 7)` sits at world
// `(2, 6, 10)`, at distance 1 from the world plane.
@expects(vec3<bool>(true))
fn test_plane_to_local_rotation_translation() -> vec3<bool> {
    let plane = Plane_vec3f(vec3f(0.6, 0.8, 0.0), -5.0);
    let linear = mat3x3f(
            vec3f(0.0, 1.0, 0.0),
            vec3f(-1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    let local = plane_to_local_vec3f(plane, linear, vec3f(1.0, 2.0, 3.0));
    return vec3(
            plane_near(local, vec3f(0.8, -0.6, 0.0), -2.8),
            approx_eq_abs_f32(length(local.normal), 1.0, tol),
            approx_eq_abs_f32(
                plane_signed_distance_vec3f(local, vec3f(4.0, -1.0, 7.0)),
                1.0,
                tol * 8.0,
            ),
        );
}

// Flattening z onto the world plane `z = 5` leaves no local direction that
// changes the value of `z = 1`: the local normal is zero and the offset is
// the value 4 at every local point.
@expects(vec2<bool>(true))
fn test_plane_to_local_singular() -> vec2<bool> {
    let plane = Plane_vec3f(vec3f(0.0, 0.0, 1.0), -1.0);
    let linear = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0),
        );
    let local = plane_to_local_vec3f(plane, linear, vec3f(0.0, 0.0, 5.0));
    return vec2(
            all(local.normal == vec3f(0.0)) && local.offset == 4.0,
            plane_signed_distance_vec3f(local, vec3f(-3.0, 8.0, 100.0)) == 4.0,
        );
}

// Moving a plane with `plane_transform_vec3f` scales it by
// `abs(determinant(linear))`, here 2. Bringing the moved plane back to the
// object's frame keeps its values, so the result is twice the original.
@expects(true)
fn test_plane_to_local_undoes_transform() -> bool {
    let plane = Plane_vec3f(vec3f(1.0, 2.0, 3.0), -1.0);
    let linear = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.5, 1.0, 0.0),
            vec3f(0.0, 0.25, 2.0),
        );
    let translation = vec3f(-3.0, 1.5, 2.0);
    let local = plane_to_local_vec3f(
            plane_transform_vec3f(plane, linear, translation),
            linear,
            translation,
        );
    let value_tol = 0.00002;
    return approx_eq_abs_vec3f(local.normal, vec3f(2.0, 4.0, 6.0), value_tol)
        && approx_eq_abs_f32(local.offset, -2.0, value_tol);
}

// At the 2^62 limit, each normal component is `3 * 2^124`, below the `f32`
// maximum of about 2^128. The offset `-2^62` is lost in rounding next to the
// translation term, also `3 * 2^124`.
@expects(vec2<bool>(true))
fn test_plane_to_local_magnitude_limit() -> vec2<bool> {
    let big = 4611686018427387904.0;
    let scale = 2.1267647932558654e37;
    let plane = Plane_vec3f(vec3f(big), -big);
    let linear = mat3x3f(
            vec3f(big),
            vec3f(big),
            vec3f(big),
        );
    let local = plane_to_local_vec3f(plane, linear, vec3f(big));
    return vec2(all(local.normal / scale == vec3f(3.0)), local.offset / scale == 3.0);
}

// Splitting a nonsymmetric `mat4x4f` affine transform as the docs describe
// gives the same values as transforming with the full matrix. The local
// points `(1, 1, 1)` and `(2, -1, 1)` sit at world `(4, 2, 3)` and
// `(6, -3, 1)`, where the world plane's values are 13 and -1.
@expects(vec2<bool>(true))
fn test_plane_to_local_from_mat4() -> vec2<bool> {
    let plane = Plane_vec3f(vec3f(1.0, 2.0, 3.0), -4.0);
    let m = mat4x4f(
            vec4f(2.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 3.0, 1.0, 0.0),
            vec4f(1.0, 0.0, -1.0, 0.0),
            vec4f(1.0, -2.0, 3.0, 1.0),
        );
    let local = plane_to_local_vec3f(
            plane,
            mat3x3f(
                m[0].xyz,
                m[1].xyz,
                m[2].xyz,
            ),
            m[3].xyz,
        );
    let a = vec3f(1.0, 1.0, 1.0);
    let b = vec3f(2.0, -1.0, 1.0);
    let world_a = plane_signed_distance_vec3f(plane, (m * vec4f(a, 1.0)).xyz);
    let world_b = plane_signed_distance_vec3f(plane, (m * vec4f(b, 1.0)).xyz);
    return vec2(
            world_a == 13.0 && plane_signed_distance_vec3f(local, a) == 13.0,
            world_b == -1.0 && plane_signed_distance_vec3f(local, b) == -1.0,
        );
}
