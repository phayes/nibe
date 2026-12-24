// Generated from src/shaders/geom/screen_bounds.test.wesl.j2. Do not edit.
// Project sample points independently of the matrix used for box and sphere
// bounds. Check coverage, near-plane and camera limits, empty boxes and
// cancellation in clip coordinates.
import nibe_gpu::geom::box::{
    Box_2d_f32,
    Box_3d_f32,
    box_contains_point_2d_f32,
    box_empty_2d_f32,
    box_empty_3d_f32,
    box_expand_2d_f32
};
import nibe_gpu::geom::screen_bounds::{
    ScreenBounds,
    box_screen_bounds,
    box_screen_bounds_reversed,
    sphere_screen_bounds,
    sphere_screen_bounds_reversed
};
import nibe_gpu::math::consts::pi;
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_abs_vec4f};
import nibe_gpu::transforms::projection::{
    clip_to_uv,
    perspective_matrix,
    perspective_matrix_infinite_reversed
};

const perspective = 0u;

const perspective_infinite = 1u;

const perspective_reversed = 2u;

const perspective_infinite_reversed = 3u;

const orthographic = 4u;

const orthographic_reversed = 5u;

// A near plane at 0.5 and finite far plane at 16.5 keep the matrix entries
// exact with these scales and transforms. This matches the camera in `project`.
const near = 0.5;
const far = 16.5;

fn is_reversed(kind: u32) -> bool {
    return kind == perspective_reversed || kind == perspective_infinite_reversed
        || kind == orthographic_reversed;
}

fn is_orthographic(kind: u32) -> bool {
    return kind == orthographic || kind == orthographic_reversed;
}

// Convert positive distance `d` in front of the camera to depth.
fn depth_at(kind: u32, d: f32) -> f32 {
    switch kind {
        case perspective { return far * (d - near) / (d * (far - near)); }
        case perspective_infinite { return (d - near) / d; }
        case perspective_reversed { return near * (far - d) / (d * (far - near)); }
        case perspective_infinite_reversed { return near / d; }
        case orthographic { return (d - near) / (far - near); }
        default { return (far - d) / (far - near); }
    }
}

// Compute UV and depth directly from view coordinates using similar triangles
// for perspective.
fn project(kind: u32, view: vec3f) -> vec3f {
    let d = -view.z;
    if is_orthographic(kind) {
        return vec3f(0.5625 + 0.125 * view.x, 0.5 - 0.25 * view.y, depth_at(kind, d));
    }
    return vec3f(0.5 + 0.375 * view.x / d, 0.5 - 0.625 * view.y / d, depth_at(kind, d));
}

// Build the clip matrix corresponding to `project`.
fn clip_from_view(kind: u32) -> mat4x4f {
    // Store coefficients (a, b) for clip z = `a * z + b`.
    var row = vec2f(0.0, 0.5);
    switch kind {
        case perspective { row = vec2f(-1.03125, -0.515625); }
        case perspective_infinite { row = vec2f(-1.0, -0.5); }
        case perspective_reversed { row = vec2f(0.03125, 0.515625); }
        case perspective_infinite_reversed { row = vec2f(0.0, 0.5); }
        case orthographic { row = vec2f(-0.0625, -0.03125); }
        default { row = vec2f(0.0625, 1.03125); }
    }
    if is_orthographic(kind) {
        return mat4x4f(
                vec4f(0.25, 0.0, 0.0, 0.0),
                vec4f(0.0, 0.5, 0.0, 0.0),
                vec4f(0.0, 0.0, row.x, 0.0),
                vec4f(0.125, 0.0, row.y, 1.0),
            );
    }
    return mat4x4f(
            vec4f(0.75, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.25, 0.0, 0.0),
            vec4f(0.0, 0.0, row.x, -1.0),
            vec4f(0.0, 0.0, row.y, 0.0),
        );
}

// Describe the pose in view space and dimensions in local space.
struct Placement {
    linear: mat3x3f,
    translation: vec3f,
    box: Box_3d_f32,
    centre: vec3f,
    radius: f32,
}

// Choose one of four placements beyond the near plane.
//
// 0. Tilt the shape near the centre of the view.
// 1. Tilt it far from its local origin across the far plane.
// 2. Align it with the axes about 0.002 beyond the near plane at its closest
//    point.
// 3. Tilt, mirror and scale it differently on each axis.
fn placement(index: u32) -> Placement {
    // Scaling by 0.75 makes this rotation about a diagonal axis exactly
    // representable.
    let tilt = mat3x3f(
            0.5, 0.5, -0.25,
            -0.25, 0.5, 0.5,
            0.5, -0.25, 0.5,
        );
    let identity = mat3x3f(
            1.0, 0.0, 0.0,
            0.0, 1.0, 0.0,
            0.0, 0.0, 1.0,
        );
    let uneven = mat3x3f(
            -2.0, 0.0, 0.0,
            0.0, 0.5, 0.0,
            0.0, 0.0, 1.0,
        );
    switch index {
        case 0u {
            let box = Box_3d_f32(vec3f(-1.0, -0.5, -2.0), vec3f(1.0, 0.5, 2.0));
            return Placement(tilt, vec3f(0.25, -0.375, -8.0), box, vec3f(0.5, 0.25, 0.0), 2.0);
        }
        case 1u {
            let box = Box_3d_f32(vec3f(3.0, -1.0, -4.0), vec3f(6.0, 2.0, 3.0));
            return Placement(tilt, vec3f(-6.0, 4.0, -15.0), box, vec3f(5.0, 1.0, -2.0), 3.0);
        }
        case 2u {
            let box = Box_3d_f32(vec3f(-0.3, -0.2, -2.0), vec3f(0.4, 0.1, -0.501953125));
            return Placement(identity, vec3f(0.0), box, vec3f(0.25, -0.5, -1.501953125), 1.0);
        }
        default {
            let box = Box_3d_f32(vec3f(-1.0, -2.0, -1.5), vec3f(1.5, 1.0, 1.0));
            return Placement(tilt * uneven, vec3f(1.0, 1.0, -9.0), box, vec3f(0.5, 1.0, -0.5), 1.5);
        }
    }
}

fn clip_from_placement(kind: u32, at: Placement) -> mat4x4f {
    let view_from_local = mat4x4f(
            vec4f(at.linear[0], 0.0),
            vec4f(at.linear[1], 0.0),
            vec4f(at.linear[2], 0.0),
            vec4f(at.translation, 1.0),
        );
    return clip_from_view(kind) * view_from_local;
}

fn box_bounds(kind: u32, clip_from_local: mat4x4f, box: Box_3d_f32) -> ScreenBounds {
    if is_reversed(kind) {
        return box_screen_bounds_reversed(clip_from_local, box);
    }
    return box_screen_bounds(clip_from_local, box);
}

fn sphere_bounds(kind: u32, clip_from_local: mat4x4f, centre: vec3f, radius: f32) -> ScreenBounds {
    if is_reversed(kind) {
        return sphere_screen_bounds_reversed(clip_from_local, centre, radius);
    }
    return sphere_screen_bounds(clip_from_local, centre, radius);
}

// Flags for discrepancies between projected samples and bounds.
const not_bounded = 1u;
const point_outside_rect = 2u;
const point_nearer_than_depth = 4u;
const rect_too_large = 8u;
const depth_too_near = 16u;

// Require this flag alone after all samples pass. An abandoned GPU run leaves
// zeros and must fail.
const completed = 32u;

// Flag any bound that excludes the projected point at this UV and depth.
fn point_problems(kind: u32, bounds: ScreenBounds, point: vec3f) -> u32 {
    let nearer = select(
            (point.z < bounds.nearest_depth),
            (point.z > bounds.nearest_depth),
            is_reversed(kind),
        );
    return select(point_outside_rect, 0u, box_contains_point_2d_f32(bounds.rect, point.xy))
        | select(0u, point_nearer_than_depth, nearer);
}

// Check a 17 × 17 × 17 grid including all box corners and collect every failure
// flag.
fn box_problems(kind: u32, index: u32) -> u32 {
    let at = placement(index);
    let bounds = box_bounds(kind, clip_from_placement(kind, at), at.box);
    var problems = select(not_bounded, 0u, bounds.bounded);
    var covered = box_empty_2d_f32();
    var nearest = depth_at(kind, 1000.0);
    for(var i = 0u; i < 4913u; i++) {
        let t = vec3f(vec3u(i % 17u, (i / 17u) % 17u, i / 289u)) / 16.0;
        let local = at.box.low * (1.0 - t) + at.box.high * t;
        let point = project(kind, at.linear * local + at.translation);
        problems |= point_problems(kind, bounds, point);
        covered = box_expand_2d_f32(covered, point.xy);
        nearest = select(min(nearest, point.z), max(nearest, point.z), is_reversed(kind));
    }

    // Including corners reaches the true extrema. Allow 2^-14 for a margin of a
    // few times 2^-19 relative to coordinates up to about 10 clip units.
    let tight = approx_eq_abs_vec4f(
            vec4f(bounds.rect.low, bounds.rect.high),
            vec4f(covered.low, covered.high),
            0.00006103515625,
        );
    problems |= select(rect_too_large, 0u, tight);
    problems |= select(
            depth_too_near,
            0u,
            approx_eq_abs_f32(bounds.nearest_depth, nearest, 0.00006103515625),
        );
    return problems | completed;
}

// Sample the sphere about every 1.4 degrees. Combine the failure flags with
// `completed`.
fn sphere_problems(kind: u32, index: u32) -> u32 {
    let at = placement(index);
    let bounds = sphere_bounds(kind, clip_from_placement(kind, at), at.centre, at.radius);
    var problems = select(not_bounded, 0u, bounds.bounded);
    var covered = box_empty_2d_f32();
    for(var i = 0u; i < 32768u; i++) {
        let azimuth = f32(i % 256u) * pi / 128.0;
        let polar = (f32(i / 256u) + 0.5) * pi / 128.0;
        let ring = sin(polar);
        let normal = normalize(vec3f(ring * cos(azimuth), cos(polar), ring * sin(azimuth)));
        let local = at.centre + at.radius * normal;
        let point = project(kind, at.linear * local + at.translation);
        problems |= point_problems(kind, bounds, point);
        covered = box_expand_2d_f32(covered, point.xy);
    }

    // Compute centre distance `d` and the sphere's reach towards the eye.
    let row = vec3f(at.linear[0].z, at.linear[1].z, at.linear[2].z);
    let d = -(dot(row, at.centre) + at.translation.z);
    let reach = at.radius * length(row);

    // Add 0.2% to the documented allowance for gaps between samples.
    let excess = select(sqrt((d + reach) / (d - reach)), 1.0, is_orthographic(kind));
    let size = bounds.rect.high - bounds.rect.low;
    let tight = all(size <= 1.002 * excess * (covered.high - covered.low));
    problems |= select(rect_too_large, 0u, tight);

    // Compare with the depth at the closest point on the sphere.
    let nearest = depth_at(kind, d - reach);
    problems |= select(
            depth_too_near,
            0u,
            approx_eq_abs_f32(bounds.nearest_depth, nearest, 0.00006103515625),
        );
    return problems | completed;
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective() -> vec4u {
    return vec4u(
            sphere_problems(perspective, 0u),
            sphere_problems(perspective, 1u),
            sphere_problems(perspective, 2u),
            sphere_problems(perspective, 3u),
        );
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_infinite() -> vec4u {
    return vec4u(
            sphere_problems(perspective_infinite, 0u),
            sphere_problems(perspective_infinite, 1u),
            sphere_problems(perspective_infinite, 2u),
            sphere_problems(perspective_infinite, 3u),
        );
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_reversed() -> vec4u {
    return vec4u(
            sphere_problems(perspective_reversed, 0u),
            sphere_problems(perspective_reversed, 1u),
            sphere_problems(perspective_reversed, 2u),
            sphere_problems(perspective_reversed, 3u),
        );
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_perspective_infinite_reversed() -> vec4u {
    return vec4u(
            sphere_problems(perspective_infinite_reversed, 0u),
            sphere_problems(perspective_infinite_reversed, 1u),
            sphere_problems(perspective_infinite_reversed, 2u),
            sphere_problems(perspective_infinite_reversed, 3u),
        );
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_orthographic() -> vec4u {
    return vec4u(
            sphere_problems(orthographic, 0u),
            sphere_problems(orthographic, 1u),
            sphere_problems(orthographic, 2u),
            sphere_problems(orthographic, 3u),
        );
}

// Each component reports flags for one case from `placement`.
@expects(vec4u(32u))
fn test_sphere_screen_bounds_orthographic_reversed() -> vec4u {
    return vec4u(
            sphere_problems(orthographic_reversed, 0u),
            sphere_problems(orthographic_reversed, 1u),
            sphere_problems(orthographic_reversed, 2u),
            sphere_problems(orthographic_reversed, 3u),
        );
}

// Test box placements separately. Combining all four gave impossible results on
// an Apple M1 Max. See `docs/dev/issues/metal-repeated-loop-calls`.

@expects(32u)
fn test_box_screen_bounds_perspective_placement_0() -> u32 {
    return box_problems(perspective, 0u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_placement_1() -> u32 {
    return box_problems(perspective, 1u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_placement_2() -> u32 {
    return box_problems(perspective, 2u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_placement_3() -> u32 {
    return box_problems(perspective, 3u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_placement_0() -> u32 {
    return box_problems(perspective_infinite, 0u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_placement_1() -> u32 {
    return box_problems(perspective_infinite, 1u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_placement_2() -> u32 {
    return box_problems(perspective_infinite, 2u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_placement_3() -> u32 {
    return box_problems(perspective_infinite, 3u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_reversed_placement_0() -> u32 {
    return box_problems(perspective_reversed, 0u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_reversed_placement_1() -> u32 {
    return box_problems(perspective_reversed, 1u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_reversed_placement_2() -> u32 {
    return box_problems(perspective_reversed, 2u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_reversed_placement_3() -> u32 {
    return box_problems(perspective_reversed, 3u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_reversed_placement_0() -> u32 {
    return box_problems(perspective_infinite_reversed, 0u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_reversed_placement_1() -> u32 {
    return box_problems(perspective_infinite_reversed, 1u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_reversed_placement_2() -> u32 {
    return box_problems(perspective_infinite_reversed, 2u);
}

@expects(32u)
fn test_box_screen_bounds_perspective_infinite_reversed_placement_3() -> u32 {
    return box_problems(perspective_infinite_reversed, 3u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_placement_0() -> u32 {
    return box_problems(orthographic, 0u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_placement_1() -> u32 {
    return box_problems(orthographic, 1u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_placement_2() -> u32 {
    return box_problems(orthographic, 2u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_placement_3() -> u32 {
    return box_problems(orthographic, 3u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_reversed_placement_0() -> u32 {
    return box_problems(orthographic_reversed, 0u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_reversed_placement_1() -> u32 {
    return box_problems(orthographic_reversed, 1u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_reversed_placement_2() -> u32 {
    return box_problems(orthographic_reversed, 2u);
}

@expects(32u)
fn test_box_screen_bounds_orthographic_reversed_placement_3() -> u32 {
    return box_problems(orthographic_reversed, 3u);
}

fn rect_vec4(bounds: ScreenBounds) -> vec4f {
    return vec4f(bounds.rect.low, bounds.rect.high);
}

// Use near 0.5 and scales (0.75, 1.25). At front distance 2, x / d reaches ±0.5
// and y / d reaches -0.5 at the bottom. At the top, y = 3 and d = 2 give v =
// 0.5 - 0.625 * 1.5. The nearest depth is 0.5 / 2.
@expects(vec3<bool>(true))
fn test_box_screen_bounds_literal() -> vec3<bool> {
    let box = Box_3d_f32(vec3f(-1.0, -1.0, -4.0), vec3f(1.0, 3.0, -2.0));
    let bounds = box_screen_bounds_reversed(clip_from_view(perspective_infinite_reversed), box);
    return vec3<bool>(
            bounds.bounded,
            approx_eq_abs_vec4f(rect_vec4(bounds), vec4f(0.3125, -0.4375, 0.6875, 0.8125), 0.00001),
            approx_eq_abs_f32(bounds.nearest_depth, 0.25, 0.00001),
        );
}

// Set bit `kind` when that projection bounds the box between view z coordinates
// `front` and `back`.
fn bounded_boxes(back: f32, front: f32) -> u32 {
    var result = 0u;
    for(var kind = 0u; kind < 6u; kind++) {
        let box = Box_3d_f32(vec3f(-0.25, -0.5, back), vec3f(0.5, 0.25, front));
        result |= u32(box_bounds(kind, clip_from_view(kind), box).bounded) << kind;
    }
    return result;
}

// Set bit `kind` when that projection bounds a radius 1 sphere whose nearest
// point has view z coordinate `front`.
fn bounded_spheres(front: f32) -> u32 {
    var result = 0u;
    for(var kind = 0u; kind < 6u; kind++) {
        let centre = vec3f(0.25, -0.5, front - 1.0);
        result |= u32(sphere_bounds(kind, clip_from_view(kind), centre, 1.0).bounded) << kind;
    }
    return result;
}

// Only the box just beyond the near plane has bounds. The others touch or cross
// that plane, cross the camera or lie entirely behind it.
@expects(array<u32, 5>(0x3fu, 0u, 0u, 0u, 0u))
fn test_box_screen_bounds_near_plane() -> array<u32, 5> {
    return array<u32, 5>(
            bounded_boxes(-2.0, -0.5001),
            bounded_boxes(-2.0, -0.5),
            bounded_boxes(-2.0, -0.4999),
            bounded_boxes(-2.0, 1.0),
            bounded_boxes(1.0, 2.0),
        );
}

// Only the first sphere clears the near plane. Its gap of 0.0005 exceeds the
// orthographic margin of about 0.00016 in distance. The others touch or cross
// the plane, cross the camera or lie wholly behind it.
@expects(array<u32, 5>(0x3fu, 0u, 0u, 0u, 0u))
fn test_sphere_screen_bounds_near_plane() -> array<u32, 5> {
    return array<u32, 5>(
            bounded_spheres(-0.5005),
            bounded_spheres(-0.5),
            bounded_spheres(-0.4999),
            bounded_spheres(1.0),
            bounded_spheres(3.0),
        );
}

// Fix depth at 0.25 everywhere so only the sign of `w` distinguishes points in
// front of the camera.
fn constant_depth() -> mat4x4f {
    return mat4x4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, -0.25, -1.0),
            vec4f(0.0),
        );
}

// Test shapes in front of, straddling and behind the camera.
@expects(vec3<bool>(true, false, false))
fn test_box_screen_bounds_camera_plane() -> vec3<bool> {
    let m = constant_depth();
    return vec3<bool>(
            box_screen_bounds_reversed(
                m,
                Box_3d_f32(vec3f(-1.0, -1.0, -3.0), vec3f(1.0, 1.0, -1.0)),
            ).bounded,
            box_screen_bounds_reversed(m, Box_3d_f32(vec3f(-1.0, -1.0, -3.0), vec3f(1.0, 1.0, 1.0)))
                .bounded,
            box_screen_bounds_reversed(m, Box_3d_f32(vec3f(-1.0, -1.0, 1.0), vec3f(1.0, 1.0, 3.0)))
                .bounded,
        );
}

@expects(vec3<bool>(true, false, false))
fn test_sphere_screen_bounds_camera_plane() -> vec3<bool> {
    let m = constant_depth();
    return vec3<bool>(
            sphere_screen_bounds_reversed(m, vec3f(0.0, 0.0, -2.0), 1.0).bounded,
            sphere_screen_bounds_reversed(m, vec3f(0.0, 0.0, -2.0), 3.0).bounded,
            sphere_screen_bounds_reversed(m, vec3f(0.0, 0.0, 2.0), 1.0).bounded,
        );
}

// Expect the full viewport at near-plane depth when bounds are unavailable. The
// last component gives depth, first standard and then reversed.
@expects(mat2x4f(vec4f(0.0, 0.0, 1.0, 1.0), vec4f(0.0, 1.0, 0.0, 0.0)))
fn test_screen_bounds_unbounded_fields() -> mat2x4f {
    let box = Box_3d_f32(vec3f(-1.0, -1.0, -3.0), vec3f(1.0, 1.0, 1.0));
    let standard = box_screen_bounds(clip_from_view(perspective), box);
    let reversed = box_screen_bounds_reversed(clip_from_view(perspective_reversed), box);
    let same_rect = all(rect_vec4(standard) == rect_vec4(reversed));
    return mat2x4f(
            rect_vec4(reversed),
            vec4f(standard.nearest_depth, reversed.nearest_depth, select(1.0, 0.0, same_rect), 0.0),
        );
}

// Even with corners behind the camera, empty boxes must return an empty
// rectangle and a depth farther than all real depths.
@expects(vec4<bool>(true))
fn test_box_screen_bounds_empty() -> vec4<bool> {
    let inverted = Box_3d_f32(vec3f(-1.0, 2.0, 1.0), vec3f(1.0, 1.0, 3.0));
    let a = box_screen_bounds(clip_from_view(perspective), box_empty_3d_f32());
    let b = box_screen_bounds(clip_from_view(perspective), inverted);
    let c = box_screen_bounds_reversed(clip_from_view(perspective_reversed), box_empty_3d_f32());
    let d = box_screen_bounds_reversed(clip_from_view(perspective_reversed), inverted);
    return vec4<bool>(
            a.bounded && all(a.rect.low > a.rect.high) && a.nearest_depth > 1.0e38,
            b.bounded && all(b.rect.low > b.rect.high) && b.nearest_depth > 1.0e38,
            c.bounded && all(c.rect.low > c.rect.high) && c.nearest_depth < -1.0e38,
            d.bounded && all(d.rect.low > d.rect.high) && d.nearest_depth < -1.0e38,
        );
}

// At (p, p, 0) with `p = 1 + 2^-23`, clip x is exactly
// `2 * p * p - (2 + 2^-21)` or 2^-45. Clip w is also 2^-45, giving UV (1, 0.5).
// Rounding the products in `f32` loses half or all of x and gives a direct u of
// 0.75 or 0.5.
const p = 1.00000011920928955078125;

fn cancelling_matrix() -> mat4x4f {
    return mat4x4f(
            vec4f(p, 0.0, 0.0, 0.0),
            vec4f(p, 0.0, 0.0, 0.0),
            vec4f(0.0),
            vec4f(-2.000000476837158203125, 0.0, 1.4210854715202004e-14, 2.8421709430404007e-14),
        );
}

@expects(vec2<bool>(true))
fn test_box_screen_bounds_cancelling() -> vec2<bool> {
    let point = vec3f(p, p, 0.0);
    let bounds = box_screen_bounds_reversed(cancelling_matrix(), Box_3d_f32(point, point));
    return vec2<bool>(bounds.bounded, box_contains_point_2d_f32(bounds.rect, vec2f(1.0, 0.5)));
}

@expects(vec2<bool>(true))
fn test_sphere_screen_bounds_cancelling() -> vec2<bool> {
    let bounds = sphere_screen_bounds_reversed(cancelling_matrix(), vec3f(p, p, 0.0), 0.0);
    return vec2<bool>(bounds.bounded, box_contains_point_2d_f32(bounds.rect, vec2f(1.0, 0.5)));
}

// Translate points near (5000, 3000, -7000) to just a few units in front of the
// camera. Most of each clip coordinate cancels.
fn far_from_origin(projection: mat4x4f) -> mat4x4f {
    let view_from_local = mat4x4f(
            vec4f(0.8, 0.0, -0.6, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.6, 0.0, 0.8, 0.0),
            vec4f(200.0, -3000.0, 8592.0, 1.0),
        );
    return projection * view_from_local;
}

// Use the same matrix as a renderer to project 4913 samples and count those
// inside the bounds. Bit 31 signals missing bounds.
fn contained(clip_from_local: mat4x4f, reversed: bool, sphere: bool) -> u32 {
    let centre = vec3f(5000.3, 3000.7, -7000.1);
    let box = Box_3d_f32(centre - 1.5, centre + 1.5);
    var bounds: ScreenBounds;
    if sphere {
        bounds = sphere_bounds(
                select(perspective, perspective_reversed, reversed),
                clip_from_local,
                centre,
                1.5,
            );
    } else {
        bounds = box_bounds(
                select(perspective, perspective_reversed, reversed),
                clip_from_local,
                box,
            );
    }
    var count = select(0x80000000u, 0u, bounds.bounded);
    for(var i = 0u; i < 4913u; i++) {
        let t = vec3f(vec3u(i % 17u, (i / 17u) % 17u, i / 289u)) / 8.0 - 1.0;
        let offset = select(t, t / max(length(t), 1.0), sphere);
        let clip = clip_from_local * vec4f(clamp(centre + 1.5 * offset, box.low, box.high), 1.0);
        let point = vec3f(clip_to_uv(clip), clip.z / clip.w);
        count += u32(
                point_problems(select(perspective, perspective_reversed, reversed), bounds, point)
                == 0u,
            );
    }
    return count;
}

// Check the box and sphere with standard depth first, then repeat with reversed
// depth.
@expects(vec4u(4913u))
fn test_screen_bounds_far_from_origin() -> vec4u {
    let standard = far_from_origin(perspective_matrix(1.0, 1.5, 0.1, 100.0));
    let reversed = far_from_origin(perspective_matrix_infinite_reversed(1.0, 1.5, 0.1));
    return vec4u(
            contained(standard, false, false),
            contained(standard, false, true),
            contained(reversed, true, false),
            contained(reversed, true, true),
        );
}

// Shift the view off axis like one eye of a headset. Both x and y now depend on
// distance. Check the box before the sphere.
@expects(vec2u(4913u))
fn test_screen_bounds_off_centre_projection() -> vec2u {
    var projection = perspective_matrix_infinite_reversed(1.0, 1.5, 0.1);
    projection[2][0] = 0.375;
    projection[2][1] = -0.25;
    let clip_from_local = far_from_origin(projection);
    return vec2u(contained(clip_from_local, true, false), contained(clip_from_local, true, true));
}

// A near plane at 2^-40, distance 2^30 and radius 2^29 give nearest depth
// 2^-69. Squaring it underflows and would lose the radius. Aim along (0.6, 0,
// 0.8) to split the length across axes. Read the near distance from a buffer to
// prevent compile-time evaluation with greater range or precision.
@group(1) @binding(0)
var<storage, read_write> near_bits: array<u32>;

@buffer(near_bits, array(0x2b800000u))
@expects(vec2<bool>(true))
fn test_sphere_screen_bounds_tiny_depth() -> vec2<bool> {
    let m = mat4x4f(
            vec4f(0.8, 0.0, 0.0, 0.6),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(-0.6, 0.0, 0.0, 0.8),
            vec4f(0.0, 0.0, bitcast<f32>(near_bits[0]), 0.0),
        );
    let centre = vec3f(0.6, 0.0, 0.8) * 1073741824.0;
    let depth = sphere_screen_bounds_reversed(m, centre, 536870912.0).nearest_depth;
    return vec2<bool>(depth >= 1.69406e-21, depth <= 1.6942e-21);
}

// With near 2^-60 and scale 2^10, view distance 2^67 gives both shapes a depth
// of 2^-127 that may flush to zero. The sphere extends to 2^65 at depth 2^-125.
// The box starts at 2^67, so compare against 2^-126, the smallest safe value.
// Upper limits only verify that depths remain tiny.
@buffer(near_bits, array(0x21800000u))
@expects(vec4<bool>(true))
fn test_screen_bounds_flushed_depth() -> vec4<bool> {
    let m = mat4x4f(
            vec4f(1024.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1024.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, -1024.0),
            vec4f(0.0, 0.0, bitcast<f32>(near_bits[0]), 0.0),
        );
    let distance = 144115188075855872.0;
    let sphere = sphere_screen_bounds_reversed(m, vec3f(0.0, 0.0, -distance), 0.75 * distance);
    let box = box_screen_bounds_reversed(
            m,
            Box_3d_f32(vec3f(-1.0, -1.0, -2.0 * distance), vec3f(1.0, 1.0, -distance)),
        );
    return vec4<bool>(
            sphere.bounded && sphere.nearest_depth >= 2.350988701644575e-38,
            sphere.nearest_depth <= 1.0e-30,
            box.bounded && box.nearest_depth >= 1.1754943508222875e-38,
            box.nearest_depth <= 1.0e-30,
        );
}

// Check both the missing-bounds flag and the accompanying fallback values.
fn is_unbounded_reversed(bounds: ScreenBounds) -> bool {
    return !bounds.bounded && all(rect_vec4(bounds) == vec4f(0.0, 0.0, 1.0, 1.0))
        && bounds.nearest_depth == 1.0;
}

// Neither shape reaches the near plane, but clip x is 2^100. For the sphere,
// `w` starts at 1 at the centre and varies by 2^40 per unit, overflowing the x
// correction. For the box, `w` is 2^-30 and x / w overflows directly. Load the
// x scale of 2^50 from the buffer.
@buffer(near_bits, array(0x58800000u))
@expects(vec2<bool>(true))
fn test_screen_bounds_overflow_is_unbounded() -> vec2<bool> {
    let scale = bitcast<f32>(near_bits[0]);
    let x_axis = vec4f(scale, 0.0, 0.0, 0.0);
    let y_axis = vec4f(0.0, 1.0, 0.0, 0.0);
    let steep = mat4x4f(
            x_axis,
            y_axis,
            vec4f(0.0, 0.0, 0.0, 1099511627776.0),
            vec4f(0.0, 0.0, 0.25, 1.0),
        );
    let small_w = mat4x4f(
            x_axis,
            y_axis,
            vec4f(0.0),
            vec4f(0.0, 0.0, 2.3283064365386963e-10, 9.313225746154785e-10),
        );
    let centre = vec3f(scale, 0.0, 0.0);
    return vec2<bool>(
            is_unbounded_reversed(
                sphere_screen_bounds_reversed(steep, centre, 2.2737367544323206e-13),
            ),
            is_unbounded_reversed(box_screen_bounds_reversed(small_w, Box_3d_f32(centre, centre))),
        );
}

// Expect valid bounds even far off screen. Here x / w = 2^40 puts u just above
// 2^39, still within range.
@expects(vec2<bool>(true))
fn test_screen_bounds_far_off_screen() -> vec2<bool> {
    let m = mat4x4f(
            vec4f(1024.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0),
            vec4f(0.0, 0.0, 0.25, 1.0),
        );
    let centre = vec3f(1073741824.0, 0.0, 0.0);
    let sphere = sphere_screen_bounds_reversed(m, centre, 1.0);
    let box = box_screen_bounds_reversed(m, Box_3d_f32(centre, centre));
    return vec2<bool>(
            sphere.bounded && abs(sphere.rect.high.x - 549755813888.0) < 1.0e8,
            box.bounded && abs(box.rect.high.x - 549755813888.0) < 1.0e8,
        );
}

// `misc/tools/references/geom/screen_bounds.py` computes bounds before padding
// in double precision for each projection and `placement`. It projects all
// eight box corners. For spheres it uses the library's maximum change from the
// centre ratio, `radius * |a - t * b| / w_low`. Rectangles store low x, low y,
// high x and high y for either depth convention. Depths list the box first and
// sphere second.

// Write inputs and expectations in a setup pass so the compiler cannot evaluate
// the test in advance.
//
// - Rows 0 to 3 store columns of `clip_from_local`.
// - Rows 4 and 5 store box corners `low` and `high`.
// - Row 6 stores sphere centre and radius.
// - Rows 7 and 8 store expected rectangles for box and sphere.
// - Row 9 stores expected depths in the same order, followed by 1 for reversed
//   depth.
const case_rows = 10u;
const case_count = 24u;
@group(1) @binding(1)
var<storage, read_write> cases: array<vec4u>;

fn store_case(kind: u32, index: u32, box_rect: vec4f, sphere_rect: vec4f, depth: vec2f) {
    let at = placement(index);
    let clip_from_local = clip_from_placement(kind, at);
    let row = (kind * 4u + index) * case_rows;
    cases[row] = bitcast<vec4u>(clip_from_local[0]);
    cases[row + 1u] = bitcast<vec4u>(clip_from_local[1]);
    cases[row + 2u] = bitcast<vec4u>(clip_from_local[2]);
    cases[row + 3u] = bitcast<vec4u>(clip_from_local[3]);
    cases[row + 4u] = bitcast<vec4u>(vec4f(at.box.low, 0.0));
    cases[row + 5u] = bitcast<vec4u>(vec4f(at.box.high, 0.0));
    cases[row + 6u] = bitcast<vec4u>(vec4f(at.centre, at.radius));
    cases[row + 7u] = bitcast<vec4u>(box_rect);
    cases[row + 8u] = bitcast<vec4u>(sphere_rect);
    cases[row + 9u] = bitcast<vec4u>(vec4f(depth, select(0.0, 1.0, is_reversed(kind)), 0.0));
}

fn store_cases(lane: u32) {
    if lane != 0u {
        return;
    }

    store_case(
        perspective,
        0u,
        vec4f(0.439338235, 0.439236111, 0.59375, 0.645089286),
        vec4f(0.433840041, 0.355769231, 0.607175584, 0.644230769),
        vec2f(0.951923077, 0.951923077),
    );

    store_case(
        perspective,
        1u,
        vec4f(0.343283582, 0.176339286, 0.469758065, 0.319915254),
        vec4f(0.333172529, 0.113888272, 0.454140904, 0.326410235),
        vec2f(0.992334906, 0.995689655),
    );

    store_case(
        perspective,
        2u,
        vec4f(0.275875477, 0.375486379, 0.798832689, 0.749027241),
        vec4f(-0.194941447, -0.604255789, 1.3197789, 2.02038063),
        vec2f(0.00401264591, 0.00401264591),
    );

    store_case(
        perspective,
        3u,
        vec4f(0.441071429, 0.3359375, 0.608552632, 0.59469697),
        vec4f(0.422625449, 0.313439942, 0.588088836, 0.561560058),
        vec2f(0.9625, 0.963627049),
    );

    store_case(
        perspective_infinite,
        0u,
        vec4f(0.439338235, 0.439236111, 0.59375, 0.645089286),
        vec4f(0.433840041, 0.355769231, 0.607175584, 0.644230769),
        vec2f(0.923076923, 0.923076923),
    );

    store_case(
        perspective_infinite,
        1u,
        vec4f(0.343283582, 0.176339286, 0.469758065, 0.319915254),
        vec4f(0.333172529, 0.113888272, 0.454140904, 0.326410235),
        vec2f(0.962264151, 0.965517241),
    );

    store_case(
        perspective_infinite,
        2u,
        vec4f(0.275875477, 0.375486379, 0.798832689, 0.749027241),
        vec4f(-0.194941447, -0.604255789, 1.3197789, 2.02038063),
        vec2f(0.00389105058, 0.00389105058),
    );

    store_case(
        perspective_infinite,
        3u,
        vec4f(0.441071429, 0.3359375, 0.608552632, 0.59469697),
        vec4f(0.422625449, 0.313439942, 0.588088836, 0.561560058),
        vec2f(0.933333333, 0.93442623),
    );

    store_case(
        perspective_reversed,
        0u,
        vec4f(0.439338235, 0.439236111, 0.59375, 0.645089286),
        vec4f(0.433840041, 0.355769231, 0.607175584, 0.644230769),
        vec2f(0.0480769231, 0.0480769231),
    );

    store_case(
        perspective_reversed,
        1u,
        vec4f(0.343283582, 0.176339286, 0.469758065, 0.319915254),
        vec4f(0.333172529, 0.113888272, 0.454140904, 0.326410235),
        vec2f(0.00766509434, 0.00431034483),
    );

    store_case(
        perspective_reversed,
        2u,
        vec4f(0.275875477, 0.375486379, 0.798832689, 0.749027241),
        vec4f(-0.194941447, -0.604255789, 1.3197789, 2.02038063),
        vec2f(0.995987354, 0.995987354),
    );

    store_case(
        perspective_reversed,
        3u,
        vec4f(0.441071429, 0.3359375, 0.608552632, 0.59469697),
        vec4f(0.422625449, 0.313439942, 0.588088836, 0.561560058),
        vec2f(0.0375, 0.0363729508),
    );

    store_case(
        perspective_infinite_reversed,
        0u,
        vec4f(0.439338235, 0.439236111, 0.59375, 0.645089286),
        vec4f(0.433840041, 0.355769231, 0.607175584, 0.644230769),
        vec2f(0.0769230769, 0.0769230769),
    );

    store_case(
        perspective_infinite_reversed,
        1u,
        vec4f(0.343283582, 0.176339286, 0.469758065, 0.319915254),
        vec4f(0.333172529, 0.113888272, 0.454140904, 0.326410235),
        vec2f(0.0377358491, 0.0344827586),
    );

    store_case(
        perspective_infinite_reversed,
        2u,
        vec4f(0.275875477, 0.375486379, 0.798832689, 0.749027241),
        vec4f(-0.194941447, -0.604255789, 1.3197789, 2.02038063),
        vec2f(0.996108949, 0.996108949),
    );

    store_case(
        perspective_infinite_reversed,
        3u,
        vec4f(0.441071429, 0.3359375, 0.608552632, 0.59469697),
        vec4f(0.422625449, 0.313439942, 0.588088836, 0.561560058),
        vec2f(0.0666666667, 0.0655737705),
    );

    store_case(
        orthographic,
        0u,
        vec4f(0.390625, 0.28125, 0.796875, 0.90625),
        vec4f(0.4296875, 0.125, 0.8046875, 0.875),
        vec2f(0.375, 0.375),
    );

    store_case(
        orthographic,
        1u,
        vec4f(-0.3125, -1.75, 0.40625, -0.5625),
        vec4f(-0.3125, -1.9375, 0.25, -0.8125),
        vec2f(0.796875, 0.875),
    );

    store_case(
        orthographic,
        2u,
        vec4f(0.524999999, 0.475, 0.612500001, 0.550000001),
        vec4f(0.46875, 0.375, 0.71875, 0.875),
        vec2f(0.000122070312, 0.000122070312),
    );

    store_case(
        orthographic,
        3u,
        vec4f(0.390625, -0.15625, 0.90625, 0.8125),
        vec4f(0.3671875, -0.116497564, 0.7890625, 0.678997564),
        vec2f(0.4375, 0.4453125),
    );

    store_case(
        orthographic_reversed,
        0u,
        vec4f(0.390625, 0.28125, 0.796875, 0.90625),
        vec4f(0.4296875, 0.125, 0.8046875, 0.875),
        vec2f(0.625, 0.625),
    );

    store_case(
        orthographic_reversed,
        1u,
        vec4f(-0.3125, -1.75, 0.40625, -0.5625),
        vec4f(-0.3125, -1.9375, 0.25, -0.8125),
        vec2f(0.203125, 0.125),
    );

    store_case(
        orthographic_reversed,
        2u,
        vec4f(0.524999999, 0.475, 0.612500001, 0.550000001),
        vec4f(0.46875, 0.375, 0.71875, 0.875),
        vec2f(0.99987793, 0.99987793),
    );

    store_case(
        orthographic_reversed,
        3u,
        vec4f(0.390625, -0.15625, 0.90625, 0.8125),
        vec4f(0.3671875, -0.116497564, 0.7890625, 0.678997564),
        vec2f(0.5625, 0.5546875),
    );
}

fn load_row(index: u32, row: u32) -> vec4f {
    return bitcast<vec4f>(cases[index * case_rows + row]);
}

// Each edge must reach its expected position without overshooting by more than
// 2^-14. The documented margin here is at most 5.3e-5.
fn bounds_match(bounds: ScreenBounds, rect: vec4f, depth: f32, reversed: bool) -> bool {
    let depth_excess = select(depth - bounds.nearest_depth, bounds.nearest_depth - depth, reversed);
    let excess = vec4f(rect.xy - bounds.rect.low, bounds.rect.high - rect.zw);
    return bounds.bounded && all(excess >= vec4f(0.0)) && all(excess <= vec4f(0.00006103515625))
        && depth_excess >= 0.0 && depth_excess <= 0.00006103515625;
}

// Set bit 0 for correct box bounds and bit 1 for correct sphere bounds.
fn case_matches(index: u32) -> u32 {
    let clip_from_local = mat4x4f(
            load_row(index, 0u),
            load_row(index, 1u),
            load_row(index, 2u),
            load_row(index, 3u),
        );
    let box = Box_3d_f32(load_row(index, 4u).xyz, load_row(index, 5u).xyz);
    let ball = load_row(index, 6u);
    let expected = load_row(index, 9u);
    var box_result: ScreenBounds;
    var sphere_result: ScreenBounds;
    if expected.z == 1.0 {
        box_result = box_screen_bounds_reversed(clip_from_local, box);
        sphere_result = sphere_screen_bounds_reversed(clip_from_local, ball.xyz, ball.w);
    } else {
        box_result = box_screen_bounds(clip_from_local, box);
        sphere_result = sphere_screen_bounds(clip_from_local, ball.xyz, ball.w);
    }
    let box_ok = bounds_match(box_result, load_row(index, 7u), expected.x, expected.z == 1.0);
    let sphere_ok = bounds_match(sphere_result, load_row(index, 8u), expected.y, expected.z == 1.0);
    return select(0u, 1u, box_ok) | select(0u, 2u, sphere_ok);
}

// Start each lane at a different case and visit all 24. Component `i` counts
// correct box and sphere bounds across the six cases at call site `i`. Counting
// successes catches abandoned GPU runs that leave zeros.
@buffer(cases, 960u, 0u)
@expects(vec4u(12u))
@setup(store_cases)
fn test_screen_bounds_runtime_inputs(lane: u32) -> vec4u {
    var right = vec4u(0u);
    for(var i = 0u; i < case_count; i += 4u) {
        let first = lane + i;
        right += countOneBits(
                vec4u(
                    case_matches(first % case_count),
                    case_matches((first + 1u) % case_count),
                    case_matches((first + 2u) % case_count),
                    case_matches((first + 3u) % case_count),
                ),
            );
    }
    return right;
}

// The shapes extend 2^-28 left and 2^-26 right of centre. Both offsets are
// below half an `f32` step from 0.5. Without padding, adding 0.5 rounds both
// edges to the centre and clips the shape. Check that each pair straddles 0.5
// using bits so the compiler cannot cancel the common offset.
const half_bits = 0x3f000000u;

fn straddles_centre(bounds: ScreenBounds) -> vec2<bool> {
    return vec2<bool>(
            bitcast<u32>(bounds.rect.low.x) < half_bits
            && bitcast<u32>(bounds.rect.high.x) > half_bits,
            bitcast<u32>(bounds.rect.low.y) < half_bits
            && bitcast<u32>(bounds.rect.high.y) > half_bits,
        );
}

@expects(vec4<bool>(true))
fn test_screen_bounds_padding_near_centre() -> vec4<bool> {
    let m = mat4x4f(
            vec4f(1.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 1.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.0, 0.0),
            vec4f(0.0, 0.0, 0.5, 1.0),
        );
    let low = -7.450580596923828e-9;
    let high = 2.9802322387695312e-8;
    let box = Box_3d_f32(vec3f(low, -high, 0.0), vec3f(high, -low, 0.0));
    let centre = 0.5 * (low + high);
    let radius = 0.5 * (high - low);
    return vec4<bool>(
            straddles_centre(box_screen_bounds_reversed(m, box)),
            straddles_centre(sphere_screen_bounds_reversed(m, vec3f(centre, -centre, 0.0), radius)),
        );
}
