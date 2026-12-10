// Generated from src/shaders/sdf/operators.test.wesl.j2. Do not edit.
// Check distance and point operators against hand-calculated values.
// Several tests use the regions x < 0 and y < 0: their signed distances
// are simply x and y. An absolute tolerance of 1e-5 allows for rounding
// at the coordinate and shape sizes used here.
import nibe_gpu::math::float::comparison::{
    approx_eq_each_vec2f,
    approx_eq_each_vec3f,
    approx_eq_each_vec4f
};
import nibe_gpu::sdf::operators::{
    SdfRepeatPolarCell_vec2f,
    sdf_bend_vec2f,
    sdf_bend_vec3f,
    sdf_chamfer_intersection_f32,
    sdf_chamfer_subtraction_f32,
    sdf_chamfer_union_f32,
    sdf_fillet_intersection_f32,
    sdf_fillet_subtraction_f32,
    sdf_fillet_union_f32,
    sdf_mirror_vec2f,
    sdf_mirror_vec3f,
    sdf_repeat_limited_mirrored_vec2f,
    sdf_repeat_limited_mirrored_vec3f,
    sdf_repeat_limited_vec2f,
    sdf_repeat_limited_vec3f,
    sdf_repeat_mirrored_vec2f,
    sdf_repeat_mirrored_vec3f,
    sdf_repeat_polar_vec2f,
    sdf_repeat_vec2f,
    sdf_repeat_vec3f,
    sdf_round_f32,
    sdf_shell_f32,
    sdf_smooth_intersection_blend_f32,
    sdf_smooth_intersection_f32,
    sdf_smooth_subtraction_blend_f32,
    sdf_smooth_subtraction_f32,
    sdf_smooth_union_blend_f32,
    sdf_smooth_union_f32,
    sdf_twist_vec3f
};
import nibe_gpu::sdf::primitives::{sdf_box_vec2f, sdf_circle_vec2f, sdf_sphere_vec3f};

const tolerance = 0.00001;

// Smooth blends: width 2 except where a test specifies another width.

// The blend lowers the smaller distance by 0.5 for equal inputs and by
// 0.125 for inputs one unit apart, in either order. Width 4 gives a
// larger reduction of 0.5625 for the final pair.
@expects(vec4<bool>(true))
fn test_sdf_smooth_union_f32_blend() -> vec4<bool> {
    let result = vec4f(
            sdf_smooth_union_f32(1.0, 1.0, 2.0),
            sdf_smooth_union_f32(0.0, 1.0, 2.0),
            sdf_smooth_union_f32(1.0, 0.0, 2.0),
            sdf_smooth_union_f32(-1.0, -2.0, 4.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.5, -0.125, -0.125, -2.5625), tolerance, 0.0);
}

// At or beyond the blend width, union returns the smaller distance.
// Check cases where either argument is smaller, including negative inputs.
@expects(vec4<bool>(true))
fn test_sdf_smooth_union_f32_outside_blend() -> vec4<bool> {
    return vec4(
            sdf_smooth_union_f32(0.0, 2.0, 2.0) == 0.0,
            sdf_smooth_union_f32(3.0, 0.5, 2.0) == 0.5,
            sdf_smooth_union_f32(-4.0, 1.0, 2.0) == -4.0,
            sdf_smooth_union_f32(7.0, -1.0, 0.5) == -1.0,
        );
}

// The blend raises the larger distance by 0.5 for equal inputs and by
// 0.125 for inputs one unit apart, in either order. Width 4 raises the
// final pair's larger distance by 0.5625.
@expects(vec4<bool>(true))
fn test_sdf_smooth_intersection_f32_blend() -> vec4<bool> {
    let result = vec4f(
            sdf_smooth_intersection_f32(1.0, 1.0, 2.0),
            sdf_smooth_intersection_f32(0.0, 1.0, 2.0),
            sdf_smooth_intersection_f32(1.0, 0.0, 2.0),
            sdf_smooth_intersection_f32(-1.0, -2.0, 4.0),
        );
    return approx_eq_each_vec4f(result, vec4f(1.5, 1.125, 1.125, -0.4375), tolerance, 0.0);
}

// At or beyond the blend width, intersection returns the larger distance.
// Check cases where either argument is larger, including negative inputs.
@expects(vec4<bool>(true))
fn test_sdf_smooth_intersection_f32_outside_blend() -> vec4<bool> {
    return vec4(
            sdf_smooth_intersection_f32(0.0, 2.0, 2.0) == 2.0,
            sdf_smooth_intersection_f32(3.0, 0.5, 2.0) == 3.0,
            sdf_smooth_intersection_f32(-4.0, 1.0, 2.0) == 1.0,
            sdf_smooth_intersection_f32(7.0, -1.0, 0.5) == 7.0,
        );
}

// Removing `b` from `a` keeps the first point inside, with result -3.
// Swapping the shapes puts it outside, with result 5. The remaining cases
// check the blend at equal distances to `a` and the outside of `b`, and
// at distances one unit apart: the increases are 0.5 and 0.125.
@expects(vec4<bool>(true))
fn test_sdf_smooth_subtraction_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_smooth_subtraction_f32(-3.0, 5.0, 2.0),
            sdf_smooth_subtraction_f32(5.0, -3.0, 2.0),
            sdf_smooth_subtraction_f32(1.0, -1.0, 2.0),
            sdf_smooth_subtraction_f32(-2.0, 1.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(-3.0, 5.0, 1.5, -0.875), tolerance, 0.0);
}

// Flat bevels: size 1 in each test.

// Joining x < 0 and y < 0 adds a bevel from (1, 0) to (0, 1).
// Check a point 1/√2 outside the bevel, a point on it, a point 0.2 from
// the face y = 0, and a point 1 inside the face x = 0.
@expects(vec4<bool>(true))
fn test_sdf_chamfer_union_f32_right_angle() -> vec4<bool> {
    let result = vec4f(
            sdf_chamfer_union_f32(1.0, 1.0, 1.0),
            sdf_chamfer_union_f32(0.5, 0.5, 1.0),
            sdf_chamfer_union_f32(3.0, 0.2, 1.0),
            sdf_chamfer_union_f32(-1.0, 2.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.70710678, 0.0, 0.2, -1.0), tolerance, 0.0);
}

// Joining x < 0 with itself (a = b = x) moves the surface to x = 0.5.
// At x = 0.75 the true distance is 0.25 outside, and at x = 0.25 it is
// 0.25 inside, but the operator returns ±0.25√2: too large in magnitude
// by the documented factor of √2.
@expects(vec2<bool>(true))
fn test_sdf_chamfer_union_f32_parallel() -> vec2<bool> {
    let result = vec2f(
            sdf_chamfer_union_f32(0.75, 0.75, 1.0),
            sdf_chamfer_union_f32(0.25, 0.25, 1.0),
        );
    return approx_eq_each_vec2f(result, vec2f(0.35355339, -0.35355339), tolerance, 0.0);
}

// Intersecting x < 0 and y < 0 cuts a bevel from (-1, 0) to (0, -1).
// The probes are 5.5√2 outside its midpoint, on the bevel, 1/√2 inside
// it, and 5 outside the face x = 0. These probes have exact distances,
// even though the operator promises only a bound in general.
@expects(vec4<bool>(true))
fn test_sdf_chamfer_intersection_f32_right_angle() -> vec4<bool> {
    let result = vec4f(
            sdf_chamfer_intersection_f32(5.0, 5.0, 1.0),
            sdf_chamfer_intersection_f32(-0.5, -0.5, 1.0),
            sdf_chamfer_intersection_f32(-1.0, -1.0, 1.0),
            sdf_chamfer_intersection_f32(5.0, -3.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(7.7781746, 0.0, -0.70710678, 5.0), tolerance, 0.0);
}

// Removing y > 0 from x < 0 leaves a bevel from (-1, 0) to (0, -1).
// The first and last probes are 5.5√2 outside and 1/√2 inside that bevel.
// The middle probes check argument order: (-3, 4) gives -3, whereas
// (4, -3) gives 8/√2.
@expects(vec4<bool>(true))
fn test_sdf_chamfer_subtraction_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_chamfer_subtraction_f32(5.0, -5.0, 1.0),
            sdf_chamfer_subtraction_f32(-3.0, 4.0, 1.0),
            sdf_chamfer_subtraction_f32(4.0, -3.0, 1.0),
            sdf_chamfer_subtraction_f32(-1.0, 1.0, 1.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(7.7781746, -3.0, 5.6568542, -0.70710678),
            tolerance,
            0.0,
        );
}

// Shape expansion and hollow walls.

// Growing by 1 changes an outside distance of 3 to 2. An input of -1
// with radius 0.5 gives -1.5. A point at the radius becomes a surface
// point, and radius zero leaves the distance unchanged.
@expects(vec4<bool>(true))
fn test_sdf_round_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_round_f32(3.0, 1.0),
            sdf_round_f32(-1.0, 0.5),
            sdf_round_f32(0.25, 0.25),
            sdf_round_f32(2.0, 0.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, -1.5, 0.0, 2.0), tolerance, 0.0);
}

// Expanding the points (-1, 0) and (1, 0) by radius 3 creates two
// overlapping discs. At (0, 4), the result is the exact outside distance,
// √17 - 3. At the origin, the result is -2, but the joined shape's boundary
// is √8 ≈ 2.83 away. The inside result is a distance bound.
@expects(vec2<bool>(true))
fn test_sdf_round_f32_two_points() -> vec2<bool> {
    let left = vec2f(-1.0, 0.0);
    let right = vec2f(1.0, 0.0);
    let outside = vec2f(0.0, 4.0);
    let points_outside = min(
            sdf_circle_vec2f(outside - left, 0.0),
            sdf_circle_vec2f(outside - right, 0.0),
        );
    let points_middle = min(sdf_circle_vec2f(-left, 0.0), sdf_circle_vec2f(-right, 0.0));
    let result = vec2f(sdf_round_f32(points_outside, 3.0), sdf_round_f32(points_middle, 3.0));
    return approx_eq_each_vec2f(result, vec2f(1.1231056, -2.0), tolerance, 0.0);
}

// A half-thickness of 1 places the wall on both sides of the surface.
// Inputs 3 and -3 are both 2 outside the wall; inputs 0 and -0.5 give
// wall distances -1 and -0.5.
@expects(vec4<bool>(true))
fn test_sdf_shell_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_shell_f32(3.0, 1.0),
            sdf_shell_f32(-3.0, 1.0),
            sdf_shell_f32(0.0, 1.0),
            sdf_shell_f32(-0.5, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, -1.0, -0.5), tolerance, 0.0);
}

// Infinite grids. Probes avoid cell boundaries, where rounding can select
// either neighbouring cell.

// For cell widths (2, 3), the first point uses centre (6, -3), giving
// local coordinates (-0.8, -1). The second uses the origin and stays unchanged.
@expects(vec4<bool>(true))
fn test_sdf_repeat_vec2f() -> vec4<bool> {
    let cell = vec2f(2.0, 3.0);
    let result = vec4f(
            sdf_repeat_vec2f(vec2f(5.2, -4.0), cell).local,
            sdf_repeat_vec2f(vec2f(0.4, 1.0), cell).local,
        );
    return approx_eq_each_vec4f(result, vec4f(-0.8, -1.0, 0.4, 1.0), tolerance, 0.0);
}

// A negative x spacing still selects centre (6, -3), giving the same
// local coordinates (-0.8, -1) as positive spacing.
@expects(vec2<bool>(true))
fn test_sdf_repeat_vec2f_negative_cell() -> vec2<bool> {
    let result = sdf_repeat_vec2f(vec2f(5.2, -4.0), vec2f(-2.0, 3.0)).local;
    return approx_eq_each_vec2f(result, vec2f(-0.8, -1.0), tolerance, 0.0);
}

// For cell widths (1, 2, 4), the points use centres (0, 4, -8) and
// (-8, 0, 12). Subtracting those centres gives the expected local coordinates.
@expects(vec3<bool>(true))
fn test_sdf_repeat_vec3f() -> vec3<bool> {
    let cell = vec3f(1.0, 2.0, 4.0);
    let first = sdf_repeat_vec3f(vec3f(0.3, 3.5, -9.0), cell).local;
    let second = sdf_repeat_vec3f(vec3f(-7.6, 0.2, 13.0), cell).local;
    return approx_eq_each_vec3f(first, vec3f(0.3, -0.5, -1.0), tolerance, 0.0)
        & approx_eq_each_vec3f(second, vec3f(0.4, 0.2, 1.0), tolerance, 0.0);
}

// Repeat spheres of radius 0.5 every 2 units. The first point is 1 from
// centre (4, 0, -4), so it is 0.5 outside the sphere. The second is 0.1
// from centre (-2, 2, 0), so its signed distance is -0.4.
@expects(vec2<bool>(true))
fn test_sdf_repeat_vec3f_spheres() -> vec2<bool> {
    let cell = vec3f(2.0);
    let result = vec2f(
            sdf_sphere_vec3f(sdf_repeat_vec3f(vec3f(4.6, 0.0, -3.2), cell).local, 0.5),
            sdf_sphere_vec3f(sdf_repeat_vec3f(vec3f(-2.0, 2.1, 0.0), cell).local, 0.5),
        );
    return approx_eq_each_vec2f(result, vec2f(0.5, -0.4), tolerance, 0.0);
}

// Finite grids. Probes avoid boundaries and check both odd and even counts.

// Two cells of width 2 have centres at x = -1 and 1. Their centres map
// to zero; probes beyond the grid remain 2.1 from the end centres.
// These probes distinguish two copies from three.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_vec2f_even_count() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(2u, 1u);
    let result = vec4f(
            sdf_repeat_limited_vec2f(vec2f(-3.1, 0.0), cell, count).local.x,
            sdf_repeat_limited_vec2f(vec2f(-1.0, 0.0), cell, count).local.x,
            sdf_repeat_limited_vec2f(vec2f(1.0, 0.0), cell, count).local.x,
            sdf_repeat_limited_vec2f(vec2f(3.1, 0.0), cell, count).local.x,
        );
    return approx_eq_each_vec4f(result, vec4f(-2.1, 0.0, 0.0, 2.1), tolerance, 0.0);
}

// Three cells of width 2 have centres at y = -2, 0, and 2. Their centres
// map to zero; the probe above the grid remains 2.1 from the top centre.
// These probes distinguish three copies from four.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_vec2f_odd_count() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(1u, 3u);
    let result = vec4f(
            sdf_repeat_limited_vec2f(vec2f(0.0, -2.0), cell, count).local.y,
            sdf_repeat_limited_vec2f(vec2f(0.0, 0.0), cell, count).local.y,
            sdf_repeat_limited_vec2f(vec2f(0.0, 2.0), cell, count).local.y,
            sdf_repeat_limited_vec2f(vec2f(0.0, 4.1), cell, count).local.y,
        );
    return approx_eq_each_vec4f(result, vec4f(0.0, 0.0, 0.0, 2.1), tolerance, 0.0);
}

// A 2 by 3 grid with spacing 2 has x centres -1 and 1, and y centres
// -2, 0, and 2. The probes beyond its edges use centres (1, 0) and
// (-1, -2). Negative x spacing must preserve the first result.
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_vec2f() -> vec3<bool> {
    let count = vec2u(2u, 3u);
    let beyond = sdf_repeat_limited_vec2f(vec2f(10.2, 0.4), vec2f(2.0), count).local;
    let below = sdf_repeat_limited_vec2f(vec2f(-0.6, -5.2), vec2f(2.0), count).local;
    let flipped = sdf_repeat_limited_vec2f(vec2f(10.2, 0.4), vec2f(-2.0, 2.0), count).local;
    return vec3(
            all(approx_eq_each_vec2f(beyond, vec2f(9.2, 0.4), tolerance, 0.0)),
            all(approx_eq_each_vec2f(below, vec2f(0.4, -3.2), tolerance, 0.0)),
            all(approx_eq_each_vec2f(flipped, vec2f(9.2, 0.4), tolerance, 0.0)),
        );
}

// A 3 by 1 by 4 grid with spacing 2 has x centres -2, 0, 2; y centre 0;
// and z centres -3, -1, 1, 3. Check a point beyond the corner and a point
// aligned with cell centres in x and z. With one cell on every axis,
// all coordinates stay unchanged.
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_vec3f() -> vec3<bool> {
    let cell = vec3f(2.0);
    let count = vec3u(3u, 1u, 4u);
    let corner = sdf_repeat_limited_vec3f(vec3f(4.1, 5.0, 5.1), cell, count).local;
    let centre = sdf_repeat_limited_vec3f(vec3f(-2.0, -0.3, -1.0), cell, count).local;
    let single = sdf_repeat_limited_vec3f(vec3f(7.0, -8.0, 9.0), cell, vec3u(1u)).local;
    return vec3(
            all(approx_eq_each_vec3f(corner, vec3f(2.1, 5.0, 2.1), tolerance, 0.0)),
            all(approx_eq_each_vec3f(centre, vec3f(0.0, -0.3, 0.0), tolerance, 0.0)),
            all(approx_eq_each_vec3f(single, vec3f(7.0, -8.0, 9.0), tolerance, 0.0)),
        );
}

// Reflections of query points and the shapes measured at them.

// The line's unit normal (0.6, 0.8) gives an oblique reflection.
// The points behind it move by twice their perpendicular distance:
// (-3, -4) becomes (3, 4), and (-1, 0.5) becomes (-0.76, 0.82).
// Points in front of the line or on it stay unchanged.
@expects(vec4<bool>(true))
fn test_sdf_mirror_vec2f() -> vec4<bool> {
    let normal = vec2f(0.6, 0.8);
    let behind = vec4f(
            sdf_mirror_vec2f(vec2f(-3.0, -4.0), normal, 0.0),
            sdf_mirror_vec2f(vec2f(-1.0, 0.5), normal, 0.0),
        );
    let unchanged = vec4f(
            sdf_mirror_vec2f(vec2f(3.0, 4.0), normal, 0.0),
            sdf_mirror_vec2f(vec2f(4.0, -3.0), normal, 0.0),
        );
    return approx_eq_each_vec4f(behind, vec4f(3.0, 4.0, -0.76, 0.82), tolerance, 0.0)
        & approx_eq_each_vec4f(unchanged, vec4f(3.0, 4.0, 4.0, -3.0), tolerance, 0.0);
}

// Reflect across the plane with unit normal (0, 0.6, 0.8).
// The point behind it becomes (1, 3, 4); the point in front stays at
// (2, 3, 4). The x coordinate is unaffected.
@expects(vec3<bool>(true))
fn test_sdf_mirror_vec3f() -> vec3<bool> {
    let normal = vec3f(0.0, 0.6, 0.8);
    let behind = sdf_mirror_vec3f(vec3f(1.0, -3.0, -4.0), normal, 0.0);
    let in_front = sdf_mirror_vec3f(vec3f(2.0, 3.0, 4.0), normal, 0.0);
    return approx_eq_each_vec3f(behind, vec3f(1.0, 3.0, 4.0), tolerance, 0.0)
        & approx_eq_each_vec3f(in_front, vec3f(2.0, 3.0, 4.0), tolerance, 0.0);
}

// Mirroring a unit circle centred at (2, 0) across x = 0 places a copy
// at (-2, 0). Its centre has distance -1, and (-0.5, 0) has distance 0.5.
// Check the same distances for a unit sphere centred at (0, 0, 2),
// mirrored across z = 0.
@expects(vec4<bool>(true))
fn test_sdf_mirror_shapes() -> vec4<bool> {
    let line_normal = vec2f(1.0, 0.0);
    let plane_normal = vec3f(0.0, 0.0, 1.0);
    let circle_centre = vec2f(2.0, 0.0);
    let sphere_centre = vec3f(0.0, 0.0, 2.0);
    let result = vec4f(
            sdf_circle_vec2f(
                sdf_mirror_vec2f(vec2f(-2.0, 0.0), line_normal, 0.0) - circle_centre,
                1.0,
            ),
            sdf_circle_vec2f(
                sdf_mirror_vec2f(vec2f(-0.5, 0.0), line_normal, 0.0) - circle_centre,
                1.0,
            ),
            sdf_sphere_vec3f(
                sdf_mirror_vec3f(vec3f(0.0, 0.0, -2.0), plane_normal, 0.0) - sphere_centre,
                1.0,
            ),
            sdf_sphere_vec3f(
                sdf_mirror_vec3f(vec3f(0.0, 0.0, -0.5), plane_normal, 0.0) - sphere_centre,
                1.0,
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(-1.0, 0.5, -1.0, 0.5), tolerance, 0.0);
}

// Check that offset uses the convention dot(normal, point) + offset = 0.
// With normal (1, 0), offset -2 places the mirror line at x = 2:
// (0, 1) reflects to (4, 1), while (3, 5) stays unchanged.
// With normal (0, 0.6, 0.8), offset 5 places the plane at 0.6y + 0.8z = -5.
// The point on the plane and the point on the normal's side stay unchanged;
// (0, -6, -8) reflects to the origin.
@expects(vec4<bool>(true))
fn test_sdf_mirror_offset() -> vec4<bool> {
    let line = vec4f(
            sdf_mirror_vec2f(vec2f(0.0, 1.0), vec2f(1.0, 0.0), -2.0),
            sdf_mirror_vec2f(vec2f(3.0, 5.0), vec2f(1.0, 0.0), -2.0),
        );
    let normal = vec3f(0.0, 0.6, 0.8);
    let on_plane = sdf_mirror_vec3f(vec3f(1.0, -3.0, -4.0), normal, 5.0);
    let in_front = sdf_mirror_vec3f(vec3f(2.0, 0.0, 0.0), normal, 5.0);
    let behind = sdf_mirror_vec3f(vec3f(0.0, -6.0, -8.0), normal, 5.0);
    return vec4(
            all(approx_eq_each_vec4f(line, vec4f(4.0, 1.0, 3.0, 5.0), tolerance, 0.0)),
            all(approx_eq_each_vec3f(on_plane, vec3f(1.0, -3.0, -4.0), tolerance, 0.0)),
            all(approx_eq_each_vec3f(in_front, vec3f(2.0, 0.0, 0.0), tolerance, 0.0)),
            all(approx_eq_each_vec3f(behind, vec3f(0.0), tolerance, 0.0)),
        );
}

// Touching copies: outside distances remain exact, but the distance is
// zero where copies meet, even if that point is inside the joined shape.

// Mirroring a box spanning x = 0 to 2 and y = -1 to 1 across x = 0
// creates a joined box spanning x = -2 to 2. At the origin, the copies
// meet: the result is 0 even though the nearest outer edge is 1 away.
// At (-0.5, 3), the result is the exact outside distance of 2.
@expects(vec2<bool>(true))
fn test_sdf_mirror_vec2f_touching() -> vec2<bool> {
    let normal = vec2f(1.0, 0.0);
    let centre = vec2f(1.0, 0.0);
    let half_extents = vec2f(1.0, 1.0);
    let result = vec2f(
            sdf_box_vec2f(sdf_mirror_vec2f(vec2f(0.0, 0.0), normal, 0.0) - centre, half_extents),
            sdf_box_vec2f(sdf_mirror_vec2f(vec2f(-0.5, 3.0), normal, 0.0) - centre, half_extents),
        );
    return approx_eq_each_vec2f(result, vec2f(0.0, 2.0), tolerance, 0.0);
}

// Repeating boxes 2 wide and 1 tall in cells 2 by 2 joins each row into
// a horizontal stripe. The stripe through the origin spans y = -0.5 to 0.5.
// At (1, 0), where boxes meet, the result is 0; nearby at (0.9, 0), it is
// -0.1. Both points are actually 0.5 inside the stripe. At (0.9, 0.8),
// the result is the exact outside distance of 0.3.
@expects(vec3<bool>(true))
fn test_sdf_repeat_vec2f_touching() -> vec3<bool> {
    let cell = vec2f(2.0);
    let half_extents = vec2f(1.0, 0.5);
    let result = vec3f(
            sdf_box_vec2f(sdf_repeat_vec2f(vec2f(1.0, 0.0), cell).local, half_extents),
            sdf_box_vec2f(sdf_repeat_vec2f(vec2f(0.9, 0.0), cell).local, half_extents),
            sdf_box_vec2f(sdf_repeat_vec2f(vec2f(0.9, 0.8), cell).local, half_extents),
        );
    return approx_eq_each_vec3f(result, vec3f(0.0, -0.1, 0.3), tolerance, 0.0);
}

// Check precision near the origin and cell selection beyond the grid at
// the largest supported even and odd counts, with cells 1 unit wide.
// Along x, 2^24 cells have centres halfway between whole numbers, ending
// at ±8388607.5. Along y, 2^24 - 1 cells have whole-number centres, ending
// at ±8388607. Points near zero retain their small offsets from a centre;
// points beyond either end use the nearest end cell.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_vec2f_largest_counts() -> vec4<bool> {
    let cell = vec2f(1.0);
    let count = vec2u(16777216u, 16777215u);
    let near_a = sdf_repeat_limited_vec2f(vec2f(-0.125, 0.3), cell, count).local;
    let near_b = sdf_repeat_limited_vec2f(vec2f(0.3, -0.125), cell, count).local;
    let beyond_a = sdf_repeat_limited_vec2f(vec2f(9000000.0, -9000000.0), cell, count).local;
    let beyond_b = sdf_repeat_limited_vec2f(vec2f(-9000000.0, 9000000.0), cell, count).local;
    return vec4(
            all(approx_eq_each_vec2f(near_a, vec2f(0.375, 0.3), tolerance, 0.0)),
            all(approx_eq_each_vec2f(near_b, vec2f(-0.2, -0.125), tolerance, 0.0)),
            all(approx_eq_each_vec2f(beyond_a, vec2f(611392.5, -611393.0), tolerance, 0.0)),
            all(approx_eq_each_vec2f(beyond_b, vec2f(-611392.5, 611393.0), tolerance, 0.0)),
        );
}

// Check small coordinates in 3D with the largest even and odd counts
// along x and y, and two cells along z. With cells 1 unit wide, the point
// (-0.125, 0.3, 0.3) uses centre (-0.5, 0, 0.5), giving local coordinates
// (0.375, 0.3, -0.2).
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_vec3f_largest_counts() -> vec3<bool> {
    let count = vec3u(16777216u, 16777215u, 2u);
    let result = sdf_repeat_limited_vec3f(vec3f(-0.125, 0.3, 0.3), vec3f(1.0), count).local;
    return approx_eq_each_vec3f(result, vec3f(0.375, 0.3, -0.2), tolerance, 0.0);
}

// Checks that `local` is the offset from the centre of cell `index`,
// allowing `tolerance` for rounding. For this axis of the finite grid,
// `cell` is the spacing and `middle` is (count - 1) / 2. Subtracting
// `local` from `point` should recover the centre computed from the index.
fn offset_from_cell(
    point: f32,
    local: f32,
    index: i32,
    middle: f32,
    cell: f32,
    tolerance: f32,
) -> bool {
    let centre = (f32(index) - middle) * cell;
    return abs(point - local - centre) <= tolerance;
}

// Check that `local` and `index` describe the same cell at large coordinates.
// Here, one ULP (the step between neighbouring floating-point values) is
// 2, so cells 3 units wide are only 1.5 ULP wide. Every point is therefore
// within a few ULP of a cell boundary, where either neighbouring cell is
// allowed. The coordinate should be the offset from the selected centre,
// with a rounding error of about one ULP at the size of the point component.
// The test allows two ULP (4), because computing the centre in the test
// rounds once more.
// - Even count 2^24: 16777224 is exactly on the boundary between cells
//   13981015 and 13981016, whose centres are 16777222.5 and 16777225.5.
//   With spacing -3, the same boundary separates cells 2796200 and
//   2796199: negative spacing numbers cells from the positive end.
// - Odd count 2^24 - 1: 16777222 is in cell 13981014, centred at
//   16777221. It is 0.5 from the boundary with cell 13981015 and also
//   within a few ULP of the boundary with cell 13981013.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_large_coordinates() -> vec4<bool> {
    let ulp2 = 4.0;
    let even = vec2u(16777216u, 1u);
    let odd = vec2u(16777215u, 1u);
    let even_middle = 8388607.5;
    let odd_middle = 8388607.0;
    let point = vec2f(16777224.0, 0.0);
    let point_odd = vec2f(16777222.0, 0.0);
    let cell = vec2f(3.0, 1.0);
    let flipped = vec2f(-3.0, 1.0);
    let point3 = vec3f(16777224.0, 0.0, 0.0);
    let cell3 = vec3f(3.0, 1.0, 1.0);
    let count3 = vec3u(16777216u, 1u, 1u);

    let even_cell = sdf_repeat_limited_vec2f(point, cell, even);
    let flipped_cell = sdf_repeat_limited_vec2f(point, flipped, even);
    let odd_cell = sdf_repeat_limited_vec2f(point_odd, cell, odd);
    let cell3_result = sdf_repeat_limited_vec3f(point3, cell3, count3);
    let even_index = even_cell.index.x;
    let even_local = even_cell.local.x;
    let flipped_index = flipped_cell.index.x;
    let flipped_local = flipped_cell.local.x;
    let odd_index = odd_cell.index.x;
    let odd_local = odd_cell.local.x;
    let index3 = cell3_result.index.x;
    let local3 = cell3_result.local.x;

    return vec4(
            (even_index == 13981015 || even_index == 13981016)
            && offset_from_cell(point.x, even_local, even_index, even_middle, 3.0, ulp2),
            (flipped_index == 2796199 || flipped_index == 2796200)
            && offset_from_cell(point.x, flipped_local, flipped_index, even_middle, -3.0, ulp2),
            abs(odd_index - 13981014) <= 1
            && offset_from_cell(point_odd.x, odd_local, odd_index, odd_middle, 3.0, ulp2),
            (index3 == 13981015 || index3 == 13981016)
            && offset_from_cell(point3.x, local3, index3, even_middle, 3.0, ulp2),
        );
}

// Check cell numbering with signed spacing and beyond finite grids.

// Check the returned 2D cell indices on both sides of the origin and in
// the origin cell.
// Spacing (2, 3) puts cell (3, -1) at centre (6, -3). Negative x spacing
// gives the same centre index (-3, -1).
@expects(vec4<bool>(true))
fn test_sdf_repeat_index_vec2f() -> vec4<bool> {
    let cell = vec2f(2.0, 3.0);
    return vec4(
            all(sdf_repeat_vec2f(vec2f(5.2, -4.0), cell).index == vec2i(3, -1)),
            all(sdf_repeat_vec2f(vec2f(5.2, -4.0), vec2f(-2.0, 3.0)).index == vec2i(-3, -1)),
            all(sdf_repeat_vec2f(vec2f(0.4, 1.0), cell).index == vec2i(0, 0)),
            all(sdf_repeat_vec2f(vec2f(-7.6, 7.9), cell).index == vec2i(-4, 3)),
        );
}

// Check the returned 3D cell indices with different spacing on each axis.
// Centres (0, 4, -8) and (-8, 0, 12) have indices (0, 2, -2) and
// (-8, 0, 3). Changing y spacing to -2 gives centre (0, 4, -8) the
// index (0, -2, -2).
@expects(vec3<bool>(true))
fn test_sdf_repeat_index_vec3f() -> vec3<bool> {
    let cell = vec3f(1.0, 2.0, 4.0);
    return vec3(
            all(sdf_repeat_vec3f(vec3f(0.3, 3.5, -9.0), cell).index == vec3i(0, 2, -2)),
            all(sdf_repeat_vec3f(vec3f(-7.6, 0.2, 13.0), cell).index == vec3i(-8, 0, 3)),
            all(
                sdf_repeat_vec3f(vec3f(0.3, 3.5, -9.0), vec3f(1.0, -2.0, 4.0)).index
                == vec3i(0, -2, -2),
            ),
        );
}

// Check edge-cell indices in a 2 by 3 grid with spacing 2. Along x,
// centres -1 and 1 have indices 0 and 1. Along y, centres -2, 0 and 2
// have indices 0, 1 and 2. Points beyond the grid select the nearest edge
// cell. Negative x spacing reverses numbering, placing index 0 at x = 1.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_index_vec2f() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(2u, 3u);
    return vec4(
            all(sdf_repeat_limited_vec2f(vec2f(10.2, 0.4), cell, count).index == vec2i(1, 1)),
            all(sdf_repeat_limited_vec2f(vec2f(-0.6, -5.2), cell, count).index == vec2i(0, 0)),
            all(sdf_repeat_limited_vec2f(vec2f(-3.1, 4.1), cell, count).index == vec2i(0, 2)),
            all(
                sdf_repeat_limited_vec2f(vec2f(10.2, 0.4), vec2f(-2.0, 2.0), count).index
                == vec2i(0, 1),
            ),
        );
}

// Check cell indices inside and beyond a 3 by 1 by 4 grid. The single
// y cell always has index 0. With z spacing -2, numbering starts at the
// positive end: point (4.1, 5, 5.1) selects z cell 0.
// Check the largest supported even and odd counts too, using points near
// the grid midpoint and beyond its ends.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_index_vec3f() -> vec4<bool> {
    let cell = vec3f(2.0);
    let count = vec3u(3u, 1u, 4u);
    let largest = vec3u(16777216u, 16777215u, 2u);
    return vec4(
            all(sdf_repeat_limited_vec3f(vec3f(4.1, 5.0, 5.1), cell, count).index == vec3i(2, 0, 3))
            && all(
                sdf_repeat_limited_vec3f(vec3f(4.1, 5.0, 5.1), vec3f(2.0, 2.0, -2.0), count).index
                == vec3i(2, 0, 0),
            ),
            all(
                sdf_repeat_limited_vec3f(vec3f(-2.0, -0.3, -1.0), cell, count).index
                == vec3i(0, 0, 1),
            ),
            all(
                sdf_repeat_limited_vec3f(vec3f(-0.125, 0.3, 0.3), vec3f(1.0), largest).index
                == vec3i(8388607, 8388607, 1),
            ),
            all(
                sdf_repeat_limited_vec3f(vec3f(9000000.0, -9000000.0, -5.0), vec3f(1.0), largest)
                    .index == vec3i(16777215, 0, 0),
            ),
        );
}

// Material weights for smooth joins and cuts. The blend width is 2 unless stated.

// Equal distances give equal material weights (0.5). With width 2,
// distances one unit apart give weights 0.25 and 0.75 for `b`. Increasing
// the width to 4 brings the weight closer to 0.5: (-1, -2) gives 0.625.
@expects(vec4<bool>(true))
fn test_sdf_smooth_union_blend_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_smooth_union_blend_f32(1.0, 1.0, 2.0),
            sdf_smooth_union_blend_f32(0.0, 1.0, 2.0),
            sdf_smooth_union_blend_f32(1.0, 0.0, 2.0),
            sdf_smooth_union_blend_f32(-1.0, -2.0, 4.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.5, 0.25, 0.75, 0.625), tolerance, 0.0);
}

// When the distance gap reaches or exceeds the blend width, select only
// the material of the smaller distance: 0 for `a`, 1 for `b`.
@expects(vec4<bool>(true))
fn test_sdf_smooth_union_blend_f32_outside_blend() -> vec4<bool> {
    return vec4(
            sdf_smooth_union_blend_f32(0.0, 2.0, 2.0) == 0.0,
            sdf_smooth_union_blend_f32(0.0, 3.0, 2.0) == 0.0,
            sdf_smooth_union_blend_f32(2.0, 0.0, 2.0) == 1.0,
            sdf_smooth_union_blend_f32(7.0, -1.0, 0.5) == 1.0,
        );
}

// Check the material weight against the change in blended distance when
// only `b` changes. Sampling on both sides with a step of 1/64 gives
// slopes 0.25 and 0.625 for the union, and 0.75 for the intersection.
// These samples stay within the quadratic blend; allow 0.0001 for rounding.
@expects(vec3<bool>(true))
fn test_sdf_smooth_blend_f32_slope() -> vec3<bool> {
    let step = 0.015625;
    let union_slope =
        (sdf_smooth_union_f32(0.0, 1.0 + step, 2.0) - sdf_smooth_union_f32(0.0, 1.0 - step, 2.0))
        / (2.0 * step);
    let wide_slope =
        (sdf_smooth_union_f32(-1.0, -2.0 + step, 4.0)
            - sdf_smooth_union_f32(-1.0, -2.0 - step, 4.0)) / (2.0 * step);
    let intersection_slope =
        (sdf_smooth_intersection_f32(0.0, 1.0 + step, 2.0)
            - sdf_smooth_intersection_f32(0.0, 1.0 - step, 2.0)) / (2.0 * step);
    let result = vec3f(
            sdf_smooth_union_blend_f32(0.0, 1.0, 2.0) - union_slope,
            sdf_smooth_union_blend_f32(-1.0, -2.0, 4.0) - wide_slope,
            sdf_smooth_intersection_blend_f32(0.0, 1.0, 2.0) - intersection_slope,
        );
    return abs(result) <= vec3f(0.0001);
}

// The larger distance receives more material weight: equal distances
// give 0.5, while a one-unit gap gives 0.75 or 0.25 for `b`. Beyond
// the blend width, select only `a` (0) or only `b` (1).
@expects(vec4<bool>(true))
fn test_sdf_smooth_intersection_blend_f32() -> vec4<bool> {
    let blended = vec3f(
            sdf_smooth_intersection_blend_f32(1.0, 1.0, 2.0),
            sdf_smooth_intersection_blend_f32(0.0, 1.0, 2.0),
            sdf_smooth_intersection_blend_f32(1.0, 0.0, 2.0),
        );
    return vec4(
            all(approx_eq_each_vec3f(blended, vec3f(0.5, 0.75, 0.25), tolerance, 0.0)),
            sdf_smooth_intersection_blend_f32(0.0, 3.0, 2.0) == 1.0,
            sdf_smooth_intersection_blend_f32(3.0, 0.0, 2.0) == 0.0,
            sdf_smooth_intersection_blend_f32(-4.0, 1.0, 2.0) == 1.0,
        );
}

// Check the transition from the original surface material (0) to the
// cut material (1). Equal `a` and `-b` give 0.5. With width 2,
// `a = -2` and `b = 1` give 0.75; `a = -5` and `b = 3` reach 1.
@expects(vec4<bool>(true))
fn test_sdf_smooth_subtraction_blend_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_smooth_subtraction_blend_f32(-3.0, 5.0, 2.0),
            sdf_smooth_subtraction_blend_f32(1.0, -1.0, 2.0),
            sdf_smooth_subtraction_blend_f32(-2.0, 1.0, 2.0),
            sdf_smooth_subtraction_blend_f32(-5.0, 3.0, 2.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.0, 0.5, 0.75, 1.0), tolerance, 0.0);
}

// Rounded fillets: radius 1 unless stated.

// Joining x < 0 and y < 0 adds a quarter circle centred at (1, 1) that
// meets the faces at (1, 0) and (0, 1). The probes are in the gap outside
// the fillet, at the old corner, deep inside both shapes, and on the arc.
// Each result is 1 minus the distance to (1, 1).
@expects(vec4<bool>(true))
fn test_sdf_fillet_union_f32_right_angle() -> vec4<bool> {
    let on_arc = 0.29289322;
    let result = vec4f(
            sdf_fillet_union_f32(0.5, 0.5, 1.0),
            sdf_fillet_union_f32(0.0, 0.0, 1.0),
            sdf_fillet_union_f32(-1.0, -1.0, 1.0),
            sdf_fillet_union_f32(on_arc, on_arc, 1.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(0.29289322, -0.41421356, -1.8284271, 0.0),
            tolerance,
            0.0,
        );
}

// When either distance is at least the radius, the result is the smaller
// distance, including a point inside one shape and a point at the circle's
// centre (1, 1), whose nearest surface points are all 1 away.
@expects(vec4<bool>(true))
fn test_sdf_fillet_union_f32_away_from_corner() -> vec4<bool> {
    let result = vec4f(
            sdf_fillet_union_f32(3.0, 0.2, 1.0),
            sdf_fillet_union_f32(1.0, 4.0, 1.0),
            sdf_fillet_union_f32(5.0, -3.0, 1.0),
            sdf_fillet_union_f32(1.0, 1.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.2, 1.0, -3.0, 1.0), tolerance, 0.0);
}

// Joining x < 0 with itself (a = b = x) moves the surface to
// x = 1 - 1/√2 ≈ 0.29289. The probes at x = 0.75, 0.25 and -0.5 are
// 0.45711 outside, 0.04289 inside and 0.79289 inside it. Each result is
// √2 times that true distance: too large in magnitude by the documented
// factor.
@expects(vec3<bool>(true))
fn test_sdf_fillet_union_f32_parallel() -> vec3<bool> {
    let result = vec3f(
            sdf_fillet_union_f32(0.75, 0.75, 1.0),
            sdf_fillet_union_f32(0.25, 0.25, 1.0),
            sdf_fillet_union_f32(-0.5, -0.5, 1.0),
        );
    return approx_eq_each_vec3f(result, vec3f(0.64644661, -0.06066017, -1.1213203), tolerance, 0.0);
}

// Radius 0 keeps the sharp corner of x < 0 joined with y < 0. Inside both
// shapes at (-1, -1), the nearest surface point is the corner, √2 away,
// whereas `min(a, b)` would give -1. Away from the corner, the result is
// the nearer face.
@expects(vec3<bool>(true))
fn test_sdf_fillet_union_f32_zero_radius() -> vec3<bool> {
    let result = vec3f(
            sdf_fillet_union_f32(-1.0, -1.0, 0.0),
            sdf_fillet_union_f32(2.0, -1.0, 0.0),
            sdf_fillet_union_f32(2.0, 3.0, 0.0),
        );
    return approx_eq_each_vec3f(result, vec3f(-1.4142136, -1.0, 2.0), tolerance, 0.0);
}

// Fillets between flat surfaces at other angles. Each shape is a half-plane
// through the origin; `normal_a` and `normal_b` are its unit outward
// normals, so the signed distances are `dot(point, normal_a)` and
// `dot(point, normal_b)`. The gap between the shapes is symmetric about the
// positive x axis.

// Returns the point whose signed distances to the two half-planes are `a`
// and `b`, by solving the 2 by 2 linear system.
fn wedge_point(normal_a: vec2f, normal_b: vec2f, a: f32, b: f32) -> vec2f {
    let det = normal_a.x * normal_b.y - normal_a.y * normal_b.x;
    return vec2f(a * normal_b.y - b * normal_a.y, b * normal_a.x - a * normal_b.x) / det;
}

// Returns the distance from `point` to the segment from `start` to `end`.
fn segment_distance(point: vec2f, start: vec2f, end: vec2f) -> f32 {
    let along = end - start;
    let t = clamp(dot(point - start, along) / dot(along, along), 0.0, 1.0);
    return length(point - start - t * along);
}

// Returns the unsigned distance from `point` to the surface of two
// half-planes joined with a fillet of radius 1, measured independently of
// the operator. The surface is the face of shape a beyond b = 1, the face
// of shape b beyond a = 1, and between them the arc where
// (1 - a)² + (1 - b)² = 1, traced at 1024 points.
fn fillet_wedge_distance(point: vec2f, normal_a: vec2f, normal_b: vec2f) -> f32 {
    var nearest = min(
            segment_distance(
                point,
                wedge_point(normal_a, normal_b, 0.0, 1.0),
                wedge_point(normal_a, normal_b, 0.0, 100.0),
            ),
            segment_distance(
                point,
                wedge_point(normal_a, normal_b, 1.0, 0.0),
                wedge_point(normal_a, normal_b, 100.0, 0.0),
            ),
        );
    var previous = wedge_point(normal_a, normal_b, 0.0, 1.0);
    for(var i = 1u; i <= 1024u; i++) {
        let angle = 1.5707963 * f32(i) / 1024.0;
        let next = wedge_point(normal_a, normal_b, 1.0 - cos(angle), 1.0 - sin(angle));
        nearest = min(nearest, segment_distance(point, previous, next));
        previous = next;
    }
    return nearest;
}

// Checks the fillet union of two half-planes at six probes, given as
// signed distances (a, b) to the half-planes. Returns whether each result
// has the expected sign and a magnitude at most `factor` times the true
// distance, allowing 0.0001 for the tracing of the arc.
// - Inside the shapes: (0, 0) at the old corner, (-0.5, -0.5) beyond it,
//   and (-0.3, 0.6) inside shape a only.
// - Outside: (1, 1) at the arc's centre, (0.5, 0.5) in the gap the fillet
//   leaves, and (2, 0.3) near the face of shape b.
fn fillet_wedge_within(normal_a: vec2f, normal_b: vec2f, factor: f32) -> vec2<bool> {
    let probes = array<vec2f, 6>(
            vec2f(0.0, 0.0),
            vec2f(-0.5, -0.5),
            vec2f(-0.3, 0.6),
            vec2f(1.0, 1.0),
            vec2f(0.5, 0.5),
            vec2f(2.0, 0.3),
        );
    var signs = true;
    var bounded = true;
    for(var i = 0u; i < 6u; i++) {
        let point = wedge_point(normal_a, normal_b, probes[i].x, probes[i].y);
        let result = sdf_fillet_union_f32(dot(point, normal_a), dot(point, normal_b), 1.0);
        let inside = i < 3u;
        signs = signs && (result < 0.0) == inside;
        bounded = bounded
            && abs(result) <= factor * fillet_wedge_distance(point, normal_a, normal_b) + 0.0001;
    }
    return vec2(signs, bounded);
}

// Surfaces crossing at 60 degrees, with the 60-degree angle as the gap:
// the result is a bound, never larger than the true distance.
@expects(vec2<bool>(true))
fn test_sdf_fillet_union_f32_narrow_gap() -> vec2<bool> {
    return fillet_wedge_within(vec2f(0.5, -0.8660254), vec2f(0.5, 0.8660254), 1.0);
}

// Surfaces crossing at 60 degrees, with the 120-degree angle as the gap:
// the result is within the documented factor of √2 of the true distance.
@expects(vec2<bool>(true))
fn test_sdf_fillet_union_f32_wide_gap() -> vec2<bool> {
    return fillet_wedge_within(vec2f(0.8660254, -0.5), vec2f(0.8660254, 0.5), 1.4142136);
}

// Intersecting x < 0 and y < 0 rounds the corner with a quarter circle
// centred at (-1, -1) that meets the faces at (-1, 0) and (0, -1). The
// probes are at the old corner, which the fillet cuts away, inside the
// fillet, far outside, and on the arc. Each result is the distance to
// (-1, -1) minus 1.
@expects(vec4<bool>(true))
fn test_sdf_fillet_intersection_f32_right_angle() -> vec4<bool> {
    let on_arc = -0.29289322;
    let result = vec4f(
            sdf_fillet_intersection_f32(0.0, 0.0, 1.0),
            sdf_fillet_intersection_f32(-0.5, -0.5, 1.0),
            sdf_fillet_intersection_f32(1.0, 1.0, 1.0),
            sdf_fillet_intersection_f32(on_arc, on_arc, 1.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(0.41421356, -0.29289322, 1.8284271, 0.0),
            tolerance,
            0.0,
        );
}

// When either distance is at most minus the radius, the result is the
// larger distance: outside near the face y = 0, deep inside, far outside
// the face y = 0, and at the circle's centre (-1, -1), whose nearest
// surface points are all 1 away.
@expects(vec4<bool>(true))
fn test_sdf_fillet_intersection_f32_away_from_edge() -> vec4<bool> {
    let result = vec4f(
            sdf_fillet_intersection_f32(-3.0, 0.2, 1.0),
            sdf_fillet_intersection_f32(-1.0, -4.0, 1.0),
            sdf_fillet_intersection_f32(-5.0, 3.0, 1.0),
            sdf_fillet_intersection_f32(-1.0, -1.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(0.2, -1.0, 3.0, -1.0), tolerance, 0.0);
}

// Intersecting x < 0 with itself (a = b = x) moves the surface to
// x = -1 + 1/√2 ≈ -0.29289. The probes at x = -0.75, -0.25 and 0.5 are
// 0.45711 inside, 0.04289 outside and 0.79289 outside it. Each result is
// √2 times that true distance: too large in magnitude by the documented
// factor.
@expects(vec3<bool>(true))
fn test_sdf_fillet_intersection_f32_parallel() -> vec3<bool> {
    let result = vec3f(
            sdf_fillet_intersection_f32(-0.75, -0.75, 1.0),
            sdf_fillet_intersection_f32(-0.25, -0.25, 1.0),
            sdf_fillet_intersection_f32(0.5, 0.5, 1.0),
        );
    return approx_eq_each_vec3f(result, vec3f(-0.64644661, 0.06066017, 1.1213203), tolerance, 0.0);
}

// Radius 0 keeps the sharp corner of x < 0 intersected with y < 0.
// Outside both faces at (1, 1), the nearest surface point is the corner,
// √2 away, whereas `max(a, b)` would give 1. Elsewhere, the result is the
// farther face.
@expects(vec3<bool>(true))
fn test_sdf_fillet_intersection_f32_zero_radius() -> vec3<bool> {
    let result = vec3f(
            sdf_fillet_intersection_f32(1.0, 1.0, 0.0),
            sdf_fillet_intersection_f32(-2.0, 1.0, 0.0),
            sdf_fillet_intersection_f32(-2.0, -3.0, 0.0),
        );
    return approx_eq_each_vec3f(result, vec3f(1.4142136, 1.0, -2.0), tolerance, 0.0);
}

// Checks the fillet intersection of two half-planes at six probes, given
// as signed distances (a, b) to the half-planes. The true surface is the
// one `fillet_wedge_distance` traces with both normals reversed, which
// swaps the inside and outside of each half-plane. Returns whether each
// result has the expected sign and a magnitude at most `factor` times the
// true distance, allowing 0.0001 for the tracing of the arc.
// - Inside: (-1, -1) at the arc's centre, (-0.5, -0.5) inside the fillet,
//   and (-2, -0.3) near the face of shape b.
// - Outside: (0, 0) at the old edge, (0.5, 0.5) beyond it, and (0.3, -0.6)
//   outside shape a only.
fn fillet_wedge_intersection_within(normal_a: vec2f, normal_b: vec2f, factor: f32) -> vec2<bool> {
    let probes = array<vec2f, 6>(
            vec2f(-1.0, -1.0),
            vec2f(-0.5, -0.5),
            vec2f(-2.0, -0.3),
            vec2f(0.0, 0.0),
            vec2f(0.5, 0.5),
            vec2f(0.3, -0.6),
        );
    var signs = true;
    var bounded = true;
    for(var i = 0u; i < 6u; i++) {
        let point = wedge_point(normal_a, normal_b, probes[i].x, probes[i].y);
        let result = sdf_fillet_intersection_f32(dot(point, normal_a), dot(point, normal_b), 1.0);
        let inside = i < 3u;
        signs = signs && (result < 0.0) == inside;
        bounded = bounded
            && abs(result) <= factor * fillet_wedge_distance(point, -normal_a, -normal_b) + 0.0001;
    }
    return vec2(signs, bounded);
}

// Surfaces crossing at 60 degrees, with the shared region's edge 60
// degrees wide: the result is a bound, never larger than the true distance.
@expects(vec2<bool>(true))
fn test_sdf_fillet_intersection_f32_sharp_edge() -> vec2<bool> {
    return fillet_wedge_intersection_within(vec2f(0.5, -0.8660254), vec2f(0.5, 0.8660254), 1.0);
}

// Surfaces crossing at 60 degrees, with the shared region's edge 120
// degrees wide: the result is within the documented factor of √2 of the
// true distance.
@expects(vec2<bool>(true))
fn test_sdf_fillet_intersection_f32_blunt_edge() -> vec2<bool> {
    return fillet_wedge_intersection_within(
            vec2f(0.8660254, -0.5),
            vec2f(0.8660254, 0.5),
            1.4142136,
        );
}

// Surfaces crossing at 30 degrees, with the shared region's edge 150
// degrees wide, closer to the parallel worst case: the result is still
// within the documented factor of √2 of the true distance.
@expects(vec2<bool>(true))
fn test_sdf_fillet_intersection_f32_nearly_flat_edge() -> vec2<bool> {
    return fillet_wedge_intersection_within(
            vec2f(0.9659258, -0.2588190),
            vec2f(0.9659258, 0.2588190),
            1.4142136,
        );
}

// Keep x < 0 and remove y > 0, whose signed distance is -y, leaving the
// quadrant x < 0, y < 0 with its corner rounded about (-1, -1). Each probe
// (x, y) passes a = x and b = -y: the old corner (0, 0), the point
// (-0.5, -0.5) inside the fillet, the point (1, 1) outside, and the point
// (-3, 0.2), 0.2 into the removed shape and away from the fillet.
@expects(vec4<bool>(true))
fn test_sdf_fillet_subtraction_f32() -> vec4<bool> {
    let result = vec4f(
            sdf_fillet_subtraction_f32(0.0, 0.0, 1.0),
            sdf_fillet_subtraction_f32(-0.5, 0.5, 1.0),
            sdf_fillet_subtraction_f32(1.0, -1.0, 1.0),
            sdf_fillet_subtraction_f32(-3.0, -0.2, 1.0),
        );
    return approx_eq_each_vec4f(
            result,
            vec4f(0.41421356, -0.29289322, 1.8284271, 0.2),
            tolerance,
            0.0,
        );
}

// Mirrored grids. Probes avoid cell boundaries.

// For cell widths (2, 3), each probe's offset from its cell centre has its
// sign changed along axes with an odd index. Centres: (2, 0) with index
// (1, 0); (-2, -3) with index (-1, -1); (4, 6) with index (2, 2), which
// stays unchanged; and (0, 3) with index (0, 1).
@expects(vec4<bool>(true))
fn test_sdf_repeat_mirrored_vec2f() -> vec4<bool> {
    let cell = vec2f(2.0, 3.0);
    let first = sdf_repeat_mirrored_vec2f(vec2f(1.5, 0.4), cell);
    let second = sdf_repeat_mirrored_vec2f(vec2f(-2.5, -4.0), cell);
    let third = sdf_repeat_mirrored_vec2f(vec2f(4.3, 6.5), cell);
    let fourth = sdf_repeat_mirrored_vec2f(vec2f(-0.7, 2.0), cell);
    return vec4(
            all(approx_eq_each_vec2f(first.local, vec2f(0.5, 0.4), tolerance, 0.0))
            && all(first.index == vec2i(1, 0)),
            all(approx_eq_each_vec2f(second.local, vec2f(0.5, 1.0), tolerance, 0.0))
            && all(second.index == vec2i(-1, -1)),
            all(approx_eq_each_vec2f(third.local, vec2f(0.3, 0.5), tolerance, 0.0))
            && all(third.index == vec2i(2, 2)),
            all(approx_eq_each_vec2f(fourth.local, vec2f(-0.7, 1.0), tolerance, 0.0))
            && all(fourth.index == vec2i(0, 1)),
        );
}

// Negative x spacing reverses the numbering, giving index (-1, 0), but keeps
// the mirrored local coordinates (0.5, 0.4).
@expects(vec2<bool>(true))
fn test_sdf_repeat_mirrored_vec2f_negative_cell() -> vec2<bool> {
    let result = sdf_repeat_mirrored_vec2f(vec2f(1.5, 0.4), vec2f(-2.0, 3.0));
    return vec2(
            all(approx_eq_each_vec2f(result.local, vec2f(0.5, 0.4), tolerance, 0.0)),
            all(result.index == vec2i(-1, 0)),
        );
}

// For cell widths (1, 2, 4), the first point uses centre (1, 2, -4) with
// all indices odd, so every offset changes sign. The second uses centre
// (-8, 0, 12): only the z index, 3, is odd.
@expects(vec4<bool>(true))
fn test_sdf_repeat_mirrored_vec3f() -> vec4<bool> {
    let cell = vec3f(1.0, 2.0, 4.0);
    let first = sdf_repeat_mirrored_vec3f(vec3f(1.2, 2.5, -5.0), cell);
    let second = sdf_repeat_mirrored_vec3f(vec3f(-7.6, 0.2, 13.0), cell);
    return vec4(
            all(approx_eq_each_vec3f(first.local, vec3f(-0.2, -0.5, 1.0), tolerance, 0.0)),
            all(first.index == vec3i(1, 1, -1)),
            all(approx_eq_each_vec3f(second.local, vec3f(0.4, 0.2, -1.0), tolerance, 0.0)),
            all(second.index == vec3i(-8, 0, 3)),
        );
}

// Probes 0.001 either side of a cell boundary get the same `local`
// coordinates, because neighbouring copies are mirror images. Cells are 2
// wide. x = 1 separates cells 0 and 1; x = -3 separates cells -1 and -2;
// y = -1 separates cells 0 and -1. Exactly on x = 1 and y = -1, either
// neighbouring cell is allowed, and both give the same `local`.
@expects(vec4<bool>(true))
fn test_sdf_repeat_mirrored_vec2f_boundaries() -> vec4<bool> {
    let cell = vec2f(2.0);
    let x_before = sdf_repeat_mirrored_vec2f(vec2f(0.999, 0.4), cell);
    let x_after = sdf_repeat_mirrored_vec2f(vec2f(1.001, 0.4), cell);
    let neg_before = sdf_repeat_mirrored_vec2f(vec2f(-2.999, 0.4), cell);
    let neg_after = sdf_repeat_mirrored_vec2f(vec2f(-3.001, 0.4), cell);
    let y_before = sdf_repeat_mirrored_vec2f(vec2f(0.3, -0.999), cell);
    let y_after = sdf_repeat_mirrored_vec2f(vec2f(0.3, -1.001), cell);
    let tie = sdf_repeat_mirrored_vec2f(vec2f(1.0, -1.0), cell);
    let expected_x = vec2f(0.999, 0.4);
    let expected_y = vec2f(0.3, -0.999);
    return vec4(
            all(approx_eq_each_vec2f(x_before.local, expected_x, tolerance, 0.0))
            && all(x_before.index == vec2i(0, 0))
            && all(approx_eq_each_vec2f(x_after.local, expected_x, tolerance, 0.0))
            && all(x_after.index == vec2i(1, 0)),
            all(approx_eq_each_vec2f(neg_before.local, expected_x, tolerance, 0.0))
            && all(neg_before.index == vec2i(-1, 0))
            && all(approx_eq_each_vec2f(neg_after.local, expected_x, tolerance, 0.0))
            && all(neg_after.index == vec2i(-2, 0)),
            all(approx_eq_each_vec2f(y_before.local, expected_y, tolerance, 0.0))
            && all(y_before.index == vec2i(0, 0))
            && all(approx_eq_each_vec2f(y_after.local, expected_y, tolerance, 0.0))
            && all(y_after.index == vec2i(0, -1)),
            all(approx_eq_each_vec2f(tie.local, vec2f(1.0, -1.0), tolerance, 0.0))
            && (tie.index.x == 0 || tie.index.x == 1) && (tie.index.y == 0 || tie.index.y == -1),
        );
}

// The same check in 3D, with cell widths (1, 2, 4). x = 0.5 separates
// cells 0 and 1; z = -6 separates cells -1 and -2. On both boundaries at
// once, either neighbouring cell is allowed along each axis.
@expects(vec3<bool>(true))
fn test_sdf_repeat_mirrored_vec3f_boundaries() -> vec3<bool> {
    let cell = vec3f(1.0, 2.0, 4.0);
    let before = sdf_repeat_mirrored_vec3f(vec3f(0.499, 0.2, -5.999), cell);
    let after = sdf_repeat_mirrored_vec3f(vec3f(0.501, 0.2, -6.001), cell);
    let tie = sdf_repeat_mirrored_vec3f(vec3f(0.5, 0.2, -6.0), cell);
    let expected = vec3f(0.499, 0.2, 1.999);
    return vec3(
            all(approx_eq_each_vec3f(before.local, expected, tolerance, 0.0))
            && all(before.index == vec3i(0, 0, -1)),
            all(approx_eq_each_vec3f(after.local, expected, tolerance, 0.0))
            && all(after.index == vec3i(1, 0, -2)),
            all(approx_eq_each_vec3f(tie.local, vec3f(0.5, 0.2, 2.0), tolerance, 0.0))
            && (tie.index.x == 0 || tie.index.x == 1) && tie.index.y == 0
            && (tie.index.z == -1 || tie.index.z == -2),
        );
}

// Repeat a circle of radius 0.25 centred off-centre at local (0.5, 0) in
// cells 2 wide. In cell 1, the mirrored copy is centred at x = 1.5, so
// (1.5, 0) is at its centre. In cell -1, the copy is centred at x = -2.5,
// so (-2.6, 0.1) is √0.02 from its centre. At (0.9, 0), the copy in cell 0
// is 0.4 away and the one in cell 1 is 0.6 away. Without mirroring, the
// first two results would be positive.
@expects(vec3<bool>(true))
fn test_sdf_repeat_mirrored_vec2f_asymmetric() -> vec3<bool> {
    let cell = vec2f(2.0);
    let centre = vec2f(0.5, 0.0);
    let result = vec3f(
            sdf_circle_vec2f(sdf_repeat_mirrored_vec2f(vec2f(1.5, 0.0), cell).local - centre, 0.25),
            sdf_circle_vec2f(
                sdf_repeat_mirrored_vec2f(vec2f(-2.6, 0.1), cell).local - centre,
                0.25,
            ),
            sdf_circle_vec2f(sdf_repeat_mirrored_vec2f(vec2f(0.9, 0.0), cell).local - centre, 0.25),
        );
    return approx_eq_each_vec3f(result, vec3f(-0.25, -0.10857864, 0.15), tolerance, 0.0);
}

// Repeat a sphere of radius 0.5 centred at local (0, 0, 1) in cells 4
// wide. Cell -1 along z is mirrored, placing its copy at z = -5. The point
// at z = -3 is 2 from that copy and 4 from the copy at z = 1 in cell 0.
// The point (0.2, 0, -5) is 0.2 from the mirrored copy's centre.
@expects(vec2<bool>(true))
fn test_sdf_repeat_mirrored_vec3f_asymmetric() -> vec2<bool> {
    let cell = vec3f(4.0);
    let centre = vec3f(0.0, 0.0, 1.0);
    let result = vec2f(
            sdf_sphere_vec3f(
                sdf_repeat_mirrored_vec3f(vec3f(0.0, 0.0, -3.0), cell).local - centre,
                0.5,
            ),
            sdf_sphere_vec3f(
                sdf_repeat_mirrored_vec3f(vec3f(0.2, 0.0, -5.0), cell).local - centre,
                0.5,
            ),
        );
    return approx_eq_each_vec2f(result, vec2f(1.5, -0.3), tolerance, 0.0);
}

// Limited mirrored grids. Probes avoid cell boundaries unless a test says
// otherwise.

// Cell widths (2, 3) and counts (4, 3). Along x, cells 0 to 3 are centred
// at -3, -1, 1 and 3; along y, cells 0 to 2 at -3, 0 and 3. Offsets change
// sign along axes with an odd index, including y cell 1 at the origin.
// - (1.5, 0.4): cell (2, 1), offset (0.5, 0.4).
// - (-1.2, 3.9): cell (1, 2), offset (-0.2, 0.9).
// - (7, 5.5): beyond the grid, edge cell (3, 2), offset (4, 2.5).
// - (-6.5, -4): beyond the grid, edge cell (0, 0), offset (-3.5, -1).
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f() -> vec4<bool> {
    let cell = vec2f(2.0, 3.0);
    let count = vec2u(4u, 3u);
    let first = sdf_repeat_limited_mirrored_vec2f(vec2f(1.5, 0.4), cell, count);
    let second = sdf_repeat_limited_mirrored_vec2f(vec2f(-1.2, 3.9), cell, count);
    let third = sdf_repeat_limited_mirrored_vec2f(vec2f(7.0, 5.5), cell, count);
    let fourth = sdf_repeat_limited_mirrored_vec2f(vec2f(-6.5, -4.0), cell, count);
    return vec4(
            all(approx_eq_each_vec2f(first.local, vec2f(0.5, -0.4), tolerance, 0.0))
            && all(first.index == vec2i(2, 1)),
            all(approx_eq_each_vec2f(second.local, vec2f(0.2, 0.9), tolerance, 0.0))
            && all(second.index == vec2i(1, 2)),
            all(approx_eq_each_vec2f(third.local, vec2f(-4.0, 2.5), tolerance, 0.0))
            && all(third.index == vec2i(3, 2)),
            all(approx_eq_each_vec2f(fourth.local, vec2f(-3.5, -1.0), tolerance, 0.0))
            && all(fourth.index == vec2i(0, 0)),
        );
}

// Negative spacing reverses the numbering. With x count 4, the cell
// centred at x = 1 becomes cell 1, which is odd, so the x offset 0.5 now
// changes sign. With y count 3, the cell at the origin stays cell 1, so
// the y offset changes sign as with positive spacing.
@expects(vec2<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_negative_cell() -> vec2<bool> {
    let result = sdf_repeat_limited_mirrored_vec2f(
            vec2f(1.5, 0.4),
            vec2f(-2.0, -3.0),
            vec2u(4u, 3u),
        );
    return vec2(
            all(approx_eq_each_vec2f(result.local, vec2f(-0.5, -0.4), tolerance, 0.0)),
            all(result.index == vec2i(1, 1)),
        );
}

// Probes 0.001 either side of an interior cell boundary get the same
// `local` coordinates. Cells are 2 wide with x count 4, so x = 0 separates
// cells 1 and 2, and x = 2 separates cells 2 and 3. The y count of 1 makes
// every y the single cell's offset, including y = ±7 beyond it.
@expects(vec2<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_boundaries() -> vec2<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(4u, 1u);
    let zero_before = sdf_repeat_limited_mirrored_vec2f(vec2f(-0.001, 0.4), cell, count);
    let zero_after = sdf_repeat_limited_mirrored_vec2f(vec2f(0.001, 0.4), cell, count);
    let two_before = sdf_repeat_limited_mirrored_vec2f(vec2f(1.999, 7.0), cell, count);
    let two_after = sdf_repeat_limited_mirrored_vec2f(vec2f(2.001, -7.0), cell, count);
    return vec2(
            all(approx_eq_each_vec2f(zero_before.local, vec2f(-0.999, 0.4), tolerance, 0.0))
            && all(zero_before.index == vec2i(1, 0))
            && all(approx_eq_each_vec2f(zero_after.local, vec2f(-0.999, 0.4), tolerance, 0.0))
            && all(zero_after.index == vec2i(2, 0)),
            all(approx_eq_each_vec2f(two_before.local, vec2f(0.999, 7.0), tolerance, 0.0))
            && all(two_before.index == vec2i(2, 0))
            && all(approx_eq_each_vec2f(two_after.local, vec2f(0.999, -7.0), tolerance, 0.0))
            && all(two_after.index == vec2i(3, 0)),
        );
}

// Cell widths (1, 2, 4) and counts (2, 3, 5). Centres are at -0.5 and 0.5
// along x, -2, 0 and 2 along y, and -8, -4, 0, 4 and 8 along z, where the
// cell at the origin, 2, is not mirrored.
// - (0.7, 0.3, -3): cell (1, 1, 1), offset (0.2, 0.3, 1), all mirrored.
// - (-3, 5, 11.5): beyond the grid, edge cell (0, 2, 4), offset
//   (-2.5, 3, 3.5), none mirrored.
// - (0.2, -2.5, 0.6): cell (1, 0, 2), offset (-0.3, -0.5, 0.6), x mirrored.
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec3f() -> vec3<bool> {
    let cell = vec3f(1.0, 2.0, 4.0);
    let count = vec3u(2u, 3u, 5u);
    let first = sdf_repeat_limited_mirrored_vec3f(vec3f(0.7, 0.3, -3.0), cell, count);
    let second = sdf_repeat_limited_mirrored_vec3f(vec3f(-3.0, 5.0, 11.5), cell, count);
    let third = sdf_repeat_limited_mirrored_vec3f(vec3f(0.2, -2.5, 0.6), cell, count);
    return vec3(
            all(approx_eq_each_vec3f(first.local, vec3f(-0.2, -0.3, -1.0), tolerance, 0.0))
            && all(first.index == vec3i(1, 1, 1)),
            all(approx_eq_each_vec3f(second.local, vec3f(-2.5, 3.0, 3.5), tolerance, 0.0))
            && all(second.index == vec3i(0, 2, 4)),
            all(approx_eq_each_vec3f(third.local, vec3f(0.3, -0.5, 0.6), tolerance, 0.0))
            && all(third.index == vec3i(1, 0, 2)),
        );
}

// Repeat a circle of radius 0.25 centred off-centre at local (0.5, 0) in
// two cells 2 wide along x, centred at x = -1 and 1. Cell 1 is mirrored,
// so the copies are centred at x = -0.5 and 0.5.
// - (2, 0), beyond the grid: 1.5 from the copy at 0.5, giving 1.25.
//   Without mirroring, the copy would sit at 1.5 and the result be 0.25.
// - (-2, 0.3), beyond the other end: √2.34 from the copy at -0.5.
// - (0.6, 3), beyond the single y cell: √9.01 from the copy at 0.5.
// - (0.5, 0.1): 0.1 from the centre of the copy at 0.5, inside it.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_asymmetric() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(2u, 1u);
    let centre = vec2f(0.5, 0.0);
    let result = vec4f(
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(2.0, 0.0), cell, count).local - centre,
                0.25,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(-2.0, 0.3), cell, count).local - centre,
                0.25,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(0.6, 3.0), cell, count).local - centre,
                0.25,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(0.5, 0.1), cell, count).local - centre,
                0.25,
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(1.25, 1.2797059, 2.7516662, -0.15), tolerance, 0.0);
}

// Returns the distance from `point` to the nearest of every copy in a
// limited mirrored grid with cell widths (2, 3) and counts (3, 2), found
// by searching all six copies. Each copy is a circle of radius 0.3 placed
// at (0.4, 0.5) from its cell centre, with that offset's sign changed
// along each axis where the cell index is odd.
fn limited_mirrored_search(point: vec2f) -> f32 {
    var nearest = 1.0e9;
    for(var i = 0; i < 3; i++) {
        for(var j = 0; j < 2; j++) {
            let centre = vec2f(f32(i - 1) * 2.0, (f32(j) - 0.5) * 3.0);
            let offset = vec2f(select(0.4, -0.4, (i & 1) == 1), select(0.5, -0.5, (j & 1) == 1));
            nearest = min(nearest, length(point - centre - offset) - 0.3);
        }
    }
    return nearest;
}

// Repeat the off-centre circle from `limited_mirrored_search` with the
// operator and compare with that search, which needs no cell selection.
// The circle fits strictly inside its cell, so the distances are exact
// inside the grid, beyond each outer face, and beyond each corner.
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_search() -> vec3<bool> {
    let probes = array<vec2f, 12>(
            vec2f(0.5, 1.0),
            vec2f(-1.7, -2.2),
            vec2f(2.6, 0.3),
            vec2f(-0.2, -0.1),
            vec2f(5.0, 0.4),
            vec2f(-6.0, -1.0),
            vec2f(0.9, 7.0),
            vec2f(-1.3, -8.0),
            vec2f(6.0, 5.0),
            vec2f(-5.5, -6.0),
            vec2f(4.5, -7.0),
            vec2f(-7.0, 4.0),
        );
    var matches = vec3<bool>(true);
    for(var k = 0u; k < 12u; k++) {
        let local = sdf_repeat_limited_mirrored_vec2f(probes[k], vec2f(2.0, 3.0), vec2u(3u, 2u))
                .local;
        let result = length(local - vec2f(0.4, 0.5)) - 0.3;
        matches[k / 4u] = matches[k / 4u]
            && abs(result - limited_mirrored_search(probes[k])) <= tolerance;
    }
    return matches;
}

// A circle of radius 1.5 centred in cells 2 wide crosses every cell
// boundary. Along x, two cells are centred at -1 and 1. The outer faces
// at x = ±2 do not fold the copies, so they keep the parts beyond the
// grid: (2.3, 0) is 1.3 from the copy at 1, inside it, and (3, 0) and
// (-2.9, 0) are 2 and 1.9 from the nearest copy. The single y cell keeps
// the circle whole along y: (1, 1.2) is 1.2 from the copy at 1.
@expects(vec4<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_outer_faces() -> vec4<bool> {
    let cell = vec2f(2.0);
    let count = vec2u(2u, 1u);
    let result = vec4f(
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(2.3, 0.0), cell, count).local,
                1.5,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(3.0, 0.0), cell, count).local,
                1.5,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(-2.9, 0.0), cell, count).local,
                1.5,
            ),
            sdf_circle_vec2f(
                sdf_repeat_limited_mirrored_vec2f(vec2f(1.0, 1.2), cell, count).local,
                1.5,
            ),
        );
    return approx_eq_each_vec4f(result, vec4f(-0.2, 0.5, 0.4, -0.3), tolerance, 0.0);
}

// The largest count, 2^24, with unit cells. Cells 8388607 and 8388608 are
// centred at -0.5 and 0.5; the first is odd and mirrored, so points 0.3
// either side of the origin get the same offset. Far beyond the grid, the
// odd edge cell 16777215 is centred at 8388607.5.
@expects(vec3<bool>(true))
fn test_sdf_repeat_limited_mirrored_vec2f_largest_counts() -> vec3<bool> {
    let cell = vec2f(1.0);
    let count = vec2u(16777216u, 1u);
    let left = sdf_repeat_limited_mirrored_vec2f(vec2f(-0.3, 0.0), cell, count);
    let right = sdf_repeat_limited_mirrored_vec2f(vec2f(0.3, 0.0), cell, count);
    let beyond = sdf_repeat_limited_mirrored_vec2f(vec2f(9000000.0, 0.0), cell, count);
    return vec3(
            all(approx_eq_each_vec2f(left.local, vec2f(-0.2, 0.0), tolerance, 0.0))
            && all(left.index == vec2i(8388607, 0)),
            all(approx_eq_each_vec2f(right.local, vec2f(-0.2, 0.0), tolerance, 0.0))
            && all(right.index == vec2i(8388608, 0)),
            all(beyond.local == vec2f(-611392.5, 0.0)) && all(beyond.index == vec2i(16777215, 0)),
        );
}

// Polar repetition. Rotations by a multiple of a quarter turn are exact;
// other rotations use `polar_tolerance`, which covers the documented error
// of about 2^-10 times the point's length for probes no longer than 2.
// Probes avoid sector boundaries unless a test says otherwise.
const polar_tolerance = 0.002;

// Four sectors centred on the axes: rotating each probe back by its
// sector's quarter turns places it near the positive x axis.
@expects(vec4<bool>(true))
fn test_sdf_repeat_polar_vec2f_quarters() -> vec4<bool> {
    let up = sdf_repeat_polar_vec2f(vec2f(0.0, 2.0), 4u);
    let left = sdf_repeat_polar_vec2f(vec2f(-3.0, 0.1), 4u);
    let down = sdf_repeat_polar_vec2f(vec2f(0.5, -1.0), 4u);
    let right = sdf_repeat_polar_vec2f(vec2f(1.0, 0.2), 4u);
    return vec4(
            up.index == 1u && all(approx_eq_each_vec2f(up.local, vec2f(2.0, 0.0), tolerance, 0.0)),
            left.index == 2u
            && all(approx_eq_each_vec2f(left.local, vec2f(3.0, -0.1), tolerance, 0.0)),
            down.index == 3u
            && all(approx_eq_each_vec2f(down.local, vec2f(1.0, 0.5), tolerance, 0.0)),
            right.index == 0u
            && all(approx_eq_each_vec2f(right.local, vec2f(1.0, 0.2), tolerance, 0.0)),
        );
}

// Six sectors centred every 60 degrees. A point of length 2 at 70 degrees
// is in sector 1 and rotates to 10 degrees. A unit point at -100 degrees
// is in sector 4, centred at 240 degrees, and rotates to 20 degrees.
// Five sectors: a unit point at -144 degrees is the centre of sector 3.
@expects(vec3<bool>(true))
fn test_sdf_repeat_polar_vec2f_sectors() -> vec3<bool> {
    let first = sdf_repeat_polar_vec2f(vec2f(0.68404029, 1.8793852), 6u);
    let second = sdf_repeat_polar_vec2f(vec2f(-0.17364818, -0.98480775), 6u);
    let third = sdf_repeat_polar_vec2f(vec2f(-0.80901699, -0.58778525), 5u);
    return vec3(
            first.index == 1u && all(
                approx_eq_each_vec2f(
                    first.local,
                    vec2f(1.9696155, 0.34729636),
                    polar_tolerance,
                    0.0,
                ),
            ),
            second.index == 4u && all(
                approx_eq_each_vec2f(
                    second.local,
                    vec2f(0.93969262, 0.34202014),
                    polar_tolerance,
                    0.0,
                ),
            ),
            third.index == 3u
            && all(approx_eq_each_vec2f(third.local, vec2f(1.0, 0.0), polar_tolerance, 0.0)),
        );
}

// One sector leaves every point unchanged in sector 0, including (-1, 0):
// its angle of ±π is half a turn, which may round to a whole turn either
// way, and either must wrap back to sector 0.
// The origin selects sector 0 for any count.
@expects(vec4<bool>(true))
fn test_sdf_repeat_polar_vec2f_single_and_origin() -> vec4<bool> {
    let single = sdf_repeat_polar_vec2f(vec2f(-2.0, -0.5), 1u);
    let half_turn = sdf_repeat_polar_vec2f(vec2f(-1.0, 0.0), 1u);
    let origin = sdf_repeat_polar_vec2f(vec2f(0.0), 7u);
    let origin_single = sdf_repeat_polar_vec2f(vec2f(0.0), 1u);
    return vec4(
            single.index == 0u && all(single.local == vec2f(-2.0, -0.5)),
            half_turn.index == 0u && all(half_turn.local == vec2f(-1.0, 0.0)),
            origin.index == 0u && all(origin.local == vec2f(0.0)),
            origin_single.index == 0u && all(origin_single.local == vec2f(0.0)),
        );
}

// Three sectors, with boundaries at 60, 180 and 300 degrees. Just above
// the negative x axis is sector 1, centred at 120 degrees; just below is
// sector 2, centred at 240 degrees. Rotating (-1, ±0.01) by the sector
// angle gives (0.5 + 0.01·√3/2, ±(√3/2 - 0.005)). On the axis itself, at
// the angle ±π seam, either sector is allowed, but `local` must match it.
// The point below the axis has a negative angle, which wraps from sector
// -1 to sector 2. Just below the positive x axis is still sector 0.
@expects(vec4<bool>(true))
fn test_sdf_repeat_polar_vec2f_seam() -> vec4<bool> {
    let above = sdf_repeat_polar_vec2f(vec2f(-1.0, 0.01), 3u);
    let below = sdf_repeat_polar_vec2f(vec2f(-1.0, -0.01), 3u);
    let on_seam = sdf_repeat_polar_vec2f(vec2f(-1.0, 0.0), 3u);
    let wrapped = sdf_repeat_polar_vec2f(vec2f(1.0, -0.01), 3u);
    let seam_upper = on_seam.index == 1u
        && all(approx_eq_each_vec2f(on_seam.local, vec2f(0.5, 0.8660254), polar_tolerance, 0.0));
    let seam_lower = on_seam.index == 2u
        && all(approx_eq_each_vec2f(on_seam.local, vec2f(0.5, -0.8660254), polar_tolerance, 0.0));
    return vec4(
            above.index == 1u && all(
                approx_eq_each_vec2f(
                    above.local,
                    vec2f(0.50866025, 0.8610254),
                    polar_tolerance,
                    0.0,
                ),
            ),
            below.index == 2u && all(
                approx_eq_each_vec2f(
                    below.local,
                    vec2f(0.50866025, -0.8610254),
                    polar_tolerance,
                    0.0,
                ),
            ),
            seam_upper || seam_lower,
            wrapped.index == 0u
            && all(approx_eq_each_vec2f(wrapped.local, vec2f(1.0, -0.01), tolerance, 0.0)),
        );
}

// Probes half a degree either side of a sector boundary get `local`
// coordinates that differ only in the sign of y, so a shape symmetric
// across the x axis has the same distance on both sides.
// - Four sectors: the boundary at 45 degrees separates sectors 0 and 1.
//   Probes of length 2 at 44.5 and 45.5 degrees both map to ±44.5 degrees.
// - Six sectors: the boundary at -90 degrees separates sectors 4 and 5.
//   Unit probes at -90.5 and -89.5 degrees map to ±29.5 degrees.
// Exactly on a boundary, either sector is allowed, with matching `local`.
@expects(vec4<bool>(true))
fn test_sdf_repeat_polar_vec2f_boundaries() -> vec4<bool> {
    let before_45 = sdf_repeat_polar_vec2f(vec2f(1.4265009, 1.4018185), 4u);
    let after_45 = sdf_repeat_polar_vec2f(vec2f(1.4018185, 1.4265009), 4u);
    let before_90 = sdf_repeat_polar_vec2f(vec2f(-0.0087265355, -0.99996192), 6u);
    let after_90 = sdf_repeat_polar_vec2f(vec2f(0.0087265355, -0.99996192), 6u);
    let tie_45 = sdf_repeat_polar_vec2f(vec2f(1.0, 1.0), 4u);
    let tie_90 = sdf_repeat_polar_vec2f(vec2f(0.0, -1.0), 6u);
    return vec4(
            before_45.index == 0u && all(
                approx_eq_each_vec2f(before_45.local, vec2f(1.4265009, 1.4018185), tolerance, 0.0),
            ) && after_45.index == 1u && all(
                approx_eq_each_vec2f(after_45.local, vec2f(1.4265009, -1.4018185), tolerance, 0.0),
            ),
            before_90.index == 4u && all(
                approx_eq_each_vec2f(
                    before_90.local,
                    vec2f(0.8703557, 0.49242356),
                    polar_tolerance,
                    0.0,
                ),
            ) && after_90.index == 5u && all(
                approx_eq_each_vec2f(
                    after_90.local,
                    vec2f(0.8703557, -0.49242356),
                    polar_tolerance,
                    0.0,
                ),
            ),
            (tie_45.index == 0u
                && all(approx_eq_each_vec2f(tie_45.local, vec2f(1.0, 1.0), tolerance, 0.0)))
            || (tie_45.index == 1u
                && all(approx_eq_each_vec2f(tie_45.local, vec2f(1.0, -1.0), tolerance, 0.0))),
            (tie_90.index == 4u && all(
                    approx_eq_each_vec2f(tie_90.local, vec2f(0.8660254, 0.5), polar_tolerance, 0.0),
                )) || (tie_90.index == 5u && all(
                    approx_eq_each_vec2f(
                        tie_90.local,
                        vec2f(0.8660254, -0.5),
                        polar_tolerance,
                        0.0,
                    ),
                )),
        );
}

// Checks a sector chosen for the point (-1, 0), at angle π, with `count`
// sectors, for counts near 2^24. The documented error in the angle, about
// 2.5e-4 radians, is about 670 of these narrow sectors, so allow an index
// within 1000 of count / 2. Rotating back by any such sector's angle
// leaves `local` within 4e-4 of (1, 0), inside `polar_tolerance`; a sector
// on the wrong side of the circle would leave it near (-1, 0).
fn polar_half_turn_near(cell: SdfRepeatPolarCell_vec2f, count: u32) -> bool {
    let offset = f32(cell.index) - 0.5 * f32(count);
    return abs(offset) <= 1000.0
        && all(approx_eq_each_vec2f(cell.local, vec2f(1.0, 0.0), polar_tolerance, 0.0));
}

// The largest supported even and odd counts. Along the axes, the angles are
// multiples of a quarter turn, which the even count of 2^24 divides
// exactly: (3, 0) selects sector 0 exactly. The odd count 2^24 - 1 puts
// a sector boundary at angle π. Check (-1, 0) with both counts using the
// helper above, and that (0, -2) selects a sector near 3/4 of the count
// and maps near (2, 0).
@expects(vec4<bool>(true))
fn test_sdf_repeat_polar_vec2f_largest_counts() -> vec4<bool> {
    let even = 16777216u;
    let odd = 16777215u;
    let right = sdf_repeat_polar_vec2f(vec2f(3.0, 0.0), even);
    let down = sdf_repeat_polar_vec2f(vec2f(0.0, -2.0), even);
    return vec4(
            right.index == 0u && all(right.local == vec2f(3.0, 0.0)),
            polar_half_turn_near(sdf_repeat_polar_vec2f(vec2f(-1.0, 0.0), even), even),
            polar_half_turn_near(sdf_repeat_polar_vec2f(vec2f(-1.0, 0.0), odd), odd),
            abs(f32(down.index) - 12582912.0) <= 1000.0
            && all(approx_eq_each_vec2f(down.local, vec2f(2.0, 0.0), polar_tolerance, 0.0)),
        );
}

// Repeat a circle of radius 0.25 centred at (1, 0) in eight sectors. At
// 135 degrees and length 1.5, the point maps to (1.5, 0), 0.25 outside
// the copy. (0, -1) is the centre of the copy in sector 6. Every copy is
// 1 from the origin, so the origin is 0.75 outside.
@expects(vec3<bool>(true))
fn test_sdf_repeat_polar_vec2f_circles() -> vec3<bool> {
    let centre = vec2f(1.0, 0.0);
    let result = vec3f(
            sdf_circle_vec2f(
                sdf_repeat_polar_vec2f(vec2f(-1.0606602, 1.0606602), 8u).local - centre,
                0.25,
            ),
            sdf_circle_vec2f(sdf_repeat_polar_vec2f(vec2f(0.0, -1.0), 8u).local - centre, 0.25),
            sdf_circle_vec2f(sdf_repeat_polar_vec2f(vec2f(0.0), 8u).local - centre, 0.25),
        );
    return approx_eq_each_vec3f(result, vec3f(0.25, -0.25, 0.75), polar_tolerance, 0.0);
}

// Twist and bend. `turn_tolerance` covers the documented error of about
// 2^-10 times the distance from the axis or centre, for probes within 3 of
// it, plus rounding of the larger axial coordinates used below.
const turn_tolerance = 0.004;
const quarter_turn_rate = 0.78539816;

// Twisting about z at a quarter turn per 2 units: the slice at z = 2
// turns a quarter turn counter-clockwise, so the point is turned back
// clockwise: (1, 0) maps to (0, -1). At z = -2 it turns the other way,
// and at z = 4 by half a turn. The slice through the origin is unchanged.
@expects(vec4<bool>(true))
fn test_sdf_twist_vec3f_turns() -> vec4<bool> {
    let axis = vec3f(0.0, 0.0, 1.0);
    return vec4(
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 0.0, 2.0), axis, quarter_turn_rate),
                    vec3f(0.0, -1.0, 2.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(0.0, 2.0, -2.0), axis, quarter_turn_rate),
                    vec3f(-2.0, 0.0, -2.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 1.0, 4.0), axis, quarter_turn_rate),
                    vec3f(-1.0, -1.0, 4.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.5, -0.5, 0.0), axis, quarter_turn_rate),
                    vec3f(1.5, -0.5, 0.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// A negative rate twists the other way: (1, 0) at z = 2 maps to (0, 1).
// About the y axis, the slice at y = 2 turns a quarter turn from z
// toward x, so (1, 2, 0) is turned back to (0, 2, 1). About x, the slice
// at x = -2 turns a quarter turn from z toward y, so (-2, 0, 3) maps to
// (-2, -3, 0).
@expects(vec3<bool>(true))
fn test_sdf_twist_vec3f_direction_and_axes() -> vec3<bool> {
    return vec3(
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 0.0, 2.0), vec3f(0.0, 0.0, 1.0), -quarter_turn_rate),
                    vec3f(0.0, 1.0, 2.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 2.0, 0.0), vec3f(0.0, 1.0, 0.0), quarter_turn_rate),
                    vec3f(0.0, 2.0, 1.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(-2.0, 0.0, 3.0), vec3f(1.0, 0.0, 0.0), quarter_turn_rate),
                    vec3f(-2.0, -3.0, 0.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// Points on the axis are unchanged, for steep twist rates. On a
// coordinate axis, and at the origin, every cross-product term is exactly
// zero, so the result is exactly `point`. On a diagonal axis, rounding in
// the cross products leaves the point unchanged within `tolerance`.
@expects(vec4<bool>(true))
fn test_sdf_twist_vec3f_on_axis() -> vec4<bool> {
    let diagonal = vec3f(0.57735027);
    return vec4(
            all(
                sdf_twist_vec3f(vec3f(0.0, 0.0, 5.0), vec3f(0.0, 0.0, 1.0), 3.0)
                == vec3f(0.0, 0.0, 5.0),
            ),
            all(
                sdf_twist_vec3f(vec3f(0.0, -7.0, 0.0), vec3f(0.0, 1.0, 0.0), 40.0)
                == vec3f(0.0, -7.0, 0.0),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(2.0 * diagonal, diagonal, 2.0),
                    2.0 * diagonal,
                    tolerance,
                    0.0,
                ),
            ),
            all(sdf_twist_vec3f(vec3f(0.0), diagonal, 100.0) == vec3f(0.0)),
        );
}

// A third of a turn about the diagonal axis (1, 1, 1)/√3 takes x to y, y
// to z and z to x. With rate 2π/(3√3), the slice through (3, 0, 0), at
// height √3, turns by a third of a turn, so the point turns back to
// (0, 0, 3). The slice through (0, -3, 0), at height -√3, turns the other
// way, so the point turns to (0, 0, -3).
@expects(vec2<bool>(true))
fn test_sdf_twist_vec3f_oblique_axis() -> vec2<bool> {
    let diagonal = vec3f(0.57735027);
    let rate = 1.2091996;
    return vec2(
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(3.0, 0.0, 0.0), diagonal, rate),
                    vec3f(0.0, 0.0, 3.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(0.0, -3.0, 0.0), diagonal, rate),
                    vec3f(0.0, 0.0, -3.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// Many turns: at z = ±1002 the twist is 125 turns plus or minus a quarter
// turn. The angle's rounding, about 2^-22 · 787 radians, is far inside
// `turn_tolerance` at distance 1 from the axis.
@expects(vec2<bool>(true))
fn test_sdf_twist_vec3f_many_turns() -> vec2<bool> {
    let axis = vec3f(0.0, 0.0, 1.0);
    return vec2(
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 0.0, 1002.0), axis, quarter_turn_rate),
                    vec3f(0.0, -1.0, 1002.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_twist_vec3f(vec3f(1.0, 0.0, -1002.0), axis, quarter_turn_rate),
                    vec3f(0.0, 1.0, -1002.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// Twisting at rate 1 about z stretches most along a mix of the tangential
// and axial directions. For two points 0.6 apart along that direction,
// about 1 from the axis, the transformed points are about 1.596 times as
// far apart. That stays within the documented factor, about 1.627 at the
// pair's distance from the axis, but exceeds sqrt(1 + r^2), about 1.423,
// so the transform does stretch beyond that smaller factor.
@expects(vec2<bool>(true))
fn test_sdf_twist_vec3f_lipschitz() -> vec2<bool> {
    let axis = vec3f(0.0, 0.0, 1.0);
    let p = vec3f(1.0, -0.15771933, 0.25519524);
    let q = vec3f(1.0, 0.15771933, -0.25519524);
    let ratio = length(sdf_twist_vec3f(p, axis, 1.0) - sdf_twist_vec3f(q, axis, 1.0))
        / length(p - q);
    let r = length(p.xy);
    let factor = (r + sqrt(r * r + 4.0)) * 0.5;
    return vec2(ratio <= factor, ratio > sqrt(1.0 + r * r));
}

// Bending at a quarter turn per 2 units: (2, 0) and (-2, 0) both turn back
// by a quarter turn to (0, -2); (1, 1) turns back by an eighth to (√2, 0).
// A point with x = 0 is unchanged. A negative rate bends the other way.
@expects(vec4<bool>(true))
fn test_sdf_bend_vec2f_turns() -> vec4<bool> {
    return vec4(
            all(
                approx_eq_each_vec2f(
                    sdf_bend_vec2f(vec2f(2.0, 0.0), quarter_turn_rate),
                    vec2f(0.0, -2.0),
                    turn_tolerance,
                    0.0,
                ),
            ) && all(
                approx_eq_each_vec2f(
                    sdf_bend_vec2f(vec2f(-2.0, 0.0), quarter_turn_rate),
                    vec2f(0.0, -2.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    sdf_bend_vec2f(vec2f(1.0, 1.0), quarter_turn_rate),
                    vec2f(1.4142136, 0.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    sdf_bend_vec2f(vec2f(0.0, 3.0), quarter_turn_rate),
                    vec2f(0.0, 3.0),
                    tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec2f(
                    sdf_bend_vec2f(vec2f(1.0, -1.0), -quarter_turn_rate),
                    vec2f(1.4142136, 0.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// The same turns in 3D leave z unchanged.
@expects(vec4<bool>(true))
fn test_sdf_bend_vec3f_turns() -> vec4<bool> {
    return vec4(
            all(
                approx_eq_each_vec3f(
                    sdf_bend_vec3f(vec3f(2.0, 0.0, 5.0), quarter_turn_rate),
                    vec3f(0.0, -2.0, 5.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_bend_vec3f(vec3f(1.0, 1.0, -7.0), quarter_turn_rate),
                    vec3f(1.4142136, 0.0, -7.0),
                    turn_tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_bend_vec3f(vec3f(0.0, 3.0, 2.0), quarter_turn_rate),
                    vec3f(0.0, 3.0, 2.0),
                    tolerance,
                    0.0,
                ),
            ),
            all(
                approx_eq_each_vec3f(
                    sdf_bend_vec3f(vec3f(1.0, -1.0, 0.5), -quarter_turn_rate),
                    vec3f(1.4142136, 0.0, 0.5),
                    turn_tolerance,
                    0.0,
                ),
            ),
        );
}

// At rate 0.1, the bent x axis follows y = x tan(0.1 x): at x = ±1 it
// passes through y = tan(0.1) = 0.10033467, so those points map onto the
// x axis. A negative rate curves it the other way. Measured as the
// distance to the half-plane y < 0, the bent edge passes through them.
@expects(vec4<bool>(true))
fn test_sdf_bend_curve() -> vec4<bool> {
    let result = vec4f(
            sdf_bend_vec2f(vec2f(1.0, 0.10033467), 0.1).y,
            sdf_bend_vec2f(vec2f(-1.0, 0.10033467), 0.1).y,
            sdf_bend_vec2f(vec2f(1.0, -0.10033467), -0.1).y,
            sdf_bend_vec3f(vec3f(-1.0, 0.10033467, 4.0), 0.1).y,
        );
    return approx_eq_each_vec4f(result, vec4f(0.0), 0.001, 0.0);
}

// Bending at rate 1 stretches most along x at y = 1. For two points 0.6
// apart there, the transformed points are about 1.940 times as far apart.
// That stays within the documented factor 1 + r, about 2.044, but exceeds
// the smaller twist factor for the same r, about 1.650.
@expects(vec4<bool>(true))
fn test_sdf_bend_lipschitz() -> vec4<bool> {
    let p = vec2f(-0.3, 1.0);
    let q = vec2f(0.3, 1.0);
    let ratio = length(sdf_bend_vec2f(p, 1.0) - sdf_bend_vec2f(q, 1.0)) / length(p - q);
    let ratio_3d = length(sdf_bend_vec3f(vec3f(p, 0.5), 1.0) - sdf_bend_vec3f(vec3f(q, 0.5), 1.0))
        / length(p - q);
    let r = length(p);
    let twist_factor = (r + sqrt(r * r + 4.0)) * 0.5;
    return vec4(
            ratio <= 1.0 + r,
            ratio > twist_factor,
            ratio_3d <= 1.0 + r,
            ratio_3d > twist_factor,
        );
}
